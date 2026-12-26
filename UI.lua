local addonName, ns = ...
local L = ns.L
local state = ns.state

--------------------------------------------------------------------------------
-- UI-Hilfsfunktionen für Rahmen & Slots
--------------------------------------------------------------------------------
local BACKDROP_DARK = {
    bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 }
}

local BACKDROP_SLOT = {
    bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    tile = false, edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 }
}

local ruleMenu
local ShowMailRuleMenu

local function ApplyBackdrop(f, bgR, bgG, bgB, bgA, borderR, borderG, borderB, borderA)
    if not f.SetBackdrop then Mixin(f, BackdropTemplateMixin) end
    f:SetBackdrop(BACKDROP_DARK)
    f:SetBackdropColor(bgR or 0.07, bgG or 0.08, bgB or 0.11, bgA or 0.92)
    f:SetBackdropBorderColor(borderR or 0.35, borderG or 0.35, borderB or 0.42, borderA or 0.9)
end
ns.ApplyBackdrop = ApplyBackdrop

local function SetSafeTexture(tex, primaryPath, fallbackPath)
    if not tex or not tex.SetTexture then return end
    local ok = pcall(tex.SetTexture, tex, primaryPath)
    if not ok or not tex:GetTexture() then
        pcall(tex.SetTexture, tex, fallbackPath or ns.FALLBACK_ICON_PATH)
    end
end

local function GetLocalizedItemSource(item, fallbackType)
    local st = item.sourceType or fallbackType
    if st == "BANK" then
        return L["SOURCE_BANK"]
    elseif st == "BAGS" then
        return L["SOURCE_BAG"]
    elseif st == "EQUIP" then
        if item.slotLabelKey then
            return string.format(L["SOURCE_EQUIP_FMT"], L[item.slotLabelKey])
        end
        return L["SOURCE_EQUIP"]
    end
    return item.source or L["SOURCE_BANK"]
end

local function CreateRuleMenu()
    if ruleMenu then return ruleMenu end

    ruleMenu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    ruleMenu:SetFrameStrata("TOOLTIP")
    ruleMenu:SetClampedToScreen(true)
    ruleMenu:SetWidth(250)
    ruleMenu:EnableMouse(true)
    ApplyBackdrop(ruleMenu, 0.06, 0.07, 0.09, 0.98, 0.55, 0.45, 0.20, 1)

    ruleMenu.title = ruleMenu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    ruleMenu.title:SetPoint("TOPLEFT", 10, -8)
    ruleMenu.title:SetPoint("TOPRIGHT", -10, -8)
    ruleMenu.title:SetJustifyH("LEFT")

    ruleMenu.rows = {}
    ruleMenu:Hide()
    return ruleMenu
end

local function AddRuleMenuRow(menu, index, label, targetCharKey, itemID)
    local row = menu.rows[index]
    if not row then
        row = CreateFrame("Button", nil, menu, "BackdropTemplate")
        row:SetHeight(22)
        ApplyBackdrop(row, 0.12, 0.13, 0.17, 0.95, 0.28, 0.28, 0.34, 0.8)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", 8, 0)
        row.label:SetPoint("RIGHT", -8, 0)
        row.label:SetJustifyH("LEFT")
        row:SetScript("OnEnter", function(self)
            self:SetBackdropColor(0.22, 0.24, 0.34, 1)
        end)
        row:SetScript("OnLeave", function(self)
            self:SetBackdropColor(0.12, 0.13, 0.17, 0.95)
        end)
        menu.rows[index] = row
    end

    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 8, -30 - (index - 1) * 25)
    row:SetPoint("TOPRIGHT", -8, -30 - (index - 1) * 25)
    row.label:SetText(label)
    row:SetScript("OnClick", function()
        if ns.SetMailRule(itemID, targetCharKey) then
            menu:Hide()
            ns.UpdateDisplay()
            if ns.RefreshMailPanel then
                ns.RefreshMailPanel()
            end
        end
    end)
    row:Show()
end

ShowMailRuleMenu = function(owner, itemID)
    local menu = CreateRuleMenu()
    local recipients = ns.GetMailRecipients()
    local rowCount = 0

    menu.title:SetText(L["RULE_SET_RECIPIENT"])
    menu.itemID = itemID

    rowCount = rowCount + 1
    AddRuleMenuRow(menu, rowCount, L["RULE_REMOVE"], nil, itemID)

    if #recipients == 0 then
        rowCount = rowCount + 1
        AddRuleMenuRow(menu, rowCount, L["RULE_NO_RECIPIENTS"], nil, itemID)
        menu.rows[rowCount]:Disable()
        menu.rows[rowCount]:SetAlpha(0.6)
    else
        for _, charKey in ipairs(recipients) do
            rowCount = rowCount + 1
            AddRuleMenuRow(menu, rowCount, ns.GetCharacterName(charKey), charKey, itemID)
            menu.rows[rowCount]:Enable()
            menu.rows[rowCount]:SetAlpha(1)
        end
    end

    for index = rowCount + 1, #menu.rows do
        menu.rows[index]:Hide()
    end

    menu:SetHeight(38 + rowCount * 25)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
    menu:Show()
end

local function StyleSlotButton(btn, size)
    btn:SetSize(size, size)
    if not btn.SetBackdrop then Mixin(btn, BackdropTemplateMixin) end
    btn:SetBackdrop(BACKDROP_SLOT)
    btn:SetBackdropColor(0.05, 0.05, 0.07, 0.95)
    btn:SetBackdropBorderColor(0.28, 0.28, 0.32, 1)

    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", 2, -2)
    btn.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    btn.count = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    btn.count:SetPoint("BOTTOMRIGHT", -2, 2)
    btn.count:SetJustifyH("RIGHT")

    btn.badge = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    btn.badge:SetPoint("TOPLEFT", 3, -2)
    btn.badge:SetJustifyH("LEFT")

    btn.ruleIndicator = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    btn.ruleIndicator:SetPoint("TOPRIGHT", -3, -2)
    btn.ruleIndicator:SetTextColor(1, 0.82, 0.2)

    btn.hl = btn:CreateTexture(nil, "HIGHLIGHT")
    btn.hl:SetAllPoints(btn.icon)
    btn.hl:SetColorTexture(1, 1, 1, 0.22)

    btn:SetScript("OnEnter", function(self)
        if self.itemLink then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(self.itemLink)
            if self.extraLine then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(self.extraLine, 0.65, 0.85, 1)
            end
            if self.ruleTarget then
                GameTooltip:AddLine(
                    string.format(L["RULE_TARGET_FMT"], ns.GetCharacterName(self.ruleTarget)),
                    1, 0.82, 0.2
                )
            else
                GameTooltip:AddLine(L["RULE_RIGHT_CLICK_HINT"], 0.75, 0.85, 1)
            end
            GameTooltip:Show()
        elseif self.tooltipTitle then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(self.tooltipTitle, 1, 0.82, 0)
            if self.tooltipSub then
                GameTooltip:AddLine(self.tooltipSub, 0.85, 0.85, 0.85)
            end
            GameTooltip:Show()
        end
    end)
    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetScript("OnClick", function(self, button)
        if button == "RightButton" and self.allowRule and self.itemID then
            GameTooltip:Hide()
            ShowMailRuleMenu(self, self.itemID)
        elseif button == "LeftButton" and IsModifiedClick("CHATLINK") and self.itemLink then
            ChatEdit_InsertLink(self.itemLink)
        end
    end)
end

--------------------------------------------------------------------------------
-- Hauptfenster
--------------------------------------------------------------------------------
local frame = CreateFrame("Frame", "ForeverBankTrackerFrame", UIParent, "BackdropTemplate")
frame:SetSize(740, 560)
frame:SetPoint("CENTER")
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
frame:SetFrameStrata("HIGH")
frame:Hide()
ApplyBackdrop(frame, 0.06, 0.07, 0.09, 0.96, 0.45, 0.42, 0.34, 1)

tinsert(UISpecialFrames, "ForeverBankTrackerFrame")
ns.mainFrame = frame
frame:HookScript("OnHide", function()
    if ruleMenu then
        ruleMenu:Hide()
    end
end)

-- Titelleiste mit Logo, Titel, Autor & Version
local titleBar = CreateFrame("Frame", nil, frame, "BackdropTemplate")
titleBar:SetHeight(34)
titleBar:SetPoint("TOPLEFT", 4, -4)
titleBar:SetPoint("TOPRIGHT", -4, -4)
ApplyBackdrop(titleBar, 0.11, 0.12, 0.16, 0.98, 0.35, 0.33, 0.28, 0.9)

local titleIcon = titleBar:CreateTexture(nil, "ARTWORK")
titleIcon:SetSize(24, 24)
titleIcon:SetPoint("LEFT", 10, 0)
SetSafeTexture(titleIcon, ns.MINIMAP_ICON_PATH, ns.FALLBACK_ICON_PATH)
titleIcon:SetTexCoord(0.04, 0.96, 0.04, 0.96)

local titleText = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
titleText:SetPoint("LEFT", titleIcon, "RIGHT", 8, 1)
titleText:SetText("|cffffd100" .. L["ADDON_TITLE"] .. "|r")

local metaBadge = titleBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
metaBadge:SetPoint("LEFT", titleText, "RIGHT", 10, -1)
metaBadge:SetText(
    "|cffffcc44" .. string.format(L["VERSION_FMT"], ns.VERSION) .. "|r" ..
    " |cff888888•|r " ..
    "|cffb8c4d8" .. string.format(L["AUTHOR_BY_FMT"], ns.AUTHOR) .. "|r"
)

local closeBtn = CreateFrame("Button", nil, titleBar, "UIPanelCloseButton")
closeBtn:SetPoint("RIGHT", -2, 0)
closeBtn:SetScript("OnClick", function() frame:Hide() end)

-- Suchleiste
local searchBox = CreateFrame("EditBox", nil, titleBar, "InputBoxTemplate")
searchBox:SetSize(195, 20)
searchBox:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
searchBox:SetAutoFocus(false)

local searchPlaceholder = searchBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
searchPlaceholder:SetPoint("LEFT", 6, 0)
searchPlaceholder:SetText(L["SEARCH_PLACEHOLDER"])

--------------------------------------------------------------------------------
-- Linke Seitenleiste: Charakter-Karten & Gesamtgold
--------------------------------------------------------------------------------
local sidebar = CreateFrame("Frame", nil, frame, "BackdropTemplate")
sidebar:SetWidth(205)
sidebar:SetPoint("TOPLEFT", titleBar, "BOTTOMLEFT", 2, -4)
sidebar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 6, 6)
ApplyBackdrop(sidebar, 0.08, 0.09, 0.12, 0.95, 0.28, 0.28, 0.34, 0.9)

local sideHeader = sidebar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
sideHeader:SetPoint("TOPLEFT", 12, -10)
sideHeader:SetText("|cffaaaaaa" .. L["SIDEBAR_HEADER"] .. "|r")

local totalGoldBox = CreateFrame("Frame", nil, sidebar, "BackdropTemplate")
totalGoldBox:SetHeight(44)
totalGoldBox:SetPoint("BOTTOMLEFT", 6, 6)
totalGoldBox:SetPoint("BOTTOMRIGHT", -6, 6)
ApplyBackdrop(totalGoldBox, 0.12, 0.11, 0.09, 0.95, 0.55, 0.45, 0.20, 0.9)

local totalGoldLabel = totalGoldBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
totalGoldLabel:SetPoint("TOPLEFT", 10, -6)
totalGoldLabel:SetText("|cffcccccc" .. L["TOTAL_GOLD_LABEL"] .. "|r")

local totalGoldValue = totalGoldBox:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
totalGoldValue:SetPoint("BOTTOMLEFT", 10, 6)
totalGoldValue:SetText("0g")

local charScroll = CreateFrame("ScrollFrame", nil, sidebar, "UIPanelScrollFrameTemplate")
charScroll:SetPoint("TOPLEFT", 6, -26)
charScroll:SetPoint("BOTTOMRIGHT", totalGoldBox, "TOPRIGHT", -22, 6)

local charContent = CreateFrame("Frame", nil, charScroll)
charContent:SetSize(165, 1)
charScroll:SetScrollChild(charContent)

local charCards = {}
local function GetCharCard(index)
    if not charCards[index] then
        local card = CreateFrame("Button", nil, charContent, "BackdropTemplate")
        card:SetSize(166, 44)
        card:SetPoint("TOPLEFT", 0, -(index - 1) * 48)
        ApplyBackdrop(card, 0.12, 0.13, 0.17, 0.9, 0.25, 0.25, 0.30, 0.8)

        card.classIcon = card:CreateTexture(nil, "ARTWORK")
        card.classIcon:SetSize(26, 26)
        card.classIcon:SetPoint("LEFT", 8, 0)
        card.classIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")

        card.nameText = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        card.nameText:SetPoint("TOPLEFT", card.classIcon, "TOPRIGHT", 8, 1)
        card.nameText:SetWidth(120)
        card.nameText:SetJustifyH("LEFT")

        card.goldText = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        card.goldText:SetPoint("BOTTOMLEFT", card.classIcon, "BOTTOMRIGHT", 8, -1)
        card.goldText:SetWidth(120)
        card.goldText:SetJustifyH("LEFT")

        card.hl = card:CreateTexture(nil, "HIGHLIGHT")
        card.hl:SetAllPoints()
        card.hl:SetColorTexture(1, 1, 1, 0.06)

        charCards[index] = card
    end
    return charCards[index]
end

--------------------------------------------------------------------------------
-- Rechter Hauptbereich: Tabs, Info-Leiste & Inhalts-Container
--------------------------------------------------------------------------------
local mainArea = CreateFrame("Frame", nil, frame, "BackdropTemplate")
mainArea:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 4, 0)
mainArea:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 6)
ApplyBackdrop(mainArea, 0.08, 0.09, 0.12, 0.95, 0.28, 0.28, 0.34, 0.9)

local tabDefs = {
    { key = "BANK",  labelKey = "TAB_BANK" },
    { key = "BAGS",  labelKey = "TAB_BAGS" },
    { key = "EQUIP", labelKey = "TAB_EQUIP" },
    { key = "ALL",   labelKey = "TAB_ALL" },
    { key = "ORGANIZER", labelKey = "TAB_ORGANIZER" },
    { key = "PROFESSIONS", labelKey = "TAB_PROFESSIONS" },
}

local tabButtons = {}
for i, def in ipairs(tabDefs) do
    local tab = CreateFrame("Button", nil, mainArea, "BackdropTemplate")
    tab:SetSize(80, 28)
    if i == 1 then
        tab:SetPoint("TOPLEFT", 10, -8)
    else
        tab:SetPoint("LEFT", tabButtons[i - 1], "RIGHT", 4, 0)
    end
    ApplyBackdrop(tab, 0.13, 0.14, 0.18, 0.95, 0.3, 0.3, 0.36, 0.9)
    tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    tab.label:SetPoint("CENTER")
    tab.label:SetText(L[def.labelKey])
    tab.modeKey = def.key
    tabButtons[i] = tab
end

local organizerCategoryDefs = {
    { key = "ALL", labelKey = "FILTER_CATEGORY_ALL", width = 50 },
    { key = "MATERIALS", labelKey = "FILTER_CATEGORY_MATERIALS", width = 92 },
    { key = "CONSUMABLES", labelKey = "FILTER_CATEGORY_CONSUMABLES", width = 96 },
    { key = "OTHER", labelKey = "FILTER_CATEGORY_OTHER", width = 72 },
}

local duplicateFilterButton = CreateFrame("Button", nil, mainArea, "BackdropTemplate")
duplicateFilterButton:SetSize(155, 24)
duplicateFilterButton:SetPoint("TOPLEFT", 10, -38)
ApplyBackdrop(duplicateFilterButton, 0.13, 0.14, 0.18, 0.95, 0.3, 0.3, 0.36, 0.9)
duplicateFilterButton.label = duplicateFilterButton:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
duplicateFilterButton.label:SetPoint("CENTER")

local organizerCategoryButtons = {}
for i, def in ipairs(organizerCategoryDefs) do
    local button = CreateFrame("Button", nil, mainArea, "BackdropTemplate")
    button:SetSize(def.width, 24)
    if i == 1 then
        button:SetPoint("LEFT", duplicateFilterButton, "RIGHT", 4, 0)
    else
        button:SetPoint("LEFT", organizerCategoryButtons[i - 1], "RIGHT", 4, 0)
    end
    ApplyBackdrop(button, 0.13, 0.14, 0.18, 0.95, 0.3, 0.3, 0.36, 0.9)
    button.label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.label:SetPoint("CENTER")
    button.label:SetText(L[def.labelKey])
    button.categoryKey = def.key
    organizerCategoryButtons[i] = button
end

local function UpdateOrganizerFilterButtons()
    local statusKey = state.organizerDuplicatesOnly and "FILTER_ON" or "FILTER_OFF"
    duplicateFilterButton.label:SetText(L["FILTER_DUPLICATES"] .. ": " .. L[statusKey])

    for _, button in ipairs(organizerCategoryButtons) do
        if button.categoryKey == state.organizerCategory then
            button:SetBackdropColor(0.22, 0.24, 0.34, 1)
            button:SetBackdropBorderColor(0.95, 0.78, 0.25, 1)
            button.label:SetTextColor(1, 0.85, 0.15)
        else
            button:SetBackdropColor(0.12, 0.13, 0.17, 0.9)
            button:SetBackdropBorderColor(0.28, 0.28, 0.34, 0.8)
            button.label:SetTextColor(0.75, 0.75, 0.8)
        end
    end
end

local subHeader = CreateFrame("Frame", nil, mainArea, "BackdropTemplate")
subHeader:SetHeight(26)
subHeader:SetPoint("TOPLEFT", 10, -66)
subHeader:SetPoint("TOPRIGHT", -10, -66)
ApplyBackdrop(subHeader, 0.11, 0.12, 0.15, 0.85, 0.22, 0.22, 0.26, 0.7)

local subHeaderLeft = subHeader:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
subHeaderLeft:SetPoint("LEFT", 10, 0)

local subHeaderRight = subHeader:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
subHeaderRight:SetPoint("RIGHT", -10, 0)

local itemScroll = CreateFrame("ScrollFrame", nil, mainArea, "UIPanelScrollFrameTemplate")
itemScroll:SetPoint("TOPLEFT", subHeader, "BOTTOMLEFT", 0, -6)
itemScroll:SetPoint("BOTTOMRIGHT", mainArea, "BOTTOMRIGHT", -28, 10)

local itemContent = CreateFrame("Frame", nil, itemScroll)
itemContent:SetSize(475, 1)
itemScroll:SetScrollChild(itemContent)

-- Paperdoll-Container (Ausrüstungs-Ansicht)
local paperdollFrame = CreateFrame("Frame", nil, mainArea, "BackdropTemplate")
paperdollFrame:SetPoint("TOPLEFT", subHeader, "BOTTOMLEFT", 0, -6)
paperdollFrame:SetPoint("BOTTOMRIGHT", mainArea, "BOTTOMRIGHT", -10, 10)
ApplyBackdrop(paperdollFrame, 0.06, 0.07, 0.09, 0.9, 0.25, 0.25, 0.30, 0.8)
paperdollFrame:Hide()

local pdCenterTitle = paperdollFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
pdCenterTitle:SetPoint("TOP", 0, -18)

local pdCenterSub = paperdollFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
pdCenterSub:SetPoint("TOP", pdCenterTitle, "BOTTOM", 0, -4)

local pdCenterModelHint = paperdollFrame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
pdCenterModelHint:SetPoint("CENTER", 0, 10)
pdCenterModelHint:SetWidth(180)
pdCenterModelHint:SetText(L["PAPERDOLL_HINT"])

local paperdollSlotWidgets = {}

local function CreatePaperdollSlot(slotInfo, side, index)
    local holder = CreateFrame("Frame", nil, paperdollFrame)
    holder:SetSize(145, 42)

    local btn = CreateFrame("Button", nil, holder, "BackdropTemplate")
    StyleSlotButton(btn, 38)
    btn.emptyIcon = slotInfo.icon

    local lbl = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lbl:SetWidth(98)

    local localizedLabel = L[slotInfo.labelKey]

    if side == "LEFT" then
        holder:SetPoint("TOPLEFT", 16, -14 - (index - 1) * 46)
        btn:SetPoint("LEFT", 0, 0)
        lbl:SetPoint("LEFT", btn, "RIGHT", 8, 0)
        lbl:SetJustifyH("LEFT")
    elseif side == "RIGHT" then
        holder:SetPoint("TOPRIGHT", -16, -14 - (index - 1) * 46)
        btn:SetPoint("RIGHT", 0, 0)
        lbl:SetPoint("RIGHT", btn, "LEFT", -8, 0)
        lbl:SetJustifyH("RIGHT")
    elseif side == "BOTTOM" then
        local totalW = 3 * 46
        local startX = -totalW / 2 + 23
        holder:SetSize(44, 58)
        holder:SetPoint("BOTTOM", paperdollFrame, "BOTTOM", startX + (index - 1) * 48, 12)
        btn:SetPoint("TOP", 0, 0)
        lbl:SetPoint("TOP", btn, "BOTTOM", 0, -2)
        lbl:SetWidth(54)
        lbl:SetJustifyH("CENTER")
    end

    lbl:SetText("|cff888888" .. localizedLabel .. "|r")
    btn.slotLabelWidget = lbl
    btn.defaultLabel = localizedLabel
    paperdollSlotWidgets[slotInfo.id] = btn
end

for i, s in ipairs(ns.PAPERDOLL_LEFT) do CreatePaperdollSlot(s, "LEFT", i) end
for i, s in ipairs(ns.PAPERDOLL_RIGHT) do CreatePaperdollSlot(s, "RIGHT", i) end
for i, s in ipairs(ns.PAPERDOLL_BOTTOM) do CreatePaperdollSlot(s, "BOTTOM", i) end

--------------------------------------------------------------------------------
-- Widget-Pools für Slot-Grid & Gruppen-Header
--------------------------------------------------------------------------------
local slotPool = {}
local headerPool = {}
local professionRowPool = {}
local characterExpanded = {}
local professionExpanded = {}
local recipeExpanded = {}
local reagentExpanded = {}
local lastRenderedViewMode

local function GetSlotWidget(idx)
    if not slotPool[idx] then
        local btn = CreateFrame("Button", nil, itemContent, "BackdropTemplate")
        StyleSlotButton(btn, 40)
        slotPool[idx] = btn
    end
    return slotPool[idx]
end

local function GetHeaderWidget(idx)
    if not headerPool[idx] then
        local hdr = CreateFrame("Frame", nil, itemContent, "BackdropTemplate")
        hdr:SetSize(465, 22)
        ApplyBackdrop(hdr, 0.13, 0.14, 0.19, 0.9, 0.25, 0.25, 0.30, 0.6)
        hdr.text = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        hdr.text:SetPoint("LEFT", 8, 0)
        headerPool[idx] = hdr
    end
    return headerPool[idx]
end

local function HideAllContentWidgets()
    for _, w in ipairs(slotPool) do w:Hide() end
    for _, w in ipairs(headerPool) do w:Hide() end
    for _, w in ipairs(professionRowPool) do w:Hide() end
end

local function GetProfessionRowWidget(idx)
    if not professionRowPool[idx] then
        local row = CreateFrame("Frame", nil, itemContent, "BackdropTemplate")
        row:SetSize(465, 22)
        ApplyBackdrop(row, 0.10, 0.11, 0.15, 0.85, 0.22, 0.22, 0.28, 0.6)

        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.name:SetPoint("LEFT", 8, 0)
        row.name:SetJustifyH("LEFT")
        row.name:SetWordWrap(false)

        row.skill = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.skill:SetPoint("RIGHT", -8, 0)
        row.skill:SetWidth(90)
        row.skill:SetJustifyH("RIGHT")
        row.skill:SetWordWrap(false)
        row.name:SetPoint("RIGHT", row.skill, "LEFT", -8, 0)

        row:EnableMouse(true)
        row:SetScript("OnEnter", function(self)
            if self.expandable then
                self:SetBackdropColor(0.16, 0.17, 0.22, 0.95)
            end
        end)
        row:SetScript("OnLeave", function(self)
            self:SetBackdropColor(0.10, 0.11, 0.15, 0.85)
        end)

        professionRowPool[idx] = row
    end
    return professionRowPool[idx]
end

--------------------------------------------------------------------------------
-- Render-Logik
--------------------------------------------------------------------------------
local function ApplySlotItemData(btn, item, badgeText, extraLine)
    local itemID = tonumber(item.itemID) or ns.ExtractItemID(item.link)
    local ruleTarget = itemID and ns.GetMailRule(itemID)
    btn.itemLink = item.link
    btn.itemID = itemID
    btn.allowRule = true
    btn.ruleTarget = ruleTarget
    btn.tooltipTitle = item.name
    btn.tooltipSub = extraLine
    btn.extraLine = extraLine
    btn.icon:SetTexture(item.icon or ns.FALLBACK_ICON_PATH)

    local q = item.quality or ns.GetQualityFromLink(item.link)
    local qc = ns.QUALITY_COLORS[q] or ns.QUALITY_COLORS[1]
    btn:SetBackdropBorderColor(qc[1], qc[2], qc[3], 1)

    if item.count and item.count > 1 then
        btn.count:SetText(item.count)
    else
        btn.count:SetText("")
    end

    btn.badge:SetText(badgeText or "")
    btn.ruleIndicator:SetText(ruleTarget and "R" or "")
end

local function RenderSidebar(isSearching)
    for _, c in ipairs(charCards) do c:Hide() end

    local keys = {}
    for k, v in pairs(ForeverBankDB) do
        if type(v) == "table" then
            table.insert(keys, k)
        end
    end
    table.sort(keys)

    if not state.selectedChar or type(ForeverBankDB[state.selectedChar]) ~= "table" then
        state.selectedChar = keys[1]
    end

    for i, charKey in ipairs(keys) do
        local data = ForeverBankDB[charKey]
        local card = GetCharCard(i)
        local shortName = ns.GetCharacterName(charKey)
        local color = RAID_CLASS_COLORS[data.class] or { r = 0.85, g = 0.85, b = 0.85 }
        local hex = string.format("|cff%02x%02x%02x", color.r * 255, color.g * 255, color.b * 255)

        local coords = CLASS_ICON_TCOORDS and data.class and CLASS_ICON_TCOORDS[data.class]
        if coords then
            card.classIcon:SetTexCoord(unpack(coords))
        else
            card.classIcon:SetTexCoord(0, 1, 0, 1)
        end

        local lvlStr = (data.level and data.level > 0) and (" |cff888888(" .. data.level .. ")|r") or ""
        card.nameText:SetText(hex .. shortName .. "|r" .. lvlStr)
        card.goldText:SetText(ns.FormatMoneyCompact(data.money or 0))

        if not isSearching and charKey == state.selectedChar then
            card:SetBackdropColor(0.18, 0.20, 0.28, 1)
            card:SetBackdropBorderColor(0.95, 0.78, 0.25, 1)
        else
            card:SetBackdropColor(0.11, 0.12, 0.16, 0.9)
            card:SetBackdropBorderColor(0.24, 0.24, 0.30, 0.8)
        end

        card:SetScript("OnClick", function()
            searchBox:SetText("")
            state.selectedChar = charKey
            ns.UpdateDisplay()
        end)

        card:Show()
    end

    charContent:SetHeight(math.max(1, #keys * 48))
    totalGoldValue:SetText(ns.FormatMoney(ns.GetTotalAccountMoney()))
end

local function RenderPaperdoll(data, charKey)
    itemScroll:Hide()
    paperdollFrame:Show()

    local shortName = ns.GetCharacterName(charKey)
    local color = RAID_CLASS_COLORS[data.class] or { r = 1, g = 1, b = 1 }
    local hex = string.format("|cff%02x%02x%02x", color.r * 255, color.g * 255, color.b * 255)
    local lvlStr = (data.level and data.level > 0) and string.format(L["LEVEL_FMT"], data.level) or ""

    pdCenterTitle:SetText(hex .. shortName .. "|r")
    pdCenterSub:SetText(lvlStr)

    local bySlot = data.equipBySlot or {}
    if not next(bySlot) and data.equip then
        for _, item in ipairs(data.equip) do
            if item.slotId then bySlot[item.slotId] = item end
        end
    end

    for slotId, btn in pairs(paperdollSlotWidgets) do
        local item = bySlot[slotId]
        if item then
            local srcLabel = GetLocalizedItemSource(item, "EQUIP")
            ApplySlotItemData(btn, item, "", srcLabel)
            btn.icon:SetDesaturated(false)
            btn.icon:SetAlpha(1)
            local q = item.quality or ns.GetQualityFromLink(item.link)
            local qc = ns.QUALITY_COLORS[q] or ns.QUALITY_COLORS[1]
            local qHex = string.format("|cff%02x%02x%02x", qc[1] * 255, qc[2] * 255, qc[3] * 255)
            local resolvedName = (item.link and C_Item.GetItemNameByID(item.link)) or item.name or btn.defaultLabel
            btn.slotLabelWidget:SetText(qHex .. resolvedName .. "|r")
        else
            btn.itemLink = nil
            btn.tooltipTitle = btn.defaultLabel
            btn.tooltipSub = L["EMPTY_SLOT"]
            btn.extraLine = nil
            btn.icon:SetTexture(btn.emptyIcon)
            btn.icon:SetDesaturated(true)
            btn.icon:SetAlpha(0.35)
            btn.count:SetText("")
            btn.badge:SetText("")
            btn:SetBackdropBorderColor(0.24, 0.24, 0.28, 0.8)
            btn.slotLabelWidget:SetText("|cff666666" .. btn.defaultLabel .. "|r")
        end
    end
end

local function RenderSlotGrid(sections)
    paperdollFrame:Hide()
    itemScroll:Show()
    HideAllContentWidgets()

    local COLS = 10
    local SLOT_STEP = 45
    local yOffset = 0
    local slotIdx = 0
    local hdrIdx = 0

    for _, sec in ipairs(sections) do
        if #sec.items > 0 then
            if sec.title then
                hdrIdx = hdrIdx + 1
                local hdr = GetHeaderWidget(hdrIdx)
                hdr:ClearAllPoints()
                hdr:SetPoint("TOPLEFT", 2, -yOffset)
                hdr.text:SetText(sec.title)
                hdr:Show()
                yOffset = yOffset + 26
            end

            for idx, entry in ipairs(sec.items) do
                slotIdx = slotIdx + 1
                local btn = GetSlotWidget(slotIdx)
                local col = (idx - 1) % COLS
                local row = math.floor((idx - 1) / COLS)

                btn:ClearAllPoints()
                btn:SetPoint("TOPLEFT", 4 + col * SLOT_STEP, -(yOffset + row * SLOT_STEP))

                ApplySlotItemData(btn, entry.item, entry.badge, entry.extraLine)
                btn:Show()
            end

            local totalRows = math.ceil(#sec.items / COLS)
            yOffset = yOffset + totalRows * SLOT_STEP + 8
        end
    end

    itemContent:SetHeight(math.max(1, yOffset))
end

local function GetSavedItemCounts()
    local counts = {}
    local countsByCharacter = {}

    local function AddItems(charKey, inventoryType, items)
        if type(items) ~= "table" then return end
        for _, item in ipairs(items) do
            if type(item) == "table" then
                local itemID = tonumber(item.itemID) or ns.ExtractItemID(item.link)
                if itemID then
                    local count = tonumber(item.count) or 1
                    counts[itemID] = (counts[itemID] or 0) + count
                    countsByCharacter[itemID] = countsByCharacter[itemID] or {}
                    countsByCharacter[itemID][charKey] = countsByCharacter[itemID][charKey] or {
                        bank = 0,
                        bags = 0,
                    }
                    countsByCharacter[itemID][charKey][inventoryType] =
                        countsByCharacter[itemID][charKey][inventoryType] + count
                end
            end
        end
    end

    for charKey, data in pairs(ForeverBankDB) do
        if type(data) == "table" then
            AddItems(charKey, "bags", data.bags)
            AddItems(charKey, "bank", data.bank)
        end
    end

    return counts, countsByCharacter
end

local function PositionProfessionRow(row, indent, yOffset)
    row:ClearAllPoints()
    row:SetWidth(math.max(1, itemContent:GetWidth() - indent - 8))
    row:SetPoint("TOPLEFT", indent, -yOffset)
end

local function RenderProfessionOverview(query)
    paperdollFrame:Hide()
    itemScroll:Show()
    HideAllContentWidgets()

    local characters = {}
    local savedItemCounts, savedItemCountsByCharacter = GetSavedItemCounts()
    local totalProfessions = 0
    for charKey, data in pairs(ForeverBankDB) do
        if type(data) == "table" then
            local characterName = ns.GetCharacterName(charKey)
            local characterMatches = query == ""
                or characterName:lower():find(query, 1, true) ~= nil
            local professions = {}
            for _, profession in ipairs(data.professions or {}) do
                local professionName = tostring(profession.name or "")
                local recipeMatches = false
                for _, recipe in ipairs(profession.recipes or {}) do
                    if tostring(recipe.name or ""):lower():find(query, 1, true) then
                        recipeMatches = true
                        break
                    end
                end
                if query == "" or characterMatches
                    or professionName:lower():find(query, 1, true)
                    or recipeMatches then
                    table.insert(professions, profession)
                end
            end

            if query == "" or characterMatches or #professions > 0 then
                table.insert(characters, {
                    charKey = charKey,
                    data = data,
                    name = characterName,
                    professions = professions,
                })
                totalProfessions = totalProfessions + #professions
            end
        end
    end
    table.sort(characters, function(left, right)
        return left.charKey < right.charKey
    end)

    subHeaderLeft:SetText(L["PROFESSIONS_HEADER"])
    subHeaderRight:SetText(string.format(L["PROFESSIONS_TOTAL_FMT"], totalProfessions))

    local yOffset = 0
    local rowIndex = 0
    if #characters == 0 then
        local row = GetProfessionRowWidget(1)
        PositionProfessionRow(row, 2, 0)
        row.name:SetText(query == "" and L["PROFESSIONS_EMPTY"] or L["PROFESSIONS_NO_MATCHES"])
        row.skill:SetText("")
        row.skill:SetWidth(90)
        row.recipeNames = {}
        row.expandable = false
        row:SetScript("OnMouseDown", nil)
        row:Show()
        itemContent:SetHeight(26)
        return
    end

    for _, character in ipairs(characters) do
        local characterExpandKey = character.charKey
        local isCharacterExpanded = query ~= "" or characterExpanded[characterExpandKey] == true
        local color = RAID_CLASS_COLORS[character.data.class] or { r = 0.85, g = 0.85, b = 0.85 }
        local hex = string.format("|cff%02x%02x%02x", color.r * 255, color.g * 255, color.b * 255)
        rowIndex = rowIndex + 1
        local characterRow = GetProfessionRowWidget(rowIndex)
        PositionProfessionRow(characterRow, 2, yOffset)
        characterRow.name:SetText((isCharacterExpanded and "- " or "+ ") .. hex .. character.name .. "|r")
        characterRow.skill:SetText("")
        characterRow.skill:SetWidth(90)
        characterRow.recipeNames = {}
        characterRow.expandable = true
        characterRow:SetScript("OnMouseDown", function()
            characterExpanded[characterExpandKey] = not isCharacterExpanded
            ns.UpdateDisplay()
        end)
        characterRow:Show()
        yOffset = yOffset + 26

        if isCharacterExpanded then
            local emptyMessage
            if not character.data.professions then
                emptyMessage = L["PROFESSIONS_NOT_SCANNED"]
            elseif #character.professions == 0 then
                emptyMessage = L["PROFESSIONS_NONE"]
            end

            if emptyMessage then
                rowIndex = rowIndex + 1
                local row = GetProfessionRowWidget(rowIndex)
                PositionProfessionRow(row, 18, yOffset)
                row.name:SetText("|cffaaaaaa" .. emptyMessage .. "|r")
                row.skill:SetText("")
                row.skill:SetWidth(90)
                row.recipeNames = {}
                row.expandable = false
                row:SetScript("OnMouseDown", nil)
                row:Show()
                yOffset = yOffset + 26
            else
                for _, profession in ipairs(character.professions) do
                    local recipeNames = {}
                    for _, recipe in ipairs(profession.recipes or {}) do
                        table.insert(recipeNames, tostring(recipe.name or ""))
                    end

                    local expandKey = character.charKey .. "\0" .. tostring(profession.name)
                    local isExpanded = professionExpanded[expandKey] ~= false
                    if query ~= "" then
                        isExpanded = true
                    end

                    rowIndex = rowIndex + 1
                    local row = GetProfessionRowWidget(rowIndex)
                    PositionProfessionRow(row, 18, yOffset)
                    row.recipeNames = recipeNames
                    local professionName = profession.name or L["UNKNOWN"]
                    if #recipeNames > 0 then
                        professionName = professionName .. "  |cffbbbbbb(" ..
                            string.format(L["PROFESSION_RECIPES_FMT"], #recipeNames) .. ")|r"
                    end
                    local expandSymbol = #recipeNames > 0
                        and (isExpanded and "- " or "+ ")
                        or ""
                    row.name:SetText(expandSymbol .. professionName)
                    row.skill:SetText(string.format(
                        L["PROFESSION_SKILL_FMT"],
                        profession.skillLevel or 0,
                        profession.maxSkillLevel or 0
                    ))
                    row.skill:SetWidth(math.max(90, row.skill:GetStringWidth() + 2))
                    row.expandable = #recipeNames > 0
                    row:SetScript("OnMouseDown", function()
                        if #recipeNames > 0 then
                            professionExpanded[expandKey] = not isExpanded
                            ns.UpdateDisplay()
                        end
                    end)
                    row:Show()
                    yOffset = yOffset + 26

                    if isExpanded then
                        for _, recipe in ipairs(profession.recipes or {}) do
                            local recipeName = tostring(recipe.name or L["UNKNOWN"])
                            if query == "" or tostring(recipeName):lower():find(query, 1, true) then
                                local reagentData = type(recipe.reagents) == "table" and recipe.reagents or nil
                                local reagentSlots = reagentData
                                    and type(reagentData.slots) == "table"
                                    and reagentData.slots or {}
                                local hasUntrackedRequiredCosts =
                                    reagentData and reagentData.hasUntrackedRequiredCosts == true
                                local displayedSlots = {}
                                local maxCraftsFromStock

                                for _, reagentSlot in ipairs(reagentSlots) do
                                    local required = tonumber(reagentSlot.quantityRequired) or 0
                                    local available = 0
                                    local reagentNames = {}
                                    local characterStock = {}
                                    for _, option in ipairs(reagentSlot.options or {}) do
                                        local itemID = tonumber(option.itemID)
                                        if itemID then
                                            available = available + (savedItemCounts[itemID] or 0)
                                            table.insert(reagentNames,
                                                C_Item.GetItemNameByID(itemID)
                                                    or option.name
                                                    or string.format(L["UNKNOWN_ITEM_FMT"], itemID))
                                            for charKey, stock in pairs(
                                                savedItemCountsByCharacter[itemID] or {}
                                            ) do
                                                characterStock[charKey] = characterStock[charKey] or {
                                                    bank = 0,
                                                    bags = 0,
                                                }
                                                characterStock[charKey].bank =
                                                    characterStock[charKey].bank + stock.bank
                                                characterStock[charKey].bags =
                                                    characterStock[charKey].bags + stock.bags
                                            end
                                        end
                                    end

                                    if required > 0 and #reagentNames > 0 then
                                        local charactersWithStock = {}
                                        for charKey, stock in pairs(characterStock) do
                                            if stock.bank + stock.bags > 0 then
                                                table.insert(charactersWithStock, {
                                                    charKey = charKey,
                                                    name = ns.GetCharacterName(charKey),
                                                    bank = stock.bank,
                                                    bags = stock.bags,
                                                })
                                            end
                                        end
                                        table.sort(charactersWithStock, function(left, right)
                                            return left.name < right.name
                                        end)

                                        table.insert(displayedSlots, {
                                            names = table.concat(reagentNames, L["RECIPE_OPTION_OR"]),
                                            available = available,
                                            required = required,
                                            characters = charactersWithStock,
                                        })
                                        local craftsForSlot = math.floor(available / required)
                                        maxCraftsFromStock = maxCraftsFromStock
                                            and math.min(maxCraftsFromStock, craftsForSlot)
                                            or craftsForSlot
                                    end
                                end

                                local recipeExpandKey = expandKey .. "\0" .. tostring(recipe.recipeID or recipeName)
                                local isRecipeExpanded = recipeExpanded[recipeExpandKey] == true
                                local canExpandRecipe = #displayedSlots > 0 or hasUntrackedRequiredCosts
                                local recipeRowLabel = recipeName
                                if canExpandRecipe then
                                    recipeRowLabel = (isRecipeExpanded and "- " or "+ ") .. recipeRowLabel
                                end

                                rowIndex = rowIndex + 1
                                local recipeRow = GetProfessionRowWidget(rowIndex)
                                PositionProfessionRow(recipeRow, 34, yOffset)
                                recipeRow.name:SetText(recipeRowLabel)
                                if maxCraftsFromStock then
                                    recipeRow.skill:SetText(string.format(
                                        L["RECIPE_CRAFTS_FROM_STOCK_FMT"],
                                        maxCraftsFromStock
                                    ))
                                    recipeRow.skill:SetWidth(math.max(90, recipeRow.skill:GetStringWidth() + 2))
                                elseif not reagentData then
                                    recipeRow.skill:SetText(L["RECIPE_REAGENTS_NOT_SCANNED"])
                                    recipeRow.skill:SetWidth(math.max(90, recipeRow.skill:GetStringWidth() + 2))
                                else
                                    recipeRow.skill:SetText("")
                                    recipeRow.skill:SetWidth(90)
                                end
                                recipeRow.recipeNames = {}
                                recipeRow.expandable = canExpandRecipe
                                recipeRow:SetScript("OnMouseDown", function()
                                    if canExpandRecipe then
                                        recipeExpanded[recipeExpandKey] = not isRecipeExpanded
                                        ns.UpdateDisplay()
                                    end
                                end)
                                recipeRow:Show()
                                yOffset = yOffset + 22

                                if isRecipeExpanded then
                                    for slotIndex, reagentSlot in ipairs(displayedSlots) do
                                        local reagentExpandKey =
                                            recipeExpandKey .. "\0" .. tostring(slotIndex)
                                        local isReagentExpanded = reagentExpanded[reagentExpandKey] == true
                                        local canExpandReagent = #reagentSlot.characters > 0

                                        rowIndex = rowIndex + 1
                                        local reagentRow = GetProfessionRowWidget(rowIndex)
                                        PositionProfessionRow(reagentRow, 50, yOffset)
                                        local reagentLabel = reagentSlot.names
                                        if canExpandReagent then
                                            reagentLabel = (isReagentExpanded and "- " or "+ ") .. reagentLabel
                                        end
                                        reagentRow.name:SetText(reagentLabel)
                                        reagentRow.skill:SetText(string.format(
                                            L["RECIPE_STOCK_FMT"],
                                            reagentSlot.available,
                                            reagentSlot.required
                                        ))
                                        reagentRow.skill:SetWidth(math.max(90, reagentRow.skill:GetStringWidth() + 2))
                                        reagentRow.recipeNames = {}
                                        reagentRow.expandable = canExpandReagent
                                        reagentRow:SetScript("OnMouseDown", function()
                                            if canExpandReagent then
                                                reagentExpanded[reagentExpandKey] = not isReagentExpanded
                                                ns.UpdateDisplay()
                                            end
                                        end)
                                        reagentRow:Show()
                                        yOffset = yOffset + 22

                                        if isReagentExpanded then
                                            for _, characterStock in ipairs(reagentSlot.characters) do
                                                rowIndex = rowIndex + 1
                                                local characterRow = GetProfessionRowWidget(rowIndex)
                                                PositionProfessionRow(characterRow, 66, yOffset)
                                                characterRow.name:SetText(characterStock.name)
                                                characterRow.skill:SetText(string.format(
                                                    L["RECIPE_CHARACTER_STOCK_FMT"],
                                                    characterStock.bags,
                                                    characterStock.bank
                                                ))
                                                characterRow.skill:SetWidth(math.max(
                                                    90,
                                                    characterRow.skill:GetStringWidth() + 2
                                                ))
                                                characterRow.recipeNames = {}
                                                characterRow.expandable = false
                                                characterRow:SetScript("OnMouseDown", nil)
                                                characterRow:Show()
                                                yOffset = yOffset + 22
                                            end
                                        end
                                    end

                                    if hasUntrackedRequiredCosts then
                                        rowIndex = rowIndex + 1
                                        local noteRow = GetProfessionRowWidget(rowIndex)
                                        PositionProfessionRow(noteRow, 50, yOffset)
                                        noteRow.name:SetText("|cffaaaaaa" .. L["RECIPE_OTHER_COSTS_NOT_COUNTED"] .. "|r")
                                        noteRow.skill:SetText("")
                                        noteRow.skill:SetWidth(90)
                                        noteRow.recipeNames = {}
                                        noteRow.expandable = false
                                        noteRow:SetScript("OnMouseDown", nil)
                                        noteRow:Show()
                                        yOffset = yOffset + 22
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    itemContent:SetHeight(math.max(1, yOffset))
end

function ns.UpdateDisplay()
    local rawQuery = strtrim(searchBox:GetText())
    local query = rawQuery:lower()
    searchPlaceholder:SetShown(query == "")

    if state.viewMode == "MAIL" then
        state.viewMode = "BANK"
    end
    if state.viewMode == "PROFESSIONS" and lastRenderedViewMode ~= "PROFESSIONS" then
        characterExpanded = {}
    end
    lastRenderedViewMode = state.viewMode

    for _, tab in ipairs(tabButtons) do
        if tab.modeKey == state.viewMode then
            tab:SetBackdropColor(0.22, 0.24, 0.34, 1)
            tab:SetBackdropBorderColor(0.95, 0.78, 0.25, 1)
            tab.label:SetTextColor(1, 0.85, 0.15)
        else
            tab:SetBackdropColor(0.12, 0.13, 0.17, 0.9)
            tab:SetBackdropBorderColor(0.28, 0.28, 0.34, 0.8)
            tab.label:SetTextColor(0.75, 0.75, 0.8)
        end
    end

    local isOrganizer = state.viewMode == "ORGANIZER"
    local isProfessionOverview = state.viewMode == "PROFESSIONS"
    duplicateFilterButton:SetShown(isOrganizer)
    for _, button in ipairs(organizerCategoryButtons) do
        button:SetShown(isOrganizer)
    end
    UpdateOrganizerFilterButtons()

    RenderSidebar(query ~= "" or isOrganizer or isProfessionOverview)

    if isProfessionOverview then
        RenderProfessionOverview(query)
        return
    end

    if isOrganizer then
        local organizerItems = {}
        local totalMatches = 0
        for _, result in ipairs(ns.GetOrganizerItems()) do
            local item = result.item
            local itemName = (C_Item.GetItemNameByID(item.link) or item.name or item.link or ""):lower()
            local categoryMatches = state.organizerCategory == "ALL"
                or ns.GetItemCategory(item) == state.organizerCategory
            local duplicateMatches = not state.organizerDuplicatesOnly or result.inventoryCount >= 2
            if categoryMatches and duplicateMatches and (query == "" or itemName:find(query, 1, true)) then
                totalMatches = totalMatches + 1
                local locationLines = {}
                for _, location in ipairs(result.locations) do
                    local charName = ns.GetCharacterName(location.charKey)
                    local source = location.inventoryType == "BANK" and L["SOURCE_BANK"] or L["SOURCE_BAGS"]
                    table.insert(locationLines, string.format(L["ORGANIZER_LOCATION_FMT"], charName .. " – " .. source, location.count))
                end
                table.insert(organizerItems, {
                    item = item,
                    badge = string.format(L["ORGANIZER_INVENTORIES_FMT"], result.inventoryCount),
                    extraLine = table.concat(locationLines, "\n"),
                })
            end
        end

        subHeaderLeft:SetText(L["TAB_ORGANIZER"])
        subHeaderRight:SetText(string.format(L["ORGANIZER_ITEM_COUNT_FMT"], totalMatches))
        RenderSlotGrid({ { title = nil, items = organizerItems } })
        return
    end

    if query ~= "" then
        local sections = {}
        local totalHits = 0

        for charKey, data in pairs(ForeverBankDB) do
            if type(data) == "table" then
                local shortName = ns.GetCharacterName(charKey)
                local color = RAID_CLASS_COLORS[data.class] or { r = 0.8, g = 0.8, b = 0.8 }
                local hex = string.format("|cff%02x%02x%02x", color.r * 255, color.g * 255, color.b * 255)
                local charHits = {}

                local function CheckList(list, badge, fallbackType)
                    for _, item in ipairs(list or {}) do
                        local localizedName = (item.link and C_Item.GetItemNameByID(item.link)) or ""
                        local storedName = item.name or item.link or ""
                        local srcStr = GetLocalizedItemSource(item, fallbackType):lower()
                        if localizedName:lower():find(query, 1, true)
                            or storedName:lower():find(query, 1, true)
                            or srcStr:find(query, 1, true) then
                            table.insert(charHits, {
                                item = item,
                                badge = badge,
                                extraLine = shortName .. " – " .. GetLocalizedItemSource(item, fallbackType)
                            })
                        end
                    end
                end

                if state.viewMode == "BANK" or state.viewMode == "ALL" then CheckList(data.bank, "|cff66ccffB|r", "BANK") end
                if state.viewMode == "BAGS" or state.viewMode == "ALL" then CheckList(data.bags, "|cff88ff88T|r", "BAGS") end
                if state.viewMode == "EQUIP" or state.viewMode == "ALL" then CheckList(data.equip, "|cffffcc44E|r", "EQUIP") end

                if #charHits > 0 then
                    totalHits = totalHits + #charHits
                    table.insert(sections, {
                        title = hex .. shortName .. "|r  |cffaaaaaa" .. string.format(L["SEARCH_HITS_CHAR_FMT"], #charHits) .. "|r",
                        items = charHits
                    })
                end
            end
        end

        subHeaderLeft:SetText(string.format(L["SEARCH_RESULTS_FMT"], rawQuery))
        subHeaderRight:SetText(string.format(L["SEARCH_HITS_ACCOUNT_FMT"], totalHits))
        RenderSlotGrid(sections)
        return
    end

    if not state.selectedChar or type(ForeverBankDB[state.selectedChar]) ~= "table" then
        subHeaderLeft:SetText(L["NO_CHAR_DATA"])
        subHeaderRight:SetText("")
        RenderSlotGrid({})
        return
    end

    local data = ForeverBankDB[state.selectedChar]
    local shortName = ns.GetCharacterName(state.selectedChar)
    local color = RAID_CLASS_COLORS[data.class] or { r = 1, g = 1, b = 1 }
    local hex = string.format("|cff%02x%02x%02x", color.r * 255, color.g * 255, color.b * 255)

    subHeaderLeft:SetText(hex .. shortName .. "|r  |cff888888•|r  " .. ns.FormatMoney(data.money or 0))
    subHeaderRight:SetText(string.format(L["LAST_UPDATED_FMT"], data.lastUpdated or L["UNKNOWN"]))

    if state.viewMode == "EQUIP" then
        RenderPaperdoll(data, state.selectedChar)
    elseif state.viewMode == "BANK" then
        local items = {}
        for _, item in ipairs(data.bank or {}) do
            table.insert(items, { item = item, badge = "", extraLine = L["SOURCE_BANK"] })
        end
        RenderSlotGrid({ { title = nil, items = items } })
    elseif state.viewMode == "BAGS" then
        local items = {}
        for _, item in ipairs(data.bags or {}) do
            table.insert(items, { item = item, badge = "", extraLine = L["SOURCE_BAG"] })
        end
        RenderSlotGrid({ { title = nil, items = items } })
    else -- "ALL"
        local sections = {}
        local function BuildSec(title, list, badge, fallbackType)
            local out = {}
            for _, item in ipairs(list or {}) do
                table.insert(out, { item = item, badge = badge, extraLine = GetLocalizedItemSource(item, fallbackType) })
            end
            if #out > 0 then
                table.insert(sections, { title = title .. " |cff888888(" .. #out .. ")|r", items = out })
            end
        end
        BuildSec("|cff66ccff" .. L["SOURCE_BANK"] .. "|r", data.bank, "|cff66ccffB|r", "BANK")
        BuildSec("|cff88ff88" .. L["SOURCE_BAGS"] .. "|r", data.bags, "|cff88ff88T|r", "BAGS")
        BuildSec("|cffffcc44" .. L["SOURCE_EQUIP"] .. "|r", data.equip, "|cffffcc44E|r", "EQUIP")
        RenderSlotGrid(sections)
    end
end

function ns.ToggleMainWindow()
    if frame:IsShown() then
        frame:Hide()
    else
        ns.UpdateDisplay()
        frame:Show()
    end
end

for _, tab in ipairs(tabButtons) do
    tab:SetScript("OnClick", function(self)
        state.viewMode = self.modeKey
        ns.UpdateDisplay()
    end)
end

duplicateFilterButton:SetScript("OnClick", function()
    state.organizerDuplicatesOnly = not state.organizerDuplicatesOnly
    ns.UpdateDisplay()
end)

for _, button in ipairs(organizerCategoryButtons) do
    button:SetScript("OnClick", function(self)
        state.organizerCategory = self.categoryKey
        ns.UpdateDisplay()
    end)
end

searchBox:SetScript("OnTextChanged", function()
    ns.UpdateDisplay()
end)

--------------------------------------------------------------------------------
-- Slash-Befehle
--------------------------------------------------------------------------------
SLASH_FOREVERBANK1 = "/fbank"
SLASH_FOREVERBANK2 = "/bankcheck"
SlashCmdList["FOREVERBANK"] = function()
    ns.ToggleMainWindow()
end
