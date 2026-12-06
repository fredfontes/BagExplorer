local _, ns = ...

local CLASS_CONSUMABLE = (Enum and Enum.ItemClass and Enum.ItemClass.Consumable) or 0
local CLASS_CONTAINER = (Enum and Enum.ItemClass and Enum.ItemClass.Container) or 1
local CLASS_WEAPON = (Enum and Enum.ItemClass and Enum.ItemClass.Weapon) or 2
local CLASS_GEM = (Enum and Enum.ItemClass and Enum.ItemClass.Gem) or 3
local CLASS_ARMOR = (Enum and Enum.ItemClass and Enum.ItemClass.Armor) or 4
local CLASS_REAGENT = (Enum and Enum.ItemClass and Enum.ItemClass.Reagent) or 5
local CLASS_PROJECTILE = (Enum and Enum.ItemClass and Enum.ItemClass.Projectile) or 6
local CLASS_TRADEGOODS = (Enum and Enum.ItemClass and Enum.ItemClass.Tradegoods) or 7
local CLASS_RECIPE = (Enum and Enum.ItemClass and Enum.ItemClass.Recipe) or 9
local CLASS_QUIVER = (Enum and Enum.ItemClass and Enum.ItemClass.Quiver) or 11
local CLASS_QUEST = (Enum and Enum.ItemClass and Enum.ItemClass.Questitem) or 12
local CLASS_KEY = (Enum and Enum.ItemClass and Enum.ItemClass.Key) or 13
local CLASS_MISC = (Enum and Enum.ItemClass and Enum.ItemClass.Miscellaneous) or 15
local CLASS_GLYPH = (Enum and Enum.ItemClass and Enum.ItemClass.Glyph) or 16
local CLASS_PROFESSION = Enum and Enum.ItemClass and Enum.ItemClass.Profession

local WEAPON_FISHINGPOLE = (Enum and Enum.ItemWeaponSubclass and Enum.ItemWeaponSubclass.Fishingpole) or 20
local QUALITY_POOR = (Enum and Enum.ItemQuality and Enum.ItemQuality.Poor) or 0

-- Ordem oficial das categorias e subdivisões por profissão/característica
ns.CATEGORIES = {
  { key = "equip_set",        label = "Sets",         fullLabel = "Armaduras de Sets (Conjuntos Salvos)",        color = { 0.40, 0.80, 1.00 } },
  { key = "tools",            label = "Ferramentas",  fullLabel = "Ferramentas de Trabalho e Profissões",        color = { 1.00, 0.82, 0.25 } },
  { key = "quest",            label = "Missão",       fullLabel = "Itens de Missão",                             color = { 1.00, 0.88, 0.00 } },

  { key = "weapons",          label = "Armas",        fullLabel = "Armas",                                       color = { 0.90, 0.72, 0.55 } },
  { key = "armor",            label = "Armaduras",    fullLabel = "Armaduras",                                   color = { 0.85, 0.78, 0.65 } },
  { key = "accessories",      label = "Acessórios",   fullLabel = "Anéis, Colares e Berloques",                  color = { 0.85, 0.78, 0.65 } },

  -- Materiais de Craft (agrupados em sequência, subdivididos por profissão/tipo)
  { key = "craft_cloth",      label = "Tecidos",      fullLabel = "Tecidos (Alfaiataria / Primeiros Socorros)",  color = { 0.78, 0.86, 1.00 } },
  { key = "craft_leather",    label = "Couros",       fullLabel = "Couros, Peles e Escamas (Couraria)",          color = { 0.88, 0.68, 0.45 } },
  { key = "craft_metal",      label = "Minérios",     fullLabel = "Minérios, Barras e Pedras (Mineração / Ferraria / Eng.)", color = { 0.75, 0.82, 0.88 } },
  { key = "craft_herb",       label = "Plantas",      fullLabel = "Plantas e Ervas (Herborismo / Alquimia)",     color = { 0.45, 0.90, 0.50 } },
  { key = "craft_gem",        label = "Gemas",        fullLabel = "Gemas e Pedras Preciosas (Joalheria)",        color = { 0.95, 0.55, 0.85 } },
  { key = "craft_enchant",    label = "Encant.",      fullLabel = "Pós, Essências e Cristais (Encantamento)",    color = { 0.78, 0.58, 1.00 } },
  { key = "craft_elemental",  label = "Elementais",   fullLabel = "Partículas e Primevos (Elementais)",          color = { 0.45, 0.92, 0.95 } },
  { key = "craft_engineering",label = "Engenharia",   fullLabel = "Peças e Explosivos (Engenharia)",             color = { 0.95, 0.76, 0.35 } },
  { key = "craft_cooking",    label = "Culinária",    fullLabel = "Carnes, Peixes e Temperos (Culinária)",       color = { 0.95, 0.62, 0.42 } },
  { key = "craft_inscription",label = "Inscrição",    fullLabel = "Pigmentos e Tintas (Escrivania)",             color = { 0.72, 0.88, 0.95 } },
  { key = "craft_reagent",    label = "Reagentes",    fullLabel = "Reagentes de Profissão e de Classe",          color = { 0.82, 0.82, 0.62 } },
  { key = "craft_other",      label = "Craft",        fullLabel = "Outros Materiais de Criação",                 color = { 0.80, 0.80, 0.80 } },
  { key = "recipes",          label = "Receitas",     fullLabel = "Receitas, Moldes, Projetos e Fórmulas",       color = { 0.70, 0.90, 0.70 } },

  -- Consumíveis
  { key = "cons_potion",      label = "Poções",       fullLabel = "Poções, Elixires e Frascos",                  color = { 0.55, 0.95, 0.65 } },
  { key = "cons_food",        label = "Comidas",      fullLabel = "Comidas e Bebidas",                           color = { 0.95, 0.82, 0.50 } },
  { key = "cons_utility",     label = "Bandagens",    fullLabel = "Bandagens, Pergaminhos e Melhorias",          color = { 0.85, 0.92, 0.65 } },
  { key = "cons_other",       label = "Consumíveis",  fullLabel = "Outros Consumíveis",                          color = { 0.65, 0.90, 0.65 } },

  -- Utilidades / Outros / Lixo / Vazios
  { key = "utility",          label = "Utilidades",   fullLabel = "Pedra de Regresso, Chaves, Munição e Bolsas", color = { 0.78, 0.78, 0.92 } },
  { key = "misc",             label = "Diversos",     fullLabel = "Diversos",                                    color = { 0.82, 0.82, 0.82 } },
  { key = "junk",             label = "Lixo",         fullLabel = "Itens Cinza (Venda)",                         color = { 0.62, 0.62, 0.62 } },
  { key = "empty",            label = "Vazios",       fullLabel = "Espaços Livres na Bolsa",                      color = { 0.52, 0.52, 0.52 } },
}

for _, cat in ipairs(ns.CATEGORIES) do
  local localized = ns.L.categories[cat.key]
  if localized then
    cat.label = localized.label
    cat.fullLabel = localized.fullLabel
  end
end

ns.CATEGORY_BY_KEY = {}
for idx, cat in ipairs(ns.CATEGORIES) do
  cat.index = idx
  ns.CATEGORY_BY_KEY[cat.key] = cat
end

-- Ferramentas de trabalho conhecidas no Classic/TBC/Forever (por ItemID)
local TOOL_ITEM_IDS = {
  [2901]  = true, -- Mining Pick
  [5956]  = true, -- Blacksmith Hammer
  [6219]  = true, -- Arclight Spanner
  [7005]  = true, -- Skinning Knife
  [10498] = true, -- Gyromatic Micro-Adjustor
  [12709] = true, -- Finkle's Skinner
  [19901] = true, -- Zulian Slicer
  [4471]  = true, -- Flint and Tinder
  [9149]  = true, -- Philosopher's Stone
  [13503] = true, -- Alchemist's Stone
  [6218]  = true, -- Runed Copper Rod
  [6339]  = true, -- Runed Silver Rod
  [11130] = true, -- Runed Golden Rod
  [11145] = true, -- Runed Truesilver Rod
  [16207] = true, -- Runed Arcanite Rod
  [22461] = true, -- Runed Fel Iron Rod
  [22462] = true, -- Runed Adamantite Rod
  [22463] = true, -- Runed Eternium Rod
}

-- Padrões de fallback para itens genéricos (enUS + ptBR)
local function MatchAny(lowerName, patterns)
  for _, pat in ipairs(patterns) do
    if lowerName:find(pat) then
      return true
    end
  end
  return false
end

local TOOL_PATTERNS = {
  "mining pick", "picareta",
  "skinning knife", "faca de esfol",
  "blacksmith hammer", "martelo de ferreiro",
  "arclight spanner", "chave arcoluz",
  "gyromatic micro%-adjustor",
  "runed .* rod", "vara rúnica",
  "fishing pole", "vara de pescar",
  "philosopher's stone", "pedra filosofal",
  "flint and tinder", "pederneira",
}

local REAGENT_PATTERNS = {
  "vial", "frasco",
  "thread", "fio",
  "dye", "tinta", "corante",
  "salt", "sal ",
  "flux", "fluxo",
  "coal", "carvão",
  "parchment", "pergaminho",
  "arcane powder", "pó arcano",
  "rune of ", "runa d",
  "flash powder", "pó ofuscante",
  "blinding powder",
  "ankh",
  "soul shard", "fragmento de alma",
  "infernal stone", "pedra infernal",
  "demonic figurine",
  "wild berries", "wild thornroot", "ironwood seed", "maple seed",
  "sacred candle", "vela sagrada", "devout candle",
  "symbol of ", "símbolo d",
  "holy candle",
}

local CLOTH_PATTERNS = {
  "cloth", "tecido", "linen", "linho", "wool", "lã", "silk", "seda",
  "mageweave", "magitrama", "runecloth", "runatrama", "netherweave", "etertrama",
  "mooncloth", "lunatrama", "felcloth", "viltecido", "spellcloth", "shadowcloth",
}

local LEATHER_PATTERNS = {
  "leather", "couro", "hide", "pele", "scale", "escama", "pelt", "pelagem", "chitin", "quitina",
}

local METAL_PATTERNS = {
  "ore", "minério", "bar", "barra", "stone", "pedra", "ingot", "lingote", "adamantite", "khorium", "fel iron", "vilferro",
  "thorium", "mithril", "copper", "cobre", "bronze", "iron", "ferro", "silver", "prata", "gold", "ouro", "tin", "estanho",
}

local HERB_PATTERNS = {
  "peacebloom", "silverleaf", "earthroot", "mageroyal", "briarthorn", "stranglekelp",
  "bruiseweed", "steelbloom", "grave moss", "kingsblood", "liferoot", "fadeleaf",
  "goldthorn", "khadgar", "wintersbite", "firebloom", "purple lotus", "arthas' tears",
  "sungrass", "blindweed", "ghost mushroom", "gromsblood", "golden sansam", "dreamfoil",
  "mountain silversage", "plaguebloom", "icecap", "black lotus",
  "felweed", "dreaming glory", "terocone", "ragveil", "flame cap", "ancient lichen",
  "netherbloom", "nightmare vine", "mana thistle", "fel lotus",
  "erb", "erva", "flor", "folha", "raiz", "lótus", "cardo", "musgo",
}

local ENCHANT_PATTERNS = {
  "dust", "pó ", "essence", "essência", "shard", "estilhaço", "nexus crystal", "void crystal", "prismatic", "prismático",
}

local ELEMENTAL_PATTERNS = {
  "mote of", "primal ", "partícula", "primevo", "elemental ", "heart of fire", "core of earth",
  "globe of water", "breath of wind", "ichor of undeath", "living essence",
}

local GEM_PATTERNS = {
  "ruby", "rubi", "sapphire", "safira", "emerald", "esmeralda", "diamond", "diamante",
  "topaz", "topázio", "opal", "opala", "pearl", "pérola", "malachite", "tigerseye",
  "shadowgem", "moss agate", "citrine", "aquamarine", "azerothian", "talasite",
  "dawnstone", "nightseye", "jade",
}

local COOKING_PATTERNS = {
  "meat", "carne", "fish", "peixe", "clam", "marisco", "spice", "tempero",
  "egg", "ovo", "haunch", "flank", "flesh", "fillet", "snapper", "tail", "chunk",
}

local ENG_PATTERNS = {
  "blasting powder", "pólvora", "bolts", "parafuso", "tube", "tubo", "casing", "invólucro",
  "dynamite", "dinamite", "bomb", "bomba", "scope", "mira", "trigger", "gatilho", "gyro",
}

local POTION_PATTERNS = {
  "potion", "poção", "elixir", "flask", "frasco",
}

local FOOD_PATTERNS = {
  "water", "água", "bread", "pão", "cheese", "queijo", "juice", "suco", "milk", "leite",
  "ale", "beer", "wine", "vinho", "roast", "stew", "ensopado", "steak", "pie", "cake",
  "cooked", "assad", "cozid", "soup", "sopa", "conjured", "conjurad",
}

local CONS_UTIL_PATTERNS = {
  "bandage", "bandagem", "atadura", "scroll", "pergaminho", "sharpening stone", "pedra de amolar",
  "weightstone", "contrapeso", "mana oil", "wizard oil", "óleo",
}

local UTILITY_ITEM_IDS = {
  [6948] = true,  -- Hearthstone
  [110560] = true,
  [140192] = true,
}

-- Constrói mapa [bagID .. ":" .. slotID] -> setName para os conjuntos salvos
function ns:BuildEquipmentSetLookup()
  local map = {}
  if not (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetIDs) then
    return map
  end

  local ok, setIDs = pcall(C_EquipmentSet.GetEquipmentSetIDs)
  if not ok or type(setIDs) ~= "table" then
    return map
  end

  for _, setID in ipairs(setIDs) do
    local setName = C_EquipmentSet.GetEquipmentSetInfo(setID)
    local okLoc, locations = pcall(C_EquipmentSet.GetItemLocations, setID)
    if okLoc and type(locations) == "table" then
      for _, loc in pairs(locations) do
        if type(loc) == "number" and loc > 0 then
          local bagID, slotID
          if EquipmentManager_GetLocationData then
            local okData, data = pcall(EquipmentManager_GetLocationData, loc)
            if okData and data and data.isBags and data.bag ~= nil and data.slot ~= nil then
              bagID, slotID = data.bag, data.slot
            end
          elseif EquipmentManager_UnpackLocation then
            local okUnpack, _, _, bags, _, slot, bag = pcall(EquipmentManager_UnpackLocation, loc)
            if okUnpack and bags and bag ~= nil and slot ~= nil then
              bagID, slotID = bag, slot
            end
          end

          if bagID ~= nil and slotID ~= nil then
            local slotKey = bagID .. ":" .. slotID
            if not map[slotKey] then
              map[slotKey] = setName or ns.L.savedSetFallback
            end
          end
        end
      end
    end
  end

  return map
end

local function ClassifyTradeGood(subclassID, lowerName)
  -- Subclasses numéricas padrão (Classic / TBC / Retail)
  if subclassID == 5 then return "craft_cloth"
  elseif subclassID == 6 then return "craft_leather"
  elseif subclassID == 7 then return "craft_metal"
  elseif subclassID == 9 then return "craft_herb"
  elseif subclassID == 4 then return "craft_gem"
  elseif subclassID == 12 then return "craft_enchant"
  elseif subclassID == 10 then return "craft_elemental"
  elseif subclassID == 8 then return "craft_cooking"
  elseif subclassID == 1 or subclassID == 2 or subclassID == 3 then return "craft_engineering"
  elseif subclassID == 16 then return "craft_inscription"
  end

  -- Para subclassID == 0, 11 ou outros genéricos do Classic/TBC, usa análise por nome
  if lowerName ~= "" then
    if MatchAny(lowerName, REAGENT_PATTERNS) then return "craft_reagent" end
    if MatchAny(lowerName, CLOTH_PATTERNS) then return "craft_cloth" end
    if MatchAny(lowerName, LEATHER_PATTERNS) then return "craft_leather" end
    if MatchAny(lowerName, HERB_PATTERNS) then return "craft_herb" end
    if MatchAny(lowerName, ELEMENTAL_PATTERNS) then return "craft_elemental" end
    if MatchAny(lowerName, ENCHANT_PATTERNS) then return "craft_enchant" end
    if MatchAny(lowerName, METAL_PATTERNS) then return "craft_metal" end
    if MatchAny(lowerName, GEM_PATTERNS) then return "craft_gem" end
    if MatchAny(lowerName, ENG_PATTERNS) then return "craft_engineering" end
    if MatchAny(lowerName, COOKING_PATTERNS) then return "craft_cooking" end
  end

  return "craft_other"
end

local function ClassifyConsumable(subclassID, lowerName)
  if subclassID == 1 or subclassID == 2 or subclassID == 3 then
    return "cons_potion"
  elseif subclassID == 5 then
    return "cons_food"
  elseif subclassID == 4 or subclassID == 6 or subclassID == 7 then
    return "cons_utility"
  end

  if lowerName ~= "" then
    if MatchAny(lowerName, POTION_PATTERNS) then return "cons_potion" end
    if MatchAny(lowerName, CONS_UTIL_PATTERNS) then return "cons_utility" end
    if MatchAny(lowerName, FOOD_PATTERNS) then return "cons_food" end
  end

  return "cons_other"
end

-- Retorna: categoryKey, itemMeta (name, quality, itemLevel, setName)
function ns:ClassifyBagSlot(bagID, slotID, containerInfo, setLookup)
  if not containerInfo or not containerInfo.itemID then
    return "empty", { name = "", quality = -1, itemLevel = 0 }
  end

  local itemID = containerInfo.itemID
  local itemLink = containerInfo.hyperlink
  local quality = containerInfo.quality

  local _, _, _, equipLoc, _, classID, subclassID = ns.GetItemInfoInstant(itemLink or itemID)
  local itemName, _, infoQuality, itemLevel, _, _, _, _, _, _, _, infoClassID, infoSubClassID, _, _, _, isCraftingReagent = ns.GetItemInfo(itemLink or itemID)

  classID = classID or infoClassID
  subclassID = subclassID or infoSubClassID
  quality = quality or infoQuality or 1
  itemLevel = itemLevel or 0
  itemName = itemName or ""
  local lowerName = itemName:lower()

  -- 1. Sets de armadura salvos
  local slotKey = bagID .. ":" .. slotID
  local setName = setLookup and setLookup[slotKey]
  if setName then
    return "equip_set", { name = itemName, quality = quality, itemLevel = itemLevel, setName = setName }
  end

  -- 2. Ferramentas de Trabalho
  if TOOL_ITEM_IDS[itemID]
     or (CLASS_PROFESSION and classID == CLASS_PROFESSION)
     or (classID == CLASS_WEAPON and subclassID == WEAPON_FISHINGPOLE)
     or (lowerName ~= "" and MatchAny(lowerName, TOOL_PATTERNS)) then
    return "tools", { name = itemName, quality = quality, itemLevel = itemLevel }
  end

  -- 3. Itens de Missão
  local questInfo = ns.GetContainerItemQuestInfo(bagID, slotID)
  if classID == CLASS_QUEST or (questInfo and (questInfo.isQuestItem or questInfo.questID)) then
    return "quest", { name = itemName, quality = quality, itemLevel = itemLevel }
  end

  -- 4. Lixo (Cinza) antes de equipamentos cinzas/diversos
  if quality == QUALITY_POOR then
    return "junk", { name = itemName, quality = quality, itemLevel = itemLevel }
  end

  -- 5. Armas, Armaduras e Acessórios
  if classID == CLASS_WEAPON then
    return "weapons", { name = itemName, quality = quality, itemLevel = itemLevel }
  elseif classID == CLASS_ARMOR then
    if equipLoc == "INVTYPE_BAG" then
      return "utility", { name = itemName, quality = quality, itemLevel = itemLevel }
    elseif equipLoc == "INVTYPE_FINGER" or equipLoc == "INVTYPE_NECK" or equipLoc == "INVTYPE_TRINKET" then
      return "accessories", { name = itemName, quality = quality, itemLevel = itemLevel }
    else
      return "armor", { name = itemName, quality = quality, itemLevel = itemLevel }
    end
  end

  -- 6. Materiais de Craft e Profissões
  if classID == CLASS_TRADEGOODS then
    return ClassifyTradeGood(subclassID, lowerName), { name = itemName, quality = quality, itemLevel = itemLevel }
  elseif classID == CLASS_GEM then
    return "craft_gem", { name = itemName, quality = quality, itemLevel = itemLevel }
  elseif classID == CLASS_REAGENT then
    return "craft_reagent", { name = itemName, quality = quality, itemLevel = itemLevel }
  elseif classID == CLASS_RECIPE then
    return "recipes", { name = itemName, quality = quality, itemLevel = itemLevel }
  elseif isCraftingReagent then
    return ClassifyTradeGood(subclassID, lowerName), { name = itemName, quality = quality, itemLevel = itemLevel }
  end

  -- 7. Consumíveis
  if classID == CLASS_CONSUMABLE then
    return ClassifyConsumable(subclassID, lowerName), { name = itemName, quality = quality, itemLevel = itemLevel }
  end

  -- 8. Utilidades (Hearthstone, Munição, Bolsas, Chaves, Aljavas, Glifos)
  if UTILITY_ITEM_IDS[itemID]
     or classID == CLASS_CONTAINER
     or classID == CLASS_PROJECTILE
     or classID == CLASS_QUIVER
     or classID == CLASS_KEY
     or classID == CLASS_GLYPH then
    return "utility", { name = itemName, quality = quality, itemLevel = itemLevel }
  end

  -- 9. Diversos (e montarias/mascotes caso misc)
  if classID == CLASS_MISC then
    -- Mascotes/montarias (subclassID 2 = Pet, 5 = Mount)
    if subclassID == 2 or subclassID == 5 then
      return "utility", { name = itemName, quality = quality, itemLevel = itemLevel }
    end
    return "misc", { name = itemName, quality = quality, itemLevel = itemLevel }
  end

  return "misc", { name = itemName, quality = quality, itemLevel = itemLevel }
end
