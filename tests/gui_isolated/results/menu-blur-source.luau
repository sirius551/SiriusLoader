local Config = {MenuBlurEnabled = true, MenuBlurSize = 24}
local isMobile = false
local uiVisible = true
local menuBlurEffect = {Parent = true, Enabled = false, Size = 0}
local menuBlurTween = nil
local menuBlurToken = 0
local Enum = {EasingStyle = {Quint = {}}, EasingDirection = {Out = {}, In = {}}}
local tweens = {}
local function Tween(target, duration, properties, style, direction)
    local tween = {target = target, duration = duration, properties = properties, style = style, direction = direction, cancelled = false, completion = nil}
    function tween:Cancel() self.cancelled = true end
    tween.Completed = {Connect = function(_, callback) tween.completion = callback end}
    for property, value in pairs(properties) do target[property] = value end
    table.insert(tweens, tween)
    return tween
end

local function SetMenuBlur(active)
    active = active and Config.MenuBlurEnabled == true
    if not menuBlurEffect or not menuBlurEffect.Parent then return end
    menuBlurToken += 1
    local token = menuBlurToken
    if menuBlurTween then
        pcall(function() menuBlurTween:Cancel() end)
        menuBlurTween = nil
    end
    if active then
        menuBlurEffect.Enabled = true
        local duration = isMobile and 0.36 or 0.44
        menuBlurTween = Tween(menuBlurEffect, duration, {
            Size = math.clamp(tonumber(Config.MenuBlurSize) or 16, 0, 56),
        }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    else
        local duration = isMobile and 0.24 or 0.30
        menuBlurTween = Tween(menuBlurEffect, duration, {Size = 0}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        if menuBlurTween then
            menuBlurTween.Completed:Connect(function()
                if token == menuBlurToken and menuBlurEffect and menuBlurEffect.Parent
                    and (not uiVisible or not Config.MenuBlurEnabled) then
                    menuBlurEffect.Enabled = false
                end
            end)
        end
    end
end

SetMenuBlur(true)
assert(menuBlurEffect.Enabled and menuBlurEffect.Size == 24 and menuBlurTween.duration == 0.44, "desktop open should enable blur with configured size and duration")
local firstOpen = menuBlurTween
SetMenuBlur(false)
assert(firstOpen.cancelled and menuBlurEffect.Size == 0 and menuBlurTween.duration == 0.30 and menuBlurTween.completion, "desktop close should cancel prior tween and fade to zero")
local staleClose = menuBlurTween
Config.MenuBlurSize = 90
SetMenuBlur(true)
assert(staleClose.cancelled and menuBlurEffect.Enabled and menuBlurEffect.Size == 56 and menuBlurTween.duration == 0.44, "reopen should cancel fade and clamp size to upper bound")
staleClose.completion()
assert(menuBlurEffect.Enabled, "stale close callback disabled blur after reopening")
print("PASS desktop open/close, tween cancellation, clamping, and stale completion")

Config.MenuBlurSize = -4
SetMenuBlur(true)
assert(menuBlurEffect.Size == 0 and menuBlurEffect.Enabled, "negative blur size should clamp to zero")
Config.MenuBlurSize = "invalid"
SetMenuBlur(true)
assert(menuBlurEffect.Size == 16, "invalid blur size should use default")
print("PASS size bounds and invalid setting fallback")

isMobile = true
SetMenuBlur(true)
assert(menuBlurTween.duration == 0.36, "mobile blur open duration was not selected")
Config.MenuBlurEnabled = false
SetMenuBlur(true)
assert(menuBlurEffect.Size == 0 and menuBlurTween.duration == 0.24, "disabled setting should use mobile close fade")
local disableCompletion = menuBlurTween.completion
uiVisible = false
disableCompletion()
assert(not menuBlurEffect.Enabled, "completed close should disable blur after the menu closes")
print("PASS mobile timing and disable-after-close behavior")

local priorToken, priorTweenCount = menuBlurToken, #tweens
menuBlurEffect.Parent = nil
SetMenuBlur(true)
assert(menuBlurToken == priorToken and #tweens == priorTweenCount, "destroyed effect should not create a tween")
menuBlurEffect = nil
SetMenuBlur(false)
assert(menuBlurToken == priorToken and #tweens == priorTweenCount, "missing effect should be a no-op")
print("PASS missing or destroyed blur effect is a safe no-op")
