"""Follow mode: no new flag, a party member as focus target."""
from simlib import LEADER_NAME, play

FOLLOWING = f"following {LEADER_NAME}"
WITH = f"with {LEADER_NAME}"


def follow(setup="", *, leader=600, saved_leader=0, **kw):
    """No flag on the map. Leaders over 200 y away aren't loaded, so they're found by the saved name."""
    return play(setup, leader=leader, saved_leader=saved_leader, flag=False, **{"until": 90, **kw})


# ---- who to follow

def test_follows_a_leader_600y_away():
    r = follow().ok(f"{FOLLOWING} (followed last time)", WITH)
    assert abs(r.g.px - 600) <= 10


def test_keeps_up_with_a_moving_leader():
    follow("local t = tick\ntick = function() t() if clock > 5 and clock < 40 then leader.x = leader.x + 0.6 end end").ok(WITH)


def test_no_focus_target_no_flag():
    follow(focus=False, saved_leader=None, until=10).ok("No flag set.", never=["following"])


def test_leader_too_far_away_and_nobody_saved():
    follow(saved_leader=None, until=10).ok("No flag set.", never=["following"])


def test_focus_target_on_ourselves():
    follow("""local mt = getmetatable(Entity); local o = mt.__index
        mt.__index = function(t, k)
            if k == "FocusTarget" then return { Type = "Pc", Name = "Me", Position = Vector3(px, py, pz) } end
            local v = o(t, k) if k == "Player" and v then v.Name = "Me" end return v end""",
           saved_leader=None, until=10).ok("No flag set.", never=["following"])


def test_setting_off():
    follow(cfg={"FollowFocusTarget": False}, until=10).ok("No flag set.", never=["following"])


def test_leader_goes_to_another_zone():
    follow("at(60, function() leader.zone = 999; leader.loaded = false end)", leader=1500).ok(FOLLOWING, "another zone")


HUNT = """addMob(1, "Mark1", 11, 100, 300, 100)
at(40, function() mobs[1].CurrentHp = 0 end)"""


def test_a_saved_name_never_pulls_a_plain_hunt_into_following():
    for age in (0, 5000):
        play(HUNT, leader=-800, focus=False, saved_leader=age, until=90).ok("BossMod off (mark dead)", "(ended)", never=["following"])


def test_an_old_saved_name_is_not_used():
    follow(leader=-800, focus=False, saved_leader=5000, until=10).ok("No flag set.", never=["following"])


# ---- fighting

def test_fate_fight_with_level_sync():
    follow("""addMob(1, "FateMob", 21, 100, 40, 100); mobs[1].HuntRank = 0
        at(5, function() leader.combat = true; leader.tgt = mobs[1]; Fates.CurrentFate = { MaxLevel = 90 }; combatUntil = 25 end)
        at(25, function() leader.combat = false; leader.tgt = nil end)""", leader=30, until=60).ok(
        "fighting alongside", "BossMod on", "level sync on", "fight over")


def test_leader_lost_mid_fight_turns_bossmod_off():
    r = follow("""addMob(1, "FateMob", 21, 100, 30, 100); mobs[1].HuntRank = 0
        at(3, function() leader.combat = true; leader.tgt = mobs[1]; combatUntil = 10 end)
        at(8, function() leader.loaded = false; leader.gone = true end)""", leader=20, until=60).ok("fight over")
    assert not r.g.bossOn


# ---- landing

AIRBORNE = "py = 100; flyingNow = true\n"


def test_lands_beside_a_leader_on_the_ground():
    assert not follow(AIRBORNE, leader=400, flight3d=True).ok(WITH).g.flyingNow


def test_lands_before_joining_the_fight():
    r = follow(AIRBORNE + "leader.combat = true", leader=400, flight3d=True).ok("fighting alongside")
    assert not r.g.flyingNow


def test_lands_when_a_hovering_leader_lands():
    r = follow(AIRBORNE + "leader.y = 90\nat(30, function() leader.y = 60 end)", leader=400, flight3d=True).ok()
    assert not r.g.flyingNow


def test_joins_the_fight_anyway_if_it_cannot_land():
    follow(AIRBORNE + "leader.combat = true\nlocal t = tick\ntick = function() t() if py < 70 then py = 70; flyingNow = true end end",
           leader=400, flight3d=True).ok("fighting alongside")


# ---- teleporting

def test_teleports_to_a_leader_standing_far_away():
    r = follow("useAetheryte(1450)", leader=1500).ok("teleporting to Camp", WITH)
    assert r.g.tpCount == 1


def test_waits_until_the_leader_has_stopped_before_teleporting():
    r = follow("useAetheryte(1450)\nlocal t = tick\ntick = function() t() if clock < 20 then leader.x = leader.x + 1 end end",
               leader=900).ok("teleporting to Camp", WITH)
    assert r.time_of("teleporting to Camp") >= 20


def test_flies_when_the_aetheryte_is_no_shortcut():
    follow("useAetheryte(-1500)", leader=400).ok(WITH, never=["teleporting"])


# ---- flags take priority

def test_new_flag_is_hunted_then_back_to_following():
    follow("""addMob(1, "Mark1", 11, 100, 300, 100)
        at(10, function() Instances.Map.IsFlagMarkerSet = true; Flag.XFloat = 300 end)
        at(70, function() mobs[1].CurrentHp = 0 end)""", until=160).ok(
        "new flag (zone 100): hunting it", "BossMod off (mark dead)", f"no new flag: {FOLLOWING}")


def test_repeated_flag_at_the_start_is_ignored():
    play("Flag.XFloat = 300\nat(20, function() Flag.XFloat = 301 end)", leader=100, last_flag="100 300 0 0 1", until=60).ok(
        "same flag as before", FOLLOWING, never=["hunting it"])


def test_flag_in_another_zone_stops_the_movement_at_once():
    r = follow("""at(10, function() Flag.TerritoryId = 200; Instances.Map.IsFlagMarkerSet = true end)
                  at(12, function() stillMoving = moving end)""", leader=1500, until=30).ok("new flag (zone 200)")
    assert not r.g.stillMoving


def test_close_flag_without_a_mark_goes_back_to_following():
    follow("at(3, function() Instances.Map.IsFlagMarkerSet = true; Flag.XFloat = px + 5; Flag.YFloat = pz end)", leader=100, until=40).ok(
        "new flag", "staying put", f"no new flag: {FOLLOWING}")


def test_old_flag_in_another_zone_does_not_block_following_forever():
    play("Flag.TerritoryId = 200", leader=100, until=1000).ok("gave up waiting", WITH)
