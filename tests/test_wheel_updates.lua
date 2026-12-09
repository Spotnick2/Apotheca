-- #142: the Mage Scrolls wheel's secure slots are rewritten only when what
-- they hold changes. Every full bar update calls SetContents, for every
-- class: a non-mage's always-empty wheel, or a mage's unchanged one, writes
-- no attribute, anchor or size again. A count change only repaints. A new
-- order, debug mode, or the wheel emptying rewrites them, and emptying
-- still disarms every slot, closes the ring and drops its Escape binding.
-- #140: /apo status reports the wheel by its own state, not "no item in
-- bags" (its button never holds an item).

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

local DAGGER = 900001
WoW.itemClass[DAGGER] = { 2, 15, "Daggers" }
WoW.class, WoW.level, WoW.lfgRoles = "WARRIOR", 60, { damage = true }
WoW.equipped = { [16] = DAGGER }
WoW.AddItem(0, 1, 13446, 5, "Major Healing Potion")
H.loadAddon()

local W = Apotheca.Wheel
local slots, screen, ring = W.slots, W.screen, W.ring
local btn = Apotheca.buttons.magescrolls

-- Count every secure write and layout call on the slots and the header.
local writes = 0
local function count(f, method)
    local orig = f[method]
    f[method] = function(self, ...) writes = writes + 1 ; return orig(self, ...) end
end
for _, f in ipairs(slots) do
    for _, m in ipairs({ "SetAttribute", "SetPoint", "ClearAllPoints", "Show", "Hide" }) do count(f, m) end
end
count(screen, "SetAttribute")
local function updates(n) writes = 0 ; for _ = 1, n do Apotheca.UpdateAllButtons() end return writes end

------------------------------------------------------------
-- A non-mage: the wheel stays empty
------------------------------------------------------------
Apotheca.UpdateAllButtons()                            -- initialised
check(not btn:IsShown(), "a warrior has no Mage Scrolls button")
eq(updates(5), 0, "five full updates on a non-mage: no slot or header write")
writes = 0
WoW.fire("BAG_UPDATE_DELAYED")
WoW.step(0.2)
eq(writes, 0, "nor a bag event's update")

------------------------------------------------------------
-- A mage: populated, unchanged, count-only, reordered
------------------------------------------------------------
local CHILL, RAT, EVO = 275067, 275069, 213564
WoW.class, WoW.lfgRoles = "MAGE", nil
WoW.AddItem(1, 1, CHILL, 3, "Scroll of Imbue Chillknife")
WoW.AddItem(1, 2, EVO, 4, "Scroll of Minor Evocation")
check(updates(1) > 0, "the wheel filling: its slots are written")
check(btn:IsShown(), "a mage gets the button")
eq(screen:GetAttribute("count"), 2, "two scrolls on the wheel")
eq(slots[1]:GetAttribute("item"), "item:" .. CHILL, "slot 1: Chillknife")
eq(slots[1]:GetAttribute("target-slot"), 16, "on the main hand")
eq(slots[2]:GetAttribute("item"), "item:" .. EVO, "slot 2: Evocation")
eq(updates(3), 0, "unchanged: three updates write nothing")

-- Counts change: repainted only.
WoW.AddItem(1, 2, EVO, 2, "Scroll of Minor Evocation")
eq(updates(1), 0, "a count change writes nothing secure")
eq(tostring(slots[2].countText:GetText()), "2", "but the count shows the new number")
slots[2].icon:SetDesaturated(true)                     -- as RefreshVisuals greys a 0 count
WoW.AddItem(1, 2, EVO, 1, "Scroll of Minor Evocation")
eq(updates(1), 0, "1 left: still nothing secure")
eq(tostring(slots[2].countText:GetText()), "", "a single one shows no number")
check(not slots[2].icon:IsDesaturated(), "and the repaint undoes a stale grey")

-- A familiar scroll comes first by kind: the order changes.
WoW.AddItem(1, 3, RAT, 1, "Scroll of Familiar: Rat")
check(updates(1) > 0, "a new order rewrites the slots")
eq(screen:GetAttribute("count"), 3, "three on the wheel")
eq(slots[1]:GetAttribute("item"), "item:" .. RAT, "slot 1: the familiar")
eq(slots[1]:GetAttribute("target-slot"), nil, "no target for a familiar")
eq(slots[2]:GetAttribute("item"), "item:" .. CHILL, "slot 2: Chillknife")
eq(slots[2]:GetAttribute("target-slot"), 16, "its imbue target moved with it")
eq(slots[3]:GetAttribute("item"), "item:" .. EVO, "slot 3: Evocation")
eq(updates(2), 0, "then unchanged again")

------------------------------------------------------------
-- /apo status
------------------------------------------------------------
local function statusLine()
    WoW.chat = {}
    SlashCmdList["APOTHECA"]("status")
    for _, l in ipairs(WoW.chat) do
        if l:find("Mage Scrolls:", 1, true) then return l end
    end
end
local line = statusLine()
check(line and line:find("3 scrolls on the wheel", 1, true), "status: the scrolls on the wheel: " .. tostring(line))
check(line and line:find("clickable", 1, true), "and armed")
check(line and not line:find("no item in bags", 1, true), "not 'no item in bags'")

-- Debug mode: the slots are disarmed (a rewrite), and status says why.
Apotheca.SetDebug(true)
Apotheca.UpdateAllButtons()
eq(slots[1]:GetAttribute("type"), nil, "debug: slot 1 unarmed")
check(slots[1].icon:IsDesaturated(), "and greyed")
line = statusLine()
check(line and line:find("3 scrolls on the wheel", 1, true) and line:find("debug mode", 1, true),
      "status in debug mode: " .. tostring(line))
eq(updates(2), 0, "debug, unchanged: nothing written")
Apotheca.SetDebug(false)
Apotheca.UpdateAllButtons()
eq(slots[1]:GetAttribute("type"), "item", "debug off: armed again")
check(not slots[1].icon:IsDesaturated(), "and in colour")

------------------------------------------------------------
-- Populated -> empty, with the ring open
------------------------------------------------------------
screen._width, screen._height, screen._left, screen._bottom = 1920, 1080, 0, 0
WoW.cursorX, WoW.cursorY = 960, 540
WoW.click(btn, "LeftButton", true)                     -- the press opens it
check(ring:IsShown(), "the ring is open")
check(WoW.overrideBindings.ESCAPE ~= nil, "with Escape bound to close it")
WoW.bags[1] = {}                                       -- every scroll gone
Apotheca.UpdateAllButtons()
for i = 1, 3 do
    eq(slots[i]:GetAttribute("type"), nil, "emptied: slot " .. i .. " disarmed")
    eq(slots[i]:GetAttribute("item"), nil, "  and holds no item")
    check(not slots[i]:IsShown(), "  and is hidden")
end
eq(slots[2]:GetAttribute("target-slot"), nil, "the imbue target cleared")
eq(screen:GetAttribute("count"), 0, "the wheel counts none")
eq(screen:GetAttribute("enabled"), false, "and its key no longer opens it")
check(not ring:IsShown(), "the open ring is closed")
eq(WoW.overrideBindings.ESCAPE, nil, "and its Escape binding dropped")
eq(updates(3), 0, "empty and unchanged: nothing written")

-- Status, with the wheel empty but the button shown (showEmpty).
ApothecaDB.profiles[ApothecaDB.activeProfile].showEmptyButtons = true
Apotheca.UpdateAllButtons()
check(btn:IsShown(), "Show empty buttons: the empty wheel's button is on the bar")
line = statusLine()
check(line and line:find("(empty)", 1, true) and line:find("no mage scroll in bags", 1, true),
      "status, an empty wheel shown: " .. tostring(line))

-- A scroll back: armed, one on the wheel.
WoW.AddItem(1, 1, CHILL, 3, "Scroll of Imbue Chillknife")
WoW.AddItem(1, 2, EVO, 2, "Scroll of Minor Evocation")
WoW.AddItem(1, 3, RAT, 1, "Scroll of Familiar: Rat")
Apotheca.UpdateAllButtons()
eq(screen:GetAttribute("enabled"), true, "scrolls back: on")
line = statusLine()
check(line and line:find("3 scrolls on the wheel", 1, true) and line:find("clickable", 1, true),
      "status: three, armed: " .. tostring(line))

-- "Enable Apotheca" off (Codex on #158): the inactive update empties the
-- secure wheel but leaves the button's list. Status reads the wheel.
local prof = ApothecaDB.profiles[ApothecaDB.activeProfile]
prof.enabled = false
Apotheca.UpdateAllButtons()
eq(screen:GetAttribute("count"), 0, "the bar off: the secure wheel holds none")
eq(slots[1]:GetAttribute("type"), nil, "and slot 1 is disarmed")
eq(#btn.scrolls, 3, "while the button's list is left in place")
local s, why = W.Status(false, Apotheca._activeKeys and Apotheca._activeKeys.magescrolls)
eq(s, "none on the wheel", "the bar off: none on the wheel")
check(why:find("wheel off", 1, true) and why:find("inactive", 1, true), "reported as off: " .. why)
check(btn:IsShown(), "the button stays shown under the hidden bar, so status lists it")
line = statusLine()
check(line and line:find("none on the wheel", 1, true) and line:find("wheel off", 1, true),
      "/apo status with the bar off: " .. tostring(line))
check(line and not line:find("3 scrolls", 1, true) and not line:find("in bags", 1, true),
      "and no count: the list the bar no longer updates says nothing")
-- The bags change while the bar is off (Codex on #158): still nothing
-- stale about them.
local kept = WoW.bags[1]
WoW.bags[1] = {}
WoW.fire("BAG_UPDATE_DELAYED")
WoW.step(0.2)
eq(#btn.scrolls, 3, "the bar off, scrolls gone: the button's list isn't updated")
line = statusLine()
check(line and line:find("none on the wheel", 1, true) and not line:find("3", 1, true),
      "status doesn't repeat the stale list: " .. tostring(line))
WoW.bags[1] = kept
prof.enabled = true
Apotheca.UpdateAllButtons()
line = statusLine()
check(line and line:find("3 scrolls on the wheel", 1, true) and line:find("clickable", 1, true),
      "back on: three, armed: " .. tostring(line))

-- The wheel switched off on its own (the Mage Scrolls option): the button
-- leaves the bar, so it isn't listed; W.Status still says off.
prof.mageScrolls.enabled = false
Apotheca.UpdateAllButtons()
s, why = W.Status(false, Apotheca._activeKeys and Apotheca._activeKeys.magescrolls)
check(why:find("wheel off", 1, true), "the wheel option off: off, not empty: " .. why)
prof.mageScrolls.enabled = true
Apotheca.UpdateAllButtons()

-- Empty and active, out of W.Status directly.
WoW.bags[1] = {}
Apotheca.UpdateAllButtons()
s, why = W.Status(false, true)
eq(s, "(empty)", "active and empty")
eq(why, "no mage scroll in bags", "reported as empty")

done("test_wheel_updates")
