local function layout(x, y, savedWidth, savedHeight)
    local bootViewport = {X = x, Y = y}
    local isMobile = true
    local Config = {MenuWidth = savedWidth, MenuHeight = savedHeight, Scale = 1, InterfaceStyle = "classic"}
local mobileMaxWidth = isMobile and math.max(200, bootViewport.X - 16) or nil
local mobileMinWidth = isMobile and math.min(240, mobileMaxWidth) or nil
local mobileMaxHeight = isMobile and math.max(160, bootViewport.Y - 72) or nil
local mobileMinHeight = isMobile and math.min(240, mobileMaxHeight) or nil
local mobileDefaultWidth = isMobile and mobileMaxWidth or 420
local mobileDefaultHeight = isMobile and math.max(mobileMinHeight, math.min(math.floor(bootViewport.Y * 0.78), mobileMaxHeight)) or 360
local frameWidth = isMobile and mobileDefaultWidth or 760
local frameHeight = isMobile and mobileDefaultHeight or 520

-- ==================== КОНФИГ ====================
local dashboardMode = Config.InterfaceStyle == "dashboard"
local desktopBounds = {
    maxWidth = math.min(1100, math.max(420, bootViewport.X - 24)),
    maxHeight = math.min(900, math.max(340, bootViewport.Y - 76)),
    scaleLimit = 1.4,
}

if isMobile then
    frameWidth = math.clamp(math.min(tonumber(Config.MenuWidth) or mobileDefaultWidth, mobileMaxWidth), mobileMinWidth, mobileMaxWidth)
    local preferredHeight = math.max(tonumber(Config.MenuHeight) or mobileDefaultHeight, math.floor(bootViewport.Y * 0.78))
    frameHeight = math.clamp(math.min(preferredHeight, mobileMaxHeight), mobileMinHeight, mobileMaxHeight)
    Config.Scale = math.clamp(tonumber(Config.Scale) or 1, 0.75, 1)
else
    frameWidth = math.clamp(tonumber(Config.MenuWidth) or frameWidth, 420, desktopBounds.maxWidth)
    frameHeight = math.clamp(tonumber(Config.MenuHeight) or frameHeight, 340, desktopBounds.maxHeight)
    if dashboardMode then
        frameWidth = math.min(math.max(frameWidth, math.min(920, desktopBounds.maxWidth)), desktopBounds.maxWidth)
        frameHeight = math.min(math.max(frameHeight, math.min(610, desktopBounds.maxHeight)), desktopBounds.maxHeight)
    end
    -- Масштаб ограничен размерами экрана, чтобы окно не уходило за его края.
    local scaleByWidth = (bootViewport.X - 16) / math.max(frameWidth, 1)
    local scaleByHeight = (bootViewport.Y - 76) / math.max(frameHeight, 1)
    desktopBounds.scaleLimit = math.clamp(math.min(1.4, scaleByWidth, scaleByHeight), 0.6, 1.4)
    Config.Scale = math.clamp(tonumber(Config.Scale) or 1, 0.6, desktopBounds.scaleLimit)
end
Config.MenuWidth, Config.MenuHeight = frameWidth, frameHeight
    local viewport = bootViewport
    local MainScale = {Scale = 1}
local fitScale = math.min(
            1,
            (viewport.X - 16) / math.max(frameWidth, 1),
            (viewport.Y - 72) / math.max(frameHeight, 1)
        )
        MainScale.Scale = math.min(Config.Scale or 1, fitScale)
    return frameWidth * MainScale.Scale, frameHeight * MainScale.Scale, frameWidth, frameHeight
end
local cases = {
    {320, 568, nil, nil}, {568, 320, 1200, 1200}, {390, 844, 220, 900},
    {768, 1024, nil, nil}, {160, 160, 900, 900}, {240, 320, 220, 220},
}
for _, c in ipairs(cases) do
    local w, h, logicalW, logicalH = layout(c[1], c[2], c[3], c[4])
    assert(w <= c[1] - 16 + 0.01, "rendered mobile width exceeds viewport in " .. c[1] .. "x" .. c[2])
    assert(h <= c[2] - 72 + 0.01, "rendered mobile height exceeds viewport in " .. c[1] .. "x" .. c[2])
    assert(w > 0 and h > 0 and logicalW > 0 and logicalH > 0, "mobile size collapsed in " .. c[1] .. "x" .. c[2])
end
print("PASS source-linked mobile sizing and viewport fit across 6 cases")