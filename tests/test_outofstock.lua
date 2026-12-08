-- #145: the last copy of a main-bar item used in combat. The full update
-- that empties the button waits for combat's end, and a count of 1 and of
-- 0 both show no number, so a used-up potion looked ready once its
-- cooldown ended. The combat-safe refresh now greys a button whose item
-- count reads 0 and un-greys it when one comes back, without touching the
-- secure item. An unreadable count keeps what is shown. Other greys (a
-- stone the weapon no longer takes, Recently Bandaged) and the fullness
-- tint are kept.

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

local SWORD, MACE = 2244, 2245
WoW.itemClass[SWORD] = { 2, 7, "One-Handed Swords" }
WoW.itemClass[MACE]  = { 2, 4, "One-Handed Maces" }
WoW.class, WoW.level, WoW.lfgRoles = "PRIEST", 60, { healer = true }
WoW.AddItem(0, 1, 13444, 1, "Major Mana Potion")
WoW.AddItem(0, 2, 14530, 1, "Heavy Runecloth Bandage")
H.loadAddon()
-- A protected frame changed in combat fails the test at the call.
WoW.strictLockdown = true

local B = Apotheca.buttons
local mana, bandage = B.mana, B.bandage
local function bagChanged() WoW.fire("BAG_UPDATE_DELAYED") end
local function grey(b) return b.icon:IsDesaturated() end
local function armedWith(b, id) return b:GetAttribute("type") == "item" and b:GetAttribute("item") == "item:" .. id end
local function count(b) return tostring(b.countText:GetText() or "") end
local function drawn(b) return b.icon._drawn and b.icon._drawn[1] end

Apotheca.UpdateAllButtons()
check(armedWith(mana, 13444) and not grey(mana), "one Major Mana Potion: armed, in colour")
eq(count(mana), "", "a count of 1 shows no number")

------------------------------------------------------------
-- 1 -> 0 -> 1 in combat
------------------------------------------------------------
-- Full mana: the fullness tint paints the icon; it must survive.
WoW.power = WoW.powerMax
Apotheca.RefreshFullTint()
local tint = drawn(mana)
check(tint ~= nil, "the fullness tint has painted the mana icon")

WoW.enterCombat()
WoW.bags[0][1] = nil                           -- the last potion drunk
bagChanged()
check(grey(mana), "0 left, in combat: the button greys")
eq(count(mana), "", "and shows no number")
check(armedWith(mana, 13444), "its secure item is untouched")
eq(drawn(mana), tint, "the fullness tint is kept")

WoW.AddItem(0, 1, 13444, 1, "Major Mana Potion")   -- one looted mid-fight
bagChanged()
check(not grey(mana), "1 again: in colour")
check(armedWith(mana, 13444), "still armed")
eq(drawn(mana), tint, "the tint is still kept")

WoW.AddItem(0, 1, 13444, 3, "Major Mana Potion")
bagChanged()
eq(count(mana), "3", "3: the count shows")
check(not grey(mana), "in colour")

------------------------------------------------------------
-- An unreadable count keeps what is shown
------------------------------------------------------------
WoW.combatSecret = true
WoW.bags[0][1] = nil
bagChanged()
check(not grey(mana), "count unreadable with the potion gone: the last display is kept (not 0)")
eq(count(mana), "3", "and so is the count")
WoW.combatSecret = false
bagChanged()
check(grey(mana), "readable again: 0, grey")
WoW.combatSecret = true
WoW.AddItem(0, 1, 13444, 1, "Major Mana Potion")
bagChanged()
check(grey(mana), "unreadable with one back: still grey (last known)")
WoW.combatSecret = false
bagChanged()
check(not grey(mana), "readable: 1, in colour")
eq(#WoW.blocked, 0, "nothing protected changed in combat")

------------------------------------------------------------
-- Recently Bandaged and out of stock together
------------------------------------------------------------
WoW.leaveCombat()
WoW.step(0.3)
WoW.auras.HARMFUL = { { name = "Recently Bandaged", spellId = 11196, expirationTime = GetTime() + 30 } }
WoW.fire("UNIT_AURA", "player")
check(grey(bandage), "Recently Bandaged: the bandage greys")
WoW.enterCombat()
WoW.bags[0][2] = nil
bagChanged()
check(grey(bandage), "the last bandage gone too: grey")
WoW.auras.HARMFUL = {}
WoW.step(31)
check(grey(bandage), "the debuff's end doesn't un-grey a bandage that's run out")
check(armedWith(bandage, 14530), "its secure item untouched")
WoW.AddItem(0, 2, 14530, 1, "Heavy Runecloth Bandage")
bagChanged()
check(not grey(bandage), "one back, debuff over: in colour")

-- The other order: out of stock ends first, the debuff keeps the grey.
WoW.leaveCombat()
WoW.step(0.3)
WoW.auras.HARMFUL = { { name = "Recently Bandaged", spellId = 11196, expirationTime = GetTime() + 30 } }
WoW.fire("UNIT_AURA", "player")
WoW.enterCombat()
WoW.bags[0][2] = nil
bagChanged()
WoW.AddItem(0, 2, 14530, 1, "Heavy Runecloth Bandage")
bagChanged()
check(grey(bandage), "a bandage back while Recently Bandaged: still grey")
WoW.auras.HARMFUL = {}
WoW.step(31)
check(not grey(bandage), "the debuff ends: in colour")

------------------------------------------------------------
-- After combat the full update takes over
------------------------------------------------------------
WoW.bags[0][1] = nil
bagChanged()
check(grey(mana), "0 again in combat: grey")
WoW.leaveCombat()
WoW.step(0.3)
eq(mana.itemID, nil, "after combat: the button is emptied")
eq(mana:GetAttribute("item"), nil, "and its key uses nothing")
check(grey(mana), "shown empty, greyed")
WoW.AddItem(0, 1, 13444, 1, "Major Mana Potion")
bagChanged()
WoW.step(0.3)
check(armedWith(mana, 13444) and not grey(mana), "a potion picked up after combat: armed, in colour")
eq(mana._outOfStock, nil, "the full update cleared the out-of-stock state")

------------------------------------------------------------
-- A stale weapon stone stays grey
------------------------------------------------------------
WoW.class, WoW.lfgRoles = "WARRIOR", { damage = true }
WoW.equipped = { [16] = SWORD }
WoW.AddItem(0, 3, 12404, 1, "Dense Sharpening Stone")
Apotheca.SetStoneChoice(16, "damage")
for _ = 1, 3 do WoW.step(0.1) end
local stone = B.stonemh
eq(stone.itemID, 12404, "a sword: the sharpening stone")
WoW.enterCombat()
WoW.equipped[16] = MACE
WoW.fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
check(grey(stone), "a mace in combat: the stone greys (stale)")
WoW.bags[0][3] = nil
bagChanged()
check(grey(stone), "and runs out: grey")
WoW.AddItem(0, 3, 12404, 1, "Dense Sharpening Stone")
bagChanged()
check(grey(stone), "one back: still grey, the mace still doesn't take it")
WoW.equipped[16] = SWORD
WoW.fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
check(not grey(stone), "the sword back: in colour")
WoW.bags[0][3] = nil
bagChanged()
WoW.equipped[16] = MACE
WoW.fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
WoW.equipped[16] = SWORD
WoW.fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
check(grey(stone), "out of stock: a swap back to the sword doesn't un-grey it")
check(armedWith(stone, 12404), "its secure item untouched throughout")
eq(#WoW.blocked, 0, "nothing protected changed in combat")
WoW.leaveCombat()

done("test_outofstock")
