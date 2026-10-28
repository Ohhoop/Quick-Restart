QuickRestartSaveCleanupUI = QuickRestartSaveCleanupUI or {}

QuickRestartSaveCleanupWindow = ISPanel:derive("QuickRestartSaveCleanupWindow")

local cleanupWindow = nil

function QuickRestartSaveCleanupWindow:new(x, y, width, height)
    local o = QuickRestartUIKit.newPanel(self, x, y, width, height,
        {r = 0, g = 0, b = 0, a = 1},
        QuickRestartUIKit.COLOR_WINDOW_BORDER)
    o.moveWithMouse = true
    return o
end

function QuickRestartSaveCleanupWindow:createChildren()
    ISPanel.createChildren(self)

    local layout = self.layout
    local buttonY = self.height - layout.marginY - layout.buttonHeight
    local tickY = buttonY - layout.spacing - layout.hgtSmall

    self.muteTick = ISTickBox:new(layout.marginX, tickY, self.width - layout.marginX * 2, layout.hgtSmall,
        "", self, QuickRestartSaveCleanupWindow.onMuteChanged)
    self.muteTick:initialise()
    self.muteTick:instantiate()
    self.muteTick.choicesColor = {r = 0.88, g = 0.88, b = 0.9, a = 1}
    self.muteTick.borderColor = {r = 0.7, g = 0.7, b = 0.7, a = 0.5}
    self.muteTick:addOption(getText("UI_QuickRestart_SaveCleanup_Mute"))
    self.muteTick:setSelected(1, QuickRestartSaveCleanupPrefs.isMuted())
    self:addChild(self.muteTick)

    local okLabel = getText("UI_QuickRestart_SaveCleanup_Ok")
    local okWidth = getTextManager():MeasureStringX(layout.fontSmall, okLabel) + layout.hgtSmall * 4
    self.okButton = ISButton:new((self.width - okWidth) / 2, buttonY,
        okWidth, layout.buttonHeight, okLabel, self, function()
            QuickRestartSaveCleanupUI.close()
        end)
    self.okButton:initialise()
    self.okButton:instantiate()
    QuickRestartUIKit.styleNeutralButton(self.okButton)
    self:addChild(self.okButton)
end

function QuickRestartSaveCleanupWindow:onMuteChanged(index, selected)
    QuickRestartSaveCleanupPrefs.setMuted(selected)
end

function QuickRestartSaveCleanupWindow:render()
    ISPanel.render(self)

    local layout = self.layout
    local textManager = getTextManager()

    local title = getText("UI_QuickRestart_Title")
    local titleWidth = textManager:MeasureStringX(layout.fontMedium, title)
    local y = layout.marginY
    self:drawText(title, (self.width - titleWidth) / 2, y, 1, 1, 1, 1, layout.fontMedium)
    y = y + layout.hgtMedium + layout.spacing

    self:drawRect(layout.marginX, y, self.width - layout.marginX * 2, 1, 0.25, 1, 1, 1)
    y = y + layout.spacing

    for _, line in ipairs(self.bodyLines) do
        if line ~= "" then
            self:drawText(line, layout.marginX, y, 0.88, 0.88, 0.9, 1, layout.fontSmall)
        end
        y = y + layout.hgtSmall + layout.gapTiny
    end
end

function QuickRestartSaveCleanupUI.close()
    if not cleanupWindow then
        return false
    end

    local window = cleanupWindow
    cleanupWindow = nil
    window:setVisible(false)
    window:removeFromUIManager()
    return true
end

function QuickRestartSaveCleanupUI.show(saveCount)
    if cleanupWindow then
        return true
    end

    local core = getCore()
    if not core then
        return false
    end

    local layout = QuickRestartUIKit.computeDialogLayout()
    local screenWidth = core:getScreenWidth()
    local screenHeight = core:getScreenHeight()

    local width = math.min(math.floor(screenWidth * 0.42), layout.hgtSmall * 48)
    width = math.max(width, math.min(layout.hgtSmall * 24, screenWidth))
    local innerWidth = width - layout.marginX * 2

    local body = getText("UI_QuickRestart_SaveCleanup_Body", tostring(saveCount))
    local bodyLines = QuickRestartUIKit.wrapText(body, layout.fontSmall, innerWidth)

    local height = layout.marginY + layout.hgtMedium + layout.spacing
        + 1 + layout.spacing
        + #bodyLines * (layout.hgtSmall + layout.gapTiny)
        + layout.spacing
        + layout.hgtSmall + layout.spacing
        + layout.buttonHeight + layout.marginY

    cleanupWindow = QuickRestartSaveCleanupWindow:new(
        math.floor((screenWidth - width) / 2),
        math.floor((screenHeight - height) / 2),
        width, height)
    cleanupWindow.layout = layout
    cleanupWindow.bodyLines = bodyLines
    cleanupWindow:initialise()
    cleanupWindow:instantiate()
    cleanupWindow:addToUIManager()
    cleanupWindow:setAlwaysOnTop(true)
    cleanupWindow:setVisible(true)
    cleanupWindow:bringToTop()

    QuickRestartLog.info("save cleanup notice shown saves=" .. tostring(saveCount)
        .. " lines=" .. tostring(#bodyLines))
    return true
end

return QuickRestartSaveCleanupUI
