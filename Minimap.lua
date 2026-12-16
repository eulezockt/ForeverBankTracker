local addonName, ns = ...
local L = ns.L

--------------------------------------------------------------------------------
-- Minimap-Button (exakt auf dem Minimap-Rand positioniert)
--------------------------------------------------------------------------------
local minimapButton = CreateFrame("Button", "ForeverBankMinimapButton", Minimap)
minimapButton:SetSize(32, 32)
minimapButton:SetFrameStrata("MEDIUM")
minimapButton:SetFrameLevel(8)
minimapButton:SetMovable(true)
minimapButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
minimapButton:RegisterForDrag("LeftButton")

minimapButton.icon = minimapButton:CreateTexture(nil, "BACKGROUND")
minimapButton.icon:SetSize(21, 21)
minimapButton.icon:SetPoint("CENTER")

local okIcon = pcall(minimapButton.icon.SetTexture, minimapButton.icon, ns.MINIMAP_ICON_PATH)
if not okIcon or not minimapButton.icon:GetTexture() then
    minimapButton.icon:SetTexture(ns.FALLBACK_ICON_PATH)
    minimapButton.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
else
    minimapButton.icon:SetTexCoord(0.04, 0.96, 0.04, 0.96)
end

minimapButton.border = minimapButton:CreateTexture(nil, "OVERLAY")
minimapButton.border:SetSize(54, 54)
minimapButton.border:SetPoint("TOPLEFT")
minimapButton.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

local function GetMinimapRadius()
    local w = Minimap:GetWidth() or 140
    local h = Minimap:GetHeight() or 140
    local halfMin = math.min(w, h) * 0.5
    return math.max(76, halfMin + 9)
end

function ns.PositionMinimapButton()
    local angle = math.rad(ForeverBankDB._minimapAngle or 225)
    local radius = GetMinimapRadius()
    local x = math.cos(angle) * radius
    local y = math.sin(angle) * radius
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local isDraggingMinimap = false
minimapButton:SetScript("OnDragStart", function()
    isDraggingMinimap = true
    minimapButton:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local cx, cy = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        cx, cy = cx / scale, cy / scale
        local angle = math.deg(math.atan2(cy - my, cx - mx))
        ForeverBankDB._minimapAngle = angle
        ns.PositionMinimapButton()
    end)
end)

minimapButton:SetScript("OnDragStop", function()
    isDraggingMinimap = false
    minimapButton:SetScript("OnUpdate", nil)
end)

minimapButton:SetScript("OnClick", function(_, button)
    if isDraggingMinimap then return end
    if button == "RightButton" then
        ForeverBankDB._minimapAngle = 225
        ns.PositionMinimapButton()
    else
        ns.ToggleMainWindow()
    end
end)

minimapButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddDoubleLine(
        L["ADDON_TITLE"],
        "|cffffcc44" .. string.format(L["VERSION_FMT"], ns.VERSION) .. "|r"
    )
    GameTooltip:AddLine(string.format(L["AUTHOR_BY_FMT"], ns.AUTHOR), 0.72, 0.82, 0.96)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["MINIMAP_LEFT_CLICK"], 1, 1, 1)
    GameTooltip:AddLine(L["MINIMAP_DRAG"], 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L["MINIMAP_RIGHT_CLICK"], 0.8, 0.8, 0.8)
    GameTooltip:Show()
end)

minimapButton:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)
