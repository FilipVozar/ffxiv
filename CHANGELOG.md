# Changelog

## PrepareZones

### 1.0.0
- First version: visits every Shadowbringers, Endwalker and Dawntrail zone and waits until MappingTheRealm has finished and saved its map there.

## HuntFlag

### 1.17.0
- **Stop button: `/echo hunt stop`.** Put it in an in-game macro on your hotbar. It ends all automatic movement at once: flying, running, following, mounting, and a teleport that's still being cast. Before, the only way was `/snd stop`, which also ended targeting and BossMod. Stopping vnavmesh itself didn't work, because the macro took that for an interrupted route and planned it again.
  - Fly to the mark yourself and it's targeted as always. BossMod comes on once you're within 30 y and on the ground. At S ranks it still waits for your own attack.
  - It lasts until the next flag. A flag that was posted before you pressed the button doesn't count, unless you fight the current mark until it's dead: then you only took over the way there.
  - `/echo hunt go` carries on without a new flag.

### 1.16.0
- **S ranks are never attacked automatically.** People gather at an S rank and pull it together, so when to attack is your decision now.
  - The macro flies there and stops about 20 y from the edge of its hitbox. Before, it didn't know it was at an S rank and landed 6-10 y from the flag. S ranks attack whoever comes that close, so landing could already start the fight.
  - It doesn't target the S rank, and BossMod stays off until you use a weaponskill or spell with it as your target. Then BossMod takes over until it's dead. Getting hit after somebody else's early pull doesn't count, even with the S rank as your target.
  - A new flag on the same map while nobody has touched the S rank yet: the train moves on, and so does the macro. Once the fight is on, it stays until the S rank is dead. The S rank's own flag counts again if it's re-posted.
  - The same in follow mode. Before, BossMod came on as soon as the person you follow attacked it. If an S rank shows up during a FATE or another fight, BossMod goes off until you attack it.
  - If the person you follow leaves the S rank, the macro goes with them.
  - It applies whatever `TargetRank` is set to, and to SS ranks too.
  - A flag for an A rank close to an S rank still means the A rank. With both alive, the S rank only counts if it's within 15 y of the flag.

### 1.15.1
- **MappingTheRealm works right after you disable vnavmesh.** If vnavmesh is disabled while the game is running, MTR doesn't notice and never starts answering in its place, so the macro gave up after 10 seconds. It now tells MTR to answer, with `/mtr vnavipc on`. Only when nothing answers, and never while vnavmesh is running.

### 1.15.0
- **Works with vnavmesh or MappingTheRealm (MTR).** MTR is a successor to vnavmesh that answers vnavmesh's calls while vnavmesh is disabled. SND refused to start the macro then, because vnavmesh was listed as a required plugin. Now the macro checks for itself that one of the two is there, and says so if not. With vnavmesh hardly anything changes. The first line of the log says which one is used.
  - **First visit to a zone:** MTR builds a ground map first. The macro waits for it (up to 2 minutes), because until then it can't tell how high the flag is or where to land.
  - **Finding ground on slopes:** MTR's lookup returns the closest point in 3D, which on a slope is off to the side. The macro took that for missing ground and changed course for nothing. It now combines two lookups that are right on both plugins.
  - **When stuck,** MTR plans again by itself every 1.5 seconds. That no longer restarts the macro's own 3-second check.
- **Copes with a navigation plugin that fails for a moment,** e.g. because it's still loading or being updated during a run, or MTR refuses a move while it reloads. The macro logs it once and tries again. Before, the run could end with an error. In the worst case the game could crash: SND's Lua can't take dozens of failing calls in a row, and choosing a landing spot makes up to 200.

### 1.14.0
- **No more landing under (or on top of) a cliff.** The landing spot only had to be within 6 y of the mark's height, so with a mark on the edge of a small cliff you could land just below it, out of sight and out of reach. Now it has to be a straight walk from the spot to the mark, over ground that's on vnavmesh's mesh. That covers cliffs, ledges, walls and rocks.
  - If your own spot doesn't qualify, the macro tries other directions around the mark (also behind it), then closer to it, then the mark's own position. It keeps a yalm away from edges.
  - Once the mark is visible, the macro checks the spot it's flying to and changes course if needed, however small the height difference is.
  - After landing it checks again, and moves next to the mark if it can't walk there from where you are (at most twice). If you're on foot, it mounts first, so it can fly up.
  - A mark near a close flag is only fought from where you stand if you can walk to it. Otherwise the macro mounts and flies next to it.
  - Follow mode does the same next to the person you follow, also on foot. It never holds up a fight that's already going on.
  - Once the fight has started, positioning is BossMod's job as before. If the mark gets pulled up or down a cliff then, the macro doesn't step in.
- **No more hanging on a spot vnavmesh can't reach** (inside a rock, or up a ledge while on foot). vnavmesh keeps trying forever, and the macro waited up to 5 minutes before fighting. Now it notices after 3 seconds without getting closer. Near the mark it fights from there; further away and on foot it mounts and flies (after combat, if you're in one).
- **The flag's height is right on slopes and next to cliffs.** The lookup could return ground up to 27 y too high, so you flew to a point in the air and changed course once the mark was visible.

### 1.13.0
Fixes from a full review of the macro. Each problem was reproduced on 1.12.0 first.
- **Hunts**
  - **The right A rank.** With both of a zone's A ranks near the flag, the macro stuck with whichever loaded in first on the way, even if it was the wrong one. It now changes over if one turns up closer to the flag. A mark that was at the flag and got pulled away stays the target.
  - No crash when a loading screen starts while mounting, or during any other step.
  - Re-announcements of a flag that are a bit off (e.g. 30 y) stay ignored after the kill. Before, follow mode flew back to the dead mark's spot right away, and so did a new run within `DuplicateMemory`. A flag with another living mark at it still counts as new.
  - After each kill only that mark's flags are remembered (plus what's still on the map), so a new mark at a spot from earlier in the train isn't ignored.
  - A flag in a zone you never got to is no longer ignored when it's posted again during the next hunt.
  - The "don't move for a flag right next to you" rule also applies while you're still in combat, and to a flag next to the aetheryte you've just teleported to. After a loading screen it waits up to `TargetWait` for the mark to load in.
  - A mark under a bridge or overhang: the macro now goes to the mark's own level instead of landing on top.
  - A mark that can't be read or seen for a moment no longer counts as dead (BossMod went off mid-fight). It has to be missing for a second.
  - If the next flag is in another zone, the macro stops flying while it waits, so it doesn't cancel the teleport.
  - After a loading screen within the same zone (e.g. a Return), it stops the old path and mounts again instead of running the rest on foot.
- **Follow mode**
  - It finishes landing beside someone who's on the ground before it stops or joins the fight, instead of hovering. If it can't land within 12 s, it carries on from the air.
  - An old flag in another zone no longer blocks following forever. The macro still waits for the teleport first (15 min) and now says so in debug.
- During a fight the macro looks the mark up directly instead of scanning the whole object table 4 times a second.
- Internal: route reading, route joining and the long flight are now shared functions; one list of flags already dealt with instead of three.

### 1.12.0
- A party running the macro no longer lands on one point. Each character lands on its own spot near the flag (`LandingSpread`, 10 y; 0 = the exact spot as before):
  - The spot is on the side you come from, so nobody overshoots the mark. It's at the character's own angle (up to 60° either side of the approach) and distance (6–10 y). Both come from the character's name, so they differ between characters and stay the same every run.
  - The macro checks there's ground at about the flag's height there, falls back to half the distance, then to the flag itself.
  - The same applies when it steers to the mark (it lands beside the mark, not on it) and in follow mode (it stops beside the leader).
  - BossMod still positions you for the fight; this only changes where you land.
  - Beside a mark or a player, the spot is at their level (not on a bridge deck above them). A leader in the air is followed straight to where they are.
- Fixes to 1.11.0's close-flag rule, from a review:
  - A flight still under way (e.g. after switching to a new flag mid-leg) is stopped, instead of carrying you past the flag. With the mark there, this used to end the fight as a false kill.
  - The macro fights without moving only when the mark is within 30 y and you're on the ground. Otherwise it goes to a spot beside the mark. It also scans 3 s instead of 1.5 s right after arriving from another zone.
- Fixes to 1.10.1's follow-mode teleport:
  - A teleport that doesn't start isn't retried for 2 minutes (it was every 20 s).
  - Switching the focus target doesn't make the new person look like they've just teleported.
- Flying speed is now learned over the distance actually flown to the landing spot.

### 1.11.0
- A flag within `MarkVisibleRange` (40 y) of you no longer moves you a few yalms. That's close enough that a mark at the flag would be visible, so the macro checks for up to 1.5 s (objects may still be loading):
  - **A hunt mark is there:** it targets it and fights from where you stand; BossMod handles positioning.
  - **None is there:** debug says "flag is Ny away and there's no hunt mark near it, staying put", and you don't move. Exact re-posts of that flag are ignored, as after a kill. In follow mode it goes back to following.
  - Flags further away are handled as before. A far-away flag with no mark (e.g. "next train starts at the aetheryte") still makes you travel there.

### 1.10.1
- Follow mode now teleports too. If the person you follow is more than 300y away and has stopped (e.g. at a FATE) or has just teleported, it makes the same comparison as for hunts: fly directly, or teleport to an aetheryte on the map first if that's at least `TeleportMarginSeconds` faster. While they're still flying somewhere, it follows by air, because it can't tell where they'll stop. It checks at most every 5s and waits 20s after a teleport before considering another.
- Internal: route choice and teleporting moved into shared functions (hunt behaviour unchanged).

### 1.10.0
- **Follow mode.** With no new flag (or only a re-announced one) and a party member as your focus target, the macro follows them instead of quitting. This is meant for FATEs and similar.
  - **Travel:** it flies or runs to them and re-plans when they move away. It joins the new route where you are rather than flying back to its start, and stops near them once they've stopped (`FollowDistance`, 10 y, measured in 3D). It doesn't mount or dismount; leave that to GiddyUp or similar.
  - **Fighting:** it joins in when they're fighting near you (on the ground, or right next to them if you're still in the air), or when you're in combat. It turns BossMod on, attacks what they attack, and goes back to them if the fight drifts. In a FATE below your level it runs `/lsync on` (`FateLevelSync`, at most 5 tries per fight). BossMod goes off after 4 s without combat, also when they leave or zone mid-fight.
  - **Far away:** party members too far away to be loaded are tracked zone-wide through the party list. If they're out of range when you start the macro (so no focus target), it follows the person you followed within the last 10 minutes, as long as they're in your party. A saved name never makes a plain hunt run start following someone after the kill. If they leave the zone, it waits.
  - **Hunts take priority:** a new hunt flag stops the movement at once (so a teleport isn't interrupted) and takes over. After the hunt it goes back to following. Like a new run, it then ignores only re-posts of the hunted flag (after a kill, only exact re-posts), and only for `DuplicateMemory` after the flag was last on the map. The zone's other A rank nearby, or the same spot flagged again later, is hunted.
  - New settings: `FollowFocusTarget` (on), `FollowDistance`, `FateLevelSync` (on).
- Stopping the macro (`/snd stop`), or it ending, now stops vnavmesh and turns BossMod off if the run turned it on. Runs that did nothing leave both alone. This needs a recent SND.

### 1.9.1
- No more flying back at the 800y hand-over. vnavmesh plans from where you were when the macro asked and then follows the route from its first point. Meanwhile you kept flying, so you went back to it. Hand-over routes are now joined where you are, never behind you.
- At 800y, a finished background route within 100y is used directly (no new vnavmesh query). If it's further away, the macro plans afresh as before and keeps the background route as a fallback if that fails.
- The hand-over waits for its route up to 45s (was 15s; a new query would only queue behind it anyway).
- If everything fails, the macro stops before letting vnavmesh plan from your position, so it doesn't fly on and come back.
- Debug says why a hand-over failed (no route found, timed out, error).

### 1.9.0
- Long flights (over `NavRange`): besides starting immediately on the straight line, the macro now asks vnavmesh to plan the whole route in the background at the same moment. Walls, trenches and ceilings (e.g. The Tempest) are handled by the real route; the straight line and climb-and-retry are a head start and a fallback.
  - When the plan is ready, the macro switches onto it right away only if it's close by and ahead (within 50y). Otherwise it stays on the straight line and keeps the route in reserve: it switches onto it at the first wall instead of climbing, or at the end of the straight line. vnavmesh's routes avoid climbing, so they sometimes go around hills you'd simply fly over.
  - If the jump onto the route would cross higher ground, it goes over it first.
  - It joins at a shallow angle a bit further along the route, not with a sideways hop. When stuck, it never joins at a route point past the obstacle; it also only searches the first part of the route, so a detour that loops back past you is not skipped.
  - vnavmesh handles one route at a time and SND can't cancel one, so the macro never asks for a second route while the plan is still running. It keeps waiting for it (also when stuck, or when the straight line ends: it then heads for the flag directly). After `PlanMaxSeconds` it notes in debug that it's still waiting; after 3× that (at least 90 s), if it is stuck or has stopped, it gives up on the plan and uses the old hand-over.
  - If vnavmesh's search gave up early, its route ends with a straight segment through terrain. The macro detects that and drops the segment; the last part is re-planned near the flag.
  - If the plan fails or can't be read, the previous behaviour applies: hand-over at `NavRange`.
  - New settings: `PlanAhead` (on) and `PlanMaxSeconds`.
  - Debug shows how long planning took, whether and where the macro joined the route, and how the route was read ("read via …").

### 1.8.2
- Fixed: SND's settings panel crashed after updating to 1.8.1 ("The input string '13.0' was not in a correct format"). SND had carried over saved decimal values into settings that are now whole numbers. Those settings are renamed so old values aren't carried over:
  - `FlySpeed` → `FlySpeedEstimate`
  - `TeleportTime` → `TeleportSeconds`
  - `RideSpeed` → `RideSpeedEstimate`
  - `TeleportMargin` → `TeleportMarginSeconds`
  - `ClimbSpeed` → `ClimbSpeedEstimate`
  - `PlanLead` → `PlanLeadSeconds`

  Learned timings are unaffected.

### 1.8.1
- Fixed: on Windows set to a region that uses a decimal comma (e.g. Brazilian Portuguese), SND read decimal settings with the dot as a thousands separator, so `ClimbSlope` 1.0 became 10, `TeleportTime` 12.0 became 120, and so on. That caused absurd climb estimates and route choices. All settings are now whole numbers. Those whose unit changed were renamed, so saved values don't carry over:
  - `ClimbSlope` → `ClimbAngle` (degrees, 45)
  - `DescentSlope` → `DescentAngle` (17)
  - `StuckWindow` → `StuckWindowMs` (600)
  - `StuckRatio` → `StuckPercent` (35)
  - `StuckGrace` → `StuckGraceMs` (1000)
- Fixed: where no ground is found along a route (water, gaps in vnavmesh's map), the height is filled in from the neighbouring samples instead of being treated as a pit.
- The learned-timings and last-flag files always use a dot as the decimal separator.

### 1.8.0
- A new flag while you're still travelling to the current mark no longer drops it (conductors often post the next train's location before the last mark is dead). The macro finishes the current mark, then goes to the new flag, which is kept even if the conductor re-posts the current mark in between. It moves on early only if:
  - you're at the current flag and its mark isn't there (already killed),
  - your teleport plugin took you to the new flag's zone, or
  - you've waited 10 s for a teleport to the current mark's zone while already in the new flag's zone.
- New settings: `NewFlagMidLeg` (go back to switching immediately) and `MarkVisibleRange`.
- Smarter re-announcement matching:
  - During a fight, a flag near the mob's current position is a re-announcement. A flag near the original flag but away from the mob is treated as the zone's other A rank and queued.
  - After a kill, only an exact re-post of the same flag counts as a duplicate, also for the next run.
  - A flag that looked like a re-post while travelling is reconsidered if the mark is never found there (it may be the zone's other A rank).
- Fixed: right after a zone change, vnavmesh can still hold the previous zone's map while reporting itself ready, so routes were measured on the wrong terrain (huge "climb" values, flying to odd heights). How often depends on PC speed. The macro now waits until vnavmesh has finished loading and there's floor right under the character (up to 8 s), also after its own teleports.
- Fixed: ground heights could come from unreachable surfaces far above the terrain (arches, overhangs, stray geometry in vnavmesh's locally built map). That produced absurd climb estimates and could send vnav to a point high in the sky. Ground lookups now prefer reachable surfaces, ignore anything far above the route, and smooth out single odd samples. Debug shows the ground heights used for the direct route.
- Fixed: all movement goes to the current leg's coordinates. `/vnav flyflag` and `/vnav moveflag` followed whatever flag was on the map, which could already be the next one.
- Fixed (from code review):
  - A zone change or loading screen mid-leg could crash the macro. It now redoes the leg.
  - vnav refusing a path while it was still busy is retried. Stopping well short of the destination re-paths up to twice.
  - With `AutoTarget` off, BossMod still turns on for the mark and off when it dies.
  - A single targeting error no longer disables targeting and BossMod for the rest of the leg.
  - Starting a leg already in combat with the mark engages it straight away.
  - The walk-instead-of-mount shortcut now also requires the flag to be at about the same height.
  - Waiting to arrive in the flag's zone gives up after 15 minutes.
  - Fewer scans of the mob list per second.

### 1.7.1
- Debug wording: a teleport that's slower than flying is reported as "would be Ns slower" instead of a negative saving.

### 1.7.0
- New setting `TeleportMargin` (default 5 s): a teleport within the map is only used if it's estimated to be at least that much faster than flying directly.

### 1.6.0
- Route choice takes height into account: flying directly and each teleport option are estimated over the actual ground along the way (cliffs and plateaus included), instead of by horizontal distance only. Climbs steeper than `ClimbSlope` are costed at the new `ClimbSpeed` setting.
- Debug output lists every teleport option with its estimated time, distance and climb.

### 1.5.1
- Bestways Burrow (Mare Lamentorum) added to the default `AetheryteBlacklist`. Existing installs keep their saved list; add it there by hand.

### 1.5.0
- Steer to the mark: once the mark has loaded in, the macro heads for its exact position instead of the conductor's flag, and re-paths if it wanders or gets pulled (`SteerToMark`, `SteerDistance`). The current path keeps running while the new one is planned.
- Once found, the mark is followed by its ID, even if it then moves further than `TargetRadius` from the flag.

### 1.4.0
- Fixed: a new flag while the macro was running could leave you standing still. SND never runs a second copy of a running macro, so the run that's already going now follows the flag itself:
  - New flag while travelling: switches to it immediately.
  - New flag during a fight: finishes the fight (BossMod stays on), then goes to the new flag.
  - Re-announcements, including ones near the mark after it was pulled, don't interrupt anything.
- `DuplicateLeeway` default raised from 30 to 100 yalms (scanned vs. real mob positions can be ~0.7 map units apart). Existing installs keep their saved value.
- Teleport within the map: the character settles before casting, the cast gets ~1.5 s to start, and there's one retry. Debug output shows the combat, mounted and casting state when a teleport doesn't start.

### 1.3.0
- New setting `AetheryteBlacklist`: aetherytes never to teleport to, separated by `;` (default: The Macarenses Angle, whose exit from the city takes longer than flying from the next aetheryte).
- Debug output names the aetheryte chosen for an in-zone teleport.
- Fixed: emptying a text setting in SND fell back to its default instead of meaning "none".

### 1.2.0
- Re-announcements are now recognised for as long as the run is still travelling or fighting (previously only for 2 minutes after the first announcement).
- A re-announced flag near the mark you're fighting is ignored, even if the mob was pulled away from the original flag.
- Next flag announced mid-fight: the current fight continues with BossMod on until the mark dies. The new run waits for the kill, then carries on as usual (same zone: straight there; other zone: waits for your teleport plugin).
- The fight is tracked even with AutoBossMod off.

### 1.1.0
- Settings moved to SND macro configs, so they're editable in the SND settings panel and survive GitHub updates.
- Version number printed in the debug output.

### 1.0.0
- Initial release:
  - Re-announced flags are ignored.
  - Waits until you're on the flag's map, then picks between flying directly and teleporting within the map first.
  - Terrain-following straight-line flights with stuck recovery, and a seamless hand-over to vnavmesh at 800 yalms.
  - Auto-targets the A rank at the flag; BossMod presets turn on for the fight and off afterwards.
  - Learns teleport time and flying speed from your trips.
