local addonName, SDB = ...

-- -------------------------------------------------------------
-- Window tabs: every window of the addon one click from the main window
-- -------------------------------------------------------------
-- A strip of tabs attached to the main window, drawn with the game's own tab art: hanging from its bottom edge (the
-- default) or, as icon tabs, from its left edge; or none. Cards, Options, Restore and Share are the views that fill
-- the space over the cards: one of them is the selected tab, as in the game's windows. Arsenal, SpellPad, Audit and
-- Guide open a window beside it; they are switches. A tab's name is white, and gold while its window is open. The
-- strip sits just under the main window's frame, whose edge and shadow fall over the tabs' tops.
-- The tabs call the same functions as the Workshop buttons, the Options gear and the Tools menu, which all stay.
-- Both settings are account-wide look settings (SDB.OPTION_KEYS): tabPosition ("below", "left" or "off") and
-- tabStyle ("icons" = icons only, otherwise icons and names; the side tabs are always icons only).
--
--   SDB.Tabs.Attach(win)        builds the strip once (end of SDB.BuildUI)
--   SDB.Tabs.Layout()           places the strip again after a setting changes
--   SDB.Tabs.LeftWidth()        extra room the strip takes left of the main window (0 unless it is there)
--   SDB.Tabs.FillOptions(g, pad) the two rows of chips in Options > General > Windows
--   SDB.Tabs.Report(emit, arg)  /sps tabs [x|y <n>]: where the tabs sit, and a session nudge to tune the fit

local CreateFrame = CreateFrame
local ipairs = ipairs
local pairs = pairs
local math = math
local tonumber = tonumber
local tostring = tostring
local string = string
local _G = _G

SDB.Tabs = SDB.Tabs or {}
local T = SDB.Tabs

local ICON = 16
local TICK = 0.2      -- how often the lit tabs are checked: windows open and close from many places

-- The game's own tab art (the character window's tabs below a window, the quest log's icon tabs on its side).
-- Without it on a client, the tabs are plain chips a little away from the frame, as before.
local BOTTOM_ART = {
    normal = { "uiframe-tab-left", "_uiframe-tab-center", "uiframe-tab-right" },
    active = { "uiframe-activetab-left", "_uiframe-activetab-center", "uiframe-activetab-right" },
}
local SIDE_ART = { bg = "common-sidetab", sel = "common-sidetab-selected", hover = "common-sidetab-hover" }
local ART_H = 32          -- a bottom tab, as the game makes it
local ART_X = 11          -- the first bottom tab, right of the window's left edge (the game's value)
local ART_GAP = 1         -- between two bottom tabs (the game's value)
local SIDE_GAP = 3        -- between two side tabs (the game's value)
local GROUP_GAP = 10      -- between the view tabs and the window tabs

-- How far the tabs reach in under the frame, for each frame layout (Skin.FrameLayout): y for the bottom tabs, x for
-- the side tabs. The strip sits one frame level below the main window, so the frame's edge and its shadow fall over
-- the tabs' tops. The game's own 2 left a gap of about 3 units under the metal frame (screenshots, Forever), so the
-- tabs go 5 units further in. /sps tabs x|y <n> moves them for this session, to find better values.
local FIT = {
    metal = { x = 7, y = 7 }, simple = { x = 7, y = 7 }, dialog = { x = 9, y = 9 }, classic = { x = 9, y = 9 },
}
-- the outer side of the (mirrored) side tab art, empty margin and bevel, around its dark inside (measured on a
-- Forever screenshot: 6 left the icons about 3 units off centre)
local SIDE_PAD = 12
local SIDE_ICON = 24      -- the side tabs show only an icon, so it is bigger than on the bottom tabs
T.nudge = { x = 0, y = 0 }

-- the chip look (no game art): sizes and gaps
local CHIP_H = 26
local CHIP_GAP = 4
local BELOW_X = 10    -- the strip's left end, right of the main window's left edge
local BELOW_Y = 8     -- the strip's top, under the main window's bottom edge (the metal frame overhangs a little)
local LEFT_X = 12     -- the strip's right edge, left of the main window's left edge (the frame overhangs 8)
local LEFT_Y = 40     -- the first tab, under the main window's top edge (clear of the title bar)

-- a tab plays no sound of its own for a window: each window plays its open / close sound (Skin.lua), and a click
-- that changes no window gets the tab's click sound

local function Shown(name)
    local f = _G[name]
    return (f and f.IsShown and f:IsShown()) and true or false
end

-- the docked windows that sit over the cards (under the main window's title bar, Dock.lua)
local function Covering()
    local list = {}
    local D = SDB.Dock
    if not (D and D.windows) then return list end
    for _, w in ipairs(D.windows) do
        if w:IsShown() and not D.Side(w) then list[#list + 1] = w end
    end
    return list
end

local function ShareShown()
    local p = _G["GalleonBridgeProfilesFrame"]
    return (p and p:IsShown() and p.sdbTabBar and p.sdbTabBar.selected == 2) and true or false
end

-- name, icon, tooltip line, what lights the tab, what a click does. `view` = one of the windows that fill the space
-- over the cards: like the game's tabs, one of them is the selected tab. The others open a window beside the main
-- window (or the SpellPad) and are switches; `close` is their hint while they are lit.
local TABS = {
    { name = "Cards", icon = "Interface\\Icons\\INV_Misc_Note_01", view = true,
        tip = "Back to your cards. Closes the windows that cover them.",
        lit = function() return #Covering() == 0 end,
        click = function()
            for _, w in ipairs(Covering()) do
                -- SpellPad Builder asks first when it has changes that were not applied
                if not (w.sdbCloseRequest and w.sdbCloseRequest(w)) then w:Hide() end
            end
        end },
    { name = "Options", icon = "Interface\\Icons\\INV_Misc_Gear_01", view = true,
        tip = "Window and SpellPad settings.",
        lit = function() return Shown("GalleonBridgeOptionsFrame") end,
        click = function()
            if T.win and T.win.ToggleOptions then T.win.ToggleOptions() end
        end },
    { name = "Restore", icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", view = true,
        tip = "Brings back an earlier snapshot of a page or profile.",
        lit = function() return Shown("GalleonBridgeRestoreFrame") end,
        click = function()
            if not SDB.Snapshots then return end
            SDB.Snapshots.Toggle()
        end },
    { name = "Share", title = "Import / Export", icon = "Interface\\Icons\\INV_Scroll_03", view = true,
        tip = "Share pages and profiles as text strings.",
        lit = ShareShown,
        click = function()
            if T.win and T.win.OpenProfiles then T.win.OpenProfiles(2) end
        end },
    { name = "Arsenal", icon = "Interface\\Icons\\Trade_BlackSmithing", close = "Click to close it.",
        tip = "Your spells, items and ready-made macros. Click one to put it on the selected card.",
        lit = function() return Shown("GalleonSpellBrowserFrame") end,
        click = function()
            local B = SDB.SpellBrowser
            if not B then return end
            -- the Workshop button's pin: open = pinned, so a lit tab unpins and closes
            B.SetPinned(not Shown("GalleonSpellBrowserFrame"))
        end },
    { name = "SpellPad", icon = "Interface\\AddOns\\SpellPadStudio\\textures\\icon", close = "Click to hide it.",
        tip = "The on-screen button pad.",
        lit = function() return Shown("GalleonBridgeMatrixFrame") end,
        click = function()
            -- the Workshop button does it (sound, combat refusal, "Always show SpellPad")
            local b = T.win and T.win.matrixDropBtn
            if b then b:Click() end
        end },
    { name = "Audit", icon = "Interface\\Icons\\INV_Misc_Spyglass_02", close = "Click to close it.",
        tip = "Lists every card with a problem, on every page. Click one to open it.",
        lit = function() return Shown("GalleonAuditFrame") end,
        click = function()
            if not SDB.Audit then return end
            SDB.Audit.Toggle()
        end },
    { name = "Guide", title = "Setup Guide", icon = "Interface\\Icons\\INV_Misc_Map_01", close = "Click to close it.",
        tip = "Walks you through setting up your keypad.",
        lit = function() return Shown("GalleonSetupGuideFrame") end,
        click = function()
            if not SDB.Setup then return end
            SDB.Setup.Toggle()
        end },
}

local function HasAll(list)
    for _, name in pairs(list) do
        if not SDB.AtlasInfo(name) then return false end
    end
    return true
end

-- true when this client has the game's tab art (checked once, when the strip is built)
local function ArtAvailable()
    return HasAll(BOTTOM_ART.normal) and HasAll(BOTTOM_ART.active) and HasAll(SIDE_ART)
end

function T.Position()
    local v = SDB.db and SDB.db.tabPosition
    if v == "left" or v == "off" then return v end
    return "below"
end

function T.IconsOnly()
    return (SDB.db and SDB.db.tabStyle == "icons") and true or false
end

-- whether the tabs show their names now: the side tabs are the game's icon tabs, so they never do
function T.ShowsNames()
    local pos = T.Position()
    if pos == "left" and T.art then return false end
    return not T.IconsOnly()
end

-- whether the Tab look choice means anything at the current position (Options, the Setup Guide)
function T.NamesOffered()
    local pos = T.Position()
    return pos == "below" or (pos == "left" and not T.art)
end

-- The setters Options and the Setup Guide share; both redraw the tabs and the Options chips at once
function T.SetPosition(v)
    if SDB.db then SDB.db.tabPosition = v end
    T.Layout()
    if T.RefreshOptions then T.RefreshOptions() end
end

function T.SetIconsOnly(on)
    if SDB.db then SDB.db.tabStyle = on and "icons" or nil end
    T.Layout()
    if T.RefreshOptions then T.RefreshOptions() end
end

local function Fit()
    local layout = SDB.Skin and SDB.Skin.FrameLayout and SDB.Skin.FrameLayout() or "metal"
    local f = FIT[layout] or FIT.metal
    return f.x + T.nudge.x, f.y + T.nudge.y, layout
end

-- ---------------------------------------------------------------
-- Drawing one tab
-- The icon and its grey border in whole physical pixels: at a fraction of a pixel the two can round apart, and the
-- icon then covers one side of the border
local function SizeIcon(b, size)
    local px = SDB.UI.OnePixel(b)
    local inner = math.max(1, math.floor(size / px + 0.5)) * px
    b.icon:SetSize(inner, inner)
    b.iconBorder:SetSize(inner + 2 * px, inner + 2 * px)
end

-- ---------------------------------------------------------------
-- A view tab that is lit is the selected tab (the game's selected art); a lit window tab keeps the normal art. The
-- name of either is gold while lit and white otherwise.
local function Draw(b)
    if not b.art then
        b:SetSelected(b.sdbLit)
        return
    end
    local spec = b.spec
    local selected = spec.view and b.sdbLit or false
    local side = b.mode == "side"
    for _, t in ipairs(b.art.normal) do t:SetShown(not side and not selected) end
    for _, t in ipairs(b.art.active) do t:SetShown(not side and selected) end
    for _, t in ipairs(b.art.hl) do t:SetShown(not side and not selected) end
    for _, t in pairs(b.side) do t:SetShown(side) end
    b.side.sel:SetShown(side and selected)
    b.text:SetFontObject(b.sdbLit and "GameFontNormalSmall" or "GameFontHighlightSmall")
    -- the grey border behind the icon is one physical pixel larger on each side, as on the pages' context icons
    SizeIcon(b, side and SIDE_ICON or ICON)
    b.icon:ClearAllPoints()
    b.text:ClearAllPoints()
    local fx, fy = Fit()
    if side then
        -- centred on the part of the tab that shows: the art's outer margin is empty, its inner end is under the frame
        b.icon:SetPoint("CENTER", b, "CENTER", math.floor((SIDE_PAD - fx) / 2 + 0.5), 0)
        b.text:Hide()
        return
    end
    -- the game's text heights (2, or -3 when selected) count on the tab reaching 2 under the frame; deeper, the
    -- part that shows is shorter, so the name moves down by half the difference
    local ty = (selected and -3 or 2) - math.floor((fy - 2) / 2)
    if b.names then
        local content = ICON + 4 + math.ceil(b.text:GetStringWidth() or 40)
        local x = math.floor((b:GetWidth() - content) / 2)
        b.icon:SetPoint("LEFT", b, "LEFT", x, ty)
        b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
        b.text:Show()
    else
        b.icon:SetPoint("CENTER", b, "CENTER", 0, ty)
        b.text:Hide()
    end
end

-- The strip is not a child of the main window (a child can't stay below its parent, and the game raises the main
-- window on every click): it sits one frame level under it in the same strata, and follows its scale and alpha.
-- Returns true when the scale changed (the icons' pixel sizes then need working out again).
local function FollowWindow()
    local strip, win = T.strip, T.win
    if not (strip and win) then return end
    local level = math.max(0, win:GetFrameLevel() - 1)
    if strip:GetFrameLevel() ~= level then
        strip:SetFrameLevel(level)
        for _, b in ipairs(T.buttons or {}) do b:SetFrameLevel(level) end
    end
    if strip:GetFrameStrata() ~= win:GetFrameStrata() then strip:SetFrameStrata(win:GetFrameStrata()) end
    local scale = win:GetScale()
    local rescaled = strip:GetScale() ~= scale
    if rescaled then strip:SetScale(scale) end
    local alpha = win:GetAlpha()
    if strip:GetAlpha() ~= alpha then strip:SetAlpha(alpha) end
    return rescaled
end

-- lights the tabs whose windows are open
function T.Paint()
    if not T.buttons then return end
    for i, b in ipairs(T.buttons) do
        local on = TABS[i].lit() and true or false
        if b.sdbLit ~= on then
            b.sdbLit = on
            Draw(b)
        end
    end
end

-- The windows beside the main window on its left (Audit and the Arsenal) move out of the strip's way
local function Redock()
    local D = SDB.Dock
    if not (D and D.windows) then return end
    for _, w in ipairs(D.windows) do
        if w:IsShown() and D.Side(w) == "left" then D.Place(w) end
    end
end

-- Room the strip takes left of the main window, in the main window's units, on top of the usual gap there
-- (Dock.lua's SIDE_GAP and the SpellPad's dock). The usual gap already covers the frame's 8 unit overhang.
function T.LeftWidth()
    local s = T.strip
    if not (s and T.Position() == "left") then return 0 end
    if T.art then
        local x = Fit()
        return math.max(0, (s:GetWidth() or 0) - x - 6)
    end
    return (s:GetWidth() or 0) + LEFT_X - 4
end

-- the width of a bottom tab: the game's rule (name + 20, never narrower than its two end pieces) plus the icon
local function BottomWidth(b)
    local ends = (b.endW or 0)
    local w = ICON + 20
    if b.names then w = w + 4 + math.ceil(b.text:GetStringWidth() or 40) end
    return math.max(ends, w)
end

local function LayoutArt(pos, win, strip)
    local fx, fy = Fit()
    local names = T.ShowsNames()
    local x, y, prevView = 0, 0, nil
    local sideW, sideH = 0, 0
    for _, b in ipairs(T.buttons) do
        b.mode = pos == "left" and "side" or "bottom"
        b.names = names
        b:ClearAllPoints()
        if prevView ~= nil and prevView ~= (b.spec.view or false) then
            if pos == "left" then y = y + GROUP_GAP else x = x + GROUP_GAP end
        end
        prevView = b.spec.view or false
        if pos == "left" then
            sideW, sideH = b.sideW, b.sideH
            b:SetSize(sideW, sideH)
            b:SetPoint("TOPRIGHT", strip, "TOPRIGHT", 0, -y)
            y = y + sideH + SIDE_GAP
        else
            local w = BottomWidth(b)
            b:SetSize(w, ART_H)
            b:SetPoint("TOPLEFT", strip, "TOPLEFT", x, 0)
            x = x + w + ART_GAP
        end
        Draw(b)
    end
    strip:ClearAllPoints()
    if pos == "left" then
        strip:SetSize(sideW, math.max(1, y - SIDE_GAP))
        strip:SetPoint("TOPRIGHT", win, "TOPLEFT", fx, -LEFT_Y)
    else
        strip:SetSize(math.max(1, x - ART_GAP), ART_H)
        strip:SetPoint("TOPLEFT", win, "BOTTOMLEFT", ART_X, fy)
    end
end

local function LayoutChips(pos, win, strip)
    local icons = not T.ShowsNames()
    local widest = 0
    for _, b in ipairs(T.buttons) do
        b.sdbW = icons and (CHIP_H + 4) or math.ceil(8 + ICON + 6 + (b.text:GetStringWidth() or 40) + 12)
        widest = math.max(widest, b.sdbW)
    end
    local x, y = 0, 0
    for _, b in ipairs(T.buttons) do
        b:ClearAllPoints()
        b.icon:ClearAllPoints()
        b.text:ClearAllPoints()
        SizeIcon(b, ICON)
        if icons then
            b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
            b.text:Hide()
        else
            b.icon:SetPoint("LEFT", b, "LEFT", 8, 0)
            b.text:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
            b.text:Show()
        end
        if pos == "left" then
            -- one width down the side, so the column reads as one block
            b:SetSize(widest, CHIP_H)
            b:SetPoint("TOPRIGHT", strip, "TOPRIGHT", 0, -y)
            y = y + CHIP_H + CHIP_GAP
        else
            b:SetSize(b.sdbW, CHIP_H)
            b:SetPoint("TOPLEFT", strip, "TOPLEFT", x, 0)
            x = x + b.sdbW + CHIP_GAP
        end
    end
    strip:ClearAllPoints()
    if pos == "left" then
        strip:SetSize(widest, y - CHIP_GAP)
        strip:SetPoint("TOPRIGHT", win, "TOPLEFT", -LEFT_X, -LEFT_Y)
    else
        strip:SetSize(x - CHIP_GAP, CHIP_H)
        strip:SetPoint("TOPLEFT", win, "BOTTOMLEFT", BELOW_X, -BELOW_Y)
    end
end

function T.Layout()
    local strip, win = T.strip, T.win
    if not (strip and win) then return end
    local pos = T.Position()
    if pos == "off" then
        strip:Hide()
        Redock()
        return
    end
    FollowWindow()
    if T.art then LayoutArt(pos, win, strip) else LayoutChips(pos, win, strip) end
    strip:SetShown(win:IsShown())
    T.Paint()
    Redock()
end

-- ---------------------------------------------------------------
-- Building the tabs
-- ---------------------------------------------------------------
local function AddTip(b, spec)
    b:HookScript("OnEnter", function(self)
        local anchor = T.Position() == "left" and "ANCHOR_LEFT" or "ANCHOR_BOTTOM"
        -- without names on the tabs, the tooltip is the only place the name shows, so it shows even with help
        -- tooltips off
        SDB.Tip.Begin(self, anchor, spec.title or spec.name, T.ShowsNames() and "control" or "data")
        SDB.Tip.Line(spec.tip)
        if self.sdbLit and spec.close then SDB.Tip.Hint(spec.close) end
        SDB.Tip.Done()
    end)
    b:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function OnTabClick(b, spec)
    -- like the game's tabs, the selected view tab does nothing; Cards (or another view) leaves it
    if spec.view and b.sdbLit then return end
    spec.click()
    T.Paint()
end

-- the icon and its thin grey border: a grey square behind it, one physical pixel larger on each side (a solid fill
-- blends at fractional positions, where four 1 pixel lines would drop out); b.iconBorder
local function NewIcon(b, spec)
    local icon = b:CreateTexture(nil, "ARTWORK", nil, 2)
    icon:SetSize(ICON, ICON)
    icon:SetTexture(spec.icon)
    if spec.icon:find("^Interface\\Icons\\") then
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- trims the game icons' built-in border
    end
    local border = b:CreateTexture(nil, "ARTWORK", nil, 1)
    border:SetColorTexture(0.40, 0.40, 0.40, 1)
    border:SetPoint("CENTER", icon, "CENTER", 0, 0)
    border:SetSize(ICON + 2, ICON + 2)
    b.iconBorder = border
    return icon
end

-- the chip look, for a client without the game's tab art
local function NewChipTab(strip, i)
    local spec = TABS[i]
    local b = SDB.UI.ChoiceChip(strip, spec.name, 80, CHIP_H)
    b.spec = spec
    b.icon = NewIcon(b, spec)
    b.text:SetFontObject("GameFontHighlight")
    b:SetScript("OnClick", function(self) OnTabClick(self, spec) end)
    -- hooks, not SetScript: the chip brightens its line from its own OnEnter / OnLeave
    AddTip(b, spec)
    return b
end

-- One piece of the bottom art, laid out as the game does (whole atlases at their own size; the middle tiles)
local function BottomPiece(b, layer, atlas, alpha)
    local t = b:CreateTexture(nil, layer)
    if atlas:sub(1, 1) == "_" then t:SetHorizTile(true) end
    t:SetAtlas(atlas, true)
    if alpha then
        t:SetBlendMode("ADD")
        t:SetAlpha(alpha)
    end
    return t
end

local function BottomSet(b, names, layer, leftX, rightX, alpha)
    local l = BottomPiece(b, layer, names[1], alpha)
    l:SetPoint("TOPLEFT", b, "TOPLEFT", leftX, 0)
    local r = BottomPiece(b, layer, names[3], alpha)
    r:SetPoint("TOPRIGHT", b, "TOPRIGHT", rightX, 0)
    local m = BottomPiece(b, layer, names[2], alpha)
    m:SetPoint("TOPLEFT", l, "TOPRIGHT", 0, 0)
    m:SetPoint("TOPRIGHT", r, "TOPLEFT", 0, 0)
    return { l, m, r }
end

-- One piece of the side art, mirrored for the window's left edge: texture coordinates first, then the atlas
local function SidePiece(b, layer, atlas)
    local t = b:CreateTexture(nil, layer)
    t:SetTexCoord(1, 0, 0, 1)
    t:SetAtlas(atlas, false)
    local info = SDB.AtlasInfo(atlas)
    t:SetSize(info.width, info.height)
    t:SetPoint("CENTER", b, "CENTER", 0, 0)
    return t
end

-- a tab with the game's art: the bottom pieces (normal, selected, hover) and the side pieces; Draw shows one set
local function NewArtTab(strip, i)
    local spec = TABS[i]
    local b = CreateFrame("Button", nil, strip)
    b.spec = spec
    b.sdbKeepLight = true -- the tab art is dark: the Window style's dark-text scan leaves its names alone
    b.art = {
        normal = BottomSet(b, BOTTOM_ART.normal, "BACKGROUND", -3, 7),
        active = BottomSet(b, BOTTOM_ART.active, "BACKGROUND", -1, 8),
        hl = BottomSet(b, BOTTOM_ART.normal, "HIGHLIGHT", -3, 7, 0.4),
    }
    local lw, rw = SDB.AtlasInfo(BOTTOM_ART.normal[1]), SDB.AtlasInfo(BOTTOM_ART.normal[3])
    b.endW = (lw and lw.width or 0) + (rw and rw.width or 0)
    b.side = {
        bg = SidePiece(b, "BACKGROUND", SIDE_ART.bg),
        sel = SidePiece(b, "OVERLAY", SIDE_ART.sel),
        hover = SidePiece(b, "HIGHLIGHT", SIDE_ART.hover),
    }
    -- the game sizes its side tab to the art, less the 5 empty units at the top and the bottom
    local info = SDB.AtlasInfo(SIDE_ART.bg)
    b.sideW, b.sideH = info.width, info.height - 5
    b.icon = NewIcon(b, spec)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.text:SetText(spec.name)
    b:SetScript("OnClick", function(self) OnTabClick(self, spec) end)
    SDB.UI.AddClickSound(b)
    AddTip(b, spec)
    return b
end

function T.Attach(win)
    if T.strip or not win then return end
    T.win = win
    -- not a child of the main window, so it can stay below it (FollowWindow)
    local strip = CreateFrame("Frame", "GalleonWindowTabs", UIParent)
    strip:Hide()
    T.strip = strip
    T.art = ArtAvailable()
    T.buttons = {}
    for i in ipairs(TABS) do
        T.buttons[i] = T.art and NewArtTab(strip, i) or NewChipTab(strip, i)
    end
    local acc = 0
    strip:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < TICK then return end
        acc = 0
        if FollowWindow() then T.Layout() else T.Paint() end
    end)
    -- a child of the main window of our own shows and hides the strip with it
    local follow = CreateFrame("Frame", nil, win)
    follow:SetScript("OnShow", function() T.Layout() end)
    follow:SetScript("OnHide", function() strip:Hide() end)
    if SDB.ApplyLSMToFrame then SDB.ApplyLSMToFrame(strip) end
    T.Layout()
end

-- /sps tabs [x|y <n>]: where the tabs sit; x / y move them in over the frame for this session (to tune FIT)
function T.Report(emit, arg)
    local axis, n = string.match(arg or "", "^([xy])%s+(%-?%d+)$")
    if axis then
        T.nudge[axis] = tonumber(n)
        T.Layout()
    end
    local fx, fy, layout = Fit()
    emit("Window tabs")
    emit("Position: " .. T.Position() .. "; names on the tabs: " .. tostring(T.ShowsNames()))
    emit("Game tab art: " .. (T.art == nil and "not built yet (open the main window)" or (T.art and "yes" or "no, chips")))
    emit("Window frame: " .. layout .. "; bottom tabs reach up " .. fy .. ", side tabs reach in " .. fx
        .. " (session nudge x " .. T.nudge.x .. ", y " .. T.nudge.y .. ")")
    if T.strip then
        emit("Strip: " .. (T.strip:IsShown() and "shown" or "hidden") .. ", " .. math.floor(T.strip:GetWidth() or 0)
            .. " x " .. math.floor(T.strip:GetHeight() or 0) .. "; room taken left of the window: " .. T.LeftWidth())
        for i, b in ipairs(T.buttons or {}) do
            local spec = TABS[i]
            local state = b.sdbLit and (spec.view and "selected" or "lit") or "-"
            emit(string.format("  %s: %d wide, %s", spec.name, math.floor(b:GetWidth() or 0), state))
        end
    end
    emit("To try another fit: /sps tabs y 3 (bottom tabs) or /sps tabs x 3 (side tabs); the value adds to the frame's own.")
end

-- ---------------------------------------------------------------
-- Options > General > Windows: two rows of chips at the group's cursor (g.cur); PAD = the group's inner margin
-- ---------------------------------------------------------------
function T.FillOptions(g, PAD)
    local function Click() PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856) end

    local posLabel = g:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    posLabel:SetPoint("TOPLEFT", g, "TOPLEFT", PAD, -(g.cur + 4))
    posLabel:SetText("Tabs")
    local off = SDB.UI.ChoiceChip(g, "Off", 50, 22)
    off:SetPoint("TOPRIGHT", g, "TOPRIGHT", -PAD, -g.cur)
    local left = SDB.UI.ChoiceChip(g, "Left", 56, 22)
    left:SetPoint("RIGHT", off, "LEFT", -6, 0)
    local below = SDB.UI.ChoiceChip(g, "Below", 56, 22)
    below:SetPoint("RIGHT", left, "LEFT", -6, 0)
    g.cur = g.cur + 30

    local showLabel = g:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    showLabel:SetPoint("TOPLEFT", g, "TOPLEFT", PAD, -(g.cur + 4))
    showLabel:SetText("Tab look")
    local iconsChip = SDB.UI.ChoiceChip(g, "Icons", 56, 22)
    iconsChip:SetPoint("TOPRIGHT", g, "TOPRIGHT", -PAD, -g.cur)
    local both = SDB.UI.ChoiceChip(g, "Icons and Names", 112, 22)
    both:SetPoint("RIGHT", iconsChip, "LEFT", -6, 0)
    g.cur = g.cur + 30

    -- hooks, not SetScript: the chips brighten their line from their own OnEnter / OnLeave
    local TIPS = {
        [below] = { "Tabs Below the Window", "Every window one click away, on tabs that hang under the main window." },
        [left] = { "Tabs on the Left", "Icon tabs down the main window's left side; hover over one to see its name. Audit, the Arsenal and the SpellPad move out of their way." },
        [off] = { "No Tabs", "The windows open from the Workshop buttons, the Options gear and the Tools menu." },
        [both] = { "Icons and Names", "Each tab shows its icon and its name." },
        [iconsChip] = { "Icons Only", "Smaller tabs. Hover over one to see its name." },
    }
    for chip, t in pairs(TIPS) do
        chip:HookScript("OnEnter", function(self)
            SDB.Tip.Begin(self, "ANCHOR_RIGHT", t[1], "control")
            SDB.Tip.Line(t[2])
            SDB.Tip.Done()
        end)
        chip:HookScript("OnLeave", function() GameTooltip:Hide() end)
    end

    local function Refresh()
        local pos, icons = T.Position(), T.IconsOnly()
        below:SetSelected(pos == "below")
        left:SetSelected(pos == "left")
        off:SetSelected(pos == "off")
        both:SetSelected(not icons)
        iconsChip:SetSelected(icons)
        -- the side tabs are icons only, so the choice only counts below the window
        local offered = T.NamesOffered()
        for _, chip in ipairs({ both, iconsChip }) do
            chip:SetEnabled(offered)
            chip:SetAlpha(offered and 1 or 0.45)
        end
        showLabel:SetAlpha(offered and 1 or 0.45)
    end

    T.RefreshOptions = Refresh
    local function SetPosition(v)
        Click()
        T.SetPosition(v)
    end
    local function SetIcons(on)
        Click()
        T.SetIconsOnly(on)
    end
    below:SetScript("OnClick", function() SetPosition("below") end)
    left:SetScript("OnClick", function() SetPosition("left") end)
    off:SetScript("OnClick", function() SetPosition("off") end)
    both:SetScript("OnClick", function() SetIcons(false) end)
    iconsChip:SetScript("OnClick", function() SetIcons(true) end)
    g:HookScript("OnShow", Refresh)
    Refresh()
end
