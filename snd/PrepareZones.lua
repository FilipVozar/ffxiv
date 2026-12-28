--[=====[
[[SND Metadata]]
author: Filip Vozar
version: 1.0.0
description: >-
  Run this before a hunt train. It teleports to every Shadowbringers, Endwalker and Dawntrail zone and
  waits there until MappingTheRealm has finished and saved its map of the zone as it is for you now.
  Quests (societies, for example) change zones, and building those maps ahead from the game files can't know that.
  You pay the teleport fees. To stop it: /snd stop
  https://github.com/FilipVozar/ffxiv
  Needs MappingTheRealm 2.0 or newer.
plugin_dependencies: []
configs:
  Shadowbringers:
    default: true
    type: bool
    description: Visit the 6 Shadowbringers zones.
  Endwalker:
    default: true
    type: bool
    description: Visit the 6 Endwalker zones.
  Dawntrail:
    default: true
    type: bool
    description: Visit the 6 Dawntrail zones.
  MaxMinutesPerZone:
    default: 15
    type: int
    min: 1
    max: 60
    description: Minutes. Go on to the next zone if one isn't finished by then.
[[End Metadata]]
--]=====]

local VERSION = "1.0.0"

local ZONES = {
    { "Shadowbringers", { 813, "Lakeland" }, { 814, "Kholusia" }, { 815, "Amh Araeng" }, { 816, "Il Mheg" },
                        { 817, "The Rak'tika Greatwood" }, { 818, "The Tempest" } },
    { "Endwalker",      { 956, "Labyrinthos" }, { 957, "Thavnair" }, { 958, "Garlemald" }, { 959, "Mare Lamentorum" },
                        { 960, "Ultima Thule" }, { 961, "Elpis" } },
    { "Dawntrail",      { 1187, "Urqopacha" }, { 1188, "Kozama'uka" }, { 1189, "Yak T'el" }, { 1190, "Shaaloani" },
                        { 1191, "Heritage Found" }, { 1192, "Living Memory" } },
}

local POLL     = 0.5     -- seconds between looks
local SETTLED  = 3       -- seconds it must stay finished: MappingTheRealm may still notice a moved object
local IDLE     = 4       -- seconds without it working on an unfinished map before we ask it to
local ASK_MAX  = 3       -- times to ask per zone
local InCombat, Casting, BetweenAreas = 26, 27, 45       -- Svc.Condition

local function log(msg) yield("/echo [Zones] " .. msg) end

local function importType(name)
    local ok, t = pcall(function()
        pcall(luanet.load_assembly, "System.Private.CoreLib")
        return luanet.import_type(name)
    end)
    return ok and t or nil
end

local now = os.clock
do
    local ok, sw = pcall(function() return importType("System.Diagnostics.Stopwatch").StartNew() end)
    if ok and sw then now = function() return sw.Elapsed.TotalSeconds end end
end

local function setting(name, default)
    local ok, v = pcall(function()
        if type(default) == "boolean" then return Config.GetBool(name, default) end
        return Config.GetFloat(name, default)
    end)
    if ok and v ~= nil then return v end
    return default
end

-- ----------------------- MappingTheRealm's status -----------------------
-- SND has no module for MappingTheRealm, so get its status call from Dalamud ourselves:
-- PluginInterface.GetIpcSubscriber<(uint, bool, bool, bool, bool, float)>("MappingTheRealm.GetMeshStatus")
local statusCall
pcall(function()
    local Type, Object = importType("System.Type"), importType("System.Object")
    local status = Type.GetType("System.ValueTuple`6[System.UInt32,System.Boolean,System.Boolean,System.Boolean,System.Boolean,System.Single]")
    local methods = Svc.PluginInterface:GetType():GetMethods()
    for i = 0, methods.Length - 1 do
        local m = methods[i]
        if m.Name == "GetIpcSubscriber" and m:GetGenericArguments().Length == 1 then
            statusCall = m:MakeGenericMethod(luanet.make_array(Type, { status }))
                :Invoke(Svc.PluginInterface, luanet.make_array(Object, { "MappingTheRealm.GetMeshStatus" }))
        end
    end
end)

-- nil if it doesn't answer. (A failed call gives no error in a macro but returns something else, so check
-- the types. Never repeat it without a yield in between: see CLAUDE.md.)
--   finished: ground, jumps and flight are complete and saved     progress: 0-1, or below 0 if unknown
local function mapStatus()
    local ok, zone, ground, flight, _, building, progress = pcall(function() return statusCall:InvokeFunc() end)
    if not ok or type(zone) ~= "number" or type(building) ~= "boolean" or type(progress) ~= "number" then return nil end
    return { zone = zone, building = building, progress = progress,
             finished = ground and flight and not building and progress >= 1 }
end

-- ----------------------- getting there -----------------------
local function here() return Svc.ClientState.TerritoryType end
local function loading() return Svc.Condition[BetweenAreas] or not Player.Available end

-- the cheapest unlocked aetheryte in this zone
local function aetheryteIn(zone)
    local best, bestCost
    pcall(function()
        local list = Svc.AetheryteList
        for i = 0, list.Length - 1 do
            local a = list[i]
            if a and a.TerritoryId == zone and a.SubIndex == 0 and (not best or a.GilCost < bestCost) then
                best, bestCost = a.AetheryteId, a.GilCost
            end
        end
    end)
    return best, bestCost
end

local function teleport(zone, id)
    for try = 1, 5 do
        while loading() do yield("/wait " .. POLL) end
        if here() == zone then return true end                    -- the last try worked after all, just slowly
        pcall(function() Actions.Teleport(id) end)
        local started = now()
        while now() - started < 3 and not Svc.Condition[Casting] and not loading() do yield("/wait 0.1") end
        while Svc.Condition[Casting] do yield("/wait 0.1") end
        started = now()
        while now() - started < 3 and not loading() and here() ~= zone do yield("/wait 0.1") end
        while loading() do yield("/wait " .. POLL) end
        if here() == zone then return true end
        if try == 1 then log("the teleport didn't work, trying again" .. (Svc.Condition[InCombat] and " (you're in combat)" or "")) end
        yield("/wait 3")
    end
    return false
end

-- ----------------------- waiting for the map -----------------------
-- Returns true when it's finished and saved, otherwise nil and why not; and whether anything had to be built.
local function prepare(zone, maxSeconds)
    local start, finishedAt, busyAt, asked = now(), nil, now(), 0
    local toldAt, worked = now(), false
    while true do
        yield("/wait " .. POLL)
        if not loading() then
            if here() ~= zone then return nil, "you left the zone", worked end
            local s, t = mapStatus(), now()
            if s and s.zone == zone and s.finished then
                finishedAt = finishedAt or t
                if t - finishedAt >= SETTLED then return true, nil, worked end
            else
                finishedAt = nil
                if s and s.building then
                    busyAt = t
                    worked = worked or t - start > 15             -- loading a saved map takes a few seconds
                    if t - toldAt >= 30 then
                        toldAt = t
                        log(s.progress >= 0 and string.format("  still building (%.0f%%)", s.progress * 100) or "  still building")
                    end
                elseif t - busyAt > IDLE then
                    -- "Needs build": the saved map doesn't match the zone and automatic building is off
                    if asked >= ASK_MAX then return nil, "MappingTheRealm doesn't build it", worked end
                    asked, busyAt, worked = asked + 1, t, true
                    -- (reload doesn't retry a ground map that failed; "rebuild changed" does, but may need a reload after it)
                    local command = asked ~= 2 and "/mtr reload" or "/mtr rebuild changed"
                    log("  needs an update: " .. command)
                    yield(command)
                end
            end
            if now() - start > maxSeconds then return nil, "not finished in time", worked end
        end
    end
end

-- ----------------------- main -----------------------
-- The zone we're in comes last, so that we enter it again: changes that happen while we're in a zone (a quest)
-- are only updated in memory, and MappingTheRealm calls that finished although the saved map is still the old one.
local todo, current = {}, nil
for _, expansion in ipairs(ZONES) do
    if setting(expansion[1], true) then
        for i = 2, #expansion do
            if expansion[i][1] == here() then current = expansion[i] else todo[#todo + 1] = expansion[i] end
        end
    end
end
todo[#todo + 1] = current

log("PrepareZones " .. VERSION .. ": " .. #todo .. " zones")
local answers = false
for _ = 1, 10 do
    if statusCall and mapStatus() then answers = true break end
    yield("/wait " .. POLL)
end

if not answers then
    log("MappingTheRealm doesn't answer. Enable version 2.0 or newer, then run this again.")
else
    local began, gil, built, problems = now(), 0, {}, {}
    local maxSeconds = setting("MaxMinutesPerZone", 15) * 60
    for i, z in ipairs(todo) do
        local zone, name = z[1], z[2]
        local label = string.format("%d/%d %s: ", i, #todo, name)
        local there = here() == zone
        if not there then
            local id, cost = aetheryteIn(zone)
            if not id then
                problems[#problems + 1] = name .. " (no aetheryte unlocked)"
                log(label .. "no aetheryte unlocked, skipping")
            elseif teleport(zone, id) then
                there, gil = true, gil + cost
            else
                problems[#problems + 1] = name .. " and everything after it (couldn't teleport)"
                log(label .. "couldn't teleport, stopping here")
                break
            end
        end
        if there then
            local t0 = now()
            local ok, why, worked = prepare(zone, maxSeconds)
            if not ok then problems[#problems + 1] = name .. " (" .. why .. ")"
            elseif worked then built[#built + 1] = name end
            log(label .. (not ok and why or string.format(worked and "updated (%.0fs)" or "ready (%.0fs)", now() - t0)))
        end
    end
    log(string.format("done in %.0f minutes, about %d gil in teleports. Updated: %s", (now() - began) / 60, gil,
        #built > 0 and table.concat(built, ", ") or "none"))
    log(#problems > 0 and "NOT ready: " .. table.concat(problems, ", ") or "all zones are ready")
end
