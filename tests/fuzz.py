#!/usr/bin/env python3
"""Thousands of random runs: loading screens, vanishing marks, failing routes, changing flags.
Checks that the macro never crashes or hangs, and that BossMod is off and vnav stopped when a
run ends. It doesn't check that the macro does the right thing: that's pytest and train.py.

    python3 tests/fuzz.py                      5,000 runs of the working copy (about a minute)
    python3 tests/fuzz.py -n 20000 --seed 7    more runs, other seeds
    python3 tests/fuzz.py --macro b4c1987      another version
    python3 tests/fuzz.py --cliffs             marks close by among cliffs and rocks, often on foot
    python3 tests/fuzz.py --srank              every mark is an S rank: BossMod must never start on its own next to one
    python3 tests/fuzz.py --stop               with the stop button pressed now and then: nothing may move us after that
    python3 tests/fuzz.py --mtr                with MappingTheRealm instead of vnavmesh (also with --cliffs)
    python3 tests/fuzz.py --show 1279          print one run (add --cliffs or --srank if it was one of those)
"""
import argparse
import collections
import multiprocessing as mp
import os
import pathlib
import random
import shutil
import sys
import tempfile

import simlib

ROUTES = {
    "ok": "return mkRoute({Vector3(f.X, f.Y, f.Z), Vector3((f.X + to.X) / 2, 80, 40), Vector3(to.X, to.Y, to.Z)})",
    "detour": "return mkRoute({Vector3(f.X, f.Y, f.Z), Vector3(f.X - 100, 60, 250), Vector3((f.X + to.X) / 2, 60, 300), Vector3(to.X, to.Y, to.Z)})",
    "short": "return mkRoute({Vector3(to.X, to.Y, to.Z)})",
    "unreadable": "return { Count = 3, items = {} }",
    "none": "return nil",
}


def scenario(r):
    """Random settings, world and events. Returns what run() needs."""
    cfg = {}
    for p, k, v in ((.25, "NewFlagMidLeg", "Switch immediately"), (.2, "PlanAhead", False), (.2, "LandingSpread", 0),
                    (.2, "AutoTarget", False), (.1, "AutoBossMod", False), (.1, "WalkOnly", 80)):
        if r.random() < p:
            cfg[k] = v
    seconds = r.choice([120, 200, 300])
    ids = iter(range(2, 99))

    def mob(x, z):
        n = next(ids)
        return f'addMob({r.randrange(10)}, "M{n}", {10 + n}, {z}, {x}, 100)'

    fx = r.choice([5, 30, 60, 300, 900, 1500, -1200])
    lua = [f"Flag.XFloat = {fx}; Flag.YFloat = {r.choice([0, 0, 80])}; Flag.TerritoryId = {r.choice([100, 100, 100, 200])}",
           f"Instances.Map.IsFlagMarkerSet = {r.choice(['true', 'true', 'false'])}"]
    if r.random() < .8:
        lua.append(mob(fx + r.randint(-50, 50), 100))

    def event():
        k = r.random()
        if k < .20:
            x, z = r.choice([fx, fx + 3, fx + 40, fx + r.randint(-1500, 1500)]), r.choice([100, 100, 200])
            return (f"Instances.Map.IsFlagMarkerSet = true; Flag.XFloat = {x}; Flag.TerritoryId = {z}; "
                    + (mob(x + r.randint(-60, 60), z) if r.random() < .7 else ""))
        if k < .40: return "for _, m in pairs(mobs) do m.CurrentHp = 0 end"
        if k < .47: return "for i in pairs(mobs) do mobs[i] = nil end"
        if k < .60:
            return (f"playerGone = {r.choice(['true', 'false'])}; loading = true; moving = false; wps = {{}}; "
                    f"at(clock + {r.uniform(.2, 8):.1f}, function() playerGone = false; loading = false; zone = {r.choice([100, 200])} end)")
        if k < .66: return f"combatUntil = clock + {r.randint(1, 40)}"
        if k < .72: return "Instances.Map.IsFlagMarkerSet = false"
        if k < .80:
            return (f"leader.x = {r.randint(-1500, 1500)}; leader.y = {r.choice([60, 60, 100])}; "
                    f"leader.loaded = {r.choice(['true', 'false'])}; leader.zone = {r.choice(['nil', 'nil', '200'])}")
        if k < .87: return f"leader.combat = {r.choice(['true', 'false'])}; leader.tgt = mobs[1]"
        if k < .92: return f"readFail = clock + {r.uniform(.1, 2):.1f}"
        if k < .96: return "moving = false; wps = {}"
        return f"focusOn = {r.choice(['true', 'false'])}"

    for _ in range(r.randint(2, 14)):
        lua.append(f"at({r.uniform(0, seconds * .8):.2f}, function() {event()} end)")

    world = [f"usePlanner({r.choice([0, .5, 4, 12, 40])}, function(f, to) {ROUTES[r.choice(['ok', 'ok', 'none', 'detour', 'short', 'unreadable'])]} end)"]
    if r.random() < .5:
        world.append("useAetheryte(1450)")
        if r.random() < .33:
            world.append("Actions.Teleport = function() end")  # the cast never starts
    if r.random() < .5:
        world.append("wallBlock = function(x, z) return x >= 600 and x <= 615 and z < 120 end")
    world.append(f"""IPC.vnavmesh.PointOnFloor = function(p)
        local h = 60 + {r.choice([0, 0, 120])} * math.max(0, math.sin(p.X / 90))
        if {r.choice(['true', 'false'])} and math.floor(p.X / 70) % 5 == 0 then return nil end
        if h > p.Y then h = 60 end
        return Vector3(p.X, h, p.Z) end""")
    lua.append(f"""
        local mt = getmetatable(Entity); local o = mt.__index
        mt.__index = function(t, k) if type(k) == "number" and readFail and clock < readFail then error("read failed") end return o(t, k) end
        local cm = getmetatable(Svc.Condition); local oc = cm.__index
        cm.__index = function(t, k) if k == 4 then return clock >= {r.choice(['-1', '3', '1e9'])} end return oc(t, k) end""")
    return dict(cfg=cfg, seconds=seconds, world="\n".join(world), events="\n".join(lua), leader=r.choice([20, 200, 600, -900]),
                flight3d=r.random() < .6, saved=r.random() < .5)


# Every hunt mark is an S rank, some mobs are ordinary ones, and sometimes the player attacks one. Errors:
# BossMod coming on (or staying on) within 40 y of living S ranks they haven't attacked, or with one as the target.
S_RANKS = """
    local add, attacked = addMob, {}
    local n, fought, swappedAt = 0, nil, nil
    addMob = function(slot, ...) add(slot, ...); n = n + 1; mobs[slot].HuntRank = n % 3 == 0 and 0 or 3 end
    playerAttacks = function(slot) local m = mobs[slot] if m then attack(m); attacked[m.EntityId], fought, swappedAt = clock, m, nil; combatUntil = clock + 20 end end
    local ot, since = tick, nil
    tick = function() ot()
        local near, ours = false, false
        for _, m in pairs(mobs) do if m.HuntRank == 3 and m.zone == zone and not loading and not playerGone then
            if m.CurrentHp > 0 and (m.DistanceTo < 40 or curTarget == m) then near = true end
            ours = ours or attacked[m.EntityId] ~= nil
        end end
        -- (the events can swap an attacked one for another without it dying; the macro can't know, the game doesn't do that)
        if fought and fought.CurrentHp > 0 then
            local there = false
            for _, m in pairs(mobs) do there = there or m == fought end
            if there then swappedAt = nil else swappedAt = swappedAt or clock; ours = ours or clock - swappedAt < 40 end
        end
        since = bossOn and near and not ours and not (readFail and clock < readFail + 2) and (since or clock) or nil
        if since and clock - since > 1.5 then log[#log + 1] = "ERROR: : fighting next to an S rank by itself"; since = clock + 1e9 end
    end"""


def s_scenario(r):
    s = scenario(r)
    more = "\n".join(f"at({r.uniform(5, s['seconds'] * .8):.2f}, function() playerAttacks({r.randrange(10)}) end)" for _ in range(r.randint(0, 4)))
    # stop the leader now and then: that's when we'd gather
    more += "".join(f"\nat({r.uniform(5, 60):.2f}, function() for _, m in pairs(mobs) do leader.x = m.Position.X + {r.randint(-50, 50)} end; leader.loaded = true; leader.zone = nil end)"
                    for _ in range(r.randint(0, 2)))
    return {**s, "events": S_RANKS + "\n" + s["events"] + "\n" + more}


# Pressing the stop button. Errors: any movement command, teleport or mounting until "hunt go", another
# flag, or the end of a fight that began after the stop; and moving more than 5 y (vnavmesh can't
# cancel a route that it's still planning, so it starts and is stopped at once).
STOPS = """
    local stopped, pressedAt, from, fight = false, 0, nil, false
    local function bad(what) if stopped then log[#log + 1] = "ERROR: : " .. what .. " while stopped"; stopped = false end end
    press = function(s)
        if runs[1] and not runs[1].done and OnChatMessage then stopped, pressedAt, from, fight = s == "hunt stop", clock, nil, false; chat(s) end
    end
    local fx, fz, set = Flag.XFloat, Flag.TerritoryId, Instances.Map.IsFlagMarkerSet
    for _, n in ipairs({ "MoveTo", "PathfindAndMoveTo" }) do
        local f = IPC.vnavmesh[n]
        IPC.vnavmesh[n] = function(...) bad(n) return f(...) end
    end
    local tp = Actions.Teleport
    Actions.Teleport = function(...) bad("teleport") return tp(...) end
    local y = yield
    yield = function(c)
        if c:find("^/gaction") or c:find("^/mount") then bad("mounting") end
        if c:find("BossMod on") then fight = true end
        if (fight or c:find("fight over", 1, true)) and c:find("(mark dead)", 1, true) then stopped = false end    -- ("fight over": AutoBossMod is off)
        return y(c)
    end
    local t = tick
    tick = function()
        t()
        if Flag.XFloat ~= fx or Flag.TerritoryId ~= fz or Instances.Map.IsFlagMarkerSet ~= set then
            fx, fz, set, stopped = Flag.XFloat, Flag.TerritoryId, Instances.Map.IsFlagMarkerSet, false
        end
        if stopped and clock - pressedAt > 0.3 and not loading and not goal then
            if not from or from.zone ~= zone then from = { x = px, z = pz, zone = zone } end
            if math.abs(px - from.x) + math.abs(pz - from.z) > 5 then bad("moved") end
        end
        if goal then px = px + math.max(-1, math.min(1, goal - px)); from = nil; if math.abs(px - goal) < 1 then goal = nil end end
    end"""


def stop_scenario(r):
    s = scenario(r)
    if r.random() < .5:                                            # vnavmesh that takes its time
        s["world"] += f"\nuseQueue(function() return {r.choice([.2, 1, 6])} end, function(f, to) {ROUTES[r.choice(['ok', 'detour', 'short'])]} end)"
    lua = []
    if r.random() < .4:                                            # some of the marks are S ranks, and the player attacks
        lua.append("local add, n = addMob, 0; addMob = function(slot, ...) add(slot, ...); n = n + 1; if n % 2 == 0 then mobs[slot].HuntRank = 3 end end")
        lua.append(f"for t = 5, {s['seconds']}, 4 do at(t, function() for _, m in pairs(mobs) do if m.HuntRank == 3 and m.CurrentHp > 0 and m.DistanceTo < 30 then attack(m) end end end) end")
        lua.append("for _, m in pairs(mobs) do m.HuntRank = 3 end")
    for _ in range(r.randint(1, 4)):
        t = r.uniform(0, s["seconds"] * .8)
        lua.append(f"at({t:.2f}, function() press('hunt stop') end)")
        if r.random() < .5:                                        # the player flies to the mark
            lua.append(f"at({t + r.uniform(1, 10):.2f}, function() for _, m in pairs(mobs) do goal = m.Position.X - 15 end end)")
        if r.random() < .4:
            lua.append(f"at({t + r.uniform(0, 30):.2f}, function() press('hunt go') end)")
    return {**s, "events": s["events"] + "\n" + STOPS + "\n" + "\n".join(lua)}


CLIFFS = """
    local levels = {}
    function levelAt(x, z)
        local k = math.floor((x + z * 0.4) / 14) .. "," .. math.floor((z - x * 0.3) / 17)
        if levels[k] == nil then levels[k] = ({ 60, 60, 60, 64, 67, 72 })[random(6)] end
        return levels[k]
    end"""
ROCKS = """
    local rocks, spots = {}, {}
    function levelAt(x, z)
        for _, m in pairs(mobs) do if (x - m.Position.X)^2 + (z - m.Position.Z)^2 < 5 then return 60 end end
        local cx, cz = math.floor(x / 9), math.floor(z / 9)
        for i = cx - 1, cx + 1 do for j = cz - 1, cz + 1 do
            local k = i .. "," .. j
            if rocks[k] == nil then rocks[k] = random(100) < 45 and { (i + random()) * 9, (j + random()) * 9, 0.4 + random() * 0.9 } or false end
            local c = rocks[k]
            if c and (x - c[1])^2 + (z - c[2])^2 < c[3]^2 then return nil end
        end end
        return 60 + 4 * math.sin(x / 23) * math.cos(z / 19)
    end"""


def cliff_scenario(r):
    """A mark 10-60 y away, with cliffs or rocks around, and events while mounting, flying and landing."""
    x = r.uniform(10, 60)
    cfg = {"NewFlagMidLeg": "Switch immediately"} if r.random() < .2 else {}
    lua = [f"math.randomseed({r.randrange(10 ** 6)}); random = math.random", r.choice([CLIFFS, CLIFFS, ROCKS]),
           f"mounted = {r.choice(['true', 'false', 'false'])}; Player.CanFly = {r.choice(['true'] * 6 + ['false'])}; combatUntil = {r.choice([-1, -1, -1, 5, 15])}",
           f"Flag.XFloat = {x + r.uniform(-4, 4)}; addMob(1, 'Mark1', 11, 100, {x}, 100)",
           f"useTerrain(levelAt); mobs[1].Position = Vector3({x}, levelAt({x}, 0) or 60, 0)",
           # it dies 20 s after the fight started
           "local oy = yield; yield = function(c) if c:find('ar activate', 1, true) then at(clock + 20, function() if mobs[1] then mobs[1].CurrentHp = 0 end end) end return oy(c) end"]
    def event():
        k = r.random()
        if k < .20: return f"combatUntil = clock + {r.uniform(.5, 20):.1f}"
        if k < .35:
            return (f"playerGone = {r.choice(['true', 'false'])}; loading = true; moving = false; wps = {{}}; "
                    f"at(clock + {r.uniform(.2, 4):.1f}, function() playerGone = false; loading = false end)")
        if k < .50: return "if mobs[1] then mobs[1].CurrentHp = 0 end"
        if k < .60: return "mobs[1] = nil"
        if k < .80:
            to = r.uniform(-15, 45)
            return f"if mobs[1] then mobs[1].Position = Vector3({to}, levelAt({to}, 0) or 60, 0) end"
        if k < .90: return f"Flag.XFloat = {r.choice([300, 40, -60])}"
        return "moving = false; wps = {}"

    for _ in range(r.randint(0, 4)):
        lua.append(f"at({r.uniform(0, 14):.2f}, function() {event()} end)")
    return dict(cfg=cfg, seconds=300 if os.environ.get("HUNTFLAG_NAV") == "mtr" else 150, world=simlib.SIM["onfoot"], events="\n".join(lua), leader=None, flight3d=False, saved=False)


def run(seed, macro, kind=None):
    cliffs = kind == "cliffs"
    s = {None: scenario, "cliffs": cliff_scenario, "srank": s_scenario, "stop": stop_scenario}[kind](random.Random(seed))
    d = tempfile.mkdtemp(prefix="huntflag_")
    try:
        if s["saved"]:
            pathlib.Path(d, "snd_hunt_follow.txt").write_text(f"{simlib.LEADER_NAME}\t0")
        lua, g = simlib.new_game(d, macro, s["cfg"])
        if s["flight3d"]:
            lua.execute(simlib.SIM["flight3d"])
        lua.execute(s["world"])
        if s["leader"] is not None:
            g.LX = s["leader"]
            lua.execute(simlib.SIM["leader"])
        lua.execute(s["events"])
        simlib.use_nav(lua)
        if os.environ.get("HUNTFLAG_NAV") == "mtr":
            r = random.Random(f"mtr {seed}")
            lua.execute(f"groundAt = {r.choice([-1, -1, 3, 20, 60, 1e9])}")
            for _ in range(r.randint(0, 3)):
                lua.execute(f"at({r.uniform(0, s['seconds'] * .6):.2f}, function() mtrRefuse = clock + {r.choice([.2, 1, 5, 20])} end)")
        lua.execute(f'startRun("run1") for i = 1, 20 * {s["seconds"]} do tick() if runs[1].done then break end end')
        if kind == "stop":                                         # the guard still watches after the run's end
            lua.execute("for i = 1, 200 do tick() end")
        res = simlib.Result(g)
        problems = [line.split(":", 2)[-1].strip() for line in res.lines if "ERROR" in line][:1]
        if g.runs[1].done and not problems:
            lua.execute("stopRun() for i = 1, 60 do tick() end")
            problems += ["BossMod left on"] * bool(g.bossOn) + ["vnav left running"] * bool(g.moving)
        elif cliffs and not g.runs[1].done:
            problems.append(f"still going after {s['seconds']} s")
        return seed, problems, res
    finally:
        shutil.rmtree(d, ignore_errors=True)


def job(args):
    seed, problems, res = run(*args)
    return seed, problems, {k: res.count(w) for k, w in dict(kills="(mark dead)", hunts="hunting it", follows="following " + simlib.LEADER_NAME,
                                                            routes="planned route ready", teleports="teleport took", stuck="not getting any closer",
                                                            landed_wrong="landed where", close_but_unreachable="not a straight walk", s_ranks="S rank", s_fights="BossMod on", stops="Stopped.").items()}


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("-n", type=int, default=5000)
    a.add_argument("--seed", type=int, default=0, help="first seed")
    a.add_argument("--cliffs", action="store_true", help="marks close by among cliffs and rocks")
    a.add_argument("--srank", action="store_true", help="every mark is an S rank")
    a.add_argument("--stop", action="store_true", help="the stop button is pressed now and then")
    a.add_argument("--mtr", action="store_true", help="MappingTheRealm instead of vnavmesh")
    a.add_argument("--macro", help="file or git revision")
    a.add_argument("--show", type=int, metavar="SEED")
    a = a.parse_args()
    if a.mtr:
        os.environ["HUNTFLAG_NAV"] = "mtr"
    macro = simlib.load_macro(a.macro)
    kind = "cliffs" if a.cliffs else "srank" if a.srank else "stop" if a.stop else None
    if a.show is not None:
        _, problems, res = run(a.show, macro, kind)
        print(res.text, "\nproblems:", problems or "none")
        return
    seen, found, first = collections.Counter(), collections.Counter(), {}
    with mp.Pool() as pool:
        for seed, problems, counts in pool.imap(job, ((s, macro, kind) for s in range(a.seed, a.seed + a.n)), chunksize=25):
            seen.update(counts)
            for p in problems:
                found[p] += 1
                first.setdefault(p, seed)
    print(f"{a.n} runs. What happened in them: {dict(seen)}")
    print("problems:", sum(found.values()))
    for p, n in found.most_common():
        print(f"  {n:5}x  e.g. --show {first[p]}  {p}")
    sys.exit(bool(found))


if __name__ == "__main__":
    main()
