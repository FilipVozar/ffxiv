-- A party member to follow, and FATEs. Optional: scenarios without it have no party at all.
-- Set before loading: LX (their x), FOCUS (false = not our focus target).
-- `leader` can be changed any time: x, y, z, zone, combat, tgt, loaded.
LEADER_NAME = "Test Leader"
leader = { x = LX or 600, y = 60, z = 0, combat = false, tgt = nil, loaded = true }
focusOn = (FOCUS ~= false)

local function obj()
    return { Type = "Pc", Name = LEADER_NAME, IsInCombat = leader.combat, Target = leader.tgt,
             Position = Vector3(leader.x, leader.y, leader.z) }
end
local function near() return leader.loaded and math.abs(leader.x - px) + math.abs(leader.z - pz) < 200 end
local mt = getmetatable(Entity)
local old = mt.__index
mt.__index = function(t, k)
    if k == "FocusTarget" then return focusOn and near() and obj() or nil end
    if k == "GetEntityByName" then return function(n) return n == LEADER_NAME and near() and obj() or nil end end
    return old(t, k)
end
Svc.Party = setmetatable({ Length = 2 }, { __index = function(_, i)
    if i == 0 then return { Name = { TextValue = "Me" }, Position = Vector3(px, py, pz), Territory = { RowId = zone } } end
    if i == 1 and not leader.gone then
        return { Name = { TextValue = LEADER_NAME }, Position = Vector3(leader.x, leader.y, leader.z), Territory = { RowId = leader.zone or zone } }
    end
end })
-- here BossMod being on doesn't by itself mean we're in combat
local cm = getmetatable(Svc.Condition)
local oc = cm.__index
cm.__index = function(t, k) if k == 26 then return clock < combatUntil end return oc(t, k) end
Fates = { CurrentFate = nil }
Player.Job = { Level = 100 }
Player.IsLevelSynced = false
local oy = yield
yield = function(c) if c == "/lsync on" then Player.IsLevelSynced = true end return oy(c) end
