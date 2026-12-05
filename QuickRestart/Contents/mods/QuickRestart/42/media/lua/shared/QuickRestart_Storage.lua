QuickRestartStorage = QuickRestartStorage or {}

--- Opens a writer that replaces the content of the given file of the mod.
function QuickRestartStorage.writer(name)
    return getFileWriter(name, true, false)
end

--- Opens a reader on the given file of the mod, or returns nil when the file does not exist.
function QuickRestartStorage.reader(name)
    return getFileReader(name, false)
end

return QuickRestartStorage
