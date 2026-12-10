require("QuickRestart_State")

QuickRestartSaveCount = QuickRestartSaveCount or {}

local STATE_KEY = "saveCleanupLastCount"
local lastWritten = nil

--- Returns the number of entries in the load screen save cache, or nil when the cache is not populated.
local function readLoadScreenCount()
    local loadScreen = MainScreen.instance and MainScreen.instance.loadScreen or nil
    if not loadScreen or type(loadScreen.listCache) ~= "table" then
        return nil
    end

    local count = 0
    for _ in pairs(loadScreen.listCache) do
        count = count + 1
    end
    return count
end

--- Persists the exact save count while the player views the populated load screen.
local function refreshFromLoadScreen()
    local loadScreen = MainScreen.instance and MainScreen.instance.loadScreen or nil
    if not loadScreen or not loadScreen:isVisible() then
        return
    end

    local count = readLoadScreenCount()
    if count ~= nil and count ~= lastWritten then
        lastWritten = count
        QuickRestartState.set(STATE_KEY, count)
    end
end

Events.OnFETick.Add(refreshFromLoadScreen)

--- Returns the last known number of single player saves, reported as zero when the menu reports no save files.
function QuickRestartSaveCount.count()
    if MainScreen.instance and MainScreen.instance.hasSaveFiles == false then
        return 0
    end

    return QuickRestartState.getNumber(STATE_KEY, 0)
end

return QuickRestartSaveCount
