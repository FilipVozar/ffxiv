"""S ranks: people gather and pull together. HuntFlag goes there and waits, and never attacks first.

S ranks attack whoever comes close, so just landing beside one can start the fight.
"""
import random

import pytest

from simlib import play

KILL = "BossMod off (mark dead)"
ON = "BossMod on"
S = 'addS(1, "Big", 11, {0})\n'
FATE = """leader.combat = true; leader.tgt = mobs[1]"""


def safe(r):
    """We never came within reach of the S rank (10 y), nor targeted it."""
    assert r.g.closestToS >= 15, f"came within {r.g.closestToS:.0f}y of its hitbox\n{r.text}"
    assert r.g.curTarget is None
    return r


# ---- going there

@pytest.mark.parametrize("distance", [60, 300, 1500, -700])
def test_waits_at_an_s_rank(distance):
    r = safe(play(f"Flag.XFloat = {distance}\n" + S.format(distance), until=120).ok("S rank", never=[ON, "(ended)"]))
    assert abs(r.g.px - distance) <= 45                    # close enough to see it and join in


@pytest.mark.parametrize("off", [-55, -25, 25, 55])
def test_flag_is_off(off):
    safe(play("Flag.XFloat = 500\n" + S.format(500 + off), until=60).ok("S rank", never=[ON]))


@pytest.mark.parametrize("rank", ["A", "S", "Any", "B"])
def test_whatever_rank_is_set(rank):
    safe(play(S.format(300), cfg={"TargetRank": rank}, until=60).ok("S rank", never=[ON]))


@pytest.mark.parametrize("seed", range(60))
def test_never_within_reach_on_the_way(seed):
    """From any side, with the flag up to 50 y off, slow planning, and the S rank showing up late."""
    r = random.Random(seed)
    x, off, delay = r.choice([80, 200, 500, 1200]), r.randint(-50, 50), r.choice([0, .3, 1.5])
    res = play(f"""px, pz = {r.randint(-60, 60)}, {r.randint(-150, 150)}; loadRange = {r.choice([70, 90, 120])}
             useQueue(function() return {delay} end, function(f, to) return mkRoute({{Vector3(f.X, f.Y, f.Z), Vector3(to.X, to.Y, to.Z)}}) end)
             Flag.XFloat = {x}\n""" + S.format(x + off) + f"mobs[1].HitboxRadius = {r.choice([2.5, 6, 9.6])}", until=90).ok("S rank", never=[ON])
    # (it attacks at about 10; the simulated mount is twice as fast as a real one and flies 4 y between two looks)
    assert res.g.closestToS >= 9, f"came within {res.g.closestToS:.0f}y of its hitbox\n{res.text}"


def test_it_loads_in_late():
    """In a crowd the game shows a mark only when we're close: stop at once, don't fly on while a new path is planned."""
    r = play("loadRange = 45; useQueue(function() return 2 end, function(f, to) return mkRoute({Vector3(f.X, f.Y, f.Z), Vector3(to.X, to.Y, to.Z)}) end)\n"
             + S.format(300), until=60).ok("S rank", never=[ON])
    assert r.g.closestToS >= 12


def test_flag_right_next_to_us():
    r = safe(play("Flag.XFloat = 32\n" + S.format(32), until=30).ok("S rank", never=[ON]))
    assert abs(r.g.px) < 1


def test_we_are_already_too_close():
    play("Flag.XFloat = 5\n" + S.format(12), until=30).ok("S rank", never=[ON])


# ---- the fight

ATTACK = "at(40, function() attack(mobs[1]) end); at(80, function() mobs[1].CurrentHp = 0 end)\n"


def test_bossmod_joins_once_we_attack():
    r = play(S.format(300) + ATTACK, until=120).ok(ON, KILL, "(ended)")
    assert 40 <= r.time_of(ON) < 42


def test_killed_without_us():
    play(S.format(300) + "at(60, function() mobs[1].CurrentHp = 0 end)", until=120).ok("(ended)", never=[ON])


def test_pulled_early_by_someone_else():
    """We're watching it (as our target) and get hit by its AoEs: that's not us attacking."""
    play(S.format(300) + "at(30, function() curTarget = mobs[1]; combatUntil = 70 end)", until=90).ok("S rank", never=[ON])


@pytest.mark.parametrize("idle", [0, 2.5])
def test_only_watching_during_an_early_pull(idle):
    """Whatever the game reports for a cooldown that isn't running."""
    play(S.format(300) + f"gcdIdle = {idle}; at(30, function() curTarget = mobs[1]; combatUntil = 70; mobs[1].CurrentHp = 90 end)",
         until=90).ok("S rank", never=[ON])


def test_a_cooldown_from_before_does_not_count():
    """Our last attack on something else, then a look at the S rank."""
    play("Flag.XFloat = 32\n" + S.format(32) + "gcdAt = 0; curTarget = mobs[1]; combatUntil = 20", until=30).ok("S rank", never=[ON])


def test_mounting_is_not_attacking():
    play(S.format(300) + """local mt = getmetatable(Svc.Condition); local o = mt.__index
        mt.__index = function(t, k) if k == 27 and clock > 30 and clock < 32 then return true end return o(t, k) end
        at(25, function() curTarget = mobs[1] end); at(32, function() combatUntil = 60 end)""", until=60).ok("S rank", never=[ON])


def test_s_rank_hidden_by_the_crowd_during_the_fight():
    r = play(S.format(300) + ATTACK + """at(50, function() mobs[1].zone = 999 end); at(55, function() mobs[1].zone = 100 end)""", until=120).ok(KILL)
    assert r.time_of(KILL) >= 80


def test_we_fight_something_else_nearby():
    play(S.format(300) + 'addMob(2, "Trash", 12, 100, 280, 100); mobs[2].HuntRank = 0\nat(30, function() attack(mobs[2]) end)',
         until=60).ok("S rank", never=[ON])


def test_a_slow_first_spell():
    """The cooldown is over before a long cast hits and combat starts."""
    r = play(S.format(300) + "at(30, function() attack(mobs[1]); combatUntil = -1 end); at(33.5, function() combatUntil = 60 end)", until=60).ok(ON)
    assert 33 <= r.time_of(ON) < 35


# ---- the train goes on

NEXT = "at({0}, function() Flag.XFloat = {1}; addMob(2, 'Mark2', 12, 100, {1}, 100) end); at({2}, function() mobs[2].CurrentHp = 0 end)\n"


def test_new_flag_while_waiting():
    r = play(S.format(300) + NEXT.format(30, 900, 90), until=120).ok("target confirmed: Mark2", KILL)
    assert r.time_of(ON) > 30


@pytest.mark.parametrize("x", [340, 380, 250])
def test_new_flag_close_to_the_s_rank_while_waiting(x):
    """The zone's A rank can be close to the S rank: not a repeat of the S rank's flag."""
    play(S.format(300) + NEXT.format(30, x, 90), until=120).ok("target confirmed: Mark2", KILL)


def test_the_s_rank_flagged_again_from_somewhere_near_it():
    """We've walked up to it: stay there."""
    r = play(S.format(300) + "at(40, function() px = 285 end); at(50, function() Flag.XFloat = 312 end)", until=90).ok(never=["new flag", ON])
    assert abs(r.g.px - 285) < 1


def test_that_does_not_replace_the_next_flag():
    play(S.format(300) + "at(25, function() mobs[1].CurrentHp = 80 end)\n" + NEXT.format(30, 900, 100)
         + "at(35, function() Flag.XFloat = 310 end); at(60, function() mobs[1].CurrentHp = 0 end)", until=130).ok("target confirmed: Mark2", KILL)


def test_a_rank_at_a_flag_near_the_s_rank_shows_up_late():
    play(S.format(300) + """at(30, function() Flag.XFloat = 340 end); at(36, function() addMob(2, "Mark2", 12, 100, 340, 100) end)
         at(80, function() mobs[2].CurrentHp = 0 end)""", until=110).ok("target confirmed: Mark2", KILL)


def test_new_flag_after_somebody_pulled():
    """The fight is on without us: that's the usual early announcement, stay until it's dead."""
    r = play(S.format(300) + "at(25, function() mobs[1].CurrentHp = 80; end); at(50, function() mobs[1].CurrentHp = 0 end)\n"
             + NEXT.format(30, 900, 90), until=120).ok("target confirmed: Mark2")
    assert r.time_of("next flag: zone") >= 50


def test_new_flag_in_another_zone():
    """We can't go there by ourselves: keep waiting, and join in if we attack, until the teleport comes."""
    r = play(S.format(300) + "at(30, function() Flag.XFloat = 900; Flag.TerritoryId = 200 end)\n" + ATTACK, until=70).ok(ON)
    assert 40 <= r.time_of(ON) < 42


def test_teleported_away_to_the_next_flag():
    play(S.format(300) + """at(30, function() Flag.XFloat = 900; Flag.TerritoryId = 200; addMob(2, 'Mark2', 12, 200, 900, 100) end)
         at(40, function() loading = true end); at(44, function() loading = false; zone = 200; px = 0 end)
         at(90, function() mobs[2].CurrentHp = 0 end)""", until=120).ok("target confirmed: Mark2", KILL)


def test_new_flag_during_the_fight():
    r = play(S.format(300) + ATTACK + NEXT.format(50, 900, 140), until=180).ok("finishing this fight first", "target confirmed: Mark2")
    assert r.count(KILL) == 2 and r.time_of("next flag: zone") >= 80


def test_back_to_the_s_rank_when_its_flag_is_posted_again():
    r = play(S.format(300) + NEXT.format(30, 900, 70) + "at(80, function() Flag.XFloat = 300; startRun('run2') end)", until=140, stop_after=100).ok(KILL)
    assert abs(r.g.px - 300) <= 45 and r.count("S rank") >= 2


def test_s_rank_flag_again_on_the_way_to_the_next_mark():
    r = play(S.format(300) + "at(30, function() Flag.XFloat = 1500 end); at(35, function() Flag.XFloat = 300 end)", until=140).ok()
    assert abs(r.g.px - 300) <= 45


def test_a_rank_flagged_next_to_an_s_rank():
    """The flag decides: the A rank is what's flagged, even though the S rank loads in first."""
    play("Flag.XFloat = 300; " + S.format(250) + """addMob(2, "Mark2", 12, 100, 300, 100)
         at(60, function() mobs[2].CurrentHp = 0 end)""", until=90).ok("target confirmed: Mark2", KILL)


def test_a_rank_at_the_flag_loads_in_after_we_stopped_for_the_s_rank():
    play("Flag.XFloat = 300; " + S.format(280) + """at(10, function() addMob(2, "Mark2", 12, 100, 300, 100) end)
         at(60, function() mobs[2].CurrentHp = 0 end)""", until=90).ok("target confirmed: Mark2", KILL)


def test_a_rank_pulled_away_from_its_flag_with_an_s_rank_near_it():
    play("Flag.XFloat = 300; " + S.format(325) + """addMob(2, "Mark2", 12, 100, 268, 100)
         at(60, function() mobs[2].CurrentHp = 0 end)""", until=90).ok("target confirmed: Mark2", KILL)


def test_slow_planning():
    """vnavmesh can't cancel a route it's planning: it must not start flying it later."""
    r = play("Flag.XFloat = 100; useQueue(function() return 7 end, function(f, to) return mkRoute({Vector3(f.X, f.Y, f.Z), Vector3(to.X, to.Y, to.Z)}) end)\n"
             + S.format(100), until=60).ok("S rank", never=[ON])
    assert r.g.closestToS >= 10


def test_nowhere_to_wait():
    """On a plateau, 50 y above everything else."""
    r = play("""local flat = IPC.vnavmesh.PointOnFloor
        IPC.vnavmesh.PointOnFloor = function(p) return Vector3(p.X, math.abs(p.X - 300) + math.abs(p.Z) < 24 and p.Y >= 60 and 60 or 10, p.Z) end
        IPC.vnavmesh.NearestPoint = function(p, _, ey) local g = IPC.vnavmesh.PointOnFloor(p) return math.abs(p.Y - g.Y) <= ey and g or nil end\n"""
             + S.format(300), until=60).ok("S rank", never=[ON])
    assert 10 <= r.g.closestToS <= 45


def test_we_leave_the_zone_and_come_back():
    r = play(S.format(300) + "at(30, function() zone = 200 end); at(60, function() zone = 100; px = 0 end)", until=120).ok("S rank", never=[ON])
    assert abs(r.g.px - 300) <= 45


# ---- a hunt with someone to follow

def test_leader_leaves_the_flagged_s_rank():
    r = play(S.format(300) + "at(40, function() leader.x = 900 end)", leader=280, until=90).ok("S rank", never=[ON])
    assert abs(r.g.px - 900) <= 15


def test_leader_died_and_went_home():
    r = play(S.format(300) + """at(40, function() leader.zone = 200; leader.loaded = false end)
        at(60, function() attack(mobs[1]); combatUntil = 100 end)""", leader=280, until=90).ok(ON)
    assert 60 <= r.time_of(ON) < 62


def test_leader_is_still_on_the_way():
    r = play(S.format(300), leader=-900, until=60).ok("S rank", never=[ON, "following"])
    assert abs(r.g.px - 300) <= 45


def test_leader_somewhere_else_and_the_flag_was_not_for_the_s_rank():
    """An A-rank flag, its mark already dead, and an S rank not far from there."""
    r = play("Flag.XFloat = 700; " + S.format(745), leader=20, until=90).ok(never=[ON])
    assert abs(r.g.px - 20) <= 15


# ---- following

def follow(setup, **kw):
    return play(setup, flag=False, **{"leader": 30, "until": 60, **kw})


def test_leader_waits_at_an_s_rank():
    safe(follow(S.format(330), leader=300, saved_leader=0).ok("S rank", never=[ON]))


def test_leader_attacks_the_s_rank():
    """The one we follow runs in and attacks: not our decision."""
    safe(follow(S.format(60) + "at(20, function() leader.x = 55; " + FATE + " end); at(30, function() combatUntil = 55 end)").ok("S rank", never=[ON]))


def test_leader_attacks_and_so_do_we():
    r = follow(S.format(60) + "at(20, function() leader.x = 55; " + FATE + " end); at(30, function() attack(mobs[1]); combatUntil = 45 end)\n"
               "at(45, function() mobs[1].CurrentHp = 0; leader.combat = false; leader.tgt = nil end)").ok(ON, "fight over")
    assert 30 <= r.time_of(ON) < 32


TRASH = """addMob(2, "Trash", 12, 100, 62, 100); mobs[2].HuntRank = 0
    at(5, function() leader.combat = true; leader.tgt = mobs[2]; combatUntil = 60 end)
    at(25, function() mobs[2].CurrentHp = 0; leader.tgt = mobs[1] end)
"""


@pytest.mark.parametrize("setup", ['at(20, function() addS(1, "Big", 11, 75) end)', S.format(112)], ids=["spawns next to us", "50 y away"])
def test_s_rank_in_the_middle_of_another_fight(setup):
    """BossMod is on for a FATE or trash, then the leader turns to an S rank."""
    r = follow(setup + "\n" + TRASH, leader=60, until=60).ok(ON)
    assert not r.g.bossOn and r.count(ON) == 1, r.text
    assert r.g.curTarget is None or r.g.curTarget.Name != "Big"


def test_other_fight_while_we_watch_an_s_rank_further_away():
    """BossMod attacks our target, whatever we fight."""
    follow(S.format(112) + TRASH + "at(3, function() curTarget = mobs[1] end)", leader=60, until=24).ok(never=[ON])


def test_leader_goes_on():
    r = follow(S.format(60) + "at(20, function() leader.x = 150 end)").ok("S rank")
    assert abs(r.g.px - 150) <= 15


def test_leader_far_away_and_we_stand_near_an_s_rank():
    r = follow(S.format(35), leader=600, saved_leader=0).ok(never=["S rank"])
    assert abs(r.g.px - 600) <= 15


def test_leader_flies_past_an_s_rank():
    r = follow(S.format(200) + """local t = tick
        tick = function() t() if clock > 3 and leader.x < 600 then leader.x = leader.x + 0.9 end end""").ok(never=["S rank"])
    assert abs(r.g.px - 600) <= 15


def test_new_flag_while_waiting_with_the_leader():
    follow(S.format(60) + """at(20, function() Instances.Map.IsFlagMarkerSet = true; Flag.XFloat = 500; addMob(2, "Mark2", 12, 100, 500, 100) end)
           at(50, function() mobs[2].CurrentHp = 0 end)""", until=80).ok("target confirmed: Mark2", KILL)
