"""PrepareZones (snd/PrepareZones.lua) in a small simulation of teleports and MappingTheRealm's status call."""
import pathlib

import lupa.lua54 as lupa

MACRO = (pathlib.Path(__file__).resolve().parent.parent / "snd" / "PrepareZones.lua").read_text()

# mtr: how long each zone's map takes: load = seconds to load it, build = seconds to update it (nil: it matches)
SIM = r"""
clock, zone, casting, loadingUntil, combat, log, commands = 0, 100, nil, -1, false, {}, {}
auto = false             -- MappingTheRealm's "automatically build missing zone data"
mtr, visited, teleports, installed, jumpy = {}, {}, 0, true, {}
os = { clock = function() return clock end }
luanet = { load_assembly = function() end }
local function arr(t) return setmetatable({ Length = #t }, { __index = function(_, i) return t[i + 1] end }) end
luanet.make_array = function(_, t) return arr(t) end
luanet.import_type = function(n)
    if n == "System.Type" then return { GetType = function(s) return s end } end
    if n == "System.Object" then return {} end
    error("no such type")
end
local state               -- of the current zone: since, building, finished
local function enter(z) zone = z; visited[#visited + 1] = z; state = { since = clock, mode = "loading" } end
leave = enter
local function step()
    if not state then return end
    mtr[zone] = mtr[zone] or {}
    local m = mtr[zone]
    if state.mode == "loading" and clock - state.since >= (m.load or 4) then
        if m.build and not state.updated then state.mode = auto and "building" or "miss" else state.mode = "finished" end
        state.since = clock
    elseif state.mode == "building" and clock - state.since >= m.build then
        state.mode, state.updated, m.build = "finished", true, nil
        state.since = clock
    elseif state.mode == "finished" and jumpy[zone] and clock - state.since > 1 then
        state.mode, state.since, m.build, jumpy[zone] = "building", clock, 5, nil      -- notices a moved object
    end
end
status = { InvokeFunc = function()
    if not installed then return function() end end          -- what a failed call looks like in a macro
    local s = state or { mode = "finished", since = 0 }
    local b = s.mode == "building" or s.mode == "loading"
    local p = s.mode == "finished" and 1 or s.mode == "miss" and -1 or s.mode == "building" and (clock - s.since) / mtr[zone].build or 0
    local g = s.mode == "finished"
    return zone, g, g or s.mode == "building", g, b, p
end }
local method = { Name = "GetIpcSubscriber", GetGenericArguments = function() return arr { 1 } end }
method.MakeGenericMethod = function() return { Invoke = function(_, _, a) assert(a[0] == "MappingTheRealm.GetMeshStatus") return status end } end
Player = { Available = true }
aetherytes = {}
Svc = { ClientState = setmetatable({}, { __index = function() return zone end }),
        Condition = setmetatable({}, { __index = function(_, k)
            if k == 26 then return combat elseif k == 27 then return casting ~= nil and clock < casting.at elseif k == 45 then return clock < loadingUntil end end }),
        AetheryteList = arr(aetherytes),
        PluginInterface = { GetType = function() return { GetMethods = function() return arr { { Name = "Other" }, method } end } end } }
for _, z in ipairs { 813, 814, 815, 816, 817, 818, 956, 957, 958, 959, 960, 961, 1187, 1188, 1189, 1190, 1191, 1192 } do
    aetherytes[#aetherytes + 1] = { AetheryteId = z * 10, TerritoryId = z, SubIndex = 0, GilCost = 500 }
    aetherytes[#aetherytes + 1] = { AetheryteId = z * 10 + 1, TerritoryId = z, SubIndex = 0, GilCost = 300 }
end
Svc.AetheryteList = arr(aetherytes)
Actions = { Teleport = function(id) if combat then return end teleports = teleports + 1; casting = { zone = id // 10, at = clock + 5 } end }
CFG = {}
Config = { GetBool = function(n, d) if CFG[n] ~= nil then return CFG[n] end return d end, GetFloat = function(n, d) return CFG[n] or d end }
events = {}
function at(t, f) events[#events + 1] = { t, f } end
function run(src, limit)
    local co = coroutine.create(assert(load(src, "macro")))
    yield = coroutine.yield
    local wake = 0
    while clock < limit do
        for i = #events, 1, -1 do if clock >= events[i][1] then table.remove(events, i)[2]() end end
        if casting and clock >= casting.at + (slow or 0) then loadingUntil = clock + 4; enter(casting.zone); state.since = clock + 4; casting = nil end
        step()
        if clock >= wake then
            local ok, c = coroutine.resume(co)
            if not ok then error(c) end
            if coroutine.status(co) == "dead" then return true end
            wake = clock + 0.05
            local w = c:match("^/wait ([%d.]+)")
            if w then wake = clock + tonumber(w)
            elseif c == "/mtr reload" or c == "/mtr rebuild changed" then
                commands[#commands + 1] = zone
                if state.mode == "miss" and not refuses and not (failed and c == "/mtr reload") then state.mode, state.since = "building", clock end
            else log[#log + 1] = string.format("%6.1f %s", clock, c:gsub("^/echo %[Zones%] ", "")) end
        end
        clock = clock + 0.05
    end
    return false
end
"""


def play(setup="", limit=4000, ended=True):
    lua = lupa.LuaRuntime()
    lua.execute(SIM)
    lua.execute(setup)
    assert lua.globals().run(MACRO, limit) is ended, "\n".join(lua.globals().log.values())
    g = lua.globals()
    g.text = "\n".join(g.log.values())
    return g


def test_everything_is_ready():
    g = play()
    assert len(g.visited) == 18 and len(g.commands) == 0 and "all zones are ready" in g.text and "Updated: none" in g.text
    assert "5400 gil" in g.text                                   # always the cheaper aetheryte
    assert g.clock < 18 * 20


def test_updates_what_changed():
    g = play("mtr[816] = { build = 90 }; mtr[1190] = { build = 400 }")
    assert list(g.commands.values()) == [816, 1190]
    assert "Updated: Il Mheg, Shaaloani" in g.text and "all zones are ready" in g.text and "still building" in g.text


def test_with_automatic_building():
    g = play("auto = true; mtr[816] = { build = 90 }")
    assert len(g.commands) == 0 and "Updated: Il Mheg" in g.text and "all zones are ready" in g.text


def test_waits_until_it_stays_finished():
    g = play("jumpy[814] = true")
    assert "all zones are ready" in g.text and g.jumpy[814] is None and g.mtr[814].build is None


def test_only_the_chosen_expansions():
    g = play("CFG.Shadowbringers = false; CFG.Endwalker = false")
    assert list(g.visited.values()) == [1187, 1188, 1189, 1190, 1191, 1192]


def test_the_zone_we_start_in_is_entered_again():
    """Its map may only be up to date in memory."""
    g = play("zone = 958; mtr[958] = { build = 60 }")
    assert list(g.visited.values())[-1] == 958 and len(g.visited) == 18 and "Updated: Garlemald" in g.text


def test_slow_zone_change():
    g = play("slow = 5")
    assert g.teleports == 18 and "all zones are ready" in g.text


def test_ground_map_that_failed():
    g = play("failed = true; mtr[814] = { build = 50 }")
    assert len(g.commands) == 2 and "Updated: Kholusia" in g.text and "all zones are ready" in g.text


def test_locked_zone():
    g = play("for i = #aetherytes, 1, -1 do if aetherytes[i].TerritoryId == 1192 then table.remove(aetherytes, i) end end\n"
             "local t = aetherytes; Svc.AetheryteList = setmetatable({ Length = #t }, { __index = function(_, i) return t[i + 1] end })")
    assert "NOT ready: Living Memory (no aetheryte unlocked)" in g.text and len(g.visited) == 17


def test_never_builds():
    g = play("refuses = true; mtr[814] = { build = 50 }")
    assert len(g.commands) == 3 and "NOT ready: Kholusia (MappingTheRealm doesn't build it)" in g.text and len(g.visited) == 18


def test_takes_too_long():
    g = play("CFG.MaxMinutesPerZone = 2; mtr[814] = { build = 5000 }")
    assert "NOT ready: Kholusia (not finished in time)" in g.text and len(g.visited) == 18


def test_we_walk_out_of_a_zone():
    g = play("mtr[813] = { build = 100 }; at(40, function() leave(819) end)")
    assert "Lakeland (you left the zone)" in g.text and list(g.visited.values())[2] == 814 and "18/18" in g.text


def test_combat_delays_the_teleport():
    g = play("combat = true; at(10, function() combat = false end)")
    assert "you're in combat" in g.text and "all zones are ready" in g.text


def test_teleport_never_works():
    g = play("Actions.Teleport = function() end")
    assert "couldn't teleport" in g.text and "NOT ready: Lakeland and everything after it" in g.text and g.clock < 60


def test_interrupted_cast():
    g = play("at(3, function() casting = nil end)")
    assert "all zones are ready" in g.text and g.teleports == 19


def test_without_mappingtherealm():
    g = play("installed = false")
    assert "doesn't answer" in g.text and g.teleports == 0


def test_status_call_not_available():
    g = play("Svc.PluginInterface = nil")
    assert "doesn't answer" in g.text and g.teleports == 0
