-- export_scan.lua - turn an /fp apo scan + /fp apo scan2 SavedVariables file into a
-- TSV for Tools/build_item_tables.py.
--
--   lua5.1 Tools/export_scan.lua <WTF>/Account/<id>/SavedVariables/ApothecaProbe.lua docs/forever-consumables-<build>.tsv
--
-- Scans made before the probe had its own SavedVariable are in Apotheca.lua.
--
-- The file starts with one "#" line (#141): COMPLETE or INCOMPLETE, the
-- scan's build, and the spell-text pass's state. COMPLETE needs that pass
-- (/fp apo scan2) to have finished on this scan's build: a first pass alone,
-- or one a /reload cut short, has items with no Use text that the generator
-- would leave out without a word. It also needs the pass to have read every
-- item again until nothing changed (`settled`, #162). An INCOMPLETE scan is still written, so
-- it can be read, but the exit status is 2 and the generator refuses it.
--
-- Columns: id, subClassID, subType, name, spellID, spellName, tooltip lines
-- joined by " | " (the spell description is appended as "|| DESC: ..."),
-- classID (#123: 0 a consumable, 4 an unequippable Armor > Miscellaneous
-- item such as Mana Agate; a TSV from before #123 has no such column).
dofile(arg[1])
local scan = (ApothecaProbeDB and ApothecaProbeDB.itemScan) or (ApothecaDB and ApothecaDB.itemScan)
assert(scan, "no itemScan in " .. arg[1] .. " - run /fp apo scan and /fp apo scan2, then /reload")
local ids = {}
for id in pairs(scan.items) do ids[#ids + 1] = id end
table.sort(ids)

-- The spell pass: absent (first pass only, or a probe from before #141),
-- unfinished (a /reload during it), another build's, or done.
local pass, why = scan.spellPass, nil
if type(pass) ~= "table" then
    why = "no spell-text pass recorded: run /fp apo scan2, then /reload"
elseif tostring(pass.build) ~= tostring(scan.build) then
    why = "the spell-text pass is from build " .. tostring(pass.build) .. ": run /fp apo scan2 again"
elseif pass.done ~= true then
    why = "the spell-text pass did not finish (a /reload during /fp apo scan2): run it again"
elseif pass.settled ~= true then
    -- #162: a text read before a spell it embeds had loaded has a silent gap.
    why = "the texts were not read again until they stopped changing: run /fp apo scan2 with the current probe"
end
local header
if why then
    header = string.format("# INCOMPLETE build %s: %d items; %s", tostring(scan.build), #ids, why)
else
    header = string.format("# COMPLETE build %s: %d items; spell-text pass done: %d loaded, %d still without text",
        tostring(scan.build), #ids, tonumber(pass.items) or 0, tonumber(pass.still) or 0)
end

local out = assert(io.open(arg[2], "w"))
out:write(header, "\n")
for _, id in ipairs(ids) do
    local e = scan.items[id]
    local t = (e.t and table.concat(e.t, " | ") or "") .. (e.d and (" || DESC: " .. e.d) or "")
    out:write(id, "\t", tostring(e.s), "\t", tostring(e.st), "\t", tostring(e.n), "\t",
              tostring(e.sp), "\t", tostring(e.spn), "\t", (t:gsub("[\t\r\n]", " ")), "\t",
              tostring(e.c or 0), "\n")
end
out:close()
print(#ids .. " items from build " .. tostring(scan.build))
if why then
    print("INCOMPLETE scan: " .. why)
    os.exit(2)
end
