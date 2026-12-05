QuickRestartSaveCount = QuickRestartSaveCount or {}

--- Returns the number of single player saves.
function QuickRestartSaveCount.count()
    return #getFullSaveDirectoryTable()
end

return QuickRestartSaveCount
