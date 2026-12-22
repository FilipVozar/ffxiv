#!/usr/bin/env python3
"""Proves a refactor changed nothing: records every chat line and movement command of all
pytest scenarios with two versions of the macro, and shows the differences.

    python3 tests/compare.py HEAD                 HEAD against the working copy
    python3 tests/compare.py b4c1987 HEAD         two revisions (or files)

After a behaviour change, use it to check that only the scenarios you meant to change differ.
"""
import difflib
import os
import pathlib
import subprocess
import sys
import tempfile

import simlib


def record(ref, tempdir, name):
    macro, out = pathlib.Path(tempdir, name + ".lua"), pathlib.Path(tempdir, name + ".txt")
    # the version line would differ in every scenario
    macro.write_text("\n".join(line for line in simlib.load_macro(ref).split("\n") if 'log("HuntFlag " .. VERSION' not in line))
    subprocess.run([sys.executable, "-m", "pytest", "-q", "-p", "no:cacheprovider", str(simlib.TESTS)], stdout=subprocess.DEVNULL,
                   env={**os.environ, "HUNTFLAG_MACRO": str(macro), "HUNTFLAG_RECORD": str(out)}, check=False)
    runs, key = {}, None
    for line in out.read_text().splitlines():
        if line.startswith("#### "):
            head, _, end = line[5:].partition("  end ")
            key = head if head not in runs else f"{head} #{sum(k.startswith(head) for k in runs) + 1}"
            runs[key] = ["end " + end]
        else:
            runs[key].append(line)
    return runs


def main():
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    old_ref, new_ref = sys.argv[1], sys.argv[2] if len(sys.argv) == 3 else str(simlib.REPO / "snd" / "HuntFlag.lua")
    with tempfile.TemporaryDirectory() as d:
        old, new = record(old_ref, d, "old"), record(new_ref, d, "new")
    changed = [k for k in old if old[k] != new.get(k)]
    for k in changed:
        print(f"\n## {k}")
        for line in list(difflib.unified_diff(old[k], new.get(k, []), lineterm="", n=1))[2:30]:
            print("   " + line[:200])
    print(f"\n{len(old)} runs, {sum(map(len, old.values()))} lines; different: {len(changed)}")
    sys.exit(bool(changed))


if __name__ == "__main__":
    main()
