-- Movement in 3D and the InFlight condition (77), for landing tests. Load after game.lua and
-- before leader.lua; then set py and flyingNow = true to start in the air.
flyingNow = false
local cm = getmetatable(Svc.Condition)
local oc = cm.__index
cm.__index = function(t, k) if k == 77 then return flyingNow end return oc(t, k) end

local stopSeen = false
IPC.vnavmesh.Stop = function() stopSeen = true; moving = false; wps = {} end
IPC.vnavmesh.IsRunning = function() return wps[1] ~= nil end
local old = tick
tick = function()
    if moving and wps[1] then
        local w = wps[1]
        local dx, dy, dz = w.X - px, w.Y - py, w.Z - pz
        local l = math.sqrt(dx * dx + dy * dy + dz * dz)
        if l <= 1.2 then
            px, py, pz = w.X, w.Y, w.Z
            table.remove(wps, 1)
            if not wps[1] then moving = false end
        else
            px, py, pz = px + dx * 1.2 / l, py + dy * 1.2 / l, pz + dz * 1.2 / l
        end
        flyingNow = py > 60.5
    end
    local m = moving
    moving = false                       -- keep the 2D movement in game.lua out of it
    old()
    if not stopSeen then moving = moving or m end
    stopSeen = false
end
