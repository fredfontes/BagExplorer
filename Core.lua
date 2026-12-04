local ADDON_NAME, ns = ...
_G.BagExplorer = ns

local PREFIX = "|cff00ccffBagExplorer:|r "

ns.DEFAULTS = {
  enabled = true,
  showLabels = true,
  columns = 0, -- 0 = respeita a largura padrão do WoW
  itemGap = 5, -- espaçamento padrão do WoW entre itens e categorias
  compactEmpty = false,
  autoScanAH = true,
  scanQuiet = false,
  showBankTooltip = true,
  showAHTooltip = true,
  showCategoryTooltip = false,
  chars = {},
  ahPrices = {},
}

local function ApplyDefaults(dst, src)
  for k, v in pairs(src) do
    if dst[k] == nil then
      if type(v) == "table" then
        dst[k] = {}
        ApplyDefaults(dst[k], v)
      else
        dst[k] = v
      end
    elseif type(v) == "table" and type(dst[k]) == "table" then
      ApplyDefaults(dst[k], v)
    end
  end
end

function ns:Print(msg, ...)
  if select("#", ...) > 0 then
    msg = string.format(msg, ...)
  end
  DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. tostring(msg))
end

function ns:GetDB()
  if not BagExplorerDB then
    BagExplorerDB = {}
    ApplyDefaults(BagExplorerDB, ns.DEFAULTS)
  end
  return BagExplorerDB
end

function ns:GetPlayerKey()
  local name = UnitName("player") or "Unknown"
  local realm = GetNormalizedRealmName and GetNormalizedRealmName() or GetRealmName() or "Unknown"
  return name .. "-" .. realm
end

function ns:GetCharDB()
  local db = self:GetDB()
  local key = self:GetPlayerKey()
  if not db.chars[key] then
    db.chars[key] = {
      bankCounts = {},
      bankLastSeen = nil,
    }
  end
  return db.chars[key]
end

function ns:GetAHKey()
  local realm = GetNormalizedRealmName and GetNormalizedRealmName() or GetRealmName() or "Unknown"
  local faction = UnitFactionGroup("player") or "Neutral"
  return realm .. "-" .. faction
end

function ns:GetAHPricesDB()
  local db = self:GetDB()
  local key = self:GetAHKey()
  if not db.ahPrices[key] then
    db.ahPrices[key] = {}
  end
  return db.ahPrices[key]
end

function ns:FormatAge(ts)
  if not ts then return "" end
  local diff = math.max(0, time() - ts)
  if diff < 60 then
    return "agora"
  elseif diff < 3600 then
    return string.format("%dm", math.floor(diff / 60))
  elseif diff < 86400 then
    return string.format("%dh", math.floor(diff / 3600))
  else
    return string.format("%dd", math.floor(diff / 86400))
  end
end

function ns:FormatMoney(copper)
  if not copper or copper <= 0 then return "" end
  copper = math.floor(copper)
  if GetCoinTextureString then
    return GetCoinTextureString(copper)
  end
  local gold = math.floor(copper / 10000)
  local silver = math.floor((copper % 10000) / 100)
  local cop = copper % 100
  local parts = {}
  if gold > 0 then table.insert(parts, gold .. "g") end
  if silver > 0 or gold > 0 then table.insert(parts, silver .. "s") end
  table.insert(parts, cop .. "c")
  return table.concat(parts, " ")
end

-- Wrappers de compatibilidade para APIs de container e item (16001 / Classic / Retail)
function ns.GetContainerNumSlots(bagID)
  if C_Container and C_Container.GetContainerNumSlots then
    return C_Container.GetContainerNumSlots(bagID) or 0
  elseif GetContainerNumSlots then
    return GetContainerNumSlots(bagID) or 0
  end
  return 0
end

function ns.GetContainerItemInfo(bagID, slotID)
  if C_Container and C_Container.GetContainerItemInfo then
    return C_Container.GetContainerItemInfo(bagID, slotID)
  elseif GetContainerItemInfo then
    local icon, itemCount, locked, quality, readable, lootable, itemLink, isFiltered, noValue, itemID, isBound = GetContainerItemInfo(bagID, slotID)
    if not itemID and not itemLink then return nil end
    return {
      iconFileID = icon,
      stackCount = itemCount,
      isLocked = locked,
      quality = quality,
      isReadable = readable,
      hasLoot = lootable,
      hyperlink = itemLink,
      isFiltered = isFiltered,
      hasNoValue = noValue,
      itemID = itemID,
      isBound = isBound,
    }
  end
  return nil
end

function ns.GetContainerItemQuestInfo(bagID, slotID)
  if C_Container and C_Container.GetContainerItemQuestInfo then
    return C_Container.GetContainerItemQuestInfo(bagID, slotID)
  elseif GetContainerItemQuestInfo then
    local isQuestItem, questID, isActive = GetContainerItemQuestInfo(bagID, slotID)
    return {
      isQuestItem = isQuestItem,
      questID = questID,
      isActive = isActive,
    }
  end
  return nil
end

function ns.GetItemInfoInstant(item)
  if C_Item and C_Item.GetItemInfoInstant then
    return C_Item.GetItemInfoInstant(item)
  elseif GetItemInfoInstant then
    return GetItemInfoInstant(item)
  end
end

function ns.GetItemInfo(item)
  if C_Item and C_Item.GetItemInfo then
    return C_Item.GetItemInfo(item)
  elseif GetItemInfo then
    return GetItemInfo(item)
  end
end

-- Usa a cor nativa das linhas do tooltip: ao contrário de IsUsableItem,
-- isso também detecta requisitos de profissão que a API pode não reportar.
local function IsRequirementColorRed(color)
  return color and color.r and color.g and color.b
    and color.r >= 0.85 and color.g <= 0.25 and color.b <= 0.25
end

function ns.IsItemRequirementUnmet(bagID, slotID, containerInfo)
  local itemInfo = containerInfo or ns.GetContainerItemInfo(bagID, slotID)
  if not itemInfo or (not itemInfo.itemID and not itemInfo.hyperlink) then return false end
  if not C_TooltipInfo or type(C_TooltipInfo.GetBagItem) ~= "function" then return false end

  local ok, tooltip = pcall(C_TooltipInfo.GetBagItem, bagID, slotID)
  if not ok or not tooltip or type(tooltip.lines) ~= "table" then return false end

  for _, line in ipairs(tooltip.lines) do
    if IsRequirementColorRed(line.leftColor) or IsRequirementColorRed(line.rightColor) then
      return true
    end
  end
  return false
end

function ns.IsBagSlotBound(bagID, slotID, containerInfo)
  if containerInfo and containerInfo.isBound then
    return true
  end
  if ItemLocation and C_Item and C_Item.IsBound then
    local loc = ItemLocation:CreateFromBagAndSlot(bagID, slotID)
    if loc and loc:IsValid() then
      local ok, bound = pcall(C_Item.IsBound, loc)
      if ok and bound then return true end
    end
  end
  return false
end

function ns.IsCombinedBagsEnabled()
  if C_CVar and C_CVar.GetCVarBool then
    return C_CVar.GetCVarBool("combinedBags")
  elseif GetCVarBool then
    return GetCVarBool("combinedBags")
  end
  return true
end

function ns.SetCombinedBagsEnabled(enabled)
  local val = enabled and "1" or "0"
  if C_CVar and C_CVar.SetCVar then
    C_CVar.SetCVar("combinedBags", val)
  elseif SetCVar then
    SetCVar("combinedBags", val)
  end
end

function ns:GetBagIDs()
  local bags = {}
  local seen = {}
  local maxBag = NUM_BAG_SLOTS or 4
  for b = 0, maxBag do
    table.insert(bags, b)
    seen[b] = true
  end

  local function AddExtraBag(bagID)
    if bagID ~= nil and not seen[bagID] and self.GetContainerNumSlots(bagID) > 0 then
      table.insert(bags, bagID)
      seen[bagID] = true
    end
  end

  -- Aceita as bolsas adicionais existentes em cada variante do cliente.
  if Enum and Enum.BagIndex then
    AddExtraBag(Enum.BagIndex.ReagentBag)
    AddExtraBag(Enum.BagIndex.Keyring)
    AddExtraBag(Enum.BagIndex.KeyRing)
  end
  return bags
end

local function PrintHelp()
  local db = ns:GetDB()
  ns:Print("Comandos disponíveis (/be ou /bagexplorer):")
  print("  |cffFFD100/be toggle|r - Liga/desliga a organização (" .. (db.enabled and "|cff00ff00ON|r" or "|cffff4444OFF|r") .. ")")
  print("  |cffFFD100/be labels|r - Mostra/oculta títulos das categorias (" .. (db.showLabels and "|cff00ff00ON|r" or "|cffff4444OFF|r") .. ")")
  print("  |cffFFD100/be cols <auto|8..18>|r - Largura em colunas (atual: " .. (db.columns == 0 and "auto" or tostring(db.columns)) .. ")")
  print("  |cffFFD100/be gap <3..12>|r - Espaçamento entre itens e categorias (atual: " .. tostring(db.itemGap) .. ")")
  print("  |cffFFD100/be compact|r - Compacta espaços vazios (" .. (db.compactEmpty and "|cff00ff00ON|r" or "|cffff4444OFF|r") .. ")")
  print("  |cffFFD100/be ah|r - Auto-scan rápido ao abrir a AH (" .. (db.autoScanAH and "|cff00ff00ON|r" or "|cffff4444OFF|r") .. ")")
  print("  |cffFFD100/be scan|r - Executa scan rápido da bolsa na AH agora")
  print("  |cffFFD100/be quiet|r - Silencia mensagens de scan no chat (" .. (db.scanQuiet and "|cff00ff00ON|r" or "|cffff4444OFF|r") .. ")")
  print("  |cffFFD100/be combine|r - Ativa a bolsa unificada padrão do WoW")
  print("  |cffFFD100/be reset|r - Restaura opções padrão (mantém dados de banco/AH)")
end

SLASH_BAGEXPLORER1 = "/bagexplorer"
SLASH_BAGEXPLORER2 = "/be"
SlashCmdList["BAGEXPLORER"] = function(msg)
  local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  arg = (arg or ""):lower()
  local db = ns:GetDB()

  if cmd == "" or cmd == "help" then
    PrintHelp()
  elseif cmd == "toggle" or cmd == "on" or cmd == "off" then
    if cmd == "on" then
      db.enabled = true
    elseif cmd == "off" then
      db.enabled = false
    else
      db.enabled = not db.enabled
    end
    ns:Print("Organização %s.", db.enabled and "|cff00ff00ativada|r" or "|cffff4444desativada|r")
    if ns.RefreshBagLayout then ns:RefreshBagLayout(true) end
  elseif cmd == "labels" or cmd == "label" then
    db.showLabels = not db.showLabels
    ns:Print("Títulos de categoria %s.", db.showLabels and "|cff00ff00ativados|r" or "|cffff4444ocultos|r")
    if ns.RefreshBagLayout then ns:RefreshBagLayout() end
  elseif cmd == "cols" or cmd == "col" or cmd == "columns" then
    if arg == "auto" or arg == "0" then
      db.columns = 0
      ns:Print("Largura configurada para padrão automático do WoW.")
      if ns.RefreshBagLayout then ns:RefreshBagLayout() end
    else
      local n = tonumber(arg)
      if n and n >= 8 and n <= 20 then
        db.columns = math.floor(n)
        ns:Print("Largura configurada para %d colunas.", db.columns)
        if ns.RefreshBagLayout then ns:RefreshBagLayout() end
      else
        ns:Print("Uso: /be cols <auto|8..20>")
      end
    end
  elseif cmd == "gap" then
    local n = tonumber(arg)
    if n and n >= 2 and n <= 14 then
      db.itemGap = math.floor(n)
      ns:Print("Espaçamento entre itens e categorias: %dpx.", db.itemGap)
      if ns.RefreshBagLayout then ns:RefreshBagLayout() end
    else
      ns:Print("Uso: /be gap <2..14>")
    end
  elseif cmd == "compact" then
    db.compactEmpty = not db.compactEmpty
    ns:Print("Modo compacto de espaços vazios %s.", db.compactEmpty and "|cff00ff00ativado|r" or "|cffff4444desativado|r")
    if ns.RefreshBagLayout then ns:RefreshBagLayout() end
  elseif cmd == "ah" then
    db.autoScanAH = not db.autoScanAH
    ns:Print("Scan automático ao abrir a AH %s.", db.autoScanAH and "|cff00ff00ativado|r" or "|cffff4444desativado|r")
  elseif cmd == "scan" then
    if ns.StartQuickAHScan then
      ns:StartQuickAHScan(true)
    end
  elseif cmd == "quiet" then
    db.scanQuiet = not db.scanQuiet
    ns:Print("Mensagens de scan da AH %s.", db.scanQuiet and "|cffff4444silenciadas|r" or "|cff00ff00visíveis|r")
  elseif cmd == "combine" then
    ns.SetCombinedBagsEnabled(true)
    ns:Print("Bolsa unificada do WoW ativada. Se ela estiver aberta, reabra a bolsa.")
  elseif cmd == "reset" then
    local chars = db.chars
    local ahPrices = db.ahPrices
    BagExplorerDB = {}
    ApplyDefaults(BagExplorerDB, ns.DEFAULTS)
    BagExplorerDB.chars = chars or {}
    BagExplorerDB.ahPrices = ahPrices or {}
    ns:Print("Opções restauradas para o padrão.")
    if ns.RefreshBagLayout then ns:RefreshBagLayout(true) end
  else
    PrintHelp()
  end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
    BagExplorerDB = BagExplorerDB or {}
    ApplyDefaults(BagExplorerDB, ns.DEFAULTS)
    ns:GetCharDB()
    ns:GetAHPricesDB()
  elseif event == "PLAYER_LOGIN" then
    if ns.InitBagLayout then ns:InitBagLayout() end
    if ns.InitBankTracker then ns:InitBankTracker() end
    if ns.InitAuctionScanner then ns:InitAuctionScanner() end
    if ns.InitTooltips then ns:InitTooltips() end

    if ContainerFrameCombinedBags and not ns.IsCombinedBagsEnabled() then
      ns:Print("A bolsa unificada padrão está desativada. Use |cffFFD100/be combine|r ou ative 'Combinar Bolsas' nas opções do jogo.")
    end
  end
end)
