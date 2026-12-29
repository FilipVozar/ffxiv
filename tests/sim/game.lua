-- A fake game + SND + vnavmesh, just enough of each to run the real macro unmodified.
-- Loaded by simlib.py into a fresh Lua 5.4 state for every scenario.
--
-- Everything here is a global, so a scenario can read or replace any of it:
--   clock                 seconds since the start; tick() advances it by 0.05
--   px, py, pz, zone      where we are (ground is at y = 60)
--   moving, wps           vnav's current path (list of waypoints)
--   loading, playerGone   loading screen (condition 45); no player object
--   combatUntil, bossOn   in combat until this time; are the BossMod presets on
--   mobs[slot]            the object table, see addMob() and addS()
--   attack()              the player presses an attack: starts the global cooldown (and combat)
--   chat(text)            the player types this (e.g. "hunt stop") as /echo
--   Flag, Instances.Map   the map flag
--   log                   every command the macro yielded, with its time
--   at(t, fn)             run fn at time t
clock = 0; log = {}
local function V(x, y, z) return { X = x, Y = y, Z = z } end
Vector3 = V
os.clock = function() return clock end
os.time = function() return math.floor(clock) end
os.getenv = function() return TEMPDIR end

px, py, pz = 0, 60, 0
zone = 100
moving = false; wps = {}
bossOn = false; combatUntil = -1
loadRange = 120          -- mobs further away than this aren't in the object table

-- ---------------------------------------------------------------- SND
Config = {
    GetBool = function(n, d) local v = CFG[n] if v == nil then return d end return v end,
    GetFloat = function(n, d) return CFG[n] or d end,
    GetString = function(n, d) return CFG[n] or d end,
}
Flag = { TerritoryId = 100, XFloat = 300, YFloat = 0 }      -- YFloat is the world's Z
Instances = { Map = { IsFlagMarkerSet = true, Flag = Flag },
              Telepo = { GetAetherytePosition = function() return V(-9999, 0, 0) end } }
Svc = {
    ClientState = setmetatable({}, { __index = function(_, k) if k == "TerritoryType" then return zone end end }),
    Condition = setmetatable({}, { __index = function(_, k)
        if k == 4 then return true end                                    -- Mounted
        if k == 26 then return bossOn or clock < combatUntil end          -- InCombat
        if k == 45 then return loading or false end                       -- BetweenAreas
        return false end }),
    AetheryteList = {}, Objects = { Length = 10 },
}
Player = { Available = true, CanFly = true }
gcdAt = -99
gcdIdle = 0              -- what the elapsed time reads as while the cooldown isn't running (0 or 2.5, we don't know)
Actions = { Teleport = function() end,
            GetActionInfo = function(id) return { RealRecastTimeElapsed = clock - gcdAt < 2.5 and clock - gcdAt or gcdIdle, RealRecastTime = 2.5 } end }
curTarget = nil
mobs = {}

-- a hunt mark at (x, 60, 0) in zone z
function addMob(slot, name, id, z, x, hp)
    local o = { Name = name, Type = "BattleNpc", EntityId = id, zone = z, Position = V(x, 60, 0),
                CurrentHp = hp, MaxHp = hp, IsTargetable = true, IsHostile = true, HuntRank = 2, HitboxRadius = 5 }
    o.SetAsTarget = function(self) curTarget = self end
    mobs[slot] = setmetatable(o, { __index = function(t, k)
        if k == "DistanceTo" then return math.sqrt((t.Position.X - px)^2 + (t.Position.Z - pz)^2) end end })
end
-- An S rank. S ranks attack whoever comes within 10 y of their hitbox: closestToS is the closest we got to that edge.
closestToS = 999
function addS(slot, name, id, x, hitbox)
    addMob(slot, name, id, 100, x, 100)
    local s = mobs[slot]
    s.HuntRank, s.HitboxRadius = 3, hitbox or 9
    local t = tick
    tick = function() t()
        if mobs[slot] == s and s.CurrentHp > 0 and s.zone == zone then closestToS = math.min(closestToS, s.DistanceTo - s.HitboxRadius) end
    end
end
function attack(mob)
    curTarget = mob; gcdAt = clock; combatUntil = clock + 5
    if mob then mob.CurrentHp = mob.CurrentHp * 0.99 end
end
Entity = setmetatable({}, { __index = function(_, k)
    if k == "Player" then if playerGone then return nil end return { Name = playerName, Position = V(px, py, pz) } end
    if k == "Target" then return curTarget end
    if type(k) == "number" then
        local m = mobs[k]
        if m and m.zone == zone and math.abs(m.Position.X - px) < loadRange then return m end
    end
end })

-- .NET types: only List<Vector3> exists here (no Stopwatch, so the macro uses os.clock)
luanet = { load_assembly = function() end, import_type = function(n)
    if n:find("List") then return function()
        local o = { items = {} }
        o.Add = function(self, v) self.items[#self.items + 1] = v end
        return o
    end end
end }

-- ---------------------------------------------------------------- vnavmesh
-- What a macro gets from a call that fails (no plugin, or it throws): no Lua error! SND's NLua 1.7.9
-- loses .NET errors inside a coroutine. The call returns its own last argument, or itself.
function callFails(...)
    local n = select("#", ...)
    if n == 0 then return callFails end
    return (select(n, ...))
end
IPC = { IsInstalled = function(name) return name == "vnavmesh" end, vnavmesh = {
    IsReady = function() return true end,
    BuildProgress = function() return buildProgress or -1 end,
    PathfindInProgress = function() return false end,
    IsRunning = function() return moving end,
    Stop = function() moving = false end,
    PointOnFloor = function(p) return V(p.X, 60, p.Z) end,
    NearestPoint = function(p, _, ey) return math.abs(p.Y - 60) <= ey and V(p.X, 60, p.Z) or nil end,
    MoveTo = function(list) wps = {} for _, v in ipairs(list.items) do wps[#wps + 1] = v end moving = true end,
    PathfindAndMoveTo = function(v, fly)
        if (refuseUntil or -1) > clock then return false end
        wps = { V(v.X, v.Y or 60, v.Z) }; moving = true
        return true
    end,
    Pathfind = function(f, t) return { IsCompleted = true, Result = { Count = 1, items = { t } } } end,
} }

-- a planned route as vnav returns it (0-based). mode: which way of reading it works
function mkRoute(points, mode)
    local r = { Count = #points, items = points }
    if mode == "indexer" or mode == nil then for i, v in ipairs(points) do r[i - 1] = v end end
    if mode == "get_Item" then r.get_Item = function(self, i) return points[i + 1] end end
    if mode == "array" then r.ToArray = function(self) local a = {} for i, v in ipairs(points) do a[i - 1] = v end return a end end
    return r
end

-- Pathfind takes `delay` seconds and returns routeFn(from, to); nil = no route
pathfindCalls = 0
function usePlanner(delay, routeFn)
    IPC.vnavmesh.Pathfind = function(from, to, fly)
        pathfindCalls = pathfindCalls + 1
        local st, f = clock, { X = from.X, Y = from.Y, Z = from.Z }
        return setmetatable({}, { __index = function(_, k)
            if k == "IsCompleted" then return clock - st >= delay end
            if k == "Result" then local r = routeFn(f, to); if not r then error("no path") end return r end end })
    end
end

-- Like the real vnav: one query at a time, later ones wait. costFn(from, to) = seconds.
function useQueue(costFn, routeFn)
    local busyUntil, pending = 0, nil
    cancelPending = function() pending = nil end                         -- MTR can, vnavmesh can't
    local function enqueue(f, to)
        local fin = math.max(clock, busyUntil) + costFn(f, to)
        busyUntil = fin
        return fin
    end
    IPC.vnavmesh.Pathfind = function(from, to, fly)
        pathfindCalls = pathfindCalls + 1
        local f = { X = from.X, Y = from.Y, Z = from.Z }
        local fin = enqueue(f, to)
        return setmetatable({}, { __index = function(_, k)
            if k == "IsCompleted" then return clock >= fin end
            if k == "Result" then local r = routeFn(f, to); if not r then error("no path") end return r end end })
    end
    IPC.vnavmesh.PathfindAndMoveTo = function(v, fly)
        if pending then return false end
        local f = { X = px, Y = py, Z = pz }
        pending = { fin = enqueue(f, v), f = f, to = v }
        return true
    end
    IPC.vnavmesh.PathfindInProgress = function() return pending ~= nil end
    local oldTick = tick
    tick = function()
        if pending and clock >= pending.fin then
            wps = {}
            for _, v in ipairs(routeFn(pending.f, pending.to).items) do wps[#wps + 1] = v end
            moving, pending = true, nil
        end
        oldTick()
    end
end

-- We stand on real ground: levelAt(x, z) = its height, or nil for a hole or inside a rock.
-- On foot, ledges over 1 y and rocks stop us. vnav never gives up on a point that can't be
-- reached (inside the ground, or up a ledge on foot): it stays "running", as in the game.
function useGround(levelAt)
    local lastY, ground = -1000, 60                                      -- ground: last real height below us
    local function onFoot() return not Svc.Condition[4] end
    unreachable = function(w)
        local g = levelAt(w.X, w.Z)
        return g == nil or w.Y < g - 0.5 or (onFoot() and math.abs(g - (levelAt(px, pz) or py)) > 1)
    end
    local walls = wallBlock
    wallBlock = function(x, z)
        if walls and walls(x, z) then return true end
        if not onFoot() then return false end
        local a, b = levelAt(px, pz), levelAt(x, z)
        return b == nil or (a ~= nil and b - a > 1)
    end
    local oldTick = tick
    tick = function()
        local going, to = moving, wps[#wps]
        oldTick()
        if going then                                                    -- hover only where the route really ended
            local there = not moving and to and math.abs(px - to.X) + math.abs(pz - to.Z) < 0.1
            lastY = there and to.Y or -1000
        end
        ground = levelAt(px, pz) or ground
        local g = ground
        if (moving or replanning) and not onFoot() then py = g + 30      -- in flight
        else py = (not onFoot() and lastY - g > 0.5 and lastY - g < 30) and lastY or g end    -- can end up hovering
    end
end

-- Uneven ground with an idealised mesh: nothing within 0.5 y of a hole or a step. The lookups
-- search a box around the point. (tests/realmesh.py does this with a real navmesh.)
function useTerrain(levelAt)
    useGround(levelAt)
    local function mesh(x, z)
        local h = levelAt(x, z)
        if not h then return nil end
        for _, d in ipairs({ { 0.5, 0 }, { -0.5, 0 }, { 0, 0.5 }, { 0, -0.5 } }) do
            local n = levelAt(x + d[1], z + d[2])
            if not n or math.abs(n - h) > 0.9 then return nil end        -- 0.5 y at up to 55 degrees, plus a step
        end
        return h
    end
    onMesh = mesh
    IPC.vnavmesh.PointOnFloor = function(p, _, e)
        local best = nil                                                 -- the highest around, wherever that is
        for ix = -2, 2 do for iz = -2, 2 do
            local x, z = p.X + ix * e / 2, p.Z + iz * e / 2
            local h = mesh(x, z)
            if h and h <= p.Y and (not best or h > best.Y or h == best.Y and ix == 0 and iz == 0) then best = V(x, h, z) end
        end end
        return best
    end
    IPC.vnavmesh.NearestPoint = function(p, e, ey)
        local best, bestD = nil, math.huge
        for ix = -4, 4 do for iz = -4, 4 do
            local x, z = p.X + ix * e / 4, p.Z + iz * e / 4
            local h = mesh(x, z)
            if h and math.abs(h - p.Y) <= ey then
                local d = (x - p.X)^2 + (z - p.Z)^2 + math.max(0, math.abs(h - p.Y) - (ix == 0 and iz == 0 and 0.5 or 0))^2
                if d < bestD then best, bestD = V(x, h, z), d end
            end
        end end
        return best
    end
end

-- One aetheryte ("Camp") in zone 100 at x = ax. Teleporting there takes 4 s.
function useAetheryte(ax)
    tpCount = 0
    Svc.AetheryteList = setmetatable({ Length = 1 }, { __index = function(_, i) if i == 0 then
        return { AetheryteId = 7, TerritoryId = 100, SubIndex = 0,
                 AetheryteData = { Value = { PlaceName = { Value = { Name = "Camp" } } } } } end end })
    Instances.Telepo = { GetAetherytePosition = function() return V(ax, 60, 0) end }
    Actions.Teleport = function()
        tpCount = tpCount + 1
        loading = true; moving = false; wps = {}
        at(clock + 4, function() loading = false; px, pz = ax, 0 end)
    end
end

-- ---------------------------------------------------------------- scheduler
runs = {}
function startRun(name)
    for _, r in ipairs(runs) do if not r.done then return end end       -- like SND: ignored while it's running
    local co = coroutine.create(function() assert(load(SRC, "=HuntFlag.lua"))() end)
    runs[#runs + 1] = { name = name, co = co, wakeAt = 0, done = false }
end
-- what SND does when the macro is stopped
function stopRun()
    runs[#runs].done = true
    runs[#runs + 1] = { name = "stop", co = coroutine.create(function() if OnStop then OnStop() end end), wakeAt = 0, done = false }
end

yield = function(c)
    local r = currentRun
    if c:find("^/wait") then
        r.wakeAt = clock + tonumber(c:match("/wait%s+([%d%.]+)"))
    else
        log[#log + 1] = string.format("%6.1f %-5s %s", clock, r.name, c)
        if c:find("activate VBM AI") then bossOn = not c:find("deactivate") end
        r.wakeAt = clock
    end
    coroutine.yield()
end

-- SND calls OnChatMessage in the running macro's own state, between two of its steps, and only for
-- messages that match its chat filter (test_stop.py checks that)
function chat(text)
    local r = runs[#runs]
    if r and not r.done and OnChatMessage then TriggerData = { message = text }; OnChatMessage() end
end

events = {}
function at(t, fn) events[#events + 1] = { t = t, fn = fn } end

function tick()
    for _, e in ipairs(events) do if not e.done and clock >= e.t then e.done = true; e.fn() end end
    if moving and wps[1] then                                            -- 40 y/s, 2D
        local w = wps[1]
        local dx, dz = w.X - px, w.Z - pz
        local l = math.sqrt(dx * dx + dz * dz)
        if l <= 2 then
            if not (unreachable and not wps[2] and unreachable(w)) then
                if not (wallBlock and wallBlock(w.X, w.Z)) then px, pz = w.X, w.Z end
                table.remove(wps, 1)
                if not wps[1] then moving = false end
            end
        else
            local s = math.min((footSpeed and not Svc.Condition[4]) and footSpeed * 0.05 or 2, l)
            local nx, nz = px + dx / l * s, pz + dz / l * s
            if not (wallBlock and wallBlock(nx, nz)) then px, pz = nx, nz end
        end
    end
    for _, r in ipairs(runs) do
        if not r.done and clock >= r.wakeAt then
            currentRun = r
            debug.sethook(r.co, function() error("ENDLESS LOOP", 2) end, "", 30000000)   -- per step
            local ok, err = coroutine.resume(r.co)
            if not ok then log[#log + 1] = r.name .. " ERROR " .. tostring(err); r.done = true end
            if coroutine.status(r.co) == "dead" and not r.done then
                r.done = true
                log[#log + 1] = string.format("%6.1f %-5s (ended)", clock, r.name)
            end
        end
    end
    clock = clock + 0.05
end
