# ffxiv

FINAL FANTASY XIV macros by Filip. The one that matters is **HuntFlag** (`snd/HuntFlag.lua`), a Lua macro for the Dalamud plugin Something Need Doing (SND). It flies you to the A-rank a hunt-train conductor flagged, targets it, turns BossMod on for the fight and off after. With no new flag it follows your focus target instead (FATEs).

- `snd/PrepareZones.lua`: visits every hunt zone so MappingTheRealm's maps are up to date before a train. Standalone, tested by `tests/test_prepare_zones.py` with its own small simulator.
- `README.md`: what it does, install, settings (for users)
- `CHANGELOG.md`: every version, with the reason for each change. Read the entries around whatever you're changing.
- `tests/`: a simulator that runs the real macro without the game

## Test

```
pip install -r tests/requirements.txt
python3 -m pytest -q tests                    # ~170 scenarios, 1-2 minutes with both mesh libraries built
python3 tests/train.py HEAD                   # whole hunt trains: % of called marks fought, HEAD vs working copy
python3 tests/fuzz.py                         # random runs: no crash, no hang, BossMod and vnav off at the end
python3 tests/fuzz.py --cliffs                # the same for marks close by among cliffs and rocks, often on foot
python3 tests/fuzz.py --srank                 # the same with S ranks: BossMod must never come on before the player attacks
python3 tests/fuzz.py --stop                  # the same with the stop button: nothing may move us after it
python3 tests/compare.py HEAD                 # exactly which scenarios behave differently from HEAD
python3 tests/realmesh.py HEAD                # landing next to cliffs, rocks and on hills, on a real navmesh
HUNTFLAG_MACRO=b4c1987 python3 -m pytest -q tests     # run the tests against any older version
HUNTFLAG_NAV=mtr python3 -m pytest -q tests          # everything with MappingTheRealm in vnavmesh's place
```

The macro has to work with both navigation plugins, so run the tools once more for MappingTheRealm (MTR): the last line above, and `--mtr` for `train.py`, `fuzz.py` and `realmesh.py`.

`train.py --misses` explains missed marks; `train.py --show SEED [--following]` and `fuzz.py --show SEED` print one run. A failing pytest prints that scenario's whole log.

Reference values: `train.py -n 500 --seed 20000` gives 99.9% for 1.13.0 and 97-98% for 1.12.0 (`b4c1987`). The remaining misses are the known limit below.

`realmesh.py -n 100` gives 100% "can walk to it" on all terrain since 1.14.0, and 32% next to cliffs for 1.13.0 (`5cb52d4`). The first run downloads and compiles Recast (needs git, g++ and network, about a minute). `--mtr` compiles MTR's own mesh code instead (needs clang and the .NET 10 SDK: `apt install dotnet-sdk-10.0`) and is about 5 times slower. "Extra routes" on ordinary ground should stay around 10 per 400 flights. Until they've been built, pytest skips those tests in `test_realmesh.py`.

**What the simulator doesn't know** (`tests/sim/game.lua`): the ground is flat at Y=60 unless a scenario changes it, flying is 2D at a constant 40 y/s (3D only with `flight3d=True`), and vnavmesh is idealised. `sim/mtr.lua` adds how MTR differs. `useTerrain(levelAt)` gives cliffs, rocks and holes, but its mesh is *better behaved than the real one*: the first 1.14.0 passed every test here and still landed in the wrong place in about half of the cliff cases on a real mesh. So check anything that asks vnav about the ground with `realmesh.py`. That uses the real library and vnavmesh's lookup code, but on generated terrain that's much rougher than the game's. So its numbers are for comparing versions; they don't say how often it happens in game. Neither proves anything about real landings, targeting range, BossMod or teleport timing. For those, ask Filip to try it in game and paste the debug log.

## Changing the macro

1. **Reproduce first.** Write the scenario, see it fail on the current version, then fix. Filip doesn't read the code, so the tests are what shows a change is right.
2. Run all five tools. For a pure refactor, `compare.py HEAD` must show 0 differences; for a fix, only the scenarios you meant to change.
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
- **S ranks:** `S.gather()` waits next to one (from `S.leg()` in a hunt, `waitAtS()` in follow mode) until `S.attackWatch()` sees the player's attack. All of it is in the table `S`, because the file is close to Lua's limit of 200 local variables. New top-level code needs a table too.
- **Stop button:** SND calls `OnChatMessage()` for `/echo hunt stop` and `hunt go` in the running macro's own Lua state, at any `yield`. `M.on` makes every movement call refuse (in `nav.X`, `mount()`, `teleportTo()`), `superseded()` ends the leg, and `M.leg()` does targeting and fights until the next flag. New code that moves the player has to go through those. Our `yield` is a wrapper that also stops a route vnavmesh was still planning (`M.late`).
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
- A global function named after a trigger event (`OnChatMessage`, ...) is called while the macro runs, in the same Lua state, between two resumes (`MacroScheduler.OnFunctionExecutionRequested`). It can't yield. `function_chat_filters` in the metadata picks the messages. It works the same with NLua built from source.
- .NET types need `luanet.load_assembly("System.Private.CoreLib")` before `import_type`; `Vector3` isn't always global.

**vnavmesh**
- One route query at a time, the rest wait in line. SND doesn't expose cancelling, so asking again while one is pending only makes everything later.
- It plans from where you were when asked and then follows the route from its first point, never skipping waypoints (it counts one as reached within 0.25 y). If you kept moving, you fly back. That's why routes are joined at the nearest point.
- If its search gives up, it still appends the destination: the last segment then cuts through terrain (see "partial" in `flyLong`).
- `PointOnFloor(p)` returns the highest floor at or below `p.Y`, so from high up it finds bridge decks. Pass the real height if you know it.
- **`PointOnFloor` is not exact.** It looks at every polygon whose *bounding box* touches the search box and takes the nearest point of each, so the result can be yalms away sideways and far too high (27 y on a slope). Fine for "how high is the terrain around here", wrong for "is there ground here". For that use `NearestPoint(p, halfExtentXZ, halfExtentY)` and check how far away the result is, as in `groundNear` and `floorY`.
- vnav counts a route as done only within 0.25 y of the last point, in 3D. A point it can't touch (inside a rock, up a ledge on foot) keeps `IsRunning()` true forever. That's what the stall check in `finish()` is for.
- The mesh has only walkable ground (slope up to 55 degrees, in practice with holes from about 46; steps up to 0.5 y) and stops 0.5 y short of walls, rocks and ledges, on both sides. So every obstacle leaves a gap of about 1 y.
- `IsReady()` means *a* mesh is loaded, maybe still the previous zone's: use `navmeshMatchesHere()`.
- **When `IPC.vnavmesh.X` fails, a macro gets no Lua error, and `pcall` returns true.** NLua 1.7.9 (in SND) puts the .NET error on the wrong Lua stack inside a coroutine (`Lua.SetPendingException`), and every macro is one. The call returns its own last argument, or a function if it has none. So always go through the macro's `nav.X`, which checks the type of what comes back.
- **Never repeat a failing call without a yield:** those lost errors pile up until the next yield. 40 were fine, 50 crashed the process (checked with NLua built from source, in and out of a macro). `callFails` in the simulator behaves like such a call, but doesn't crash.
- Never use `/vnav flyflag` or `moveflag`: they follow whatever flag is on the map now.

**MappingTheRealm** ([source](https://github.com/PunishXIV/MappingTheRealm), read at 2.0.0.2, `75b762c`; it changes daily)
- Began as a vnavmesh fork. While vnavmesh is disabled it registers most of vnavmesh's calls itself (`Compatibility/LegacyNavigationIpc.cs`), including all the ones we use. That's meant for a "migration phase", so it may go away. SND has no module for MTR's own calls (as of `dde8f3a`).
- So `plugin_dependencies` must not list vnavmesh: SND won't start the macro without it, and MTR doesn't answer with it. Keep the empty list `[]`: on an update SND keeps the saved value of every metadata field that's missing (`MetadataParser.ParseMetadata`).
- **It doesn't take over when vnavmesh gets disabled while the game runs** (seen in game with 2.0.0.5, reason read from the source). Dalamud reports the unload first and saves "disabled" after that; `LegacyNavigationIpc.Refresh` runs only on that report and sees vnavmesh as still wanted. It stays that way until a login, a restart, or `/mtr vnavipc on`, which `wakeMTR()` sends when nothing answers.
- Same mesh rules as vnavmesh: body radius 0.5 y, steps up to 0.51 y, slopes up to 55 degrees. But its mesh reaches right up to the top edge of a drop, where vnavmesh stops 0.5 y short.
- `realmesh.py --mtr` can show a rare miss next to a wavy cliff (seed 43): the line passes 0.24 y beside the edge. A character is wider than that and walks over it, the check in `straight_walk` is stricter.
- Its own status call, `MappingTheRealm.GetMeshStatus` (ground, flight, jumps, building, progress), can be reached from a macro through reflection on `Svc.PluginInterface`: see `mapStatus()` in `PrepareZones.lua`. The six values arrive as six return values (checked with NLua built from source, not in game yet).
- The flight map's file name includes the zone's quest state (`SceneInputs.CacheKey`), so a new quest stage means building it from scratch. The All zones tab only checks that files exist. "Needs build" shows up only with automatic building off, on any difference from the saved map.
- `IsReady()` and `BuildProgress()` are only about the flight map. The ground map is separate and appears all at once when complete; before that every lookup returns nil (`waitNavmesh`).
- `PointOnFloor` prefers the ground exactly at (x, z), so it's better than vnavmesh's. `NearestPoint` is worse: the closest point in 3D, up to 0.9 y off sideways on a slope. `groundAt` asks both.
- `PointOnFloor` returns nil when its search box touches a spot that changed since the map was made (an animated object, a door), so only search small areas (`groundMapThere`).
- `MoveTo` throws and `PathfindAndMoveTo` returns false while it reloads or travels between zones.
- Standing still for 1.5 s with a route, it stops and plans again to the end of that route, 3 times per place. Meanwhile `IsRunning()` is false and `PathfindInProgress()` true. A new `MoveTo` or `Stop` cancels that.

**Around it:** HuntTrainAssistant runs `/snd run "HuntFlag"` for every conductor flag and does the cross-zone teleports (we must stand still for those). GiddyUp mounts and dismounts in follow mode. BossMod presets are switched with `/vbm ar activate|deactivate`.

## Decisions worth keeping

- A new flag doesn't interrupt the current mark: conductors announce the next train early.
- After a kill only exact re-posts (5 y) are ignored; before it, anything within `DuplicateLeeway` (100 y). The zone's other A rank can be close by.
- Only the last leg's flags stay settled (plus what's on the map). Remembering more skipped new marks at the same spawn point.
- With both A ranks near the flag, the one closest to it wins, even if the other loaded in first. An S rank only beats an A rank when it's right at the flag (`S.atFlag`).
- **Starting the fight with an S rank is always the player's decision** (Filip), also when the leader or anyone else has attacked it. A new flag on this map while it's untouched means the train moves on; once somebody fights it, it's the usual early announcement.
- The stop button is one explicit command, not a guess. A route that vanishes also happens when vnavmesh is stuck, its mesh reloads, or another plugin stops it, and giving up then would lose marks. So `/vnav stop` alone is still planned again.
- It lasts until a flag that was posted after it (`M.old`): flying off a moment after pressing stop is the worst that could happen. Exception: the player fought the mark until it was dead (`M.fought`, set in `fight()`). "Out of sight" or "others killed it" isn't enough.
- A landing spot must be a straight walk from the mark (`walkable`, `walkLine`), because BossMod walks straight and needs line of sight. Comparing heights isn't enough: that's how we landed under small cliffs.
- Cross-zone travel and mounting in follow mode belong to other plugins.

## Known limits and open ideas

- S ranks: the distances (`S.gap`) come from [boss measurements](https://github.com/PunishedPineapple/Distance/wiki/Enemy-Aggro-Distances) and from hitbox sizes in BossMod's modules, not from S ranks themselves. One that isn't loaded yet (a big crowd can hide it) can't be avoided: we'd fly on to the flag until it shows up.
- Seeing the player's own attack relies on the global cooldown (action 9, all jobs share cooldown group 58). Not tried in game yet. If the values aren't what's expected, BossMod stays off at S ranks. A heal with the S rank as the target counts as an attack; an area attack without a target doesn't.
- Within 45 y of a living S rank, follow mode never turns BossMod on for anything else, e.g. a FATE right there.
- A new mark within 5 y of one killed in the last `DuplicateMemory` seconds is taken for a re-post, e.g. in the next instance of a zone. The macro can't tell instances apart.
- A far-away flag with no mark ("next train starts here") still makes you fly there. Accepted for now.
- During the fight BossMod positions the character. If the mark is pulled up or down a cliff then, the macro doesn't help.
- With MTR's ground map turned off for a zone (or failed), every new run there waits 2 minutes before it carries on without it.
- An old flag in another zone is waited for (15 min) before following starts. Clearing the flag first avoids it.
- Follow mode, in a FATE fight: a flag for another zone turns BossMod off and waits for the teleport, though you're still in combat and can't teleport. Not decided what it should do.
- **Known spawn points** (parked): precomputed routes, better fly-or-teleport choices, recognising flags without a mark. Data: HuntHelper's `SpawnPointData.json` (MIT).
- **Manual takeover** is what the stop button does. Filip doesn't want vnavmesh's "cancel on movement input" option or keypress detection.

## Reading a debug log

Filip pastes chat lines like `[20:28][Hunt] planned route ready after 8.0s (20 waypoints, read via indexer)`. Check the version in the first line, find the last decision before things went wrong, search the macro for that text, then rebuild the situation as a scenario.
