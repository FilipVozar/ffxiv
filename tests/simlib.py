"""Runs the real macro in a simulated game (sim/game.lua) and returns what it did.

    r = play('''Flag.XFloat = 300; addMob(1, "Mark1", 11, 100, 300, 100)
                at(40, function() mobs[1].CurrentHp = 0 end)''')
    r.ok("BossMod on", "BossMod off (mark dead)", never=["stuck"])

Environment:
    HUNTFLAG_MACRO    macro to test: a file, or a git revision (default: snd/HuntFlag.lua)
    HUNTFLAG_NAV      "mtr" runs everything with MappingTheRealm in vnavmesh's place (sim/mtr.lua)
    HUNTFLAG_RECORD   append every scenario's chat lines and movement commands to this file
"""
import os
import pathlib
import shutil
import subprocess
import tempfile

import lupa.lua54 as lupa  # SND runs Lua 5.4; plain `import lupa` may pick another version

TESTS = pathlib.Path(__file__).resolve().parent
REPO = TESTS.parent
SIM = {n: (TESTS / "sim" / f"{n}.lua").read_text() for n in ("game", "leader", "flight3d", "onfoot", "mtr")}
LEADER_NAME = "Test Leader"

# logs movement commands next to the chat lines (for HUNTFLAG_RECORD)
RECORDER = """
do local v = IPC.vnavmesh
  local function pt(p) return string.format("(%.1f,%.1f,%.1f)", p.X or 0, p.Y or 0, p.Z or 0) end
  local function T(s) log[#log+1] = string.format("%6.2f CMD   %s", clock, s) end
  local mt, pm, pf, st, tp = v.MoveTo, v.PathfindAndMoveTo, v.Pathfind, v.Stop, Actions.Teleport
  v.MoveTo = function(l, f) local s = {} for _, p in ipairs(l.items or {}) do s[#s+1] = pt(p) end
    T("MoveTo " .. tostring(f) .. " " .. table.concat(s, " ")) return mt(l, f) end
  v.PathfindAndMoveTo = function(p, f) T("PathfindAndMoveTo " .. pt(p) .. " " .. tostring(f)) return pm(p, f) end
  v.Pathfind = function(a, b, f) T("Pathfind " .. pt(a) .. " " .. pt(b) .. " " .. tostring(f)) return pf(a, b, f) end
  v.Stop = function() T("Stop") return st() end
  Actions.Teleport = function(i) T("Teleport " .. tostring(i)) return tp(i) end
end"""


def load_macro(ref=None):
    """Source of the macro from a file, or from a git revision such as 'HEAD~1' or 'b4c1987'."""
    ref = ref or os.environ.get("HUNTFLAG_MACRO") or str(REPO / "snd" / "HuntFlag.lua")
    if os.path.exists(ref):
        return pathlib.Path(ref).read_text()
    return subprocess.run(["git", "-C", str(REPO), "show", f"{ref}:snd/HuntFlag.lua"],
                          check=True, capture_output=True, text=True).stdout


def lua_table(cfg):
    def v(x):
        return str(x).lower() if isinstance(x, bool) else f'"{x}"' if isinstance(x, str) else repr(x)
    return "{" + ", ".join(f"{k} = {v(x)}" for k, x in (cfg or {}).items()) + "}"


def new_game(tempdir, macro=None, cfg=None):
    """A Lua state with the fake game in it, for the runners that drive it themselves."""
    lua = lupa.LuaRuntime()
    g = lua.globals()
    g.TEMPDIR, g.SRC = tempdir, macro or load_macro()
    lua.execute("CFG = " + lua_table(cfg))
    lua.execute(SIM["game"])
    return lua, g


def use_nav(lua, nav=None):
    """Call this last, once the scenario is set up."""
    if (nav or os.environ.get("HUNTFLAG_NAV")) == "mtr":
        lua.execute(SIM["mtr"])


class Result:
    def __init__(self, g):
        self.g = g
        self.lines = [g.log[i].replace("/echo [Hunt] ", "") for i in range(1, len(g.log) + 1)]
        self.text = "\n".join(self.lines)

    def count(self, words):
        return sum(words in line for line in self.lines)

    def time_of(self, words):
        """When a line with these words was first logged."""
        return next(float(line.split()[0]) for line in self.lines if words in line)

    def ok(self, *expected, never=()):
        """No crash, all expected texts in the log, none of the `never` ones. Returns self."""
        for words in expected:
            assert words in self.text, f"missing: {words!r}\n{self.text}"
        for words in ("ERROR", *never):
            assert words not in self.text, f"unexpected: {words!r}\n{self.text}"
        return self


def play(setup="", *, leader=None, focus=True, before="", flight3d=False, flag=True,
         saved_leader=None, last_flag=None, cfg=None, until=300, stop_after=0, world=None, macro=None, nav=None):
    """Run one scenario until the macro ends (but at least stop_after), or for `until` seconds.

    setup         Lua that sets the scene, run after everything is loaded
    before        Lua run before the leader is loaded
    leader        x position of a party member to follow; None = no party
    focus         is the leader our focus target?
    flag          is there a flag on the map at the start?
    saved_leader  age in seconds of the "followed last time" file
    last_flag     content of the previous run's flag file: "zone x z time killed"
    macro         the macro's text; default: the working copy or HUNTFLAG_MACRO
    nav           "mtr" for MappingTheRealm instead of vnavmesh; default: HUNTFLAG_NAV
    world         function(lua, globals) that builds the world, for things Lua can't do
    """
    tempdir = tempfile.mkdtemp(prefix="huntflag_")
    try:
        if saved_leader is not None:
            pathlib.Path(tempdir, "snd_hunt_follow.txt").write_text(f"{LEADER_NAME}\t{-saved_leader}")
        if last_flag:
            pathlib.Path(tempdir, "snd_hunt_lastflag.txt").write_text(last_flag)
        lua, g = new_game(tempdir, macro=macro, cfg=cfg)
        if not flag:
            lua.execute("Instances.Map.IsFlagMarkerSet = false")
        if flight3d:
            lua.execute(SIM["flight3d"])
        if world:
            world(lua, g)
        lua.execute(before)
        if leader is not None:
            g.LX, g.FOCUS = leader, focus
            lua.execute(SIM["leader"])
        lua.execute(setup)
        use_nav(lua, nav)
        if os.environ.get("HUNTFLAG_RECORD"):
            lua.execute(RECORDER)
        # furthest we ever went back from our furthest x
        lua.execute("""maxX, maxBack = 0, 0
            local t = tick
            tick = function() t() maxX = math.max(maxX, px) maxBack = math.max(maxBack, maxX - px) end
            startRun("run1")""")
        lua.execute(f"""for i = 1, 20 * {until} do tick()
            local all = true
            for _, r in ipairs(runs) do all = all and r.done end
            if all and clock > {stop_after} then break end
        end""")
        r = Result(g)
        if os.environ.get("HUNTFLAG_RECORD"):
            name = os.environ.get("PYTEST_CURRENT_TEST", "?").rsplit(" ", 1)[0]
            with open(os.environ["HUNTFLAG_RECORD"], "a") as f:
                f.write(f"#### {name}  end ({g.px:.1f}, {g.py:.1f}, {g.pz:.1f}) t={g.clock:.1f}\n{r.text}\n")
        return r
    finally:
        shutil.rmtree(tempdir, ignore_errors=True)
