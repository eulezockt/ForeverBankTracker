local addonName, ns = ...
local L = ns.L
local professionAPINoticeShown = false

ns.ADDON_NAME = addonName
ns.AUTHOR = C_AddOns.GetAddOnMetadata(addonName, "Author")
ns.VERSION = C_AddOns.GetAddOnMetadata(addonName, "Version")
ns.MINIMAP_ICON_PATH = "Interface\\AddOns\\" .. addonName .. "\\Textures\\MinimapIcon.tga"
ns.FALLBACK_ICON_PATH = "Interface\\Icons\\INV_Misc_Bag_08"

ForeverBankDB = ForeverBankDB or {}
ForeverBankMailRules = ForeverBankMailRules or {}

ns.state = {
    isBankOpen = false,
    selectedChar = nil,
    viewMode = "BANK", -- "BANK", "BAGS", "EQUIP", "ALL", "ORGANIZER", "PROFESSIONS"
    organizerDuplicatesOnly = true,
    organizerCategory = "ALL",
}

ns.BANK_BAGS = { -1, 5, 6, 7, 8, 9, 10 }
ns.PLAYER_BAGS = { 0, 1, 2, 3, 4 }

ns.QUALITY_COLORS = {
    [0] = { 0.62, 0.62, 0.62 },
    [1] = { 0.90, 0.90, 0.90 },
    [2] = { 0.12, 1.00, 0.00 },
    [3] = { 0.00, 0.44, 0.87 },
    [4] = { 0.64, 0.21, 0.93 },
    [5] = { 1.00, 0.50, 0.00 },
    [6] = { 0.90, 0.80, 0.50 },
    [7] = { 0.00, 0.80, 1.00 },
}

-- Paperdoll-Layout: Links (1-8), Rechts (9-16), Unten (17-19)
ns.PAPERDOLL_LEFT = {
    { id = 1,  labelKey = "SLOT_HEAD",     icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Head" },
    { id = 2,  labelKey = "SLOT_NECK",     icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Neck" },
    { id = 3,  labelKey = "SLOT_SHOULDER", icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Shoulder" },
    { id = 15, labelKey = "SLOT_BACK",     icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest" },
    { id = 5,  labelKey = "SLOT_CHEST",    icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Chest" },
    { id = 4,  labelKey = "SLOT_SHIRT",    icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Shirt" },
    { id = 19, labelKey = "SLOT_TABARD",   icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Tabard" },
    { id = 9,  labelKey = "SLOT_WRISTS",   icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Wrists" },
}

ns.PAPERDOLL_RIGHT = {
    { id = 10, labelKey = "SLOT_HANDS",    icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Hands" },
    { id = 6,  labelKey = "SLOT_WAIST",    icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Waist" },
    { id = 7,  labelKey = "SLOT_LEGS",     icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Legs" },
    { id = 8,  labelKey = "SLOT_FEET",     icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Feet" },
    { id = 11, labelKey = "SLOT_FINGER1",  icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger" },
    { id = 12, labelKey = "SLOT_FINGER2",  icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger" },
    { id = 13, labelKey = "SLOT_TRINKET1", icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket" },
    { id = 14, labelKey = "SLOT_TRINKET2", icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket" },
}

ns.PAPERDOLL_BOTTOM = {
    { id = 16, labelKey = "SLOT_MAINHAND", icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-MainHand" },
    { id = 17, labelKey = "SLOT_OFFHAND",  icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-SecondaryHand" },
    { id = 18, labelKey = "SLOT_RANGED",   icon = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Ranged" },
}

ns.ALL_EQUIP_SLOTS = {}
for _, s in ipairs(ns.PAPERDOLL_LEFT) do table.insert(ns.ALL_EQUIP_SLOTS, s) end
for _, s in ipairs(ns.PAPERDOLL_RIGHT) do table.insert(ns.ALL_EQUIP_SLOTS, s) end
for _, s in ipairs(ns.PAPERDOLL_BOTTOM) do table.insert(ns.ALL_EQUIP_SLOTS, s) end

--------------------------------------------------------------------------------
-- Datenbank- & Formatierungs-Helfer
--------------------------------------------------------------------------------
function ns.GetCharKey()
    local name, surname = UnitName("player")
    local fullName
    if NameUtil and NameUtil.GetUnmodifiedUnitFullName then
        fullName = NameUtil.GetUnmodifiedUnitFullName("player")
    elseif surname and surname ~= "" then
        local separator = Constants
            and Constants.CharacterNameSeparatorConsts
            and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR
            or " "
        fullName = name .. separator .. surname
    else
        fullName = name
    end
    return fullName
end

local function GetLegacyRealmQualifiedCharKey(name)
    return name .. " - " .. GetRealmName()
end

function ns.GetCharacterName(charKey)
    local name = tostring(charKey)
    local data = ForeverBankDB[name]
    if type(data) == "table" and data.characterName then
        return data.characterName
    end
    return name:match("^(.*) %- (.+)$") or name
end

function ns.EnsureCharEntry(charKey)
    local _, classFile = UnitClass("player")
    local level = UnitLevel("player")

    local legacyCharKeys = {
        GetLegacyRealmQualifiedCharKey(charKey),
        GetLegacyRealmQualifiedCharKey(UnitName("player")),
    }
    local migratedKeys = {}
    for _, legacyCharKey in ipairs(legacyCharKeys) do
        if legacyCharKey ~= charKey and not migratedKeys[legacyCharKey] then
            migratedKeys[legacyCharKey] = true
            local legacyEntry = ForeverBankDB[legacyCharKey]
            if type(legacyEntry) == "table" then
                local currentEntry = ForeverBankDB[charKey]
                if type(currentEntry) ~= "table" then
                    ForeverBankDB[charKey] = legacyEntry
                else
                    for _, field in ipairs({
                        "class", "level", "money", "lastUpdated",
                        "professions",
                        "bank", "bags", "equip", "equipBySlot",
                    }) do
                        local value = currentEntry[field]
                        if value == nil or (type(value) == "table" and not next(value)) then
                            currentEntry[field] = legacyEntry[field]
                        end
                    end
                end
                ForeverBankDB[legacyCharKey] = nil
            end

            for itemID, targetCharKey in pairs(ForeverBankMailRules) do
                if targetCharKey == legacyCharKey then
                    ForeverBankMailRules[itemID] = charKey
                end
            end
        end
    end

    if not ForeverBankDB[charKey] then
        ForeverBankDB[charKey] = {
            characterName = charKey,
            class = classFile,
            level = level,
            money = GetMoney() or 0,
            lastUpdated = date("%d.%m.%Y %H:%M"),
            bank = {},
            bags = {},
            equip = {},
            equipBySlot = {},
        }
    else
        if classFile then ForeverBankDB[charKey].class = classFile end
        if level and level > 0 then ForeverBankDB[charKey].level = level end
        ForeverBankDB[charKey].mail = nil
        ForeverBankDB[charKey].mailUpdated = nil
    end
    local e = ForeverBankDB[charKey]
    e.bank = e.bank or {}
    e.bags = e.bags or {}
    e.equip = e.equip or {}
    e.equipBySlot = e.equipBySlot or {}
    e.characterName = charKey
    return e
end

function ns.IsKnownCharacterKey(charKey)
    local data = ForeverBankDB[charKey]
    return type(charKey) == "string"
        and type(data) == "table"
        and data.characterName == charKey
        and (data.class ~= nil or data.bank ~= nil or data.bags ~= nil or data.equip ~= nil)
end

function ns.GetMailRecipients()
    local recipients = {}
    local currentChar = ns.GetCharKey()

    for charKey in pairs(ForeverBankDB) do
        if type(charKey) == "string"
            and charKey ~= currentChar
            and ns.IsKnownCharacterKey(charKey) then
            table.insert(recipients, charKey)
        end
    end

    table.sort(recipients)
    return recipients
end

function ns.GetMailRule(itemID)
    itemID = tonumber(itemID)
    if not itemID then return nil end
    return ForeverBankMailRules[itemID]
end

function ns.SetMailRule(itemID, targetCharKey)
    itemID = tonumber(itemID)
    if not itemID or itemID <= 0 then return false end

    if targetCharKey == nil then
        ForeverBankMailRules[itemID] = nil
        return true
    end

    if type(targetCharKey) ~= "string"
        or targetCharKey == ns.GetCharKey()
        or not ns.IsKnownCharacterKey(targetCharKey) then
        return false
    end

    ForeverBankMailRules[itemID] = targetCharKey
    return true
end

function ns.ExtractItemID(link)
    if not link then return nil end
    if type(link) == "number" then return link end
    local id = tostring(link):match("item:(%d+)")
    return id and tonumber(id) or nil
end

function ns.FormatMoney(copper)
    copper = math.floor(tonumber(copper) or 0)
    local negative = copper < 0
    if negative then copper = -copper end

    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local remCopper = copper % 100

    local gColor = "|cffffd700"
    local sColor = "|cffc7c7cf"
    local cColor = "|cffeda55f"
    local reset = "|r"

    local parts = {}
    if gold > 0 then
        table.insert(parts, BreakUpLargeNumbers(gold) .. gColor .. "g" .. reset)
    end
    if silver > 0 or gold > 0 then
        table.insert(parts, silver .. sColor .. "s" .. reset)
    end
    table.insert(parts, remCopper .. cColor .. "k" .. reset)

    local str = table.concat(parts, " ")
    return negative and ("-" .. str) or str
end

function ns.FormatMoneyCompact(copper)
    copper = math.floor(tonumber(copper) or 0)
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    if gold > 0 then
        return BreakUpLargeNumbers(gold) .. "|cffffd700g|r " .. silver .. "|cffc7c7cfs|r"
    else
        local remCopper = copper % 100
        return silver .. "|cffc7c7cfs|r " .. remCopper .. "|cffeda55fk|r"
    end
end

function ns.GetTotalAccountMoney()
    local total = 0
    for _, data in pairs(ForeverBankDB) do
        if type(data) == "table" then
            total = total + (tonumber(data.money) or 0)
        end
    end
    return total
end

function ns.GetQualityFromLink(link, fallback)
    if fallback ~= nil then return fallback end
    if not link then return 1 end
    local quality = C_Item.GetItemQualityByID(link)
    if quality ~= nil then return quality end
    if link:find("|cffff8000") then return 5
    elseif link:find("|cffa335ee") then return 4
    elseif link:find("|cff0070dd") then return 3
    elseif link:find("|cff1eff00") then return 2
    elseif link:find("|cff9d9d9d") then return 0
    end
    return 1
end

--------------------------------------------------------------------------------
-- Scanner-Logik (Taschen, Bank, Ausrüstung, Gold)
--------------------------------------------------------------------------------
function ns.ScanContainers(bagIDs, sourceType)
    local collected = {}
    for _, bagID in ipairs(bagIDs) do
        local numSlots = C_Container.GetContainerNumSlots(bagID)
        if numSlots and numSlots > 0 then
            for slot = 1, numSlots do
                local info = C_Container.GetContainerItemInfo(bagID, slot)
                if info and info.hyperlink then
                    local itemID = info.itemID or ns.ExtractItemID(info.hyperlink)
                    table.insert(collected, {
                        itemID = itemID,
                        link = info.hyperlink,
                        icon = info.iconFileID,
                        count = info.stackCount or 1,
                        quality = info.quality or ns.GetQualityFromLink(info.hyperlink),
                        name = C_Item.GetItemNameByID(info.hyperlink) or info.hyperlink,
                        sourceType = sourceType
                    })
                end
            end
        end
    end
    return collected
end

function ns.ScanEquipment()
    local charKey = ns.GetCharKey()
    local entry = ns.EnsureCharEntry(charKey)
    local equipped = {}
    local bySlot = {}

    for _, slotInfo in ipairs(ns.ALL_EQUIP_SLOTS) do
        local link = GetInventoryItemLink("player", slotInfo.id)
        if link then
            local icon = GetInventoryItemTexture("player", slotInfo.id)
            local count = GetInventoryItemCount("player", slotInfo.id) or 1
            local quality = GetInventoryItemQuality("player", slotInfo.id) or ns.GetQualityFromLink(link)
            local itemName = C_Item.GetItemNameByID(link) or link
            local itemID = GetInventoryItemID("player", slotInfo.id) or ns.ExtractItemID(link)
            local itemObj = {
                itemID = itemID,
                link = link,
                icon = icon,
                count = count > 1 and count or 1,
                quality = quality,
                name = itemName,
                slotId = slotInfo.id,
                slotLabelKey = slotInfo.labelKey,
                sourceType = "EQUIP"
            }
            table.insert(equipped, itemObj)
            bySlot[slotInfo.id] = itemObj
        end
    end

    entry.equip = equipped
    entry.equipBySlot = bySlot
    entry.money = GetMoney() or 0
    entry.lastUpdated = date("%d.%m.%Y %H:%M")
end

function ns.ScanPlayerBags()
    local charKey = ns.GetCharKey()
    local entry = ns.EnsureCharEntry(charKey)
    entry.bags = ns.ScanContainers(ns.PLAYER_BAGS, "BAGS")
    entry.money = GetMoney() or 0
    entry.lastUpdated = date("%d.%m.%Y %H:%M")
end

function ns.ScanBank()
    if not ns.state.isBankOpen then return end
    local charKey = ns.GetCharKey()
    local entry = ns.EnsureCharEntry(charKey)
    entry.bank = ns.ScanContainers(ns.BANK_BAGS, "BANK")
    entry.money = GetMoney() or 0
    entry.lastUpdated = date("%d.%m.%Y %H:%M")
end

function ns.UpdateMoney()
    local charKey = ns.GetCharKey()
    local entry = ns.EnsureCharEntry(charKey)
    entry.money = GetMoney() or 0
end

function ns.ScanProfessions()
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then
        if not professionAPINoticeShown then
            print("|cffffd100ForeverBankTracker:|r " .. L["PROFESSIONS_API_UNAVAILABLE"])
            professionAPINoticeShown = true
        end
        return false
    end

    local charKey = ns.GetCharKey()
    local entry = ns.EnsureCharEntry(charKey)
    local primaryProfession1, primaryProfession2, archaeology, fishing, cooking = GetProfessions()
    local professionIndices = {
        { index = primaryProfession1, isPrimary = true },
        { index = primaryProfession2, isPrimary = true },
        { index = archaeology },
        { index = fishing },
        { index = cooking },
    }
    local previousProfessions = type(entry.professions) == "table" and entry.professions or {}
    local professions = {}

    for _, professionEntry in ipairs(professionIndices) do
        if professionEntry.index then
            local name, _, skillLevel, maxSkillLevel, _, _, skillLine, _, _, expansionName =
                GetProfessionInfo(professionEntry.index)
            if name then
                local recipes
                for _, previousProfession in ipairs(previousProfessions) do
                    if type(previousProfession) == "table"
                        and ((skillLine and previousProfession.skillLineID == skillLine)
                            or previousProfession.name == name) then
                        recipes = previousProfession.recipes
                        break
                    end
                end

                table.insert(professions, {
                    name = name,
                    skillLineID = skillLine,
                    isPrimary = professionEntry.isPrimary or false,
                    skillLevel = skillLevel or 0,
                    maxSkillLevel = maxSkillLevel or 0,
                    recipes = recipes,
                })
            end
        end
    end

    table.sort(professions, function(left, right)
        return left.name < right.name
    end)

    entry.professions = professions
    return true
end

local function GetRecipeReagentData(recipeID)
    if type(C_TradeSkillUI.GetRecipeSchematic) ~= "function" then return nil end

    local schematic = C_TradeSkillUI.GetRecipeSchematic(recipeID, false)
    if type(schematic) ~= "table" or type(schematic.reagentSlotSchematics) ~= "table" then
        return nil
    end

    local reagentData = {
        slots = {},
        hasUntrackedRequiredCosts = false,
    }

    for _, slot in ipairs(schematic.reagentSlotSchematics) do
        if type(slot) == "table" and slot.required == true then
            local quantityRequired = tonumber(slot.quantityRequired) or 0
            local options = {}
            local seenItemIDs = {}

            for _, reagent in ipairs(slot.reagents or {}) do
                local itemID = type(reagent) == "table" and tonumber(reagent.itemID)
                if itemID and not seenItemIDs[itemID] then
                    seenItemIDs[itemID] = true
                    table.insert(options, {
                        itemID = itemID,
                        name = C_Item.GetItemNameByID(itemID),
                    })
                end
            end

            if quantityRequired > 0 and #options > 0 then
                table.insert(reagentData.slots, {
                    quantityRequired = quantityRequired,
                    options = options,
                })
            elseif quantityRequired > 0 then
                reagentData.hasUntrackedRequiredCosts = true
            end
        end
    end

    return reagentData
end

function ns.ScanCurrentTradeSkillRecipes()
    if type(C_TradeSkillUI) ~= "table" then return false end
    if type(C_TradeSkillUI.GetAllRecipeIDs) ~= "function"
        or type(C_TradeSkillUI.GetTradeSkillLineForRecipe) ~= "function"
        or type(C_TradeSkillUI.GetRecipeInfo) ~= "function" then
        return false
    end

    local recipeIDs = C_TradeSkillUI.GetAllRecipeIDs()
    if type(recipeIDs) ~= "table" then
        return false
    end

    local recipesBySkillLine = {}
    for _, recipeID in ipairs(recipeIDs) do
        local recipeInfo = C_TradeSkillUI.GetRecipeInfo(recipeID)
        if type(recipeInfo) == "table"
            and recipeInfo.learned
            and type(recipeInfo.name) == "string"
            and recipeInfo.name ~= "" then
            local skillLineID, skillLineName = C_TradeSkillUI.GetTradeSkillLineForRecipe(recipeID)
            local skillLineKey = skillLineID or skillLineName
            if skillLineKey then
                recipesBySkillLine[skillLineKey] = recipesBySkillLine[skillLineKey] or {
                    skillLineID = skillLineID,
                    name = skillLineName,
                    recipes = {},
                }
                table.insert(recipesBySkillLine[skillLineKey].recipes, {
                    recipeID = recipeID,
                    name = recipeInfo.name,
                    reagents = GetRecipeReagentData(recipeID),
                })
            end
        end
    end

    local charKey = ns.GetCharKey()
    local entry = ns.EnsureCharEntry(charKey)
    entry.professions = type(entry.professions) == "table" and entry.professions or {}

    local updated = false
    for _, recipeGroup in pairs(recipesBySkillLine) do
        table.sort(recipeGroup.recipes, function(left, right)
            return left.name < right.name
        end)

        local profession
        for _, candidate in ipairs(entry.professions) do
            if (recipeGroup.skillLineID and candidate.skillLineID == recipeGroup.skillLineID)
                or (recipeGroup.name and candidate.name == recipeGroup.name) then
                profession = candidate
                break
            end
        end

        if not profession and recipeGroup.name then
            profession = {
                name = recipeGroup.name,
                skillLineID = recipeGroup.skillLineID,
                isPrimary = false,
                skillLevel = 0,
                maxSkillLevel = 0,
            }
            table.insert(entry.professions, profession)
        end

        if profession then
            local previousRecipes = {}
            for _, previousRecipe in ipairs(profession.recipes or {}) do
                if type(previousRecipe) == "table" and previousRecipe.recipeID then
                    previousRecipes[previousRecipe.recipeID] = previousRecipe
                end
            end
            for _, recipe in ipairs(recipeGroup.recipes) do
                if not recipe.reagents then
                    local previousRecipe = previousRecipes[recipe.recipeID]
                    recipe.reagents = previousRecipe and previousRecipe.reagents
                end
            end

            profession.skillLineID = recipeGroup.skillLineID or profession.skillLineID
            profession.recipes = recipeGroup.recipes
            updated = true
        end
    end

    if updated then
        table.sort(entry.professions, function(left, right)
            return tostring(left.name) < tostring(right.name)
        end)
    end
    return updated
end

function ns.RefreshUIIfShown()
    if ns.mainFrame and ns.mainFrame:IsShown() and ns.UpdateDisplay then
        ns.UpdateDisplay()
    end
end

--------------------------------------------------------------------------------
-- Accountweite Item-Bestandsabfrage für Tooltips (über Item-ID)
--------------------------------------------------------------------------------
function ns.GetAccountItemCounts(targetItemID)
    if not targetItemID then return {}, 0 end

    local results = {}
    local grandTotal = 0

    local keys = {}
    for k, v in pairs(ForeverBankDB) do
        if type(v) == "table" then
            table.insert(keys, k)
        end
    end
    table.sort(keys)

    for _, charKey in ipairs(keys) do
        local data = ForeverBankDB[charKey]
        local bankCount = 0
        local bagCount = 0
        local equipCount = 0

        for _, item in ipairs(data.bank or {}) do
            local id = item.itemID or ns.ExtractItemID(item.link)
            if id == targetItemID then
                bankCount = bankCount + (item.count or 1)
            end
        end

        for _, item in ipairs(data.bags or {}) do
            local id = item.itemID or ns.ExtractItemID(item.link)
            if id == targetItemID then
                bagCount = bagCount + (item.count or 1)
            end
        end

        for _, item in ipairs(data.equip or {}) do
            local id = item.itemID or ns.ExtractItemID(item.link)
            if id == targetItemID then
                equipCount = equipCount + (item.count or 1)
            end
        end

        local charTotal = bankCount + bagCount + equipCount
        if charTotal > 0 then
            grandTotal = grandTotal + charTotal
            table.insert(results, {
                charKey = charKey,
                shortName = ns.GetCharacterName(charKey),
                class = data.class,
                bank = bankCount,
                bags = bagCount,
                equip = equipCount,
                total = charTotal
            })
        end
    end

    return results, grandTotal
end

function ns.GetItemCategory(item)
    local itemID = tonumber(item.itemID) or ns.ExtractItemID(item.link)
    if not itemID then return "OTHER" end

    local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(itemID)
    if classID == 0 then return "CONSUMABLES" end
    if classID == 7 then return "MATERIALS" end
    return "OTHER"
end

function ns.GetOrganizerItems()
    local groupedItems = {}

    local function AddInventoryItems(charKey, inventoryType, items)
        for _, item in ipairs(items or {}) do
            local itemID = tonumber(item.itemID) or ns.ExtractItemID(item.link)
            if itemID then
                local grouped = groupedItems[itemID]
                if not grouped then
                    grouped = {
                        item = {
                            itemID = itemID,
                            link = item.link,
                            icon = item.icon,
                            quality = item.quality,
                            name = item.name,
                            count = 0,
                        },
                        locations = {},
                        total = 0,
                    }
                    groupedItems[itemID] = grouped
                end

                local count = tonumber(item.count) or 1
                local locationKey = charKey .. "\0" .. inventoryType
                local location = grouped.locations[locationKey]
                if not location then
                    location = {
                        charKey = charKey,
                        inventoryType = inventoryType,
                        count = 0,
                    }
                    grouped.locations[locationKey] = location
                end
                location.count = location.count + count
                grouped.total = grouped.total + count
            end
        end
    end

    for charKey, data in pairs(ForeverBankDB) do
        if type(data) == "table" then
            AddInventoryItems(charKey, "BAGS", data.bags)
            AddInventoryItems(charKey, "BANK", data.bank)
        end
    end

    local results = {}
    for _, grouped in pairs(groupedItems) do
        local inventoryCount = 0
        local locations = {}
        for _, location in pairs(grouped.locations) do
            inventoryCount = inventoryCount + 1
            table.insert(locations, location)
        end
        table.sort(locations, function(a, b)
            if a.charKey == b.charKey then
                return a.inventoryType < b.inventoryType
            end
            return a.charKey < b.charKey
        end)
        grouped.item.count = grouped.total
        grouped.inventoryCount = inventoryCount
        grouped.locations = locations
        table.insert(results, grouped)
    end

    table.sort(results, function(a, b)
        local nameA = (a.item.name or ""):lower()
        local nameB = (b.item.name or ""):lower()
        if nameA == nameB then
            return a.item.itemID < b.item.itemID
        end
        return nameA < nameB
    end)

    return results
end

local function AppendAccountCountsToTooltip(tooltip, itemID)
    if not tooltip or not itemID then return end
    if tooltip._fbtLastItemID == itemID then return end

    local results, grandTotal = ns.GetAccountItemCounts(itemID)
    if grandTotal <= 0 or #results == 0 then return end

    tooltip._fbtLastItemID = itemID
    tooltip:AddLine(" ")
    tooltip:AddLine("|cffffd100" .. L["TOOLTIP_HEADER"] .. ":|r")

    for _, entry in ipairs(results) do
        local color = RAID_CLASS_COLORS[entry.class] or { r = 0.85, g = 0.85, b = 0.85 }
        local hex = string.format("|cff%02x%02x%02x", color.r * 255, color.g * 255, color.b * 255)

        local locParts = {}
        if entry.bank > 0 then
            table.insert(locParts, entry.bank .. " " .. L["TOOLTIP_LOC_BANK"])
        end
        if entry.bags > 0 then
            table.insert(locParts, entry.bags .. " " .. L["TOOLTIP_LOC_BAGS"])
        end
        if entry.equip > 0 then
            table.insert(locParts, entry.equip .. " " .. L["TOOLTIP_LOC_EQUIP"])
        end

        local leftText = "  " .. hex .. entry.shortName .. "|r"
        local rightText = "|cffffffff" .. table.concat(locParts, ", ") .. "|r"
        tooltip:AddDoubleLine(leftText, rightText)
    end

    if #results > 1 then
        tooltip:AddDoubleLine(
            "  |cffaaaaaa" .. L["TOOLTIP_TOTAL"] .. ":|r",
            "|cffffd100" .. grandTotal .. "|r"
        )
    end

    tooltip:Show()
end

local function HookItemTooltips()
    local function ResetGuard(tt)
        tt._fbtLastItemID = nil
    end

    GameTooltip:HookScript("OnTooltipCleared", ResetGuard)
    if ItemRefTooltip then
        ItemRefTooltip:HookScript("OnTooltipCleared", ResetGuard)
    end

    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            if tooltip == GameTooltip or tooltip == ItemRefTooltip then
                local itemID = data and data.id
                if not itemID and tooltip.GetItem then
                    local _, link = tooltip:GetItem()
                    itemID = ns.ExtractItemID(link)
                end
                AppendAccountCountsToTooltip(tooltip, itemID)
            end
        end)
    else
        local function OnSetItem(tooltip)
            local _, link = tooltip:GetItem()
            local itemID = ns.ExtractItemID(link)
            AppendAccountCountsToTooltip(tooltip, itemID)
        end
        GameTooltip:HookScript("OnTooltipSetItem", OnSetItem)
        if ItemRefTooltip then
            ItemRefTooltip:HookScript("OnTooltipSetItem", OnSetItem)
        end
    end
end

HookItemTooltips()

--------------------------------------------------------------------------------
-- Event-Handler (Code-Behind)
--------------------------------------------------------------------------------
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_MONEY")
eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventFrame:RegisterEvent("SKILL_LINES_CHANGED")
eventFrame:RegisterEvent("BANKFRAME_OPENED")
eventFrame:RegisterEvent("BANKFRAME_CLOSED")
eventFrame:RegisterEvent("BAG_UPDATE")
eventFrame:RegisterEvent("TRADE_SKILL_SHOW")

eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "PLAYER_LOGIN" then
        ns.state.selectedChar = ns.GetCharKey()
        ns.EnsureCharEntry(ns.state.selectedChar)
        ns.ScanPlayerBags()
        ns.ScanEquipment()
        ns.ScanProfessions()
        if ns.PositionMinimapButton then
            ns.PositionMinimapButton()
            C_Timer.After(0.5, ns.PositionMinimapButton)
        end
    elseif event == "PLAYER_MONEY" then
        ns.UpdateMoney()
        ns.RefreshUIIfShown()
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        ns.ScanEquipment()
        ns.RefreshUIIfShown()
    elseif event == "SKILL_LINES_CHANGED" then
        if ns.ScanProfessions() then
            ns.RefreshUIIfShown()
        end
    elseif event == "BANKFRAME_OPENED" then
        ns.state.isBankOpen = true
        ns.ScanBank()
        ns.RefreshUIIfShown()
    elseif event == "BANKFRAME_CLOSED" then
        ns.state.isBankOpen = false
    elseif event == "BAG_UPDATE" then
        local bagID = arg1
        if bagID and bagID >= 0 and bagID <= 4 then
            ns.ScanPlayerBags()
            ns.RefreshUIIfShown()
        elseif ns.state.isBankOpen and bagID and (bagID == -1 or (bagID >= 5 and bagID <= 10)) then
            ns.ScanBank()
            ns.RefreshUIIfShown()
        end
    elseif event == "TRADE_SKILL_SHOW" then
        C_Timer.After(0.1, function()
            if ns.ScanCurrentTradeSkillRecipes() then
                ns.RefreshUIIfShown()
            end
        end)
    end
end)
