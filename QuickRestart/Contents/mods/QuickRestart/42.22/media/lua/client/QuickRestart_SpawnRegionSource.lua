QuickRestartSpawnRegionSource = QuickRestartSpawnRegionSource or {}

--- Returns the current spawn region list from the spawn region manager, or nil when it is unavailable.
function QuickRestartSpawnRegionSource.get()
    if not SpawnRegionMgr or not SpawnRegionMgr.getSpawnRegions then
        return nil
    end

    local ok, regions = pcall(function() return SpawnRegionMgr.getSpawnRegions() end)
    if ok and type(regions) == "table" then
        return regions
    end

    return nil
end

return QuickRestartSpawnRegionSource
