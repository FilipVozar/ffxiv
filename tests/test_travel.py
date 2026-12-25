"""Getting to the flag: short legs, long flights with a background route, walls, slow or failing vnavmesh."""
import pytest

from simlib import play

DONE = ("BossMod on", "BossMod off (mark dead)", "(ended)")


def mark(x, dies_at):
    return f'Flag.XFloat = {x}; addMob(1, "Mark1", 11, 100, {x}, 100)\nat({dies_at}, function() mobs[1].CurrentHp = 0 end)\n'


def route(*points):
    """A Lua route function: from, the given (x, z) points at ground level, to."""
    mid = "".join(f"Vector3({x}, 60, {z}), " for x, z in points)
    return f"function(f, to) return mkRoute({{ Vector3(f.X, 60, f.Z), {mid}Vector3(to.X, to.Y, to.Z) }}, MODE) end"


# a wall across the straight line at x = 600, passable at z >= 150; vnav's own paths go around it
WALL = """
wallBlock = function(x, z) return x >= 600 and x <= 620 and z < 150 end
IPC.vnavmesh.PathfindAndMoveTo = function(v)
    if px < 600 and v.X > 620 then wps = { Vector3(px, 60, 200), Vector3(610, 60, 200), Vector3(v.X, 60, v.Z) }
    else wps = { Vector3(v.X, 60, v.Z) } end
    moving = true
    return true
end
"""
AROUND = route((400, 0), (610, 200), (800, 0))
STRAIGHT = route()
# a wall at x = 200 that lets us through after two seconds of trying (as if we climbed over it)
SOFT_WALL = "wallBlock = function(x, z) if x >= 200 and x <= 210 then hits = (hits or 0) + 1 return hits < 40 end return false end\n"


def test_short_leg():
    play(mark(300, 40)).ok(*DONE)


def test_leg_within_navrange_needs_no_background_plan():
    play(mark(700, 80)).ok(*DONE, never=["planning"])


@pytest.mark.parametrize("mode", ["indexer", "get_Item", "array"])
def test_wall_route_ready_after_4s(mode):
    """The route must be readable in each of the three ways SND's Lua bridge may offer."""
    play(f'MODE = "{mode}"' + WALL + f"usePlanner(4, {AROUND})\n" + mark(1500, 140)).ok(*DONE, f"read via {mode}", "switched onto")


def test_wall_slow_route_waits_for_it_when_stuck():
    play(WALL + f"usePlanner(25, {AROUND})\n" + mark(1500, 160)).ok(*DONE, "waiting for the planned route", "switched onto")


def test_background_plan_fails_then_old_hand_over():
    play(WALL + f"local n, r = 0, {AROUND} usePlanner(4, function(f, to) n = n + 1 if n == 1 then return nil end return r(f, to) end)\n"
         + mark(1500, 200)).ok(*DONE, "background plan failed")


def test_route_starting_backwards_is_kept_in_reserve_for_the_wall():
    play(WALL + f"usePlanner(4, {route((-100, 200), (700, 200), (700, 0))})\n" + mark(1500, 160)).ok(
        *DONE, "reserve", "switching onto the planned route")


def test_switch_immediately_mid_plan():
    play(WALL + f"usePlanner(10, {AROUND})\n" + """
        Flag.XFloat = 1500; addMob(1, "Mark1", 11, 100, 1500, 100); addMob(2, "Mark2", 12, 100, -1200, 100)
        at(5, function() Flag.XFloat = -1200 end)
        at(150, function() mobs[2].CurrentHp = 0 end)""",
         cfg={"NewFlagMidLeg": "Switch immediately"}).ok("switching to it", "targeting Mark2", *DONE)


def test_plan_ahead_off():
    play(WALL + f"usePlanner(4, {AROUND})\n" + mark(1500, 200), cfg={"PlanAhead": False}).ok(*DONE, never=["planning the full"])


def test_next_flag_mid_leg_finishes_current_mark_first():
    r = play(f"usePlanner(3, {STRAIGHT})\n" + """
        Flag.XFloat = 1200; addMob(1, "Mark1", 11, 100, 1200, 100); addMob(2, "Mark2", 12, 100, 300, 100)
        at(10, function() Flag.XFloat = 300 end)
        at(90, function() mobs[1].CurrentHp = 0 end)
        at(140, function() mobs[2].CurrentHp = 0 end)""").ok("finishing the current mark first")
    assert r.count("BossMod off (mark dead)") == 2


# ---- vnav answers one query at a time

def test_slow_vnav_never_gets_a_second_query():
    r = play(WALL + f"useQueue(function() return 35 end, {AROUND})\n" + mark(1500, 190)).ok(*DONE, "still running", "switched onto")
    assert r.g.pathfindCalls == 1


def test_harmless_sideways_detour_stays_in_reserve():
    play(f"useQueue(function() return 12 end, {route((500, 300), (1000, 300))})\n" + mark(1100, 150)).ok(*DONE, "reserve", "planning afresh")


def test_open_terrain_slow_plan_heads_for_the_flag():
    play(f"useQueue(function() return 40 end, {STRAIGHT})\n" + mark(950, 150)).ok(*DONE, "heading for the flag")


HILL = """IPC.vnavmesh.PointOnFloor = function(p)
    if p.X > 1000 and p.X < 1200 then return Vector3(p.X, 300, p.Z) end return Vector3(p.X, 60, p.Z) end\n"""


def test_partial_route_through_a_hill_is_cut():
    play(HILL + f"useQueue(function() return 4 end, {route((500, 0), (700, 0))})\n" + mark(1500, 150)).ok(*DONE, "partial")


def test_long_last_segment_over_open_ground_is_not_partial():
    play(f"useQueue(function() return 4 end, {route((500, 0), (700, 0))})\n" + mark(1500, 150)).ok(*DONE, never=["partial"])


# ---- broken or missing plans

def test_plan_task_throws():
    play('IPC.vnavmesh.Pathfind = function() return setmetatable({}, { __index = function() error("boom") end }) end\n'
         + mark(1500, 150)).ok(*DONE, "lost track")


def test_unreadable_route():
    play(f"local n, r = 0, {STRAIGHT} usePlanner(3, function(f, to) n = n + 1 if n == 1 then return {{ Count = 3 }} end return r(f, to) end)\n"
         + mark(1500, 150)).ok(*DONE, "couldn't read")


def test_player_stops_vnav_while_the_plan_is_pending():
    play(f"usePlanner(30, {STRAIGHT})\nat(10, function() moving = false end)\n" + mark(1500, 150)).ok(*DONE)


def test_plan_never_completes_in_the_open():
    play(f"usePlanner(1e9, {STRAIGHT})\n" + mark(1500, 150)).ok(*DONE)


def test_plan_never_completes_and_a_wall_near_the_flag():
    """Climb and retry must not send us back to the end of the straight line."""
    play(f"usePlanner(1e9, {STRAIGHT})\n"
         "wallBlock = function(x, z) if x >= 1470 and x <= 1480 then hits = (hits or 0) + 1 return hits < 40 end return false end\n"
         + mark(1500, 250), until=300).ok(*DONE)


def test_plan_never_completes_and_no_way_through_is_bounded():
    play("usePlanner(1e9, function() return nil end)\nwallBlock = function(x) return x >= 1455 and x <= 1460 end\n"
         + mark(1500, 290)).ok("giving up on the background plan")


def test_60s_plan_and_a_wall_near_the_flag():
    play(f"usePlanner(60, {route((1460, 100), (1490, 100))})\n"
         "wallBlock = function(x, z) return x >= 1470 and x <= 1480 and z < 50 end\n" + mark(1500, 150)).ok(*DONE)


def test_one_climb_does_not_force_later_joins():
    """After a climb that worked, a harmless detour route must still stay in reserve."""
    play(SOFT_WALL + f"useQueue(function() return 12 end, {route((500, 300), (1000, 300))})\n" + mark(1100, 150)).ok(
        *DONE, "reserve", never=["switched onto"])


def test_partial_route_ending_behind_us_is_not_used():
    r = play(SOFT_WALL + HILL + f"useQueue(function() return 25 end, {route((500, 0), (700, 0))})\n" + mark(1500, 150)).ok(*DONE)
    assert r.g.maxBack < 20


def test_plan_ready_during_the_last_direct_stretch():
    play(f"usePlanner(28.2, {route((500, 300), (1400, 300))})\n" + mark(1100, 150)).ok(*DONE)


def test_vnav_still_running_at_the_flag_is_not_stuck():
    play(f"usePlanner(70, {STRAIGHT})\n" + mark(1500, 150) + """
        local ir = IPC.vnavmesh.IsRunning
        IPC.vnavmesh.IsRunning = function() return ir() or (math.abs(px - Flag.XFloat) < 3 and clock < 65) end""").ok(*DONE, never=["stuck"])


# ---- never fly back

def test_reserve_route_is_used_at_navrange_without_a_new_query():
    r = play(f"local n, r = 0, {route((0, 80), (300, 80), (700, 60))} usePlanner(8, function(f, to) n = n + 1 if n > 1 then return nil end return r(f, to) end)\n"
             + mark(1025, 120)).ok(*DONE, "reserve", "switched onto", never=["hand-over failed"])
    assert r.g.maxBack <= 5


def test_slow_hand_over_route_is_joined_where_we_are():
    r = play("usePlanner(6, function(f, to) return mkRoute({ Vector3(f.X, 60, f.Z), Vector3(f.X + 200, 60, 10), Vector3(to.X, to.Y, to.Z) }) end)\n"
             + mark(1100, 120), cfg={"PlanAhead": False}).ok(*DONE, "joined")
    assert r.g.maxBack <= 5


def test_failed_hand_over_stops_and_says_why():
    r = play("usePlanner(3, function() return nil end)\n" + mark(1100, 120), cfg={"PlanAhead": False}).ok(*DONE, "hand-over failed (")
    assert r.g.maxBack <= 5


def test_failed_hand_over_uses_the_reserve_route():
    play(f"local n, r = 0, {route((0, 150), (900, 150))} usePlanner(5, function(f, to) n = n + 1 if n > 1 then return mkRoute({{}}) end return r(f, to) end)\n"
         + mark(1025, 120)).ok(*DONE, "planning afresh", "using the background route", "switched onto", never=["stopping and letting"])


# ---- teleport within the map

def test_teleports_to_an_aetheryte_next_to_the_flag():
    play("useAetheryte(1450)\n" + mark(1500, 60)).ok("teleport to Camp", "teleport took", *DONE)


# ---- landing spots

def named(name):
    return f"""
local mt = getmetatable(Entity); local o = mt.__index
mt.__index = function(t, k) local v = o(t, k) if k == "Player" and v then v.Name = "{name}" end return v end
"""


def dist(g, x, z):
    return ((g.px - x) ** 2 + (g.pz - z) ** 2) ** 0.5


def test_each_character_lands_on_its_own_spot():
    a, b, a2 = (play(named(n) + mark(300, 60)).ok("landing spot", *DONE).g for n in ("Alpha Tester", "Beta Tester", "Alpha Tester"))
    assert dist(a, b.px, b.pz) > 2
    assert dist(a, a2.px, a2.pz) < 0.5
    for g in (a, b):
        assert 3 < dist(g, 300, 0) <= 13
        assert g.px < 300  # on the side we came from


def test_landing_spread_0_is_the_exact_spot():
    r = play(named("Alpha Tester") + mark(300, 60), cfg={"LandingSpread": 0}).ok(*DONE, never=["landing spot"])
    assert dist(r.g, 300, 0) <= 2.5


def test_lands_beside_a_mark_that_is_off_the_flag():
    r = play(named("Alpha Tester") + mark(300, 60) + "mobs[1].Position = Vector3(300, 60, 45)").ok("heading to it", *DONE)
    assert 3 < dist(r.g, 300, 45) <= 12


def test_no_ground_beside_the_flag_is_the_exact_spot():
    play(named("Alpha Tester") + mark(300, 60) + """
        local pf = IPC.vnavmesh.PointOnFloor
        IPC.vnavmesh.PointOnFloor = function(p, a, e)
            local off = math.max(math.abs(p.X - 300), math.abs(p.Z))
            if off > 1 and off < 20 then return nil end return pf(p, a, e) end
        IPC.vnavmesh.NearestPoint = function(p, e) return IPC.vnavmesh.PointOnFloor(p, false, e) end""").ok(*DONE, never=["landing spot"])


def test_mark_under_a_deck_is_approached_on_its_own_level():
    r = play(mark(300, 60) + """
        mobs[1].Position = Vector3(302, 60, 0)
        IPC.vnavmesh.PointOnFloor = function(p) return Vector3(p.X, math.abs(p.X - 300) < 40 and p.Y >= 100 and 100 or 60, p.Z) end
        local pf = IPC.vnavmesh.PathfindAndMoveTo
        IPC.vnavmesh.PathfindAndMoveTo = function(v, f) lastDestY = v.Y return pf(v, f) end""").ok(*DONE)
    assert r.g.lastDestY == 60


# ---- loading screens

def test_loading_screen_while_mounting():
    play(mark(500, 60) + """
        local cm = getmetatable(Svc.Condition); local oc = cm.__index
        cm.__index = function(t, k) if k == 4 then return mounted or false end return oc(t, k) end
        at(1, function() playerGone = true; loading = true end)
        at(8, function() playerGone = false; loading = false; mounted = true end)""").ok(*DONE)


def test_mounts_again_after_a_loading_screen_mid_flight():
    """The old path must be stopped, or it keeps us moving and mounting fails."""
    play(mark(700, 80) + """
        local up = true
        local cm = getmetatable(Svc.Condition); local oc = cm.__index
        cm.__index = function(t, k) if k == 4 then return up end return oc(t, k) end
        local oy = yield
        yield = function(c)
            if c:find("Mount Roulette") and not moving then at(clock + 1, function() if not moving then up = true end end) end
            return oy(c)
        end
        at(5, function() up = false; loading = true end)
        at(8, function() loading = false end)""").ok(*DONE, never=["couldn't mount, running"])


SWITCH_ZONE = """
Flag.XFloat = 700
at({t}, function() Flag.TerritoryId = 200; Flag.XFloat = 50 end)
at({t} + 5, function() stillFlying = moving end)"""


def test_stops_flying_while_waiting_for_another_zone():
    r = play(SWITCH_ZONE.format(t=3), cfg={"NewFlagMidLeg": "Switch immediately"}, until=10).ok("waiting to arrive")
    assert not r.g.stillFlying


def test_stops_a_path_that_was_still_being_planned_when_the_zone_changed():
    r = play("""
        local pend
        IPC.vnavmesh.PathfindAndMoveTo = function(v) if pend then return false end pend = { v = v, t = clock + 3 } return true end
        IPC.vnavmesh.PathfindInProgress = function() return pend ~= nil end
        local ot = tick
        tick = function() if pend and clock >= pend.t then wps = { pend.v }; moving = true; pend = nil end ot() end
        """ + SWITCH_ZONE.format(t=1.5), cfg={"NewFlagMidLeg": "Switch immediately"}, until=12).ok()
    assert not r.g.stillFlying
