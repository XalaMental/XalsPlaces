-- SettingsPanel.lua
-- Xal's Places - the options window.
--
-- A painted title bar with a search box, a sidebar of four pages with their own icons,
-- and a window as tall as the open page. Home is the town banner with a card for each
-- pile; clicking a card pops up the list of what's in it. The standalone window is the
-- main way in (/xplaces); the game's AddOns list has an entry that opens it.
local addonName, addonTable = ...
local SettingsPanel = addonTable.SettingsPanel
local Brand = addonTable.BrandStyle

local PANEL_NAME = "Xal's Places"
local WINDOW_NAME = "XalsPlacesOptionsWindow"
local POPUP_NAME = "XalsPlacesOptionsList"

local ART = "Interface\\AddOns\\" .. addonName .. "\\Textures\\Menu\\"
local ICONS = "Interface\\AddOns\\" .. addonName .. "\\Textures\\Places\\Icon_"

local WIN_W, MIN_H = 700, 484
local TOP_H, SIDE_W = 86, 155
local PAGE_W = WIN_W - SIDE_W
local ROW_W = PAGE_W - 32

local function RGB(hex)
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

-- The window has its own fixed colors; the art is painted to sit on them.
local COLOR = {
    bg = "121214", bar = "1a1a1d", side = "17171a", hi = "232327", row = "1b1b1f", field = "101012",
    line = "2b2b30", edge = "3a3a41", text = "e4e2de", desc = "85848a", mark = "b4545a",
    on = "7fa77c", some = "c4787d", cardEdge = "8b909e", popEdge = "aab0bf", pop = "1b1b1f",
}

-- Section titles are pictures; these are the widths they were painted at (65 tall).
local HEADS = {
    HeadTavernSign = 343, HeadMinimap = 438, HeadPosition = 256, HeadCompass = 419,
    HeadPathStyle = 293, HeadRouter = 569, HeadTomTom = 256,
    HeadTown = 168, HeadShops = 169, HeadTraining = 240, HeadWorkshop = 278,
}

-- the four piles of cards, in the order the tavern sign opens them
local PILES = {
    { name = "Town",     head = "HeadTown",     icon = "inn",     keys = { "inn", "flight", "stable", "bank", "auction", "mailbox" } },
    { name = "Shops",    head = "HeadShops",    icon = "vendors", keys = { "vendor", "repair" } },
    { name = "Training", head = "HeadTraining", icon = "class",   keys = { "class", "pet", "weapon", "prof" } },
    { name = "Workshop", head = "HeadWorkshop", icon = "forge",   keys = { "forge", "anvil", "fire" } },
}

local TEXT = {
    howto = "Click a card to choose what's in it. Out in the world, click the tavern sign, point at a pile and pick a card to be led there.",
    listNote = "Switch off anything you never look for.",
    hunters = " The pet trainer shows for hunters only.",
    compass = "An arrow points the way, with the yards and the place, and the walk is drawn on your world map and minimap. Drag it to move it; right-click it to cancel. With Shortest Path Forever it follows the walking path.",
    router = "Used when the Places compass is off. Shortest Path Forever plans the walking route (round mountains, through gates, flights and boats) and draws it. Without it, or with this off, you get the game's own map pin.",
}

-- what the search box can find on each page, besides the card lists
local PAGE_WORDS = {
    Button = "tavern sign show the places button minimap button position reset",
    Compass = "places compass arrow open arc needle ring path style line dots",
    Guides = "shortest path forever use its route tomtom send the place",
}

local window, scroll, page -- the window, the scrolling area, and the open page inside it
local tabs = {}
local active = "Home"
local openPile, popup, catcher -- the card list that is up, if any
local found = ""               -- the searched word, to mark its row
local last, lastX              -- the element the next one goes under
local sizers, cardCounts = {}, {}

local function DB()
    return XalsPlacesDB
end

--------------------------------------------------------------------------------
-- Small pieces
--------------------------------------------------------------------------------
local function Fill(parent, color, layer, alpha)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    local r, g, b = RGB(COLOR[color])
    t:SetColorTexture(r, g, b, alpha or 1)
    return t
end

local function Picture(parent, file, w, h, layer)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    t:SetTexture(file)
    t:SetSize(w, h)
    return t
end

local function Words(parent, text, size, color, bold)
    local r, g, b = RGB(COLOR[color])
    return Brand.FS(parent, text, bold and Brand.BODY_SEMIBOLD_FONT_PATH or Brand.BODY_FONT_PATH, size, "", r, g, b)
end

local function SetColor(fs, color)
    local r, g, b = RGB(COLOR[color])
    fs:SetTextColor(r, g, b, 1)
end

-- a thin line round a frame
local function Edge(frame, color)
    local r, g, b = RGB(COLOR[color])
    local sides = {}
    for _, spec in ipairs({
        { "TOPLEFT", "TOPRIGHT", false }, { "BOTTOMLEFT", "BOTTOMRIGHT", false },
        { "TOPLEFT", "BOTTOMLEFT", true }, { "TOPRIGHT", "BOTTOMRIGHT", true },
    }) do
        local t = frame:CreateTexture(nil, "BORDER")
        t:SetPoint(spec[1])
        t:SetPoint(spec[2])
        if spec[3] then t:SetWidth(1) else t:SetHeight(1) end
        t:SetColorTexture(r, g, b, 1)
        sides[#sides + 1] = t
    end
    return function(newColor)
        local nr, ng, nb = RGB(COLOR[newColor])
        for _, t in ipairs(sides) do t:SetColorTexture(nr, ng, nb, 1) end
    end
end

local function Head(parent, key)
    return Picture(parent, ART .. key, HEADS[key] * 0.38, 65 * 0.38)
end

-- a raised button; width and height are what's seen, the art carries its own shadow
local function RaisedButton(parent, label, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(136, 36)
    local face = Picture(b, ART .. "Button", 136, 36, "BACKGROUND")
    face:SetPoint("CENTER")
    b:SetHighlightTexture(ART .. "Button", "ADD")
    b:GetHighlightTexture():SetAlpha(0.18)
    local fs = Words(b, label, 12, "text", true)
    fs:SetPoint("CENTER", 0, 1)
    fs:SetShadowOffset(1, -1)
    b:SetScript("OnClick", onClick)
    function b:SetSelected(selected)
        face:SetTexture(ART .. (selected and "ButtonOn" or "Button"))
    end
    return b
end

--------------------------------------------------------------------------------
-- The open page. Things go one under another; rows and the page itself are sized
-- from where their last line really ends, once drawn.
--------------------------------------------------------------------------------
local function Under(element, x, gap)
    element:SetPoint("TOPLEFT", last, "BOTTOMLEFT", x - lastX, -gap)
    last, lastX = element, x
end

local function Heading(key, gap)
    local word = Head(page, key)
    Under(word, 19, gap)
    local rule = Picture(page, ART .. "Filigree", 180, 7.5)
    Under(rule, 24, 0)
end

-- a switch row: the whole row is the button
local function Row(parent, width, label, desc, get, set, size)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, 26)

    local back = Fill(row, "row")
    back:SetAllPoints()
    back:Hide()

    local box = Picture(row, ART .. "BoxOff", 18, 18)
    box:SetPoint("TOPLEFT", row, "TOPLEFT", 7, desc and -9 or -4)

    local name = Words(row, label, size or 14, "text")
    name:SetPoint("TOPLEFT", row, "TOPLEFT", 36, desc and -10 or -6)

    local state = Words(row, "", 12, "desc")
    state:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, desc and -11 or -7)

    if desc then
        local text = Words(row, "", 13, "desc")
        text:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -4)
        text:SetWidth(width - 36 - 44)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(true)
        text:SetSpacing(3)
        text:SetText(desc)
        sizers[#sizers + 1] = { row, text, 10 }
    end

    if found ~= "" and label:lower():find(found, 1, true) then
        local mark = CreateFrame("Frame", nil, row)
        mark:SetAllPoints()
        Edge(mark, "mark")
        back:Show()
        row.found = true
    end

    function row:Refresh()
        local on = get() and true or false
        box:SetTexture(ART .. (on and "BoxOn" or "BoxOff"))
        state:SetText(on and "On" or "Off")
        SetColor(state, on and "on" or "desc")
    end
    row:SetScript("OnEnter", function() back:Show() end)
    row:SetScript("OnLeave", function() if not row.found then back:Hide() end end)
    row:SetScript("OnClick", function()
        set(not get())
        row:Refresh()
    end)
    row:Refresh()
    return row
end

local function PageRow(label, desc, get, set, gap)
    Under(Row(page, ROW_W, label, desc, get, set), 16, gap or 6)
end

local function Strip(file, icon)
    local town = Picture(page, ART .. file, PAGE_W, 84)
    town:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    local mark = Picture(page, icon, 64, 64, "OVERLAY")
    mark:SetPoint("TOPLEFT", page, "TOPLEFT", 22, -8)
    last, lastX = town, 0
end

--------------------------------------------------------------------------------
-- The list that pops up on a card
--------------------------------------------------------------------------------
-- The Places these pages change. With Xal's Xpedited Routes installed it runs Places, so
-- they work on its copy.
local function Running()
    local Places = addonTable.Places
    if Places.standDown then return _G.XalsRoutesPlaces end
    return Places.supported and Places or nil
end

local function CategoryLabel(key)
    for _, category in ipairs(addonTable.Places.CATEGORIES) do
        if category.key == key then return category.label end
    end
    return key
end

local function CountOn(pile)
    local n = 0
    for _, key in ipairs(pile.keys) do
        if Running():IsEnabled(key) then n = n + 1 end
    end
    return n
end

local function RefreshCount(pile)
    local fs = cardCounts[pile.name]
    if not fs then return end
    local n = CountOn(pile)
    fs:SetText(n .. " of " .. #pile.keys .. " on")
    SetColor(fs, n < #pile.keys and "some" or "on")
end

local ClosePopup -- defined below

local function OpenPopup(pile, card, centerX)
    ClosePopup()
    openPile = pile
    card.SetLit(true)

    -- a click anywhere else on the page shuts the list, or moves it to another card
    catcher = CreateFrame("Button", nil, page)
    catcher:SetAllPoints(page)
    catcher:SetFrameLevel(page:GetFrameLevel() + 10)
    catcher:SetScript("OnClick", function()
        for _, other in ipairs(page.cards) do
            if other:IsMouseOver() and other.pile ~= openPile then
                OpenPopup(other.pile, other, other.centerX)
                return
            end
        end
        ClosePopup()
    end)

    popup = _G[POPUP_NAME] or CreateFrame("Frame", POPUP_NAME)
    -- a fresh body each time; the named frame only exists so Escape can shut the list
    popup:SetParent(page)
    popup:ClearAllPoints()
    popup:SetWidth(236)
    popup:SetFrameStrata(window:GetFrameStrata())
    popup:SetFrameLevel(page:GetFrameLevel() + 20)
    popup:EnableMouse(true)
    local x = math.max(126, math.min(PAGE_W - 126, centerX))
    popup:SetPoint("BOTTOM", page, "TOPLEFT", x, -448)

    local body = CreateFrame("Frame", nil, popup)
    body:SetAllPoints()
    popup.body = body
    local back = Fill(body, "pop")
    back:SetAllPoints()
    Edge(body, "popEdge")

    local word = Head(body, pile.head)
    word:SetPoint("TOPLEFT", body, "TOPLEFT", 10, -9)
    local rule = Picture(body, ART .. "Filigree", 170, 7)
    rule:SetPoint("TOPLEFT", body, "TOPLEFT", 14, -33)

    local shut = CreateFrame("Button", nil, body)
    shut:SetSize(16, 16)
    shut:SetPoint("TOPRIGHT", body, "TOPRIGHT", -4, -4)
    shut:SetNormalTexture(ART .. "Back")
    shut:SetHighlightTexture(ART .. "Back", "ADD")
    shut:SetScript("OnClick", function() ClosePopup() end)

    local note = Words(body, "", 11, "desc")
    note:SetPoint("TOPLEFT", body, "TOPLEFT", 14, -46)
    note:SetWidth(212)
    note:SetJustifyH("LEFT")
    note:SetWordWrap(true)
    note:SetSpacing(2)
    note:SetText(TEXT.listNote .. (pile.name == "Training" and TEXT.hunters or ""))

    local under = note
    for i, key in ipairs(pile.keys) do
        local row = Row(body, 220, CategoryLabel(key), nil,
            function() return Running():IsEnabled(key) end,
            function(on)
                Running():SetEnabled(key, on)
                C_Timer.After(0, function() RefreshCount(pile) end)
            end, 13)
        row:SetPoint("TOPLEFT", under, "BOTTOMLEFT", i == 1 and -6 or 0, i == 1 and -5 or 0)
        under = row
    end

    popup:SetHeight(46 + 30 + #pile.keys * 26 + 10)
    popup:Show()
    C_Timer.After(0, function()
        local top, bottom = body:GetTop(), under:GetBottom()
        if openPile == pile and top and bottom then popup:SetHeight(top - bottom + 8) end
    end)

    -- while the list is up, Escape shuts it rather than the whole window
    for i, name in ipairs(UISpecialFrames) do
        if name == WINDOW_NAME then UISpecialFrames[i] = POPUP_NAME end
    end
    popup:SetScript("OnHide", function() ClosePopup() end)
end

function ClosePopup()
    if not openPile then return end
    openPile = nil
    for i, name in ipairs(UISpecialFrames) do
        if name == POPUP_NAME then UISpecialFrames[i] = WINDOW_NAME end
    end
    popup:SetScript("OnHide", nil)
    popup.body:Hide()
    popup:Hide()
    catcher:Hide()
    for _, card in ipairs(page.cards or {}) do card.SetLit(false) end
end

--------------------------------------------------------------------------------
-- Pages
--------------------------------------------------------------------------------
local function HomePage()
    local Places = addonTable.Places

    local banner = Picture(page, ART .. "Banner", PAGE_W, 212, "BACKGROUND")
    banner:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    local sign = Picture(page, ART .. "Sign", 128, 128)
    sign:SetPoint("TOP", banner, "TOP", 0, -18)
    local tagline = Picture(page, ART .. "Tagline", 520, 48, "OVERLAY")
    tagline:SetPoint("BOTTOM", banner, "BOTTOM", 0, 4)
    last, lastX = banner, 0

    local message
    if Places.standDown and not Running() then
        message = "Xal's Xpedited Routes is running Places. Update Routes to change these settings here, or type /xxr options."
    elseif not Places.standDown and not Places.supported then
        message = "Places works on WoW: Forever."
    end

    if not message then
        local cardW = (PAGE_W - 28 - 30) / 4
        local holder = CreateFrame("Frame", nil, page)
        holder:SetSize(PAGE_W, 232)
        Under(holder, 0, 10)
        for i, pile in ipairs(PILES) do
            local card = CreateFrame("Button", nil, holder)
            card:SetSize(cardW, 232)
            card:SetPoint("TOPLEFT", holder, "TOPLEFT", 14 + (i - 1) * (cardW + 10), 0)
            card.pile = pile
            card.centerX = 14 + (i - 1) * (cardW + 10) + cardW / 2

            local back = Fill(card, "pop")
            back:SetAllPoints()
            local paint = Edge(card, "cardEdge")
            card.SetLit = function(on) paint((on or card:IsMouseOver()) and "mark" or "cardEdge") end

            local icon = Picture(card, ICONS .. pile.icon, 72, 72)
            icon:SetPoint("TOP", card, "TOP", 0, -6)
            local word = Picture(card, ART .. pile.head, HEADS[pile.head] * 0.36, 65 * 0.36)
            word:SetPoint("TOP", card, "TOP", 0, -76)

            local names = {}
            for _, key in ipairs(pile.keys) do names[#names + 1] = CategoryLabel(key) end
            local list = Words(card, "", 11, "desc")
            list:SetPoint("TOP", card, "TOP", 0, -104)
            list:SetWidth(cardW - 6)
            list:SetSpacing(4)
            list:SetText(table.concat(names, "\n"))

            local count = Words(card, "", 11, "on", true)
            count:SetPoint("TOP", list, "BOTTOM", 0, -8)
            cardCounts[pile.name] = count
            RefreshCount(pile)

            card:SetScript("OnEnter", function() paint("mark") end)
            card:SetScript("OnLeave", function() paint(openPile == pile and "mark" or "cardEdge") end)
            card:SetScript("OnClick", function() OpenPopup(pile, card, card.centerX) end)
            page.cards[#page.cards + 1] = card
        end
    end

    local text = Words(page, "", 13, "text")
    text:SetWidth(PAGE_W - 48)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(true)
    text:SetSpacing(5)
    text:SetText(message or TEXT.howto)
    Under(text, 24, 14)
end

local function ButtonPage()
    local Places = Running()
    Strip("StripButton", ICONS .. "innsign")

    Heading("HeadTavernSign", 14)
    PageRow("Show the Places button", "Click it to open the cards. Drag it to move it.",
        function() return Places:ButtonShown() end,
        function(on) Places:SetButtonShown(on) end)

    Heading("HeadMinimap", 18)
    PageRow("Show the minimap button", "Click it to open these settings.",
        function() return addonTable.MinimapButton:IsShown() end,
        function(on) addonTable.MinimapButton:SetShown(on) end)

    Heading("HeadPosition", 18)
    local note = Words(page, "Puts the tavern sign back where it started.", 13, "desc")
    Under(note, 24, 10)
    local reset = RaisedButton(page, "Reset position", function() Places:ResetButtonPosition() end)
    Under(reset, 21, 10)
end

local function CompassPage()
    local Places = Running()
    local Arrow = Places.Arrow or addonTable.PlacesArrow
    Strip("StripCompass", ART .. "CompassIcon")

    Heading("HeadCompass", 14)
    PageRow("Places compass", TEXT.compass,
        function() return Arrow:IsEnabled() end,
        function(on) Arrow:SetEnabled(on) end)

    -- the arrows, each shown as it looks
    local label = Words(page, "Arrow", 14, "text")
    Under(label, 24, 12)
    local arrows = CreateFrame("Frame", nil, page)
    arrows:SetSize(ROW_W, 120)
    Under(arrows, 16, 8)
    local picked = {}
    local function MarkArrow()
        for key, button in pairs(picked) do button:SetSelected(key == Arrow:GetLook()) end
    end
    for i, look in ipairs(addonTable.FamilyCompass.LOOKS) do
        local button = RaisedButton(arrows, look.name, function()
            Arrow:SetLook(look.key)
            MarkArrow()
        end)
        button:SetPoint("TOPLEFT", arrows, "TOPLEFT", 5 + (i - 1) * 146, 0)
        local picture = CreateFrame("Frame", nil, arrows)
        picture:SetSize(120, 80)
        picture:SetPoint("TOP", button, "BOTTOM", 0, -4)
        local view = addonTable.FamilyCompass.New(picture, addonTable.FamilyCompass.PLACES_CENTER, false)
        view:SetLook(look.key)
        view:Layout(0.75)
        picked[look.key] = button
    end
    MarkArrow()

    Heading("HeadPathStyle", 18)
    local holder = CreateFrame("Frame", nil, page)
    holder:SetSize(ROW_W, 76)
    Under(holder, 16, 10)
    local buttons = {}
    local function Mark()
        for key, button in pairs(buttons) do button:SetSelected(key == Arrow:GetPathStyle()) end
    end
    for i, spec in ipairs({ { "line", "Line" }, { "dots", "Dots" } }) do
        local key = spec[1]
        local button = RaisedButton(holder, spec[2], function()
            Arrow:SetPathStyle(key)
            Mark()
        end)
        button:SetPoint("TOPLEFT", holder, "TOPLEFT", 5 + (i - 1) * 146, 0)
        -- the path each one draws
        local picture = CreateFrame("Frame", nil, holder)
        picture:SetSize(120, 30)
        picture:SetPoint("TOP", button, "BOTTOM", 0, -6)
        Arrow:PreviewPath(picture, key)
        buttons[key] = button
    end
    Mark()
end

local function GuidesPage()
    local Places = Running()
    Strip("StripGuides", ICONS .. "class")

    Heading("HeadRouter", 14)
    PageRow("Use its route", TEXT.router, function()
        local db = addonTable.Places.standDown and XalsXRDB or DB()
        local saved = db.places
        return not (saved and saved.noRouter)
    end, function(on) Places:SetUseRouter(on) end)

    -- Routes has its own TomTom setting
    if addonTable.Places.standDown then return end

    Heading("HeadTomTom", 18)
    PageRow("Send the place to TomTom", "If TomTom is installed, its arrow points to the place as well.",
        function() return DB().tomtomSyncEnabled end,
        function(on) DB().tomtomSyncEnabled = on end)
end

local SECTIONS = {
    { name = "Home", build = HomePage, icon = ART .. "House" },
    { name = "Button", build = ButtonPage, icon = ICONS .. "innsign" },
    { name = "Compass", build = CompassPage, icon = ART .. "CompassIcon" },
    { name = "Guides", build = GuidesPage, icon = ICONS .. "class" },
}

--------------------------------------------------------------------------------
-- Showing a page
--------------------------------------------------------------------------------
-- The window is as tall as the page, up to what fits on screen; past that the page
-- scrolls with the mouse wheel.
local function Fit()
    if not (window and page and last) then return end
    for _, sizer in ipairs(sizers) do
        local top, bottom = sizer[1]:GetTop(), sizer[2]:GetBottom()
        if top and bottom then sizer[1]:SetHeight(top - bottom + sizer[3]) end
    end
    local top, bottom = page:GetTop(), last:GetBottom()
    if not (top and bottom) then return end
    local total = top - bottom + 20
    local tallest = UIParent:GetHeight() - 40
    window:SetHeight(math.max(MIN_H, math.min(tallest, TOP_H + total)))
    local view = window:GetHeight() - TOP_H - 1
    page:SetHeight(math.max(total, view))
    scroll.range = math.max(0, total - view)
    if scroll:GetVerticalScroll() > scroll.range then scroll:SetVerticalScroll(scroll.range) end
end

local function Show(name)
    -- where Places cannot run there is nothing to set
    if not Running() then name = "Home" end
    ClosePopup()
    active = name
    for key, tab in pairs(tabs) do tab:SetSelected(key == name) end

    if page then page:Hide() end
    page = CreateFrame("Frame", nil, scroll)
    page:SetSize(PAGE_W, MIN_H - TOP_H)
    page.cards = {}
    scroll:SetScrollChild(page)
    scroll:SetVerticalScroll(0)
    scroll.range = 0
    sizers, cardCounts, last, lastX = {}, {}, nil, 0

    for _, section in ipairs(SECTIONS) do
        if section.name == name then section.build() end
    end
    -- twice: heights are only known once the page has drawn
    C_Timer.After(0, function()
        Fit()
        C_Timer.After(0, Fit)
    end)
end

-- Goes to whatever the typed word names: a card list, or a page.
local function Search(text)
    found = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if found == "" then
        Show(active)
        return
    end
    if not Running() then return end

    for i, pile in ipairs(PILES) do
        for _, key in ipairs(pile.keys) do
            if CategoryLabel(key):lower():find(found, 1, true) then
                Show("Home")
                local card = page.cards[i]
                if card then OpenPopup(pile, card, card.centerX) end
                return
            end
        end
    end
    for _, section in ipairs(SECTIONS) do
        local words = PAGE_WORDS[section.name]
        if words and words:find(found, 1, true) then
            Show(section.name)
            return
        end
    end
end

--------------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------------
local function BuildTopBar(f)
    local bar = Fill(f, "bar", "BORDER")
    bar:SetPoint("TOPLEFT")
    bar:SetPoint("TOPRIGHT")
    bar:SetHeight(TOP_H)

    local sign = Picture(f, ICONS .. "innsign", 64, 64)
    sign:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -5)
    local title = Picture(f, ART .. "Title", 262, 41)
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 76, -20)
    local line = Picture(f, ART .. "Filigree", 334, 14, "OVERLAY")
    line:SetPoint("TOPLEFT", f, "TOPLEFT", 7, -66)

    local box = CreateFrame("EditBox", nil, f)
    box:SetSize(206, 24)
    box:SetPoint("TOPRIGHT", f, "TOPRIGHT", -46, -25)
    box:SetAutoFocus(false)
    box:SetFont(Brand.BODY_FONT_PATH, 12, "")
    box:SetTextColor(RGB(COLOR.text))
    box:SetTextInsets(8, 8, 0, 0)
    local field = Fill(box, "field")
    field:SetAllPoints()
    local paint = Edge(box, "edge")
    local hint = Words(box, "Search settings", 12, "desc")
    hint:SetPoint("LEFT", box, "LEFT", 8, 0)
    box:SetScript("OnTextChanged", function(self, byUser)
        hint:SetShown(self:GetText() == "")
        if byUser then Search(self:GetText()) end
    end)
    box:SetScript("OnEditFocusGained", function() paint("mark") end)
    box:SetScript("OnEditFocusLost", function() paint("edge") end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

    local close = CreateFrame("Button", nil, f)
    close:SetSize(30, 30)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -22)
    close:SetNormalTexture(ART .. "Close")
    close:SetHighlightTexture(ART .. "Close", "ADD")
    close:GetHighlightTexture():SetAlpha(0.25)
    close:SetScript("OnClick", function() f:Hide() end)
end

local function BuildTab(f, i, section)
    local tab = CreateFrame("Button", nil, f)
    tab:SetSize(SIDE_W - 1, 50)
    tab:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(TOP_H + 20) - (i - 1) * 50)

    local back = Fill(tab, "hi", "BORDER")
    back:SetAllPoints()
    local mark = Fill(tab, "mark", "ARTWORK")
    mark:SetPoint("TOPLEFT")
    mark:SetPoint("BOTTOMLEFT")
    mark:SetWidth(3)

    local glow = Picture(tab, ART .. "TabGlow", 62, 62, "ARTWORK")
    glow:SetPoint("CENTER", tab, "LEFT", 31, 0)
    local icon = Picture(tab, section.icon, 42, 42, "OVERLAY")
    icon:SetPoint("CENTER", tab, "LEFT", 31, 0)

    local label = Words(tab, section.name, 14, "desc")
    label:SetPoint("LEFT", tab, "LEFT", 61, 0)

    function tab:SetSelected(selected)
        self.selected = selected
        back:SetShown(selected)
        mark:SetShown(selected)
        glow:SetShown(selected)
        label:SetFont(selected and Brand.BODY_SEMIBOLD_FONT_PATH or Brand.BODY_FONT_PATH, 14, "")
        SetColor(label, selected and "text" or "desc")
    end
    tab:SetScript("OnEnter", function(self)
        if not self.selected then SetColor(label, "text") end
    end)
    tab:SetScript("OnLeave", function(self)
        if not self.selected then SetColor(label, "desc") end
    end)
    tab:SetScript("OnClick", function()
        found = ""
        Show(section.name)
    end)
    return tab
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
        -- kept by the top left corner, so a taller page grows downward
        local x, y = self:GetLeft(), self:GetTop()
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
        DB().optionsPos = { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = x, y = y }
    end)
    f:SetClampedToScreen(true)

    -- its own default spot, so it doesn't land on another Xal's window
    local pos = DB().optionsPos
    if pos and pos.point then
        f:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
    else
        f:SetPoint("TOP", UIParent, "TOP", -60, -70)
    end

    local back = Fill(f, "bg")
    back:SetAllPoints()

    local side = Fill(f, "side", "BORDER")
    side:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -TOP_H)
    side:SetPoint("BOTTOMLEFT")
    side:SetWidth(SIDE_W)
    local split = Fill(f, "line", "ARTWORK")
    split:SetPoint("TOPLEFT", f, "TOPLEFT", SIDE_W - 1, -TOP_H)
    split:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", SIDE_W - 1, 0)
    split:SetWidth(1)

    BuildTopBar(f)

    tabs = {}
    for i, section in ipairs(SECTIONS) do
        tabs[section.name] = BuildTab(f, i, section)
    end

    local discord = Brand.MakeDiscordLogoLink(f, 100)
    discord:SetPoint("BOTTOM", f, "BOTTOMLEFT", SIDE_W / 2, 16)

    scroll = CreateFrame("ScrollFrame", nil, f)
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", SIDE_W, -TOP_H)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 1)
    scroll.range = 0
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        self:SetVerticalScroll(math.max(0, math.min(self.range, self:GetVerticalScroll() - delta * 40)))
    end)

    f:SetScript("OnHide", function()
        ClosePopup()
        found = ""
    end)
    f:Hide()
    return f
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

    local header = Brand.HEADER_COLOR
    local title = Brand.FS(panel, PANEL_NAME, Brand.TITLE_FONT_PATH, 22, "", header[1], header[2], header[3])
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
