QuickRestartSaveCount = QuickRestartSaveCount or {}

--- Returns the number of single player saves, as listed by the load screen of the main menu after it refreshes its list.
function QuickRestartSaveCount.count()
    local loadScreen = MainScreen.instance.loadScreen
    loadScreen:setSaveGamesList()
    return #loadScreen.listbox.items
end

return QuickRestartSaveCount
