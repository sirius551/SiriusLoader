local function makeContainer(parent)
    local container = {Children = {}, Parent = parent, Visible = true}
    function container:Add(child)
        table.insert(self.Children, child)
        child.Parent = self
        return child
    end
    function container:GetChildren() return self.Children end
    return container
end

local Config = {Language = "en", Notifications = false}
local suppressSnapshotNotifications = false
local Theme = {Accent = "theme-accent", Top = "top", Text = "text", SubText = "subtext"}
local isMobile = false
local NotifyHolder = makeContainer({})
local created, tweenCalls, spawnCallbacks, waits = {}, {}, {}, {}
local destroyedHolders = 0
local Enum = {
    Font = {GothamBlack = {}, GothamBold = {}, Gotham = {}},
    TextXAlignment = {Left = {}}, TextYAlignment = {Top = {}}, TextTruncate = {AtEnd = {}},
    EasingStyle = {Quint = {}, Quad = {}, Linear = {}}, EasingDirection = {In = {}, Out = {}},
}
local UDim2 = {new = function(...) return {...} end, fromOffset = function(...) return {...} end}
local Color3 = {fromRGB = function(r, g, b) return string.format("rgb-%d-%d-%d", r, g, b) end}
local function LocalizeText(value)
    local translations = { ["Ошибка"] = "Error", ["Предупреждение"] = "Warning", ["Сбой настройки"] = "Setting failed" }
    return translations[value] or value
end
local function Round() end
local function New(className, properties, parent)
    local object = properties or {}
    object.ClassName = className
    object.Children = {}
    function object:Destroy()
        if self.Parent and self.Parent.Children then
            for index, child in ipairs(self.Parent.Children) do
                if child == self then table.remove(self.Parent.Children, index); break end
            end
        end
        self.Parent = nil
        if self.ClassName == "Frame" and self.ZIndex == 51 then destroyedHolders += 1 end
    end
    local click = {Connect = function(_, callback) object.MouseButton1ClickCallback = callback end}
    local hover = {Connect = function() end}
    object.MouseButton1Click, object.MouseEnter, object.MouseLeave = click, hover, hover
    table.insert(created, object)
    if parent and parent.Add then parent:Add(object) else object.Parent = parent end
    return object
end
local function Tween(target, duration, properties)
    table.insert(tweenCalls, {target = target, duration = duration, properties = properties})
    for property, value in pairs(properties) do target[property] = value end
    return {Completed = {Wait = function() end}}
end
local task = {
    spawn = function(callback) table.insert(spawnCallbacks, callback) end,
    wait = function(duration) table.insert(waits, duration) end,
}

local function Notify(title, text, dur, force)
    -- Snapshot restore replays control callbacks to reactivate features.
    -- Do not show their routine state messages as if the user changed settings.
    if suppressSnapshotNotifications then return end
    if Config.Language == "en" or Config.Language == "ru" then
        title = LocalizeText(title)
        text = LocalizeText(text)
    end
    if not Config.Notifications and not force then return end
    dur = math.max(tonumber(dur) or 3, 1.5)

    local titleText = tostring(title or "SiriusLoader")
    local messageText = tostring(text or "")
    local lowerTitle = string.lower(titleText)
    local accent = Theme.Accent
    local iconText = "SL"
    if lowerTitle:find("error", 1, true) or lowerTitle:find("ошиб", 1, true) then
        accent = Color3.fromRGB(245, 86, 95)
        iconText = "!"
    elseif lowerTitle:find("warning", 1, true) or lowerTitle:find("предуп", 1, true) then
        accent = Color3.fromRGB(245, 177, 70)
        iconText = "!"
    elseif lowerTitle:find("success", 1, true) or lowerTitle:find("готов", 1, true)
        or lowerTitle:find("успеш", 1, true) or lowerTitle:find("загружен", 1, true) then
        accent = Color3.fromRGB(83, 205, 145)
        iconText = "✓"
    end

    local holder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, isMobile and 78 or 82),
        ClipsDescendants = false,
    }, NotifyHolder)
    holder.ZIndex = 51

    local card = New("Frame", {
        BackgroundColor3 = Theme.Top,
        BackgroundTransparency = 0.02,
        Size = UDim2.new(1, 0, 1, 0),
        Position = UDim2.new(1, 28, 0, 0),
        BorderSizePixel = 0,
        ZIndex = 52,
        ClipsDescendants = true,
    }, holder)
    Round(card, 12)

    New("UIStroke", {
        Color = accent,
        Transparency = 0.68,
        Thickness = 1,
    }, card)

    local icon = New("TextLabel", {
        BackgroundColor3 = accent,
        BackgroundTransparency = 0.82,
        Position = UDim2.new(0, 11, 0, 11),
        Size = UDim2.fromOffset(27, 27),
        Font = Enum.Font.GothamBlack,
        Text = iconText,
        TextColor3 = accent,
        TextSize = 13,
        ZIndex = 54,
    }, card)
    Round(icon, 9)

    New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 47, 0, 9),
        Size = UDim2.new(1, -83, 0, 20),
        Font = Enum.Font.GothamBold,
        Text = titleText,
        TextColor3 = Theme.Text,
        TextSize = isMobile and 11 or 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 54,
    }, card)

    New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 47, 0, 31),
        Size = UDim2.new(1, -60, 0, isMobile and 33 or 37),
        Font = Enum.Font.Gotham,
        Text = messageText,
        TextColor3 = Theme.SubText,
        TextSize = isMobile and 10 or 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        ZIndex = 54,
    }, card)

    local closeButton = New("TextButton", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -29, 0, 7),
        Size = UDim2.fromOffset(22, 22),
        Font = Enum.Font.GothamBold,
        Text = "×",
        TextColor3 = Theme.SubText,
        TextSize = 17,
        AutoButtonColor = false,
        ZIndex = 55,
    }, card)

    local progressTrack = New("Frame", {
        BackgroundColor3 = Color3.fromRGB(70, 76, 90),
        BackgroundTransparency = 0.45,
        Position = UDim2.new(0, 12, 1, -4),
        Size = UDim2.new(1, -24, 0, 2),
        BorderSizePixel = 0,
        ZIndex = 55,
    }, card)
    Round(progressTrack, 2)
    local progressFill = New("Frame", {
        BackgroundColor3 = accent,
        Size = UDim2.new(1, 0, 1, 0),
        BorderSizePixel = 0,
        ZIndex = 56,
    }, progressTrack)
    Round(progressFill, 2)

    local closed = false
    local function closeNotification()
        if closed then return end
        closed = true
        local hideTween = Tween(card, 0.2, {
            Position = UDim2.new(1, 28, 0, 0),
            BackgroundTransparency = 1,
        }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        if hideTween then hideTween.Completed:Wait() end
        if holder.Parent then holder:Destroy() end
    end

    closeButton.MouseButton1Click:Connect(closeNotification)
    closeButton.MouseEnter:Connect(function()
        Tween(closeButton, 0.12, {TextColor3 = Theme.Text}, Enum.EasingStyle.Quad)
    end)
    closeButton.MouseLeave:Connect(function()
        Tween(closeButton, 0.12, {TextColor3 = Theme.SubText}, Enum.EasingStyle.Quad)
    end)

    local showTween = Tween(card, 0.34, {
        Position = UDim2.new(0, 0, 0, 0),
    }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    Tween(progressFill, dur, {Size = UDim2.new(0, 0, 1, 0)}, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)

    task.spawn(function()
        if showTween then showTween.Completed:Wait() end
        task.wait(dur)
        if not closed and card.Parent then closeNotification() end
    end)
end

-- Экран загрузки убран: главное окно появляется сразу после построения вкладок.

-- ==================== ГЛАВНОЕ ОКНО ====================

local function findCreated(className, text)
    for index = #created, 1, -1 do
        local object = created[index]
        if object.ClassName == className and (text == nil or object.Text == text) then return object end
    end
end
local function countNotificationHolders() return #NotifyHolder:GetChildren() end

Notify("Обычное сообщение", "Не показывать", 2)
assert(countNotificationHolders() == 0 and #tweenCalls == 0, "disabled notifications should be suppressed")
suppressSnapshotNotifications = true
Notify("Ошибка", "Не показывать и принудительно", 2, true)
assert(countNotificationHolders() == 0 and #tweenCalls == 0, "snapshot callback suppression should take precedence over force")
suppressSnapshotNotifications = false
print("PASS notification and snapshot suppression")

Notify("Ошибка", "Сбой настройки", 0, true)
assert(countNotificationHolders() == 1, "force should show notification while the setting is disabled")
local errorIcon = findCreated("TextLabel", "!")
local errorTitle = findCreated("TextLabel", "Error")
local errorMessage = findCreated("TextLabel", "Setting failed")
assert(errorIcon and errorIcon.TextColor3 == "rgb-245-86-95", "localized error notification should use error color and icon")
assert(errorTitle and errorMessage, "notification title and body should use translated text")
local minDurationFound = false
for _, call in ipairs(tweenCalls) do
    if call.target and call.target.Size and call.properties.Size and call.duration == 1.5 then minDurationFound = true end
end
assert(minDurationFound, "notification duration should clamp to 1.5 seconds")
print("PASS forced localized error uses error style and minimum duration")

spawnCallbacks[#spawnCallbacks]()
assert(countNotificationHolders() == 0 and destroyedHolders == 1 and #waits == 1 and waits[1] == 1.5, "notification timer should close and release its holder")
local firstClose = findCreated("TextButton")
assert(firstClose and firstClose.MouseButton1ClickCallback, "close button callback was not connected")
firstClose.MouseButton1ClickCallback()
assert(destroyedHolders == 1, "closing an already expired notification should be idempotent")
print("PASS timer expiry closes notification once")

Config.Notifications = true
isMobile = true
Notify("Предупреждение", "Мобильное сообщение", nil)
assert(countNotificationHolders() == 1, "enabled notification should be shown")
local warningIcon = findCreated("TextLabel", "!")
local warningHolder = NotifyHolder:GetChildren()[1]
assert(warningIcon and warningIcon.TextColor3 == "rgb-245-177-70", "warning notification should use warning color")
assert(warningHolder.Size[4] == 78 and #spawnCallbacks == 2, "mobile notification geometry or timer was not selected")
local secondClose = findCreated("TextButton")
local completedBeforeClose = destroyedHolders
secondClose.MouseButton1ClickCallback()
secondClose.MouseButton1ClickCallback()
assert(countNotificationHolders() == 0 and destroyedHolders == completedBeforeClose + 1, "manual close should destroy one holder even when repeated")
print("PASS warning notification mobile size and repeated manual close")
