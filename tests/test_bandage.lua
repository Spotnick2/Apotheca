-- #134: Recently Bandaged only greys the Bandage button. Its secure item
-- stays, so the key works again once the debuff ends mid-fight: a button
-- cleared out of combat could not be armed again in combat. The client
-- refuses a bandage while the debuff is on. Auras can't be read in combat,
-- so the grey ends at the debuff's expiry time.

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

WoW.level = 60
WoW.AddItem(0, 1, 14530, 10, "Heavy Runecloth Bandage")
H.loadAddon()
-- A protected frame changed in combat fails the test at the call.
WoW.strictLockdown = true

local db = ApothecaDB.profiles[ApothecaDB.activeProfile]
local btn = Apotheca.buttons.bandage
local function armed() return btn:GetAttribute("type") == "item" and btn:GetAttribute("item") == "item:14530" end
local function grey() return btn.icon:IsDesaturated() end
local function bandaged(seconds)
    WoW.auras.HARMFUL = { { name = "Recently Bandaged", spellId = 11196,
        expirationTime = seconds and (GetTime() + seconds) or nil } }
    WoW.fire("UNIT_AURA", "player")
end
local function debuffGone()
    WoW.auras.HARMFUL = {}
    if not WoW.combat then WoW.fire("UNIT_AURA", "player") end
end

Apotheca.UpdateAllButtons()
check(armed() and not grey(), "a bandage held: armed, in colour")

------------------------------------------------------------
-- Out of combat: grey, still armed
------------------------------------------------------------
bandaged(60)
check(grey(), "Recently Bandaged: the button greys")
check(armed(), "and keeps its item: the client refuses the use itself")
Apotheca.UpdateAllButtons()
check(grey() and armed(), "a full update meanwhile: still grey, still armed")
debuffGone()
check(not grey() and armed(), "the debuff ends out of combat: in colour, armed")

------------------------------------------------------------
-- Debuff from before the fight, ending during a long fight
------------------------------------------------------------
bandaged(60)
WoW.enterCombat()
WoW.step(30)
check(grey() and armed(), "30 s into the fight: grey, armed")
WoW.step(25)
check(grey(), "55 s: still grey")
debuffGone()                                   -- the client drops it at 60 s
WoW.step(6)
check(not grey(), "past its end, still in combat: the grey goes")
check(armed(), "and the key uses the bandage: it was never cleared")
WoW.step(120)
check(armed() and not grey(), "for the rest of the fight")
WoW.leaveCombat()
WoW.step(0.3)
check(armed() and not grey(), "after combat: armed, in colour")
eq(#WoW.blocked, 0, "nothing protected was changed in combat")

-- An end that doesn't read: grey until combat ends, armed all along.
bandaged(nil)
check(grey(), "no expiry time: greyed")
WoW.enterCombat()
WoW.step(90)
check(grey() and armed(), "in combat it stays grey (unknown end), but armed")
debuffGone()
WoW.leaveCombat()
WoW.step(0.3)
check(not grey() and armed(), "combat ends: the update reads the auras again")

------------------------------------------------------------
-- A disabled or empty Bandage button stays without an item
------------------------------------------------------------
db.bandage.enabled = false
Apotheca.UpdateAllButtons()
eq(btn:GetAttribute("item"), nil, "Bandage switched off: no item")
bandaged(60)
WoW.enterCombat()
WoW.step(70)
debuffGone()
WoW.step(1)
eq(btn:GetAttribute("item"), nil, "its debuff starting and ending, in combat: still no item")
WoW.leaveCombat()
WoW.step(0.3)
debuffGone()
eq(btn:GetAttribute("item"), nil, "nor after combat")
db.bandage.enabled = true

WoW.bags[0][1] = nil
Apotheca.UpdateAllButtons()
bandaged(60)
debuffGone()
eq(btn:GetAttribute("item"), nil, "no bandage held: the debuff ending arms nothing")
WoW.AddItem(0, 1, 14530, 10, "Heavy Runecloth Bandage")
Apotheca.UpdateAllButtons()
check(armed(), "one picked up: armed")

-- Debug mode: the button uses nothing, debuff or not.
db.debug = true
Apotheca.UpdateAllButtons()
bandaged(60)
eq(btn:GetAttribute("type"), nil, "debug: nothing to use")
debuffGone()
eq(btn:GetAttribute("type"), nil, "the debuff ending doesn't arm it in debug mode")
db.debug = false
Apotheca.UpdateAllButtons()
check(armed(), "debug off: armed")

done("test_bandage")
