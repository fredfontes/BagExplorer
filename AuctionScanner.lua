local _, ns = ...

local ahOpen = false
local scanQueue = {}
local scanActive = false
local scanTotal = 0
local scanDone = 0
local waitingItem = nil
local waitingSince = 0
local scanTicker = nil

local function UseModernAH()
  return AuctionHouseFrame ~= nil and C_AuctionHouse and type(C_AuctionHouse.SendSearchQuery) == "function"
end

local function UseLegacyAH()
  return type(QueryAuctionItems) == "function" and type(GetNumAuctionItems) == "function"
end

local function SavePrice(itemID, minUnitPrice, wasExactEmpty)
  if not itemID then return end
  local prices = ns:GetAHPricesDB()
  local now = time()
  local entry = prices[itemID] or {}

  if minUnitPrice and minUnitPrice > 0 then
    entry.price = math.floor(minUnitPrice)
    entry.priceSeenAt = now
    entry.lastScanAt = now
    entry.empty = false
  elseif wasExactEmpty then
    entry.lastScanAt = now
    entry.empty = true
  end

  prices[itemID] = entry
end

local function StopScan(reason)
  scanActive = false
  scanQueue = {}
  waitingItem = nil
  if scanTicker then
    scanTicker:Cancel()
    scanTicker = nil
  end
  if reason and not ns:GetDB().scanQuiet then
    ns:Print(reason)
  end
end

local function CollectBagScanTargets()
  local targets = {}
  local seen = {}
  local unresolved = {}

  for _, bagID in ipairs(ns:GetBagIDs()) do
    local numSlots = ns.GetContainerNumSlots(bagID)
    for slotID = 1, numSlots do
      local info = ns.GetContainerItemInfo(bagID, slotID)
      if info and info.itemID and not seen[info.itemID] then
        local itemID = info.itemID
        local questInfo = ns.GetContainerItemQuestInfo(bagID, slotID)
        local isQuest = questInfo and (questInfo.isQuestItem or questInfo.questID)
        local isPoor = info.quality == 0
        local isBound = ns.IsBagSlotBound(bagID, slotID, info)

        if not isBound and not isQuest and not isPoor then
          seen[itemID] = true
          local name = ns.GetItemInfo(info.hyperlink or itemID)
          if name and name ~= "" then
            table.insert(targets, { itemID = itemID, name = name })
          elseif info.hyperlink then
            local linkName = info.hyperlink:match("|h%[(.-)%]|h")
            if linkName and linkName ~= "" then
              table.insert(targets, { itemID = itemID, name = linkName })
            else
              table.insert(unresolved, itemID)
            end
          else
            table.insert(unresolved, itemID)
          end
        end
      end
    end
  end

  return targets, unresolved
end

local function ResolveMissingNames(unresolved, done)
  if #unresolved == 0 or not Item or not Item.CreateFromItemID then
    done({})
    return
  end

  local resolved = {}
  local remaining = #unresolved
  local finished = false

  local function finish()
    if finished then return end
    finished = true
    done(resolved)
  end

  for _, itemID in ipairs(unresolved) do
    local ok = pcall(function()
      local item = Item:CreateFromItemID(itemID)
      item:ContinueOnItemLoad(function()
        if finished then return end
        local name = item:GetItemName()
        if name and name ~= "" then
          table.insert(resolved, { itemID = itemID, name = name })
        end
        remaining = remaining - 1
        if remaining <= 0 then finish() end
      end)
    end)
    if not ok then
      remaining = remaining - 1
      if remaining <= 0 then finish() end
    end
  end

  if not finished then
    C_Timer.After(2.0, finish)
  end
end

local function ProcessModernItemResults(itemID)
  if not (C_AuctionHouse and C_AuctionHouse.MakeItemKey) then return nil end
  local itemKey = C_AuctionHouse.MakeItemKey(itemID)
  local minPrice = nil

  if C_AuctionHouse.GetCommoditySearchResultsQuantity and C_AuctionHouse.GetCommoditySearchResultInfo then
    local qty = C_AuctionHouse.GetCommoditySearchResultsQuantity(itemID) or 0
    if qty > 0 then
      local first = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, 1)
      if first and first.unitPrice and first.unitPrice > 0 then
        minPrice = first.unitPrice
      end
    end
  end

  if not minPrice and C_AuctionHouse.GetItemSearchResultsQuantity and C_AuctionHouse.GetItemSearchResultInfo then
    local qty = C_AuctionHouse.GetItemSearchResultsQuantity(itemKey) or 0
    for i = 1, qty do
      local res = C_AuctionHouse.GetItemSearchResultInfo(itemKey, i)
      if res then
        local buyout = res.buyoutAmount
        if buyout and buyout > 0 then
          local unit = math.floor(buyout / math.max(1, res.quantity or 1))
          if not minPrice or unit < minPrice then
            minPrice = unit
          end
        end
      end
    end
  end

  return minPrice
end

local function ProcessLegacyListResults(targetItem)
  local numResults = GetNumAuctionItems("list") or 0
  local minByItemID = {}

  for i = 1, numResults do
    local name, _, count, _, _, _, _, _, _, buyoutPrice, _, _, _, _, _, _, listItemID = GetAuctionItemInfo("list", i)
    if not listItemID and GetAuctionItemLink then
      local link = GetAuctionItemLink("list", i)
      if link then
        listItemID = tonumber(link:match("item:(%d+)"))
      end
    end

    if buyoutPrice and buyoutPrice > 0 then
      local unit = math.floor(buyoutPrice / math.max(1, count or 1))
      if listItemID then
        if not minByItemID[listItemID] or unit < minByItemID[listItemID] then
          minByItemID[listItemID] = unit
        end
      elseif targetItem and name and name == targetItem.name then
        if not minByItemID[targetItem.itemID] or unit < minByItemID[targetItem.itemID] then
          minByItemID[targetItem.itemID] = unit
        end
      end
    end
  end

  -- Captura passivamente todos os itens vistos na listagem
  for id, price in pairs(minByItemID) do
    SavePrice(id, price, false)
  end

  if targetItem then
    local found = minByItemID[targetItem.itemID]
    if not found then
      SavePrice(targetItem.itemID, nil, true)
    end
  end
end

local function StepQueue()
  if not ahOpen or not scanActive then
    StopScan()
    return
  end

  -- Se o item atual expirou sem resposta (timeout 3s), avança
  if waitingItem then
    if (GetTime() - waitingSince) < 3.0 then
      return
    end
    waitingItem = nil
  end

  if #scanQueue == 0 then
    StopScan(string.format(ns.L.scanComplete, scanDone, scanDone == 1 and ns.L.scannedItem or ns.L.scannedItems))
    return
  end

  if UseModernAH() then
    if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
      return
    end
    local nextItem = table.remove(scanQueue, 1)
    waitingItem = nextItem
    waitingSince = GetTime()
    scanDone = scanDone + 1

    local itemKey = C_AuctionHouse.MakeItemKey(nextItem.itemID)
    local sorts = { { sortOrder = (Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price) or 0, reverseSort = false } }
    local ok = pcall(C_AuctionHouse.SendSearchQuery, itemKey, sorts, false)
    if not ok then
      waitingItem = nil
    end
  elseif UseLegacyAH() then
    if CanSendAuctionQuery and not CanSendAuctionQuery() then
      return
    end
    local nextItem = table.remove(scanQueue, 1)
    waitingItem = nextItem
    waitingSince = GetTime()
    scanDone = scanDone + 1

    local ok = pcall(QueryAuctionItems, nextItem.name, nil, nil, 0, nil, nil, false, true, nil)
    if not ok then
      waitingItem = nil
    end
  else
    StopScan()
  end
end

function ns:StartQuickAHScan(manual)
  if not ahOpen then
    if manual then
      ns:Print(ns.L.auctionHouseOpen)
    end
    return
  end

  if not UseModernAH() and not UseLegacyAH() then
    return
  end

  if scanActive then
    if manual then
      ns:Print(ns.L.scanInProgress, scanDone, scanTotal)
    end
    return
  end

  local targets, unresolved = CollectBagScanTargets()
  ResolveMissingNames(unresolved, function(extra)
    if not ahOpen then return end
    for _, item in ipairs(extra) do
      table.insert(targets, item)
    end

    if #targets == 0 then
      if manual then
        ns:Print(ns.L.noSellableItems)
      end
      return
    end

    table.sort(targets, function(a, b) return a.name < b.name end)
    scanQueue = targets
    scanTotal = #targets
    scanDone = 0
    waitingItem = nil
    scanActive = true

    if not ns:GetDB().scanQuiet then
      ns:Print(ns.L.searchingItems, scanTotal, scanTotal == 1 and ns.L.searchItem or ns.L.searchItems)
    end

    if scanTicker then scanTicker:Cancel() end
    scanTicker = C_Timer.NewTicker(0.2, StepQueue)
    StepQueue()
  end)
end

function ns:GetAHPriceInfo(itemID, itemLink)
  if not itemID then return nil end
  local prices = self:GetAHPricesDB()
  local entry = prices[itemID]
  if entry and (entry.price or entry.lastScanAt) then
    return entry
  end

  -- Fallback opcional caso Auctionator já tenha cache para o item
  if Auctionator and Auctionator.API and Auctionator.API.v1 then
    local api = Auctionator.API.v1
    local ok, price
    if itemLink and api.GetAuctionPriceByItemLink then
      ok, price = pcall(api.GetAuctionPriceByItemLink, "BagExplorer", itemLink)
    elseif api.GetAuctionPriceByItemID then
      ok, price = pcall(api.GetAuctionPriceByItemID, "BagExplorer", itemID)
    end
    if ok and type(price) == "number" and price > 0 then
      return { price = price, source = "Auctionator" }
    end
  end

  return nil
end

function ns:InitAuctionScanner()
  local f = CreateFrame("Frame")
  pcall(f.RegisterEvent, f, "AUCTION_HOUSE_SHOW")
  pcall(f.RegisterEvent, f, "AUCTION_HOUSE_CLOSED")
  pcall(f.RegisterEvent, f, "AUCTION_ITEM_LIST_UPDATE")
  pcall(f.RegisterEvent, f, "COMMODITY_SEARCH_RESULTS_UPDATED")
  pcall(f.RegisterEvent, f, "ITEM_SEARCH_RESULTS_UPDATED")

  f:SetScript("OnEvent", function(_, event, arg1)
    if event == "AUCTION_HOUSE_SHOW" then
      ahOpen = true
      if ns:GetDB().autoScanAH then
        C_Timer.After(0.45, function()
          if ahOpen then
            ns:StartQuickAHScan(false)
          end
        end)
      end
    elseif event == "AUCTION_HOUSE_CLOSED" then
      ahOpen = false
      StopScan(nil)
    elseif event == "AUCTION_ITEM_LIST_UPDATE" then
      if ahOpen then
        local current = waitingItem
        ProcessLegacyListResults(current)
        if waitingItem then
          waitingItem = nil
        end
      end
    elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
      if ahOpen and type(arg1) == "number" then
        local minPrice = ProcessModernItemResults(arg1)
        if minPrice then
          SavePrice(arg1, minPrice, false)
        elseif waitingItem and waitingItem.itemID == arg1 then
          local qty = C_AuctionHouse.GetCommoditySearchResultsQuantity and C_AuctionHouse.GetCommoditySearchResultsQuantity(arg1)
          if qty == 0 and C_AuctionHouse.HasFullCommoditySearchResults and C_AuctionHouse.HasFullCommoditySearchResults(arg1) then
            SavePrice(arg1, nil, true)
          end
        end
        if waitingItem and waitingItem.itemID == arg1 then
          waitingItem = nil
        end
      end
    elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
      if ahOpen and type(arg1) == "table" and arg1.itemID then
        local minPrice = ProcessModernItemResults(arg1.itemID)
        if minPrice then
          SavePrice(arg1.itemID, minPrice, false)
        elseif waitingItem and waitingItem.itemID == arg1.itemID then
          local qty = C_AuctionHouse.GetItemSearchResultsQuantity and C_AuctionHouse.GetItemSearchResultsQuantity(arg1)
          if qty == 0 and C_AuctionHouse.HasFullItemSearchResults and C_AuctionHouse.HasFullItemSearchResults(arg1) then
            SavePrice(arg1.itemID, nil, true)
          end
        end
        if waitingItem and waitingItem.itemID == arg1.itemID then
          waitingItem = nil
        end
      end
    end
  end)
end
