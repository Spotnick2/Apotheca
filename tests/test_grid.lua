-- #144: the shared grid (Apotheca.GridLayout) fills a vertical bar down
-- each column: six buttons in two columns are 1-3 then 4-6, where they used
-- to go across (1 and 2 side by side). Horizontal is unchanged. Each button's
-- own anchor is checked, for full, partial and single columns, the main
-- bar with a custom order, and the profession bar's vertical default.

dofile("tests/wow_stubs.lua")
local H = dofile("tests/harness.lua")

WoW.class, WoW.level, WoW.lfgRoles = "PRIEST", 60, { healer = true }
WoW.AddItem(0, 1, 13444, 5, "Major Mana Potion")
WoW.AddItem(0, 2, 13446, 5, "Major Healing Potion")
WoW.AddItem(0, 3, 8952, 5, "Roasted Quail")
WoW.AddItem(0, 4, 8766, 5, "Morning Glory Dew")
WoW.AddItem(0, 5, 14530, 5, "Heavy Runecloth Bandage")
WoW.AddItem(0, 6, 6948, 1, "Hearthstone")             -- the profession bar
for _, id in ipairs({ 2550, 3273, 7620 }) do WoW.knownSpells[id] = true end  -- Cooking, First Aid, Fishing
H.loadAddon()

local SIZE, GAP = 36, 3
local STEP = SIZE + GAP

-- A button's offset from its frame's top left.
local function at(btn)
    local p, rel, rp, x, y = btn:GetPoint()
    assert(p == "TOPLEFT" and rp == "TOPLEFT", "anchored by the top left")
    return x, y
end
-- Every button where (col, row) says, relative to the first one, with the
-- frame sized for `cols` x `rows`.
local function placed(what, frame, buttons, cells, cols, rows, inset)
    local x0, y0 = at(buttons[1])
    for i, c in ipairs(cells) do
        local x, y = at(buttons[i])
        eq(x - x0, c[1] * STEP, what .. ": button " .. i .. " column")
        eq(y - y0, -c[2] * STEP, what .. ": button " .. i .. " row")
    end
    eq(frame:GetWidth(), inset * 2 + cols * SIZE + (cols - 1) * GAP, what .. ": width")
    eq(frame:GetHeight(), inset * 2 + rows * SIZE + (rows - 1) * GAP, what .. ": height")
end

------------------------------------------------------------
-- GridLayout itself
------------------------------------------------------------
local frame = CreateFrame("Frame", nil, UIParent)
local pool = {}
for _, key in ipairs({ "mana", "health", "food", "drink", "bandage", "bufffood" }) do
    pool[#pool + 1] = Apotheca.buttons[key]
end
local function first(n) local out = {} for i = 1, n do out[i] = pool[i] end return out end
local function lay(n, orientation, rows)
    local list = first(n)
    Apotheca.GridLayout(frame, list, { orientation = orientation, rows = rows,
        iconSize = SIZE, iconPadding = GAP, inset = 0 })
    return list
end

placed("vertical, 6 in 2 columns", frame, lay(6, "VERTICAL", 2),
    { {0,0}, {0,1}, {0,2}, {1,0}, {1,1}, {1,2} }, 2, 3, 0)
local x1, y1 = at(pool[1])
eq(x1, 0, "the first button at the frame's left")
eq(y1, 0, "and top")
placed("vertical, 5 in 2 columns (the second partial)", frame, lay(5, "VERTICAL", 2),
    { {0,0}, {0,1}, {0,2}, {1,0}, {1,1} }, 2, 3, 0)
placed("vertical, one column", frame, lay(4, "VERTICAL", 1),
    { {0,0}, {0,1}, {0,2}, {0,3} }, 1, 4, 0)
placed("vertical, 6 in 3 columns", frame, lay(6, "VERTICAL", 3),
    { {0,0}, {0,1}, {1,0}, {1,1}, {2,0}, {2,1} }, 3, 2, 0)
placed("horizontal, 6 in 2 rows", frame, lay(6, "HORIZONTAL", 2),
    { {0,0}, {1,0}, {2,0}, {0,1}, {1,1}, {2,1} }, 3, 2, 0)
placed("horizontal, 5 in 2 rows (the second partial)", frame, lay(5, "HORIZONTAL", 2),
    { {0,0}, {1,0}, {2,0}, {0,1}, {1,1} }, 3, 2, 0)
placed("horizontal, one row", frame, lay(4, "HORIZONTAL", 1),
    { {0,0}, {1,0}, {2,0}, {3,0} }, 4, 1, 0)

------------------------------------------------------------
-- The main bar, vertical, with a custom order
------------------------------------------------------------
local db = ApothecaDB.profiles[ApothecaDB.activeProfile]
db.orientation, db.rows, db.iconSize, db.iconPadding = "VERTICAL", 2, SIZE, GAP
db.buttonOrder = { "bandage", "drink", "food", "health", "mana" }
Apotheca.UpdateAllButtons()
local onBar = {}
for _, key in ipairs(Apotheca.GetButtonOrder()) do
    if Apotheca.buttons[key]:IsShown() then onBar[#onBar + 1] = key end
end
eq(table.concat(onBar, ",", 1, 5), "bandage,drink,food,health,mana", "the custom order leads")
local list, cells = {}, {}
local rows = math.ceil(#onBar / 2)
for i, key in ipairs(onBar) do
    list[i] = Apotheca.buttons[key]
    cells[i] = { math.floor((i - 1) / rows), (i - 1) % rows }
end
local inset = (ApothecaFrame:GetWidth() - (2 * SIZE + GAP)) / 2
placed("the main bar, " .. #onBar .. " buttons in 2 columns", ApothecaFrame, list, cells, 2, rows, inset)
local bx, _ = at(Apotheca.buttons.bandage)
local dx, dy = at(Apotheca.buttons.drink)
eq(dx, bx, "the second button in the order is under the first, not beside it")

------------------------------------------------------------
-- The profession bar's default: vertical, 2 columns
------------------------------------------------------------
local U = Apotheca.Utility
db.utility.enabled = true
U.Refresh()
WoW.step(0.2)
local keys = {}
for _, a in ipairs(U.Collect()) do keys[#keys + 1] = a.key end
check(#keys >= 3, "the profession bar has several actions: " .. table.concat(keys, ","))
eq(db.utility.orientation, "VERTICAL", "its default is vertical")
eq(db.utility.rows, 2, "in two columns")
local ub, ucells = {}, {}
local urows = math.ceil(#keys / 2)
for i, key in ipairs(keys) do
    ub[i] = U.buttons[key]
    ucells[i] = { math.floor((i - 1) / urows), (i - 1) % urows }
end
local uinset = (U.frame:GetWidth() - (2 * SIZE + GAP)) / 2
placed("the profession bar, " .. #keys .. " actions", U.frame, ub, ucells, 2, urows, uinset)

done("test_grid")
