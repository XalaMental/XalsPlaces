-- ChatCommands.lua
-- Xal's Places - /xplaces. The tavern sign and the settings window are the main way in;
-- these are for those who'd rather type.
local addonName, addonTable = ...

local function Say(text)
    print("|cff00ccffXal's Places:|r " .. text)
end

local function Help()
    Say("Commands:")
    print("  |cff00ff00/xplaces|r - Opens the settings.")
    print("  |cff00ff00/xplaces go <place>|r - Points you at the nearest forge, anvil, fire, mailbox, inn, flight, stable, bank, auction, repair, vendor (any kind), general goods, food, reagents, ammo, pet trainer, a weapon master (for example /xplaces go daggers), your class trainer or a profession's trainer.")
    print("  |cff00ff00/xplaces next|r - Leads you to the next nearest one of the same kind.")
    print("  |cff00ff00/xplaces stop|r - Puts the compass away.")
    print("  |cff00ff00/xplaces button|r - Shows or hides the tavern sign. |cff00ff00button reset|r puts it back.")
end

SLASH_XALSPLACES1 = "/xplaces"
SlashCmdList["XALSPLACES"] = function(msg)
    local text = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local Places = addonTable.Places

    if text == "" or text == "options" then
        addonTable.SettingsPanel:Open()
    elseif text == "help" then
        Help()
    elseif text == "stop" then
        Places:ClearTarget()
    elseif text == "button" or text == "button reset" then
        if Places.standDown then
            Say("Xal's Xpedited Routes is running Places: its button settings are under /xxr options.")
        elseif text == "button reset" then
            Places:ResetButtonPosition()
        else
            Places:SetButtonShown(not Places:ButtonShown())
        end
    else
        Places:GoByWord((text:gsub("^go%s+", "")))
    end
end

-- Keys for Options > Key Bindings (see Bindings.xml): the next nearest one, and the tavern sign.
-- With Xal's Xpedited Routes running Places, they work on its copy.
BINDING_HEADER_XALSPLACES = "Xal's Places"
BINDING_NAME_XALSPLACES_NEXT = "Lead me to the next nearest one"
BINDING_NAME_XALSPLACES_SIGN = "Open or close the tavern sign"

local function Running()
    local Places = addonTable.Places
    if Places.standDown then return _G.XalsRoutesPlaces end
    return Places.supported and Places or nil
end

function XalsPlaces_Next()
    local running = Running()
    if running then running:GoToNext() end
end

function XalsPlaces_ToggleSign()
    local running = Running()
    if running and running.button then
        running.button:Click()
    else
        print("|cff00ccffXal's Places:|r The tavern sign is hidden. Show it with /xplaces button.")
    end
end