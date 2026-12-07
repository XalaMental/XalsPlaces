-- MinimapButton.lua
-- Xal's Places
--
-- The minimap launcher icon, via LibDataBroker + LibDBIcon. Left-click opens the settings.
-- With Xal's Xpedited Routes installed it runs Places and has its own button, so this one
-- steps aside.
local addonName, addonTable = ...
local MinimapButton = addonTable.MinimapButton

-- Full custom-shaped icon rather than Blizzard's circular border and mask. Explicit .png
-- extension so a stale file of another type can never be picked up instead.
local MINIMAP_ICON = "Interface\\AddOns\\XalsPlaces\\Textures\\MinimapIcon_v1.png"
local MINIMAP_ICON_SIZE = 34
local NAME = "XalsPlaces"

function MinimapButton:Register()
    if self.registered or addonTable.Places.standDown or not addonTable.Places.supported then return end
    if not (LibStub and XalsPlacesDB) then return end

    local ldb = LibStub("LibDataBroker-1.1"):NewDataObject(NAME, {
        type = "launcher",
        text = "Xal's Places",
        icon = MINIMAP_ICON,
        OnClick = function()
            addonTable.SettingsPanel:Open()
        end,
        OnTooltipShow = function(tooltip)
            tooltip:AddLine("Xal's Places")
            tooltip:AddLine("|cff999999Left-click|r to open the settings")
        end,
    })

    XalsPlacesDB.minimap = XalsPlacesDB.minimap or { hide = false }
    local icon = LibStub("LibDBIcon-1.0")
    icon:Register(NAME, ldb, XalsPlacesDB.minimap)

    if icon.SetButtonSize then
        icon:SetButtonSize(NAME, MINIMAP_ICON_SIZE)
        icon:RemoveButtonBorder(NAME)
        icon:RemoveButtonBackground(NAME)
        icon:SetButtonIcon(NAME, MINIMAP_ICON, MINIMAP_ICON_SIZE, "CENTER", 0, 0)
    end
    self.registered = true
end

function MinimapButton:IsShown()
    local saved = XalsPlacesDB and XalsPlacesDB.minimap
    return not (saved and saved.hide)
end

-- Backing the settings switch: LibDBIcon's own Show/Hide.
function MinimapButton:SetShown(shown)
    XalsPlacesDB.minimap = XalsPlacesDB.minimap or { hide = false }
    XalsPlacesDB.minimap.hide = not shown

    local icon = LibStub and LibStub("LibDBIcon-1.0", true)
    if not (icon and self.registered) then return end
    if shown then
        icon:Show(NAME)
    else
        icon:Hide(NAME)
    end
end
