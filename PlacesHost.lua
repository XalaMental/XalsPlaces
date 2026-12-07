-- PlacesHost.lua
-- Xal's Places
--
-- What the shared Places files need to know about the addon carrying them. Xal's Xpedited
-- Routes has its own version of this file.
local addonName, addonTable = ...

addonTable.PlacesHost = {
    standalone = true,                     -- steps aside when Routes is installed
    chat = "Xal's Places",                 -- the name in front of chat lines
    title = "Xal's Places",                -- the name given to Shortest Path for walks
    tooltip = "Xal's Places",
    owner = "XalsPlaces",                  -- the owner given to Shortest Path for routes
    command = "/xplaces go",
    frame = "XalsPlaces",                  -- start of the on-screen frames' names
    db = function() return XalsPlacesDB end,
    arrowLooks = true,                     -- carries the silver arrows (Textures\Arrow)
}
