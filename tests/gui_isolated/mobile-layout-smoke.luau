local function layout(x, y, savedWidth, savedHeight)
    local bootViewport = {X = x, Y = y}
    local isMobile = true
    local Config = {MenuWidth = savedWidth, MenuHeight = savedHeight, Scale = 1}local mobileMaxWidth = isMobile and math.max(200, bootViewport.X - 16) or nil
local mobileMinWidth = isMobile and math.min(240, mobileMaxWidth) or nil
local mobileMaxHeight = isMobile and math.max(160, bootViewport.Y - 72) or nil
local mobileMinHeight = isMobile and math.min(240, mobileMaxHeight) or nil
local mobileDefaultWidth = isMobile and mobileMaxWidth or 420
local mobileDefaultHeight = isMobile and math.max(mobileMinHeight, math.min(math.floor(bootViewport.Y * 0.78), mobileMaxHeight)) or 360
local frameWidth = isMobile and mobileDefaultWidth or 760
local frameHeight = isMobile and mobileDefaultHeight or 520


local desktopBounds = {maxWidth = 1100, maxHeight = 900, scaleLimit = 1.4}if isMobile then
    frameWidth = math.clamp(math.min(tonumber(Config.MenuWidth) or mobileDefaultWidth, mobileMaxWidth), mobileMinWidth, mobileMaxWidth)
    local preferredHeight = math.max(tonumber(Config.MenuHeight) or mobileDefaultHeight, math.floor(bootViewport.Y * 0.78))
    frameHeight = math.clamp(math.min(preferredHeight, mobileMaxHeight), mobileMinHeight, mobileMaxHeight)
    Config.Scale = math.clamp(tonumber(Config.Scale) or 1, 0.75, 1)

    end
    local fitScale = math.min(1, (x - 16) / math.max(frameWidth, 1), (y - 72) / math.max(frameHeight, 1))
    local renderedScale = math.min(Config.Scale or 1, fitScale)
    return frameWidth * renderedScale, frameHeight * renderedScale, frameWidth, frameHeight
end
local cases = {
    {320, 568, nil, nil}, {568, 320, 1200, 1200}, {390, 844, 220, 900},
    {768, 1024, nil, nil}, {160, 160, 900, 900}, {240, 320, 220, 220},
}
for _, c in ipairs(cases) do
    local w, h = layout(c[1], c[2], c[3], c[4])
    assert(w <= c[1] - 16 + 0.01, "rendered mobile width exceeds viewport in " .. c[1] .. "x" .. c[2])
    assert(h <= c[2] - 72 + 0.01, "rendered mobile height exceeds viewport in " .. c[1] .. "x" .. c[2])
    assert(w > 0 and h > 0, "mobile size collapsed in " .. c[1] .. "x" .. c[2])
end
print("PASS mobile sizing and fit across 6 viewport cases")