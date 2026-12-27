#!/usr/bin/env python3
"""Landing next to cliffs, ledges and rocks, on a real navmesh.

sim/game.lua only has an idealised mesh. This builds the real thing: the same library vnavmesh
uses (Recast), with its settings, from generated terrain, and answers PointOnFloor and
NearestPoint like vnavmesh does, quirks included. Then it flies the whole macro in and checks
against the terrain itself whether one can walk straight from where we ended up to the mark.

    python3 tests/realmesh.py                    working copy, 60 terrains of each kind
    python3 tests/realmesh.py b4c1987 -n 100     an older version against it
    python3 tests/realmesh.py --mtr              the same with MappingTheRealm's own mesh code
    python3 tests/realmesh.py --show rock 7      print one run

The first use downloads Recast and compiles it (needs git and g++, about a minute). --mtr does
that with MappingTheRealm.Core (needs git, clang and the .NET 10 SDK with its AOT package: on
Ubuntu `apt install dotnet-sdk-10.0`).
It's still generated terrain and not the game: a real landing can go differently.
"""
import argparse
import collections
import ctypes
import math
import multiprocessing as mp
import os
import pathlib
import random
import shutil
import subprocess
import sys

import numpy as np

import simlib

HERE = simlib.TESTS / "realmesh"
BUILD = HERE / "build"
RECAST = ("https://github.com/recastnavigation/recastnavigation", "9f4ce64458dfae86e1239c525ddc219c4e9e06f1")
MTR = ("https://github.com/PunishXIV/MappingTheRealm", "75b762c73defbfc391b112ea17796fa8a23677706e26efe7846f32954a95a9f0")   # 2.0.0.2
F, P = ctypes.c_float, ctypes.c_void_p


def run_quiet(*cmd):
    subprocess.run([str(c) for c in cmd], check=True, capture_output=True)


def fetch(name, url, commit):
    repo = BUILD / f"{name}-{commit[:8]}"
    if not repo.exists():
        tmp = BUILD / f"{name}.{os.getpid()}"
        tmp.mkdir(parents=True)
        init = ["init", "-q", f"--object-format={'sha256' if len(commit) == 64 else 'sha1'}"]
        for cmd in (init, ["fetch", "-q", "--depth", "1", url, commit], ["checkout", "-q", "FETCH_HEAD"]):
            run_quiet("git", "-C", tmp, *cmd)
        tmp.replace(repo)
    return repo


def build_recast(src, lib):
    repo = fetch("recast", *RECAST)
    dirs = [repo / "Recast", repo / "Detour"]
    tmp = lib.with_suffix(f".{os.getpid()}")
    run_quiet("g++", "-O2", "-shared", "-fPIC", "-o", tmp, src, *(f"-I{d / 'Include'}" for d in dirs),
              *(f for d in dirs for f in sorted((d / "Source").glob("*.cpp"))))
    tmp.replace(lib)


def build_mtr(src, lib):
    repo = fetch("mtr", *MTR)
    out = BUILD / f"mtr-out.{os.getpid()}"
    rid = subprocess.run(["dotnet", "--info"], check=True, capture_output=True, text=True).stdout.split("RID:")[1].split()[0]
    run_quiet("dotnet", "publish", src.parent, "-c", "Release", "-r", rid, f"-p:Core={repo / 'MappingTheRealm.Core'}", f"-p:Work={BUILD / 'mtr-obj'}/", "-o", out)
    (out / "mtrmesh.so").replace(lib)
    shutil.rmtree(out)


def library(build=True, mtr=False):
    """The compiled mesh builder, or None if it can't be built (or isn't yet, with build=False)."""
    lib, src, tools, make = ((BUILD / "libmtrmesh.so", HERE / "mtr" / "Exports.cs", ("git", "clang", "dotnet"), build_mtr) if mtr else
                             (BUILD / "libnavmesh.so", HERE / "navmesh.cpp", ("git", "g++"), build_recast))
    if not lib.exists() or lib.stat().st_mtime < src.stat().st_mtime:
        if not (build and all(shutil.which(t) for t in tools)):
            return None
        try:
            make(src, lib)
        except subprocess.CalledProcessError as e:
            print((e.stdout or b"").decode()[-2000:], (e.stderr or b"").decode()[-2000:], file=sys.stderr)
            return None
    so = ctypes.CDLL(str(lib))
    so.nav_build.restype = P
    return so


class Navmesh:
    """The mesh of the ground height(x, z) (a numpy function) in a square of +-size around a point."""

    def __init__(self, so, height, cx, cz, size):
        xs, zs = np.arange(cx - size, cx + size + .01, .25), np.arange(cz - size, cz + size + .01, .25)
        x, z = np.meshgrid(xs, zs, indexing="ij")
        verts = np.ascontiguousarray(np.stack([x, height(x, z), z], -1).reshape(-1, 3), np.float32)
        n = len(zs)
        i = (np.arange(len(xs) - 1)[:, None] * n + np.arange(n - 1)[None, :]).ravel()
        tris = np.ascontiguousarray(np.concatenate([np.stack([i, i + 1, i + n], -1), np.stack([i + 1, i + n + 1, i + n], -1)]), np.int32)
        self.so, self.out = so, (F * 3)()
        self.nav = P(so.nav_build(verts.ctypes.data_as(P), len(verts), tris.ctypes.data_as(P), len(tris),
                                  F(cx - size), F(cz - size), F(cx + size), F(cz + size)))

    def floor(self, x, y, z, e):
        return tuple(self.out) if self.so.nav_floor(self.nav, F(x), F(y), F(z), F(e), self.out) else None

    def nearest(self, x, y, z, e, ey):
        return tuple(self.out) if self.so.nav_nearest(self.nav, F(x), F(y), F(z), F(e), F(ey), self.out) else None

    def close(self):
        self.so.nav_free(self.nav)


# ---- terrain: height(x, z) around the mark at MX, MZ; ground level is 100

MX, MZ = 300.0, 40.0


def terrain(kind, seed):
    """Returns the height function and the direction of the cliff (we come from there)."""
    r = np.random.default_rng(seed)
    a, high, edge = r.uniform(0, 2 * math.pi), r.choice([3, 4, 5.5, 8]), r.uniform(1, 4)

    def u(x, z): return (x - MX) * math.cos(a) + (z - MZ) * math.sin(a)      # away from the mark, across the cliff
    def v(x, z): return -(x - MX) * math.sin(a) + (z - MZ) * math.cos(a)     # along it

    k, p, amp = r.uniform(.2, .8), r.uniform(0, 6), r.uniform(.5, 2.5)
    def wavy(x, z): return edge + amp * np.sin(k * v(x, z) + p)
    def bumps(x, z): return .4 * np.sin(.3 * x) * np.cos(.25 * z)

    if kind == "above a cliff": return lambda x, z: np.where(u(x, z) < edge, 100. + high, 100.), a
    if kind == "below a cliff": return lambda x, z: np.where(u(x, z) < edge, 100., 100. + high), a
    if kind == "above a wavy cliff": return lambda x, z: np.where(u(x, z) < wavy(x, z), 100. + high, 100.) + bumps(x, z), a
    if kind == "below a wavy cliff": return lambda x, z: np.where(u(x, z) < wavy(x, z), 100., 100. + high) + bumps(x, z), a
    if kind == "rock":
        thick, half = r.uniform(.5, 2), r.uniform(3, 12)
        return lambda x, z: np.where((u(x, z) > edge) & (u(x, z) < edge + thick) & (np.abs(v(x, z)) < half), 106., 100.), a
    if kind == "ledges": return lambda x, z: 100. + high * np.floor((np.clip(u(x, z), -20, 20) + edge) / 5.), a
    # ordinary ground: nothing should change here
    if kind == "flat": return lambda x, z: np.full(np.shape(x), 100.), a
    if kind == "slope":
        s = math.tan(math.radians(r.uniform(5, 42)))
        return lambda x, z: 100 + s * np.clip(u(x, z), -45, 45), a
    if kind == "hills":
        return lambda x, z: 100 + 4 * np.sin((x - MX) / 9 + p) * np.cos((z - MZ) / 11 + k), a
    if kind == "stairs":
        w, step = r.uniform(.5, 1.2), r.uniform(.2, .4)
        return lambda x, z: 100 + step * np.floor(np.clip(u(x, z), -10, 10) / w), a
    if kind == "trees":
        t = [(MX + r.uniform(-50, 50), MZ + r.uniform(-50, 50), r.uniform(.3, 1.5)) for _ in range(200)]
        t = [c for c in t if math.dist(c[:2], (MX, MZ)) > c[2] + 1.2]

        def h(x, z):
            y = 100 + .8 * np.sin(.13 * x) * np.cos(.1 * z)
            for tx, tz, tr in t:
                y = np.where((x - tx) ** 2 + (z - tz) ** 2 < tr * tr, 106., y)
            return y
        return h, a
    raise KeyError(kind)


CLIFFS = ["above a cliff", "below a cliff", "above a wavy cliff", "below a wavy cliff", "rock", "ledges"]
ORDINARY = ["flat", "slope", "hills", "stairs", "trees"]


def straight_walk(height, a, b):
    """Can one walk from a to b in a straight line over the real ground?"""
    d = math.dist(a, b)
    n = max(2, int(d / .1))
    t = np.linspace(0, 1, n + 1)
    y = height(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
    return bool(np.all(np.abs(np.diff(y)) <= max(.5, 1.7 * d / n) + 1e-6))


def fly_in(so, kind, seed, macro=None, start=250, nav_plugin=None, s_rank=False):
    """One run of the whole macro (default: the one pytest tests). Returns the simlib result, and
    whether we can walk to the mark from where it left us. s_rank: the mark is an S rank, which
    we only wait at (see run.g.closestToS)."""
    height, a = terrain(kind, seed)
    r = random.Random(seed)
    direction = a + r.uniform(-1, 1)
    nav = Navmesh(so, height, MX, MZ, 50)
    def level(x, z): return float(height(np.array(float(x)), np.array(float(z)))) if max(abs(x - MX), abs(z - MZ)) < 70 else 100.
    def far(x, z): return max(abs(x - MX), abs(z - MZ)) > 45

    def world(lua, g):
        g.levelAt = level
        g.playerName = "".join(random.Random(f"name {seed}").choices("abcdefghijklmnopqrstuvwxyz", k=12))  # decides the landing spot
        g.pyFloor = lambda p, _, e: ((p.X, 100., p.Z) if p.Y >= 100 else None) if far(p.X, p.Z) else nav.floor(p.X, p.Y, p.Z, e)
        g.pyNearest = lambda p, e, ey: (p.X, 100., p.Z) if far(p.X, p.Z) else nav.nearest(p.X, p.Y, p.Z, e, ey)
        lua.execute(f"""
            px, pz = {MX + start * math.cos(direction)}, {MZ + start * math.sin(direction)}
            useGround(levelAt)
            local function vec(r) return r and Vector3(r[0], r[1], r[2]) or nil end
            IPC.vnavmesh.PointOnFloor = function(...) return vec(pyFloor(...)) end
            IPC.vnavmesh.NearestPoint = function(...) return vec(pyNearest(...)) end
            routes = 0
            IPC.vnavmesh.PathfindAndMoveTo = function(v) routes = routes + 1; wps = {{ v }}; moving = true return true end
            Flag.XFloat = {MX + r.uniform(-4, 4)}; Flag.YFloat = {MZ + r.uniform(-4, 4)}
            {'addS(1, "Mark1", 11, ' + str(MX) + ', 9)' if s_rank else f'addMob(1, "Mark1", 11, 100, {MX}, 100)'}; mobs[1].Position = Vector3({MX}, {level(MX, MZ)}, {MZ})
            at(60, function() mobs[1].CurrentHp = 0 end)""")
    try:
        run = simlib.play(world=world, until=400, macro=macro, nav=nav_plugin)
        return run, straight_walk(height, (MX, MZ), (run.g.px, run.g.pz))
    finally:
        nav.close()


def job(args):
    ref, kind, seed, macro, mtr = args
    run, ok = fly_in(library(mtr=mtr), kind, seed, macro)
    fought = "BossMod on" in run.text
    return ref, kind, seed, ok, fought and run.time_of("BossMod on") < 30, run.g.routes, "ERROR" in run.text


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("others", nargs="*", help="versions to compare with: files or git revisions")
    a.add_argument("-n", type=int, default=60, help="terrains of each kind")
    a.add_argument("--mtr", action="store_true", help="MappingTheRealm's mesh instead of vnavmesh's")
    a.add_argument("--show", nargs=2, metavar=("KIND", "SEED"))
    a = a.parse_args()
    if a.mtr:
        os.environ["HUNTFLAG_NAV"] = "mtr"
    if not library(mtr=a.mtr):
        sys.exit("couldn't build the mesh library, see the top of this file for what it needs")
    if a.show:
        run, ok = fly_in(library(mtr=a.mtr), a.show[0], int(a.show[1]), simlib.load_macro(a.others[0] if a.others else None))
        print(run.text, f"\nended at ({run.g.px:.1f}, {run.g.py:.1f}, {run.g.pz:.1f}), mark at ({MX}, {MZ}); straight walk to it: {ok}")
        return
    versions = {**{o: simlib.load_macro(o) for o in a.others}, "working copy": simlib.load_macro()}
    out = collections.defaultdict(list)
    with mp.Pool() as pool:
        for ref, kind, *rest in pool.imap_unordered(job, [(r, k, s, m, a.mtr) for r, m in versions.items() for k in CLIFFS + ORDINARY for s in range(a.n)], chunksize=5):
            out[ref, kind].append(rest)
    print("extra routes: how often it changed course in the air or after landing\n")
    print(f"{'version':<14} {'mark':<20} {'terrains':>8} {'can walk to it':>15} {'fight in 30 s':>14} {'extra routes':>13}")
    for ref in versions:
        for group, kinds in (("CLIFFS", CLIFFS), ("ORDINARY", ORDINARY)):
            rows = [(k, out[ref, k]) for k in kinds] + [(f"all {group.lower()}", [x for k in kinds for x in out[ref, k]])]
            for kind, xs in rows:
                print(f"{ref:<14} {kind:<20} {len(xs):8} {sum(x[1] for x in xs) / len(xs):15.1%} {sum(x[2] for x in xs) / len(xs):14.1%} "
                      f"{sum(max(0, x[3] - 1) for x in xs):13}{'  CRASHES' if any(x[4] for x in xs) else ''}")
    for kind in CLIFFS + ORDINARY:
        bad = sorted(x[0] for x in out["working copy", kind] if not (x[1] and x[2]))
        if bad:
            print(f'--show "{kind}" {bad[0]}   (and {len(bad) - 1} more)')


if __name__ == "__main__":
    main()
