"""A few landings on a real navmesh. The full comparison is `python3 tests/realmesh.py [--mtr]`, which
also builds the libraries these need; until it has been run once, they're skipped."""
import pytest

np = pytest.importorskip("numpy")
import realmesh  # noqa: E402

LIBRARIES = {"vnavmesh": realmesh.library(build=False), "mtr": realmesh.library(build=False, mtr=True)}
SEEDS = {"vnavmesh": 8, "mtr": 3}                            # MTR's mesh takes much longer to build


@pytest.fixture(params=LIBRARIES)
def plugin(request):
    if LIBRARIES[request.param] is None:
        pytest.skip("run tests/realmesh.py (and once more with --mtr) to build it")
    return request.param


@pytest.mark.parametrize("kind", realmesh.CLIFFS + realmesh.ORDINARY)
def test_can_walk_to_the_mark(plugin, kind):
    for seed in range(SEEDS[plugin]):
        run, ok = realmesh.fly_in(LIBRARIES[plugin], kind, seed, nav_plugin=plugin)
        assert ok, f"seed {seed}: can't walk to the mark from there\n{run.text}"
        assert run.time_of("BossMod on") < 30


@pytest.mark.parametrize("kind", ["flat", "slope", "hills", "stairs"])
def test_no_change_of_course_on_ordinary_ground(plugin, kind):
    n = SEEDS[plugin]
    assert sum(realmesh.fly_in(LIBRARIES[plugin], kind, seed, nav_plugin=plugin)[0].g.routes - 1 for seed in range(n)) == 0


@pytest.mark.parametrize("kind", realmesh.CLIFFS + realmesh.ORDINARY)
def test_waits_at_an_s_rank_at_a_distance(plugin, kind):
    for seed in range(2):
        run, _ = realmesh.fly_in(LIBRARIES[plugin], kind, seed, nav_plugin=plugin, s_rank=True)
        run.ok("S rank", never=["BossMod on", "no ground"])
        assert run.g.closestToS >= 15
        assert abs(run.g.px - realmesh.MX) + abs(run.g.pz - realmesh.MZ) <= 45
