local _, ns = ...

local function IsSupportedTooltip(tooltip)
  if not tooltip then return false end
  if tooltip.IsForbidden and tooltip:IsForbidden() then return false end
  return tooltip == GameTooltip or tooltip == ItemRefTooltip
end

local function AppendBagExplorerLines(tooltip, itemID, itemLink)
  if not itemID or not IsSupportedTooltip(tooltip) then return end

  local db = ns:GetDB()
  local addedAny = false

  if db.showBankTooltip then
    local bankCount, bankSeen = ns:GetBankCount(itemID)
    if bankSeen ~= nil then
      if bankCount > 0 then
        tooltip:AddDoubleLine(ns.L.bank, string.format("|cffffffff%d|r", bankCount))
      else
        tooltip:AddDoubleLine(ns.L.bankEmpty, "|cff8888880|r")
      end
      addedAny = true
    end
  end

  if db.showAHTooltip then
    local ahInfo = ns:GetAHPriceInfo(itemID, itemLink)
    if ahInfo then
      if ahInfo.price and ahInfo.price > 0 then
        local ageText = ahInfo.priceSeenAt and (" |cff888888(" .. ns:FormatAge(ahInfo.priceSeenAt) .. ")|r") or ""
        local emptyNote = ahInfo.empty and ns.L.noListing or ""
        tooltip:AddDoubleLine(ns.L.lowestAH, ns:FormatMoney(ahInfo.price) .. ageText .. emptyNote)
        addedAny = true
      elseif ahInfo.empty and ahInfo.lastScanAt then
        tooltip:AddDoubleLine(ns.L.lowestAH, string.format("|cff888888" .. ns.L.noOffers .. "|r", ns:FormatAge(ahInfo.lastScanAt)))
        addedAny = true
      end
    end
  end
end

local function ExtractItemFromTooltip(tooltip, data)
  local itemID = data and data.id
  local itemLink

  if tooltip.GetItem then
    local _, link = tooltip:GetItem()
    itemLink = link
    if not itemID and type(link) == "string" then
      itemID = tonumber(link:match("item:(%d+)"))
    end
  end

  return itemID, itemLink
end

function ns:InitTooltips()
  if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
      local itemID, itemLink = ExtractItemFromTooltip(tooltip, data)
      AppendBagExplorerLines(tooltip, itemID, itemLink)
    end)
  else
    local function OnTooltipSetItem(tooltip)
      local itemID, itemLink = ExtractItemFromTooltip(tooltip, nil)
      AppendBagExplorerLines(tooltip, itemID, itemLink)
    end
    if GameTooltip and GameTooltip.HookScript then
      GameTooltip:HookScript("OnTooltipSetItem", OnTooltipSetItem)
    end
    if ItemRefTooltip and ItemRefTooltip.HookScript then
      ItemRefTooltip:HookScript("OnTooltipSetItem", OnTooltipSetItem)
    end
  end
end
