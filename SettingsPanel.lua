-- SettingsPanel.lua
-- Xal's Places - settings.
--
-- The family layout: a sidebar of sections, one small page each, every setting in its own
-- card, and a window as tall as the open page. The standalone window is the main way in
-- (/xplaces); the game's AddOns list has an entry that opens it.
local addonName, addonTable = ...
local SettingsPanel = addonTable.SettingsPanel
local Brand = addonTable.BrandStyle

local PANEL_NAME = "Xal's Places"
local WINDOW_NAME = "XalsPlacesOptionsWindow"

local SIDEBAR_W, CONTENT_W = 132, 400
local WIN_W = 20 + SIDEBAR_W + 34 + CONTENT_W + 20
local MIN_H = 340
local PAD, GAP = 14, 14
local LABEL_SIZE, DESC_SIZE = 14, 13

local window, content
local cards, refreshers, tabs = {}, {}, {}
local active = "Home"

local function DB()
    return XalsPlacesDB
end

local function Color(fs, c)
    fs:SetTextColor(c[1], c[2], c[3], 1)
end

--------------------------------------------------------------------------------
-- Cards. Everything inside one chains off card.anchor (the last thing added), so
-- the card can be sized from that element's real bottom once the page has drawn.
--------------------------------------------------------------------------------
local function NewCard(title)
    local card = CreateFrame("Frame", nil, content)
    local previous = cards[#cards]
    if previous then
        card:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -GAP)
    else
        card:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    end
    card:SetWidth(CONTENT_W)
    card:SetHeight(60)
    Brand.Rim(card, "inner")

    local top = card:CreateTexture(nil, "ARTWORK")
    top:SetColorTexture(0, 0, 0, 0)
    top:SetHeight(1)
    top:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -4)
    top:SetWidth(CONTENT_W - PAD * 2)
    card.anchor = top

    if title then
        local head = Brand.FS(card, title, Brand.BODY_SEMIBOLD_FONT_PATH, 15, "", 1, 1, 1)
        Color(head, Brand.HEADER_COLOR)
        head:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -PAD)
        card.anchor = head
    end
    cards[#cards + 1] = card
    return card
end

local function Place(card, element, gap, x)
    element:SetPoint("TOPLEFT", card.anchor, "BOTTOMLEFT", x or 0, -gap)
    card.anchor = element
end

local function Note(card, text, gap)
    local fs = Brand.FS(card, "", Brand.BODY_FONT_PATH, DESC_SIZE, "", 1, 1, 1)
    Color(fs, Brand.DESC_COLOR)
    fs:SetWidth(CONTENT_W - PAD * 2)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(true)
    fs:SetText(text)
    Place(card, fs, gap or 8)
    return fs
end

-- A switch with its label to the right. get/set read and write the setting.
local function Switch(card, label, get, set, gap, x, width)
    local switch = Brand.MakeSwitch(card)
    Place(card, switch, gap or 12, x)
    local fs = Brand.FS(card, label, Brand.BODY_FONT_PATH, LABEL_SIZE, "", 1, 1, 1)
    Color(fs, Brand.TEXT_COLOR)
    fs:SetPoint("LEFT", switch, "RIGHT", 8, 0)
    fs:SetWidth(width or (CONTENT_W - PAD * 2 - 52))
    fs:SetJustifyH("LEFT")
    switch.OnToggle = function(self) set(self:GetChecked() and true or false) end
    refreshers[#refreshers + 1] = function() switch:SetChecked(get() and true or false) end
    return switch
end

local function Button(card, label, width, onClick, gap)
    local button = Brand.MakeButton(card, label, width, 26, onClick)
    Place(card, button, gap or 12)
    return button
end

--------------------------------------------------------------------------------
-- Pages
--------------------------------------------------------------------------------
local function HomePage()
    local card = NewCard(nil)
    local icon = card:CreateTexture(nil, "ARTWORK")
    icon:SetSize(96, 96)
    icon:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Icon.png")
    Place(card, icon, 10, (CONTENT_W - PAD * 2 - 96) / 2)

    local lead = Brand.FS(card, "Whoever you need, one click away.", Brand.TITLE_FONT_PATH, 16, "", 1, 1, 1)
    Color(lead, Brand.HEADER_COLOR)
    lead:SetWidth(CONTENT_W - PAD * 2)
    lead:SetJustifyH("CENTER")
    Place(card, lead, 12, -(CONTENT_W - PAD * 2 - 96) / 2)

    if addonTable.Places.standDown then
        Note(card, "Xal's Xpedited Routes is installed, so it runs Places for you: one tavern sign, and its settings are in Routes. Type /xxr options to open them.", 14)
        return
    end
    if not addonTable.Places.supported then
        Note(card, "Places works on WoW: Forever.", 14)
        return
    end
    Note(card, "Click the tavern sign and four small piles of cards open beside it (Town, Shops, Training, Workshop). Point at a pile and its cards fan out, each with how far the nearest one is. Click a card and you're led to the nearest one on your continent. Drag the sign wherever you like it; the left side of your screen leaves the cards room to open.", 14)
end

local function ButtonPage()
    local Places = addonTable.Places
    local card = NewCard("Tavern sign")
    Switch(card, "Show the Places button", function() return Places:ButtonShown() end,
        function(on) Places:SetButtonShown(on) end)
    Note(card, "Click it to open the cards. Drag it to move it.")

    card = NewCard("Position")
    Note(card, "Puts the tavern sign back where it started.")
    Button(card, "Reset position", 160, function() Places:ResetButtonPosition() end)
end

local function CompassPage()
    local Arrow = addonTable.PlacesArrow
    local card = NewCard("Places compass")
    Switch(card, "Places compass", function() return Arrow:IsEnabled() end,
        function(on) Arrow:SetEnabled(on) end)
    Note(card, "An arrow circles the map medallion to point the way, with the yards and the place underneath, and the walk is drawn on your world map and minimap. Drag it to move it; right-click it to cancel. With Shortest Path Forever it follows the walking path.")

    card = NewCard("Path style")
    local row = CreateFrame("Frame", nil, card)
    row:SetSize(CONTENT_W - PAD * 2, 70)
    Place(card, row, 10)
    local buttons = {}
    for i, spec in ipairs({ { "line", "Line" }, { "dots", "Dots" } }) do
        local key = spec[1]
        local button = Brand.MakeButton(row, spec[2], 176, 28, function()
            Arrow:SetPathStyle(key)
            for k, b in pairs(buttons) do b:SetSelected(k == key) end
        end)
        button:SetPoint("TOPLEFT", row, "TOPLEFT", (i - 1) * 190, 0)
        -- the path each one draws
        local picture = CreateFrame("Frame", nil, row)
        picture:SetSize(120, 30)
        picture:SetPoint("TOP", button, "BOTTOM", 0, -6)
        Arrow:PreviewPath(picture, key)
        buttons[key] = button
    end
    refreshers[#refreshers + 1] = function()
        for k, b in pairs(buttons) do b:SetSelected(k == Arrow:GetPathStyle()) end
    end
end

local function PlacesPage()
    local Places = addonTable.Places
    local card = NewCard("Show in the cards")
    Note(card, "Switch off anything you never look for. The pet trainer shows for hunters only.")
    -- two columns
    local rows = math.ceil(#Places.CATEGORIES / 2)
    local grid = CreateFrame("Frame", nil, card)
    grid:SetSize(CONTENT_W - PAD * 2, rows * 30)
    Place(card, grid, 10)
    for i, category in ipairs(Places.CATEGORIES) do
        local column, line = math.floor((i - 1) / rows), (i - 1) % rows
        local switch = Brand.MakeSwitch(grid)
        switch:SetPoint("TOPLEFT", grid, "TOPLEFT", column * 190, -line * 30)
        local fs = Brand.FS(grid, category.label, Brand.BODY_FONT_PATH, DESC_SIZE, "", 1, 1, 1)
        Color(fs, Brand.TEXT_COLOR)
        fs:SetPoint("LEFT", switch, "RIGHT", 8, 0)
        local key = category.key
        switch.OnToggle = function(self) Places:SetEnabled(key, self:GetChecked() and true or false) end
        refreshers[#refreshers + 1] = function() switch:SetChecked(Places:IsEnabled(key)) end
    end
end

local function GuidesPage()
    local Places = addonTable.Places
    local card = NewCard("Shortest Path Forever")
    Switch(card, "Use its route", function()
        local saved = DB().places
        return not (saved and saved.noRouter)
    end, function(on) Places:SetUseRouter(on) end)
    Note(card, "Used when the Places compass is off. Shortest Path Forever plans the walking route (round mountains, through gates, flights and boats) and draws it. Without it, or with this off, you get the game's own map pin.")

    card = NewCard("TomTom")
    Switch(card, "Send the place to TomTom", function() return DB().tomtomSyncEnabled end,
        function(on) DB().tomtomSyncEnabled = on end)
    Note(card, "If TomTom is installed, its arrow points to the place as well.")
end

local function LookPage()
    local Skins = addonTable.Skins
    local card = NewCard("Skin")
    Note(card, "Colors for this window and the cards.")
    local rows = math.ceil(#Skins.ORDER / 2)
    local grid = CreateFrame("Frame", nil, card)
    grid:SetSize(CONTENT_W - PAD * 2, rows * 64)
    Place(card, grid, 10)
    for i, key in ipairs(Skins.ORDER) do
        local palette = Skins.Get(key)
        local column, line = (i - 1) % 2, math.floor((i - 1) / 2)
        local tile = CreateFrame("Button", nil, grid)
        tile:SetSize(176, 52)
        tile:SetPoint("TOPLEFT", grid, "TOPLEFT", column * 190, -line * 64)
        local function Hex(hex)
            return tonumber(hex:sub(2, 3), 16) / 255, tonumber(hex:sub(4, 5), 16) / 255, tonumber(hex:sub(6, 7), 16) / 255
        end
        -- a little window in the skin's own colors
        local back = tile:CreateTexture(nil, "BACKGROUND")
        back:SetAllPoints()
        back:SetColorTexture(Hex(palette.panel))
        local stripe = tile:CreateTexture(nil, "BORDER")
        stripe:SetPoint("TOPLEFT", tile, "TOPLEFT", 8, -28)
        stripe:SetSize(160, 3)
        stripe:SetColorTexture(Hex(palette.header))
        local name = Brand.FS(tile, Skins.LABELS[key], Brand.BODY_SEMIBOLD_FONT_PATH, 12, "", Hex(palette.header))
        name:SetPoint("TOPLEFT", tile, "TOPLEFT", 10, -9)
        local sample = Brand.FS(tile, "Places", Brand.BODY_FONT_PATH, 11, "", Hex(palette.text))
        sample:SetPoint("TOPLEFT", tile, "TOPLEFT", 10, -35)
        Brand.Rim(tile, Brand.skinKey == key and "tileOn" or "tile")
        tile:SetScript("OnClick", function()
            DB().skin = key
            Skins.Apply(Brand, key)
            addonTable.Places:Redraw()
            SettingsPanel:Rebuild()
        end)
    end
end

local SECTIONS = {
    { name = "Home", build = HomePage },
    { name = "Button", build = ButtonPage },
    { name = "Compass", build = CompassPage },
    { name = "Places", build = PlacesPage },
    { name = "Guides", build = GuidesPage },
    { name = "Look", build = LookPage },
}

--------------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------------
local pageFrame -- what the open page is built on; thrown away on a change of page

local function Fit()
    if not (window and content) then return end
    local total = 0
    for _, card in ipairs(cards) do
        local top, bottom = card:GetTop(), card.anchor and card.anchor:GetBottom()
        if top and bottom then card:SetHeight(math.max(40, top - bottom + PAD + 4)) end
        total = total + card:GetHeight() + GAP
    end
    window:SetHeight(math.max(MIN_H, total + 96 + 24))
end

local function Show(name)
    -- with Routes running Places there is nothing to set here
    if addonTable.Places.standDown or not addonTable.Places.supported then name = "Home" end
    active = name
    for key, tab in pairs(tabs) do tab:SetSelected(key == name) end
    if pageFrame then pageFrame:Hide() end
    pageFrame = CreateFrame("Frame", nil, window)
    pageFrame:SetPoint("TOPLEFT", window, "TOPLEFT", 20 + SIDEBAR_W + 34, -96)
    pageFrame:SetSize(CONTENT_W, 10)
    content = pageFrame
    cards, refreshers = {}, {}
    for _, section in ipairs(SECTIONS) do
        if section.name == name then section.build() end
    end
    for _, refresh in ipairs(refreshers) do refresh() end
    -- twice: card heights are only known once the page has drawn
    C_Timer.After(0, function()
        Fit()
        C_Timer.After(0, Fit)
    end)
end

local function Build()
    local f = CreateFrame("Frame", WINDOW_NAME, UIParent)
    f:SetSize(WIN_W, MIN_H)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        DB().optionsPos = { point = point, relPoint = relPoint, x = x, y = y }
    end)
    f:SetClampedToScreen(true)

    -- its own default spot, so it doesn't land on another Xal's window
    local pos = DB().optionsPos
    if pos and pos.point then
        f:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
    else
        f:SetPoint("TOP", UIParent, "TOP", -60, -110)
    end

    Brand.ApplyBackground(f)
    Brand.DrawBorder(f)

    Brand.Title(f, PANEL_NAME, 26, "TOP", f, "TOP", 0, -20)
    Brand.DrawHeaderDivider(f, 20, 62, WIN_W - 40)

    local close = Brand.MakeCloseButton(f, function() f:Hide() end)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -Brand.SAFE_MARGIN, -Brand.SAFE_MARGIN)

    tabs = {}
    for i, section in ipairs(SECTIONS) do
        local tab = Brand.MakeButton(f, section.name, SIDEBAR_W, 28, function() Show(section.name) end)
        tab:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -96 - (i - 1) * 32)
        tab:SetPlain(true)
        tabs[section.name] = tab
    end

    local bar = Brand.VBar(f)
    bar:SetPoint("TOPLEFT", f, "TOPLEFT", 20 + SIDEBAR_W + 12, -88)
    bar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 20 + SIDEBAR_W + 12, 20)

    local discord = Brand.MakeDiscordLogoLink(f, SIDEBAR_W - 16)
    discord:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 28, 22)

    f:Hide()
    return f
end

-- After a skin change: the window again, in the new colors, on the same page.
function SettingsPanel:Rebuild()
    if not window then return end
    local shown = window:IsShown()
    window:Hide()
    pageFrame = nil
    window = Build()
    Show(active)
    window:SetShown(shown)
end

function SettingsPanel:Open()
    if not window then
        window = Build()
        if UISpecialFrames then table.insert(UISpecialFrames, WINDOW_NAME) end
    elseif window:IsShown() then
        window:Hide()
        return
    end
    window:Show()
    Show(active)
end

-- The entry in the game's AddOns list opens the window rather than repeating it.
function SettingsPanel:Init()
    if not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
    local panel = CreateFrame("Frame")
    panel.name = PANEL_NAME

    local title = Brand.FS(panel, PANEL_NAME, Brand.TITLE_FONT_PATH, 22, "", 1, 1, 1)
    Color(title, Brand.HEADER_COLOR)
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)

    local blurb = Brand.FS(panel, "A tavern sign that leads you to vendors, trainers, banks, mailboxes and more.",
        Brand.BODY_FONT_PATH, 13, "", 0.85, 0.85, 0.85)
    blurb:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
    blurb:SetPoint("RIGHT", panel, "RIGHT", -16, 0)
    blurb:SetJustifyH("LEFT")
    blurb:SetWordWrap(true)

    local open = Brand.MakeButton(panel, "Open Xal's Places options", 260, 28, function() SettingsPanel:Open() end)
    open:SetPoint("TOPLEFT", blurb, "BOTTOMLEFT", 0, -20)

    local category = Settings.RegisterCanvasLayoutCategory(panel, PANEL_NAME)
    category.ID = PANEL_NAME
    Settings.RegisterAddOnCategory(category)
    self.category = category
end
