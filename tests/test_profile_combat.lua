-- #143: a profile switch is refused in combat, as the debug toggle is. The
-- secure buttons can't change until combat ends, so a switch to a profile
-- with debug on would advertise "not consumed" over a button that still
-- uses its item, and one with the bar off would leave its keys armed.

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

WoW.level = 60
WoW.AddItem(0, 1, 13444, 5, "Major Mana Potion")
H.loadAddon({ savedDB = {
    activeProfile = "Global",
    profiles = {
        Global   = {},
        DebugOn  = { debug = true },
        BarOff   = { enabled = false },
    },
}, savedCharDB = { profile = "Global" } })

local mana = Apotheca.buttons.mana
local function armed() return mana:GetAttribute("type") == "item" and mana:GetAttribute("item") == "item:13444" end
-- What the player is told and what a click does agree: debug mode (the
-- tooltip's "will not be consumed") never sits over an armed button.
local function consistent(msg)
    if Apotheca.GetDB().debug then
        eq(mana:GetAttribute("type"), nil, msg .. ": debug shown, so the click uses nothing")
    else
        check(armed(), msg .. ": no debug, so the click uses the potion")
    end
end

Apotheca.UpdateAllButtons()
eq(Apotheca.GetActiveProfileKey(), "Global", "starts on Global")
check(armed(), "the mana potion is armed")

------------------------------------------------------------
-- Normal to debug
------------------------------------------------------------
WoW.enterCombat()
eq(Apotheca.SetProfile("DebugOn"), false, "in combat: the switch is refused")
eq(Apotheca.GetActiveProfileKey(), "Global", "the active profile is unchanged")
eq(ApothecaCharDB.profile, "Global", "and so is the saved choice")
eq(Apotheca.GetDB().debug, false, "debug still reads off")
consistent("refused in combat")
WoW.leaveCombat()
WoW.step(0.3)
eq(Apotheca.GetActiveProfileKey(), "Global", "after combat: still Global (refused, not deferred)")
consistent("after combat")

eq(Apotheca.SetProfile("DebugOn"), true, "out of combat: switched")
eq(ApothecaCharDB.profile, "DebugOn", "and saved")
eq(mana:GetAttribute("type"), nil, "debug profile: the button uses nothing")
consistent("on the debug profile")

-- Debug back to normal is refused in combat too: the button stays a dry run.
WoW.enterCombat()
eq(Apotheca.SetProfile("Global"), false, "debug to normal in combat: refused")
consistent("debug kept in combat")
WoW.leaveCombat()
WoW.step(0.3)
consistent("debug kept after combat")
eq(Apotheca.SetProfile("Global"), true, "out of combat: back to Global")
consistent("back on Global")

------------------------------------------------------------
-- Enabled to disabled
------------------------------------------------------------
WoW.enterCombat()
eq(Apotheca.SetProfile("BarOff"), false, "to a profile with the bar off, in combat: refused")
eq(Apotheca.GetDB().enabled, true, "the bar still reads on")
check(armed(), "and its potion stays armed, as the profile in use says")
WoW.leaveCombat()
WoW.step(0.3)
eq(Apotheca.GetActiveProfileKey(), "Global", "after combat: still Global")
check(armed(), "still armed")
eq(Apotheca.SetProfile("BarOff"), true, "out of combat: switched")
eq(mana:GetAttribute("item"), nil, "the bar off: its key uses nothing")
eq(Apotheca.SetProfile("Global"), true, "and back")
check(armed(), "armed again on Global")

------------------------------------------------------------
-- The options checkbox follows the refusal
------------------------------------------------------------
local panel = Apotheca.optionsPanel
panel._scripts.OnShow(panel)
local charCB
for _, f in ipairs(H.framesWithTemplate("InterfaceOptionsCheckButtonTemplate")) do
    if f.Text and type(f.Text:GetText()) == "string"
            and f.Text:GetText():find("Use character-specific profile", 1, true) == 1 then
        charCB = f
    end
end
check(charCB ~= nil, "the character-specific checkbox exists")
local charKey = Apotheca.GetCharProfileKey()
ApothecaDB.profiles[charKey] = { debug = true }
check(not charCB:GetChecked(), "on Global: unticked")

WoW.enterCombat()
charCB:SetChecked(true)
charCB:GetScript("OnClick")(charCB)
eq(Apotheca.GetActiveProfileKey(), "Global", "ticked in combat: refused")
check(not charCB:GetChecked(), "and the box is unticked again")
consistent("after the refused tick")
WoW.leaveCombat()
WoW.step(0.3)

charCB:SetChecked(true)
charCB:GetScript("OnClick")(charCB)
eq(Apotheca.GetActiveProfileKey(), charKey, "ticked out of combat: the character's profile")
check(charCB:GetChecked(), "the box stays ticked")
consistent("on the character's debug profile")

done("test_profile_combat")
