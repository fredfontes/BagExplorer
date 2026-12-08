local _, ns = ...

local isLayingOut = false
local hasModifiedFrame = false
local pendingCombatRefresh = false
local pendingItemInfoTimer = nil
local pendingBagRefreshTimer = nil
local pendingInventoryBagUpdate = false

local blizzMetrics = nil
local overlayFrame = nil
local toggleButton = nil

local labelPool = {}
local activeLabels = 0

-- Os botões de reagentes são cópias do template nativo, ligados diretamente à bag ID.
local compactHiddenButtons = setmetatable({}, { __mode = "k" })
local reagentButtons = {}
local requirementHighlightedButtons = setmetatable({}, { __mode = "k" })
local pendingReagentClose = false

local function GetCombinedFrame()
  return _G.ContainerFrameCombinedBags
end

local function SaveFramePoints(frame)
  if not frame or not frame.GetNumPoints then return nil end
  local points = {}
  for i = 1, frame:GetNumPoints() do
    local point, relativeTo, relativePoint, x, y = frame:GetPoint(i)
    if point then
      points[#points + 1] = { point, relativeTo, relativePoint, x, y }
    end
  end
  return points
end

local function RestoreFramePoints(frame, points)
  if not frame or not points or #points == 0 then return end
  frame:ClearAllPoints()
  for _, p in ipairs(points) do
    frame:SetPoint(p[1], p[2], p[3], p[4], p[5])
  end
end

local function GetReagentBagID()
  return (Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag) or 5
end

local function GetReagentFrame()
  return _G.ContainerFrame6
end

local function SetRequirementHighlight(btn, isUnusable)
  local overlay = btn.BagExplorerRequirementOverlay
  if isUnusable and not overlay then
    overlay = btn:CreateTexture(nil, "OVERLAY", nil, 7)
    overlay:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    overlay:SetBlendMode("ADD")
    overlay:SetVertexColor(1, 0.08, 0.08, 0.9)
    overlay:SetAllPoints(btn)
    btn.BagExplorerRequirementOverlay = overlay
  end
  if overlay then overlay:SetShown(isUnusable and true or false) end

  local buttonName = btn.GetName and btn:GetName()
  local icon = btn.icon or btn.Icon or (buttonName and _G[buttonName .. "IconTexture"])
  if icon and icon.SetVertexColor then
    if isUnusable then
      icon:SetVertexColor(1, 0.35, 0.35)
    else
      icon:SetVertexColor(1, 1, 1)
    end
  end
  requirementHighlightedButtons[btn] = isUnusable and true or nil
end

local function ClearRequirementHighlights(buttons)
  for _, btn in ipairs(buttons or {}) do
    SetRequirementHighlight(btn, false)
  end
  for _, btn in ipairs(reagentButtons) do
    SetRequirementHighlight(btn, false)
  end
  local previouslyHighlighted = {}
  for btn in pairs(requirementHighlightedButtons) do
    previouslyHighlighted[#previouslyHighlighted + 1] = btn
  end
  for _, btn in ipairs(previouslyHighlighted) do
    SetRequirementHighlight(btn, false)
  end
end

local function RefreshReagentButton(btn)
  local bagID, slotID = GetReagentBagID(), btn:GetID()
  local info = ns.GetContainerItemInfo(bagID, slotID)
  if info then
    SetItemButtonTexture(btn, info.iconFileID)
    SetItemButtonCount(btn, info.stackCount or 0)
    SetItemButtonDesaturated(btn, info.isLocked and true or false)
    if SetItemButtonQuality then
      SetItemButtonQuality(btn, info.quality, info.hyperlink)
    end
    if btn.SetMatchesSearch then
      btn:SetMatchesSearch(not info.isFiltered)
    elseif btn.searchOverlay then
      btn.searchOverlay:SetShown(info.isFiltered and true or false)
    end
  else
    SetItemButtonTexture(btn, nil)
    SetItemButtonCount(btn, 0)
    SetItemButtonDesaturated(btn, false)
    if SetItemButtonQuality then SetItemButtonQuality(btn, nil) end
    if btn.SetMatchesSearch then btn:SetMatchesSearch(true) end
    if btn.searchOverlay then btn.searchOverlay:Hide() end
  end

  local cooldown = btn.Cooldown or btn.cooldown or _G[btn:GetName() .. "Cooldown"]
  if cooldown and CooldownFrame_Set then
    local start, duration, enable = 0, 0, 0
    if C_Container and C_Container.GetContainerItemCooldown then
      start, duration, enable = C_Container.GetContainerItemCooldown(bagID, slotID)
    elseif GetContainerItemCooldown then
      start, duration, enable = GetContainerItemCooldown(bagID, slotID)
    end
    CooldownFrame_Set(cooldown, start or 0, duration or 0, enable)
  end
end

local function GetReagentSlotButtons(frame)
  local bagID = GetReagentBagID()
  local slotCount = ns.GetContainerNumSlots(bagID)
  for slotID = 1, slotCount do
    local btn = reagentButtons[slotID]
    if not btn then
      btn = CreateFrame("ItemButton", "BagExplorerReagentItem" .. slotID, frame, "ContainerFrameItemButtonTemplate")
      btn:SetID(slotID)
      if btn.SetBagID then btn:SetBagID(bagID) else btn.bagID = bagID end
      btn:SetSize(37, 37)
      btn:SetFrameLevel(frame:GetFrameLevel() + 5)
      reagentButtons[slotID] = btn
    end
    btn:SetSize((blizzMetrics and blizzMetrics.btnW) or 37, (blizzMetrics and blizzMetrics.btnH) or 37)
    RefreshReagentButton(btn)
  end
  for slotID = slotCount + 1, #reagentButtons do
    reagentButtons[slotID]:Hide()
  end
  return reagentButtons, slotCount
end

local function HideReagentButtons()
  for _, btn in ipairs(reagentButtons) do
    btn:Hide()
  end
end

local function CloseSeparateReagentFrame(frame)
  local reagent = GetReagentFrame()
  if not frame or not frame:IsShown() or not ns:GetDB().enabled or not reagent or not reagent:IsShown() then return end
  if InCombatLockdown and InCombatLockdown() then
    pendingReagentClose = true
    return
  end
  reagent:Hide()
  pendingReagentClose = false
end

local function GetWatchedCurrencyCount()
  local tokenFrame = BackpackTokenFrame
  if not tokenFrame then return 0 end
  if type(tokenFrame.GetNumWatchedTokens) == "function" then
    local ok, count = pcall(tokenFrame.GetNumWatchedTokens, tokenFrame)
    if ok and tonumber(count) then return math.max(0, tonumber(count)) end
  end
  if type(GetNumWatchedTokens) == "function" then
    local ok, count = pcall(GetNumWatchedTokens)
    if ok and tonumber(count) then return math.max(0, tonumber(count)) end
  end
  return math.max(0, tonumber(tokenFrame.numWatchedTokens) or 0)
end

local function GetWatchedCurrencyFooterHeight(frame)
  local tokenFrame = BackpackTokenFrame
  if not tokenFrame or not tokenFrame.IsShown or not tokenFrame:IsShown() or GetWatchedCurrencyCount() <= 0 then
    return 0
  end
  local frameBottom = frame and frame.GetBottom and frame:GetBottom()
  local tokenBottom = tokenFrame.GetBottom and tokenFrame:GetBottom()
  local baseline = (blizzMetrics and blizzMetrics.bottomOffset) or 38
  -- A barra pode estender-se abaixo do rodapé nativo; preserve o espaço
  -- normal da última linha e some apenas a porção que ultrapassa o quadro.
  local protrusion = (frameBottom and tokenBottom) and math.max(0, frameBottom - tokenBottom) or 0
  return baseline + protrusion + 12
end

local function CollectValidButtons(frame, includeReagents)
  local list = {}
  local seen = {}

  if frame.EnumerateValidItems then
    for _, btn in frame:EnumerateValidItems() do
      if btn and not seen[btn] then
        seen[btn] = true
        table.insert(list, btn)
      end
    end
  end

  -- EnumerateValidItems pode omitir slots adicionais (ex.: bolsa de reagentes
  -- ou chaveiro). Completa a lista com os botões realmente presentes no frame.
  if frame.Items then
    for _, btn in ipairs(frame.Items) do
      if btn and (btn:IsShown() or compactHiddenButtons[btn]) and not seen[btn] then
        seen[btn] = true
        table.insert(list, btn)
      end
    end
  end

  if includeReagents then
    local reagentSlotButtons, reagentSlotCount = GetReagentSlotButtons(frame)
    for slotID = 1, reagentSlotCount do
      local btn = reagentSlotButtons[slotID]
      if btn and not seen[btn] then
        seen[btn] = true
        table.insert(list, btn)
      end
    end
  end

  return list
end

local function CaptureBlizzardMetrics(frame, force)
  if isLayingOut then return end
  -- Nunca derive as métricas padrão do tamanho que o próprio addon já alterou.
  -- Isso evita que cada abertura/fechamento acumule altura no frame.
  if blizzMetrics then return end
  if not frame or not frame:IsShown() then return end

  local buttons = CollectValidButtons(frame)
  if #buttons == 0 then return end

  local frameLeft = frame:GetLeft()
  local frameRight = frame:GetRight()
  local frameTop = frame:GetTop()
  local frameBottom = frame:GetBottom()
  if not (frameLeft and frameRight and frameTop and frameBottom) then return end

  local firstBtn = buttons[1]
  local btnW = firstBtn:GetWidth() or 37
  local btnH = firstBtn:GetHeight() or 37
  if btnW < 10 then btnW = 37 end
  if btnH < 10 then btnH = 37 end

  local minBtnLeft, maxBtnRight, maxBtnTop, minBtnBottom = nil, nil, nil, nil

  for i = 1, #buttons do
    local b = buttons[i]
    if b:IsShown() then
      local l, r, t, bot = b:GetLeft(), b:GetRight(), b:GetTop(), b:GetBottom()
      if l and (not minBtnLeft or l < minBtnLeft) then minBtnLeft = l end
      if r and (not maxBtnRight or r > maxBtnRight) then maxBtnRight = r end
      if t and (not maxBtnTop or t > maxBtnTop) then maxBtnTop = t end
      if bot and (not minBtnBottom or bot < minBtnBottom) then minBtnBottom = bot end
    end
  end

  if not (minBtnLeft and maxBtnRight and maxBtnTop and minBtnBottom) then
    return
  end

  local leftMargin = math.max(8, minBtnLeft - frameLeft)
  local rightMargin = math.max(8, frameRight - maxBtnRight)
  local topOffset = math.max(45, frameTop - maxBtnTop)
  local bottomOffset = math.max(24, minBtnBottom - frameBottom)
  local contentW = math.max(btnW * 8, maxBtnRight - minBtnLeft)
  local frameW = math.max(frame:GetWidth() or 400, leftMargin + contentW + rightMargin)

  blizzMetrics = {
    leftMargin = leftMargin,
    rightMargin = rightMargin,
    topOffset = topOffset,
    bottomOffset = bottomOffset,
    btnW = btnW,
    btnH = btnH,
    blizzContentWidth = contentW,
    minFrameWidth = frameW,
  }
end

local function EnsureOverlay(frame)
  if overlayFrame then return overlayFrame end
  overlayFrame = CreateFrame("Frame", "BagExplorerOverlayFrame", frame)
  overlayFrame:SetAllPoints(frame)
  overlayFrame:SetFrameLevel(frame:GetFrameLevel() + 2)
  return overlayFrame
end

local function UpdateToggleButtonVisual()
  if not toggleButton then return end
  local db = ns:GetDB()
  if db.enabled then
    toggleButton.label:SetText("|cff00ccffBE|r")
  else
    toggleButton.label:SetText("|cff888888BE|r")
  end
end

local function EnsureToggleButton(frame)
  if toggleButton then
    UpdateToggleButtonVisual()
    return toggleButton
  end

  local btn = CreateFrame("Button", "BagExplorerToggleButton", frame)
  btn:SetSize(22, 18)
  btn:SetFrameLevel(frame:GetFrameLevel() + 10)
  btn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -28, -4)
  btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

  local bg = btn:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(btn)
  bg:SetColorTexture(0.08, 0.08, 0.10, 0.75)

  local border = btn:CreateTexture(nil, "BORDER")
  border:SetPoint("TOPLEFT", btn, "TOPLEFT", -1, 1)
  border:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 1, -1)
  border:SetColorTexture(0.45, 0.40, 0.25, 0.85)

  local hl = btn:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(btn)
  hl:SetColorTexture(1, 1, 1, 0.18)

  local text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  text:SetPoint("CENTER", btn, "CENTER", 0, 0)
  btn.label = text

  btn:SetScript("OnClick", function(_, mouseButton)
    local db = ns:GetDB()
    if mouseButton == "RightButton" then
      db.showLabels = not db.showLabels
      ns:Print(ns.L.categoryLabels, db.showLabels and ("|cff00ff00" .. ns.L.labelsOn .. "|r") or ("|cffff4444" .. ns.L.labelsOff .. "|r"))
      ns:RefreshBagLayout()
    else
      db.enabled = not db.enabled
      ns:Print(ns.L.organization, db.enabled and ("|cff00ff00" .. ns.L.organizationOn .. "|r") or ("|cffff4444" .. ns.L.organizationOff .. "|r"))
      ns:RefreshBagLayout(true)
    end
    UpdateToggleButtonVisual()
    if GameTooltip:IsOwned(btn) then
      btn:GetScript("OnEnter")(btn)
    end
  end)

  btn:SetScript("OnEnter", function(self)
    local db = ns:GetDB()
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("|cff00ccffBagExplorer|r")
    GameTooltip:AddLine(ns.L.status .. (db.enabled and ("|cff00ff00" .. ns.L.organized .. "|r") or ("|cffff4444" .. ns.L.wowDefault .. "|r")), 1, 1, 1)
    GameTooltip:AddLine(ns.L.labels .. (db.showLabels and ("|cff00ff00" .. ns.L.visible .. "|r") or ("|cff888888" .. ns.L.hidden .. "|r")), 1, 1, 1)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(ns.L.leftClick, 0.8, 0.8, 0.8)
    GameTooltip:AddLine(ns.L.rightClick, 0.8, 0.8, 0.8)
    GameTooltip:AddLine(ns.L.commands, 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

  toggleButton = btn
  UpdateToggleButtonVisual()
  return btn
end

local function AcquireLabel(parent)
  activeLabels = activeLabels + 1
  local entry = labelPool[activeLabels]
  if not entry then
    local hit = CreateFrame("Frame", nil, parent)
    hit:EnableMouse(true)
    local fs = hit:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetAllPoints(hit)
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("BOTTOM")
    fs:SetWordWrap(false)

    hit:SetScript("OnEnter", function(self)
      if self.catFullLabel then
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:SetText(self.catFullLabel, 1, 0.82, 0.1)
        if self.catCount then
          GameTooltip:AddLine(string.format("%d %s", self.catCount, self.catCount == 1 and ns.L.item or ns.L.items), 0.85, 0.85, 0.85)
        end
        GameTooltip:Show()
      end
    end)
    hit:SetScript("OnLeave", function() GameTooltip:Hide() end)

    entry = { frame = hit, text = fs }
    labelPool[activeLabels] = entry
  end
  entry.frame:Show()
  return entry
end

local function HideAllPoolItems()
  for i = activeLabels + 1, #labelPool do
    labelPool[i].frame:Hide()
  end
end

local function ClearOverlay()
  activeLabels = 0
  HideAllPoolItems()
  if overlayFrame then
    overlayFrame:Hide()
  end
end

local function SortBucketItems(catKey, items)
  table.sort(items, function(a, b)
    if catKey == "empty" then
      if a.bagID ~= b.bagID then return a.bagID < b.bagID end
      return a.slotID < b.slotID
    end

    if catKey == "equip_set" then
      local sa = a.meta.setName or ""
      local sb = b.meta.setName or ""
      if sa ~= sb then return sa < sb end
      if a.meta.itemLevel ~= b.meta.itemLevel then return a.meta.itemLevel > b.meta.itemLevel end
    elseif catKey == "weapons" or catKey == "armor" or catKey == "accessories" then
      if a.meta.quality ~= b.meta.quality then return a.meta.quality > b.meta.quality end
      if a.meta.itemLevel ~= b.meta.itemLevel then return a.meta.itemLevel > b.meta.itemLevel end
    else
      if a.meta.quality ~= b.meta.quality then return a.meta.quality > b.meta.quality end
    end

    local na = a.meta.name or ""
    local nb = b.meta.name or ""
    if na ~= nb then return na < nb end
    if (a.itemID or 0) ~= (b.itemID or 0) then return (a.itemID or 0) < (b.itemID or 0) end
    if (a.stackCount or 0) ~= (b.stackCount or 0) then return (a.stackCount or 0) > (b.stackCount or 0) end
    if a.bagID ~= b.bagID then return a.bagID < b.bagID end
    return a.slotID < b.slotID
  end)
end

local function RestoreCompactHidden(buttons)
  for _, btn in ipairs(buttons) do
    if compactHiddenButtons[btn] then
      compactHiddenButtons[btn] = nil
      btn:Show()
    end
  end
end

local function ApplyBagExplorerLayout()
  local frame = GetCombinedFrame()
  if not frame or not frame:IsShown() then return end

  EnsureToggleButton(frame)

  local db = ns:GetDB()
  if not db.enabled then
    ClearOverlay()
    local nativeButtons = CollectValidButtons(frame, false)
    ClearRequirementHighlights(nativeButtons)
    RestoreCompactHidden(nativeButtons)
    HideReagentButtons()
    return
  end

  if isLayingOut then return end
  isLayingOut = true

  local ok, err = pcall(function()
    local buttons = CollectValidButtons(frame, true)
    if #buttons == 0 then
      ClearOverlay()
      return
    end

    RestoreCompactHidden(buttons)

    local metrics = blizzMetrics or {
      leftMargin = 14,
      rightMargin = 12,
      topOffset = 68,
      bottomOffset = 38,
      btnW = 37,
      btnH = 37,
      blizzContentWidth = 10 * 37 + 9 * 5,
      minFrameWidth = 442,
    }

    local btnW = metrics.btnW
    local btnH = metrics.btnH
    local itemGap = db.itemGap or 5
    local catGap = itemGap

    local contentWidth
    if db.columns and db.columns > 0 then
      contentWidth = db.columns * btnW + (db.columns - 1) * itemGap
    else
      contentWidth = metrics.blizzContentWidth
    end
    contentWidth = math.max(contentWidth, btnW * 6)

    -- Classifica todos os slots ativos
    local setLookup = ns:BuildEquipmentSetLookup()
    local buckets = {}
    for _, cat in ipairs(ns.CATEGORIES) do
      buckets[cat.key] = {}
    end

    local emptyByFamily = {}
    for _, btn in ipairs(buttons) do
      local bagID = btn.GetBagID and btn:GetBagID() or (btn:GetParent() and btn:GetParent():GetID()) or 0
      local slotID = btn:GetID()
      local info = ns.GetContainerItemInfo(bagID, slotID)
      local requirementUnmet = info and ns.IsItemRequirementUnmet
        and ns.IsItemRequirementUnmet(bagID, slotID, info) or false
      SetRequirementHighlight(btn, requirementUnmet)
      local catKey, meta = ns:ClassifyBagSlot(bagID, slotID, info, setLookup)

      local entry = {
        button = btn,
        bagID = bagID,
        slotID = slotID,
        itemID = info and info.itemID or nil,
        stackCount = info and info.stackCount or 0,
        catKey = catKey,
        meta = meta,
      }

      if catKey == "empty" and db.compactEmpty and bagID ~= GetReagentBagID() then
        local bagFamily = 0
        if C_Container and C_Container.GetContainerNumFreeSlots then
          local _, fam = C_Container.GetContainerNumFreeSlots(bagID)
          bagFamily = fam or 0
        elseif GetContainerNumFreeSlots then
          local _, fam = GetContainerNumFreeSlots(bagID)
          bagFamily = fam or 0
        end
        if not emptyByFamily[bagFamily] then
          emptyByFamily[bagFamily] = true
          table.insert(buckets["empty"], entry)
        else
          compactHiddenButtons[btn] = true
          btn:Hide()
        end
      else
        table.insert(buckets[catKey] or buckets["misc"], entry)
      end
    end

    -- Ordena itens dentro de cada categoria e prepara fila ordenada
    local pending = {}
    for _, cat in ipairs(ns.CATEGORIES) do
      local items = buckets[cat.key]
      if items and #items > 0 then
        SortBucketItems(cat.key, items)
        local n = #items
        table.insert(pending, {
          cat = cat,
          items = items,
          fullWidth = n * btnW + (n - 1) * itemGap,
        })
      end
    end

    -- Empacotamento em linhas:
    -- 1) No espaço restante da linha atual, encaixa apenas categorias que caibam por inteiro até o final.
    -- 2) Se nenhuma categoria restante couber por inteiro na linha, quebra para a linha de baixo.
    -- 3) Se uma categoria tiver mais itens do que a largura de uma linha, ela quebra normalmente para baixo.
    local rows = { { segments = {}, usedWidth = 0, hasNewCategory = false } }
    local currentRow = rows[1]

    while #pending > 0 do
      local chosenIndex = nil

      if #currentRow.segments == 0 then
        chosenIndex = 1
      else
        local remW = contentWidth - currentRow.usedWidth
        for i = 1, #pending do
          local cand = pending[i]
          local skipForBottom = (i > 1) and (cand.cat.key == "empty" or cand.cat.key == "junk")
          if not skipForBottom and (catGap + cand.fullWidth) <= (remW + 0.5) then
            chosenIndex = i
            break
          end
        end

        if not chosenIndex then
          currentRow = { segments = {}, usedWidth = 0, hasNewCategory = false }
          table.insert(rows, currentRow)
          chosenIndex = 1
        end
      end

      local picked = table.remove(pending, chosenIndex)
      local cat = picked.cat
      local items = picked.items

      local needGap = (#currentRow.segments > 0) and catGap or 0
      local seg = {
        category = cat,
        totalCount = #items,
        isStart = true,
        startX = currentRow.usedWidth + needGap,
        hasPrevOnRow = (#currentRow.segments > 0),
        items = {},
      }
      currentRow.hasNewCategory = true
      currentRow.usedWidth = seg.startX
      table.insert(currentRow.segments, seg)

      for _, item in ipairs(items) do
        local itemNeed = (#seg.items > 0) and itemGap or 0
        if currentRow.usedWidth + itemNeed + btnW > contentWidth + 0.5 then
          currentRow = { segments = {}, usedWidth = 0, hasNewCategory = false }
          table.insert(rows, currentRow)
          seg = {
            category = cat,
            totalCount = #items,
            isStart = false,
            startX = 0,
            hasPrevOnRow = false,
            items = {},
          }
          table.insert(currentRow.segments, seg)
          itemNeed = 0
        end

        local x = currentRow.usedWidth + itemNeed
        table.insert(seg.items, { entry = item, x = x })
        currentRow.usedWidth = x + btnW
      end
    end

    -- Posicionamento final dos botões e títulos
    local overlay = EnsureOverlay(frame)
    overlay:Show()
    activeLabels = 0

    local showLabels = db.showLabels ~= false
    local labelH = 13
    local y = 0

    for rIndex, row in ipairs(rows) do
      if #row.segments > 0 then
        if rIndex > 1 then
          y = y + itemGap
        end

        local btnY = y
        if showLabels and row.hasNewCategory then
          btnY = y + labelH
        end

        for sIndex, seg in ipairs(row.segments) do
          -- Rótulo discreto acima do início de cada categoria na linha
          if showLabels and seg.isStart then
            local lbl = AcquireLabel(overlay)
            lbl.frame:ClearAllPoints()
            local nextSeg = row.segments[sIndex + 1]
            local maxLblW = nextSeg and (nextSeg.startX - seg.startX - catGap + 2) or (contentWidth - seg.startX)
            maxLblW = math.max(btnW, maxLblW)

            lbl.frame:SetSize(maxLblW, labelH)
            lbl.frame:SetPoint("TOPLEFT", frame, "TOPLEFT", metrics.leftMargin + seg.startX, -(metrics.topOffset + y - 1))

            local c = seg.category.color or { 1, 0.82, 0.2 }
            lbl.text:SetTextColor(c[1], c[2], c[3], 0.95)
            lbl.text:SetText(seg.category.label)
            lbl.frame.catFullLabel = seg.category.fullLabel or seg.category.label
            lbl.frame.catCount = seg.totalCount
          end

          -- Posiciona os botões da Blizzard mantendo 100% do comportamento nativo
          for _, placed in ipairs(seg.items) do
            local btn = placed.entry.button
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", frame, "TOPLEFT", metrics.leftMargin + placed.x, -(metrics.topOffset + btnY))
            btn:Show()
          end
        end

        y = btnY + btnH
      end
    end

    HideAllPoolItems()

    local finalW = math.max(metrics.minFrameWidth, metrics.leftMargin + contentWidth + metrics.rightMargin)
    local bottomOffset = math.max(metrics.bottomOffset, GetWatchedCurrencyFooterHeight(frame))
    local finalH = metrics.topOffset + y + bottomOffset
    if not InCombatLockdown() or not frame:IsProtected() then
      frame:SetSize(finalW, finalH)
      hasModifiedFrame = true
    else
      pendingCombatRefresh = true
    end

  end)

  isLayingOut = false
  if not ok and err then
    -- Falha silenciosa segura para não travar a interface de bolsas
    ns:Print(ns.L.layoutWarning, tostring(err))
  end
end

local function RefreshNativeBagMetrics(frame)
  if not frame or not frame:IsShown() or isLayingOut then return end
  if InCombatLockdown and InCombatLockdown() then
    pendingCombatRefresh = true
    return
  end

  isLayingOut = true
  local ok = pcall(function()
    if frame.UpdateFrameSize then frame:UpdateFrameSize() end
    if frame.UpdateItems then frame:UpdateItems() end
    if frame.UpdateItemLayout then frame:UpdateItemLayout() end
  end)
  isLayingOut = false

  if ok then
    blizzMetrics = nil
    CaptureBlizzardMetrics(frame, true)
    ApplyBagExplorerLayout()
  end
end

local function IsInventoryBagID(bagID)
  if bagID == nil then return false end
  for _, inventoryBagID in ipairs(ns:GetBagIDs()) do
    if inventoryBagID == bagID then return true end
  end
  return false
end

local function ScheduleNativeBagMetricsRefresh(frame)
  if pendingBagRefreshTimer and pendingBagRefreshTimer.Cancel then
    pendingBagRefreshTimer:Cancel()
  end
  pendingBagRefreshTimer = C_Timer.NewTimer(0.1, function()
    pendingBagRefreshTimer = nil
    if frame and frame:IsShown() then RefreshNativeBagMetrics(frame) end
  end)
end

local function ScheduleInventorySettledRefresh(frame)
  if not frame or not frame:IsShown() then return end
  C_Timer.After(0.25, function()
    if frame:IsShown() then RefreshNativeBagMetrics(frame) end
  end)
  C_Timer.After(0.75, function()
    if frame:IsShown() then RefreshNativeBagMetrics(frame) end
  end)
end

function ns:RefreshBagLayout(restoreBlizzardIfDisabled)
  local frame = GetCombinedFrame()
  if not frame then return end
  UpdateToggleButtonVisual()

  local db = ns:GetDB()
  if not db.enabled then
    ClearOverlay()
    local nativeButtons = CollectValidButtons(frame, false)
    ClearRequirementHighlights(nativeButtons)
    RestoreCompactHidden(nativeButtons)
    HideReagentButtons()
    if restoreBlizzardIfDisabled and hasModifiedFrame and frame:IsShown() then
      hasModifiedFrame = false
      if frame.UpdateFrameSize then frame:UpdateFrameSize() end
      if frame.UpdateItems then frame:UpdateItems() end
    end
    return
  end

  if frame:IsShown() then
    ApplyBagExplorerLayout()
  end
end

function ns:InitBagLayout()
  local frame = GetCombinedFrame()
  if not frame then return end

  local function HookMethod(obj, methodName, fn)
    if obj and type(obj[methodName]) == "function" then
      hooksecurefunc(obj, methodName, fn)
    end
  end

  local function OnBlizzardGeometryUpdate()
    if isLayingOut then return end
    CaptureBlizzardMetrics(frame, false)
    ApplyBagExplorerLayout()
  end

  -- Após o cliente ajustar o tamanho/âncoras, recaptura a geometria nativa,
  -- inclusive quando a faixa de moedas acompanhadas muda de altura.
  if type(UpdateContainerFrameAnchors) == "function" then
    hooksecurefunc("UpdateContainerFrameAnchors", function()
      if isLayingOut then return end
      C_Timer.After(0, function()
        if frame:IsShown() then
          RefreshNativeBagMetrics(frame)
        end
      end)
    end)
  end

  HookMethod(frame, "UpdateFrameSize", OnBlizzardGeometryUpdate)
  HookMethod(frame, "UpdateItemLayout", OnBlizzardGeometryUpdate)
  HookMethod(frame, "Layout", OnBlizzardGeometryUpdate)
  HookMethod(frame, "UpdateAddSlots", OnBlizzardGeometryUpdate)
  HookMethod(frame, "UpdateItems", function()
    if isLayingOut then return end
    ApplyBagExplorerLayout()
  end)

  local reagent = GetReagentFrame()
  if reagent and reagent.HookScript then
    reagent:HookScript("OnShow", function()
      C_Timer.After(0, function()
        CloseSeparateReagentFrame(frame)
      end)
    end)
  end

  local hiddenThisFrame = false
  local function OnCombinedHide()
    hiddenThisFrame = true
    C_Timer.After(0, function() hiddenThisFrame = false end)
    HideReagentButtons()
  end

  local function DeferredBagSweep()
    if frame:IsShown() then CloseSeparateReagentFrame(frame) end
    C_Timer.After(0, function()
      if frame:IsShown() then RefreshNativeBagMetrics(frame) end
    end)
  end

  if hooksecurefunc then
    for _, functionName in ipairs({ "OpenBag", "ToggleBag", "OpenAllBags", "ToggleAllBags", "OpenBackpack", "ToggleBackpack" }) do
      if type(_G[functionName]) == "function" then
        hooksecurefunc(functionName, DeferredBagSweep)
      end
    end
    if type(ToggleAllBags) == "function" and type(CloseBackpack) == "function" and type(CloseBag) == "function" then
      hooksecurefunc("ToggleAllBags", function()
        if hiddenThisFrame and frame:IsShown() and ns:GetDB().enabled then
          CloseBackpack()
          CloseBag(GetReagentBagID())
        end
      end)
    end
  end

  -- A busca continua sendo a caixa nativa do WoW; apenas reposicionamos os
  -- slots depois que o filtro nativo termina de atualizar os itens.
  local hookedSearchBoxes = setmetatable({}, { __mode = "k" })
  local function HookSearchBox(searchBox)
    if not searchBox or hookedSearchBoxes[searchBox] then return end
    hookedSearchBoxes[searchBox] = true
    searchBox:HookScript("OnTextChanged", function()
      C_Timer.After(0, function()
        if frame:IsShown() and not isLayingOut then
          ApplyBagExplorerLayout()
        end
      end)
    end)
  end
  HookSearchBox(frame.SearchBox)
  HookSearchBox(frame.searchBox)

  frame:HookScript("OnShow", function()
    pendingReagentClose = false
    ApplyBagExplorerLayout()
    C_Timer.After(0, function() RefreshNativeBagMetrics(frame) end)
  end)

  frame:HookScript("OnHide", function()
    HideReagentButtons()
  end)

  frame:HookScript("OnHide", OnCombinedHide)

  local function OnWatchedCurrenciesUpdated()
    if not frame:IsShown() then return end
    C_Timer.After(0, function() RefreshNativeBagMetrics(frame) end)
  end

  if BackpackTokenFrame then
    HookMethod(BackpackTokenFrame, "Update", OnWatchedCurrenciesUpdated)
  end
  if type(BackpackTokenFrame_Update) == "function" then
    hooksecurefunc("BackpackTokenFrame_Update", OnWatchedCurrenciesUpdated)
  end

  local events = CreateFrame("Frame")
  events:RegisterEvent("BAG_UPDATE")
  events:RegisterEvent("BAG_UPDATE_DELAYED")
  events:RegisterEvent("BAG_UPDATE_COOLDOWN")
  events:RegisterEvent("ITEM_LOCK_CHANGED")
  events:RegisterEvent("INVENTORY_SEARCH_UPDATE")
  events:RegisterEvent("BAG_NEW_ITEMS_UPDATED")
  events:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
  events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
  events:RegisterEvent("EQUIPMENT_SETS_CHANGED")
  events:RegisterEvent("QUEST_LOG_UPDATE")
  events:RegisterEvent("PLAYER_LEVEL_UP")
  events:RegisterEvent("SKILL_LINES_CHANGED")
  events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
  events:RegisterEvent("PLAYER_REGEN_ENABLED")
  events:RegisterEvent("TOKEN_STATUS_UPDATE")
  events:RegisterEvent("PLAYER_MONEY")
  for _, optionalEvent in ipairs({
    "ITEM_PUSH",
    "MERCHANT_UPDATE",
    "MERCHANT_CLOSED",
    "AUCTION_HOUSE_PURCHASE_COMPLETED",
    "COMMODITY_PURCHASE_SUCCEEDED",
  }) do
    pcall(events.RegisterEvent, events, optionalEvent)
  end
  events:SetScript("OnEvent", function(_, event, arg1)
    if event == "PLAYER_REGEN_ENABLED" then
      if pendingCombatRefresh then
        pendingCombatRefresh = false
      end
      if pendingReagentClose then
        pendingReagentClose = false
        CloseSeparateReagentFrame(frame)
      end
      if frame:IsShown() then RefreshNativeBagMetrics(frame) end
    elseif event == "GET_ITEM_INFO_RECEIVED" then
      if frame:IsShown() and not pendingItemInfoTimer then
        pendingItemInfoTimer = C_Timer.NewTimer(0.05, function()
          pendingItemInfoTimer = nil
          if frame:IsShown() then
            ApplyBagExplorerLayout()
          end
        end)
      end
    elseif event == "BAG_UPDATE" then
      if frame:IsShown() and IsInventoryBagID(arg1) then
        pendingInventoryBagUpdate = true
        ScheduleNativeBagMetricsRefresh(frame)
      end
    elseif event == "BAG_UPDATE_DELAYED" then
      if pendingInventoryBagUpdate then
        pendingInventoryBagUpdate = false
        if frame:IsShown() then ScheduleNativeBagMetricsRefresh(frame) end
      end
    elseif event == "ITEM_PUSH" or event == "MERCHANT_UPDATE"
        or event == "MERCHANT_CLOSED" or event == "PLAYER_MONEY" then
      if frame:IsShown() then
        ScheduleNativeBagMetricsRefresh(frame)
        ScheduleInventorySettledRefresh(frame)
      end
    elseif event == "AUCTION_HOUSE_PURCHASE_COMPLETED" or event == "COMMODITY_PURCHASE_SUCCEEDED" then
      if frame:IsShown() then
        ScheduleNativeBagMetricsRefresh(frame)
        ScheduleInventorySettledRefresh(frame)
      end
    elseif event == "CURRENCY_DISPLAY_UPDATE" or event == "PLAYER_EQUIPMENT_CHANGED" then
      if frame:IsShown() then RefreshNativeBagMetrics(frame) end
    else
      if frame:IsShown() then
        ApplyBagExplorerLayout()
      end
    end
  end)

  if frame:IsShown() then
    CaptureBlizzardMetrics(frame, true)
    ApplyBagExplorerLayout()
    C_Timer.After(0, function() RefreshNativeBagMetrics(frame) end)
  end
end
