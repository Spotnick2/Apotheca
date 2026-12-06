-- #19: the optional XP food button and its reminder glow.

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

local D = nil
local function btn() return Apotheca.buttons.xpfood end
local function shown() return btn():IsShown() and btn().itemID ~= nil end
-- A glow is on while its overlay exists and is not being faded out.
local function glowing()
    local o = btn().__apothecaGlow
    return o ~= nil and not o.animOut:IsPlaying()
end
local function setXP(on) ApothecaDB.profiles[ApothecaDB.activeProfile].xpFood.enabled = on end
local function update() Apotheca.UpdateAllButtons() end

WoW.AddItem(0, 1, 2888, 5, "Beer Basted Boar Ribs")   -- L1, Strength
WoW.AddItem(0, 2, 12224, 5, "Crispy Bat Wing")        -- L1, Intellect
WoW.AddItem(0, 3, 1082, 5, "Redridge Goulash")        -- L5, Intellect
H.loadAddon()
D = Apotheca.DATA

------------------------------------------------------------
-- Data (generated from the 71309 scans)
------------------------------------------------------------
check(#D.XP_FOOD > 90, "every XP food is in the data")
-- 70959 took the kill-XP line out of 13 Vanilla recipes' tooltips
-- (Crocolisk Gumbo, Murloc Fin Soup...), and 71037 put it back (Wowhead's
-- tooltip agrees): XP food again.
local xpIDs = {}
for _, e in ipairs(D.XP_FOOD) do xpIDs[e.id] = true end
check(xpIDs[3664] and xpIDs[3663], "Crocolisk Gumbo and Murloc Fin Soup are XP food again (71037)")
local sorted = true
for i = 2, #D.XP_FOOD do if D.XP_FOOD[i].level > D.XP_FOOD[i - 1].level then sorted = false end end
check(sorted, "XP food is ordered highest level first")
local xpSet, known = {}, {}
for _, id in ipairs(D.XP_WELL_FED_SPELLS) do xpSet[id] = true end
for _, id in ipairs(D.WELL_FED_SPELLS) do known[id] = true end
check(xpSet[1248422], "the XP aura measured in game is an XP Well Fed")
local allKnown = true
for id in pairs(xpSet) do if not known[id] then allKnown = false end end
check(allKnown, "every XP Well Fed is a known Well Fed")
check(not xpSet[19705] and not xpSet[1225779], "Vanilla and ordinary Forever Well Fed are not XP")

------------------------------------------------------------
-- The button
------------------------------------------------------------
check(not shown(), "the button is off by default")

setXP(true)
WoW.class, WoW.lfgRoles, WoW.level = "PRIEST", { healer = true }, 3
update()
check(shown(), "switched on, it shows while levelling")
check(btn().itemID == 2888 or btn().itemID == 12224, "at level 3 it offers level-1 food, not the level-5 one")

-- Among equal levels, the role's buff food stat decides: a healer's
-- priority has Intellect, not Strength.
eq(btn().itemID, 12224, "a healer gets the Intellect one (Crispy Bat Wing)")
WoW.class, WoW.lfgRoles = "WARRIOR", { damage = true }
update()
eq(btn().itemID, 2888, "a melee warrior gets the Strength one (Beer Basted Boar Ribs)")

-- A stat the role wants beats one it doesn't, whatever the level (same 5%
-- XP): a warrior keeps the level-1 Strength food over level-5 Intellect.
WoW.level = 5
update()
eq(btn().itemID, 2888, "a warrior's level-1 Strength food beats level-5 Intellect food")
-- Among foods with a wanted stat, the higher level wins.
WoW.AddItem(0, 5, 724, 5, "Goretusk Liver Pie")          -- L5, Strength
update()
eq(btn().itemID, 724, "among Strength foods, the level-5 one wins")
-- A healer: Intellect is wanted, so the level-5 Intellect food.
WoW.class, WoW.lfgRoles = "PRIEST", { healer = true }
update()
eq(btn().itemID, 1082, "a healer gets the level-5 Intellect food (Redridge Goulash)")
-- A switched-off stat category is never offered.
ApothecaDB.profiles[ApothecaDB.activeProfile].categories.intellect = false
update()
check(btn().itemID ~= 1082 and btn().itemID ~= 12224, "Intellect switched off in the Buff Food filters: no Intellect XP food")
ApothecaDB.profiles[ApothecaDB.activeProfile].categories.intellect = true
update()

-- No XP to gain: hidden.
WoW.level = 60
update()
check(not btn():IsShown(), "hidden at the level cap")
-- Turning XP gain off and on updates the button through its events, not
-- only on some unrelated update (Codex review of #21).
WoW.level = 5
update()
check(btn():IsShown(), "back below the cap: shown")
WoW.xpDisabled = true
WoW.fire("DISABLE_XP_GAIN")
for _ = 1, 3 do WoW.step(0.1) end
check(not btn():IsShown(), "DISABLE_XP_GAIN hides it")
WoW.xpDisabled = false
WoW.fire("ENABLE_XP_GAIN")
for _ = 1, 3 do WoW.step(0.1) end
check(btn():IsShown(), "ENABLE_XP_GAIN shows it again")

-- A stat listed twice ranks where it first appears (the options allow
-- repeats): Intellect first, Healing second, Intellect again.
WoW.level = 3
WoW.class, WoW.lfgRoles = "PRIEST", { healer = true }
WoW.AddItem(0, 4, 249865, 5, "Peace Tea")               -- L1, Healing Power
ApothecaDB.profiles[ApothecaDB.activeProfile].buffFoodPriority =
    { HEALER = { "intellect", "healing", "intellect", "spirit" } }
update()
eq(btn().itemID, 12224, "a repeated stat keeps its first rank: Intellect (Crispy Bat Wing) over Healing")
ApothecaDB.profiles[ApothecaDB.activeProfile].buffFoodPriority = nil
WoW.level = 5
update()

------------------------------------------------------------
-- Is the XP buff up?
------------------------------------------------------------
eq(Apotheca.HasXPFoodBuff(), false, "no Well Fed: the XP buff is missing")
WoW.SetAura("HELPFUL", "Well Fed", 19705)
WoW.spellNames[19705] = "Well Fed"
eq(Apotheca.HasXPFoodBuff(), false, "an ordinary Well Fed is not the XP buff")
WoW.auras.HELPFUL = {}
WoW.SetAura("HELPFUL", "Well Fed", 1248422)
eq(Apotheca.HasXPFoodBuff(), true, "the XP Well Fed (1248422) is recognised by ID")
WoW.auras.HELPFUL = {}
WoW.SetAura("HELPFUL", "Well Fed", 1399999)
eq(Apotheca.HasXPFoodBuff(), nil, "a Well Fed the scan did not know is unknown, not missing")
WoW.auras.HELPFUL = {}
-- A Forever Well Fed with no text (1283082) may be an XP aura: unknown.
WoW.SetAura("HELPFUL", "Well Fed", 1283082)
eq(Apotheca.HasXPFoodBuff(), nil, "a Forever Well Fed with no description is unknown, not ordinary")
WoW.auras.HELPFUL = {}
-- A German client where only some Well Fed names have loaded: an unknown
-- Well Fed is still recognised by its localized name.
WoW.spellNames[19705] = nil
WoW.spellNames[1248406] = "Gut gesättigt"
WoW.SetAura("HELPFUL", "Gut gesättigt", 1399999)
eq(Apotheca.HasXPFoodBuff(), nil, "an unknown Well Fed matches by the localized name of any scanned one")
WoW.auras.HELPFUL = {}
WoW.spellNames[1248406] = nil
WoW.spellNames[19705] = "Well Fed"
WoW.aurasThrow = true
eq(Apotheca.HasXPFoodBuff(), nil, "unreadable auras (combat) are unknown")
WoW.aurasThrow = false

------------------------------------------------------------
-- The reminder glow after combat
------------------------------------------------------------
local function settle() for _ = 1, 3 do WoW.step(0.1) end end   -- the deferred update runs
WoW.enterCombat()
check(not glowing(), "no glow in combat")
WoW.leaveCombat()
settle()
check(glowing(), "leaving combat without the XP buff glows the button")
WoW.step(3)
check(glowing(), "still glowing a few seconds later")
WoW.step(3)
check(not glowing(), "the reminder ends after about 5 seconds")

-- With the buff up: no reminder.
WoW.SetAura("HELPFUL", "Well Fed", 1248422)
WoW.enterCombat() ; WoW.leaveCombat() ; settle()
check(not glowing(), "no reminder while the XP buff is up")
WoW.auras.HELPFUL = {}

-- Eating during the reminder ends it (UNIT_AURA).
WoW.enterCombat() ; WoW.leaveCombat() ; settle()
check(glowing(), "reminder on")
WoW.SetAura("HELPFUL", "Well Fed", 1248422)
WoW.fire("UNIT_AURA", "player")
check(not glowing(), "eating the food ends the reminder")
WoW.auras.HELPFUL = {}

-- Re-entering combat ends it.
WoW.enterCombat() ; WoW.leaveCombat() ; settle()
WoW.enterCombat()
check(not glowing(), "re-entering combat ends the reminder")
WoW.leaveCombat() ; settle() ; WoW.step(6)

-- No reminder for a corpse: dying ends combat too.
WoW.enterCombat() ; WoW.dead = true ; WoW.leaveCombat() ; settle()
check(not glowing(), "dying does not start the reminder")
WoW.dead = false
WoW.step(6)

-- A pull during an open ready check hides the glow for the fight, even if
-- lockdown is not engaged yet when combat starts.
WoW.fire("READY_CHECK")
check(glowing(), "ready check glow on")
WoW.fire("PLAYER_REGEN_DISABLED")        -- lockdown not yet engaged
check(not glowing(), "combat start hides it outright")
WoW.fire("READY_CHECK_FINISHED")

-- Unknown Well Fed: no nagging.
WoW.SetAura("HELPFUL", "Well Fed", 1399999)
WoW.enterCombat() ; WoW.leaveCombat() ; settle()
check(not glowing(), "an unknown Well Fed never triggers the reminder")
WoW.auras.HELPFUL = {}

-- The button off: no reminder, even with XP food in the bags.
setXP(false)
WoW.enterCombat() ; WoW.leaveCombat() ; settle()
check(not glowing(), "no reminder when the button is off")
setXP(true)
update()

------------------------------------------------------------
-- One owner for the glow: a ready check and the reminder
------------------------------------------------------------
WoW.fire("READY_CHECK")
check(glowing(), "a ready check glows the button when the XP buff is missing")
WoW.enterCombat() ; WoW.leaveCombat() ; settle()
WoW.step(6)                                   -- the reminder expires...
check(glowing(), "...but the ready check still wants the glow: it stays")
WoW.fire("READY_CHECK_FINISHED")
check(not glowing(), "the ready check ends: the glow goes")

-- XP food belongs to the XP Food button while it is on the bar: Buff Food
-- offers only the other buff food, so one item never shows twice (owner,
-- in game on #21). Nearly all buff food is XP food, so the non-XP one here
-- is Dirge's Kickin' Chimaerok Chops (Stamina).
local bf = Apotheca.buttons.bufffood
ApothecaDB.profiles[ApothecaDB.activeProfile].buffFoodPriority = { HEALER = { "intellect", "stamina" } }
update()
check(btn().itemID == 1082, "XP Food holds the Intellect XP food")
-- Nothing but XP food held: Buff Food has nothing to offer. (A hidden
-- button keeps its last itemID, so check the bar, not the field.)
check(not bf:IsShown(), "Buff Food does not offer XP food while XP Food offers one")
-- Level 45, so the level-40 and level-45 foods below can be eaten (#133).
WoW.level = 45
WoW.AddItem(0, 6, 21023, 2, "Dirge's Kickin' Chimaerok Chops")
update()
eq(bf.itemID, 21023, "Buff Food offers the non-XP buff food instead")
-- Strict mode compares only what Buff Food can offer.
ApothecaDB.profiles[ApothecaDB.activeProfile].buffFood.strictBestOnly = true
update()
eq(bf.itemID, 21023, "strict mode is not beaten by XP food it cannot offer")
ApothecaDB.profiles[ApothecaDB.activeProfile].buffFood.strictBestOnly = false
-- The two Buff Food passes, each able to pick XP food if the exclusion
-- slipped (Codex review of #22). Substitution first: strict finds nothing
-- (no non-XP Intellect food; Lollipop's +2 Spirit is not the best Spirit),
-- so the fallback runs and must skip the XP Intellect food.
local prof = ApothecaDB.profiles[ApothecaDB.activeProfile]
prof.buffFoodPriority = { HEALER = { "intellect", "spirit" } }
prof.buffFood.strictBestOnly, prof.buffFood.allowSubstitutions = true, true
WoW.AddItem(0, 7, 7806, 3, "Lollipop")                   -- non-XP, +2 Stamina and Spirit
update()
eq(bf.itemID, 7806, "the substitution pass skips XP food: Lollipop, not Redridge Goulash")
prof.categories.spirit = false
update()
-- (A hidden button keeps its last itemID: check what is on the bar.)
check(not bf:IsShown(), "Spirit switched off: Buff Food has nothing to offer, not the XP food")
prof.categories.spirit = true
-- Strict, no substitutions: the best Spirit food Buff Food can OFFER is
-- the bar, not the +20 XP Spirit food it must leave to XP Food.
prof.buffFoodPriority = { HEALER = { "spirit" } }
prof.buffFood.allowSubstitutions = false
WoW.AddItem(0, 8, 16971, 2, "Clamlette Surprise")        -- non-XP, +12 Stamina and Spirit
update()
eq(bf.itemID, 16971, "strict mode measures against offerable food only: Clamlette Surprise")
prof.buffFood.strictBestOnly, prof.buffFood.allowSubstitutions = false, true
prof.buffFoodPriority = { HEALER = { "intellect", "stamina" } }
update()

-- A hidden Buff Food never glows, even with a leftover itemID.
prof.buffFoodPriority = { HEALER = { "intellect" } }
update()
check(not bf:IsShown() and bf.itemID ~= nil, "Buff Food hidden, with a leftover itemID")
WoW.fire("READY_CHECK")
local function bfGlowing() local o = bf.__apothecaGlow return o ~= nil and not o.animOut:IsPlaying() end
check(not bfGlowing(), "a hidden Buff Food does not glow on a ready check")
WoW.fire("READY_CHECK_FINISHED")
-- Two different foods on the bar, no Well Fed: only XP Food glows, since
-- eating the second would replace the first.
prof.buffFoodPriority = { HEALER = { "intellect", "stamina" } }
update()
check(bf:IsShown() and bf.itemID == 21023 and btn().itemID == 1082, "XP Food and Buff Food offer different foods")
WoW.fire("READY_CHECK")
check(glowing() and not bfGlowing(), "only XP Food glows: one thing to eat")
WoW.auras.HELPFUL = {}
WoW.SetAura("HELPFUL", "Well Fed", 1248422)              -- XP buff up
check(not bfGlowing(), "with the XP Well Fed up, Buff Food does not glow either")
WoW.auras.HELPFUL = {}
WoW.fire("READY_CHECK_FINISHED")
-- XP food above the level: neither button offers it, since it can't be
-- eaten yet (#133; before, Buff Food offered it). The level-1 XP foods
-- leave the bags.
local saved = {}
for _, slot in ipairs({ 1, 2, 4 }) do saved[slot], WoW.bags[0][slot] = WoW.bags[0][slot], nil end
WoW.level = 3
prof.buffFoodPriority = { HEALER = { "intellect" } }
update()
check(not btn():IsShown(), "level 3 with only level-5 XP food: XP Food offers nothing")
check(not bf:IsShown(), "and neither does Buff Food: Redridge Goulash needs level 5 (#133)")
-- XP Food offering nothing because it is switched off: Buff Food offers
-- the XP food as usual.
WoW.level = 5
prof.xpFood.enabled = false
update()
check(bf:IsShown() and bf.itemID == 1082, "XP Food off: Buff Food offers the XP food (Redridge Goulash) as usual")
prof.xpFood.enabled = true
for slot, v in pairs(saved) do WoW.bags[0][slot] = v end
prof.buffFoodPriority = { HEALER = { "intellect", "stamina" } }
update()

-- XP food on the plain Food and Drink lists (its Well Fed is movement
-- speed, fishing or herbalism) is XP Food's too (Codex review of #22).
local food, drink = Apotheca.buttons.food, Apotheca.buttons.drink
WoW.AddItem(1, 1, 267341, 4, "Sweetpaw Jam")             -- L55, movement speed in Hyjal
WoW.AddItem(1, 2, 10841, 4, "Goldthorn Tea")             -- L25, herbalism
WoW.level = 55
update()
check(btn():IsShown(), "XP Food offers an XP food at level 55")
check(food.itemID ~= 267341, "Food does not offer Sweetpaw Jam while XP Food owns XP food")
check(drink.itemID ~= 10841, "Drink does not offer Goldthorn Tea either")
setXP(false) ; update()
eq(food.itemID, 267341, "XP Food off: Food offers Sweetpaw Jam again")
eq(drink.itemID, 10841, "and Drink offers Goldthorn Tea again")
setXP(true)
WoW.bags[1][1], WoW.bags[1][2] = nil, nil
WoW.level = 5
update()

-- XP Food off, or at the cap: Buff Food offers every buff food again.
setXP(false) ; update()
eq(bf.itemID, 1082, "XP Food off: Buff Food offers the XP food again")
setXP(true) ; WoW.level = 60 ; update()
eq(bf.itemID, 1082, "at the level cap: Buff Food offers it again")
WoW.level = 5
ApothecaDB.profiles[ApothecaDB.activeProfile].buffFoodPriority = nil
update()

-- A reminder armed while the bar is hidden must not fire later.
ApothecaDB.profiles[ApothecaDB.activeProfile].enabled = false
WoW.enterCombat() ; WoW.leaveCombat() ; settle()
ApothecaDB.profiles[ApothecaDB.activeProfile].enabled = true
WoW.step(10)
update()
check(not glowing(), "a reminder from a hidden bar does not fire when it shows again")

-- A level-up to the cap hides the button.
WoW.level = 60
WoW.fire("PLAYER_LEVEL_UP", 60)
settle()
check(not btn():IsShown(), "levelling to the cap hides the button (PLAYER_LEVEL_UP)")

done("test_xpfood")
