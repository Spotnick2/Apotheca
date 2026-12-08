-- #135: the main bar's position restore waits for combat's end. A /reload
-- or a world entry in combat fired PLAYER_ENTERING_WORLD, whose restore
-- called ClearAllPoints and SetPoint on ApothecaFrame, the parent of the
-- secure buttons, which the client refuses in lockdown. It now waits for
-- PLAYER_REGEN_ENABLED, and a logout meanwhile keeps the saved spot. Docked
-- in Glass Action Bars, GAB owns the position and nothing is restored.
-- #148: a profession-bar drag combat interrupted, then a logout before
-- combat ends: the spot combat caught it at is saved, never the cursor's,
-- and the last saved spot stands when none was caught.
-- Nothing protected is touched in combat (WoW.strictLockdown).

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

WoW.AddItem(0, 1, 13444, 5, "Major Mana Potion")
-- The profession bar needs an action to show: a Hearthstone and Cooking.
WoW.AddItem(0, 2, 6948, 1, "Hearthstone")
WoW.knownSpells[2550] = true

-- A minimal Glass Action Bars, by its public API (test_glass.lua has the
-- full fake): the bar is undocked until a dock pass hosts it.
local GAB = { PUBLIC_API_VERSION = 1 }
local client
function GAB.RegisterBar(def) client = { def = def }; return true end
function GAB.RequestLayout() end
function GAB.SkinButton() return true end
rawset(_G, "GlassActionBars", GAB)

ApothecaCharDB = { point = "BOTTOMLEFT", x = 400, y = 300 }
H.loadAddon()
Apotheca.UpdateAllButtons()
WoW.strictLockdown = true

local frame = ApothecaFrame
check(frame:IsProtected(), "the bar parents secure buttons, so it is protected")
local function at()
    local p, _, rp, x, y = frame:GetPoint()
    return p == "BOTTOMLEFT" and rp == "BOTTOMLEFT" and x, y
end
local function place(x, y)   -- somewhere else, as the client's own layout might
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", x, y)
end

------------------------------------------------------------
-- #135, undocked
------------------------------------------------------------
eq(at(), 400, "at login: the saved spot")

-- Out of combat, a world entry restores at once.
place(10, 10)
WoW.fire("PLAYER_ENTERING_WORLD", false, true)
eq(at(), 400, "a world entry out of combat: the saved spot at once")

-- In lockdown: no protected write, the restore waits.
place(10, 10)
WoW.enterLockdown()
WoW.fire("PLAYER_ENTERING_WORLD", false, true)
eq(#WoW.blocked, 0, "a world entry in lockdown touches nothing protected")
eq(frame:GetPoint(), "CENTER", "the bar stays where it was")
WoW.leaveCombat()
local x, y = at()
eq(x, 400, "after combat: back at the saved spot")
eq(y, 300, "both coordinates")
eq(ApothecaCharDB.x, 400, "the saved spot is unchanged")

-- A logout before the deferred restore keeps the saved spot, not the
-- frame's (the stub's frame reads 600 / 200 wherever it is).
place(10, 10)
WoW.enterLockdown()
WoW.fire("PLAYER_ENTERING_WORLD", false, true)
WoW.fire("PLAYER_LOGOUT")
eq(ApothecaCharDB.x, 400, "logout while the restore waits: the saved x stands")
eq(ApothecaCharDB.y, 300, "and the saved y")
eq(#WoW.blocked, 0, "nothing protected changed")
WoW.leaveCombat()
eq(at(), 400, "combat over: restored")

-- Once restored, logout saves the bar's position as before.
frame._left, frame._bottom = 410, 310
WoW.fire("PLAYER_LOGOUT")
eq(ApothecaCharDB.x, 410, "an ordinary logout saves where the bar is")
frame._left, frame._bottom = nil, nil
ApothecaCharDB.x, ApothecaCharDB.y = 400, 300

------------------------------------------------------------
-- #135, docked in Glass Action Bars
------------------------------------------------------------
check(client, "the bar is registered with GAB")
local function dockPass()   -- as Dock.lua: out of combat only
    assert(not WoW.combat, "the dock never runs in combat")
    client.def.OnHosted(true)
    frame:ClearAllPoints()
    frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 900, 100)
end
dockPass()
check(Apotheca.DockHosted(), "docked")
WoW.enterLockdown()
WoW.fire("PLAYER_ENTERING_WORLD", false, true)
eq(#WoW.blocked, 0, "docked, a world entry in lockdown touches nothing protected")
WoW.fire("PLAYER_LOGOUT")
eq(ApothecaCharDB.x, 400, "docked, logout keeps the saved spot for undocking")
WoW.leaveCombat()
eq(at(), 900, "after combat the bar stays where GAB put it")

-- Undocked (GAB, out of combat): the saved spot comes back.
client.def.OnHosted(false)
eq(at(), 400, "undocked: the saved spot")

-- A restore pending in combat, then GAB docks it first as combat ends.
place(10, 10)
WoW.enterLockdown()
WoW.fire("PLAYER_ENTERING_WORLD", false, true)
WoW.combat = false
dockPass()
WoW.fire("PLAYER_REGEN_ENABLED")
eq(at(), 900, "docked before the deferred restore: GAB's spot, not overwritten")
client.def.OnHosted(false)
eq(at(), 400, "undocked: the saved spot")
eq(#WoW.blocked, 0, "nothing protected changed in combat")

------------------------------------------------------------
-- #148: the profession bar's drag, a logout before combat ends
------------------------------------------------------------
local U, uanchor = Apotheca.Utility, ApothecaUtilityAnchor
local uframe = U.frame
check(uframe and uframe:IsProtected(), "the profession bar is protected too")
ApothecaDB.profiles[ApothecaDB.activeProfile].utility.enabled = true
U.Refresh()
WoW.step(0.2)
check(uframe:IsShown(), "the profession bar is shown")
local function startUtilDrag()
    uframe._mouseOver, WoW.altDown = true, true
    U.UpdateAnchor()
    check(uanchor:IsShown(), "Alt over the profession bar: the drag anchor")
    uanchor:GetScript("OnDragStart")(uanchor)
    check(uframe._moving and U.dragging, "dragging")
end

ApothecaCharDB.utility = { x = 111, y = 222 }
startUtilDrag()
uframe._left, uframe._bottom = 300, 250              -- where combat catches it
WoW.enterLockdown()
uanchor:GetScript("OnDragStop")(uanchor)             -- mouse up in combat
check(U.dragStopPending, "the stop waits for combat's end")
uframe._left, uframe._bottom = 900, 500              -- it still follows the cursor
WoW.step(0.2)
WoW.fire("PLAYER_LOGOUT")
eq(ApothecaCharDB.utility.x, 300, "logout saves where combat caught it, not the cursor's spot")
eq(ApothecaCharDB.utility.y, 250, "both coordinates")
check(uframe._moving, "no stop in lockdown: the client would refuse it")
eq(#WoW.blocked, 0, "logout touched nothing protected")
WoW.altDown = false
WoW.leaveCombat()
check(not U.dragging and not U.dragStopPending, "combat over: the drag ends")
eq(ApothecaCharDB.utility.x, 300, "at the same spot")

-- No position when combat caught it: the last saved spot stands.
ApothecaCharDB.utility = { x = 111, y = 222 }
startUtilDrag()
uframe._left, uframe._bottom = false, false
WoW.enterLockdown()
uanchor:GetScript("OnDragStop")(uanchor)
uframe._left, uframe._bottom = 900, 500
WoW.fire("PLAYER_LOGOUT")
eq(ApothecaCharDB.utility.x, 111, "nothing caught: logout keeps the saved x")
eq(ApothecaCharDB.utility.y, 222, "and y")
WoW.altDown = false
WoW.leaveCombat()
eq(ApothecaCharDB.utility.x, 111, "and so does the end of combat")

-- No drag: a logout leaves the profession bar's spot alone.
uframe._left, uframe._bottom = 700, 700
WoW.fire("PLAYER_LOGOUT")
eq(ApothecaCharDB.utility.x, 111, "no drag: logout doesn't touch the profession bar's spot")
uframe._left, uframe._bottom, uframe._mouseOver = nil, nil, false
eq(#WoW.blocked, 0, "nothing protected changed in combat")

done("test_position")
