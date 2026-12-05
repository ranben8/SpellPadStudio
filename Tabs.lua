local addonName, SDB = ...

-- -------------------------------------------------------------
-- Window tabs: every window of the addon one click from the main window
-- -------------------------------------------------------------
-- A strip of tabs on the main window, below it (the default) or down its left side outside the frame, or none.
-- Each tab opens its window and lights while that window is open; clicking a lit tab closes it again. The tabs call
-- the same functions as the Workshop buttons, the Options gear and the Tools menu, which all stay. Cards closes the
-- windows docked over the cards. Both settings are account-wide look settings (SDB.OPTION_KEYS): tabPosition
-- ("below", "left" or "off") and tabStyle ("icons" = icons only, otherwise icons and names).
--
--   SDB.Tabs.Attach(win)        builds the strip once (end of SDB.BuildUI)
--   SDB.Tabs.Layout()           places the strip again after a setting changes
--   SDB.Tabs.LeftWidth()        extra room the strip takes left of the main window (0 unless it is there)
--   SDB.Tabs.FillOptions(g, pad) the two rows of chips in Options > General > Windows

local CreateFrame = CreateFrame
local ipairs = ipairs
local pairs = pairs
local math = math
local _G = _G

SDB.Tabs = SDB.Tabs or {}
local T = SDB.Tabs

local TAB_H = 26
local ICON = 16
local GAP = 4         -- between two tabs
local BELOW_X = 10    -- the strip's left end, right of the main window's left edge
local BELOW_Y = 8     -- the strip's top, under the main window's bottom edge (the metal frame overhangs a little)
local LEFT_X = 12     -- the strip's right edge, left of the main window's left edge (the frame overhangs 8)
local LEFT_Y = 40     -- the first tab, under the main window's top edge (clear of the title bar)
local TICK = 0.2      -- how often the lit tabs are checked: windows open and close from many places

-- a tab plays no sound of its own for a window: each window plays its open / close sound (Skin.lua), and a click
-- that changes no window gets the tab chip's click sound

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

-- name, icon, tooltip line, what lights the tab, what a click does. `close` is the hint while the tab is lit.
local TABS = {
    { name = "Cards", icon = "Interface\\Icons\\INV_Misc_Note_01",
        tip = "Back to your cards. Closes the windows that cover them.",
        lit = function() return #Covering() == 0 end,
        click = function()
            for _, w in ipairs(Covering()) do
                -- SpellPad Builder asks first when it has changes that were not applied
                if not (w.sdbCloseRequest and w.sdbCloseRequest(w)) then w:Hide() end
            end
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
    { name = "Options", icon = "Interface\\Icons\\INV_Misc_Gear_01", close = "Click to close it.",
        tip = "Window and SpellPad settings.",
        lit = function() return Shown("GalleonBridgeOptionsFrame") end,
        click = function()
            if T.win and T.win.ToggleOptions then T.win.ToggleOptions() end
        end },
    { name = "Audit", icon = "Interface\\Icons\\INV_Misc_Spyglass_02", close = "Click to close it.",
        tip = "Lists every card with a problem, on every page. Click one to open it.",
        lit = function() return Shown("GalleonAuditFrame") end,
        click = function()
            if not SDB.Audit then return end
            SDB.Audit.Toggle()
        end },
    { name = "Restore", icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", close = "Click to close it.",
        tip = "Brings back an earlier snapshot of a page or profile.",
        lit = function() return Shown("GalleonBridgeRestoreFrame") end,
        click = function()
            if not SDB.Snapshots then return end
            SDB.Snapshots.Toggle()
        end },
    { name = "Share", title = "Import / Export", icon = "Interface\\Icons\\INV_Scroll_03", close = "Click to close it.",
        tip = "Share pages and profiles as text strings.",
        lit = ShareShown,
        click = function()
            if ShareShown() then
                _G["GalleonBridgeProfilesFrame"]:Hide()
            elseif T.win and T.win.OpenProfiles then
                T.win.OpenProfiles(2)
            end
        end },
    { name = "Guide", title = "Setup Guide", icon = "Interface\\Icons\\INV_Misc_Map_01", close = "Click to close it.",
        tip = "Walks you through setting up your keypad.",
        lit = function() return Shown("GalleonSetupGuideFrame") end,
        click = function()
            if not SDB.Setup then return end
            SDB.Setup.Toggle()
        end },
}

function T.Position()
    local v = SDB.db and SDB.db.tabPosition
    if v == "left" or v == "off" then return v end
    return "below"
end

function T.IconsOnly()
    return (SDB.db and SDB.db.tabStyle == "icons") and true or false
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

-- lights the tabs whose windows are open
function T.Paint()
    if not T.buttons then return end
    for i, b in ipairs(T.buttons) do
        local on = TABS[i].lit() and true or false
        if b.sdbLit ~= on then
            b.sdbLit = on
            b:SetSelected(on)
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
    if not (s and s:IsShown() and T.Position() == "left") then return 0 end
    return (s:GetWidth() or 0) + LEFT_X - 4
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
    local icons = T.IconsOnly()
    local widest = 0
    for _, b in ipairs(T.buttons) do
        b.sdbW = icons and (TAB_H + 4) or math.ceil(8 + ICON + 6 + (b.text:GetStringWidth() or 40) + 12)
        widest = math.max(widest, b.sdbW)
    end
    local x, y = 0, 0
    for _, b in ipairs(T.buttons) do
        b:ClearAllPoints()
        b.icon:ClearAllPoints()
        b.text:ClearAllPoints()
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
            b:SetSize(widest, TAB_H)
            b:SetPoint("TOPRIGHT", strip, "TOPRIGHT", 0, -y)
            y = y + TAB_H + GAP
        else
            b:SetSize(b.sdbW, TAB_H)
            b:SetPoint("TOPLEFT", strip, "TOPLEFT", x, 0)
            x = x + b.sdbW + GAP
        end
    end
    strip:ClearAllPoints()
    if pos == "left" then
        strip:SetSize(widest, y - GAP)
        strip:SetPoint("TOPRIGHT", win, "TOPLEFT", -LEFT_X, -LEFT_Y)
    else
        strip:SetSize(x - GAP, TAB_H)
        strip:SetPoint("TOPLEFT", win, "BOTTOMLEFT", BELOW_X, -BELOW_Y)
    end
    strip:Show()
    T.Paint()
    Redock()
end

local function NewTab(strip, i)
    local spec = TABS[i]
    local b = SDB.UI.ChoiceChip(strip, spec.name, 80, TAB_H)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(ICON, ICON)
    icon:SetTexture(spec.icon)
    if spec.icon:find("^Interface\\Icons\\") then
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- trims the game icons' built-in border
    end
    b.icon = icon
    b.text:SetFontObject("GameFontHighlight")
    b:SetScript("OnClick", function()
        spec.click()
        T.Paint()
    end)
    -- hooks, not SetScript: the chip brightens its line from its own OnEnter / OnLeave
    b:HookScript("OnEnter", function(self)
        local anchor = T.Position() == "left" and "ANCHOR_LEFT" or "ANCHOR_BOTTOM"
        -- with icons only, the tooltip is the only place the name shows, so it shows even with help tooltips off
        SDB.Tip.Begin(self, anchor, spec.title or spec.name, T.IconsOnly() and "data" or "control")
        SDB.Tip.Line(spec.tip)
        if self.sdbLit and spec.close then SDB.Tip.Hint(spec.close) end
        SDB.Tip.Done()
    end)
    b:HookScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

function T.Attach(win)
    if T.strip or not win then return end
    T.win = win
    local strip = CreateFrame("Frame", "GalleonWindowTabs", win)
    T.strip = strip
    T.buttons = {}
    for i in ipairs(TABS) do T.buttons[i] = NewTab(strip, i) end
    local acc = 0
    strip:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < TICK then return end
        acc = 0
        T.Paint()
    end)
    if SDB.ApplyLSMToFrame then SDB.ApplyLSMToFrame(strip) end
    T.Layout()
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
        [below] = { "Tabs Below the Window", "Every window one click away, on tabs under the main window. A lit tab's window is open; click it again to close it." },
        [left] = { "Tabs on the Left", "The tabs run down the main window's left side. Audit, the Arsenal and the SpellPad move out of their way." },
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
        for _, chip in ipairs({ both, iconsChip }) do
            chip:SetEnabled(pos ~= "off")
            chip:SetAlpha(pos == "off" and 0.45 or 1)
        end
        showLabel:SetAlpha(pos == "off" and 0.45 or 1)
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
