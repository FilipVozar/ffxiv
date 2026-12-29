--[=====[
[[SND Metadata]]
author: Filip Vozar
version: 1.17.0
description: >-
  Hunt-train flag mover for A-rank trains (and, with no flag, follows your focus target, e.g. for FATEs). Waits until you're on the flag's map,
  then gets there as fast as possible (fly directly, or teleport to a closer
  aetheryte on the same map first), targets the A rank at the flag, and turns
  BossMod on for the fight and off afterwards. At an S rank it waits at a distance
  until you attack it yourself. Ignores repeated announcements of the same flag. Cross-zone travel is left to other plugins.
  "/echo hunt stop" (put it on a hotbar button) ends all automatic movement until the next flag; "/echo hunt go" carries on.
  https://github.com/FilipVozar/ffxiv
  Needs vnavmesh or MappingTheRealm (one of them enabled).
plugin_dependencies: []
function_chat_filters:
  OnChatMessage:
    channels: [Echo]
    message_regex: '^\s*hunt (stop|go)\s*$'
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
    description: Which hunt rank to target. S ranks are never attacked automatically, whatever you choose here. The macro waits near them until you attack.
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
local NAV_BUILD_TIMEOUT = 120 -- the same while MappingTheRealm builds a zone's ground map (first visit)
local PROFILE_STEP  = 10     -- yalms between ground-height samples
local ROUTE_CAP     = 300    -- route estimate: ignore surfaces more than this above the higher end
local PROFILE_CAP   = 600    -- straight-line flights: same, more generous (mountain ranges)
local WAYPOINT_EVERY= 50     -- yalms between waypoints sent to vnavmesh
local VERSION       = "1.17.0"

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

-- ----------------------- the stop button -----------------------
-- "/echo hunt stop" ends all movement of ours until the next flag, "/echo hunt go" carries on. SND runs
-- OnChatMessage() between two steps of this macro, so it can happen at any yield. What it does:
--  * M.on: nav.MoveTo and nav.PathfindAndMoveTo refuse, mount() and teleportTo() give up, so whatever we
--    were doing can't move us any more. superseded() ends it, and M.leg() takes over: targeting and
--    BossMod while the player does the moving.
--  * M.late: vnavmesh can't cancel a route it's still planning, and starts it once it's ready. So
--    every yield from then on looks often whether that's over, and stops it.
-- (A table: see S.)
local M = { on = false, late = false, changes = 0, presses = 0, old = {} }
local yield = (function(y)
    return function(command)
        local wait = M.late and tonumber(command:match("^/wait ([%d.]+)"))
        local till = wait and now() + wait
        repeat
            y(wait and "/wait 0.01" or command)
            if M.late then M.halt() end
        until not wait or now() >= till
        if M.say then
            local s = M.say
            M.say = nil
            y("/echo [Hunt] " .. s)
        end
    end
end)(yield)
-- SND calls this for "/echo hunt stop" and "/echo hunt go", see function_chat_filters at the top
function OnChatMessage()
    local ok, what = pcall(function() return tostring(TriggerData.message):lower():match("^%s*hunt (%a+)%s*$") end)
    if not ok or what ~= "stop" and what ~= "go" then return end
    if M[what] then M[what]() else M.early = what end     -- (we're only just starting)
end

-- ----------------------- navigation plugin -----------------------
-- vnavmesh, or MappingTheRealm (MTR), which answers vnavmesh's calls while that one is disabled.
-- A call fails when neither is there (being updated, say), and MTR refuses moves for a moment while
-- it reloads. That mustn't end the run: we carry on with the fallback, and log() reports it.
-- pcall doesn't notice: SND's Lua (NLua 1.7.9) loses .NET errors inside a coroutine, which a macro is.
-- The call then "returns" its own last argument, or a function if it has none. So `valid` checks
-- what came back. Each lost error also stays on a small internal stack until the next yield, and
-- 50 or so of them crash the game. So after a failed question we don't ask again for 0.1 s.
-- Look IPC.vnavmesh.X up on every call, and pass exactly the arguments it takes.
local navError, navErrors, navDownUntil = nil, {}, -1
local function guard(name, fallback, valid, f)
    return function(a, b, c)
        if now() < navDownUntil then return fallback end
        local ok, r = pcall(f, a, b, c)
        if ok and valid(r) then return r end
        navDownUntil = now() + 0.1
        if not navErrors[name] then navErrors[name] = true; navError = name .. (ok and "" or ": " .. tostring(r)) end
        return fallback
    end
end
local function isBool(r) return type(r) == "boolean" end
local function isNumber(r) return type(r) == "number" end
local function isNil(r) return r == nil end
local function isPoint(r) return r == nil or type(r) == "userdata" or type(r) == "table" end
local nav = {
    IsReady            = guard("IsReady", false, isBool, function() return IPC.vnavmesh.IsReady() end),
    BuildProgress      = guard("BuildProgress", -1, isNumber, function() return IPC.vnavmesh.BuildProgress() end),
    IsRunning          = guard("IsRunning", false, isBool, function() return IPC.vnavmesh.IsRunning() end),
    PathfindInProgress = guard("PathfindInProgress", false, isBool, function() return IPC.vnavmesh.PathfindInProgress() end),
    Stop               = guard("Stop", nil, isNil, function() return IPC.vnavmesh.Stop() end),
    PointOnFloor       = guard("PointOnFloor", nil, isPoint, function(p, all, e) return IPC.vnavmesh.PointOnFloor(p, all, e) end),
    NearestPoint       = guard("NearestPoint", nil, isPoint, function(p, e, ey) return IPC.vnavmesh.NearestPoint(p, e, ey) end),
}
-- these two return whether it accepted. MoveTo returns nothing if it did.
do
    local moveTo = guard("MoveTo", false, isNil, function(list, fly) return IPC.vnavmesh.MoveTo(list, fly) end)
    local pathTo = guard("PathfindAndMoveTo", false, isBool, function(p, fly) return IPC.vnavmesh.PathfindAndMoveTo(p, fly) end)
    nav.MoveTo = function(list, fly) return not M.on and moveTo(list, fly) == nil end
    -- (a lost error looks like `fly` here, so see if it's really planning)
    nav.PathfindAndMoveTo = function(p, fly) return not M.on and pathTo(p, fly) and (nav.PathfindInProgress() or nav.IsRunning()) end
end
-- Is it MTR? (vnavmesh isn't enabled, yet something answers for it)
local function usingMTR()
    local ok, there = pcall(function() return IPC.IsInstalled("vnavmesh") end)
    return ok and there == false
end

-- ----------------------- helpers -----------------------
local function log(msg)
    if not DEBUG then return end
    if navError then
        local e = navError
        navError = nil
        yield("/echo [Hunt] navigation call failed, " .. e:gsub("%s+", " "):sub(1, 200))
    end
    yield("/echo [Hunt] " .. msg)
end

-- Does a navigation plugin answer at all? (see guard)
local function answers()
    return isBool(select(2, pcall(function() return IPC.vnavmesh.IsReady() end)))
end

-- Call this when nothing seems to answer. MTR doesn't take over when vnavmesh gets disabled while the
-- game runs: Dalamud reports the unload before it saves "disabled", and MTR only looks at that moment.
-- This command makes it look again. (If vnavmesh is enabled and just loading, MTR refuses.)
local wokenAt, wakes = -10, 0
local function wakeMTR()
    if wakes >= 3 or now() - wokenAt < 3 then return end
    wokenAt = now()
    if answers() or not usingMTR() then return end
    wakes = wakes + 1
    log("no navigation plugin answers yet. In case it's MappingTheRealm, telling it to: /mtr vnavipc on")
    yield("/mtr vnavipc on")
end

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

-- wait for any queued vnavmesh pathfind to finish, so new commands aren't rejected or overwritten
local function waitNoPathfind()
    for _ = 1, 50 do
        if M.on or not nav.PathfindInProgress() then return end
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

local function d3(a, b) return math.sqrt((a.x - b.x)^2 + (a.y - b.y)^2 + (a.z - b.z)^2) end

-- Our position. There's no player object during a loading screen, which can start within the
-- few frames any log line or wait takes; then it's the last known position, and the next
-- legInterrupted() check ends the leg.
local lastPos = { X = 0, Y = 0, Z = 0 }
local function myPos()
    local pl = Entity.Player
    if pl then
        local q = pl.Position
        lastPos = { X = q.X, Y = q.Y, Z = q.Z }
    end
    return lastPos
end
local function me()
    local q = myPos()
    return { x = q.X, y = q.Y, z = q.Z }
end

-- move along a List<Vector3>. vnavmesh always accepts; MTR can refuse for a moment.
local function follow(list, fly)
    for _ = 1, 20 do
        if nav.MoveTo(list, fly) then return true end
        if M.on then return false end
        yield(POLL)
    end
    log("couldn't start moving along the route")
    return false
end

-- move along a list of { x, y, z } points
local function movePoints(pts, fly)
    local list = ListV3()
    for _, pt in ipairs(pts) do list:Add(Vector3(pt.x, pt.y, pt.z)) end
    return follow(list, fly)
end

-- Plan a route without moving. Returns the task, or nil and why not.
local function planRoute(a, b, fly)
    local ok, task = pcall(function()
        return IPC.vnavmesh.Pathfind(Vector3(a.x, a.y, a.z), Vector3(b.x, b.y, b.z), fly)
    end)
    if ok and task then return task end
    return nil, ok and "no task" or ("error: " .. tostring(task))
end

-- How is that task doing?  "pending"  |  "failed", why  |  "ready", points, how, raw
-- (points: Lua table, nil if the list couldn't be read; raw: vnav's own list)
local function pollRoute(task)
    local okC, done = pcall(function() return task.IsCompleted end)
    if not okC then return "failed", "lost track of it" end
    if not done then return "pending" end
    local okR, path = pcall(function() return task.Result end)
    if not okR then return "failed", "error: " .. tostring(path) end
    local okN, cnt = pcall(function() return path.Count end)
    if not okN or not cnt or cnt == 0 then return "failed", "no route found" end
    local pts, how = readPathPoints(path)
    return "ready", pts, how, path
end

-- Closest point to `q` on a route: distance, index of the segment it's on, the point.
-- accept(point): which points may be used (all if nil); limit: search only the first
-- `limit` yalms of the route. Distance is math.huge if no point qualifies.
local function closestOnRoute(pts, q, accept, limit)
    local bestD, bestJ, bestC = math.huge, 1, pts[1]
    local cum = 0
    for j = 1, math.max(1, #pts - 1) do
        local a, b = pts[j], pts[j + 1] or pts[j]
        local vx, vy, vz = b.x - a.x, b.y - a.y, b.z - a.z
        local len2 = vx * vx + vy * vy + vz * vz
        local t = 0
        if len2 > 0 then
            t = math.max(0, math.min(1, ((q.x - a.x) * vx + (q.y - a.y) * vy + (q.z - a.z) * vz) / len2))
        end
        local c = { x = a.x + vx * t, y = a.y + vy * t, z = a.z + vz * t }
        local dd = d3(q, c)
        if dd <= bestD and (not accept or accept(c)) then bestD, bestJ, bestC = dd, j, c end
        cum = cum + math.sqrt(len2)
        if limit and cum > limit then break end
    end
    return bestD, bestJ, bestC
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

-- STATE_FILE: zone x z time killed, then x z of every other flag recognised as a
-- re-announcement of it. After a kill only a near-identical flag (an exact re-post of one
-- of those links) is a duplicate: another A rank can be close to the dead one.
local KILLED_LEEWAY = 5
local function near(a, b, r)
    return a ~= nil and b ~= nil and a.zone == b.zone and dist(a.x, a.z, b.x, b.z) < r
end
local last = readNums(STATE_FILE)
local lastFlags = {}                      -- the previous run's flags: { zone, x, z, r = match radius }
if target and last and #last >= 4 and os.time() - last[4] < MEMORY then
    lastFlags[1] = { zone = last[1], x = last[2], z = last[3], r = last[5] == 1 and KILLED_LEEWAY or LEEWAY }
    for i = 6, #last - 1, 2 do
        lastFlags[#lastFlags + 1] = { zone = last[1], x = last[i], z = last[i + 1], r = KILLED_LEEWAY }
    end
    for _, lf in ipairs(lastFlags) do
        if near(target, lf, lf.r) then
            log("same flag as before, ignoring")
            idleStart = true
            break
        end
    end
end
log("HuntFlag " .. VERSION .. ", timer: " .. (now == os.clock and "os.clock" or "Stopwatch") .. ", navigation: " .. (usingMTR() and "MappingTheRealm" or "vnavmesh"))

-- Per-leg state (reset by the main loop for every flag we go to):
--  killed      the leg's mark died (re-announcement matching gets strict, see above)
--  interrupted the leg was cut short by a zone change / loading screen: redo it
--  atS         waiting at an S rank: the zone's A rank can be close by, so S.ownFlag() decides which
--              flags are re-announcements. ownFlag: the latest one that was
--  leftS       we left a living S rank: its own flag still counts when it's posted again
local leg = { startZone = 0, noted = false, killed = false, interrupted = false }
local fightPos = nil      -- current position of the mark being fought
local S = {}              -- everything about S ranks
local seen = {}           -- flags recognised as re-announcements of the current target
local queued = nil        -- the latest genuinely new flag, kept even if the map flag changes back
local settled = {}        -- flags dealt with: { zone, x, z, r = match radius, seen = last on the map }

-- Has this flag been dealt with? Each one is remembered while it's on the map and for MEMORY
-- seconds after. `radius` overrides the entries' own.
local function isSettled(f, radius)
    local hit = false
    for i = #settled, 1, -1 do
        local s = settled[i]
        if f and near(f, s, radius or s.r) then s.seen, hit = now(), true
        elseif now() - s.seen > MEMORY then table.remove(settled, i) end
    end
    return hit
end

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
        if near(f, s, KILLED_LEEWAY) and not (s.loose and (leg.notFound or leg.atS)) then return true end
    end
    if leg.atS then
        leg.ownFlag = S.ownFlag(f) and f or nil
        return leg.ownFlag ~= nil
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

-- The flags this leg has settled: our flag and its re-announcements, each with the radius
-- within which a later flag counts as the same one. (A loose match only counts if the mark
-- was found, see owns(). A flag we never got to is only the same if it's re-posted exactly.)
local function legFlags()
    local list = { { zone = target.zone, x = target.x, z = target.z,
                     r = (leg.killed or leg.atS or not leg.reached) and KILLED_LEEWAY or LEEWAY } }
    for _, s in ipairs(seen) do
        if not (s.loose and (leg.notFound or leg.atS)) then
            list[#list + 1] = { zone = s.zone, x = s.x, z = s.z, r = KILLED_LEEWAY }
        end
    end
    return list
end
-- A leg is over: remember its flags. Of the older ones, only what's still on the map: the
-- same spot can get a new mark within minutes (a train through another instance).
local function settle(list)
    local f = getFlag()
    for i = #settled, 1, -1 do
        if not (f and near(f, settled[i], settled[i].r)) then table.remove(settled, i) end
    end
    for _, s in ipairs(list) do settled[#settled + 1] = { zone = s.zone, x = s.x, z = s.z, r = s.r, seen = now() } end
end

local lastTouch = 0
local function touch(force)
    if force or os.time() - lastTouch >= 2 then
        lastTouch = os.time()
        local nums = { target.zone, target.x, target.z, lastTouch, (leg.killed or leg.atS) and 1 or 0 }
        for i, s in ipairs(legFlags()) do
            if i > 1 then nums[#nums + 1] = s.x; nums[#nums + 1] = s.z end
        end
        writeNums(STATE_FILE, table.unpack(nums))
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
local function pendingFlag()
    local f = getFlag()
    local dealtWith = isSettled(f, KILLED_LEEWAY)          -- every time: this is also what expires old ones
    if f ~= nil and not owns(f) and not dealtWith then queued = f else touch() end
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
    if M.on and not leg.manual then return true end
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

-- The stop button. M.old: the flags that were posted before it was pressed. It's for those too, or
-- we'd fly off a moment later. But if the player then fights the mark until it's dead (M.fought),
-- it was only about how to get to this one.
function M.stop()
    if not M.on then
        M.on, M.changes = true, M.changes + 1
        M.say = "Stopped. Nothing moves you until the next flag, or \"/echo hunt go\". Targeting and BossMod keep working."
    end
    M.presses = M.presses + 1
    M.late, M.calm, M.fought, M.old = true, 0, false, {}
    local ok, f = pcall(getFlag)
    for _, o in pairs({ queued, ok and f or nil, not leg.over and target or nil }) do M.old[#M.old + 1] = o end
    nav.Stop()
end
function M.go()
    if M.on then M.on, M.late, M.changes, M.say = false, false, M.changes + 1, "Carrying on." end
end
-- M.late: stop the route that was still being planned, once it starts
function M.halt()
    if nav.PathfindInProgress() then M.calm = 0 return end
    nav.Stop()
    M.calm = M.calm + 1
    M.late = M.calm < 5                                  -- (it may take a few frames to start)
end
function M.isOld(f)
    for _, o in ipairs(M.old) do if near(f, o, 1) then return true end end
    return false
end
-- we're about to go for this flag: automatically again?
function M.nextFlag(f)
    if not M.on then return end
    if M.isOld(f) and not M.fought then
        M.say = "The next flag was posted before you stopped: not going there. \"/echo hunt go\" if you want to."
    else
        M.on, M.late = false, false
    end
end
if M.early == "stop" then M.stop() end

-- vnav movement with retry: PathfindAndMoveTo is refused while another pathfind is
-- still running, so keep trying for up to ~10 s.
local function moveTo(x, y, z, fly)
    for _ = 1, 100 do
        if not nav.PathfindInProgress() and nav.PathfindAndMoveTo(Vector3(x, y, z), fly) then return true end
        if M.on then return false end
        yield(POLL)
        wakeMTR()
    end
    log("vnav refused the path")
    return false
end

-- Ground height at x,z: the highest navmesh surface below `top`, preferring surfaces you
-- can actually reach. vnav's map can contain unreachable surfaces far overhead (arches,
-- overhangs, stray geometry; it differs per PC since vnav builds it locally), and a plain
-- "highest floor" lookup would send us up to them.
-- Second result: how far from (x, z) that ground is (can be yalms, vnav looks around roughly).
local function groundY(x, z, top, extent)
    top, extent = top or 1024, extent or 5
    local g = nav.PointOnFloor(Vector3(x, top, z), false, extent)
    if not g then g = nav.PointOnFloor(Vector3(x, top, z), true, extent) end
    if not g then return nil end
    return g.Y, dist(g.X, g.Z, x, z)
end

-- Is vnav's navmesh really this zone's, fully loaded? Nav.IsReady only says *a* mesh is
-- loaded: after a zone change vnav keeps the previous zone's mesh until it notices the new
-- layout, and a freshly loaded mesh is marked reachable/unreachable a moment later
-- (BuildProgress stays >= 0 until that's done). Lookups in that window use the wrong
-- terrain. So also check that there's floor right under the character.
local Flying = 77
-- Has MTR got this zone's ground map yet? Many small searches instead of a large one: it finds
-- nothing when the search box touches a spot that changed since the map was made (an animated
-- object, a door), and there's often one somewhere in the zone.
local function groundMapThere()
    local q = myPos()
    for ring = 0, 400, 100 do
        for i = 0, ring == 0 and 0 or 7 do
            local a = math.rad(45 * i)
            if nav.PointOnFloor(Vector3(q.X + ring * math.cos(a), 1024, q.Z + ring * math.sin(a)), true, 10) then return true end
        end
    end
    return false
end
local function navmeshMatchesHere()
    if not nav.IsReady() then return false end
    if (nav.BuildProgress() or -1) >= 0 then return false end
    local pl = Entity.Player
    if not pl then return false end
    local q = pl.Position
    if Svc.Condition[Flying] then                          -- can't check the floor from mid-air
        return not usingMTR() or groundMapThere()
    end
    local g = nav.PointOnFloor(Vector3(q.X, q.Y + 3, q.Z), true, 3)
    return g ~= nil and math.abs(g.Y - q.Y) < 4
end

local WALK_STEP = 0.5
local MAX_STEP  = 1.2     -- height difference per step: steeper than any walkable slope (55 degrees)
local NEAR_END  = 1.5     -- ground may be missing this close to the mark: it can stand right on an edge

-- The ground right at (x, z), a quarter yalm around, and at most `dy` above or below y: its height,
-- or nil. It takes both lookups, because each can return a point yalms away although there's
-- ground right here: vnavmesh's PointOnFloor looks at every polygon whose bounding box is near,
-- MappingTheRealm's NearestPoint gives the closest point in 3D, which is off sideways on a slope.
local function groundAt(x, y, z, dy)
    local function here(g)
        return g and dist(g.X, g.Z, x, z) <= WALK_STEP / 2 and math.abs(g.Y - y) <= dy and g.Y or nil
    end
    return here(nav.NearestPoint(Vector3(x, y, z), WALK_STEP, dy))
        or here(nav.PointOnFloor(Vector3(x, y + dy, z), true, WALK_STEP))
end
local function groundNear(x, y, z) return groundAt(x, y, z, MAX_STEP) end

-- The ground under a mark or a player whose own height is `y` (not a ledge or deck near them).
-- nil if there's none within 2.5 yalms.
local function groundUnder(x, y, z)
    local h = groundAt(x, y, z, 3)
    if h then return h end
    local n = nav.NearestPoint(Vector3(x, y, z), 2.5, 3)
    if n and dist(n.X, n.Z, x, z) <= 2.5 and math.abs(n.Y - y) <= 3 then return n.Y end
    local g, away = groundY(x, z, y + 2, 1)
    return g and away <= 2.5 and g or nil
end

-- Wait for that. Returns false if `interrupted()` says so; second result: did we have to wait for
-- MTR's ground map? MTR says it's ready once its flight map is. The ground map is built separately,
-- which takes a while on the first visit to a zone, and until it's complete no lookup finds
-- anything. Then we don't know how high the flag is or where to land, so it's worth waiting for.
local noGroundMap = nil                                    -- the zone where that never came
local function waitNavmesh(interrupted)
    local start, building, noted = now(), false, false
    while not navmeshMatchesHere() do
        if interrupted and interrupted() then return false, building end
        if not noted and now() - start > 5 and not nav.IsReady() then
            noted = true
            log("waiting for the navigation plugin to load this zone")
        end
        if now() - start > 1 and not nav.IsReady() then wakeMTR() end
        if now() - start > 2 and nav.IsReady() then
            local here = Svc.ClientState.TerritoryType
            local missing = usingMTR() and noGroundMap ~= here and not groundMapThere()
            if missing and not building then
                building = true
                log("MappingTheRealm is still building this zone's ground map (first visit?), waiting for it")
            end
            if now() - start > (missing and NAV_BUILD_TIMEOUT or NAV_CHECK_TIMEOUT) then
                if missing then noGroundMap = here end
                log("couldn't confirm the navmesh matches this spot, continuing anyway")
                break
            end
        end
        yield(POLL)
    end
    if now() - start > 0.5 then log(string.format("navmesh ready after %.1fs", now() - start)) end
    return true, building
end

-- The highest ground at (x, z), e.g. where a flag is. On a slope or beside a cliff, groundY's
-- answer can be far too high (ground yalms away), so look for the ground right here below it:
-- as deep as a walkable slope could go over that distance, or a small cliff. No deeper: that
-- could be a cave.
local function floorY(x, z)
    local y, away = groundY(x, z, 1024, 5)
    if not y or away < 0.1 then return y end               -- it's the ground right here
    for down = 0, math.max(10, 1.5 * away + 2), 2 do
        local h = groundAt(x, y - down, z, 1.2)
        if h then return h end
    end
    return y
end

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

-- Can one walk there in a straight line? That's how BossMod gets to the mark, and what keeps
-- it in sight. vnav's mesh only has ground a character can walk on, and it stops 0.5y short of
-- every wall, rock and ledge, on both sides. So along a line that crosses one, about a yalm
-- of ground is missing: looking every half yalm, a quarter yalm around, finds that.
-- Walk from (x, y, z) in direction (dx, dz), at most `len` yalms. Returns how far that goes,
-- the ground's height there, and its height at `at` yalms (if we got that far).
local function walkLine(x, y, z, dx, dz, len, at)
    local reached, h, hAt = 0, y, nil
    local offMesh = not groundNear(x, y, z)            -- it stands right on an edge
    for i = 1, math.ceil(len / WALK_STEP) do
        local s = math.min(i * WALK_STEP, len)
        local g = groundNear(x + dx * s, h, z + dz * s)
        if g then
            reached, h = s, g
            if at and s <= at then hAt = g end
        elseif reached > 0 or not offMesh or s > NEAR_END then break end
    end
    return reached, h, hAt
end

-- Can we walk straight from `p` to the mark at `m` (both { x, y, z })? True if there's no
-- telling. planned: p is a spot to land on, so there must be ground at p itself; we may
-- already be standing closer to an edge than the mesh goes.
local function walkable(m, p, planned)
    local d = dist(m.x, m.z, p.x, p.z)
    local my = groundUnder(m.x, m.y, m.z)
    if not my then return true end
    if d <= NEAR_END then return p.y == nil or math.abs(p.y - my) <= 2 end
    local reached, h = walkLine(m.x, my, m.z, (p.x - m.x) / d, (p.z - m.z) / d, d)
    return reached >= d - (planned and WALK_STEP / 2 or NEAR_END) and (p.y == nil or math.abs(p.y - h) <= 2)
end

-- A spot near (cx, cz) on the side we come from (fx, fz): this character's angle (up to
-- 60 degrees either side) and distance (60-100% of maxR). It has to be a straight walk from
-- there to the centre; if it isn't, the nearest angle where it is (possibly behind the
-- centre), then a shorter distance, then the centre itself.
-- refY: the centre's own height, if known (a mark or a player). A flag has none: then the
-- highest floor there counts, and if nothing is walkable, any ground at about that height.
local function landingSpot(cx, cz, fx, fz, maxR, refY)
    local cy = refY and (groundUnder(cx, refY, cz) or refY) or floorY(cx, cz)
    maxR = maxR or SPREAD
    if maxR <= 0 or not cy then return cx, refY or cy, cz end
    local u1, u2 = spreadSeed()
    local base = (fx == cx and fz == cz) and 0 or math.atan(fz - cz, fx - cx)
    local own, r = base + (u1 * 2 - 1) * math.rad(60), maxR * (0.6 + 0.4 * u2)
    local best = nil
    for i = 0, 11 do                                      -- own angle, then 30, -30, 60, -60, ... 180
        local ang = own + math.rad(30) * math.ceil(i / 2) * (i % 2 == 1 and 1 or -1)
        local dx, dz = math.cos(ang), math.sin(ang)
        -- a yalm of ground to spare behind the spot and on both sides: never right on an edge
        local len, _, y = walkLine(cx, cy, cz, dx, dz, r + 1, r)
        local at = math.min(r, len - 1)
        if at >= math.min(r, 2) and (not best or at > best.at) then
            if at < r then _, y = walkLine(cx, cy, cz, dx, dz, at) end
            local x, z = cx + dx * at, cz + dz * at
            if walkLine(x, y, z, -dz, dx, 1) >= 1 and walkLine(x, y, z, dz, -dx, 1) >= 1 then
                best = { at = at, x = x, y = y, z = z }
                if at >= r then break end
            end
        end
    end
    if best then return best.x, best.y, best.z end
    if not refY then
        for _, f in ipairs({ 1, 0.5 }) do
            local x, z = cx + math.cos(own) * r * f, cz + math.sin(own) * r * f
            local y = groundY(x, z, cy + 8, 2)
            if y and math.abs(y - cy) < 6 then return x, y, z end
        end
    end
    return cx, refY or cy, cz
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
    local l = leg.land
    local x, z = l and l.x or target.x, l and l.z or target.z
    local y = (l and l.y) or floorY(target.x, target.z) or myPos().Y
    return moveTo(x, y, z, fly)
end

-- ----------------------- targeting -----------------------
-- Finds the hunt mark nearest the flag: a BattleNpc that is a NotoriousMonster of
-- TARGET_RANK, alive, hostile, targetable, within TARGET_RADIUS of the flag.
-- Anything else (players, other mobs, other ranks, a mark elsewhere) is ignored. S ranks are
-- found whatever TARGET_RANK is, but not targeted: see S.gather().
local trackId = nil       -- EntityId of the mark once found; followed even if it moves away from the flag
local trackIdx = nil      -- its slot in the object table (saves scanning the whole table every time)
local SAME_SPOT = 5       -- yalms: this close to the flag, no other mark can be a better match
local trackD = nil        -- how far it was from the flag when we chose it
local tgt = { done = false, errors = 0, lastSetId = nil, clears = 0 }    -- targeting state, see targetStep()
S.rank, S.atFlag = 3, 15    -- see S.gather() for S ranks. (SS ranks have the same number.)
function S.is(e)
    local ok, yes = pcall(function() return e.HuntRank == S.rank end)
    return ok and yes == true
end

-- a living hunt mark of TARGET_RANK (or an S rank), at most `radius` from (x, z)?  Returns the distance.
-- (Distance first: looking up the rank searches a game data sheet.)
local function markNear(e, x, z, radius)
    if not e or not string.find(tostring(e.Type), "BattleNpc", 1, true) then return nil end
    local pos = e.Position
    local dd = dist(pos.X, pos.Z, x, z)
    if dd >= radius or e.CurrentHp <= 0 or not e.IsTargetable or not e.IsHostile then return nil end
    local rank = e.HuntRank
    if rank > 0 and (TARGET_RANK == nil or rank == TARGET_RANK or rank == S.rank) then return dd end
    return nil
end

-- the object with this id, or nil if it isn't in the object table
local function entityById(id)
    local e = trackIdx and Entity[trackIdx]
    if e and e.EntityId == id then return e end
    for idx = 0, Svc.Objects.Length - 1 do
        e = Entity[idx]
        if e and e.EntityId == id then trackIdx = idx return e end
    end
    return nil
end

-- Marks load in one by one as we get closer, so the first one we see isn't always the one at
-- the flag: the zone's other A rank may be on our side of it. So keep looking, and change
-- over if one turns up nearer to the flag than the chosen one was when we chose it. (Not
-- nearer than it is now: ours may have been pulled away from the flag since.)
-- An S rank only beats another mark if it's right at the flag (S.atFlag): fights pull A ranks
-- away from their flag, and waiting at the S rank would mean missing one.
local function findMark()
    local cur, curPos = nil, nil
    if trackId then
        cur = entityById(trackId)
        if cur and cur.CurrentHp > 0 then curPos = cur.Position else cur = nil end
    end
    if not cur or trackD > SAME_SPOT then
        local best, bestD, bestIdx, bestAway = nil, cur and trackD - SAME_SPOT or 2 * TARGET_RADIUS, nil, nil
        for idx = 0, Svc.Objects.Length - 1 do
            local e = Entity[idx]
            local away = markNear(e, target.x, target.z, math.min(bestD, TARGET_RADIUS))
            local dd = away and away > S.atFlag and S.is(e) and away + TARGET_RADIUS or away
            if dd and dd < bestD and e.EntityId ~= trackId then best, bestD, bestIdx, bestAway = e, dd, idx, away end
        end
        if best then
            local note = cur and (S.is(cur) and string.format("%s is here too, going for that one instead of the S rank", best.Name)
                or string.format("%s is closer to the flag (%.0fy) than %s, going for that one", best.Name, bestAway, cur.Name))
            trackId, trackIdx, trackD = best.EntityId, bestIdx, bestD
            if note then
                tgt = { done = false, errors = 0, lastSetId = nil, clears = 0 }
                log(note)
                best = entityById(trackId)                      -- the log line took a few frames
            end
            return best, bestAway
        end
    end
    if cur then return cur, dist(curPos.X, curPos.Z, target.x, target.z) end
    return nil
end

-- Targeting state. The game can drop a target that was set from far away, so we
-- keep re-applying it until it has stuck while we're within TARGET_CONFIRM yalms.
-- With AutoTarget off the mark is only identified (for the fight), not targeted.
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
    if moved then nav.Stop() end
    if bossmodOn then for _, cmd in ipairs(BOSSMOD_OFF) do yield(cmd) end end
    for _ = 1, 600 do if M.late then yield(POLL) end end  -- (see M: until that's over)
end

-- The mark being fought: "alive" and its position, "dead", or "missing" (not in the object
-- table, or it couldn't be read just now)
local function markState(id)
    local ok, state, pos = pcall(function()
        local e = entityById(id)
        if not e then return "missing" end
        if e.CurrentHp <= 0 then return "dead" end
        local p = e.Position
        return "alive", { x = p.X, z = p.Z }
    end)
    if ok then return state, pos end
    return "missing"
end

-- After the kill: a flag we took for a re-announcement of our mark, but with another living
-- mark at it (and nearer to that one than to ours), was that mark's flag. Forget it, so it
-- counts as new.
local function forgetOtherMarks(id)
    if #seen == 0 then return end
    local other = nil
    pcall(function()
        for idx = 0, Svc.Objects.Length - 1 do
            local e = Entity[idx]
            if e and e.EntityId ~= id then
                for i = #seen, 1, -1 do
                    local s = seen[i]
                    local ours = dist(s.x, s.z, target.x, target.z)
                    if fightPos then ours = math.min(ours, dist(s.x, s.z, fightPos.x, fightPos.z)) end
                    if markNear(e, s.x, s.z, math.min(TARGET_RADIUS, ours)) then
                        other = e.Name
                        table.remove(seen, i)
                    end
                end
            end
        end
    end)
    if other then log(other .. " is alive at another flag that was set meanwhile") end
end

-- Fight: BossMod on, follow the mark until it dies (or zone change / timeout), BossMod off.
-- A new flag during the fight doesn't end it: the main loop goes there after the kill.
-- patience: seconds without seeing the mark after which it counts as dead.
local function fight(id, patience)
    if not id then return end
    bossmod(true)
    if AUTO_BOSSMOD then log("BossMod on") end
    local start, why, nextFlag = now(), "timeout", false
    local missingSince, state, presses = nil, nil, M.presses
    while now() - start < FIGHT_TIMEOUT do
        yield("/wait 0.25")
        if Svc.ClientState.TerritoryType ~= target.zone then why = "left the zone" break end
        local pos
        state, pos = markState(id)
        if state == "alive" then
            fightPos, missingSince = pos, nil
        else
            -- a dead mark despawns, but one missing for a moment (a crowded fight, a failed
            -- read) isn't dead: only believe it after a second
            missingSince = missingSince or now()
            if state == "dead" or now() - missingSince >= (patience or 1) then why = "mark dead" break end
        end
        if pendingFlag() and not nextFlag then
            nextFlag = true
            if not leg.noted then leg.noted = true; log("next flag announced, finishing this fight first") end
        end
    end
    if why == "mark dead" then
        leg.killed, leg.leftS = true, nil
        M.fought = state == "dead" and M.presses == presses
        forgetOtherMarks(id)
    end
    fightPos = nil
    bossmod(false)
    log((AUTO_BOSSMOD and "BossMod off" or "fight over") .. " (" .. why .. ")")
end

-- After the final movement command: keep working on the target until it sticks,
-- learn flying speed on arrival, then keep trying TARGET_WAIT more seconds if needed.
local ARRIVE_TOL = 20
local STALL      = 3      -- seconds without getting anywhere

local function mount()
    if Svc.Condition[Mounted] then return true end
    for i = 0, 29 do
        if Svc.Condition[Mounted] then return true end
        if M.on then
            if Svc.Condition[Casting] then pcall(function() Actions.CancelCast() end) end
            return false
        end
        if (i == 0 or i == 12) and not Svc.Condition[Casting] then  -- retry once if the first press was eaten
            if MOUNT == "Mount Roulette" then yield('/gaction "Mount Roulette"')
            else yield('/mount "' .. MOUNT .. '"') end
        end
        yield(POLL)
    end
    return Svc.Condition[Mounted]
end

-- Can we get airborne here? Mounts first if needed (takes a few seconds).
local function readyToFly()
    if Svc.Condition[InCombat] or not Player.CanFly then return Svc.Condition[Mounted] and Player.CanFly end
    return mount()
end

-- Start moving to a spot beside the mark at `m`, seen from `q`. Returns the spot, or nil if
-- vnav didn't take it.
local function steerTo(m, q)
    local x, y, z = landingSpot(m.x, m.z, q.X, q.Z, nil, m.y)
    local fly = Svc.Condition[Mounted] and Player.CanFly
    return nav.PathfindAndMoveTo(Vector3(x, y or m.y, z), fly) and { x = x, y = y or m.y, z = z } or nil
end

-- ----------------------- S ranks -----------------------
-- People gather at an S rank and pull it together, so when to attack is the player's decision,
-- never ours: wait next to it, and turn BossMod on only once the player has attacked. S ranks
-- attack whoever comes within about 10y of their hitbox (which is up to 10y in radius), also
-- when flying low, so keep away from it.
-- (In a table because a Lua file can have 200 local variables, and this one is about there.)
S.gap = 20                           -- yalms from the edge of its hitbox: safe, and in casting range
S.gcdAction = 9                      -- any weaponskill or spell will do: they all share this cooldown
S.patience = 15                      -- seconds: a crowd can hide it that long

-- the radius of its hitbox
function S.reach(e)
    local ok, r = pcall(function() return e.HitboxRadius end)
    return ok and type(r) == "number" and r or 10
end

-- Has the player attacked this one? Being in combat with it as the target isn't enough: people
-- watch it while they wait, and somebody else's early pull gets everyone hit. So wait for the
-- player to use a weaponskill or spell with it as the target: for the shared cooldown to start.
-- One that's already running doesn't count (it may be BossMod's, from the last fight). A long
-- cast hits a few seconds later, so being in combat may follow.
-- Returns a function to call often: true once that has happened.
function S.attackWatch(id)
    local last, usedAt = nil, -1e9          -- last: the cooldown at the last look; false = not running
    return function()
        local ok, elapsed, onIt = pcall(function()
            local a, t = Actions.GetActionInfo(S.gcdAction), Entity.Target
            local e, total = a.RealRecastTimeElapsed, a.RealRecastTime
            -- (it isn't known if the elapsed time goes back to 0 afterwards or stays at the full time)
            return e > 0 and e < total and e, t ~= nil and t.EntityId == id
        end)
        if ok then
            local started = elapsed and last ~= nil and (last == false or elapsed < last)
            if started and onIt then usedAt = now() end
            last = elapsed or false
        end
        return Svc.Condition[InCombat] and now() - usedAt < 5
    end
end

-- Where to wait, coming from `q`: `gap` yalms from the S rank at `m`, on our side, each
-- character at its own angle. Somewhere we can walk to it from, if possible.
function S.waitingSpot(m, gap, q)
    local my = groundUnder(m.x, m.y, m.z) or m.y
    local own = SPREAD > 0 and (spreadSeed() * 2 - 1) * 45 or 0
    local base, any = math.atan(q.Z - m.z, q.X - m.x), nil
    for i = 0, 6 do                                       -- own angle, then 30, -30, 60, ... -90
        local off = own + 30 * math.ceil(i / 2) * (i % 2 == 1 and 1 or -1)
        if math.abs(off) <= 90 then                       -- never behind it: we'd fly over it
            local dx, dz = math.cos(base + math.rad(off)), math.sin(base + math.rad(off))
            local len, _, y = walkLine(m.x, my, m.z, dx, dz, gap + 1, gap)
            local x, z = m.x + dx * gap, m.z + dz * gap
            if len >= gap + 0.5 and y then return { x = x, y = y, z = z } end
            y = groundY(x, z, my + gap, 2)                -- the height closest to its own (or far below it)
            if y and (not any or math.abs(y - my) < math.abs(any.y - my)) then any = { x = x, y = y, z = z } end
        end
    end
    return any
end

-- Wait near the S rank `mark` for the player to attack it. stop(m) is asked all the time and
-- returns a reason to leave (m: where the S rank is), or nil. Returns "attacked", "dead" or that reason.
function S.gather(mark, stop)
    local id, name, mp = mark.EntityId, mark.Name, mark.Position       -- (`mark` can go stale at the next yield)
    local m = { x = mp.X, y = mp.Y, z = mp.Z }
    local gap = S.reach(mark) + S.gap
    local playerAttacks = S.attackWatch(id)
    -- Stop at once. vnavmesh can't cancel a route it's still planning and would fly it once it's ready.
    local start = now()
    while true do
        nav.Stop()
        if not nav.PathfindInProgress() or now() - start > 60 then break end
        yield(POLL)
    end
    local why = stop(m)
    if why then return why end
    log(string.format("S rank %s: waiting near it, BossMod stays off until you attack it yourself", name))
    local spot, tries, noted = nil, 0, false
    local still, stillAt = myPos(), now()                 -- where we last moved, and when
    local q = still
    local d = dist(q.X, q.Z, m.x, m.z)
    if Svc.Condition[Flying] or d > gap + 15 or (d < gap - 5 and not Svc.Condition[InCombat]) then
        spot = S.waitingSpot(m, gap, q)
        if not spot then log("no ground to wait on near it, staying here") end
        if spot and not moveTo(spot.x, spot.y, spot.z, Svc.Condition[Mounted] and Player.CanFly) then spot = nil end
    end
    local missingSince = nil
    while true do
        yield(POLL)
        why = stop(m)
        if why then
            if spot then nav.Stop() end
            return why
        end
        local ok, state, x, z = pcall(function()
            local e = entityById(id)
            if not e then return "missing" end
            if e.CurrentHp <= 0 then return "dead" end
            local p = e.Position
            return "alive", p.X, p.Z
        end)
        if ok and state == "dead" then log(name .. " is dead") return "dead" end
        if ok and state == "alive" then
            m.x, m.z, missingSince = x, z, nil
        else                                              -- a crowd can hide it for a while
            missingSince = missingSince or now()
            if now() - missingSince > S.patience then log(name .. " is gone") return "dead" end
        end
        if playerAttacks() then
            if spot then nav.Stop() end
            return "attacked"
        end
        if Svc.Condition[InCombat] and not noted then
            noted = true
            log("in combat, but you haven't attacked it: BossMod stays off")
        end
        if M.on then spot = nil end                       -- the player does the moving
        if spot then                                      -- on our way to the waiting spot
            q = myPos()
            if dist(q.X, q.Z, still.X, still.Z) > 1 or math.abs(q.Y - still.Y) > 1 or nav.PathfindInProgress() then
                still, stillAt = q, now()
            end
            local stuck = now() - stillAt > STALL
            if stuck or not nav.IsRunning() and not nav.PathfindInProgress() then
                if stuck then nav.Stop() end
                tries = tries + 1
                if dist(q.X, q.Z, spot.x, spot.z) <= 10 or tries > 2
                   or not moveTo(spot.x, spot.y, spot.z, Svc.Condition[Mounted] and Player.CanFly) then
                    spot = nil                            -- from here on, moving is up to the player
                    log(string.format("waiting %.0fy from %s", dist(q.X, q.Z, m.x, m.z), name))
                end
                still, stillAt = myPos(), now()
            end
        end
    end
end

-- Is this S rank (`fromFlag` yalms from the flag) what the flag is for? One further from it
-- may just have loaded in first: decide once we're near enough to see what's at the flag, or
-- before we'd come too close to the S rank.
function S.isFlagged(e, fromFlag)
    local q = myPos()
    return fromFlag <= 30 or dist(q.X, q.Z, target.x, target.z) <= VISIBLE_RANGE
        or e.DistanceTo <= S.reach(e) + S.gap + 15
end

-- While we wait at an S rank (at S.at): is this flag another one for it, e.g. from where somebody
-- stands? It is if it's close by and no other mark is nearer to it.
function S.ownFlag(f)
    if f.zone ~= target.zone then return false end
    if S.asked and now() - S.askedAt < 0.5 and near(f, S.asked, 0.1) then return S.answer end
    local ok, own = pcall(function()
        local d = dist(f.x, f.z, S.at.x, S.at.z)
        if d >= TARGET_RADIUS then return false end
        for idx = 0, Svc.Objects.Length - 1 do
            local e = Entity[idx]
            if markNear(e, f.x, f.z, d) and not S.is(e) then return false end
        end
        return true
    end)
    S.asked, S.askedAt, S.answer = f, now(), ok and own == true
    return S.answer
end

-- This leg's mark is an S rank, `fromFlag` yalms from the flag. True if that settles the leg;
-- false if the flag turned out to be for another mark. What makes us leave while we wait:
--  * a new flag on this map while nobody has touched the S rank: the train moves on. Once it's
--    being fought, the conductor is announcing what comes after it. And for a flag in another
--    zone we have to wait for the teleport anyway, that can just as well be here.
--  * the one we follow leaves. If the flag may not have been for the S rank: if they aren't here.
function S.leg(mark, fromFlag)
    local id, lastLook = mark.EntityId, now()
    local changes = M.changes
    local came, leaderHere = false, now()                 -- was the leader here; and when last (or nobody to follow)
    local mp = mark.Position
    leg.atS, S.at = true, { x = mp.X, z = mp.Z }
    local why = S.gather(mark, function(m)
        S.at = m
        if legInterrupted() then return "interrupted" end
        if M.changes ~= changes and not M.on then return "go" end      -- "hunt go": to the waiting spot
        local f = pendingFlag()
        if now() - lastLook > 0.5 then
            lastLook = now()
            local ok, best = pcall(findMark)
            if ok and best and best.EntityId ~= id and not S.is(best) then return "other" end
            if f and f.zone == target.zone and not (M.on and M.isOld(f)) then
                local okHp, untouched = pcall(function() local e = entityById(id) return e.CurrentHp >= e.MaxHp end)
                if okHp and untouched then return "flag" end
            end
            if f and not leg.noted then
                leg.noted = true
                log(string.format("next flag announced (zone %d), staying at the S rank for now", f.zone))
            end
            local away = S.leaderAway(m)
            if not away or away <= S.near + 15 then
                came, leaderHere = came or away ~= nil, now()
            elseif (came or fromFlag > 30) and now() - leaderHere > 3 then return "leader" end
        end
        return nil
    end)
    leg.atS = false
    if leg.ownFlag and (why == "attacked" or why == "dead") then remember(leg.ownFlag, false) end
    if why == "attacked" then
        fight(id, S.patience)
    elseif why == "dead" then
        leg.killed, leg.leftS = true, nil
        forgetOtherMarks(id)
    elseif why == "leader" then
        leg.killed, leg.notFound = true, true
        S.followOn()
    elseif why == "flag" or why == "interrupted" or why == "go" then
        leg.leftS = true
        if why == "flag" then log("new flag, leaving the S rank") end
    end
    return why ~= "other"
end

local function finish(flightStart, d0, here)
    local arrivedAt = here and now() or nil              -- here: already where we need to be
    local l = leg.land
    local dest = l and { x = l.x, y = l.y, z = l.z }                                 -- where vnav is heading
                 or { x = target.x, y = floorY(target.x, target.z), z = target.z }
    local destC = { x = target.x, y = dest.y, z = target.z }   -- what dest is beside (flag, later the mark)
    local lastSteer, repaths = -1e9, 0
    local markAt, checkedAt = nil, nil                   -- the mark's last position; where it was when we checked dest
    local landFixes = 0
    local still, stillFor, stillAt = nil, 0, now()       -- where we last moved, how long we've stood there with
                                                         -- a path running, and when we last looked
    local stalled = false                                -- vnav couldn't get us any closer
    local lastSeen, inRangeSince = -1e9, nil             -- for "mark already gone" with a flag waiting
    yield(POLL)
    for i = 0, 3000 do                                   -- up to ~5 min
        if superseded() or legInterrupted() then return end
        local q = myPos()

        -- one object-table scan every other poll, shared by targeting, steering and the gone check
        local mark, fromFlag = nil, nil
        if i % 2 == 0 then
            local okM, m, ff = pcall(findMark)
            if okM and m then
                lastSeen = now()
                if not S.is(m) then
                    local mp = m.Position
                    mark, fromFlag, markAt = m, ff, { x = mp.X, y = mp.Y, z = mp.Z }
                elseif S.isFlagged(m, ff) then
                    if S.leg(m, ff) then return end
                    q, still, flightStart = myPos(), nil, nil        -- going on to the mark at the flag
                end
            end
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

        -- Steer to the mark: once it has loaded in, its exact position beats the conductor's
        -- flag. Re-path when it's SteerDistance or more from where we're heading (flag was
        -- off, or the mob wandered / got pulled), or when we couldn't walk to it from there:
        -- a flag has no height, so near a cliff or under a bridge we'd land on the wrong
        -- level. The current path keeps running while vnav plans the new one.
        if STEER and mark and not arrivedAt and now() - lastSteer > 1
           and not nav.PathfindInProgress() then
            local m = markAt
            local off = dist(m.x, m.z, destC.x, destC.z)
            local why = nil
            if off >= STEER_DIST and dist(q.X, q.Z, m.x, m.z) > 8 then
                why = string.format("mark is %.0fy from %s", off,
                    (destC.x == target.x and destC.z == target.z) and "the flag" or "its last position")
            elseif not checkedAt or d3(m, checkedAt) >= 3 then
                if walkable(m, dest, true) then checkedAt = m
                else why = "can't walk to the mark from the landing spot (cliff, wall?)" end
            end
            if why then
                local spot = steerTo(m, q)
                lastSteer = now()
                if spot then
                    log(why .. ", heading to it")
                    dest, destC, checkedAt = spot, m, m
                end
            end
        end

        -- vnavmesh never gives up on a point it can't reach (a ledge above us on foot, a spot
        -- inside a rock); MTR plans again every 1.5 s, a few times. Close to the mark or the spot
        -- and standing still for STALL seconds (planning doesn't count): this is as far as it
        -- goes, carry on from here.
        if not still or dist(q.X, q.Z, still.X, still.Z) > 1 or math.abs(q.Y - still.Y) > 1 then
            still, stillFor = q, 0
        elseif nav.IsRunning() then
            stillFor = stillFor + math.min(now() - stillAt, 0.5)      -- (not the time spent mounting etc.)
        end
        stillAt = now()
        if not arrivedAt and stillFor > STALL
           and (dist(q.X, q.Z, dest.x, dest.z) <= ARRIVE_TOL
                or markAt and now() - lastSeen < 1 and dist(q.X, q.Z, markAt.x, markAt.z) <= 40) then
            log("not getting any closer, stopping here")
            nav.Stop()
            repaths, still, stalled = 2, nil, true
        elseif not arrivedAt and stillFor > STALL and not Svc.Condition[Mounted] then
            -- stuck on foot further away: once we're out of combat, fly from here or give up
            if not Svc.Condition[InCombat] then
                local air = readyToFly()
                if superseded() or legInterrupted() then return end
                log("can't get there on foot, " .. (air and "flying from here" or "stopping here"))
                nav.Stop()
                if air then moveTo(dest.x, dest.y or q.Y, dest.z, true) else repaths, stalled = 2, true end
            end
            still = nil
        end
        if not arrivedAt and not nav.IsRunning() and not nav.PathfindInProgress() then
            local off = dist(q.X, q.Z, dest.x, dest.z)
            if off > ARRIVE_TOL and repaths < 2 then
                -- vnav stopped well short (failed path, stuck, user input): try again
                repaths = repaths + 1
                log(string.format("vnav stopped %.0fy short, re-pathing (%d/2)", off, repaths))
                moveTo(dest.x, dest.y or q.Y, dest.z, Svc.Condition[Mounted] and Player.CanFly)
            elseif STEER and markAt and now() - lastSeen < 1 and landFixes < 2 and dist(q.X, q.Z, markAt.x, markAt.z) <= 40
                   and not walkable(markAt, { x = q.X, y = q.Y, z = q.Z }) and not (off <= 2 and checkedAt and d3(markAt, checkedAt) < 3) then
                -- we're down, but not where we can get to the mark (slid off a ledge, route
                -- ended early, mark moved): go to a spot beside it, by air if we can. If vnav
                -- got stuck, trying the same again won't help; only flying after walking might.
                local wasMounted = Svc.Condition[Mounted]
                local air = not (stalled and wasMounted) and readyToFly()
                still = nil                                             -- mounting took a while
                if superseded() or legInterrupted() then return end
                if stalled and not air then
                    landFixes = 2                                       -- as good as it gets
                else
                    landFixes = landFixes + 1
                    log(string.format("landed where I can't walk to the mark, moving next to it (%d/2)", landFixes))
                    local spot = steerTo(markAt, myPos())
                    if spot then dest, destC, checkedAt = spot, markAt, markAt end
                end
            else
                arrivedAt = now()
                local secs = flightStart and (arrivedAt - flightStart) or 0
                if LEARN and flightStart and off < 15 and secs > 3 and repaths == 0 and landFixes == 0 and stillFor < 1 then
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
    nav.Stop()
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
        if M.on then return false end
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
        while Svc.Condition[Casting] do
            if M.on then pcall(function() Actions.CancelCast() end) end
            yield(POLL)
        end
        loading = Svc.Condition[BetweenAreas]
        for _ = 1, 20 do
            if loading then break end
            yield(POLL)
            loading = Svc.Condition[BetweenAreas]
        end
        while Svc.Condition[BetweenAreas] or not Player.Available do yield(POLL) end
        if M.on and not loading then return false end
        local _, building = waitNavmesh(function() return M.on end)
        if loading then
            local s = now() - tpStart
            if not building then                          -- that's not what a teleport usually takes
                TELEPORT_TIME, teleN = blend(TELEPORT_TIME, teleN, s), teleN + 1
                saveLearned()
            end
            log(string.format("teleport took %.1fs (avg %.1fs)", s, TELEPORT_TIME))
        else
            log("teleport cast interrupted, flying from here")
        end
    else
        log("teleport didn't start, flying from here")
    end
    return cast and loading
end

-- Flag right next to us: don't travel. That's close enough that a mark at the flag would be
-- visible. If there is one, fight it (from here when it's close and we're on the ground;
-- otherwise go to a spot beside it). If there isn't, there's nothing to go to. Scan for a
-- moment first; up to TargetWait after a loading screen (`fresh`), when objects may still be
-- loading.
-- Returns true if that settled the leg.
local function closeFlag(p, d, fresh)
    if d > VISIBLE_RANGE then return false end
    waitNoPathfind()
    if nav.IsRunning() then nav.Stop() end    -- e.g. still flying from the last leg
    local mark = nil
    for i = 1, (fresh or leg.fresh) and math.max(30, TARGET_WAIT * 10) or 15 do
        if superseded() or legInterrupted() then return true end
        local okM, m, ff = pcall(findMark)
        if okM and m and S.is(m) then
            if S.leg(m, ff) then return true end
            p, okM, m = myPos(), pcall(findMark)
        end
        if okM and m then mark = m break end
        if queued and i > 20 then break end                     -- somewhere better to be
        yield(POLL)
    end
    if not mark then
        log(string.format("flag is %.0fy away and there's no hunt mark near it, staying put", d))
        leg.killed, leg.notFound = true, true
        return true
    end
    local okD, md = pcall(function() return mark.DistanceTo end)
    md = okD and md or math.huge
    local mp, q = mark.Position, myPos()
    local canWalk = walkable({ x = mp.X, y = mp.Y, z = mp.Z }, { x = q.X, y = q.Y, z = q.Z })
    if md <= 30 and not Svc.Condition[Flying] and canWalk then
        log(string.format("flag is %.0fy away and the mark is here (%.0fy): engaging without moving", d, md))
        finish(nil, 0, true)
    else
        log(string.format("flag is %.0fy away, the mark is %.0fy away%s: going next to it", d, md,
            canWalk and "" or ", not a straight walk from here"))
        if not canWalk then
            readyToFly()
            if superseded() or legInterrupted() then return true end
        end
        local x, y, z = landingSpot(mp.X, mp.Z, p.X, p.Z, nil, mp.Y)
        leg.land = { x = x, y = y, z = z }
        goTarget(Svc.Condition[Mounted] and Player.CanFly)
        finish(nil, 0)
    end
    return true
end

-- Long flight (further than NavRange): fly a terrain-following straight line right away while
-- vnav plans the whole route in the background, then switch onto that route. `p`: where we
-- are, `d`: distance to the flag. Returns false if the leg is over (new flag, zone change).
local function flyLong(p, d)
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
        local pts = {}
        local s0 = along(q.X, q.Z)
        if climbUpFirst then pts[1] = { x = q.X, y = math.max(q.Y + CLIMB_RETRY, altAt(s0)), z = q.Z } end
        local s = s0 + 30
        while s < endS do
            pts[#pts + 1] = { x = p.X + dx * s, y = altAt(s), z = p.Z + dz * s }
            s = s + WAYPOINT_EVERY
        end
        pts[#pts + 1] = { x = p.X + dx * endS, y = altAt(endS), z = p.Z + dz * endS }
        movePoints(pts, true)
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
    local land = leg.land                               -- land.y is nil if there's no floor there
    local plan = { state = "none", start = now() }      -- none | pending | ready | joined | failed
    if PLAN_AHEAD and land.y then
        plan.task = planRoute({ x = p.X, y = p.Y, z = p.Z }, land, true)
        if plan.task then
            plan.state = "pending"
            log("planning the full route in the background")
        end
    end
    local traveled = 0                                  -- along our line since the start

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
        local q = me()
        local meAlong = along(q.x, q.z)
        local function accept(c)
            -- when we're stuck, a route point further along our line than us is most
            -- likely on the other side of whatever stopped us: don't aim straight at it
            local ca = along(c.x, c.z)
            return (mode ~= "blocked" or ca <= meAlong + 20) and (mode ~= "forward" or ca >= meAlong - 10)
        end
        local bestD, bestJ, bestC = closestOnRoute(pts, q, accept, limit or (traveled * JOIN_SLACK + 150))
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
        local out = {}
        -- a straight jump to the route (MoveTo has no collision avoidance): if the ground
        -- along it is higher than the jump, go over it
        local first = j.merge or pts[j.from]
        local q = myPos()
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
                out[1] = { x = q.X, y = cy, z = q.Z }
                out[2] = { x = first.x, y = math.max(cy, first.y), z = first.z }
                log(string.format("going over Y=%.0f to reach the route", high))
            end
        end
        if j.merge then out[#out + 1] = j.merge end
        for k = j.from, #pts do out[#out + 1] = pts[k] end
        waitNoPathfind()                                -- a pending SimpleMove would override it
        movePoints(out, true)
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
        local st, pts, how = pollRoute(plan.task)
        if st == "pending" then
            if now() - plan.start > PLAN_MAX and not plan.slowLogged then
                plan.slowLogged = true
                log(string.format("background plan still running after %.0fs, still waiting for it", PLAN_MAX))
            end
            return
        end
        if st == "failed" or not pts then
            plan.state = "failed"
            log("background plan failed (" .. (pts or "couldn't read the route") .. ")")
            return
        end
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
        if superseded() or legInterrupted() then return false end
        pollPlan()
        if tryJoin(gaveUp, gaveUp and "blocked" or nil) then break end
        local state = plan.state
        local t, q = now(), myPos()
        traveled = math.max(traveled, along(q.X, q.Z))
        local r = dist(q.X, q.Z, target.x, target.z)
        local idle = not nav.IsRunning() and not nav.PathfindInProgress()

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
                movePoints({ { x = land.x, y = land.y or q.Y, z = land.z } }, true)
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
                            local cy = q.Y + CLIMB_RETRY
                            movePoints({ { x = q.X, y = cy, z = q.Z }, { x = land.x, y = cy, z = land.z },
                                         { x = land.x, y = land.y or q.Y, z = land.z } }, true)
                        else
                            sendPath(q, true)
                        end
                        hist, graceUntil = {}, now() + STUCK_GRACE
                    end
                end
            end
        end
    end

    local here = myPos()
    local nearFlag = dist(here.X, here.Z, target.x, target.z) < 40
    local headingIn = directSent and (nav.IsRunning() or nav.PathfindInProgress())
    if plan.state ~= "joined" and plan.state ~= "pending" and not nearFlag and not headingIn then
        -- No usable background plan: hand over the old way. Plan from a point
        -- PLAN_LEAD seconds ahead on our line, keep flying straight while it plans,
        -- then switch to the finished path; if that fails too, a plain vnav path.
        local q = myPos()
        local speed = FLY_SPEED * 1.4                  -- effective -> rough raw speed
        if #hist >= 2 then
            local o, nh = hist[1], hist[#hist]
            if nh.t > o.t then speed = math.max(5, dist(o.x, o.z, nh.x, nh.z) / (nh.t - o.t)) end
        end
        local rq = dist(q.X, q.Z, target.x, target.z)
        local lead = gaveUp and 0 or math.min(speed * PLAN_LEAD, math.max(0, rq - 50))
        local hx, hz = (target.x - q.X) / math.max(rq, 1), (target.z - q.Z) / math.max(rq, 1)
        local from = { x = q.X + hx * lead, y = q.Y, z = q.Z + hz * lead }

        local switched, task, why = false, nil, "no flag floor point"
        if land.y then task, why = planRoute(from, land, true) end
        if task then
            local t0 = now()
            why = "timed out"
            -- vnav can't cancel a query, so a new one would only run after this one:
            -- wait for it (we keep flying meanwhile)
            for _ = 1, 450 do                            -- up to ~45 s
                if superseded() or legInterrupted() then return false end
                local st, pts, _, raw = pollRoute(task)
                if st == "failed" then why = pts break end
                if st == "ready" then
                    -- we kept flying while it planned: join it where we are now,
                    -- not at its start (vnav never skips waypoints)
                    local note = ""
                    if pts then
                        waitNoPathfind()
                        local j = planJoin(pts, "forward", math.huge)
                        sendJoin(j, pts)
                        note = string.format(", joined %.0fy from you, skipped %d of %d", j.dist, j.skipped, #pts)
                    else
                        waitNoPathfind()
                        follow(raw, true)
                    end
                    switched = true
                    log(string.format("vnav path ready in %.1fs (planned %.0fy ahead%s)", now() - t0, lead, note))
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
            nav.Stop()
            goTarget(true)
        end
    end
    return true
end

-- The leg after the stop button: the player does the moving (or doesn't). Target the mark once it's in
-- sight, and fight once they're next to it and on the ground. An S rank: S.leg() waits for their attack.
-- Ends when the mark is dead or not there, with "hunt go", or with a new flag (the mark comes first if
-- it's in sight). For a flag that was posted before the stop, also when the player went to that one.
function M.leg()
    leg.manual = true
    local start, last, goneSince, thereSince = now(), nil, nil, nil    -- last: the mark, where we last saw it
    while M.on and now() - start < ZONE_WAIT do
        local f, q, zone = pendingFlag(), Entity.Player and myPos(), Svc.ClientState.TerritoryType
        local here = q and zone == target.zone and not Svc.Condition[BetweenAreas]
        local mark, fromFlag = nil, nil
        if here then
            if last then
                local state = markState(last.id)
                goneSince = state == "missing" and dist(q.X, q.Z, last.x, last.z) < VISIBLE_RANGE and (goneSince or now()) or nil
                if state == "dead" or goneSince and now() - goneSince > 2 then
                    log("the mark is dead")
                    leg.killed, leg.leftS = true, nil
                    forgetOtherMarks(last.id)
                    return
                end
            end
            local ok, m, ff = pcall(findMark)
            if ok and m and (not S.is(m) or S.isFlagged(m, ff)) then mark, fromFlag = m, ff end
            local there = dist(q.X, q.Z, target.x, target.z) <= VISIBLE_RANGE
            if mark or there then leg.reached = true end
            thereSince = there and not mark and (thereSince or now()) or nil
            if thereSince and now() - thereSince > TARGET_WAIT then
                log("the mark isn't here")
                leg.killed, leg.notFound = true, true
                return
            end
        end
        if f and not M.isOld(f) and (SWITCH_NOW or not mark) then break end
        if f and not mark then
            if zone == f.zone and not Svc.Condition[BetweenAreas] then
                if zone ~= target.zone then
                    if zone ~= leg.startZone or now() - start > 10 then break end
                elseif q and dist(q.X, q.Z, f.x, f.z) < math.min(100, dist(q.X, q.Z, target.x, target.z)) then break end
            end
        end
        if mark and S.is(mark) then
            S.leg(mark, fromFlag)
            if leg.killed or f and not M.isOld(f) then return end
        elseif mark then
            local id, there = mark.EntityId, mark.DistanceTo <= 30 and not Svc.Condition[Flying]
            local mp, cur = mark.Position, Entity.Target
            last = { id = id, x = mp.X, z = mp.Z }
            -- (until we're there, only once: the player may want to look at something else)
            if there or tgt.lastSetId ~= id or cur and cur.EntityId == id then targetStep(there, mark, fromFlag) end
            if there and tgt.done then
                fight(id)
                if leg.killed then return end
                tgt = { done = false, errors = 0, lastSetId = nil, clears = 0 }
            end
        end
        yield(POLL)
    end
    leg.leftS = true                                      -- we left the mark alive: its flag still counts when posted again
end

-- One leg: get from wherever we are to `target`, target the mark, fight it.
-- Every `return` inside ends the leg; the main loop below decides what's next.
local function handle()
    moved = true
    bossmod(false)                                            -- never fight trash on the way

    -- ----------------------- 1. wait until on the flag's map -----------------------
    -- a path from before would cancel the teleport, or keep us from mounting after a loading screen
    local stopNav = Svc.ClientState.TerritoryType ~= target.zone or Svc.Condition[BetweenAreas]
    local waitStart, waitNoted = now(), false
    leg.waitingForZone = true
    while Svc.ClientState.TerritoryType ~= target.zone
          or Svc.Condition[BetweenAreas] or not Player.Available do
        leg.fresh = true                                      -- objects may still be loading when we get there
        if superseded() then return end
        if stopNav and not nav.PathfindInProgress() then  -- a path still being planned starts once it's ready
            stopNav = false
            if nav.IsRunning() then nav.Stop() end
        end
        if not waitNoted and now() - waitStart > 5 then
            waitNoted = true
            log(string.format("waiting to arrive in the flag's zone (%d)", target.zone))
        end
        if now() - waitStart > ZONE_WAIT then
            log("gave up waiting to arrive in the flag's zone")
            return
        end
        yield(POLL)
    end
    leg.waitingForZone, leg.reached = false, true

    -- ----------------------- 2. navmesh loaded (and really this zone's) -----------------------
    if not waitNavmesh(superseded) then return end

    -- where we are and how far the flag is; nil if the leg is over (new flag, loading screen)
    local function whereAmI()
        if superseded() or legInterrupted() then return nil end
        local q = myPos()
        return q, dist(q.X, q.Z, target.x, target.z)
    end
    local p, d = whereAmI()
    if not p or closeFlag(p, d, false) then return end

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
                local okM, m, ff = pcall(findMark)
                if okM and m and S.is(m) then
                    if S.isFlagged(m, ff) then
                        if S.leg(m, ff) then return end
                        goTarget(false)
                    end
                elseif okM and m and m.DistanceTo <= TARGET_CONFIRM * 2 then
                    log("the mark is right here, engaging")
                    finish(nil, 0)
                    return
                end
            end
            yield(POLL)
        end
        waitNoPathfind()
        nav.Stop()
        p, d = whereAmI()
        if not p or closeFlag(p, d, false) then return end
    end

    -- ----------------------- short hop: just walk -----------------------
    local flagY = floorY(target.x, target.z)
    if d < WALK_ONLY and (flagY == nil or math.abs(flagY - p.Y) < 10) then
        log(string.format("%.0fy away, walking", d))
        setLanding(p)
        waitNoPathfind()
        goTarget(false)
        finish(nil, 0)
        return
    end

    -- ----------------------- 4. fly from here, or teleport within this map first? -----------------------
    local directTime, directClimb = routeTimeTo(p.X, p.Y, p.Z, target.x, flagY, target.z, "direct")
    local bestAeth, bestName, bestTime = pickTeleport(target.zone, target.x, flagY, target.z, directTime)
    log(string.format("direct %.0fs (%.0fy away, climb %.0fy) -> %s", directTime, d, directClimb,
        bestAeth and string.format("teleport to %s (%.0fs)", bestName, bestTime) or "fly directly"))

    if bestAeth then
        local went = teleportTo(bestAeth)
        p, d = whereAmI()
        if not p or (went and closeFlag(p, d, true)) then return end
    end

    -- ----------------------- 5. mount -----------------------
    local mounted = mount()

    -- ----------------------- 6. go -----------------------
    waitNoPathfind()
    p, d = whereAmI()                                          -- a loading screen may have started meanwhile
    if not p then return end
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
        -- long flight: fly a straight line now while vnav plans the real route
        local okList, wp = pcall(function() return ListV3() end)
        local okVec = Vector3 ~= nil and pcall(function() return Vector3(0, 0, 0) end)
        if not ListV3 or not okList or not wp or not okVec then
            log("couldn't build a waypoint list, falling back to vnav")
            goTarget(true)
        elseif not flyLong(p, d) then
            return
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
local LAND_SECONDS  = 12     -- time to land beside a leader on the ground before settling for the air
local TP_FOLLOW_MIN = 300    -- only consider teleporting when the leader is further than this
S.near = 45                  -- a leader who stops this close to an S rank is waiting for it (until this + 15)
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

-- For S.leg(): how far the one we follow (or would follow) is from `m`. nil if there's nobody, or
-- they're in another zone (died, teleported): we couldn't follow them there anyway.
-- noteLeader: the focus target is only known while they're nearby, so remember who it was.
function S.noteLeader()
    local ok, fo = pcall(function() return Entity.FocusTarget end)
    if ok and isPlayer(fo) and fo.Name ~= myName() then S.leader = fo.Name end
end
function S.leaderAway(m)
    if not FOLLOW then return nil end
    S.noteLeader()
    local name = S.leader or currentLeader
    local L = name and leaderInfo(name)
    if not L then return nil end
    return L.zone == Svc.ClientState.TerritoryType and dist(L.x, L.z, m.x, m.z) or nil
end
function S.followOn()
    currentLeader = S.leader or currentLeader
    log(tostring(currentLeader) .. " isn't at the S rank, following them")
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

-- Follow until a new flag (one that isn't settled), and return it. allowSaved: may use the
-- saved name (only at the start of a run, never to pull a plain hunt run into following
-- someone). Returns nil if there's nobody to follow.
local function followLeader(allowSaved)
    if not FOLLOW then return nil end
    local myself = myName()
    local name, why = nil, "focus target"
    local okF, fo = pcall(function() return Entity.FocusTarget end)
    if okF and isPlayer(fo) and fo.Name ~= myself then
        name = fo.Name
    elseif currentLeader and leaderInfo(currentLeader) then
        name, why = currentLeader, "as before"
    elseif allowSaved then
        local s = savedLeader()
        if s and s ~= myself and leaderInfo(s) then name, why = s, "followed last time" end
    end
    if not name then return nil end
    currentLeader, moved, leg.over = name, true, true
    saveLeader(name)
    local lastSave = now()
    log("no new flag: following " .. name .. " (" .. why .. ")")
    bossmod(false)

    local fighting, calmSince, lastSync, syncTries, lastPlan = false, nil, -1e9, 0, -1e9
    local plan = nil                     -- { task, fly, dest, zone, t0 } while vnav plans the way
    local dest, destFly = nil, nil       -- where the running path goes
    local lastNote = nil
    local trail = {}                     -- leader positions over the last ~1.5 s (are they moving?)
    local holding = false                -- we're with the leader and stopped
    local lastTpCheck, lastTp = -1e9, -1e9
    local landSince = nil
    local sLookedAt, joinedS = -1e9, nil                   -- S ranks: last look for one, and the one the player attacked
    local reachAt, reach = -1e9, true    -- can we walk straight to them? (checked twice a second)
    local function say(key, msg) if lastNote ~= key then lastNote = key; log(msg) end end

    -- vnav plans from where we are when asked and then follows the path from its first
    -- point, while we keep moving on the old path: start the new path where we are now
    -- (after the closest route segment). Plans that are out of date are dropped.
    local function pollPlan(L)
        if not plan then return end
        local st, pts, _, raw = pollRoute(plan.task)
        if st == "pending" then
            if now() - plan.t0 > PLAN_MAX then plan = nil end     -- never came back: plan again
            return
        end
        local p0 = plan
        plan = nil
        if st == "failed" then say("noroute", "no route to " .. name) return end
        local d = dist(L.x, L.z, p0.dest.x, p0.dest.z)
        if p0.zone ~= Svc.ClientState.TerritoryType or d > 30 then return end   -- they moved on
        waitNoPathfind()
        local going
        if pts then
            local _, j = closestOnRoute(pts, me())
            local rest = {}
            for i = math.min(j + 1, #pts), #pts do rest[#rest + 1] = pts[i] end
            going = movePoints(rest, p0.fly)
        else
            going = follow(raw, p0.fly)
        end
        if going then dest, destFly = p0.dest, p0.fly end
    end

    -- a living S rank near (x, z), other than the one the player attacked
    local function sRankNear(x, z)
        local best, bestD = nil, S.near
        for idx = 0, Svc.Objects.Length - 1 do
            local e = Entity[idx]
            local dd = markNear(e, x, z, bestD)
            if dd and S.is(e) and e.EntityId ~= joinedS then best, bestD = e, dd end
        end
        return best
    end

    -- An S rank that rules out fighting: BossMod could attack it. It's near one of us, or the
    -- leader's target, or our own.
    local function sInTheWay(L, q, sameZone)
        local function s(e) return e and S.is(e) and e.CurrentHp > 0 and e.EntityId ~= joinedS and e or nil end
        return s(sameZone and L.obj and L.obj.Target) or s(Entity.Target) or sRankNear(q.X, q.Z)
            or sameZone and sRankNear(L.x, L.z) or nil
    end

    -- Wait at the S rank as long as the leader does. (The leader attacking it isn't our cue either.)
    local function waitAtS(mark)
        local why, id, changes = nil, mark.EntityId, M.changes
        plan, dest, holding, lastNote = nil, nil, false, nil
        why = S.gather(mark, function(m)
            local f = getFlag()
            if f and not isSettled(f) then return "flag" end
            if M.changes ~= changes and not M.on then return "go" end
            if Svc.Condition[BetweenAreas] or not Player.Available or Entity.Player == nil then return "loading" end
            if now() - lastSave > 10 then lastSave = now(); saveLeader(name) end
            local ok, fo2 = pcall(function() return Entity.FocusTarget end)
            if ok and isPlayer(fo2) and fo2.Name ~= name and fo2.Name ~= myself then return "leader" end
            local L = leaderInfo(name)
            if not L or L.zone ~= Svc.ClientState.TerritoryType or dist(L.x, L.z, m.x, m.z) > S.near + 15 then return "leader" end
            return nil
        end)
        joinedS, trail = why == "attacked" and id or nil, {}
    end

    local function onGround(L)
        local gy = groundY(L.x, L.z, L.y + 5, 5)
        return gy ~= nil and L.y - gy <= 3
    end

    local function stopMoving()
        plan, dest = nil, nil
        -- (MTR re-plans by itself when it's stuck: then it's planning, not running)
        if nav.IsRunning() or nav.PathfindInProgress() then nav.Stop() end
    end

    local function step()
        local f = getFlag()
        if not isSettled(f) and f then return f end          -- a new flag: go hunt it
        if Svc.Condition[BetweenAreas] or not Player.Available or Entity.Player == nil then return end
        local q = myPos()
        if now() - lastSave > 10 then lastSave = now(); saveLeader(name) end

        -- focus moved to another player: follow them instead
        local okF2, fo2 = pcall(function() return Entity.FocusTarget end)
        if okF2 and isPlayer(fo2) and fo2.Name ~= name and fo2.Name ~= myself then
            name, lastNote, currentLeader, trail = fo2.Name, nil, fo2.Name, {}
            saveLeader(name)
            log("now following " .. name)
        end

        local L = leaderInfo(name)
        local sameZone = L ~= nil and L.zone == Svc.ClientState.TerritoryType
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

        -- an S rank where the leader stopped: they're gathering
        if not fighting and sameZone and #trail > 0 and t - trail[1].t > 0.5 and leaderSpeed < 2 and t - sLookedAt >= 0.5 then
            sLookedAt = t
            local okS, s = pcall(sRankNear, L.x, L.z)
            if okS and s then waitAtS(s) return end
        end
        -- one shows up in the middle of another fight, or the leader turns to one: stop fighting
        if fighting and t - sLookedAt >= 0.5 then
            sLookedAt = t
            local okS, s = pcall(sInTheWay, L, q, sameZone)
            if okS and s then
                local sName = s.Name
                fighting = false
                bossmod(false)
                log(string.format("S rank %s is here: BossMod off until you attack it yourself", sName))
                return
            end
        end

        -- fight alongside the leader: when we're in combat, or they're fighting near us
        -- (on the ground, or right next to them if we're still in the air)
        local leaderFighting = false
        if sameZone and L.obj then pcall(function() leaderFighting = L.obj.IsInCombat end) end
        local flying = Svc.Condition[Flying]
        -- Still in the air near a leader who's on the ground: finish the flight first (it ends
        -- on the ground beside them). Stopping or fighting now would leave us hovering.
        -- The same on foot, before a fight, while we can't walk straight to them (cliff, wall).
        local landing = flying and d < ENGAGE_RANGE * 1.5 and onGround(L)
        if not landing and not flying and not Svc.Condition[InCombat] and not fighting and not holding and d3 <= FOLLOW_DIST * 2 then
            if t - reachAt >= 0.5 then reachAt, reach = t, walkable(L, { x = q.X, y = q.Y, z = q.Z }) end
            landing = not reach and onGround(L)
        end
        landSince = landing and (landSince or t) or nil
        if landing and t - landSince > LAND_SECONDS then landing = false end    -- can't: settle for where we are
        local join = not landing and (Svc.Condition[InCombat]
            or (leaderFighting and ((d < ENGAGE_RANGE and not flying) or d3 <= FOLLOW_DIST * 2)))
        if join and not fighting then
            -- never next to an S rank: getting hit by it isn't the player's decision to attack
            local okS, s = pcall(sInTheWay, L, q, sameZone)
            join = okS and not s
        end
        if join then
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
                    if lt and lt.IsHostile and lt.CurrentHp > 0 and (lt.EntityId == joinedS or not S.is(lt))
                       and (cur == nil or cur.CurrentHp <= 0 or not cur.IsHostile) then
                        lt:SetAsTarget()
                    end
                end)
            end
            -- the fight moved away from us: go back to the leader
            if sameZone and d > FIGHT_STAY and not Svc.Condition[Casting] and not nav.IsRunning()
               and not nav.PathfindInProgress() then
                local fly = Svc.Condition[Mounted] and Player.CanFly
                nav.PathfindAndMoveTo(Vector3(L.x, L.y, L.z), fly)
            end
            return
        end
        if fighting then
            calmSince = calmSince or now()
            if now() - calmSince < CALM_SECONDS then return end    -- between pulls
            fighting, joinedS = false, nil
            bossmod(false)
            log("fight over" .. (AUTO_BOSSMOD and ", BossMod off" or ""))
        end

        if M.on then plan, dest, holding, lastNote = nil, nil, false, nil return end

        local okHp, hp = pcall(function() return Entity.Player.CurrentHp end)
        if okHp and hp == 0 then stopMoving() say("dead", "you're down, waiting") return end
        if not L then stopMoving() say("lost", "can't see " .. name .. " (not nearby and not in your party)") return end
        if not sameZone then stopMoving() say("zone", name .. " is in another zone, waiting") return end

        -- follow: stop near the leader once they've stopped too; set off again when they're
        -- twice FollowDistance away (no stop-and-go while they're on the move)
        pollPlan(L)
        if not landing then
            if holding and d3 <= FOLLOW_DIST * 2 then return end
            holding = false
            if d3 <= FOLLOW_DIST and leaderSpeed < 2 then
                stopMoving()
                holding = true
                say("near", "with " .. name)
                return
            end
            if d3 <= FOLLOW_DIST then return end      -- with them, and they're moving: keep going
        end
        holding = false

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
        local running = nav.IsRunning() or nav.PathfindInProgress()
        local drift = dest and dist(dest.x, dest.z, L.x, L.z) or math.huge
        if not plan and now() - lastPlan > 1.5 and not nav.PathfindInProgress()
           and (not running or not dest or drift > math.max(10, d * 0.15) or destFly ~= fly) then
            lastPlan = now()
            -- beside them on the ground; straight to them if they're in the air
            local sx, sy, sz = L.x, L.y, L.z
            if onGround(L) then
                sx, sy, sz = landingSpot(L.x, L.z, q.X, q.Z, math.min(SPREAD, FOLLOW_DIST * 0.7), L.y)
            end
            local task = planRoute({ x = q.X, y = q.Y, z = q.Z }, { x = sx, y = sy or L.y, z = sz }, fly)
            if task then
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
            nav.Stop()                  -- don't fly on (it would cancel a teleport)
            if fighting then bossmod(false) end
            log(string.format("new flag (zone %d): hunting it, then back to following %s", f.zone, name))
            return f
        end
    end
end

-- ----------------------- main loop -----------------------
do  -- (the metadata can't say "one of these two", so SND doesn't check this for us)
    local start = now()
    while not answers() do
        if now() - start > 10 then                           -- one of them may just be loading
            yield("/echo [Hunt] HuntFlag needs vnavmesh or MappingTheRealm (2.0 or newer), and neither answers. Enable one of them. With MappingTheRealm, vnavmesh has to be disabled.")
            return
        end
        yield("/wait 0.5")
        wakeMTR()
    end
end
if idleStart then
    -- nothing new to hunt: follow
    settle(lastFlags)
    local f = followLeader(true)
    if not f then
        if not target then yield("/echo [Hunt] No flag set.") end
        return
    end
    target = f
    M.nextFlag(f)
end
-- hunt (one leg per flag), then follow the focus target until the next flag
while true do
    while true do
        tgt = { done = false, errors = 0, lastSetId = nil, clears = 0 }
        fightPos, trackId, trackIdx, trackD = nil, nil, nil, nil
        leg = { startZone = Svc.ClientState.TerritoryType, noted = false, killed = false, interrupted = false }
        touch(true)
        S.noteLeader()
        local changes = M.changes
        if M.on then M.leg() else handle() end
        local f = pendingFlag()
        if M.changes ~= changes and not leg.killed then
            -- told to stop or to go on: the same flag, the other way
        elseif not f and leg.interrupted and not leg.killed then
            log("redoing the leg after the interruption")
        else
            if not f then                                    -- last chance for a flag set just now
                yield("/wait 1")
                f = pendingFlag()
            end
            if not f then break end
            log(string.format("next flag: zone %d (%.0f, %.0f)", f.zone, f.x, f.z))
            -- a flag we never got to can still come back, and so can that of an S rank we left alive
            if leg.reached and not leg.leftS then settle(legFlags()) end
            target, seen, queued = f, {}, nil
            M.nextFlag(f)
        end
    end
    if leg.reached then touch(true)
    else writeNums(STATE_FILE, target.zone, target.x, target.z, 0, 0) end   -- never got there: don't block a re-run

    -- hunt done: follow again until the next flag. What we just hunted stays ignored if it's
    -- re-posted or simply still on the map; anything else is new.
    settle(legFlags())
    leg.over = true
    local f = followLeader(false)
    while not f and M.late do                             -- (the run can't end yet, see M)
        yield(POLL)
        f = getFlag()
        if isSettled(f) then f = nil end
    end
    if not f then break end
    target, seen, queued = f, {}, nil
    M.nextFlag(f)
end
