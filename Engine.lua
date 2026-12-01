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
        -- before any window is built
        addonTable.Skins.Apply(Brand, XalsPlacesDB.skin)
    else
        -- a moment later, so Places has settled whether Routes is running it
        C_Timer.After(0, function() Engine:Init() end)
    end
end)

function Engine:Init()
    addonTable.SettingsPanel:Init()
    addonTable.WhatsNew:CheckAndShow()

    local Places = addonTable.Places
    if Places.standDown and not XalsPlacesDB.toldAboutRoutes then
        XalsPlacesDB.toldAboutRoutes = true
        print("|cff00ccffXal's Places:|r Xal's Xpedited Routes is installed, so it runs Places for you - one tavern sign, with its settings under /xxr options.")
    end
    -- An older Routes can't take the newer locations from here.
    if Places.standDown and not _G.XalsRoutesPlaces then
        print("|cff00ccffXal's Places:|r Update Xal's Xpedited Routes to have it use these newer locations.")
    end
end
