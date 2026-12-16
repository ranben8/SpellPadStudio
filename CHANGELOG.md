# SpellPad Studio 1.6.7

Reagent counts on SpellPad buttons.

## New

- **Reagent counts.** A SpellPad button whose spell uses reagents shows how many times it can be cast in its bottom right corner, drawn like the count on a stack of items. On a mage, Teleport: Stormwind shows your Rune of Teleportation count. The count is grey at 0. Turn it off with `Reagent counts` in Options > SpellPad > On Each Button (on by default). On WoW Forever, the Reagent Economy legacy talent hides the counts, and the button and option tooltips say `Reagent Economy is active.` The talent is recognized by its English name. `/sps reagents` reports what the count reads.

## Fixes

- A left-click on the minimap button (or the launcher) no longer plays two sounds at once.

## Known issues

- An outfit card points at the outfit's place in your outfit list, so deleting or reordering outfits makes the card put on a different one. The game's own `/outfit` command works the same way.
- With Num Lock on, Windows lets go of Shift before it sends a numpad digit or the decimal key, so `[mod:shift]` is never true on those keys. Such a card shows an orange note in its key tooltip. Turn Num Lock off, or use Ctrl or Alt, which work either way. The Num Lock card also switches Windows' Num Lock.
- Importing a string into a numpad profile still warns about the string's own key conflicts, although the import gives every card a numpad key.

# SpellPad Studio 1.6.6

Tabs on the main window, and a setup guide that shows where you are and what you picked.

## New

- **Window tabs.** Tabs along the bottom of the main window, drawn like the game's own: Cards, Options, Restore and Share switch what the main window shows, and Arsenal, SpellPad, Audit and Guide open and close their windows. A tab's name turns gold while its window is open. In Options > General > Windows, `Tabs` puts them below the window, down its left side as icon tabs (Audit, the Arsenal and the SpellPad move out of their way) or turns them off, and `Tab look` picks icons only or icons and names. The Workshop buttons, the Options gear and the Tools menu still work as before.
- **Finishing touches in the setup guide.** Three optional steps at the end pick the tabs, the window style and what happens in combat (`Close main window in combat`, `Hide SpellPad in combat`, `Always show SpellPad`). Each choice shows at once; `Skip Step` puts back what the step changed.

## Changes

- **The setup guide shows your progress.** A gold line shows how far along you are, and a `Your Setup` column lists every step with your answer; click a step you've done to go back to it. It folds away when the screen is too narrow for it. Every step has a `Skip Step` link and a grey line saying where to find that setting later in Options. Horizontal and Vertical are now picture tiles.
- **Sounds.** Windows play the game's menu sounds when they open and close, and buttons, chips, tiles and checkboxes click, the same everywhere.

## Known issues

- A left-click on the minimap button plays two sounds at once.
- An outfit card points at the outfit's place in your outfit list, so deleting or reordering outfits makes the card put on a different one. The game's own `/outfit` command works the same way.
- With Num Lock on, Windows lets go of Shift before it sends a numpad digit or the decimal key, so `[mod:shift]` is never true on those keys. Such a card shows an orange note in its key tooltip. Turn Num Lock off, or use Ctrl or Alt, which work either way. The Num Lock card also switches Windows' Num Lock.
- Importing a string into a numpad profile still warns about the string's own key conflicts, although the import gives every card a numpad key.
- Forever has no mounts or dual specialization yet, so the Mounted context and the two Class Specializations entries are untested there.

# SpellPad Studio 1.6.5

Chat commands to show and hide the SpellPad, as asked for in the CurseForge comments.

## New

- **Show and hide commands.** `/spellpad show`, `/spellpad hide` and `/spellpad toggle` show or hide the SpellPad (`/sps` works too). Plain `/spellpad` still opens and closes the main window. The game doesn't allow showing or hiding the SpellPad in combat.
- **The setup guide shows what the SpellPad button does.** A new last step lets you show and hide the SpellPad with a copy of the Workshop's SpellPad button, while the real one glows. In step 2, Show SpellPad now turns into Hide SpellPad.

## Changes

- **A SpellPad you hide stays hidden.** With `Always show SpellPad` on, it used to come back after every loading screen, and after each fight with `Hide SpellPad in combat` on. Now it stays hidden until you show it again, log in or reload.
- `/spellpad toggle` used to open or close the main window; use `/spellpad` for that.

## Known issues

- An outfit card points at the outfit's place in your outfit list, so deleting or reordering outfits makes the card put on a different one. The game's own `/outfit` command works the same way.
- With Num Lock on, Windows lets go of Shift before it sends a numpad digit or the decimal key, so `[mod:shift]` is never true on those keys. Such a card shows an orange note in its key tooltip. Turn Num Lock off, or use Ctrl or Alt, which work either way. The Num Lock card also switches Windows' Num Lock.
- Importing a string into a numpad profile still warns about the string's own key conflicts, although the import gives every card a numpad key.
- Forever has no mounts or dual specialization yet, so the Mounted context and the two Class Specializations entries are untested there.

# SpellPad Studio 1.6.4

A pad layout for MMO mice, and numpad cards in the order you would expect. Tested on WoW Forever.

## New

- **MMO Mouse layout.** Options > SpellPad > Pad and the first step of the setup guide have a new `MMO Mouse` tile. Every page then shows 12 cards drawn 3 rows by 4 columns and numbered down each column (1 2 3 on the left, then 4 5 6, 7 8 9 and 10 11 12), the way the side buttons of an MMO mouse are. The cards stay 1 to 12 in the main window and keep their keys. On this layout the keys 0, `-` and `=` show as 10, 11 and 12 on the SpellPad and the card key caps, like the numbers printed on the mouse; the key cap tooltip still names the real key. Pick any size tile to draw the pad in rows again. Exported profiles keep the layout.

## Changes

- **Numpad cards follow the numpad.** Cards 1 to 9 are Numpad 1 to 9 and card 10 is Numpad 0, then `/`, `*`, `-`, `+`, Enter, the decimal key and Num Lock (cards 11 to 17). Numpad pages you already have are put in this order the first time you log in, after a snapshot: every macro stays on its key, so nothing runs differently. Snapshots and import strings from 1.6.3 are sorted the same way when they are used.
- **The pad size tiles sit in rows of four** in Options and the setup guide, and the direction buttons read just `Horizontal` and `Vertical`.

## Known issues

- An outfit card points at the outfit's place in your outfit list, so deleting or reordering outfits makes the card put on a different one. The game's own `/outfit` command works the same way.
- With Num Lock on, Windows lets go of Shift before it sends a numpad digit or the decimal key, so `[mod:shift]` is never true on those keys. Such a card shows an orange note in its key tooltip. Turn Num Lock off, or use Ctrl or Alt, which work either way. The Num Lock card also switches Windows' Num Lock.
- Importing a string into a numpad profile still warns about the string's own key conflicts, although the import gives every card a numpad key.
- Forever has no mounts or dual specialization yet, so the Mounted context and the two Class Specializations entries are untested there.

# SpellPad Studio 1.6.3

Your keyboard's numpad can be the keypad, transmog outfits go on cards, and addon key bindings get their own place in the Arsenal. Tested on Retail and WoW Forever.

## New

- **Your numpad as the keypad.** No keypad software needed: pick the new `Numpad` tile in Options > SpellPad > Pad, or in the first step of the setup guide. Every page then uses the 17 numpad keys (Num Lock, `/`, `*`, `-`, `+`, Enter, the digits and the decimal key) with no prefix, and the SpellPad and the card picker take the numpad's shape, with `+` and Enter two rows tall and `0` two columns wide. The confirm says how many pages change and takes a snapshot first. With `Add a page with the game's numpad keys` ticked (the default), a page 'Numpad Game Keys' keeps the game's own numpad bindings, such as Jump and Toggle Autorun, as cards. While the numpad is on, prefix keys are off; pick a grid size in Options > SpellPad to go back, and your old prefix returns.
- **Transmog outfits on cards.** Drag an outfit, for example from Plumber's outfit list, onto a card or a SpellPad button. The card gets `/outfit !N` with the outfit's icon and name, and the SpellPad shows the outfit change cooldown. Plumber's `Show Currently Equipped Gear` entry becomes `/outfit`, which puts your equipped gear back on. Easy Macros > Advanced in the Arsenal has a new Outfits group with every outfit.
- **Plumber's Outfit Collection on the SpellPad.** A card holding Plumber's outfit macro (`/click PLMR_OUTFIT`) now shows Plumber's clothing icon on the card and the SpellPad instead of a question mark, and is named Outfit Collection. The macro is also in the Arsenal under Plumber, so you can put it on a card without making it in the Macros window first.
- **Addons in the Arsenal.** The Easy Macros tab has a new `Addons` category with the key bindings of your other addons, each under its addon's name. `Game Keys` now lists only the game's own bindings.

## Fixes

- **Clear Current Transmogrifications.** `/cast Clear Current Transmogrifications` is no longer marked as an unknown spell, shows its icon instead of a question mark, and runs from its key and the SpellPad.

## Known issues

- An outfit card points at the outfit's place in your outfit list, so deleting or reordering outfits makes the card put on a different one. The game's own `/outfit` command works the same way.
- With Num Lock on, Windows lets go of Shift before it sends a numpad digit or the decimal key, so `[mod:shift]` is never true on those keys. Such a card shows an orange note in its key tooltip. Turn Num Lock off, or use Ctrl or Alt, which work either way. The Num Lock card also switches Windows' Num Lock.
- Importing a string into a numpad profile still warns about the string's own key conflicts, although the import gives every card a numpad key.
- Forever has no mounts or dual specialization yet, so the Mounted context and the two Class Specializations entries are untested there.

# SpellPad Studio 1.6.2

One fix for profession cards.

## Fixes

- **Profession cards show the right icon.** A card such as `/cast Cooking` or `/cast Enchanting` could show a purple gem on the SpellPad and the card, because the game answered the name with a different spell. Profession spells (Cooking, Enchanting, Disenchant, Fishing, Bait and Tackle and the rest) now take their icon and cooldown from the game's own profession list. `/sps pad` lists the profession spells it found.

# SpellPad Studio 1.6.1

Two fixes for WoW Forever and Retail, found with an error log addon.

## New

- **The spellbook knows what is on your SpellPad.** A spell that a SpellPad card casts no longer gets the spellbook's pulsing gold "not on your action bars" border. Ranks count exactly: `/cast Arcane Intellect` covers your highest rank, `/cast Arcane Intellect(Rank 1)` covers Rank 1 only. The spellbook tooltip line about action bars stays. `/sps ranks` shows whether this works on your client.

## Fixes

- **No more "Interface action failed" in combat from item cards.** The game does not let addons check an item's range during combat, and the SpellPad asked every moment for every card that holds an item. Item cards now skip the range check in combat, so they get no out-of-range red or badge during a fight. Spell cards are not affected.

# SpellPad Studio 1.6.0

Page folders get easier to grow and easier to read, the setup guide now sets up page buttons, and a full code audit fixed a long list of small bugs. Tested on Retail and WoW Forever.

## New

- **Page buttons in the setup guide.** The guide's finish screen has a new `Set Up Page Buttons...` offer. Click a spot on the guide's pad, or press the button on your keypad, to choose your Forward button, then your Backward button. They get the `!PAGE Forward` and `!PAGE Backward` cards and show their arrow icons on the pad. `Change Forward Button` and `Change Backward Button` let you pick a different spot. A plus then adds a second page, which gets both cards too. Only blank cards are used, and a snapshot is taken first. While this screen is open, pressing a page key only reports to the guide and does not change the page.
- **The SpellPad shows the game's own tooltip** for plain spell and item cards that have a `#showtooltip` line.

- **New pages join your folder.** The `+` next to Pages now puts the new page at the end of the folder you are in (or the Default folder) and copies that folder's `!PAGE Forward` and `!PAGE Backward` cards onto it, with their keys, so the new page can step through the folder right away. Turn it off for all pages in Options > General > Behavior (`New pages join their folder`), or for one folder in Page Options (`New pages join this folder`). The setting travels with exported pages and profiles. The `+` tooltip says where the page will go.
- **The active folder is marked.** The folder of the page you are on gets a faint wash in its color behind its header and pages in the Pages list.
- **Click a folder header to go to its first page.** It works on every group header (folders, Default, Context pages, Skipped) and does nothing when you are already inside that group.
- **Toggle Run / Walk and Toggle Auto Run** in Easy Macros > Advanced > Movement & Interaction. They run from a key; clicking them on the SpellPad does nothing, and the tooltip says so.
- **Game Keys in the Arsenal.** A new Game Keys chip on the Easy Macros tab lists the game's own key actions (open the spellbook, the map, your bags, target commands, raid markers and more) under the headings of the Key Bindings screen. A card holds `!BIND ACTION`, so its key runs that action. Each one has an icon, and bindings that belong to an installed addon use that addon's icon when it has one. Cards with these actions name themselves. Movement, turning, jump, camera, action bar and debug bindings are left out on purpose. These cards run from their key only; clicking them on the SpellPad does nothing. `/sps binds` shows what the game offers on your client.

## Fixes

- **Pages and keys.** Changing a page's context or folder no longer makes the keys run the wrong page's macros until the next Save & Apply. Switching profiles no longer carries the old profile's fallback page over. Page changes by hand, `+`, Copy Page and Delete Page are refused in combat, like the other page changes. Deleting a page now renumbers `!PAGE` cards, and restoring a snapshot brings back the context rules and folder settings that went with it.
- **Cast on key press.** Card keys and SpellPad buttons now fire on the press even when the game's cast-on-key-down option is off.
- **SpellPad and keys agree.** A SpellPad click now runs the macro that was last applied, the same as the key, instead of an edit that is not applied yet.
- **Undo.** Change Icon, Change Name and Reset Icon take a snapshot and can be undone, and Undo now brings back a card's icon and name as well as its text.
- **Keyboard safety.** The main window re-arms keyboard pass-through when it opens, and SpellPad Builder and the Arsenal no longer build their windows for the first time in combat.
- **Smaller fixes.** Prefix listening only accepts Alt, Ctrl and Shift; imports drop `BUTTON1` and `BUTTON2` keys and cut names on whole letters; export refuses profiles of more than 250 pages instead of writing a string that cannot be imported; Window scale arrows now apply; and a number of small display and wording problems.

## Changes

- A page made with `+` no longer stores the name `Page N`, so it always shows its current number. Two pages can no longer both read `Page 5` after pages are moved. Stored names that are only `Page <number>` are cleared on load; a page you renamed to something else keeps its name.

## Known issues

- Forever has no mounts or dual specialization yet, so the Mounted context and the two Class Specializations entries are untested there.

# SpellPad Studio 1.5.1

Verified on WoW Forever's launch build, and a few fixes found while checking it.

## Fixes

- **Import Action Bars on Forever.** With some action bar addons loaded, Forever reports every side and bottom bar's buttons as slots 1 to 12, so the import copied your main bar into each of them. The import now uses each bar's known slot range, and the `/sps bars` report shows the right slots.
- **Question marks on conjured items.** A card such as `/use Conjured Water` showed a question mark whenever none were in your bags. The addon now remembers the names of the items on your action bars and the items the bar import reads, and on Forever it also knows the Classic-era conjured food and water, mana gems, healthstones, soulstones, spellstones and firestones, so their real icons show (dimmed on the SpellPad while you have none).

## Changes

- The Joke emote and the Role Check group command are gone: neither command exists on either client.
- `/sps retail` also lists the classes the addon has templates for when the client doesn't report one (Forever leaves Druid out of its own class list).
- The key list in `/sps combat` no longer says "not applied yet" for `!PAGE` and `!BIND` cards, which have no live macro by design.

## Known issues

- Forever has no mounts or dual specialization yet, so the Mounted and Flying page contexts and the two Class Specializations entries are untested there.

# SpellPad Studio 1.5.0

The SpellPad can now tell a button's state without color, and its icon colors can be adjusted for color vision.

## New

- **Options > Color Aids.** A new tab next to Look. Everything on it is off by default, and every example is a small live button that cycles between the normal look and the effect, so you can see what a box does before you tick it.
- **State badges.** Three boxes put a small badge in the corner of a SpellPad button: an arrow when its spell is out of range, a droplet when you lack the mana, and a crossed circle (with the icon turned gray) when it can't be used. The red, blue and gray tints still work and stay on top; the badge is the second signal for players who can't rely on color. They also work in combat.
- **Icon color mode.** Off, Grayscale, or Mute Red, Green or Blue with a strength slider. It changes how every SpellPad icon is drawn. This is a contrast aid, not a color-blindness correction: WoW doesn't let an addon remix color channels, so it can only turn one channel down or remove color.
- **State colors.** The tint of the out-of-range, no-mana and unusable states can be set with the game's color picker or a hex code, with a Reset button each. The Red-Green Friendly and Blue-Yellow Friendly presets now set them too (yellow against blue for red-green, red against pink for blue-yellow). They are not tested on real color vision differences, so the badges are the dependable aid.

## Changes

- The out-of-range badge and the red tint are independent: you can have the badge without the red tint. The same goes for the no-mana and unusable states and "Dim unusable buttons".
- A preset you applied before now reads "Custom" until you apply it again, because presets cover three more colors.
- The `!PAGE` navigation buttons (Next Page, Previous Page, a page number) are never grayed, tinted or badged as unusable on the SpellPad.
- Items you create yourself (a mage's Conjured Mana Bun, a warlock's Healthstone, and others once the game has seen them) now show their real icon on cards and the SpellPad even when none is in your bags, instead of a question mark. On the SpellPad a consumable you have none of is dimmed, and its count reads 0.
- **Single-Button Assistant in the Arsenal (Retail).** It is listed first under General on the Spells tab, so you can put it on a card or SpellPad button with a click or a drag. Import Action Bars now imports an action bar slot that holds it, instead of skipping it.

## Known issues

- Forever: not tested there yet; it will be checked at Forever's launch.

# SpellPad Studio 1.4.5 (beta)

Pages can now live in folders, and a folder can switch by itself when its context starts.

## New

- **Page folders.** A folder is a named set of pages. In Page Options, "Page folder" puts the page in a folder (Default, a folder you have made, or None to skip it) or makes a new one. The Pages list always shows its folders as headers, with the page count and, if the folder has a context, its icon. Pages in a folder get a thin gold bar on their left edge.
- **`!PAGE Forward` and `!PAGE Backward` stay inside the folder** of the page you are on, and wrap around at the ends. Pages set to None are skipped. Pages that have a context of their own step through the pages that share that context.
- **A folder can have a context.** When it starts (you mount, enter a dungeon, the fight begins) the folder's first page is shown, and while it holds, Forward and Backward move inside it without snapping back. Choose the context in Page Options (it then applies to the whole folder) or right-click the folder's header in the Pages list: the menu has Rename Folder and the same context list, one click each. A folder with the context In Combat only ever shows its first page, because pages can't change during a fight.
- **Drag pages between folders.** Drag a page in the Pages list: drop it between two pages of a folder to join it at that spot, on a folder's header (or just under its last page) to be its first (or last) page, on the Default header to leave the folder, on the Skipped header to skip it. The ghost reads, for example, "Heal to Mounted, position 3". Moves the page can't make (a page with a context of its own onto Default) turn the ghost grey and do nothing.
- **Pages with a context of their own group together.** Pages that share the same context sit side by side under "Context pages". The first time you change a folder or a context, the whole list is tidied this way, after a snapshot (Restore can undo it) and with a chat line saying so; `!PAGE n` cards follow their pages.

## Changes

- **Context rules now belong to the profile.** Before, a character's context rules were shared by every profile it used, so a new profile showed the context icons of the page numbers in your old one. Rules are now stored per character, specialization and profile; a new profile starts with none. If you used more than one profile, only the profile in use when you first load this version keeps your existing rules.
- **Flying and Swimming win over Mounted.** On a flying mount both Mounted and Flying are true, and the page with the lowest number used to win, so a Mounted page ahead of your Flying page stayed on screen after lift-off. The more specific context now wins; other pairs of contexts still go to the lower page. "Enable context override" still beats everything.

## Known issues

- Forever: these changes haven't been re-tested there since Forever's beta went offline. They will be checked again at Forever's launch.

# SpellPad Studio 1.4.0

Most things now take two clicks. Ready-made macros, your game macros and the new import tools live in one place, and the footer has a Tools menu.

## New

- **The Arsenal has four tabs: Spells, Items, Easy Macros and My Macros.** Easy Macros replaces the old Easy Macros menus (Class, Group & Raid, Emotes, Advanced) with one searchable list, in categories: Class, Group & Raid, Emotes, Advanced, Travel, Interface. Search looks through every category. My Macros lists the macros saved in the game's own Macros window. On both tabs a click puts the macro on the selected card, and you can drag one onto any card or SpellPad button. The card is left waiting for Save & Apply, and a snapshot is taken first.
- **A + button on every empty card.** It selects the card and opens the Arsenal on the Easy Macros tab.
- **A Tools menu in the footer** next to Save & Apply: Audit, Restore, Import / Export, Import Game Macros, Import Action Bars and the Setup Guide.
- **Import Game Macros.** A picker shows your macros as icons, six to a row like the game's own Macros window, with General and Character tabs. Hover one to read its text, click the ones you want (or Select All) and press Import: they are copied onto new pages, named after each macro. Nothing is replaced: you see the Import Preview first.
- **Import Action Bars.** A picker shows your action bars as ghost rows, Action Bar 1 first. Hover a slot to see what it holds, click the bars you want (or Select All) and press Import: they are copied onto new pages, slot for slot, so button 5 of a bar becomes card 5. Flyouts, the Single-Button Assistant and the stance and vehicle bars are skipped, and the preview says how many. `/sps bars` shows what the import would write.
- **Offers when you start.** On a page with no macros the footer offers the Setup Guide and, when the game has something to bring over, the two imports. The Setup Guide's finish screen offers them too. Nothing is shown when there is nothing to import.
- **The unapplied-edits marker is a flashing circle** (Pages list and footer), like the Save & Apply glow.
- **Click "N changes not applied" in the footer** to see which cards, then click one to go to it.
- **Context icons in the Pages list.** A page that switches by itself shows a small icon for its context (a sword for In Combat, a horse for Mounted, and so on). The icon is dimmed while contextual page switching is off.
- **Next Page and Previous Page cards.** `!PAGE Forward` goes to the next page in the Pages list and `!PAGE Backward` to the one before; the ends wrap around. They keep working when pages are reordered. Insert them from the Builder button's right-click menu or from Easy Macros > Advanced > Page Navigation; they show the spellbook's page-turn arrows.
- The Pages list packs its icons against the scroll bar: the context icon (with a thin grey border) in a fixed column at the far right, the main-page star to its left, and the unapplied-edits circle in the star's spot (or left of the star on the main page). Page names run as far as the icons allow.
- **Edit in Builder** in the SpellPad's right-click menu opens SpellPad Builder for that button's card. It works with the main window closed.
- **Window style and Colors presets are now clickable tiles and chips** instead of drop-down lists: one click from Options.
- **The Arsenal button is a pin.** Click it and the Arsenal stays open and comes back after Audit or SpellPad Builder closes.

## Changes

- **"Spell Browser" is now the Arsenal.** The sidebar heading "Actions" is now "Workshop", and the separate Easy Macros sidebar button is gone: use the Arsenal or the + on an empty card.
- **An Easy Macros insert no longer applies at once.** Like typing, the Arsenal and SpellPad Builder, it leaves the card waiting for Save & Apply.
- **SpellPad Builder no longer moves the Arsenal.** The Arsenal always sits at the left of the main window.
- The footer hint on an empty page reads "No macros on this page yet."

## Known issues

- Forever: these changes haven't been re-tested there since Forever's beta went offline. They will be checked again at Forever's launch.

# SpellPad Studio 1.3.0

## New

- **A glow when the page or profile changes.** The SpellPad's background flashes gold behind the buttons when the active page or the profile changes: a page tab click, a `!PAGE` key, a context rule or a profile switch. It works in combat, follows the backdrop opacity, and can be turned off in Options > SpellPad ("Glow on page or profile change").
- **A Colors tab in Options.** Choose the SpellPad's fill, line, background flash (the glow above) and button flash (what a pressed key does to its button and card). Click a swatch to use the game's color picker, or type a hex code. Presets include High Contrast and two color-blind friendly sets (red-green and blue-yellow), which also keep the two flashes easy to tell apart. "Flash Background" and "Flash Buttons" show each color once.
- **Thick window border (Retail).** Every window style can be drawn inside the thick metal frame the game uses for its own dialog windows, such as the Game Menu. It is off by default; turn it on in Options > General > Windows. Forever keeps its own bronze frame and doesn't show the option.
- **Flash button on key press.** The SpellPad button that lights when you press its key now has its own switch in Options > SpellPad. Cards in the main window still flash.
- **Drag a card onto the SpellPad to swap it** with the button under the cursor. Both buttons flash when the swap is done. When the drag turns grey (you left the card list), the list scrolls so the card you are holding is at the top.
- **Toggle Housing Dashboard and Toggle Adventure Guide (Retail)** are in Easy Macros > Advanced > Interface. They work from a key and from the SpellPad.
- **Cards name themselves.** A card without a name now shows what it holds: an Easy Macros entry shows the entry's name ("Toggle Spellbook"), and a one-line spell or item macro shows the spell or item ("Frostbolt"). The name is grey, and its tooltip says it was applied automatically. A name you type is white and always wins.
- **Prefix modes.** Options > General > Key Prefix chooses between **Per Page** (each page has its own prefix, new pages start with no keys: how it always worked) and **Global** (one prefix for every page: setting it changes all pages, and new pages start with it). Right-click the Prefix key cap above the cards, or the prefix box in Page Options, to remove the prefix: the cards of that page (every page in Global mode) lose their keys, after a snapshot, so Restore can bring them back. The first time you finish the setup guide, Global is turned on with the prefix you set up.
- **A new addon icon**: the gold key on its pad, in a frame that is bronze on one side and metal on the other. It shows in the AddOn list, the addon compartment and broker bars, and a round version without a frame sits on the minimap button.
- **A main page.** Tick "Main page" in Page Options to make that page your home page (one per profile). It is marked with a star in the Pages list. SpellPad returns to it when you close the main window, when a context ends (you dismount, leave the water, the fight is over), at login and when you switch profiles. A context page that applies at that moment still wins. A page you picked by hand or with a `!PAGE` key stays until one of those happens.
- **Three more page contexts:** Flying, Swimming and Resting (town or inn), chosen with Select Context in Page Options. Swimming waits a second before it counts, so wading at the water's edge doesn't flip pages; Flying waits a third of a second. Like every context except In Combat, they switch pages out of combat only.
- **A key binding to show or hide the SpellPad.** Key Bindings > AddOns > "SpellPad Studio: Show / Hide SpellPad". It is a plain toggle (the "Always show SpellPad" setting is not changed) and does nothing in combat. The pad, and the minimap right-click that shows it, bring it back where it was.

## Changes

- **The Spell Browser opens to the left of the main window**, level with its top edge, so you can see your cards while you pick spells. Audit and the Spell Browser share that spot and replace each other. The Spell Browser no longer closes Options, Profiles and the other windows, and they no longer close it. With SpellPad Builder open, the browser still sits against the Builder.
- **The SpellPad docks at the lower left of the main window** (it used to dock at the upper left), so it sits under the Spell Browser. A pad you moved by hand, or locked, stays where you put it.
- **Mage teleports and portals are listed by city** (teleport, then portal), newest city first starting with Silvermoon City, and the original capitals last.
- The key press flash on SpellPad buttons and cards is shorter (0.35 s), the same length as the new glow.

## Fixes

- **Summon Random Favorite Mount works on Retail.** A card with `/cast Summon Random Favorite Mount` (what dropping the journal's random favorite button gives you) now summons a mount from a key and from the SpellPad. The card text stays as you see it; only the macro the game runs is changed behind the scenes. A card with `/run C_MountJournal.SummonByID(0)` shows the mount's icon too.

- **The "Specific Stance / Form" page rule matched the wrong form on Retail.** The rule saved the form's position on the shapeshift bar but compared it with the game's form ID, so a druid's Cat Form rule could switch the page in the wrong form. It now compares the bar position.

## Known issues

- Forever: these changes haven't been re-tested there since Forever's beta went offline. They will be checked again at Forever's launch.

# SpellPad Studio 1.2.1

This is the first release that runs on **Retail (Midnight)** as well as **WoW Forever**. One download works on both.

## New

- **Retail (Midnight) support.** Tested on Midnight 12.1.5. On Retail the main window reads "SpellPad Studio Midnight". Your buttons and keys work in combat, and the SpellPad's cooldowns, charges and range keep working under Midnight's new combat rules.
- **Drop a mount on a card or a SpellPad button** (Retail). Drag a mount from the Collections journal, or the Summon Random Favorite Mount button, onto a card or SpellPad button and it becomes `/cast <Mount Name>` with the mount's icon.
- **Swap two cards by dragging.** Drop a card on the middle of another card and the two swap their macro, icon and name. The target glows gold while you hover. Dropping near the top or bottom edge of a card still moves it to that spot, as before. A snapshot is taken first, and the keys stay with their positions.
- **Class macros for all 13 Retail classes**, including new sets for Death Knight, Demon Hunter, Monk and Evoker, with Retail spell IDs.
- **More travel macros for mages** (Retail): 19 more teleports and portals, plus Silvermoon City.
- **Spellbook, Talents and Achievements entries** in the Interface menu on Retail. They work from a key and from a SpellPad click.
- **Reports for bug hunting:** `/sps retail` (a Retail compatibility report), `/sps combat` and `/sps cursor` (what the cursor is holding). Copy the text into a comment or issue if something looks wrong.

## Changes

- **The setup guide remembers Horizontal / Vertical.** Pages you add later follow the choice you made in the guide. Existing pages keep their look.
- **Dismount / Leave Vehicle** has its own icon. A card whose only lines are `/dismount` or `/leavevehicle` shows the vehicle exit icon.
- **Fewer false "unknown command" warnings.** The macro checker now reads the commands and emotes the game itself lists, so emotes and commands like `/usetalents` are no longer flagged.
- **Spell proc glow and `/equipset` icons** (Retail): a proc lights the SpellPad button, and an `/equipset` card shows the set's own icon.
- **Menus fit each client.** On Retail the Consumables and Raid Prep menus, `/joke`, `/rolecheck` and the Primary / Secondary Specialization entries are hidden, because they don't exist or don't apply there. Forever keeps them.
- The window frame is trimmed to sit correctly on Retail, and `/sps help` lists the report words on short lines.

## Known issues

- On Retail, in combat, a charge spell that still has a charge left doesn't show its recharge ring.
- Forever: this release hasn't been re-tested there since Forever's beta went offline. It will be checked again at Forever's launch.
- The Class Specializations entries (`/usetalents`) do nothing until dual specialization exists on Forever.
- The "Toggle Legacy Menu" preset may not open the Legacy panel on Forever.
- Two characters with the same first name on the same realm share one set of per-character settings.

# SpellPad Studio 1.2.0 (WoW Forever)

## New

- **Setup guide.** A short, hands-on guide that opens by itself the first time you install the addon (never for existing users). It walks you through five steps: pick how many buttons your device has, tell your device software which key each button sends (click paths for Elgato Stream Deck and Corsair iCUE, plus generic wording for other apps), press a button to prove it works, put a spell on card 1, and press the button to cast it. Reopen it any time with `/sps setup`, from Options > General > Getting Started, from the game's Settings > AddOns page, or from the hint on an empty page.
- **"Nothing happening?" button check.** In the guide, it listens to what a physical button really sends (including Shift, Ctrl and Alt) and offers a one-click fix, such as switching a page to the right prefix.
- **Drag pages to reorder them** in the Pages list. `!PAGE` cards follow the move (can be turned off in Options > General), page keys, shapes and context rules travel with the page, and a snapshot is taken first. Double-click a page to rename it.
- **Hover a page** to see its number, which is what `!PAGE n` uses.
- **Shift-click a lower rank in the spellbook** and the card gets that rank, for example `/cast Frostbolt(Rank 1)`. Your best rank stays the plain name.
- **Right-click the profile selector** in the main window to open the Profiles window directly.
- **More Advanced menu entries** (formerly Power User): Interface, Class Specializations, target, movement and interaction commands, with icons.
- Icons for the Advanced, Travel, Consumables, crowd control, party and broadcaster menus. An `/equipset` card shows the set's own icon.

## Changes

- **Empty cards are small and calm.** A blank card is a compact ghost with a dashed outline and a dim key cap; it opens when you select it, drop something on it or open it in the Builder. Empty cards can't be dragged by accident.
- The card right-click menu is regrouped into **Copy and Move** and **Shift** submenus.
- Empty SpellPad buttons no longer show the red question mark; they are a quiet dark square (with the key shown faintly when "Show keys" is on). The key and stack count on SpellPad buttons are easier to read.
- The main window, sidebar, cards, Options, Page Options and Profiles windows have a new look: inset panels, thin scroll bars, a card header with key cap and problem badge, a footer bar showing how many changes are not applied, a profile dropdown in the sidebar, and Options split into General, Editor, SpellPad and Data tabs.
- **SpellPad Builder** and the Spell Browser use new Any / Yes / No chips, list panels and search boxes. The old separate Condition builder and Castsequence windows are gone (the Builder replaces them).
- The Spell Browser on its own now replaces the selected card when you click an entry, and you can drag entries onto cards, SpellPad buttons or action bars.
- Page Options shows labelled fields, and you set the page prefix by clicking the box and pressing the keys. You can also click the "Prefix" chip in the main window.
- New profiles start with an **ALT- prefix** (ALT-1 to ALT-=), 15 cards and no starter macros. ALT-F4 is never bound; that card gets another key.
- "Save as game macro", "Copy from profile" and several other cards and menus were reworded for consistency.
- Cooldown numbers, key labels and several SpellPad options can be switched in Options > SpellPad.
- Ctrl+Z also works while Shift is held.

## Fixes

- **Shift-clicking a spell in the game's spellbook did nothing.** Fixed.
- **Dropping a game macro onto a card** now copies the macro's text instead of writing a `/click` line that did nothing.
- **Re-binding a card's key** (right-click the key cap) now keeps the Shift, Ctrl and Alt your keypad sends, instead of dropping them. It also has safety exits: a click, combat, a page change or 30 seconds without a key press cancel it, so your movement keys can't get stuck.
- SpellPad Builder no longer causes an "Interface action failed" message when used in combat.
- Adding, copying or importing a page now stays on that page when automatic page switching is on.
- Switching to the "In Combat" page at the start of a fight, and back afterwards, works again.
- The unapplied-changes marker is reliable on every page, and switching pages no longer applies your pending edits behind your back.
- Clear Card now redraws at once and takes a single snapshot.
- Deleting a page keeps context rules and page snapshots pointing at the right pages.
- A spell dropped on a card whose name can't be read is refused instead of writing a number into the macro.
- The Audit flags a card on ALT-F4.
- Profile switches now refresh every part of the window.
- Hide empty buttons now treats icon-only cards as in use and whitespace-only macros as empty.
- Macro boxes scroll back to the top when their text changes behind your back.
- Page names, card names and macros containing `|` display correctly in more places.
- A spell name picked from autocomplete no longer triggers the card's save twice.
- The template icon lookup no longer re-scans every 30 seconds.
- Minimap, data broker, addon compartment and `/sps` all open the window the same safe way and refuse the first build in combat.
- Many smaller internal fixes and clean-ups. The code was reviewed and simplified throughout (no behaviour change intended beyond the notes above).

## Known issues

- The Class Specializations entries (`/usetalents`) do nothing until dual specialization exists on Forever.
- The "Toggle Legacy Menu" preset may not open the Legacy panel on Forever.
- Two characters with the same first name on the same realm share one set of per-character settings.
