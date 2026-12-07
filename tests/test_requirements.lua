-- #133: a stronger rank the character can't use yet (its required level,
-- its First Aid rank) never takes the button from a rank it can use. The
-- requirements come from the tooltip (DATA.REQUIRES); temporary conditions
-- (a cooldown, Recently Bandaged) never hide an item.

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

-- One icon per item, so the test sees which item the button shows.
function C_Item.GetItemIconByID(itemID) return WoW.items[itemID] and 100000 + itemID or nil end

WoW.class, WoW.lfgRoles, WoW.level = "PRIEST", { healer = true }, 20
-- First Aid 1: GetProfessions lists one line, GetProfessionInfo gives its
-- rank and skill line (129), as measured on 70334.
WoW.professions = { 5 }
WoW.professionInfo = { [5] = { 1, 129 } }
WoW.AddItem(0, 1, 13446, 5, "Major Healing Potion")      -- level 45
WoW.AddItem(0, 2, 118, 5, "Minor Healing Potion")        -- level 1
WoW.AddItem(0, 3, 14530, 10, "Heavy Runecloth Bandage")  -- First Aid 225
WoW.AddItem(0, 4, 1251, 10, "Linen Bandage")             -- First Aid 1
H.loadAddon()

local B = Apotheca.buttons
local db = ApothecaDB.profiles[ApothecaDB.activeProfile]
local function update() Apotheca.UpdateAllButtons() end
local function item(key) return B[key]:GetAttribute("item") end
local function icon(key) return B[key].icon:GetTexture() end
-- What the button shows and what its key binding uses: the icon and the
-- secure item attribute.
local function offers(key, id, msg)
    eq(B[key].itemID, id, msg)
    eq(item(key), "item:" .. id, msg .. ": the binding uses it")
    eq(icon(key), 100000 + id, msg .. ": its icon")
end

------------------------------------------------------------
-- The requirement check itself
------------------------------------------------------------
eq(Apotheca.MeetsRequirements(118), true, "no requirement: met")
eq(Apotheca.MeetsRequirements(13446), false, "level 45 at level 20: not met")
eq(Apotheca.MeetsRequirements(1251), true, "First Aid 1 with First Aid 1: met")
eq(Apotheca.MeetsRequirements(14530), false, "First Aid 225 with First Aid 1: not met")

------------------------------------------------------------
-- Mixed ranks: the usable one, on the button and the binding
------------------------------------------------------------
update()
offers("health", 118, "level 20: the Minor Healing Potion, not the level-45 Major")
offers("bandage", 1251, "First Aid 1: the Linen Bandage, not the Heavy Runecloth")
eq(tostring(B.health.countText:GetText()), "5", "the count is the Minor potion's")

-- A temporary condition is no requirement: a potion on cooldown, or
-- Recently Bandaged, keeps its item.
WoW.cooldowns[118] = { GetTime(), 60 }
update()
offers("health", 118, "the Minor potion on cooldown: still offered")
WoW.cooldowns[118] = nil
WoW.SetAura("HARMFUL", "Recently Bandaged", 11196)
update()
eq(B.bandage.itemID, 1251, "Recently Bandaged: the Linen Bandage stays the bandage")
WoW.auras.HARMFUL = {}
update()

------------------------------------------------------------
-- Every rank held is out of reach
------------------------------------------------------------
WoW.bags[0][2], WoW.bags[0][4] = nil, nil
update()
eq(B.health.itemID, nil, "only the level-45 potion held: the Health button has no item")
eq(item("health"), nil, "and its binding uses nothing")
check(B.health.icon:IsDesaturated(), "it shows greyed out, as with no potion")
check(not B.bandage:IsShown(), "only the First Aid 225 bandage held: no Bandage button")
eq(item("bandage"), nil, "and its binding uses nothing")

------------------------------------------------------------
-- A requirement newly met
------------------------------------------------------------
-- PLAYER_LEVEL_UP carries the new level, which UnitLevel may not report
-- yet: the event's level counts.
WoW.fire("PLAYER_LEVEL_UP", 45)
WoW.step(0.3)
offers("health", 13446, "level 45 (from the event, UnitLevel still 20): the Major potion")
WoW.level = 45

-- A First Aid skill-up: SKILL_LINES_CHANGED re-picks.
WoW.AddItem(0, 4, 1251, 10, "Linen Bandage")
update()
offers("bandage", 1251, "First Aid 1 again with both bandages: the Linen")
WoW.professionInfo[5] = { 225, 129 }
WoW.fire("SKILL_LINES_CHANGED")
WoW.step(0.3)
offers("bandage", 14530, "First Aid 225: the Heavy Runecloth Bandage")

-- In combat the buttons can't change: the skill-up waits for its end.
WoW.professionInfo[5] = { 1, 129 }
update()
offers("bandage", 1251, "back to First Aid 1")
WoW.enterCombat()
WoW.professionInfo[5] = { 225, 129 }
WoW.fire("SKILL_LINES_CHANGED")
WoW.step(0.3)
eq(item("bandage"), "item:1251", "a skill-up in combat: unchanged during the fight")
WoW.leaveCombat()
WoW.step(0.3)
offers("bandage", 14530, "after combat: the Heavy Runecloth Bandage")

------------------------------------------------------------
-- Professions that don't read
------------------------------------------------------------
-- No First Aid among the professions read: no bandage needing it.
WoW.professions = { 7 }
WoW.professionInfo = { [7] = { 75, 333 } }                -- Enchanting only
update()
check(not B.bandage:IsShown(), "professions read, First Aid not among them: no bandage")
-- First Aid listed but its info unreadable, Enchanting readable: the read
-- is incomplete, so First Aid is unknown, not rank 0 (Codex review of
-- #149): the client's IsUsableItem decides.
WoW.professions = { 5, 7 }
WoW.professionInfo = { [7] = { 75, 333 } }                -- index 5 answers nil
update()
offers("bandage", 14530, "First Aid unreadable beside Enchanting: unknown, the strongest kept")
WoW.unusable[14530] = true
update()
offers("bandage", 1251, "and the client saying no to it still steps down to the Linen")
WoW.unusable[14530] = nil
-- A secret rank is unreadable too.
local realInfo = GetProfessionInfo
GetProfessionInfo = function(i)
    if i == 5 then return "First Aid", 1, WoW.Secret(1), 300, 1, 0, 129 end
    return realInfo(i)
end
local ranks, complete = Apotheca.API.ProfessionRanks()
check(ranks and ranks[333] == 75 and ranks[129] == nil and complete == false,
    "a secret rank reads as an incomplete read, Enchanting kept (not a thrown read)")
update()
offers("bandage", 14530, "a secret First Aid rank: unknown, the strongest kept")
GetProfessionInfo = realInfo
-- GetProfessions answering nil x7 (70009; also a character with no
-- profession) is unknown: the client's IsUsableItem decides, and unknown
-- keeps the item.
WoW.professions, WoW.professionInfo = {}, {}
update()
offers("bandage", 14530, "professions unreadable, the client doesn't say no: the strongest")
WoW.unusable[14530] = true
update()
offers("bandage", 1251, "professions unreadable, the client says no to it: the Linen")
WoW.unusable[1251] = true
update()
check(not B.bandage:IsShown(), "and no bandage when it says no to both")
WoW.unusable[14530], WoW.unusable[1251] = nil, nil
-- A level requirement never asks the client: the level reads.
WoW.unusable[13446] = true
update()
offers("health", 13446, "IsUsableItem false is not read for a level requirement met")
WoW.unusable[13446] = nil

------------------------------------------------------------
-- Food (conjured preference kept) and scrolls
------------------------------------------------------------
WoW.bags = {}
WoW.level, Apotheca._levelAtLeast = 20, nil
WoW.AddItem(0, 1, 4599, 5, "Cured Ham Steak")            -- bought, level 35
WoW.AddItem(0, 2, 1114, 20, "Conjured Rye")              -- conjured, level 15
WoW.AddItem(0, 3, 10308, 2, "Scroll of Intellect IV")    -- level 50
WoW.AddItem(0, 4, 955, 2, "Scroll of Intellect")         -- level 5
update()
offers("food", 1114, "level 20: the Conjured Rye, not the level-35 Cured Ham Steak")
offers("intellectscroll", 955, "level 20: Scroll of Intellect, not the level-50 IV")
WoW.level = 35
update()
offers("food", 4599, "level 35: the bought food 1.5x better than the conjured wins again")
db.offerConjuredToo = true
update()
offers("conjfood", 1114, "and the conjured one is still its twin")
db.offerConjuredToo = false

done("test_requirements")
