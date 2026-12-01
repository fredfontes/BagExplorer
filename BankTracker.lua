local _, ns = ...

local bankOpen = false

local function GetBankBagIDs()
  local bags = {}
  local seen = {}

  local function Add(id)
    if id ~= nil and not seen[id] then
      seen[id] = true
      table.insert(bags, id)
    end
  end

  local mainBank = (Enum and Enum.BagIndex and Enum.BagIndex.Bank) or BANK_CONTAINER or -1
  Add(mainBank)

  local firstBankBag = (NUM_BAG_SLOTS or 4) + 1
  local numBankBags = NUM_BANKBAGSLOTS or 7
  for b = firstBankBag, firstBankBag + numBankBags - 1 do
    Add(b)
  end

  if Enum and Enum.BagIndex then
    for i = 1, 7 do
      local key = "BankBag_" .. i
      if Enum.BagIndex[key] then
        Add(Enum.BagIndex[key])
      end
    end
    if Enum.BagIndex.Reagentbank and IsReagentBankUnlocked and IsReagentBankUnlocked() then
      Add(Enum.BagIndex.Reagentbank)
    end
  elseif REAGENTBANK_CONTAINER and IsReagentBankUnlocked and IsReagentBankUnlocked() then
    Add(REAGENTBANK_CONTAINER)
  end

  return bags
end

local function ScanBank()
  if not bankOpen then return end

  local mainBank = (Enum and Enum.BagIndex and Enum.BagIndex.Bank) or BANK_CONTAINER or -1
  if ns.GetContainerNumSlots(mainBank) <= 0 then
    return
  end

  local counts = {}
  for _, bagID in ipairs(GetBankBagIDs()) do
    local numSlots = ns.GetContainerNumSlots(bagID)
    for slotID = 1, numSlots do
      local info = ns.GetContainerItemInfo(bagID, slotID)
      if info and info.itemID then
        local qty = info.stackCount or 1
        counts[info.itemID] = (counts[info.itemID] or 0) + qty
      end
    end
  end

  local charDB = ns:GetCharDB()
  charDB.bankCounts = counts
  charDB.bankLastSeen = time()
end

function ns:GetBankCount(itemID)
  if not itemID then return nil, nil end
  local charDB = self:GetCharDB()
  if not charDB.bankLastSeen then
    return nil, nil
  end
  return (charDB.bankCounts and charDB.bankCounts[itemID]) or 0, charDB.bankLastSeen
end

function ns:InitBankTracker()
  local f = CreateFrame("Frame")
  pcall(f.RegisterEvent, f, "BANKFRAME_OPENED")
  pcall(f.RegisterEvent, f, "BANKFRAME_CLOSED")
  pcall(f.RegisterEvent, f, "PLAYERBANKSLOTS_CHANGED")
  pcall(f.RegisterEvent, f, "PLAYERBANKBAGSLOTS_CHANGED")
  pcall(f.RegisterEvent, f, "PLAYERREAGENTBANKSLOTS_CHANGED")
  pcall(f.RegisterEvent, f, "BAG_UPDATE_DELAYED")

  f:SetScript("OnEvent", function(_, event)
    if event == "BANKFRAME_OPENED" then
      bankOpen = true
      ScanBank()
      C_Timer.After(0.25, ScanBank)
    elseif event == "BANKFRAME_CLOSED" then
      bankOpen = false
    elseif bankOpen then
      ScanBank()
    end
  end)
end
