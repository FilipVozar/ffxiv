#!/usr/bin/env python3
"""Whole hunt trains: how many of the called marks does the macro fight while they're alive?
This is the number that matters. Compare it before and after every behaviour change.

    python3 tests/train.py                         100 trains with the working copy
    python3 tests/train.py b4c1987 -n 300          an older version (file or git revision) against it
    python3 tests/train.py --misses                explain every missed mark
    python3 tests/train.py --mtr                   with MappingTheRealm instead of vnavmesh
    python3 tests/train.py --show 20 --following   print one train

A train is 3-8 marks over two zones, at most two alive per zone as in the game. The conductor
sometimes re-posts a flag a bit off, or calls the next mark before the current one is dead.
Every flag runs the macro (as HuntTrainAssistant does), and a cross-zone teleport happens
once we stand still. A mark dies 12-30 s after we engage it, or after 4 minutes without us.
"""
import argparse
import collections
import multiprocessing as mp
import os
import random
import re
import shutil
import tempfile

import simlib

CONDUCTOR = """
cur = 0; engaged = {}; flagAt = {}
local function R(a, b) return a + (b - a) * rnd() end
local function note(s) log[#log + 1] = string.format("%6.1f >>>>  %s", clock, s) end
function rnd() seedv = (seedv * 1103515245 + 12345) % 2147483648 return seedv / 2147483648 end

local function spawn(i)
    local m = marks[i]
    if m and not m.o then addMob(i % 10, "Mark" .. i, 100 + i, m.z, m.x, 100); m.o = mobs[i % 10] end
end
local function die(i) marks[i].o.CurrentHp = 0; note("Mark" .. i .. " dies") end
local function post(i, off)
    Flag.TerritoryId = marks[i].z; Flag.XFloat = marks[i].x + (off or 0); Instances.Map.IsFlagMarkerSet = true
    note(string.format("conductor: Mark%d, zone %d x=%.0f (we're in zone %d at x=%.0f)", i, marks[i].z, Flag.XFloat, zone, px))
    startRun("run" .. i)
end
local function nextMark()
    cur = cur + 1
    if not marks[cur] then return end
    local i = cur
    spawn(i); spawn(i + 1)                                      -- two A ranks per zone at most
    if i > 2 then mobs[(i - 2) % 10] = nil end
    flagAt[i] = clock
    post(i, 0)
    if rnd() < 0.4 then at(clock + R(2, 25), function() if cur == i then post(i, R(-35, 35)) end end) end
    if rnd() < 0.3 then at(clock + R(2, 25), function() if cur == i then post(i, 0) end end) end
    local function teleport()
        if zone == marks[i].z then return end
        if bossOn or moving then at(clock + 1, teleport) return end      -- can't cast yet
        loading = true; playerGone = true
        at(clock + R(2, 5), function() zone = marks[i].z; px, pz = marks[i].x + R(-900, 900), 0; loading = false; playerGone = false end)
    end
    at(clock + R(1, 6), teleport)
    if leader then at(clock + R(3, 10), function() leader.x = marks[i].x + 5; leader.zone = marks[i].z end) end
end

local step = tick
tick = function()
    step()
    if cur == 0 and clock > 1 then nextMark() end
    local m = marks[cur]
    if not m then return end
    for i = 1, cur do
        local k = marks[i]
        if bossOn and zone == k.z and k.o.CurrentHp > 0 and math.abs(px - k.x) < 35 and curTarget == k.o and not engaged[i] then engaged[i] = clock end
    end
    if not m.life then m.life = R(12, 30); m.early = rnd() < 0.5 and R(1, 8) or 0 end
    local e = engaged[cur]
    local dieAt = e and e + m.life or flagAt[cur] + 240
    if m.early > 0 and e and clock > dieAt - m.early and marks[cur + 1] and not m.called then
        m.called = true
        local old = cur
        at(dieAt, function() die(old) end)
        nextMark()                                              -- called before this one is dead
    elseif clock >= dieAt and m.o.CurrentHp > 0 then
        die(cur)
        local c = cur
        at(clock + R(0.3, 12), function() if cur == c then nextMark() end end)
    end
end
while clock < 3000 and cur <= #marks do tick() end
for i = 1, 200 do tick() end
"""


def train(seed, following, macro):
    r = random.Random(seed)
    zone, x, marks = 100, 0, []
    for i in range(r.randint(3, 8)):
        k = r.random()
        if i and k < .3:
            zone, x = 300 - zone, r.randint(-1200, 1200)
        elif i and k < .55:
            x += r.choice([-1, 1]) * r.randint(45, 110)  # the zone's other A rank, close by
        else:
            x += r.choice([-1, 1]) * r.randint(250, 1400)
        marks.append((zone, x))
    d = tempfile.mkdtemp(prefix="huntflag_")
    try:
        lua, g = simlib.new_game(d, macro)
        lua.execute("Instances.Map.IsFlagMarkerSet = false")
        lua.execute(f"usePlanner({r.choice([1, 4, 10])}, function(f, to) {'return mkRoute({Vector3(f.X, f.Y, f.Z), Vector3((f.X + to.X) / 2, 80, 30), Vector3(to.X, to.Y, to.Z)})'} end)")
        if following:
            g.LX = 0
            lua.execute(simlib.SIM["leader"])
        g.seedv = seed * 7 + 1
        lua.execute("marks = {" + ", ".join(f"{{ z = {z}, x = {x} }}" for z, x in marks) + "}")
        lua.execute(CONDUCTOR)
        simlib.use_nav(lua)
        waits = {i: g.engaged[i] - g.flagAt[i] for i in range(1, len(marks) + 1) if g.engaged[i]}
        return len(marks), waits, simlib.Result(g)
    finally:
        shutil.rmtree(d, ignore_errors=True)


def explain(result, missed):
    """The log around the first call of a missed mark, and whether its spot was used just before."""
    calls = [(i, int(m[1]), m[2], int(m[3])) for i, line in enumerate(result.lines)
             if (m := re.search(r"conductor: Mark(\d+), zone (\d+) x=(-?\d+)", line))]
    at, _, zone, x = next(c for c in calls if c[1] == missed)
    earlier = min((abs(c[3] - x) for c in calls if c[1] < missed and c[2] == zone), default=None)
    why = "same spot as an earlier mark's flag (known limit)" if earlier is not None and earlier <= 6 else "look at the log:"
    skip = ("vbm ar", "landing spot", "ground direct", "via ", "HuntFlag 1")
    return why, [line for line in result.lines[max(0, at - 8):at + 14] if not any(s in line for s in skip)]


def job(args):
    ref, seed, following, macro = args
    n, waits, result = train(seed, following, macro)
    missed = [(m, *explain(result, m)) for m in range(1, n + 1) if m not in waits]
    return ref, seed, following, n, waits, missed, "ERROR" in result.text


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("others", nargs="*", help="versions to compare with: files or git revisions")
    a.add_argument("-n", type=int, default=100, help="trains (each is played plain and following)")
    a.add_argument("--seed", type=int, default=1, help="first seed")
    a.add_argument("--mtr", action="store_true", help="MappingTheRealm instead of vnavmesh")
    a.add_argument("--misses", action="store_true")
    a.add_argument("--show", type=int, metavar="SEED")
    a.add_argument("--following", action="store_true", help="with --show: with a leader to follow")
    a = a.parse_args()
    if a.mtr:
        os.environ["HUNTFLAG_NAV"] = "mtr"
    if a.show is not None:
        n, waits, result = train(a.show, a.following, simlib.load_macro(a.others[0] if a.others else None))
        print(result.text)
        print(f"\n{n} marks, missed: {[m for m in range(1, n + 1) if m not in waits] or 'none'}")
        return
    versions = {**{o: simlib.load_macro(o) for o in a.others}, "working copy": simlib.load_macro()}
    results = collections.defaultdict(dict)
    with mp.Pool() as pool:
        jobs = [(ref, s, f, m) for ref, m in versions.items() for s in range(a.seed, a.seed + a.n) for f in (False, True)]
        for ref, seed, following, *rest in pool.imap_unordered(job, jobs, chunksize=5):
            results[ref][seed, following] = rest
    print(f"{'version':<16} {'mode':<10} {'marks':>6} {'fought':>7} {'':>7} {'flag to fight':>14} {'crashes':>8}")
    for ref in versions:
        for f in (False, True):
            rs = [v for k, v in results[ref].items() if k[1] == f]
            marks, waits = sum(v[0] for v in rs), [w for v in rs for w in v[1].values()]
            print(f"{ref:<16} {'following' if f else 'plain':<10} {marks:6} {len(waits):7} {len(waits) / marks:7.1%} "
                  f"{sum(waits) / len(waits):12.1f} s {sum(v[3] for v in rs):8}")
    mine = results["working copy"]
    for ref in a.others:
        worse = [f"{s}{' --following' if f else ''}" for (s, f), v in sorted(mine.items()) if len(v[1]) < len(results[ref][s, f][1])]
        print(f"\ntrains where the working copy fights fewer marks than {ref}: {len(worse)}", *(f"\n  --show {w}" for w in worse[:10]))
    if a.misses:
        for (seed, f), v in sorted(mine.items()):
            for m, why, lines in v[2]:
                print(f"\n== train {seed}{' following' if f else ''}, Mark{m}: {why}")
                if why.endswith(":"):
                    print("\n".join("   " + line[:150] for line in lines))


if __name__ == "__main__":
    main()
