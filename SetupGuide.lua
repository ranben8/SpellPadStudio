local addonName, SDB = ...

-- -------------------------------------------------------------
-- Setup guide
-- -------------------------------------------------------------
-- A small step-by-step window that takes a new user from "keypad on the desk" to "a key press reaches the game":
--   1. how many buttons the keypad has: page 1 gets that many cards and keys, shown on a demo pad laid out like the keypad;
--   2. how to make each keypad button send the key shown on its spot (the click path of the keypad's app);
--   3. a live test: a spot lights up when its key reaches the game. A button that doesn't can be checked with a short
--      keyboard capture that says exactly what it sends, and a wrong prefix can be fixed with one click;
--   4. a spell on card 1 (or the card the user picks): the main window and the Spell Browser open, and the guide makes
--      the change live by itself as soon as the card holds something;
--   5. pressing that card's button;
--   6. showing and hiding the real SpellPad with the Workshop button (which glows meanwhile);
--   7-9. optional finishing touches: where the main window's tabs go, the window style, what hides in combat. Each
--      choice changes the real setting at once (the windows themselves are the preview); Skip Step puts back what
--      the step changed. Then a finish screen.
-- The finish screen can open one more screen: pick two buttons (by clicking the demo pad or pressing the keypad button)
-- for !PAGE Forward and !PAGE Backward, then add a page with a demo + button. Only blank cards are ever used.
-- Each step is one action, and the tests move on by themselves because the addon sees every key arrive (the secure card
-- buttons call SDB.KeyTest.Flash, even for a card with no macro yet).
-- It opens by itself once, on the first login of a new install (GalleonBridgeDB.setupSeen, set in Init.lua); /sps setup,
-- Options > General, the game's Settings page and the main window's footer (on an empty page) open it any time.
-- Page 1 is only rebuilt while it is blank; otherwise the guide asks first and takes a snapshot.
-- A keyboard numpad (the Numpad tile in step 1) needs no keypad app: step 2 is skipped, the test only lights spots,
-- and the spell goes on the Numpad 1 card. Switching asks the numpad question first unless every page is blank.
-- The demo pad is made of plain buttons of our own, never the SpellPad, whose buttons are protected.
-- Around the steps: a gold progress line, Skip Step, a grey line saying where each choice lives afterwards, and the
-- Your Setup column (each step with its answer; a click goes back to any step reached). The column folds away while
-- a guide docked beside the main window would run off the screen.

local CreateFrame = CreateFrame
local UIParent = UIParent
local InCombatLockdown = InCombatLockdown
local GetTime = GetTime
local ipairs = ipairs
local pcall = pcall
local math = math
local string = string
local table = table
local tostring = tostring
local type = type
local unpack = unpack

local Chat = SDB.Chat

SDB.Setup = SDB.Setup or {}
local G = SDB.Setup
G.FRAME_NAME = "GalleonSetupGuideFrame"
G.STEPS = 9
local PAD_STEP = 6              -- show or hide the SpellPad
local TABS_STEP, STYLE_STEP, COMBAT_STEP = 7, 8, 9 -- the optional finishing touches
local FINISH = G.STEPS + 1
local PG = FINISH + 1           -- the optional page-buttons screen, reached from the finish screen

local W, H = 420, 612
local CW = 380                  -- content width (20 units margin each side)
local COL_W = 180               -- the Your Setup column, right of the content
local FULL_W = W + COL_W + 12   -- the window with that column shown
local PAD_TOP, PAD_H = -228, 186
local S1_TILE_H, S1_TILE_GAP = 56, 5
local S1_DOWN = S1_TILE_H + S1_TILE_GAP -- step 1's second row of size tiles moves its controls and the pad down
local MAX_BTN = 30              -- demo pad button size: about 2/3 of a SpellPad button

local GREY, GOLD, ORANGE, RED = "|cFF888888", "|cFFFFD100", "|cFFFF9900", "|cFFFF4444"
local FIND_TEXT = "Nothing happening? Let's figure it out"

-- the Accessibility setting only exists on a Mac, so the tip about it is only shown there
local function IsMac()
    return IsMacClient and IsMacClient() and true or false
end

local st = {
    step = 1, count = 15, vertical = false, other = false, app = "elgato",
    lit = {}, note = "", fixPrefix = nil, capturing = false,
    pg = 1, pgSlots = {},
    numpad = false, gameKeys = true, mmo = false,
    reached = 1, skipped = {}, skipping = false, -- for the Your Setup column: furthest step so far, steps skipped
}

-- ---------------------------------------------------------------
-- Keys and pages
-- ---------------------------------------------------------------
local MOD_WORD = { ALT = "Alt", CTRL = "Ctrl", SHIFT = "Shift" }
local KEY_WORD = {
    NUMPADDECIMAL = "Numpad .", NUMPADENTER = "Numpad Enter", NUMPADMULTIPLY = "Numpad *",
    NUMPADDIVIDE = "Numpad /", NUMPADMINUS = "Numpad -", NUMPADPLUS = "Numpad +", NUMLOCK = "Num Lock",
}

-- "ALT-SHIFT-" -> { "ALT", "SHIFT" }
local function Mods(prefix)
    local list = {}
    for m in string.gmatch(prefix or "", "([^%-]+)%-") do list[#list + 1] = m end
    return list
end

local function KeyWord(suffix)
    local up = string.upper(suffix or "")
    if KEY_WORD[up] then return KEY_WORD[up] end
    local n = string.match(up, "^NUMPAD(%d)$")
    if n then return "Numpad " .. n end
    return up
end

local function ModsWords(prefix)
    local words = {}
    for _, m in ipairs(Mods(prefix)) do words[#words + 1] = MOD_WORD[m] or m end
    return words
end

-- a key the way a keypad app shows it: "ALT-NUMPAD1" -> "Alt + Numpad 1"
function G.Human(key)
    if not key or key == "" then return "no key" end
    local prefix, suffix = SDB.SplitKey(string.upper(key))
    local words = ModsWords(prefix)
    words[#words + 1] = KeyWord(suffix)
    return table.concat(words, " + ")
end

local function Page1()
    return SDB.db and SDB.db.pages and SDB.db.pages[1]
end

-- blank = nothing on any card that a rebuild could lose (macro, icon, custom name)
local function IsBlank(page)
    for _, d in ipairs(page or {}) do
        if not SDB.IsCardBlank(d.macro, d.icon) then return false end
        if d.matrixText and d.matrixText ~= "" then return false end
    end
    return true
end

-- page 1's cards as they will be once the page is filled up to the full 36 (keys only; nothing is changed)
local function FilledKeys(page)
    local copy = {}
    for i, d in ipairs(page or {}) do copy[i] = { key = d.key } end
    SDB.FillPage(copy, { padSize = SDB.MAX_CARDS, prefixMode = SDB.db.prefixMode, globalPrefix = SDB.db.globalPrefix })
    return copy
end

-- true when each of the first n cards (after filling) has a key
local function AllBound(page, n)
    local filled = FilledKeys(page)
    for i = 1, n do
        local d = filled[i]
        if not d or not d.key or d.key == "" then return false end
    end
    return true
end

-- the prefix page 1's keys are built with: the one it has, or the default when it has none (bare keys would replace
-- the game's own number keys)
local function PrefixFor(page)
    if SDB.PrefixIsGlobal() and SDB.db.globalPrefix and SDB.db.globalPrefix ~= "" then return SDB.db.globalPrefix end
    for _, d in ipairs(page or {}) do
        if d.key and d.key ~= "" then
            local p = SDB.SplitKey(string.upper(d.key))
            if p ~= "" then return p end
            break
        end
    end
    return SDB.DEFAULT_PREFIX
end

local function IsSquare(n)
    local c = SDB.PadColsFor(n, false)
    return c * c == n
end

local function IsPrime(n)
    if n < 2 then return false end
    for d = 2, math.floor(math.sqrt(n)) do
        if n % d == 0 then return false end
    end
    return true
end

-- columns for n buttons: the profile's pad shapes (SDB.PadColsFor: closest to square and at least as wide as tall,
-- turned round for vertical; 36 = 4 x 9)
local function ColsFor(n, vertical)
    return SDB.PadColsFor(n, vertical)
end

-- a blank page 1 whose first n cards would not all have a key gets a fresh set of keys
local function WillRebuild(n)
    local p1 = Page1()
    return p1 and IsBlank(p1) and not AllBound(p1, n) or false
end

-- whether the guide is drawn for the numpad: in step 1 the choice made there, later the profile itself
local function ShowsNumpad()
    if st.step == 1 then return st.numpad and true or false end
    return SDB.IsNumpad()
end

-- the same for the MMO mouse layout (12 cards numbered down each column)
local function ShowsMMO()
    if st.step == 1 then return st.mmo and not st.numpad end
    return SDB.IsMMO()
end

-- the numpad's first card for a spell: the card on Numpad 1 (never Num Lock, which also flips the keyboard's Num Lock)
local function NumpadFirstCard()
    for i, key in ipairs(SDB.NUMPAD_KEYS) do
        if key == "NUMPAD1" then return i end
    end
    return 1
end

-- true when no page of the profile holds anything a key change could matter to
local function AllPagesBlank()
    for _, page in ipairs(SDB.db and SDB.db.pages or {}) do
        if not IsBlank(page) then return false end
    end
    return true
end

-- the number of the page the numpad switch added for the game's own numpad keys, or nil
local function GameKeysPage()
    local names = SDB.db and SDB.db.pageNames or {}
    for i in ipairs(SDB.db and SDB.db.pages or {}) do
        if SDB.Numpad and names[i] == SDB.Numpad.GAME_KEYS_PAGE then return i end
    end
    return nil
end

-- the keys the demo pad shows: in step 1 the first n keys page 1 will have for the chosen size (its own, the ones
-- filling it up adds, or a fresh set; the numpad's keys; or, leaving the numpad, the keys SDB.LeaveNumpadKeys gives),
-- later the keys of the cards the pad shows
local function PreviewKeys()
    local p1 = Page1()
    local keys = {}
    if not p1 then return keys end
    if st.step ~= 1 then
        for i = 1, SDB.PageVisible(p1) do keys[i] = p1[i].key or "" end
        return keys
    end
    if st.numpad then
        for i, key in ipairs(SDB.NUMPAD_KEYS) do keys[i] = key end
        return keys
    end
    local n = st.count
    if SDB.IsNumpad() then
        local prefix, cards = SDB.NumpadReturnPrefix(), {}
        for i = 1, SDB.MAX_CARDS do
            cards[i] = { key = SDB.SUFFIX_MAP[i] and (prefix .. SDB.SUFFIX_MAP[i]) or "" }
        end
        SDB.FixGameKillKeys(cards)
        for i = 1, n do keys[i] = cards[i].key end
        return keys
    end
    local cards = WillRebuild(n) and SDB.CreateBlankDeck(1, PrefixFor(p1), SDB.MAX_CARDS) or FilledKeys(p1)
    for i = 1, n do keys[i] = cards[i] and cards[i].key or "" end
    return keys
end

local function PreviewCols()
    if st.step == 1 then return ShowsMMO() and SDB.MMO_COLS or ColsFor(st.count, st.vertical) end
    local p1 = Page1()
    local n = SDB.PageVisible(p1)
    if n == 0 then return 1 end
    local _, cols = SDB.GetMatrixDimensions(n, p1)
    return math.max(1, math.min(cols, n))
end

-- takes the guide's choices from the profile as it is now: its pad size, or page 1's own size and shape
local function ReadPage1()
    st.numpad = SDB.IsNumpad()
    st.mmo = SDB.IsMMO()
    local p1 = Page1()
    local n = SDB.PageVisible(p1)
    if n == 0 then return end
    local rows, cols = SDB.GetMatrixDimensions(n, p1)
    st.count = n
    st.vertical = SDB.PadSize() and SDB.PadIsVertical() or rows > cols
    st.other = not st.numpad
    for _, t in ipairs(SDB.PAD_PRESETS) do
        if t == n then st.other = false end
    end
end

-- ---------------------------------------------------------------
-- Demo pad
-- ---------------------------------------------------------------
local LOOK = {
    fill = { 0.10, 0.10, 0.12, 1 }, line = { 0.38, 0.38, 0.42, 1 },
    litFill = { 0.24, 0.19, 0.04, 1 }, litLine = { 1, 0.82, 0, 1 },
    noKeyLine = { 0.22, 0.22, 0.25, 1 },
}

local function ShortMods(prefix)
    local list = Mods(prefix)
    if #list == 0 then return "" end
    if #list == 1 then return MOD_WORD[list[1]] or list[1] end
    local out = {}
    for _, m in ipairs(list) do out[#out + 1] = string.sub(m, 1, 1) end
    return table.concat(out, "+")
end

local function SetFontSize(fs, size)
    local face, _, flags = fs:GetFont()
    if face then pcall(fs.SetFont, fs, face, size, flags) end
end

local function NewPadButton(f)
    local b = CreateFrame("Button", nil, f.pad, "BackdropTemplate")
    b.pre = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    b.suf = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local glow = b:CreateTexture(nil, "OVERLAY")
    glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    glow:SetBlendMode("ADD")
    glow:SetVertexColor(1.0, 0.82, 0.0, 0.95)
    glow:Hide()
    if SDB.Motion then SDB.Motion.Pulse(glow, 0.35) end -- the same pulse as a card waiting for Save & Apply
    b.glow = glow
    b.arrow = b:CreateTexture(nil, "OVERLAY")
    b.arrow:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up")
    b.arrow:Hide()
    b:SetScript("OnEnter", function(self)
        SDB.Tip.Begin(self, "ANCHOR_RIGHT", "Card " .. self.index, "data")
        SDB.Tip.Line(self.key ~= "" and ("Key: " .. G.Human(self.key)) or "No key")
        if st.step == 3 and self.key ~= "" then
            SDB.Tip.Hint(st.lit[self.index] and "This button works." or "Not received yet.")
        elseif st.step == PG then
            local role = st.pgSlots[self.index]
            if role then
                SDB.Tip.Hint(role == "forward" and "Forward button." or "Backward button.")
            elseif st.pg <= 2 or st.repick then
                local want = st.repick or (st.pg == 1 and "forward" or "backward")
                SDB.Tip.Hint("Click to use this button for " .. (want == "forward" and "Forward." or "Backward."))
            end
        end
        SDB.Tip.Done()
    end)
    b:SetScript("OnClick", function(self) G.OnPadClick(self.index) end)
    SDB.UI.AddClickSound(b)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

-- focus = the spot to press next (gold line, no glow yet)
local function StylePadButton(b, s, key, lit, focus)
    local px = SDB.UI.OnePixel(b)
    if b.px ~= px then
        b.px = px
        SDB.UI.FlatBackdrop(b, LOOK.fill, LOOK.line, px)
    end
    local prefix, suffix = SDB.SplitKey(string.upper(key or ""))
    b:SetBackdropColor(unpack(lit and LOOK.litFill or LOOK.fill))
    b:SetBackdropBorderColor(unpack((lit or focus) and LOOK.litLine or (key == "" and LOOK.noKeyLine or LOOK.line)))
    b.glow:ClearAllPoints()
    b.glow:SetPoint("TOPLEFT", -math.floor(s * 0.27), math.floor(s * 0.27))
    b.glow:SetPoint("BOTTOMRIGHT", math.floor(s * 0.27), -math.floor(s * 0.27))
    -- page-button feedback: mono = the button about to be replaced (white, grey fill)
    local white = b.mono
    if b.mono then b:SetBackdropColor(0.16, 0.16, 0.17, 1) end
    if white then
        b:SetBackdropBorderColor(0.95, 0.95, 0.95, 1)
        b.glow:SetVertexColor(1, 1, 1, 0.95)
    else
        b.glow:SetVertexColor(1.0, 0.82, 0.0, 0.95)
    end
    b.glow:SetShown((lit or white) and true or false)
    b.arrow:SetDesaturated(b.mono and true or false)
    if b.mono then b.arrow:SetVertexColor(0.65, 0.65, 0.65) else b.arrow:SetVertexColor(1, 1, 1) end

    local pre = ShortMods(prefix)
    local suf = key == "" and "-" or SDB.NumpadShort(suffix)
    b.pre:ClearAllPoints()
    b.suf:ClearAllPoints()
    -- a Forward / Backward button shows the same arrow the card gets, in place of its key
    if b.role and s >= 14 then
        local l, r = 0.08, 0.92
        if b.role == "forward" then l, r = r, l end -- the forward arrow is the backward file mirrored
        b.arrow:SetTexCoord(l, r, 0.08, 0.92)
        b.arrow:ClearAllPoints()
        b.arrow:SetPoint("CENTER", b, "CENTER", 0, 0)
        b.arrow:SetSize(s * 0.85, s * 0.85)
        b.arrow:Show()
        b.pre:Hide()
        b.suf:Hide()
        return
    end
    b.arrow:Hide()
    if s < 14 then
        b.pre:Hide()
        b.suf:Hide()
        return
    end
    SetFontSize(b.suf, math.max(9, math.floor(s * 0.4)))
    b.suf:SetText(suf)
    b.suf:Show()
    if lit or focus then b.suf:SetTextColor(1, 0.82, 0) elseif key == "" then b.suf:SetTextColor(0.5, 0.5, 0.5) else b.suf:SetTextColor(1, 1, 1) end
    if s >= 24 and pre ~= "" then
        SetFontSize(b.pre, math.max(7, math.floor(s * 0.27)))
        b.pre:SetText(pre)
        b.pre:SetPoint("TOP", b, "TOP", 0, -3)
        b.pre:Show()
        b.suf:SetPoint("CENTER", b, "CENTER", 0, -4)
    else
        b.pre:Hide()
        b.suf:SetPoint("CENTER", b, "CENTER", 0, 0)
    end
end

-- draws the keys in a grid with `cols` columns, centred in the pad panel; lit = { [index] = true }, focus = an index.
-- The numpad is drawn in its own shape (SDB.NUMPAD_CELLS): a stretched spot keeps the key text at normal size.
local function DrawPad(f, keys, cols, lit, focus)
    local n = #keys
    f.padBtns = f.padBtns or {}
    for i = n + 1, #f.padBtns do f.padBtns[i]:Hide() end
    if n == 0 then return end
    local numpad = ShowsNumpad() and n == #SDB.NUMPAD_KEYS
    if numpad then cols = SDB.NUMPAD_COLS end
    local mmo = not numpad and ShowsMMO() and n == SDB.MMO_SIZE and cols == SDB.MMO_COLS
    local mmoRows = SDB.MMO_SIZE / SDB.MMO_COLS
    cols = math.max(1, math.min(cols or n, n))
    local rows = math.ceil(n / cols)
    local innerW, innerH = CW - 24, PAD_H - 24
    local gap = 5
    local s = math.min(MAX_BTN, math.floor((innerW - gap * (cols - 1)) / cols), math.floor((innerH - gap * (rows - 1)) / rows))
    if s < 18 then
        gap = 2
        s = math.min(MAX_BTN, math.floor((innerW - gap * (cols - 1)) / cols), math.floor((innerH - gap * (rows - 1)) / rows))
    end
    s = math.max(6, s)
    local gridW, gridH = cols * s + (cols - 1) * gap, rows * s + (rows - 1) * gap
    local x0, y0 = (CW - gridW) / 2, -(PAD_H - gridH) / 2
    for i = 1, n do
        local b = f.padBtns[i]
        if not b then
            b = NewPadButton(f)
            f.padBtns[i] = b
        end
        local r, c, rs, cs = math.floor((i - 1) / cols), (i - 1) % cols, 1, 1
        if numpad then
            r, c, rs, cs = unpack(SDB.NUMPAD_CELLS[i])
        elseif mmo then
            r, c = (i - 1) % mmoRows, math.floor((i - 1) / mmoRows) -- numbered down each column
        end
        b:SetSize(cs * s + (cs - 1) * gap, rs * s + (rs - 1) * gap)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", f.pad, "TOPLEFT", x0 + c * (s + gap), y0 - r * (s + gap))
        b.index, b.key = i, keys[i] or ""
        b.role = st.step == PG and (st.pgSlots[i] or (st.repickSlot == i and st.repick)) or nil
        b.mono = st.step == PG and st.repickSlot == i and st.repick and true or nil
        b.sdbQuiet = st.step ~= PG -- the spots only take clicks on the page-buttons screen
        b:Show()
        StylePadButton(b, s, b.key, lit and lit[i], focus == i)
    end
end

-- ---------------------------------------------------------------
-- Actions
-- ---------------------------------------------------------------
local function InCombat()
    return InCombatLockdown() or (UnitAffectingCombat and UnitAffectingCombat("player")) and true or false
end

local function RefreshMainWindow()
    if SDB.Pending and SDB.Pending.Update then SDB.Pending.Update() end
    local cw = SDB.configWindow
    if cw and cw:IsShown() then
        if cw.SyncToActivePage then
            cw.SyncToActivePage()
        else
            if cw.RefreshPageTabs then cw.RefreshPageTabs() end
            if cw.RefreshRows then cw.RefreshRows() end
        end
    end
    if SDB.RefreshPadIfShown then SDB.RefreshPadIfShown() end
end

-- page 1 must be the active page during the test: the active page's keys win where pages share a key
local function MakePageOneActive()
    if not SDB.db or SDB.db.activePage == 1 or InCombat() then return end
    SDB.ChangePage(1)
end

local function ResetTest()
    st.lit = {}
    st.note = ""
    st.fixPrefix = nil
    st.testStart = GetTime()
    st.lastLight = nil
end

local function BrowserShown()
    local br = _G["GalleonSpellBrowserFrame"]
    return br and br:IsShown() and true or false
end

local function OpenBrowser()
    if SDB.SpellBrowser and SDB.SpellBrowser.Open and not BrowserShown() then SDB.SpellBrowser.Open() end
end

-- Step 4: the main window opens on page 1 with card 1 (or the card picked before) selected, and the Spell
-- Browser opens beside it. Every card's text is remembered, so the step can tell when the selected card got something.
local function EnterCardStep()
    if InCombat() then return end
    if SDB.OpenMainWindow then SDB.OpenMainWindow() end
    if not SDB.configWindow or not SDB.configWindow:IsShown() then return end
    MakePageOneActive()
    local p1 = Page1() or {}
    st.baseline = {}
    for i, d in ipairs(p1) do st.baseline[i] = d.macro or "" end
    st.candidate, st.stable = nil, 0
    local slot = (st.target and p1[st.target]) and st.target or (SDB.IsNumpad() and NumpadFirstCard() or 1)
    if p1[slot] and SDB.MatrixMenu and SDB.MatrixMenu.Select then SDB.MatrixMenu.Select(slot) end
    st.target = SDB.activeSlotIndex
    OpenBrowser()
end

local function PadShown()
    local m = _G["GalleonBridgeMatrixFrame"]
    return m and m:IsShown() and true or false
end

-- The SpellPad opens at the lower left of the main window, where the Arsenal would cover it
local function CloseArsenal()
    if not BrowserShown() then return end
    local br = _G["GalleonSpellBrowserFrame"]
    if SDB.Dock and SDB.Dock.HideAlone then SDB.Dock.HideAlone(br) else br:Hide() end
end

-- Step 6: the main window is open, so its Workshop button can be seen
local function EnterPadStep()
    if InCombat() then return end
    if SDB.OpenMainWindow then SDB.OpenMainWindow() end
    CloseArsenal()
end

-- The guide's own button presses the Workshop's SpellPad button, so both do exactly the same
function G.ClickSpellPad()
    if InCombat() then return end
    CloseArsenal()
    local btn = SDB.configWindow and SDB.configWindow.matrixDropBtn
    if btn then btn:Click() else SDB.ToggleSpellPad() end
    G.Refresh()
end

-- A pulsing gold wash on a button
local function GlowButton(btn, on)
    if not btn then return end
    if on and not btn.guideGlow then
        local t = btn:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(1.0, 0.82, 0.0, 0.35)
        t:SetPoint("TOPLEFT", 4, -4)
        t:SetPoint("BOTTOMRIGHT", -4, 4)
        t:SetBlendMode("ADD")
        if SDB.Motion then SDB.Motion.Pulse(t, 0.2) end
        btn.guideGlow = t
    end
    if btn.guideGlow then btn.guideGlow:SetShown(on) end
end

function G.GlowWorkshop(on)
    GlowButton(SDB.configWindow and SDB.configWindow.matrixDropBtn, on)
end

-- The first time the guide gets past the card test on this account, every page shares the prefix page 1 ended with
-- (Global prefix mode, see SDB.AdoptGlobalPrefix). Later runs, and a profile that is already in Global mode, are left alone.
local function OnFirstCompletion()
    if not GalleonBridgeDB or GalleonBridgeDB.setupDone then return end
    GalleonBridgeDB.setupDone = true
    if SDB.PrefixIsGlobal() then return end
    local prefix = SDB.PagePrefix(1)
    if prefix == "" then return end
    local left = SDB.AdoptGlobalPrefix(prefix)
    if not InCombat() then SDB.ApplyBindings() else SDB.applyQueued = true end -- the keys can't change until the fight ends
    Chat("All pages now share the prefix " .. prefix .. ", and new pages start with it. Change this in Options > General > Key Prefix.")
    if left > 0 then
        Chat(SDB.Plural(left, "page") .. " with keys under another prefix " .. (left == 1 and "was" or "were")
            .. " left as " .. (left == 1 and "it is" or "they are") .. ". They change the next time you set the prefix.", "warn")
    end
end

local function GoTo(step)
    if SDB.listeningCapture and SDB.CancelKeyCapture then SDB.CancelKeyCapture("closed") end
    if G.LeaveStep then G.LeaveStep(st.step, step) end
    st.reached = math.max(st.reached or 1, step)
    if step >= PAD_STEP then OnFirstCompletion() end -- the keypad works by now, even if the guide is closed before its end
    st.capturing = false
    st.step = step
    st.note = ""
    if step == 3 then
        ResetTest()
        MakePageOneActive()
    elseif step == 4 then
        EnterCardStep()
    elseif step == 5 then
        st.lit = {}
        st.fired = false
    elseif step == PAD_STEP then
        EnterPadStep()
    elseif step >= TABS_STEP and step <= COMBAT_STEP then
        G.EnterTouch(step)
    elseif step == PG then
        st.pg, st.pgSlots, st.repick, st.repickSlot = 1, {}, nil, nil
        MakePageOneActive()
    end
    G.Refresh()
end

-- ---------------------------------------------------------------
-- Page buttons: two cards that move to the next and the previous page
-- ---------------------------------------------------------------
local NAV_WORD = { forward = "!PAGE Forward", backward = "!PAGE Backward" }

-- Puts !PAGE Forward / Backward on card `slot` of page 1. Only a blank card is used (or one that already holds
-- exactly that command): a card with anything else on it is never overwritten.
function G.PickNav(slot)
    if st.step ~= PG or (st.pg > 2 and not st.repick) then return end
    local role = st.repick or (st.pg == 1 and "forward" or "backward")
    if InCombat() then
        st.note = RED .. "Can't change cards in combat.|r"
        return G.Refresh()
    end
    local p1 = Page1()
    local data = p1 and slot and slot <= SDB.PageVisible(p1) and p1[slot]
    if not data then return end
    if st.pgSlots[slot] then
        st.note = ORANGE .. "Card " .. slot .. " is already your " .. st.pgSlots[slot] .. " button. Pick another one.|r"
        return G.Refresh()
    end
    if (data.key or "") == "" then
        st.note = ORANGE .. "Card " .. slot .. " has no key, so nothing could press it. Pick a spot with a key.|r"
        return G.Refresh()
    end
    local same = SDB.PageCommand and SDB.PageCommand(data.macro or "") == role
    if not same and not SDB.IsCardBlank(data.macro, data.icon) then
        st.note = ORANGE .. "Card " .. slot .. " already holds something. Pick an empty spot, so nothing gets replaced.|r"
        return G.Refresh()
    end
    if not same then
        if SDB.Snapshots then SDB.Snapshots.Take("Before Page Buttons", "page", { page = 1, slot = slot }) end
        if SDB.Undo then SDB.Undo.ClearAll() end
        data.macro = NAV_WORD[role]
        SDB.ApplyBindings()
        RefreshMainWindow()
    end
    st.pgSlots[slot] = role
    if st.repick then
        st.repick, st.repickSlot = nil, nil
        st.note = #SDB.db.pages > 1 and "Pages you already added keep the old position of this button." or ""
    else
        st.pg = st.pg + 1
        st.note = ""
    end
    G.Refresh()
end

-- "Change": frees the card that holds this button's command (only if it still holds exactly that command) and
-- lets the user pick another one
function G.MoveNav(role)
    if st.step ~= PG or st.repick or InCombat() then return end
    for slot, r in pairs(st.pgSlots) do
        local p1 = Page1()
        local data = p1 and p1[slot]
        if r == role and data then
            if SDB.PageCommand and SDB.PageCommand(data.macro or "") == role then
                if SDB.Snapshots then SDB.Snapshots.Take("Before Page Buttons", "page", { page = 1, slot = slot }) end
                if SDB.Undo then SDB.Undo.ClearAll() end
                data.macro = ""
                SDB.ApplyBindings()
                RefreshMainWindow()
            end
            st.pgSlots[slot] = nil
            st.repickSlot = slot
        end
    end
    st.repick = role
    st.note = ""
    G.Refresh()
end

-- While the page-buttons screen is open a Forward / Backward key or SpellPad button only reports to the guide:
-- pressing one to pick it must not also change the page behind the guide
function G.HoldsPageKeys()
    return st.step == PG and G.frame and G.frame:IsShown() and true or false
end

function G.OnPadClick(slot)
    if st.step == PG and G.frame and G.frame:IsShown() then G.PickNav(slot) end
end

-- the + on the page-buttons screen runs the same code as the + in the main window, which also copies the
-- Forward and Backward cards onto the new page
function G.AddPageNow()
    if st.step ~= PG then return end
    if InCombat() then
        st.note = RED .. "Can't add a page in combat.|r"
        return G.Refresh()
    end
    if SDB.OpenMainWindow then SDB.OpenMainWindow() end
    local cw = SDB.configWindow
    if not cw or not cw.AddPage then return end
    MakePageOneActive()
    cw.AddPage()
    st.note = "You now have " .. SDB.Plural(#SDB.db.pages, "page") .. ". Look at the Pages list in SpellPad Studio."
    if next(st.pgSlots) then
        st.note = st.note .. " The new page got your Forward and Backward buttons too."
    end
    G.Refresh()
end

-- the card step's card: the selected card while page 1 is shown, else nil
local function CardTarget()
    if not SDB.db or (SDB.db.activePage or 1) ~= 1 then return nil end
    local p1 = Page1()
    local s = SDB.activeSlotIndex
    return (p1 and s and p1[s]) and s or nil
end

-- true when a /cast, /use or #showtooltip line names a spell or item the game knows (a half-typed name doesn't)
local function NamesAction(macro)
    if not SDB.ResolveMacroAction then return false end
    local ok, action, name = pcall(SDB.ResolveMacroAction, macro)
    if not ok or not action or type(name) ~= "string" or action == "page" then return false end
    if C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name) then return true end
    if GetSpellInfo and GetSpellInfo(name) then return true end
    if C_Item and C_Item.GetItemInfoInstant and C_Item.GetItemInfoInstant(name) then return true end
    if GetItemInfoInstant and GetItemInfoInstant(name) then return true end
    return false
end

-- Step 4's Next (and the watcher, once the card holds something): make it live and move on to the key press
function G.FinishCardStep()
    if InCombat() then return end
    local slot = CardTarget()
    if not slot then return end
    st.target = slot
    if SDB.Pending and (SDB.Pending.count or 0) > 0 then
        if SDB.SaveAndApply then SDB.SaveAndApply() else SDB.ApplyBindings() end
    end
    GoTo(5)
end

-- Polled by the window's watcher while step 4 is shown. A change counts once it has stayed the same for half a
-- second; while the user is still typing in the card it waits until the text names a real spell or item and has
-- stayed put a little longer, so a half-typed macro is not taken.
function G.WatchCard()
    local slot = CardTarget()
    if slot ~= st.target then
        st.target = slot
        st.candidate, st.stable = nil, 0
        G.Refresh()
    end
    local browser = BrowserShown()
    if browser ~= st.browserShown then
        st.browserShown = browser
        G.Refresh()
    end
    if not slot then return end
    local macro = Page1()[slot].macro or ""
    if SDB.IsCardBlank(macro, nil) or macro == (st.baseline and st.baseline[slot] or "") then
        if st.candidate then
            st.candidate, st.stable = nil, 0
            G.Refresh()
        end
        return
    end
    if macro ~= st.candidate then
        st.candidate, st.stable = macro, 0
        G.Refresh()
        return
    end
    st.stable = st.stable + 1
    local row = SDB.rows and SDB.rows[slot]
    local typing = row and row.macroBox and row.macroBox.HasFocus and row.macroBox:HasFocus()
    if not typing then
        if st.stable >= 2 then G.FinishCardStep() end
    elseif st.stable >= 6 and NamesAction(macro) then
        G.FinishCardStep()
    end
end

-- Step 1's Next: every page of the profile shows the chosen number of cards in the chosen shape (SDB.SetPadSize; a
-- profile that had no pad size asks first if cards that hold something would be hidden). A blank page 1 whose cards
-- would not all have a key gets a fresh set. Returns false when it is waiting for an answer or couldn't.
function G.ApplyShape()
    if InCombat() then
        Chat("Can't change your pages in combat.", "bad")
        return false
    end
    if st.numpad then return G.ApplyNumpad() end
    local p1 = Page1()
    if not p1 then return false end
    local mmo = st.mmo and true or false
    local n, cols = st.count, ColsFor(st.count, st.vertical)
    if mmo then n, cols = SDB.MMO_SIZE, SDB.MMO_COLS end
    local oldN, oldCols, oldMMO = SDB.PadSize(), SDB.PadCols(), SDB.IsMMO()
    SDB.padVerticalPref = st.vertical -- a square pad has no direction of its own: Options > SpellPad follows this choice

    local function Done()
        p1 = Page1()
        if not p1 then return end
        local rebuild = WillRebuild(n)
        if rebuild then
            if SDB.Snapshots then SDB.Snapshots.Take("Before Setup Guide", "page", { page = 1 }) end
            local deck = SDB.CreateBlankDeck(1, PrefixFor(p1), SDB.MAX_CARDS)
            deck.main = p1.main -- the rebuilt page keeps its main page status
            deck.cycle, deck.noCycle = p1.cycle, p1.noCycle -- and its page cycle
            SDB.db.pages[1] = deck
            if SDB.Undo and SDB.Undo.ClearAll then SDB.Undo.ClearAll() end
        end
        local pageChanged = SDB.db.activePage ~= 1
        if pageChanged then
            SDB.manualPage = 1
            SDB.db.activePage = 1
            SDB.activeSlotIndex = nil
        end
        local dirty = SDB.Pending and SDB.Pending.pageDirty and SDB.Pending.pageDirty[1]
        if rebuild or dirty then
            SDB.ApplyBindings() -- page 1's keys must be live for the test
        elseif pageChanged then
            SDB.ApplyBindings({ keepPending = true })
        end
        RefreshMainWindow()

        local page = SDB.db.pages[1]
        local rows = n / cols
        local shape = rows .. (rows == 1 and " row by " or " rows by ") .. cols .. (cols == 1 and " column" or " columns")
        if mmo and not oldMMO then
            Chat("Every page now shows 12 cards laid out like an MMO mouse: " .. shape .. ", numbered down each column.")
        elseif oldN ~= n or oldCols ~= cols or oldMMO ~= mmo then
            Chat("Every page now shows " .. n .. " cards, " .. shape .. ".")
        end
        if rebuild then
            Chat("Page 1 got the keys " .. (page[1].key or "") .. " to " .. (page[n] and page[n].key or "") .. ".")
        end
        GoTo(2)
    end

    local res = SDB.SetPadSize(n, cols, { quiet = true, done = Done, cancel = G.KeepPage, layout = mmo and "mmo" or nil })
    return res == true
end

-- Step 1's Next with the Numpad tile: a profile with nothing on its pages switches at once (Numpad.Enter takes a
-- snapshot); otherwise the numpad question asks first, with the guide's checkbox choice already set.
function G.ApplyNumpad()
    if not SDB.Numpad or not Page1() then return false end
    if not SDB.IsNumpad() then
        local _, bound = SDB.Numpad.GameKeyNames()
        local addGameKeys = st.gameKeys and bound > 0
        if not AllPagesBlank() then
            SDB.Numpad.Ask({ addGameKeys = addGameKeys, done = G.NumpadDone, cancel = G.KeepPage })
            return false
        end
        if not SDB.Numpad.Enter(addGameKeys) then return false end
    end
    G.NumpadDone()
    return true
end

-- the profile is on the numpad: page 1 is shown (its keys win while the test runs), then the key test
function G.NumpadDone()
    if not SDB.IsNumpad() or not Page1() then return end
    st.target = nil -- the card step starts on Numpad 1
    if SDB.db.activePage ~= 1 then
        SDB.manualPage = 1
        SDB.db.activePage = 1
        SDB.activeSlotIndex = nil
        SDB.ApplyBindings({ keepPending = true })
    end
    RefreshMainWindow()
    GoTo(3)
end

-- the pad size question was canceled: nothing changed, and the guide's choices follow the profile again
function G.KeepPage()
    ReadPage1()
    st.note = "Nothing was changed. Pick a size, or click Next to go on with this one."
    G.Refresh()
end

-- the one-click fix: page 1 takes the prefix the keypad really sends
function G.UsePrefix(prefix)
    if InCombat() then
        Chat("Can't change keys in combat.", "bad")
        return
    end
    if not prefix or prefix == "" or not Page1() then return end
    local applied = SDB.SetPagePrefix(1, prefix) -- takes its own snapshot; every page in Global mode
    SDB.ApplyBindings()
    RefreshMainWindow()
    local who = SDB.PrefixIsGlobal() and "Every page" or "Page 1"
    Chat(who .. " now uses " .. (applied or prefix) .. " keys.")
    ResetTest()
    st.note = who .. " now uses " .. table.concat(ModsWords(applied or prefix), " + ")
        .. ". Press every button again: the ones that lit before sent the old keys."
    G.Refresh()
end

-- a key arrived (SDB.KeyTest.Flash, from the card buttons' PostClick)
function G.OnKey(page, slot)
    if (st.step ~= 3 and st.step ~= 5 and st.step ~= PG) or not G.frame or not G.frame:IsShown() then return end
    local data = SDB.db and SDB.db.pages and SDB.db.pages[page] and SDB.db.pages[page][slot]
    local key = data and data.key or ""
    if st.step == PG then
        if st.pg > 2 and not st.repick then return end
        if page ~= 1 then
            st.note = ORANGE .. "That key belongs to page " .. page .. ". Press a button of page 1.|r"
            return G.Refresh()
        end
        return G.PickNav(slot)
    end
    if st.step == 5 then
        if st.fired then return end
        if page == 1 and slot == st.target then
            st.fired = true
            st.lit = { [slot] = true }
            st.note = ""
            G.Refresh()
            -- a moment to see the spot light up, then the next step
            C_Timer.After(1.2, function()
                if st.step == 5 and st.fired and G.frame and G.frame:IsShown() then GoTo(PAD_STEP) end
            end)
        else
            st.note = "That was card " .. slot .. (page ~= 1 and (" on page " .. page) or "") .. " (" .. G.Human(key)
                .. "). Press the button on the gold spot."
            G.Refresh()
        end
        return
    end
    if page ~= 1 then
        st.note = "That key (" .. G.Human(key) .. ") belongs to card " .. slot .. " on page " .. page .. ", not page 1."
        G.Refresh()
        return
    end
    local first = next(st.lit) == nil
    st.lit[slot] = true
    st.lastLight = GetTime()
    st.fixPrefix = nil
    local p1 = Page1()
    if first and slot ~= 1 and not SDB.IsNumpad() then
        local want = p1 and p1[1] and p1[1].key or ""
        st.note = "Card " .. slot .. " lit up (" .. G.Human(key) .. "). If you pressed the top-left button, your app sends card "
            .. slot .. "'s key. Change it to " .. G.Human(want) .. " in the app."
    else
        st.note = ""
    end
    G.Refresh()
end

-- what the keyboard capture heard: chord = "ALT-5" or nil with the reason it ended
function G.OnCapture(chord, reason)
    st.capturing = false
    st.fixPrefix = nil
    local p1 = Page1() or {}
    local first = p1[1] and p1[1].key or ""
    if not chord then
        if reason == "idle" then
            st.note = "Nothing arrived. Check these:\n- The game window is in front. Click it once and try again.\n- Press "
                .. G.Human(first) .. " on your keyboard. If card 1 lights up, the game is fine and the keypad app isn't sending the key.\n"
                .. "- No other app uses the same shortcut."
            if IsMac() then
                st.note = st.note .. "\n- Allow the keypad app under System Settings > Privacy & Security > Accessibility."
            end
        elseif reason == "combat" then
            st.note = "Stopped listening because combat started."
        elseif reason == "page" then
            st.note = "Stopped listening because the page changed."
        elseif reason == "closed" then
            st.note = ""
        else
            st.note = "Stopped listening."
        end
        if G.frame and G.frame:IsShown() then G.Refresh() end
        return
    end

    chord = string.upper(chord)
    local cPrefix, cSuffix = SDB.SplitKey(chord)
    local cols = PreviewCols()
    local match, suffixMatch
    for i, d in ipairs(p1) do
        if i > SDB.PageVisible(p1) then break end -- cards past the pad size are not bound
        local k = d.key and string.upper(d.key) or ""
        if k == chord then match = i end
        local _, s = SDB.SplitKey(k)
        if k ~= "" and s == cSuffix and not suffixMatch then suffixMatch = i end
    end
    if match then
        st.note = "This button sends " .. G.Human(chord) .. ", the key of card " .. match .. " (row "
            .. (math.floor((match - 1) / cols) + 1) .. ", column " .. ((match - 1) % cols + 1)
            .. "). Press it again to light it. If it sits in another spot on your keypad, give it the key shown on that spot."
    elseif suffixMatch then
        local expected = p1[suffixMatch].key
        if cPrefix == "" then
            st.note = "This button sends " .. G.Human(chord) .. " with no Alt, Ctrl or Shift. That would replace the game's own "
                .. KeyWord(cSuffix) .. " key, so give it " .. G.Human(expected) .. " in your keypad app."
        else
            st.note = "This button sends " .. G.Human(chord) .. ", but page 1 expects " .. G.Human(expected)
                .. ". Change it in your keypad app, or let page 1 use " .. table.concat(ModsWords(cPrefix), " + ") .. " for every button."
            st.fixPrefix = cPrefix
        end
    elseif cPrefix == "" then
        -- a plain key no card uses is most likely the keyboard (moving with W, say), not the keypad
        st.note = "That was " .. G.Human(chord) .. " with no modifier (Ctrl, Alt, Shift). Double check that your software has a"
            .. " modifier bound alongside the key, and try again."
    else
        st.note = "This button sends " .. G.Human(chord) .. ", which no card on page 1 uses. In your keypad app, give it the key"
            .. " shown on its spot."
    end
    if G.frame and G.frame:IsShown() then G.Refresh() end
end

function G.StartCapture()
    if st.capturing then return end
    local ok, why = SDB.StartKeyCapture(G.OnCapture)
    if not ok then
        if why == "combat" then Chat("Can't check a button in combat.", "bad") end
        return
    end
    st.capturing = true
    st.fixPrefix = nil
    st.note = "Press the keypad button now. While the guide listens your keyboard is paused, so W, A, S, D won't move you."
        .. " Esc or a click stops it."
    G.Refresh()
end

-- Step 2: show the real SpellPad with the keys in the corner of each button
local function ShowSpellPad()
    local m = _G["GalleonBridgeMatrixFrame"]
    if not m or not SDB.db or SDB.MatrixBlocked() then return end
    SDB.db.matrixShowKeys = true
    local box = _G["GalleonMopShowKeys"]
    if box then box:SetChecked(true) end
    m:Show()
    if SDB.configWindow and SDB.configWindow:IsShown() and SDB.DockMatrix then SDB.DockMatrix() end
    if SDB.RefreshMatrixGrid then SDB.RefreshMatrixGrid() end
    G.Refresh()
end

-- ---------------------------------------------------------------
-- Texts per app (Elgato's and Corsair's own help pages, checked 2026-10-20)
-- ---------------------------------------------------------------
-- Elgato asks for the modifier to be pressed and let go before the key ("press Alt, let go, then press 1")
local function ElgatoSequence(key)
    local prefix, suffix = SDB.SplitKey(string.upper(key or ""))
    local parts = {}
    for _, w in ipairs(ModsWords(prefix)) do parts[#parts + 1] = "press " .. w .. ", let go" end
    parts[#parts + 1] = (#parts > 0 and "then press " or "press ") .. KeyWord(suffix)
    return table.concat(parts, ", ")
end

local function AppSteps(app, key)
    local human = G.Human(key)
    if app == "elgato" then
        return "1. Open the Stream Deck app.\n"
            .. "2. In the action list, open System and drag Hotkey onto your top-left key.\n"
            .. "3. Click the Hotkey field, " .. ElgatoSequence(key) .. ". It should read " .. human .. ".\n"
            .. "4. Do the same for every button, each with the key shown on its spot above."
            .. (IsMac() and (GREY .. "\nAllow Stream Deck under System Settings > Privacy & Security > Accessibility.|r") or "")
    elseif app == "icue" then
        return "1. Open iCUE, point at your device on the home screen and click Key Assignments.\n"
            .. "2. Under Assignments, click + and choose Keystroke as the Assignment Type.\n"
            .. "3. Under Key, pick your top-left button. In Remap: Keystroke, type " .. human .. ".\n"
            .. "4. Do the same for every button, each with the key shown on its spot above."
    end
    return "1. Open the app that came with your keypad.\n"
        .. "2. Find the option that makes a button press a keyboard shortcut. It is often called Hotkey, Keystroke or Key assignment.\n"
        .. "3. Pick your top-left button and record " .. human .. ".\n"
        .. "4. Do the same for every button, each with the key shown on its spot above."
end

-- ---------------------------------------------------------------
-- Window
-- ---------------------------------------------------------------
local function Text(parent, font, y, width)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, y)
    fs:SetWidth(width or CW)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(true)
    return fs
end

-- a step's frame keeps the content width when the window widens for the Your Setup column
local function StepFrame(f)
    local s = CreateFrame("Frame", nil, f)
    s:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    s:SetSize(W, H)
    s:Hide()
    return s
end

-- The Your Setup column: a header and a separator; its rows are made by G.RefreshColumn from G.SETUP_ROWS
local function BuildColumn(f)
    local col = CreateFrame("Frame", nil, f)
    col:SetPoint("TOPLEFT", f, "TOPLEFT", W, -52)
    col:SetSize(COL_W, H - 52 - 50)
    local sep = col:CreateTexture(nil, "ARTWORK")
    sep:SetColorTexture(0.55, 0.55, 0.58, 0.25)
    sep:SetWidth(2) -- 2 units, so it never drops out at a fractional position
    sep:SetPoint("TOPLEFT", col, "TOPLEFT", -10, 0)
    sep:SetPoint("BOTTOMLEFT", col, "BOTTOMLEFT", -10, 0)
    local head = col:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    head:SetPoint("TOPLEFT", col, "TOPLEFT", 8, 0)
    head:SetText("Your Setup")
    col.rows = {}
    f.col = col
end

-- ---------------------------------------------------------------
-- Finishing touches (steps 7 to 9): tabs, window style, combat
-- ---------------------------------------------------------------
-- Every click changes the real, account-wide setting through the same calls Options uses, and ticks the Options
-- control that shows it (Options only reads its controls when it is built or opened).
local TOUCH_TOP = -122

-- the combat step's checkboxes: the setting, the Options checkbox that shows it, the label and the tooltip line
local COMBAT_OPTS = {
    { key = "autoHideCombat", box = "GalleonAutoHideToggle", label = "Close main window in combat",
      tip = "Closes SpellPad Studio when a fight starts." },
    { key = "matrixHideCombat", box = "GalleonMopCombatHide", label = "Hide SpellPad in combat",
      tip = "Hides the SpellPad during a fight. With Always show SpellPad on, it comes back when the fight ends." },
    { key = "matrixAlwaysShow", box = "GalleonMopAlways", label = "Always show SpellPad",
      tip = "Keeps the SpellPad on the screen, also after a loading screen." },
}

local function Flag(v) return v and true or false end

local function SetCombatOption(o, on)
    on = Flag(on)
    SDB.db[o.key] = on
    local box = _G[o.box]
    if box then box:SetChecked(on) end
    if o.key == "matrixAlwaysShow" and on and not PadShown() then SDB.ToggleSpellPad(true) end
end

local function SetThick(on)
    if not SDB.Skin then return end
    SDB.Skin.SetThick(on)
    local box = _G["GalleonThickFrameToggle"]
    if box then box:SetChecked(SDB.Skin.ThickOn()) end
end

-- the settings a finishing touch can change, as they are now
local function TouchState(step)
    local db = SDB.db
    if step == TABS_STEP then
        return { pos = SDB.Tabs and SDB.Tabs.Position(), icons = SDB.Tabs and SDB.Tabs.IconsOnly() }
    elseif step == STYLE_STEP then
        return { style = SDB.Skin and SDB.Skin.GetStyle(), thick = SDB.Skin and SDB.Skin.ThickOn() }
    end
    local s = {}
    for _, o in ipairs(COMBAT_OPTS) do s[o.key] = Flag(db[o.key]) end
    return s
end

-- remembered on opening the step, so Skip Step can put it back; the tab step opens the main window to show its tabs
function G.EnterTouch(step)
    st.touchStart = st.touchStart or {}
    st.touchStart[step] = TouchState(step)
    if step == TABS_STEP and not InCombat() and SDB.OpenMainWindow then SDB.OpenMainWindow() end
end

function G.RestoreTouch(step)
    local was = st.touchStart and st.touchStart[step]
    if not was then return end
    local now = TouchState(step)
    if step == TABS_STEP and SDB.Tabs then
        if now.pos ~= was.pos then SDB.Tabs.SetPosition(was.pos) end
        if now.icons ~= was.icons then SDB.Tabs.SetIconsOnly(was.icons) end
    elseif step == STYLE_STEP and SDB.Skin then
        if now.style ~= was.style then SDB.Skin.SetStyle(was.style) end
        if now.thick ~= was.thick then SetThick(was.thick) end
    elseif step == COMBAT_STEP then
        for _, o in ipairs(COMBAT_OPTS) do
            if now[o.key] ~= was[o.key] then SetCombatOption(o, was[o.key]) end
        end
    end
end

-- one string for all the settings above: the guide redraws when Options changes one of them meanwhile
function G.TouchSignature()
    local t, s, c = TouchState(TABS_STEP), TouchState(STYLE_STEP), TouchState(COMBAT_STEP)
    local sig = tostring(t.pos) .. tostring(t.icons) .. tostring(s.style) .. tostring(s.thick)
    for _, o in ipairs(COMBAT_OPTS) do sig = sig .. tostring(c[o.key]) end
    return sig
end

local function HookTip(frame, title, line)
    frame:HookScript("OnEnter", function(self)
        SDB.Tip.Begin(self, "ANCHOR_RIGHT", title, "control")
        SDB.Tip.Line(line)
        SDB.Tip.Done()
    end)
    frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function AccountNote(s)
    local note = Text(s, "GameFontDisableSmall", -500)
    note:ClearAllPoints()
    note:SetPoint("BOTTOMLEFT", s, "BOTTOMLEFT", 20, 62)
    note:SetText("These settings are for every character on this account.")
end

-- a small picture of a window for the combat step: a solid outline while it stays, dashed while a fight hides it
local function MiniWindow(parent, w, h, label)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(w, h)
    b.solid = CreateFrame("Frame", nil, b, "BackdropTemplate")
    b.solid:SetAllPoints(b)
    SDB.UI.FlatBackdrop(b.solid, { 0.17, 0.17, 0.19, 1 }, { 0.58, 0.58, 0.62, 1 }, SDB.UI.OnePixel(b.solid))
    b.solid.sdbKeepLight = true
    local on = b.solid:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    on:SetPoint("CENTER", 0, 0)
    on:SetText(label)
    b.dashed = CreateFrame("Frame", nil, b)
    b.dashed:SetAllPoints(b)
    SDB.UI.Dashed(b.dashed, w, h, 0.5, 0.5, 0.52, 0.7)
    local off = b.dashed:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    off:SetPoint("CENTER", 0, 0)
    off:SetText(label)
    function b:SetGone(gone)
        self.solid:SetShown(not gone)
        self.dashed:SetShown(gone and true or false)
    end
    return b
end

local function BuildTouches(f)
    -- step 7: where the tabs go (pictures of the main window) and how they look
    local s7 = StepFrame(f)
    f["s" .. TABS_STEP] = s7
    local TILE_GAP = 10
    local TILE_W = math.floor((CW - 2 * TILE_GAP) / 3)
    local TILES = {
        { "below", "Below", "Tabs Below the Window", "Every window one click away, on tabs under the main window." },
        { "left", "Left", "Tabs on the Left", "Icon tabs down the main window's left side; hover over one to see its name. Audit, the Arsenal and the SpellPad move out of their way." },
        { "off", "Off", "No Tabs", "The windows open from the Workshop buttons, the Options gear and the Tools menu." },
    }
    s7.tiles = {}
    for i, t in ipairs(TILES) do
        local b = SDB.UI.TabsTile(s7, t[2], TILE_W, 76, t[1])
        b:SetPoint("TOPLEFT", s7, "TOPLEFT", 20 + (i - 1) * (TILE_W + TILE_GAP), TOUCH_TOP)
        b:SetScript("OnClick", function()
            if SDB.Tabs and not InCombat() then SDB.Tabs.SetPosition(t[1]) end
            G.Refresh()
        end)
        HookTip(b, t[3], t[4])
        s7.tiles[i] = b
    end
    local lookY = TOUCH_TOP - 76 - 18
    s7.lookLabel = Text(s7, "GameFontHighlight", lookY - 4, 120)
    s7.lookLabel:SetText("Tab look")
    s7.icons = SDB.UI.ChoiceChip(s7, "Icons", 56, 22)
    s7.icons:SetPoint("TOPRIGHT", s7, "TOPLEFT", 20 + CW, lookY)
    s7.both = SDB.UI.ChoiceChip(s7, "Icons and Names", 112, 22)
    s7.both:SetPoint("RIGHT", s7.icons, "LEFT", -6, 0)
    s7.icons:SetScript("OnClick", function()
        if SDB.Tabs then SDB.Tabs.SetIconsOnly(true) end
        G.Refresh()
    end)
    s7.both:SetScript("OnClick", function()
        if SDB.Tabs then SDB.Tabs.SetIconsOnly(false) end
        G.Refresh()
    end)
    HookTip(s7.both, "Icons and Names", "Each tab shows its icon and its name.")
    HookTip(s7.icons, "Icons Only", "Smaller tabs. Hover over one to see its name.")
    AccountNote(s7)

    -- step 8: the window style tiles (Skin.lua builds them, like the row in Options) and the thick border (Retail)
    local s8 = StepFrame(f)
    f["s" .. STYLE_STEP] = s8
    local grid = SDB.Skin and SDB.Skin.BuildSwatches(s8, { w = 86, h = 44, gap = 12, perRow = 4 })
    local below = TOUCH_TOP
    if grid then
        grid:SetPoint("TOPLEFT", s8, "TOPLEFT", 20, TOUCH_TOP)
        below = TOUCH_TOP - (grid:GetHeight() or 132) - 14
    end
    if SDB.Skin and SDB.Skin.ThickAvailable() then
        s8.thick = SDB.UI.CheckButton(s8, nil, "Thick window border")
        s8.thick:SetPoint("TOPLEFT", s8, "TOPLEFT", 20, below)
        s8.thick:SetScript("OnClick", function(self)
            SetThick(self:GetChecked() and true or false)
            G.Refresh()
        end)
        HookTip(s8.thick, "Thick Window Border", "Draws the window styles inside the thick metal frame of the game's own dialog windows.")
    end
    AccountNote(s8)

    -- step 9: what a fight hides, with a picture of what goes away at the pull
    local s9 = StepFrame(f)
    f["s" .. COMBAT_STEP] = s9
    s9.checks = {}
    for i, o in ipairs(COMBAT_OPTS) do
        local cb = SDB.UI.CheckButton(s9, nil, o.label)
        cb:SetPoint("TOPLEFT", s9, "TOPLEFT", 20, TOUCH_TOP - (i - 1) * 30)
        cb:SetScript("OnClick", function(self)
            SetCombatOption(o, self:GetChecked())
            G.Refresh()
        end)
        HookTip(cb, o.label, o.tip)
        cb.opt = o
        s9.checks[i] = cb
    end
    local pic = SDB.UI.Panel(s9, "inset")
    pic:SetSize(150, 92)
    pic:SetPoint("TOPRIGHT", s9, "TOPLEFT", 20 + CW, TOUCH_TOP)
    local picHead = pic:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    picHead:SetPoint("TOP", pic, "TOP", 0, -7)
    picHead:SetText("At the pull")
    s9.mainBox = MiniWindow(pic, 70, 38, "Main window")
    s9.mainBox:SetPoint("TOPLEFT", pic, "TOPLEFT", 10, -24)
    s9.padBox = MiniWindow(pic, 52, 38, "SpellPad")
    s9.padBox:SetPoint("LEFT", s9.mainBox, "RIGHT", 8, 0)
    local picFoot = pic:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    picFoot:SetPoint("BOTTOM", pic, "BOTTOM", 0, 8)
    picFoot:SetText("Dashed: hidden in a fight")
    AccountNote(s9)
end

-- the finishing touches' heads, texts and controls, as the settings are now
function G.RefreshTouch(f, step)
    local s = f["s" .. step]
    if step == TABS_STEP then
        f.head:SetText("Where do your tabs go?")
        f.body:SetText("Tabs open each window with one click. Your main window changes as you pick.")
        local pos = SDB.Tabs and SDB.Tabs.Position() or "below"
        local icons = SDB.Tabs and SDB.Tabs.IconsOnly() or false
        for _, b in ipairs(s.tiles) do b:SetChosen(b.where == pos) end
        s.both:SetSelected(not icons)
        s.icons:SetSelected(icons)
        local on = SDB.Tabs and SDB.Tabs.NamesOffered() or false
        for _, chip in ipairs({ s.both, s.icons }) do
            chip:SetEnabled(on)
            chip:SetAlpha(on and 1 or 0.45)
        end
        s.lookLabel:SetAlpha(on and 1 or 0.45)
    elseif step == STYLE_STEP then
        f.head:SetText("Pick a window style")
        f.body:SetText("Every SpellPad Studio window changes as you click, this one too. The SpellPad keeps its own look.")
        if SDB.Skin then SDB.Skin.SyncSwatches() end
        if s.thick then s.thick:SetChecked(SDB.Skin.ThickOn()) end
    else
        f.head:SetText("What happens in combat?")
        f.body:SetText("Your keys always work in a fight. These only choose what stays on the screen.")
        for _, cb in ipairs(s.checks) do cb:SetChecked(Flag(SDB.db[cb.opt.key])) end
        s.mainBox:SetGone(SDB.db.autoHideCombat)
        s.padBox:SetGone(SDB.db.matrixHideCombat)
    end
end

-- the Your Setup column's answers for the finishing touches
local function TabsAnswer()
    if not SDB.Tabs then return "" end
    local pos = SDB.Tabs.Position()
    if pos == "off" then return "Off" end
    return (pos == "left" and "Left" or "Below") .. (SDB.Tabs.ShowsNames() and ", names" or ", icons")
end

local function StyleAnswer()
    return SDB.Skin and SDB.Skin.Label(SDB.Skin.GetStyle()) or ""
end

local function CombatAnswer()
    local w, p = SDB.db.autoHideCombat, SDB.db.matrixHideCombat
    if w and p then return "Both hide" end
    if w then return "Window closes" end
    if p then return "SpellPad hides" end
    return "Both stay"
end

local function Build()
    if G.frame then return G.frame end
    local f = CreateFrame("Frame", G.FRAME_NAME, UIParent, "BackdropTemplate")
    f:SetSize(W, H)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) if self:IsMovable() then self:StartMoving() end end)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    title:SetPoint("TOP", 0, -14)
    title:SetText("Setup Guide")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() f:Hide() end)
    if SDB.Skin then SDB.Skin.Apply(f, { title = title, close = close }) end

    f.stepText = Text(f, "GameFontDisableSmall", -36)
    f.head = Text(f, "GameFontNormalLarge", -52)
    f.body = Text(f, "GameFontHighlight", -78)

    -- progress: a thin gold line under the title that fills up step by step
    f.progress = f:CreateTexture(nil, "ARTWORK")
    f.progress:SetColorTexture(0.55, 0.55, 0.58, 0.3)
    f.progress:SetHeight(2)
    f.progress:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -32)
    f.progress:SetPoint("TOPRIGHT", f, "TOPRIGHT", -20, -32)
    f.progressFill = f:CreateTexture(nil, "OVERLAY")
    f.progressFill:SetColorTexture(1, 0.82, 0, 1)
    f.progressFill:SetHeight(2)
    f.progressFill:SetPoint("TOPLEFT", f.progress, "TOPLEFT", 0, 0)

    -- Skip Step: a quiet link at the right end of the step counter
    local skip = CreateFrame("Button", nil, f)
    skip:SetPoint("TOPRIGHT", f, "TOPLEFT", W - 20, -33)
    local skipText = skip:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    skipText:SetPoint("RIGHT", skip, "RIGHT", 0, 0)
    skipText:SetText("Skip Step")
    skip:SetSize(math.max(50, math.ceil(skipText:GetStringWidth() or 0)) + 4, 16)
    skip:SetScript("OnClick", function() G.Skip() end)
    SDB.UI.AddClickSound(skip)
    skip:SetScript("OnEnter", function(self)
        skipText:SetTextColor(1, 1, 1)
        SDB.Tip.Begin(self, "ANCHOR_RIGHT", "Skip Step", "control")
        if st.step == 1 then
            SDB.Tip.Line("Leaves your pages as they are and goes on.")
        elseif st.step == 4 then
            SDB.Tip.Line("Goes on without a spell on a card, and skips pressing it too.")
        elseif st.step >= TABS_STEP then
            SDB.Tip.Line("Puts back what this step changed and goes on.")
        else
            SDB.Tip.Line("Goes on without this step.")
        end
        SDB.Tip.Done()
    end)
    skip:SetScript("OnLeave", function()
        skipText:SetTextColor(0.5, 0.5, 0.5)
        GameTooltip:Hide()
    end)
    f.skip = skip

    -- where each step's choice lives afterwards (grey, just above the bottom buttons)
    f.findLater = Text(f, "GameFontDisableSmall", -500)
    f.findLater:ClearAllPoints()
    f.findLater:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 20, 44)

    BuildColumn(f)

    f.pad = SDB.UI.Panel(f, "inset")
    f.pad:SetPoint("TOPLEFT", f, "TOPLEFT", 20, PAD_TOP)
    f.pad:SetSize(CW, PAD_H)

    -- step 1: size tiles and the Numpad tile (the same ones as Options > SpellPad), the Other stepper, orientation;
    -- with the numpad, the game-keys page checkbox takes the orientation row
    local s1 = StepFrame(f)
    f.s1 = s1
    s1.tiles = SDB.UI.PadTiles(s1, { w = math.floor((CW - 3 * S1_TILE_GAP) / 4), h = S1_TILE_H, gap = S1_TILE_GAP,
        perRow = 4, onPick = function(n)
            st.count, st.other, st.numpad, st.mmo = n, false, false, false
            st.note = ""
            G.Refresh()
        end, onNumpad = function()
            st.numpad, st.other, st.mmo = true, false, false
            st.note = ""
            G.Refresh()
        end, onMMO = function()
            st.mmo, st.numpad, st.other = true, false, false
            st.count, st.vertical = SDB.MMO_SIZE, false
            st.note = ""
            G.Refresh()
        end })
    s1.tiles:SetPoint("TOPLEFT", s1, "TOPLEFT", 20, -100)
    s1.otherChip = SDB.UI.ChoiceChip(s1, "Other", 64, 24)
    s1.otherChip:SetPoint("TOPLEFT", s1, "TOPLEFT", 20, -164 - S1_DOWN)
    s1.otherChip:SetScript("OnClick", function()
        st.other, st.numpad, st.mmo = true, false, false
        if st.count < SDB.MIN_CARDS or st.count > SDB.MAX_CARDS then st.count = 20 end
        st.note = ""
        G.Refresh()
    end)
    s1.stepper = CreateFrame("Frame", nil, s1)
    s1.stepper:SetSize(CW - 72, 24)
    s1.stepper:SetPoint("TOPLEFT", s1, "TOPLEFT", 92, -164 - S1_DOWN)
    local minus = SDB.UI.GlyphButton(s1.stepper, "minus", 22)
    minus:SetPoint("LEFT", s1.stepper, "LEFT", 0, 0)
    s1.value = s1.stepper:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    s1.value:SetPoint("LEFT", minus, "RIGHT", 6, 0)
    s1.value:SetWidth(32)
    local plus = SDB.UI.GlyphButton(s1.stepper, "plus", 22)
    plus:SetPoint("LEFT", s1.value, "RIGHT", 6, 0)
    local range = s1.stepper:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    range:SetPoint("LEFT", plus, "RIGHT", 10, 0)
    range:SetText(SDB.MIN_CARDS .. " to " .. SDB.MAX_CARDS)
    local function Step(d)
        st.count = math.max(SDB.MIN_CARDS, math.min(SDB.MAX_CARDS, st.count + d))
        st.note = ""
        G.Refresh()
    end
    minus:SetScript("OnClick", function() Step(-1) end)
    plus:SetScript("OnClick", function() Step(1) end)
    -- Horizontal / Vertical as pictures of the shape, right of the Other row (they take the height of both rows)
    local SHAPE_W, SHAPE_GAP = 72, 8
    s1.horiz = SDB.UI.ShapeTile(s1, "Horizontal", SHAPE_W, 56)
    s1.horiz:SetPoint("TOPLEFT", s1, "TOPLEFT", 20 + CW - 2 * SHAPE_W - SHAPE_GAP, -164 - S1_DOWN)
    s1.vert = SDB.UI.ShapeTile(s1, "Vertical", SHAPE_W, 56)
    s1.vert:SetPoint("LEFT", s1.horiz, "RIGHT", SHAPE_GAP, 0)
    s1.horiz:SetScript("OnClick", function() st.vertical = false; G.Refresh() end)
    s1.vert:SetScript("OnClick", function() st.vertical = true; G.Refresh() end)
    local function ShapeTip(self, vertical)
        local cols = ColsFor(st.count, vertical)
        local rows = st.count / cols
        SDB.Tip.Begin(self, "ANCHOR_TOP", vertical and "Vertical" or "Horizontal", "control")
        SDB.Tip.Line(st.count .. " cards in " .. rows .. (rows == 1 and " row by " or " rows by ") .. cols
            .. (cols == 1 and " column." or " columns."))
        SDB.Tip.Done()
    end
    s1.horiz:HookScript("OnEnter", function(self) ShapeTip(self, false) end)
    s1.vert:HookScript("OnEnter", function(self) ShapeTip(self, true) end)
    s1.horiz:HookScript("OnLeave", function() GameTooltip:Hide() end)
    s1.vert:HookScript("OnLeave", function() GameTooltip:Hide() end)
    s1.gameKeys = SDB.UI.CheckButton(s1, nil, "Add a page with the game's numpad keys")
    s1.gameKeys:SetPoint("TOPLEFT", s1, "TOPLEFT", 20, -197 - S1_DOWN)
    s1.gameKeys:SetScript("OnClick", function(self) st.gameKeys = self:GetChecked() and true or false end)
    s1.gameKeys:HookScript("OnEnter", function(self)
        SDB.Tip.Begin(self, "ANCHOR_RIGHT", "Game Keys Page", "control")
        SDB.Tip.Line("A new page with a card for each numpad key the game uses now (Jump, autorun and so on). "
            .. "Show that page to use the keys as the game does.")
        SDB.Tip.Hint("Its cards run from their key only, not from a SpellPad click.")
        SDB.Tip.Done()
    end)
    s1.gameKeys:HookScript("OnLeave", function() GameTooltip:Hide() end)
    s1.shape = Text(s1, "GameFontHighlightSmall", PAD_TOP - S1_DOWN - PAD_H - 10)
    s1.shape:SetTextColor(0.75, 0.75, 0.75)
    s1.note = Text(s1, "GameFontHighlightSmall", PAD_TOP - S1_DOWN - PAD_H - 44)

    -- step 2: the app picker; its click path goes under the pad
    local s2 = StepFrame(f)
    f.s2 = s2
    s2.apps = {}
    local APPS = { { "elgato", "Stream Deck" }, { "icue", "Corsair iCUE" }, { "other", "Other App" } }
    for i, a in ipairs(APPS) do
        local chip = SDB.UI.ChoiceChip(s2, a[2], 120, 24)
        chip:SetPoint("TOPLEFT", s2, "TOPLEFT", 20 + (i - 1) * 130, -164)
        chip:SetScript("OnClick", function() st.app = a[1]; G.Refresh() end)
        chip.app = a[1]
        s2.apps[i] = chip
    end
    s2.steps = Text(s2, "GameFontHighlightSmall", PAD_TOP - PAD_H - 10)
    s2.steps:SetSpacing(3)
    s2.hint = Text(s2, "GameFontHighlightSmall", -500)
    s2.hint:ClearAllPoints()
    s2.hint:SetPoint("BOTTOMLEFT", s2, "BOTTOMLEFT", 20, 62)
    s2.hint:SetTextColor(1, 0.82, 0)
    s2.hint:SetText("Set up the top-left button first, then click Next to test it.")

    -- step 3: counter, messages, button check and the prefix fix
    local s3 = StepFrame(f)
    f.s3 = s3
    s3.count = Text(s3, "GameFontNormal", -164)
    s3.note = Text(s3, "GameFontHighlightSmall", PAD_TOP - PAD_H - 10)
    s3.note:SetSpacing(2)
    s3.find = SDB.UI.Button(s3, "secondary", FIND_TEXT, 290, 24)
    s3.find:SetPoint("BOTTOM", s3, "BOTTOM", 0, 62)
    s3.find:SetScript("OnClick", function() G.StartCapture() end)
    -- the prefix fix sits right under the message that offers it
    s3.fix = SDB.UI.Button(s3, "secondary", "", 160, 24)
    s3.fix:SetPoint("TOPLEFT", s3.note, "BOTTOMLEFT", 0, -8)
    s3.fix:SetScript("OnClick", function() G.UsePrefix(st.fixPrefix) end)

    -- step 4: a spell on a card; step 5: press its button; step 6: show or hide the SpellPad; then the finish screen
    local s4 = StepFrame(f)
    f.s4 = s4
    s4.note = Text(s4, "GameFontHighlightSmall", PAD_TOP - PAD_H - 10)
    s4.note:SetSpacing(2)
    local s5 = StepFrame(f)
    f.s5 = s5
    s5.note = Text(s5, "GameFontHighlightSmall", PAD_TOP - PAD_H - 10)
    s5.note:SetSpacing(2)
    -- the panel takes the demo pad's place
    local s6 = StepFrame(f)
    f["s" .. PAD_STEP] = s6
    s6.panel = SDB.UI.Panel(s6, "inset")
    s6.panel:SetPoint("TOPLEFT", s6, "TOPLEFT", 20, PAD_TOP)
    s6.panel:SetSize(CW, PAD_H)
    -- a twin of the Workshop's SpellPad button: same size and label, gold while the SpellPad is open, same glow
    s6.toggle = SDB.UI.Button(s6.panel, "secondary", "SpellPad", 138, 22)
    s6.toggle:SetPoint("CENTER", 0, 0)
    GlowButton(s6.toggle, true)
    s6.toggle:SetScript("OnClick", function() G.ClickSpellPad() end)
    s6.note = Text(s6, "GameFontHighlightSmall", PAD_TOP - PAD_H - 10)
    s6.note:SetSpacing(2)
    s6.note:SetText("You can also right-click the minimap button or type /spellpad toggle.\n"
        .. "Your keys work even while the SpellPad is hidden.")
    -- finish screen: an offer to bring over what the player already has in the game
    local fin = StepFrame(f)
    f["s" .. FINISH] = fin
    fin.offerText = fin:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fin.offerText:SetPoint("BOTTOMLEFT", fin, "BOTTOMLEFT", 20, 122)
    fin.offerText:SetText("Already have macros or action bars?")
    fin.offerSub = fin:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fin.offerSub:SetPoint("TOPLEFT", fin.offerText, "BOTTOMLEFT", 0, -4)
    fin.offerSub:SetWidth(CW)
    fin.offerSub:SetJustifyH("LEFT")
    fin.offerSub:SetText("Copy them onto new pages. Nothing is changed or replaced, and you see a preview first.")
    fin.pageText = fin:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fin.pageText:SetPoint("BOTTOMLEFT", fin, "BOTTOMLEFT", 20, 250)
    fin.pageText:SetText("Want to switch pages with a button?")
    fin.pageSub = fin:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fin.pageSub:SetPoint("TOPLEFT", fin.pageText, "BOTTOMLEFT", 0, -4)
    fin.pageSub:SetWidth(CW)
    fin.pageSub:SetJustifyH("LEFT")
    fin.pageSub:SetText("Give two of your buttons the jobs Forward and Backward, so the same buttons can do different things on each page.")
    fin.pages = SDB.UI.Button(fin, "secondary", "Set Up Page Buttons...", 185, 24)
    fin.pages:SetPoint("BOTTOMLEFT", fin, "BOTTOMLEFT", 20, 186)
    fin.pages:SetScript("OnClick", function() if not InCombat() then GoTo(PG) end end)
    fin.macros = SDB.UI.Button(fin, "secondary", "Import Game Macros...", 185, 24)
    fin.macros:SetScript("OnClick", function() if SDB.GameMacro then SDB.GameMacro.StartImport() end end)
    fin.bars = SDB.UI.Button(fin, "secondary", "Import Action Bars...", 185, 24)
    fin.bars:SetScript("OnClick", function() if SDB.BarImport then SDB.BarImport.StartImport() end end)

    -- page buttons screen: pick Forward, pick Backward, add a page
    local pg = StepFrame(f)
    f["s" .. PG] = pg
    pg.note = Text(pg, "GameFontHighlightSmall", PAD_TOP - PAD_H - 44)
    pg.note:SetSpacing(2)
    -- Backward on the left, Forward on the right: the order the buttons usually sit in on a keypad
    pg.moveB = SDB.UI.Button(pg, "secondary", "Change Backward Button", 185, 24)
    pg.moveB:SetPoint("TOPLEFT", pg, "TOPLEFT", 20, PAD_TOP - PAD_H - 10)
    pg.moveB:SetScript("OnClick", function() G.MoveNav("backward") end)
    pg.moveF = SDB.UI.Button(pg, "secondary", "Change Forward Button", 185, 24)
    pg.moveF:SetPoint("LEFT", pg.moveB, "RIGHT", 10, 0)
    pg.moveF:SetScript("OnClick", function() G.MoveNav("forward") end)
    pg.add = SDB.UI.GlyphButton(pg, "plus", 40)
    pg.add:SetPoint("TOP", pg, "TOP", 0, -172)
    pg.add:SetScript("OnClick", function() G.AddPageNow() end)
    pg.add:HookScript("OnEnter", function(self)
        SDB.Tip.Begin(self, "ANCHOR_RIGHT", "Add Page", "feature")
        SDB.Tip.Line("Adds a page to your profile. The same button sits next to Pages in SpellPad Studio.")
        SDB.Tip.Done()
    end)
    pg.add:HookScript("OnLeave", function() GameTooltip:Hide() end)

    BuildTouches(f)

    -- bottom row: one red button per view
    f.leftBtn = SDB.UI.Button(f, "secondary", "Not Now", 100, 26)
    f.leftBtn:SetPoint("BOTTOMLEFT", 20, 14)
    f.leftBtn:SetScript("OnClick", function()
        if st.step == 1 then
            f:Hide()
        elseif st.step == PG then
            GoTo(FINISH)
        elseif st.step == 3 and SDB.IsNumpad() then
            GoTo(1) -- the numpad has no keypad app step
        else
            GoTo(st.step - 1)
        end
    end)
    f.midBtn = SDB.UI.Button(f, "secondary", "Show SpellPad", 120, 26)
    f.midBtn:SetPoint("BOTTOM", f, "BOTTOMLEFT", W / 2, 14) -- centred under the content, not the whole window
    f.midBtn:SetScript("OnClick", function()
        if st.step == 2 then
            if PadShown() and SDB.db.matrixShowKeys then
                SDB.ToggleSpellPad(false)
                G.Refresh()
            else
                ShowSpellPad()
            end
        elseif st.step == 4 then OpenBrowser() end
    end)
    f.midBtn:HookScript("OnEnter", function(self)
        if st.step == 4 then
            SDB.Tip.Begin(self, "ANCHOR_TOP", "Arsenal", "control")
            SDB.Tip.Line("Opens the list of your spells and items beside the cards.")
        elseif PadShown() and SDB.db.matrixShowKeys then
            SDB.Tip.Begin(self, "ANCHOR_TOP", "Hide SpellPad", "control")
            SDB.Tip.Line("Closes the SpellPad. Your keys keep working.")
        else
            SDB.Tip.Begin(self, "ANCHOR_TOP", "Show SpellPad", "control")
            SDB.Tip.Line("Opens the SpellPad with each button's key in its corner.")
        end
        SDB.Tip.Done()
    end)
    f.midBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
    f.nextBtn = SDB.UI.Button(f, "primary", "Next", 120, 26)
    f.nextBtn:SetPoint("BOTTOMRIGHT", -20, 14)
    f.nextBtn:SetScript("OnClick", function()
        if st.step == 1 then
            G.ApplyShape()
        elseif st.step == 4 then
            G.FinishCardStep()
        elseif st.step == PG then
            GoTo(FINISH)
        elseif st.step < FINISH then
            GoTo(st.step + 1)
        else
            f:Hide()
        end
    end)

    -- combat: the guide pauses (Next would need to change keys, which the game blocks in combat)
    local pause = CreateFrame("Frame", nil, f)
    pause:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -40)
    pause:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 10)
    pause:SetFrameLevel(f:GetFrameLevel() + 30)
    pause:EnableMouse(true)
    local veil = pause:CreateTexture(nil, "BACKGROUND")
    veil:SetAllPoints(pause)
    veil:SetColorTexture(0.03, 0.03, 0.04, 0.88)
    local pt = pause:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    pt:SetPoint("CENTER", 0, 10)
    pt:SetText("Paused during combat")
    local ps = pause:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    ps:SetPoint("TOP", pt, "BOTTOM", 0, -8)
    ps:SetText("The guide carries on when the fight ends.")
    pause:Hide()
    f.pause = pause

    -- a profile switch replaces page 1: start again from step 1 (only runs while the window is shown)
    local watch = CreateFrame("Frame", nil, f)
    local waited = 0
    watch:SetScript("OnUpdate", function(_, elapsed)
        waited = waited + (elapsed or 0)
        if waited < 0.25 then return end
        waited = 0
        if SDB.db ~= st.db then
            st.db = SDB.db
            ReadPage1()
            st.reached, st.skipped = 1, {}
            GoTo(1)
        end
        -- the column folds away while a docked guide would run off the screen (and comes back when there is room)
        if G.ColumnFits(f) ~= f.wide then G.Refresh() end
        local paused = InCombat()
        if paused ~= f.pause:IsShown() then f.pause:SetShown(paused) end
        if st.step == 4 and not paused then G.WatchCard() end
        -- the SpellPad can also be shown or hidden outside the guide: its buttons here follow
        if (st.step == 2 or st.step == PAD_STEP) and PadShown() ~= st.padShown then G.Refresh() end
        -- so do the finishing touches, when Options changes one of their settings meanwhile
        if st.step >= TABS_STEP and st.step <= COMBAT_STEP then
            local sig = G.TouchSignature()
            if sig ~= st.touchSig then
                st.touchSig = sig
                G.Refresh()
            end
        end
    end)

    f:SetScript("OnShow", function()
        st.db = SDB.db
        ReadPage1()
        st.step = 1
        st.note = ""
        st.capturing = false
        st.target = nil
        st.gameKeys = true
        st.reached, st.skipped, st.skipping = 1, {}, false
        st.testLit, st.testTotal, st.pressed = nil, nil, nil
        st.pgSlots = {}
        st.touchStart, st.touchSig = {}, nil
        f.pause:SetShown(InCombat())
        if SDB.KeyTest then SDB.KeyTest.onKey = G.OnKey end
        G.Refresh()
    end)
    f:SetScript("OnHide", function()
        if SDB.KeyTest and SDB.KeyTest.onKey == G.OnKey then SDB.KeyTest.onKey = nil end
        if SDB.listeningCapture and SDB.CancelKeyCapture then SDB.CancelKeyCapture("closed") end
        st.capturing = false
        G.GlowWorkshop(false)
        GameTooltip:Hide()
    end)
    if SDB.Esc then SDB.Esc.Register(f) end
    G.frame = f
    return f
end

-- ---------------------------------------------------------------
-- Drawing the current step
-- ---------------------------------------------------------------
local function BoundCount(page)
    local n = 0
    for i = 1, SDB.PageVisible(page) do
        local d = page[i]
        if d.key and d.key ~= "" then n = n + 1 end
    end
    return n
end

local function LitCount()
    local n = 0
    for _ in pairs(st.lit) do n = n + 1 end
    return n
end

-- ---------------------------------------------------------------
-- Moving between steps: Skip Step, the Your Setup column
-- ---------------------------------------------------------------
-- called by GoTo before it changes the step: keeps what a step's answer needs once it is left
function G.LeaveStep(old, new)
    if old == 3 then
        local p1 = Page1()
        st.testLit, st.testTotal = LitCount(), p1 and BoundCount(p1) or 0
    elseif old == 5 then
        st.pressed = st.fired and true or false
    end
    if new > old and not st.skipping then st.skipped[old] = nil end -- done after all
end

-- Skip Step: on to the next step without doing this one. Step 1 leaves the pages as they are (a size picked but not
-- applied is dropped); step 4 also skips step 5, which presses the card step 4 fills; a finishing touch puts back
-- the settings it had when the step was opened.
function G.Skip()
    local step = st.step
    if step < 1 or step > G.STEPS or InCombat() then return end
    local nextStep = step + 1
    if step == 1 then
        ReadPage1()
        nextStep = SDB.IsNumpad() and 3 or 2
    elseif step == 4 then
        nextStep = PAD_STEP
        st.skipped[5] = true
    elseif step >= TABS_STEP then
        G.RestoreTouch(step)
    end
    st.skipped[step] = true
    st.skipping = true
    GoTo(nextStep)
    st.skipping = false
end

-- a click on a row of the Your Setup column: any step reached so far (the page-buttons screen once the guide is
-- finished). Leaving step 1 this way drops a size that was picked but not applied with Next.
function G.JumpTo(step)
    if step == st.step or InCombat() then return end
    if step == 2 and SDB.IsNumpad() then return end
    if st.step == 1 then ReadPage1() end
    GoTo(step)
end

-- where each step's choice can be found once the guide is closed
local function FindLater(step)
    local tabs = SDB.db and SDB.db.tabPosition ~= "off"
    if step == 1 then
        return "Find this later in Options > SpellPad > Pad."
    elseif step == 2 then
        return "Find this later in Options > General > Key Prefix."
    elseif step == 3 then
        return "Find this later with /sps keytest."
    elseif step == 4 then
        return tabs and "Find this later in the Arsenal tab or Workshop > Arsenal." or "Find this later in Workshop > Arsenal."
    elseif step == PAD_STEP then
        return tabs and "Find this later in the SpellPad tab or Workshop > SpellPad." or "Find this later in Workshop > SpellPad."
    elseif step == TABS_STEP or step == STYLE_STEP then
        return "Find this later in Options > General > Windows."
    elseif step == COMBAT_STEP then
        return "Find this later in Options > General > Behavior and Options > SpellPad > Visibility."
    end
    return ""
end

-- true when the window has room for the column: a guide docked right of the main window must not run off the
-- screen (the game would push it back over the main window); a free guide only needs a wide enough screen
function G.ColumnFits(f)
    local fes, ues = f:GetEffectiveScale(), UIParent:GetEffectiveScale()
    local screenR = (UIParent:GetRight() or 0) * (ues or 1)
    if not fes or fes <= 0 or screenR <= 0 then return false end
    local widePx = FULL_W * fes
    local main = (SDB.Dock and SDB.Dock.main) or SDB.configWindow
    local _, rel = f:GetPoint(1)
    if main and rel == main and main:IsShown() then
        local right = main:GetRight()
        if not right then return true end
        local mes = main:GetEffectiveScale()
        local gap = (SDB.Dock and SDB.Dock.SIDE_GAP or 14) * mes
        return right * mes + gap + widePx <= screenR + 1
    end
    return widePx <= screenR
end

local APP_NAME = { elgato = "Stream Deck", icue = "Corsair iCUE", other = "Other app" }

-- page 1's shape as it is now: "15, horizontal", "16", "Numpad", "MMO Mouse"
local function LiveShape()
    if SDB.IsNumpad() then return "Numpad" end
    if SDB.IsMMO() then return "MMO Mouse" end
    local p1 = Page1()
    local n = p1 and SDB.PageVisible(p1) or 0
    if n == 0 then return "" end
    local rows, cols = SDB.GetMatrixDimensions(n, p1)
    if rows == cols then return tostring(n) end
    return n .. (rows > cols and ", vertical" or ", horizontal")
end

-- the card step's card and what it casts: "Card 1, Fireball"
local function CardAnswer()
    local slot = st.target
    local p1 = Page1()
    local d = slot and p1 and p1[slot]
    if not d or SDB.IsCardBlank(d.macro, nil) then return "" end
    local text = "Card " .. slot
    if SDB.ResolveMacroAction then
        local ok, _, name = pcall(SDB.ResolveMacroAction, d.macro)
        if ok and type(name) == "string" and name ~= "" then text = text .. ", " .. SDB.EscapePipes(name) end
    end
    return text
end

-- One row per step. answer() = the row's value text; hidden() = the row is left out; indent / gap = layout;
-- header = a grey title row that is not a step.
G.SETUP_ROWS = {
    { step = 1, label = "Buttons", answer = function()
        if st.step ~= 1 then return LiveShape() end
        if st.numpad then return "Numpad" end
        if st.mmo then return "MMO Mouse" end
        if IsSquare(st.count) then return tostring(st.count) end
        return st.count .. (st.vertical and ", vertical" or ", horizontal")
    end },
    { step = 2, label = "Keypad App", hidden = function() return ShowsNumpad() end, answer = function()
        if st.skipped[2] then return "Skipped" end
        return APP_NAME[st.app] or ""
    end },
    { step = 3, label = "Key Test", answer = function()
        local lit, total = st.testLit or 0, st.testTotal or 0
        if st.step == 3 then
            local p1 = Page1()
            lit, total = LitCount(), p1 and BoundCount(p1) or 0
        elseif st.skipped[3] and lit == 0 then
            return "Skipped"
        end
        if total > 0 and lit == total then return "All " .. total .. " work" end
        return lit .. " of " .. total .. " work"
    end },
    { step = 4, label = "First Spell", answer = function()
        if st.skipped[4] and st.step ~= 4 then return "Skipped" end
        return CardAnswer()
    end },
    { step = 5, label = "Press It", answer = function()
        if st.step == 5 then return st.fired and "Works" or "" end
        if st.skipped[5] then return "Skipped" end
        return st.pressed and "Works" or "Not pressed"
    end },
    { step = PAD_STEP, label = "SpellPad", answer = function()
        if st.skipped[PAD_STEP] and st.step ~= PAD_STEP then return "Skipped" end
        return PadShown() and "Shown" or "Hidden"
    end },
    { header = true, label = "Finishing Touches", gap = true },
    { step = TABS_STEP, label = "Tabs", indent = true, answer = function()
        if st.skipped[TABS_STEP] and st.step ~= TABS_STEP then return "Skipped" end
        return TabsAnswer()
    end },
    { step = STYLE_STEP, label = "Window Style", indent = true, answer = function()
        if st.skipped[STYLE_STEP] and st.step ~= STYLE_STEP then return "Skipped" end
        return StyleAnswer()
    end },
    { step = COMBAT_STEP, label = "Combat", indent = true, answer = function()
        if st.skipped[COMBAT_STEP] and st.step ~= COMBAT_STEP then return "Skipped" end
        return CombatAnswer()
    end },
    { step = FINISH, label = "Finish", gap = true, answer = function() return "" end },
    { step = PG, label = "Page Buttons", indent = true, answer = function()
        local fwd, back
        for slot, role in pairs(st.pgSlots or {}) do
            if role == "forward" then fwd = slot else back = slot end
        end
        if fwd and back then return "Cards " .. fwd .. " and " .. back end
        if fwd or back then return "Card " .. (fwd or back) end
        return ""
    end },
}

local ROW_H = 20

local function NewColumnRow(col)
    local b = CreateFrame("Button", nil, col)
    b:SetSize(COL_W, ROW_H)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints(b)
    b.bg:SetColorTexture(1, 0.82, 0, 0.10)
    b.bar = b:CreateTexture(nil, "ARTWORK")
    b.bar:SetColorTexture(1, 0.82, 0, 1)
    b.bar:SetWidth(2)
    b.bar:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    b.bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints(b)
    b.hl:SetColorTexture(1, 1, 1, 0.06)
    b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.label:SetJustifyH("LEFT")
    b.answer = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    b.answer:SetPoint("RIGHT", b, "RIGHT", -4, 0)
    b.answer:SetWidth(COL_W - 92)
    b.answer:SetJustifyH("RIGHT")
    b.answer:SetWordWrap(false)
    b:SetScript("OnClick", function(self)
        if self.canGo then G.JumpTo(self.step) end
    end)
    SDB.UI.AddClickSound(b)
    b:SetScript("OnEnter", function(self)
        local answer = self.answer:GetText() or ""
        if not self.canGo and answer == "" then return end
        SDB.Tip.Begin(self, "ANCHOR_RIGHT", self.labelText, "control")
        if answer ~= "" then SDB.Tip.Line(answer) end
        if self.canGo then SDB.Tip.Hint("Click to go to this step.") end
        SDB.Tip.Done()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

-- draws the column: the current step gold with a bar, the steps reached so far white (a click goes there), the rest grey
function G.RefreshColumn(f)
    local col = f.col
    if not col or not col:IsShown() then return end
    local y = -18
    for i, row in ipairs(G.SETUP_ROWS) do
        local b = col.rows[i]
        if not b then
            b = NewColumnRow(col)
            col.rows[i] = b
        end
        if row.hidden and row.hidden() then
            b:Hide()
        else
            if row.gap then y = y - 8 end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", col, "TOPLEFT", 0, y)
            y = y - ROW_H
            local current = row.step ~= nil and row.step == st.step
            local reached
            if row.header then
                reached = false
            elseif row.step == PG then
                reached = st.reached >= FINISH -- an extra screen, opened from the finish screen
            else
                reached = row.step <= st.reached
            end
            b.step, b.labelText = row.step, row.label
            b.canGo = reached and not current
            b.hl:SetAlpha(b.canGo and 1 or 0)
            b.sdbQuiet = not b.canGo
            b.label:ClearAllPoints()
            b.label:SetPoint("LEFT", b, "LEFT", row.indent and 20 or 8, 0)
            b.label:SetText(row.label)
            if current then
                b.label:SetTextColor(1, 0.82, 0)
            elseif reached then
                b.label:SetTextColor(1, 1, 1)
            else
                b.label:SetTextColor(0.5, 0.5, 0.5)
            end
            b.bg:SetShown(current)
            b.bar:SetShown(current)
            b.answer:SetText((current or reached) and row.answer() or "")
            b:Show()
        end
    end
    for i = #G.SETUP_ROWS + 1, #col.rows do col.rows[i]:Hide() end
end

function G.Refresh()
    local f = G.frame
    if not f or not SDB.db then return end
    local step = st.step
    for i = 1, PG do f["s" .. i]:SetShown(i == step) end
    -- the numpad skips step 2, so the steps after it are counted one lower
    local numpad = ShowsNumpad()
    local shown, total = step, G.STEPS
    if numpad then
        total = G.STEPS - 1
        if step > 2 then shown = step - 1 end
    end
    local counter = ""
    if step <= G.STEPS then
        counter = "Step " .. shown .. " of " .. total .. (step >= TABS_STEP and ", optional" or "")
    end
    f.stepText:SetText(counter)
    local wide = G.ColumnFits(f)
    if wide ~= f.wide then
        f.wide = wide
        f:SetWidth(wide and FULL_W or W)
    end
    f.col:SetShown(wide)
    local trackW = (wide and FULL_W or W) - 40
    local frac = step <= G.STEPS and (shown / total) or 1
    f.progressFill:SetWidth(math.max(1, math.floor(trackW * frac + 0.5)))
    f.skip:SetShown(step <= G.STEPS)
    f.findLater:SetText(FindLater(step))
    f.midBtn:Hide()
    f.nextBtn:SetText("Next")
    f.nextBtn:SetWidth(120)
    f.leftBtn:SetText(step == 1 and "Not Now" or "Back")
    f.leftBtn:SetShown(step ~= FINISH)
    f.nextBtn:SetEnabled(true)
    f.pad:SetShown(step < PAD_STEP or step == PG)
    st.padShown = PadShown()
    G.GlowWorkshop(step == PAD_STEP)
    f.pad:ClearAllPoints()
    f.pad:SetPoint("TOPLEFT", f, "TOPLEFT", 20, PAD_TOP - (step == 1 and S1_DOWN or 0))

    local p1 = Page1() or {}
    local keys = PreviewKeys()
    local first = keys[1] or ""

    if step == 1 then
        local s1 = f.s1
        f.head:SetText("How many buttons does your keypad have?")
        f.body:SetText("Count every button, also the ones you don't plan to use yet.")
        local count = numpad and #SDB.NUMPAD_KEYS or st.count
        local mmo = st.mmo and not numpad
        s1.tiles:SetValue(not st.other and not numpad and not mmo and st.count or nil, ColsFor(st.count, st.vertical),
            st.vertical, numpad, mmo)
        s1.otherChip:SetSelected(st.other)
        s1.stepper:SetShown(st.other)
        s1.value:SetText(tostring(st.count))
        local square = IsSquare(st.count)
        s1.horiz:SetShown(not square and not numpad and not mmo)
        s1.vert:SetShown(not square and not numpad and not mmo)
        s1.horiz:SetShape(st.count, ColsFor(st.count, false), not st.vertical)
        s1.vert:SetShape(st.count, ColsFor(st.count, true), st.vertical)
        -- the game-keys checkbox only matters while the switch is still to come
        local names, bound = {}, 0
        if numpad and SDB.Numpad then names, bound = SDB.Numpad.GameKeyNames() end
        s1.gameKeys:SetShown(numpad and not SDB.IsNumpad())
        s1.gameKeys:SetChecked(st.gameKeys and bound > 0)
        if bound > 0 then
            s1.gameKeys:Enable()
            s1.gameKeys.label:SetText("Add a page with the game's numpad keys")
        else
            s1.gameKeys:Disable()
            s1.gameKeys.label:SetText("Add a page with the game's numpad keys (the game binds none)")
        end
        local cols = (numpad and SDB.NUMPAD_COLS) or (mmo and SDB.MMO_COLS) or ColsFor(st.count, st.vertical)
        local shape
        if numpad then
            shape = "The " .. count .. " numpad keys, 1 to 9 and 0 first, laid out like the numpad. No prefix."
        elseif mmo then
            shape = "3 rows x 4 columns, numbered down each column like the side buttons of an MMO mouse."
            if keys[1] and keys[#keys] then
                shape = shape .. " Keys " .. G.Human(keys[1]) .. " to " .. G.Human(keys[#keys]) .. "."
            end
        else
            local rows = st.count / cols
            shape = rows .. (rows == 1 and " row x " or " rows x ") .. cols .. (cols == 1 and " column" or " columns")
            if keys[1] and keys[#keys] then
                shape = shape .. ". Keys " .. G.Human(keys[1]) .. " to " .. G.Human(keys[#keys]) .. "."
            end
            if IsPrime(st.count) then
                shape = shape .. " " .. st.count .. " is a prime number, so the buttons sit in one row or one column."
            end
        end
        s1.shape:SetText(shape)
        local note = st.note
        if note == "" then
            local hidden, pages = SDB.HiddenContent(count)
            if hidden > 0 then
                note = ORANGE .. SDB.Plural(hidden, "card") .. " past card " .. count .. " on " .. SDB.Plural(pages, "page")
                    .. (hidden == 1 and " holds" or " hold") .. " a macro or icon. "
                    .. (hidden == 1 and "It" or "They") .. " would be hidden, not deleted.|r"
            end
        end
        if numpad and not SDB.IsNumpad() then
            local lines = { GREY .. "Needs a keyboard with a numpad. Your keypad app isn't used.|r" }
            if bound > 0 then
                local list = {}
                for i = 1, math.min(#names, 3) do list[i] = SDB.EscapePipes(names[i]) end
                lines[2] = GREY .. "The game's own numpad keys (" .. table.concat(list, ", ") .. ((#names > 3) and " and more" or "")
                    .. ") run your cards instead.|r"
            end
            note = (note ~= "" and (note .. "\n") or "") .. table.concat(lines, "\n")
        end
        s1.note:SetText(note)
        f.nextBtn:SetEnabled(not InCombat())
        DrawPad(f, keys, cols, nil)

    elseif step == 2 then
        local s2 = f.s2
        f.head:SetText("Make each button send the key shown on it")
        f.body:SetText("Your keypad's app turns a button press into a key press. The spots below are laid out like your keypad. Pick the app:")
        for _, chip in ipairs(s2.apps) do chip:SetSelected(chip.app == st.app) end
        s2.steps:SetText(AppSteps(st.app, first))
        f.midBtn:SetText(st.padShown and SDB.db.matrixShowKeys and "Hide SpellPad" or "Show SpellPad")
        f.midBtn:Show()
        DrawPad(f, keys, PreviewCols(), nil)

    elseif step == 3 then
        local s3 = f.s3
        local total, litN = BoundCount(p1), LitCount()
        if numpad then
            -- a keyboard numpad needs no app: a few keys show it works, and Next is there all along
            if litN < total then
                f.head:SetText("Press a few numpad keys")
                f.body:SetText(litN == 0 and "Each spot lights up when its key reaches the game. Your keyboard keeps working as usual."
                    or ("You don't need to press all " .. total .. ". Click Next when you have seen enough."))
            else
                f.head:SetText("All " .. total .. " keys work")
                f.body:SetText("Every key reaches the game. Click Next.")
            end
            s3.count:SetText(GOLD .. litN .. " of " .. total .. " keys work|r")
            s3.note:SetText(st.note ~= "" and st.note
                or (GREY .. "Num Lock also turns the keyboard's Num Lock on or off. The game reads the numpad the same either way.|r"))
            s3.find:Hide()
            s3.fix:Hide()
        elseif litN == 0 then
            f.head:SetText("Press the top-left button now")
            f.body:SetText("When the game receives its key (" .. G.Human(first) .. "), that spot lights up below. Your keyboard keeps working as usual.")
        elseif litN < total then
            f.head:SetText("Now press the other buttons")
            f.body:SetText("Press the rest in any order. Each spot stays lit once its key arrives.")
        else
            f.head:SetText("All " .. total .. " buttons work")
            f.body:SetText("Every key reaches the game. Click Next.")
        end
        if not numpad then
            s3.count:SetText(GOLD .. litN .. " of " .. total .. " buttons work|r")
            s3.note:SetText(st.note or "")
            s3.find:Show()
            s3.find:SetText(st.capturing and "Listening..." or FIND_TEXT)
            s3.fix:SetShown(st.fixPrefix ~= nil and not st.capturing)
            if st.fixPrefix then
                s3.fix:SetText("Use " .. table.concat(ModsWords(st.fixPrefix), " + ") .. (SDB.PrefixIsGlobal() and " for All Pages" or " for Page 1"))
            end
        end
        DrawPad(f, keys, PreviewCols(), st.lit)

    elseif step == 4 then
        local slot = CardTarget()
        local data = slot and p1[slot]
        f.head:SetText("Put a spell on " .. (slot and ("card " .. slot) or "a card"))
        if (SDB.db.activePage or 1) ~= 1 then
            f.body:SetText("Go back to page 1 in the Pages list: its cards have your keypad's keys.")
        elseif not slot then
            f.body:SetText("Click a card in SpellPad Studio to choose where the spell goes.")
        else
            f.body:SetText("Card " .. slot .. " is selected (gold border). Click a spell in the Arsenal, or drag one onto any card.")
        end
        local note = GREY .. "As soon as the card holds a spell, the guide makes it live and moves on.|r"
        if data and not SDB.IsCardBlank(data.macro, nil) and data.macro == (st.baseline and st.baseline[slot] or "") then
            note = "Card " .. slot .. " already holds a macro. Click Next to use it, or pick a spell to replace it."
        end
        f.s4.note:SetText(note)
        f.midBtn:SetText("Arsenal")
        f.midBtn:SetShown(not BrowserShown())
        f.nextBtn:SetEnabled(data and not SDB.IsCardBlank(data.macro, nil) and not InCombat() or false)
        DrawPad(f, keys, PreviewCols(), nil, slot)

    elseif step == 5 then
        local slot = st.target or 1
        local key = p1[slot] and p1[slot].key or ""
        if st.fired then
            f.head:SetText("Card " .. slot .. " works")
            f.body:SetText("Success!")
        else
            f.head:SetText("Press the button for card " .. slot)
            if key == "" then
                f.body:SetText("Card " .. slot .. " has no key yet. Right-click its key cap in SpellPad Studio and press the keypad button.")
            elseif numpad then
                f.body:SetText("Press " .. G.Human(key) .. ", the gold spot below. The game then runs the macro on card " .. slot .. ".")
            else
                f.body:SetText("It is the gold spot below, and it sends " .. G.Human(key) .. ". The game then runs the macro on card "
                    .. slot .. ".")
            end
        end
        local note = st.note
        if note == "" and not st.fired then
            note = GREY .. "A spell that needs a target only casts when you have one.|r"
        end
        f.s5.note:SetText(note)
        DrawPad(f, keys, PreviewCols(), st.lit, slot)

    elseif step == PAD_STEP then
        local s6 = f["s" .. PAD_STEP]
        f.head:SetText("Show or hide the SpellPad")
        f.body:SetText("The SpellPad is your keypad on the screen. The glowing SpellPad button under Workshop in SpellPad Studio shows or hides it. Click it, or use the button below.")
        if st.padShown then
            s6.toggle:LockHighlight()
            s6.toggle:SetText(GOLD .. "SpellPad|r")
        else
            s6.toggle:UnlockHighlight()
            s6.toggle:SetText("SpellPad")
        end

    elseif step >= TABS_STEP and step <= COMBAT_STEP then
        G.RefreshTouch(f, step)

    elseif step == PG then
        local pgf = f["s" .. PG]
        local fwd
        for slot, role in pairs(st.pgSlots) do
            if role == "forward" then fwd = slot end
        end
        if st.repick then
            local word = st.repick == "forward" and "Forward" or "Backward"
            f.head:SetText("Pick a new " .. word .. " button")
            f.body:SetText("Click another spot below, or press another keypad button. The white spot is the old " .. word .. " button; it is empty now.")
        elseif st.pg == 1 then
            f.head:SetText("Pick your Forward button")
            f.body:SetText("Forward moves to the next page, Backward to the previous one. Click a spot below, or press the button on your keypad. Pick an empty one: a spot that holds something is never replaced.")
        elseif st.pg == 2 then
            f.head:SetText("Now pick your Backward button")
            f.body:SetText("Forward is " .. G.Human(p1[fwd] and p1[fwd].key or "") .. ". Click another spot, or press another keypad button, for Backward.")
        else
            f.head:SetText("Add a second page")
            f.body:SetText("Forward and Backward need two or more pages. In SpellPad Studio the plus next to Pages adds one and the minus deletes the current one. Click the plus below to add a page now.")
        end
        local addStage = st.pg > 2 and not st.repick
        -- the + sits halfway between the end of the text and the top of the pad
        local textBottom = -78 - (f.body:GetStringHeight() or 0)
        pgf.add:ClearAllPoints()
        pgf.add:SetPoint("CENTER", pgf, "TOP", 0, math.min(textBottom - 24, (textBottom + PAD_TOP) / 2))
        pgf.add:SetShown(addStage)
        local hasF, hasB = false, false
        for _, role in pairs(st.pgSlots) do
            if role == "forward" then hasF = true else hasB = true end
        end
        pgf.moveF:SetShown(hasF and not st.repick)
        pgf.moveB:SetShown(hasB and not st.repick)
        pgf.note:SetText(st.note or "")
        f.nextBtn:SetText(st.pg > 2 and "Done" or "Skip")
        f.leftBtn:SetText("Back")
        DrawPad(f, keys, PreviewCols(), st.pgSlots)

    else
        local slot = st.target or 1
        local key = p1[slot] and p1[slot].key or ""
        local runs = ""
        if key ~= "" then
            runs = "Card " .. slot .. (numpad and (" runs when you press " .. G.Human(key) .. ". ")
                or (" runs when your keypad sends " .. G.Human(key) .. ". "))
        end
        local gamePage = numpad and GameKeysPage()
        if gamePage then
            runs = runs .. "Page " .. gamePage .. " '" .. SDB.EscapePipes(SDB.Numpad.GAME_KEYS_PAGE) .. "' holds the game's own numpad keys:"
                .. " show it to use them as the game does.\n\n"
        end
        f.head:SetText(numpad and "Your numpad is set up" or "Your keypad is set up")
        f.body:SetText(runs
            .. "To fill more cards, click a card and pick a spell in the Arsenal, or drag one onto it.\n\n"
            .. "When you type or change a macro yourself, press Save & Apply (or Ctrl+S) to make it live.\n\n"
            .. "Open this guide again any time with /sps setup, from Options > General, or from the game's Settings > AddOns > SpellPad Studio.")
        f.nextBtn:SetText("Done")

        -- the offer only shows what has something behind it
        local fin = f["s" .. FINISH]
        local hasMacros = SDB.GameMacro and SDB.GameMacro.HasImportable() or false
        local hasBars = SDB.BarImport and SDB.BarImport.HasActions() or false
        fin.offerText:SetShown(hasMacros or hasBars)
        fin.offerSub:SetShown(hasMacros or hasBars)
        fin.macros:SetShown(hasMacros)
        fin.bars:SetShown(hasBars)
        fin.macros:ClearAllPoints()
        fin.macros:SetPoint("BOTTOMLEFT", fin, "BOTTOMLEFT", 20, 62)
        fin.bars:ClearAllPoints()
        if hasMacros then
            fin.bars:SetPoint("LEFT", fin.macros, "RIGHT", 10, 0)
        else
            fin.bars:SetPoint("BOTTOMLEFT", fin, "BOTTOMLEFT", 20, 62)
        end
    end
    G.RefreshColumn(f)
end

-- ---------------------------------------------------------------
-- Opening
-- ---------------------------------------------------------------
function G.Open()
    if not SDB.db then
        Chat("The setup guide opens once your character has loaded.", "warn")
        return
    end
    local f = Build()
    if f:IsShown() then
        f:Raise()
    else
        f:Show()
    end
end

function G.Toggle()
    if G.frame and G.frame:IsShown() then G.frame:Hide() else G.Open() end
end

-- /sps setup [firstrun]; "firstrun" makes the guide open by itself at the next login or /reload (a testing aid)
function G.Slash(arg)
    arg = string.lower(arg or "")
    if arg == "firstrun" then
        if GalleonBridgeDB then GalleonBridgeDB.setupSeen = false end
        Chat("The setup guide opens by itself at your next login or /reload.", "warn")
        return
    end
    G.Toggle()
end

-- The first login of a new install: open once, a moment after the world has loaded (out of combat). It counts as
-- seen as soon as it opens, so closing it ("Not Now", X, Esc) means it never opens by itself again.
local auto = CreateFrame("Frame")
auto:RegisterEvent("PLAYER_ENTERING_WORLD")
auto:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_ENTERING_WORLD" then
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        if not GalleonBridgeDB or GalleonBridgeDB.setupSeen ~= false then return end
    end
    if InCombat() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    C_Timer.After(2, function()
        if not GalleonBridgeDB or GalleonBridgeDB.setupSeen ~= false then return end
        if InCombat() then
            self:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        GalleonBridgeDB.setupSeen = true
        G.Open()
    end)
end)
