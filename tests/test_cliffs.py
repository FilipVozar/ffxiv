"""Landing where we can walk straight to the mark: not under a cliff, on a ledge or behind a rock."""
import random

import pytest

from simlib import LEADER_NAME, play

KILL = "BossMod off (mark dead)"
# we always come from x = 0. A cliff along x = 296: low ground on our side, 4 y higher beyond
CLIFF = "useTerrain(function(x, z) return x < 296 and 60 or 64 end)\n"


def mark(x=300, z=0, y=60, flag=None, dies_at=60):
    fx, fz = flag or (x, z)
    return (f'Flag.XFloat = {fx}; Flag.YFloat = {fz}; addMob(1, "Mark1", 11, 100, {x}, 100); mobs[1].Position = Vector3({x}, {y}, {z})\n'
            f"at({dies_at}, function() mobs[1].CurrentHp = 0 end)\n")


@pytest.mark.parametrize("height", [3, 4, 5.5, 12])
def test_mark_on_the_edge_of_a_cliff_above_us(height):
    r = play(f"useTerrain(function(x, z) return x < 296 and 60 or {60 + height} end)\n" + mark(298, y=60 + height)).ok(KILL)
    assert r.g.px > 296.5


def test_flag_below_the_cliff_mark_on_top():
    assert play(CLIFF + mark(299, y=64, flag=(293, 0))).ok(KILL).g.px > 296.5


def test_mark_below_the_cliff_we_come_from_above():
    r = play("useTerrain(function(x, z) return x < 296 and 64 or 60 end)\n" + mark(298, y=60)).ok(KILL)
    assert r.g.px > 296.5


def test_close_flag_with_the_mark_on_a_cliff():
    r = play("useTerrain(function(x, z) return x < 12 and 60 or 64 end)\n" + mark(15, y=64, dies_at=30), until=50).ok(KILL)
    assert r.g.px > 12.5


ON_FOOT = """do local cm = getmetatable(Svc.Condition) local oc = cm.__index
    mounted, mountCasts = false, 0
    cm.__index = function(t, k) if k == 4 then return mounted end return oc(t, k) end
    local oy = yield
    yield = function(c) if c:find("^/mount") or c:find("^/gaction") then mountCasts = mountCasts + 1
        if canMount ~= false and not Svc.Condition[26] then at(clock + 2, function() mounted = true end) end end return oy(c) end end
"""
LEDGE = "useTerrain(function(x, z) return x < 12 and 60 or 64 end)\n"      # can only be flown up to


def test_on_foot_with_the_mark_on_a_ledge_mounts_and_flies_up():
    r = play(ON_FOOT + LEDGE + mark(20, y=64)).ok(KILL)
    assert r.g.px > 12.5
    assert r.time_of("BossMod on") < 15


def test_ledge_but_we_cannot_mount():
    """Walks to the wall, gives up after a few seconds and fights from there."""
    r = play(ON_FOOT + "canMount = false\n" + LEDGE + mark(20, y=64)).ok(KILL, "not getting any closer")
    assert r.time_of("BossMod on") < 20


def test_ledge_while_in_combat():
    """Can't mount: no attempts at it, and no five minutes of running against the wall."""
    r = play(ON_FOOT + "combatUntil = 1000\n" + LEDGE + mark(20, y=64)).ok(KILL, "not getting any closer")
    assert r.time_of("BossMod on") < 10
    assert r.g.mountCasts == 0


def test_long_walk_in_combat_to_a_ledge():
    ledge = "useTerrain(function(x, z) return x < 290 and 60 or 64 end)\n"
    r = play(ON_FOOT + "combatUntil = 1000; px = 250\n" + ledge + mark(300, y=64)).ok(KILL)
    assert r.time_of("BossMod on") < 20


@pytest.mark.parametrize("combat", [-1, 15])
def test_stuck_on_foot_far_from_the_mark(combat):
    """The wall is 60 y from the mark. Out of combat we can mount and fly from there."""
    r = play(ON_FOOT + f"combatUntil = {combat}; px = 212\nuseTerrain(function(x, z) return x < 240 and 60 or 64 end)\n" + mark(300, y=64)).ok(KILL)
    assert r.g.px > 290
    assert r.time_of("BossMod on") < 30


def test_mounting_for_the_landing_fix_is_not_a_stall():
    """Mounting takes seconds without moving; the take-off after it must not be cancelled."""
    r = play(ON_FOOT.replace("clock + 2,", "clock + 2.6,") + """combatUntil = 2.2
        useTerrain(function(x, z) return x < 12 and 60 or 64 end)
        do  -- vnavmesh's own "stop when stuck", and a take-off that takes 0.8 s
            local pf, hold, air = IPC.vnavmesh.PathfindAndMoveTo, -1, false
            IPC.vnavmesh.PathfindAndMoveTo = function(v, f) if mounted and not air then hold = clock + 0.8; air = true end return pf(v, f) end
            local walls = wallBlock
            wallBlock = function(x, z) return clock < hold or walls(x, z) end
            local lx, lt, ot = 0, 0, tick
            tick = function() ot()
                if not air or clock < hold then py = levelAt0(px) end
                if math.abs(px - lx) > 0.02 or not moving or mounted then lx, lt = px, clock
                elseif clock - lt > 0.5 then moving = false; wps = {} end end
        end\n""".replace("levelAt0(px)", "(px < 12 and 60 or 64)") + "footSpeed = 6.5\n" + mark(25, y=64)).ok(KILL)
    assert r.g.px > 12.5


def test_spot_inside_the_ground_does_not_hang():
    """vnav keeps running forever for a point it can't touch: fight anyway."""
    r = play("useGround(function(x, z) return 62 end)\n" + mark(300, y=62)).ok(KILL, "not getting any closer")
    assert r.time_of("BossMod on") < 25


def test_diagonal_cliff():
    r = play("useTerrain(function(x, z) return x + z < 296 and 60 or 64 end)\n" + mark(299, y=64)).ok(KILL)
    assert r.g.px + r.g.pz > 296.5


def test_small_plateau():
    """Only 5 y of ground around the mark: land closer to it than usual."""
    r = play("useTerrain(function(x, z) return (x - 300)^2 + z^2 < 25 and 66 or 60 end)\n" + mark(300, y=66)).ok(KILL)
    assert (r.g.px - 300) ** 2 + r.g.pz ** 2 < 25


def test_rock_between_the_usual_spot_and_the_mark():
    r = play("useTerrain(function(x, z) if x > 294 and x < 297 and math.abs(z) < 12 then return nil end return 60 end)\n" + mark(300)).ok(KILL)
    assert r.g.px > 297


def test_vnav_drops_us_below_the_cliff():
    """The route itself can end early, or we slide off: check again after landing."""
    r = play(CLIFF + mark(298, y=64) + """
        local pf, n = IPC.vnavmesh.PathfindAndMoveTo, 0
        IPC.vnavmesh.PathfindAndMoveTo = function(v, f)
            if v.X > 296 then n = n + 1 if n <= 2 then return pf(Vector3(294, 60, v.Z), f) end end return pf(v, f) end""").ok(KILL)
    assert r.g.px > 296.5


def test_never_ends_up_re_pathing_forever():
    """vnav can't get up there at all: a few tries, then fight from where we are."""
    r = play(CLIFF + mark(298, y=64) + """
        local pf = IPC.vnavmesh.PathfindAndMoveTo
        paths = 0
        IPC.vnavmesh.PathfindAndMoveTo = function(v, f) paths = paths + 1 return pf(Vector3(math.min(v.X, 294), 60, v.Z), f) end""").ok(KILL)
    assert r.g.paths <= 5
    assert r.time_of("BossMod on") < 25


def test_mark_where_there_is_no_mesh_at_all():
    r = play("useTerrain(function(x, z) if (x - 300)^2 + z^2 < 400 then return nil end return 60 end)\n" + mark(300)
             + "paths = 0\nlocal pf = IPC.vnavmesh.PathfindAndMoveTo\nIPC.vnavmesh.PathfindAndMoveTo = function(v, f) paths = paths + 1 return pf(v, f) end").ok(KILL)
    assert r.g.paths <= 5


@pytest.mark.parametrize("ground", ["60", "60 + x * 0.5", "60 + 8 * math.sin(x / 12) * math.cos(z / 15)"])
def test_walkable_ground_changes_nothing(ground):
    """Slopes and hills aren't cliffs: one route, no corrections."""
    y = eval(ground, {"x": 300, "z": 0, "math": __import__("math")})
    r = play(f"useTerrain(function(x, z) return {ground} end)\n" + mark(300, y=y)
             + "paths = 0\nlocal pf = IPC.vnavmesh.PathfindAndMoveTo\nIPC.vnavmesh.PathfindAndMoveTo = function(v, f) paths = paths + 1 return pf(v, f) end").ok(KILL)
    assert r.g.paths == 1


def test_follow_mode_stops_on_the_leaders_level():
    r = play(CLIFF + "leader.y = 64", leader=299, saved_leader=0, flag=False, until=60).ok(f"with {LEADER_NAME}")
    assert r.g.px > 296.5


def test_follow_mode_fight_is_not_delayed_by_a_ledge():
    """On foot in a FATE, the leader on a ledge we can't walk up to: fight at once."""
    r = play(ON_FOOT + "canMount = false; useTerrain(function(x, z) return x < 290 and 60 or 64 end) leader.y = 64; px = 270\n"
             "at(8, function() leader.combat = true; combatUntil = 100 end)", leader=299, flag=False, until=60).ok("BossMod on")
    assert r.time_of("BossMod on") < 10


# ---- random terrain, checked independently of how the macro does it

def straight_walk(g, ax, az, bx, bz):
    """Can one walk from a to b in a straight line? In 0.25 y steps over the real ground."""
    n = max(1, int(((ax - bx) ** 2 + (az - bz) ** 2) ** 0.5 * 4))
    hs = [g.levelAt(ax + (bx - ax) * i / n, az + (bz - az) * i / n) for i in range(n + 1)]
    return all(h is not None for h in hs) and all(abs(p - q) <= 1 for p, q in zip(hs, hs[1:]))


def test_random_terrain():
    """Plateaus and holes of 4-9 y at random heights around the mark."""
    bad, good = [], 0
    for seed in range(150):
        r = random.Random(seed)
        size = r.choice([4, 6, 9])
        cells = ", ".join(f'["{i},{j}"] = {r.choice([60, 60, 60, 63, 64, 66, "false"])}' for i in range(-9, 10) for j in range(-9, 10))
        mx, mz = 300 + r.uniform(-3, 3), r.uniform(-3, 3)
        terrain = f"""
            local cells = {{ {cells}, ["0,0"] = 64 }}
            function levelAt(x, z)
                local h = cells[math.floor((x - 300) / {size} + 0.5) .. "," .. math.floor(z / {size} + 0.5)]
                if h == nil then return 60 end
                return h or nil
            end
            useTerrain(levelAt)
            """
        probe = play(terrain, until=0)
        if not probe.g.onMesh(mx, mz):
            continue
        run = play(terrain + mark(round(mx, 2), round(mz, 2), y=probe.g.levelAt(mx, mz), flag=(300 + r.uniform(-4, 4), r.uniform(-4, 4)))).ok(KILL)
        good += 1
        if not straight_walk(run.g, run.g.px, run.g.pz, mx, mz):
            bad.append(seed)
    assert good > 60 and not bad, f"{len(bad)} of {good} landed where the mark can't be reached: {bad[:10]}"


@pytest.mark.parametrize("spread", [2, 3])
def test_small_landing_spread_still_spreads(spread):
    r = play(mark(300), cfg={"LandingSpread": spread}).ok(KILL)
    assert 0.5 < ((r.g.px - 300) ** 2 + r.g.pz ** 2) ** 0.5 <= spread


def test_route_to_the_better_spot_is_refused_at_first():
    r = play(CLIFF + mark(299, y=64, flag=(293, 0)) + """
        local pf, n = IPC.vnavmesh.PathfindAndMoveTo, 0
        IPC.vnavmesh.PathfindAndMoveTo = function(v, f) if v.X > 296 then n = n + 1 if n <= 3 then return false end end return pf(v, f) end""").ok(KILL)
    assert r.g.px > 296.5


def test_mark_dies_before_we_land_below_it():
    """Nothing left to walk to: no corrections towards a dead mark."""
    play(CLIFF + mark(298, y=64, dies_at=1e9) + """
        local pf = IPC.vnavmesh.PathfindAndMoveTo
        IPC.vnavmesh.PathfindAndMoveTo = function(v, f) return pf(Vector3(math.min(v.X, 294), 60, v.Z), f) end
        at(5, function() mobs[1].CurrentHp = 0 end)""", until=60).ok("(ended)", never=["moving next to it"])


def test_corrections_do_not_count_as_flying_speed():
    play(CLIFF + mark(298, y=64) + """
        local pf, n = IPC.vnavmesh.PathfindAndMoveTo, 0
        IPC.vnavmesh.PathfindAndMoveTo = function(v, f)
            if v.X > 296 then n = n + 1 if n <= 2 then return pf(Vector3(294, 60, v.Z), f) end end return pf(v, f) end""").ok(
        KILL, "moving next to it", never=[" y/s (avg"])
