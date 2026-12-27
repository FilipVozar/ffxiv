"""vnavmesh or MappingTheRealm (MTR): with either, while one is missing, reloading or still building
its map. Every other test runs with MTR too: HUNTFLAG_NAV=mtr python3 -m pytest -q tests"""
import re

import pytest

from simlib import SIM, load_macro, play

KILL = "BossMod off (mark dead)"
MARK = """Flag.XFloat = {0}; addMob(1, "Mark1", 11, 100, {0}, 100)
    at({1}, function() mobs[1].CurrentHp = 0 end)
"""


def mark(x=300, dies=60):
    return MARK.format(x, dies)


# every call to the plugin fails from t0 to t1, as when it isn't there (see callFails in sim/game.lua)
GONE = """do local real = IPC.vnavmesh
    IPC.vnavmesh = setmetatable({{}}, {{ __index = function(_, k) return function(...)
        if clock >= {0} and clock < {1} then failed = (failed or 0) + 1; return callFails(...) end
        return real[k](...) end end }})
end
"""


def test_snd_does_not_insist_on_vnavmesh():
    """SND won't start a macro when a plugin in this list isn't enabled, and MTR needs vnavmesh disabled.
    The empty list has to be there: on an update, SND keeps the old value of everything that's missing."""
    metadata = load_macro().split("[[End Metadata]]")[0]
    assert "\nplugin_dependencies: []\n" in metadata


def test_says_which_plugin_it_uses():
    play(mark(), nav="vnavmesh").ok("navigation: vnavmesh", KILL)
    play(mark(), nav="mtr").ok("navigation: MappingTheRealm", KILL)


def test_no_navigation_plugin():
    r = play(mark() + GONE.format(0, 1e9)).ok("needs vnavmesh or MappingTheRealm", never=["BossMod on"])
    assert r.g.clock < 20


def test_plugin_still_loading_at_the_start():
    play(mark() + GONE.format(0, 4)).ok(KILL, never=["needs vnavmesh"])


def test_vnavmesh_disabled_while_the_game_runs():
    """MTR doesn't notice, so it has to be told to answer (Dalamud reports the unload before it saves "disabled",
    and MTR only looks at that moment). From Filip's log: it gave up after 10 s, and the teleport came to nothing."""
    r = play("bridgeOff = true\n" + mark(), nav="mtr").ok("/mtr vnavipc on", KILL, never=["needs vnavmesh"])
    assert r.time_of("BossMod on") < 12
    assert r.g.mtrCommands == 1


def test_mtr_refuses_to_take_over_at_first():
    r = play("bridgeOff = true; bridgeRefuses = 2\n" + mark(), nav="mtr").ok(KILL)
    assert r.g.mtrCommands == 3


def test_vnavmesh_still_loading_is_not_disturbed():
    """While it loads, SND says it isn't there, so MTR gets the command. That must not cost any time."""
    r = play(mark() + "IPC.IsInstalled = function() return clock >= 4 end\n" + GONE.format(0, 4), nav="vnavmesh").ok(KILL)
    assert r.time_of("BossMod on") < 13


def test_flag_in_another_zone_with_mtr_not_answering():
    r = play("bridgeOff = true; loading = false; Flag.TerritoryId = 9\n" + mark(300, 100) + """
        at(12, function() loading = true end)
        at(17, function() loading = false; Svc.ClientState.TerritoryType = 9; Player.Zone = 9 end)""", nav="mtr").ok(KILL)
    assert r.time_of("BossMod on") > 17


def test_mtr_stops_answering_between_two_marks():
    r = play(mark(300, 40) + """at(41, function() bridgeOff = true end)
        at(40.5, function() Flag.XFloat = -300; addMob(2, "Mark2", 12, 100, -300, 100) end)
        at(90, function() mobs[2].CurrentHp = 0 end)""", nav="mtr", until=120)
    assert r.count(KILL) == 2


def test_mtr_is_left_alone_when_all_is_well():
    assert play(mark(), nav="mtr").ok(KILL).g.mtrCommands == 0
    play(mark(), nav="vnavmesh").ok(KILL, never=["/mtr"])


@pytest.mark.parametrize("distance", [300, 1500])
@pytest.mark.parametrize("at", [1, 5, 8])
def test_plugin_updated_on_the_way(distance, at):
    """It's gone for 3 s, and whatever it was doing is gone too."""
    r = play(mark(distance, 100) + GONE.format(at, at + 3) + f"at({at}, function() moving = false; wps = {{}} end)").ok(KILL)
    assert r.count("navigation call failed") <= 9           # each function once


def test_plugin_gone_for_good():
    """Wait for it and say so. Never ask again and again: 50 or so failed calls in one go crash the game."""
    for t in (0.15, 1, 4.7, 8, 61):
        r = play(mark(1500 if t == 8 else 300) + GONE.format(t, 1e9) + """
            at(60.5, function() Flag.XFloat = -300; addMob(2, "Mark2", 12, 100, -300, 100) end)
            most = 0; do local t = tick; tick = function() local f = failed or 0; t(); most = math.max(most, (failed or 0) - f) end end""", until=100).ok()
        assert r.g.most <= 3


def test_animated_object_somewhere_in_the_zone():
    """In the air we ask MTR for ground anywhere, to see if its map is there. Wide searches fail then."""
    r = play("flyingNow = true; py = 90; changedAt = {200, 200}\n" + mark(), flight3d=True, nav="mtr").ok(KILL, never=["still building"])
    assert r.time_of("BossMod on") < 30


def test_mtr_refuses_a_move_for_a_moment():
    """It throws instead of accepting the route, e.g. while it reloads. The macro has to notice, and try again."""
    for t in (0, 0.5, 2, 4.3, 6):
        r = play(mark(1500, 100) + f"at({t}, function() mtrRefuse = clock + 1.5 end)\n"
             "usePlanner(4, function(f, to) return mkRoute({Vector3(f.X, 90, f.Z), Vector3(700, 90, 30), Vector3(to.X, to.Y, to.Z)}) end)",
                 nav="mtr").ok(KILL, never=["couldn't start moving"])
        if t in (0, 4.3):
            assert "navigation call failed, MoveTo" in r.text


def test_mtr_builds_its_ground_map_first():
    r = play("groundAt = 40\n" + mark(dies=100), nav="mtr").ok("still building this zone's ground map", KILL)
    assert 40 < r.time_of("BossMod on") < 60


def test_new_flag_while_mtr_builds():
    """With "Switch immediately" the wait ends for a new flag, and that one is hunted."""
    r = play("groundAt = 40\n" + mark(dies=1000) + """
        at(20, function() Flag.XFloat = -500; addMob(2, "Mark2", 12, 100, -500, 100) end)
        at(90, function() mobs[2].CurrentHp = 0 end)""", nav="mtr", cfg={"NewFlagMidLeg": "Switch immediately"}, until=120).ok(KILL)
    assert r.g.px < -400


def test_mtr_ground_map_never_comes():
    """Turned off or failed: carry on after two minutes, and don't wait again for the next mark."""
    r = play("groundAt = 1e9\n" + mark(dies=1000) + """
        at(150, function() mobs[1].CurrentHp = 0 end)
        at(150.5, function() Flag.XFloat = -200; addMob(2, "Mark2", 12, 100, -200, 100) end)
        at(200, function() mobs[2].CurrentHp = 0 end)""", nav="mtr").ok("continuing anyway")
    assert r.count("still building") == 1
    assert r.count(KILL) == 2


def test_waiting_for_the_map_is_not_learned_as_teleport_time():
    r = play("useAetheryte(1450); at(1, function() groundAt = 50 end)\n" + mark(1500, 100), nav="mtr", until=150).ok("teleport took", KILL)
    assert float(re.search(r"teleport took .*\(avg ([\d.]+)s\)", r.text)[1]) < 20


def test_mtr_retries_do_not_drag_on():
    """On foot below a ledge MTR plans again and again. Stop after about 3 s of standing there."""
    r = play(SIM["onfoot"] + "mounted, canMount = false, false; useTerrain(function(x, z) return x < 12 and 60 or 64 end)\n"
             'Flag.XFloat = 20; addMob(1, "Mark1", 11, 100, 20, 100); mobs[1].Position = Vector3(20, 64, 0)\n'
             "at(60, function() mobs[1].CurrentHp = 0 end)", nav="mtr").ok(KILL)
    assert r.time_of("BossMod on") < 15


def test_no_change_of_course_on_a_slope():
    """MTR's NearestPoint is the closest in 3D: beside (x, z) although there's ground right there."""
    for steep in (0.3, 0.7, 1.0):
        ground = f"60 + {steep} * math.max(0, math.min(60, x - 270))"
        play(f"useTerrain(function(x, z) return {ground} end)\n" + mark() + f"mobs[1].Position = Vector3(300, {60 + 30 * steep}, 0)",
             nav="mtr").ok(KILL, never=["can't walk to the mark", "landed where"])
