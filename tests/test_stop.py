"""The stop button: "/echo hunt stop" ends all automatic movement, "/echo hunt go" brings it back.

Targeting and BossMod keep working. A new flag ends the stop.
"""
import re

import pytest
import yaml

from simlib import LEADER_NAME, load_macro, play

KILL = "BossMod off (mark dead)"
ON = "BossMod on"
STOPPED = "Stopped."

# After "hunt stop" the macro may not send a single movement command, and nothing may move us.
# (5 y: a route that vnavmesh was still planning starts before the macro can stop it.)
# byHand(x): the player goes there, at 20 y/s.
WATCH = """
    local stopped, goal, at0 = false, nil, nil
    local c = chat
    chat = function(s) stopped = s == "hunt stop"; at0 = nil; stopAt = clock; c(s) end
    newFlag = function(x, z) Flag.XFloat = x; if z then Flag.TerritoryId = z end; stopped = false end
    byHand = function(x) goal = x end
    local function bad(what) if stopped then log[#log + 1] = "ERROR " .. what .. " while stopped" end end
    for _, n in ipairs({ "MoveTo", "PathfindAndMoveTo" }) do
        local f = IPC.vnavmesh[n]
        IPC.vnavmesh[n] = function(...) bad(n) return f(...) end
    end
    local tp = Actions.Teleport
    Actions.Teleport = function(...) bad("Teleport") return tp(...) end
    local y = yield
    yield = function(s) if s:find("ount") and not s:find("echo") then bad("mounting") end return y(s) end
    local t = tick
    tick = function()
        if goal then
            px = px + math.max(-1, math.min(1, goal - px))
            at0 = px
            if math.abs(px - goal) < 0.1 then goal = nil end
        end
        local before = px
        t()
        if stopped and clock - stopAt > 0.3 then
            at0 = at0 or px
            if math.abs(px - at0) > 5 then log[#log + 1] = "ERROR moved while stopped"; stopped = false end
        end
    end
"""


def stop(setup, **kw):
    return play(setup + WATCH, **kw)


def straight(delay):
    return (f"useQueue(function() return {delay} end, function(f, to) return mkRoute({{Vector3(f.X, f.Y, f.Z), Vector3(to.X, to.Y, to.Z)}}) end)\n")


A = 'Flag.XFloat = {0}; addMob(1, "Mark1", 11, 100, {0}, 100)\n'


# ---- on the way

@pytest.mark.parametrize("distance", [150, 700, 2500])
@pytest.mark.parametrize("delay", [0, 1, 8])
@pytest.mark.parametrize("when", [0.05, 0.1, 0.5, 1.5, 3])
def test_stops_and_stays(distance, delay, when):
    """Also while vnavmesh is still planning: it can't cancel that and starts flying once it's done."""
    r = stop(A.format(distance) + straight(delay) + f"at({when}, function() chat('hunt stop') end)\n", until=40)
    r.ok(STOPPED, never=[ON, "(ended)"])
    assert r.count(STOPPED) == 1


def test_pressing_it_many_times():
    r = stop(A.format(1500) + "for i = 0, 9 do at(3 + i * 0.2, function() chat('hunt stop') end) end\n", until=30).ok(STOPPED)
    assert r.count(STOPPED) == 1


def test_you_fly_there_yourself():
    """Targeting and BossMod work as always once we're there."""
    r = stop(A.format(700) + """at(3, function() chat("hunt stop") end); at(6, function() byHand(690) end)
         at(60, function() mobs[1].CurrentHp = 0 end)\n""").ok(STOPPED, "targeting Mark1", ON, KILL)
    assert r.g.curTarget is not None and r.time_of(ON) < 45


def test_not_in_the_air():
    """BossMod waits until we've landed."""
    stop(A.format(700) + """local cm = getmetatable(Svc.Condition); local oc = cm.__index
         cm.__index = function(t, k) if k == 77 then return clock < 50 end return oc(t, k) end
         at(3, function() chat("hunt stop") end); at(6, function() byHand(690) end)
         at(48, function() if bossOn then log[#log + 1] = "ERROR BossMod in the air" end end)
         at(70, function() mobs[1].CurrentHp = 0 end)\n""").ok(ON, KILL)


def test_stopped_right_at_the_mark():
    """Close enough: nothing left to fly, it just carries on with the fight."""
    stop(A.format(200) + "at(4.9, function() chat('hunt stop') end); at(30, function() mobs[1].CurrentHp = 0 end)\n").ok(ON, KILL)


def test_you_target_something_else_on_the_way():
    """The mark is in sight, but we're not there yet: it's targeted once, then we can look at others."""
    stop(A.format(300) + """addMob(2, "Other", 22, 100, 210, 100); mobs[2].HuntRank = 0
         at(3, function() chat("hunt stop") end); at(10, function() byHand(210) end)
         at(25, function() curTarget = mobs[2] end)
         at(29, function() if curTarget ~= mobs[2] then log[#log + 1] = "ERROR took my target away" end; byHand(295) end)
         at(60, function() mobs[1].CurrentHp = 0 end)\n""").ok("targeting Mark1", ON, KILL)


def test_before_the_loading_screen():
    """Stopped while another plugin teleports us to the flag's zone: we stay where it drops us."""
    stop("""Flag.TerritoryId = 200; Flag.XFloat = 700; addMob(1, "Mark1", 11, 200, 700, 100)
         at(3, function() chat("hunt stop") end)
         at(8, function() loading = true end); at(12, function() loading = false; zone = 200 end)\n""",
         until=40).ok(STOPPED, never=[ON])


def test_before_the_teleport():
    stop(A.format(1500) + "useAetheryte(1450)\nat(0.3, function() chat('hunt stop') end)\n", until=30).ok(STOPPED)


def test_during_the_cast():
    """The cast is cancelled, and it isn't tried again."""
    r = stop(A.format(1500) + """useAetheryte(1450)
         local castEnd, go = nil, Actions.Teleport
         Actions.Teleport = function(i) castEnd = clock + 5 end
         Actions.CancelCast = function() castEnd = nil; cancelled = true end
         local cm = getmetatable(Svc.Condition); local oc = cm.__index
         cm.__index = function(t, k) if k == 27 then return castEnd ~= nil end return oc(t, k) end
         local t0 = tick
         tick = function() if castEnd and clock >= castEnd then castEnd = nil; go(7) end t0() end
         at(3, function() if not castEnd then log[#log + 1] = "ERROR not casting" end; chat("hunt stop") end)\n""", until=30).ok(STOPPED)
    assert r.g.cancelled and r.g.tpCount == 0


def test_while_mounting():
    """The mount key isn't pressed again."""
    stop(A.format(700) + """local cm = getmetatable(Svc.Condition); local oc = cm.__index
         cm.__index = function(t, k) if k == 4 then return false end return oc(t, k) end
         at(0.6, function() chat("hunt stop") end)\n""", until=20).ok(STOPPED)


def test_stuck_isnt_a_stop():
    """vnavmesh stopping by itself is still tried again."""
    stop(A.format(700) + "at(5, function() moving = false; wps = {} end); at(60, function() mobs[1].CurrentHp = 0 end)\n").ok(
        "re-pathing", ON, KILL, never=[STOPPED])


def test_during_the_mount_cast():
    r = stop(A.format(700) + """Actions.CancelCast = function() cancelled = true end
         local cm = getmetatable(Svc.Condition); local oc = cm.__index
         cm.__index = function(t, k) if k == 4 then return false end if k == 27 then return clock > 0.4 and not cancelled end return oc(t, k) end
         at(0.6, function() chat("hunt stop") end)\n""", until=20).ok(STOPPED)
    assert r.g.cancelled


# ---- and afterwards

def test_next_flag_is_automatic_again():
    r = stop(A.format(700) + """addMob(2, "Mark2", 22, 100, -900, 100)
         at(3, function() chat("hunt stop") end); at(20, function() newFlag(-900) end)
         at(90, function() mobs[2].CurrentHp = 0 end)\n""").ok(STOPPED, "targeting Mark2", KILL)
    assert r.g.px < -850


def test_next_flag_while_the_mark_is_in_sight():
    """The usual early announcement: this one first."""
    stop(A.format(700) + """addMob(2, "Mark2", 22, 100, -900, 100)
         at(3, function() chat("hunt stop") end); at(5, function() byHand(690) end)
         at(50, function() newFlag(-900) end)
         at(60, function() if px < 600 then log[#log + 1] = "ERROR left early" end; mobs[1].CurrentHp = 0 end)
         at(130, function() mobs[2].CurrentHp = 0 end)\n""").ok("Mark2", "next flag: zone 100 (-900")


def test_flag_that_was_already_waiting():
    """It was posted before the stop, so the stop is for that one too."""
    stop(A.format(700) + """addMob(2, "Mark2", 22, 100, -900, 100)
         at(2, function() newFlag(-900) end); at(3, function() chat("hunt stop") end)\n""", until=60).ok(STOPPED, never=[ON])


def test_flag_that_was_already_waiting_after_the_fight():
    """But not if we went on to fight the mark: we took over this one only."""
    r = stop(A.format(700) + """addMob(2, "Mark2", 22, 100, -900, 100)
         at(2, function() newFlag(-900) end); at(3, function() chat("hunt stop") end); at(5, function() byHand(690) end)
         at(50, function() mobs[1].CurrentHp = 0; newFlag(-900) end)
         at(130, function() mobs[2].CurrentHp = 0 end)\n""")
    r.ok("targeting Mark2")
    assert r.count(KILL) == 2


@pytest.mark.parametrize("queued_first", [True, False])
def test_during_the_fight(queued_first):
    """The fight goes on, and then we don't fly off. A flag posted later is the next one."""
    r = stop(A.format(300) + f"""addMob(2, "Mark2", 22, 100, -900, 100)
         if {str(queued_first).lower()} then at(18, function() newFlag(-900) end) end
         at(20, function() chat("hunt stop") end); at(30, function() mobs[1].CurrentHp = 0 end)
         at(60, function() if px < 200 then log[#log + 1] = "ERROR flew off" end end)\n""", until=61, stop_after=60).ok(STOPPED, KILL)
    assert r.count(ON) == 1


def test_again_during_a_fight_we_flew_to_ourselves():
    """First: I'll fly there myself. Then: don't fly on."""
    r = stop(A.format(700) + """addMob(2, "Mark2", 22, 100, -900, 100)
         at(2, function() newFlag(-900) end); at(3, function() chat("hunt stop") end); at(5, function() byHand(690) end)
         at(50, function() chat("hunt stop") end); at(55, function() mobs[1].CurrentHp = 0 end)\n""", until=80).ok(KILL)
    assert r.count(ON) == 1 and r.g.px > 600


def test_right_after_the_kill():
    """The next flag is known and we're about to leave."""
    for ms in range(0, 2000, 100):
        r = stop(A.format(300) + f"""addMob(2, "Mark2", 22, 100, -900, 100)
             at(18, function() newFlag(-900) end); at(30, function() mobs[1].CurrentHp = 0 end)
             at({30 + ms / 1000}, function() chat("hunt stop") end)\n""", until=60).ok(STOPPED, KILL)
        assert r.g.px > 200, r.text


def test_go():
    r = stop(A.format(1500) + """at(3, function() chat("hunt stop") end); at(20, function() chat("hunt go") end)
         at(90, function() mobs[1].CurrentHp = 0 end)\n""").ok(STOPPED, "Carrying on", ON, KILL)
    assert r.time_of(ON) > 20


@pytest.mark.parametrize("gap", [0, 0.05, 0.1, 0.3])
def test_go_right_after_stop(gap):
    stop(A.format(1500) + f"""at(3, function() chat("hunt stop") end); at({3 + gap}, function() chat("hunt go") end)
         at(90, function() mobs[1].CurrentHp = 0 end)\n""").ok(ON, KILL)


def test_go_without_a_stop():
    r = stop(A.format(1500) + "at(3, function() chat('hunt go') end); at(90, function() mobs[1].CurrentHp = 0 end)\n").ok(ON, KILL)
    assert r.count("fly directly") <= 1


def test_other_chat():
    stop(A.format(700) + """at(3, function() chat("hunt stopped here?") end); at(3.5, function() chat("[Hunt] hunt stop") end)
         at(60, function() mobs[1].CurrentHp = 0 end)\n""").ok(ON, KILL, never=[STOPPED])


# ---- marks we don't get to fight

def test_mark_is_gone_before_we_get_there():
    """We fly on to the next one, which was already posted: that one is targeted then."""
    r = stop(A.format(700) + """addMob(2, "Mark2", 22, 100, -900, 100)
         at(2, function() newFlag(-900) end); at(3, function() chat("hunt stop") end); at(4, function() mobs[1] = nil end)
         at(10, function() byHand(-885) end); at(120, function() mobs[2].CurrentHp = 0 end)\n""").ok("targeting Mark2", ON, KILL)
    assert r.g.px < -800


def test_mark_is_gone_when_we_get_there():
    stop(A.format(700) + """addMob(2, "Mark2", 22, 100, -900, 100)
         at(2, function() newFlag(-900) end); at(3, function() chat("hunt stop") end); at(4, function() mobs[1] = nil end)
         at(5, function() byHand(690) end)\n""", until=90).ok("isn't here", never=[ON])


def test_another_plugin_teleports_us_to_the_waiting_flag():
    stop(A.format(700) + """addMob(2, "Mark2", 22, 200, 500, 100)
         at(6, function() newFlag(500, 200) end); at(7, function() chat("hunt stop") end); at(8, function() mobs[1] = nil end)
         at(40, function() loading = true end); at(44, function() loading = false; zone = 200 end)
         at(50, function() byHand(490) end); at(90, function() mobs[2].CurrentHp = 0 end)\n""", until=130).ok("targeting Mark2", ON, KILL)


def test_new_flag_near_a_mark_that_died_unseen():
    stop(A.format(700) + """at(3, function() chat("hunt stop") end); at(5, function() byHand(690) end); at(10, function() mobs[1] = nil end)
         at(70, function() addMob(2, "Mark2", 22, 100, 780, 100); newFlag(780) end)
         at(110, function() mobs[2].CurrentHp = 0 end)\n""", leader=690, until=120).ok("targeting Mark2", ON, KILL)


def test_old_flag_posted_again():
    """The conductor posts the mark's own flag once more: that's not the next one."""
    stop(A.format(700) + """addMob(2, "Mark2", 22, 100, -900, 100)
         at(2, function() newFlag(-900) end); at(3, function() chat("hunt stop") end); at(4, function() mobs[1] = nil end)
         at(10, function() byHand(-700) end); at(100, function() byHand(-830) end); at(110, function() Flag.XFloat = 700 end)\n""", until=140).ok(STOPPED)


def test_we_leave_in_the_middle_of_the_fight():
    """Out of sight isn't dead: no flying off to the flag that was waiting."""
    stop(A.format(700) + """addMob(2, "Mark2", 22, 100, -900, 100)
         at(2, function() newFlag(-900) end); at(3, function() chat("hunt stop") end); at(5, function() byHand(690) end)
         at(60, function() byHand(400) end)\n""", until=120).ok(ON, "BossMod off")


def test_run_ends_while_vnavmesh_is_still_planning():
    stop(A.format(60) + straight(8) + """at(0.6, function() chat("hunt stop") end); at(1, function() byHand(45) end)
         at(5, function() mobs[1].CurrentHp = 0 end)\n""", until=40, stop_after=40).ok(KILL, "(ended)")


def test_stopping_the_macro_as_well():
    stop(A.format(700) + straight(8) + """at(0.6, function() chat("hunt stop") end); at(2, function() stopRun() end)\n""", until=20, stop_after=20).ok(STOPPED)


# ---- S ranks

NEXT = 'addMob(2, "Mark2", 22, 100, -900, 100)\n'
ATTACKS = "for t = {0}, {0} + 30, 3 do at(t, function() if mobs[1].CurrentHp > 0 then attack(mobs[1]) end end) end\n"


def big(x):
    return f'addS(1, "Big", 11, {x}); Flag.XFloat = {x}\n'


@pytest.mark.parametrize("gone", ["at(40, function() mobs[1].CurrentHp = 0 end)", "at(20, function() byHand(0) end)"])
def test_s_rank_gone_without_our_attack(gone):
    """Others killed it, or we just left: that isn't taking over the fight."""
    stop(big(300) + NEXT + f"""at(2, function() newFlag(-900) end); at(3, function() chat("hunt stop") end)
         at(5, function() byHand(210) end); at(6, function() mobs[1].CurrentHp = 90 end)
         {gone}\n""", until=80).ok(STOPPED, never=[ON])


def test_s_rank_with_a_flag_already_waiting():
    stop(big(300) + """at(2, function() newFlag(-900) end); at(3, function() chat("hunt stop") end); at(5, function() byHand(270) end)\n"""
         + ATTACKS.format(30) + "at(65, function() mobs[1].CurrentHp = 0; newFlag(-900) end)\n", until=80).ok(ON, KILL)


def test_go_at_an_s_rank():
    r = stop(big(700) + """at(15.5, function() chat("hunt stop") end); at(25, function() chat("hunt go") end)\n""", until=90).ok("Carrying on", never=[ON])
    assert 640 <= r.g.px <= 700 and r.g.closestToS >= 15


def test_go_at_an_s_rank_while_following():
    r = follow("""addS(1, "Big", 11, 700); leader.x = 670
         at(16.5, function() chat("hunt stop") end); at(40, function() chat("hunt go") end)\n""", until=90).ok("Carrying on", never=[ON])
    assert 640 <= r.g.px <= 700 and r.g.closestToS >= 15


def test_new_flag_with_another_s_rank_in_sight():
    r = stop('addS(1, "Big", 11, 645); Flag.XFloat = 700\n' + NEXT + """at(3, function() chat("hunt stop") end); at(5, function() byHand(550) end)
         at(60, function() newFlag(-900) end)\n""", until=150).ok("targeting Mark2")
    assert r.g.px < -800


def test_stopped_at_an_s_rank_that_we_fight_then():
    """We went on to fight it: the flag that was waiting is next."""
    stop(big(300) + NEXT + """at(4, function() mobs[1].CurrentHp = 99 end); at(5, function() newFlag(-900) end)
         at(5.5, function() chat("hunt stop") end); at(10, function() byHand(270) end)\n""" + ATTACKS.format(20)
         + "at(60, function() mobs[1].CurrentHp = 0; newFlag(-900) end)\n", until=130).ok(ON, KILL, "targeting Mark2")


def test_at_an_s_rank():
    """BossMod stays off until our own attack, as always."""
    stop("""addS(1, "Big", 11, 700)
         at(3, function() chat("hunt stop") end); at(6, function() byHand(660) end)
         at(60, function() if bossOn then log[#log + 1] = "ERROR attacked first" end; attack(mobs[1]) end)
         at(90, function() mobs[1].CurrentHp = 0 end)
         Flag.XFloat = 700\n""").ok("S rank Big", ON, KILL)


def test_on_the_way_to_the_waiting_spot():
    stop("""addS(1, "Big", 11, 300); Flag.XFloat = 300\n""" + straight(1.5)
         + "at(7, function() chat('hunt stop') end); at(40, function() attack(mobs[1]) end); at(60, function() mobs[1].CurrentHp = 0 end)\n").ok(STOPPED, ON, KILL)


# ---- following

def follow(setup, **kw):
    return stop(setup, leader=600, saved_leader=0, flag=False, **{"until": 60, **kw})


@pytest.mark.parametrize("delay", [0, 2])
@pytest.mark.parametrize("when", [0.3, 1, 5, 20, 30])
def test_stop_following(delay, when):
    """Wherever they go, we stay."""
    follow(straight(delay) + f"at({when}, function() chat('hunt stop') end); at({when + 5}, function() leader.x = 1500 end)\n").ok(STOPPED)


def test_go_on_following():
    r = follow("at(5, function() chat('hunt stop') end); at(20, function() chat('hunt go') end)\n").ok(STOPPED, "Carrying on", f"with {LEADER_NAME}")
    assert abs(r.g.px - 600) <= 10


def test_fights_while_not_following():
    follow("""at(25, function() chat("hunt stop") end); at(30, function() leader.combat = true; combatUntil = 45 end)
         at(44, function() leader.combat = false end)\n""").ok(ON, "fight over")


def test_flag_after_stopping_in_follow_mode():
    r = follow("""addMob(1, "Mark1", 11, 100, -500, 100)
         at(5, function() chat("hunt stop") end)
         at(20, function() Instances.Map.IsFlagMarkerSet = true; newFlag(-500) end)
         at(80, function() mobs[1].CurrentHp = 0 end)\n""", until=140).ok("targeting Mark1", ON, KILL, f"following {LEADER_NAME}")
    assert abs(r.g.px - 600) <= 10


def test_doesnt_follow_after_the_mark_either():
    """Nobody said go, and there's no new flag."""
    stop(A.format(700) + """at(3, function() chat("hunt stop") end); at(5, function() byHand(690) end)
         at(60, function() mobs[1].CurrentHp = 0 end)\n""", leader=690, until=100).ok(KILL)


# ---- the metadata: SND calls us for these messages only

def test_chat_filter():
    text = load_macro()
    meta = yaml.safe_load(text.split("[[SND Metadata]]")[1].split("[[End Metadata]]")[0])
    f = meta["function_chat_filters"]["OnChatMessage"]
    assert f["channels"] == ["Echo"]
    hit = lambda s: re.search(f["message_regex"], s, re.I) is not None
    assert hit("hunt stop") and hit("Hunt Go") and hit(" hunt stop ")
    assert not any(map(hit, ["[Hunt] Stopped. /echo hunt go", "hunt stopped", "the hunt stop", "go", ""]))
    assert re.search(r"^function OnChatMessage\(", text, re.M)       # global, that's where SND looks
