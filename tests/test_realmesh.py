"""A few landings on a real navmesh. The full comparison is `python3 tests/realmesh.py`, which also
builds the library these need; until it has been run once, they're skipped."""
import pytest

np = pytest.importorskip("numpy")
import realmesh  # noqa: E402

so = realmesh.library(build=False)
pytestmark = pytest.mark.skipif(so is None, reason="run tests/realmesh.py once to build it")


@pytest.mark.parametrize("kind", realmesh.CLIFFS + realmesh.ORDINARY)
def test_can_walk_to_the_mark(kind):
    for seed in range(8):
        run, ok = realmesh.fly_in(so, kind, seed)
        assert ok, f"seed {seed}: can't walk to the mark from there\n{run.text}"
        assert run.time_of("BossMod on") < 30


@pytest.mark.parametrize("kind", ["flat", "slope", "hills", "stairs"])
def test_no_change_of_course_on_ordinary_ground(kind):
    assert sum(realmesh.fly_in(so, kind, seed)[0].g.routes - 1 for seed in range(12)) == 0
