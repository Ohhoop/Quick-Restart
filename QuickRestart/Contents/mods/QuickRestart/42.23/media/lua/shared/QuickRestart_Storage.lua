QuickRestartStorage = QuickRestartStorage or {}

--- Opens a writer that replaces the content of the given file in the storage folder of the mod.
function QuickRestartStorage.writer(name)
    return getModStorage():writer(name)
end

--- Opens a reader on the given file of the storage folder of the mod, or returns nil when the file does not exist.
function QuickRestartStorage.reader(name)
    return getModStorage():reader(name)
end

return QuickRestartStorage
