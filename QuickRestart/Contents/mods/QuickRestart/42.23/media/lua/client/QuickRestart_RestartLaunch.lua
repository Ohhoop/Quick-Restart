require("QuickRestart_Storage")

QuickRestartRestartLaunch = QuickRestartRestartLaunch or {}

--- Registers a one-run listener that reorders the loaded spawn regions so the saved or random region is chosen during world creation.
local function armSpawnRegionListener(data, savedRegionName, wantRandomSpawn)
    local chosenName = savedRegionName
    local resolved = false
    local listener
    local cleanup

    listener = function(regions)
        if type(regions) ~= "table" or #regions == 0 then
            return
        end

        if not resolved then
            resolved = true
            if wantRandomSpawn then
                local index = ZombRand(#regions) + 1
                local region = regions[index]
                if region and region.name then
                    chosenName = region.name
                    if type(data) == "table" then
                        data.region = chosenName
                    end
                end
            end
            QuickRestartLog.info("checkPendingRestart spawn region armed"
                .. " requestedRegion=" .. tostring(savedRegionName)
                .. " randomSpawn=" .. tostring(wantRandomSpawn)
                .. " chosenRegion=" .. tostring(chosenName)
                .. " availableRegions=" .. QuickRestartSpawnRegion.describeRegions(regions))
        end

        if not chosenName then
            return
        end

        for index, region in ipairs(regions) do
            if region and region.name == chosenName then
                if index ~= 1 then
                    regions[1], regions[index] = regions[index], regions[1]
                end
                break
            end
        end

        getCore():setSelectedMap(tostring(chosenName))
    end

    cleanup = function()
        Events.OnSpawnRegionsLoaded.Remove(listener)
        Events.OnGameStart.Remove(cleanup)
    end

    Events.OnSpawnRegionsLoaded.Add(listener)
    Events.OnGameStart.Add(cleanup)
end

--- Clears the selected spawn region and arms a loader-time listener that applies the saved or random region on a vanilla call stack.
local function restoreSavedSpawnRegion(data)
    local savedRegionName = type(data) == "table" and type(data.region) == "string" and data.region ~= "" and data.region or nil
    local wantRandomSpawn = false
    pcall(function()
        wantRandomSpawn = QuickRestartRestartOptions.sanitize(type(data) == "table" and data.options or nil).spawn == QuickRestartRestartOptions.RANDOM
    end)

    if not savedRegionName and not wantRandomSpawn then
        QuickRestartLog.warn("checkPendingRestart restoreSavedSpawnRegion skipped: no saved region")
        return nil
    end

    if MapSpawnSelect and MapSpawnSelect.instance then
        MapSpawnSelect.instance.selectedRegion = nil
    end

    armSpawnRegionListener(data, savedRegionName, wantRandomSpawn)
    return nil
end

local function applyWorldSeed(data)
    local options = QuickRestartRestartOptions.sanitize(type(data) == "table" and data.options or nil)
    local ok = pcall(function()
        local newSeed
        if options.seed == QuickRestartRestartOptions.RANDOM then
            newSeed = WorldGenUtils.INSTANCE:generateSeed()
        elseif type(data.seed) == "string" and data.seed ~= "" then
            newSeed = data.seed
        else
            newSeed = WorldGenUtils.INSTANCE:generateSeed()
        end

        WorldGenParams.INSTANCE:setSeedString(newSeed)
        data.seed = newSeed
        QuickRestartLog.info("checkPendingRestart applied world seed mode=" .. tostring(options.seed)
            .. " seed=" .. tostring(newSeed))
    end)
    if not ok then
        QuickRestartLog.warn("checkPendingRestart failed to apply world seed")
    end
end

local function abandonPendingRestart(saveDataTable, reason)
    QuickRestartLocalPersistence.deletePendingDataFile()
    if saveDataTable then
        saveDataTable.saveData = nil
    end
    QuickRestartModListGuard.restoreDefaultIfNeeded({requestReset = true})
    QuickRestartLog.error("checkPendingRestart abandoned pending restart reason=" .. tostring(reason))
end

--- Selects in the character creation screen the voice style of the given descriptor; returns false when no style of the list matches it.
local function selectVoiceStyle(screen, desc)
    local combo = screen.voiceTypeCombo
    for i = 1, #combo.options do
        local style = combo:getOptionData(i)
        if style and style:getPrefix() == desc:getVoicePrefix() and style:getVoiceType() == desc:getVoiceType() then
            combo:selectData(style)
            return true
        end
    end
    return false
end

--- Makes the engine press the character creation start button on its next tick on a vanilla call stack, then restores the screen fields when the game starts.
local function armNextButtonAutoClick(screen)
    screen.javaObject:setVisible(true)
    screen.onclick = CharacterCreationMain.onOptionMouseDown
    screen.target = screen
    screen.internal = "NEXT"
    screen.enable = true
    screen.onClickArgs = {}
    screen.sounds = type(screen.sounds) == "table" and screen.sounds or {}
    if not screen.sounds.activate then
        screen.sounds.activate = "UIActivatePlayButton"
    end
    screen.update = ISButton.forceClick

    local cleanup
    cleanup = function()
        screen.update = nil
        screen.onclick = nil
        screen.target = nil
        screen.internal = nil
        screen.onClickArgs = nil
        Events.OnGameStart.Remove(cleanup)
    end
    Events.OnGameStart.Add(cleanup)
end

--- Fills the character creation screen with the saved name and voice and arms the engine to press its start button; returns false and abandons the restart when the voice of the descriptor is not in the list.
local function launchWorld(saveDataTable, worldName)
    local mainScreen = MainScreen.instance
    local screen = mainScreen.charCreationMain
    local desc = mainScreen.desc
    if not selectVoiceStyle(screen, desc) then
        abandonPendingRestart(saveDataTable, "voice style unavailable"
            .. " prefix=" .. tostring(desc:getVoicePrefix())
            .. " type=" .. tostring(desc:getVoiceType()))
        return false
    end
    screen.forenameEntry:setText(desc:getForename())
    screen.surnameEntry:setText(desc:getSurname())
    screen.voicePitchSlider:setCurrentValue(desc:getVoicePitch(), true)
    getWorld():setWorld(worldName)
    mainScreen.createWorld = true
    QuickRestartLog.info("checkPendingRestart launching through character creation worldName=" .. tostring(worldName))
    armNextButtonAutoClick(screen)
    return true
end

function QuickRestartRestartLaunch.doRestartNewWorld(data, playerIdentifier, sandboxVars)
    triggerEvent("OnQuickRestartFreshWorld")

    QuickRestartSandbox.logSnapshot("doRestartNewWorld player=" .. tostring(playerIdentifier), sandboxVars)
    QuickRestartHeapMargin.setRandomSignature(QuickRestartRestartOptions.worldRandomSignature(data.options))
    QuickRestartModListGuard.prepareForFreshWorld()
    QuickRestartLocalPersistence.writeDataToFile(data, nil, sandboxVars)
    QuickRestartPrimedClock.stamp()

    local oldFileName = QuickRestartLocalPersistence.getSaveFileNameForPlayer(playerIdentifier)
    local writer = QuickRestartStorage.writer(oldFileName)
    if writer then
        writer:write("")
        writer:close()
    end

    if QuickRestartMemoryWarningFlow.offerMemoryRestart() then
        return
    end

    getCore():exitToMenu()
end

function QuickRestartRestartLaunch.discardPendingRestart()
    QuickRestartLocalPersistence.deletePendingDataFile()
    QuickRestartPrimedClock.clear()
    QuickRestartModListGuard.restoreDefaultIfNeeded({requestReset = true})
    QuickRestartLog.info("checkPendingRestart discarded by the player")
    return true
end

function QuickRestartRestartLaunch.checkPendingRestart(saveDataTable)
    local data = QuickRestartLocalPersistence.readDataFromFile()
    if not data or not data.name then
        QuickRestartModListGuard.restoreDefaultIfNeeded({requestReset = true})
        QuickRestartLog.info("checkPendingRestart no pending data")
        return nil
    end

    if not QuickRestartPrimedClock.isFresh() then
        local elapsedMs = QuickRestartPrimedClock.getElapsedMs()
        if elapsedMs == nil and QuickRestartLocalPersistence.tryArmBlindApply() then
            QuickRestartLog.warn("checkPendingRestart no usable primed stamp, applying the snapshot")
        else
            QuickRestartLog.info("checkPendingRestart stale, asking the player"
                .. " elapsedMs=" .. tostring(elapsedMs))

            local asked = QuickRestartPrimedPromptUI.show(elapsedMs, function()
                local applied, applyError = pcall(QuickRestartRestartLaunch.applyPendingRestart, data, saveDataTable)
                if not applied then
                    abandonPendingRestart(saveDataTable, "applyPendingRestart error: " .. tostring(applyError))
                end
            end, function()
                QuickRestartRestartLaunch.discardPendingRestart()
            end)

            if asked then
                return data
            end

            QuickRestartLog.warn("checkPendingRestart prompt unavailable, applying the snapshot")
        end
    end

    local applied, result = pcall(QuickRestartRestartLaunch.applyPendingRestart, data, saveDataTable)
    if not applied then
        abandonPendingRestart(saveDataTable, "applyPendingRestart error: " .. tostring(result))
        return nil
    end
    return result
end

function QuickRestartRestartLaunch.applyPendingRestart(data, saveDataTable)
    QuickRestartPrimedClock.clear()
    QuickRestartSandbox.logSnapshot("checkPendingRestart loaded", data.sandbox)

    if data.sandbox then
        local sandboxRollOptions = QuickRestartRestartOptions.sanitize(data.options)
        if sandboxRollOptions.sandbox == QuickRestartRestartOptions.RANDOM
            or sandboxRollOptions.sandboxMods == QuickRestartRestartOptions.RANDOM
            or sandboxRollOptions.zombies == QuickRestartRestartOptions.RANDOM then
            local ok, rolledSandbox = pcall(QuickRestartRandomizer.rollSandbox, data.sandbox, sandboxRollOptions)
            if ok and type(rolledSandbox) == "table" then
                data.sandbox = rolledSandbox
                QuickRestartSandbox.logSnapshot("checkPendingRestart randomized sandbox", data.sandbox)
            else
                QuickRestartLog.warn("checkPendingRestart sandbox randomization failed, applying saved sandbox")
            end
        end

        for key, value in pairs(data.sandbox) do
            SandboxVars[key] = value
        end
        QuickRestartSandbox.logSnapshot("checkPendingRestart applied SandboxVars", SandboxVars)
    end

    local restartOptions = QuickRestartRestartOptions.sanitize(data.options)
    if QuickRestartRestartOptions.isAnyRandom(restartOptions) then
        local ok, transformed = pcall(QuickRestartRandomizer.transformSnapshot, data, restartOptions)
        if ok and type(transformed) == "table" then
            data = transformed
        else
            QuickRestartLog.warn("checkPendingRestart snapshot transform failed, applying saved snapshot")
        end
    end

    if saveDataTable then
        saveDataTable.saveData = data
    end

    if not MainScreen or not MainScreen.instance or not MainScreen.instance.desc then
        abandonPendingRestart(saveDataTable, "MainScreen descriptor unavailable")
        return nil
    end

    local desc = MainScreen.instance.desc
    QuickRestartCharacterDesc.applyIdentity(desc, data)
    QuickRestartCharacterDesc.applyDescriptorModData(desc, data)

    local worldName = "QuickRestart_" .. os.time()

    if data.isChallenge and data.challengeID then
        local targetChallenge = nil
        if ChallengeList then
            for i, challenge in ipairs(ChallengeList) do
                if challenge.id == data.challengeID then
                    targetChallenge = challenge
                    break
                end
            end
        end

        if targetChallenge then
            if getWorld().setDifficulty then
                getWorld():setDifficulty("Hardcore")
            end
            ChallengeData.chosenChallenge = targetChallenge
            doChallenge(targetChallenge)
            if not launchWorld(saveDataTable, worldName) then
                return nil
            end
            return data
        end
    end

    local targetMap = nil
    if type(data.worldMap) == "string" and data.worldMap ~= "" then
        targetMap = data.worldMap
    elseif type(data.region) == "string" and data.region ~= "" then
        targetMap = data.region
    end

    if targetMap then
        QuickRestartLog.info("checkPendingRestart launching world"
            .. " worldName=" .. tostring(worldName)
            .. " region=" .. tostring(data.region)
            .. " worldMap=" .. tostring(data.worldMap)
            .. " targetMap=" .. tostring(targetMap))
        getWorld():setGameMode("Sandbox")
        getWorld():setMap(targetMap)
        restoreSavedSpawnRegion(data)
        applyWorldSeed(data)
        if not launchWorld(saveDataTable, worldName) then
            return nil
        end
    else
        abandonPendingRestart(saveDataTable, "missing targetMap"
            .. " region=" .. tostring(data.region)
            .. " worldMap=" .. tostring(data.worldMap))
    end

    return data
end

return QuickRestartRestartLaunch
