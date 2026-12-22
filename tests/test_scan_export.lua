-- Tools/export_scan.lua records whether a scan is a whole data set (#141):
-- its first line says COMPLETE only when /fp apo scan2 finished on the
-- scan's own build. A first pass alone, a pass a /reload cut short, or a
-- pass from another build is INCOMPLETE (exit 2), and build_item_tables.py
-- refuses it (tests/test_item_inputs.py).

dofile("tests/wow_stubs.lua")

local dir = (os.getenv("RUNNER_TEMP") or os.getenv("TEMP") or os.getenv("TMPDIR") or "/tmp"):gsub("\\", "/")
local svPath, tsvPath = dir .. "/apo_test_scan_sv.lua", dir .. "/apo_test_scan.tsv"

-- A SavedVariables file holding this itemScan.
local function writeSV(scan)
    local f = assert(io.open(svPath, "w"))
    f:write("ApothecaProbeDB = { itemScan = { build = ", string.format("%q", scan.build), ",\n")
    f:write("  items = { [13444] = { s = 1, st = \"Potion\", n = \"Major Mana Potion\", sp = 17531,\n")
    f:write("    spn = \"Restore Mana\", c = 0, t = { \"Major Mana Potion\", \"Use: Restores 1350 to 2250 mana.\" } },\n")
    f:write("    [5514] = { s = 0, st = \"Miscellaneous\", n = \"Mana Agate\", sp = 5405, spn = \"Replenish Mana\",\n")
    f:write("    c = 4, t = { \"Mana Agate\" }, d = \"Restores 375 to 625 mana.\" } },\n")
    if scan.pass then
        f:write("  spellPass = { build = ", string.format("%q", scan.pass.build), ", done = ",
                tostring(scan.pass.done))
        if scan.pass.done then f:write(", items = 1, still = 0") end
        if scan.pass.settled ~= nil then f:write(", settled = ", tostring(scan.pass.settled)) end
        f:write(" },\n")
    end
    f:write("} }\n")
    f:close()
end

-- Runs the exporter in its own environment (the kit's strict globals
-- never see the SavedVariables it loads); returns its exit code (nil when
-- it didn't call os.exit) and the file it wrote, as lines.
local function export()
    local env
    env = setmetatable({
        arg = { svPath, tsvPath },
        print = function() end,
        os = { exit = function(code) error({ exit = code }, 0) end },
        dofile = function(p)
            local chunk = assert(loadfile(p))
            setfenv(chunk, env)
            return chunk()
        end,
    }, { __index = function(_, k) return rawget(_G, k) end })
    local chunk = assert(loadfile("Tools/export_scan.lua"))
    setfenv(chunk, env)
    local ok, err = pcall(chunk)
    local code
    if not ok then
        check(type(err) == "table", "the exporter ran without an error: " .. tostring(err))
        code = type(err) == "table" and err.exit or "error"
    end
    local lines = {}
    for l in io.lines(tsvPath) do lines[#lines + 1] = l end
    return code, lines
end

-- The generator's header test (build_item_tables.py HEADER).
local function header(line)
    return line:match("^# (%u+) build (%d+):")
end

-- A first pass alone: no spell pass recorded.
writeSV({ build = "71309" })
local code, lines = export()
eq(code, 2, "a first pass alone: exit 2")
local state, build = header(lines[1])
eq(state, "INCOMPLETE", "a first pass alone is INCOMPLETE")
eq(build, "71309", "with the scan's build")
check(lines[1]:find("no spell-text pass", 1, true), "and says why: " .. lines[1])
eq(#lines, 3, "the rows are still written, to be read")

-- A /reload during /fp apo scan2: the pass was saved unfinished.
writeSV({ build = "71309", pass = { build = "71309", done = false } })
code, lines = export()
eq(code, 2, "an interrupted spell pass: exit 2")
eq(header(lines[1]), "INCOMPLETE", "an interrupted spell pass is INCOMPLETE")
check(lines[1]:find("did not finish", 1, true), "and says why: " .. lines[1])

-- A finished pass, but from another build than the scan.
writeSV({ build = "71309", pass = { build = "71037", done = true } })
code, lines = export()
eq(code, 2, "a pass from another build: exit 2")
eq(header(lines[1]), "INCOMPLETE", "a pass from another build is INCOMPLETE")
check(lines[1]:find("from build 71037", 1, true), "and names it: " .. lines[1])

-- A finished pass whose texts never settled, or from a probe before #162.
for _, settled in ipairs({ "none", "false" }) do
    local pass = { build = "71309", done = true }
    if settled == "false" then pass.settled = false end
    writeSV({ build = "71309", pass = pass })
    code, lines = export()
    eq(code, 2, "a pass that did not settle (" .. settled .. "): exit 2")
    eq(header(lines[1]), "INCOMPLETE", "is INCOMPLETE")
    check(lines[1]:find("stopped changing", 1, true), "and says why: " .. lines[1])
end

-- The whole data set: the pass finished on the scan's build, and settled.
writeSV({ build = "71309", pass = { build = "71309", done = true, settled = true } })
code, lines = export()
eq(code, nil, "a finished pass on the same build: exit 0")
state, build = header(lines[1])
eq(state, "COMPLETE", "it is COMPLETE")
eq(build, "71309", "with the scan's build")
eq(lines[1], "# COMPLETE build 71309: 2 items; spell-text pass done: 1 loaded, 0 still without text",
   "the header line")
eq(lines[2], "5514\t0\tMiscellaneous\tMana Agate\t5405\tReplenish Mana\tMana Agate || DESC: Restores 375 to 625 mana.\t4",
   "rows as before, sorted, the description appended, the class last")
eq(lines[3], "13444\t1\tPotion\tMajor Mana Potion\t17531\tRestore Mana\tMajor Mana Potion | Use: Restores 1350 to 2250 mana.\t0",
   "a consumable's row")

os.remove(svPath)
os.remove(tsvPath)
done("test_scan_export")
