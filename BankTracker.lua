local _, ns = ...

local bankOpen = false
local pendingBankBagUpdate = false
local bankScanTimer = nil

local function GetBankBagIDs()
  local bags = {}
  local seen = {}

  local function Add(id)
    if id ~= nil and not seen[id] then
      seen[id] = true
      table.insert(bags, id)
    end
  end

  local bagIndex = Enum and Enum.BagIndex
  local mainBank = (bagIndex and bagIndex.Bank) or BANK_CONTAINER or -1
  Add(mainBank)

  local bankBagIndexesFound = false
  if bagIndex then
    for i = 1, 7 do
      local bankBagID = bagIndex["BankBag_" .. i]
      if bankBagID ~= nil then
        Add(bankBagID)
        bankBagIndexesFound = true
      end
    end
  end

  if not bankBagIndexesFound then
    local firstBankBag = (NUM_BAG_SLOTS or 4) + 1
    if bagIndex and bagIndex.ReagentBag == firstBankBag then
      firstBankBag = firstBankBag + 1
    end
    local numBankBags = NUM_BANKBAGSLOTS or 7
    for b = firstBankBag, firstBankBag + numBankBags - 1 do
      Add(b)
    end
  end

  local reagentBank = (bagIndex and (bagIndex.Reagentbank or bagIndex.ReagentBank)) or REAGENTBANK_CONTAINER
  if reagentBank and IsReagentBankUnlocked and IsReagentBankUnlocked() then
    Add(reagentBank)
  end

  return bags
end

local function IsBankBagID(bagID)
  if bagID == nil then return false end
  for _, bankBagID in ipairs(GetBankBagIDs()) do
    if bankBagID == bagID then return true end
  end
  return false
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

local function ScheduleBankScan(delay)
  if not bankOpen then return end
  if bankScanTimer and bankScanTimer.Cancel then
    bankScanTimer:Cancel()
  end
  bankScanTimer = C_Timer.NewTimer(delay or 0.15, function()
    bankScanTimer = nil
    ScanBank()
  end)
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
  pcall(f.RegisterEvent, f, "BAG_UPDATE")
  pcall(f.RegisterEvent, f, "BAG_UPDATE_DELAYED")

  f:SetScript("OnEvent", function(_, event, arg1)
    if event == "BANKFRAME_OPENED" then
      bankOpen = true
      pendingBankBagUpdate = false
      ScheduleBankScan(0.25)
    elseif event == "BANKFRAME_CLOSED" then
      bankOpen = false
      pendingBankBagUpdate = false
      if bankScanTimer and bankScanTimer.Cancel then
        bankScanTimer:Cancel()
        bankScanTimer = nil
      end
    elseif bankOpen and event == "BAG_UPDATE" then
      if IsBankBagID(arg1) then
        pendingBankBagUpdate = true
      end
    elseif bankOpen and event == "BAG_UPDATE_DELAYED" then
      if pendingBankBagUpdate then
        pendingBankBagUpdate = false
        ScheduleBankScan(0.15)
      end
    elseif bankOpen then
      ScheduleBankScan(0.15)
    end
  end)
end
