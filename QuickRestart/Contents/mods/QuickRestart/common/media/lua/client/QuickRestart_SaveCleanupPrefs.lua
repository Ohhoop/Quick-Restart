QuickRestartSaveCleanupPrefs = QuickRestartSaveCleanupPrefs or {}

local KEY_MUTED = "saveCleanupMuted"
local KEY_RESTARTS = "saveCleanupRestarts"

function QuickRestartSaveCleanupPrefs.isMuted()
    return QuickRestartState.getBoolean(KEY_MUTED, false)
end

function QuickRestartSaveCleanupPrefs.setMuted(muted)
    QuickRestartState.set(KEY_MUTED, muted == true)
    QuickRestartLog.info("save cleanup prefs muted=" .. tostring(muted == true))
end

function QuickRestartSaveCleanupPrefs.wasShownThisLaunch()
    return QuickRestartProcessSession.isSameProcess(QuickRestartState.getNumber(KEY_RESTARTS, nil))
end

function QuickRestartSaveCleanupPrefs.markShown()
    QuickRestartState.set(KEY_RESTARTS, QuickRestartProcessSession.getEngineRestartCount() or -1)
end

return QuickRestartSaveCleanupPrefs
