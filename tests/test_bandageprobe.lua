-- /fp steps apo bandage (#134): the in-game check that a Bandage button
-- greyed by Recently Bandaged stays armed, is refused by the client, and
-- uses a bandage in combat once the debuff ends. Walked with ForeverProbe's
-- steps driver. Local only: ForeverProbe is private, so CI skips this file.

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

WoW.level = 60
WoW.AddItem(0, 1, 14530, 10, "Heavy Runecloth Bandage")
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
local function passed(i, msg)
    local r = d:Result(i)
    eq(r and r.check, "PASS", msg .. " (" .. tostring(r and r.checkDetail) .. ")")
end

-- Apotheca's own login lines are not the probe's.
WoW.chat = {}
d:Start(Probe, "bandage")
d:Press("Check")
passed(1, "step 1: armed, in colour, no debuff, out of combat")
eq(d:At(), 3, "the baseline runs by itself: waiting for the first bandage")

-- Step 3: the first bandage. The secure click does nothing in the stub; the
-- debuff it gives comes from the test.
click()
debuff(60)
d:Advance(1)
passed(3, "step 3: Recently Bandaged greys the button, which stays armed, its end known")

-- Step 5: the refused click.
click()
WoW.fire("UI_ERROR_MESSAGE", 50, "You can't do that yet")
d:Advance(2)
passed(5, "step 5: no bandage started while the debuff is on")
check(tostring(d:Result(5).checkDetail):find("You can't do that yet", 1, true),
    "and the client's message is recorded")
d:Press("Yes")

-- Step 7: combat, debuff still on.
WoW.enterCombat()
d:Advance(1)
passed(7, "step 7: in combat, grey and armed")

-- Step 8: the debuff ends mid-fight.
d:Advance(30)
eq(d:At(), 8, "30 s in: still waiting for the colour")
WoW.auras.HARMFUL = {}
d:Advance(31)
passed(8, "step 8: in colour again, in combat, armed")

-- Step 10: the bandage in combat.
click()
WoW.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-guid", 18610)
d:Advance(2)
passed(10, "step 10: the click in combat starts a bandage")
d:Press("No")
eq(d:At(), 12, "the last step: reload")

-- A refused click that started a bandage anyway fails step 5.
WoW.leaveCombat()
WoW.step(1)
d:Start(Probe, "bandage")
d:Press("Check")
click()
debuff(60)
d:Advance(1)
click()
WoW.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-guid", 18610)
d:Advance(2)
eq(d:Result(5).check, "FAIL", "a bandage started while debuffed: step 5 fails")

eq(#WoW.chat, 0, "the probe writes nothing to chat")
done("test_bandageprobe")
