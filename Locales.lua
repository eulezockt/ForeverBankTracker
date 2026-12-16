local addonName, ns = ...

local L = {}
ns.L = L

-- Standard-Sprache: Englisch (Fallback)
L["ADDON_TITLE"] = "Forever Bank Tracker"
L["AUTHOR_BY_FMT"] = "by %s"
L["VERSION_FMT"] = "v%s"
L["SEARCH_PLACEHOLDER"] = "Search item across all chars..."
L["SIDEBAR_HEADER"] = "CHARACTERS"
L["TOTAL_GOLD_LABEL"] = "Account Total Gold"
L["TAB_BANK"] = "Bank"
L["TAB_BAGS"] = "Bags"
L["TAB_EQUIP"] = "Equipment"
L["TAB_ALL"] = "All"

L["SOURCE_BANK"] = "Bank"
L["SOURCE_BAG"] = "Bag"
L["SOURCE_BAGS"] = "Bags"
L["SOURCE_EQUIP"] = "Equipment"
L["SOURCE_EQUIP_FMT"] = "Equipment (%s)"

L["SEARCH_RESULTS_FMT"] = "Search results for |cffffd100\"%s\"|r"
L["SEARCH_HITS_ACCOUNT_FMT"] = "%d hits across account"
L["SEARCH_HITS_CHAR_FMT"] = "(%d hits)"
L["NO_CHAR_DATA"] = "No character data available"
L["LAST_UPDATED_FMT"] = "Updated: %s"
L["UNKNOWN"] = "Unknown"
L["LEVEL_FMT"] = "Level %d"
L["EMPTY_SLOT"] = "Empty"
L["PAPERDOLL_HINT"] = "Hover over any slot for details.\nShift + Click to link in chat."

-- Equipment Slots
L["SLOT_HEAD"] = "Head"
L["SLOT_NECK"] = "Neck"
L["SLOT_SHOULDER"] = "Shoulders"
L["SLOT_BACK"] = "Back"
L["SLOT_CHEST"] = "Chest"
L["SLOT_SHIRT"] = "Shirt"
L["SLOT_TABARD"] = "Tabard"
L["SLOT_WRISTS"] = "Wrists"
L["SLOT_HANDS"] = "Hands"
L["SLOT_WAIST"] = "Waist"
L["SLOT_LEGS"] = "Legs"
L["SLOT_FEET"] = "Feet"
L["SLOT_FINGER1"] = "Finger 1"
L["SLOT_FINGER2"] = "Finger 2"
L["SLOT_TRINKET1"] = "Trinket 1"
L["SLOT_TRINKET2"] = "Trinket 2"
L["SLOT_MAINHAND"] = "Main Hand"
L["SLOT_OFFHAND"] = "Off Hand"
L["SLOT_RANGED"] = "Ranged"

-- Tooltip
L["TOOLTIP_HEADER"] = "ForeverBankTracker"
L["TOOLTIP_TOTAL"] = "Total"
L["TOOLTIP_LOC_BANK"] = "Bank"
L["TOOLTIP_LOC_BAGS"] = "Bags"
L["TOOLTIP_LOC_EQUIP"] = "Equipped"

-- Minimap
L["MINIMAP_LEFT_CLICK"] = "Left-Click: Toggle window"
L["MINIMAP_DRAG"] = "Drag: Move button"
L["MINIMAP_RIGHT_CLICK"] = "Right-Click: Reset position"

-- Deutsche Lokalisierung (deDE)
if GetLocale() == "deDE" then
    L["ADDON_TITLE"] = "Forever Bank Tracker"
    L["AUTHOR_BY_FMT"] = "von %s"
    L["VERSION_FMT"] = "v%s"
    L["SEARCH_PLACEHOLDER"] = "Item über alle Chars suchen..."
    L["SIDEBAR_HEADER"] = "CHARAKTERE"
    L["TOTAL_GOLD_LABEL"] = "Account-Gesamtgold"
    L["TAB_BANK"] = "Bank"
    L["TAB_BAGS"] = "Taschen"
    L["TAB_EQUIP"] = "Ausrüstung"
    L["TAB_ALL"] = "Alles"

    L["SOURCE_BANK"] = "Bank"
    L["SOURCE_BAG"] = "Tasche"
    L["SOURCE_BAGS"] = "Taschen"
    L["SOURCE_EQUIP"] = "Ausrüstung"
    L["SOURCE_EQUIP_FMT"] = "Ausrüstung (%s)"

    L["SEARCH_RESULTS_FMT"] = "Suchergebnisse für |cffffd100\"%s\"|r"
    L["SEARCH_HITS_ACCOUNT_FMT"] = "%d Treffer auf dem Account"
    L["SEARCH_HITS_CHAR_FMT"] = "(%d Treffer)"
    L["NO_CHAR_DATA"] = "Keine Charakterdaten vorhanden"
    L["LAST_UPDATED_FMT"] = "Stand: %s"
    L["UNKNOWN"] = "Unbekannt"
    L["LEVEL_FMT"] = "Stufe %d"
    L["EMPTY_SLOT"] = "Leer"
    L["PAPERDOLL_HINT"] = "Fahre mit der Maus über einen Slot für Details.\nShift + Klick verlinkt im Chat."

    L["SLOT_HEAD"] = "Kopf"
    L["SLOT_NECK"] = "Hals"
    L["SLOT_SHOULDER"] = "Schultern"
    L["SLOT_BACK"] = "Rücken"
    L["SLOT_CHEST"] = "Brust"
    L["SLOT_SHIRT"] = "Hemd"
    L["SLOT_TABARD"] = "Waffenrock"
    L["SLOT_WRISTS"] = "Handgelenke"
    L["SLOT_HANDS"] = "Hände"
    L["SLOT_WAIST"] = "Taille"
    L["SLOT_LEGS"] = "Beine"
    L["SLOT_FEET"] = "Füße"
    L["SLOT_FINGER1"] = "Finger 1"
    L["SLOT_FINGER2"] = "Finger 2"
    L["SLOT_TRINKET1"] = "Schmuck 1"
    L["SLOT_TRINKET2"] = "Schmuck 2"
    L["SLOT_MAINHAND"] = "Waffenhand"
    L["SLOT_OFFHAND"] = "Schildhand"
    L["SLOT_RANGED"] = "Distanz"

    L["TOOLTIP_HEADER"] = "ForeverBankTracker"
    L["TOOLTIP_TOTAL"] = "Gesamt"
    L["TOOLTIP_LOC_BANK"] = "Bank"
    L["TOOLTIP_LOC_BAGS"] = "Taschen"
    L["TOOLTIP_LOC_EQUIP"] = "Angelegt"

    L["MINIMAP_LEFT_CLICK"] = "Links-Klick: Fenster öffnen/schließen"
    L["MINIMAP_DRAG"] = "Ziehen: Button verschieben"
    L["MINIMAP_RIGHT_CLICK"] = "Rechts-Klick: Position zurücksetzen"
end

setmetatable(L, {
    __index = function(_, key)
        return tostring(key)
    end
})
