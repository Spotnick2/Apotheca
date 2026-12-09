-- #138: the ready-check indicators follow the weapon enchant and combat.
-- A WEAPON_ENCHANT_CHANGED alone (no bag change) updates the Weapon Oil
-- and Mage Scrolls glows as well as the poison and stone ones, applied or
-- expired. PLAYER_REGEN_DISABLED fires before lockdown engages: every glow
-- goes off there and stays off for the fight, whatever recomputes one in
-- that window. Combat over with the ready check still on: they come back.

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

local DAGGER = 900001
WoW.itemClass[DAGGER] = { 2, 15, "Daggers" }
WoW.class, WoW.level = "MAGE", 60
WoW.equipped = { [16] = DAGGER }
WoW.enchants = {}
H.loadAddon()
WoW.class = "MAGE"

local CHILL = 275067                                    -- Scroll of Imbue Chillknife (a dagger imbue)
WoW.AddItem(1, 1, CHILL, 3, "Scroll of Imbue Chillknife")
WoW.AddItem(1, 2, 20749, 2, "Brilliant Wizard Oil")
WoW.AddItem(1, 3, 3013, 2, "Scroll of Protection")
Apotheca.UpdateAllButtons()

local B = Apotheca.buttons
local oil, wheel, prot = B.weaponoil, B.magescrolls, B.protectionscroll
local function glowing(b) local o = b.__apothecaGlow return o ~= nil and not o.animOut:IsPlaying() end
local function anyGlow() return glowing(oil) or glowing(wheel) or glowing(prot) end
check(oil:IsShown() and oil.itemID == 20749, "the Weapon Oil button holds Brilliant Wizard Oil")
check(wheel:IsShown() and wheel.scrolls and #wheel.scrolls > 0, "the Mage Scrolls button holds the imbue")
check(prot:IsShown() and prot.itemID == 3013, "the Protection scroll is on the bar")

------------------------------------------------------------
-- The enchant alone, during a ready check
------------------------------------------------------------
WoW.fire("READY_CHECK")
check(glowing(oil), "ready check, bare main hand: the oil glows")
check(glowing(wheel), "and the wheel (an imbue held)")
check(glowing(prot), "and the missing Protection scroll")

WoW.enchants[16] = { true, 1800000, 0, 2623 }           -- oiled: no bag event
WoW.fire("WEAPON_ENCHANT_CHANGED")
check(not glowing(oil), "the hand coated: the oil's glow goes")
check(not glowing(wheel), "and the wheel's (its imbue needs a bare hand)")
check(glowing(prot), "the scroll's stays")

WoW.enchants = {}                                       -- it runs out, bags unchanged
WoW.fire("WEAPON_ENCHANT_CHANGED")
check(glowing(oil), "the coating expires: the oil glows again")
check(glowing(wheel), "and the wheel")

------------------------------------------------------------
-- Combat entry before lockdown engages
------------------------------------------------------------
WoW.fire("PLAYER_REGEN_DISABLED")                       -- not locked yet (WoW.combat false)
check(not InCombatLockdown(), "lockdown is not on yet")
check(not anyGlow(), "combat starting: every ready-check glow goes")
-- Whatever recomputes them before lockdown engages:
WoW.fire("UNIT_AURA", "player")
check(not anyGlow(), "an aura event in that window lights none")
WoW.fire("WEAPON_ENCHANT_CHANGED")
check(not anyGlow(), "nor an enchant event")
Apotheca.UpdateAllButtons()
check(not anyGlow(), "nor a full update")
WoW.combat, WoW.aurasThrow = true, true                 -- lockdown engages
WoW.step(0.3)
check(not anyGlow(), "in combat: none")

------------------------------------------------------------
-- Combat over, the ready check still on
------------------------------------------------------------
WoW.leaveCombat()
check(glowing(oil) and glowing(wheel) and glowing(prot), "combat over, ready check still on: they come back at once")
WoW.step(0.3)
check(glowing(oil) and glowing(wheel) and glowing(prot), "and after the update that follows")

WoW.fire("READY_CHECK_FINISHED")
check(not anyGlow(), "the ready check over: none")

-- Without a ready check, combat's end lights nothing.
WoW.enterCombat()
WoW.leaveCombat()
WoW.step(0.3)
check(not anyGlow(), "no ready check: combat's end lights nothing")

-- The enchant event outside a ready check lights nothing either.
WoW.fire("WEAPON_ENCHANT_CHANGED")
check(not anyGlow(), "no ready check: an enchant change lights nothing")

done("test_readycheck")
