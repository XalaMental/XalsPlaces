-- Helpers.lua
-- Xal's Places - the few helpers the shared Places files use.
local addonName, addonTable = ...
local Helpers = addonTable.Helpers

Helpers.FALLBACK_YARDS_PER_UNIT = 4000 -- rough approximation, used only when the client can't measure a zone

function Helpers.IsValidPoint(pos)
    return type(pos) == "table"
        and type(pos.point) == "string"
        and type(pos.x) == "number"
        and type(pos.y) == "number"
end

-- Returns `pos` if it's valid, otherwise a fresh copy of `default`.
function Helpers.SanitizePoint(pos, default)
    if Helpers.IsValidPoint(pos) then
        return pos
    end
    return { point = default.point, x = default.x, y = default.y }
end

-- A zone map's real size in yards, measured once through Blizzard's own conversion.
local zoneSizeCache = {}

local function MeasureZoneYards(mapID)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
    local function worldPoint(x, y)
        local _, pos = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(x, y))
        if not pos then return nil, nil end
        return pos:GetXY()
    end
    local ok, w, h = pcall(function()
        local x1, y1 = worldPoint(0.4, 0.5)
        local x2, y2 = worldPoint(0.6, 0.5)
        local x3, y3 = worldPoint(0.5, 0.4)
        local x4, y4 = worldPoint(0.5, 0.6)
        if not (x1 and x2 and x3 and x4) then return nil end
        return math.sqrt((x2 - x1)^2 + (y2 - y1)^2) / 0.2,
               math.sqrt((x4 - x3)^2 + (y4 - y3)^2) / 0.2
    end)
    -- A real zone is somewhere in the hundreds-to-thousands of yards across.
    if ok and w and h and w > 300 and w < 30000 and h > 300 and h < 30000 then
        return { w = w, h = h }
    end
    return nil
end

-- Yards between two points (0-1 map fractions) on one zone map. The first argument is
-- unused here; Routes passes its map library through it.
function Helpers.NodeDistanceYards(_, mapID, x1, y1, x2, y2)
    local size = zoneSizeCache[mapID]
    if size == nil then
        size = MeasureZoneYards(mapID) or false
        zoneSizeCache[mapID] = size
    end
    local dx, dy = x2 - x1, y2 - y1
    if size then return math.sqrt((dx * size.w)^2 + (dy * size.h)^2) end
    return math.sqrt(dx * dx + dy * dy) * Helpers.FALLBACK_YARDS_PER_UNIT
end
