-- Mounting and walking, for scenarios beside cliffs (otherwise we're always mounted, and as fast
-- on foot). Load after game.lua. Mounting takes 2.2 s and fails in combat; attacking dismounts.
footSpeed, mounted, mountCasts = 6.5, true, 0
do
    local cm = getmetatable(Svc.Condition)
    local oldIndex, oldYield = cm.__index, yield
    cm.__index = function(t, k) if k == 4 then return mounted end return oldIndex(t, k) end
    yield = function(c)
        if c:find("^/mount") or c:find("^/gaction") then
            mountCasts = mountCasts + 1
            if canMount ~= false and not Svc.Condition[26] then
                at(clock + 2.2, function() if not Svc.Condition[26] then mounted = true end end)
            end
        elseif c:find("ar activate", 1, true) then
            at(clock + 0.8, function() if bossOn then mounted = false end end)
        end
        return oldYield(c)
    end
end
