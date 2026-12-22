# ffxiv

FINAL FANTASY XIV macros by Filip. The one that matters is **HuntFlag** (`snd/HuntFlag.lua`), a Lua macro for the Dalamud plugin Something Need Doing (SND). It flies you to the A-rank a hunt-train conductor flagged, targets it, turns BossMod on for the fight and off after. With no new flag it follows your focus target instead (FATEs).

- `README.md`: what it does, install, settings (for users)
- `CHANGELOG.md`: every version, with the reason for each change. Read the entries around whatever you're changing.
- `tests/`: a simulator that runs the real macro without the game

## Test

```
pip install -r tests/requirements.txt
python3 -m pytest -q tests                    # ~100 scenarios, seconds
python3 tests/train.py HEAD                   # whole hunt trains: % of called marks fought, HEAD vs working copy
python3 tests/fuzz.py                         # random runs: no crash, no hang, BossMod and vnav off at the end
python3 tests/compare.py HEAD                 # exactly which scenarios behave differently from HEAD
HUNTFLAG_MACRO=b4c1987 python3 -m pytest -q tests     # run the tests against any older version
```

`train.py --misses` explains missed marks; `train.py --show SEED [--following]` and `fuzz.py --show SEED` print one run. A failing pytest prints that scenario's whole log.

Reference values: `train.py -n 500 --seed 20000` gives 99.9% for 1.13.0 and 97-98% for 1.12.0 (`b4c1987`). The remaining misses are the known limit below.

**What the simulator doesn't know** (`tests/sim/game.lua`): the ground is flat at Y=60 unless a scenario changes it, flying is 2D at a constant 40 y/s (3D only with `flight3d=True`), and vnavmesh is idealised. It can't prove anything about real landings, targeting range, BossMod or teleport timing. For those, ask Filip to try it in game and paste the debug log.

## Changing the macro

1. **Reproduce first.** Write the scenario, see it fail on the current version, then fix. Filip doesn't read the code, so the tests are what shows a change is right.
2. Run all four tools. For a pure refactor, `compare.py HEAD` must show 0 differences; for a fix, only the scenarios you meant to change.
3. Get an independent review (a subagent that didn't write the change) of anything beyond a trivial edit. Reviews have caught a serious regression more than once, including one the whole test suite missed.
4. Bump the version in **two places** in the file (metadata `version:` and `VERSION`), add a `CHANGELOG.md` entry, and update `README.md` if behaviour or settings changed.
5. **Pushing to `main` is the release.** SND auto-updates everyone from there the next time the plugin loads. Commit locally, tell Filip what changes for him, and push only after he says so.

Rules:
- `Debug` stays on by default (Filip's choice: logs are how problems get reported).
- **Settings must be whole numbers, booleans or strings, never decimals.** SND parses them with the Windows locale, and on a PC with decimal commas "1.0" became 10. Use other units (`StuckWindowMs`, `StuckPercent`).
- **Never change the type of an existing setting; rename it.** SND carries the saved value over by name, and an old "13.0" in an int setting crashed its whole settings panel.
- This repo is public: no real character names in tests or docs (use "Test Leader" etc.).

## How the macro is organised

One file, top to bottom: metadata and settings; helpers (`myPos`, route reading and joining); flag bookkeeping; vnav helpers and landing spots; targeting; fight; `finish`; route choice and teleport; `closeFlag`; `flyLong`; `handle`; follow mode; main loop.

- **Main loop:** `handle()` is one *leg*: get to `target`, fight, return. Then the next queued flag, or `followLeader()`, which returns when a new flag appears. With neither, the run ends.
- **`handle()`:** wait for the flag's zone → navmesh loaded → `closeFlag` (within `MarkVisibleRange`: don't travel) → on foot while in combat → fly or teleport within the map → mount → vnav plans the route (`NavRange`, 800 y) or `flyLong` → `finish()`.
- **`flyLong()`:** starts at once on a terrain-following straight line while vnav plans the whole route in the background, then joins that route if it's near, when stuck, or at `NavRange`.
- **`finish()`:** targeting, steering to the mark's real position, arrival, then `fight()`.
- **Is this flag new?** `owns(f)`: it's (a re-announcement of) the current target, remembered in `seen`. `isSettled(f)`: already dealt with, in `settled`. Otherwise it goes to `queued`. `legFlags()` is what a finished leg leaves behind; `STATE_FILE` carries it to the next run.
- **Leaving a leg:** after every wait, check `superseded()` (a new flag that should interrupt) and `legInterrupted()` (zone change, loading screen).
- **`OnStop()`** is called by SND when a run ends for any reason.

Every `yield`, including each `log()` line, takes 2-3 frames, and anything can change meanwhile: a loading screen can start (then `Entity.Player` is nil), entities can go away. So read positions through `myPos()`, and look entities up again after a yield.

## Facts about the platform

Checked in the source of [SND](https://github.com/Jaksuhn/SomethingNeedDoing) (`dde8f3a`) and [vnavmesh](https://github.com/awgil/ffxiv_navmesh) (`38d2a24`). Clone them and look instead of guessing; both change.

**SND**
- Lua 5.4 through NLua. The macro is a coroutine: `yield("/command")` runs a chat command, `yield("/wait 0.1")` waits.
- Only one instance per macro: `/snd run` is ignored while it's running, so the running macro watches the flag itself.
- `Entity[i]` needs a whole number (`int.Parse`). `HuntRank`: B=1, A=2, S=3. `Svc.Condition`: 4 mounted, 26 in combat, 27 casting, 45 loading screen, 77 flying.
- `Svc.Party[i].Position` works for the whole zone; `Entity.FocusTarget` only for loaded characters (hence the saved leader name). `Entity.GetPartyMember` returns garbage.
- .NET types need `luanet.load_assembly("System.Private.CoreLib")` before `import_type`; `Vector3` isn't always global.

**vnavmesh**
- One route query at a time, the rest wait in line. SND doesn't expose cancelling, so asking again while one is pending only makes everything later.
- It plans from where you were when asked and then follows the route from its first point, never skipping waypoints (it counts one as reached within 0.25 y). If you kept moving, you fly back. That's why routes are joined at the nearest point.
- If its search gives up, it still appends the destination: the last segment then cuts through terrain (see "partial" in `flyLong`).
- `PointOnFloor(p)` returns the highest floor at or below `p.Y`, so from high up it finds bridge decks. Pass the real height if you know it.
- `IsReady()` means *a* mesh is loaded, maybe still the previous zone's: use `navmeshMatchesHere()`.
- Never use `/vnav flyflag` or `moveflag`: they follow whatever flag is on the map now.

**Around it:** HuntTrainAssistant runs `/snd run "HuntFlag"` for every conductor flag and does the cross-zone teleports (we must stand still for those). GiddyUp mounts and dismounts in follow mode. BossMod presets are switched with `/vbm ar activate|deactivate`.

## Decisions worth keeping

- A new flag doesn't interrupt the current mark: conductors announce the next train early.
- After a kill only exact re-posts (5 y) are ignored; before it, anything within `DuplicateLeeway` (100 y). The zone's other A rank can be close by.
- Only the last leg's flags stay settled (plus what's on the map). Remembering more skipped new marks at the same spawn point.
- With both A ranks near the flag, the one closest to it wins, even if the other loaded in first.
- Cross-zone travel and mounting in follow mode belong to other plugins.

## Known limits and open ideas

- A new mark within 5 y of one killed in the last `DuplicateMemory` seconds is taken for a re-post, e.g. in the next instance of a zone. The macro can't tell instances apart.
- A far-away flag with no mark ("next train starts here") still makes you fly there. Accepted for now.
- An old flag in another zone is waited for (15 min) before following starts. Clearing the flag first avoids it.
- Follow mode, in a FATE fight: a flag for another zone turns BossMod off and waits for the teleport, though you're still in combat and can't teleport. Not decided what it should do.
- **Known spawn points** (parked): precomputed routes, better fly-or-teleport choices, recognising flags without a mark. Data: HuntHelper's `SpawnPointData.json` (MIT).
- **Manual takeover** (proposed, not decided): `/vnav stop` mid-flight could mean "I'm flying this one myself", keeping targeting and BossMod. Filip doesn't want vnavmesh's "cancel on movement input" option or keypress detection.

## Reading a debug log

Filip pastes chat lines like `[20:28][Hunt] planned route ready after 8.0s (20 waypoints, read via indexer)`. Check the version in the first line, find the last decision before things went wrong, search the macro for that text, then rebuild the situation as a scenario.
