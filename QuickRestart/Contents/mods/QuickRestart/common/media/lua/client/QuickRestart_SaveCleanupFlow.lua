require("QuickRestart_SaveCount")

QuickRestartSaveCleanupFlow = QuickRestartSaveCleanupFlow or {}

local SAVE_COUNT_THRESHOLD = 50

function QuickRestartSaveCleanupFlow.offerCleanup()
    if QuickRestartSaveCleanupPrefs.isMuted() then
        return false
    end

    if QuickRestartSaveCleanupPrefs.wasShownThisLaunch() then
        return false
    end

    local saveCount = QuickRestartSaveCount.count()
    if saveCount < SAVE_COUNT_THRESHOLD then
        QuickRestartLog.info("save cleanup notice skipped saves=" .. tostring(saveCount))
        return false
    end

    if not QuickRestartSaveCleanupUI.show(saveCount) then
        return false
    end

    QuickRestartSaveCleanupPrefs.markShown()
    return true
end

return QuickRestartSaveCleanupFlow
