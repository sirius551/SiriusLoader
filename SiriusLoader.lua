Warning: truncated output (original token count: 266580)
... 17744 bytes omitted ...

-- ==================== СЕРВИСЫ ====================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")
local CoreGui = game:GetService("CoreGui")
local ExecutorEnv: any = _G
if type(getgenv) == "function" then
    local envOk, envResult = pcall(getgenv)
    if envOk and type(envResult) == "table" then ExecutorEnv = envResult end
end

-- Сохраняем путь именно к локальному исходнику, если executor передал имя чанка.
-- Если запуск выполнен через loadstring(readfile(...)) без имени чанка,
-- путь можно указать в настройках; угадывать его небезопасно.
do
    local storedPath = ExecutorEnv.SiriusLoaderSourcePath
    local function cleanSourcePath(value)
        if type(value) ~= "string" then return nil end
        value = value:gsub("^%s+", ""):gsub("%s+$", "")
        value = value:gsub("^@", ""):gsub("^=", "")
        if value == "" or value:find("[string", 1, true) or value:match("^https?://") then return nil end
        if value:match("%.lua$") or value:match("%.txt$") or value:match("^[A-Za-z]:[/\\]") or value:match("^[/\\]") then
            return value
        end
        return nil
    end
    if type(storedPath) ~= "string" or storedPath == "" then
        local dbg = debug
        if type(dbg) == "table" and type(dbg.getinfo) == "function" then
            for level = 2, 6 do
                local ok, info = pcall(dbg.getinfo, level, "S")
                if ok and type(info) == "table" then
                    local candidate = cleanSourcePath(info.source)
                    if candidate and type(isfile) == "function" then
                        local exists = false
                        pcall(function() exists = isfile(candidate) end)
                        if exists then storedPath = candidate break end
                    end
                end
            end
        end
    end
    if type(storedPath) == "string" and storedPath ~= "" then
        ExecutorEnv.SiriusLoaderSourcePath = storedPath
    end
end

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then LocalPlayer = Players.PlayerAdded:Wait() end
local PlayerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    or LocalPlayer:WaitForChild("PlayerGui", 15)
if not PlayerGui then
    error("[SiriusLoader] PlayerGui не появился за 15 секунд. Перезапусти скрипт после полной загрузки Roblox.", 0)
end
local Camera = workspace.CurrentCamera

-- ==================== ЗАЩИТА ОТ ДУБЛЯ ====================
-- 1) Если есть зарегистрированная функция выгрузки (с этого или предыдущего запуска) — вызываем её.
if type(ExecutorEnv) == "table" then
    if ExecutorEnv.HubUnload then pcall(ExecutorEnv.HubUnload) end
end
-- 2) Подчищаем любые "осиротевшие" интерфейсы по имени — на случай, если прошлый
--    запуск упал ДО регистрации HubUnload (старая версия скрипта, краш на старте и т.п.)
--    и обычный pcall(ExecutorEnv.HubUnload) выше их не поймал.
do
    -- Каждый root проверяем и чистим сразу по месту (без промежуточного массива
    -- с возможными "дырами" из nil, которые обрывают ipairs раньше времени).
    local function sweepRoot(root)
        if not root then return end
        local ok, children = pcall(function() return root:GetChildren() end)
        if not ok or not children then return end
        for _, child in ipairs(children) do
            if child.Name == "SiriusLoaderHub" then
                pcall(function() child:Destroy() end)
            end
        end
    end
    pcall(function() sweepRoot(game:GetService("CoreGui")) end)
    pcall(function() if gethui then sweepRoot(gethui()) end end)
    pcall(function() sweepRoot(Players.LocalPlayer:WaitForChild("PlayerGui", 2)) end)
end

-- ==================== ОПРЕДЕЛЕНИЕ УСТРОЙСТВА ====================
local bootCamera = workspace.CurrentCamera
local bootViewport = bootCamera and bootCamera.ViewportSize or Vector2.new(420, 760)
local isMobile = UIS.TouchEnabled and (
    not UIS.KeyboardEnabled or math.min(bootViewport.X, bootViewport.Y) < 900
)
local Author = "@ESlor6270"

local mobileMaxWidth = isMobile and math.max(200, bootViewport.X - 16) or nil
local mobileMinWidth = isMobile and math.min(240, mobileMaxWidth) or nil
local mobileMaxHeight = isMobile and math.max(160, bootViewport.Y - 72) or nil
local mobileMinHeight = isMobile and math.min(240, mobileMaxHeight) or nil
local mobileDefaultWidth = isMobile and mobileMaxWidth or 420
local mobileDefaultHeight = isMobile and math.max(mobileMinHeight, math.min(math.floor(bootViewport.Y * 0.78), mobileMaxHeight)) or 360
local frameWidth = isMobile and mobileDefaultWidth or 760
local frameHeight = isMobile and mobileDefaultHeight or 520

-- ==================== КОНФИГ ====================
local CONFIG_FILE = "SiriusLoader_Config.json"
local Config = {
    Accent = {114, 137, 218},
    Transparency = 0,
    Scale = 1,
    ToggleKey = "RightShift",
    BlockGamePassPrompts = true,
    Notifications = true,
    Binds = {},
    BindModes = {},
    BindHUDEnabled = false,
    HiddenTabs = {},
    HiddenTabsVersion = 2,
    SectionOrder = {},
    AutoGameProfiles = true,
    GameProfileBindings = {},
    FavoriteServers = {},
    RecentServers = {},
    Language = nil,
    LightTheme = false,
    WallpaperId = "",
    WallpaperSpriteId = "",
    WallpaperFrames = 16,
    WallpaperColumns = 4,
    WallpaperFPS = 12,
    WallpaperTransparency = 0.15,
    WallpaperFilePath = "",
    WallpaperFileAnimated = false,
    SourceFilePath = type(ExecutorEnv.SiriusLoaderSourcePath) == "string" and ExecutorEnv.SiriusLoaderSourcePath or "",
    MenuWidth = isMobile and 420 or 760,
    MenuHeight = isMobile and 360 or 520,
    InterfaceStyle = "dashboard",
    MenuAnimation = "book",
    MenuAnimationMode = "smooth",
    MenuBlurEnabled = true,
    MenuBlurSize = 16,
    MenuBlurDefaultsVersion = 2,
    JumpBehindMaxDistance = 10000,
    ESPChamsStyle = "Glow + Fill",
    ESPBoxStyle = "Corners",
    ESPHeadOutlineThickness = 1.5,
    ESPChamsFillEnabled = true,
    ESPChamsOutlineEnabled = true,
    ESPChamsGlowEnabled = true,
    ESPChamsThroughWalls = true,
    ESPChamsGlowIntensity = 0.6,
    TutorialCompleted = false,
    ESPUnlimitedDistance = true,
    ESPMinDistance = 0,
    ESPMaxDistance = 2000,
    ESPTrustedPlayers = {},
    FPSFilterEnabled = false,
    FPSOptions = {
        Decals = true,
        Textures = true,
        Particles = false,
        Lights = false,
        Shadows = true,
        Materials = false,
        PostEffects = false,
    },
}

pcall(function()
    if isfile and readfile and isfile(CONFIG_FILE) then
        local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
        if type(data) == "table" then
            -- Older configs could contain stale HiddenTabs values from pre-release UI builds.
            -- Without an explicit schema marker, start with every category visible.
            if tonumber(data.HiddenTabsVersion) ~= 2 then
                data.HiddenTabs = {}
                data.HiddenTabsVersion = 2
            end
            -- One-time migration: configs created before the blur default was reliable
            -- may contain a stale false value. Persist the new default exactly once.
            local migrateBlurDefaults = tonumber(data.MenuBlurDefaultsVersion) ~= 2
            if migrateBlurDefaults then
                data.MenuBlurEnabled = true
                data.MenuBlurSize = 16
                data.MenuBlurDefaultsVersion = 2
            end
            for k, v in pairs(data) do Config[k] = v end
            if migrateBlurDefaults then Config.__SiriusPersistMigration = true end
        end
    end
end)

-- Защищаем интерфейс от повреждённого или старого JSON-конфига.
do
    if type(Config.Accent) ~= "table" then Config.Accent = {114, 137, 218} end
    local accentDefaults = {114, 137, 218}
    for i = 1, 3 do
        Config.Accent[i] = math.clamp(math.floor(tonumber(Config.Accent[i]) or accentDefaults[i]), 0, 255)
    end
end
Config.Scale = math.clamp(tonumber(Config.Scale) or 1, 0.6, 1.4)
Config.Transparency = math.clamp(tonumber(Config.Transparency) or 0, 0, 0.85)
Config.WallpaperTransparency = math.clamp(tonumber(Config.WallpaperTransparency) or 0.15, 0, 0.9)
Config.Notifications = Config.Notifications ~= false
Config.SourceFilePath = type(Config.SourceFilePath) == "string" and Config.SourceFilePath or ""
if Config.SourceFilePath ~= "" then
    ExecutorEnv.SiriusLoaderSourcePath = Config.SourceFilePath
end
Config.LightTheme = Config.LightTheme == true
if Config.Language ~= "en" and Config.Language ~= "ru" then Config.Language = nil end
Config.Binds = type(Config.Binds) == "table" and Config.Binds or {}
Config.BindModes = type(Config.BindModes) == "table" and Config.BindModes or {}
Config.BindHUDEnabled = Config.BindHUDEnabled == true
local validBindModes = {Press = true, Hold = true, Toggle = true, Always = true}
local function ParseBindName(value)
    if type(value) ~= "string" or value == "" then return nil end
    local parts = string.split(value, "+")
    local keyName = parts[#parts]
    if keyName == "" or keyName == "Unknown" or not Enum.KeyCode[keyName] then return nil end
    local modifiers = {Ctrl = false, Shift = false, Alt = false}
    for i = 1, #parts - 1 do
        local modifier = parts[i]
        if modifiers[modifier] == nil or modifiers[modifier] then return nil end
        modifiers[modifier] = true
    end
    -- A modifier key cannot also be its own modifier (for example Shift+LeftShift).
    if (keyName == "LeftControl" or keyName == "RightControl") and modifiers.Ctrl then return nil end
    if (keyName == "LeftShift" or keyName == "RightShift") and modifiers.Shift then return nil end
    if (keyName == "LeftAlt" or keyName == "RightAlt") and modifiers.Alt then return nil end
    return keyName, modifiers
end
Config.HiddenTabs = type(Config.HiddenTabs) == "table" and Config.HiddenTabs or {}
Config.SectionOrder = type(Config.SectionOrder) == "table" and Config.SectionOrder or {}
Config.AutoGameProfiles = Config.AutoGameProfiles ~= false
Config.GameProfileBindings = type(Config.GameProfileBindings) == "table" and Config.GameProfileBindings or {}
Config.FavoriteServers = type(Config.FavoriteServers) == "table" and Config.FavoriteServers or {}
Config.RecentServers = type(Config.RecentServers) == "table" and Config.RecentServers or {}
do
    local cleaned, seen = {}, {}
    for _, serverId in ipairs(Config.RecentServers) do
        if type(serverId) == "string" and serverId ~= "" and not seen[serverId] then
            seen[serverId] = true
            table.insert(cleaned, serverId)
            if #cleaned >= 10 then break end
        end
    end
    Config.RecentServers = cleaned
    for serverId, isFavorite in pairs(Config.FavoriteServers) do
        if type(serverId) ~= "string" or isFavorite ~= true then
            Config.FavoriteServers[serverId] = nil
        end
    end
end
for bindId, keyName in pairs(Config.Binds) do
    if type(bindId) ~= "string" or not ParseBindName(keyName) then
        Config.Binds[bindId] = nil
        Config.BindModes[bindId] = nil
    elseif not validBindModes[Config.BindModes[bindId]] then
        Config.BindModes[bindId] = "Press"
    end
end
if tonumber(Config.InterfaceStyleVersion) ~= 4 then
    Config.InterfaceStyle = "dashboard"
    Config.InterfaceStyleVersion = 4
end
Config.InterfaceStyle = Config.InterfaceStyle == "classic" and "classic" or "dashboard"
Config.MenuAnimationMode = (Config.MenuAnimationMode == "snappy" or Config.MenuAnimationMode == "minimal") and Config.MenuAnimationMode or "smooth"
Config.MenuBlurEnabled = Config.MenuBlurEnabled ~= false
Config.MenuBlurSize = math.clamp(tonumber(Config.MenuBlurSize) or 16, 0, 56)
Config.JumpBehindMaxDistance = math.clamp(tonumber(Config.JumpBehindMaxDistance) or 10000, 50, 10000)
Config.TutorialCompleted = Config.TutorialCompleted == true
Config.BlockGamePassPrompts = Config.BlockGamePassPrompts ~= false
Config.ESPUnlimitedDistance = Config.ESPUnlimitedDistance ~= false
Config.ESPMaxDistance = math.clamp(tonumber(Config.ESPMaxDistance) or 2000, 100, 10000)
Config.ESPMinDistance = math.clamp(tonumber(Config.ESPMinDistance) or 0, 0, Config.ESPMaxDistance)
Config.ESPTrustedPlayers = type(Config.ESPTrustedPlayers) == "table" and Config.ESPTrustedPlayers or {}
Config.FPSOptions = type(Config.FPSOptions) == "table" and Config.FPSOptions or {}
local validMenuAnimations = {book = true, zoom = true, slide = true, fade = true, none = true}
if not validMenuAnimations[Config.MenuAnimation] then Config.MenuAnimation = "book" end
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
local mobilePreferredWidth = frameWidth
local mobilePreferredHeightRatio = frameHeight / math.max(bootViewport.Y, 1)
local mobileWidthAutoFit = isMobile and frameWidth >= mobileMaxWidth - 2
local dashboardTwoColumns = dashboardMode and not isMobile and frameWidth >= 760

-- Shared localization helper for every UI section.
local function VisualText(ru, en)
    return Config.Language == "en" and en or ru
end

-- ==================== DISPLAY LOCALIZATION ====================
-- Translates UI text at creation/update time while preserving the original Russian source strings.
local function LocalizeText(value)
    if (Config.Language ~= "en" and Config.Language ~= "ru") or type(value) ~= "string" or value == "" then
        return value
    end

    local phrases = {
        ["Выбраный игрок"] = "Selected player",
        ["В сессии нет других игроков"] = "No other players in this session",
        ["Информация о выбранном игроке появится здесь"] = "Selected player information will appear here",
        ["Совпадение не найдено. Обнови список или уточни поиск."] = "No match found. Refresh the list or refine your search.",
        ["Показать информацию о цели"] = "Show target information",
        ["Сначала выбери игрока"] = "Select a player first",
        ["Персонаж игрока пока недоступен"] = "Player character is not available yet",
        ["Цель не выбрана"] = "No target selected",
        ["Цель вышла из игры"] = "Target left the game",
        ["Выбран: никто"] = "Selected: nobody",
        ["Выбран: "] = "Selected: ",
        ["Цель выбрана: "] = "Target selected: ",
        ["Игрок отмечен на 8 секунд"] = "Player highlighted for 8 seconds",
        ["Орбита активирована"] = "Orbit enabled",
        ["Парение над целью включено"] = "Hovering above target enabled",
        ["Слежение за спиной включено"] = "Behind-target tracking enabled",
        ["Слежение перед целью включено"] = "Front-target tracking enabled",
        ["Телепортация к "] = "Teleporting to ",
        ["Face Lock включён"] = "Face Lock enabled",
        ["Distance Keeper включён"] = "Distance Keeper enabled",
        ["Camera Lock включён"] = "Camera Lock enabled",
        ["Mirror включён"] = "Mirror enabled",
        ["setclipboard недоступен"] = "setclipboard is unavailable",
        ["Авто-инфо: выключено"] = "Live info: disabled",
        ["Персонаж недоступен"] = "Character is unavailable",
        ["Сохранено: "] = "Saved: ",
        ["Загружено: "] = "Loaded: ",
        ["Не найден: "] = "Not found: ",
        ["Удалён: "] = "Deleted: ",
        ["Введи имя профиля"] = "Enter a profile name",
        ["♻ Выключить все переключатели"] = "♻ Turn off all toggles",
        ["Обновления"] = "Updates",
        ["Проверить обновления GitHub"] = "Check for GitHub updates",
        ["Интервал автоматической проверки обновлений"] = "Automatic update check interval",
        ["Интервал: Никогда"] = "Interval: Never",
        ["Интервал: 1 минута"] = "Interval: 1 minute",
        ["Интервал: 2 минуты"] = "Interval: 2 minutes",
        ["Интервал: 5 минут"] = "Interval: 5 minutes",
        ["Интервал: 10 минут"] = "Interval: 10 minutes",
        ["Интервал: 15 минут"] = "Interval: 15 minutes",
        ["Интервал: 30 минут"] = "Interval: 30 minutes",
        ["Интервал: 1 час"] = "Interval: 1 hour",
        ["Светлая / тёмная тема"] = "Light / dark theme",
        ["☀ Светлая тема"] = "☀ Light theme",
        ["Тема акцента"] = "Accent theme",
        ["Тема: Blue (по умолчанию)"] = "Theme: Blue (default)",
        ["Тема: Neon Green"] = "Theme: Neon Green",
        ["Тема: Crimson Red"] = "Theme: Crimson Red",
        ["Тема: Purple"] = "Theme: Purple",
        ["Тема: Orange"] = "Theme: Orange",
        ["Тема: Pink"] = "Theme: Pink",
        ["Тема: Cyan"] = "Theme: Cyan",
        ["Свой цвет (RGB)"] = "Custom color (RGB)",
        ["Красный (R)"] = "Red (R)",
        ["Зелёный (G)"] = "Green (G)",
        ["Синий (B)"] = "Blue (B)",
        ["Точный цвет акцента"] = "Exact accent color",
        ["Кастомизация оформления"] = "Appearance customization",
        ["Режим акцента: Однотонный"] = "Accent mode: Solid",
        ["Режим акцента: Радужный"] = "Accent mode: Rainbow",
        ["Режим акцента: Градиент"] = "Accent mode: Gradient",
        ["Первый цвет градиента (#RRGGBB)"] = "First gradient color (#RRGGBB)",
        ["Второй цвет градиента (#RRGGBB)"] = "Second gradient color (#RRGGBB)",
        ["Скорость смены цвета"] = "Color change speed",
        ["🎨 Открыть палитру цветов"] = "🎨 Open color palette",
        ["Случайный цвет интерфейса"] = "Random interface color",
        ["Стиль интерфейса"] = "Interface style",
        ["Выбери оформление меню. Стиль сохранится и применится после перезапуска скрипта."] = "Choose a menu layout. It will be saved and applied after restarting the script.",
        ["Dashboard · карточки и боковая навигация"] = "Dashboard · cards and sidebar navigation",
        ["Classic · прежний компактный вид"] = "Classic · previous compact layout",
        ["Выбранный стиль: Dashboard · нужен перезапуск"] = "Selected style: Dashboard · restart required",
        ["Выбранный стиль: Classic · нужен перезапуск"] = "Selected style: Classic · restart required",
        ["Текущий стиль: Dashboard"] = "Current style: Dashboard",
        ["Текущий стиль: Classic"] = "Current style: Classic",
        ["Режим анимаций"] = "Animation mode",
        ["Профиль анимаций"] = "Animation profile",
        ["Анимация меню"] = "Menu animation",
        ["Стиль появления и скрытия меню."] = "Menu show and hide style.",
        ["Размытие фона"] = "Background blur",
        ["Внешний вид окна"] = "Window appearance",
        ["Прозрачность фона"] = "Background transparency",
        ["Масштаб интерфейса"] = "Interface scale",
        ["Ширина меню"] = "Menu width",
        ["Высота меню"] = "Menu height",
        ["Уведомления"] = "Notifications",
        ["Обои и фон"] = "Wallpaper and background",
        ["Файл обоев"] = "Wallpaper file",
        ["Локальный файл: положи PNG/JPG в папку executor и укажи путь. Нужен getcustomasset/getsynasset."] = "Local file: place a PNG/JPG in the executor folder and enter its path. Requires getcustomasset/getsynasset.",
        ["Файл — анимированный спрайт-лист 4×4"] = "File is an animated 4×4 sprite sheet",
        ["Применить файл обоев"] = "Apply wallpaper file",
        ["ID обоев"] = "Wallpaper ID",
        ["ID аним. спрайт-листа"] = "Animated sprite sheet ID",
        ["Анимация: спрайт-лист 1024×1024 с одинаковыми кадрами."] = "Animation: a 1024×1024 sprite sheet with equal-sized frames.",
        ["Прозрачность обоев"] = "Wallpaper transparency",
        ["Частота кадров обоев"] = "Wallpaper frame rate",
        ["Применить обои"] = "Apply wallpaper",
        ["Убрать обои"] = "Remove wallpaper",
        ["На телефоне меню открывается плавающей кнопкой."] = "On phones, open the menu with the floating button.",
        ["Режимы биндов"] = "Keybind modes",
        ["Режим Toggle / Hold / Always меняется кнопкой рядом с биндом каждой функции."] = "Use the button next to a feature's keybind to change Toggle / Hold / Always mode.",
        ["HUD активных биндов"] = "Active keybind HUD",
        ["Показывать HUD биндов"] = "Show keybind HUD",
        ["Клавиша меню"] = "Menu key",
        ["Исходный файл SiriusLoader"] = "SiriusLoader source file",
        ["Сохранить путь исходного файла"] = "Save source file path",
        ["Перезагрузить из исходного файла"] = "Reload from source file",
        ["Перезагрузить SiriusLoader с GitHub"] = "Reload SiriusLoader from GitHub",
        ["Сбросить настройки"] = "Reset settings",
        ["Язык / Language"] = "Language",
        ["Видимость вкладок"] = "Tab visibility",
        ["Скрывай категории, которыми не пользуешься. Home и Settings останутся доступными."] = "Hide categories you do not use. Home and Settings will remain available.",
        ["Показывать: Home"] = "Show: Home",
        ["Показывать: Fling"] = "Show: Fling",
        ["Показывать: Combat"] = "Show: Combat",
        ["Показывать: Target"] = "Show: Target",
        ["Показывать: Rage"] = "Show: Rage",
        ["Показывать: Movement"] = "Show: Movement",
        ["Показывать: Visuals"] = "Show: Visuals",
        ["Показывать: ESP"] = "Show: ESP",
        ["Показывать: Fun"] = "Show: Fun",
        ["Показывать: Misc"] = "Show: Misc",
        ["Показывать: Player"] = "Show: Player",
        ["Показывать: Utility"] = "Show: Utility",
        ["Показывать: World"] = "Show: World",
        ["Показывать: Client"] = "Show: Client",
        ["Показывать: Executor"] = "Show: Executor",
        ["Показывать: Diagnostics"] = "Show: Diagnostics",
        ["Показывать: Extras"] = "Show: Extras",
        ["Показывать: Configs"] = "Show: Configs",
        ["Нажми клавишу (Esc/Backspace — очистить)..."] = "Press a key (Esc/Backspace to clear)...",
        ["Время ожидания истекло. Настрой клавишу ещё раз."] = "Timed out. Set the key again.",
        ["Активный: нет"] = "Active: none",
        ["(нет сохранённых профилей)"] = "(no saved profiles)",
        ["Буфер не поддерживается"] = "Clipboard is not supported",
        ["Применено из буфера"] = "Applied from clipboard",
        ["Невалидный JSON в буфере"] = "Invalid JSON in clipboard",
        ["Все тоглы выключены"] = "All toggles are disabled",
        ["Не удалось записать в буфер обмена: "] = "Could not write to clipboard: ",
        ["скопировано в буфер"] = "copied to clipboard",
        ["Сейчас на сервере: "] = "Players currently on server: ",
        ["Стандартный режим восстановлен"] = "Default mode restored",
        ["FOV установлен на 70"] = "FOV set to 70",
        ["Локальные базовые значения применены"] = "Local default values applied",
        ["Все дополнительные эффекты выключены"] = "All additional effects disabled",
        ["Нажми "] = "Press ",
        [", чтобы вернуть меню"] = " to reopen the menu",
        ["Персонаж не найден"] = "Character not found",
        ["Humanoid не найден"] = "Humanoid not found",
        ["никого рядом нет"] = "no one nearby",
        ["Прыжок за спину"] = "Jump behind target",
        ["Позиция сверху"] = "Above-target position",
        ["Скорость: "] = "Speed: ",
        ["Игроков: "] = "Players: ",
        ["Окно"] = "Window",
        ["Возвращено в центр"] = "Moved back to center",
        ["Конфиги"] = "Profiles",
        ["Настройки"] = "Settings",
        ["Сброшено по умолчанию"] = "Reset to defaults",
        ["Язык"] = "Language",
        ["Интерфейс переключён на русский. Перезапусти скрипт для полного применения."] = "Interface switched to Russian. Restart the script to fully apply.",
        ["Интерфейс переключён на английский. Перезапусти скрипт для полного применения."] = "Interface switched to English. Restart the script to fully apply.",
        ["Загрузка"] = "Loading",
        ["не удалось скачать скрипт (ссылка недоступна?)"] = "Failed to download script (is the URL unavailable?)",
        ["ссылка вернула HTML-страницу, а не Lua (скрипт удалён или заблокирован)"] = "The URL returned an HTML page instead of Lua (the script may be removed or blocked)",
        ["ошибка компиляции: "] = "Compilation error: ",
        ["loadstring не смог скомпилировать код: "] = "loadstring could not compile the code: ",
        ["запущен как дочерний скрипт"] = "started as a child script",
        ["Загрузка..."] = "Loading...",
        ["Поиск по всем вкладкам..."] = "Search all tabs...",
        ["Статус: ожидание"] = "Status: waiting",
        ["Статус: выполнено"] = "Status: completed",
        ["Статус: ошибка синтаксиса"] = "Status: syntax error",
        ["Статус: ошибка выполнения"] = "Status: runtime error",
        ["Сохранено"] = "Saved",
        ["Не найдено"] = "Not found",
        ["Меню скрыто"] = "Menu hidden",
        ["Хаб выгружен"] = "Hub unloaded",
        ["Небо"] = "Sky",
        ["Применить небо"] = "Apply sky",
        ["Сбросить небо"] = "Reset sky",
        ["ВКЛ"] = "ON",
        ["ВЫКЛ"] = "OFF",
        ["Выбери язык интерфейса"] = "Choose interface language",
        ["ЗАКРЕПЛЁННЫЕ ФУНКЦИИ"] = "PINNED FUNCTIONS",
        ["Добро пожаловать!"] = "Welcome!",
        ["Управляй функциями, следи за состоянием клиента и настраивай интерфейс."] = "Manage features, monitor client status, and customize the interface.",
        ["СИСТЕМА  /  ОБЗОР"] = "SYSTEM  /  OVERVIEW",
        ["ИГРОКИ"] = "PLAYERS",
        ["АКТИВНЫЕ ФУНКЦИИ"] = "ACTIVE FEATURES",
        ["Пока ничего не включено"] = "Nothing is enabled yet",
        ["Других активных функций нет"] = "No other active features",
        ["Выгрузить хаб (Unload)"] = "Unload hub",
        ["Бинды: нажми [—] рядом с функцией и клавишу."] = "Keybinds: click [—] next to a feature, then press a key.",
        ["Esc или Backspace — убрать бинд."] = "Esc or Backspace — clear the keybind.",
        ["Русский интерфейс"] = "Russian interface",
        ["О хабе"] = "About",
        ["Главная"] = "Home",
        ["Выбор игрока"] = "Player selection",
        ["Навигация"] = "Navigation",
        ["Орбита"] = "Orbit",
        ["Позиционирование"] = "Positioning",
        ["Слежение"] = "Tracking",
        ["Прочее"] = "Miscellaneous",
        ["Авто-инфо"] = "Live info",
        ["Сохранить конфиг"] = "Save profile",
        ["Загрузить / Удалить"] = "Load / Delete",
        ["Управление"] = "Management",
        ["Профили"] = "Profiles",
        ["Быстрые действия"] = "Quick actions",
        ["Локальные визуальные эффекты"] = "Local visual effects",
        ["Интерфейс"] = "Interface",
        ["Скрипты"] = "Scripts",
        ["Встроенное"] = "Built-in",
        ["Ближний бой"] = "Melee",
        ["Защита"] = "Defense",
        ["Информация"] = "Information",
        ["Авто-кликер"] = "Auto clicker",
        ["Индикация урона"] = "Damage indicators",
        ["Режим скриншота"] = "Screenshot mode",
        ["Камера"] = "Camera",
        ["Игроки"] = "Players",
        ["Освещение"] = "Lighting",
        ["Эффекты"] = "Effects",
        ["Скопировано"] = "Copied",
        ["Ошибка"] = "Error",
        ["Готово"] = "Done",
    }

    if Config.Language == "ru" then
        local reverse = {}
        for russian, english in pairs(phrases) do
            if reverse[english] == nil then reverse[english] = russian end
        end
        phrases = reverse

        local englishPhrases = {
            ["Player selection"] = "Выбор игрока",
            ["Selected player"] = "Выбранный игрок",
            ["No other players in this session"] = "В сессии нет других игроков",
            ["Selected player information will appear here"] = "Информация о выбранном игроке появится здесь",
            ["No match found. Refresh the list or refine your search."] = "Совпадение не найдено. Обнови список или уточни поиск.",
            ["Show target information"] = "Показать информацию о цели",
            ["Select a player first"] = "Сначала выбери игрока",
            ["Player character is not available yet"] = "Персонаж игрока пока недоступен",
            ["No target selected"] = "Цель не выбрана",
            ["Target left the game"] = "Цель вышла из игры",
            ["Selected: nobody"] = "Выбран: никто",
            ["Selected: "] = "Выбран: ",
            ["Target selected: "] = "Цель выбрана: ",
            ["Player highlighted for 8 seconds"] = "Игрок отмечен на 8 секунд",
            ["Orbit enabled"] = "Орбита активирована",
            ["Hovering above target enabled"] = "Парение над целью включено",
            ["Behind-target tracking enabled"] = "Слежение за спиной включено",
            ["Front-target tracking enabled"] = "Слежение перед целью включено",
            ["Teleporting to "] = "Телепортация к ",
            ["Face Lock enabled"] = "Face Lock включён",
            ["Distance Keeper enabled"] = "Distance Keeper включён",
            ["Camera Lock enabled"] = "Camera Lock включён",
            ["Mirror enabled"] = "Mirror включён",
            ["setclipboard is unavailable"] = "setclipboard недоступен",
            ["Live info: disabled"] = "Авто-инфо: выключено",
            ["Character is unavailable"] = "Персонаж недоступен",
            ["Saved: "] = "Сохранено: ",
            ["Loaded: "] = "Загружено: ",
            ["Not found: "] = "Не найден: ",
            ["Deleted: "] = "Удалён: ",
            ["Enter a profile name"] = "Введи имя профиля",
            ["Active: none"] = "Активный: нет",
            ["(no saved profiles)"] = "(нет сохранённых профилей)",
            ["Clipboard is not supported"] = "Буфер не поддерживается",
            ["Applied from clipboard"] = "Применено из буфера",
            ["Invalid JSON in clipboard"] = "Невалидный JSON в буфере",
            ["All toggles are disabled"] = "Все тоглы выключены",
            ["Could not write to clipboard: "] = "Не удалось записать в буфер обмена: ",
            ["copied to clipboard"] = "скопировано в буфер",
            ["Players currently on server: "] = "Сейчас на сервере: ",
            ["Default mode restored"] = "Стандартный режим восстановлен",
            ["FOV set to 70"] = "FOV установлен на 70",
            ["Local default values applied"] = "Локальные базовые значения применены",
            ["All additional effects disabled"] = "Все дополнительные эффекты выключены",
            ["Press "] = "Нажми ",
            [" to reopen the menu"] = ", чтобы вернуть меню",
            ["Character not found"] = "Персонаж не найден",
            ["Humanoid not found"] = "Humanoid не найден",
            ["no one nearby"] = "никого рядом нет",
            ["Jump behind target"] = "Прыжок за спину",
            ["Above-target position"] = "Позиция сверху",
            ["Window"] = "Окно",
            ["Moved back to center"] = "Возвращено в центр",
            ["Profiles"] = "Конфиги",
            ["Settings"] = "Настройки",
            ["Reset to defaults"] = "Сброшено по умолчанию",
            ["Language"] = "Язык",
            ["Loading"] = "Загрузка",
            ["Failed to download script (is the URL unavailable?)"] = "не удалось скачать скрипт (ссылка недоступна?)",
            ["The URL returned an HTML page instead of Lua (the script may be removed or blocked)"] = "ссылка вернула HTML-страницу, а не Lua (скрипт удалён или заблокирован)",
            ["Compilation error: "] = "ошибка компиляции: ",
            ["loadstring could not compile the code: "] = "loadstring не смог скомпилировать код: ",
            ["started as a child script"] = "запущен как дочерний скрипт",
            ["Search all tabs..."] = "Поиск по всем вкладкам...",
            ["Status: waiting"] = "Статус: ожидание",
            ["Status: completed"] = "Статус: выполнено",
            ["Status: syntax error"] = "Статус: ошибка синтаксиса",
            ["Status: runtime error"] = "Статус: ошибка выполнения",
            ["Saved"] = "Сохранено",
            ["Not found"] = "Не найдено",
            ["Menu hidden"] = "Меню скрыто",
            ["Hub unloaded"] = "Хаб выгружен",
            ["Apply sky"] = "Применить небо",
            ["Reset sky"] = "Сбросить небо",
            ["Choose interface language"] = "Выбери язык интерфейса",
            ["PINNED FUNCTIONS"] = "ЗАКРЕПЛЁННЫЕ ФУНКЦИИ",
            ["Welcome!"] = "Добро пожаловать!",
            ["Manage features, monitor client status, and customize the interface."] = "Управляй функциями, следи за состоянием клиента и настраивай интерфейс.",
            ["SYSTEM  /  OVERVIEW"] = "СИСТЕМА  /  ОБЗОР",
            ["ACTIVE FEATURES"] = "АКТИВНЫЕ ФУНКЦИИ",
            ["Nothing is enabled yet"] = "Пока ничего не включено",
            ["No other active features"] = "Других активных функций нет",
            ["Unload hub"] = "Выгрузить хаб (Unload)",
            ["Keybinds: click [—] next to a feature, then press a key."] = "Бинды: нажми [—] рядом с функцией и клавишу.",
            ["Esc or Backspace — clear the keybind."] = "Esc или Backspace — убрать бинд.",
            ["Russian interface"] = "Русский интерфейс",
            ["About"] = "О хабе",
            ["Home"] = "Главная",
            ["Navigation"] = "Навигация",
            ["Orbit"] = "Орбита",
            ["Positioning"] = "Позиционирование",
            ["Tracking"] = "Слежение",
            ["Miscellaneous"] = "Прочее",
            ["Live info"] = "Авто-инфо",
            ["Save profile"] = "Сохранить конфиг",
            ["Load / Delete"] = "Загрузить / Удалить",
            ["Management"] = "Управление",
            ["Quick actions"] = "Быстрые действия",
            ["Local visual effects"] = "Локальные визуальные эффекты",
            ["Interface"] = "Интерфейс",
            ["Scripts"] = "Скрипты",
            ["Built-in"] = "Встроенное",
            ["Melee"] = "Ближний бой",
            ["Defense"] = "Защита",
            ["Information"] = "Информация",
            ["Auto clicker"] = "Авто-кликер",
            ["Damage indicators"] = "Индикация урона",
            ["Screenshot mode"] = "Режим скриншота",
            ["Camera"] = "Камера",
            ["Players"] = "Игроки",
            ["Lighting"] = "Освещение",
            ["Effects"] = "Эффекты",
            ["Copied"] = "Скопировано",
            ["Error"] = "Ошибка",
            ["Done"] = "Готово",
        }
        for english, russian in pairs(englishPhrases) do
            phrases[english] = russian
        end
    end

    local exact = phrases[value]
    if exact then return exact end

    -- Longest-first phrase substitutions keep common dynamic prefixes and suffixes intact.
    local keys = {}
    for key in pairs(phrases) do
        if #key > 3 then table.insert(keys, key) end
    end
    table.sort(keys, function(a, b) return #a > #b end)
    local result = value
    for _, key in ipairs(keys) do
        if string.find(result, key, 1, true) then
            result = string.gsub(result, key:gsub("([%%%-%+%*%?%[%]%^%$%(%)%.])", "%%%1"), function()
                return phrases[key]
            end)
        end
    end

    local words = {
        ["Выбран"] = "Selected", ["выбран"] = "selected", ["никто"] = "nobody",
        ["Игрок"] = "Player", ["игрок"] = "player", ["Игроки"] = "Players",
        ["игроков"] = "players", ["игрока"] = "player", ["игроком"] = "player",
        ["Цель"] = "Target", ["цель"] = "target", ["цели"] = "target",
        ["Информация"] = "Information", ["информация"] = "information",
        ["Персонаж"] = "Character", ["персонаж"] = "character",
        ["недоступен"] = "unavailable", ["недоступна"] = "unavailable",
        ["недоступно"] = "unavailable", ["не найден"] = "not found",
        ["не найдена"] = "not found", ["не найдено"] = "not found",
        ["Скорость"] = "Speed", ["скорость"] = "speed", ["Дистанция"] = "Distance",
        ["дистанция"] = "distance", ["Высота"] = "Height", ["высота"] = "height",
        ["над"] = "above", ["перед"] = "in front of", ["за"] = "behind",
        ["спиной"] = "back", ["Команда"] = "Team", ["команда"] = "team",
        ["нет"] = "none", ["Нажми"] = "Press", ["нажми"] = "press",
        ["Обновить"] = "Refresh", ["обновить"] = "refresh", ["список"] = "list",
        ["Сначала"] = "First", ["сначала"] = "first", ["выбери"] = "select",
        ["игру"] = "game", ["сервере"] = "server", ["Сейчас"] = "Currently",
        ["сейчас"] = "currently", ["Сохранить"] = "Save", ["Загрузить"] = "Load",
        ["Удалить"] = "Delete", ["Сбросить"] = "Reset", ["Скопировать"] = "Copy",
        ["Копировать"] = "Copy", ["позицию"] = "position", ["координаты"] = "coordinates",
        ["камеру"] = "camera", ["Стандартный"] = "Default", ["режим"] = "mode",
        ["восстановлен"] = "restored", ["включён"] = "enabled", ["включена"] = "enabled",
        ["включено"] = "enabled", ["выключено"] = "disabled", ["выключены"] = "disabled",
        ["Активный"] = "Active", ["активный"] = "active", ["профиль"] = "profile",
        ["профиля"] = "profile", ["профилей"] = "profiles", ["имя"] = "name",
        ["Введи"] = "Enter", ["введи"] = "enter", ["буфер"] = "clipboard",
        ["поддерживается"] = "is supported", ["применено"] = "applied",
        ["Ссылка"] = "Link", ["ссылка"] = "link", ["игры"] = "game",
        ["не"] = "not", ["найден"] = "found",
        ["рядом"] = "nearby", ["Прыжок"] = "Jump", ["прыжок"] = "jump",
        ["Позиция"] = "Position", ["позиция"] = "position", ["сверху"] = "above",
        ["ВКЛ"] = "ON", ["ВЫКЛ"] = "OFF",
    }
    if Config.Language == "ru" then
        local reverseWords = {}
        for russian, english in pairs(words) do
            if reverseWords[english] == nil then reverseWords[english] = russian end
        end
        words = reverseWords
    end
    for sourceWord, targetWord in pairs(words) do
        result = result:gsub("%f[%aА-Яа-яЁё]" .. sourceWord .. "%f[^%aА-Яа-яЁё]", targetWord)
    end
    return result
end


local function SaveConfig()
    pcall(function()
        if writefile then writefile(CONFIG_FILE, HttpService:JSONEncode(Config)) end
    end)
end
if Config.__SiriusPersistMigration then
    Config.__SiriusPersistMigration = nil
    SaveConfig()
end

local Theme = {
    Accent = Color3.fromRGB(Config.Accent[1], Config.Accent[2], Config.Accent[3]),
    Background = dashboardMode and Color3.fromRGB(12, 14, 19) or Color3.fromRGB(18, 21, 29),
    Top = dashboardMode and Color3.fromRGB(15, 17, 23) or Color3.fromRGB(25, 29, 39),
    Sidebar = dashboardMode and Color3.fromRGB(10, 12, 17) or Color3.fromRGB(20, 24, 33),
    Element = dashboardMode and Color3.fromRGB(23, 25, 32) or Color3.fromRGB(31, 36, 48),
    ElementHover = dashboardMode and Color3.fromRGB(34, 37, 46) or Color3.fromRGB(43, 50, 65),
    Text = dashboardMode and Color3.fromRGB(239, 241, 246) or Color3.fromRGB(239, 242, 248),
    SubText = dashboardMode and Color3.fromRGB(154, 160, 172) or Color3.fromRGB(157, 166, 183),
}

-- ==================== ЯЗЫК ====================
local Lang = {}
local function SetupLang(lang)
    Config.Language = lang
    if lang == "en" then
        Lang = {
            hubName       = "SiriusLoader",
            by            = "by",
            loading       = "Loading...",
            search        = "🔍 Search all tabs...",
            fpsLabel      = "FPS: %d | Ping: %s | Players: %d",
            speed         = "Speed: %d / %d",
            status        = "Status: waiting",
            statusOk      = "Status: done (%s)",
            statusSynErr  = "Status: syntax error",
            statusRunErr  = "Status: runtime error",
            saved         = "Saved",
            notFound      = "Not found",
            hidden        = "Menu hidden",
            hiddenHint    = "Press %s or ☰ to open",
            unloaded      = "Hub unloaded",
            killSound     = "Kill Sound",
            deathSound    = "Death Sound",
            skySec        = "Sky",
            customSkyId   = "Custom Sky Asset ID",
            applySky      = "Apply Sky",
            resetSky      = "Reset Sky",
            soundOn       = "ON",
            soundOff      = "OFF",
            langPromptT   = "Language",
            langPromptB1  = "Russian",
            langPromptB2  = "English",
        }
    else
        Lang = {
            hubName       = "SiriusLoader",
            by            = "by",
            loading       = "Загрузка...",
            search        = "🔍 Поиск по всем вкладкам...",
            fpsLabel      = "FPS: %d | Ping: %s | Игроков: %d",
            speed         = "Скорость: %d / %d",
            status        = "Статус: ожидание",
            statusOk      = "Статус: выполнено (%s)",
            statusSynErr  = "Статус: ошибка синтаксиса",
            statusRunErr  = "Статус: ошибка выполнения",
            saved         = "Сохранено",
            notFound      = "Не найдено",
            hidden        = "Меню скрыто",
            hiddenHint    = "Нажми %s или ☰, чтобы открыть",
            unloaded      = "Хаб выгружен",
            killSound     = "Kill Sound",
            deathSound    = "Death Sound",
            skySec        = "Небо",
            customSkyId   = "Asset ID своего неба",
            applySky      = "Применить небо",
            resetSky      = "Сбросить небо",
            soundOn       = "ВКЛ",
            soundOff      = "ВЫКЛ",
            langPromptT   = "Language",
            langPromptB1  = "Russian",
            langPromptB2  = "English",
        }
    end
end

-- Читаем сохранённый язык или показываем выбор
if Config.Language then
    SetupLang(Config.Language)
else
    -- Диалог выбора языка
    -- LangGui создаётся до инициализации New() — используем Instance.new напрямую
    local function _LNew(cls, props, parent)
        local o = Instance.new(cls)
        for k,v in pairs(props or {}) do o[k]=v end
        if parent then o.Parent=parent end
        return o
    end
    local LangGui = _LNew("ScreenGui", {
        Name = "LangSelect", ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        ResetOnSpawn = false, DisplayOrder = 1000, IgnoreGuiInset = true,
    })
    local ok = false
    pcall(function() LangGui.Parent = CoreGui ok = true end)
    if not ok then LangGui.Parent = PlayerGui end

    local overlay = _LNew("Frame", {
        BackgroundColor3 = Color3.fromRGB(8,8,12), BackgroundTransparency = 0.3,
        Size = UDim2.new(1,0,1,0), ZIndex = 1,
    }, LangGui)
    local card = _LNew("Frame", {
        BackgroundColor3 = Color3.fromRGB(22,22,30), AnchorPoint = Vector2.new(0.5,0.5),
        Position = UDim2.new(0.5,0,0.5,0), Size = UDim2.new(0,300,0,160), ZIndex = 2,
    }, LangGui)
    do local c = Instance.new("UICorner", card) c.CornerRadius = UDim.new(0,12) end
    do local st = Instance.new("UIStroke", card) st.Color = Color3.fromRGB(80,80,110) st.Thickness = 1 end
    _LNew("TextLabel", {
        BackgroundTransparency=1, Position=UDim2.new(0,0,0,18), Size=UDim2.new(1,0,0,28),
        Font=Enum.Font.GothamBold, TextSize=16, TextColor3=Color3.new(1,1,1),
        Text="Language", ZIndex=3,
    }, card)
    _LNew("TextLabel", {
        BackgroundTransparency=1, Position=UDim2.new(0,0,0,48), Size=UDim2.new(1,0,0,20),
        Font=Enum.Font.Gotham, TextSize=12, TextColor3=Color3.fromRGB(160,160,180),
        Text="Choose interface language", ZIndex=3,
    }, card)
    local function mkBtn(text, x, lang)
        local b = _LNew("TextButton", {
            BackgroundColor3=Color3.fromRGB(40,40,55), BorderSizePixel=0, AutoButtonColor=false,
            AnchorPoint=Vector2.new(0,0), Position=UDim2.new(0,x,0,90), Size=UDim2.new(0,120,0,40),
            Font=Enum.Font.GothamBold, TextSize=13, TextColor3=Color3.new(1,1,1), Text=text, ZIndex=3,
        }, card)
        do local c=Instance.new("UICorner",b) c.CornerRadius=UDim.new(0,8) end
        b.MouseEnter:Connect(function() b.BackgroundColor3=Color3.fromRGB(114,137,218) end)
        b.MouseLeave:Connect(function() b.BackgroundColor3=Color3.fromRGB(40,40,55) end)
        b.MouseButton1Click:Connect(function()
            SetupLang(lang)
            Config.Language = lang
            pcall(function() if writefile then writefile(CONFIG_FILE, HttpService:JSONEncode(Config)) end end)
            LangGui:Destroy()
        end)
    end
    mkBtn("Russian", 20, "ru")
    mkBtn("English", 160, "en")
    -- Ждём выбора
    local done = false
    repeat task.wait(0.1) done = not LangGui.Parent until done
end

-- ==================== УТИЛИТЫ ====================
local UILists = {Conns = {}, Cleanups = {}, AccentObjects = {}}

local function Add(c) table.insert(UILists.Conns, c) return c end
local function OnUnload(fn) table.insert(UILists.Cleanups, fn) end

-- CurrentCamera может заменяться при респавне и переходах между режимами камеры.
Add(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera = workspace.CurrentCamera
end))

local BgObjects = {}  -- {instance, property, darkValue, lightValue}
local BgBindings = setmetatable({}, {__mode = "k"})
local isLightTheme = false
local THEMES
local BindBg

local function New(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do
        if (Config.Language == "en" or Config.Language == "ru") and (k == "Text" or k == "PlaceholderText") and type(v) == "string" then
            v = LocalizeText(v)
        end
        o[k] = v
    end
    if (Config.Language == "en" or Config.Language == "ru") and (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) then
        for _, property in ipairs({"Text", "PlaceholderText"}) do
            pcall(function()
                o:GetPropertyChangedSignal(property):Connect(function()
                    if Config.Language ~= "en" and Config.Language ~= "ru" then return end
                    local current = o[property]
                    local translated = LocalizeText(current)
                    if translated ~= current then o[property] = translated end
                end)
            end)
        end
    end

    -- Automatically bind neutral theme colours. Without this, some controls
    -- kept their dark constructor colours until a hover callback repainted them.
    if THEMES and type(BindBg) == "function" and type(props) == "table" then
        local background = props.BackgroundColor3
        if background ~= nil then
            for _, field in ipairs({"Background", "Top", "Sidebar", "Element", "ElementHover"}) do
                local darkValue, lightValue = THEMES.dark[field], THEMES.light[field]
                if background == darkValue or background == lightValue or background == Theme[field] then
                    BindBg(o, "BackgroundColor3", darkValue, lightValue)
                    break
                end
            end
        end
        for property, fields in pairs({
            TextColor3 = {"Text", "SubText"},
            PlaceholderColor3 = {"Text", "SubText"},
        }) do
            local value = props[property]
            if value ~= nil then
                for _, field in ipairs(fields) do
                    local darkValue, lightValue = THEMES.dark[field], THEMES.light[field]
                    if value == darkValue or value == lightValue or value == Theme[field] then
                        BindBg(o, property, darkValue, lightValue)
                        break
                    end
                end
            end
        end
    end

    if parent then o.Parent = parent end
    return o
end

local function Round(o, r) return New("UICorner", {CornerRadius = UDim.new(0, r or 6)}, o) end

local function Tween(o, t, props, style, dir)
    local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

local function BindAccent(inst, prop)
    table.insert(UILists.AccentObjects, {inst, prop})
    inst[prop] = Theme.Accent
end

local function GetChar() return LocalPlayer.Character end
local function GetHum()
    local c = GetChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function GetRoot()
    local c = GetChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function nearestEnemy(maxDist, teamCheck)
    local root = GetRoot()
    if not root then return nil end
    local best, bd, bhum = nil, maxDist or math.huge, nil
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and not (teamCheck and p.Team ~= nil and p.Team == LocalPlayer.Team) then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local tr = p.Character:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and tr then
                local d = (tr.Position - root.Position).Magnitude
                if d < bd then bd, best, bhum = d, p, hum end
            end
        end
    end
    return best, bd, bhum
end


-- Безопасный клик: на мобильных (Delta) mouse1click может крашить, поэтому там используем Tool:Activate / VirtualUser
local function ClickOnce()
    local c = LocalPlayer.Character
    local tool = c and c:FindFirstChildOfClass("Tool")
    if tool then
        pcall(function() tool:Activate() end)
        return
    end
    if not isMobile and mouse1click then
        pcall(mouse1click)
        return
    end
    pcall(function()
        local vu   = game:GetService("VirtualUser")
        local cam  = workspace.CurrentCamera
        local vp   = cam.ViewportSize
        -- Передаём реальный центр экрана вместо (0,0)
        local center = Vector2.new(vp.X / 2, vp.Y / 2)
        vu:CaptureController()
        vu:Button1Down(center, cam.CFrame)
        task.wait(0.05)
        vu:Button1Up(center, cam.CFrame)
    end)
end

-- Палитры используются New() для автоматической привязки нейтральных цветов.
THEMES = {
    dark = {
        Background   = dashboardMode and Color3.fromRGB(12, 14, 19) or Color3.fromRGB(18, 21, 29),
        Top          = dashboardMode and Color3.fromRGB(15, 17, 23) or Color3.fromRGB(25, 29, 39),
        Sidebar      = dashboardMode and Color3.fromRGB(10, 12, 17) or Color3.fromRGB(20, 24, 33),
        Element      = dashboardMode and Color3.fromRGB(23, 25, 32) or Color3.fromRGB(31, 36, 48),
        ElementHover = dashboardMode and Color3.fromRGB(34, 37, 46) or Color3.fromRGB(43, 50, 65),
        Text         = dashboardMode and Color3.fromRGB(240, 243, 248) or Color3.fromRGB(239, 242, 248),
        SubText      = dashboardMode and Color3.fromRGB(154, 160, 172) or Color3.fromRGB(157, 166, 183),
    },
    light = {
        Background   = Color3.fromRGB(235, 239, 248),
        Top          = Color3.fromRGB(248, 250, 255),
        Sidebar      = Color3.fromRGB(225, 231, 244),
        Element      = Color3.fromRGB(248, 250, 255),  -- почти белый — кнопки хорошо видны на фоне
        ElementHover = Color3.fromRGB(214, 224, 243),  -- синеватый hover — явный, не "темнеет"
        Text         = Color3.fromRGB(22, 30, 50),
        SubText      = Color3.fromRGB(80, 95, 120),
    },
}

BindBg = function(inst, prop, darkVal, lightVal)
    if not inst or not prop then return end
    local byProperty = BgBindings[inst]
    if not byProperty then
        byProperty = {}
        BgBindings[inst] = byProperty
    end
    local entry = byProperty[prop]
    if entry then
        entry[3], entry[4] = darkVal, lightVal
    else
        entry = {inst, prop, darkVal, lightVal}
        byProperty[prop] = entry
        table.insert(BgObjects, entry)
    end
    inst[prop] = isLightTheme and lightVal or darkVal
end



-- ==================== ROOT GUI ====================
local ScreenGui = New("ScreenGui", {
    Name = "SiriusLoaderHub",
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    ResetOnSpawn = false,
    DisplayOrder = 999,
    IgnoreGuiInset = true,
})
local parented = false
pcall(function()
    if gethui then ScreenGui.Parent = gethui() parented = true end
end)
if not parented then
    parented = pcall(function() ScreenGui.Parent = CoreGui end)
end
if not parented or not ScreenGui.Parent then ScreenGui.Parent = PlayerGui end

-- Ранняя регистрация выгрузки: если скрипт упадёт где-то ниже (до того как
-- полноценный UnloadHub будет определён), этот "заглушечный" обработчик всё
-- равно позволит следующему запуску найти и удалить осиротевший интерфейс
-- вместо того чтобы плодить вторые экраны загрузки/окна поверх старых.
if type(ExecutorEnv) == "table" then
    ExecutorEnv.HubUnload = function()
        pcall(function() ScreenGui:Destroy() end)
    end
end

-- ==================== УВЕДОМЛЕНИЯ ====================
local NotifyHolder = New("Frame", {
    BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -12, 0, 56),
    Size = UDim2.new(0, isMobile and math.max(220, math.min(300, bootViewport.X - 24)) or 304, 1, -70),
    ZIndex = 50,
}, ScreenGui)
New("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    VerticalAlignment = Enum.VerticalAlignment.Top,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
}, NotifyHolder)

local suppressSnapshotNotifications = false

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
local MainFrame = New("Frame", {
    Name = "MainFrame", BackgroundColor3 = Theme.Background, AnchorPoint = Vector2.new(0.5, 0.5), -- [BG]
    Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, frameWidth, 0, 0),
    BackgroundTransparency = 1, ClipsDescendants = true, Visible = false,
}, ScreenGui)
Round(MainFrame, isMobile and 12 or (dashboardMode and 14 or 16))
BindBg(MainFrame, "BackgroundColor3", THEMES.dark.Background, THEMES.light.Background)
New("UIStroke", {
    Color = dashboardMode and Theme.Accent or Theme.ElementHover,
    Transparency = dashboardMode and 0.58 or 0.38,
    Thickness = dashboardMode and 1.25 or 1.1,
}, MainFrame)
local MainScale = New("UIScale", {Scale = Config.Scale}, MainFrame)

-- Wallpaper layer. Animated wallpapers use a Roblox sprite-sheet image asset.
local WallpaperImage = New("ImageLabel", {
    Name = "Wallpaper", BackgroundTransparency = 1, BorderSizePixel = 0,
    Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 1, 0),
    ScaleType = Enum.ScaleType.Crop, Image = "", ImageTransparency = Config.WallpaperTransparency or 0.15, ZIndex = 1,
}, MainFrame)
local WallpaperTint = New("Frame", {
    Name = "WallpaperTint", BackgroundColor3 = Theme.Background, BackgroundTransparency = 0.42,
    BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 2,
}, MainFrame)
Round(WallpaperTint, 14)
Round(WallpaperImage, 14)
BindBg(WallpaperTint, "BackgroundColor3", THEMES.dark.Background, THEMES.light.Background)
WallpaperTint.BackgroundTransparency = math.clamp(0.42 + (tonumber(Config.Transparency) or 0) * 0.5, 0.42, 0.9)

local function NormalizeAssetId(value)
    value = tostring(value or ""):match("^%s*(.-)%s*$")
    if value == "" then return "" end
    local digits = value:match("(%d+)")
    return digits and ("rbxassetid://" .. digits) or ""
end

local wallpaperFrameIndex, wallpaperClock = 0, 0
local function ApplyWallpaper()
    local spriteId = NormalizeAssetId(Config.WallpaperSpriteId)
    local staticId = NormalizeAssetId(Config.WallpaperId)
    local filePath = tostring(Config.WallpaperFilePath or "")
    local localAsset = ""
    if filePath ~= "" then
        local getter = getcustomasset or getsynasset
        if getter then
            local ok, asset = pcall(getter, filePath)
            if ok and type(asset) == "string" then localAsset = asset end
        end
    end
    WallpaperImage.Image = localAsset ~= "" and localAsset or (spriteId ~= "" and spriteId or staticId)
    WallpaperImage.ImageTransparency = math.clamp(tonumber(Config.WallpaperTransparency) or 0.15, 0, 0.9)
    wallpaperFrameIndex, wallpaperClock = 0, 0
    if spriteId ~= "" or (localAsset ~= "" and Config.WallpaperFileAnimated == true) then
        local cols = math.clamp(math.floor(tonumber(Config.WallpaperColumns) or 4), 1, 16)
        local frames = math.clamp(math.floor(tonumber(Config.WallpaperFrames) or 16), 1, 256)
        local side = 1024 / cols
        WallpaperImage.ImageRectSize = Vector2.new(side, side)
        WallpaperImage.ImageRectOffset = Vector2.zero
        Config.WallpaperColumns, Config.WallpaperFrames = cols, frames
    else
        WallpaperImage.ImageRectSize = Vector2.zero
        WallpaperImage.ImageRectOffset = Vector2.zero
    end
end
ApplyWallpaper()
Add(RunService.Heartbeat:Connect(function(dt)
    if not WallpaperImage.Parent then return end
    local hasSprite = NormalizeAssetId(Config.WallpaperSpriteId) ~= "" or (tostring(Config.WallpaperFilePath or "") ~= "" and Config.WallpaperFileAnimated == true)
    if not hasSprite then return end
    local fps = math.clamp(tonumber(Config.WallpaperFPS) or 12, 1, isMobile and 15 or 30)
    wallpaperClock += dt
    if wallpaperClock >= 1 / fps then
        wallpaperClock %= 1 / fps
        local frames = math.clamp(math.floor(tonumber(Config.WallpaperFrames) or 16), 1, 256)
        local cols = math.clamp(math.floor(tonumber(Config.WallpaperColumns) or 4), 1, 16)
        wallpaperFrameIndex = (wallpaperFrameIndex + 1) % frames
        WallpaperImage.ImageRectOffset = Vector2.new((wallpaperFrameIndex % cols) * (1024 / cols), math.floor(wallpaperFrameIndex / cols) * (1024 / cols))
    end
end))

local TopBar = New("Frame", {
    BackgroundColor3 = Theme.Top,
    BackgroundTransparency = dashboardMode and 0.12 or 0.04,
    BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, isMobile and 46 or 48), ZIndex = 3, Active = true,
}, MainFrame)
Round(TopBar, isMobile and 12 or (dashboardMode and 14 or 16))
BindBg(TopBar, "BackgroundColor3", THEMES.dark.Top, THEMES.light.Top)
local AccentLine = New("Frame", {Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0, ZIndex = 4}, TopBar)
BindAccent(AccentLine, "BackgroundColor3")
New("UIGradient", {Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.8),
})}, AccentLine)

local TitleLabel = New("TextButton", {
    BackgroundTransparency = 1, Position = UDim2.new(0, isMobile and 12 or 18, 0, 0),
    Size = UDim2.new(1, isMobile and -126 or -150, 1, 0),
    Font = Enum.Font.GothamBold, Text = isMobile and "SiriusLoader" or ("SiriusLoader  |  " .. Author), TextColor3 = Theme.Text,
    TextSize = isMobile and 12 or 13, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
}, TopBar)

local function TopButton(text, xOff, color)
    local b = New("TextButton", {
        BackgroundColor3 = color or Theme.Element, BorderSizePixel = 0, AutoButtonColor = false,
        Position = UDim2.new(1, xOff, 0, isMobile and 7 or 10),
        Size = UDim2.new(0, isMobile and 32 or 28, 0, isMobile and 32 or 28),
        Font = Enum.Font.GothamBold, Text = text, TextColor3 = Theme.Text, TextSize = 13,
    }, TopBar)
    Round(b, 11)
    if dashboardMode then
        b.MouseEnter:Connect(function() Tween(b, 0.15, {BackgroundTransparency = 0.3}) end)
        b.MouseLeave:Connect(function() Tween(b, 0.15, {BackgroundTransparency = 0}) end)
    else
        local topStroke = New("UIStroke", {
            Color = color or Theme.ElementHover,
            Transparency = 0.66,
            Thickness = 1,
        }, b)
        b.MouseEnter:Connect(function()
            Tween(b, 0.18, {BackgroundTransparency = 0.12}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            Tween(topStroke, 0.18, {Transparency = 0.35}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        end)
        b.MouseLeave:Connect(function()
            Tween(b, 0.2, {BackgroundTransparency = 0}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            Tween(topStroke, 0.2, {Transparency = 0.66}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        end)
    end
    return b
end
local CloseBtn = TopButton("×", isMobile and -38 or -34, Color3.fromRGB(170, 50, 55))
local MinBtn = TopButton("–", isMobile and -76 or -64)

-- Перетаскивание: координаты всегда считаются в пикселях экрана.
-- Окно остаётся целиком видимым, а верхняя панель не уходит под системную шторку.
local SAFE_TOP    = 60
local SAFE_BOTTOM = 12
local SAFE_SIDE   = 8

local function ClampFrameToScreen(frame)
    local camera = workspace.CurrentCamera
    if not camera or not frame or not frame.Parent then return end

    local vp = camera.ViewportSize
    local size = frame.AbsoluteSize
    local pos = frame.AbsolutePosition
    local minX, minY = SAFE_SIDE, SAFE_TOP
    local maxX = math.max(minX, vp.X - size.X - SAFE_SIDE)
    local maxY = math.max(minY, vp.Y - size.Y - SAFE_BOTTOM)
    local left = math.clamp(pos.X, minX, maxX)
    local top = math.clamp(pos.Y, minY, maxY)

    if math.abs(left - pos.X) > 0.5 or math.abs(top - pos.Y) > 0.5 then
        local parent = frame.Parent
        local parentPos, parentSize = Vector2.zero, vp
        if parent:IsA("GuiObject") then
            parentPos, parentSize = parent.AbsolutePosition, parent.AbsoluteSize
        end
        local uiScale = frame:IsDescendantOf(MainFrame) and math.max(MainScale.Scale, 0.05) or 1
        local p = frame.Position
        local anchorX = size.X * frame.AnchorPoint.X
        local anchorY = size.Y * frame.AnchorPoint.Y
        local offsetX = (left + anchorX - parentPos.X - parentSize.X * p.X.Scale) / uiScale
        local offsetY = (top + anchorY - parentPos.Y - parentSize.Y * p.Y.Scale) / uiScale
        frame.Position = UDim2.new(p.X.Scale, offsetX, p.Y.Scale, offsetY)
    end
end

local function MakeDraggable(handle, target)
    local dragging, dragInput, dragStart, startPosition
    handle.Active = true
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            if dragging or UIS:GetFocusedTextBox() then return end
            dragging = true
            dragInput = input
            dragStart = input.Position
            startPosition = target.Position
        end
    end)

    Add(UIS.InputChanged:Connect(function(input)
        if not dragging or not dragInput then return end
        local isMouseMove = dragInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement
        local isTouchMove = dragInput.UserInputType == Enum.UserInputType.Touch
            and input.UserInputType == Enum.UserInputType.Touch and input == dragInput
        if not isMouseMove and not isTouchMove then return end
        local delta = input.Position - dragStart
        local p = startPosition
        target.Position = UDim2.new(p.X.Scale, p.X.Offset + delta.X, p.Y.Scale, p.Y.Offset + delta.Y)
    end))

    Add(UIS.InputEnded:Connect(function(input)
        if not dragging or not dragInput then return end
        local mouseReleased = dragInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseButton1
        local touchReleased = dragInput.UserInputType == Enum.UserInputType.Touch and input == dragInput
        if mouseReleased or touchReleased then
            dragging = false
            dragInput, dragStart, startPosition = nil, nil, nil
            task.defer(function() ClampFrameToScreen(target) end)
        end
    end))
end
MakeDraggable(TitleLabel, MainFrame)

-- Кнопка "вернуть окно на экран" — появляется если окно улетело
-- Находится в фиксированном углу экрана, всегда доступна
local RecoverBtn = New("TextButton", {
    Text = "📌", Font = Enum.Font.GothamBold, TextSize = 20,
    Size = UDim2.new(0, isMobile and 44 or 36, 0, isMobile and 44 or 36),
    Position = UDim2.new(0, 8, 0, SAFE_TOP + 4),
    BackgroundColor3 = Theme.Accent,
    TextColor3 = Color3.new(1,1,1),
    BorderSizePixel = 0,
    ZIndex = 999,
    Visible = false,
}, ScreenGui)
Round(RecoverBtn, 8)

RecoverBtn.MouseButton1Click:Connect(function()
    -- Возвращаем окно в центр экрана
    MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    RecoverBtn.Visible = false
    Notify("Окно", "Возвращено в центр", 1.5)
end)

-- Проверяем каждые 2 секунды не улетело ли окно
Add(RunService.Heartbeat:Connect(function(dt)
    local elapsed = (RecoverBtn:GetAttribute("RecoverElapsed") or 0) + dt
    if elapsed < 0.25 then
        RecoverBtn:SetAttribute("RecoverElapsed", elapsed)
        return
    end
    RecoverBtn:SetAttribute("RecoverElapsed", 0)
    if not MainFrame or not MainFrame.Parent then return end
    local camera = workspace.CurrentCamera
    if not camera then
        RecoverBtn.Visible = false
        return
    end
    local vp = camera.ViewportSize
    local ap = MainFrame.AbsolutePosition
    local aw = MainFrame.AbsoluteSize.X
    local ah = MainFrame.AbsoluteSize.Y
    -- Окно "улетело" если TopBar ушёл за верхний или боковой край
    local topBarY  = ap.Y
    local topBarX  = ap.X
    local offscreen = topBarY < SAFE_TOP - 38       -- TopBar выше шторки
                   or topBarX + aw < SAFE_SIDE       -- окно ушло влево
                   or topBarX > vp.X - SAFE_SIDE     -- окно ушло вправо
                   or topBarY > vp.Y - SAFE_BOTTOM   -- окно ушло вниз
    RecoverBtn.Visible = offscreen and MainFrame.Visible
end))

-- Тело окна
local bodyTop = isMobile and 46 or 48
local Body = New("Frame", {
    BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, bodyTop),
    Size = UDim2.new(1, 0, 1, -bodyTop), ZIndex = 3,
}, MainFrame)

local sidebarWidth = isMobile and 0 or (dashboardMode and 190 or 154)
local contentLeft = isMobile and 0 or (sidebarWidth + 20)
local Sidebar = New("ScrollingFrame", {
    BackgroundColor3 = Theme.Sidebar,
    BackgroundTransparency = dashboardMode and 0 or 0.12,
    BorderSizePixel = 0,
    Position = isMobile and UDim2.new(0, 8, 0, 6) or UDim2.new(0, 10, 0, 10),
    Size = isMobile and UDim2.new(1, -16, 0, 44) or UDim2.new(0, sidebarWidth, 1, -48),
    ScrollBarThickness = 0,
    Active = true,
    ScrollingDirection = isMobile and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y,
    AutomaticCanvasSize = isMobile and Enum.AutomaticSize.X or Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(),
    CanvasPosition = Vector2.zero,
}, Body)
Round(Sidebar, isMobile and 10 or (dashboardMode and 14 or 12))
BindBg(Sidebar, "BackgroundColor3", THEMES.dark.Sidebar, THEMES.light.Sidebar)
local SidebarLayout = New("UIListLayout", {
    FillDirection = isMobile and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
    Padding = UDim.new(0, isMobile and 6 or 7),
    SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = isMobile and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Top,
}, Sidebar)
New("UIPadding", {
    PaddingTop = UDim.new(0, isMobile and 3 or 8),
    PaddingBottom = UDim.new(0, isMobile and 3 or 8),
    PaddingLeft = UDim.new(0, isMobile and 5 or 0),
    PaddingRight = UDim.new(0, isMobile and 5 or 0),
}, Sidebar)

local Content = New("Frame", {
    BackgroundTransparency = 1,
    Position = isMobile and UDim2.new(0, 8, 0, 56) or UDim2.new(0, contentLeft, 0, 10),
    Size = isMobile and UDim2.new(1, -16, 1, -94) or UDim2.new(1, -(contentLeft + 10), 1, -48),
}, Body)

-- Поиск
local PageTitle = dashboardMode and New("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 2, 0, -2),
    Size = UDim2.new(1, -4, 0, 31),
    Font = Enum.Font.GothamBold,
    Text = "Home",
    TextColor3 = Theme.Text,
    TextSize = isMobile and 20 or 23,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Content) or nil
if PageTitle then BindBg(PageTitle, "TextColor3", THEMES.dark.Text, THEMES.light.Text) end

local SearchBox = New("TextBox", {
    BackgroundColor3 = Theme.Element,
    BackgroundTransparency = dashboardMode and 0 or 0.04,
    BorderSizePixel = 0,
    Position = UDim2.new(0, 0, 0, dashboardMode and 36 or 0),
    Size = UDim2.new(1, 0, 0, isMobile and 40 or (dashboardMode and 32 or 36)),
    Font = Enum.Font.Gotham, PlaceholderText = Lang.search or "⌕  Search...", PlaceholderColor3 = Theme.SubText,
    Text = "", TextColor3 = Theme.Text, TextSize = isMobile and 13 or 11, ClearTextOnFocus = false,
}, Content)
Round(SearchBox, 11)
New("UIStroke", {
    Color = Theme.ElementHover,
    Transparency = dashboardMode and 1 or 0.62,
    Thickness = 1,
}, SearchBox)
BindBg(SearchBox, "BackgroundColor3", THEMES.dark.Element, THEMES.light.Element)

local pagesTop = dashboardMode and 78 or 42
local Pages = New("Frame", {
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 0, 0, pagesTop),
    Size = UDim2.new(1, 0, 1, -pagesTop),
}, Content)

-- Единая выдача поиска по всем категориям, не только по активной вкладке.
local GlobalSearchUI = {}
GlobalSearchUI.Results = New("ScrollingFrame", {
    Name = "GlobalSearchResults",
    BackgroundTransparency = 1, BorderSizePixel = 0,
    Position = UDim2.new(0, 0, 0, pagesTop),
    Size = UDim2.new(1, 0, 1, -pagesTop),
    ScrollBarThickness = 4, ScrollBarImageColor3 = Theme.Accent,
    CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    Visible = false,
}, Content)
New("UIListLayout", {
    Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
}, GlobalSearchUI.Results)
New("UIPadding", {
    PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 7),
    PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 10),
}, GlobalSearchUI.Results)
GlobalSearchUI.Header = New("TextLabel", {
    Name = "GlobalSearchHeader", BackgroundTransparency = 1,
    Size = UDim2.new(1, -8, 0, 26), LayoutOrder = 1,
    Font = Enum.Font.GothamBold, Text = VisualText("Результаты по всем вкладкам", "Results across all tabs"),
    TextColor3 = Theme.SubText, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
}, GlobalSearchUI.Results)
GlobalSearchUI.Empty = New("TextLabel", {
    Name = "GlobalSearchEmpty", BackgroundTransparency = 1,
    Size = UDim2.new(1, -8, 0, 52), LayoutOrder = 2, Visible = false,
    Font = Enum.Font.Gotham, Text = VisualText("Ничего не найдено. Попробуй другое название.", "No results. Try another search."),
    TextColor3 = Theme.SubText, TextSize = 12, TextWrapped = true,
}, GlobalSearchUI.Results)

-- Нижняя панель (FPS / Ping)
local Footer = New("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.new(0, isMobile and 8 or 10, 1, isMobile and -20 or -26),
    Size = UDim2.new(1, isMobile and -16 or -20, 0, isMobile and 14 or 20),
    Font = Enum.Font.Gotham,
    Text = Config.Language == "en" and "FPS: -- | Ping: -- | Players: --" or "FPS: -- | Ping: -- | Игроков: --",
    TextColor3 = Theme.SubText,
    TextSize = isMobile and 8 or 10,
    TextXAlignment = isMobile and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
}, Body)

do
    local frames, last = 0, tick()
    Add(RunService.Heartbeat:Connect(function()
        frames += 1
        if tick() - last >= 0.5 then
            local fps = math.floor(frames / (tick() - last))
            frames, last = 0, tick()
            local ping = "--"
            pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) .. "ms" end)
            Footer.Text = (Lang.fpsLabel or "FPS: %d | Ping: %s | Players: %d"):format(fps, ping, #Players:GetPlayers())
        end
    end))
end

-- ==================== БИБЛИОТЕКА ЭЛЕМЕНТОВ ====================
local UIState = {Tabs = {}, TabButtons = {}, TabOrder = {}, ActiveTab = nil}
local ButtonHeightRefreshers = setmetatable({}, {__mode = "k"})
local Toggles = {}
local Listening = false
local Actions = {}
local BindToggleObjects, HeldBinds = {}, {}
-- Глобальный мьютекс для слайдеров: хранит TouchInputObject который сейчас перетаскивает слайдер.
-- Пока он не nil — ни один другой слайдер не реагирует на InputBegan/Touch.
local ActiveSliderTouch = nil
local ActiveSliderDrag = nil

-- Один общий обработчик обслуживает любой активный слайдер.
-- Раньше каждый Slider создавал две глобальные связи UIS, что на длинном меню
-- превращалось в сотни постоянных слушателей ввода.
Add(UIS.InputChanged:Connect(function(input)
    local active = ActiveSliderDrag
    if not active then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or (input.UserInputType == Enum.UserInputType.Touch and input == active.Touch) then
        active.Update(input.Position.X)
    end
end))
Add(UIS.InputEnded:Connect(function(input)
    local active = ActiveSliderDrag
    if not active then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or (input.UserInputType == Enum.UserInputType.Touch and input == active.Touch) then
        active.Release()
    end
end))
OnUnload(function()
    local active = ActiveSliderDrag
    ActiveSliderDrag = nil
    ActiveSliderTouch = nil
    if active and active.Cancel then pcall(active.Cancel) end
end)

-- ==================== СИСТЕМА КОНФИГОВ ====================
-- Реестры виджетов: key = "TabName/LabelText", value = obj с :Get()/:Set()
local WidgetRegistry  = {}   -- все toggle + slider объекты

local PROFILES_DIR  = "SiriusLoader_Profiles/"
local PROFILE_INDEX = "SiriusLoader_ProfileIndex.json"

-- Список сохранённых профилей: { name = "...", file = "..." }
local ProfileList   = {}
local ActiveProfile = nil  -- имя текущего активного профиля

local function ProfilePath(name)
    local rawName = tostring(name or ""):match("^%s*(.-)%s*$")
    if rawName == "" then rawName = "profile" end

    -- Сохраняем совместимость с уже сохранёнными записями индекса, но не
    -- доверяем произвольному пути из JSON: разрешаем только имя внутри папки профилей.
    for _, entry in ipairs(ProfileList) do
        if entry.name == rawName and type(entry.file) == "string" then
            local candidate = entry.file
            local relative = candidate:sub(#PROFILES_DIR + 1)
            local safe = candidate:sub(1, #PROFILES_DIR) == PROFILES_DIR
                and candidate:sub(-5) == ".json"
                and relative ~= "" and not relative:find("[/\\]")
            if safe and type(isfile) == "function" then
                local ok, exists = pcall(isfile, candidate)
                if ok and exists then return candidate end
            end
        end
    end

    -- ASCII-имена сохраняют старый формат файлов. Для кириллицы и других
    -- Unicode-символов используем hex UTF-8, чтобы разные имена не сталкивались.
    local asciiOnly = rawName:match("^[%w_%-]+$") ~= nil
    if asciiOnly and #rawName <= 80 then
        return PROFILES_DIR .. rawName .. ".json"
    end
    local encodedParts = {}
    for i = 1, #rawName do
        encodedParts[i] = string.format("%02X", string.byte(rawName, i))
    end
    local encoded = table.concat(encodedParts)
    if #encoded > 180 then
        local hash = 0
        for i = 1, #rawName do
            hash = (hash * 131 + string.byte(rawName, i)) % 2147483647
        end
        encoded = encoded:sub(1, 140) .. string.format("_%08X", hash)
    end
    return PROFILES_DIR .. encoded .. ".json"
end

local function EnsureProfilesDir()
    if type(makefolder) ~= "function" then return false end
    local exists = false
    if type(isfolder) == "function" then
        local ok, result = pcall(isfolder, PROFILES_DIR)
        exists = ok and result == true
    end
    if exists then return true end
    local ok = pcall(makefolder, PROFILES_DIR)
    return ok
end

local function LoadProfileIndex()
    pcall(function()
        if type(isfile) ~= "function" or type(readfile) ~= "function" or not isfile(PROFILE_INDEX) then return end
        local data = HttpService:JSONDecode(readfile(PROFILE_INDEX))
        if type(data) ~= "table" then return end
        local validProfiles = {}
        if type(data.profiles) == "table" then
            for _, entry in ipairs(data.profiles) do
                if type(entry) == "table" and type(entry.name) == "string" then
                    local name = entry.name:match("^%s*(.-)%s*$")
                    if name ~= "" then
                        table.insert(validProfiles, {
                            name = name,
                            file = type(entry.file) == "string" and entry.file or nil,
                        })
                    end
                end
            end
        end
        ProfileList = validProfiles
        ActiveProfile = type(data.active) == "string" and data.active or nil
    end)
end

local function SaveProfileIndex()
    if type(writefile) ~= "function" then return false, "writefile недоступен" end
    local ok, err = pcall(function()
        writefile(PROFILE_INDEX, HttpService:JSONEncode({
            profiles = ProfileList,
            active   = ActiveProfile,
        }))
    end)
    return ok, err
end

-- Собирает текущее состояние всех зарегистрированных виджетов
local function SnapshotState()
    local snap = {}
    for key, obj in pairs(WidgetRegistry) do
        local ok, v = pcall(function() return obj:Get() end)
        if ok then snap[key] = v end
    end
    return snap
end

-- Применяет снапшот к виджетам (silent = не вызывать callbacks)
local function ApplySnapshot(snap, silent)
    table.clear(HeldBinds)
    local wasSuppressingNotifications = suppressSnapshotNotifications
    if not silent then
        suppressSnapshotNotifications = true
    end

    for key, v in pairs(snap) do
        local obj = WidgetRegistry[key]
        if obj then
            pcall(function()
                obj:Set(v, silent)
            end)
        end
    end
    -- Always mode wins over a saved toggle state and is reapplied after profile load.
    for id, obj in pairs(BindToggleObjects) do
        if Config.BindModes[id] == "Always" and obj then
            pcall(function() obj:Set(true, silent) end)
        end
    end

    if not silent then
        -- Toggle callbacks are dispatched with task.spawn. Yield one scheduler
        -- step so their startup notifications are also covered by suppression.
        task.wait()
        suppressSnapshotNotifications = wasSuppressingNotifications
    end
end

local function SaveProfile(name)
    name = tostring(name or ""):match("^%s*(.-)%s*$")
    if name == "" then
        Notify("Конфиги", "Введи имя профиля", 2, true)
        return false
    end
    if type(writefile) ~= "function" then
        Notify("Ошибка", "Executor не поддерживает сохранение файлов.", 4, true)
        return false
    end
    EnsureProfilesDir()
    local snap = SnapshotState()
    local path = ProfilePath(name)
    local encodedOk, payload = pcall(function() return HttpService:JSONEncode(snap) end)
    if not encodedOk then
        Notify("Ошибка", "Не удалось подготовить конфиг: " .. tostring(payload), 4, true)
        return false
    end
    local writeOk, writeError = pcall(writefile, path, payload)
    if not writeOk then
        Notify("Ошибка", "Не удалось сохранить конфиг: " .. tostring(writeError), 5, true)
        return false
    end

    -- Обновляем существующую запись, не создавая дубликаты имени.
    local found = false
    for _, entry in ipairs(ProfileList) do
        if entry.name == name then
            entry.file = path
            found = true
            break
        end
    end
    if not found then table.insert(ProfileList, {name = name, file = path}) end
    ActiveProfile = name
    local indexOk, indexError = SaveProfileIndex()
    if not indexOk then
        Notify("Предупреждение", "Файл сохранён, но список профилей не записан: " .. tostring(indexError), 5, true)
        return false
    end
    Notify("Конфиги", "Сохранено: " .. name, 2)
    return true
end

local function LoadProfile(name)
    local path = ProfilePath(name)
    local ok, data = pcall(function()
        if isfile and readfile and isfile(path) then
            return HttpService:JSONDecode(readfile(path))
        end
        return nil
    end)
    if ok and type(data) == "table" then
        ApplySnapshot(data, false)
        ActiveProfile = name
        SaveProfileIndex()
        Notify("Конфиги", "Загружено: " .. name, 2)
        return true
    else
        Notify("Конфиги", "Не найден: " .. name, 2)
        return false
    end
end

local function DeleteProfile(name)
    local path = ProfilePath(name)
    pcall(function() if delfile then delfile(path) end end)
    for i, p in ipairs(ProfileList) do
        if p.name == name then table.remove(ProfileList, i) break end
    end
    if ActiveProfile == name then ActiveProfile = nil end
    for placeId, profileName in pairs(Config.GameProfileBindings) do
        if profileName == name then Config.GameProfileBindings[placeId] = nil end
    end
    SaveConfig()
    SaveProfileIndex()
    Notify("Конфиги", "Удалён: " .. name, 2)
end

local function RenameProfile(oldName, newName)
    oldName = tostring(oldName or "")
    newName = tostring(newName or ""):match("^%s*(.-)%s*$")
    if oldName == newName then return true end
    if newName == "" then Notify("Конфиги", "Введи новое имя профиля", 3, true) return false end
    for _, entry in ipairs(ProfileList) do
        if entry.name == newName then
            Notify("Конфиги", "Профиль с таким именем уже существует", 3, true)
            return false
        end
    end
    if type(readfile) ~= "function" or type(writefile) ~= "function" or type(isfile) ~= "function" then
        Notify("Ошибка", "Executor не поддерживает переименование файлов", 4, true)
        return false
    end
    local oldPath = ProfilePath(oldName)
    local newPath = ProfilePath(newName)
    local ok, err = pcall(function()
        if not isfile(oldPath) then error("файл профиля не найден", 0) end
        writefile(newPath, readfile(oldPath))
        if type(delfile) == "function" then delfile(oldPath) end
    end)
    if not ok then
        Notify("Ошибка", "Не удалось переименовать профиль: " .. tostring(err), 5, true)
        return false
    end
    for _, entry in ipairs(ProfileList) do
        if entry.name == oldName then
            entry.name, entry.file = newName, newPath
            break
        end
    end
    if ActiveProfile == oldName then ActiveProfile = newName end
    for placeId, profileName in pairs(Config.GameProfileBindings) do
        if profileName == oldName then Config.GameProfileBindings[placeId] = newName end
    end
    SaveConfig()
    local indexOk, indexError = SaveProfileIndex()
    if not indexOk then
        Notify("Предупреждение", "Файл переименован, но список профилей не обновлён: " .. tostring(indexError), 5, true)
        return false
    end
    Notify("Конфиги", oldName .. " → " .. newName, 2)
    return true
end

-- Загружаем индекс при старте
LoadProfileIndex()
-- Если для этой игры привязан профиль, он имеет приоритет над последним активным профилем.
local gameProfileName = Config.GameProfileBindings[tostring(game.PlaceId)]
local _pendingProfile = (Config.AutoGameProfiles and type(gameProfileName) == "string" and gameProfileName ~= "")
    and gameProfileName or ActiveProfile

local function IsUsableSource(source)
    if type(source) ~= "string" then return false end
    source = source:gsub("^\239\187\191", ""):gsub("^%s+", "")
    if #source < 20 then return false end
    local head = source:sub(1, 500):lower()
    if head:match("^<!doctype%s+html") or head:match("^<html") or head:match("^<head")
        or head:match("^<body") or head:match("^<%?xml")
        or head:match("^404:%s*not found") then
        return false
    end
    return true
end

local function CompileSource(source)
    if not IsUsableSource(source) then return nil, "ответ не похож на Lua-исходник" end
    if type(loadstring) ~= "function" then return nil, "executor не поддерживает loadstring" end
    local callOk, compiled, compileError = pcall(loadstring, source)
    if not callOk then return nil, tostring(compiled) end
    if type(compiled) ~= "function" then return nil, tostring(compileError or "компилятор не вернул функцию") end
    return compiled
end

local function FetchSource(url)
    if type(url) ~= "string" or not url:match("^https?://") then
        warn("[Sirius HTTP] Rejected invalid URL")
        return nil
    end

    local lastError
    local function accept(body, transport)
        if IsUsableSource(body) then return body end
        if type(body) == "string" and body ~= "" then lastError = transport .. " вернул HTML или неполный ответ" end
        return nil
    end

    for attempt = 1, 2 do
        local ok, body = pcall(function() return game:HttpGet(url) end)
        if ok then
            local valid = accept(body, "HttpGet")
            if valid then return valid end
        else
            lastError = "HttpGet: " .. tostring(body)
        end

        local compatOk, compatBody = pcall(function() return game:HttpGet(url, true) end)
        if compatOk then
            local valid = accept(compatBody, "HttpGet compatibility")
            if valid then return valid end
        else
            lastError = "HttpGet compatibility: " .. tostring(compatBody)
        end
        if attempt < 2 then task.wait(0.25 * attempt) end
    end

    local requestFunctions = {}
    local function addRequest(candidate)
        if type(candidate) ~= "function" then return end
        for _, existing in ipairs(requestFunctions) do
            if existing == candidate then return end
        end
        table.insert(requestFunctions, candidate)
    end
    addRequest(ExecutorEnv.syn and ExecutorEnv.syn.request)
    addRequest(ExecutorEnv.http and ExecutorEnv.http.request)
    addRequest(http and http.request)
    addRequest(http_request)
    addRequest(request)

    for _, req in ipairs(requestFunctions) do
        for attempt = 1, 2 do
            local ok, response = pcall(req, {
                Url = url, Method = "GET",
                Headers = {
                    ["Cache-Control"] = "no-cache, no-store",
                    ["Pragma"] = "no-cache",
                    ["User-Agent"] = "SiriusLoader",
                },
            })
            if ok and type(response) == "table" then
                local status = tonumber(response.StatusCode or response.Status or response.status_code)
                local body = response.Body or response.body or response.ResponseBody
                if not status or (status >= 200 and status < 300) then
                    local valid = accept(body, "request")
                    if valid then return valid end
                else
                    lastError = "HTTP " .. tostring(status)
                end
            elseif not ok then
                lastError = "request: " .. tostring(response)
            else
                lastError = "request вернул неизвестный формат ответа"
            end
            if attempt < 2 then task.wait(0.25 * attempt) end
        end
    end

    if lastError then warn("[Sirius HTTP] " .. tostring(lastError) .. " | " .. url) end
    return nil
end

-- Подменяет loadstring внутри запускаемого кода: если скачанный текст не Lua (404, HTML и т.д.),
-- вместо «attempt to call a nil value» будет настоящая причина и начало ответа сервера.
-- Дочерние скрипты Sirius: каждый получает собственный контейнер очистки.
local ChildScripts = {}
local ChildScriptId = 0

local function CleanupChild(child)
    if not child or child.Stopped then return end
    child.Stopped = true
    -- Stopped выставляется до callbacks: новые обёрнутые задачи уже не стартуют.
    -- Сначала даём cleanup-функциям выставить active=false и восстановить физику,
    -- затем принудительно останавливаем всё, что не завершилось самостоятельно.
    for i = #child.Cleanups, 1, -1 do pcall(child.Cleanups[i]) end
    for i = #child.Threads, 1, -1 do
        local thread = child.Threads[i]
        local cancelled = pcall(task.cancel, thread)
        if not cancelled and coroutine.close then
            pcall(coroutine.close, thread)
        end
    end
    for i = #child.Connections, 1, -1 do
        pcall(function() child.Connections[i]:Disconnect() end)
    end
    for i = #child.Instances, 1, -1 do
        pcall(function() child.Instances[i]:Destroy() end)
    end
    child.Cleanups, child.Connections, child.Instances, child.Threads = {}, {}, {}, {}
end

local function CleanupChildScripts()
    for i = #ChildScripts, 1, -1 do CleanupChild(ChildScripts[i]) end
    table.clear(ChildScripts)
end

local function CreateChildScript(name)
    ChildScriptId += 1
    local child = {
        Id = ChildScriptId, Name = tostring(name), Stopped = false,
        Cleanups = {}, Connections = {}, Instances = {}, Threads = {},
    }
    function child:IsRunning() return not self.Stopped end
    function child:AddCleanup(callback)
        if type(callback) ~= "function" then return false end
        if self.Stopped then pcall(callback) else table.insert(self.Cleanups, callback) end
        return true
    end
    function child:TrackConnection(connection)
        if typeof(connection) == "RBXScriptConnection" then
            if self.Stopped then pcall(function() connection:Disconnect() end)
            else table.insert(self.Connections, connection) end
        end
        return connection
    end
    function child:TrackInstance(instance)
        if typeof(instance) == "Instance" then
            if self.Stopped then pcall(function() instance:Destroy() end)
            else table.insert(self.Instances, instance) end
        end
        return instance
    end
    function child:TrackThread(thread)
        if typeof(thread) == "thread" then
            if self.Stopped then pcall(task.cancel, thread)
            else table.insert(self.Threads, thread) end
        end
        return thread
    end
    function child:Spawn(callback)
        if type(callback) ~= "function" or self.Stopped then return nil end
        local thread = task.spawn(function()
            if not self.Stopped then
                local ok, err = pcall(callback, self)
                if not ok then warn("[Sirius child: " .. self.Name .. "] " .. tostring(err)) end
            end
        end)
        return self:TrackThread(thread)
    end
    table.insert(ChildScripts, child)
    return child
end

local function wrapEnv(fn, child)
    local base = (ExecutorEnv) or getfenv(0)
    local env
    local baseTask = (base and base.task) or task
    local baseCoroutine = (base and base.coroutine) or coroutine
    local baseInstance = (base and base.Instance) or Instance

    local taskProxy = setmetatable({}, {__index = baseTask})
    taskProxy.spawn = function(callback, ...)
        if type(callback) ~= "function" then return baseTask.spawn(callback, ...) end
        local args = table.pack(...)
        local thread = baseTask.spawn(function()
            if not child.Stopped then callback(table.unpack(args, 1, args.n)) end
        end)
        return child:TrackThread(thread)
    end
    taskProxy.defer = function(callback, ...)
        if type(callback) ~= "function" then return baseTask.defer(callback, ...) end
        local args = table.pack(...)
        local thread = baseTask.defer(function()
            if not child.Stopped then callback(table.unpack(args, 1, args.n)) end
        end)
        return child:TrackThread(thread)
    end
    taskProxy.delay = function(seconds, callback, ...)
        if type(callback) ~= "function" then return baseTask.delay(seconds, callback, ...) end
        local args = table.pack(...)
        local thread = baseTask.delay(seconds, function()
            if not child.Stopped then callback(table.unpack(args, 1, args.n)) end
        end)
        return child:TrackThread(thread)
    end

    local coroutineProxy = setmetatable({}, {__index = baseCoroutine})
    coroutineProxy.create = function(callback)
        if type(callback) ~= "function" then return baseCoroutine.create(callback) end
        local thread = baseCoroutine.create(function(...)
            if not child.Stopped then return callback(...) end
        end)
        return child:TrackThread(thread)
    end
    coroutineProxy.wrap = function(callback)
        local thread = coroutineProxy.create(callback)
        return function(...)
            if child.Stopped then error("child script stopped", 2) end
            local results = table.pack(baseCoroutine.resume(thread, ...))
            if not results[1] then error(results[2], 2) end
            return table.unpack(results, 2, results.n)
        end
    end

    local instanceProxy = setmetatable({}, {__index = baseInstance})
    instanceProxy.new = function(className, parent)
        local instance = baseInstance.new(className, parent)
        return child:TrackInstance(instance)
    end

    -- Перехватываем Connect/Once у game, workspace и сервисов, которые
    -- скрипт получает через game:GetService(). Это покрывает Heartbeat,
    -- RenderStepped, PlayerAdded и другие частые источники утечек.
    local proxyCache = {}
    local function proxyObject(object)
        if typeof(object) ~= "Instance" then return object end
        if proxyCache[object] then return proxyCache[object] end
        local proxy = {}
        proxyCache[object] = proxy
        setmetatable(proxy, {
            __index = function(_, key)
                local member = object[key]
                if typeof(member) == "RBXScriptSignal" then
                    local signal = member
                    local signalProxy = {}
                    setmetatable(signalProxy, {
                        __index = function(_, signalKey)
                            local signalMember = signal[signalKey]
                            if (signalKey == "Connect" or signalKey == "Once" or signalKey == "ConnectParallel") and type(signalMember) == "function" then
                                return function(_, callback, ...)
                                    return child:TrackConnection(signalMember(signal, callback, ...))
                                end
                            elseif signalKey == "Wait" and type(signalMember) == "function" then
                                return function(_) return signal:Wait() end
                            end
                            return signalMember
                        end,
                    })
                    return signalProxy
                elseif type(member) == "function" then
                    return function(_, ...)
                        local result = member(object, ...)
                        if key == "GetService" and typeof(result) == "Instance" then
                            return proxyObject(result)
                        end
                        return result
                    end
                end
                return member
            end,
            __newindex = function(_, key, value) object[key] = value end,
        })
        return proxy
    end

    env = setmetatable({
        SiriusChild = child,
        task = taskProxy,
        coroutine = coroutineProxy,
        Instance = instanceProxy,
        game = proxyObject(game),
        workspace = proxyObject(workspace),
        spawn = function(callback, ...)
            if type(callback) ~= "function" then return base.spawn(callback, ...) end
            local args = table.pack(...)
            local thread = base.spawn(function()
                if not child.Stopped then callback(table.unpack(args, 1, args.n)) end
            end)
            return child:TrackThread(thread)
        end,
        delay = function(seconds, callback, ...)
            if type(callback) ~= "function" then return base.delay(seconds, callback, ...) end
            local args = table.pack(...)
            local thread = base.delay(seconds, function()
                if not child.Stopped then callback(table.unpack(args, 1, args.n)) end
            end)
            return child:TrackThread(thread)
        end,
        loadstring = function(source, ...)
            local compiled, compileError = loadstring(source, ...)
            if not compiled then
                local head = string.gsub(string.sub(tostring(source), 1, 80), "%s+", " ")
                error("loadstring не смог скомпилировать код: " .. tostring(compileError) .. " | начало ответа: " .. head, 0)
            end
            pcall(setfenv, compiled, env)
            return compiled
        end,
    }, {__index = base, __newindex = base})
    pcall(setfenv, fn, env)
    return fn
end

local function RunUrl(name, url)
    Notify("Загрузка", name .. "...", 1.5)
    local src = FetchSource(url)
    if not src then error("не удалось скачать исходник после повторных попыток; проверь ссылку и доступность HTTP в executor", 0) end
    src = src:gsub("^\239\187\191", "")
    local fn, cerr = CompileSource(src)
    if not fn then error("ошибка подготовки скрипта: " .. tostring(cerr), 0) end
    local child = CreateChildScript(name)
    child:Spawn(function()
        local ok, result = pcall(wrapEnv(fn, child))
        if not ok then
            local message = tostring(result)
            task.defer(function()
                CleanupChild(child)
                Notify("Ошибка скрипта", name .. ": " .. message:sub(1, 150), 5, true)
            end)
            return
        end
        if type(result) == "function" then child:AddCleanup(result)
        elseif type(result) == "table" then
            if type(result.Cleanup) == "function" then child:AddCleanup(function() result:Cleanup() end) end
            if type(result.Destroy) == "function" then child:AddCleanup(function() result:Destroy() end) end
        end
        Notify("Готово", name .. " запущен как дочерний скрипт", 2)
    end)
end

-- Чип с биндом клавиши рядом с функцией
local PinnedWidgets = {}
local PinnedPanel, PinnedList
local function RefreshPinnedPanel()
    if not PinnedPanel or not PinnedPanel.Parent then return end
    for _, child in ipairs(PinnedList:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    local order = 0
    for id, entry in pairs(PinnedWidgets) do
        order += 1
        local row = New("Frame", {BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.05, BorderSizePixel = 0, Size = UDim2.new(1, -12, 0, 34), LayoutOrder = order, ZIndex = 82}, PinnedList)
        Round(row, 8)
        New("TextLabel", {BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -92, 1, 0), Font = Enum.Font.GothamMedium, Text = entry.Name, TextColor3 = Theme.Text, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 83}, row)
        if entry.Run then
            local runBtn = New("TextButton", {BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, Position = UDim2.new(1, -78, 0.5, -10), Size = UDim2.new(0, 48, 0, 20), Text = "RUN", TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBold, TextSize = 9, AutoButtonColor = false, ZIndex = 83}, row)
            Round(runBtn, 8)
            runBtn.MouseButton1Click:Connect(function()
                local ok, err = pcall(entry.Run)
                if not ok then
                    warn("[SiriusLoader Pinned Action] " .. tostring(err))
                    Notify("Ошибка", tostring(err):sub(1, 140), 4, true)
                end
            end)
        else
            local toggle = New("TextButton", {BackgroundColor3 = entry.Object:Get() and Theme.Accent or Color3.fromRGB(62, 66, 80), BorderSizePixel = 0, Position = UDim2.new(1, -78, 0.5, -10), Size = UDim2.new(0, 48, 0, 20), Text = entry.Object:Get() and "ON" or "OFF", TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBold, TextSize = 9, AutoButtonColor = false, ZIndex = 83}, row)
            Round(toggle, 8)
            toggle.MouseButton1Click:Connect(function()
                entry.Object:Set(not entry.Object:Get())
                RefreshPinnedPanel()
            end)
        end
        local unpin = New("TextButton", {BackgroundTransparency = 1, Position = UDim2.new(1, -26, 0, 0), Size = UDim2.new(0, 22, 1, 0), Text = "×", TextColor3 = Theme.SubText, Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 83}, row)
        unpin.MouseButton1Click:Connect(function()
            if entry.PinButton and entry.PinButton.Parent then entry.PinButton.Text = "☆" end
            PinnedWidgets[id] = nil
            RefreshPinnedPanel()
        end)
    end
    local hasItems = next(PinnedWidgets) ~= nil
    if hasItems then
        if not PinnedPanel.Visible then
            -- Плавное появление панели
            PinnedPanel.BackgroundTransparency = 1
            local stroke = PinnedPanel:FindFirstChildOfClass("UIStroke")
            if stroke then stroke.Transparency = 1 end
            local header = PinnedPanel:FindFirstChildWhichIsA("TextButton")
            if header then header.BackgroundTransparency = 1 header.TextTransparency = 1 end
            PinnedPanel.Visible = true
            local pinnedScale = PinnedPanel:FindFirstChildOfClass("UIScale")
            if not pinnedScale then
                pinnedScale = Instance.new("UIScale")
                pinnedScale.Scale = 0.88
                pinnedScale.Parent = PinnedPanel
            else
                pinnedScale.Scale = 0.88
            end
            Tween(PinnedPanel, 0.26, {BackgroundTransparency = 0}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            Tween(pinnedScale, 0.28, {Scale = 1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            if stroke then Tween(stroke, 0.30, {Transparency = 0.25}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) end
            if header then
                Tween(header, 0.22, {BackgroundTransparency = 0, TextTransparency = 0}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            end
        end
    else
        if PinnedPanel.Visible then
            -- Плавное исчезновение панели
            local pinnedScale = PinnedPanel:FindFirstChildOfClass("UIScale")
            if not pinnedScale then
                pinnedScale = Instance.new("UIScale")
                pinnedScale.Parent = PinnedPanel
            end
            local stroke = PinnedPanel:FindFirstChildOfClass("UIStroke")
            Tween(PinnedPanel, 0.20, {BackgroundTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            Tween(pinnedScale, 0.20, {Scale = 0.88}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            if stroke then Tween(stroke, 0.18, {Transparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
            task.delay(0.22, function()
                if PinnedPanel and PinnedPanel.Parent and not (next(PinnedWidgets) ~= nil) then
                    PinnedPanel.Visible = false
                end
            end)
        end
    end
end

local function EnsurePinnedPanel()
    if PinnedPanel and PinnedPanel.Parent then return end
    PinnedPanel = New("Frame", {Name = "PinnedFunctions", BackgroundColor3 = Theme.Background, BorderSizePixel = 0, Position = UDim2.new(0, 24, 0.55, 0), Size = UDim2.new(0, 270, 0, 120), Visible = false, ZIndex = 80, ClipsDescendants = true}, ScreenGui)
    Round(PinnedPanel, 12)
    New("UIStroke", {Color = Theme.Accent, Thickness = 1.2, Transparency = 0.25}, PinnedPanel)
    local header = New("TextButton", {BackgroundColor3 = Theme.Top, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 30), Text = "ЗАКРЕПЛЁННЫЕ ФУНКЦИИ", Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = Theme.Text, AutoButtonColor = false, ZIndex = 81}, PinnedPanel)
    Round(header, 10)
    MakeDraggable(header, PinnedPanel)
    PinnedList = New("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 34), Size = UDim2.new(1, 0, 1, -40), ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 81}, PinnedPanel)
    New("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}, PinnedList)
    New("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4)}, PinnedList)
    local resize = New("TextButton", {BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(1,1), Position = UDim2.new(1, -3, 1, -3), Size = UDim2.new(0, 16, 0, 16), Text = "◢", TextColor3 = Color3.new(1,1,1), TextSize = 9, ZIndex = 83}, PinnedPanel)
    Round(resize, 4)
    local resizing, startPos, startSize, resizeInput = false, nil, nil, nil
    resize.InputBegan:Connect(function(input)
        if not resizing and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            resizing, startPos, startSize, resizeInput = true, input.Position, PinnedPanel.AbsoluteSize, input
        end
    end)
    Add(UIS.InputChanged:Connect(function(input)
        if not resizing or not resizeInput then return end
        local mouseMove = resizeInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement
        local touchMove = resizeInput.UserInputType == Enum.UserInputType.Touch
            and input.UserInputType == Enum.UserInputType.Touch and input == resizeInput
        if not mouseMove and not touchMove then return end
        local delta = input.Position - startPos
        PinnedPanel.Size = UDim2.new(0, math.clamp(startSize.X + delta.X, 210, 520), 0, math.clamp(startSize.Y + delta.Y, 100, 620))
    end))
    Add(UIS.InputEnded:Connect(function(input)
        if not resizing or not resizeInput then return end
        local mouseReleased = resizeInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseButton1
        local touchReleased = resizeInput.UserInputType == Enum.UserInputType.Touch and input == resizeInput
        if mouseReleased or touchReleased then
            resizing, startPos, startSize, resizeInput = false, nil, nil, nil
        end
    end))
end

local bindCaptureConnection = nil
local bindCaptureToken = 0
local function StopBindCapture()
    bindCaptureToken += 1
    if bindCaptureConnection then
        pcall(function() bindCaptureConnection:Disconnect() end)
        bindCaptureConnection = nil
    end
    Listening = false
end
OnUnload(StopBindCapture)

local function BeginBindCapture(onKey, onTimeout, allowedModifierKeys)
    if Listening then return false end
    StopBindCapture()
    Listening = true
    bindCaptureToken += 1
    local token = bindCaptureToken
    bindCaptureConnection = UIS.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local keyName = input.KeyCode.Name
        local isModifierKey = keyName == "LeftControl" or keyName == "RightControl"
            or keyName == "LeftShift" or keyName == "RightShift"
            or keyName == "LeftAlt" or keyName == "RightAlt"
        local explicitlyAllowed = type(allowedModifierKeys) == "table"
            and allowedModifierKeys[keyName] == true
        if keyName == "Unknown" or (isModifierKey and not explicitlyAllowed) then return end
        local capturedKey
        if keyName ~= "Escape" and keyName ~= "Backspace" then
            capturedKey = keyName
        end
        StopBindCapture()
        local ok, err = pcall(onKey, capturedKey, keyName)
        if not ok then
            warn("[SiriusLoader Bind Capture] " .. tostring(err))
            if onTimeout then pcall(onTimeout) end
        end
    end)
    task.delay(12, function()
        if bindCaptureToken ~= token or not Listening then return end
        StopBindCapture()
        if onTimeout then pcall(onTimeout) end
    end)
    return true
end

local function AttachBind(parent, id, action, pos, toggleObject, displayName, noHotkey)
    local desktop = not isMobile
    local bindEnabled = desktop and noHotkey ~= true
    if bindEnabled then
        Actions[id] = action
        BindToggleObjects[id] = toggleObject
    else
        Actions[id] = nil
        BindToggleObjects[id] = nil
        HeldBinds[id] = nil
    end

    if noHotkey == true and (Config.Binds[id] ~= nil or Config.BindModes[id] ~= nil) then
        Config.Binds[id] = nil
        Config.BindModes[id] = nil
        task.defer(SaveConfig)
    end
    local saved = bindEnabled and Config.Binds[id] or nil
    if bindEnabled and not ParseBindName(saved) then
        saved = nil
        Config.Binds[id] = nil
    end

    local mode = bindEnabled and (validBindModes[Config.BindModes[id]] and Config.BindModes[id]
        or (toggleObject and "Toggle" or "Press")) or nil
    if bindEnabled and toggleObject and mode == "Press" then
        -- Toggle rows expose only the three useful state modes inline.
        mode = "Toggle"
    end
    if bindEnabled then Config.BindModes[id] = mode end
    if toggleObject then toggleObject.BindMode = mode end

    if bindEnabled and toggleObject and mode == "Always" then
        task.defer(function()
            if not Unloading and toggleObject:Get() ~= true then
                pcall(function() toggleObject:Set(true) end)
            end
        end)
    end

    local chip
    if bindEnabled then
        local chipPosition = toggleObject and UDim2.new(1, -132, 0.5, 0) or pos
        chip = New("TextButton", {
            Name = "SiriusBindChip",
            BackgroundColor3 = Color3.fromRGB(28, 28, 37), BorderSizePixel = 0, AutoButtonColor = false,
            AnchorPoint = Vector2.new(1, 0.5), Position = chipPosition, Size = UDim2.new(0, 46, 0, 20),
            Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = Theme.SubText,
            Text = saved and string.sub(saved, 1, 8) or "—", ZIndex = 5,
        }, parent)
        Round(chip, 5)
    end

    if toggleObject then
        -- Keep the favorite star on touch devices; only keyboard controls disappear.
        local pinPosition = desktop and UDim2.new(1, -54, 0.5, 0) or UDim2.new(1, -62, 0.5, 0)
        local pin = New("TextButton", {
            BackgroundColor3 = Color3.fromRGB(35, 40, 52), BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5), Position = pinPosition,
            Size = UDim2.new(0, 24, 0, 20),
            Text = PinnedWidgets[id] and "★" or "☆", TextColor3 = Theme.Accent,
            Font = Enum.Font.GothamBold, TextSize = 13, ZIndex = 5,
        }, parent)
        Round(pin, 6)
        pin.MouseButton1Click:Connect(function()
            if PinnedWidgets[id] then
                PinnedWidgets[id] = nil
                pin.Text = "☆"
            else
                EnsurePinnedPanel()
                PinnedWidgets[id] = {Object = toggleObject, Name = displayName or id, PinButton = pin}
                pin.Text = "★"
            end
            RefreshPinnedPanel()
        end)

        if bindEnabled then
            local modeButton = New("TextButton", {
                Name = "SiriusBindMode",
                BackgroundColor3 = Theme.Top, BorderSizePixel = 0, AutoButtonColor = false,
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -84, 0.5, 0),
                Size = UDim2.new(0, 40, 0, 20),
                Font = Enum.Font.GothamBold, Text = mode, TextColor3 = Theme.Text,
                TextSize = 8, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5,
            }, parent)
            Round(modeButton, 5)

            local modeChoices = {"Toggle", "Hold", "Always"}
            modeButton.MouseButton1Click:Connect(function()
                local oldMode = mode
                local index = table.find(modeChoices, mode) or 1
                mode = modeChoices[index % #modeChoices + 1]

                HeldBinds[id] = nil
                if oldMode ~= mode then
                    pcall(function() toggleObject:Set(false) end)
                end
                Config.BindModes[id] = mode
                toggleObject.BindMode = mode
                if mode == "Always" then
                    pcall(function() toggleObject:Set(true) end)
                end

                modeButton.Text = mode
                modeButton.BackgroundColor3 = mode == "Always" and Theme.Accent or Theme.Top
                modeButton.TextColor3 = mode == "Always" and Color3.new(1, 1, 1) or Theme.Text
                SaveConfig()
            end)
            modeButton.BackgroundColor3 = mode == "Always" and Theme.Accent or Theme.Top
            modeButton.TextColor3 = mode == "Always" and Color3.new(1, 1, 1) or Theme.Text
        end
    end

    if bindEnabled and chip then
        chip.MouseButton1Click:Connect(function()
            if Listening then return end
            chip.Text = "..."
            local started = BeginBindCapture(function(keyName)
                if keyName then
                    local modifiers = {}
                    local primaryIsControl = keyName == "LeftControl" or keyName == "RightControl"
                    local primaryIsShift = keyName == "LeftShift" or keyName == "RightShift"
                    local primaryIsAlt = keyName == "LeftAlt" or keyName == "RightAlt"
                    if not primaryIsControl and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then
                        table.insert(modifiers, "Ctrl")
                    end
                    if not primaryIsShift and (UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)) then
                        table.insert(modifiers, "Shift")
                    end
                    if not primaryIsAlt and (UIS:IsKeyDown(Enum.KeyCode.LeftAlt) or UIS:IsKeyDown(Enum.KeyCode.RightAlt)) then
                        table.insert(modifiers, "Alt")
                    end
                    table.insert(modifiers, keyName)
                    keyName = table.concat(modifiers, "+")
                end
                Config.Binds[id] = keyName
                chip.Text = keyName and string.sub(keyName, 1, 8) or "—"
                SaveConfig()
            end, function()
                local current = Config.Binds[id]
                chip.Text = type(current) == "string" and string.sub(current, 1, 8) or "—"
                Notify("Назначение бинда", "Время ожидания истекло. Нажми на кнопку бинда и выбери клавишу ещё раз.", 3)
            end)
            if not started then
                local current = Config.Binds[id]
                chip.Text = type(current) == "string" and string.sub(current, 1, 8) or "—"
            end
        end)
    end
    return chip
end

-- Определяет читаемый цвет текста поверх заданного фона (белый или тёмный)
local function readableTextColor(bg)
    local lum = bg.R * 0.299 + bg.G * 0.587 + bg.B * 0.114
    return lum > 0.55 and Color3.fromRGB(22, 30, 50) or Color3.new(1, 1, 1)
end

local function RefreshTabs()
    for name, btn in pairs(UIState.TabButtons) do
        local sel = (UIState.ActiveTab == name)
        if dashboardMode then
            Tween(btn, 0.2, {
                BackgroundColor3 = Theme.ElementHover,
                BackgroundTransparency = sel and 0 or 1,
                TextColor3 = sel and Theme.Text or Theme.SubText,
            })
            local rail = btn:FindFirstChild("DashboardActiveRail")
            if rail then rail.Visible = sel end
        else
            local idleColor = Theme.Element
            local selectedColor = Theme.Background:Lerp(Theme.Accent, 0.23)
            Tween(btn, 0.22, {
                BackgroundColor3 = sel and selectedColor or idleColor,
                BackgroundTransparency = sel and 0.02 or 0.18,
                TextColor3 = sel and Theme.Accent:Lerp(Theme.Text, 0.42) or Theme.SubText,
            }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            local stroke = btn:FindFirstChild("ClassicTabStroke")
            if stroke then
                Tween(stroke, 0.22, {
                    Transparency = sel and 0.48 or 0.94,
                    Color = sel and Theme.Accent or Theme.ElementHover,
                }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            end
        end
    end
end

local SiriusThemeHooks = {}
local ToggleThemeRefreshers = {}

local function ApplyFullTheme(light)
    local previousText = Theme.Text
    local previousSubText = Theme.SubText
    isLightTheme = light
    local t = light and THEMES.light or THEMES.dark
    Theme.Background, Theme.Top = t.Background, t.Top
    Theme.Sidebar, Theme.Element = t.Sidebar, t.Element
    Theme.ElementHover, Theme.Text = t.ElementHover, t.Text
    Theme.SubText = t.SubText
    for i = #BgObjects, 1, -1 do
        local e = BgObjects[i]
        if e[1] and e[1].Parent then
            e[1][e[2]] = light and e[4] or e[3]
        else
            table.remove(BgObjects, i)
        end
    end

    -- Repaint neutral UI surfaces and text.
    -- Используем luminance (яркость) вместо saturation — надёжнее определяет
    -- нейтральные элементы (Element, ElementHover, Background оттенки).
    -- Accent-цвета имеют высокую насыщенность и не попадут под перекраску.
    if ScreenGui and ScreenGui.Parent then
        local darkElem  = THEMES.dark.Element
        local lightElem = THEMES.light.Element
        local darkHover  = THEMES.dark.ElementHover
        local lightHover = THEMES.light.ElementHover

        -- Множество нейтральных цветов обеих тем — если BackgroundColor3 совпадает
        -- с одним из них, перекрашиваем на актуальный аналог.
        local neutralMap = {
            [darkElem]  = {dark = darkElem,  light = lightElem},
            [lightElem] = {dark = darkElem,  light = lightElem},
            [darkHover] = {dark = darkHover, light = lightHover},
            [lightHover]= {dark = darkHover, light = lightHover},
            [THEMES.dark.Background]  = {dark = THEMES.dark.Background,  light = THEMES.light.Background},
            [THEMES.light.Background] = {dark = THEMES.dark.Background,  light = THEMES.light.Background},
            [THEMES.dark.Top]  = {dark = THEMES.dark.Top,  light = THEMES.light.Top},
            [THEMES.light.Top] = {dark = THEMES.dark.Top,  light = THEMES.light.Top},
            [THEMES.dark.Sidebar]  = {dark = THEMES.dark.Sidebar,  light = THEMES.light.Sidebar},
            [THEMES.light.Sidebar] = {dark = THEMES.dark.Sidebar,  light = THEMES.light.Sidebar},
        }

        local darkText = THEMES.dark.Text
        local lightText = THEMES.light.Text
        local darkSubText = THEMES.dark.SubText
        local lightSubText = THEMES.light.SubText
        local textMap = {
            [darkText] = {dark = darkText, light = lightText},
            [lightText] = {dark = darkText, light = lightText},
            [darkSubText] = {dark = darkSubText, light = lightSubText},
            [lightSubText] = {dark = darkSubText, light = lightSubText},
            [previousText] = {dark = darkText, light = lightText},
            [previousSubText] = {dark = darkSubText, light = lightSubText},
        }
        for _, obj in ipairs(ScreenGui:GetDescendants()) do
            -- Меняем только цвета текста, которые принадлежат нейтральной теме.
            -- Акценты, статусы, цвета ESP и пользовательские цвета остаются нетронутыми.
            if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                local textEntry = textMap[obj.TextColor3]
                if textEntry then obj.TextColor3 = light and textEntry.light or textEntry.dark end
            end

            if obj:IsA("GuiObject") and obj.BackgroundTransparency < 0.95 then
                local entry = neutralMap[obj.BackgroundColor3]
                if entry then obj.BackgroundColor3 = light and entry.light or entry.dark end
            end
        end
    end

    -- Make light mode intentionally opaque and remove the game scene from behind controls.
    if MainFrame then
        local transparency = math.clamp(tonumber(Config.Transparency) or 0, 0, 0.85)
        MainFrame.BackgroundTransparency = transparency
        WallpaperTint.BackgroundColor3 = light and Color3.fromRGB(242, 245, 251) or THEMES.dark.Background
        WallpaperTint.BackgroundTransparency = math.clamp(0.42 + transparency * 0.5, 0.42, 0.9)
        WallpaperImage.ImageTransparency = light and 1 or math.clamp(tonumber(Config.WallpaperTransparency) or 0.15, 0, 0.9)
        TopBar.BackgroundTransparency = light and 0 or (dashboardMode and 0.12 or 0.04)
        Sidebar.BackgroundTransparency = light and 0 or (dashboardMode and 0 or 0.12)
        SearchBox.BackgroundTransparency = light and 0 or (dashboardMode and 0 or 0.04)
    end
    -- Перекрашиваем таб-кнопки через RefreshTabs чтобы активный таб
    -- и SubText получили правильные цвета для новой темы.
    RefreshTabs()
    -- A hover tween can finish after the palette changes and repaint the old theme color.
    for i = #ToggleThemeRefreshers, 1, -1 do
        local refresh = ToggleThemeRefreshers[i]
        local ok, alive = pcall(refresh)
        if not ok or alive == false then table.remove(ToggleThemeRefreshers, i) end
    end
    if SiriusThemeHooks.RefreshSystemMonitorTheme then
        pcall(SiriusThemeHooks.RefreshSystemMonitorTheme)
    end
end

local SelectTab -- forward declaration: global search results navigate to their owning tab

local function ApplySearch()
    local q = string.lower(tostring(SearchBox.Text or "")):match("^%s*(.-)%s*$") or ""
    local function matches(value)
        if q == "" then return true end
        local original = tostring(value or "")
        if string.find(string.lower(original), q, 1, true) then return true end
        local localized = LocalizeText(original)
        return type(localized) == "string" and string.find(string.lower(localized), q, 1, true) ~= nil
    end

    -- Ненулевой запрос ищет по всему реестру всех вкладок. Сами панели вкладок
    -- временно скрываются, а выбор результата открывает нужный раздел и элемент.
    for _, child in ipairs(GlobalSearchUI.Results:GetChildren()) do
        if child.Name == "GlobalSearchResultRow" then child:Destroy() end
    end
    if q ~= "" then
        for _, tab in pairs(UIState.Tabs) do
            if tab.Page then tab.Page.Visible = false end
        end
        GlobalSearchUI.Results.Visible = true
        local resultCount = 0
        for _, tabName in ipairs(UIState.TabOrder) do
            local tab = UIState.Tabs[tabName]
            if tab then
                for _, item in ipairs(tab.Items) do
                    if item.Frame and item.Frame.Parent and (matches(item.Name) or matches(tabName)) then
                        resultCount += 1
                        local row = New("TextButton", {
                            Name = "GlobalSearchResultRow",
                            BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.08,
                            BorderSizePixel = 0, AutoButtonColor = false,
                            Size = UDim2.new(1, -8, 0, 46), LayoutOrder = resultCount + 2,
                            Text = "",
                        }, GlobalSearchUI.Results)
                        Round(row, 10)
                        New("UIStroke", {Color = Theme.ElementHover, Transparency = 0.62, Thickness = 1}, row)
                        New("TextLabel", {
                            BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 0),
                            Size = UDim2.new(1, -112, 1, 0),
                            Font = Enum.Font.GothamMedium, Text = tostring(item.Name or ""),
                            TextColor3 = Theme.Text, TextSize = 12, TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
                        }, row)
                        local category = New("TextLabel", {
                            BackgroundColor3 = Theme.Background, BackgroundTransparency = 0.12,
                            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0),
                            Size = UDim2.fromOffset(86, 24),
                            Font = Enum.Font.GothamBold, Text = tostring(tabName),
                            TextColor3 = Theme.Accent, TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd,
                            TextXAlignment = Enum.TextXAlignment.Center,
                        }, row)
                        Round(category, 7)

                        local targetItem, targetTab = item, tab
                        row.MouseButton1Click:Connect(function()
                            if not SelectTab then return end
                            SelectTab(tabName)
                            task.spawn(function()
                                RunService.RenderStepped:Wait()
                                RunService.RenderStepped:Wait()
                                if not targetItem.Frame or not targetItem.Frame.Parent or not targetTab.Page then return end

                                -- Если результат находится внутри свёрнутой карточки, раскрываем её.
                                if targetItem.Section then
                                    for _, sectionItem in ipairs(targetTab.Items) do
                                        if sectionItem.IsSection and sectionItem.Frame == targetItem.Section then
                                            local state, content = sectionItem.CollapseState, sectionItem.Content
                                            if state then
                                                state.Collapsed = false
                                                state.Generation = (state.Generation or 0) + 1
                                                if state.Tween then pcall(function() state.Tween:Cancel() end) state.Tween = nil end
                                            end
                                            if content then
                                                content.Visible = true
                                                content.AutomaticSize = Enum.AutomaticSize.Y
                                                content.Size = UDim2.new(1, 0, 0, 0)
                                            end
                                            for _, descendant in ipairs(sectionItem.Frame:GetDescendants()) do
                                                if descendant:IsA("TextLabel") and (descendant.Text == ">" or descendant.Text == "v") then
                                                    descendant.Text = "v"
                                                end
                                            end
                                            break
                                        end
                                    end
                                end

                                RunService.RenderStepped:Wait()
                                local page = targetTab.Page
                                local relativeY = targetItem.Frame.AbsolutePosition.Y - page.AbsolutePosition.Y
                                local desiredY = page.CanvasPosition.Y + relativeY - 18
                                local maxY = math.max(0, page.AbsoluteCanvasSize.Y - page.AbsoluteSize.Y)
                                page.CanvasPosition = Vector2.new(page.CanvasPosition.X, math.clamp(desiredY, 0, maxY))
                            end)
                        end)
                    end
                end
            end
        end
        GlobalSearchUI.Empty.Visible = resultCount == 0
        GlobalSearchUI.Empty.LayoutOrder = 2
        return
    end

    GlobalSearchUI.Results.Visible = false
    for name, tab in pairs(UIState.Tabs) do
        if tab.Page then tab.Page.Visible = (name == UIState.ActiveTab) end
    end

    -- Сброс запроса возвращает обычное содержимое активной вкладки с учётом сворачивания.
    local tab = UIState.Tabs[UIState.ActiveTab]
    if not tab then return end
    if dashboardMode then
        for _, item in ipairs(tab.Items) do
            if item.Frame then item.Frame.Visible = true end
            if item.IsSection and item.Content and item.CollapseState then
                local state, content = item.CollapseState, item.Content
                state.Generation += 1
                if state.Tween then pcall(function() state.Tween:Cancel() end) state.Tween = nil end
                if state.Collapsed then
                    content.Visible = false
                    content.AutomaticSize = Enum.AutomaticSize.None
                    content.Size = UDim2.new(1, 0, 0, 0)
                else
                    content.Visible = true
                    content.AutomaticSize = Enum.AutomaticSize.Y
                    content.Size = UDim2.new(1, 0, 0, 0)
                end
            end
        end
    else
        for _, item in ipairs(tab.Items) do
            if item.Frame then item.Frame.Visible = true end
        end
    end
end

SearchBox:GetPropertyChangedSignal("Text"):Connect(ApplySearch)

SelectTab = function(name)
    if Config.HiddenTabs[name] == true and name ~= "Home" and name ~= "Settings" then name = "Home" end
    if UIState.ActiveTab ~= name and ActiveSliderDrag and ActiveSliderDrag.Release then
        pcall(ActiveSliderDrag.Release)
    end
    UIState.ActiveTab = name
    if isMobile and UIState.TabButtons[name] then
        task.defer(function()
            local selectedButton = UIState.TabButtons[name]
            if selectedButton and selectedButton.Parent == Sidebar then
                local relativeX = selectedButton.AbsolutePosition.X - Sidebar.AbsolutePosition.X
                local targetX = math.max(0, relativeX - (Sidebar.AbsoluteSize.X - selectedButton.AbsoluteSize.X) * 0.5)
                local maxX = math.max(0, Sidebar.AbsoluteCanvasSize.X - Sidebar.AbsoluteSize.X)
                Sidebar.CanvasPosition = Vector2.new(math.clamp(targetX, 0, maxX), 0)
            end
        end)
    end
    if PageTitle then PageTitle.Text = name end
    for n, t in pairs(UIState.Tabs) do
        t.Page.Visible = (n == name)
        if n == name and not dashboardMode then
            t.Page.Position = UDim2.new(0, 7, 0, 0)
            Tween(t.Page, 0.2, {Position = UDim2.new(0, 0, 0, 0)}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        elseif not dashboardMode then
            t.Page.Position = UDim2.new(0, 0, 0, 0)
        end
    end
    SearchBox.Text = ""
    ApplySearch()
    RefreshTabs()
end

local function CreateTab(name, icon)
    local btn = New("TextButton", {
        BackgroundColor3 = Theme.Element, BackgroundTransparency = dashboardMode and 1 or 0,
        BorderSizePixel = 0, AutoButtonColor = false,
        Size = isMobile and UDim2.new(0, 112, 0, 38) or UDim2.new(1, -12, 0, dashboardMode and 39 or 36),
        Visible = (name == "Home" or name == "Settings") or Config.HiddenTabs[name] ~= true,
        Font = Enum.Font.GothamMedium,
        Text = ((dashboardMode and not isMobile) and "   " or "") .. (icon and (icon .. "  ") or "") .. name,
        TextColor3 = Theme.SubText, TextSize = isMobile and 10 or 12,
        TextWrapped = false,
        TextXAlignment = (dashboardMode and not isMobile) and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,
        LayoutOrder = #Sidebar:GetChildren(),
    }, Sidebar)
    Round(btn, 10)
    local tabStroke = New("UIStroke", {
        Name = "ClassicTabStroke",
        Color = dashboardMode and Theme.Accent or Theme.ElementHover,
        Transparency = dashboardMode and 0.9 or 0.94,
        Thickness = 1,
    }, btn)
    BindBg(btn, "BackgroundColor3", THEMES.dark.Element, THEMES.light.Element)
    BindBg(btn, "TextColor3", THEMES.dark.SubText, THEMES.light.SubText)

    local page = New("ScrollingFrame", {
        BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0),
        ScrollBarThickness = dashboardMode and 4 or 3, ScrollBarImageColor3 = Theme.Accent, Visible = false,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
    }, Pages)

    local dashboardColumns = nil
    -- Главная вкладка уже имеет собственную сетку карточек, её не вкладываем в две колонки повторно.
    if dashboardTwoColumns and name ~= "Home" then
        dashboardColumns = {}
        New("UIPadding", {
            PaddingLeft = UDim.new(0, 4),
            PaddingRight = UDim.new(0, 10),
            PaddingBottom = UDim.new(0, 10),
        }, page)
        for columnIndex = 1, 2 do
            local column = New("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.new(columnIndex == 1 and 0 or 0.5, columnIndex == 1 and 0 or 8, 0, 0),
                Size = UDim2.new(0.5, -8, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = columnIndex,
            }, page)
            local columnLayout = New("UIListLayout", {
                Padding = UDim.new(0, 12),
                SortOrder = Enum.SortOrder.LayoutOrder,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
            }, column)
            New("UIPadding", {PaddingBottom = UDim.new(0, 10)}, column)
            dashboardColumns[columnIndex] = {Frame = column, Layout = columnLayout}
        end
    else
        New("UIListLayout", {Padding = UDim.new(0, dashboardMode and 10 or 7), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center}, page)
        New("UIPadding", {PaddingRight = UDim.new(0, 5), PaddingBottom = UDim.new(0, 8)}, page)
    end

    local tab = {Page = page, Items = {}, Order = 0}
    UIState.Tabs[name], UIState.TabButtons[name] = tab, btn
    table.insert(UIState.TabOrder, name)
    local currentSectionContainer = page
    local currentSectionCard = nil
    local currentSectionName = nil
    local dashboardColumnPick = 1

    local tabHovered = false
    local activeRail = dashboardMode and New("Frame", {
        Name = "DashboardActiveRail",
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
        Position = UDim2.new(0, 4, 0.5, -9), Size = UDim2.new(0, 3, 0, 18),
        Visible = false, ZIndex = 4,
    }, btn) or nil
    if activeRail then
        Round(activeRail, 2)
        BindAccent(activeRail, "BackgroundColor3")
    end

    local function refreshTabColor()
        if not btn or not btn.Parent then return end
        local sel = (UIState.ActiveTab == name)
        if dashboardMode then
            btn.BackgroundColor3 = Theme.ElementHover
            btn.BackgroundTransparency = sel and 0 or (tabHovered and 0.55 or 1)
            btn.TextColor3 = sel and Theme.Text or Theme.SubText
            if activeRail then activeRail.Visible = sel end
        else
            local selectedColor = Theme.Background:Lerp(Theme.Accent, 0.23)
            Tween(btn, 0.2, {
                BackgroundColor3 = sel and selectedColor or Theme.Element,
                BackgroundTransparency = sel and 0.02 or (tabHovered and 0.04 or 0.18),
                TextColor3 = sel and Theme.Accent:Lerp(Theme.Text, 0.42) or Theme.SubText,
            }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            Tween(tabStroke, 0.2, {
                Color = sel and Theme.Accent or Theme.ElementHover,
                Transparency = sel and 0.48 or 0.94,
            }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        end
    end

    btn.MouseEnter:Connect(function()
        tabHovered = true
        refreshTabColor()
    end)
    btn.MouseLeave:Connect(function()
        tabHovered = false
        refreshTabColor()
    end)
    btn.MouseButton1Click:Connect(function() SelectTab(name) end)

    local function nextOrder() tab.Order += 1 return tab.Order end
    local function mobileDisplayText(value, _maxLength)
        -- Длинные названия нельзя подменять на "SL": оставляем исходный текст,
        -- а размеры и перенос регулируются самим виджетом.
        return tostring(value or "")
    end
    local function register(frame, nm, isSection, sectionContent, collapseState)
        table.insert(tab.Items, {
            Frame = frame,
            Name = nm,
            IsSection = isSection,
            Section = (not isSection) and currentSectionCard or nil,
            SectionName = (not isSection) and currentSectionName or nil,
            Content = isSection and sectionContent or nil,
            CollapseState = isSection and collapseState or nil,
        })
    end

    function tab:Section(text)
        currentSectionName = tostring(text or "")
        if dashboardMode then
            local parent = page
            local sectionColumn = dashboardColumns and dashboardColumnPick or 1
            if dashboardColumns then
                parent = dashboardColumns[dashboardColumnPick].Frame
                dashboardColumnPick = dashboardColumnPick == 1 and 2 or 1
            end
            local sectionOrderKey = name .. "/" .. tostring(sectionColumn)
            local sectionOrderMap = Config.SectionOrder[sectionOrderKey]
            if type(sectionOrderMap) ~= "table" then
                sectionOrderMap = {}
                Config.SectionOrder[sectionOrderKey] = sectionOrderMap
            end
            local savedSectionOrder = tonumber(sectionOrderMap[tostring(text)])
            local layoutOrder = savedSectionOrder
            if not layoutOrder then
                local maxOrder = 0
                for _, value in pairs(sectionOrderMap) do
                    maxOrder = math.max(maxOrder, tonumber(value) or 0)
                end
                layoutOrder = maxOrder > 0 and (maxOrder + 100) or nextOrder()
            end

            local card = New("Frame", {
                Name = "SiriusSectionCard",
                BackgroundColor3 = Theme.Element, BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                ClipsDescendants = true, LayoutOrder = layoutOrder,
            }, parent)
            card:SetAttribute("SiriusSectionName", tostring(text))
            Round(card, 15)
            BindBg(card, "BackgroundColor3", THEMES.dark.Element, THEMES.light.Element)
            New("UIStroke", {Color = Color3.fromRGB(54, 58, 68), Transparency = 0.48, Thickness = 1}, card)
            local cardLayout = New("UIListLayout", {
                Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
            }, card)
            New("UIPadding", {
                PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 11),
            }, card)

            local header = New("TextButton", {
                BackgroundTransparency = 1, AutoButtonColor = false,
                Size = UDim2.new(1, 0, 0, 32),
                Text = "", LayoutOrder = 1,
            }, card)
            -- Keep the title in its own bounded label so reorder/collapse controls
            -- never draw over long section names on narrow windows.
            local headerTitle = New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 0, 0, 0),
                Size = UDim2.new(1, -108, 1, 0),
                Font = Enum.Font.GothamBold,
                Text = mobileDisplayText(text, 18),
                TextColor3 = Theme.Text,
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Center,
                TextWrapped = false,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Active = false,
                Selectable = false,
            }, header)
            BindBg(headerTitle, "TextColor3", THEMES.dark.Text, THEMES.light.Text)
            local sectionMoveBusy = false
            local function moveSection(delta)
                if sectionMoveBusy or not card.Parent then return end
                local container = card.Parent
                local siblings = {}
                for _, child in ipairs(container:GetChildren()) do
                    if child:IsA("Frame") and child.Name == "SiriusSectionCard"
                        and child:FindFirstChildWhichIsA("UIListLayout") then
                        table.insert(siblings, child)
                    end
                end
                table.sort(siblings, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
                local index
                for i, sibling in ipairs(siblings) do if sibling == card then index = i break end end
                local target = index and siblings[index + delta]
                if not target or not target.Parent then return end
                sectionMoveBusy = true

                task.spawn(function()
                    local originalParent = card.Parent
                    local oldCardSize = card.Size
                    local oldCardPosition = card.Position
                    local oldCardAnchor = card.AnchorPoint
                    local oldOrder, targetOrder = card.LayoutOrder, target.LayoutOrder
                    local startPosition = card.AbsolutePosition
                    local cardSize = card.AbsoluteSize
                    local placeholder, overlay = nil, nil
                    local zValues = {}
                    local success, err = pcall(function()
                        -- Placeholder keeps the list layout stable while the real card
                        -- temporarily travels above the UI to its new position.
                        placeholder = New("Frame", {
                            Name = "SiriusSectionPlaceholder",
                            BackgroundTransparency = 1, BorderSizePixel = 0,
                            Size = UDim2.new(1, 0, 0, math.max(1, cardSize.Y)),
                            LayoutOrder = targetOrder,
                        }, originalParent)
                        overlay = New("Frame", {
                            Name = "SiriusSectionMoveOverlay",
                            BackgroundTransparency = 1, BorderSizePixel = 0,
                            Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 1, 0),
                            ZIndex = 950,
                        }, ScreenGui)
                        local function raise(instance)
                            if instance:IsA("GuiObject") then
                                table.insert(zValues, {Object = instance, Z = instance.ZIndex})
                                instance.ZIndex = math.min(1999, 950 + instance.ZIndex)
                            end
                        end
                        raise(card)
                        for _, descendant in ipairs(card:GetDescendants()) do raise(descendant) end

                        card.LayoutOrder = targetOrder
                        target.LayoutOrder = oldOrder
                        card.Parent = overlay
                        card.AnchorPoint = Vector2.zero
                        card.Size = UDim2.fromOffset(cardSize.X, cardSize.Y)
                        RunService.RenderStepped:Wait()
                        local destination = placeholder.AbsolutePosition
                        local overlayOrigin = overlay.AbsolutePosition
                        card.Position = UDim2.fromOffset(startPosition.X - overlayOrigin.X, startPosition.Y - overlayOrigin.Y)
                        local tween = Tween(card, 0.28, {
                            Position = UDim2.fromOffset(destination.X - overlayOrigin.X, destination.Y - overlayOrigin.Y),
                        }, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
                        tween.Completed:Wait()

                        card.Parent = originalParent
                        card.AnchorPoint = oldCardAnchor
                        card.Position = oldCardPosition
                        card.Size = oldCardSize
                        card.LayoutOrder = targetOrder
                        for _, entry in ipairs(zValues) do
                            if entry.Object and entry.Object.Parent then entry.Object.ZIndex = entry.Z end
                        end
                        placeholder:Destroy()
                        overlay:Destroy()

                        -- Normalize and save the order so new launches preserve it.
                        local reordered = {}
                        for _, sibling in ipairs(originalParent:GetChildren()) do
                            if sibling:IsA("Frame") and sibling.Name == "SiriusSectionCard" then
                                table.insert(reordered, sibling)
                            end
                        end
                        table.sort(reordered, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
                        local saved = {}
                        for orderIndex, sibling in ipairs(reordered) do
                            sibling.LayoutOrder = orderIndex * 100
                            saved[sibling:GetAttribute("SiriusSectionName") or tostring(orderIndex)] = orderIndex * 100
                        end
                        Config.SectionOrder[sectionOrderKey] = saved
                        SaveConfig()
                    end)
                    if not success then
                        warn("[SiriusLoader Section Reorder] " .. tostring(err))
                        pcall(function()
                            if card and card.Parent ~= originalParent then
                                card.Parent = originalParent
                                card.AnchorPoint = oldCardAnchor
                                card.Position = oldCardPosition
                                card.Size = oldCardSize
                                card.LayoutOrder = oldOrder
                            elseif card and card.Parent == originalParent then
                                card.AnchorPoint = oldCardAnchor
                                card.Position = oldCardPosition
                                card.Size = oldCardSize
                                card.LayoutOrder = oldOrder
                            end
                            if target and target.Parent then target.LayoutOrder = targetOrder end
                            for _, entry in ipairs(zValues) do
                                if entry.Object and entry.Object.Parent then entry.Object.ZIndex = entry.Z end
                            end
                            if placeholder and placeholder.Parent then placeholder:Destroy() end
                            if overlay and overlay.Parent then overlay:Destroy() end
                        end)
                    end
                    sectionMoveBusy = false
                end)
            end
            local function styleMoveButton(button)
                Round(button, 7)
                local hovered = false
                button.MouseEnter:Connect(function()
                    hovered = true
                    Tween(button, 0.14, {BackgroundColor3 = Theme.ElementHover, BackgroundTransparency = 0}, Enum.EasingStyle.Quad)
                    Tween(button, 0.14, {TextColor3 = Theme.Accent}, Enum.EasingStyle.Quad)
                end)
                button.MouseLeave:Connect(function()
                    hovered = false
                    Tween(button, 0.14, {BackgroundColor3 = Theme.Top, BackgroundTransparency = 0.18}, Enum.EasingStyle.Quad)
                    Tween(button, 0.14, {TextColor3 = Theme.SubText}, Enum.EasingStyle.Quad)
                end)
                button.MouseButton1Down:Connect(function()
                    Tween(button, 0.08, {Size = UDim2.fromOffset(25, 25)}, Enum.EasingStyle.Quad)
                end)
                button.MouseButton1Up:Connect(function()
                    Tween(button, 0.12, {Size = UDim2.fromOffset(28, 28)}, Enum.EasingStyle.Back)
                end)
            end
            local moveUp = New("TextButton", {
                BackgroundColor3 = Theme.Top, BackgroundTransparency = 0.18,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -72, 0.5, 0), Size = UDim2.fromOffset(28, 28),
                Text = "↑", Font = Enum.Font.GothamBold, TextSize = 16,
                TextColor3 = Theme.SubText, AutoButtonColor = false, ZIndex = 3,
            }, header)
            styleMoveButton(moveUp)
            moveUp.MouseButton1Click:Connect(function() moveSection(-1) end)
            local moveDown = New("TextButton", {
                BackgroundColor3 = Theme.Top, BackgroundTransparency = 0.18,
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -39, 0.5, 0), Size = UDim2.fromOffset(28, 28),
                Text = "↓", Font = Enum.Font.GothamBold, TextSize = 16,
                TextColor3 = Theme.SubText, AutoButtonColor = false, ZIndex = 3,
            }, header)
            styleMoveButton(moveDown)
            moveDown.MouseButton1Click:Connect(function() moveSection(1) end)
            local arrow = New("TextLabel", {
                BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -2, 0.5, 0), Size = UDim2.new(0, 20, 0, 24),
                Font = Enum.Font.GothamBold, Text = "v", TextColor3 = Theme.SubText,
                TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center,
            }, header)
            BindBg(arrow, "TextColor3", THEMES.dark.SubText, THEMES.light.SubText)
            local content = New("Frame", {
                BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2,
                ClipsDescendants = true,
            }, card)
            local contentLayout = New("UIListLayout", {
                Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
            }, content)

            local collapseState = {Collapsed = false, Generation = 0, Tween = nil}
            local function setCollapsed(wantCollapsed, animate)
                collapseState.Collapsed = wantCollapsed == true
                collapseState.Generation += 1
                local generation = collapseState.Generation
                if collapseState.Tween then
                    pcall(function() collapseState.Tween:Cancel() end)
                    collapseState.Tween = nil
                end
                arrow.Text = collapseState.Collapsed and ">" or "v"

                -- Во время поиска раскрываем совпадения, но сохраняем исходное состояние секции.
                if SearchBox.Text ~= "" then
                    content.Visible = true
                    content.AutomaticSize = Enum.AutomaticSize.Y
                    content.Size = UDim2.new(1, 0, 0, 0)
                    return
                end

                if collapseState.Collapsed then
                    local currentHeight = math.max(content.AbsoluteSize.Y, contentLayout.AbsoluteContentSize.Y)
                    content.AutomaticSize = Enum.AutomaticSize.None
                    content.Size = UDim2.new(1, 0, 0, currentHeight)
                    content.Visible = true
                    if animate and currentHeight > 0 then
                        collapseState.Tween = Tween(content, 0.22, {
                            Size = UDim2.new(1, 0, 0, 0),
                        }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
                        task.delay(0.24, function()
                            if collapseState.Generation == generation and collapseState.Collapsed and content.Parent then
                                content.Visible = false
                                content.Size = UDim2.new(1, 0, 0, 0)
                            end
                        end)
                    else
                        content.Visible = false
                        content.Size = UDim2.new(1, 0, 0, 0)
                    end
                else
                    content.Visible = true
                    if not animate then
                        content.AutomaticSize = Enum.AutomaticSize.Y
                        content.Size = UDim2.new(1, 0, 0, 0)
                        return
                    end
                    -- Сначала даём UIListLayout пересчитать детей, затем анимируем высоту.
                    content.AutomaticSize = Enum.AutomaticSize.Y
                    content.Size = UDim2.new(1, 0, 0, 0)
                    task.defer(function()
                        RunService.Heartbeat:Wait()
                        if collapseState.Generation ~= generation or collapseState.Collapsed or not content.Parent then return end
                        local targetHeight = math.max(content.AbsoluteSize.Y, contentLayout.AbsoluteContentSize.Y)
                        content.AutomaticSize = Enum.AutomaticSize.None
                        content.Size = UDim2.new(1, 0, 0, 0)
                        collapseState.Tween = Tween(content, 0.26, {
                            Size = UDim2.new(1, 0, 0, targetHeight),
                        }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                        task.delay(0.28, function()
                            if collapseState.Generation == generation and not collapseState.Collapsed and content.Parent then
                                content.AutomaticSize = Enum.AutomaticSize.Y
                                content.Size = UDim2.new(1, 0, 0, 0)
                            end
                        end)
                    end)
                end
            end

            header.MouseButton1Click:Connect(function()
                setCollapsed(not collapseState.Collapsed, true)
            end)
            currentSectionContainer = content
            currentSectionCard = card
            register(card, text, true, content, collapseState)
            return header
        end

        currentSectionContainer = page
        currentSectionCard = nil
        local l = New("TextLabel", {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), Font = Enum.Font.GothamBold,
            Text = string.upper(text), TextColor3 = Theme.Accent:Lerp(Theme.Text, 0.12), TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(),
        }, page)
        BindAccent(l, "TextColor3")
        register(l, text, true)
        return l
    end

    function tab:SetSection(text)
        if not dashboardMode then return false end
        local wanted = string.lower(tostring(text or ""))
        for _, item in ipairs(tab.Items) do
            if item.IsSection and string.lower(tostring(item.Name or "")) == wanted then
                currentSectionCard = item.Frame
                currentSectionContainer = item.Content or item.Frame
                currentSectionName = item.Name
                return true
            end
        end
        return false
    end

    function tab:Label(text)
        local l = New("TextLabel", {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            Font = Enum.Font.Gotham, Text = tostring(text or ""), TextColor3 = Theme.SubText,
            TextSize = isMobile and 12 or 11, TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center, LayoutOrder = nextOrder(), TextWrapped = true,
        }, currentSectionContainer)
        register(l, text)
        return l
    end

    function tab:Button(text, callback, nobind)
        local textService = game:GetService("TextService")
        local rawButtonText = tostring(text or "")
        local buttonChars = #rawButtonText
        pcall(function() buttonChars = utf8.len(rawButtonText) or buttonChars end)
        local charsPerLine = dashboardMode and (isMobile and 25 or 25) or 36
        local buttonLines = math.clamp(math.ceil(buttonChars / charsPerLine), 1, 3)
        local baseButtonHeight = isMobile and 46 or (dashboardMode and 40 or 42)
        local buttonHeight = math.max(baseButtonHeight, 16 + buttonLines * (isMobile and 17 or 16))
        local b = New("TextButton", {
            BackgroundColor3 = dashboardMode and Theme.ElementHover or Theme.Element,
            BackgroundTransparency = dashboardMode and 0 or 0.10,
            BorderSizePixel = 0, AutoButtonColor = false,
            Size = UDim2.new(1, 0, 0, buttonHeight),
            Font = Enum.Font.GothamMedium, Text = "",
            TextTransparency = 1, -- the child label is the only visible text layer
            TextStrokeTransparency = 1, -- hide the stroke of the transparent backing text
            TextColor3 = Theme.Text, TextSize = isMobile and 13 or 12,
            TextWrapped = true, TextTruncate = Enum.TextTruncate.None,
            TextXAlignment = Enum.TextXAlignment.Center,
            LayoutOrder = nextOrder(),
        }, currentSectionContainer)
        local leftTextInset = 12
        local rightTextInset = nobind and 12 or 64
        local buttonTextLabel = New("TextLabel", {
            Name = "SiriusButtonText",
            BackgroundTransparency = 1,
            Position = UDim2.new(0, leftTextInset, 0, 3),
            Size = UDim2.new(1, -(leftTextInset + rightTextInset), 1, -6),
            Font = Enum.Font.GothamMedium,
            Text = rawButtonText,
            TextColor3 = Theme.Text,
            TextStrokeTransparency = 1,
            TextSize = isMobile and 13 or 12,
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.None,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center,
            Active = false,
            Selectable = false,
        }, b)
        BindBg(buttonTextLabel, "TextColor3", THEMES.dark.Text, THEMES.light.Text)
        b:GetPropertyChangedSignal("Text"):Connect(function()
            local nextText = b.Text
            if nextText == "" then return end
            if buttonTextLabel and buttonTextLabel.Parent then
                rawButtonText = nextText
                buttonTextLabel.Text = nextText
            end
            -- Never leave text on the full-width backing button: some UI paths
            -- reset TextTransparency and make a second, offset caption visible.
            b.Text = ""
        end)
        b:SetAttribute("SiriusTextLeftReserve", leftTextInset)
        b:SetAttribute("SiriusTextRightReserve", rightTextInset)
        local measuredButtonWidth = -1
        local function refreshButtonHeight(force)
            if not b or not b.Parent then return end
            local width = b.AbsoluteSize.X
            if width < 20 or (not force and math.abs(width - measuredButtonWidth) < 1) then return end
            measuredButtonWidth = width
            local leftReserve = tonumber(b:GetAttribute("SiriusTextLeftReserve")) or 12
            local rightReserve = tonumber(b:GetAttribute("SiriusTextRightReserve")) or 60
            local available = math.max(48, width - leftReserve - rightReserve)
            local ok, bounds = pcall(function()
                return textService:GetTextSize(rawButtonText, b.TextSize, b.Font, Vector2.new(available, 1000))
            end)
            if ok and bounds then
                local minHeight = isMobile and 46 or (dashboardMode and 40 or 42)
                local wanted = math.clamp(math.ceil(bounds.Y) + 14, minHeight, 180)
                if math.abs(b.Size.Y.Offset - wanted) > 1 then
                    b.Size = UDim2.new(1, 0, 0, wanted)
                end
            end
        end
        b:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshButtonHeight)
        ButtonHeightRefreshers[b] = refreshButtonHeight
        task.defer(refreshButtonHeight)
        Round(b, 11)
        local buttonStroke = New("UIStroke", {
            Color = dashboardMode and Theme.Accent or Theme.ElementHover,
            Transparency = dashboardMode and 0.91 or 0.62,
            Thickness = 1,
        }, b)
        local buttonScale = New("UIScale", {Scale = 1}, b)

        local hovered = false
        local clicking = false  -- флаг: анимация клика ещё идёт
        local buttonColorTween, buttonStrokeTween, buttonScaleTween
        local function cancelTween(current)
            if current then pcall(function() current:Cancel() end) end
        end

        -- Cancel the previous transition before starting another one. Rapid mouse
        -- enter/leave events used to leave competing tweens on the same properties.
        local function refreshColor(instant)
            if not b or not b.Parent then return end
            local idleButtonColor = dashboardMode and Theme.ElementHover or Theme.Element
            local hoverButtonColor = dashboardMode and Theme.ElementHover:Lerp(Theme.Accent, 0.12) or Theme.ElementHover
            local target = clicking and (dashboardMode and Theme.Accent or Theme.Background:Lerp(Theme.Accent, 0.34))
                or hovered and hoverButtonColor
                or idleButtonColor
            local targetTransparency = clicking and 0.02 or hovered and (dashboardMode and 0 or 0.035)
                or (dashboardMode and 0 or 0.10)
            cancelTween(buttonColorTween)
            cancelTween(buttonStrokeTween)
            cancelTween(buttonScaleTween)
            buttonColorTween, buttonStrokeTween, buttonScaleTween = nil, nil, nil
            if instant then
                b.BackgroundColor3 = target
                b.BackgroundTransparency = targetTransparency
                -- Keep button text visually stable on hover; only the surface changes.
                buttonTextLabel.TextColor3 = Theme.Text
                buttonStroke.Color = clicking and Theme.Accent or Theme.ElementHover
                buttonStroke.Transparency = clicking and 0.22 or hovered and 0.48 or (dashboardMode and 0.91 or 0.62)
                buttonScale.Scale = clicking and 0.985 or 1
            else
                buttonColorTween = Tween(b, 0.18, {
                    BackgroundColor3 = target,
                    BackgroundTransparency = targetTransparency,
                }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                buttonStrokeTween = Tween(buttonStroke, 0.18, {
                    Color = clicking and Theme.Accent or Theme.ElementHover,
                    Transparency = clicking and 0.22 or hovered and 0.48 or (dashboardMode and 0.91 or 0.62),
                }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
                buttonScaleTween = Tween(buttonScale, 0.16, {
                    Scale = clicking and 0.985 or 1,
                }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            end
        end

        b.MouseEnter:Connect(function()
            hovered = true
            refreshColor()
        end)
        b.MouseLeave:Connect(function()
            hovered = false
            refreshColor()
        end)

        local function run()
            if type(callback) ~= "function" then
                local message = "Button '" .. tostring(text) .. "' has no callback (nil)"
                warn("[SiriusLoader Callback Guard] " .. message)
                Notify("Ошибка обработчика", message, 5, true)
                return false
            end
            task.spawn(function()
                local function traceback(problem)
                    local message = tostring(problem)
                    if type(debug) == "table" and type(debug.traceback) == "function" then
                        local traceOk, trace = pcall(debug.traceback, message, 2)
                        if traceOk then return tostring(trace) end
                    end
                    return message
                end
                local ok, err = xpcall(callback, traceback)
                if not ok then
                    warn("[SiriusLoader Button] " .. tostring(text) .. " -> " .. tostring(err))
                    Notify("Ошибка", tostring(text) .. ": " .. tostring(err):sub(1, 120), 5, true)
                end
            end)
            return true
        end

        b.MouseButton1Click:Connect(function()
            clicking = true
            refreshColor()
            task.delay(0.18, function()
                clicking = false
                refreshColor()
            end)
            run()
        end)

        if not nobind then
            AttachBind(b, name .. "/" .. text, run, UDim2.new(1, -6, 0.5, 0))
        end
        register(b, text)
        return b
    end

    -- Кнопка, загружающая скрипт по ссылке
    function tab:Script(text, url)
        local function runScriptAction()
            if type(url) == "function" then
                if text == "FlingTrap" then Notify("FlingTrap", "Загрузка защиты...", 1.5, true) end
                local child = CreateChildScript(text)
                child:Spawn(function()
                    local ok, result = pcall(wrapEnv(url, child))
                    if not ok then
                        local message = tostring(result)
                        task.defer(function()
                            CleanupChild(child)
                            Notify("Ошибка скрипта", text .. ": " .. message:sub(1, 150), 5, true)
                        end)
                        return
                    end
                    if type(result) == "function" then child:AddCleanup(result)
                    elseif type(result) == "table" then
                        if type(result.Cleanup) == "function" then child:AddCleanup(function() result:Cleanup() end) end
                        if type(result.Destroy) == "function" then child:AddCleanup(function() result:Destroy() end) end
                    end
                    if text == "FlingTrap" then
                        Notify("FlingTrap загружен", "Защита активна и отслеживает физические импульсы.", 3, true)
                    else
                        Notify("Готово", text .. " запущен как дочерний скрипт", 2)
                    end
                end)
            elseif type(url) == "string" and url ~= "" then
                RunUrl(text, url)
            else
                error("Для этой кнопки не задан URL или функция", 0)
            end
        end
        local b = tab:Button(text, runScriptAction)
        local id = name .. "/SCRIPT/" .. text
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.TextYAlignment = Enum.TextYAlignment.Center
        b.TextTruncate = Enum.TextTruncate.None
        b.TextWrapped = true
        -- The visible text is a child label; configure that label instead of
        -- only changing the hidden TextButton's own (transparent) text.
        b.TextTransparency = 1
        b.TextStrokeTransparency = 1
        local scriptLabel = b:FindFirstChild("SiriusButtonText")
        if scriptLabel and scriptLabel:IsA("TextLabel") then
            scriptLabel.TextXAlignment = Enum.TextXAlignment.Left
            scriptLabel.TextYAlignment = Enum.TextYAlignment.Center
            scriptLabel.TextStrokeTransparency = 1
            scriptLabel.Position = UDim2.new(0, 14, 0, 3)
            scriptLabel.Size = UDim2.new(1, -112, 1, -6)
        end
        b:SetAttribute("SiriusTextLeftReserve", 14)
        b:SetAttribute("SiriusTextRightReserve", 98)
        local refreshScriptButton = ButtonHeightRefreshers[b]
        if refreshScriptButton then refreshScriptButton(true) end
        local controls = New("Frame", {
            Name = "SiriusScriptControls",
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(72, 24),
            ClipsDescendants = false,
            ZIndex = 10,
        }, b)
        local bindChip = b:FindFirstChild("SiriusBindChip")
        if bindChip and bindChip:IsA("TextButton") then
            bindChip.Parent = controls
            bindChip.AnchorPoint = Vector2.new(0, 0.5)
            bindChip.Size = UDim2.fromOffset(40, 20)
            bindChip.Position = UDim2.new(0, 28, 0.5, 0)
            bindChip.ZIndex = 12
        end
        local pin = New("TextButton", {
            Name = "SiriusScriptPin",
            BackgroundColor3 = Color3.fromRGB(35, 40, 52), BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.new(0, 20, 0, 20), Text = PinnedWidgets[id] and "★" or "☆",
            TextColor3 = Theme.Accent, Font = Enum.Font.GothamBold, TextSize = 13, ZIndex = 12,
            TextStrokeTransparency = 1,
        }, controls)
        Round(pin, 6)
        pin.MouseButton1Click:Connect(function()
            if PinnedWidgets[id] then
                PinnedWidgets[id] = nil
                pin.Text = "☆"
            else
                EnsurePinnedPanel()
                PinnedWidgets[id] = {
                    Name = text,
                    Run = runScriptAction,
                    PinButton = pin,
                }
                pin.Text = "★"
            end
            RefreshPinnedPanel()
        end)
        return b
    end

    function tab:Input(text, placeholder, callback)
        local f = New("Frame", {
            BackgroundColor3 = Theme.Element,
            BackgroundTransparency = dashboardMode and 1 or 0.12,
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, isMobile and 68 or (dashboardMode and 38 or 40)), LayoutOrder = nextOrder(),
        }, currentSectionContainer)
        Round(f, 10)
        New("UIStroke", {
            Color = dashboardMode and Theme.Accent or Theme.ElementHover,
            Transparency = dashboardMode and 0.78 or 0.58,
            Thickness = 1,
        }, f)
        New("TextLabel", {
            BackgroundTransparency = 1,
            Position = isMobile and UDim2.new(0, 12, 0, 4) or UDim2.new(0, 12, 0, 0),
            Size = isMobile and UDim2.new(1, -24, 0, 26) or UDim2.new(0.4, -12, 1, 0),
            Font = Enum.Font.GothamMedium, Text = mobileDisplayText(text, 15), TextColor3 = Theme.Text, TextSize = isMobile and 13 or 12,
            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = true,
        }, f)
        local box = New("TextBox", {
            BackgroundColor3 = dashboardMode and Color3.fromRGB(28, 30, 37) or Theme.Background:Lerp(Theme.Element, 0.55),
            BorderSizePixel = 0,
            AnchorPoint = isMobile and Vector2.new(0, 1) or Vector2.new(1, 0.5),
            Position = isMobile and UDim2.new(0, 12, 1, -6) or UDim2.new(1, -6, 0.5, 0),
            Size = isMobile and UDim2.new(1, -24, 0, 32) or UDim2.new(0.6, -12, 0, 22),
            Font = Enum.Font.Gotham, PlaceholderText = placeholder or "", PlaceholderColor3 = Theme.SubText,
            Text = "", TextColor3 = Theme.Text, TextSize = isMobile and 13 or 11, ClearTextOnFocus = false, ClipsDescendants = true,
        }, f)
        Round(box, 5)
        box.FocusLost:Connect(function() pcall(callback, box.Text) end)
        register(f, text)
        return box
    end

    function tab:CodeBox(placeholder, height)
        height = math.clamp(math.floor(tonumber(height) or 150), 80, 600)
        local f = New("ScrollingFrame", {
            BackgroundColor3 = dashboardMode and Color3.fromRGB(16, 16, 22) or Theme.Background:Lerp(Theme.Element, 0.35),
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, height),
            LayoutOrder = nextOrder(), ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent,
            AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
            ScrollingDirection = Enum.ScrollingDirection.Y,
        }, currentSectionContainer)
        Round(f, 6)
        local box = New("TextBox", {
            BackgroundTransparency = 1, Position = UDim2.new(0, 6, 0, 2), Size = UDim2.new(1, -14, 0, height - 4),
            AutomaticSize = Enum.AutomaticSize.Y, MultiLine = true, ClearTextOnFocus = false, TextEditable = true,
            Font = Enum.Font.Code, TextSize = 12, TextColor3 = Color3.fromRGB(220, 220, 230),
            PlaceholderText = placeholder or "", PlaceholderColor3 = Theme.SubText, Text = "",
            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
        }, f)
        register(f, "Код")
        return box
    end

    function tab:Toggle(text, default, callback, noBind)
        local state = default and true or false
        local toggleChars = #tostring(text or "")
        pcall(function() toggleChars = utf8.len(tostring(text or "")) or toggleChars end)
        local toggleCharsPerLine = dashboardMode
            and (isMobile and 16 or (dashboardTwoColumns and (noBind and 40 or 24) or (noBind and 54 or 42)))
            or (isMobile and 18 or (noBind and 46 or 30))
        local toggleLines = math.clamp(math.ceil(toggleChars / toggleCharsPerLine), 1, 3)
        local toggleBaseHeight = isMobile and 48 or (dashboardMode and 40 or 42)
        local toggleHeight = math.max(toggleBaseHeight, 14 + toggleLines * 16)
        local f = New("TextButton", {
            BackgroundColor3 = dashboardMode and Theme.ElementHover or Theme.Element,
            BackgroundTransparency = dashboardMode and 0 or 0.12,
            BorderSizePixel = 0, AutoButtonColor = false, Text = "",
            Size = UDim2.new(1, 0, 0, toggleHeight), LayoutOrder = nextOrder(),
        }, currentSectionContainer)
        Round(f, 10)
        local toggleStroke = New("UIStroke", {
            Color = dashboardMode and Theme.Accent or Theme.ElementHover,
            Transparency = dashboardMode and 0.93 or 0.58,
            Thickness = 1,
        }, f)
        New("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 12, 0, 3),
            Size = isMobile and UDim2.new(1, -106, 1, -6)
                or UDim2.new(1, noBind and -92 or -198, 1, -6),
            Font = Enum.Font.GothamMedium, Text = text,
            TextColor3 = Theme.Text, TextSize = isMobile and 11 or 11,
            TextWrapped = true, TextTruncate = Enum.TextTruncate.None,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
        }, f)
        local sw = New("Frame", {
            BackgroundColor3 = dashboardMode and Color3.fromRGB(60, 60, 75) or Color3.fromRGB(66, 72, 86),
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
            Size = isMobile and UDim2.new(0, 44, 0, 26)
                or (dashboardMode and UDim2.new(0, 38, 0, 20) or UDim2.new(0, 40, 0, 22)),
        }, f)
        Round(sw, 10)
        local knobY = isMobile and -9 or -8
        local knob = New("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
            Position = UDim2.new(0, isMobile and 3 or (dashboardMode and 2 or 3), 0.5, knobY),
            Size = UDim2.new(0, isMobile and 18 or 16, 0, isMobile and 18 or 16),
        }, sw)
        Round(knob, 8)

        local obj = {Kind = "toggle"}
        local function render(animate)
            local t = animate and 0.24 or 0
            Tween(sw, t, {
                BackgroundColor3 = state and Theme.Accent
                    or (dashboardMode and Color3.fromRGB(60, 60, 75) or Color3.fromRGB(66, 72, 86)),
            }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            Tween(knob, t, {
                Position = state and UDim2.new(1, isMobile and -21 or (dashboardMode and -18 or -19), 0.5, knobY)
                    or UDim2.new(0, isMobile and 3 or (dashboardMode and 2 or 3), 0.5, knobY),
            }, dashboardMode and Enum.EasingStyle.Quad or Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        end
        obj.Render = function() render(false) end

        function obj:Set(v, silent)
            state = v and true or false
            render(true)
            if RefreshPinnedPanel then RefreshPinnedPanel() end
            if not silent then
                task.spawn(function()
                    local ok, err = pcall(callback, state)
                    if not ok then warn("[ScriptHub Toggle Error]: " .. text .. " -> " .. tostring(err)) end
                end)
            end
        end
        function obj:Get() return state end

        local tHovered = false
        local toggleColorTween, toggleStrokeTween
        local function refreshToggleColor()
            if not f or not f.Parent then return end
            if toggleColorTween then pcall(function() toggleColorTween:Cancel() end) end
            if toggleStrokeTween then pcall(function() toggleStrokeTween:Cancel() end) end
            local idleToggleColor = dashboardMode and Theme.ElementHover or Theme.Element
            local hoverToggleColor = dashboardMode and Theme.ElementHover:Lerp(Theme.Accent, 0.12) or Theme.ElementHover
            toggleColorTween = Tween(f, 0.18, {
                BackgroundColor3 = tHovered and hoverToggleColor or idleToggleColor,
                BackgroundTransparency = dashboardMode and 0 or (tHovered and 0.035 or 0.10),
            }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            toggleStrokeTween = Tween(toggleStroke, 0.18, {
                Color = tHovered and Theme.Accent or Theme.ElementHover,
                Transparency = tHovered and 0.30 or (dashboardMode and 0.78 or 0.62),
            }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        end
        table.insert(ToggleThemeRefreshers, function()
            if not f or not f.Parent then return false end
            refreshToggleColor()
            return true
        end)
        f.MouseEnter:Connect(function() tHovered = true  refreshToggleColor() end)
        f.MouseLeave:Connect(function() tHovered = false refreshToggleColor() end)
        f.MouseButton1Click:Connect(function()
            if obj.BindMode == "Always" then
                Notify(text, "Режим Always закрепляет функцию. Сначала смени режим бинда.", 2)
                return
            end
            obj:Set(not state)
        end)

        AttachBind(f, name .. "/" .. text, function()
            obj:Set(not state)
            Notify(text, state and "ВКЛ" or "ВЫКЛ", 1.2)
        end, UDim2.new(1, -58, 0.5, 0), obj, text, noBind == true)

        render(false)
        if state then task.spawn(function() pcall(callback, state) end) end
        table.insert(Toggles, obj)
        register(f, text)
        -- Регистрируем в реестре конфигов
        local regKey = name .. "/" .. text
        WidgetRegistry[regKey] = obj
        return obj
    end

    function tab:Slider(text, min, max, default, callback, decimals)
        -- Защита от nil/строк в конфиге и аргументах слайдера.
        min = tonumber(min) or 0
        max = tonumber(max) or min
        if max < min then min, max = max, min end
        default = tonumber(default)
        if default == nil then default = min end
        default = math.clamp(default, min, max)
        decimals = tonumber(decimals)
        if decimals ~= nil then decimals = math.clamp(math.floor(decimals), 0, 6) end
        if decimals == nil then
            -- Автоматически сохраняем точность дробных диапазонов (например, 0.1–2 с default 0.25).
            local function decimalPlaces(n)
                local str = string.format("%.8f", math.abs(n))
                str = str:gsub("0+$", ""):gsub("%.$", "")
                local dot = str:find("%.")
                return dot and (#str - dot) or 0
            end
            decimals = math.max(decimalPlaces(min), decimalPlaces(max), decimalPlaces(default))
            decimals = math.min(decimals, 4)
        end
        local value = default
        local f = New("Frame", {
            BackgroundColor3 = Theme.Element, BackgroundTransparency = dashboardMode and 1 or 0.12,
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, isMobile and 80 or (dashboardMode and 62 or 66)), LayoutOrder = nextOrder(),
        }, currentSectionContainer)
        Round(f, 11)
        New("UIStroke", {
            Color = dashboardMode and Theme.Accent or Theme.ElementHover,
            Transparency = dashboardMode and 0.93 or 0.58,
            Thickness = 1,
        }, f)
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 3), Size = UDim2.new(1, -104, 0, 28),
            Font = Enum.Font.GothamMedium, Text = mobileDisplayText(text, 18), TextColor3 = Theme.Text, TextSize = isMobile and 12 or 12,
            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
            TextWrapped = true, TextTruncate = Enum.TextTruncate.None,
        }, f)
        local valLabel = New("TextBox", {
            Name = "NumericValueInput",
            BackgroundColor3 = Theme.Top, BackgroundTransparency = 0.12,
            Position = UDim2.new(1, -78, 0, 4), Size = UDim2.new(0, 66, 0, 22),
            Font = Enum.Font.GothamBold, TextColor3 = Theme.SubText,
            TextSize = isMobile and 12 or 11, TextXAlignment = Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center, ClearTextOnFocus = false,
            PlaceholderText = "число", TextEditable = true, Active = true,
            Selectable = true, ZIndex = 4,
        }, f)
        Round(valLa…162152 tokens truncated…hunderConn then thunderConn:Disconnect() thunderConn = nil end
    if not on then return end
    thunderConn = RunService.Heartbeat:Connect(function()
        if math.random() > 0.012 then return end
        local flash = New("ColorCorrectionEffect", {Brightness = 0.5, Contrast = 0.2, Saturation = -0.3}, Lighting)
        local snd = New("Sound", {SoundId = "rbxassetid://1369158802", Volume = 0.6, RollOffMaxDistance = 9999}, workspace.CurrentCamera)
        snd:Play()
        task.spawn(function()
            task.wait(0.07) flash.Brightness = 0
            task.wait(0.05) flash.Brightness = 0.3
            task.wait(0.06) flash:Destroy()
            task.wait(1.2) snd:Destroy()
        end)
    end)
end)
OnUnload(function() if thunderConn then thunderConn:Disconnect() end end)

UI_TABS.World:Section("Визуал: цвет мира")
local colorConn, colorSaved, worldHue2 = nil, {}, 0
UI_TABS.World:Toggle("Rainbow мир (цикличная перекраска)", false, function(on)
    if colorConn then colorConn:Disconnect() colorConn = nil end
    for part, col in pairs(colorSaved) do if part and part.Parent then part.Color = col end end
    colorSaved = {}
    if not on then return end
    local n = 0
    for _, o in ipairs(workspace:GetDescendants()) do
        local m = o:FindFirstAncestorOfClass("Model")
        if o:IsA("BasePart") and not (m and m:FindFirstChildOfClass("Humanoid")) then
            colorSaved[o] = o.Color
        end
        n += 1
        if n % 500 == 0 then task.wait() end
    end
    colorConn = RunService.Heartbeat:Connect(function(dt)
        worldHue2 = (worldHue2 + dt * 0.06) % 1
        for part in pairs(colorSaved) do
            if part and part.Parent then
                part.Color = Color3.fromHSV(worldHue2, 0.7, 0.9)
            end
        end
    end)
end)
OnUnload(function()
    if colorConn then colorConn:Disconnect() end
    for part, col in pairs(colorSaved) do if part and part.Parent then part.Color = col end end
end)

UI_TABS.World:Button("Случайные цвета всем объектам", function()
    local n = 0
    for _, o in ipairs(workspace:GetDescendants()) do
        local m = o:FindFirstAncestorOfClass("Model")
        if o:IsA("BasePart") and not (m and m:FindFirstChildOfClass("Humanoid")) then
            if colorSaved[o] == nil then colorSaved[o] = o.Color end
            o.Color = Color3.fromHSV(math.random(), 0.8, 0.9)
            n += 1
        end
    end
    Notify("Мир", "Перекрашено: " .. n, 2)
end)

UI_TABS.World:Button("Вернуть цвета мира", function()
    if colorConn then colorConn:Disconnect() colorConn = nil end
    for part, col in pairs(colorSaved) do
        if part and part.Parent then part.Color = col end
    end
    colorSaved = {}
    Notify("Мир", "Исходные цвета восстановлены", 2)
end)

UI_TABS.World:Section("Визуал: материалы")
local matSaved2 = {}
local matList2 = {Enum.Material.Neon, Enum.Material.ForceField, Enum.Material.Glass, Enum.Material.Ice}
local matNames2 = {"Neon", "ForceField", "Glass", "Ice"}
local matIdx2 = 1
local matBtn2
matBtn2 = UI_TABS.World:Button("Материал: Neon (нажми для смены)", function()
    matIdx2 = matIdx2 % #matNames2 + 1
    matBtn2.Text = "Материал: " .. matNames2[matIdx2] .. " (нажми для смены)"
    for part in pairs(matSaved2) do
        if part and part.Parent then part.Material = matList2[matIdx2] end
    end
end, true)
UI_TABS.World:Button("Применить материал к миру", function()
    local n = 0
    for _, o in ipairs(workspace:GetDescendants()) do
        local m = o:FindFirstAncestorOfClass("Model")
        if o:IsA("BasePart") and not (m and m:FindFirstChildOfClass("Humanoid")) then
            if not matSaved2[o] then matSaved2[o] = o.Material end
            o.Material = matList2[matIdx2]
            n += 1
        end
        if n % 300 == 0 then task.wait() end
    end
    Notify("Материал", matNames2[matIdx2] .. " применён к " .. n, 2)
end)
UI_TABS.World:Button("Вернуть материалы мира", function()
    for part, mat in pairs(matSaved2) do
        if part and part.Parent then part.Material = mat end
    end
    matSaved2 = {}
    Notify("Материал", "Восстановлено", 2)
end)
OnUnload(function()
    for part, mat in pairs(matSaved2) do if part and part.Parent then part.Material = mat end end
end)

end)()
-- ==================== CLIENT MODULE: 50 ФУНКЦИЙ ====================
;(function()

UI_TABS.Client:Section("Камера и обзор")

-- 1. Зафиксировать камеру на месте
local camLock = {on=false, cf=nil, conn=nil}
UI_TABS.Client:Toggle("1. Заморозить камеру", false, function(on)
    if camLock.conn then camLock.conn:Disconnect() camLock.conn = nil end
    local cam = workspace.CurrentCamera
    if on then
        camLock.cf = cam.CFrame
        cam.CameraType = Enum.CameraType.Scriptable
        camLock.conn = RunService.RenderStepped:Connect(function()
            cam.CFrame = camLock.cf
        end)
    else
        cam.CameraType = Enum.CameraType.Custom
        local h = GetHum() if h then cam.CameraSubject = h end
    end
end)
OnUnload(function()
    if camLock.conn then camLock.conn:Disconnect() end
    workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end)

-- 2. Плавный зум на цель (кинематика)
local cinemaConn
UI_TABS.Client:Toggle("2. Кино-зум на ближайшего", false, function(on)
    if cinemaConn then cinemaConn:Disconnect() cinemaConn = nil end
    local cam = workspace.CurrentCamera
    if not on then cam.CameraType = Enum.CameraType.Custom return end
    cam.CameraType = Enum.CameraType.Scriptable
    cinemaConn = RunService.RenderStepped:Connect(function(dt)
        local t, _, _ = nearestEnemy(math.huge, false)
        local tr = t and t.Character and t.Character:FindFirstChild("HumanoidRootPart")
        local r = GetRoot()
        if not (tr and r) then return end
        local mid = (r.Position + tr.Position) / 2 + Vector3.new(0, 5, 0)
        local dist = (r.Position - tr.Position).Magnitude * 0.8
        local lookCf = CFrame.new(mid + Vector3.new(0, 0, dist), mid)
        cam.CFrame = cam.CFrame:Lerp(lookCf, dt * 3)
    end)
end)
OnUnload(function()
    if cinemaConn then cinemaConn:Disconnect() end
    workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end)

-- 3. Тряска камеры
local shakeConn
local shakeIntensity = 3
UI_TABS.Client:Toggle("3. Тряска камеры", false, function(on)
    if shakeConn then shakeConn:Disconnect() shakeConn = nil end
    if not on then return end
    shakeConn = RunService.RenderStepped:Connect(function()
        local cam = workspace.CurrentCamera
        local si = shakeIntensity * 0.001
        cam.CFrame = cam.CFrame * CFrame.Angles(
            (math.random()-0.5)*si, (math.random()-0.5)*si, (math.random()-0.5)*si*0.5
        )
    end)
end)
OnUnload(function() if shakeConn then shakeConn:Disconnect() end end)
UI_TABS.Client:Slider("Интенсивность тряски", 1, 30, 3, function(v) shakeIntensity = v end)

-- 4. Наклон камеры (roll)
local rollConn, rollAngle, rollSpeed = nil, 0, 1
UI_TABS.Client:Toggle("4. Вращение камеры (Roll)", false, function(on)
    if rollConn then rollConn:Disconnect() rollConn = nil end
    rollAngle = 0
    if not on then return end
    rollConn = RunService.RenderStepped:Connect(function(dt)
        rollAngle = (rollAngle + dt * rollSpeed) % (math.pi*2)
        workspace.CurrentCamera.CFrame = workspace.CurrentCamera.CFrame * CFrame.Angles(0, 0, rollAngle)
    end)
end)
OnUnload(function() if rollConn then rollConn:Disconnect() end end)
UI_TABS.Client:Slider("Скорость вращения", 0.1, 10, 1, function(v) rollSpeed = v end, 1)

-- 5. Мгновенный снимок FOV
UI_TABS.Client:Button("5. Сохранить FOV и восстановить", function()
    local cam = workspace.CurrentCamera
    if not UI_TABS.Client._savedFOV then
        UI_TABS.Client._savedFOV = cam.FieldOfView
        Notify("Client", "FOV " .. math.floor(cam.FieldOfView) .. " сохранён", 2)
    else
        cam.FieldOfView = UI_TABS.Client._savedFOV
        Notify("Client", "FOV " .. math.floor(UI_TABS.Client._savedFOV) .. " восстановлен", 2)
        UI_TABS.Client._savedFOV = nil
    end
end)

-- 6. Ультра-широкоугольник
UI_TABS.Client:Button("6. Fisheye FOV (180°)", function()
    workspace.CurrentCamera.FieldOfView = 120
    Notify("Client", "FOV 120° — эффект fisheye", 2)
end)

UI_TABS.Client:Section("Управление персонажем")

-- 7. Заморозить персонажа на месте
local freezeConn
UI_TABS.Client:Toggle("7. Заморозить персонажа", false, function(on)
    if freezeConn then freezeConn:Disconnect() freezeConn = nil end
    local r = GetRoot()
    if on and r then
        local frozen = r.CFrame
        r.Anchored = true
        freezeConn = RunService.Heartbeat:Connect(function()
            local rr = GetRoot()
            if rr then rr.CFrame = frozen end
        end)
    else
        local rr = GetRoot()
        if rr then rr.Anchored = false end
    end
end)
OnUnload(function()
    if freezeConn then freezeConn:Disconnect() end
    local r = GetRoot() if r then r.Anchored = false end
end)

-- 8. Сесть (force sit)
UI_TABS.Client:Button("8. Сесть / встать", function()
    local h = GetHum()
    if not h then return end
    h.Sit = not h.Sit
    Notify("Client", h.Sit and "Сел" or "Встал", 1)
end)

-- 9. Прыгнуть мгновенно
UI_TABS.Client:Button("9. Прыгнуть", function()
    local h = GetHum()
    if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

-- 10. Симуляция AFK позы (заморозить + опустить)
local afkPoseConn
UI_TABS.Client:Toggle("10. AFK-поза (стоит неподвижно)", false, function(on)
    if afkPoseConn then afkPoseConn:Disconnect() afkPoseConn = nil end
    local h = GetHum()
    if on and h then
        h.WalkSpeed, h.JumpPower = 0, 0
        afkPoseConn = RunService.Heartbeat:Connect(function()
            local hh = GetHum()
            if hh then hh.WalkSpeed, hh.JumpPower = 0, 0 end
        end)
    else
        if h then h.WalkSpeed, h.JumpPower = 16, 50 end
    end
end)
OnUnload(function()
    if afkPoseConn then afkPoseConn:Disconnect() end
    local h = GetHum() if h then h.WalkSpeed, h.JumpPower = 16, 50 end
end)

-- 11. Авто-разворот за курсором мыши (FPS-стиль)
local mouseAimConn
UI_TABS.Client:Toggle("11. Авто-разворот за мышью", false, function(on)
    if mouseAimConn then mouseAimConn:Disconnect() mouseAimConn = nil end
    if not on then
        local h = GetHum() if h then h.AutoRotate = true end
        return
    end
    local h = GetHum() if h then h.AutoRotate = false end
    mouseAimConn = RunService.Heartbeat:Connect(function()
        local r, cam = GetRoot(), workspace.CurrentCamera
        if not r then return end
        local look = cam.CFrame.LookVector
        r.CFrame = CFrame.new(r.Position, r.Position + Vector3.new(look.X, 0, look.Z))
    end)
end)
OnUnload(function()
    if mouseAimConn then mouseAimConn:Disconnect() end
    local h = GetHum() if h then h.AutoRotate = true end
end)

-- 12. Отключить AutoRotate
UI_TABS.Client:Toggle("12. Отключить авто-поворот персонажа", false, function(on)
    local h = GetHum() if h then h.AutoRotate = not on end
end)

-- 13. Зеркальное управление
local mirrorConn
UI_TABS.Client:Toggle("13. Зеркальное управление (WASD инверт)", false, function(on)
    if mirrorConn then mirrorConn:Disconnect() mirrorConn = nil end
    if not on then return end
    mirrorConn = RunService.Heartbeat:Connect(function()
        local h = GetHum()
        if not h then return end
        local md = h.MoveDirection
        if md.Magnitude > 0.1 then
            local r = GetRoot()
            if r then r.AssemblyLinearVelocity = Vector3.new(-md.X, r.AssemblyLinearVelocity.Y, -md.Z) * 16 end
        end
    end)
end)
OnUnload(function() if mirrorConn then mirrorConn:Disconnect() end end)

-- 14. Спидометр на экране
local speedoConn, speedoGui
UI_TABS.Client:Toggle("14. Спидометр на экране", false, function(on)
    if speedoConn then speedoConn:Disconnect() speedoConn = nil end
    if speedoGui then speedoGui:Destroy() speedoGui = nil end
    if not on then return end
    speedoGui = New("ScreenGui", {Name="SL_Speedo", ResetOnSpawn=false, DisplayOrder=20, IgnoreGuiInset=true}, ScreenGui.Parent or PlayerGui)
    local lbl = New("TextLabel", {
        BackgroundTransparency=0.5, BackgroundColor3=Color3.fromRGB(0,0,0),
        AnchorPoint=Vector2.new(0.5,1), Position=UDim2.new(0.5,0,1,-60),
        Size=UDim2.new(0,180,0,32), Font=Enum.Font.GothamBold, TextSize=14,
        TextColor3=Color3.new(1,1,1), Text="0 studs/s", ZIndex=20,
    }, speedoGui)
    Round(lbl, 6)
    speedoConn = RunService.Heartbeat:Connect(function()
        local r = GetRoot()
        if r then
            local v = r.AssemblyLinearVelocity
            local horiz = Vector3.new(v.X,0,v.Z).Magnitude
            lbl.Text = string.format("%.1f studs/s  |  Y: %+.1f", horiz, v.Y)
        end
    end)
end)
OnUnload(function()
    if speedoConn then speedoConn:Disconnect() end
    if speedoGui then speedoGui:Destroy() end
end)

UI_TABS.Client:Section("Физика и среда")

-- 15. Нулевая гравитация
UI_TABS.Client:Toggle("15. Нулевая гравитация", false, function(on)
    MovementState.zeroGravityEnabled = on
    MovementState.ApplyGravity()
end)

-- 16. Супер-гравитация
UI_TABS.Client:Toggle("16. Супер-гравитация (x4)", false, function(on)
    MovementState.x4GravityEnabled = on
    MovementState.ApplyGravity()
end)

-- 17. Заморозить физику всех объектов (кроме своего)
local physFreezeConn, physFrozen = nil, {}
UI_TABS.Client:Toggle("17. Заморозить физику мира", false, function(on)
    if physFreezeConn then physFreezeConn:Disconnect() physFreezeConn = nil end
    for part, v in pairs(physFrozen) do
        if part and part.Parent then part.Anchored = v end
    end
    physFrozen = {}
    if not on then return end
    local myChar = GetChar()
    for _, o in ipairs(workspace:GetDescendants()) do
        if o:IsA("BasePart") and not o.Anchored and not (myChar and o:IsDescendantOf(myChar)) then
            physFrozen[o] = false
            o.Anchored = true
        end
    end
    Notify("Client", "Физика мира заморожена", 2)
end)
OnUnload(function()
    if physFreezeConn then physFreezeConn:Disconnect() end
    for part, v in pairs(physFrozen) do if part and part.Parent then part.Anchored = v end end
end)

-- 18. Скорость анимаций персонажа (локальный визуальный эффект).
-- Не заменяет AnimationId и не подменяет сами анимации: плавно меняет только скорость треков.
local gameAnimSpeed = 1
local gameAnimTargetSpeed = 1
local gameAnimConnections = {}
local gameAnimCharacterConnection
local gameAnimSpeedConnection

local function ApplyGameAnimationSpeed(character)
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
    if not animator then return end
    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
        pcall(function() track:AdjustSpeed(gameAnimSpeed) end)
    end
end

local function StopGameAnimationSmoothing()
    if gameAnimSpeedConnection then
        gameAnimSpeedConnection:Disconnect()
        gameAnimSpeedConnection = nil
    end
end

local function StartGameAnimationSmoothing()
    if gameAnimSpeedConnection then return end
    if math.abs(gameAnimTargetSpeed - gameAnimSpeed) < 0.005 then
        gameAnimSpeed = gameAnimTargetSpeed
        ApplyGameAnimationSpeed(GetChar())
        return
    end
    gameAnimSpeedConnection = RunService.Heartbeat:Connect(function(dt)
        local smoothDt = math.clamp(tonumber(dt) or (1 / 60), 1 / 240, 1 / 12)
        local alpha = 1 - math.exp(-12 * smoothDt)
        gameAnimSpeed += (gameAnimTargetSpeed - gameAnimSpeed) * alpha
        if math.abs(gameAnimTargetSpeed - gameAnimSpeed) < 0.005 then
            gameAnimSpeed = gameAnimTargetSpeed
            ApplyGameAnimationSpeed(GetChar())
            StopGameAnimationSmoothing()
            return
        end
        ApplyGameAnimationSpeed(GetChar())
    end)
end

local function BindGameAnimationSpeed(character)
    for _, connection in ipairs(gameAnimConnections) do
        if connection then connection:Disconnect() end
    end
    table.clear(gameAnimConnections)
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then humanoid = character:WaitForChild("Humanoid", 5) end
    if not humanoid then return end
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then animator = humanoid:WaitForChild("Animator", 5) end
    if not animator then return end
    ApplyGameAnimationSpeed(character)
    table.insert(gameAnimConnections, animator.AnimationPlayed:Connect(function(track)
        pcall(function() track:AdjustSpeed(gameAnimSpeed) end)
        StartGameAnimationSmoothing()
    end))
end

gameAnimCharacterConnection = LocalPlayer.CharacterAdded:Connect(function(character)
    task.defer(BindGameAnimationSpeed, character)
end)

UI_TABS.Client:Slider("18. Скорость анимаций (0.1x–3x)", 1, 30, 10, function(v)
    gameAnimTargetSpeed = math.clamp(v / 10, 0.1, 3)
    StartGameAnimationSmoothing()
end)

if LocalPlayer.Character then task.defer(BindGameAnimationSpeed, LocalPlayer.Character) end

OnUnload(function()
    if gameAnimCharacterConnection then
        gameAnimCharacterConnection:Disconnect()
        gameAnimCharacterConnection = nil
    end
    StopGameAnimationSmoothing()
    for _, connection in ipairs(gameAnimConnections) do
        if connection then connection:Disconnect() end
    end
    table.clear(gameAnimConnections)
    gameAnimTargetSpeed = 1
    gameAnimSpeed = 1
    ApplyGameAnimationSpeed(GetChar())
end)

-- 19. Анти-фриз клиента (авто-пинг)
local antiFrzConn
UI_TABS.Client:Toggle("19. Анти-фриз (авто-активность)", false, function(on)
    if antiFrzConn then antiFrzConn:Disconnect() antiFrzConn = nil end
    if not on then return end
    antiFrzConn = RunService.Heartbeat:Connect(function()
        -- просто делаем мелкое чтение, не даём клиенту уйти в спячку
        local _ = LocalPlayer.Name
    end)
end)
OnUnload(function() if antiFrzConn then antiFrzConn:Disconnect() end end)

-- 20. Клиентское удаление всех BasePart с именем (по запросу)
local deleteTargetName = ""
UI_TABS.Client:Input("Имя объекта для удаления", "Wall, Part, Model...", function(t) deleteTargetName = t end)
UI_TABS.Client:Button("20. Удалить объекты по имени (локально)", function()
    if deleteTargetName == "" then error("введи имя", 0) end
    local n = 0
    for _, o in ipairs(workspace:GetDescendants()) do
        if o.Name == deleteTargetName and o:IsA("BasePart") then
            o.Parent = nil
            n += 1
        end
    end
    Notify("Client", "Удалено: " .. n .. " × " .. deleteTargetName, 3)
end)

UI_TABS.Client:Section("Интерфейс и экран")

-- 21. Скрыть весь CoreGui (чат, лидерборд)
local coreHidden = false
UI_TABS.Client:Toggle("21. Скрыть CoreGui (чат и пр.)", false, function(on)
    coreHidden = on
    pcall(function()
        local cg = game:GetService("StarterGui")
        cg:SetCoreGuiEnabled(Enum.CoreGuiType.All, not on)
    end)
end)
OnUnload(function()
    if coreHidden then
        pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, true) end)
    end
end)

-- 22. Скрыть только чат
UI_TABS.Client:Toggle("22. Скрыть только чат", false, function(on)
    pcall(function()
        game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Chat, not on)
    end)
end)

-- 23. Скрыть только лидерборд
UI_TABS.Client:Toggle("23. Скрыть лидерборд", false, function(on)
    pcall(function()
        game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not on)
    end)
end)

-- 24. Скрыть здоровье и имя
UI_TABS.Client:Toggle("24. Скрыть HP-бар и имя", false, function(on)
    pcall(function()
        game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Health, not on)
        game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, not on)
    end)
end)

-- 25. Эффект пьяности (мягкое покачивание + лёгкое размытие)
local drunkBlur
local drunkStepName = "SiriusLoader_DrunkEffect"
local drunkBound = false

local function StopDrunkEffect()
    if drunkBound then
        pcall(function() RunService:UnbindFromRenderStep(drunkStepName) end)
        drunkBound = false
    end
    if drunkBlur then drunkBlur:Destroy() drunkBlur = nil end
end

UI_TABS.Client:Toggle("25. Эффект пьяности", false, function(on)
    StopDrunkEffect()
    if not on then return end

    drunkBlur = New("BlurEffect", {Size=1, Name="SL_Drunk"}, Lighting)
    local t = 0
    RunService:BindToRenderStep(drunkStepName, Enum.RenderPriority.Camera.Value + 1, function(dt)
        t += dt
        local cam = workspace.CurrentCamera
        if not cam then return end

        local offset = CFrame.Angles(
            math.sin(t * 0.55) * 0.006,
            math.sin(t * 0.35) * 0.004,
            math.sin(t * 0.8) * 0.008
        )
        cam.CFrame = cam.CFrame * offset
        if drunkBlur then
            drunkBlur.Size = 1 + (math.sin(t * 0.35) + 1) * 0.75
        end
    end)
    drunkBound = true
end)
OnUnload(StopDrunkEffect)

-- 26. Инверсия цветов
local invertCC
UI_TABS.Client:Toggle("26. Инверсия цветов экрана", false, function(on)
    if invertCC then invertCC:Destroy() invertCC = nil end
    if not on then return end
    invertCC = New("ColorCorrectionEffect", {
        Name="SL_Invert", Brightness=0, Contrast=-2, Saturation=-2,
        TintColor=Color3.fromRGB(255,255,255),
    }, Lighting)
end)
OnUnload(function() if invertCC then invertCC:Destroy() end end)

-- 27. Чёрно-белый экран
local bwCC
UI_TABS.Client:Toggle("27. Чёрно-белый экран", false, function(on)
    if bwCC then bwCC:Destroy() bwCC = nil end
    if not on then return end
    bwCC = New("ColorCorrectionEffect", {Name="SL_BW", Saturation=-1}, Lighting)
end)
OnUnload(function() if bwCC then bwCC:Destroy() end end)

-- 28. Максимальный контраст (постапокалипсис)
local hiCC
UI_TABS.Client:Toggle("28. Хай-контраст (жёсткий свет)", false, function(on)
    if hiCC then hiCC:Destroy() hiCC = nil end
    if not on then return end
    hiCC = New("ColorCorrectionEffect", {Name="SL_HiC", Contrast=1, Brightness=-0.1, Saturation=0.6}, Lighting)
end)
OnUnload(function() if hiCC then hiCC:Destroy() end end)

-- 29. Ночное видение + мягкая красная подсветка персонажей в пределах видимости.
local nvCC
local nvHighlights = {}
local nvConnections = {}
local NV_RANGE = 20
local function clearNVHighlights()
    for model, highlight in pairs(nvHighlights) do
        if highlight then highlight:Destroy() end
        nvHighlights[model] = nil
    end
end
local function stopNV()
    for _, connection in ipairs(nvConnections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(nvConnections)
    clearNVHighlights()
    if nvCC then nvCC:Destroy() nvCC = nil end
end
local function addNVHighlight(model)
    if not model or model == GetChar() or nvHighlights[model] then return end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart")
    if not humanoid or humanoid.Health <= 0 or not root then return end
    local highlight = New("Highlight", {
        Name = "SL_NV_RedGlow",
        Adornee = model,
        DepthMode = Enum.HighlightDepthMode.Occluded,
        FillColor = Color3.fromRGB(255, 24, 24),
        OutlineColor = Color3.fromRGB(255, 70, 70),
        FillTransparency = 0.82,
        OutlineTransparency = 0.35,
    }, model)
    nvHighlights[model] = highlight
end
local function updateNVHighlights()
    local camera = workspace.CurrentCamera
    local origin = camera and camera.CFrame.Position
    if not origin then return end
    local seen = {}
    local function consider(model)
        if not model or model == GetChar() then return end
        local humanoid = model:FindFirstChildOfClass("Humanoid")
        local root = model:FindFirstChild("HumanoidRootPart")
        if not humanoid or humanoid.Health <= 0 or not root then return end
        local distance = (root.Position - origin).Magnitude
        if distance > NV_RANGE then
            local old = nvHighlights[model]
            if old then old:Destroy() nvHighlights[model] = nil end
            return
        end
        seen[model] = true
        addNVHighlight(model)
        local highlight = nvHighlights[model]
        if highlight then
            local strength = 1 - math.clamp(distance / NV_RANGE, 0, 1)
            highlight.FillTransparency = 0.94 - strength * 0.28
            highlight.OutlineTransparency = 0.75 - strength * 0.45
        end
    end

    for _, player in ipairs(Players:GetPlayers()) do
        consider(player.Character)
    end
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj:IsA("Model") and not Players:GetPlayerFromCharacter(obj) then
            consider(obj)
        end
    end
    for model, highlight in pairs(nvHighlights) do
        if not model.Parent or not seen[model] then
            if highlight then highlight:Destroy() end
            nvHighlights[model] = nil
        end
    end
end
UI_TABS.Client:Toggle("29. Ночное видение", false, function(on)
    stopNV()
    if not on then return end
    nvCC = New("ColorCorrectionEffect", {
        Name="SL_NV", Brightness=0.5, Saturation=-0.5, Contrast=0.3,
        TintColor=Color3.fromRGB(100,255,120),
    }, Lighting)
    table.insert(nvConnections, RunService.Heartbeat:Connect(updateNVHighlights))
    table.insert(nvConnections, Players.PlayerAdded:Connect(function(player)
        table.insert(nvConnections, player.CharacterAdded:Connect(function(character)
            task.defer(addNVHighlight, character)
        end))
    end))
    for _, player in ipairs(Players:GetPlayers()) do
        table.insert(nvConnections, player.CharacterAdded:Connect(function(character)
            task.defer(addNVHighlight, character)
        end))
    end
end)
OnUnload(stopNV)

-- 30. Хроматические аберрации (двойник)
local caConn, caGui
UI_TABS.Client:Toggle("30. Хроматические аберрации (UI)", false, function(on)
    if caGui then caGui:Destroy() caGui = nil end
    if caConn then caConn:Disconnect() caConn = nil end
    if not on then return end
    -- создаём полупрозрачный дублирующий фрейм
    caGui = New("ScreenGui", {Name="SL_CA", ResetOnSpawn=false, DisplayOrder=50, IgnoreGuiInset=true}, PlayerGui)
    local redLayer = New("Frame", {
        BackgroundColor3=Color3.fromRGB(255,0,0), BackgroundTransparency=0.92,
        Size=UDim2.new(1,0,1,0), Position=UDim2.new(0,-4,0,0), ZIndex=1,
    }, caGui)
    local blueLayer = New("Frame", {
        BackgroundColor3=Color3.fromRGB(0,0,255), BackgroundTransparency=0.92,
        Size=UDim2.new(1,0,1,0), Position=UDim2.new(0,4,0,0), ZIndex=1,
    }, caGui)
    local t = 0
    caConn = RunService.RenderStepped:Connect(function(dt)
        t += dt
        local off = math.sin(t*2)*5
        redLayer.Position = UDim2.new(0,-off,0,0)
        blueLayer.Position = UDim2.new(0,off,0,0)
    end)
end)
OnUnload(function()
    if caConn then caConn:Disconnect() end
    if caGui then caGui:Destroy() end
end)

UI_TABS.Client:Section("Таймеры и авто-действия")

-- 31. Таймер-секундомер на экране
local stopwatch, swConn, swGui, swRunning = 0, nil, nil, false
UI_TABS.Client:Toggle("31. Секундомер на экране", false, function(on)
    if swConn then swConn:Disconnect() swConn = nil end
    if swGui then swGui:Destroy() swGui = nil end
    if not on then swRunning = false return end
    stopwatch, swRunning = 0, true
    swGui = New("ScreenGui", {Name="SL_SW", ResetOnSpawn=false, DisplayOrder=25, IgnoreGuiInset=true}, PlayerGui)
    local frame = New("Frame", {
        BackgroundColor3=Color3.fromRGB(0,0,0), BackgroundTransparency=0.5,
        AnchorPoint=Vector2.new(0.5,0), Position=UDim2.new(0.5,0,0,80),
        Size=UDim2.new(0,180,0,36), ZIndex=25,
    }, swGui)
    Round(frame, 8)
    local lbl = New("TextLabel", {
        BackgroundTransparency=1, Size=UDim2.new(1,0,1,0),
        Font=Enum.Font.Code, TextSize=18, TextColor3=Color3.new(1,1,1), ZIndex=26,
    }, frame)
    swConn = RunService.Heartbeat:Connect(function(dt)
        if swRunning then stopwatch += dt end
        local m = math.floor(stopwatch/60)
        local sec = stopwatch % 60
        lbl.Text = string.format("%02d:%05.2f", m, sec)
    end)
end)
UI_TABS.Client:Button("31b. Старт / Стоп секундомера", function()
    swRunning = not swRunning
    Notify("Секундомер", swRunning and "Запущен" or "Остановлен", 1)
end)
UI_TABS.Client:Button("31c. Сбросить секундомер", function()
    stopwatch = 0
    Notify("Секундомер", "Сброшен", 1)
end)
OnUnload(function()
    if swConn then swConn:Disconnect() end
    if swGui then swGui:Destroy() end
end)

-- Legacy chat is optional and may not exist in experiences using TextChatService.
local function getLegacyChatRemote()
    local replicatedStorage = game:GetService("ReplicatedStorage")
    local folder = replicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
        or replicatedStorage:WaitForChild("DefaultChatSystemChatEvents", 1)
    if not folder or not folder:IsA("Folder") then return nil end
    local remote = folder:FindFirstChild("SayMessageRequest") or folder:WaitForChild("SayMessageRequest", 1)
    if remote and remote:IsA("RemoteEvent") then return remote end
    return nil
end

-- 32. Авто-спам сообщений в чат (клиентски)
local chatSpam = {on=false, msg="Hello!", delay=3}
UI_TABS.Client:Toggle("32. Авто-чат (спам)", false, function(on)
    chatSpam.on = on
    if not on then return end
    task.spawn(function()
        while chatSpam.on do
            pcall(function()
                local remote = getLegacyChatRemote()
                if remote then remote:FireServer(chatSpam.msg, "All") end
            end)
            task.wait(chatSpam.delay)
        end
    end)
end)
OnUnload(function() chatSpam.on = false end)
UI_TABS.Client:Input("32b. Текст для спама", "Hello!", function(t) chatSpam.msg = t end)
UI_TABS.Client:Slider("32c. Задержка (сек)", 1, 30, 3, function(v) chatSpam.delay = v end)

-- 33. Авто-эмодзи волны
UI_TABS.Client:Button("33. Отправить волну 👋 в чат", function()
    local msgs = {"👋","o/","\\o","o7","✋","🤚"}
    pcall(function()
        local remote = getLegacyChatRemote()
        if remote then remote:FireServer(msgs[math.random(#msgs)], "All") end
    end)
end)

-- 34. Клиентский таймер до события
local countdownConn, countdownGui, countdownEnd = nil, nil, nil
UI_TABS.Client:Input("34. Секунд для отсчёта", "60", function(t)
    local n = tonumber(t)
    if n then countdownEnd = tick() + n end
end)
UI_TABS.Client:Toggle("34b. Показать обратный отсчёт", false, function(on)
    if countdownConn then countdownConn:Disconnect() countdownConn = nil end
    if countdownGui then countdownGui:Destroy() countdownGui = nil end
    if not on then return end
    if not countdownEnd then countdownEnd = tick() + 60 end
    countdownGui = New("ScreenGui", {Name="SL_CD", ResetOnSpawn=false, DisplayOrder=26, IgnoreGuiInset=true}, PlayerGui)
    local f = New("Frame", {
        BackgroundColor3=Color3.fromRGB(0,0,0), BackgroundTransparency=0.5,
        AnchorPoint=Vector2.new(0.5,0), Position=UDim2.new(0.5,0,0,122),
        Size=UDim2.new(0,160,0,30), ZIndex=26,
    }, countdownGui)
    Round(f, 6)
    local lbl = New("TextLabel", {
        BackgroundTransparency=1, Size=UDim2.new(1,0,1,0),
        Font=Enum.Font.GothamBold, TextSize=14, TextColor3=Color3.new(1,1,1), ZIndex=27,
    }, f)
    countdownConn = RunService.Heartbeat:Connect(function()
        local rem = math.max(0, countdownEnd - tick())
        local m, sc = math.floor(rem/60), math.floor(rem%60)
        lbl.Text = string.format("⏱ %02d:%02d", m, sc)
        if rem <= 0 then
            lbl.TextColor3 = Color3.fromRGB(255,80,80)
            lbl.Text = "⏰ Время вышло!"
        end
    end)
end)
OnUnload(function()
    if countdownConn then countdownConn:Disconnect() end
    if countdownGui then countdownGui:Destroy() end
end)

UI_TABS.Client:Section("Инструменты и утилиты")

-- 35. Клиентский пинг-монитор с историей
local pingHist, pingGui2, pingConn2 = {}, nil, nil
UI_TABS.Client:Toggle("35. Монитор пинга (график)", false, function(on)
    if pingConn2 then pingConn2:Disconnect() pingConn2 = nil end
    if pingGui2 then pingGui2:Destroy() pingGui2 = nil end
    if not on then return end
    pingGui2 = New("ScreenGui", {Name="SL_Ping", ResetOnSpawn=false, DisplayOrder=22, IgnoreGuiInset=true}, PlayerGui)
    local bg = New("Frame", {
        BackgroundColor3=Color3.fromRGB(0,0,0), BackgroundTransparency=0.6,
        AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-12,0,60),
        Size=UDim2.new(0,160,0,70), ZIndex=22,
    }, pingGui2)
    Round(bg, 8)
    local lbl = New("TextLabel", {
        BackgroundTransparency=1, Position=UDim2.new(0,6,0,4), Size=UDim2.new(1,-12,0,18),
        Font=Enum.Font.GothamBold, TextSize=11, TextColor3=Color3.new(1,1,1),
        TextXAlignment=Enum.TextXAlignment.Left, ZIndex=23,
    }, bg)
    local bars = {}
    for i = 1, 20 do
        local b = New("Frame", {
            BackgroundColor3=Color3.fromRGB(80,200,120), BorderSizePixel=0,
            AnchorPoint=Vector2.new(0,1), Position=UDim2.new((i-1)/20,1,1,-4),
            Size=UDim2.new(1/20,-2,0,0), ZIndex=23,
        }, bg)
        table.insert(bars, b)
    end
    pingConn2 = RunService.Heartbeat:Connect(function()
        local ping = 0
        pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
        table.insert(pingHist, ping)
        if #pingHist > 20 then table.remove(pingHist, 1) end
        local maxP = 1
for _, v in ipairs(pingHist) do if v > maxP then maxP = v end end
        for i, bar in ipairs(bars) do
            local v = pingHist[i] or 0
            local h = math.max(2, (v/maxP) * 42)
            bar.Size = UDim2.new(1/20,-2,0,h)
            local ok = v < 100
            local med = v < 200
            bar.BackgroundColor3 = ok and Color3.fromRGB(80,220,100) or (med and Color3.fromRGB(255,200,50) or Color3.fromRGB(255,70,70))
        end
        lbl.Text = string.format("Ping: %dms | max: %dms", ping, maxP)
    end)
end)
OnUnload(function()
    if pingConn2 then pingConn2:Disconnect() end
    if pingGui2 then pingGui2:Destroy() end
end)

-- 36. Список игроков + описание в отдельном окне
local playerInfoWindow
local function ShowPlayerInfo()
    if playerInfoWindow and playerInfoWindow.Parent then
        playerInfoWindow:Destroy()
    end

    local panel = New("Frame", {
        Name = "SL_PlayerInfo",
        Size = UDim2.new(0, 430, 0, 350),
        Position = UDim2.new(0.5, -215, 0.5, -175),
        BackgroundColor3 = Theme.Top,
        BorderSizePixel = 0,
        ZIndex = 90,
    }, ScreenGui)
    playerInfoWindow = panel
    Round(panel, 10)
    New("UIStroke", {Color = Theme.Accent, Thickness = 1.2, Transparency = 0.15}, panel)

    local header = New("Frame", {
        BackgroundColor3 = Theme.Element,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 42),
        ZIndex = 91,
    }, panel)
    Round(header, 10)
    New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 14, 0, 0),
        Size = UDim2.new(1, -150, 1, 0),
        Font = Enum.Font.GothamBold,
        Text = "Игроки на сервере",
        TextColor3 = Theme.Text,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 92,
    }, header)

    local refresh = New("TextButton", {
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Position = UDim2.new(1, -104, 0, 8),
        Size = UDim2.new(0, 62, 0, 26),
        Text = "Обновить",
        TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        ZIndex = 93,
    }, header)
    Round(refresh, 6)

    local close = New("TextButton", {
        BackgroundColor3 = Theme.ElementHover,
        BorderSizePixel = 0,
        Position = UDim2.new(1, -34, 0, 8),
        Size = UDim2.new(0, 26, 0, 26),
        Text = "×",
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 18,
        ZIndex = 93,
    }, header)
    Round(close, 6)

    local count = New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 14, 0, 48),
        Size = UDim2.new(1, -28, 0, 20),
        Font = Enum.Font.Gotham,
        TextColor3 = Theme.SubText,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 91,
    }, panel)

    local scroll = New("ScrollingFrame", {
        BackgroundColor3 = Theme.Element,
        BackgroundTransparency = 0.2,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 10, 0, 74),
        Size = UDim2.new(1, -20, 1, -84),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 5,
        ScrollBarImageColor3 = Theme.Accent,
        ZIndex = 91,
    }, panel)
    Round(scroll, 7)

    local list = New("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, scroll)
    New("UIPadding", {
        PaddingTop = UDim.new(0, 7),
        PaddingBottom = UDim.new(0, 7),
        PaddingLeft = UDim.new(0, 7),
        PaddingRight = UDim.new(0, 7),
    }, scroll)

    local function refreshPlayers()
        for _, child in ipairs(scroll:GetChildren()) do
            if child:IsA("Frame") then child:Destroy() end
        end

        local current = Players:GetPlayers()
        table.sort(current, function(a, b) return a.Name:lower() < b.Name:lower() end)
        count.Text = string.format("Игроков: %d / %d", #current, Players.MaxPlayers)

        for index, p in ipairs(current) do
            local team = p.Team and p.Team.Name or "Без команды"
            local hp = "Нет персонажа"
            local char = p.Character
            local humanoid = char and char:FindFirstChildOfClass("Humanoid")
            if humanoid then
                hp = string.format("%d / %d", math.floor(humanoid.Health), math.floor(humanoid.MaxHealth))
            end

            local row = New("Frame", {
                BackgroundColor3 = Theme.Top,
                BorderSizePixel = 0,
                Size = UDim2.new(1, -4, 0, 54),
                LayoutOrder = index,
                ZIndex = 92,
            }, scroll)
            Round(row, 6)

            New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 9, 0, 5),
                Size = UDim2.new(1, -18, 0, 19),
                Font = Enum.Font.GothamBold,
                Text = p.DisplayName .. "  @" .. p.Name,
                TextColor3 = Theme.Text,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 93,
            }, row)
            New("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 9, 0, 26),
                Size = UDim2.new(1, -18, 0, 18),
                Font = Enum.Font.Gotham,
                Text = "HP: " .. hp .. "    Команда: " .. team,
                TextColor3 = Theme.SubText,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 93,
            }, row)
        end
    end

    refreshPlayers()
    refresh.MouseButton1Click:Connect(refreshPlayers)
    close.MouseButton1Click:Connect(function()
        if playerInfoWindow then playerInfoWindow:Destroy() playerInfoWindow = nil end
    end)
    MakeDraggable(header, panel)
end

UI_TABS.Client:Button("36. Список игроков + описание", ShowPlayerInfo)
OnUnload(function()
    if playerInfoWindow then playerInfoWindow:Destroy() playerInfoWindow = nil end
end)

-- 37. Найти игрока по части ника
local findNick = ""
UI_TABS.Client:Input("37. Найти игрока по нику", "часть ника...", function(t) findNick = t end)
UI_TABS.Client:Button("37b. Поиск и показ инфо", function()
    if findNick == "" then error("введи ник", 0) end
    local q = string.lower(findNick)
    for _, p in ipairs(Players:GetPlayers()) do
        if string.find(string.lower(p.Name), q, 1, true) or string.find(string.lower(p.DisplayName), q, 1, true) then
            local char = p.Character
            local pos = char and char:FindFirstChild("HumanoidRootPart") and char.HumanoidRootPart.Position
            local posStr = pos and string.format("%.0f, %.0f, %.0f", pos.X, pos.Y, pos.Z) or "нет персонажа"
            Notify("Найден: " .. p.Name, "Display: " .. p.DisplayName .. "\nID: " .. p.UserId .. "\nPos: " .. posStr, 7, true)
            return
        end
    end
    error("игрок не найден", 0)
end)

-- 38. Смотреть на конкретного игрока (lock camera)
local lookConn
UI_TABS.Client:Toggle("38. Камера смотрит на найденного игрока", false, function(on)
    if lookConn then lookConn:Disconnect() lookConn = nil end
    if not on then return end
    lookConn = RunService.RenderStepped:Connect(function()
        if findNick == "" then return end
        local q = string.lower(findNick)
        for _, p in ipairs(Players:GetPlayers()) do
            if string.find(string.lower(p.Name), q, 1, true) then
                local part = p.Character and p.Character:FindFirstChild("Head")
                if part then
                    local cam = workspace.CurrentCamera
                    cam.CFrame = CFrame.new(cam.CFrame.Position, part.Position)
                end
                break
            end
        end
    end)
end)
OnUnload(function() if lookConn then lookConn:Disconnect() end end)

-- 39. Клиентское переименование объекта
local renameTarget, renameTo = "", "NewName"
UI_TABS.Client:Input("39. Имя объекта для переименования", "Part, Wall...", function(t) renameTarget = t end)
UI_TABS.Client:Input("39b. Новое имя", "NewName", function(t) renameTo = t end)
UI_TABS.Client:Button("39c. Переименовать (локально)", function()
    if renameTarget == "" then error("введи имя", 0) end
    local n = 0
    for _, o in ipairs(workspace:GetDescendants()) do
        if o.Name == renameTarget then o.Name = renameTo n += 1 end
    end
    Notify("Client", "Переименовано: " .. n, 2)
end)

-- 40. Reversible FPS / graphics filter.
local fpsOptions = Config.FPSOptions
local fpsDefaults = {
    Decals = true,
    Textures = true,
    MeshTextures = false,
    Particles = false,
    Lights = false,
    Shadows = true,
    Materials = false,
    PostEffects = false,
}
for key, defaultValue in pairs(fpsDefaults) do
    if type(fpsOptions[key]) ~= "boolean" then fpsOptions[key] = defaultValue end
end
Config.FPSOptions = fpsOptions

local fpsFilterEnabled = Config.FPSFilterEnabled == true
local fpsOriginals = {}
local fpsFilterConnections = {}
local fpsChangedCount = 0

local function fpsSaveProperty(object, property, replacement)
    local ok, current = pcall(function() return object[property] end)
    if not ok then return end

    local saved = fpsOriginals[object]
    if not saved then
        saved = {}
        fpsOriginals[object] = saved
    end
    if saved[property] == nil then saved[property] = current end

    local changed = pcall(function() object[property] = replacement end)
    if changed then fpsChangedCount += 1 end
end

local function fpsRestoreAll()
    for object, properties in pairs(fpsOriginals) do
        if object then
            for property, originalValue in pairs(properties) do
                pcall(function() object[property] = originalValue end)
            end
        end
    end
    table.clear(fpsOriginals)
end

local function fpsApplyObject(object)
    if not object or not object.Parent then return end

    -- Texture inherits from Decal in Roblox's object model, so test it first
    -- to keep the two checkboxes genuinely independent.
    if object:IsA("Texture") then
        if fpsOptions.Textures then
            fpsSaveProperty(object, "Transparency", 1)
        end
    elseif object:IsA("Decal") then
        if fpsOptions.Decals then
            fpsSaveProperty(object, "Transparency", 1)
        end
    end

    if fpsOptions.MeshTextures then
        if object:IsA("MeshPart") then
            fpsSaveProperty(object, "TextureID", "")
        elseif object:IsA("SpecialMesh") then
            fpsSaveProperty(object, "TextureId", "")
        end
    end

    if fpsOptions.Particles then
        if object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam")
            or object:IsA("Smoke") or object:IsA("Fire") or object:IsA("Sparkles") then
            fpsSaveProperty(object, "Enabled", false)
        end
    end

    if fpsOptions.Lights then
        if object:IsA("PointLight") or object:IsA("SpotLight") or object:IsA("SurfaceLight") then
            fpsSaveProperty(object, "Enabled", false)
        end
    end

    if object:IsA("BasePart") then
        if fpsOptions.Shadows then
            fpsSaveProperty(object, "CastShadow", false)
        end
        if fpsOptions.Materials then
            fpsSaveProperty(object, "Material", Enum.Material.SmoothPlastic)
        end
    end

    if fpsOptions.PostEffects and object:IsA("PostEffect") then
        fpsSaveProperty(object, "Enabled", false)
    end
end

local function fpsDisconnectWatchers()
    for _, connection in ipairs(fpsFilterConnections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(fpsFilterConnections)
end

local function applyFPSFilter(enabled)
    fpsFilterEnabled = enabled == true
    Config.FPSFilterEnabled = fpsFilterEnabled

    fpsDisconnectWatchers()
    fpsRestoreAll()
    fpsChangedCount = 0

    if not fpsFilterEnabled then
        SaveConfig()
        return
    end

    for _, object in ipairs(workspace:GetDescendants()) do
        fpsApplyObject(object)
    end
    for _, object in ipairs(Lighting:GetDescendants()) do
        fpsApplyObject(object)
    end

    table.insert(fpsFilterConnections, workspace.DescendantAdded:Connect(function(object)
        task.defer(function()
            if fpsFilterEnabled and object and object.Parent then fpsApplyObject(object) end
        end)
    end))
    table.insert(fpsFilterConnections, Lighting.DescendantAdded:Connect(function(object)
        task.defer(function()
            if fpsFilterEnabled and object and object.Parent then fpsApplyObject(object) end
        end)
    end))

    SaveConfig()
end

FPSSetMaster = applyFPSFilter

UI_TABS.Client:Section("FPS Optimizer")
UI_TABS.Client:Toggle("40. Упрощение графики / FPS Filter", fpsFilterEnabled, function(on)
    applyFPSFilter(on)
    Notify("FPS Optimizer", on
        and ("Применено изменений: " .. tostring(fpsChangedCount))
        or "Исходные настройки восстановлены.", 3)
end)

UI_TABS.Client:Section("Настройки фильтра графики")
UI_TABS.Client:Label("Выбери, что скрывать или упрощать. Все изменённые свойства сохраняются и восстанавливаются при выключении.")

local function fpsOptionToggle(key, title)
    UI_TABS.Client:Toggle(title, fpsOptions[key] == true, function(on)
        fpsOptions[key] = on
        Config.FPSOptions[key] = on
        SaveConfig()
        if fpsFilterEnabled then applyFPSFilter(true) end
    end, true)
end

fpsOptionToggle("Decals", "Скрывать Decal")
fpsOptionToggle("Textures", "Скрывать Texture")
fpsOptionToggle("MeshTextures", "Убирать текстуры MeshPart / SpecialMesh")
fpsOptionToggle("Particles", "Отключать частицы, Trail и Beam")
fpsOptionToggle("Lights", "Отключать Point / Spot / Surface Lights")
fpsOptionToggle("Shadows", "Отключать тени объектов")
fpsOptionToggle("Materials", "Упрощать материалы до SmoothPlastic")
fpsOptionToggle("PostEffects", "Отключать пост-эффекты Lighting")

local savedQualityLevel = nil
UI_TABS.Client:Toggle("Низкое качество рендеринга", false, function(on)
    local ok, rendering = pcall(function() return settings().Rendering end)
    if not ok or not rendering then
        Notify("FPS Optimizer", "Настройка качества недоступна в этом executor.", 4, true)
        return
    end

    if on then
        if savedQualityLevel == nil then
            pcall(function() savedQualityLevel = rendering.QualityLevel end)
        end
        pcall(function() rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    elseif savedQualityLevel ~= nil then
        pcall(function() rendering.QualityLevel = savedQualityLevel end)
        savedQualityLevel = nil
    end
end, true)

UI_TABS.Client:Button("Восстановить графику и фильтры", function()
    applyFPSFilter(false)
    if savedQualityLevel ~= nil then
        pcall(function() settings().Rendering.QualityLevel = savedQualityLevel end)
        savedQualityLevel = nil
    end
    Notify("FPS Optimizer", "Настройки графики восстановлены.", 3)
end, true)

OnUnload(function()
    applyFPSFilter(false)
    if savedQualityLevel ~= nil then
        pcall(function() settings().Rendering.QualityLevel = savedQualityLevel end)
        savedQualityLevel = nil
    end
end)
if fpsFilterEnabled then
    task.defer(function()
        if fpsFilterEnabled then applyFPSFilter(true) end
    end)
end

UI_TABS.Client:Section("Клиентские авто-действия")

-- 41. Авто-прыжок только при реальном вертикальном препятствии, не при подъёме по ступенькам.
local wallJumpConn
UI_TABS.Client:Toggle("41. Авто-прыжок при столкновении", false, function(on)
    if wallJumpConn then wallJumpConn:Disconnect() wallJumpConn = nil end
    if not on then return end

    local lastJump = 0
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    wallJumpConn = RunService.Heartbeat:Connect(function()
        local character = GetChar()
        local r, h = GetRoot(), GetHum()
        if not (character and r and h) then return end
        if h.Health <= 0 or h.FloorMaterial == Enum.Material.Air then return end
        if h.MoveDirection.Magnitude < 0.15 or os.clock() - lastJump < 0.45 then return end

        rayParams.FilterDescendantsInstances = {character}
        local direction = h.MoveDirection.Unit
        local chestOrigin = r.Position + Vector3.new(0, 1.1, 0)
        local chestHit = workspace:Raycast(chestOrigin, direction * 2.4, rayParams)
        if not chestHit then return end

        -- Ступеньки и низкие бортики не считаем стеной: проверяем препятствие выше уровня стоп.
        local obstacleHeight = chestHit.Position.Y - (r.Position.Y - 2.5)
        local normalY = chestHit.Normal.Y
        if obstacleHeight < 1.25 or normalY > 0.35 then return end

        local headOrigin = r.Position + Vector3.new(0, 2.2, 0)
        local headHit = workspace:Raycast(headOrigin, direction * 2.4, rayParams)
        if not headHit then
            lastJump = os.clock()
            h:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
end)
OnUnload(function() if wallJumpConn then wallJumpConn:Disconnect() wallJumpConn = nil end end)

-- 42. Авто-сбор ближайшего инструмента
local toolPickConn
UI_TABS.Client:Toggle("42. Авто-подбор инструментов", false, function(on)
    if toolPickConn then toolPickConn:Disconnect() toolPickConn = nil end
    if not on then return end
    local scanElapsed = 0
    toolPickConn = RunService.Heartbeat:Connect(function(dt)
        scanElapsed += math.max(0, tonumber(dt) or 0)
        if scanElapsed < 0.20 then return end
        scanElapsed = 0
        local r = GetRoot()
        if not r then return end
        for _, o in ipairs(workspace:GetChildren()) do
            if o:IsA("Tool") then
                local h = o:FindFirstChild("Handle")
                if h and (h.Position - r.Position).Magnitude < 10 then
                    o.Parent = LocalPlayer.Backpack
                end
            end
        end
    end)
end)
OnUnload(function() if toolPickConn then toolPickConn:Disconnect() end end)

-- 43. Выброс всего из рюкзака
UI_TABS.Client:Button("43. Выбросить все инструменты", function()
    local bp = LocalPlayer:FindFirstChild("Backpack")
    local c = GetChar()
    local n = 0
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then t.Parent = workspace n += 1 end
        end
    end
    if c then
        local t = c:FindFirstChildOfClass("Tool")
        if t then t.Parent = workspace n += 1 end
    end
    Notify("Client", "Выброшено инструментов: " .. n, 2)
end)

-- 44. Авто-экипировка первого инструмента из рюкзака
UI_TABS.Client:Button("44. Экипировать первый инструмент", function()
    local bp = LocalPlayer:FindFirstChild("Backpack")
    local tool = bp and bp:FindFirstChildOfClass("Tool")
    if tool then
        tool.Parent = GetChar()
        Notify("Client", "Экипирован: " .. tool.Name, 2)
    else
        error("рюкзак пустой", 0)
    end
end)

-- 45. Клон текущего инструмента в рюкзак
UI_TABS.Client:Button("45. Клонировать инструмент (локально)", function()
    local c = GetChar()
    local tool = c and c:FindFirstChildOfClass("Tool")
    if not tool then error("нет инструмента в руках", 0) end
    local clone = tool:Clone()
    clone.Parent = LocalPlayer.Backpack
    Notify("Client", "Клонирован: " .. tool.Name, 2)
end)

-- 46. Подсветить все инструменты в мире
local toolHL = {}
UI_TABS.Client:Toggle("46. Подсветить инструменты в мире", false, function(on)
    for _, hl in ipairs(toolHL) do pcall(function() hl:Destroy() end) end
    toolHL = {}
    if not on then return end
    for _, o in ipairs(workspace:GetChildren()) do
        if o:IsA("Tool") then
            local hl = New("SelectionBox", {
                Adornee=o, Color3=Color3.fromRGB(255,220,50),
                LineThickness=0.05, SurfaceTransparency=0.7,
            }, workspace)
            table.insert(toolHL, hl)
        end
    end
    Notify("Client", "Инструментов помечено: " .. #toolHL, 2)
end)
OnUnload(function() for _, hl in ipairs(toolHL) do pcall(function() hl:Destroy() end) end end)

-- 47. Клиентский трекер HP
local hpConn, hpGui2
UI_TABS.Client:Toggle("47. Трекер HP с историей", false, function(on)
    if hpConn then hpConn:Disconnect() hpConn = nil end
    if hpGui2 then hpGui2:Destroy() hpGui2 = nil end
    if not on then return end
    hpGui2 = New("ScreenGui", {Name="SL_HP", ResetOnSpawn=false, DisplayOrder=21, IgnoreGuiInset=true}, PlayerGui)
    local bg = New("Frame", {
        BackgroundColor3=Color3.fromRGB(0,0,0), BackgroundTransparency=0.55,
        AnchorPoint=Vector2.new(0,0), Position=UDim2.new(0,12,0,60),
        Size=UDim2.new(0,160,0,50), ZIndex=21,
    }, hpGui2)
    Round(bg, 8)
    local lbl = New("TextLabel", {
        BackgroundTransparency=1, Position=UDim2.new(0,8,0,4), Size=UDim2.new(1,-16,0,18),
        Font=Enum.Font.GothamBold, TextSize=12, TextColor3=Color3.new(1,1,1),
        TextXAlignment=Enum.TextXAlignment.Left, ZIndex=22,
    }, bg)
    local barBg = New("Frame", {BackgroundColor3=Color3.fromRGB(40,0,0), BorderSizePixel=0,
        Position=UDim2.new(0,8,0,28), Size=UDim2.new(1,-16,0,12), ZIndex=22}, bg)
    Round(barBg, 5)
    local barFill = New("Frame", {BackgroundColor3=Color3.fromRGB(80,220,80), BorderSizePixel=0, Size=UDim2.new(1,0,1,0), ZIndex=23}, barBg)
    Round(barFill, 5)
    local hpElapsed = 0
    hpConn = RunService.Heartbeat:Connect(function(dt)
        hpElapsed += math.max(0, tonumber(dt) or 0)
        if hpElapsed < 0.12 then return end
        hpElapsed %= 0.12
        local h = GetHum()
        if not h then
            lbl.Text = "HP: --"
            return
        end
        local ratio = math.clamp(h.Health / math.max(h.MaxHealth, 1), 0, 1)
        lbl.Text = string.format("HP: %d / %d", math.floor(h.Health), math.floor(h.MaxHealth))
        barFill.Size = UDim2.new(ratio, 0, 1, 0)
        barFill.BackgroundColor3 = Color3.fromHSV(ratio * 0.33, 0.85, 0.9)
    end)
end)
OnUnload(function()
    if hpConn then hpConn:Disconnect() end
    if hpGui2 then hpGui2:Destroy() end
end)

-- 48. Авто-уведомление при смерти персонажа
local deathWatchConn, deathHumanoidConn
local function stopDeathWatch()
    if deathWatchConn then pcall(function() deathWatchConn:Disconnect() end) deathWatchConn = nil end
    if deathHumanoidConn then pcall(function() deathHumanoidConn:Disconnect() end) deathHumanoidConn = nil end
end
UI_TABS.Client:Toggle("48. Уведомление при своей смерти", false, function(on)
    stopDeathWatch()
    if not on then return end
    local function watchChar(char)
        if deathHumanoidConn then pcall(function() deathHumanoidConn:Disconnect() end) deathHumanoidConn = nil end
        local h = char and char:FindFirstChildOfClass("Humanoid")
        if h then
            deathHumanoidConn = h.Died:Connect(function()
                local root = GetRoot()
                local position = root and root.Position or Vector3.zero
                Notify("Смерть 💀", "Персонаж погиб в " .. string.format("%.0f, %.0f, %.0f",
                    position.X, position.Y, position.Z), 5, true)
            end)
        end
    end
    if LocalPlayer.Character then watchChar(LocalPlayer.Character) end
    deathWatchConn = LocalPlayer.CharacterAdded:Connect(watchChar)
end)
OnUnload(stopDeathWatch)

-- 49. Авто-уведомление при появлении нового игрока
local joinWatchConn, leaveWatchConn
local function stopJoinWatch()
    if joinWatchConn then pcall(function() joinWatchConn:Disconnect() end) joinWatchConn = nil end
    if leaveWatchConn then pcall(function() leaveWatchConn:Disconnect() end) leaveWatchConn = nil end
end
UI_TABS.Client:Toggle("49. Уведомление при входе/выходе игрока", false, function(on)
    stopJoinWatch()
    if not on then return end
    joinWatchConn = Players.PlayerAdded:Connect(function(p)
        Notify("➕ Вошёл", p.Name .. " (" .. p.DisplayName .. ")", 3)
    end)
    leaveWatchConn = Players.PlayerRemoving:Connect(function(p)
        Notify("➖ Вышел", p.Name, 2)
    end)
end)
OnUnload(stopJoinWatch)

-- 50. Мини-карта (dot-карта игроков)
local mmConn, mmGui
UI_TABS.Client:Toggle("50. Мини-карта (точки игроков)", false, function(on)
    if mmConn then mmConn:Disconnect() mmConn = nil end
    if mmGui then mmGui:Destroy() mmGui = nil end
    if not on then return end
    local SIZE = 140
    mmGui = New("ScreenGui", {Name="SL_MM", ResetOnSpawn=false, DisplayOrder=30, IgnoreGuiInset=true}, PlayerGui)
    local bg = New("Frame", {
        BackgroundColor3=Color3.fromRGB(0,0,0), BackgroundTransparency=0.5,
        AnchorPoint=Vector2.new(1,1), Position=UDim2.new(1,-12,1,-70),
        Size=UDim2.new(0,SIZE,0,SIZE), ZIndex=30, ClipsDescendants=true,
    }, mmGui)
    Round(bg, SIZE/2)
    New("UIStroke", {Color=Color3.fromRGB(100,100,120), Thickness=1}, bg)
    local dots = {}
    local RANGE = 300
    local elapsed = 0
    mmConn = RunService.Heartbeat:Connect(function(dt)
        elapsed += math.max(0, tonumber(dt) or 0)
        if elapsed < 0.10 then return end
        elapsed %= 0.10
        local myRoot = GetRoot()
        if not myRoot then
            for _, dot in pairs(dots) do if dot and dot.Parent then dot.Visible = false end end
            return
        end
        local myPos = myRoot.Position
        local activePlayers = {}
        for _, p in ipairs(Players:GetPlayers()) do
            activePlayers[p] = true
            local char = p.Character
            local tr = char and char:FindFirstChild("HumanoidRootPart")
            local dot = dots[p]
            if tr then
                if not dot or not dot.Parent then
                    dot = New("Frame", {
                        BackgroundColor3 = p == LocalPlayer and Color3.fromRGB(80, 200, 255) or Color3.fromRGB(255, 80, 80),
                        BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
                        Size = UDim2.fromOffset(p == LocalPlayer and 8 or 6, p == LocalPlayer and 8 or 6),
                        ZIndex = 31,
                    }, bg)
                    Round(dot, 4)
                    dots[p] = dot
                end
                local rel = tr.Position - myPos
                local nx = math.clamp(rel.X / RANGE, -1, 1)
                local nz = math.clamp(rel.Z / RANGE, -1, 1)
                dot.Position = UDim2.new(0.5 + nx * 0.42, 0, 0.5 + nz * 0.42, 0)
                dot.BackgroundColor3 = p == LocalPlayer and Color3.fromRGB(80, 200, 255) or Color3.fromRGB(255, 80, 80)
                dot.Visible = true
            elseif dot and dot.Parent then
                dot.Visible = false
            end
        end
        for player, dot in pairs(dots) do
            if not activePlayers[player] then
                if dot and dot.Parent then dot:Destroy() end
                dots[player] = nil
            end
        end
    end)
end)
OnUnload(function()
    if mmConn then mmConn:Disconnect() end
    if mmGui then mmGui:Destroy() end
end)

end)()
-- ==================== EXECUTOR MODULE ====================
;(function()
UI_TABS.Executor:Section("Редактор")
local codeBox = UI_TABS.Executor:CodeBox("-- вставь Lua-код сюда", 150)
local execStatus = UI_TABS.Executor:Label("Статус: ожидание")

local function runCode(code)
    code = code or codeBox.Text
    if string.gsub(code, "%s", "") == "" then error("поле кода пустое", 0) end
    local fn, err = loadstring(code)
    if not fn then
        execStatus.Text = Lang.statusSynErr or "Syntax error"
        error("синтаксис: " .. tostring(err), 0)
    end
    local ok, e = pcall(wrapEnv(fn))
    if not ok then
        execStatus.Text = Lang.statusRunErr or "Runtime error"
        error(tostring(e), 0)
    end
    execStatus.Text = "Статус: выполнено (" .. (function() local t=os.time() return string.format("%02d:%02d:%02d",math.floor(t/3600)%24,math.floor(t/60)%60,t%60) end)() .. ")"
    Notify("Executor", "Код выполнен", 2)
end

UI_TABS.Executor:Button("▶ Выполнить", function() runCode() end)
UI_TABS.Executor:Button("🗑 Очистить", function() codeBox.Text = "" execStatus.Text = Lang.status or "Status: waiting" end, true)
UI_TABS.Executor:Button("📋 Вставить из буфера", function()
    if not ExecutorEnv.getclipboard then error("getclipboard не поддерживается экзекутором", 0) end
    codeBox.Text = ExecutorEnv.getclipboard()
end, true)
UI_TABS.Executor:Button("📋 Скопировать код", function()
    if not setclipboard then error("setclipboard не поддерживается экзекутором", 0) end
    setclipboard(codeBox.Text)
    Notify("Executor", "Код скопирован", 2)
end, true)

UI_TABS.Executor:Section("Файлы")
local execFile = "script1"
UI_TABS.Executor:Input("Имя файла", "script1", function(t) if t ~= "" then execFile = string.gsub(t, "[^%w_%-]", "_") end end)
UI_TABS.Executor:Button("💾 Сохранить", function()
    if not writefile then error("writefile не поддерживается экзекутором", 0) end
    pcall(function() if makefolder and not (isfolder and isfolder("SiriusLoader")) then makefolder("SiriusLoader") end end)
    writefile("SiriusLoader/" .. execFile .. ".lua", codeBox.Text)
    Notify("Executor", "Сохранено: " .. execFile .. ".lua", 2)
end, true)
UI_TABS.Executor:Button("📂 Загрузить", function()
    local path = "SiriusLoader/" .. execFile .. ".lua"
    if not (readfile and isfile) then error("readfile не поддерживается экзекутором", 0) end
    if not isfile(path) then error("файл не найден: " .. path, 0) end
    codeBox.Text = readfile(path)
end, true)
UI_TABS.Executor:Button("📜 Список файлов", function()
    if not listfiles then error("listfiles не поддерживается экзекутором", 0) end
    local names = {}
    for _, f in ipairs(listfiles("SiriusLoader")) do
        local n = string.match(f, "([^/\\]+)%.lua$")
        if n then table.insert(names, n) end
    end
    Notify("Файлы", #names > 0 and table.concat(names, ", ") or "пусто", 6, true)
end, true)

end)()
-- ==================== DIAGNOSTICS MODULE ====================
;(function()
    UI_TABS.Diagnostics:Section("Состояние SiriusLoader")
    local logEntries = {}
    local logLimit = 180
    local logFilters = {INFO = true, WARN = true, ERROR = true}
    local diagnosticsClock = 0
    local runtimeLabel = UI_TABS.Diagnostics:Label("Ожидание диагностики...")
    local logLabel = UI_TABS.Diagnostics:Label("Журнал пока пуст.")
    local statusLabel = UI_TABS.Diagnostics:Label("Инициализация...")
    local logUsage = UI_TABS.Diagnostics:ProgressBar("Заполненность журнала", 0, logLimit, 0)
    local function executorName()
        local name = "Неизвестен"
        if type(identifyexecutor) == "function" then
            local ok, result = pcall(identifyexecutor)
            if ok and type(result) == "string" and result ~= "" then name = result end
        end
        return name
    end
    local function available(value)
        local kind = type(value)
        return kind == "function" or kind == "table" or kind == "userdata"
    end
    local function makeReport()
        local checks = {
            {"Drawing API", available(Drawing)},
            {"HTTP request", available((ExecutorEnv.syn and ExecutorEnv.syn.request) or (http and http.request) or http_request or request)},
            {"loadstring", type(loadstring) == "function"},
            {"readfile / writefile", type(readfile) == "function" and type(writefile) == "function"},
            {"isfile / makefolder", type(isfile) == "function" and type(makefolder) == "function"},
            {"setclipboard", type(setclipboard) == "function" or type(toclipboard) == "function"},
            {"getgenv", type(getgenv) == "function"},
            {"hookmetamethod", type(hookmetamethod) == "function"},
            {"identifyexecutor", type(identifyexecutor) == "function"},
        }
        local widgetCount = 0
        for _ in pairs(WidgetRegistry) do widgetCount += 1 end
        local lines = {
            "SiriusLoader diagnostics",
            "Executor: " .. executorName(),
            "PlaceId: " .. tostring(game.PlaceId),
            "JobId: " .. tostring(game.JobId),
            "Players: " .. tostring(#Players:GetPlayers()) .. "/" .. tostring(Players.MaxPlayers),
            "Widgets: " .. tostring(widgetCount),
            "Tracked child scripts: " .. tostring(#ChildScripts),
        }
        for _, check in ipairs(checks) do
            table.insert(lines, string.format("%s: %s", check[1], check[2] and "available" or "missing"))
        end
        return table.concat(lines, "\n")
    end
    local function refreshRuntime()
        local widgetCount = 0
        for _ in pairs(WidgetRegistry) do widgetCount += 1 end
        runtimeLabel.Text = "Executor: " .. executorName()
            .. " | Widgets: " .. tostring(widgetCount)
            .. " | Child scripts: " .. tostring(#ChildScripts)
    end
    local function refreshLog()
        local visible = {}
        for i = #logEntries, math.max(1, #logEntries - 39), -1 do
            local entry = logEntries[i]
            local include = logFilters[entry.kind] == true
            if include then
                table.insert(visible, string.format("[%s] %s  %s", entry.time, entry.kind, entry.message))
            end
        end
        logLabel.Text = #visible > 0 and table.concat(visible, "\n") or "Нет записей для выбранного фильтра."
        logUsage:Set(#logEntries, true)
    end
    UI_TABS.Diagnostics:Section("Журнал событий")
    UI_TABS.Diagnostics:MultiDropdown("Типы событий", {
        {id = "INFO", label = "Информация"},
        {id = "WARN", label = "Предупреждения"},
        {id = "ERROR", label = "Ошибки"},
    }, {"INFO", "WARN", "ERROR"}, function(values)
        logFilters = {INFO = false, WARN = false, ERROR = false}
        for _, value in ipairs(values) do logFilters[value] = true end
        refreshLog()
    end)
    UI_TABS.Diagnostics:Button("Скопировать журнал", function()
        local lines = {}
        for _, entry in ipairs(logEntries) do
            table.insert(lines, string.format("[%s] %s  %s", entry.time, entry.kind, entry.message))
        end
        local payload = #lines > 0 and table.concat(lines, "\n") or "SiriusLoader log is empty."
        local writer = setclipboard or toclipboard or (ExecutorEnv and ExecutorEnv.setclipboard)
        if type(writer) ~= "function" then error("Буфер обмена недоступен", 0) end
        writer(payload)
        Notify("Diagnostics", "Журнал скопирован (" .. tostring(#logEntries) .. " записей)", 2)
    end, true)
    UI_TABS.Diagnostics:Button("Очистить журнал", function()
        table.clear(logEntries)
        refreshLog()
        Notify("Diagnostics", "Журнал очищен", 2)
    end, true)
    UI_TABS.Diagnostics:Section("Проверка окружения")
    UI_TABS.Diagnostics:Button("Обновить диагностику", function()
        refreshRuntime()
        statusLabel.Text = makeReport()
        Notify("Diagnostics", "Проверка завершена", 2)
    end, true)
    UI_TABS.Diagnostics:Button("Скопировать отчёт окружения", function()
        local writer = setclipboard or toclipboard or (ExecutorEnv and ExecutorEnv.setclipboard)
        if type(writer) ~= "function" then error("Буфер обмена недоступен", 0) end
        writer(makeReport())
        Notify("Diagnostics", "Отчёт скопирован", 2)
    end, true)
    statusLabel.Text = makeReport()
    refreshRuntime()
    refreshLog()
    local logRefreshPending = false
    local function queueLogRefresh()
        if logRefreshPending or Unloading then return end
        logRefreshPending = true
        task.delay(0.15, function()
            logRefreshPending = false
            if not Unloading and ScreenGui and ScreenGui.Parent then refreshLog() end
        end)
    end

    local okLog, logService = pcall(function() return game:GetService("LogService") end)
    if okLog and logService then
        Add(logService.MessageOut:Connect(function(message, messageType)
            local kind = "INFO"
            local typeName = tostring(messageType)
            if typeName:find("Error") then kind = "ERROR"
            elseif typeName:find("Warning") then kind = "WARN" end
            table.insert(logEntries, {
                time = os.date("%H:%M:%S"),
                kind = kind,
                message = tostring(message):gsub("[\r\n]+", " "):sub(1, 260),
            })
            while #logEntries > logLimit do table.remove(logEntries, 1) end
            queueLogRefresh()
        end))
    else
        table.insert(logEntries, {time = os.date("%H:%M:%S"), kind = "WARN", message = "LogService.MessageOut недоступен"})
        refreshLog()
    end
    Add(RunService.Heartbeat:Connect(function(dt)
        diagnosticsClock += dt
        if diagnosticsClock >= 2 then
            diagnosticsClock = 0
            refreshRuntime()
        end
    end))
end)()
-- ==================== SETTINGS MODULE ====================
;(function()
local hiddenTabToggles = {}
UI_TABS.Settings:Section("Обновления")
UI_TABS.Settings:Button("Проверить обновления GitHub", function()
    local env = (ExecutorEnv) or _G
    local checker = env and env.SiriusCheckUpdates
    if type(checker) == "function" then
        task.spawn(checker)
    else
        Notify("Sirius Update", "Проверка ещё инициализируется. Попробуй через несколько секунд.", 3, true)
    end
end, true)
UI_TABS.Settings:Label("Интервал автоматической проверки обновлений")
local updateIntervals = {
    {label = "Никогда", seconds = 0},
    {label = "1 минута", seconds = 60},
    {label = "2 минуты", seconds = 120},
    {label = "5 минут", seconds = 300},
    {label = "10 минут", seconds = 600},
    {label = "15 минут", seconds = 900},
    {label = "30 минут", seconds = 1800},
    {label = "1 час", seconds = 3600},
}
local updateEnv = (ExecutorEnv) or _G
local configuredInterval = math.clamp(tonumber(Config.AutoUpdateInterval) or 120, 0, 3600)
local selectedIntervalIndex = 2
for i, option in ipairs(updateIntervals) do
    if option.seconds == configuredInterval then selectedIntervalIndex = i break end
end
updateEnv.SiriusUpdateInterval = updateIntervals[selectedIntervalIndex].seconds
local updateIntervalButton
local function updateIntervalLabel()
    local option = updateIntervals[selectedIntervalIndex]
    if updateIntervalButton and updateIntervalButton.Parent then
        updateIntervalButton.Text = "Интервал: " .. option.label
    end
end
updateIntervalButton = UI_TABS.Settings:Button("Интервал: " .. updateIntervals[selectedIntervalIndex].label, function()
    selectedIntervalIndex = selectedIntervalIndex % #updateIntervals + 1
    local option = updateIntervals[selectedIntervalIndex]
    updateEnv.SiriusUpdateInterval = option.seconds
    Config.AutoUpdateInterval = option.seconds
    SaveConfig()
    updateIntervalLabel()
    Notify("Автообновление", option.seconds == 0 and "Автоматические проверки отключены" or "Интервал: " .. option.label, 2, true)
end, true)


UI_TABS.Settings:Section("Светлая / тёмная тема")
local lightThemeToggle = UI_TABS.Settings:Toggle("☀ Светлая тема", Config.LightTheme, function(on)
    ApplyFullTheme(on)
    Config.LightTheme = on
    SaveConfig()
    Notify(on and "Светлая ☀" or "Тёмная 🌙",
           on and "Светлая тема включена" or "Тёмная тема включена", 2)
end, true)

UI_TABS.Settings:Section("Тема акцента")
local accentModeButton
local function setAccentModeSolid()
    MovementState.AccentState.accentMode = "solid"
    Config.AccentMode = "solid"
    if accentModeButton and accentModeButton.Parent then
        accentModeButton.Text = "Режим акцента: Однотонный"
    end
    if MovementState.AccentState.refreshAccentMode then MovementState.AccentState.refreshAccentMode() end
end
local presets = {
    {"Blue (по умолчанию)", Color3.fromRGB(114, 137, 218)},
    {"Neon Green", Color3.fromRGB(40, 220, 100)},
    {"Crimson Red", Color3.fromRGB(220, 50, 50)},
    {"Purple", Color3.fromRGB(150, 90, 230)},
    {"Orange", Color3.fromRGB(240, 150, 40)},
    {"Pink", Color3.fromRGB(235, 90, 170)},
    {"Cyan", Color3.fromRGB(50, 200, 230)},
}
for _, p in ipairs(presets) do
    UI_TABS.Settings:Button("Тема: " .. p[1], function()
        setAccentModeSolid()
        ApplyAccent(p[2], true)
    end, true)
end

UI_TABS.Settings:Section("Свой цвет (RGB)")
local rgb = {Config.Accent[1], Config.Accent[2], Config.Accent[3]}
local function applyRGB()
    setAccentModeSolid()
    ApplyAccent(Color3.fromRGB(rgb[1], rgb[2], rgb[3]), false)
end
local sR = UI_TABS.Settings:Slider("Красный (R)", 0, 255, rgb[1], function(v) rgb[1] = v applyRGB() end)
local sG = UI_TABS.Settings:Slider("Зелёный (G)", 0, 255, rgb[2], function(v) rgb[2] = v applyRGB() end)
local sB = UI_TABS.Settings:Slider("Синий (B)", 0, 255, rgb[3], function(v) rgb[3] = v applyRGB() end)
sR.OnRelease, sG.OnRelease, sB.OnRelease = SaveConfig, SaveConfig, SaveConfig
UI_TABS.Settings:ColorPicker("Точный цвет акцента", Color3.fromRGB(rgb[1], rgb[2], rgb[3]), function(color)
    setAccentModeSolid()
    ApplyAccent(color, true)
    rgb = {math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5)}
    sR:Set(rgb[1], true)
    sG:Set(rgb[2], true)
    sB:Set(rgb[3], true)
end)


UI_TABS.Settings:Section("Кастомизация оформления")
MovementState.AccentState.gradientSpeed = math.clamp(tonumber(Config.GradientSpeed) or MovementState.AccentState.gradientSpeed or 1, 0.05, 2)
local function accentModeLabel(mode)
    local labels = {
        solid = "Однотонный",
        rainbow = "Радужный",
        gradient = "Градиент",
    }
    return labels[mode] or "Однотонный"
end
if MovementState.AccentState.accentMode ~= "solid" and MovementState.AccentState.accentMode ~= "rainbow" and MovementState.AccentState.accentMode ~= "gradient" then
    MovementState.AccentState.accentMode = "solid"
end
accentModeButton = UI_TABS.Settings:Button("Режим акцента: " .. accentModeLabel(MovementState.AccentState.accentMode), function()
    local modes = {"solid", "rainbow", "gradient"}
    local index = table.find(modes, MovementState.AccentState.accentMode) or 1
    MovementState.AccentState.accentMode = modes[index % #modes + 1]
    Config.AccentMode = MovementState.AccentState.accentMode
    if accentModeButton and accentModeButton.Parent then
        accentModeButton.Text = "Режим акцента: " .. accentModeLabel(MovementState.AccentState.accentMode)
    end
    MovementState.AccentState.refreshAccentMode()
    SaveConfig()
    Notify("Оформление", "Режим: " .. accentModeLabel(MovementState.AccentState.accentMode), 2)
end)
local gradABox = UI_TABS.Settings:Input("Первый цвет градиента (#RRGGBB)", "#000000", function(t)
    local c = MovementState.AccentState.parseHexColor(t)
    if c then
        MovementState.AccentState.gradientA = {math.floor(c.R*255), math.floor(c.G*255), math.floor(c.B*255)}
        Config.GradientA = MovementState.AccentState.gradientA
        if MovementState.AccentState.accentMode == "gradient" then MovementState.AccentState.refreshAccentMode() end
        SaveConfig()
    end
end)
local gradBBox = UI_TABS.Settings:Input("Второй цвет градиента (#RRGGBB)", "#FFFFFF", function(t)
    local c = MovementState.AccentState.parseHexColor(t)
    if c then
        MovementState.AccentState.gradientB = {math.floor(c.R*255), math.floor(c.G*255), math.floor(c.B*255)}
        Config.GradientB = MovementState.AccentState.gradientB
        if MovementState.AccentState.accentMode == "gradient" then MovementState.AccentState.refreshAccentMode() end
        SaveConfig()
    end
end)
local gradientSpeedSlider = UI_TABS.Settings:Slider("Скорость смены цвета", 0.05, 2, MovementState.AccentState.gradientSpeed, function(v)
    MovementState.AccentState.gradientSpeed = v Config.GradientSpeed = v SaveConfig()
end, 2)
 
-- Визуальная палитра для двух точек градиента. HEX-поля остаются как точный ввод.
local gradientPaletteButton
local activeGradientPaletteCleanup = nil
OnUnload(function()
    if activeGradientPaletteCleanup then
        pcall(activeGradientPaletteCleanup)
        activeGradientPaletteCleanup = nil
    end
end)
local function openGradientPalette(anchorButton)
    if ScreenGui:FindFirstChild("SiriusGradientPaletteOverlay") then return end

    -- Локальный конвертер внутри палитры: colorFromRGB объявлен в другом
    -- блоке видимости и из этой функции может быть недоступен.
    local function paletteColorFromRGB(t)
        t = type(t) == "table" and t or {0, 0, 0}
        return Color3.fromRGB(
            math.clamp(tonumber(t[1]) or 0, 0, 255),
            math.clamp(tonumber(t[2]) or 0, 0, 255),
            math.clamp(tonumber(t[3]) or 0, 0, 255)
        )
    end

    local function paletteTween(object, duration, properties, style, direction)
        if TweenService and object and object.Parent then
            local ok, tweenObject = pcall(function()
                return TweenService:Create(object, TweenInfo.new(
                    duration,
                    style or Enum.EasingStyle.Quad,
                    direction or Enum.EasingDirection.Out
                ), properties)
            end)
            if ok and tweenObject then
                tweenObject:Play()
                return tweenObject
            end
        end
        for property, value in pairs(properties) do
            pcall(function() object[property] = value end)
        end
        return nil
    end
    local selected = "A"
    local startColor = paletteColorFromRGB(MovementState.AccentState.gradientA)
    local draftColor = startColor
    local h, sat, val = draftColor:ToHSV()
    local opacity = math.clamp(tonumber(Config.GradientOpacity) or 1, 0, 1)
    local dragging = nil
    local activePaletteTouch = nil
    local closing = false

    local overlay = New("TextButton", {
        Name = "SiriusGradientPaletteOverlay", Text = "", AutoButtonColor = false,
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 800, Modal = true,
    }, ScreenGui)
    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local anchorPos = anchorButton and anchorButton.AbsolutePosition or Vector2.new(18, 18)
    local anchorSize = anchorButton and anchorButton.AbsoluteSize or Vector2.new(0, 0)
    local popupWidth, popupHeight = 390, 410
    local requestedScale = math.clamp(tonumber(Config.GradientPaletteScale) or 0.84, 0.55, 1.1)
    local fitScale = math.min((viewport.X - 16) / popupWidth, (viewport.Y - 16) / popupHeight)
    local paletteScale = math.clamp(math.min(requestedScale, fitScale), 0.55, 1.1)
    local scaledWidth, scaledHeight = popupWidth * paletteScale, popupHeight * paletteScale
    -- Открываем справа от кнопки; если справа не помещается, ставим слева.
    local popupX = anchorPos.X + anchorSize.X + 12
    if popupX + scaledWidth > viewport.X - 8 then popupX = anchorPos.X - scaledWidth - 12 end
    popupX = math.clamp(popupX, 8, math.max(8, viewport.X - scaledWidth - 8))
    local popupY = math.clamp(anchorPos.Y + anchorSize.Y * 0.5 - scaledHeight * 0.5, 8,
        math.max(8, viewport.Y - scaledHeight - 8))
    local card = New("Frame", {
        AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(popupX, popupY),
        Size = UDim2.new(0, popupWidth, 0, popupHeight), BackgroundColor3 = Theme.Top,
        BorderSizePixel = 0, ZIndex = 801,
    }, overlay)
    Round(card, 16)
    New("UIStroke", {Color = Theme.Accent, Transparency = 0.35, Thickness = 1.4}, card)
    local scale = New("UIScale", {Scale = paletteScale}, card)
    paletteTween(scale, 0.22, {Scale = paletteScale}, Enum.EasingStyle.Back)

    local function label(parent, text, pos, size, color, textSize, bold)
        return New("TextLabel", {BackgroundTransparency=1, Position=pos, Size=size,
            Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham, Text=text,
            TextColor3=color or Theme.Text, TextSize=textSize or 12,
            TextXAlignment=Enum.TextXAlignment.Left, ZIndex=803}, parent)
    end
    local titleLabel = label(card, "ЦВЕТОВАЯ ПАЛИТРА", UDim2.new(0,18,0,13), UDim2.new(1,-150,0,22), Theme.Text, 15, true)
    titleLabel.Active = true
    local sizeDown = New("TextButton", {Text="−", Font=Enum.Font.GothamBold, TextSize=16,
        TextColor3=Theme.Text, BackgroundColor3=Theme.Element, BorderSizePixel=0,
        Position=UDim2.new(1,-108,0,10), Size=UDim2.new(0,26,0,30), ZIndex=804}, card)
    Round(sizeDown, 8)
    local sizeUp = New("TextButton", {Text="+", Font=Enum.Font.GothamBold, TextSize=16,
        TextColor3=Theme.Text, BackgroundColor3=Theme.Element, BorderSizePixel=0,
        Position=UDim2.new(1,-76,0,10), Size=UDim2.new(0,26,0,30), ZIndex=804}, card)
    Round(sizeUp, 8)
    local close = New("TextButton", {Text="×", Font=Enum.Font.GothamBold, TextSize=20,
        TextColor3=Theme.SubText, BackgroundColor3=Theme.Element, BorderSizePixel=0,
        Position=UDim2.new(1,-42,0,10), Size=UDim2.new(0,30,0,30), ZIndex=804}, card)
    Round(close, 9)
    local paletteDragging, dragStart, dragOrigin, dragInput, paletteTouch = false, nil, nil, nil, nil
    titleLabel.InputBegan:Connect(function(input)
        if not paletteDragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            paletteDragging = true
            dragStart = input.Position
            dragOrigin = card.Position
            dragInput = input
            paletteTouch = input.UserInputType == Enum.UserInputType.Touch and input or nil
        end
    end)
    titleLabel.InputChanged:Connect(function(input)
        local mouseMove = paletteTouch == nil and input.UserInputType == Enum.UserInputType.MouseMovement
        local touchMove = paletteTouch ~= nil and input.UserInputType == Enum.UserInputType.Touch and input == paletteTouch
        if paletteDragging and (mouseMove or touchMove) then dragInput = input end
    end)
    local paletteMoveConn = UIS.InputChanged:Connect(function(input)
        if paletteDragging and input == dragInput and dragStart and dragOrigin then
            local delta = input.Position - dragStart
            local nx = math.clamp(dragOrigin.X.Offset + delta.X, 8, math.max(8, viewport.X - scaledWidth - 8))
            local ny = math.clamp(dragOrigin.Y.Offset + delta.Y, 8, math.max(8, viewport.Y - scaledHeight - 8))
            card.Position = UDim2.fromOffset(nx, ny)
        end
    end)
    local paletteEndConn = UIS.InputEnded:Connect(function(input)
        local mouseReleased = paletteTouch == nil and input.UserInputType == Enum.UserInputType.MouseButton1
        local touchReleased = paletteTouch ~= nil and input == paletteTouch
        if paletteDragging and (mouseReleased or touchReleased) then
            paletteDragging, dragInput, paletteTouch = false, nil, nil
        end
    end)
    local function changePaletteScale(delta)
        paletteScale = math.clamp(math.min(paletteScale + delta, fitScale), 0.55, 1.1)
        Config.GradientPaletteScale = paletteScale
        SaveConfig()
        scale.Scale = paletteScale
        scaledWidth, scaledHeight = popupWidth * paletteScale, popupHeight * paletteScale
        local pos = card.Position
        card.Position = UDim2.fromOffset(
            math.clamp(pos.X.Offset, 8, math.max(8, viewport.X - scaledWidth - 8)),
            math.clamp(pos.Y.Offset, 8, math.max(8, viewport.Y - scaledHeight - 8))
        )
    end
    sizeDown.MouseButton1Click:Connect(function() changePaletteScale(-0.05) end)
    sizeUp.MouseButton1Click:Connect(function() changePaletteScale(0.05) end)

    local tabA = New("TextButton", {Text="ЦВЕТ 1", Font=Enum.Font.GothamBold, TextSize=11,
        TextColor3=Theme.Text, BackgroundColor3=Theme.Accent, BorderSizePixel=0,
        Position=UDim2.new(0,18,0,48), Size=UDim2.new(0,100,0,30), ZIndex=803}, card)
    Round(tabA, 8)
    local tabB = New("TextButton", {Text="ЦВЕТ 2", Font=Enum.Font.GothamBold, TextSize=11,
        TextColor3=Theme.Text, BackgroundColor3=Theme.Element, BorderSizePixel=0,
        Position=UDim2.new(0,126,0,48), Size=UDim2.new(0,100,0,30), ZIndex=803}, card)
    Round(tabB, 8)

    local sv = New("TextButton", {Text="", AutoButtonColor=false, BackgroundColor3=Color3.new(1,1,1),
        Position=UDim2.new(0,18,0,91), Size=UDim2.new(0,270,0,154), ZIndex=802}, card)
    Round(sv, 9)
    local white = New("Frame", {BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0,
        Size=UDim2.new(1,0,1,0), ZIndex=803}, sv)
    Round(white, 9)
    New("UIGradient", {Color=ColorSequence.new(Color3.new(1,1,1),Color3.new(1,1,1)),
        Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)}),
        Rotation=0}, white)
    local hueLayer = New("Frame", {BackgroundColor3=Color3.new(1,0,0), BorderSizePixel=0,
        Size=UDim2.new(1,0,1,0), ZIndex=804}, sv)
    Round(hueLayer, 9)
    New("UIGradient", {Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),
        ColorSequenceKeypoint.new(1,Color3.new(1,1,1))}), Transparency=NumberSequence.new(1)}, hueLayer)
    local colorLayer = New("Frame", {BackgroundColor3=Color3.new(1,0,0), BackgroundTransparency=0,
        BorderSizePixel=0, Size=UDim2.new(1,0,1,0), ZIndex=805}, sv)
    Round(colorLayer, 9)
    New("UIGradient", {Color=ColorSequence.new(Color3.new(1,1,1),Color3.new(1,1,1)),
        Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)}),
        Rotation=0}, colorLayer)
    local darkLayer = New("Frame", {BackgroundColor3=Color3.new(0,0,0), BackgroundTransparency=0,
        BorderSizePixel=0, Size=UDim2.new(1,0,1,0), ZIndex=806}, sv)
    Round(darkLayer, 9)
    New("UIGradient", {Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,0)}),
        Rotation=90}, darkLayer)
    local selector = New("Frame", {BackgroundTransparency=1, BorderSizePixel=0,
        Size=UDim2.new(0,12,0,12), AnchorPoint=Vector2.new(0.5,0.5), ZIndex=808}, sv)
    New("UICorner", {CornerRadius=UDim.new(1,0)}, selector)
    New("UIStroke", {Color=Color3.new(1,1,1), Thickness=2}, selector)

    local hueBar = New("TextButton", {Text="", AutoButtonColor=false, BackgroundColor3=Color3.new(1,1,1),
        Position=UDim2.new(0,300,0,91), Size=UDim2.new(0,22,0,154), ZIndex=802}, card)
    Round(hueBar, 8)
    New("UIGradient", {Rotation=90, Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(255,0,0)),
        ColorSequenceKeypoint.new(0.17,Color3.fromRGB(255,255,0)),
        ColorSequenceKeypoint.new(0.33,Color3.fromRGB(0,255,0)),
        ColorSequenceKeypoint.new(0.5,Color3.fromRGB(0,255,255)),
        ColorSequenceKeypoint.new(0.67,Color3.fromRGB(0,0,255)),
        ColorSequenceKeypoint.new(0.83,Color3.fromRGB(255,0,255)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(255,0,0)),
    })}, hueBar)
    local hueMark = New("Frame", {BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0,
        Size=UDim2.new(1,0,0,4), ZIndex=809}, hueBar)
    New("UIStroke", {Color=Color3.fromRGB(25,25,30), Thickness=1}, hueMark)

    label(card, "ПРОШЛЫЙ", UDim2.new(0,18,0,257), UDim2.new(0,100,0,16), Theme.SubText, 9, true)
    label(card, "НОВЫЙ", UDim2.new(0,132,0,257), UDim2.new(0,100,0,16), Theme.SubText, 9, true)
    local oldSwatch = New("Frame", {BackgroundColor3=startColor, BorderSizePixel=0,
        Position=UDim2.new(0,18,0,276), Size=UDim2.new(0,100,0,30), ZIndex=803}, card)
    Round(oldSwatch, 7)
    local newSwatch = New("Frame", {BackgroundColor3=draftColor, BorderSizePixel=0,
        Position=UDim2.new(0,132,0,276), Size=UDim2.new(0,100,0,30), ZIndex=803}, card)
    Round(newSwatch, 7)
    local hexLabel = label(card, "#FFFFFF", UDim2.new(0,245,0,280), UDim2.new(0,125,0,22), Theme.Text, 12, true)

    label(card, "ПРОЗРАЧНОСТЬ", UDim2.new(0,18,0,316), UDim2.new(0,130,0,16), Theme.SubText, 9, true)
    local alphaBar = New("TextButton", {Text="", AutoButtonColor=false, BackgroundColor3=draftColor,
        Position=UDim2.new(0,18,0,337), Size=UDim2.new(0,240,0,10), ZIndex=803}, card)
    Round(alphaBar, 5)
    New("UIGradient", {Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)})}, alphaBar)
    local alphaFill = New("Frame", {BackgroundColor3=Theme.Accent, BorderSizePixel=0,
        Size=UDim2.new(opacity,0,1,0), ZIndex=804}, alphaBar)
    Round(alphaFill, 5)
    local alphaValue = label(card, tostring(math.floor(opacity*100+0.5)).."%", UDim2.new(0,270,0,331), UDim2.new(0,60,0,20), Theme.Text, 11, true)

    local apply = New("TextButton", {Text="Применить", Font=Enum.Font.GothamBold, TextSize=12,
        TextColor3=Color3.new(1,1,1), BackgroundColor3=Theme.Accent, BorderSizePixel=0,
        Position=UDim2.new(1,-126,1,-48), Size=UDim2.new(0,108,0,32), ZIndex=804}, card)
    Round(apply, 9)
    local cancel = New("TextButton", {Text="Отмена", Font=Enum.Font.Gotham, TextSize=11,
        TextColor3=Theme.SubText, BackgroundColor3=Theme.Element, BorderSizePixel=0,
        Position=UDim2.new(0,18,1,-48), Size=UDim2.new(0,90,0,32), ZIndex=804}, card)
    Round(cancel, 9)

    local function refreshPreview()
        draftColor = Color3.fromHSV(h, sat, val)
        colorLayer.BackgroundColor3 = Color3.fromHSV(h,1,1)
        selector.Position = UDim2.new(sat,0,1-val,0)
        hueMark.Position = UDim2.new(0,0,h, -2)
        newSwatch.BackgroundColor3 = draftColor
        hexLabel.Text = string.format("#%02X%02X%02X", math.floor(draftColor.R*255+0.5),
            math.floor(draftColor.G*255+0.5), math.floor(draftColor.B*255+0.5))
        alphaBar.BackgroundColor3 = draftColor
        alphaFill.Size = UDim2.new(opacity,0,1,0)
        alphaValue.Text = tostring(math.floor(opacity*100+0.5)).."%"
    end
    local function selectEndpoint(which)
        selected = which
        startColor = paletteColorFromRGB(which == "A" and MovementState.AccentState.gradientA or MovementState.AccentState.gradientB)
        draftColor = startColor
        h,sat,val = draftColor:ToHSV()
        oldSwatch.BackgroundColor3 = startColor
        tabA.BackgroundColor3 = which == "A" and Theme.Accent or Theme.Element
        tabB.BackgroundColor3 = which == "B" and Theme.Accent or Theme.Element
        refreshPreview()
    end
    local function setSV(input)
        local size = sv.AbsoluteSize
        if size.X <= 0 or size.Y <= 0 then return end
        local p = math.clamp((input.Position.X-sv.AbsolutePosition.X)/size.X,0,1)
        local q = math.clamp((input.Position.Y-sv.AbsolutePosition.Y)/size.Y,0,1)
        sat, val = p, 1-q
        refreshPreview()
    end
    local function setHue(input)
        local height = hueBar.AbsoluteSize.Y
        if height <= 0 then return end
        h = math.clamp((input.Position.Y-hueBar.AbsolutePosition.Y)/height,0,1)
        refreshPreview()
    end
    local function setOpacity(input)
        local width = alphaBar.AbsoluteSize.X
        if width <= 0 then return end
        opacity = math.clamp((input.Position.X-alphaBar.AbsolutePosition.X)/width,0,1)
        refreshPreview()
    end
    local function beginPaletteDrag(kind, input, update)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if dragging then return end
        dragging = kind
        activePaletteTouch = input.UserInputType == Enum.UserInputType.Touch and input or nil
        update(input)
    end
    sv.InputBegan:Connect(function(input) beginPaletteDrag("sv", input, setSV) end)
    hueBar.InputBegan:Connect(function(input) beginPaletteDrag("hue", input, setHue) end)
    alphaBar.InputBegan:Connect(function(input) beginPaletteDrag("alpha", input, setOpacity) end)
    local moveConn = UIS.InputChanged:Connect(function(input)
        if not dragging then return end
        local isMouseMove = input.UserInputType == Enum.UserInputType.MouseMovement and activePaletteTouch == nil
        local isActiveTouch = input.UserInputType == Enum.UserInputType.Touch and input == activePaletteTouch
        if not isMouseMove and not isActiveTouch then return end
        if dragging == "sv" then setSV(input)
        elseif dragging == "hue" then setHue(input)
        elseif dragging == "alpha" then setOpacity(input) end
    end)
    local endConn = UIS.InputEnded:Connect(function(input)
        if (input.UserInputType == Enum.UserInputType.MouseButton1 and activePaletteTouch == nil)
            or (input.UserInputType == Enum.UserInputType.Touch and input == activePaletteTouch) then
            dragging, activePaletteTouch = nil, nil
        end
    end)
    local function closePicker()
        if closing then return end
        closing=true
        moveConn:Disconnect()
        endConn:Disconnect()
        paletteMoveConn:Disconnect()
        paletteEndConn:Disconnect()
        paletteTween(card,0.16,{Position=card.Position + UDim2.fromOffset(0, 10)},Enum.EasingStyle.Quad,Enum.EasingDirection.In)
        local shrink = paletteTween(scale,0.16,{Scale=0.94},Enum.EasingStyle.Quad,Enum.EasingDirection.In)
        if shrink then shrink.Completed:Wait() end
        if overlay.Parent then overlay:Destroy() end
        activeGradientPaletteCleanup = nil
    end
    activeGradientPaletteCleanup = function()
        if closing then return end
        closing = true
        for _, connection in ipairs({moveConn, endConn, paletteMoveConn, paletteEndConn}) do
            if connection then pcall(function() connection:Disconnect() end) end
        end
        if overlay and overlay.Parent then pcall(function() overlay:Destroy() end) end
    end
    tabA.MouseButton1Click:Connect(function() selectEndpoint("A") end)
    tabB.MouseButton1Click:Connect(function() selectEndpoint("B") end)
    close.MouseButton1Click:Connect(closePicker)
    cancel.MouseButton1Click:Connect(closePicker)
    overlay.MouseButton1Click:Connect(closePicker)
    apply.MouseButton1Click:Connect(function()
        local target = {math.floor(draftColor.R*255+0.5),math.floor(draftColor.G*255+0.5),math.floor(draftColor.B*255+0.5)}
        if selected=="A" then MovementState.AccentState.gradientA=target Config.GradientA=target else MovementState.AccentState.gradientB=target Config.GradientB=target end
        Config.GradientOpacity=opacity
        if MovementState.AccentState.accentMode=="gradient" then MovementState.AccentState.refreshAccentMode() end
        SaveConfig()
        closePicker()
    end)
    refreshPreview()
end
gradientPaletteButton = UI_TABS.Settings:Button("🎨 Открыть палитру цветов", function()
    local ok, err = xpcall(function()
        if type(openGradientPalette) ~= "function" then
            error("openGradientPalette не является функцией", 0)
        end
        openGradientPalette(gradientPaletteButton)
    end, function(message)
        local trace = (debug and debug.traceback) and debug.traceback(tostring(message), 2) or tostring(message)
        return trace
    end)
    if not ok then
        warn("[SiriusLoader Palette] " .. tostring(err))
        pcall(function()
            Notify("Ошибка палитры", tostring(err):sub(1, 220), 5, true)
        end)
    end
end)

local gradientConn
-- Используем общий state из MISC, чтобы палитра и цикл акцента видели одни значения.
MovementState.AccentState.gradientSpeed = tonumber(Config.GradientSpeed) or MovementState.AccentState.gradientSpeed or 1
local function accentColorFromRGB(rgb)
    rgb = type(rgb) == "table" and rgb or {255, 255, 255}
    return Color3.fromRGB(
        math.clamp(tonumber(rgb[1]) or 255, 0, 255),
        math.clamp(tonumber(rgb[2]) or 255, 0, 255),
        math.clamp(tonumber(rgb[3]) or 255, 0, 255)
    )
end
MovementState.AccentState.refreshAccentMode = function()
    if MovementState.AccentState.accentMode == "solid" then
        MovementState.AccentState.updateAccentGradients(nil, nil, true)
        return
    end
    if MovementState.AccentState.accentMode == "gradient" then
        MovementState.AccentState.updateAccentGradients(accentColorFromRGB(MovementState.AccentState.gradientA), accentColorFromRGB(MovementState.AccentState.gradientB), false)
    end
end
MovementState.AccentState.refreshAccentMode()
gradientConn = RunService.Heartbeat:Connect(function(dt)
    if MovementState.AccentState.accentMode == "rainbow" then
        MovementState.AccentState.gradientClock = MovementState.AccentState.gradientClock + (tonumber(dt) or 0) * (tonumber(MovementState.AccentState.gradientSpeed) or 1)
        local hue = (MovementState.AccentState.gradientClock * 0.12) % 1
        MovementState.AccentState.updateAccentGradients(Color3.fromHSV(hue, 0.85, 1), Color3.fromHSV((hue + 0.22) % 1, 0.85, 1), false)
    end
end)
OnUnload(function() if gradientConn then gradientConn:Disconnect() end end)
UI_TABS.Settings:Button("Случайный цвет интерфейса", function()
    -- Полностью случайный RGB/HEX, включая тёмные и нейтральные оттенки.
    local r, g, b = math.random(0, 255), math.random(0, 255), math.random(0, 255)
    local color = Color3.fromRGB(r, g, b)
    local hex = string.format("#%02X%02X%02X", r, g, b)
    setAccentModeSolid()
    ApplyAccent(color, true)
    Notify("Случайный HEX", hex, 3, true)
end)

UI_TABS.Settings:Section("Стиль интерфейса")
UI_TABS.Settings:Label("Выбери оформление меню. Стиль сохранится и применится после перезапуска скрипта.")
local uiStyleStatus
UI_TABS.Settings:Button("Dashboard · карточки и боковая навигация", function()
    Config.InterfaceStyle = "dashboard"
    Config.InterfaceStyleVersion = 4
    if uiStyleStatus then uiStyleStatus.Text = "Выбранный стиль: Dashboard · нужен перезапуск" end
    SaveConfig()
    Notify("Стиль интерфейса", "Dashboard сохранён. Перезапусти SiriusLoader для применения.", 4, true)
end, true)
UI_TABS.Settings:Button("Classic · прежний компактный вид", function()
    Config.InterfaceStyle = "classic"
    Config.InterfaceStyleVersion = 4
    if uiStyleStatus then uiStyleStatus.Text = "Выбранный стиль: Classic · нужен перезапуск" end
    SaveConfig()
    Notify("Стиль интерфейса", "Классический стиль сохранён. Перезапусти SiriusLoader для применения.", 4, true)
end, true)
uiStyleStatus = UI_TABS.Settings:Label("Текущий стиль: " .. (dashboardMode and "Dashboard" or "Classic"))

local menuAnimationNames = {
    book = "Раскрытие",
    zoom = "Масштаб",
    slide = "Сдвиг",
    fade = "Плавное появление",
    none = "Без анимации",
}
UI_TABS.Settings:Section("Режим анимаций")
local animationProfileControl = UI_TABS.Settings:SegmentedControl("Профиль анимаций", {
    {id = "smooth", label = VisualText("Плавный · Smooth", "Smooth")},
    {id = "snappy", label = VisualText("Чёткий · Snappy", "Snappy")},
    {id = "minimal", label = VisualText("Минимальный · Minimal", "Minimal")},
}, Config.MenuAnimationMode, function(value)
    Config.MenuAnimationMode = value
    SaveConfig()
    Notify("Режим анимаций", value == "smooth" and "Плавный" or (value == "snappy" and "Чёткий" or "Минимальный"), 2, true)
end)
UI_TABS.Settings:Label(VisualText(
    "Smooth — плавные переходы. Snappy — быстрые и отзывчивые. Minimal — короткое появление без эффектов раскрытия.",
    "Smooth — fluid transitions. Snappy — fast and responsive. Minimal — short fade with reduced motion."
))
local menuAnimationOrder = {"book", "zoom", "slide", "fade", "none"}
local menuAnimationControl
local function updateMenuAnimationButton()
    if menuAnimationControl then
        menuAnimationControl:Set(Config.MenuAnimation, true)
    end
end
menuAnimationControl = UI_TABS.Settings:SegmentedControl("Анимация меню", {
    {id = "book", label = VisualText("Раскрытие", "Unfold")},
    {id = "zoom", label = VisualText("Масштаб", "Zoom")},
    {id = "slide", label = VisualText("Сдвиг", "Slide")},
    {id = "fade", label = VisualText("Плавное появление", "Fade")},
    {id = "none", label = VisualText("Без анимации", "None")},
}, Config.MenuAnimation, function(value)
    Config.MenuAnimation = value
    SaveConfig()
    Notify("Анимация меню", menuAnimationNames[Config.MenuAnimation], 2, true)
end)
UI_TABS.Settings:Label("Стиль появления и скрытия меню.")

UI_TABS.Settings:Section("Размытие фона")
local menuBlurToggle = UI_TABS.Settings:Toggle(VisualText("Размытие за меню", "Blur behind menu"), Config.MenuBlurEnabled, function(on)
    Config.MenuBlurEnabled = on
    SetMenuBlur(uiVisible)
    SaveConfig()
end, true)
local menuBlurSlider = UI_TABS.Settings:Slider(VisualText("Сила размытия", "Blur strength"), 0, 56, Config.MenuBlurSize, function(v)
    Config.MenuBlurSize = v
    if uiVisible and Config.MenuBlurEnabled then SetMenuBlur(true) end
end, 0)
menuBlurSlider.OnRelease = SaveConfig
UI_TABS.Settings:Label(VisualText("Размытие включается только пока меню открыто.", "Blur is active only while the menu is open."))

UI_TABS.Settings:Section("Внешний вид окна")
local sT = UI_TABS.Settings:Slider("Прозрачность фона", 0, 0.85, Config.Transparency, function(v)
    Config.Transparency = v
    MainFrame.BackgroundTransparency = v
    WallpaperTint.BackgroundColor3 = isLightTheme and Color3.fromRGB(242, 245, 251) or THEMES.dark.Background
    WallpaperTint.BackgroundTransparency = math.clamp(0.42 + v * 0.5, 0.42, 0.9)
end, 2)
sT.OnRelease = SaveConfig
local sS = UI_TABS.Settings:Slider("Масштаб интерфейса", isMobile and 0.75 or 0.6,
    isMobile and 1.0 or desktopBounds.scaleLimit, isMobile and math.min(Config.Scale, 1) or Config.Scale, function(v)
    Config.Scale = v
    MainScale.Scale = isMobile and math.min(v, 1) or v
end, 2)
sS.OnRelease = SaveConfig
local menuWidthMinimum = isMobile and mobileMinWidth or (dashboardTwoColumns and 760 or 420)
local sW = UI_TABS.Settings:Slider("Ширина меню", menuWidthMinimum,
    isMobile and mobileMaxWidth or desktopBounds.maxWidth, frameWidth, function(v)
    frameWidth = math.floor(v)
    Config.MenuWidth = frameWidth
    Tween(MainFrame, 0.18, {Size = UDim2.new(0, frameWidth, 0, MainFrame.Size.Y.Offset)})
end)
sW.OnRelease = function()
    if isMobile then
        mobilePreferredWidth = frameWidth
        mobileWidthAutoFit = frameWidth >= mobileMaxWidth - 2
    end
    SaveConfig()
    ClampFrameToScreen(MainFrame)
end
local sH = UI_TABS.Settings:Slider("Высота меню", isMobile and mobileMinHeight or 340,
    isMobile and mobileMaxHeight or desktopBounds.maxHeight, frameHeight, function(v)
    frameHeight = math.floor(v)
    Config.MenuHeight = frameHeight
    if not minimized then Tween(MainFrame, 0.18, {Size = UDim2.new(0, frameWidth, 0, frameHeight)}) end
end)
sH.OnRelease = function()
    if isMobile then
        local viewportHeight = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y or bootViewport.Y
        mobilePreferredHeightRatio = frameHeight / math.max(viewportHeight, 1)
    end
    SaveConfig()
    ClampFrameToScreen(MainFrame)
end

if isMobile then
    local mobileViewportConn
    local mobileCameraConn

    local function refreshMobileViewport()
        local camera = workspace.CurrentCamera
        if not camera or not MainFrame or not MainFrame.Parent then return end
        local viewport = camera.ViewportSize
        if viewport.X < 160 or viewport.Y < 160 then return end

        local oldMaxWidth = mobileMaxWidth
        mobileMaxWidth = math.max(200, viewport.X - 16)
        mobileMinWidth = math.min(240, mobileMaxWidth)
        mobileMaxHeight = math.max(160, viewport.Y - 72)
        mobileMinHeight = math.min(240, mobileMaxHeight)
        mobileDefaultWidth = mobileMaxWidth
        mobileDefaultHeight = math.clamp(math.floor(viewport.Y * 0.78), mobileMinHeight, mobileMaxHeight)

        if mobileWidthAutoFit or frameWidth >= oldMaxWidth - 2 then
            frameWidth = mobileMaxWidth
            mobileWidthAutoFit = true
        else
            frameWidth = math.clamp(mobilePreferredWidth, mobileMinWidth, mobileMaxWidth)
        end
        frameHeight = math.clamp(
            math.floor(mobilePreferredHeightRatio * viewport.Y),
            mobileMinHeight,
            mobileMaxHeight
        )

        bootViewport = viewport
        Config.MenuWidth, Config.MenuHeight = frameWidth, frameHeight
        sW:SetBounds(mobileMinWidth, mobileMaxWidth)
        sH:SetBounds(mobileMinHeight, mobileMaxHeight)
        sW:Set(frameWidth, true)
        sH:Set(frameHeight, true)

        local fitScale = math.min(
            1,
            (viewport.X - 16) / math.max(frameWidth, 1),
            (viewport.Y - 72) / math.max(frameHeight, 1)
        )
        MainScale.Scale = math.min(Config.Scale or 1, fitScale)
        local targetHeight = minimized and MainFrame.Size.Y.Offset or frameHeight
        MainFrame.Size = UDim2.fromOffset(frameWidth, targetHeight)
        MainFrame.Position = UDim2.fromScale(0.5, 0.5)
        NotifyHolder.Size = UDim2.new(0, math.max(180, math.min(300, viewport.X - 24)), 1, -70)
        task.defer(function()
            if MainFrame and MainFrame.Parent then ClampFrameToScreen(MainFrame) end
        end)
    end

    local function bindMobileCamera(camera)
        if mobileViewportConn then
            pcall(function() mobileViewportConn:Disconnect() end)
            mobileViewportConn = nil
        end
        if camera then
            mobileViewportConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshMobileViewport)
        end
        refreshMobileViewport()
    end

    bindMobileCamera(workspace.CurrentCamera)
    mobileCameraConn = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        bindMobileCamera(workspace.CurrentCamera)
    end)
    OnUnload(function()
        if mobileViewportConn then mobileViewportConn:Disconnect() mobileViewportConn = nil end
        if mobileCameraConn then mobileCameraConn:Disconnect() mobileCameraConn = nil end
    end)
end

local notificationsToggle = UI_TABS.Settings:Toggle("Уведомления", Config.Notifications, function(v) Config.Notifications = v SaveConfig() end, true)

UI_TABS.Settings:Section("Обои и фон")
local wallpaperFileBox = UI_TABS.Settings:Input("Файл обоев", "Путь к PNG/JPG в папке executor", function(value)
    Config.WallpaperFilePath = value
    Config.WallpaperId, Config.WallpaperSpriteId = "", ""
end)
wallpaperFileBox.Text = Config.WallpaperFilePath or ""
UI_TABS.Settings:Label("Локальный файл: положи PNG/JPG в папку executor и укажи путь. Нужен getcustomasset/getsynasset.")
local wallpaperAnimatedToggle = UI_TABS.Settings:Toggle("Файл — анимированный спрайт-лист 4×4", Config.WallpaperFileAnimated or false, function(v)
    Config.WallpaperFileAnimated = v
    ApplyWallpaper()
    SaveConfig()
end, true)
UI_TABS.Settings:Button("Применить файл обоев", function()
    Config.WallpaperFilePath = wallpaperFileBox.Text
    Config.WallpaperId, Config.WallpaperSpriteId = "", ""
    local getter = getcustomasset or getsynasset
    if not getter then Notify("Обои", "Executor не поддерживает локальные assets", 4, true) return end
    local ok, asset = pcall(getter, Config.WallpaperFilePath)
    if not ok or type(asset) ~= "string" then Notify("Обои", "Не удалось открыть файл. Проверь путь.", 4, true) return end
    ApplyWallpaper()
    SaveConfig()
    Notify("Обои", "Локальное изображение применено", 2)
end, true)
local wallpaperBox = UI_TABS.Settings:Input("ID обоев", "Например: 1234567890", function(value)
    Config.WallpaperId = value
    Config.WallpaperSpriteId, Config.WallpaperFilePath = "", ""
    wallpaperFileBox.Text = ""
end)
local spriteBox = UI_TABS.Settings:Input("ID аним. спрайт-листа", "Спрайт-лист 1024×1024", function(value)
    Config.WallpaperSpriteId = value
    if value ~= "" then Config.WallpaperId, Config.WallpaperFilePath = "", ""
        wallpaperFileBox.Text = "" end
end)
UI_TABS.Settings:Label("Анимация: спрайт-лист 1024×1024 с одинаковыми кадрами.")
local sWp = UI_TABS.Settings:Slider("Прозрачность обоев", 0, 0.9, Config.WallpaperTransparency or 0.15, function(v)
    Config.WallpaperTransparency = v
    WallpaperImage.ImageTransparency = v
end, 2)
sWp.OnRelease = SaveConfig
local sFps = UI_TABS.Settings:Slider("Частота кадров обоев", 1, 30, Config.WallpaperFPS or 12, function(v)
    Config.WallpaperFPS = math.floor(v)
end)
sFps.OnRelease = SaveConfig
UI_TABS.Settings:Button("Применить обои", function()
    Config.WallpaperId = wallpaperBox.Text
    Config.WallpaperSpriteId = spriteBox.Text
    if Config.WallpaperSpriteId ~= "" then Config.WallpaperId = "" end
    ApplyWallpaper()
    SaveConfig()
    Notify("Обои", WallpaperImage.Image ~= "" and "Фон применён" or "Фон очищен", 2)
end, true)
UI_TABS.Settings:Button("Убрать обои", function()
    Config.WallpaperId, Config.WallpaperSpriteId, Config.WallpaperFilePath = "", "", ""
    Config.WallpaperFileAnimated = false
    wallpaperFileBox.Text = ""
    wallpaperBox.Text, spriteBox.Text = "", ""
    ApplyWallpaper()
    SaveConfig()
    Notify("Обои", "Стандартный фон восстановлен", 2)
end, true)

UI_TABS.Settings:Section("Управление")
local keyBtn
local function MenuKeyDisplay()
    return (HasValidMenuToggleKey() and tostring(Config.ToggleKey) or VisualText("не назначена", "unassigned"))
end
local function MenuKeyButtonText()
    return VisualText("Клавиша меню: " .. MenuKeyDisplay() .. " (нажми, чтобы сменить)",
        "Menu key: " .. MenuKeyDisplay() .. " (click to change)")
end
if not isMobile then
    keyBtn = UI_TABS.Settings:Button(MenuKeyButtonText(), function()
        if Listening then return end
        keyBtn.Text = "Нажми клавишу (Esc/Backspace — очистить)..."
        local started = BeginBindCapture(function(keyName)
            Config.ToggleKey = keyName or ""
            keyBtn.Text = MenuKeyButtonText()
            SaveConfig()
        end, function()
            keyBtn.Text = MenuKeyButtonText()
            Notify("Клавиша меню", "Время ожидания истекло. Настрой клавишу ещё раз.", 3)
        end)
        if not started then keyBtn.Text = MenuKeyButtonText() end
    end, true)
else
    UI_TABS.Settings:Label("На телефоне меню открывается плавающей кнопкой.")
end
local StopBindHUD = function() end
if not isMobile then
UI_TABS.Settings:Section("Режимы биндов")
UI_TABS.Settings:Label("Режим Toggle / Hold / Always меняется кнопкой рядом с биндом каждой функции.")

UI_TABS.Settings:Section("HUD активных биндов")
local bindHudGui, bindHudConn
local bindHudDragConnections = {}
StopBindHUD = function()
    if bindHudConn then
        pcall(function() bindHudConn:Disconnect() end)
        bindHudConn = nil
    end
    for i = #bindHudDragConnections, 1, -1 do
        pcall(function() bindHudDragConnections[i]:Disconnect() end)
        bindHudDragConnections[i] = nil
    end
    if bindHudGui then
        pcall(function() bindHudGui:Destroy() end)
        bindHudGui = nil
    end
end
local function StartBindHUD()
    StopBindHUD()
    local panel = New("Frame", {
        Name = "SiriusBindHUD", BackgroundColor3 = Theme.Background,
        BackgroundTransparency = isLightTheme and 0.04 or 0.10,
        BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -16, 0, 82), Size = UDim2.fromOffset(250, 214),
        ZIndex = 70, ClipsDescendants = true,
    }, ScreenGui)
    bindHudGui = panel
    Round(panel, 12)
    local panelStroke = New("UIStroke", {Color = Theme.Accent, Thickness = 1.1, Transparency = 0.35}, panel)
    local header = New("TextButton", {
        Name = "BindHUDHeader", BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 30), Font = Enum.Font.GothamBold,
        Text = "АКТИВНЫЕ БИНДЫ  ·  перетащи", TextColor3 = Theme.Text,
        TextSize = 9, AutoButtonColor = false, ZIndex = 71,
    }, panel)
    Round(header, 10)
    local dragging, dragInput, dragStart, panelStart = false, nil, nil, nil
    table.insert(bindHudDragConnections, header.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if UIS:GetFocusedTextBox() then return end
        dragging, dragInput = true, input
        dragStart, panelStart = input.Position, panel.Position
    end))
    table.insert(bindHudDragConnections, UIS.InputChanged:Connect(function(input)
        if not dragging or not dragInput then return end
        local mouseMove = dragInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement
        local touchMove = dragInput.UserInputType == Enum.UserInputType.Touch
            and input.UserInputType == Enum.UserInputType.Touch and input == dragInput
        if not mouseMove and not touchMove then return end
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(panelStart.X.Scale, panelStart.X.Offset + delta.X,
            panelStart.Y.Scale, panelStart.Y.Offset + delta.Y)
    end))
    table.insert(bindHudDragConnections, UIS.InputEnded:Connect(function(input)
        if not dragging or not dragInput then return end
        local released = (dragInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseButton1)
            or (dragInput.UserInputType == Enum.UserInputType.Touch and input == dragInput)
        if released then
            dragging, dragInput, dragStart, panelStart = false, nil, nil, nil
            task.defer(function() if panel.Parent then ClampFrameToScreen(panel) end end)
        end
    end))
    local scroll = New("ScrollingFrame", {
        Name = "BindHUDList", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(7, 35), Size = UDim2.new(1, -14, 1, -42),
        ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 71,
    }, panel)
    New("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)
    New("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4)}, scroll)
    local rows = {}
    local lastSignature = ""
    local elapsed = 0
    local function rebuildRows(signature, entries)
        for _, child in ipairs(scroll:GetChildren()) do
            if child:IsA("TextLabel") then child:Destroy() end
        end
        table.clear(rows)
        if #entries == 0 then
            local empty = New("TextLabel", {
                BackgroundTransparency = 1, Size = UDim2.new(1, -6, 0, 28),
                Font = Enum.Font.Gotham, Text = "Нет назначенных биндов",
                TextColor3 = Theme.SubText, TextSize = 10, ZIndex = 72,
            }, scroll)
            rows.__empty = empty
        else
            for index, entry in ipairs(entries) do
                local row = New("TextLabel", {
                    BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.08,
                    BorderSizePixel = 0, Size = UDim2.new(1, -4, 0, 25),
                    Font = Enum.Font.GothamMedium, Text = "",
                    TextColor3 = Theme.SubText, TextSize = 9,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = index, ZIndex = 72,
                }, scroll)
                Round(row, 6)
                New("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 6)}, row)
                rows[entry.id] = row
            end
        end
        lastSignature = signature
    end
    local function refresh()
        if not panel.Parent then return end
        local ids = {}
        for id, bindName in pairs(Config.Binds) do
            if Actions[id] and ParseBindName(bindName) then table.insert(ids, id) end
        end
        table.sort(ids)
        local entries, signatureParts = {}, {}
        for _, id in ipairs(ids) do
            local key = Config.Binds[id]
            local mode = validBindModes[Config.BindModes[id]] and Config.BindModes[id]
                or (BindToggleObjects[id] and "Toggle" or "Press")
            table.insert(entries, {id = id, key = key, mode = mode})
            table.insert(signatureParts, id .. "=" .. key .. "/" .. mode)
        end
        local signature = table.concat(signatureParts, "|")
        if signature ~= lastSignature then rebuildRows(signature, entries) end
        for _, entry in ipairs(entries) do
            local row = rows[entry.id]
            if row and row.Parent then
                local object = BindToggleObjects[entry.id]
                local active = false
                if entry.mode == "Always" then
                    active = not object or object:Get() == true
                elseif entry.mode == "Hold" then
                    active = HeldBinds[entry.id] == true
                elseif entry.mode == "Toggle" then
                    active = object and object:Get() == true or false
                end
                local status = entry.mode == "Press" and "ГОТОВ"
                    or active and "ВКЛ" or "ВЫКЛ"
                row.Text = entry.key .. "   ·   " .. entry.id .. "   ·   " .. status
                row.TextColor3 = active and Theme.Accent or Theme.SubText
            end
        end
        local empty = rows.__empty
        if empty and empty.Parent then empty.TextColor3 = Theme.SubText end
    end
    refresh()
    bindHudConn = RunService.Heartbeat:Connect(function(dt)
        elapsed += dt
        if elapsed >= 0.25 then
            elapsed = 0
            refresh()
        end
    end)
    panelStroke.Color = Theme.Accent
end
UI_TABS.Settings:Toggle("Показывать HUD биндов", Config.BindHUDEnabled, function(on)
    Config.BindHUDEnabled = on
    if on then StartBindHUD() else StopBindHUD() end
    SaveConfig()
end, true)
OnUnload(StopBindHUD)

end

do
    local detectedSourcePath = type(ExecutorEnv.SiriusLoaderSourcePath) == "string" and ExecutorEnv.SiriusLoaderSourcePath or Config.SourceFilePath or ""
    local sourcePathBox = UI_TABS.Settings:Input("Исходный файл SiriusLoader", "Например: SiriusLoader.txt или полный путь", function(value)
        Config.SourceFilePath = tostring(value or "")
    end)
    sourcePathBox.Text = detectedSourcePath

    UI_TABS.Settings:Button("Сохранить путь исходного файла", function()
        local path = tostring(sourcePathBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if path == "" then
            Notify("Источник скрипта", "Укажи путь к локальному файлу.", 4, true)
            return
        end
        if type(isfile) ~= "function" or type(readfile) ~= "function" then
            Notify("Источник скрипта", "Executor не поддерживает isfile/readfile.", 4, true)
            return
        end
        local ok, exists = pcall(isfile, path)
        if not ok or not exists then
            Notify("Источник скрипта", "Файл по этому пути не найден. Проверь путь.", 4, true)
            return
        end
        local readOk, source = pcall(readfile, path)
        if not readOk or type(source) ~= "string" or #source < 1000 or not source:find("SiriusLoader", 1, true) then
            Notify("Источник скрипта", "Файл прочитан, но не похож на исходник SiriusLoader.", 4, true)
            return
        end
        Config.SourceFilePath = path
        ExecutorEnv.SiriusLoaderSourcePath = path
        SaveConfig()
        Notify("Источник скрипта", "Путь сохранён: " .. path, 3, true)
    end, true)

    local localReloadBusy = false
    local function requestLocalReload()
        if localReloadBusy or Unloading then return end
        local path = tostring(sourcePathBox.Text or Config.SourceFilePath or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if path == "" then
            Notify("Перезагрузка", "Сначала укажи путь к исходному файлу SiriusLoader.", 4, true)
            return
        end
        if type(isfile) ~= "function" or type(readfile) ~= "function" or type(loadstring) ~= "function" or type(writefile) ~= "function" then
            Notify("Перезагрузка", "Для перезапуска из файла нужны isfile, readfile, writefile и loadstring.", 5, true)
            return
        end
        local fileOk, exists = pcall(isfile, path)
        if not fileOk or not exists then
            Notify("Перезагрузка", "Исходный файл не найден: " .. path, 5, true)
            return
        end
        local readOk, source = pcall(readfile, path)
        if not readOk or type(source) ~= "string" or #source < 1000 or not source:find("SiriusLoader", 1, true) then
            Notify("Перезагрузка", "Не удалось прочитать корректный исходник из файла.", 5, true)
            return
        end
        local compileOk, compiled, compileError = pcall(loadstring, source)
        if not compileOk or type(compiled) ~= "function" then
            Notify("Перезагрузка", "Ошибка компиляции локального файла: " .. tostring(compileError or compiled), 5, true)
            return
        end

        local overlay = New("Frame", {
            Name = "SiriusLocalReloadConfirmOverlay", BackgroundColor3 = Color3.fromRGB(4, 6, 11),
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 9810,
        }, ScreenGui)
        local desiredSize = UDim2.fromOffset(math.max(260, math.min(390, bootViewport.X - 32)), 224)
        local card = New("Frame", {
            Name = "SiriusLocalReloadConfirmCard", AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0), Size = desiredSize,
            BackgroundTransparency = 1, BackgroundColor3 = Theme.Element, BorderSizePixel = 0, ZIndex = 9811,
        }, overlay)
        Round(card, 14)
        New("UIStroke", {Color = Theme.Accent, Thickness = 1.5}, card)
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -36, 0, 30),
            Font = Enum.Font.GothamBold, Text = "Перезагрузить из исходного файла?", TextColor3 = Theme.Text,
            TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 9812,
        }, card)
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 53), Size = UDim2.new(1, -36, 0, 94),
            Font = Enum.Font.Gotham, Text = "SiriusLoader будет перезапущен из локального файла:\n" .. path .. "\nСостояния включённых функций будут сохранены и восстановлены после запуска.",
            TextColor3 = Theme.SubText, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 9812,
        }, card)
        local closing = false
        local function closeLocalDialog(afterClose)
            if closing then return end
            closing = true
            UILists.AnimateModalOut(overlay, card)
            task.delay(0.2, function()
                if overlay and overlay.Parent then overlay:Destroy() end
                if type(afterClose) == "function" then pcall(afterClose) end
            end)
        end
        local cancel = New("TextButton", {
            Position = UDim2.new(0, 18, 1, -58), Size = UDim2.new(0.48, -9, 0, 40),
            BackgroundColor3 = Theme.ElementHover, BorderSizePixel = 0, Text = "ОТМЕНА",
            TextColor3 = Theme.Text, Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 9812,
        }, card)
        Round(cancel, 8)
        cancel.MouseButton1Click:Connect(function() closeLocalDialog() end)
        local confirm = New("TextButton", {
            Position = UDim2.new(0.52, 0, 1, -58), Size = UDim2.new(0.48, -18, 0, 40),
            BackgroundColor3 = Color3.fromRGB(54, 105, 78), BorderSizePixel = 0, Text = "ПЕРЕЗАГРУЗИТЬ",
            TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 9812,
        }, card)
        Round(confirm, 8)
        confirm.MouseButton1Click:Connect(function()
            if localReloadBusy then return end
            localReloadBusy = true
            closeLocalDialog(function()
                local saved, saveError = pcall(function()
                    Config.SourceFilePath = path
                    ExecutorEnv.SiriusLoaderSourcePath = path
                    SaveConfig()
                    local snapshot = SnapshotState()
                    writefile("SiriusLoader_PendingRestore.json", HttpService:JSONEncode(snapshot))
                end)
                if not saved then
                    localReloadBusy = false
                    Notify("Перезагрузка", "Не удалось сохранить состояние: " .. tostring(saveError), 5, true)
                    return
                end
                Notify("Перезагрузка", "Перезапуск из локального файла...", 2, true)
                task.wait(0.1)
                UnloadHub()
                task.wait(0.15)
                local ok, err = pcall(compiled)
                if not ok then
                    warn("[SiriusLoader Local Reload] " .. tostring(err))
                    Notify("Перезагрузка", "Новая копия не запустилась: " .. tostring(err), 6, true)
                end
                localReloadBusy = false
            end)
        end)
        UILists.AnimateModalIn(overlay, card, desiredSize, UDim2.new(0.5, 0, 0.5, 0), 0.24)
    end

    UI_TABS.Settings:Button("Перезагрузить из исходного файла", requestLocalReload, true)
end

UI_TABS.Settings:Button("Перезагрузить SiriusLoader с GitHub", function()
    local env = (ExecutorEnv) or _G
    local reloadFunction = env.SiriusReload
    if type(reloadFunction) ~= "function" then
        Notify("Перезагрузка", "Функция перезагрузки ещё не зарегистрирована.", 4, true)
        return
    end
    reloadFunction()
end, true)

UI_TABS.Settings:Button("Сбросить настройки", function()
    Config.Transparency, Config.Scale, Config.Notifications, Config.ToggleKey = 0, 1, true, "RightShift"
    Config.LightTheme = false
    if lightThemeToggle then lightThemeToggle:Set(false, true) end
    if notificationsToggle then notificationsToggle:Set(true, true) end
    ApplyFullTheme(false)
    Config.InterfaceStyle = "dashboard"
    Config.InterfaceStyleVersion = 4
    if uiStyleStatus then uiStyleStatus.Text = "Выбранный стиль: Dashboard · нужен перезапуск" end
    Config.MenuAnimation = "book"
    updateMenuAnimationButton()
    Config.MenuAnimationMode = "smooth"
    if animationProfileControl then animationProfileControl:Set("smooth", true) end
    Config.MenuBlurEnabled, Config.MenuBlurSize = true, 16
    Config.MenuBlurDefaultsVersion = 2
    Config.AutoUpdateInterval = 120
    Config.BindHUDEnabled = false
    StopBindHUD()
    Config.HiddenTabs = {}
    Config.SectionOrder = {}
    for tabName, tabButton in pairs(UIState.TabButtons) do
        if tabButton and tabButton.Parent then tabButton.Visible = true end
        if hiddenTabToggles[tabName] then hiddenTabToggles[tabName]:Set(true, true) end
    end
    selectedIntervalIndex = 2
    updateEnv.SiriusUpdateInterval = 120
    updateIntervalLabel()
    MovementState.AccentState.accentMode = "solid"
    MovementState.AccentState.gradientSpeed = 1
    MovementState.AccentState.gradientA = {114, 137, 218}
    MovementState.AccentState.gradientB = {114, 137, 218}
    Config.AccentMode = "solid"
    Config.GradientSpeed = 1
    Config.GradientA = {114, 137, 218}
    Config.GradientB = {114, 137, 218}
    Config.GradientOpacity = 1
    gradABox.Text = "#7289DA"
    gradBBox.Text = "#7289DA"
    if accentModeButton and accentModeButton.Parent then accentModeButton.Text = "Режим акцента: " .. accentModeLabel("solid") end
    if gradientSpeedSlider then gradientSpeedSlider:Set(1, true) end
    if MovementState.AccentState.refreshAccentMode then MovementState.AccentState.refreshAccentMode() end
    menuBlurToggle:Set(true, true)
    menuBlurSlider:Set(16, true)
    SetMenuBlur(uiVisible)
    Config.WallpaperId, Config.WallpaperSpriteId, Config.WallpaperTransparency = "", "", 0.15
    Config.WallpaperFilePath = ""
    Config.WallpaperFileAnimated = false
    if wallpaperAnimatedToggle then wallpaperAnimatedToggle:Set(false, true) end
    Config.MenuWidth = isMobile and mobileDefaultWidth or math.clamp(math.min(920, desktopBounds.maxWidth), 420, desktopBounds.maxWidth)
    Config.MenuHeight = isMobile and mobileDefaultHeight or math.clamp(math.min(610, desktopBounds.maxHeight), 340, desktopBounds.maxHeight)
    frameWidth = isMobile and math.clamp(math.min(Config.MenuWidth, mobileMaxWidth), mobileMinWidth, mobileMaxWidth) or Config.MenuWidth
    frameHeight = isMobile and math.clamp(math.min(math.max(Config.MenuHeight, math.floor(bootViewport.Y * 0.78)), mobileMaxHeight), mobileMinHeight, mobileMaxHeight) or Config.MenuHeight
    Config.WallpaperFPS, Config.WallpaperFrames, Config.WallpaperColumns = 12, 16, 4
    MainFrame.BackgroundTransparency, MainScale.Scale = Config.Transparency, 1
    WallpaperTint.BackgroundTransparency = math.clamp(0.42 + Config.Transparency * 0.5, 0.42, 0.9)
    WallpaperImage.Image = ""
    WallpaperImage.ImageTransparency = Config.WallpaperTransparency
    ApplyWallpaper()
    wallpaperFileBox.Text = ""
    wallpaperBox.Text = ""
    spriteBox.Text = ""
    sT:Set(0, true) sS:Set(1, true)
    sWp:Set(0.15, true)
    sFps:Set(12, true)
    ApplyAccent(presets[1][2], true)
    sR:Set(114) sG:Set(137) sB:Set(218)
    sW:Set(math.max(frameWidth, menuWidthMinimum)) sH:Set(frameHeight)
    Tween(MainFrame, 0.2, {Size = UDim2.new(0, frameWidth, 0, frameHeight)})
    task.defer(function() ClampFrameToScreen(MainFrame) end)
    if keyBtn then keyBtn.Text = MenuKeyButtonText() end
    SaveConfig()
    Notify("Настройки", "Сброшено. Перезапусти скрипт, чтобы применить стиль Dashboard.", 4, true)
end, true)
UI_TABS.Settings:Button("Выгрузить хаб (Unload)", UnloadHub, true)

if not isMobile then
    UI_TABS.Settings:Label("Бинды: нажми [—] рядом с функцией и клавишу.")
    UI_TABS.Settings:Label("Esc или Backspace — убрать бинд.")
end

UI_TABS.Settings:Section("Язык / Language")
UI_TABS.Settings:Button("Русский интерфейс", function()
    SetupLang("ru")
    Config.Language = "ru"
    pcall(function() if writefile then writefile(CONFIG_FILE, HttpService:JSONEncode(Config)) end end)
    Notify("Язык", "Интерфейс переключён на русский. Перезапусти скрипт для полного применения.", 4, true)
end, true)
UI_TABS.Settings:Button("English interface", function()
    SetupLang("en")
    Config.Language = "en"
    pcall(function() if writefile then writefile(CONFIG_FILE, HttpService:JSONEncode(Config)) end end)
    Notify("Language", "Interface switched to English. Restart the script to fully apply.", 4, true)
end, true)

UI_TABS.Settings:Section("Видимость вкладок")
UI_TABS.Settings:Label("Скрывай категории, которыми не пользуешься. Home и Settings останутся доступными.")
table.clear(hiddenTabToggles)
for _, tabName in ipairs(UIState.TabOrder) do
    if tabName ~= "Home" and tabName ~= "Settings" then
        hiddenTabToggles[tabName] = UI_TABS.Settings:Toggle("Показывать: " .. tabName, Config.HiddenTabs[tabName] ~= true, function(show)
            Config.HiddenTabs[tabName] = not show
            local tabButton = UIState.TabButtons[tabName]
            if tabButton then tabButton.Visible = show end
            if not show and UIState.ActiveTab == tabName then SelectTab("Home") end
            SaveConfig()
        end, true)
    end
end

local tutorialActive = false
RunBasicTutorial = function()
    if tutorialActive or not ScreenGui or not ScreenGui.Parent then return end
    tutorialActive = true

    local pages = {
        {
            title = VisualText("Добро пожаловать в SiriusLoader", "Welcome to SiriusLoader"),
            body = VisualText(
                "Это краткий обзор самого меню: где находятся категории, как искать функции и где менять настройки. Подсветка будет оставлять нужный элемент ярким, а затемняться будет только остальная часть экрана.",
                "This is a quick tour of the menu: categories, global search and settings. The highlighted control stays bright while the rest of the screen is dimmed."
            ),
            tag = VisualText("НАЧАЛО", "WELCOME"),
        },
        {
            title = VisualText("Категории меню", "Menu categories"),
            body = VisualText(
                "Home — главная. Fling, Combat, Target и Rage — игровые разделы. Movement — передвижение. Visuals и ESP — визуальные настройки и отображение игроков. Fun — дополнительные эффекты.",
                "Home is the overview. Fling, Combat, Target and Rage are gameplay sections. Movement covers movement settings. Visuals and ESP handle visual options and player overlays. Fun contains extra effects."
            ),
            tag = VisualText("НАВИГАЦИЯ · 1/2", "NAVIGATION · 1/2"),
            target = Sidebar,
            targetName = VisualText("Категории", "Categories"),
        },
        {
            title = VisualText("Остальные разделы", "More sections"),
            body = VisualText(
                "Misc — прочее. Player — персонаж. Utility — инструменты. World — настройки мира. Client и Executor — клиентские функции и возможности executor. Settings — настройки меню, Extras — дополнения, Configs — профили.",
                "Misc contains miscellaneous tools. Player covers character options. Utility provides tools; World contains world settings. Client and Executor contain client and executor features. Settings controls the menu, Extras adds extensions, and Configs stores profiles."
            ),
            tag = VisualText("НАВИГАЦИЯ · 2/2", "NAVIGATION · 2/2"),
            target = Sidebar,
            targetName = VisualText("Категории", "Categories"),
        },
        {
            title = VisualText("Содержимое раздела", "Inside a section"),
            body = VisualText(
                "После выбора категории здесь появляются её функции. Переключатели включают и выключают возможности, слайдеры меняют значения, а кнопки запускают действия. Некоторые блоки можно сворачивать стрелкой в заголовке.",
                "After selecting a category, its features appear here. Toggles enable or disable options, sliders change values, and buttons run actions. Some groups can be collapsed with the arrow in their header."
            ),
            tag = VisualText("ФУНКЦИИ", "FEATURES"),
            target = Pages,
            targetName = VisualText("Содержимое вкладки", "Section content"),
        },
        {
            title = VisualText("Поиск по всем вкладкам", "Search across all tabs"),
            body = VisualText(
                "Поиск больше не ограничен открытой категорией. Введи название функции или часть слова — результаты появятся из всех разделов сразу. Нажми на результат, чтобы перейти прямо к нужной категории и элементу.",
                "Search is no longer limited to the open category. Type a feature name or part of a word to see matches from every section. Select a result to jump to its category and control."
            ),
            tag = VisualText("ГЛОБАЛЬНЫЙ ПОИСК", "GLOBAL SEARCH"),
            target = SearchBox,
            targetName = VisualText("Поиск по всем вкладкам", "Search all tabs"),
        },
        {
            title = VisualText("Плавающая кнопка SL", "Floating SL button"),
            body = VisualText(
                "Кнопка SL остаётся на экране, даже когда основное окно скрыто. Нажми на неё, чтобы открыть меню. Её можно перетаскивать за экраном, не открывая меню случайным движением.",
                "The SL button stays on screen even when the main window is hidden. Click it to open the menu. You can drag it around without accidentally opening the menu."
            ),
            tag = VisualText("БЫСТРЫЙ ДОСТУП", "QUICK ACCESS"),
            target = FloatBtn,
            targetName = VisualText("Кнопка SL", "SL button"),
        },
        {
            title = VisualText("Настройки", "Settings"),
            body = VisualText(
                "В настройках можно поменять тему, язык, масштаб, анимации и бинды. Здесь же находятся повторный запуск этого обзора и сведения о проекте.",
                "Settings let you change the theme, language, scale, animations and keybinds. You can also replay this tour and view project information here."
            ),
            tag = VisualText("НАСТРОЙКА МЕНЮ", "MENU SETTINGS"),
            target = UIState.TabButtons["Settings"],
            targetName = VisualText("Настройки", "Settings"),
        },
        {
            title = VisualText("Готово!", "All set!"),
            body = VisualText(
                "Теперь ты знаешь, где искать категории и функции. Поиск охватывает всё меню, а подсветка туториала показывает именно тот элемент, о котором идёт речь.",
                "You now know where to find categories and features. Search covers the entire menu, and the tutorial spotlight keeps the relevant control visible."
            ),
            tag = VisualText("ЗАВЕРШЕНИЕ", "FINISH"),
        },
    }

    local overlay = New("Frame", {
        Name = "SiriusFirstRunTutorial",
        BackgroundColor3 = Color3.fromRGB(5, 7, 12),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 900,
    }, ScreenGui)
    tutorialOverlay = overlay
    overlay.Visible = uiVisible and not minimized

    local cardWidth = isMobile and math.max(220, math.min(340, bootViewport.X - 20)) or 430
    local cardHeight = isMobile and 330 or 330
    local card = New("Frame", {
        BackgroundColor3 = Theme.Top,
        BackgroundTransparency = 0.02,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 14),
        Size = UDim2.fromOffset(cardWidth, cardHeight),
        BorderSizePixel = 0,
        ZIndex = 901,
        ClipsDescendants = true,
    }, overlay)
    Round(card, 18)
    New("UIStroke", {Color = Theme.Accent, Transparency = 0.48, Thickness = 1.2}, card)
    local cardScale = New("UIScale", {Scale = 0.94}, card)

    local topGlow = New("Frame", {
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.83,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 5),
        ZIndex = 903,
    }, card)
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.15),
            NumberSequenceKeypoint.new(1, 0.82),
        }),
    }, topGlow)

    local logo = New("TextLabel", {
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.82,
        Position = UDim2.new(0, 22, 0, 22),
        Size = UDim2.fromOffset(42, 42),
        Font = Enum.Font.GothamBlack,
        Text = "SL",
        TextColor3 = Theme.Text,
        TextSize = 16,
        ZIndex = 904,
    }, card)
    Round(logo, 13)

    local tag = New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 76, 0, 23),
        Size = UDim2.new(1, -98, 0, 16),
        Font = Enum.Font.GothamBold,
        Text = "",
        TextColor3 = Theme.Accent,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 904,
    }, card)

    local titleLabel = New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 22, 0, 82),
        Size = UDim2.new(1, -44, 0, 48),
        Font = Enum.Font.GothamBold,
        Text = "",
        TextColor3 = Theme.Text,
        TextSize = isMobile and 17 or 19,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        ZIndex = 904,
    }, card)

    local bodyLabel = New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 22, 0, 139),
        Size = UDim2.new(1, -44, 0, 104),
        Font = Enum.Font.Gotham,
        Text = "",
        TextColor3 = Theme.SubText,
        TextSize = isMobile and 11 or 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 904,
    }, card)

    local pageCounter = New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 22, 1, -82),
        Size = UDim2.new(0, 72, 0, 22),
        Font = Enum.Font.GothamBold,
        Text = "",
        TextColor3 = Theme.SubText,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 904,
    }, card)

    local skipButton = New("TextButton", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -205, 1, -54),
        Size = UDim2.fromOffset(88, 34),
        Font = Enum.Font.GothamMedium,
        Text = VisualText("Пропустить", "Skip"),
        TextColor3 = Theme.SubText,
        TextSize = 11,
        AutoButtonColor = false,
        ZIndex = 905,
    }, card)

    local nextButton = New("TextButton", {
        BackgroundColor3 = Theme.Accent,
        Position = UDim2.new(1, -108, 1, -54),
        Size = UDim2.fromOffset(86, 34),
        Font = Enum.Font.GothamBold,
        Text = "",
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 11,
        AutoButtonColor = false,
        ZIndex = 905,
    }, card)
    Round(nextButton, 10)

    local progressTrack = New("Frame", {
        BackgroundColor3 = Color3.fromRGB(65, 72, 88),
        BackgroundTransparency = 0.35,
        Position = UDim2.new(0, 22, 1, -12),
        Size = UDim2.new(1, -44, 0, 3),
        BorderSizePixel = 0,
        ZIndex = 904,
    }, card)
    Round(progressTrack, 2)
    local progressFill = New("Frame", {
        BackgroundColor3 = Theme.Accent,
        Size = UDim2.new(0.25, 0, 1, 0),
        BorderSizePixel = 0,
        ZIndex = 905,
    }, progressTrack)
    Round(progressFill, 2)

    -- Четыре панели затемняют всё вокруг цели, но не сам элемент.
    -- Это настоящий spotlight, а не рамка поверх затемнённой кнопки.
    local function makeDimPanel(name)
        return New("Frame", {
            Name = name, BackgroundColor3 = Color3.fromRGB(5, 7, 12),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(0, 0),
            Visible = true, ZIndex = 900,
        }, overlay)
    end
    local dimTop = makeDimPanel("TutorialDimTop")
    local dimBottom = makeDimPanel("TutorialDimBottom")
    local dimLeft = makeDimPanel("TutorialDimLeft")
    local dimRight = makeDimPanel("TutorialDimRight")
    local function setSpotlight(position, size)
        local width, height = overlay.AbsoluteSize.X, overlay.AbsoluteSize.Y
        if not position or not size or width <= 0 or height <= 0 then
            dimTop.Position, dimTop.Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(width, height)
            dimBottom.Size = UDim2.fromOffset(0, 0)
            dimLeft.Size = UDim2.fromOffset(0, 0)
            dimRight.Size = UDim2.fromOffset(0, 0)
            return
        end
        local pad = 7
        local left = math.clamp(position.X - pad, 0, width)
        local top = math.clamp(position.Y - pad, 0, height)
        local right = math.clamp(position.X + size.X + pad, 0, width)
        local bottom = math.clamp(position.Y + size.Y + pad, 0, height)
        dimTop.Position = UDim2.fromOffset(0, 0)
        dimTop.Size = UDim2.fromOffset(width, top)
        dimBottom.Position = UDim2.fromOffset(0, bottom)
        dimBottom.Size = UDim2.fromOffset(width, math.max(0, height - bottom))
        dimLeft.Position = UDim2.fromOffset(0, top)
        dimLeft.Size = UDim2.fromOffset(left, math.max(0, bottom - top))
        dimRight.Position = UDim2.fromOffset(right, top)
        dimRight.Size = UDim2.fromOffset(math.max(0, width - right), math.max(0, bottom - top))
    end

    -- Подсветка конкретного элемента и линия от карточки туториала к нему.
    -- The spotlight is an outline only. Filling a large target like Pages
    -- tints the entire content area and obscures the interface being explained.
    local targetHighlight = New("Frame", {
        Name = "TutorialTargetHighlight",
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 906,
    }, overlay)
    Round(targetHighlight, 9)
    local targetStroke = New("UIStroke", {
        Color = Theme.Accent,
        Transparency = 0.18,
        Thickness = 1.5,
    }, targetHighlight)

    local targetCaption = New("TextLabel", {
        Name = "TutorialTargetCaption",
        BackgroundColor3 = Theme.Top,
        BackgroundTransparency = 0.02,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(170, 24),
        Font = Enum.Font.GothamBold,
        Text = "",
        TextColor3 = Theme.Accent,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Center,
        Visible = false,
        ZIndex = 909,
    }, overlay)
    Round(targetCaption, 7)
    New("UIStroke", {Color = Theme.Accent, Transparency = 0.35, Thickness = 1}, targetCaption)

    local pageIndex = 1
    local finished = false
    local targetUpdateToken = 0
    local function finishTutorial()
        if finished then return end
        finished = true
        Config.TutorialCompleted = true
        SaveConfig()
        tutorialActive = false
        if tutorialOverlay == overlay then tutorialOverlay = nil end
        targetUpdateToken += 1
        targetHighlight.Visible = false
        targetCaption.Visible = false
        local fade = Tween(dimTop, 0.24, {BackgroundTransparency = 1}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        Tween(dimBottom, 0.24, {BackgroundTransparency = 1}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        Tween(dimLeft, 0.24, {BackgroundTransparency = 1}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        Tween(dimRight, 0.24, {BackgroundTransparency = 1}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        Tween(cardScale, 0.24, {Scale = 0.94}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        if fade then fade.Completed:Wait() end
        if overlay.Parent then overlay:Destroy() end
    end

    local function renderPage()
        local page = pages[pageIndex]
        tag.Text = page.tag
        titleLabel.Text = page.title
        bodyLabel.Text = page.body
        pageCounter.Text = tostring(pageIndex) .. " / " .. tostring(#pages)
        nextButton.Text = pageIndex == #pages
            and VisualText("Начать", "Start")
            or VisualText("Далее", "Next")
        Tween(progressFill, 0.22, {
            Size = UDim2.new(pageIndex / #pages, 0, 1, 0),
        }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

        targetUpdateToken += 1
        local thisToken = targetUpdateToken
        local target = page.target
        if not target or not target.Parent then
            setSpotlight(nil, nil)
            targetHighlight.Visible = false
            targetCaption.Visible = false
            return
        end

        -- Если элемент находится в боковой панели, прокручиваем её до него.
        if target.Parent == Sidebar then
            if isMobile then
                local relativeX = target.AbsolutePosition.X - Sidebar.AbsolutePosition.X
                local desiredX = Sidebar.CanvasPosition.X + relativeX
                    - math.max(0, (Sidebar.AbsoluteSize.X - target.AbsoluteSize.X) * 0.5)
                local maxX = math.max(0, Sidebar.AbsoluteCanvasSize.X - Sidebar.AbsoluteSize.X)
                Sidebar.CanvasPosition = Vector2.new(math.clamp(desiredX, 0, maxX), 0)
            else
                local relativeY = target.AbsolutePosition.Y - Sidebar.AbsolutePosition.Y
                local desiredY = Sidebar.CanvasPosition.Y + relativeY
                    - math.max(0, (Sidebar.AbsoluteSize.Y - target.AbsoluteSize.Y) * 0.5)
                local maxY = math.max(0, Sidebar.AbsoluteCanvasSize.Y - Sidebar.AbsoluteSize.Y)
                Sidebar.CanvasPosition = Vector2.new(0, math.clamp(desiredY, 0, maxY))
            end
        end

        task.spawn(function()
            RunService.RenderStepped:Wait()
            RunService.RenderStepped:Wait()
            if finished or thisToken ~= targetUpdateToken or not target.Parent then return end

            local overlayPos = overlay.AbsolutePosition
            local targetPos = target.AbsolutePosition
            local targetSize = target.AbsoluteSize
            local cardPos = card.AbsolutePosition
            local cardSize = card.AbsoluteSize
            local pad = 5

            local relativeTargetPosition = Vector2.new(targetPos.X - overlayPos.X, targetPos.Y - overlayPos.Y)
            setSpotlight(relativeTargetPosition, targetSize)
            targetHighlight.Position = UDim2.fromOffset(
                relativeTargetPosition.X - pad,
                relativeTargetPosition.Y - pad
            )
            targetHighlight.Size = UDim2.fromOffset(targetSize.X + pad * 2, targetSize.Y + pad * 2)
            targetHighlight.Visible = true
            -- Название цели уже есть в карточке туториала. Отдельную плашку
            -- над элементом не показываем: на узких вкладках она перекрывала соседние кнопки.
            targetCaption.Visible = false

            -- The subtle outline identifies the target; no connector is drawn
            -- across the tutorial card or the content it is describing.
        end)
    end

    skipButton.MouseButton1Click:Connect(finishTutorial)
    nextButton.MouseButton1Click:Connect(function()
        if pageIndex >= #pages then
            finishTutorial()
        else
            pageIndex += 1
            renderPage()
        end
    end)

    renderPage()
    -- Keep the underlying interface fully visible; the target is identified by
    -- the thin outline above, without dark panels covering the rest of the UI.
    Tween(card, 0.34, {Position = UDim2.new(0.5, 0, 0.5, 0)}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    Tween(cardScale, 0.34, {Scale = 1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

UI_TABS.Settings:Button(VisualText("Повторить базовый туториал", "Replay basic tutorial"), function()
    RunBasicTutorial()
end, true)

UI_TABS.Settings:Section("О хабе")
UI_TABS.Settings:Label("SiriusLoader | " .. Author)
UI_TABS.Settings:Label("Telegram: @ESlor6270")
UI_TABS.Settings:Label("Тестеры: Sigmamen / kiborgtol")
UI_TABS.Settings:Label("Баг-репорты и предложения: Telegram @ESlor6270")
UI_TABS.Settings:Label("Executor: " .. (function() local n = "unknown" pcall(function() n = identifyexecutor() end) return n end)())

end)()
-- ==================== ЗАПУСК ====================
ApplyAccent(Theme.Accent, false)
if Config.LightTheme then ApplyFullTheme(true) end

-- ==================== EASTER EGG MODULE ====================
;(function()
local _eggDone = false
local _eggClicks = 0
local _eggClickToken = 0

-- Экипирует набор аксессуаров/шмот на текущего и будущих персонажей игрока.
-- Встроено напрямую (без похода на Pastebin), чтобы пасхалка не зависела от
-- доступности внешней ссылки и не требовала лишнего HttpGet при срабатывании.
local function RunOwOEgg()
    local ACCESSORIES = {
        {71315466713014, "Head", CFrame.new(0, 0, 0)},        -- Cute White Furry Head
        {139865829541059, "Torso", CFrame.new(0, -0.5, 0.6)}, -- Furry Tail
    }
    local SHIRT_ID = 80164323603764
    local PANTS_ID = 17657086382

    local function loadAsset(id)
        local ok, objs = pcall(game.GetObjects, game, "rbxassetid://" .. id)
        if ok and objs and objs[1] then return objs[1] end
        return nil
    end

    local function findCharAttachment(char, name)
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("Attachment") and d.Name == name and d.Parent:IsA("BasePart")
                and not d:FindFirstAncestorOfClass("Accessory") then
                return d
            end
        end
        return nil
    end

    local function wear(char, id, fallbackPart, fallbackCF)
        local obj = loadAsset(id)
        if not obj then warn("[OwO Egg] не загрузилось: " .. id) return end
        local acc = obj:IsA("Accessory") and obj or obj:FindFirstChildWhichIsA("Accessory", true)
        local handle = acc and acc:FindFirstChild("Handle")
        if not handle then warn("[OwO Egg] нет Handle: " .. id) return end

        acc.Parent = char

        local attH, attC
        for _, a in ipairs(handle:GetChildren()) do
            if a:IsA("Attachment") then
                local m = findCharAttachment(char, a.Name)
                if m then attH, attC = a, m break end
            end
        end

        local w = Instance.new("Weld")
        w.Name = "AccessoryWeld"
        w.Part1 = handle
        if attH and attC then
            w.Part0 = attC.Parent
            w.C0 = attC.CFrame
            w.C1 = attH.CFrame
        else
            local part = char:FindFirstChild(fallbackPart)
                or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Head")
            w.Part0 = part
            w.C0 = fallbackCF
        end
        w.Parent = handle
    end

    local function applyToChar(char)
        char:WaitForChild("Humanoid", 5)
        char:WaitForChild("Head", 5)
        task.wait(0.5)

        for _, a in ipairs(char:GetChildren()) do
            if a:IsA("Accessory") then a:Destroy() end
        end

        for _, a in ipairs(ACCESSORIES) do
            wear(char, a[1], a[2], a[3])
        end

        local shirt = loadAsset(SHIRT_ID)
        if shirt and shirt:IsA("Shirt") then
            local old = char:FindFirstChildOfClass("Shirt")
            if old then old:Destroy() end
            shirt.Parent = char
        end

        local pants = loadAsset(PANTS_ID)
        if pants and pants:IsA("Pants") then
            local old = char:FindFirstChildOfClass("Pants")
            if old then old:Destroy() end
            pants.Parent = char
        end
    end

    local ok, err = pcall(function()
        if LocalPlayer.Character then task.spawn(applyToChar, LocalPlayer.Character) end
        -- Переживает респавн: при каждом новом персонаже наряд наденется заново
        Add(LocalPlayer.CharacterAdded:Connect(applyToChar))
    end)
    if ok then
        Notify("🥚 Пасхалка активирована", "OwO наряд надет", 4, true)
    else
        warn("[SiriusLoader / Easter Egg]: " .. tostring(err))
        Notify("Ошибка пасхалки", tostring(err):sub(1, 100), 6, true)
    end
end

-- Пасхалка 1: кликни 10 раз на заголовок → наряд
TitleLabel.MouseButton1Click:Connect(function()
    if _eggDone then return end
    _eggClicks += 1
    _eggClickToken += 1
    local thisClickToken = _eggClickToken
    task.delay(10, function()
        if thisClickToken == _eggClickToken and not _eggDone then
            _eggClicks = 0
            if TitleLabel.Parent then TitleLabel.Text = "SiriusLoader  |  " .. Author end
        end
    end)
    if _eggClicks >= 10 then
        _eggDone = true
        _eggClicks = 0
        task.spawn(function()
            TitleLabel.Text = "👀 OwO..."
            task.wait(0.8)
            if not TitleLabel.Parent then return end
            TitleLabel.Text = "💀 ты нашёл пасхалку"
            task.wait(1.2)
            if not TitleLabel.Parent then return end
            TitleLabel.Text = "SiriusLoader  |  " .. Author
            RunOwOEgg()
            task.wait(1)
            _eggDone = false
        end)
    elseif _eggClicks >= 5 then
        TitleLabel.Text = string.rep("·", _eggClicks) .. " ещё " .. (10-_eggClicks) .. "..."
    end
end)

-- Пасхалка 2: напиши "owo" в поле поиска
SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    local query = string.lower((SearchBox.Text or ""):match("^%s*(.-)%s*$") or "")
    if query ~= "owo" or _eggDone then return end
    _eggDone = true
    SearchBox.Text = ""
    task.spawn(function()
        local msgs = {"👀","o w o","(っ◔◡◔)っ","UwU","OwO!"}
        for _,m in ipairs(msgs) do
            Notify("🥚 Секрет", m, 0.6, true)
            task.wait(0.5)
        end
        RunOwOEgg()
        task.wait(3)
        _eggDone = false
    end)
end)

-- Пасхалка 3: Konami-код (↑↑↓↓←→←→BA) через клавиатуру
local KONAMI = {
    Enum.KeyCode.Up, Enum.KeyCode.Up,
    Enum.KeyCode.Down, Enum.KeyCode.Down,
    Enum.KeyCode.Left, Enum.KeyCode.Right,
    Enum.KeyCode.Left, Enum.KeyCode.Right,
    Enum.KeyCode.B, Enum.KeyCode.A,
}
local konamiIdx = 0
Add(UIS.InputBegan:Connect(function(i, gpe)
    if gpe or UIS:GetFocusedTextBox() then return end
    if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if i.KeyCode == KONAMI[konamiIdx + 1] then
        konamiIdx += 1
        if konamiIdx == #KONAMI then
            konamiIdx = 0
            if _eggDone then return end
            _eggDone = true
            task.spawn(function()
                Notify("🎮 KONAMI!", "↑↑↓↓←→←→BA — ты нашёл секрет", 2, true)
                task.wait(0.5)
                RunOwOEgg()
                task.wait(3)
                _eggDone = false
            end)
        end
    else
        konamiIdx = (i.KeyCode == KONAMI[1]) and 1 or 0
    end
end))

end)()

-- ==================== UPDATE MODULE ====================
;(function()
       -- Проверяем конкретный файл через GitHub Atom feed; REST API намеренно не вызываем,
    -- поскольку его rate limit зависит от IP executor и часто отвечает HTTP 403.
    local UPDATE_RAW = "https://raw.githubusercontent.com/sirius551/SiriusLoader/refs/heads/main/SiriusLoader.lua"
    local UPDATE_STATE_FILE = "SiriusLoader_UpdateState.json"
    local UPDATE_PENDING_FILE = "SiriusLoader_PendingRestore.json"
    local updateBusy, updateDialogOpen = false, false

    local function getLatestCommit()
        local req = (ExecutorEnv.syn and ExecutorEnv.syn.request) or (http and http.request) or http_request or request
        local function httpGet(url, accept)
            if type(req) == "function" then
                local ok, response = pcall(req, {
                    Url = url, Method = "GET",
                    Headers = {
                        ["Accept"] = accept or "text/plain",
                        ["Cache-Control"] = "no-cache, no-store",
                        ["Pragma"] = "no-cache",
                        ["User-Agent"] = "SiriusLoader",
                    },
                })
                if ok and type(response) == "table" then
                    return tonumber(response.StatusCode or response.Status), response.Body
                end
                if not ok then warn("[Sirius Update] HTTP request failed: " .. tostring(response)) end
            end
            local ok, body = pcall(FetchSource, url)
            if ok and type(body) == "string" then return 200, body end
            return nil, nil
        end

        local nonce = tostring(os.time()) .. "-" .. tostring(math.floor(os.clock() * 1000000))
        local atomUrl = "https://github.com/sirius551/SiriusLoader/commits/main/SiriusLoader.lua.atom?nocache=" .. nonce
        local atomStatus, atom = httpGet(atomUrl, "application/atom+xml")
        if atomStatus == 200 and type(atom) == "string" then
            local sha = atom:match("Grit::Commit/([%da-fA-F]+)")
                or atom:match("<id>.-/([%da-fA-F]+)</id>")
            if sha and #sha >= 7 then return sha end
            warn("[Sirius Update] Atom feed did not contain a commit SHA: " .. atom:sub(1, 160))
        elseif atomStatus then
            warn("[Sirius Update] Atom feed HTTP " .. tostring(atomStatus))
        end

        -- Fallback сравнивает кеш-обходную копию исходника, а не GitHub REST API.
        local rawStatus, rawSource = httpGet(UPDATE_RAW .. "?check=" .. nonce, "text/plain")
        if rawStatus == 200 and type(rawSource) == "string" and #rawSource > 1000 then
            local hash = 0
            for i = 1, #rawSource do
                hash = (hash * 31 + string.byte(rawSource, i)) % 2147483647
            end
            return "raw-" .. tostring(hash)
        elseif rawStatus then
            warn("[Sirius Update] Raw source HTTP " .. tostring(rawStatus))
        end

        local cdnUrl = "https://cdn.jsdelivr.net/gh/sirius551/SiriusLoader@main/SiriusLoader.lua?check=" .. nonce
        local cdnStatus, cdnSource = httpGet(cdnUrl, "text/plain")
        if cdnStatus == 200 and type(cdnSource) == "string" and #cdnSource > 1000 then
            local hash = 0
            for i = 1, #cdnSource do
                hash = (hash * 31 + string.byte(cdnSource, i)) % 2147483647
            end
            return "cdn-" .. tostring(hash)
        elseif cdnStatus then
            warn("[Sirius Update] jsDelivr CDN HTTP " .. tostring(cdnStatus))
        end
        return nil
    end

    local function readUpdateState()
        local ok, data = pcall(function()
            if isfile and readfile and isfile(UPDATE_STATE_FILE) then
                return HttpService:JSONDecode(readfile(UPDATE_STATE_FILE))
            end
            return nil
        end)
        return ok and type(data) == "table" and data or {}
    end

    local function saveUpdateState(sha)
        pcall(function()
            if writefile then writefile(UPDATE_STATE_FILE, HttpService:JSONEncode({lastSeenCommit = sha})) end
        end)
    end

    local function showUpdateDialog(sha)
        if updateDialogOpen or updateBusy or not ScreenGui.Parent then return end
        updateDialogOpen = true
        local decided = Instance.new("BindableEvent")
        local choice = false
        local overlay = New("Frame", {
            Name = "SiriusUpdateOverlay", BackgroundColor3 = Color3.fromRGB(4, 6, 11),
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 950,
        }, ScreenGui)
        local card = New("Frame", {
            Name = "SiriusUpdateCard", AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 390, 0, 220),
            BackgroundTransparency = 1, BackgroundColor3 = Color3.fromRGB(22, 25, 36), BorderSizePixel = 0, ZIndex = 951,
        }, overlay)
        Round(card, 14)
        New("UIStroke", {Color = Color3.fromRGB(238, 166, 64), Thickness = 1.5}, card)
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.new(0, 18, 0, 16),
            Size = UDim2.new(1, -36, 0, 30), Font = Enum.Font.GothamBold,
            Text = "⚠  ДОСТУПНО ОБНОВЛЕНИЕ SIRIUS", TextColor3 = Color3.fromRGB(255, 190, 90),
            TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 952,
        }, card)
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.new(0, 18, 0, 57),
            Size = UDim2.new(1, -36, 0, 74), Font = Enum.Font.Gotham,
            Text = "На GitHub обнаружена новая версия SiriusLoader. Обновить скрипт сейчас?\nВключённые функции будут сохранены и восстановлены после перезагрузки.",
            TextColor3 = Color3.fromRGB(220, 224, 235), TextSize = 12,
            TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 952,
        }, card)
        local finished = false
        local function finish(value)
            if finished then return end
            finished = true
            choice = value
            UILists.AnimateModalOut(overlay, card)
            task.delay(0.2, function()
                if decided then decided:Fire() end
            end)
        end
        local no = New("TextButton", {
            Position = UDim2.new(0, 18, 1, -58), Size = UDim2.new(0.48, -9, 0, 40),
            BackgroundColor3 = Color3.fromRGB(65, 42, 48), Text = "НЕ ОБНОВЛЯТЬ",
            TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold,
            TextSize = 11, ZIndex = 952,
        }, card)
        Round(no, 8)
        no.MouseButton1Click:Connect(function() finish(false) end)
        local yes = New("TextButton", {
            Position = UDim2.new(0.52, 0, 1, -58), Size = UDim2.new(0.48, -18, 0, 40),
            BackgroundColor3 = Color3.fromRGB(54, 105, 78), Text = "ОБНОВИТЬ",
            TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold,
            TextSize = 12, ZIndex = 952,
        }, card)
        Round(yes, 8)
        yes.MouseButton1Click:Connect(function() finish(true) end)
        UILists.AnimateModalIn(overlay, card, UDim2.fromOffset(390, 220), UDim2.new(0.5, 0, 0.5, 0), 0.24)
        task.delay(90, function() if overlay.Parent and not finished then finish(false) end end)
        decided.Event:Wait()
        pcall(function() overlay:Destroy() end)
        pcall(function() decided:Destroy() end)
        updateDialogOpen = false

        if not choice then
            saveUpdateState(sha)
            Notify("Sirius Update", "Проверка отложена до следующего обновления файла.", 3, true)
            return
        end
        if type(writefile) ~= "function" or type(readfile) ~= "function" or type(loadstring) ~= "function" then
            Notify("Обновление", "Executor не поддерживает сохранение состояния или loadstring.", 5, true)
            return
        end

        updateBusy = true
        local cacheBust = tostring(os.time()) .. "-" .. tostring(math.floor(os.clock() * 1000000))
        local source = FetchSource(UPDATE_RAW .. "?v=" .. cacheBust)
        -- Последний резервный источник: jsDelivr CDN (ветки могут кешироваться до 12 часов).
        if not source or #source < 1000 or not IsUsableSource(source) then
            local cdnUrl = "https://cdn.jsdelivr.net/gh/sirius551/SiriusLoader@main/SiriusLoader.lua?nocache=" .. cacheBust
            local req = (ExecutorEnv.syn and ExecutorEnv.syn.request) or (http and http.request) or http_request or request
            if type(req) == "function" then
                local ok, response = pcall(req, {
                    Url = cdnUrl, Method = "GET",
                    Headers = {["Cache-Control"] = "no-cache, no-store", ["Pragma"] = "no-cache"}
                })
                if ok and type(response) == "table" and tonumber(response.StatusCode or response.Status) == 200
                    and type(response.Body) == "string" then source = response.Body end
            end
            if not source or #source < 1000 or not IsUsableSource(source) then
                source = FetchSource(cdnUrl)
            end
        end
        if not source or #source < 1000 or not IsUsableSource(source) then
            updateBusy = false
            Notify("Обновление", "Не удалось скачать новую версию ни с GitHub, ни с jsDelivr CDN.", 5, true)
            return
        end
        local snapshot = SnapshotState()
        local saved = pcall(function()
            writefile(UPDATE_PENDING_FILE, HttpService:JSONEncode(snapshot))
            saveUpdateState(sha)
        end)
        if not saved then
            updateBusy = false
            Notify("Обновление", "Не удалось сохранить включённые функции.", 5, true)
            return
        end
        local compiled, compileError = CompileSource(source)
        if type(compiled) ~= "function" then
            updateBusy = false
            pcall(function() if delfile then delfile(UPDATE_PENDING_FILE) end end)
            Notify("Обновление", "Ошибка проверки/компиляции новой версии: " .. tostring(compileError), 5, true)
            return
        end
        Notify("Sirius Update", "Сохраняю настройки и перезапускаю скрипт...", 2, true)
        task.wait(0.25)
        UnloadHub()
        task.wait(0.15)
        local ok, err = pcall(compiled)
        if not ok then warn("[SiriusLoader Update] " .. tostring(err)) end
    end

    local function checkForUpdates(manual)
        if updateBusy or updateDialogOpen then
            if manual then Notify("Sirius Update", "Проверка уже выполняется.", 2, true) end
            return
        end
        if manual then Notify("Sirius Update", "Проверяю GitHub...", 2, true) end
        local sha = getLatestCommit()
        if not sha then
            if manual then Notify("Sirius Update", "GitHub недоступен или ответ API не распознан.", 4, true) end
            return
        end
        local state = readUpdateState()
        if type(state.lastSeenCommit) ~= "string" then
            saveUpdateState(sha)
            if manual then Notify("Sirius Update", "Версия записана. Следующие изменения будут обнаруживаться автоматически.", 4, true) end
            return
        end
        if state.lastSeenCommit ~= sha then
            if manual then Notify("Sirius Update", "Найдено обновление файла SiriusLoader.lua.", 2, true) end
            showUpdateDialog(sha)
        elseif manual then
            Notify("Sirius Update", "У тебя установлена последняя версия.", 3, true)
        end
    end

    -- Регистрируем проверку в том же окружении, из которого её вызывает кнопка.
    -- Не требуем getgenv: некоторые executors предоставляют только _G.
    local checkerEnv = (ExecutorEnv) or _G
    checkerEnv.SiriusCheckUpdates = function()
        task.spawn(function()
            local ok, err = pcall(checkForUpdates, true)
            if not ok then
                warn("[Sirius Update] Check failed: " .. tostring(err))
                Notify("Sirius Update", "Ошибка проверки: " .. tostring(err), 5, true)
            end
        end)
    end

    -- Отдельная кнопка локальной перезагрузки читает Config.SourceFilePath.
    -- Этот SiriusReload по-прежнему предназначен только для получения версии с GitHub.
    checkerEnv.SiriusReload = function()
        task.spawn(function()
            if updateBusy then
                Notify("Перезагрузка", "Обновление уже выполняется.", 3, true)
                return
            end
            if type(loadstring) ~= "function" or type(writefile) ~= "function" then
                Notify("Перезагрузка", "Executor должен поддерживать loadstring и writefile.", 4, true)
                return
            end

            updateBusy = true
            SaveConfig()
            Notify("Перезагрузка", "Скачиваю последнюю версию SiriusLoader...", 3, true)

            local cacheBust = tostring(os.time()) .. "-" .. tostring(math.floor(os.clock() * 1000000))
            local source = FetchSource(UPDATE_RAW .. "?reload=" .. cacheBust)
            if not source or #source < 1000 or not IsUsableSource(source) then
                local cdnUrl = "https://cdn.jsdelivr.net/gh/sirius551/SiriusLoader@main/SiriusLoader.lua?reload=" .. cacheBust
                local req = (ExecutorEnv.syn and ExecutorEnv.syn.request) or (http and http.request) or http_request or request
                if type(req) == "function" then
                    local ok, response = pcall(req, {
                        Url = cdnUrl,
                        Method = "GET",
                        Headers = {["Cache-Control"] = "no-cache, no-store", ["Pragma"] = "no-cache"},
                    })
                    if ok and type(response) == "table"
                        and tonumber(response.StatusCode or response.Status) == 200
                        and type(response.Body) == "string" then
                        source = response.Body
                    end
                end
                if not source or #source < 1000 or not IsUsableSource(source) then
                    source = FetchSource(cdnUrl)
                end
            end

            if not source or #source < 1000 or not IsUsableSource(source) then
                updateBusy = false
                Notify("Перезагрузка", "Не удалось получить исходник с GitHub/CDN. Текущий скрипт не затронут.", 5, true)
                return
            end

            local compiled, compileError = CompileSource(source)
            if type(compiled) ~= "function" then
                updateBusy = false
                Notify("Перезагрузка", "Ошибка проверки/компиляции: " .. tostring(compileError), 5, true)
                return
            end

            local snapshot = SnapshotState()
            local saved, saveError = pcall(function()
                writefile(UPDATE_PENDING_FILE, HttpService:JSONEncode(snapshot))
            end)
            if not saved then
                updateBusy = false
                Notify("Перезагрузка", "Не удалось сохранить состояния функций: " .. tostring(saveError), 5, true)
                return
            end

            Notify("Перезагрузка", "Сохраняю состояние и запускаю свежую версию...", 2, true)
            task.wait(0.25)
            UnloadHub()
            task.wait(0.15)
            local ok, err = pcall(compiled)
            if not ok then
                warn("[SiriusLoader Reload] " .. tostring(err))
            end
        end)
    end

    -- Если getgenv существует, дополнительно публикуем туда явно.
    if type(ExecutorEnv) == "table" then
        pcall(function()
            ExecutorEnv.SiriusCheckUpdates = checkerEnv.SiriusCheckUpdates
        end)
    end
    task.spawn(function()
        local elapsed = 0
        task.wait(3)
        local env = (ExecutorEnv) or _G
        local initialInterval = math.clamp(tonumber(env.SiriusUpdateInterval) or 120, 0, 3600)
        if initialInterval > 0 then checkForUpdates(false) end
        while ScreenGui.Parent do
            task.wait(1)
            if not ScreenGui.Parent then break end
            local interval = math.clamp(tonumber(env.SiriusUpdateInterval) or 120, 0, 3600)
            if interval <= 0 then
                elapsed = 0
            else
                elapsed += 1
                if elapsed >= interval then
                    elapsed = 0
                    checkForUpdates(false)
                end
            end
        end
    end)
end)()

-- Восстанавливаем состояния переключателей после автообновления.
pcall(function()
    if isfile and readfile and isfile("SiriusLoader_PendingRestore.json") then
        local pending = HttpService:JSONDecode(readfile("SiriusLoader_PendingRestore.json"))
        if type(pending) == "table" then
            task.defer(function()
                task.wait(0.8)
                ApplySnapshot(pending, false)
                pcall(function() delfile("SiriusLoader_PendingRestore.json") end)
                Notify("Sirius Update", "Обновление завершено. Состояния функций восстановлены.", 4, true)
            end)
        end
    end
end)

;(function()
-- Больше нет отдельной заставки с нарисованной книгой: эффект раскрытия выполняет само окно.
local function PlayInitialMenuEntrance()
    if not ScreenGui.Parent or not MainFrame.Parent then return end
    if initialEntranceSkipped or uiVisible then return end
    initialEntranceStarted = true

    local restingPosition = MainFrame.Position
    local originalTopTransparency = TopBar.BackgroundTransparency
    local originalAccentTransparency = AccentLine.BackgroundTransparency
    local titleText = TitleLabel.Text
    local titleSize = TitleLabel.TextSize
    local profileName = Config.MenuAnimationMode or "smooth"
    local profileSpeed = profileName == "snappy" and 0.62 or (profileName == "minimal" and 0.42 or 1)
    local profileEase = profileName == "smooth" and Enum.EasingStyle.Quint or Enum.EasingStyle.Quad

    uiVisible = true
    local entranceToken = menuAnimationToken
    local function entranceStillActive()
        return ScreenGui.Parent ~= nil and MainFrame.Parent ~= nil
            and uiVisible and menuAnimationToken == entranceToken
    end
    SetMenuBlur(true)
    MainFrame.Visible = true

    if Config.MenuAnimation == "none" then
        MainFrame.Position = restingPosition
        MainFrame.Size = UDim2.new(0, frameWidth, 0, minimized and 38 or frameHeight)
        MainFrame.Rotation = 0
        MainFrame.BackgroundTransparency = Config.Transparency
        MainScale.Scale = Config.Scale
        TopBar.BackgroundTransparency = originalTopTransparency
        AccentLine.BackgroundTransparency = originalAccentTransparency
        TitleLabel.TextTransparency = 0
        Body.Visible = not minimized
        Body.Position = UDim2.new(0, 0, 0, bodyTop)
        ClampFrameToScreen(MainFrame)
        return
    end

    if profileName == "minimal" then
        MainFrame.Position = restingPosition
        MainFrame.Size = UDim2.new(0, frameWidth, 0, minimized and 38 or frameHeight)
        MainFrame.Rotation = 0
        MainFrame.BackgroundTransparency = 1
        MainScale.Scale = Config.Scale
        Body.Visible = not minimized
        Body.Position = UDim2.new(0, 0, 0, bodyTop + 4)
        TopBar.BackgroundTransparency = 1
        AccentLine.BackgroundTransparency = 1
        TitleLabel.TextTransparency = 1
        Tween(MainFrame, 0.18, {BackgroundTransparency = Config.Transparency}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        Tween(TopBar, 0.18, {BackgroundTransparency = originalTopTransparency}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        Tween(AccentLine, 0.18, {BackgroundTransparency = originalAccentTransparency}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        Tween(TitleLabel, 0.18, {TextTransparency = 0}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        if not minimized then
            Tween(Body, 0.18, {Position = UDim2.new(0, 0, 0, bodyTop)}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        end
        task.wait(0.20)
        if entranceStillActive() then
            TitleLabel.TextTransparency = 0
            MainFrame.BackgroundTransparency = Config.Transparency
            TopBar.BackgroundTransparency = originalTopTransparency
            AccentLine.BackgroundTransparency = originalAccentTransparency
            MainScale.Scale = Config.Scale
            if not minimized then Body.Visible = true end
            ClampFrameToScreen(MainFrame)
        end
        return
    end

    MainFrame.Position = UDim2.new(
        restingPosition.X.Scale, restingPosition.X.Offset,
        restingPosition.Y.Scale, restingPosition.Y.Offset
    )
    -- Панель появляется из центральной линии и симметрично расширяется в стороны.
    MainFrame.Size = UDim2.new(0, 18, 0, minimized and 38 or frameHeight)
    MainFrame.Rotation = 0
    MainFrame.BackgroundTransparency = 1
    MainScale.Scale = math.max(Config.Scale * 0.96, 0.05)
    TopBar.BackgroundTransparency = 1
    AccentLine.BackgroundTransparency = 1
    TitleLabel.TextTransparency = 1

    local revealSeam = New("Frame", {
        Name = "InitialMenuRevealSeam",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(0, 2, 1, -22),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        ZIndex = 90,
        Active = false,
    }, MainFrame)
    Round(revealSeam, 2)

    -- Показываем функции в начале раскрытия, когда окну уже хватает ширины;
    -- это сохраняет раннее появление, но убирает одиночный кадр с обрезанным содержимым.
    Body.Visible = false
    Body.Position = UDim2.new(0, 0, 0, bodyTop + (isMobile and 8 or 12))

    local introTitle = New("TextLabel", {
        Name = "IntroHeaderTitle",
        BackgroundTransparency = 1,
        Position = UDim2.new(0, isMobile and -48 or -58, 0, 0),
        Size = UDim2.fromOffset(46, isMobile and 46 or 48),
        Font = Enum.Font.GothamBlack,
        Text = "SL",
        TextColor3 = Theme.Text,
        TextSize = isMobile and 18 or 20,
        TextTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ClipsDescendants = true,
        ZIndex = 20,
    }, TopBar)

    local moveDuration = (isMobile and 0.62 or 0.72) * profileSpeed
    task.delay(moveDuration * 0.18, function()
        if entranceStillActive() and not minimized and Body.Parent then
            Body.Visible = true
        end
    end)
    Tween(MainFrame, moveDuration, {
        Size = UDim2.new(0, frameWidth, 0, minimized and 38 or frameHeight),
        BackgroundTransparency = Config.Transparency,
    }, profileEase, Enum.EasingDirection.Out)
    Tween(MainScale, moveDuration, {Scale = Config.Scale}, profileEase, Enum.EasingDirection.Out)
    Tween(TopBar, moveDuration * 0.8, {BackgroundTransparency = originalTopTransparency}, profileEase, Enum.EasingDirection.Out)
    Tween(AccentLine, moveDuration * 0.9, {BackgroundTransparency = originalAccentTransparency}, profileEase, Enum.EasingDirection.Out)
    Tween(introTitle, 0.48 * profileSpeed, {
        Position = TitleLabel.Position,
        TextTransparency = 0,
    }, profileName == "smooth" and Enum.EasingStyle.Back or profileEase, Enum.EasingDirection.Out)
    if not minimized then
        Tween(Body, 0.42 * profileSpeed, {Position = UDim2.new(0, 0, 0, bodyTop)}, profileEase, Enum.EasingDirection.Out)
    end
    Tween(revealSeam, moveDuration * 0.62, {BackgroundTransparency = 1}, profileEase, Enum.EasingDirection.Out)
    task.delay(moveDuration * 0.68, function()
        if revealSeam and revealSeam.Parent then revealSeam:Destroy() end
    end)

    task.wait(0.42 * profileSpeed)
    if not entranceStillActive() or not introTitle.Parent then
        if introTitle.Parent then introTitle:Destroy() end
        if revealSeam and revealSeam.Parent then revealSeam:Destroy() end
        if TitleLabel.Parent then TitleLabel.TextTransparency = 0 end
        if TopBar.Parent then TopBar.BackgroundTransparency = originalTopTransparency end
        if AccentLine.Parent then AccentLine.BackgroundTransparency = originalAccentTransparency end
        return
    end

    -- Короткая метка SL расширяется на месте до полного названия.
    introTitle.Text = titleText
    introTitle.TextSize = isMobile and 18 or 18
    Tween(introTitle, 0.42 * profileSpeed, {
        Size = TitleLabel.Size,
        TextSize = titleSize,
    }, profileEase, Enum.EasingDirection.Out)

    task.wait(0.30 * profileSpeed)
    if not entranceStillActive() then
        if introTitle.Parent then introTitle:Destroy() end
        if revealSeam and revealSeam.Parent then revealSeam:Destroy() end
        if TitleLabel.Parent then TitleLabel.TextTransparency = 0 end
        if TopBar.Parent then TopBar.BackgroundTransparency = originalTopTransparency end
        if AccentLine.Parent then AccentLine.BackgroundTransparency = originalAccentTransparency end
        return
    end
    if introTitle.Parent and TitleLabel.Parent then
        Tween(introTitle, 0.20 * profileSpeed, {TextTransparency = 1}, profileEase, Enum.EasingDirection.Out)
        Tween(TitleLabel, 0.22 * profileSpeed, {TextTransparency = 0}, profileEase, Enum.EasingDirection.Out)
        task.wait(0.24 * profileSpeed)
        if introTitle.Parent then introTitle:Destroy() end
    end

    if not entranceStillActive() then
        if introTitle.Parent then introTitle:Destroy() end
        if revealSeam and revealSeam.Parent then revealSeam:Destroy() end
        TitleLabel.TextTransparency = 0
        TopBar.BackgroundTransparency = originalTopTransparency
        AccentLine.BackgroundTransparency = originalAccentTransparency
        return
    end
    TitleLabel.TextTransparency = 0
    MainFrame.Position = restingPosition
    MainFrame.Rotation = 0
    MainFrame.Size = UDim2.new(0, frameWidth, 0, minimized and 38 or frameHeight)
    MainFrame.BackgroundTransparency = Config.Transparency
    MainScale.Scale = Config.Scale
    TopBar.BackgroundTransparency = originalTopTransparency
    AccentLine.BackgroundTransparency = originalAccentTransparency
    if not minimized then
        Body.Visible = true
        Body.Position = UDim2.new(0, 0, 0, bodyTop)
    end
    ClampFrameToScreen(MainFrame)
end

SelectTab("Home")
task.defer(function()
    if Sidebar and Sidebar.Parent then
        Sidebar.CanvasPosition = Vector2.zero
        if SidebarLayout then
            local content = SidebarLayout.AbsoluteContentSize
            if isMobile then
                Sidebar.CanvasSize = UDim2.new(0, content.X + 12, 0, 0)
            else
                Sidebar.CanvasSize = UDim2.new(0, 0, 0, content.Y + 18)
            end
        end
    end
end)
MainFrame.Visible = false
MainFrame.BackgroundTransparency = math.clamp(tonumber(Config.Transparency) or 0, 0, 0.85)
WallpaperTint.BackgroundColor3 = isLightTheme and Color3.fromRGB(242, 245, 251) or THEMES.dark.Background
WallpaperTint.BackgroundTransparency = math.clamp(0.42 + (tonumber(Config.Transparency) or 0) * 0.5, 0.42, 0.9)
WallpaperImage.ImageTransparency = isLightTheme and 1 or math.clamp(tonumber(Config.WallpaperTransparency) or 0.15, 0, 0.9)
ApplyWallpaper()

task.spawn(function()

    -- Даём скрипту завершить инициализацию. В это время плавающая кнопка уже работает.
    task.wait(2)
    if not ScreenGui.Parent then return end

    -- Если пользователь сам открыл/закрыл меню до автопоявления, не перехватываем управление.
    if not initialEntranceSkipped and not uiVisible then
        local revealOk, revealError = pcall(PlayInitialMenuEntrance)
        if not revealOk then
            warn("[SiriusLoader Menu Entrance] " .. tostring(revealError))
            uiVisible = false
            TitleLabel.TextTransparency = 0
            TopBar.BackgroundTransparency = dashboardMode and 0.12 or 0.04
            AccentLine.BackgroundTransparency = 0
            SetVisible(true)
        end
    end
    if not ScreenGui.Parent then return end
    Notify("SiriusLoader загружен", "Меню: " .. Config.ToggleKey .. " или ☰", 3)
    if not Config.TutorialCompleted then
        task.wait(0.28)
        local tutorialOk, tutorialError = pcall(RunBasicTutorial)
        if not tutorialOk then
            warn("[SiriusLoader Tutorial] " .. tostring(tutorialError))
            Config.TutorialCompleted = true
            SaveConfig()
        end
    end
end)
print("[SiriusLoader]: v23 initialization complete!")
end)()

