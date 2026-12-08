-- /fp steps apo bandage (#134): the in-game check that a Bandage button
-- greyed by Recently Bandaged stays armed, is refused by the client, and
-- uses a bandage in the same fight once the debuff ends. Walked with
-- ForeverProbe's steps driver. Local only: ForeverProbe is private, so CI
-- skips this file.

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

WoW.level = 60
WoW.AddItem(0, 1, 14530, 10, "Heavy Runecloth Bandage")
-- The bandage's own spell (First Aid's channel), as the item reports it.
local BANDAGE_SPELL = 18610
function C_Item.GetItemSpell(itemID)
    if itemID == 14530 then return "First Aid", BANDAGE_SPELL end
    if WoW.items[itemID] then return "Food", 433 end
end
-- Aura reads attempted in combat: the probe must make none (Codex review of #151).
local realAuras = C_UnitAuras.GetAuraDataByIndex
local combatAuraReads = 0
function C_UnitAuras.GetAuraDataByIndex(...)
    if WoW.combat then combatAuraReads = combatAuraReads + 1 end
    return realAuras(...)
end
H.loadAddon({ probe = true })

local root = (os.getenv("FOREVERPROBE") or "../ForeverProbe"):gsub("\\", "/"):gsub("/$", "")
local Driver = dofile(root .. "/testing/StepsDriver.lua")
local d = Driver.new({ advance = function(dt) WoW.step(dt) end })
local Probe = ForeverProbe.modules.ApothecaProbe
local btn = Apotheca.buttons.bandage

local function click() btn:GetScript("OnClick")(btn, "LeftButton", false) end
local function debuff(seconds)
    WoW.auras.HARMFUL = { { name = "Recently Bandaged", spellId = 11196, expirationTime = GetTime() + seconds } }
    WoW.fire("UNIT_AURA", "player")
end
local function channel(spell) WoW.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-guid", spell) end
local function result(i) local r = d:Result(i); return r and r.check, r and r.checkDetail end
local function passed(i, msg)
    local c, detail = result(i)
    eq(c, "PASS", msg .. " (" .. tostring(detail) .. ")")
end
local function reset()
    if WoW.combat then WoW.leaveCombat() end
    WoW.auras.HARMFUL = {}
    WoW.fire("UNIT_AURA", "player")
    WoW.step(1)
end

-- Steps 1 to 7: checked, bandaged, the refused click, into a fight with
-- the debuff on.
local function intoTheFight()
    d:Start(Probe, "bandage")
    d:Press("Check")
    click()
    debuff(60)
    d:Advance(1)
    click()
    WoW.fire("UI_ERROR_MESSAGE", 50, "You can't do that yet")
    d:Advance(2)
    d:Press("Yes")
    WoW.enterCombat()
    d:Advance(1)
end

-- Apotheca's own login lines are not the probe's.
WoW.chat = {}

------------------------------------------------------------
-- The whole sequence, in one fight
------------------------------------------------------------
d:Start(Probe, "bandage")
d:Press("Check")
passed(1, "step 1: armed, in colour, no debuff, out of combat")
eq(d:At(), 3, "the baseline runs by itself: waiting for the first bandage")
click()
debuff(60)
d:Advance(1)
passed(3, "step 3: Recently Bandaged greys the button, which stays armed, its end known")
click()
WoW.fire("UI_ERROR_MESSAGE", 50, "You can't do that yet")
d:Advance(2)
passed(5, "step 5: no bandage started while the debuff is on")
check(tostring(select(2, result(5))):find("You can't do that yet", 1, true), "and the client's message is recorded")
d:Press("Yes")
combatAuraReads = 0
WoW.enterCombat()
d:Advance(1)
passed(7, "step 7: in combat, grey and armed")
d:Advance(30)
eq(d:At(), 8, "30 s in: still waiting for the colour")
WoW.auras.HARMFUL = {}                         -- the client drops the debuff
d:Advance(31)
passed(8, "step 8: in colour again, same fight, armed")
click()
channel(BANDAGE_SPELL)
d:Advance(2)
passed(10, "step 10: the click in the same fight starts the bandage's own channel")
eq(d:Result(11).status, "skipped", "the spell read: no question needed")
eq(d:At(), 12, "on to the errors question")
eq(combatAuraReads, 0, "no aura read attempted in combat by the probe or the addon")
d:Press("No")
eq(d:At(), 13, "the last step: reload")

------------------------------------------------------------
-- Negative cases
------------------------------------------------------------
-- A bandage started by the "refused" click fails step 5.
reset()
d:Start(Probe, "bandage")
d:Press("Check")
click()
debuff(60)
d:Advance(1)
click()
channel(BANDAGE_SPELL)
d:Advance(2)
eq(result(5), "FAIL", "a bandage started while debuffed: step 5 fails")

-- Combat ending before the colour (the update after combat would re-arm
-- the button) fails step 8, even when the next fight comes back in colour.
reset()
intoTheFight()
passed(7, "a second run reaches the fight")
WoW.leaveCombat()
WoW.auras.HARMFUL = {}
WoW.step(1)
WoW.enterCombat()
d:Advance(2)
local c, detail = result(8)
eq(c, "FAIL", "combat ended mid-test: step 8 fails")
check(tostring(detail):find("Combat ended", 1, true), "and says to start again")

-- Another channeled spell after the click fails step 10.
reset()
intoTheFight()
WoW.auras.HARMFUL = {}
d:Advance(61)
passed(8, "a third run reaches the colour")
click()
channel(12051)                                 -- Evocation, not the bandage
d:Advance(2)
eq(result(10), "FAIL", "an unrelated channel: step 10 fails")
eq(d:Result(11).status, "skipped", "and no question: the spell read")

-- A secret spell ID: step 10 passes on the channel, the owner confirms.
reset()
intoTheFight()
WoW.auras.HARMFUL = {}
d:Advance(61)
click()
channel(WoW.Secret(BANDAGE_SPELL))
d:Advance(2)
passed(10, "a secret spell ID: step 10 passes on a channel, pending the owner's word")
eq(d:At(), 11, "the question shows")
d:Press("Yes")
eq(d:Result(11).status, "yes", "the owner's confirmation is the record")

eq(#WoW.chat, 0, "the probe writes nothing to chat")
done("test_bandageprobe")
