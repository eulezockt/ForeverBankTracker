local addonName, ns = ...
local L = ns.L

local mailPanel
if type(ForeverBankMailRPEnabled) ~= "boolean" then
    ForeverBankMailRPEnabled = true
end

local ROLEPLAY_CLASS_KEYS = {
    WARRIOR = "WARRIOR",
    PALADIN = "PALADIN",
    HUNTER = "HUNTER",
    ROGUE = "ROGUE",
    PRIEST = "PRIEST",
    DEATHKNIGHT = "DEATHKNIGHT",
    SHAMAN = "SHAMAN",
    MAGE = "MAGE",
    WARLOCK = "WARLOCK",
    MONK = "MONK",
    DRUID = "DRUID",
    DEMONHUNTER = "DEMONHUNTER",
    EVOKER = "EVOKER",
}

local function Notify(message, isError)
    if mailPanel and mailPanel.status then
        if isError then
            mailPanel.status:SetTextColor(1, 0.35, 0.3)
        else
            mailPanel.status:SetTextColor(0.65, 0.9, 0.65)
        end
        mailPanel.status:SetText(message)
    end
    print("|cffffd100ForeverBankTracker:|r " .. message)
end

local function GetRecipientName(charKey)
    return ns.GetCharacterName(charKey)
end

local function GetFeaturedProfession(charKey)
    local characterData = ForeverBankDB[charKey]
    local professions = type(characterData) == "table" and characterData.professions
    if type(professions) ~= "table" then
        return nil
    end

    local featuredProfession
    for _, profession in ipairs(professions) do
        if type(profession) == "table" and type(profession.name) == "string" then
            local isPrimary = profession.isPrimary == true
            local featuredIsPrimary = featuredProfession and featuredProfession.isPrimary == true
            local skillLevel = tonumber(profession.skillLevel) or 0
            local featuredSkillLevel = featuredProfession
                and (tonumber(featuredProfession.skillLevel) or 0)
                or 0
            if not featuredProfession
                or (isPrimary and not featuredIsPrimary)
                or (isPrimary == featuredIsPrimary and skillLevel > featuredSkillLevel) then
                featuredProfession = profession
            end
        end
    end
    return featuredProfession
end

local function GetRoleplayMailText(charKey)
    local _, senderClass = UnitClass("player")
    local recipientData = ForeverBankDB[charKey]
    local senderClassKey = ROLEPLAY_CLASS_KEYS[senderClass] or "GENERIC"
    local recipientClassKey = ROLEPLAY_CLASS_KEYS[recipientData and recipientData.class] or "GENERIC"
    local senderFlavor = L["MAIL_RP_FROM_" .. senderClassKey]
    local recipientFlavor = L["MAIL_RP_TO_" .. recipientClassKey]
    local senderProfession = GetFeaturedProfession(ns.GetCharKey())
    local recipientProfession = GetFeaturedProfession(charKey)

    if senderProfession then
        senderFlavor = senderFlavor .. " " .. string.format(
            L["MAIL_RP_PROFESSION_FROM_FMT"],
            senderProfession.name
        )
    end
    if recipientProfession then
        recipientFlavor = recipientFlavor .. " " .. string.format(
            L["MAIL_RP_PROFESSION_TO_FMT"],
            recipientProfession.name
        )
    end

    local body = string.format(
        L["MAIL_RP_BODY_FMT"],
        senderFlavor,
        GetRecipientName(charKey),
        recipientFlavor,
        ns.GetCharacterName(ns.GetCharKey())
    )
    return L["MAIL_RP_SUBJECT"], body
end

local function GetRuleMailGroups()
    local groups = {}
    local currentChar = ns.GetCharKey()

    for _, bagID in ipairs(ns.PLAYER_BAGS) do
        local slotCount = C_Container.GetContainerNumSlots(bagID) or 0
        for slot = 1, slotCount do
            local info = C_Container.GetContainerItemInfo(bagID, slot)
            if info and info.hyperlink and not info.isLocked then
                local itemID = tonumber(info.itemID) or ns.ExtractItemID(info.hyperlink)
                local targetCharKey = itemID and ns.GetMailRule(itemID)
                if targetCharKey and targetCharKey ~= currentChar and ns.IsKnownCharacterKey(targetCharKey) then
                    groups[targetCharKey] = groups[targetCharKey] or {}
                    table.insert(groups[targetCharKey], { bagID = bagID, slot = slot })
                end
            end
        end
    end

    local recipients = {}
    for charKey in pairs(groups) do
        table.insert(recipients, charKey)
    end
    table.sort(recipients)
    return groups, recipients
end

function ns.RefreshMailPanel()
    if not mailPanel then return end

    local groups, recipients = GetRuleMailGroups()
    local lines = {}
    local displayLimit = 6
    for index = 1, math.min(#recipients, displayLimit) do
        local charKey = recipients[index]
        table.insert(lines, string.format(
            L["MAIL_PANEL_RECIPIENT_FMT"],
            ns.GetCharacterName(charKey),
            #groups[charKey]
        ))
    end
    if #recipients > displayLimit then
        table.insert(lines, string.format(L["MAIL_PANEL_MORE_FMT"], #recipients - displayLimit))
    end

    if #lines == 0 then
        mailPanel.recipientList:SetText(L["MAIL_PREPARE_NO_MATCHES"])
    else
        mailPanel.recipientList:SetText(table.concat(lines, "\n"))
    end
end

local function HasExistingMailDraft()
    if CursorHasItem and CursorHasItem() then
        return true
    end
    if (SendMailNameEditBox and strtrim(SendMailNameEditBox:GetText()) ~= "")
        or (SendMailSubjectEditBox and strtrim(SendMailSubjectEditBox:GetText()) ~= "")
        or (SendMailBodyEditBox and strtrim(SendMailBodyEditBox:GetText()) ~= "") then
        return true
    end
    if SendMailMoney and MoneyInputFrame_GetCopper
        and MoneyInputFrame_GetCopper(SendMailMoney) > 0 then
        return true
    end
    for index = 1, (ATTACHMENTS_MAX_SEND or 12) do
        if HasSendMailItem(index) then
            return true
        end
    end
    return false
end

local function PrepareNextRuleMail()
    local roleplayEnabled = mailPanel and mailPanel.roleplayCheck:GetChecked()
    if InCombatLockdown and InCombatLockdown() then
        Notify(L["MAIL_PREPARE_COMBAT"], true)
        return
    end
    if not SendMailFrame or not SendMailFrame:IsShown() then
        Notify(L["MAIL_OPEN_SEND_TAB"], true)
        return
    end
    if not SendMailNameEditBox or not SendMailSubjectEditBox
        or (roleplayEnabled and not SendMailBodyEditBox)
        or not ClickSendMailItemButton or not HasSendMailItem
        or not C_Container or not C_Container.PickupContainerItem then
        Notify(L["MAIL_PREPARE_API_ERROR"], true)
        return
    end
    if HasExistingMailDraft() then
        Notify(L["MAIL_PREPARE_BUSY"], true)
        return
    end

    local groups, recipients = GetRuleMailGroups()
    local targetCharKey = recipients[1]
    if not targetCharKey then
        Notify(L["MAIL_PREPARE_NO_MATCHES"], true)
        return
    end

    local maxAttachments = ATTACHMENTS_MAX_SEND or 12
    local attachedCount = 0
    local failedCount = 0

    for _, bagSlot in ipairs(groups[targetCharKey]) do
        if attachedCount >= maxAttachments then break end

        local attachmentIndex = attachedCount + 1
        local ok = pcall(function()
            C_Container.PickupContainerItem(bagSlot.bagID, bagSlot.slot)
            ClickSendMailItemButton(attachmentIndex)
        end)

        if ok and HasSendMailItem(attachmentIndex) then
            attachedCount = attachedCount + 1
        else
            failedCount = failedCount + 1
            if CursorHasItem and CursorHasItem() and ClearCursor then
                ClearCursor()
            end
        end
    end

    if attachedCount == 0 then
        Notify(string.format(L["MAIL_PREPARE_FAILED_FMT"], failedCount), true)
        return
    end

    SendMailNameEditBox:SetText(GetRecipientName(targetCharKey))
    if roleplayEnabled then
        local subject, body = GetRoleplayMailText(targetCharKey)
        SendMailSubjectEditBox:SetText(subject)
        SendMailBodyEditBox:SetText(body)
    else
        SendMailSubjectEditBox:SetText(L["MAIL_SUBJECT"])
    end
    Notify(string.format(L["MAIL_PREPARED_FMT"], attachedCount, ns.GetCharacterName(targetCharKey)))
    if failedCount > 0 then
        Notify(string.format(L["MAIL_PREPARE_FAILED_FMT"], failedCount), true)
    end
    ns.RefreshMailPanel()
end

local function CreateMailPanel()
    mailPanel = CreateFrame("Frame", "ForeverBankTrackerMailPanel", UIParent, "BackdropTemplate")
    mailPanel:SetSize(330, 350)
    mailPanel:SetFrameStrata("HIGH")
    mailPanel:SetClampedToScreen(true)
    mailPanel:SetMovable(true)
    mailPanel:EnableMouse(true)
    ns.ApplyBackdrop(mailPanel, 0.06, 0.07, 0.09, 0.96, 0.45, 0.42, 0.34, 1)

    local titleBar = CreateFrame("Frame", nil, mailPanel, "BackdropTemplate")
    titleBar:SetHeight(34)
    titleBar:SetPoint("TOPLEFT", 4, -4)
    titleBar:SetPoint("TOPRIGHT", -4, -4)
    ns.ApplyBackdrop(titleBar, 0.11, 0.12, 0.16, 0.98, 0.35, 0.33, 0.28, 0.9)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function()
        mailPanel:StartMoving()
    end)
    titleBar:SetScript("OnDragStop", function()
        mailPanel:StopMovingOrSizing()
    end)

    local titleIcon = titleBar:CreateTexture(nil, "ARTWORK")
    titleIcon:SetSize(24, 24)
    titleIcon:SetPoint("LEFT", 10, 0)
    titleIcon:SetTexture(ns.MINIMAP_ICON_PATH or ns.FALLBACK_ICON_PATH)
    titleIcon:SetTexCoord(0.04, 0.96, 0.04, 0.96)

    local title = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", titleIcon, "RIGHT", 8, 1)
    title:SetText("|cffffd100" .. L["ADDON_TITLE"] .. "|r")

    local sectionTitle = titleBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sectionTitle:SetPoint("LEFT", title, "RIGHT", 10, 0)
    sectionTitle:SetText("|cffb8c4d8" .. L["MAIL_PANEL_TITLE"] .. "|r")

    mailPanel.hint = mailPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mailPanel.hint:SetPoint("TOPLEFT", 14, -48)
    mailPanel.hint:SetPoint("TOPRIGHT", -14, -48)
    mailPanel.hint:SetJustifyH("LEFT")
    mailPanel.hint:SetJustifyV("TOP")
    mailPanel.hint:SetHeight(38)
    mailPanel.hint:SetText(L["MAIL_PANEL_HINT"])

    local recipientHeader = mailPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    recipientHeader:SetPoint("TOPLEFT", mailPanel.hint, "BOTTOMLEFT", 0, -8)
    recipientHeader:SetPoint("TOPRIGHT", mailPanel.hint, "BOTTOMRIGHT", 0, -8)
    recipientHeader:SetText("|cffffd100" .. L["MAIL_PANEL_RECIPIENTS"] .. "|r")

    mailPanel.recipientList = mailPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mailPanel.recipientList:SetPoint("TOPLEFT", recipientHeader, "BOTTOMLEFT", 0, -5)
    mailPanel.recipientList:SetPoint("TOPRIGHT", recipientHeader, "BOTTOMRIGHT", 0, -5)
    mailPanel.recipientList:SetHeight(100)
    mailPanel.recipientList:SetJustifyH("LEFT")
    mailPanel.recipientList:SetJustifyV("TOP")

    mailPanel.status = mailPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mailPanel.status:SetPoint("TOPLEFT", mailPanel.recipientList, "BOTTOMLEFT", 0, -8)
    mailPanel.status:SetPoint("TOPRIGHT", mailPanel.recipientList, "BOTTOMRIGHT", 0, -8)
    mailPanel.status:SetHeight(40)
    mailPanel.status:SetJustifyH("LEFT")
    mailPanel.status:SetJustifyV("TOP")

    mailPanel.roleplayCheck = CreateFrame("CheckButton", nil, mailPanel, "UICheckButtonTemplate")
    mailPanel.roleplayCheck:SetSize(24, 24)
    mailPanel.roleplayCheck:SetPoint("BOTTOMLEFT", 12, 48)
    mailPanel.roleplayCheck.Text:SetText(L["MAIL_RP_CHECKBOX"])
    mailPanel.roleplayCheck:SetChecked(ForeverBankMailRPEnabled)
    mailPanel.roleplayCheck:SetScript("OnClick", function(self)
        ForeverBankMailRPEnabled = self:GetChecked() and true or false
    end)

    local prepareButton = CreateFrame("Button", nil, mailPanel, "BackdropTemplate")
    prepareButton:SetSize(290, 28)
    prepareButton:SetPoint("BOTTOM", 0, 12)
    ns.ApplyBackdrop(prepareButton, 0.13, 0.14, 0.18, 0.95, 0.55, 0.45, 0.20, 0.9)
    prepareButton.label = prepareButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    prepareButton.label:SetPoint("CENTER")
    prepareButton.label:SetText(L["MAIL_PREPARE_BUTTON"])
    prepareButton:SetScript("OnEnter", function(self)
        self:SetBackdropColor(0.22, 0.24, 0.34, 1)
        self:SetBackdropBorderColor(0.95, 0.78, 0.25, 1)
    end)
    prepareButton:SetScript("OnLeave", function(self)
        self:SetBackdropColor(0.13, 0.14, 0.18, 0.95)
        self:SetBackdropBorderColor(0.55, 0.45, 0.20, 0.9)
    end)
    prepareButton:SetScript("OnClick", PrepareNextRuleMail)

    mailPanel:Hide()
end

local mailboxOpen = false
local mailboxHideHooked = false
local openMailFrameHooked = false

local function HideMailPanel()
    mailboxOpen = false
    if mailPanel then
        mailPanel:Hide()
    end
end

local function HookMailboxFrame()
    if MailFrame and not mailboxHideHooked then
        MailFrame:HookScript("OnHide", HideMailPanel)
        mailboxHideHooked = true
    end
end

local function SetDefaultMailPanelPosition()
    if MailFrame then
        mailPanel:SetPoint("LEFT", MailFrame, "RIGHT", 10, 0)
    else
        mailPanel:SetPoint("CENTER")
    end
end

local function PositionMailPanel()
    if not mailPanel then return end

    mailPanel:ClearAllPoints()
    if not mailboxOpen then
        mailPanel:Hide()
        return
    end

    if OpenMailFrame and OpenMailFrame:IsShown() then
        local popupLeft = OpenMailFrame:GetLeft()
        local popupRight = OpenMailFrame:GetRight()
        local popupBottom = OpenMailFrame:GetBottom()
        local popupTop = OpenMailFrame:GetTop()
        if not popupLeft or not popupRight or not popupBottom or not popupTop then
            SetDefaultMailPanelPosition()
            mailPanel:Show()
            return
        end

        local screenWidth = UIParent:GetWidth()
        local screenHeight = UIParent:GetHeight()
        local panelWidth = mailPanel:GetWidth()
        local panelHeight = mailPanel:GetHeight()
        local margin = 10
        local popupCenterX = (popupLeft + popupRight) / 2
        local popupCenterY = (popupBottom + popupTop) / 2
        local candidates = {
            {
                x = popupRight + margin,
                y = popupCenterY - panelHeight / 2,
            },
            {
                x = popupLeft - panelWidth - margin,
                y = popupCenterY - panelHeight / 2,
            },
            {
                x = popupCenterX - panelWidth / 2,
                y = popupTop + margin,
            },
            {
                x = popupCenterX - panelWidth / 2,
                y = popupBottom - panelHeight - margin,
            },
        }

        for _, position in ipairs(candidates) do
            local fitsOnScreen = position.x >= 0
                and position.y >= 0
                and position.x + panelWidth <= screenWidth
                and position.y + panelHeight <= screenHeight
            local overlapsPopup = position.x < popupRight
                and position.x + panelWidth > popupLeft
                and position.y < popupTop
                and position.y + panelHeight > popupBottom

            if fitsOnScreen and not overlapsPopup then
                mailPanel:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", position.x, position.y)
                mailPanel:Show()
                return
            end
        end

        local bestPosition
        local smallestOverlap
        for _, position in ipairs(candidates) do
            local x = math.max(0, math.min(position.x, math.max(0, screenWidth - panelWidth)))
            local y = math.max(0, math.min(position.y, math.max(0, screenHeight - panelHeight)))
            local overlapWidth = math.max(0, math.min(x + panelWidth, popupRight) - math.max(x, popupLeft))
            local overlapHeight = math.max(0, math.min(y + panelHeight, popupTop) - math.max(y, popupBottom))
            local overlap = overlapWidth * overlapHeight
            if not smallestOverlap or overlap < smallestOverlap then
                bestPosition = { x = x, y = y }
                smallestOverlap = overlap
            end
        end

        mailPanel:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", bestPosition.x, bestPosition.y)
        mailPanel:Show()
        return
    end

    SetDefaultMailPanelPosition()
    mailPanel:Show()
end

local function HookOpenMailFrame()
    if OpenMailFrame and not openMailFrameHooked then
        OpenMailFrame:HookScript("OnShow", PositionMailPanel)
        OpenMailFrame:HookScript("OnHide", PositionMailPanel)
        openMailFrameHooked = true
    end
end

local function ShowMailPanel()
    if not mailPanel then
        CreateMailPanel()
    end

    mailboxOpen = true
    HookMailboxFrame()
    HookOpenMailFrame()
    PositionMailPanel()
    ns.RefreshMailPanel()
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("MAIL_SHOW")
eventFrame:RegisterEvent("MAIL_CLOSED")
eventFrame:RegisterEvent("MAIL_SEND_SUCCESS")
eventFrame:RegisterEvent("BAG_UPDATE")
eventFrame:SetScript("OnEvent", function(_, event)
    if event == "MAIL_SHOW" then
        ShowMailPanel()
    elseif event == "MAIL_CLOSED" then
        HideMailPanel()
    elseif event == "MAIL_SEND_SUCCESS" then
        ns.ScanPlayerBags()
        ns.RefreshUIIfShown()
        ns.RefreshMailPanel()
    elseif event == "BAG_UPDATE" and mailPanel and mailPanel:IsShown() then
        ns.RefreshMailPanel()
    end
end)
