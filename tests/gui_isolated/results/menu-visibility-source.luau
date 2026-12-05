local Config = {ToggleKey = "RightShift", MenuAnimation = "none", MenuAnimationMode = "snappy", Scale = 0.9, Transparency = 0.2}
local initialEntranceStarted, initialEntranceSkipped = false, false
local menuAnimationToken = 0
local tutorialOverlay = {Visible = false}
local minimized = false
local ScreenGui = {Enabled = false}
local restingPosition = {X = {Scale = 0.5, Offset = 0}, Y = {Scale = 0.5, Offset = 0}}
local MainFrame = {Parent = true, Position = restingPosition, Visible = false, Rotation = 4, BackgroundTransparency = 0.8, Size = nil}
local MainScale = {Scale = 0.5}
local Body = {Visible = false, Position = nil}
local uiVisible = false
local frameWidth, frameHeight, bodyTop, isMobile = 480, 360, 42, false
local ActiveSliderDrag = {releases = 0}
ActiveSliderDrag.Release = function() ActiveSliderDrag.releases += 1 end
local keyValid, warningCount, blurCalls = true, 0, {}
local Enum = {EasingStyle = {Quint = {}, Quad = {}}, EasingDirection = {Out = {}, In = {}}}
local UDim2 = {new = function(...) return {...} end}
local function HasValidMenuToggleKey() return keyValid end
local function WarnMissingMenuBind() warningCount += 1 end
local function SetMenuBlur(active) table.insert(blurCalls, active) end
local tweenCalls, delayedCallbacks, clampCalls = {}, {}, 0
local function Tween(target, duration, properties, style, direction)
    table.insert(tweenCalls, {target = target, duration = duration, properties = properties, style = style, direction = direction})
    for property, value in pairs(properties) do target[property] = value end
end
local task = {delay = function(duration, callback) table.insert(delayedCallbacks, {duration = duration, callback = callback}) end}
local function ClampFrameToScreen() clampCalls += 1 end

local function SetVisible(v)
    if not initialEntranceStarted then initialEntranceSkipped = true end
    if not v and not HasValidMenuToggleKey() then
        WarnMissingMenuBind()
        return false
    end
    if tutorialOverlay then
        tutorialOverlay.Visible = v and not minimized
    end
    -- Если ScreenGui отключили (например, режимом скриншота), сначала возвращаем оболочку.
    if v and ScreenGui and not ScreenGui.Enabled then
        ScreenGui.Enabled = true
    end
    menuAnimationToken += 1
    local token = menuAnimationToken
    local profileName = Config.MenuAnimationMode or "smooth"
    local profileSpeed = profileName == "snappy" and 0.62 or (profileName == "minimal" and 0.42 or 1)
    local profileEase = profileName == "smooth" and Enum.EasingStyle.Quint or Enum.EasingStyle.Quad
    local mode = Config.MenuAnimation or "book"
    if profileName == "minimal" and mode ~= "none" then mode = "fade" end
    local restingPosition = MainFrame.Position
    local targetHeight = minimized and 38 or frameHeight
    SetMenuBlur(v)

    if v then
        uiVisible = true
        MainFrame.Visible = true
        -- Содержимое становится видимым сразу: окно раскрывается вокруг него,
        -- а ClipsDescendants аккуратно открывает функции по мере расширения окна.
        Body.Visible = false
        Body.Position = UDim2.new(0, 0, 0, bodyTop + (isMobile and 8 or 12))
        MainFrame.Position = restingPosition
        MainFrame.Rotation = 0
        MainFrame.BackgroundTransparency = 1

        if mode == "none" then
            MainFrame.Size = UDim2.new(0, frameWidth, 0, targetHeight)
            MainScale.Scale = Config.Scale
            MainFrame.BackgroundTransparency = Config.Transparency
            Body.Visible = not minimized
            return
        elseif mode == "slide" then
            MainFrame.Position = UDim2.new(restingPosition.X.Scale, restingPosition.X.Offset + (isMobile and 0 or 34),
                restingPosition.Y.Scale, restingPosition.Y.Offset + (isMobile and 18 or 0))
            MainFrame.Size = UDim2.new(0, frameWidth, 0, targetHeight)
            MainScale.Scale = Config.Scale
        elseif mode == "fade" then
            MainFrame.Size = UDim2.new(0, frameWidth, 0, targetHeight)
            MainScale.Scale = Config.Scale * 0.985
        elseif mode == "book" then
            MainFrame.Size = UDim2.new(0, 18, 0, math.max(38, targetHeight * 0.96))
            MainFrame.Rotation = 0
            MainScale.Scale = math.max(Config.Scale * 0.96, 0.05)
        else -- zoom
            MainFrame.Size = UDim2.new(0, frameWidth * 0.88, 0, targetHeight * 0.88)
            MainScale.Scale = math.max(Config.Scale * 0.84, 0.05)
        end

        local revealSeam
        if mode == "book" then
            revealSeam = New("Frame", {
                Name = "MenuRevealSeam",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, 0, 0.5, 0),
                Size = UDim2.new(0, 2, 1, -22),
                BackgroundColor3 = Theme.Accent,
                BackgroundTransparency = 0.12,
                BorderSizePixel = 0,
                ZIndex = 90,
                Active = false,
            }, MainFrame)
            Round(revealSeam, 2)
        end

        local duration = (isMobile and 0.38 or 0.46) * profileSpeed
        task.delay(duration * 0.20, function()
            if token == menuAnimationToken and uiVisible and MainFrame.Parent and not minimized then
                Body.Visible = true
            end
        end)
        Tween(MainFrame, duration, {
            Size = UDim2.new(0, frameWidth, 0, targetHeight),
            Position = restingPosition,
            Rotation = 0,
            BackgroundTransparency = Config.Transparency,
        }, mode == "book" and profileName == "smooth" and Enum.EasingStyle.Back or profileEase, Enum.EasingDirection.Out)
        Tween(MainScale, duration, {Scale = Config.Scale},
            profileEase, Enum.EasingDirection.Out)
        if not minimized then
            Tween(Body, duration * 0.82, {Position = UDim2.new(0, 0, 0, bodyTop)}, profileEase, Enum.EasingDirection.Out)
        end
        if revealSeam then
            Tween(revealSeam, duration * 0.72, {BackgroundTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            task.delay(duration * 0.76, function()
                if revealSeam and revealSeam.Parent then revealSeam:Destroy() end
            end)
        end
        task.delay(duration + 0.03, function()
            if token == menuAnimationToken and uiVisible and MainFrame.Parent then
                MainFrame.Position = restingPosition
                MainFrame.Rotation = 0
                Body.Visible = not minimized
                if not minimized then Body.Position = UDim2.new(0, 0, 0, bodyTop) end
                ClampFrameToScreen(MainFrame)
            end
        end)
    else
        if ActiveSliderDrag and ActiveSliderDrag.Release then pcall(ActiveSliderDrag.Release) end
        uiVisible = false
        Body.Visible = false
        if mode == "none" then
            MainFrame.Visible = false
            MainFrame.Position = restingPosition
            MainFrame.Rotation = 0
            return
        end

        local duration = (isMobile and 0.24 or 0.30) * profileSpeed
        local targetPosition = restingPosition
        local targetRotation = 0
        local targetScale = Config.Scale * 0.94
        local targetSize = UDim2.new(0, frameWidth * 0.92, 0, targetHeight * 0.92)
        if mode == "slide" then
            targetPosition = UDim2.new(restingPosition.X.Scale, restingPosition.X.Offset - (isMobile and 0 or 28),
                restingPosition.Y.Scale, restingPosition.Y.Offset + (isMobile and 16 or 0))
            targetSize = UDim2.new(0, frameWidth, 0, targetHeight)
        elseif mode == "fade" then
            targetSize = UDim2.new(0, frameWidth, 0, targetHeight)
        elseif mode == "book" then
            targetRotation = 0
            targetScale = Config.Scale * 0.96
            targetSize = UDim2.new(0, 18, 0, math.max(38, targetHeight * 0.96))
        elseif mode == "zoom" then
            targetScale = Config.Scale * 0.82
        end

        Tween(MainFrame, duration, {
            Size = targetSize,
            Position = targetPosition,
            Rotation = targetRotation,
            BackgroundTransparency = 1,
        }, profileEase, Enum.EasingDirection.In)
        Tween(MainScale, duration, {Scale = math.max(targetScale, 0.05)},
            profileEase, Enum.EasingDirection.In)
        task.delay(duration + 0.02, function()
            if token == menuAnimationToken and not uiVisible then
                MainFrame.Visible = false
                MainFrame.Size = UDim2.new(0, frameWidth, 0, targetHeight)
                MainFrame.Position = restingPosition
                MainFrame.Rotation = 0
                MainFrame.BackgroundTransparency = Config.Transparency
                MainScale.Scale = Config.Scale
            end
        end)
    end
end

local openedResult = SetVisible(true)
assert(openedResult == nil and uiVisible and MainFrame.Visible and ScreenGui.Enabled, "show should enable and expose the main UI")
assert(Body.Visible and Body.Position[4] == bodyTop + 12 and MainFrame.Position == restingPosition, "show should reveal body at resting position in no-animation mode")
assert(MainScale.Scale == Config.Scale and MainFrame.BackgroundTransparency == Config.Transparency, "show should restore configured scale and transparency")
assert(initialEntranceSkipped and tutorialOverlay.Visible and blurCalls[1] == true, "show should update entrance/tutorial/blur state")
print("PASS menu show restores configured UI state")

keyValid = false
local priorToken, priorReleases = menuAnimationToken, ActiveSliderDrag.releases
local closedResult = SetVisible(false)
assert(closedResult == false and warningCount == 1, "hide with invalid key should be rejected and warn")
assert(uiVisible and MainFrame.Visible and menuAnimationToken == priorToken and ActiveSliderDrag.releases == priorReleases, "rejected hide should not mutate visibility, token, or drag state")
assert(blurCalls[#blurCalls] == true, "rejected hide should leave blur active")
print("PASS invalid key prevents hide without state changes")

keyValid = true
SetVisible(false)
assert(not uiVisible and not MainFrame.Visible and not Body.Visible, "valid hide should close menu and body")
assert(MainFrame.Position == restingPosition and MainFrame.Rotation == 0 and MainScale.Scale == Config.Scale, "hide should restore resting geometry")
assert(not tutorialOverlay.Visible and blurCalls[#blurCalls] == false and ActiveSliderDrag.releases == priorReleases + 1, "hide should release drag and update tutorial/blur")
print("PASS menu hide closes UI and releases active drag")

minimized = true
SetVisible(true)
assert(MainFrame.Visible and uiVisible and not Body.Visible and MainFrame.Size[4] == 38, "show while minimized should reveal only the compact bar")
assert(not tutorialOverlay.Visible, "tutorial overlay should stay hidden while minimized")
print("PASS minimized menu opens as a compact bar")

minimized = false
SetVisible(false)
Config.MenuAnimation = "fade"
Config.MenuAnimationMode = "snappy"
local tweenStart, delayStart = #tweenCalls, #delayedCallbacks
SetVisible(true)
assert(MainFrame.Visible and uiVisible and MainFrame.Size[4] == frameHeight, "animated show should expose target frame dimensions")
assert(#tweenCalls == tweenStart + 3 and math.abs(tweenCalls[tweenStart + 1].duration - 0.46 * 0.62) < 0.0001, "snappy fade show should use expected tweens and duration")
assert(#delayedCallbacks == delayStart + 2, "animated show should schedule body reveal and completion")
delayedCallbacks[delayStart + 1].callback()
assert(Body.Visible, "current animation token should reveal the body")
local staleShowCompletion = delayedCallbacks[delayStart + 2].callback
local beforeCloseTweens, beforeCloseDelays = #tweenCalls, #delayedCallbacks
SetVisible(false)
assert(not uiVisible and not Body.Visible and #tweenCalls == beforeCloseTweens + 2, "animated hide should fade frame and scale")
assert(math.abs(tweenCalls[beforeCloseTweens + 1].duration - 0.30 * 0.62) < 0.0001, "snappy fade hide should use expected duration")
assert(#delayedCallbacks == beforeCloseDelays + 1, "animated hide should schedule final closure")
local clampBeforeStaleCompletion = clampCalls
staleShowCompletion()
assert(MainFrame.Visible and not Body.Visible and clampCalls == clampBeforeStaleCompletion, "stale show completion must not reveal the body or finalize a closing menu")
delayedCallbacks[#delayedCallbacks].callback()
assert(not MainFrame.Visible and MainScale.Scale == Config.Scale and MainFrame.BackgroundTransparency == Config.Transparency, "current hide completion should restore closed state")
print("PASS snappy fade timing, delayed reveal, and stale animation token")
