-- #6: grey recovery icons while the resource they restore is full. The
-- client colours the icon by a curve it evaluates itself; the addon never
-- sees the number (health is secret even out of combat on Forever).
-- Assertions read what the TEXTURE would be drawn with (_drawn), set only
-- through the addon's own event paths.

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

WoW.AddItem(0, 1, 4604, 5, "Forest Mushroom Cap")        -- food: health only
WoW.AddItem(0, 2, 159, 5, "Refreshing Spring Water")     -- drink: mana only
-- Level 60: the items here need up to level 50 (#133: the bar offers
-- only what the character can use).
WoW.level = 60
H.loadAddon()

local food, drink = Apotheca.buttons.food, Apotheca.buttons.drink
local grey = Apotheca.API.FULL_GREY
local function drawn(btn) return btn.icon._drawn and btn.icon._drawn[1] end
local function near(a, b) return a and math.abs(a - b) < 1e-6 end

eq(food.itemID, 4604, "the Food button holds the mushroom")
eq(drink.itemID, 159, "the Drink button holds the water")

-- Full health and mana, after a bar update: both drawn grey, and the
-- addon itself only ever held secret channels.
WoW.health, WoW.power = 1000, 1000
Apotheca.UpdateAllButtons()
check(near(drawn(food), grey), "at full health the food icon is drawn grey")
check(near(drawn(drink), grey), "at full mana the drink icon is drawn grey")
check(WoW.IsSecret(food.icon._vertex[1]), "the addon passed secret channels, never numbers")

-- Damage: UNIT_HEALTH alone repaints (no direct call).
WoW.health = 700
WoW.fire("UNIT_HEALTH", "player")
check(near(drawn(food), 1), "after damage, UNIT_HEALTH repaints the food icon white")
check(near(drawn(drink), grey), "the drink icon stays grey: mana is still full")

-- Mana spent: UNIT_POWER_UPDATE repaints the drink.
WoW.power = 400
WoW.fire("UNIT_POWER_UPDATE", "player")
check(near(drawn(drink), 1), "after spending mana, UNIT_POWER_UPDATE repaints the drink white")

-- One hit point short of full is white, not dimmed.
WoW.health = 999
WoW.fire("UNIT_HEALTH", "player")
check(drawn(food) > 0.99, "one point below full the food icon is still (almost) white")

-- An incoming heal must not grey the icon before it lands.
WoW.health, WoW.incomingHeal = 700, 500
WoW.fire("UNIT_HEALTH", "player")
eq(WoW.lastPredicted, false, "health is read without predicted heals")
check(near(drawn(food), 1), "so an incoming heal does not grey the food icon early")
WoW.incomingHeal = 0

-- In combat it still follows (display only, no secure attribute).
WoW.enterCombat()
WoW.health = 1000
WoW.fire("UNIT_HEALTH", "player")
check(near(drawn(food), grey), "in combat, healed to full, the food icon greys again")
WoW.leaveCombat()

-- Items restoring both are never greyed (useful while one is not full).
WoW.AddItem(0, 3, 13724, 5, "Enriched Manna Biscuit")   -- 2065 health + 4240 mana
WoW.bags[0][1] = nil
WoW.health, WoW.power = 1000, 400
Apotheca.UpdateAllButtons()
eq(food.itemID, 13724, "the Food button now holds the Enriched Manna Biscuit")
check(near(drawn(food), 1), "at full health but missing mana, the biscuit is NOT greyed")
check(Apotheca._RESTORES_BOTH[18253], "a rejuvenation potion counts as restoring both")

-- Turned off: plain white.
WoW.bags[0][3] = nil
WoW.AddItem(0, 1, 4604, 5, "Forest Mushroom Cap")
Apotheca.UpdateAllButtons()
ApothecaDB.profiles[ApothecaDB.activeProfile].fullTint = false
WoW.fire("UNIT_HEALTH", "player")
check(near(drawn(food), 1), "with the option off, the icon is plain white")
ApothecaDB.profiles[ApothecaDB.activeProfile].fullTint = true

-- A client that refuses the curve: white, and no error.
WoW.curvesRefused = true
local ok = pcall(WoW.fire, "UNIT_HEALTH", "player")
check(ok, "a refused curve does not raise")
check(near(drawn(food), 1), "and the icon is left white")
WoW.curvesRefused = false

-- Review of #13 -------------------------------------------------------

-- A druid's energy tick is no mana change: nothing is repainted.
WoW.bags[0] = WoW.bags[0] or {}
WoW.AddItem(0, 1, 4604, 5, "Forest Mushroom Cap")
WoW.AddItem(0, 2, 159, 5, "Refreshing Spring Water")
WoW.health, WoW.power = 1000, 1000
Apotheca.UpdateAllButtons()
drink.icon._drawn = nil
WoW.fire("UNIT_POWER_UPDATE", "player", "ENERGY")
eq(drink.icon._drawn, nil, "an ENERGY update does not repaint the mana buttons")
WoW.fire("UNIT_POWER_UPDATE", "player", "MANA")
check(near(drawn(drink), grey), "a MANA update does")

-- A new maximum mid-fight ends "full" without any current-value event.
WoW.enterCombat()
WoW.powerMax = 1200                  -- Arcane Intellect lands; mana stays 1000
WoW.fire("UNIT_MAXPOWER", "player", "MANA")
check(near(drawn(drink), 1), "in combat, UNIT_MAXPOWER repaints the drink white")
WoW.leaveCombat()
WoW.powerMax = 1000

-- Large pools: one point short of full is not visibly dimmed.
WoW.powerMax, WoW.power = 14000, 13999
WoW.fire("UNIT_POWER_UPDATE", "player", "MANA")
check(drawn(drink) > 0.99, "at 13999 / 14000 mana the drink icon is still white")
WoW.powerMax, WoW.power = 1000, 1000

-- The bandage greys at full health too (it restores health).
WoW.AddItem(0, 4, 1251, 5, "Linen Bandage")
Apotheca.UpdateAllButtons()
local bandage = Apotheca.buttons.bandage
check(bandage and near(drawn(bandage), grey), "at full health the bandage icon is grey")

-- After a right-click alternate swap, the tint follows the item SHOWN.
-- Primary: Sunrise Omelette (2451 health, health only, plain food on 70009;
-- Filet o' Flank became Well Fed food, and feasts are not food); the
-- root (750 + mana, below the omelette) is only the alternate, so the swap is what changes
-- the icon.
WoW.AddItem(0, 3, 17747, 5, "Razorlash Root")
WoW.AddItem(0, 5, 238639, 5, "Sunrise Omelette")
WoW.power = 400
Apotheca.UpdateAllButtons()
eq(food.itemID, 238639, "the primary food is the health-only Sunrise Omelette")
check(near(drawn(food), grey), "which is greyed at full health")
StaticPopupDialogs["APOTHECA_ALT_ASK"].OnAccept({ data = { btnKey = "food", altItemID = 17747 } })
WoW.fire("UNIT_HEALTH", "player")
check(near(drawn(food), 1), "the alt-swapped root (restores both) is not greyed at full health")

-- The unguarded body is not public.
eq(Apotheca._UpdateAllButtons, nil, "the secure-writing body has no public entry point")

-- An empty button is never greyed.
WoW.bags[0] = nil
Apotheca.UpdateAllButtons()
eq(food.itemID, nil, "no food in bags")
check(near(drawn(food), 1), "the empty Food button is white")

-- Secret colour channels never leave ApothecaCompat.lua (Codex review of
-- #13: `r ~= nil` on a secret throws, and Lua 5.1 cannot make this stub
-- throw on it). So check it structurally: no API function hands a colour
-- back, and only the compat file may call the curve functions.
eq(Apotheca.API.FullnessColor, nil, "no API function returns a (secret) colour")
for _, file in ipairs({ "Apotheca.lua", "Apotheca_Options.lua", "ApothecaItems.lua" }) do
    local src = assert(io.open(file)):read("*a")
    for _, name in ipairs({ "UnitHealthPercent", "UnitPowerPercent", "GetRGB", "CreateColorCurve" }) do
        check(not src:find(name, 1, true), file .. " does not call " .. name .. " (compat only)")
    end
end

done("test_tint")
