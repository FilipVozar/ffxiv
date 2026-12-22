"""Which flag to go to, which mark to fight, and when a flag is a repeat.

The rule behind most of these: never skip a living mark, never go back to a dead one.
"""
import pytest

from simlib import play

KILL = "BossMod off (mark dead)"


def confirmed(r):
    return [line.split("confirmed: ")[1].split()[0] for line in r.lines if "target confirmed" in line]


# ---- a flag right next to us

def test_close_flag_without_a_mark_does_not_move_us():
    r = play("Flag.XFloat = 10", until=20).ok("no hunt mark near it, staying put", "(ended)")
    assert abs(r.g.px) < 1


def test_close_flag_with_the_mark_there_is_fought_from_where_we_stand():
    r = play("""Flag.XFloat = 15; addMob(1, "Mark1", 11, 100, 18, 100)
                at(20, function() mobs[1].CurrentHp = 0 end)""", until=40).ok("engaging without moving", "BossMod on", KILL)
    assert abs(r.g.px) < 1


def test_close_flag_whose_mark_loads_in_a_second_later():
    play("""Flag.XFloat = 30
            at(1, function() addMob(1, "Mark1", 11, 100, 30, 100) end)
            at(20, function() mobs[1].CurrentHp = 0 end)""", until=40).ok("engaging without moving", KILL)


def test_flag_60y_away_is_travelled_to():
    play("""Flag.XFloat = 60; addMob(1, "Mark1", 11, 100, 60, 100)
            at(30, function() mobs[1].CurrentHp = 0 end)""", until=50).ok(KILL, never=["without moving", "staying put"])


def test_close_flag_while_still_in_combat():
    assert abs(play("Flag.XFloat = 12; combatUntil = 4", until=30).ok().g.px) < 1


def test_empty_flag_next_to_the_aetheryte_we_teleported_to():
    assert abs(play("useAetheryte(1500); Flag.XFloat = 1515", until=60).ok("staying put").g.px - 1500) < 1


def test_mark_next_to_the_aetheryte_loads_in_4s_after_the_teleport():
    play("""useAetheryte(1500); Flag.XFloat = 1515
            local tp = Actions.Teleport
            Actions.Teleport = function(i) tp(i) at(clock + 8, function() addMob(1, "Mark1", 11, 100, 1520, 100) end) end
            at(60, function() if mobs[1] then mobs[1].CurrentHp = 0 end end)""", until=90).ok(KILL)


def test_run_started_during_the_loading_screen():
    play("""Flag.XFloat = 20; loading = true
            at(4, function() loading = false end)
            at(6.5, function() addMob(1, "Mark1", 11, 100, 22, 100) end)
            at(40, function() if mobs[1] then mobs[1].CurrentHp = 0 end end)""", until=60).ok(KILL)


# ---- the right mark

def test_other_a_rank_on_our_side_of_the_flag_loads_in_first():
    r = play("""Flag.XFloat = 300; addMob(1, "MarkB", 11, 100, 250, 100); addMob(2, "MarkA", 12, 100, 300, 100)
                at(60, function() mobs[2].CurrentHp = 0 end)""", until=90).ok(KILL)
    assert confirmed(r) == ["MarkA"]


def test_our_mark_stays_the_target_when_pulled_away_from_the_flag():
    r = play("""Flag.XFloat = 300; addMob(1, "MarkA", 11, 100, 300, 100); addMob(2, "MarkB", 12, 100, 340, 100)
                local t = tick
                tick = function() t()
                    local p = mobs[1].Position
                    if clock > 5 and p.X > 245 then mobs[1].Position = Vector3(p.X - 0.4, 60, 0) end
                end
                at(60, function() mobs[1].CurrentHp = 0 end)""", until=90).ok(KILL)
    assert confirmed(r) == ["MarkA"]


# ---- fights

@pytest.mark.parametrize("glitch", ['error("read failed")', "return nil"])
def test_mark_unreadable_for_a_moment_is_not_dead(glitch):
    r = play(f"""Flag.XFloat = 200; addMob(1, "Mark1", 11, 100, 200, 100)
        local mt = getmetatable(Entity); local o = mt.__index
        mt.__index = function(t, k) if k == 1 and clock > 30 and clock < 30.3 then {glitch} end return o(t, k) end
        at(50, function() mobs[1].CurrentHp = 0 end)""", until=80).ok(KILL)
    assert r.time_of(KILL) >= 50


def test_fights_do_not_scan_the_whole_object_table():
    r = play("""Svc.Objects.Length = 600; reads = 0
        Flag.XFloat = 100; addMob(300, "Mark1", 11, 100, 100, 100)
        local mt = getmetatable(Entity); local o = mt.__index
        mt.__index = function(t, k) if type(k) == "number" and clock >= 20 and clock < 40 then reads = reads + 1 end return o(t, k) end
        at(50, function() mobs[300].CurrentHp = 0 end)""", until=70).ok(KILL)
    assert r.g.reads / 20 < 50  # per second


def test_stopping_mid_fight_turns_bossmod_off():
    r = play("""Flag.XFloat = 20; addMob(1, "Mark1", 11, 100, 22, 100)
                at(15, function() wasOn = bossOn; stopRun() end)""", until=20, stop_after=17).ok("BossMod on")
    assert r.g.wasOn and not r.g.bossOn


def test_a_run_that_did_nothing_leaves_bossmod_alone():
    r = play("Flag.XFloat = 300; bossOn = true\nat(3, stopRun)", last_flag="100 300 0 0 1", until=6, stop_after=5).ok("same flag as before")
    assert r.g.bossOn


# ---- re-announcements and new flags

def test_re_announcement_30y_off_is_not_hunted_again_when_following():
    r = play("""addMob(1, "Mark1", 11, 100, 300, 100)
        at(5, function() Instances.Map.IsFlagMarkerSet = true; Flag.XFloat = 300 end)
        at(9, function() Flag.XFloat = 330 end)
        at(60, function() mobs[1].CurrentHp = 0 end)""", leader=0, flag=False, saved_leader=0, until=110).ok(KILL)
    assert r.count("hunting it") == 1


def test_re_announcement_is_ignored_even_with_another_mark_alive_elsewhere():
    r = play("""addMob(1, "MarkA", 11, 100, 300, 100); addMob(2, "MarkB", 12, 100, 240, 100)
        at(5, function() Instances.Map.IsFlagMarkerSet = true; Flag.XFloat = 300 end)
        at(9, function() Flag.XFloat = 330 end)
        at(60, function() mobs[1].CurrentHp = 0 end)""", leader=0, flag=False, saved_leader=0, until=110).ok(KILL)
    assert r.count("hunting it") == 1


def test_re_announcement_30y_off_is_ignored_by_the_next_run():
    play("""Flag.XFloat = 300; addMob(1, "Mark1", 11, 100, 300, 100)
            at(3, function() Flag.XFloat = 330 end)
            at(40, function() mobs[1].CurrentHp = 0 end)
            at(60, function() startRun("run2") end)""", stop_after=62, until=90).ok("same flag as before")


@pytest.mark.parametrize("x, flagged_at", [(350, 50), (385, 9)])
def test_other_a_rank_nearby_flagged_before_the_first_died(x, flagged_at):
    r = play(f"""addMob(1, "MarkA", 11, 100, 300, 100); addMob(2, "MarkB", 12, 100, {x}, 100)
        at(5, function() Instances.Map.IsFlagMarkerSet = true; Flag.XFloat = 300 end)
        at({flagged_at}, function() Flag.XFloat = {x} end)
        at(60, function() mobs[1].CurrentHp = 0 end)
        at(120, function() mobs[2].CurrentHp = 0 end)""", leader=0, flag=False, saved_leader=0, until=200).ok()
    assert r.count(KILL) == 2


def test_other_a_rank_flagged_before_the_first_died_separate_runs():
    r = play("""Flag.XFloat = 300; addMob(1, "MarkA", 11, 100, 300, 100); addMob(2, "MarkB", 12, 100, 350, 100)
        at(50, function() Flag.XFloat = 350 end)
        at(60, function() mobs[1].CurrentHp = 0 end)
        at(80, function() startRun("run2") end)
        at(130, function() mobs[2].CurrentHp = 0 end)""", stop_after=82, until=200).ok()
    assert r.count(KILL) == 2


def test_other_a_rank_flagged_after_the_first_died():
    play("""addMob(1, "MarkA", 11, 100, 300, 100); addMob(2, "MarkB", 12, 100, 350, 100)
            at(5, function() Instances.Map.IsFlagMarkerSet = true; Flag.XFloat = 300 end)
            at(60, function() mobs[1].CurrentHp = 0 end)
            at(90, function() Flag.XFloat = 350 end)
            at(140, function() mobs[2].CurrentHp = 0 end)""", leader=0, flag=False, saved_leader=0, until=200).ok("targeting MarkB")


def test_exact_re_post_after_the_kill_is_ignored():
    r = play("""addMob(1, "Mark1", 11, 100, 300, 100)
        at(5, function() Instances.Map.IsFlagMarkerSet = true; Flag.XFloat = 300 end)
        at(60, function() mobs[1].CurrentHp = 0 end)
        at(90, function() Flag.XFloat = 301 end)""", leader=0, flag=False, saved_leader=0, until=150).ok(KILL)
    assert r.count("hunting it") == 1


def test_same_spot_flagged_much_later_is_hunted_again():
    play("""addMob(1, "Mark1", 11, 100, 300, 100)
            at(5, function() Instances.Map.IsFlagMarkerSet = true; Flag.XFloat = 300 end)
            at(60, function() mobs[1].CurrentHp = 0 end)
            at(70, function() Instances.Map.IsFlagMarkerSet = false end)
            at(400, function() addMob(1, "Mark1b", 13, 100, 300, 100); Instances.Map.IsFlagMarkerSet = true end)""",
         leader=0, flag=False, saved_leader=0, until=460).ok("targeting Mark1b")


def test_new_mark_at_a_spot_from_two_flags_ago():
    """A train through the next instance of a zone uses the same spawn points."""
    play("""Flag.XFloat = 200; addMob(1, "MarkX", 11, 100, 200, 100)
            at(30, function() mobs[1].CurrentHp = 0 end)
            at(45, function() Flag.XFloat = 500; addMob(2, "MarkY", 12, 100, 500, 100); startRun("run2") end)
            at(80, function() mobs[1] = nil; mobs[2].CurrentHp = 0; Flag.XFloat = 201; addMob(3, "MarkX2", 13, 100, 201, 100); startRun("run3") end)
            at(130, function() mobs[3].CurrentHp = 0 end)""", stop_after=81, until=220).ok("targeting MarkX2")


def test_new_mark_at_a_spot_killed_long_ago_called_during_a_long_fight():
    r = play("""addMob(1, "MarkA", 11, 100, 300, 100); addMob(2, "MarkB", 12, 100, 900, 100)
        at(3, function() Instances.Map.IsFlagMarkerSet = true; Flag.XFloat = 300 end)
        at(30, function() mobs[1].CurrentHp = 0 end)
        at(32, function() mobs[1] = nil; Flag.XFloat = 900 end)
        at(220, function() addMob(3, "MarkA2", 13, 100, 300, 100); Flag.XFloat = 300 end)
        at(230, function() mobs[2].CurrentHp = 0 end)
        at(290, function() mobs[3].CurrentHp = 0 end)""", leader=0, flag=False, saved_leader=0, until=340).ok()
    assert r.count(KILL) == 3


def test_dead_marks_flag_left_on_the_map_does_not_pull_us_back():
    r = play("""Flag.XFloat = 300; addMob(1, "MarkA", 11, 100, 300, 100); addMob(2, "MarkB", 12, 100, 900, 100)
        at(20, function() Flag.XFloat = 900 end)
        at(22, function() Flag.XFloat = 300 end)
        at(30, function() mobs[1].CurrentHp = 0 end)
        at(80, function() mobs[2].CurrentHp = 0 end)""", until=150).ok()
    assert r.count(KILL) == 2 and abs(r.g.px - 900) < 30


def test_flag_we_never_got_to_counts_when_posted_again():
    r = play("""Flag.TerritoryId = 200; Flag.XFloat = 300; addMob(1, "MarkB", 11, 200, 300, 100)
        at(3, function() Flag.TerritoryId = 100; Flag.XFloat = 400; addMob(2, "MarkC", 12, 100, 400, 100) end)
        at(40, function() Flag.TerritoryId = 200; Flag.XFloat = 300 end)
        at(60, function() mobs[2].CurrentHp = 0 end)
        at(64, function() zone = 200 end)
        at(120, function() mobs[1].CurrentHp = 0 end)""", until=160).ok()
    assert r.count(KILL) == 2
