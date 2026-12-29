# ffxiv

FINAL FANTASY XIV tools and macros.

## HuntFlag (SND macro)

[`snd/HuntFlag.lua`](snd/HuntFlag.lua) is a [Something Need Doing](https://github.com/Jaksuhn/SomethingNeedDoing) Lua macro for **A-rank hunt trains**. Run it whenever the conductor posts a flag:

1. **Follows the conductor.** Re-announcements (a flag within 100 yalms of the current one, or near the mark you're fighting) are ignored. A new flag while you're travelling to or fighting the current mark is queued: the current mark is finished first (it might be a "next train" announcement), then the macro goes to the new flag. If the current mark turns out to be dead already, it moves on as soon as you reach its spot. Run it on every flag (for example from HuntTrainAssistant): SND ignores the call if it's already running, and the running macro picks up the new flag itself.
2. **Waits until you're on the flag's map.** Cross-zone travel is left to your teleport plugin.
3. **Picks the fastest way there.** It either flies directly or teleports to a closer aetheryte on the same map first. It compares flight times over the ground along each route, so an aetheryte at the foot of a cliff isn't mistaken for a shortcut to a flag on the plateau above.
4. **Flies.** Within 800 yalms, vnavmesh plans the whole route. Further away, the macro starts immediately on a terrain-following straight line while vnavmesh plans the real route in the background. It switches onto that route when it is close by, at the first wall, or at the end of the straight line.
5. **Heads for the mark itself, then targets it.** Once the A rank has loaded in, it re-paths to the mob's exact position (conductors' flags can be a bit off, and mobs wander). It only picks a live, hostile hunt mark of the chosen rank near the flag, and keeps re-targeting until the target sticks.
6. **Turns BossMod on for the fight and off when the mark dies.** It also turns BossMod off at the start of every leg, so it never fights trash while travelling.
   - **S ranks are yours to pull.** People gather at an S rank and attack together, so the macro only flies there and waits about 20 yalms from it, out of its sight. It doesn't target it either. BossMod comes on once you've used a weaponskill or spell with it as your target (a heal counts too), not when somebody else pulls it or you get hit. If a new flag is posted on this map before anyone has touched the S rank, the macro goes there. After that it stays until the S rank is dead.
7. **Learns your real teleport time and flying speed**, so the route choice in step 3 improves with use.

**Follow mode (e.g. FATEs).** Run it with no new flag and a party member as your focus target (`/focustarget`), and it follows them around the zone instead:
- **Travel:** it flies or runs to them and stops near them. When they've stopped far away, it teleports to a closer aetheryte if that's faster, as for hunts. Mounting and dismounting are left to a plugin such as GiddyUp.
- **Fighting:** when they fight, it joins in. It turns BossMod on, attacks what they attack, and level syncs in a FATE that's below your level. BossMod goes off again once the fighting stops. At an S rank it waits for you to attack, even if they already have. If one shows up during another fight, BossMod goes off.
- **Far away:** a party member who's too far to be loaded is tracked through the party list. It also remembers who you followed last, for when they're out of range at the start.
- **Hunts take priority:** a new hunt flag takes over, and after the hunt it follows again. Stop it with `/snd stop "HuntFlag"`.

**Stop button.** Stops all automatic movement at once, while targeting and BossMod keep working. Make an in-game macro with this line and put it on your hotbar:

```
/echo hunt stop
```

- **What it stops:** flying, running, following, mounting, and a teleport that's still being cast. Pressing it again does no harm.
- **What still works:** fly to the mark yourself and it gets targeted. BossMod comes on once you're within 30 yalms and on the ground. (In a fight, BossMod AI does move your character.)
- **It lasts until the next flag.** A flag that was posted before you pressed it doesn't count as the next one, unless you fight the current mark until it's dead. You can still fly to that flag yourself, and its mark is targeted as well.
- **`/echo hunt go`** carries on without waiting for a flag.
- It can't stop other plugins, e.g. one that teleports you to a flag in another zone.
- Stopping vnavmesh itself (`/vnav stop`) isn't enough: to the macro that looks like an interrupted route, so it plans a new one.

### Requirements

- [Dalamud](https://goatcorp.github.io/) with:
  - **Something Need Doing**: repo `https://puni.sh/api/repository/croizat`
  - One of these for moving around:
    - **vnavmesh**: repo `https://puni.sh/api/repository/veyn`
    - **MappingTheRealm** 2.0 or newer: repo `https://love.puni.sh/ment.json`. It only works for this macro while vnavmesh is disabled. If you disable it while the game is running, MappingTheRealm has to be told to take over; the macro does that with `/mtr vnavipc on`. It builds a map the first time you visit a zone, and the macro waits for that (up to 2 minutes). To do it ahead of a hunt train, pick the zones in its setup wizard, or use `/mtr groundprebuild all`.
  - **BossMod** (optional, for the fight presets): `VBM AI` and `VBM Default`, or change the commands in settings
- A plugin that handles cross-zone travel to the flag (the macro only moves you within the current map)
- For follow mode: a plugin that mounts and dismounts for you, such as GiddyUp

### Install

1. Open SND (`/snd`) and create a new macro. Use the **Optional: Import from Github** section of the dialog.
2. Paste this URL into **GitHub URL**:

   ```
   https://github.com/FilipVozar/ffxiv/blob/main/snd/HuntFlag.lua
   ```

3. Put this on a hotbar, using the name you gave the macro:

   ```
   /snd run "HuntFlag"
   ```

### Updates

SND checks GitHub for a newer commit of the file when it loads (game start or plugin reload). If auto-update is on, which is the default, it installs the update automatically. You can also check by hand in the macro editor and roll back to any earlier commit from the version history.

**Your settings survive updates.** They're SND macro configs, not values in the code. Edit them in the macro's settings panel.

### Settings

| Section | Setting | Default | What it does |
|---|---|---|---|
| General | Debug | on | Prints decisions and timings in chat |
| Flags | DuplicateLeeway / DuplicateMemory | 100 y / 120 s | When a new flag counts as a re-announcement (memory starts when the run ends) |
| Flags | NewFlagMidLeg / MarkVisibleRange | Finish current mark / 40 y | What to do with a new flag while travelling; how close to the current flag before deciding its mark is gone |
| Route choice | Learn | on | Learns teleport time and flying speed from your trips |
| Route choice | FlySpeedEstimate / TeleportSeconds / RideSpeedEstimate | 13 / 12 / 9 | Starting estimates, used until learned |
| Route choice | TeleportMarginSeconds | 5 s | Only teleport if it's at least this much faster than flying directly |
| Route choice | AetheryteBlacklist | The Macarenses Angle; Bestways Burrow | Aetherytes never to teleport to (`;`-separated), e.g. ones inside a city |
| Targeting | AutoTarget / TargetRank | on / A | Which hunt mark to target (A, S, B, Any). S ranks are never attacked automatically, whatever you choose |
| Targeting | TargetRadius / TargetConfirm / TargetWait | 60 y / 45 y / 5 s | How close to the flag the mark must be, when the target counts as stuck, how long to keep trying after landing |
| Targeting | SteerToMark / SteerDistance | on / 10 y | Head for the mark's exact position once it has loaded in; re-path when it's this far from where you're heading |
| BossMod | AutoBossMod / BossModOn / BossModOff | on / VBM AI + VBM Default | Commands, separated by `;` |
| BossMod | FightTimeout | 600 s | Turns BossMod off if the kill takes longer than this |
| Movement | Mount / WalkOnly / NavRange | Roulette / 40 y / 800 y | Mount to use, walk-only distance, distance below which vnavmesh plans the route |
| Movement | Clearance / ClimbRetry / MaxRetries | 20 y / 40 y / 2 | Straight-line flight height and wall recovery |
| Movement | PlanAhead | on | On long flights, plan the whole route in the background and switch onto it when ready |
| Movement | LandingSpread | 10 y | Land up to this far from the flag, each character on its own spot (0 = exact spot) |
| Follow | FollowFocusTarget / FollowDistance / FateLevelSync | on / 10 y / on | Follow mode (see above), how close to stay, level sync in FATEs |
| Advanced | PlanLeadSeconds, ClimbAngle, ClimbSpeedEstimate, DescentAngle, StuckWindowMs, StuckPercent, StuckGraceMs | | Fine-tuning for straight-line flights |

Learned timings are stored in `%TEMP%\snd_hunt_learned.txt`. Delete that file to start learning again from the defaults.

## PrepareZones (SND macro)

[`snd/PrepareZones.lua`](snd/PrepareZones.lua) gets MappingTheRealm ready **before a hunt train**. It teleports to all 18 Shadowbringers, Endwalker and Dawntrail zones and waits in each until MappingTheRealm has finished and saved its map there.

MappingTheRealm can build maps ahead without visiting (`/mtr groundprebuild all`), but only from the game files. It assumes all quests that change a zone are done. If yours aren't, for example with a society you're still working on, the zone needs an update when you get there, and that can take minutes in the middle of a train.

- Install it like HuntFlag, with this URL: `https://github.com/FilipVozar/ffxiv/blob/main/snd/PrepareZones.lua`
- It prints each zone's result in chat, and at the end which zones were updated and which aren't ready.
- You pay the teleport fees. Settings: which expansions to visit, and how long to wait per zone (15 minutes).
- Stop it with `/snd stop`. Don't run it during a hunt: both macros would teleport and move you.
- Run it again after quests that change a zone, and after building everything ahead in MappingTheRealm, which can put its standard version back. In MappingTheRealm, keep "Automatically build missing zone data" on, so it can handle small changes by itself.

### Disclaimer

Third-party plugins and automation are against the FINAL FANTASY XIV Terms of Service. Use at your own risk, and stay at your keyboard.

### Development

The macro is tested in a simulator, without the game: `pip install -r tests/requirements.txt`, then `python3 -m pytest tests`. [`CLAUDE.md`](CLAUDE.md) describes the tools, how the macro is built, and what to know about SND and vnavmesh before changing it.
