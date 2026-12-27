-- MappingTheRealm (MTR) in vnavmesh's place, as far as it behaves differently. From its source
-- (2.0.0.2: Compatibility/LegacyNavigationIpc.cs, Movement/MovementQueue.cs, StallTimer.cs).
-- Load last: it wraps whatever vnavmesh the scenario has set up.
--   mtrRefuse   until this time it refuses moves: PathfindAndMoveTo returns false, MoveTo throws
--   changedAt   {x, z}: something animated moved here since the map was made. A lookup whose search
--               box touches it finds nothing (GroundRoutes.Floor and NearestPoint, "blocked")
--   groundAt    its ground map is ready from this time on; before that no lookup finds anything
--   bridgeOff   true: it doesn't answer vnavmesh's calls. That's how it is after vnavmesh was disabled
--               while the game runs, until someone types /mtr vnavipc on
--   bridgeRefuses   how many of those commands it refuses first (vnavmesh is still unloading)
mtrRefuse, groundAt = mtrRefuse or -1, groundAt or -1
IPC.IsInstalled = function() return false end                            -- vnavmesh has to be disabled
do
    local v = IPC.vnavmesh
    local moveTo, pathTo, stop, floor, nearest, planning =
        v.MoveTo, v.PathfindAndMoveTo, v.Stop, v.PointOnFloor, v.NearestPoint, v.PathfindInProgress
    local goal, replanAt, tries, stoodFor, lx, ly, lz = nil, nil, {}, 0, px, py, pz
    local function changed(p, e)
        return changedAt and math.abs(p.X - changedAt[1]) <= e + 3 and math.abs(p.Z - changedAt[2]) <= e + 3
    end
    local function unavailable() return loading or playerGone or clock < mtrRefuse end

    -- with useTerrain: the ground exactly at (x, z) comes first, unlike vnavmesh's...
    v.PointOnFloor = function(p, ...)
        if clock < groundAt or changed(p, select(2, ...)) then return nil end
        local h = onMesh and onMesh(p.X, p.Z)
        return h and h <= p.Y and Vector3(p.X, h, p.Z) or floor(p, ...)
    end
    -- ...but this is simply the closest point in 3D: on a slope that's off sideways
    v.NearestPoint = function(p, e, ey)
        if clock < groundAt or changed(p, 0) then return nil end
        if not onMesh then return nearest(p, e, ey) end
        local best, bestD = nil, math.huge
        for ix = -4, 4 do for iz = -4, 4 do
            local x, z = p.X + ix * e / 4, p.Z + iz * e / 4
            local h = onMesh(x, z)
            if h and math.abs(h - p.Y) <= ey then
                local d = (x - p.X)^2 + (z - p.Z)^2 + (h - p.Y)^2
                if d < bestD then best, bestD = Vector3(x, h, z), d end
            end
        end end
        return best
    end
    v.PathfindInProgress = function() return replanAt ~= nil or planning() end
    v.MoveTo = function(list, fly)
        if unavailable() then return callFails(list, fly) end
        if cancelPending then cancelPending() end                        -- takes over from a pending plan
        replanAt, replanning, tries, stoodFor = nil, false, {}, 0
        return moveTo(list, fly)
    end
    v.PathfindAndMoveTo = function(p, fly)
        if unavailable() or replanAt then return false end
        tries, stoodFor = {}, 0
        return pathTo(p, fly)
    end
    v.Stop = function()                                                  -- also cancels a pending plan
        if cancelPending then cancelPending() end
        replanAt, replanning = nil, false
        return stop()
    end

    -- standing still for 1.5 s with a path: stop, then plan again to its end, 3 times per place
    local oldTick = tick
    tick = function()
        if replanAt and clock >= replanAt then
            replanAt = nil
            wps, moving, replanning = { goal }, true, false
        end
        oldTick()
        local d = math.sqrt((px - lx)^2 + (py - ly)^2 + (pz - lz)^2)
        lx, ly, lz = px, py, pz
        stoodFor = moving and d < 0.05 * 0.05 and stoodFor + 0.05 or 0
        if stoodFor >= 1.5 and wps[1] then
            goal, stoodFor = wps[#wps], 0
            stop(); moving = false; wps = {}
            local place
            for _, t in ipairs(tries) do if (t.x - px)^2 + (t.y - py)^2 + (t.z - pz)^2 <= 9 then place = t end end
            if not place then place = { x = px, y = py, z = pz, n = 0 }; tries[#tries + 1] = place end
            if place.n < 3 then place.n = place.n + 1; replanAt, replanning = clock + 0.3, true end
        end
    end
end

mtrCommands = 0
do
    local answering, oldYield = IPC.vnavmesh, yield
    IPC.vnavmesh = setmetatable({}, { __index = function(_, k)
        return function(...) if bridgeOff then return callFails(...) end return answering[k](...) end
    end })
    yield = function(c)
        if c:find("^/mtr ") then mtrCommands = mtrCommands + 1 end
        if c == "/mtr vnavipc on" and mtrCommands > (bridgeRefuses or 0) then bridgeOff = false end
        return oldYield(c)
    end
end
