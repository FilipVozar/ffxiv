--[=====[
[[SND Metadata]]
author: Filip Vozar
version: 1.12.0
description: >-
  Hunt-train flag mover for A-rank trains (and, with no flag, follows your focus target, e.g. for FATEs). Waits until you're on the flag's map,
  then gets there as fast as possible (fly directly, or teleport to a closer
  aetheryte on the same map first), targets the A rank at the flag, and turns
  BossMod on for the fight and off afterwards. Ignores repeated announcements
  of the same flag. Cross-zone travel is left to other plugins.
  https://github.com/FilipVozar/ffxiv
plugin_dependencies:
- vnavmesh
configs:
  Debug:
    default: true
    type: bool
    section: General
    description: Print decisions and timings in chat.
  DuplicateLeeway:
    default: 100
    type: int
    min: 0
    max: 300
    section: Flags
    description: Yalms. A new flag this close to the previous one counts as the same flag (re-announcements).
  DuplicateMemory:
    default: 120
    type: int
    min: 0
    max: 1800
    section: Flags
    description: Seconds. Forget the previous flag after this long.
  Learn:
    default: true
    type: bool
    section: Route choice
    description: Learn your real teleport time and flying speed from your own trips.
  FlySpeedEstimate:
    default: 13
    type: int
    min: 1
    max: 40
    section: Route choice
    description: Starting estimate of effective flying speed (yalms/s), used until learned.
  TeleportSeconds:
    default: 12
    type: int
    min: 1
    max: 60
    section: Route choice
    description: Starting estimate of a teleport (cast + loading + navmesh ready, seconds), used until learned.
  RideSpeedEstimate:
    default: 9
    type: int
    min: 1
    max: 30
    section: Route choice
    description: Ground mount speed (yalms/s) in zones where you can't fly.
  TeleportMarginSeconds:
    default: 5
    type: int
    min: 0
    max: 60
    section: Route choice
    description: Seconds. Only teleport if it's estimated to be at least this much faster than flying directly.
  NewFlagMidLeg:
    default: Finish current mark
    choices: [Finish current mark, Switch immediately]
    is_choice: true
    section: Flags
    description: A new flag while still travelling to the current mark. Finish current mark = keep going and only move on once the mark is dead or gone (handles "next train" announcements). Switch immediately = drop the current mark.
  MarkVisibleRange:
    default: 40
    type: int
    min: 10
    max: 100
    section: Flags
    description: Yalms. When a new flag is waiting and you're this close to the current flag but its mark isn't there (killed already), move on. Keep it small enough that a mark up to TargetRadius from the flag would already have loaded in.
  AetheryteBlacklist:
    default: The Macarenses Angle; Bestways Burrow
    section: Route choice
    description: Aetherytes never to teleport to, separated by semicolons (e.g. ones inside a city where the way out takes long).
  AutoTarget:
    default: true
    type: bool
    section: Targeting
    description: Target the hunt mark at the flag automatically.
  TargetRank:
    default: A
    choices: [A, S, B, Any]
    is_choice: true
    section: Targeting
    description: Which hunt rank to target.
  TargetRadius:
    default: 60
    type: int
    min: 5
    max: 300
    section: Targeting
    description: Yalms. The mark must be this close to the flag.
  TargetConfirm:
    default: 45
    type: int
    min: 5
    max: 200
    section: Targeting
    description: Yalms. Targeting counts as done once the target sticks within this range.
  TargetWait:
    default: 5
    type: int
    min: 0
    max: 60
    section: Targeting
    description: Seconds to keep trying to target after arriving.
  SteerToMark:
    default: true
    type: bool
    section: Targeting
    description: Once the mark has loaded in, head for its exact position instead of the conductor's flag.
  LandingSpread:
    default: 10
    type: int
    min: 0
    max: 30
    section: Movement
    description: Yalms. Land up to this far from the flag (or the mark, or the one you follow), each character on its own spot on the side it comes from, so a party doesn't all land on one point. 0 = the exact spot.
  SteerDistance:
    default: 10
    type: int
    min: 3
    max: 100
    section: Targeting
    description: Yalms. Re-path when the mark is at least this far from where we're heading (it was off the flag, or moved).
  AutoBossMod:
    default: true
    type: bool
    section: BossMod
    description: Turn BossMod presets on at the mark and off when it dies (and at the start of every new flag).
  BossModOn:
    default: /vbm ar activate VBM AI; /vbm ar activate VBM Default
    section: BossMod
    description: Commands to turn BossMod on, separated by semicolons.
  BossModOff:
    default: /vbm ar deactivate VBM AI; /vbm ar deactivate VBM Default
    section: BossMod
    description: Commands to turn BossMod off, separated by semicolons.
  FightTimeout:
    default: 600
    type: int
    min: 30
    max: 3600
    section: BossMod
    description: Seconds. Stop waiting for the kill (and turn BossMod off) after this.
  Mount:
    default: Mount Roulette
    section: Movement
    description: Mount Roulette, or the exact name of a mount.
  WalkOnly:
    default: 40
    type: int
    min: 0
    max: 200
    section: Movement
    description: Yalms. Closer than this, walk instead of mounting.
  NavRange:
    default: 800
    type: int
    min: 0
    max: 3000
    section: Movement
    description: Yalms. Within this distance vnavmesh always plans the route. Further away, fly a terrain-following straight line first.
  Clearance:
    default: 20
    type: int
    min: 0
    max: 200
    section: Movement
    description: Yalms above walkable ground on straight-line flights.
  ClimbRetry:
    default: 40
    type: int
    min: 5
    max: 200
    section: Movement
    description: Yalms to climb when stuck on a straight-line flight (the rest of the route is raised by the same amount).
  MaxRetries:
    default: 2
    type: int
    min: 0
    max: 10
    section: Movement
    description: Stuck retries before handing over to vnavmesh pathfinding.
  PlanLeadSeconds:
    default: 3
    type: int
    min: 0
    max: 10
    section: Advanced
    description: Seconds. At hand-over, plan from where you'll be this far ahead so the new path starts in front of you.
  PlanAhead:
    default: true
    type: bool
    section: Movement
    description: On flights longer than NavRange, start flying straight right away and plan the whole route with vnav in the background; switch onto the planned route when it's ready.
  PlanMaxSeconds:
    default: 30
    type: int
    min: 5
    max: 120
    section: Advanced
    description: Seconds after which the macro mentions that the background route plan is still running (it keeps waiting for it; vnav can't be asked for another route until it's done).
  ClimbAngle:
    default: 45
    type: int
    min: 5
    max: 80
    section: Advanced
    description: Degrees. Steepest climb on straight-line flights and in route estimates.
  DescentAngle:
    default: 17
    type: int
    min: 0
    max: 80
    section: Advanced
    description: Degrees. Steepest descent after a rise on straight-line flights.
  ClimbSpeedEstimate:
    default: 6
    type: int
    min: 1
    max: 30
    section: Advanced
    description: Yalms/s for climbing steeper than ClimbAngle (an estimate), used when comparing routes over cliffs and plateaus.
  StuckWindowMs:
    default: 600
    type: int
    min: 200
    max: 5000
    section: Advanced
    description: Milliseconds of movement history used for stuck detection.
  StuckPercent:
    default: 35
    type: int
    min: 5
    max: 100
    section: Advanced
    description: Stuck if progress toward the flag is below this percentage of flying speed.
  StuckGraceMs:
    default: 1000
    type: int
    min: 0
    max: 5000
    section: Advanced
    description: Milliseconds ignored by stuck detection after starting a path or turning (acceleration).
  FollowFocusTarget:
    default: true
    type: bool
    section: Follow
    description: With no new flag, follow your focus target (set it with /focustarget on a party member) and fight alongside them, e.g. for FATEs. A new flag takes over; after the hunt it follows again. Stop with /snd stop.
  FollowDistance:
    default: 10
    type: int
    min: 3
    max: 50
    section: Follow
    description: Yalms. Stop this close to the one you follow.
  FateLevelSync:
    default: true
    type: bool
    section: Follow
    description: While following, level sync (/lsync on) in a FATE that's below your level when the fighting starts.
[[End Metadata]]
--]=====]

-- Settings are edited in SND's macro settings panel and survive updates from GitHub.
-- Each read falls back to the default here if the config is missing or unreadable.
local function cfg(name, default)
    local ok, v = pcall(function()
        if type(default) == "boolean" then return Config.GetBool(name, default)
        elseif type(default) == "number" then return Config.GetFloat(name, default)
        else return Config.GetString(name, default) end
    end)
    if ok and v ~= nil then return v end
    return default
end

local function commandList(s)
    local t = {}
    for part in tostring(s):gmatch("[^;]+") do
        local c = part:match("^%s*(.-)%s*$")
        if c ~= "" then t[#t + 1] = c end
    end
    return t
end

local DEBUG         = cfg("Debug", true)

local LEEWAY        = cfg("DuplicateLeeway", 100)
local MEMORY        = cfg("DuplicateMemory", 120)

local LEARN         = cfg("Learn", true)
local FLY_SPEED     = cfg("FlySpeedEstimate", 13)
local TELEPORT_TIME = cfg("TeleportSeconds", 12)
local RIDE_SPEED    = cfg("RideSpeedEstimate", 9)
local TP_MARGIN     = cfg("TeleportMarginSeconds", 5)
local SWITCH_NOW    = cfg("NewFlagMidLeg", "Finish current mark") == "Switch immediately"
local VISIBLE_RANGE = cfg("MarkVisibleRange", 40)
local AETH_BLACKLIST = {}
for _, n in ipairs(commandList(cfg("AetheryteBlacklist", "The Macarenses Angle; Bestways Burrow"))) do AETH_BLACKLIST[n:lower()] = true end

local AUTO_TARGET   = cfg("AutoTarget", true)
local TARGET_RANK   = ({ B = 1, A = 2, S = 3 })[cfg("TargetRank", "A")]  -- nil = any hunt mark
local TARGET_RADIUS = cfg("TargetRadius", 60)
local TARGET_WAIT   = cfg("TargetWait", 5)
local TARGET_CONFIRM= cfg("TargetConfirm", 45)
local STEER         = cfg("SteerToMark", true)
local STEER_DIST    = cfg("SteerDistance", 10)
local SPREAD        = cfg("LandingSpread", 10)

local AUTO_BOSSMOD  = cfg("AutoBossMod", true)
local BOSSMOD_ON    = commandList(cfg("BossModOn", "/vbm ar activate VBM AI; /vbm ar activate VBM Default"))
local BOSSMOD_OFF   = commandList(cfg("BossModOff", "/vbm ar deactivate VBM AI; /vbm ar deactivate VBM Default"))
local FIGHT_TIMEOUT = cfg("FightTimeout", 600)

local MOUNT         = cfg("Mount", "Mount Roulette")
if MOUNT == "" then MOUNT = "Mount Roulette" end
local WALK_ONLY     = cfg("WalkOnly", 40)
local NAV_RANGE     = cfg("NavRange", 800)
local CLEARANCE     = cfg("Clearance", 20)
local CLIMB_RETRY   = cfg("ClimbRetry", 40)
local MAX_RETRIES   = cfg("MaxRetries", 2)
local PLAN_LEAD     = cfg("PlanLeadSeconds", 3)
local PLAN_AHEAD    = cfg("PlanAhead", true)
local PLAN_MAX      = cfg("PlanMaxSeconds", 30)
local FOLLOW        = cfg("FollowFocusTarget", true)
local FOLLOW_DIST   = cfg("FollowDistance", 10)
local FATE_SYNC     = cfg("FateLevelSync", true)
local JOIN_SLACK    = 1.5    -- join search: route length up to 1.5x the distance flown + 150y
local JOIN_NEAR     = 50     -- join a finished plan right away only if it's this close (and ahead)
local JOIN_FAR      = 100    -- at NavRange, use the finished plan instead of a new query if this close
local PARTIAL_SEG   = 80     -- a plan's last segment longer than this = partial route (vnav gave up)
-- angles are configured in degrees (whole numbers parse the same in every Windows locale;
-- "1.0" would be read as 10 where the dot is a thousands separator)
local CLIMB_SLOPE   = math.tan(math.rad(cfg("ClimbAngle", 45)))
local DESCENT_SLOPE = math.tan(math.rad(cfg("DescentAngle", 17)))
local CLIMB_SPEED   = cfg("ClimbSpeedEstimate", 6)
local STUCK_WINDOW  = cfg("StuckWindowMs", 600) / 1000
local STUCK_RATIO   = cfg("StuckPercent", 35) / 100
local STUCK_GRACE   = cfg("StuckGraceMs", 1000) / 1000

local ZONE_WAIT     = 900    -- seconds to wait to arrive in the flag's zone before giving up
local NAV_CHECK_TIMEOUT = 8  -- seconds to wait for the navmesh to match where we stand
local PROFILE_STEP  = 10     -- yalms between ground-height samples
local ROUTE_CAP     = 300    -- route estimate: ignore surfaces more than this above the higher end
local PROFILE_CAP   = 600    -- straight-line flights: same, more generous (mountain ranges)
local WAYPOINT_EVERY= 50     -- yalms between waypoints sent to vnavmesh
local VERSION       = "1.12.0"

local Mounted, InCombat, Casting, BetweenAreas = 4, 26, 27, 45
local POLL = "/wait 0.1"
local DIR = os.getenv("TEMP") or os.getenv("TMP") or "."
local STATE_FILE = DIR .. "/snd_hunt_lastflag.txt"   -- current flag + heartbeat while the run works on it
local LEARN_FILE = DIR .. "/snd_hunt_learned.txt"
local FOLLOW_FILE = DIR .. "/snd_hunt_follow.txt"   -- name of the last one followed
-- .NET types must have their assembly loaded before import_type can find them.
-- Stopwatch, List<T> and Vector3 all live in System.Private.CoreLib.
local function importType(name)
    local ok, t = pcall(function()
        pcall(luanet.load_assembly, "System.Private.CoreLib")
        return luanet.import_type(name)
    end)
    if ok then return t end
    return nil
end

-- Vector3 constructor: newer SND versions don't define it globally
if Vector3 == nil then
    Vector3 = importType("System.Numerics.Vector3")
    if Vector3 == nil and import then pcall(import, "System.Numerics") end
end

-- wall clock in seconds: .NET Stopwatch if available, otherwise os.clock
local now = os.clock
do
    local SW = importType("System.Diagnostics.Stopwatch")
    local ok, sw = pcall(function() return SW.StartNew() end)
    if SW and ok and sw then now = function() return sw.Elapsed.TotalSeconds end end
end

-- ----------------------- helpers -----------------------
local function log(msg) if DEBUG then yield("/echo [Hunt] " .. msg) end end

local function dist(ax, az, bx, bz) return math.sqrt((ax - bx)^2 + (az - bz)^2) end

local function readNums(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local t = {}
    for n in f:read("*a"):gmatch("%-?[%d%.]+") do t[#t + 1] = tonumber(n) end
    f:close()
    return t
end

local function writeNums(path, ...)
    local f = io.open(path, "w")
    if not f then return end
    local parts = {}
    for i, v in ipairs({...}) do parts[i] = (string.format("%.3f", v):gsub(",", ".")) end
    f:write(table.concat(parts, " "))
    f:close()
end

local function getFlag()
    if not Instances.Map.IsFlagMarkerSet then return nil end
    local f = Instances.Map.Flag
    return { zone = f.TerritoryId, x = f.XFloat, z = f.YFloat }
end

local function sameFlag(a, b)
    return a ~= nil and b ~= nil and a.zone == b.zone and dist(a.x, a.z, b.x, b.z) < LEEWAY
end

-- wait for any queued vnavmesh pathfind to finish, so new commands aren't rejected or overwritten
local function waitNoPathfind()
    for _ = 1, 50 do
        if not IPC.vnavmesh.PathfindInProgress() then return end
        yield(POLL)
    end
end

-- List<Vector3> for vnav MoveTo
local ListV3 = importType("System.Collections.Generic.List`1[System.Numerics.Vector3]")

-- read a List<Vector3> from vnav into a Lua table (three ways, in case one doesn't work
-- through SND's Lua bridge; all 0-based)
local function readPathPoints(list)
    local okN, n = pcall(function() return list.Count end)
    if not okN or not n or n < 1 then return nil end
    local arr
    local getters = {
        { "indexer", function(i) return list[i] end },
        { "get_Item", function(i) return list:get_Item(i) end },
        { "array", function(i) arr = arr or list:ToArray(); return arr[i] end },
    }
    for _, g in ipairs(getters) do
        local pts, ok = {}, true
        for i = 0, n - 1 do
            local okV, v = pcall(g[2], i)
            if not okV or v == nil then ok = false break end
            local okX, pt = pcall(function() return { x = v.X, y = v.Y, z = v.Z } end)
            if not okX or type(pt.x) ~= "number" then ok = false break end
            pts[#pts + 1] = pt
        end
        if ok then return pts, g[1] end
    end
    return nil
end

-- ----------------------- learned timings -----------------------
local teleN, flyN = 0, 0
if LEARN then
    local l = readNums(LEARN_FILE)
    if l and #l == 4 then TELEPORT_TIME, teleN, FLY_SPEED, flyN = l[1], l[2], l[3], l[4] end
end
local function blend(avg, n, sample) return avg + (sample - avg) / math.min(n + 1, 10) end
local function saveLearned()
    if LEARN then writeNums(LEARN_FILE, TELEPORT_TIME, teleN, FLY_SPEED, flyN) end
end

-- ----------------------- 0. flag + duplicate check -----------------------
-- SND never runs two copies of a macro: "/snd run" on a running macro is ignored.
-- So this one run follows the flag itself: when a new flag is set mid-travel it
-- switches to it, and when one is set mid-fight it goes there after the kill.
-- STATE_FILE keeps the last flag (refreshed while the run is busy), so a
-- re-announcement that starts a new run soon after this one ends is ignored.
local target = getFlag()
local idleStart = target == nil           -- nothing to hunt: follow the focus target (if any)

-- STATE_FILE: zone x z time killed. After a kill only a near-identical flag (an exact
-- re-post of the same link) is a duplicate: another A rank can be close to the dead one.
local KILLED_LEEWAY = 5
local function near(a, b, r)
    return a ~= nil and b ~= nil and a.zone == b.zone and dist(a.x, a.z, b.x, b.z) < r
end
local last = readNums(STATE_FILE)
if target and last and #last >= 4 and os.time() - last[4] < MEMORY then
    local lf = { zone = last[1], x = last[2], z = last[3] }
    if near(target, lf, last[5] == 1 and KILLED_LEEWAY or LEEWAY) then
        log("same flag as before, ignoring")
        idleStart = true
    end
end
log("HuntFlag " .. VERSION .. ", timer: " .. (now == os.clock and "os.clock" or "Stopwatch"))

-- Per-leg state (reset by the main loop for every flag we go to):
--  killed      the leg's mark died (re-announcement matching gets strict, see above)
--  interrupted the leg was cut short by a zone change / loading screen: redo it
local leg = { startZone = 0, noted = false, killed = false, interrupted = false }
local fightPos = nil      -- current position of the mark being fought
local seen = {}           -- flags recognised as re-announcements of the current target
local queued = nil        -- the latest genuinely new flag, kept even if the map flag changes back
local handled = {}        -- flags of earlier legs (targets + re-announcements): never "new" again

-- Is this flag (a re-announcement of) what we're working on? Each flag recognised as a
-- re-announcement is remembered in `seen`, so it stays recognised after the kill.
--  * an exact re-post (within a few yalms) of our flag or of a remembered one: yes
--  * while fighting: yes if it's near the mark's current position (re-post where the
--    mob was pulled to), otherwise no, even if it's close to our flag (it's probably
--    the zone's other A rank)
--  * while travelling: yes if within DuplicateLeeway of our flag or a remembered one
--  * after the kill: only exact re-posts
local function remember(f, loose)
    for _, s in ipairs(seen) do if near(f, s, KILLED_LEEWAY) then return end end
    seen[#seen + 1] = { zone = f.zone, x = f.x, z = f.z, loose = loose }
end
local function owns(f)
    if f == nil then return true end                      -- flag cleared: keep going
    if near(f, target, KILLED_LEEWAY) then return true end
    for _, s in ipairs(seen) do
        -- a loose match (made while travelling) only counts if the mark was actually
        -- fought: if it was never found, that flag may well be the zone's other A rank
        if near(f, s, KILLED_LEEWAY) and not (s.loose and leg.notFound) then return true end
    end
    if leg.killed then return false end
    if fightPos then
        if f.zone == target.zone and dist(f.x, f.z, fightPos.x, fightPos.z) < TARGET_RADIUS then
            remember(f, false)
            return true
        end
        return false
    end
    if near(f, target, LEEWAY) then remember(f, true) return true end   -- no chaining via seen
    return false
end

local lastTouch = 0
local function touch(force)
    if force or os.time() - lastTouch >= 2 then
        lastTouch = os.time()
        writeNums(STATE_FILE, target.zone, target.x, target.z, lastTouch, leg.killed and 1 or 0)
    end
end

-- A genuinely new flag while a leg is in progress is queued: the current mark is finished
-- first (the conductor may be announcing the next train), then the main loop at the
-- bottom goes to the queued flag. Queued flags survive the map flag changing back (the
-- conductor re-posting the current mark). The leg is abandoned early only
--  * if NewFlagMidLeg is "Switch immediately",
--  * if the teleport plugin took us to the queued flag's zone (or we've been sitting in
--    that zone for 10 s waiting for a teleport to the current mark that never came), or
--  * (in finish()) if we're at the current flag and its mark isn't there.
local function wasHandled(f)
    for _, h in ipairs(handled) do if near(f, h, KILLED_LEEWAY) then return true end end
    return false
end

local function pendingFlag()
    local f = getFlag()
    if f ~= nil and not owns(f) and not wasHandled(f) then queued = f else touch() end
    return queued
end

local function legInterrupted()
    if Svc.ClientState.TerritoryType ~= target.zone or Svc.Condition[BetweenAreas]
       or Entity.Player == nil then
        leg.interrupted = true
        log("zone change / loading screen during the leg")
        return true
    end
    return false
end

local function superseded()
    local f = pendingFlag()
    if Svc.Condition[Casting] or Svc.Condition[BetweenAreas] then leg.lastTp = now() end
    if not f then return false end
    if SWITCH_NOW then log("new flag set, switching to it") return true end
    if not leg.noted then
        leg.noted, leg.pendingSince = true, now()
        log(string.format("next flag announced (zone %d), finishing the current mark first", f.zone))
    end
    local here = Svc.ClientState.TerritoryType
    if here == f.zone and here ~= target.zone then
        if here ~= leg.startZone then
            log("teleported to the next flag's zone, switching to it")
            return true
        end
        if leg.waitingForZone and now() - math.max(leg.pendingSince or now(), leg.lastTp or -1e9) > 10 then
            log("no teleport to the current mark's zone, and the next flag is here: switching to it")
            return true
        end
    end
    return false
end

-- vnav movement with retry: PathfindAndMoveTo is refused while another pathfind is
-- still running, so keep trying for up to ~10 s.
local function moveTo(x, y, z, fly)
    for _ = 1, 100 do
        if not IPC.vnavmesh.PathfindInProgress() then
            local ok, started = pcall(function() return IPC.vnavmesh.PathfindAndMoveTo(Vector3(x, y, z), fly) end)
            if ok and started ~= false then return true end
        end
        yield(POLL)
    end
    log("vnav refused the path")
    return false
end

-- Ground height at x,z: the highest navmesh surface below `top`, preferring surfaces you
-- can actually reach. vnav's map can contain unreachable surfaces far overhead (arches,
-- overhangs, stray geometry; it differs per PC since vnav builds it locally), and a plain
-- "highest floor" lookup would send us up to them.
local function groundY(x, z, top, extent)
    top, extent = top or 1024, extent or 5
    local g = IPC.vnavmesh.PointOnFloor(Vector3(x, top, z), false, extent)
    if not g then g = IPC.vnavmesh.PointOnFloor(Vector3(x, top, z), true, extent) end
    return g and g.Y or nil
end

-- Is vnav's navmesh really this zone's, fully loaded? Nav.IsReady only says *a* mesh is
-- loaded: after a zone change vnav keeps the previous zone's mesh until it notices the new
-- layout, and a freshly loaded mesh is marked reachable/unreachable a moment later
-- (BuildProgress stays >= 0 until that's done). Lookups in that window use the wrong
-- terrain. So also check that there's floor right under the character.
local Flying = 77
local function navmeshMatchesHere()
    if not IPC.vnavmesh.IsReady() then return false end
    local okP, prog = pcall(function() return IPC.vnavmesh.BuildProgress() end)
    if okP and prog and prog >= 0 then return false end
    local pl = Entity.Player
    if not pl then return false end
    if Svc.Condition[Flying] then return true end          -- can't check the floor from mid-air
    local q = pl.Position
    local g = IPC.vnavmesh.PointOnFloor(Vector3(q.X, q.Y + 3, q.Z), true, 3)
    return g ~= nil and math.abs(g.Y - q.Y) < 4
end

-- landing height at the flag (also used as the vnav destination)
local function floorY(x, z) return groundY(x, z, 1024, 5) end

-- Each character's own landing spot, so a party doesn't stack on one point. Two numbers
-- from the character's name (different per character, the same every run) give its
-- angle and distance.
local spreadU1, spreadU2 = nil, nil
local function spreadSeed()
    if not spreadU1 then
        local ok, n = pcall(function() return Entity.Player.Name end)
        local s = (ok and n) or "?"
        local h1, h2 = 7, 13
        for i = 1, #s do
            local b = s:byte(i)
            h1, h2 = (h1 * 31 + b) % 1000003, (h2 * 37 + b * 7) % 999983
        end
        spreadU1, spreadU2 = h1 / 1000003, h2 / 999983
    end
    return spreadU1, spreadU2
end

-- A spot near (cx, cz) on the side we come from (fx, fz): this character's angle (up to
-- 60 degrees either side) and distance (60-100% of maxR), on ground at about the height
-- of the centre. If there's no such ground, half as far; then the centre itself.
-- refY: the centre's own height (a mark or a player): the floor is looked up from there,
-- not from the top (which would find e.g. a bridge deck above them).
local function landingSpot(cx, cz, fx, fz, maxR, refY)
    local cy = refY and groundY(cx, cz, refY + 5, 5) or floorY(cx, cz)
    maxR = maxR or SPREAD
    if maxR <= 0 or not cy then return cx, refY or cy, cz end
    local u1, u2 = spreadSeed()
    local base = (fx == cx and fz == cz) and 0 or math.atan(fz - cz, fx - cx)
    local ang = base + (u1 * 2 - 1) * math.rad(60)
    for _, f in ipairs({ 1, 0.5 }) do
        local r = maxR * (0.6 + 0.4 * u2) * f
        local x, z = cx + math.cos(ang) * r, cz + math.sin(ang) * r
        local y = groundY(x, z, cy + 8, 2)
        if y and math.abs(y - cy) < 6 then return x, y, z end
    end
    return cx, cy, cz
end

-- this leg's landing spot, seen from where we set off
local function setLanding(q)
    local x, y, z = landingSpot(target.x, target.z, q.X, q.Z)
    leg.land = { x = x, y = y, z = z }
    if x ~= target.x or z ~= target.z then
        log(string.format("landing spot %.0fy from the flag", dist(x, z, target.x, target.z)))
    end
end

-- Move to this leg's target. Never "/vnav flyflag" / "moveflag": those follow whatever
-- flag is on the map now, which may already be the next one.
local function goTarget(fly)
    local pl, l = Entity.Player, leg.land
    local x, z = l and l.x or target.x, l and l.z or target.z
    local y = (l and l.y) or floorY(target.x, target.z) or (pl and pl.Position.Y) or 0
    return moveTo(x, y, z, fly)
end

-- ----------------------- targeting -----------------------
-- Finds the hunt mark nearest the flag: a BattleNpc that is a NotoriousMonster of
-- TARGET_RANK, alive, hostile, targetable, within TARGET_RADIUS of the flag.
-- Anything else (players, other mobs, other ranks, a mark elsewhere) is ignored.
local trackId = nil       -- EntityId of the mark once found; followed even if it moves away from the flag
local function findMark()
    local best, bestD = nil, TARGET_RADIUS
    for idx = 0, Svc.Objects.Length - 1 do
        local e = Entity[idx]
        if e and string.find(tostring(e.Type), "BattleNpc", 1, true) then
            local pos = e.Position
            local dd = dist(pos.X, pos.Z, target.x, target.z)
            if trackId and e.EntityId == trackId then
                if e.CurrentHp > 0 then return e, dd end
            elseif dd < bestD and e.CurrentHp > 0 and e.IsTargetable and e.IsHostile then
                local rank = e.HuntRank
                if rank > 0 and (TARGET_RANK == nil or rank == TARGET_RANK) then best, bestD = e, dd end
            end
        end
    end
    if best then trackId = best.EntityId end
    return best, bestD
end

-- Targeting state. The game can drop a target that was set from far away, so we
-- keep re-applying it until it has stuck while we're within TARGET_CONFIRM yalms.
-- With AutoTarget off the mark is only identified (for the fight), not targeted.
local tgt = { done = false, errors = 0, lastSetId = nil, clears = 0 }
local function targetStep(arrived, mark, fromFlag)
    if tgt.done or tgt.errors >= 5 or not mark then return end
    local ok, err = pcall(function()
        local id, range = mark.EntityId, mark.DistanceTo
        local inRange = range <= TARGET_CONFIRM or (arrived and range <= TARGET_CONFIRM * 2)
        if not AUTO_TARGET then
            if inRange then
                tgt.done, tgt.id = true, id
                log(string.format("mark found: %s (rank %d) at %.0fy (not targeting)", mark.Name, mark.HuntRank, range))
            end
            return
        end
        local cur = Entity.Target
        if cur and cur.EntityId == id then
            if inRange or arrived then
                tgt.done, tgt.id = true, id
                log(string.format("target confirmed: %s (rank %d) at %.0fy", mark.Name, mark.HuntRank, range))
            end
            return
        end
        if tgt.lastSetId == id then
            tgt.clears = tgt.clears + 1
            if tgt.clears <= 3 then log(string.format("target didn't stick at %.0fy, setting again", range)) end
        else
            log(string.format("targeting %s (rank %d, %.0fy from flag, %.0fy from you)", mark.Name, mark.HuntRank, fromFlag, range))
        end
        mark:SetAsTarget()
        tgt.lastSetId = id
    end)
    if ok then
        tgt.errors = 0
    else
        tgt.errors = tgt.errors + 1
        if tgt.errors >= 5 then log("targeting keeps failing, giving up for this mark: " .. tostring(err)) end
    end
end

-- ----------------------- BossMod -----------------------
local bossmodOn = false      -- we turned BossMod on and haven't turned it off since
local moved = false          -- this run has sent movement commands
local function bossmod(on)
    if not AUTO_BOSSMOD then return end
    bossmodOn = on
    for _, cmd in ipairs(on and BOSSMOD_ON or BOSSMOD_OFF) do yield(cmd) end
end

-- SND calls this whenever the macro ends (finished, /snd stop, or an error): don't leave
-- BossMod fighting or vnav flying on their own. Runs that did nothing leave both alone.
-- (Older SND versions don't call it.)
function OnStop()
    if moved then pcall(function() IPC.vnavmesh.Stop() end) end
    if bossmodOn then for _, cmd in ipairs(BOSSMOD_OFF) do yield(cmd) end end
end

-- current position of the mark with this EntityId, or nil if it's dead or gone
local function markPos(id)
    local ok, pos = pcall(function()
        for idx = 0, Svc.Objects.Length - 1 do
            local e = Entity[idx]
            if e and e.EntityId == id then
                if e.CurrentHp <= 0 then return nil end
                local p = e.Position
                return { x = p.X, z = p.Z }
            end
        end
        return nil                                      -- despawned
    end)
    if ok then return pos end
    return nil
end

-- Fight: BossMod on, follow the mark until it dies (or zone change / timeout), BossMod off.
-- A new flag during the fight doesn't end it: the main loop goes there after the kill.
local function fight(id)
    if not id then return end
    bossmod(true)
    if AUTO_BOSSMOD then log("BossMod on") end
    local start, why, nextFlag = now(), "timeout", false
    while now() - start < FIGHT_TIMEOUT do
        yield("/wait 0.25")
        if Svc.ClientState.TerritoryType ~= target.zone then why = "left the zone" break end
        local pos = markPos(id)
        if not pos then why = "mark dead" break end
        fightPos = pos
        if pendingFlag() and not nextFlag then
            nextFlag = true
            if not leg.noted then leg.noted = true; log("next flag announced, finishing this fight first") end
        end
    end
    if why == "mark dead" then leg.killed = true end
    fightPos = nil
    bossmod(false)
    log((AUTO_BOSSMOD and "BossMod off" or "fight over") .. " (" .. why .. ")")
end

-- After the final movement command: keep working on the target until it sticks,
-- learn flying speed on arrival, then keep trying TARGET_WAIT more seconds if needed.
local ARRIVE_TOL = 20
local function finish(flightStart, d0, here)
    local arrivedAt = here and now() or nil              -- here: already where we need to be
    local l = leg.land
    local dest = l and { x = l.x, y = l.y, z = l.z }                                 -- where vnav is heading
                 or { x = target.x, y = floorY(target.x, target.z), z = target.z }
    local destC = { x = target.x, z = target.z }          -- what dest is beside (flag, later the mark)
    local lastSteer, repaths = -1e9, 0
    local lastSeen, inRangeSince = -1e9, nil             -- for "mark already gone" with a flag waiting
    yield(POLL)
    for i = 0, 3000 do                                   -- up to ~5 min
        if superseded() or legInterrupted() then return end
        local q = Entity.Player.Position

        -- one object-table scan every other poll, shared by targeting, steering and the gone check
        local mark, fromFlag = nil, nil
        if i % 2 == 0 then
            local okM, m, ff = pcall(findMark)
            if okM and m then mark, fromFlag, lastSeen = m, ff, now() end
            targetStep(arrivedAt ~= nil, mark, fromFlag)

            -- A next flag is waiting and we're at the current flag, but its mark isn't
            -- there (already killed): don't land and wait, move on now.
            if dist(q.X, q.Z, target.x, target.z) <= VISIBLE_RANGE then
                inRangeSince = inRangeSince or now()
                if queued and now() - math.max(lastSeen, inRangeSince) > 2 then
                    log("current mark isn't here any more, moving on to the next flag")
                    leg.killed, leg.notFound = true, true
                    return
                end
            else
                inRangeSince = nil
            end
        end

        -- Steer to the mark: once it has loaded in, its exact position beats the
        -- conductor's flag. Re-path when it's SteerDistance or more from where we're
        -- heading (flag was off, or the mob wandered / got pulled). The current path
        -- keeps running while vnav plans the new one.
        if STEER and mark and not arrivedAt and now() - lastSteer > 1
           and not IPC.vnavmesh.PathfindInProgress() then
            local m = mark.Position
            if dist(m.X, m.Z, destC.x, destC.z) >= STEER_DIST and dist(q.X, q.Z, m.X, m.Z) > 8 then
                local fly = Svc.Condition[Mounted] and Player.CanFly
                local sx, sy, sz = landingSpot(m.X, m.Z, q.X, q.Z, nil, m.Y)
                local okP, started = pcall(function() return IPC.vnavmesh.PathfindAndMoveTo(Vector3(sx, sy or m.Y, sz), fly) end)
                lastSteer = now()
                if okP and started ~= false then
                    log(string.format("mark is %.0fy from %s, heading to it", dist(m.X, m.Z, destC.x, destC.z),
                        (destC.x == target.x and destC.z == target.z) and "the flag" or "its last position"))
                    dest, destC = { x = sx, y = sy or m.Y, z = sz }, { x = m.X, z = m.Z }
                end
            end
        end

        if not arrivedAt and not IPC.vnavmesh.IsRunning() and not IPC.vnavmesh.PathfindInProgress() then
            local off = dist(q.X, q.Z, dest.x, dest.z)
            if off > ARRIVE_TOL and repaths < 2 then
                -- vnav stopped well short (failed path, stuck, user input): try again
                repaths = repaths + 1
                log(string.format("vnav stopped %.0fy short, re-pathing (%d/2)", off, repaths))
                moveTo(dest.x, dest.y or q.Y, dest.z, Svc.Condition[Mounted] and Player.CanFly)
            else
                arrivedAt = now()
                local secs = flightStart and (arrivedAt - flightStart) or 0
                if LEARN and flightStart and off < 15 and secs > 3 and repaths == 0 then
                    local s = d0 / secs
                    FLY_SPEED, flyN = blend(FLY_SPEED, flyN, s), flyN + 1
                    saveLearned()
                    log(string.format("flew %.0fy in %.1fs = %.1f y/s (avg %.1f)", d0, secs, s, FLY_SPEED))
                end
            end
        end
        if arrivedAt and (tgt.done or tgt.errors >= 5 or now() - arrivedAt > TARGET_WAIT) then
            if tgt.done then
                fight(tgt.id)
            elseif tgt.errors < 5 then
                log(tgt.lastSetId and "target never stuck" or "no hunt mark found near the flag")
                if not tgt.lastSetId then leg.killed, leg.notFound = true, true end
            end
            return
        end
        yield(POLL)
    end
end

-- ----------------------- route choice: fly directly, or teleport within the map first? -----------------------
-- Estimated flight time from a point to the flag, including height: the ground along
-- the straight line is sampled, the route climbs at most ClimbSlope (anything steeper,
-- like a cliff right next to the start, is climbed at ClimbSpeed) and may dive freely
-- to the landing spot. Riding (no flying) just uses horizontal distance.
local COST_STEP = 20
local function routeTimeTo(sx, sy, sz, tx, flagY, tz, label)
    local speed = Player.CanFly and FLY_SPEED or RIDE_SPEED
    local h = dist(sx, sz, tx, tz)
    if not Player.CanFly or not flagY then return h / speed, 0 end
    local n = math.max(1, math.ceil(h / COST_STEP))
    local step = h / n
    -- ground along the line, looked up from at most ROUTE_CAP above the higher end
    local top = math.max(sy, flagY) + ROUTE_CAP
    local g = {}
    for i = 1, n - 1 do
        local f = i / n
        g[i] = groundY(sx + (tx - sx) * f, sz + (tz - sz) * f, top, 8)
    end
    -- no ground found (water, gaps in the mesh): fill in from the nearest samples
    -- either side instead of treating it as a pit
    local known = { [0] = sy - CLEARANCE, [n] = flagY - CLEARANCE }
    for i = 1, n - 1 do known[i] = g[i] end
    for i = 1, n - 1 do
        if not g[i] then
            local a, b = i - 1, i + 1
            while not known[a] do a = a - 1 end
            while not known[b] do b = b + 1 end
            g[i] = known[a] + (known[b] - known[a]) * (i - a) / (b - a)
        end
    end
    -- median of 3: a single odd sample (a pole, a gap) doesn't make a mountain or a pit
    local alt = { [0] = sy }
    for i = 1, n - 1 do
        local a, b, c = g[i - 1] or g[i], g[i], g[i + 1] or g[i]
        if b then
            a, c = a or b, c or b
            local m = math.max(math.min(a, b), math.min(math.max(a, b), c))
            alt[i] = m + CLEARANCE
        else
            alt[i] = -1e9
        end
    end
    alt[n] = flagY
    if label and DEBUG then
        local lo, hi, miss = math.huge, -math.huge, 0
        for i = 1, n - 1 do
            if known[i] then lo, hi = math.min(lo, known[i]), math.max(hi, known[i]) else miss = miss + 1 end
        end
        log(string.format("  ground %s: start Y=%.0f, flag Y=%.0f, along the way %s (%d samples, %d missing)",
            label, sy, flagY, lo <= hi and string.format("%.0f..%.0f", lo, hi) or "n/a", n - 1, miss))
    end
    for i = n - 1, 1, -1 do alt[i] = math.max(alt[i], alt[i + 1] - CLIMB_SLOPE * step) end
    local t, climb = 0, 0
    for i = 0, n - 1 do
        local dy = alt[i + 1] - alt[i]
        local maxUp = CLIMB_SLOPE * step
        if dy > maxUp then
            t = t + math.sqrt(step * step + maxUp * maxUp) / speed + (dy - maxUp) / CLIMB_SPEED
        else
            t = t + math.sqrt(step * step + dy * dy) / speed
        end
        if dy > 0 then climb = climb + dy end
    end
    return t, climb
end


-- attuned aetherytes, 0-based list; falls back to ipairs if indexing doesn't work
local function aetherytes()
    local list = {}
    local ok = pcall(function()
        local al = Svc.AetheryteList
        for i = 0, al.Length - 1 do
            local a = al[i]
            if a then list[#list + 1] = a end
        end
    end)
    if not ok or #list == 0 then
        list = {}
        pcall(function() for _, a in ipairs(Svc.AetheryteList) do list[#list + 1] = a end end)
    end
    return list
end

local function aetheryteName(a)
    local ok, n = pcall(function()
        local s = a.AetheryteData.Value.PlaceName.Value.Name
        local okT, t = pcall(function() return s:ExtractText() end)
        if okT and t then return t end
        return tostring(s)
    end)
    return ok and n or ("#" .. tostring(a.AetheryteId))
end


-- The fastest teleport toward (tx, flagY, tz) in `zone`, if it beats `directTime` by at least
-- TeleportMargin seconds. quiet: only log the outcome when it's a teleport.
local function pickTeleport(zone, tx, flagY, tz, directTime, quiet)
    local bestTime, bestAeth, bestName = math.huge, nil, nil
    for _, a in ipairs(aetherytes()) do
        if a.TerritoryId == zone and a.SubIndex == 0 then
            local name = aetheryteName(a)
            if AETH_BLACKLIST[name:lower()] then
                if not quiet then log("skipping blacklisted aetheryte " .. name) end
            else
                local ok, pos = pcall(function() return Instances.Telepo:GetAetherytePosition(a.AetheryteId) end)
                if ok and pos then
                    local ay = pos.Y
                    if ay == 0 then                          -- no height in the game data: use the ground there
                        ay = groundY(pos.X, pos.Z, 1024, 8) or ay
                    end
                    local ft, climb = routeTimeTo(pos.X, ay, pos.Z, tx, flagY, tz)
                    local t = TELEPORT_TIME + ft
                    if not quiet then
                        log(string.format("  via %s: %.0fs (%.0fy away, climb %.0fy)", name, t, dist(pos.X, pos.Z, tx, tz), climb))
                    end
                    if t < bestTime then bestTime, bestAeth, bestName = t, a, name end
                end
            end
        end
    end
    -- teleport only if it beats flying directly by at least TeleportMargin seconds
    if bestAeth and bestTime + TP_MARGIN > directTime then
        if not quiet then
            local saved = directTime - bestTime
            if saved > 0 then
                log(string.format("teleport to %s saves only %.1fs (< %.0fs margin)", bestName, saved, TP_MARGIN))
            else
                log(string.format("teleport to %s would be %.1fs slower", bestName, -saved))
            end
        end
        return nil
    end
    return bestAeth, bestName, bestTime
end

-- Teleport to an aetheryte on this map: stop, let the character settle, cast (retry once),
-- wait out the loading screen and the navmesh. Learns the teleport time. True if it went.
local function teleportTo(bestAeth)
    -- Teleport is refused while moving, casting or still in an animation lock, so stop
    -- vnav and let the character settle first; then allow ~1.5 s for the cast to start
    -- and retry once before giving up.
    waitNoPathfind()
    IPC.vnavmesh.Stop()
    local s0 = Entity.Player and Entity.Player.Position
    for _ = 1, 15 do
        yield(POLL)
        local s1 = Entity.Player and Entity.Player.Position
        if not (s0 and s1) or math.abs(s1.X - s0.X) + math.abs(s1.Y - s0.Y) + math.abs(s1.Z - s0.Z) < 0.1 then break end
        s0 = s1
    end
    local tpStart = now()
    local cast, loading = false, false
    for attempt = 1, 2 do
        pcall(function() Actions.Teleport(bestAeth.AetheryteId) end)
        for _ = 1, 15 do
            if Svc.Condition[Casting] or Svc.Condition[BetweenAreas] then cast = true break end
            yield(POLL)
        end
        if cast then break end
        log(string.format("teleport didn't start (try %d; combat=%s, mounted=%s, casting=%s)", attempt,
            tostring(Svc.Condition[InCombat]), tostring(Svc.Condition[Mounted]), tostring(Svc.Condition[Casting])))
    end
    if cast then
        while Svc.Condition[Casting] do yield(POLL) end
        loading = Svc.Condition[BetweenAreas]
        for _ = 1, 20 do
            if loading then break end
            yield(POLL)
            loading = Svc.Condition[BetweenAreas]
        end
        while Svc.Condition[BetweenAreas] or not Player.Available do yield(POLL) end
        local navStart = now()
        while not navmeshMatchesHere() do
            if now() - navStart > NAV_CHECK_TIMEOUT and IPC.vnavmesh.IsReady() then break end
            yield(POLL)
        end
        if loading then
            local s = now() - tpStart
            TELEPORT_TIME, teleN = blend(TELEPORT_TIME, teleN, s), teleN + 1
            saveLearned()
            log(string.format("teleport took %.1fs (avg %.1fs)", s, TELEPORT_TIME))
        else
            log("teleport cast interrupted, flying from here")
        end
    else
        log("teleport didn't start, flying from here")
    end
    return cast and loading
end

-- One leg: get from wherever we are to `target`, target the mark, fight it.
-- Every `return` inside ends the leg; the main loop below decides what's next.
local function handle()
    moved = true
    if AUTO_BOSSMOD then
        for _, cmd in ipairs(BOSSMOD_OFF) do yield(cmd) end   -- never fight trash on the way
    end

    -- ----------------------- 1. wait until on the flag's map -----------------------
    local waitStart = now()
    leg.waitingForZone = true
    while Svc.ClientState.TerritoryType ~= target.zone
          or Svc.Condition[BetweenAreas] or not Player.Available do
        if superseded() then return end
        if now() - waitStart > ZONE_WAIT then
            log("gave up waiting to arrive in the flag's zone")
            return
        end
        yield(POLL)
    end
    leg.waitingForZone, leg.reached = false, true

    -- ----------------------- 2. navmesh loaded (and really this zone's) -----------------------
    local navStart = now()
    while not navmeshMatchesHere() do
        if superseded() then return end
        if now() - navStart > NAV_CHECK_TIMEOUT and IPC.vnavmesh.IsReady() then
            log("couldn't confirm the navmesh matches this spot, continuing anyway")
            break
        end
        yield(POLL)
    end
    if now() - navStart > 0.5 then log(string.format("navmesh ready after %.1fs", now() - navStart)) end

    -- ----------------------- 3. in combat: run on foot until it drops -----------------------
    if Svc.Condition[InCombat] then
        log("in combat, running on foot")
        waitNoPathfind()
        goTarget(false)
        local n3 = 0
        while Svc.Condition[InCombat] do
            if superseded() or legInterrupted() then return end
            n3 = n3 + 1
            if n3 % 5 == 0 then                              -- in combat with the mark itself?
                local okM, m = pcall(findMark)
                if okM and m and m.DistanceTo <= TARGET_CONFIRM * 2 then
                    log("the mark is right here, engaging")
                    finish(nil, 0)
                    return
                end
            end
            yield(POLL)
        end
        waitNoPathfind()
        IPC.vnavmesh.Stop()
    end

    local p = Entity.Player.Position
    local d = dist(p.X, p.Z, target.x, target.z)

    -- ----------------------- flag right next to us: don't move -----------------------
    -- Close enough that a mark at the flag would be visible. If there is one, fight it (from
    -- here when it's close and we're on the ground; otherwise go to a spot beside it). If
    -- there isn't, there's nothing to go to. Scan for a moment first: objects can still be
    -- loading right after arriving (longer if we've just come from another zone).
    if d <= VISIBLE_RANGE then
        waitNoPathfind()
        if IPC.vnavmesh.IsRunning() then IPC.vnavmesh.Stop() end    -- e.g. still flying from the last leg
        local mark = nil
        local scans = (leg.startZone ~= target.zone) and 30 or 15
        for _ = 1, scans do
            if superseded() or legInterrupted() then return end
            local okM, m = pcall(findMark)
            if okM and m then mark = m break end
            yield(POLL)
        end
        if not mark then
            log(string.format("flag is %.0fy away and there's no hunt mark near it, staying put", d))
            leg.killed, leg.notFound = true, true
            return
        end
        local okD, md = pcall(function() return mark.DistanceTo end)
        md = okD and md or math.huge
        if md <= 30 and not Svc.Condition[Flying] then
            log(string.format("flag is %.0fy away and the mark is here (%.0fy): engaging without moving", d, md))
            finish(nil, 0, true)
        else
            local m = mark.Position
            local x, y, z = landingSpot(m.X, m.Z, p.X, p.Z, nil, m.Y)
            leg.land = { x = x, y = y, z = z }
            log(string.format("flag is %.0fy away, the mark is %.0fy away: going next to it", d, md))
            goTarget(Svc.Condition[Mounted] and Player.CanFly)
            finish(nil, 0)
        end
        return
    end

    -- ----------------------- short hop: just walk -----------------------
    local fy = floorY(target.x, target.z)
    if d < WALK_ONLY and (fy == nil or math.abs(fy - p.Y) < 10) then
        log(string.format("%.0fy away, walking", d))
        setLanding(p)
        waitNoPathfind()
        goTarget(false)
        finish(nil, 0)
        return
    end

    -- ----------------------- 4. fly from here, or teleport within this map first? -----------------------
    local flagY = floorY(target.x, target.z)
    local directTime, directClimb = routeTimeTo(p.X, p.Y, p.Z, target.x, flagY, target.z, "direct")
    local bestAeth, bestName, bestTime = pickTeleport(target.zone, target.x, flagY, target.z, directTime)
    log(string.format("direct %.0fs (%.0fy away, climb %.0fy) -> %s", directTime, d, directClimb,
        bestAeth and string.format("teleport to %s (%.0fs)", bestName, bestTime) or "fly directly"))

    if bestAeth then
        teleportTo(bestAeth)
        if superseded() or legInterrupted() then return end
    end

    -- ----------------------- 5. mount -----------------------
    local function mount()
        if Svc.Condition[Mounted] then return true end
        for i = 0, 29 do
            if Svc.Condition[Mounted] then return true end
            if (i == 0 or i == 12) and not Svc.Condition[Casting] then  -- retry once if the first press was eaten
                if MOUNT == "Mount Roulette" then yield('/gaction "Mount Roulette"')
                else yield('/mount "' .. MOUNT .. '"') end
            end
            yield(POLL)
        end
        return Svc.Condition[Mounted]
    end
    local mounted = mount()

    -- ----------------------- 6. go -----------------------
    waitNoPathfind()
    p = Entity.Player.Position
    d = dist(p.X, p.Z, target.x, target.z)
    setLanding(p)

    if not (mounted and Player.CanFly) then
        log(mounted and "can't fly here, riding" or "couldn't mount, running")
        goTarget(false)
        finish(nil, 0)
        return
    end

    local flightStart = now()
    local d0 = leg.land and dist(p.X, p.Z, leg.land.x, leg.land.z) or d   -- flown to the landing spot

    if d <= NAV_RANGE then
        log(string.format("%.0fy, vnav plans the whole flight", d))
        goTarget(true)
    else
        -- long flight: fly a straight line now, let vnav plan only the last stretch
        local okList, wp = pcall(function() return ListV3() end)
        local okVec = Vector3 ~= nil and pcall(function() return Vector3(0, 0, 0) end)
        if not ListV3 or not okList or not wp or not okVec then
            log("couldn't build a waypoint list, falling back to vnav")
            goTarget(true)
        else
            local dx, dz = (target.x - p.X) / d, (target.z - p.Z) / d
            local endS = math.max(d - 50, d * 0.5)               -- straight line ends 50y short of the flag

            -- Altitude profile that follows the terrain instead of climbing over the
            -- highest point right away. Ground height every PROFILE_STEP yalms, then:
            --  * backward pass: start climbing CLIMB_SLOPE early enough to clear each rise
            --  * forward pass:  after a rise, descend no steeper than DESCENT_SLOPE
            -- Walls and buildings aren't in the navmesh; stuck detection handles those.
            local STEP = PROFILE_STEP
            local n = math.max(1, math.floor(endS / STEP))
            local alt = {}
            local fy = floorY(target.x, target.z) or p.Y
            local top = math.max(p.Y, fy) + PROFILE_CAP
            local gs = {}
            for i = 0, n do
                local s = i * STEP
                gs[i] = groundY(p.X + dx * s, p.Z + dz * s, top, 8)
            end
            gs[0] = gs[0] or p.Y
            for i = 0, n do
                if not gs[i] then                                 -- no ground found: fill in from neighbours
                    local a, b = i - 1, i + 1
                    while not gs[a] do a = a - 1 end
                    while b <= n and not gs[b] do b = b + 1 end
                    gs[i] = (b <= n) and (gs[a] + (gs[b] - gs[a]) * (i - a) / (b - a)) or gs[a]
                end
                alt[i] = gs[i] + CLEARANCE
            end
            alt[0] = math.max(alt[0], p.Y)
            for i = n - 1, 0, -1 do alt[i] = math.max(alt[i], alt[i + 1] - CLIMB_SLOPE * STEP) end
            for i = 1, n do alt[i] = math.max(alt[i], alt[i - 1] - DESCENT_SLOPE * STEP) end

            local extra = 0                                       -- added after each stuck retry
            local function altAt(s)
                local i = math.max(0, math.min(n, math.floor(s / STEP + 0.5)))
                return alt[i] + extra
            end
            local function along(x, z) return (x - p.X) * dx + (z - p.Z) * dz end

            -- waypoints every WAYPOINT_EVERY yalms along the profile, from just ahead of us to the end
            local function sendPath(q, climbUpFirst)
                local list = ListV3()
                local s0 = along(q.X, q.Z)
                if climbUpFirst then list:Add(Vector3(q.X, math.max(q.Y + CLIMB_RETRY, altAt(s0)), q.Z)) end
                local s = s0 + 30
                while s < endS do
                    list:Add(Vector3(p.X + dx * s, altAt(s), p.Z + dz * s))
                    s = s + WAYPOINT_EVERY
                end
                list:Add(Vector3(p.X + dx * endS, altAt(endS), p.Z + dz * endS))
                IPC.vnavmesh.MoveTo(list, true)
            end

            sendPath(p, false)
            local peak = -1e9
            for i = 0, n do peak = math.max(peak, alt[i]) end
            log(string.format("%.0fy, terrain-following flight (start Y=%.0f, peak Y=%.0f)", d, p.Y, peak))

            -- Background plan: right away, ask vnav to plan the whole route (plan only, it
            -- doesn't move us). We keep flying the straight line meanwhile. vnav runs one
            -- query at a time and SND can't cancel one, so while it's pending we never start
            -- another query (it would only finish after this one): we keep waiting for it.
            -- When it's ready we switch onto it only if that helps: right away if the
            -- straight line is in trouble or the route is close by and ahead of us;
            -- otherwise it's kept in reserve for the first wall, or for the hand-over.
            local gx, gz, flagFloorY = leg.land.x, leg.land.z, leg.land.y   -- the landing spot
            local plan = { state = "none", start = now() }      -- none | pending | ready | joined | failed
            if PLAN_AHEAD and flagFloorY then
                local okT, task = pcall(function()
                    return IPC.vnavmesh.Pathfind(Vector3(p.X, p.Y, p.Z), Vector3(gx, flagFloorY, gz), true)
                end)
                if okT and task then
                    plan.task, plan.state = task, "pending"
                    log("planning the full route in the background")
                end
            end
            local traveled = 0                                  -- along our line since the start

            -- read a List<Vector3> from vnav into a Lua table (three ways, in case one
            -- doesn't work through SND's Lua bridge; all 0-based)
            local readPoints = readPathPoints

            local function d3(a, b) return math.sqrt((a.x - b.x)^2 + (a.y - b.y)^2 + (a.z - b.z)^2) end

            -- Where would we join the route? The closest point to us, searched only in the
            -- first part of it (path length up to JOIN_SLACK x how far we've come + 150y) so a
            -- detour that loops back past us on the other side of a wall isn't skipped. Then
            -- merge forward: aim at a point further along the route (at least 20y, or as far
            -- as we are from it) so we turn in at a shallow angle instead of hopping sideways.
            -- mode: nil (closest point), "blocked" (we're stuck: not past the obstacle) or
            -- "forward" (not behind us). If no point qualifies, the closest one.
            -- limit: how much of the route to search (default: the background-plan limit).
            local planJoin
            function planJoin(pts, mode, limit)
                local q = Entity.Player.Position
                local me = { x = q.X, y = q.Y, z = q.Z }
                limit = limit or (traveled * JOIN_SLACK + 150)
                local meAlong = along(me.x, me.z)
                local bestD, bestJ, bestC = math.huge, 1, pts[1]
                local cum = 0
                for j = 1, math.max(1, #pts - 1) do
                    local a, b = pts[j], pts[j + 1] or pts[j]
                    local vx, vy, vz = b.x - a.x, b.y - a.y, b.z - a.z
                    local len2 = vx * vx + vy * vy + vz * vz
                    local t = 0
                    if len2 > 0 then
                        t = ((me.x - a.x) * vx + (me.y - a.y) * vy + (me.z - a.z) * vz) / len2
                        t = math.max(0, math.min(1, t))
                    end
                    local c = { x = a.x + vx * t, y = a.y + vy * t, z = a.z + vz * t }
                    local dd = d3(me, c)
                    -- when we're stuck, a route point further along our line than us is most
                    -- likely on the other side of whatever stopped us: don't aim straight at it
                    local ca = along(c.x, c.z)
                    local acceptable = (mode ~= "blocked" or ca <= meAlong + 20)
                        and (mode ~= "forward" or ca >= meAlong - 10)
                    if acceptable and dd <= bestD then bestD, bestJ, bestC = dd, j, c end
                    cum = cum + math.sqrt(len2)
                    if cum > limit then break end
                end
                if bestD == math.huge then return planJoin(pts, nil, limit) end
                -- merge point: when we're already close to the route, aim a bit further along the
                -- same segment (never past its end: the route may turn there to get around
                -- something) so we turn in at a shallow angle; when we're further off, go
                -- straight to the closest point.
                local merge, from = bestC, bestJ + 1
                local nxt = pts[bestJ + 1]
                if nxt and bestD < JOIN_NEAR then
                    local segLeft = d3(bestC, nxt)
                    local lead = math.min(math.max(20, bestD), segLeft - 1)
                    if lead > 1 then
                        local f = lead / segLeft
                        merge = { x = bestC.x + (nxt.x - bestC.x) * f, y = bestC.y + (nxt.y - bestC.y) * f,
                                  z = bestC.z + (nxt.z - bestC.z) * f }
                    else
                        merge = nil
                    end
                elseif nxt and d3(bestC, nxt) < 3 then
                    merge = nil
                end
                return {
                    dist = bestD, skipped = bestJ,
                    ahead = along(bestC.x, bestC.z) >= meAlong - 5,
                    merge = merge, from = from,         -- send: merge (if any), then pts[from..]
                }
            end

            local function sendJoin(j, pts)
                local list, added = ListV3(), 0
                -- a straight jump to the route (MoveTo has no collision avoidance): if the ground
                -- along it is higher than the jump, go over it
                local first = j.merge or pts[j.from]
                local q = Entity.Player.Position
                local jl = first and dist(q.X, q.Z, first.x, first.z) or 0
                if jl > 30 then
                    local top, high = math.max(q.Y, first.y) + ROUTE_CAP, nil
                    for s = 15, jl - 10, 15 do
                        local f = s / jl
                        local gy = groundY(q.X + (first.x - q.X) * f, q.Z + (first.z - q.Z) * f, top, 5)
                        if gy and gy > q.Y + (first.y - q.Y) * f - CLEARANCE / 2 then high = math.max(high or gy, gy) end
                    end
                    if high then
                        local cy = high + CLEARANCE
                        list:Add(Vector3(q.X, cy, q.Z))
                        list:Add(Vector3(first.x, math.max(cy, first.y), first.z))
                        log(string.format("going over Y=%.0f to reach the route", high))
                    end
                end
                if j.merge then list:Add(Vector3(j.merge.x, j.merge.y, j.merge.z)); added = added + 1 end
                for k = j.from, #pts do list:Add(Vector3(pts[k].x, pts[k].y, pts[k].z)); added = added + 1 end
                if added == 0 then list:Add(Vector3(pts[#pts].x, pts[#pts].y, pts[#pts].z)) end
                waitNoPathfind()
                IPC.vnavmesh.MoveTo(list, true)
            end

            -- join if forced (straight line in trouble) or if it's close by and ahead of us
            local function tryJoin(force, mode)
                if plan.state ~= "ready" then return false end
                local j = planJoin(plan.pts, mode)
                local pts = plan.pts
                if plan.partial and j.from >= #pts and not j.merge and not j.ahead then
                    plan.state = "unused"
                    log("planned route is partial and ends behind you, not using it")
                    return false
                end
                if force or (j.dist < JOIN_NEAR and j.ahead) then
                    sendJoin(j, pts)
                    plan.state = "joined"
                    log(string.format("switched onto the planned route %.0fy from you (skipped %d of %d waypoints%s)",
                        j.dist, j.skipped, #pts, plan.partial and ", route is partial" or ""))
                    return true
                end
                if not plan.reserveLogged then
                    plan.reserveLogged = true
                    log(string.format("planned route is %.0fy %s; staying on the straight line, keeping it in reserve",
                        j.dist, j.ahead and "away" or "away and behind"))
                end
                return false
            end

            -- check the background plan; when it's done, read it (it isn't joined here)
            local function pollPlan()
                if plan.state ~= "pending" then return end
                local okC, done = pcall(function() return plan.task.IsCompleted end)
                if not okC then plan.state = "failed"; log("background plan: lost track of it") return end
                if not done then
                    if now() - plan.start > PLAN_MAX and not plan.slowLogged then
                        plan.slowLogged = true
                        log(string.format("background plan still running after %.0fs, still waiting for it", PLAN_MAX))
                    end
                    return
                end
                local okR, path = pcall(function() return plan.task.Result end)
                local okN, cnt = pcall(function() return path.Count end)
                if not okR or not okN or not cnt or cnt == 0 then
                    plan.state = "failed"
                    log("background plan failed (no route found)")
                    return
                end
                local pts, how = readPoints(path)
                if not pts then plan.state = "failed"; log("background plan: couldn't read the route") return end
                -- vnav appends the destination even when its search gave up early: the last
                -- segment then cuts straight through terrain. If the ground along a long last
                -- segment is above it, drop it; finish() re-paths from there.
                if #pts >= 2 and d3(pts[#pts], pts[#pts - 1]) > PARTIAL_SEG then
                    local a, b = pts[#pts - 1], pts[#pts]
                    local len = d3(a, b)
                    local top = math.max(a.y, b.y) + ROUTE_CAP
                    for s = 20, len - 20, 20 do
                        local f = s / len
                        local gy = groundY(a.x + (b.x - a.x) * f, a.z + (b.z - a.z) * f, top, 5)
                        if gy and gy > a.y + (b.y - a.y) * f + 3 then
                            plan.partial = true
                            pts[#pts] = nil
                            break
                        end
                    end
                end
                if plan.partial and #pts < 2 then
                    plan.state = "failed"
                    log("background plan only reached a straight line through terrain, not using it")
                    return
                end
                plan.pts, plan.state = pts, "ready"
                log(string.format("planned route ready after %.1fs (%d waypoints, read via %s)%s",
                    now() - plan.start, #pts, how, plan.partial and ", partial: ends short of the flag" or ""))
            end

            -- Stuck detection over a short sliding window:
            --  * below the profile (climbing): stuck if we're barely moving at all
            --  * on the profile: stuck if progress toward the flag < STUCK_RATIO of flying speed
            -- On stuck: switch onto the planned route if we have it; otherwise climb
            -- CLIMB_RETRY right here, raise the rest of the profile by the same amount, and
            -- continue. After MAX_RETRIES: wait for the plan if it's still coming, otherwise
            -- hand over to vnav pathfinding.
            local hist, retries, climbing, gaveUp = {}, 0, false, false
            local graceUntil = now() + STUCK_GRACE
            local directSent = false
            while true do
                yield(POLL)
                if superseded() or legInterrupted() then return end
                pollPlan()
                if tryJoin(gaveUp, gaveUp and "blocked" or nil) then break end
                local state = plan.state
                local t, q = now(), Entity.Player.Position
                traveled = math.max(traveled, along(q.X, q.Z))
                local r = dist(q.X, q.Z, target.x, target.z)
                local idle = not IPC.vnavmesh.IsRunning() and not IPC.vnavmesh.PathfindInProgress()

                if state == "pending" then
                    if r < 40 and (idle or r < 10) then break end   -- made it without the plan
                    if now() - plan.start > math.max(90, PLAN_MAX * 3) and (idle or gaveUp) then
                        plan.state = "failed"
                        log("giving up on the background plan")
                        break
                    end
                    if idle and not directSent then
                        -- straight line done (or stopped) while the plan is still coming: head
                        -- for the flag directly (no query) and keep waiting for the plan
                        directSent = true
                        local list = ListV3()
                        list:Add(Vector3(gx, flagFloorY or q.Y, gz))
                        IPC.vnavmesh.MoveTo(list, true)
                        log("straight line done, heading for the flag while the route is planned")
                    end
                elseif state == "ready" then
                    -- straight line done: use the route we have. Close enough that the old way
                    -- would hand over to vnav: use it if it's near (no new query), otherwise
                    -- plan afresh from here and keep it as the fallback.
                    if idle then tryJoin(true, "forward") break end
                    if r <= NAV_RANGE then
                        local j = planJoin(plan.pts, "forward")
                        if j.dist <= JOIN_FAR then tryJoin(true, "forward")
                        else
                            plan.state = "reserve"
                            log(string.format("planned route is %.0fy away here, planning afresh (keeping it as a fallback)", j.dist))
                        end
                        break
                    end
                else                                            -- none / failed / unused
                    if r <= NAV_RANGE or idle or gaveUp then break end
                end

                -- keep flying straight, keep recovering from walls
                if not gaveUp and not idle then
                    local nowClimbing = q.Y < altAt(along(q.X, q.Z)) - 8
                    if nowClimbing ~= climbing then              -- switching between climbing and cruising:
                        climbing, hist = nowClimbing, {}          -- restart the window and allow for the turn
                        graceUntil = math.max(graceUntil, t + STUCK_GRACE)
                    end

                    hist[#hist + 1] = { t = t, x = q.X, y = q.Y, z = q.Z, r = r }
                    while #hist > 1 and t - hist[1].t > STUCK_WINDOW do table.remove(hist, 1) end
                    local o = hist[1]
                    if t >= graceUntil and t - o.t >= STUCK_WINDOW * 0.8 then
                        local span = t - o.t
                        local stuck
                        if climbing then
                            local moved = math.sqrt((q.X - o.x)^2 + (q.Y - o.y)^2 + (q.Z - o.z)^2)
                            stuck = moved < 1.5 * span
                        else
                            stuck = (o.r - r) < STUCK_RATIO * FLY_SPEED * span
                        end
                        if stuck then
                            if plan.state == "ready" then
                                log("stuck, switching onto the planned route")
                                tryJoin(true, "blocked")
                                break
                            elseif retries >= MAX_RETRIES then
                                gaveUp = true
                                log(plan.state == "pending" and "still stuck, waiting for the planned route" or "still stuck, handing over to vnav")
                            else
                                retries = retries + 1
                                extra = extra + CLIMB_RETRY
                                log(string.format("stuck at Y=%.0f, climbing %dy and raising the route (%d/%d)", q.Y, CLIMB_RETRY, retries, MAX_RETRIES))
                                if along(q.X, q.Z) >= endS - 5 then
                                    local list, cy = ListV3(), q.Y + CLIMB_RETRY
                                    list:Add(Vector3(q.X, cy, q.Z))
                                    list:Add(Vector3(gx, cy, gz))
                                    list:Add(Vector3(gx, flagFloorY or q.Y, gz))
                                    IPC.vnavmesh.MoveTo(list, true)
                                else
                                    sendPath(q, true)
                                end
                                hist, graceUntil = {}, now() + STUCK_GRACE
                            end
                        end
                    end
                end
            end

            local nearFlag = dist(Entity.Player.Position.X, Entity.Player.Position.Z, target.x, target.z) < 40
            local headingIn = directSent and (IPC.vnavmesh.IsRunning() or IPC.vnavmesh.PathfindInProgress())
            if plan.state ~= "joined" and plan.state ~= "pending" and not nearFlag and not headingIn then
                -- No usable background plan: hand over the old way. Plan from a point
                -- PLAN_LEAD seconds ahead on our line, keep flying straight while it plans,
                -- then switch to the finished path; if that fails too, a plain vnav path.
                local q = Entity.Player.Position
                local speed = FLY_SPEED * 1.4                  -- effective -> rough raw speed
                if #hist >= 2 then
                    local o, nh = hist[1], hist[#hist]
                    if nh.t > o.t then speed = math.max(5, dist(o.x, o.z, nh.x, nh.z) / (nh.t - o.t)) end
                end
                local rq = dist(q.X, q.Z, target.x, target.z)
                local lead = gaveUp and 0 or math.min(speed * PLAN_LEAD, math.max(0, rq - 50))
                local hx, hz = (target.x - q.X) / math.max(rq, 1), (target.z - q.Z) / math.max(rq, 1)
                local from = Vector3(q.X + hx * lead, q.Y, q.Z + hz * lead)
                local floor = flagFloorY and Vector3(gx, flagFloorY, gz) or nil

                local switched, why = false, "no flag floor point"
                local okT, task = false, nil
                if floor then
                    okT, task = pcall(function() return IPC.vnavmesh.Pathfind(from, floor, true) end)
                    why = okT and "no task" or ("error: " .. tostring(task))
                end
                if okT and task then
                    local t0 = now()
                    why = "timed out"
                    -- vnav can't cancel a query, so a new one would only run after this one:
                    -- wait for it (we keep flying meanwhile)
                    for _ = 1, 450 do                            -- up to ~45 s
                        if superseded() or legInterrupted() then return end
                        local okC, done = pcall(function() return task.IsCompleted end)
                        if not okC then why = "lost track of it" break end
                        if done then
                            local okR, path = pcall(function() return task.Result end)
                            local okN, cnt = pcall(function() return path.Count end)
                            if not okR then why = "error: " .. tostring(path)
                            elseif not okN or not cnt or cnt == 0 then why = "no route found"
                            else
                                -- we kept flying while it planned: join it where we are now,
                                -- not at its start (vnav never skips waypoints)
                                local pts = readPoints(path)
                                waitNoPathfind()                 -- a pending SimpleMove would override it
                                local note = ""
                                if pts then
                                    local j = planJoin(pts, "forward", math.huge)
                                    sendJoin(j, pts)
                                    note = string.format(", joined %.0fy from you, skipped %d of %d", j.dist, j.skipped, #pts)
                                else
                                    IPC.vnavmesh.MoveTo(path, true)
                                end
                                switched = true
                                log(string.format("vnav path ready in %.1fs (planned %.0fy ahead%s)", now() - t0, lead, note))
                            end
                            break
                        end
                        yield(POLL)
                    end
                end
                if not switched and plan.state == "reserve" then
                    plan.state = "ready"
                    log(string.format("planned hand-over failed (%s), using the background route", why))
                    switched = tryJoin(true, "forward")
                end
                if not switched then
                    -- stop first: vnav plans from where we are when asked and then follows the
                    -- path from there, so flying on meanwhile would mean flying back
                    log(string.format("planned hand-over failed (%s), stopping and letting vnav plan from here", why))
                    IPC.vnavmesh.Stop()
                    goTarget(true)
                end
            end
        end
    end

    -- ----------------------- 7. target the mark + learn flying speed -----------------------
    finish(flightStart, d0)
end


-- ----------------------- follow mode -----------------------
-- With no new flag: follow the focus target (a party member) around the zone and fight
-- alongside them, e.g. for FATEs. Mounting and dismounting are left to other plugins
-- (GiddyUp); we fly whenever we're mounted. Their position comes from the object table
-- while they're nearby, otherwise from the party list (zone-wide). A new flag ends it.
local ENGAGE_RANGE  = 40     -- join the leader's fight when this close (on the ground)
local FIGHT_STAY    = 25     -- during a fight, go back to the leader when further than this
local CALM_SECONDS  = 4      -- out of combat this long = fight over (not just between pulls)
local SAVED_MAX     = 600    -- seconds: the saved "followed last" name is only used this fresh
local SYNC_TRIES    = 5      -- /lsync attempts per fight
local TP_FOLLOW_MIN = 300    -- only consider teleporting when the leader is further than this
local currentLeader = nil    -- who this run follows (kept across hunts)

local function isPlayer(e)
    local ok, yes = pcall(function() return e ~= nil and string.find(tostring(e.Type), "Pc", 1, true) ~= nil end)
    return ok and yes
end

local function myName()
    local ok, n = pcall(function() return Entity.Player.Name end)
    return ok and n or nil
end

local function leaderInfo(name)
    local okE, e = pcall(function() return Entity.GetEntityByName(name) end)
    if okE and isPlayer(e) then
        local p = e.Position
        return { x = p.X, y = p.Y, z = p.Z, zone = Svc.ClientState.TerritoryType, obj = e }
    end
    local okP, info = pcall(function()
        for i = 0, Svc.Party.Length - 1 do
            local m = Svc.Party[i]
            if m and m.Name.TextValue == name then
                local p = m.Position
                return { x = p.X, y = p.Y, z = p.Z, zone = m.Territory.RowId }
            end
        end
        return nil
    end)
    if okP and info and not (info.x == 0 and info.y == 0 and info.z == 0) then return info end
    return nil
end

-- "name<TAB>time": who we followed, and when (refreshed while following)
local function saveLeader(name)
    local fh = io.open(FOLLOW_FILE, "w")
    if fh then fh:write(name .. "\t" .. tostring(os.time())) fh:close() end
end
local function savedLeader()
    local fh = io.open(FOLLOW_FILE, "r")
    if not fh then return nil end
    local line = fh:read("*l") or ""
    fh:close()
    local name, t = line:match("^(.-)\t(%d+)$")
    if name and name ~= "" and os.time() - tonumber(t) <= SAVED_MAX then return name end
    return nil
end

-- Follow until a new flag. `baseline` is a flag to ignore (the one we just hunted, or a
-- re-announced one at the start) within `radius`; it's forgotten MEMORY seconds after it
-- was last on the map, like between separate runs. allowSaved: may use the saved name
-- (only at the start of a run, never to pull a plain hunt run into following someone).
-- Returns the new flag and the baseline if it's still remembered.
local function followLeader(baseline, radius, allowSaved)
    if not FOLLOW then return nil end
    local me = myName()
    local name, why = nil, "focus target"
    local okF, fo = pcall(function() return Entity.FocusTarget end)
    if okF and isPlayer(fo) and fo.Name ~= me then
        name = fo.Name
    elseif currentLeader and leaderInfo(currentLeader) then
        name, why = currentLeader, "as before"
    elseif allowSaved then
        local s = savedLeader()
        if s and s ~= me and leaderInfo(s) then name, why = s, "followed last time" end
    end
    if not name then return nil end
    currentLeader, moved = name, true
    saveLeader(name)
    local lastSave = now()
    log("no new flag: following " .. name .. " (" .. why .. ")")
    if AUTO_BOSSMOD then for _, cmd in ipairs(BOSSMOD_OFF) do yield(cmd) end end

    local base = baseline and { zone = baseline.zone, x = baseline.x, z = baseline.z, seen = now() } or nil
    local fighting, calmSince, lastSync, syncTries, lastPlan = false, nil, -1e9, 0, -1e9
    local plan = nil                     -- { task, fly, dest, zone, t0 } while vnav plans the way
    local dest, destFly = nil, nil       -- where the running path goes
    local lastNote = nil
    local trail = {}                     -- leader positions over the last ~1.5 s (are they moving?)
    local holding = false                -- we're with the leader and stopped
    local lastTpCheck, lastTp = -1e9, -1e9
    local function say(key, msg) if lastNote ~= key then lastNote = key; log(msg) end end

    -- vnav plans from where we are when asked and then follows the path from its first
    -- point, while we keep moving on the old path: start the new path where we are now
    -- (after the closest route segment). Plans that are out of date are dropped.
    local function pollPlan(L)
        if not plan then return end
        local okC, done = pcall(function() return plan.task.IsCompleted end)
        if okC and not done then
            if now() - plan.t0 > PLAN_MAX then plan = nil end     -- never came back: plan again
            return
        end
        local p0 = plan
        plan = nil
        if not okC then return end
        local okR, path = pcall(function() return p0.task.Result end)
        local okN, cnt = pcall(function() return path.Count end)
        if not okR or not okN or not cnt or cnt == 0 then say("noroute", "no route to " .. name) return end
        local d = dist(L.x, L.z, p0.dest.x, p0.dest.z)
        if p0.zone ~= Svc.ClientState.TerritoryType or d > 30 then return end   -- they moved on
        local okM = pcall(function()
            local pts = readPathPoints(path)
            waitNoPathfind()
            if not pts then IPC.vnavmesh.MoveTo(path, p0.fly) return end
            local q = Entity.Player.Position
            local bestD, bestJ = math.huge, 1
            for j = 1, math.max(1, #pts - 1) do
                local a, b = pts[j], pts[j + 1] or pts[j]
                local vx, vy, vz = b.x - a.x, b.y - a.y, b.z - a.z
                local len2 = vx * vx + vy * vy + vz * vz
                local t = 0
                if len2 > 0 then
                    t = math.max(0, math.min(1, ((q.X - a.x) * vx + (q.Y - a.y) * vy + (q.Z - a.z) * vz) / len2))
                end
                local dd = (a.x + vx * t - q.X)^2 + (a.y + vy * t - q.Y)^2 + (a.z + vz * t - q.Z)^2
                if dd <= bestD then bestD, bestJ = dd, j end
            end
            local list = ListV3()
            for i = math.min(bestJ + 1, #pts), #pts do list:Add(Vector3(pts[i].x, pts[i].y, pts[i].z)) end
            IPC.vnavmesh.MoveTo(list, p0.fly)
        end)
        if okM then dest, destFly = p0.dest, p0.fly end
    end

    local function stopMoving()
        plan, dest = nil, nil
        if IPC.vnavmesh.IsRunning() then IPC.vnavmesh.Stop() end
    end

    local function step()
        -- a new flag: go hunt it. The baseline stays remembered while it's on the map.
        local f = getFlag()
        if base then
            if f and near(f, base, radius) then base.seen = now()
            elseif now() - base.seen > MEMORY then base = nil end
        end
        if f and not (base and near(f, base, radius)) then return f end
        if Svc.Condition[BetweenAreas] or not Player.Available or Entity.Player == nil then return end
        if now() - lastSave > 10 then lastSave = now(); saveLeader(name) end

        -- focus moved to another player: follow them instead
        local okF2, fo2 = pcall(function() return Entity.FocusTarget end)
        if okF2 and isPlayer(fo2) and fo2.Name ~= name and fo2.Name ~= me then
            name, lastNote, currentLeader, trail = fo2.Name, nil, fo2.Name, {}
            saveLeader(name)
            log("now following " .. name)
        end

        local L = leaderInfo(name)
        local sameZone = L ~= nil and L.zone == Svc.ClientState.TerritoryType
        local q = Entity.Player.Position
        local d, d3 = math.huge, math.huge
        local t = now()
        if sameZone then
            d = dist(q.X, q.Z, L.x, L.z)
            d3 = math.sqrt(d * d + (q.Y - L.y)^2)
            trail[#trail + 1] = { t = t, x = L.x, z = L.z }
            while #trail > 2 and t - trail[1].t > 1.5 do table.remove(trail, 1) end
        else
            trail = {}
        end
        local leaderSpeed = 0
        if #trail > 0 and t - trail[1].t > 0.5 then
            leaderSpeed = dist(trail[1].x, trail[1].z, L.x, L.z) / (t - trail[1].t)
        end

        -- fight alongside the leader: when we're in combat, or they're fighting near us
        -- (on the ground, or right next to them if we're still in the air)
        local leaderFighting = false
        if sameZone and L.obj then pcall(function() leaderFighting = L.obj.IsInCombat end) end
        local flying = Svc.Condition[Flying]
        if Svc.Condition[InCombat]
           or (leaderFighting and ((d < ENGAGE_RANGE and not flying) or d3 <= FOLLOW_DIST * 2)) then
            calmSince = nil
            if not fighting then
                fighting, syncTries, holding = true, 0, false
                waitNoPathfind()
                stopMoving()
                bossmod(true)
                log("fighting alongside " .. name .. (AUTO_BOSSMOD and ", BossMod on" or ""))
            end
            if FATE_SYNC and syncTries < SYNC_TRIES and now() - lastSync > 3 then
                local okS, need = pcall(function()
                    local cf = Fates.CurrentFate
                    return cf ~= nil and cf.MaxLevel < Player.Job.Level and not Player.IsLevelSynced
                end)
                if okS and need then
                    lastSync, syncTries = now(), syncTries + 1
                    yield("/lsync on")
                    log("level sync on")
                end
            end
            if sameZone and L.obj then
                -- attack what the leader attacks (unless we already have a live hostile target)
                pcall(function()
                    local lt, cur = L.obj.Target, Entity.Target
                    if lt and lt.IsHostile and lt.CurrentHp > 0
                       and (cur == nil or cur.CurrentHp <= 0 or not cur.IsHostile) then
                        lt:SetAsTarget()
                    end
                end)
            end
            -- the fight moved away from us: go back to the leader
            if sameZone and d > FIGHT_STAY and not Svc.Condition[Casting] and not IPC.vnavmesh.IsRunning()
               and not IPC.vnavmesh.PathfindInProgress() then
                local fly = Svc.Condition[Mounted] and Player.CanFly
                pcall(function() IPC.vnavmesh.PathfindAndMoveTo(Vector3(L.x, L.y, L.z), fly) end)
            end
            return
        end
        if fighting then
            calmSince = calmSince or now()
            if now() - calmSince < CALM_SECONDS then return end    -- between pulls
            fighting = false
            bossmod(false)
            log("fight over" .. (AUTO_BOSSMOD and ", BossMod off" or ""))
        end

        local okHp, hp = pcall(function() return Entity.Player.CurrentHp end)
        if okHp and hp == 0 then stopMoving() say("dead", "you're down, waiting") return end
        if not L then stopMoving() say("lost", "can't see " .. name .. " (not nearby and not in your party)") return end
        if not sameZone then stopMoving() say("zone", name .. " is in another zone, waiting") return end

        -- follow: stop near the leader once they've stopped too; set off again when they're
        -- twice FollowDistance away (no stop-and-go while they're on the move)
        pollPlan(L)
        if holding and d3 <= FOLLOW_DIST * 2 then return end
        holding = false
        if d3 <= FOLLOW_DIST and leaderSpeed < 2 then
            stopMoving()
            holding = true
            say("near", "with " .. name)
            return
        end
        if d3 <= FOLLOW_DIST then return end      -- with them, and they're moving: keep going

        -- far away: teleport to an aetheryte near them if that's faster than flying (same
        -- comparison as for hunts). Only once they've stopped (e.g. at a FATE) or right after
        -- they teleported themselves: while they're flying, we don't know where they'll be.
        local watched = #trail > 0 and now() - trail[1].t >= 1      -- enough to tell if they're moving
        if d > TP_FOLLOW_MIN and watched and (leaderSpeed < 3 or leaderSpeed > 60) and now() - lastTpCheck > 5
           and now() - lastTp > 20 and not Svc.Condition[InCombat] then
            lastTpCheck = now()
            local ty = floorY(L.x, L.z) or L.y
            local direct = routeTimeTo(q.X, q.Y, q.Z, L.x, ty, L.z)
            local aeth, aname, atime = pickTeleport(L.zone, L.x, ty, L.z, direct, true)
            if aeth then
                log(string.format("%s is %.0fy away: teleporting to %s (%.0fs, flying %.0fs)", name, d, aname, atime, direct))
                plan, dest, holding = nil, nil, false
                local went = teleportTo(aeth)
                lastTp, trail, lastNote = now() + (went and 0 or 100), {}, nil   -- didn't go: don't retry for 2 min
                return
            end
        end
        local fly = Svc.Condition[Mounted] and Player.CanFly
        local running = IPC.vnavmesh.IsRunning() or IPC.vnavmesh.PathfindInProgress()
        local drift = dest and dist(dest.x, dest.z, L.x, L.z) or math.huge
        if not plan and now() - lastPlan > 1.5 and not IPC.vnavmesh.PathfindInProgress()
           and (not running or not dest or drift > math.max(10, d * 0.15) or destFly ~= fly) then
            lastPlan = now()
            -- beside them on the ground; straight to them if they're in the air
            local sx, sy, sz = L.x, L.y, L.z
            local gy = groundY(L.x, L.z, L.y + 5, 5)
            if gy and L.y - gy <= 3 then
                sx, sy, sz = landingSpot(L.x, L.z, q.X, q.Z, math.min(SPREAD, FOLLOW_DIST * 0.7), L.y)
            end
            local okT, task = pcall(function()
                return IPC.vnavmesh.Pathfind(Vector3(q.X, q.Y, q.Z), Vector3(sx, sy or L.y, sz), fly)
            end)
            if okT and task then
                plan = { task = task, fly = fly, dest = { x = L.x, z = L.z }, zone = L.zone, t0 = now() }
                say("go", string.format("following %s (%.0fy, %s)", name, d, fly and "flying" or "on foot"))
            end
        end
    end

    while true do
        yield(POLL)
        local f = step()
        if f then
            waitNoPathfind()
            IPC.vnavmesh.Stop()                  -- don't fly on (it would cancel a teleport)
            if fighting then bossmod(false) end
            log(string.format("new flag (zone %d): hunting it, then back to following %s", f.zone, name))
            return f, base
        end
    end
end

-- ----------------------- main loop -----------------------
if idleStart then
    -- nothing new to hunt: follow. A re-announced flag stays ignored (after a kill only
    -- exact re-posts, as at the start of a run).
    local radius = (last and last[5] == 1) and KILLED_LEEWAY or LEEWAY
    local f, base = followLeader(target, radius, true)
    if not f then
        if not target then yield("/echo [Hunt] No flag set.") end
        return
    end
    handled = base and { base } or {}
    target = f
end
-- hunt (one leg per flag), then follow the focus target until the next flag
while true do
    while true do
        tgt = { done = false, errors = 0, lastSetId = nil, clears = 0 }
        fightPos, trackId = nil, nil
        leg = { startZone = Svc.ClientState.TerritoryType, noted = false, killed = false, interrupted = false }
        touch(true)
        handle()
        local f = pendingFlag()
        if not f and leg.interrupted and not leg.killed then
            log("redoing the leg after the interruption")
        else
            if not f then                                    -- last chance for a flag set just now
                yield("/wait 1")
                f = pendingFlag()
            end
            if not f then break end
            log(string.format("next flag: zone %d (%.0f, %.0f)", f.zone, f.x, f.z))
            handled[#handled + 1] = target
            for _, s in ipairs(seen) do
                if not (s.loose and leg.notFound) then handled[#handled + 1] = s end
            end
            target, seen, queued = f, {}, nil
        end
    end
    if leg.reached then touch(true)
    else writeNums(STATE_FILE, target.zone, target.x, target.z, 0, 0) end   -- never got there: don't block a re-run

    -- hunt done: follow again until the next flag. Like a new run: the hunted flag is
    -- ignored if re-posted (after a kill only exact re-posts), others count as new.
    local f, base = followLeader(leg.reached and target or nil, leg.killed and KILLED_LEEWAY or LEEWAY, false)
    if not f then break end
    handled = base and { base } or {}
    target, seen, queued = f, {}, nil
end
