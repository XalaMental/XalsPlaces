-- Engine.lua
-- Xal's Places - loading: saved settings, the skin, and what happens at login.
local addonName, addonTable = ...
local Engine = addonTable.Engine
local Brand = addonTable.BrandStyle

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name ~= addonName then return end
        if type(XalsPlacesDB) ~= "table" then XalsPlacesDB = {} end
        -- TomTom gets the spot too when it's installed, until switched off.
        if XalsPlacesDB.tomtomSyncEnabled == nil then XalsPlacesDB.tomtomSyncEnabled = true end
        -- Places has one look now: a color or style picked under the old Look page is
        -- cleared, so everyone starts on the standard one. Done before any window is built.
        XalsPlacesDB.skin, XalsPlacesDB.style = nil, nil
        addonTable.Skins.Apply(Brand, nil)
        Brand.ApplyStyle(nil)
    else
        -- a moment later, so Places has settled whether Routes is running it
        C_Timer.After(0, function() Engine:Init() end)
    end
end)

function Engine:Init()
    -- with Routes running Places, its settings are in Routes: no entry in the AddOns list here
    if not addonTable.Places.standDown then addonTable.SettingsPanel:Init() end
    addonTable.WhatsNew:CheckAndShow()
    addonTable.MinimapButton:Register()

    local Places = addonTable.Places
    if Places.standDown and not XalsPlacesDB.toldAboutRoutes then
        XalsPlacesDB.toldAboutRoutes = true
        print("|cff00ccffXal's Places:|r Xal's Xpedited Routes is installed, so it runs Places for you - one tavern sign, with its settings on the Places minimap button or under /xxr options.")
    end
    -- An older Routes can't take the newer locations from here.
    if Places.standDown and not _G.XalsRoutesPlaces then
        print("|cff00ccffXal's Places:|r Update Xal's Xpedited Routes to have it use these newer locations.")
    end
end
