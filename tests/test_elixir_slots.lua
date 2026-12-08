-- #136: a scroll's buff and an elixir's can share a name (Agility, Armor).
-- A running Scroll of Agility no longer fills the Elixir slot by name, in
-- the resolver and in the UNIT_AURA change detector alike; an elixir's own
-- buff still does, also by its localized name under another spell ID.
-- #146: an item fitting both elixir slots goes to the first slot only when
-- that slot offers it: with the first slot's buff running, the second.
-- #139: with Elixir / Flask buttons off, an aura change requests no full
-- update; turning them on resolves at once.

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

-- Level 60: every item here is usable (#133's rank checks).
WoW.level = 60
H.loadAddon()

local B = Apotheca.buttons
local function roleIs(cls, lfg) WoW.class, WoW.lfgRoles = cls, lfg ; Apotheca.UpdateAllButtons() end
local function bagsHold(items)
    WoW.bags[0], WoW.bags[1] = {}, {}
    for i, it in ipairs(items) do WoW.AddItem(0, i, it[1], 3, it[2]) end
end
local function aurasAre(list)
    WoW.auras.HELPFUL = {}
    for _, a in ipairs(list) do WoW.SetAura("HELPFUL", a[1], a[2]) end
end
-- An aura change as the client delivers it: the event, then the deferred
-- update (if one was asked for) on the next frames.
local function auraEvent() WoW.fire("UNIT_AURA", "player") ; WoW.step(0.1) ; WoW.step(0.1) end
local function updates() return Apotheca._updateSeq or 0 end
local function offered(key) return B[key]:IsShown() and B[key].itemID or nil end

-- The shared names, as the 71309 scan has them (docs/forever-consumables-71309.tsv).
WoW.spellNames[8116], WoW.spellNames[11328] = "Agility", "Agility"   -- Scroll of Agility II, Elixir of Agility
WoW.spellNames[8091], WoW.spellNames[11349] = "Armor", "Armor"       -- Scroll of Protection, Elixir of Defense

------------------------------------------------------------
-- #136: Agility (the Agility damage profile)
------------------------------------------------------------
bagsHold({ { 8949, "Elixir of Agility" }, { 1477, "Scroll of Agility II" } })
aurasAre({})
roleIs("ROGUE", { damage = true })
eq(offered("battle"), 8949, "no buff: the Elixir slot offers Elixir of Agility")

aurasAre({ { "Agility", 8116 } })                        -- Scroll of Agility II
auraEvent()
eq(offered("battle"), 8949, "a running Agility scroll doesn't fill the Elixir slot")
eq(Apotheca._lastElixRes.hasBattle, false, "the resolver: no elixir buff")
check(not Apotheca.ElixirBuffStateChanged(), "the detector agrees: nothing changed")
local n = updates()
auraEvent()
eq(updates(), n, "so another aura event asks for no update")

aurasAre({ { "Agility", 8116 }, { "Agility", 11328 } })  -- the elixir drunk too
auraEvent()
eq(offered("battle"), nil, "the elixir's own buff fills the slot")
eq(Apotheca._lastElixRes.hasBattle, true, "the resolver: elixir buff")

aurasAre({ { "Agility", 8116 } })                        -- the elixir expires
auraEvent()
eq(offered("battle"), 8949, "the elixir expires, the scroll still runs: the slot returns")

-- The localized fallback stays for a buff that isn't a scroll's: an
-- elixir aura under another spell ID, by its name.
aurasAre({ { "Agility", 9999999 } })
auraEvent()
eq(offered("battle"), nil, "an Agility aura that isn't a scroll's: the elixir, by name")
aurasAre({ { "Agility", 8116 }, { "Agility", 9999999 } })
auraEvent()
eq(offered("battle"), nil, "with a scroll of the same name running too: still the elixir")
aurasAre({})
auraEvent()
eq(offered("battle"), 8949, "gone: offered again")

------------------------------------------------------------
-- #136: Armor (the Tank profile's first elixir slot)
------------------------------------------------------------
bagsHold({ { 8951, "Elixir of Defense" } })
aurasAre({})
roleIs("WARRIOR", { tank = true })
eq(offered("battle"), 8951, "a tank: Elixir of Defense")
aurasAre({ { "Armor", 8091 } })                          -- Scroll of Protection
auraEvent()
eq(offered("battle"), 8951, "a running Protection scroll (Armor) doesn't fill the slot")
check(not Apotheca.ElixirBuffStateChanged(), "and the detector agrees")
aurasAre({ { "Armor", 8091 }, { "Armor", 11349 } })
auraEvent()
eq(offered("battle"), nil, "the elixir's own Armor buff fills it")
aurasAre({ { "Armor", 8091 } })
auraEvent()
eq(offered("battle"), 8951, "the elixir expires, the scroll still runs: the slot returns")

------------------------------------------------------------
-- #146: Elixir of the Sages fits both healer slots
------------------------------------------------------------
-- Healer: first slot healing, intellect; second mp5, spirit. Sages is
-- Intellect and Spirit.
bagsHold({ { 13447, "Elixir of the Sages" } })
aurasAre({})
roleIs("PRIEST", { healer = true })
eq(offered("battle"), 13447, "both slots free: Sages takes the first")
eq(offered("guardian"), nil, "and isn't shown twice")

aurasAre({ { "Cleric's Elixir", 1250925 } })             -- the first slot's buff
auraEvent()
eq(offered("battle"), nil, "Cleric's Elixir running: the first slot offers nothing")
eq(offered("guardian"), 13447, "Sages goes to the second slot instead of vanishing")

aurasAre({ { "Cleric's Elixir", 1250925 }, { "Elixir of the Sages", 17535 } })
auraEvent()
eq(offered("guardian"), nil, "Sages drunk: both slots filled")

-- Both items, no buffs: first-slot priority, each item once.
bagsHold({ { 13447, "Elixir of the Sages" }, { 250332, "Cleric's Elixir" } })
aurasAre({})
Apotheca.UpdateAllButtons()
eq(offered("battle"), 250332, "both free: Cleric's Elixir first (healing)")
eq(offered("guardian"), 13447, "and Sages second")
aurasAre({ { "Cleric's Elixir", 1250925 } })
auraEvent()
eq(offered("battle"), nil, "Cleric's running: the first slot is empty")
eq(offered("guardian"), 13447, "Sages on the second")

------------------------------------------------------------
-- #139: Elixir / Flask buttons off, a flask running
------------------------------------------------------------
bagsHold({ { 13511, "Flask of Distilled Wisdom" } })
aurasAre({ { "Distilled Wisdom", 17627 } })
Apotheca.UpdateAllButtons()
eq(Apotheca._lastElixRes.hasFlask, true, "on: the flask is seen running")
local prof = ApothecaDB.profiles[ApothecaDB.activeProfile]
prof.elixirs.enabled = false
Apotheca.UpdateAllButtons()
eq(offered("flask"), nil, "off: no flask button")
n = updates()
for i = 1, 5 do
    aurasAre({ { "Distilled Wisdom", 17627 }, { "Mark of the Wild", 9885 + (i % 2) } })
    auraEvent()
end
eq(updates(), n, "off: five unrelated aura changes, no full update")
aurasAre({})                                            -- even the flask ending
auraEvent()
eq(updates(), n, "off: the flask ending asks for none either")

-- Turned on through the option: resolved at once.
aurasAre({ { "Distilled Wisdom", 17627 } })
local panel = Apotheca.optionsPanel
panel._scripts.OnShow(panel)
local box
for _, f in ipairs(H.framesWithTemplate("InterfaceOptionsCheckButtonTemplate")) do
    if f.Text and type(f.Text:GetText()) == "string" and f.Text:GetText():find("Enable Elixir / Flask", 1, true) == 1 then box = f end
end
check(box and not box:GetChecked(), "the option shows off")
box:SetChecked(true)
box:GetScript("OnClick")(box)
eq(prof.elixirs.enabled, true, "ticked: on")
eq(Apotheca._lastElixRes.hasFlask, true, "the running flask is resolved at once")
eq(offered("flask"), nil, "so no flask is offered")

-- On: unrelated changes cost nothing, the flask's end and return do.
n = updates()
for i = 1, 5 do
    aurasAre({ { "Distilled Wisdom", 17627 }, { "Mark of the Wild", 9885 + (i % 2) } })
    auraEvent()
end
eq(updates(), n, "on: unrelated aura changes, no full update")
aurasAre({})
auraEvent()
eq(updates(), n + 1, "the flask expires: one update")
eq(offered("flask"), 13511, "and the flask is offered")
aurasAre({ { "Distilled Wisdom", 17627 } })
auraEvent()
eq(updates(), n + 2, "drunk again: one update")
eq(offered("flask"), nil, "the slot is filled")

done("test_elixir_slots")
