QuickRestartSpawnRegionSource = QuickRestartSpawnRegionSource or {}

local cachedRegions = nil

--- Stores the spawn region list the engine loaded.
local function onSpawnRegionsLoaded(regions)
    if type(regions) == "table" then
        cachedRegions = regions
    end
end

Events.OnSpawnRegionsLoaded.Add(onSpawnRegionsLoaded)

--- Returns the spawn region list captured at the last world load, or nil when none was captured.
function QuickRestartSpawnRegionSource.get()
    return cachedRegions
end

return QuickRestartSpawnRegionSource
