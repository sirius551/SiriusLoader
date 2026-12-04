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
    return keyName, modifiers
end
Config.HiddenTabs = type(Config.HiddenTabs) == "table" and Config.HiddenTabs or {}
-- All categories are visible by default. Do not let stale auto-saved flags hide the sidebar.
Config.HiddenTabs = {}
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

local function Notify(title, text, dur, force)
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

local function BeginBindCapture(onKey, onTimeout)
    if Listening then return false end
    StopBindCapture()
    Listening = true
    bindCaptureToken += 1
    local token = bindCaptureToken
    bindCaptureConnection = UIS.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local keyName = input.KeyCode.Name
        if keyName == "Unknown" or keyName == "LeftControl" or keyName == "RightControl"
            or keyName == "LeftShift" or keyName == "RightShift"
            or keyName == "LeftAlt" or keyName == "RightAlt" then return end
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
                    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl) then table.insert(modifiers, "Ctrl") end
                    if UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift) then table.insert(modifiers, "Shift") end
                    if UIS:IsKeyDown(Enum.KeyCode.LeftAlt) or UIS:IsKeyDown(Enum.KeyCode.RightAlt) then table.insert(modifiers, "Alt") end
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
    if q ~= "" then
        for _, tab in pairs(UIState.Tabs) do
            if tab.Page then tab.Page.Visible = false end
        end
        GlobalSearchUI.Results.Visible = true
        for _, child in ipairs(GlobalSearchUI.Results:GetChildren()) do
            if child.Name == "GlobalSearchResultRow" then child:Destroy() end
        end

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
        Round(valLabel, 6)
        local valueInputStroke = New("UIStroke", {
            Color = Theme.ElementHover, Transparency = 0.72, Thickness = 1,
        }, valLabel)
        local trackParent = f
        local trackPosition = UDim2.new(0, 12, 0, dashboardMode and 42 or 44)
        local trackSize = UDim2.new(1, -24, 0, dashboardMode and 7 or 6)
        local trackInputArea = nil
        if isMobile then
            trackInputArea = New("Frame", {
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Position = UDim2.new(0, 6, 0, 46),
                Size = UDim2.new(1, -12, 0, 32),
                Active = true,
            }, f)
            trackParent = trackInputArea
            trackPosition = UDim2.new(0, 4, 0.5, -3)
            trackSize = UDim2.new(1, -8, 0, 7)
        end
        local track = New("Frame", {
            BackgroundColor3 = dashboardMode and Color3.fromRGB(55, 55, 70) or Color3.fromRGB(58, 65, 80),
            BorderSizePixel = 0, Active = true,
            Position = trackPosition, Size = trackSize,
        }, trackParent)
        Round(track, 3)
        local fill = New("Frame", {BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0)}, track)
        BindAccent(fill, "BackgroundColor3")
        Round(fill, 3)
        local sliderKnob = nil
        if not dashboardMode then
            sliderKnob = New("Frame", {
                BackgroundColor3 = Theme.Text, BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.new(0, 13, 0, 13),
                ZIndex = 3,
            }, track)
            Round(sliderKnob, 7)
            New("UIStroke", {Color = Theme.Accent, Thickness = 2, Transparency = 0.05}, sliderKnob)
        end

        local function fmt(v)
            local m = 10 ^ decimals
            return math.floor(v * m + 0.5) / m
        end
        local obj = {Kind = "slider", Min = min, Max = max, OnRelease = (nil :: any)}
        local function setValue(v, silent)
            v = tonumber(v) or value or min
            value = fmt(math.clamp(v, min, max))
            local a = max == min and 0 or (value - min) / (max - min)
            fill.Size = UDim2.new(a, 0, 1, 0)
            if sliderKnob then sliderKnob.Position = UDim2.new(a, 0, 0.5, 0) end
            local displayText = string.format("%." .. tostring(decimals) .. "f", value)
            if decimals > 0 then
                displayText = displayText:gsub("0+$", ""):gsub("%.$", "")
            end
            valLabel.Text = displayText
            if not silent and type(callback) == "function" then
                local ok, err = pcall(callback, value)
                if not ok then warn("[ScriptHub Slider Error]: " .. text .. " -> " .. tostring(err)) end
            end
        end
        function obj:Set(v, silent) setValue(v, silent) end
        function obj:Get() return value end
        function obj:SetBounds(nextMin, nextMax)
            nextMin = tonumber(nextMin) or min
            nextMax = tonumber(nextMax) or max
            if nextMax < nextMin then nextMin, nextMax = nextMax, nextMin end
            min, max = nextMin, nextMax
            obj.Min, obj.Max = min, max
            setValue(value, true)
        end

        valLabel.Focused:Connect(function()
            Tween(valLabel, 0.12, {BackgroundTransparency = 0}, Enum.EasingStyle.Quad)
            Tween(valueInputStroke, 0.12, {Color = Theme.Accent, Transparency = 0.12}, Enum.EasingStyle.Quad)
        end)
        valLabel.FocusLost:Connect(function()
            local raw = tostring(valLabel.Text or ""):gsub(",", "."):match("^%s*(.-)%s*$")
            local parsed = tonumber(raw)
            if parsed == nil then
                setValue(value, true)
                Notify("Числовое поле", "Введи корректное число от " .. tostring(min) .. " до " .. tostring(max), 2, true)
            else
                setValue(parsed, false)
                if obj.OnRelease then
                    local ok, err = pcall(obj.OnRelease, value)
                    if not ok then warn("[SiriusLoader Slider Input Error]: " .. tostring(err)) end
                end
            end
            Tween(valLabel, 0.12, {BackgroundTransparency = 0.12}, Enum.EasingStyle.Quad)
            Tween(valueInputStroke, 0.12, {Color = Theme.ElementHover, Transparency = 0.72}, Enum.EasingStyle.Quad)
        end)

        local dragging = false
        local myTouchId = nil  -- TouchInputObject, захваченный этим слайдером
        local function fromInput(x)
            local trackWidth = math.max(track.AbsoluteSize.X, 1)
            local alpha = math.clamp((x - track.AbsolutePosition.X) / trackWidth, 0, 1)
            setValue(min + (max - min) * alpha)
        end
        local function release()
            if not dragging then return end
            dragging = false
            if ActiveSliderTouch == myTouchId then ActiveSliderTouch = nil end
            if ActiveSliderDrag and ActiveSliderDrag.Owner == obj then ActiveSliderDrag = nil end
            myTouchId = nil
            page.ScrollingEnabled = true
            if obj.OnRelease then
                local ok, err = pcall(obj.OnRelease, value)
                if not ok then warn("[SiriusLoader Slider Release Error]: " .. tostring(err)) end
            end
        end
        local function beginSliderInput(input)
            if dragging or ActiveSliderDrag ~= nil then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
            elseif input.UserInputType == Enum.UserInputType.Touch then
                if ActiveSliderTouch ~= nil then return end
                ActiveSliderTouch = input
                myTouchId = input
                dragging = true
            else
                return
            end
            page.ScrollingEnabled = false
            ActiveSliderDrag = {
                Owner = obj,
                Touch = myTouchId,
                Update = fromInput,
                Release = release,
                Cancel = function()
                    if dragging then
                        dragging = false
                        page.ScrollingEnabled = true
                    end
                    if ActiveSliderTouch == myTouchId then ActiveSliderTouch = nil end
                    if ActiveSliderDrag and ActiveSliderDrag.Owner == obj then ActiveSliderDrag = nil end
                    myTouchId = nil
                end,
            }
            fromInput(input.Position.X)
        end
        track.InputBegan:Connect(beginSliderInput)
        if trackInputArea then trackInputArea.InputBegan:Connect(beginSliderInput) end

        setValue(value, true)
        register(f, text)
        -- Регистрируем в реестре конфигов
        local regKey = name .. "/" .. text
        WidgetRegistry[regKey] = obj
        return obj
    end


    -- Поисковый выпадающий список. Popup создаётся поверх ScreenGui, чтобы
    -- не обрезаться карточкой Section и корректно работать в обеих темах.
    local function createChoiceWidget(text, options, defaultValue, callback, multi)
        local values = {}
        local function valueOf(option)
            if type(option) == "table" then
                return tostring(option.value or option.id or option.name or option.label or "")
            end
            return tostring(option)
        end
        local function labelOf(option)
            if type(option) == "table" then
                return tostring(option.label or option.name or option.value or option.id or "")
            end
            return tostring(option)
        end
        local function setOptions(source)
            values = {}
            if type(source) == "table" then
                for _, option in ipairs(source) do
                    local value = valueOf(option)
                    if value ~= "" then
                        table.insert(values, {value = value, label = labelOf(option)})
                    end
                end
            end
        end
        setOptions(options)

        local frame = New("Frame", {
            BackgroundColor3 = Theme.Element, BackgroundTransparency = dashboardMode and 1 or 0.10,
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = nextOrder(),
        }, currentSectionContainer)
        Round(frame, 10)
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 0),
            Size = UDim2.new(0.42, -12, 1, 0), Font = Enum.Font.GothamMedium,
            Text = mobileDisplayText(text, 20), TextColor3 = Theme.Text,
            TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
        }, frame)
        local chooseButton = New("TextButton", {
            BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0),
            Size = UDim2.new(0.56, -2, 0, 28), Font = Enum.Font.GothamMedium,
            Text = "", TextColor3 = Theme.SubText, TextSize = 10,
            TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false,
        }, frame)
        Round(chooseButton, 7)

        local selected = multi and {} or nil
        if multi then
            if type(defaultValue) == "table" then
                for _, value in ipairs(defaultValue) do
                    table.insert(selected, tostring(value))
                end
            end
        else
            selected = defaultValue ~= nil and tostring(defaultValue) or (values[1] and values[1].value or "")
        end

        local function isValid(value)
            for _, option in ipairs(values) do
                if option.value == tostring(value) then return true end
            end
            return false
        end
        local function contains(value)
            for _, item in ipairs(selected) do
                if item == value then return true end
            end
            return false
        end
        local function refreshButton()
            if multi then
                if #selected == 0 then
                    chooseButton.Text = "Выбрать..."
                elseif #selected <= 2 then
                    chooseButton.Text = table.concat(selected, ", ")
                else
                    chooseButton.Text = tostring(#selected) .. " выбрано"
                end
            else
                local display = "Не выбрано"
                for _, option in ipairs(values) do
                    if option.value == selected then display = option.label break end
                end
                chooseButton.Text = display .. "  v"
            end
        end
        local function notifyChange(silent)
            refreshButton()
            if not silent and type(callback) == "function" then
                local ok, err = pcall(callback, multi and table.clone(selected) or selected)
                if not ok then warn("[SiriusLoader Dropdown Error] " .. tostring(text) .. ": " .. tostring(err)) end
            end
        end
        local popup, overlay
        local function closePopup(instant)
            local oldPopup, oldOverlay = popup, overlay
            popup, overlay = nil, nil
            if not oldPopup and oldOverlay then
                pcall(function() oldOverlay:Destroy() end)
                return
            end
            if not oldPopup then return end
            if instant or not oldPopup.Parent then
                pcall(function()
                    if oldOverlay and oldOverlay.Parent then oldOverlay:Destroy()
                    elseif oldPopup.Parent then oldPopup:Destroy() end
                end)
                return
            end

            local currentSize = oldPopup.Size
            local scale = oldPopup:FindFirstChildOfClass("UIScale")
            local stroke = oldPopup:FindFirstChildOfClass("UIStroke")
            Tween(oldPopup, 0.16, {
                Size = UDim2.fromOffset(currentSize.X.Offset, math.min(52, currentSize.Y.Offset)),
                BackgroundTransparency = 1,
            }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            if scale then
                Tween(scale, 0.16, {Scale = 0.96}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            end
            if stroke then
                Tween(stroke, 0.13, {Transparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            end
            task.delay(0.18, function()
                pcall(function()
                    if oldOverlay and oldOverlay.Parent then oldOverlay:Destroy()
                    elseif oldPopup.Parent then oldPopup:Destroy() end
                end)
            end)
        end
        local function setValue(value, silent)
            if multi then
                local nextValues = {}
                local seen = {}
                if type(value) == "table" then
                    for _, candidate in ipairs(value) do
                        candidate = tostring(candidate)
                        if isValid(candidate) and not seen[candidate] then
                            seen[candidate] = true
                            table.insert(nextValues, candidate)
                        end
                    end
                end
                selected = nextValues
            else
                value = tostring(value or "")
                selected = isValid(value) and value or (values[1] and values[1].value or "")
            end
            notifyChange(silent)
        end
        local choiceRowHeight = isMobile and 42 or 34
        local function renderOptions(list, searchBox, scroll, layout)
            for _, child in ipairs(scroll:GetChildren()) do
                if child:IsA("TextButton") or child.Name == "SiriusChoiceEmpty" then
                    child:Destroy()
                end
            end
            local query = string.lower(tostring(searchBox.Text or ""))
            local order = 0
            for _, option in ipairs(list) do
                if query == "" or string.find(string.lower(option.label), query, 1, true)
                    or string.find(string.lower(option.value), query, 1, true) then
                    order += 1
                    local chosen = multi and contains(option.value) or (not multi and selected == option.value)
                    local row = New("TextButton", {
                        Name = "SiriusChoiceOption", BackgroundColor3 = chosen and Theme.Accent or Theme.Element,
                        BackgroundTransparency = chosen and 0.12 or 0.08, BorderSizePixel = 0,
                        Size = UDim2.new(1, -6, 0, choiceRowHeight), LayoutOrder = order,
                        Font = Enum.Font.GothamMedium, Text = (chosen and "✓  " or "    ") .. option.label,
                        TextColor3 = Theme.Text, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false, ZIndex = 904,
                    }, scroll)
                    Round(row, 6)
                    New("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 6)}, row)
                    row.MouseButton1Click:Connect(function()
                        if multi then
                            if contains(option.value) then
                                for i = #selected, 1, -1 do
                                    if selected[i] == option.value then table.remove(selected, i) end
                                end
                            else
                                table.insert(selected, option.value)
                            end
                            notifyChange(false)
                            renderOptions(values, searchBox, scroll, layout)
                        else
                            setValue(option.value, false)
                            closePopup(false)
                        end
                    end)
                end
            end
            if order == 0 then
                local empty = New("TextLabel", {
                    Name = "SiriusChoiceEmpty",
                    BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, choiceRowHeight),
                    Font = Enum.Font.Gotham, Text = "Ничего не найдено",
                    TextColor3 = Theme.SubText, TextSize = 10, ZIndex = 904,
                }, scroll)
            end
            scroll.CanvasSize = UDim2.new(0, 0, 0, math.max(layout.AbsoluteContentSize.Y + 4, 0))
        end
        local function openPopup()
            closePopup(true)
            local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or bootViewport
            local popupMargin = isMobile and 10 or 20
            local width = math.min(isMobile and 420 or 360,
                math.max(isMobile and 200 or 210, viewport.X - popupMargin))
            local contentHeight = #values * (choiceRowHeight + 3) + 64
            local viewportHeight = math.max(128, viewport.Y - (isMobile and 20 or 24))
            local height = math.min(isMobile and 420 or 380, viewportHeight,
                math.max(isMobile and 128 or 148, contentHeight))
            local x = math.clamp(chooseButton.AbsolutePosition.X + chooseButton.AbsoluteSize.X - width, 8, math.max(8, viewport.X - width - 8))
            local y = chooseButton.AbsolutePosition.Y + chooseButton.AbsoluteSize.Y + 4
            if y + height > viewport.Y - 8 then
                y = math.max(8, chooseButton.AbsolutePosition.Y - height - 4)
            end
            overlay = New("TextButton", {
                Name = "SiriusChoiceOverlay", BackgroundTransparency = 1, BorderSizePixel = 0,
                Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 0), ZIndex = 900,
            }, ScreenGui)
            overlay.MouseButton1Click:Connect(function() closePopup(false) end)
            popup = New("Frame", {
                Name = "SiriusChoicePopup", Position = UDim2.fromOffset(x, y),
                Size = UDim2.fromOffset(width, 42), BackgroundColor3 = Theme.Background,
                BackgroundTransparency = 1,
                BorderSizePixel = 0, ZIndex = 901, ClipsDescendants = true,
            }, overlay)
            Round(popup, 10)
            local popupScale = New("UIScale", {Scale = 0.96}, popup)
            local popupStroke = New("UIStroke", {Color = Theme.Accent, Thickness = 1, Transparency = 1}, popup)
            local searchBox = New("TextBox", {
                BackgroundColor3 = Theme.Top, BackgroundTransparency = 0.08, BorderSizePixel = 0,
                Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 0, 32),
                Font = Enum.Font.Gotham, Text = "", PlaceholderText = "Поиск...",
                TextColor3 = Theme.Text, PlaceholderColor3 = Theme.SubText,
                TextSize = isMobile and 13 or 10, ClearTextOnFocus = false, ZIndex = 903,
            }, popup)
            Round(searchBox, 6)
            local scroll = New("ScrollingFrame", {
                BackgroundTransparency = 1, BorderSizePixel = 0,
                Position = UDim2.fromOffset(5, 46), Size = UDim2.new(1, -10, 1, -51),
                ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent,
                CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.None,
                ZIndex = 902,
            }, popup)
            local layout = New("UIListLayout", {
                Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
            }, scroll)
            New("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4)}, scroll)
            searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                renderOptions(values, searchBox, scroll, layout)
            end)
            renderOptions(values, searchBox, scroll, layout)
            Tween(popup, 0.24, {
                Size = UDim2.fromOffset(width, height),
                BackgroundTransparency = 0,
            }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            Tween(popupScale, 0.24, {Scale = 1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            Tween(popupStroke, 0.24, {Transparency = 0.38}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            -- Do not summon the mobile keyboard immediately: it covers the results.
            -- The user can still tap the search box when they actually need to search.
            if not isMobile then searchBox:CaptureFocus() end
        end

        chooseButton.MouseButton1Click:Connect(openPopup)
        local obj = {Kind = multi and "multidropdown" or "dropdown"}
        function obj:Get() return multi and table.clone(selected) or selected end
        function obj:Set(value, silent) setValue(value, silent) end
        function obj:SetOptions(nextOptions)
            setOptions(nextOptions)
            setValue(selected, true)
        end
        function obj:DestroyPopup() closePopup() end
        setValue(selected, true)
        OnUnload(function() closePopup(true) end)
        register(frame, text)
        WidgetRegistry[name .. "/" .. text] = obj
        return obj
    end

    function tab:Dropdown(text, options, defaultValue, callback)
        return createChoiceWidget(text, options, defaultValue, callback, false)
    end

    function tab:MultiDropdown(text, options, defaultValues, callback)
        return createChoiceWidget(text, options, defaultValues, callback, true)
    end

    -- RangeSlider составлен из двух синхронизированных Slider и сохраняет
    -- единое значение {min, max} в профилях.
    function tab:RangeSlider(text, min, max, defaultMin, defaultMax, callback, decimals)
        min, max = tonumber(min) or 0, tonumber(max) or 100
        if max < min then min, max = max, min end
        local low = math.clamp(tonumber(defaultMin) or min, min, max)
        local high = math.clamp(tonumber(defaultMax) or max, min, max)
        if low > high then low, high = high, low end
        local lowSlider, highSlider
        local updating = false
        local function changed(source)
            if updating then return end
            updating = true
            if low > high then
                if source == "low" then high = low highSlider:Set(high, true)
                else low = high lowSlider:Set(low, true) end
            end
            updating = false
            if type(callback) == "function" then
                local ok, err = pcall(callback, low, high)
                if not ok then warn("[SiriusLoader RangeSlider Error] " .. tostring(text) .. ": " .. tostring(err)) end
            end
        end
        lowSlider = self:Slider(tostring(text) .. " · от", min, max, low, function(value)
            low = value
            changed("low")
        end, decimals)
        highSlider = self:Slider(tostring(text) .. " · до", min, max, high, function(value)
            high = value
            changed("high")
        end, decimals)
        local lowKey, highKey = name .. "/" .. tostring(text) .. " · от", name .. "/" .. tostring(text) .. " · до"
        WidgetRegistry[lowKey], WidgetRegistry[highKey] = nil, nil
        local obj = {Kind = "range", Min = min, Max = max, OnRelease = nil}
        local function notifyRelease()
            if type(obj.OnRelease) == "function" then
                local ok, err = pcall(obj.OnRelease, low, high)
                if not ok then warn("[SiriusLoader RangeSlider Release Error] " .. tostring(err)) end
            end
        end
        lowSlider.OnRelease = notifyRelease
        highSlider.OnRelease = notifyRelease
        function obj:Get() return {low, high} end
        function obj:Set(value, silent)
            if type(value) ~= "table" then return end
            local a = math.clamp(tonumber(value[1] or value.min) or min, min, max)
            local b = math.clamp(tonumber(value[2] or value.max) or max, min, max)
            if a > b then a, b = b, a end
            updating = true
            low, high = a, b
            lowSlider:Set(low, true)
            highSlider:Set(high, true)
            updating = false
            if not silent and type(callback) == "function" then pcall(callback, low, high) end
        end
        WidgetRegistry[name .. "/" .. text] = obj
        return obj
    end

    -- Компактный HEX/RGBA picker. Get/Set используют обычную таблицу чисел,
    -- поэтому цвет безопасно проходит через JSON-конфиги и буфер обмена.
    function tab:ColorPicker(text, defaultColor, callback)
        local function unpackColor(value)
            if typeof(value) == "Color3" then
                return math.floor(value.R * 255 + 0.5), math.floor(value.G * 255 + 0.5), math.floor(value.B * 255 + 0.5), 1
            end
            if type(value) == "table" then
                return math.clamp(math.floor(tonumber(value[1] or value.r) or 114), 0, 255),
                    math.clamp(math.floor(tonumber(value[2] or value.g) or 137), 0, 255),
                    math.clamp(math.floor(tonumber(value[3] or value.b) or 218), 0, 255),
                    math.clamp(tonumber(value[4] or value.a) or 1, 0, 1)
            end
            return 114, 137, 218, 1
        end
        local red, green, blue, alpha = unpackColor(defaultColor)
        local frame = New("Frame", {
            BackgroundColor3 = Theme.Element, BackgroundTransparency = dashboardMode and 1 or 0.10,
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, isMobile and 88 or 74), LayoutOrder = nextOrder(),
        }, currentSectionContainer)
        Round(frame, 10)
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 0),
            Size = UDim2.new(0.42, -12, 1, 0), Font = Enum.Font.GothamMedium,
            Text = mobileDisplayText(text, 20), TextColor3 = Theme.Text, TextSize = 11,
            TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
        }, frame)
        local swatch = New("Frame", {
            BackgroundColor3 = Color3.fromRGB(red, green, blue), BorderSizePixel = 0,
            Position = UDim2.new(0.43, 0, 0, 7), Size = UDim2.fromOffset(24, 24),
        }, frame)
        Round(swatch, 6)
        New("UIStroke", {Color = Theme.Text, Transparency = 0.65, Thickness = 1}, swatch)
        local hexBox = New("TextBox", {
            BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
            Position = UDim2.new(0.43, 31, 0, 7), Size = UDim2.new(0.57, -86, 0, isMobile and 30 or 24),
            Font = Enum.Font.GothamBold, Text = string.format("#%02X%02X%02X", red, green, blue),
            TextColor3 = Theme.Text, TextSize = 10, ClearTextOnFocus = false,
        }, frame)
        Round(hexBox, 6)
        local alphaBox = New("TextBox", {
            BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 7),
            Size = UDim2.fromOffset(46, isMobile and 30 or 24), Font = Enum.Font.GothamBold,
            Text = tostring(alpha), TextColor3 = Theme.SubText, TextSize = 10,
            ClearTextOnFocus = false,
        }, frame)
        Round(alphaBox, 6)
        local rgbBox = New("TextBox", {
            Name = "ColorPickerRGB",
            BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
            Position = UDim2.new(0.43, 0, 0, isMobile and 45 or 39),
            Size = UDim2.new(0.57, -8, 0, isMobile and 30 or 24),
            Font = Enum.Font.Gotham, Text = string.format("%d, %d, %d", red, green, blue),
            TextColor3 = Theme.SubText, TextSize = 10, ClearTextOnFocus = false,
            PlaceholderText = "R, G, B",
        }, frame)
        Round(rgbBox, 6)
        local function refreshColor(silent)
            swatch.BackgroundColor3 = Color3.fromRGB(red, green, blue)
            swatch.BackgroundTransparency = 1 - alpha
            hexBox.Text = string.format("#%02X%02X%02X", red, green, blue)
            alphaBox.Text = string.format("%.2f", alpha)
            rgbBox.Text = string.format("%d, %d, %d", red, green, blue)
            if not silent and type(callback) == "function" then
                local ok, err = pcall(callback, Color3.fromRGB(red, green, blue), alpha)
                if not ok then warn("[SiriusLoader ColorPicker Error] " .. tostring(text) .. ": " .. tostring(err)) end
            end
        end
        local function parseHex()
            local value = tostring(hexBox.Text or ""):gsub("#", ""):gsub("%s", "")
            if #value ~= 6 or not value:match("^%x%x%x%x%x%x$") then return false end
            red = tonumber(value:sub(1, 2), 16)
            green = tonumber(value:sub(3, 4), 16)
            blue = tonumber(value:sub(5, 6), 16)
            alpha = math.clamp(tonumber(alphaBox.Text) or alpha, 0, 1)
            refreshColor(false)
            return true
        end
        hexBox.FocusLost:Connect(function()
            if not parseHex() then
                Notify("Color Picker", "HEX должен быть в формате #RRGGBB", 3, true)
                refreshColor(true)
            end
        end)
        rgbBox.FocusLost:Connect(function()
            local values = {}
            for part in tostring(rgbBox.Text or ""):gmatch("[^,%s]+") do
                table.insert(values, tonumber(part))
            end
            if #values ~= 3 or not values[1] or not values[2] or not values[3] then
                Notify("Color Picker", "RGB должен быть в формате 114, 137, 218", 3, true)
                refreshColor(true)
                return
            end
            red = math.clamp(math.floor(values[1] + 0.5), 0, 255)
            green = math.clamp(math.floor(values[2] + 0.5), 0, 255)
            blue = math.clamp(math.floor(values[3] + 0.5), 0, 255)
            refreshColor(false)
        end)
        alphaBox.FocusLost:Connect(function()
            alpha = math.clamp(tonumber(alphaBox.Text) or alpha, 0, 1)
            refreshColor(false)
        end)
        local obj = {Kind = "color"}
        function obj:Get() return {red, green, blue, alpha} end
        function obj:Set(value, silent)
            red, green, blue, alpha = unpackColor(value)
            refreshColor(silent)
        end
        refreshColor(true)
        register(frame, text)
        WidgetRegistry[name .. "/" .. text] = obj
        return obj
    end

    function tab:SegmentedControl(text, options, defaultValue, callback)
        local choices = {}
        local choiceLabels = {}
        for _, option in ipairs(type(options) == "table" and options or {}) do
            if type(option) == "table" then
                local value = tostring(option.id or option.value or option.label or "")
                if value ~= "" then
                    table.insert(choices, value)
                    choiceLabels[value] = tostring(option.label or option.name or value)
                end
            else
                local value = tostring(option)
                table.insert(choices, value)
                choiceLabels[value] = value
            end
        end
        local selected = tostring(defaultValue or choices[1] or "")
        if not table.find(choices, selected) then selected = choices[1] or "" end
        local frame = New("Frame", {
            BackgroundColor3 = Theme.Element, BackgroundTransparency = dashboardMode and 1 or 0.10,
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, isMobile and 72 or 58), LayoutOrder = nextOrder(),
        }, currentSectionContainer)
        Round(frame, 10)
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 2),
            Size = UDim2.new(1, -24, 0, 18), Font = Enum.Font.GothamMedium,
            Text = text, TextColor3 = Theme.SubText, TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, frame)
        local holder = New("Frame", {
            BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
            Position = UDim2.new(0, 8, 0, isMobile and 28 or 24),
            Size = UDim2.new(1, -16, 0, isMobile and 38 or 28),
        }, frame)
        Round(holder, 7)
        local buttons = {}
        local function render()
            for _, entry in ipairs(buttons) do
                local active = entry.Value == selected
                entry.Button.BackgroundColor3 = active and Theme.Accent or Theme.Top
                entry.Button.TextColor3 = active and Color3.new(1, 1, 1) or Theme.SubText
            end
        end
        local function setValue(value, silent)
            value = tostring(value or "")
            for _, choice in ipairs(choices) do
                if choice == value then selected = value break end
            end
            render()
            if not silent and type(callback) == "function" then
                local ok, err = pcall(callback, selected)
                if not ok then warn("[SiriusLoader Segmented Error] " .. tostring(text) .. ": " .. tostring(err)) end
            end
        end
        for index, choice in ipairs(choices) do
            local button = New("TextButton", {
                BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
                Position = UDim2.new((index - 1) / math.max(#choices, 1), 2, 0, 2),
                Size = UDim2.new(1 / math.max(#choices, 1), -4, 1, -4),
                Font = Enum.Font.GothamBold, Text = choiceLabels[choice] or choice, TextColor3 = Theme.SubText,
                TextSize = isMobile and 11 or 9, TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false,
            }, holder)
            Round(button, 6)
            table.insert(buttons, {Value = choice, Button = button})
            button.MouseButton1Click:Connect(function() setValue(choice, false) end)
        end
        local obj = {Kind = "segmented"}
        function obj:Get() return selected end
        function obj:Set(value, silent) setValue(value, silent) end
        render()
        register(frame, text)
        WidgetRegistry[name .. "/" .. text] = obj
        return obj
    end

    function tab:ProgressBar(text, min, max, default)
        min, max = tonumber(min) or 0, tonumber(max) or 100
        if max <= min then max = min + 1 end
        local value = math.clamp(tonumber(default) or min, min, max)
        local frame = New("Frame", {
            BackgroundColor3 = Theme.Element, BackgroundTransparency = dashboardMode and 1 or 0.10,
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 42), LayoutOrder = nextOrder(),
        }, currentSectionContainer)
        Round(frame, 9)
        local title = New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 2),
            Size = UDim2.new(0.7, -10, 0, 18), Font = Enum.Font.GothamMedium,
            Text = text, TextColor3 = Theme.Text, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
        }, frame)
        local valueLabel = New("TextLabel", {
            BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -10, 0, 2), Size = UDim2.new(0.3, 0, 0, 18),
            Font = Enum.Font.GothamBold, TextColor3 = Theme.SubText,
            TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right,
        }, frame)
        local track = New("Frame", {
            BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
            Position = UDim2.new(0, 10, 0, 25), Size = UDim2.new(1, -20, 0, 7),
        }, frame)
        Round(track, 4)
        local fill = New("Frame", {BackgroundColor3 = Theme.Accent, BorderSizePixel = 0}, track)
        Round(fill, 4)
        BindAccent(fill, "BackgroundColor3")
        local obj = {Kind = "progress", Min = min, Max = max}
        local function update(nextValue)
            value = math.clamp(tonumber(nextValue) or min, min, max)
            local ratio = (value - min) / (max - min)
            fill.Size = UDim2.new(ratio, 0, 1, 0)
            valueLabel.Text = string.format("%d%%", math.floor(ratio * 100 + 0.5))
        end
        function obj:Get() return value end
        function obj:Set(nextValue) update(nextValue) end
        update(value)
        register(frame, text)
        WidgetRegistry[name .. "/" .. text] = obj
        return obj
    end

    function tab:Subsection(text)
        local line = New("TextLabel", {
            BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24),
            Font = Enum.Font.GothamBold, Text = tostring(text or ""),
            TextColor3 = Theme.Accent, TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(),
        }, currentSectionContainer)
        register(line, text)
        return line
    end

    -- Универсальный биндабл-виджет: Press / Hold / Toggle / Always + Ctrl/Shift/Alt.
    function tab:Keybind(text, defaultKey, defaultMode, callback)
        if isMobile then return nil end
        local keyName = tostring(defaultKey or "")
        local modes = {"Press", "Hold", "Toggle", "Always"}
        local mode = table.find(modes, tostring(defaultMode)) and tostring(defaultMode) or "Press"
        local enabled = mode == "Always"
        local frame = New("Frame", {
            BackgroundColor3 = Theme.Element, BackgroundTransparency = dashboardMode and 1 or 0.10,
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = nextOrder(),
        }, currentSectionContainer)
        Round(frame, 10)
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 0),
            Size = UDim2.new(0.43, -12, 1, 0), Font = Enum.Font.GothamMedium,
            Text = text, TextColor3 = Theme.Text, TextSize = 11, TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, frame)
        local keyButton = New("TextButton", {
            BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
            Position = UDim2.new(0.45, 0, 0.5, -13), Size = UDim2.new(0.30, -2, 0, 26),
            Font = Enum.Font.GothamBold, Text = keyName ~= "" and keyName or "Назначить",
            TextColor3 = Theme.SubText, TextSize = 9, AutoButtonColor = false,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, frame)
        Round(keyButton, 6)
        local modeButton = New("TextButton", {
            BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.new(0.23, 0, 0, 26), Font = Enum.Font.GothamBold,
            Text = mode, TextColor3 = Color3.new(1, 1, 1), TextSize = 8, AutoButtonColor = false,
        }, frame)
        Round(modeButton, 6)
        local function fire(value)
            if type(callback) == "function" then
                local ok, err = pcall(callback, value, mode, keyName)
                if not ok then warn("[SiriusLoader Keybind Error] " .. tostring(text) .. ": " .. tostring(err)) end
            end
        end
        local function hasModifier(name, baseKey)
            local pairsByName = {
                Ctrl = {Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl},
                Shift = {Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift},
                Alt = {Enum.KeyCode.LeftAlt, Enum.KeyCode.RightAlt},
            }
            for _, code in ipairs(pairsByName[name] or {}) do
                if code.Name ~= baseKey and UIS:IsKeyDown(code) then return true end
            end
            return false
        end
        local function matches(input)
            if input.UserInputType ~= Enum.UserInputType.Keyboard or keyName == "" then return false end
            local parts = string.split(keyName, "+")
            local expectedKey = parts[#parts]
            if input.KeyCode.Name ~= expectedKey then return false end
            local expected = {Ctrl = false, Shift = false, Alt = false}
            for i = 1, #parts - 1 do expected[parts[i]] = true end
            return hasModifier("Ctrl", expectedKey) == expected.Ctrl
                and hasModifier("Shift", expectedKey) == expected.Shift
                and hasModifier("Alt", expectedKey) == expected.Alt
        end
        local function activate()
            if mode == "Hold" then
                if not enabled then enabled = true fire(true) end
            elseif mode == "Toggle" then
                enabled = not enabled
                fire(enabled)
            elseif mode == "Press" then
                fire(true)
            end
        end
        local function deactivate()
            if mode == "Hold" and enabled then enabled = false fire(false) end
        end
        local beginConn = Add(UIS.InputBegan:Connect(function(input, gameProcessed)
            if Listening or UIS:GetFocusedTextBox() or gameProcessed then return end
            if matches(input) then activate() end
        end))
        local endConn = Add(UIS.InputEnded:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.Keyboard or mode ~= "Hold" then return end
            local parts = string.split(keyName, "+")
            local released = input.KeyCode.Name
            local releasesTrigger = released == parts[#parts]
            local releasesModifier = (released == "LeftControl" or released == "RightControl") and table.find(parts, "Ctrl")
                or (released == "LeftShift" or released == "RightShift") and table.find(parts, "Shift")
                or (released == "LeftAlt" or released == "RightAlt") and table.find(parts, "Alt")
            if releasesTrigger or releasesModifier then deactivate() end
        end))
        local focusConn = Add(UIS.WindowFocusReleased:Connect(deactivate))
        local obj = {Kind = "keybind"}
        function obj:Get() return {key = keyName, mode = mode, enabled = enabled} end
        function obj:Set(value, silent)
            if type(value) ~= "table" then return end
            local wasEnabled, oldMode = enabled, mode
            local wasRunning = wasEnabled and (oldMode == "Hold" or oldMode == "Toggle" or oldMode == "Always")
            local nextKey = tostring(value.key or "")
            if nextKey == "" or ParseBindName(nextKey) then keyName = nextKey end
            local nextMode = tostring(value.mode or mode)
            if table.find(modes, nextMode) then mode = nextMode end

            -- A saved Hold state must never start by itself: the physical key is not held.
            -- Toggle and Always can be restored because they represent persistent states.
            enabled = mode == "Always" or (mode == "Toggle" and value.enabled == true)
            keyButton.Text = keyName ~= "" and keyName or "Назначить"
            modeButton.Text = mode
            if not silent then
                if wasRunning and not enabled then
                    fire(false)
                elseif enabled and not wasRunning then
                    fire(true)
                end
            end
        end
        keyButton.MouseButton1Click:Connect(function()
            keyButton.Text = "Нажми клавишу..."
            local started = BeginBindCapture(function(captured)
                if not captured then
                    keyName = ""
                else
                    local modifiers = {}
                    if hasModifier("Ctrl") then table.insert(modifiers, "Ctrl") end
                    if hasModifier("Shift") then table.insert(modifiers, "Shift") end
                    if hasModifier("Alt") then table.insert(modifiers, "Alt") end
                    table.insert(modifiers, captured)
                    keyName = table.concat(modifiers, "+")
                end
                keyButton.Text = keyName ~= "" and keyName or "Назначить"
            end, function()
                keyButton.Text = keyName ~= "" and keyName or "Назначить"
            end)
            if not started then keyButton.Text = keyName ~= "" and keyName or "Назначить" end
        end)
        modeButton.MouseButton1Click:Connect(function()
            local oldMode = mode
            local index = table.find(modes, mode) or 1
            mode = modes[index % #modes + 1]
            if (oldMode == "Always" or oldMode == "Hold") and mode ~= oldMode and enabled then
                enabled = false
                fire(false)
            end
            if mode == "Always" then enabled = true fire(true) end
            modeButton.Text = mode
        end)
        if mode == "Always" then task.defer(function() if frame.Parent and enabled then fire(true) end end) end
        register(frame, text)
        WidgetRegistry[name .. "/" .. text] = obj
        OnUnload(function()
            if beginConn then pcall(function() beginConn:Disconnect() end) end
            if endConn then pcall(function() endConn:Disconnect() end) end
            if focusConn then pcall(function() focusConn:Disconnect() end) end
            if enabled and (mode == "Hold" or mode == "Always") then
                enabled = false
                fire(false)
            end
        end)
        return obj
    end

    return tab
end

-- ==================== ПРИМЕНЕНИЕ ТЕМЫ ====================

local function ApplyAccent(color, save)
    Theme.Accent = color
    Config.Accent = {math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5)}
    for i = #UILists.AccentObjects, 1, -1 do
        local o = UILists.AccentObjects[i]
        if o[1] and o[1].Parent then
            o[1][o[2]] = color
        else
            table.remove(UILists.AccentObjects, i)
        end
    end
    for _, t in pairs(UIState.Tabs) do t.Page.ScrollBarImageColor3 = color end
    for _, tg in ipairs(Toggles) do tg.Render() end
    RefreshTabs()
    if SiriusThemeHooks.RefreshSystemMonitorTheme then
        pcall(SiriusThemeHooks.RefreshSystemMonitorTheme)
    end
    if save then SaveConfig() end
end

-- ==================== ОТКРЫТИЕ / ЗАКРЫТИЕ / СВОРАЧИВАНИЕ ====================
local minimized = false
local uiVisible = false
local initialEntranceStarted = false
local initialEntranceSkipped = false
local ScreenshotMode = false
local FloatBtn

local menuBlurEffect = Instance.new("BlurEffect")
menuBlurEffect.Name = "SiriusLoader_MenuBlur"
menuBlurEffect.Size = 0
menuBlurEffect.Enabled = false
menuBlurEffect.Parent = Lighting

local menuBlurTween = nil
local menuBlurToken = 0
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
OnUnload(function()
    if menuBlurEffect then
        pcall(function() menuBlurEffect:Destroy() end)
        menuBlurEffect = nil
    end
end)

local function HasValidMenuToggleKey()
    local keyName = Config and Config.ToggleKey
    if type(keyName) ~= "string" or keyName == "" or keyName == "Unknown" then
        return false
    end
    local ok, keyCode = pcall(function() return Enum.KeyCode[keyName] end)
    return ok and keyCode ~= nil and keyCode ~= Enum.KeyCode.Unknown
end

local function WarnMissingMenuBind()
    Notify("Бинд меню не назначен", "Скрытие отменено. Назначь клавишу в Настройки → Управление или используй кнопку SL.", 4, true)
end

local menuAnimationToken = 0
local function SetVisible(v)
    if not initialEntranceStarted then initialEntranceSkipped = true end
    if not v and not HasValidMenuToggleKey() then
        WarnMissingMenuBind()
        return false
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

local minimizeToken = 0
MinBtn.MouseButton1Click:Connect(function()
    if not uiVisible or not MainFrame.Visible then return end
    minimized = not minimized
    minimizeToken += 1
    local token = minimizeToken
    local profileName = Config.MenuAnimationMode or "smooth"
    local profileSpeed = profileName == "snappy" and 0.62 or (profileName == "minimal" and 0.42 or 1)
    local profileEase = profileName == "smooth" and Enum.EasingStyle.Quint or Enum.EasingStyle.Quad
    MinBtn.Text = minimized and "+" or "–"
    if minimized then
        Body.Visible = false
        Tween(Body, 0.22 * profileSpeed, {Position = UDim2.new(0, 0, 0, 54)}, profileEase, Enum.EasingDirection.In)
        Tween(MainFrame, 0.30 * profileSpeed, {
            Size = UDim2.new(0, frameWidth, 0, 42),
            Rotation = Config.MenuAnimation == "book" and profileName == "smooth" and 1.5 or 0,
        }, profileEase, Enum.EasingDirection.In)
        task.delay(0.31 * profileSpeed, function()
            if minimized and token == minimizeToken then
                Body.Visible = false
                MainFrame.Rotation = 0
            end
        end)
    else
        Body.Visible = false
        Body.Position = UDim2.new(0, 0, 0, bodyTop)
        MainFrame.Size = UDim2.new(0, frameWidth, 0, 42)
        MainScale.Scale = math.max(Config.Scale * 0.94, 0.05)
        Tween(MainFrame, 0.36 * profileSpeed, {
            Size = UDim2.new(0, frameWidth, 0, frameHeight),
            Rotation = 0,
        }, Config.MenuAnimation == "book" and profileName == "smooth" and Enum.EasingStyle.Back or profileEase, Enum.EasingDirection.Out)
        Tween(MainScale, 0.36 * profileSpeed, {Scale = Config.Scale}, profileEase, Enum.EasingDirection.Out)
        task.delay(0.38 * profileSpeed, function()
            if token == minimizeToken and not minimized and uiVisible and MainFrame.Parent then
                Body.Visible = true
            end
        end)
    end
end)

-- Плавающая кнопка быстрого доступа: остаётся на экране, когда основное меню скрыто.
FloatBtn = New("TextButton", {
    Name = "SiriusFloatingButton",
    BackgroundColor3 = Theme.Top,
    BackgroundTransparency = 0.04,
    Position = UDim2.new(0, isMobile and 12 or 16, 0.5, isMobile and -28 or -23),
    Size = UDim2.fromOffset(isMobile and 56 or 46, isMobile and 56 or 46),
    Text = "SL",
    Font = Enum.Font.GothamBlack,
    TextSize = isMobile and 17 or 15,
    TextColor3 = Theme.Text,
    AutoButtonColor = false,
    Visible = true,
    Active = true,
    Rotation = 0,
    ZIndex = 60,
}, ScreenGui)
Round(FloatBtn, 18)
New("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.Accent:Lerp(Color3.new(1, 1, 1), 0.22)),
        ColorSequenceKeypoint.new(1, Theme.Top),
    }),
    Rotation = 35,
}, FloatBtn)
local FloatStroke = New("UIStroke", {Thickness = 1.7, Transparency = 0.12}, FloatBtn)
BindAccent(FloatStroke, "Color")
local FloatScale = New("UIScale", {Scale = 1}, FloatBtn)

local FloatDot = New("Frame", {
    BackgroundColor3 = Color3.fromRGB(82, 220, 150),
    BorderSizePixel = 0,
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -3, 1, -3),
    Size = UDim2.fromOffset(9, 9),
    ZIndex = 62,
}, FloatBtn)
Round(FloatDot, 5)
New("UIStroke", {Color = Theme.Top, Thickness = 1.5}, FloatDot)

FloatBtn.MouseEnter:Connect(function()
    Tween(FloatScale, 0.16, {Scale = 1.08}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    Tween(FloatStroke, 0.16, {Transparency = 0}, Enum.EasingStyle.Quad)
end)
FloatBtn.MouseLeave:Connect(function()
    Tween(FloatScale, 0.18, {Scale = 1}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    Tween(FloatStroke, 0.18, {Transparency = 0.12}, Enum.EasingStyle.Quad)
end)
FloatBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then
        Tween(FloatScale, 0.1, {Scale = 0.94}, Enum.EasingStyle.Quad)
    end
end)
FloatBtn.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then
        Tween(FloatScale, 0.14, {Scale = 1}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    end
end)
local FloatInputState = {
    wobbleToken = 0, pressInput = nil, pressPosition = nil,
    startPosition = nil, wasDragged = false, dragThreshold = 12,
}
local function PlayFloatButtonWobble()
    if not FloatBtn or not FloatBtn.Parent then return end
    FloatInputState.wobbleToken += 1
    local token = FloatInputState.wobbleToken
    local direction = (math.random(0, 1) == 0) and -1 or 1
    Tween(FloatBtn, 0.09, {Rotation = direction * 7}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    task.delay(0.09, function()
        if token ~= FloatInputState.wobbleToken or not FloatBtn or not FloatBtn.Parent then return end
        Tween(FloatBtn, 0.10, {Rotation = -direction * 3}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        task.delay(0.10, function()
            if token == FloatInputState.wobbleToken and FloatBtn and FloatBtn.Parent then
                Tween(FloatBtn, 0.12, {Rotation = 0}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            end
        end)
    end)
end

local function activateFloatingButton()
    PlayFloatButtonWobble()
    ScreenshotMode = false
    ScreenGui.Enabled = true
    if not uiVisible then
        SetVisible(true)
    else
        SetVisible(false)
    end
end

FloatBtn.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1
        and input.UserInputType ~= Enum.UserInputType.Touch then return end
    if FloatInputState.pressInput then return end
    FloatInputState.pressInput = input
    FloatInputState.pressPosition = input.Position
    FloatInputState.startPosition = FloatBtn.Position
    FloatInputState.wasDragged = false
end)

Add(UIS.InputChanged:Connect(function(input)
    if not FloatInputState.pressInput or not FloatInputState.pressPosition or not FloatInputState.startPosition then return end
    local mouseMove = FloatInputState.pressInput.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement
    local touchMove = FloatInputState.pressInput.UserInputType == Enum.UserInputType.Touch
        and input.UserInputType == Enum.UserInputType.Touch and input == FloatInputState.pressInput
    if not mouseMove and not touchMove then return end
    local delta = input.Position - FloatInputState.pressPosition
    if not FloatInputState.wasDragged and delta.Magnitude >= FloatInputState.dragThreshold then
        FloatInputState.wasDragged = true
    end
    if FloatInputState.wasDragged then
        FloatBtn.Position = UDim2.new(
            FloatInputState.startPosition.X.Scale, FloatInputState.startPosition.X.Offset + delta.X,
            FloatInputState.startPosition.Y.Scale, FloatInputState.startPosition.Y.Offset + delta.Y
        )
    end
end))

Add(UIS.InputEnded:Connect(function(input)
    if not FloatInputState.pressInput then return end
    local mouseRelease = FloatInputState.pressInput.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseButton1
    local touchRelease = FloatInputState.pressInput.UserInputType == Enum.UserInputType.Touch and input == FloatInputState.pressInput
    if not mouseRelease and not touchRelease then return end
    local wasDragged = FloatInputState.wasDragged
    FloatInputState.pressInput, FloatInputState.pressPosition, FloatInputState.startPosition = nil, nil, nil
    FloatInputState.wasDragged = false
    if wasDragged then
        task.defer(function() ClampFrameToScreen(FloatBtn) end)
    else
        activateFloatingButton()
    end
end))

CloseBtn.MouseButton1Click:Connect(function()
    if not HasValidMenuToggleKey() then
        WarnMissingMenuBind()
        return
    end
    SetVisible(false)
    Notify("Меню скрыто", "Нажми " .. tostring(Config.ToggleKey) .. " или кнопку SL, чтобы открыть", 3)
end)

-- Горячая клавиша
Add(UIS.InputBegan:Connect(function(input, gpe)
    if Listening or UIS:GetFocusedTextBox() then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local kn = input.KeyCode.Name

    -- Клавиша меню обрабатывается до проверки gpe, иначе Roblox может перехватить её.
    if HasValidMenuToggleKey() and kn == Config.ToggleKey then
        if ScreenshotMode or not ScreenGui.Enabled then
            ScreenshotMode = false
            ScreenGui.Enabled = true
            SetVisible(true)
        else
            SetVisible(not uiVisible)
        end
        return
    end

    if gpe then return end
    local function modifierDown(kind, baseKey)
        if kind == "Ctrl" then
            return (baseKey ~= "LeftControl" and UIS:IsKeyDown(Enum.KeyCode.LeftControl))
                or (baseKey ~= "RightControl" and UIS:IsKeyDown(Enum.KeyCode.RightControl))
        elseif kind == "Shift" then
            return (baseKey ~= "LeftShift" and UIS:IsKeyDown(Enum.KeyCode.LeftShift))
                or (baseKey ~= "RightShift" and UIS:IsKeyDown(Enum.KeyCode.RightShift))
        elseif kind == "Alt" then
            return (baseKey ~= "LeftAlt" and UIS:IsKeyDown(Enum.KeyCode.LeftAlt))
                or (baseKey ~= "RightAlt" and UIS:IsKeyDown(Enum.KeyCode.RightAlt))
        end
        return false
    end
    for id, bindName in pairs(Config.Binds) do
        local baseKey, modifiers = ParseBindName(bindName)
        if baseKey == kn and Actions[id] then
            local matches = modifiers
                and modifierDown("Ctrl", baseKey) == modifiers.Ctrl
                and modifierDown("Shift", baseKey) == modifiers.Shift
                and modifierDown("Alt", baseKey) == modifiers.Alt
            if matches then
                local mode = validBindModes[Config.BindModes[id]] and Config.BindModes[id]
                    or (BindToggleObjects[id] and "Toggle" or "Press")
                local toggleObject = BindToggleObjects[id]
                if mode == "Always" then
                    if toggleObject and not toggleObject:Get() then toggleObject:Set(true) end
                elseif mode == "Hold" and toggleObject then
                    if not HeldBinds[id] then
                        HeldBinds[id] = true
                        toggleObject:Set(true)
                    end
                elseif mode == "Toggle" and toggleObject then
                    toggleObject:Set(not toggleObject:Get())
                else
                    task.spawn(Actions[id])
                end
            end
        end
    end
end))
Add(UIS.InputEnded:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local releasedKey = input.KeyCode.Name
    for id in pairs(HeldBinds) do
        local baseKey, modifiers = ParseBindName(Config.Binds[id])
        local modifierReleased = modifiers and (
            ((releasedKey == "LeftControl" or releasedKey == "RightControl") and modifiers.Ctrl)
            or ((releasedKey == "LeftShift" or releasedKey == "RightShift") and modifiers.Shift)
            or ((releasedKey == "LeftAlt" or releasedKey == "RightAlt") and modifiers.Alt)
        )
        if baseKey == releasedKey or modifierReleased then
            HeldBinds[id] = nil
            local toggleObject = BindToggleObjects[id]
            if toggleObject then toggleObject:Set(false) end
        end
    end
end))
pcall(function()
    Add(UIS.WindowFocusReleased:Connect(function()
        for id in pairs(HeldBinds) do
            HeldBinds[id] = nil
            local toggleObject = BindToggleObjects[id]
            if toggleObject then pcall(function() toggleObject:Set(false) end) end
        end
    end))
end)


-- Общая плавная анимация модальных окон (предупреждения, подтверждения, обновления).
UILists.AnimateModalIn = function(overlay, card, targetSize, targetPosition, overlayTargetTransparency)
    if not overlay or not card or not overlay.Parent then return end
    local targetSizeValue = targetSize or card.Size
    local targetPositionValue = targetPosition or card.Position
    local overlayAlpha = overlayTargetTransparency == nil and 0.24 or overlayTargetTransparency
    local compact = UDim2.new(targetSizeValue.X.Scale, math.floor(targetSizeValue.X.Offset * 0.92),
        targetSizeValue.Y.Scale, math.floor(targetSizeValue.Y.Offset * 0.92))
    overlay.BackgroundTransparency = 1
    card.BackgroundTransparency = 1
    card.Size = compact
    card.Position = targetPositionValue + UDim2.fromOffset(0, 10)
    local descendants = card:GetDescendants()
    for _, child in ipairs(descendants) do
        if child:IsA("TextLabel") or child:IsA("TextButton") or child:IsA("TextBox") then
            child.TextTransparency = 1
            child.TextStrokeTransparency = 1
            if child:IsA("TextButton") or child:IsA("TextBox") then child.BackgroundTransparency = 1 end
        elseif child:IsA("ImageLabel") or child:IsA("ImageButton") then
            child.ImageTransparency = 1
            if child:IsA("ImageButton") then child.BackgroundTransparency = 1 end
        elseif child:IsA("UIStroke") then
            child.Transparency = 1
        end
    end
    Tween(overlay, 0.2, {BackgroundTransparency = overlayAlpha}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    Tween(card, 0.24, {BackgroundTransparency = 0, Size = targetSizeValue, Position = targetPositionValue}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    for _, child in ipairs(descendants) do
        if child:IsA("TextLabel") or child:IsA("TextButton") or child:IsA("TextBox") then
            Tween(child, 0.18, {TextTransparency = 0, TextStrokeTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            if child:IsA("TextButton") or child:IsA("TextBox") then Tween(child, 0.18, {BackgroundTransparency = 0}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) end
        elseif child:IsA("ImageLabel") or child:IsA("ImageButton") then
            Tween(child, 0.18, {ImageTransparency = 0}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            if child:IsA("ImageButton") then Tween(child, 0.18, {BackgroundTransparency = 0}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) end
        elseif child:IsA("UIStroke") then
            Tween(child, 0.18, {Transparency = 0}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        end
    end
end

UILists.AnimateModalOut = function(overlay, card)
    if not overlay or not overlay.Parent or not card or not card.Parent then return end
    Tween(overlay, 0.16, {BackgroundTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    local size = card.Size
    local compact = UDim2.new(size.X.Scale, math.floor(size.X.Offset * 0.94), size.Y.Scale, math.floor(size.Y.Offset * 0.94))
    Tween(card, 0.18, {BackgroundTransparency = 1, Size = compact, Position = card.Position + UDim2.fromOffset(0, 7)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    for _, child in ipairs(card:GetDescendants()) do
        if child:IsA("TextLabel") or child:IsA("TextButton") or child:IsA("TextBox") then
            Tween(child, 0.13, {TextTransparency = 1, TextStrokeTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            if child:IsA("TextButton") or child:IsA("TextBox") then Tween(child, 0.13, {BackgroundTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
        elseif child:IsA("ImageLabel") or child:IsA("ImageButton") then
            Tween(child, 0.13, {ImageTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            if child:IsA("ImageButton") then Tween(child, 0.13, {BackgroundTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
        elseif child:IsA("UIStroke") then
            Tween(child, 0.13, {Transparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        end
    end
end

-- ==================== ПОЛНАЯ ВЫГРУЗКА ====================
local Unloading = false
local UnloadConfirmOpen = false
local function UnloadHub()
    if Unloading then return end
    Unloading = true
    for id in pairs(HeldBinds) do
        local obj = BindToggleObjects[id]
        if obj then pcall(function() obj:Set(false) end) end
    end
    table.clear(HeldBinds)
    pcall(function()
        Tween(MainFrame, 0.25, {BackgroundTransparency = 1, Size = UDim2.new(0, 0, 0, 0)})
    end)
    task.wait(0.27)
    -- Останавливаем включённые штатные функции, затем дочерние скрипты.
    for _, tg in ipairs(Toggles) do pcall(function() if tg:Get() then tg:Set(false) end end) end
    task.wait(0.05)
    for i = #UILists.Cleanups, 1, -1 do pcall(UILists.Cleanups[i]) end
    CleanupChildScripts()
    for i = #UILists.Conns, 1, -1 do
        local connection = UILists.Conns[i]
        if typeof(connection) == "RBXScriptConnection" then pcall(function() connection:Disconnect() end) end
    end
    UILists.Conns, UILists.Cleanups = {}, {}
    pcall(function() ScreenGui:Destroy() end)
    if type(ExecutorEnv) == "table" then ExecutorEnv.HubUnload = nil end
    print("[SiriusLoader]: интерфейс и зарегистрированные скрипты выгружены!")
end

-- Автоматический перезапуск вызывает этот hook без модального окна.
-- Кнопка в интерфейсе использует RequestUnload ниже.
if type(ExecutorEnv) == "table" then ExecutorEnv.HubUnload = UnloadHub end

local function RequestUnload()
    if Unloading or UnloadConfirmOpen or not ScreenGui.Parent then return end
    UnloadConfirmOpen = true
    local overlay = New("Frame", {
        Name = "SiriusUnloadConfirmOverlay",
        BackgroundColor3 = Color3.fromRGB(4, 6, 11),
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 9800,
    }, ScreenGui)
    local cardWidth = math.max(260, math.min(390, bootViewport.X - 32))
    local card = New("Frame", {
        Name = "SiriusUnloadConfirmCard",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(0, cardWidth, 0, 218),
        BackgroundTransparency = 1,
        BackgroundColor3 = Theme.Element,
        BorderSizePixel = 0,
        ZIndex = 9801,
    }, overlay)
    Round(card, 14)
    New("UIStroke", {Color = Color3.fromRGB(220, 85, 85), Thickness = 1.5}, card)
    New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 18, 0, 14),
        Size = UDim2.new(1, -36, 0, 30),
        Font = Enum.Font.GothamBold,
        Text = Config.Language == "en" and "Unload SiriusLoader?" or "Выгрузить SiriusLoader?",
        TextColor3 = Theme.Text,
        TextSize = 17,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 9802,
    }, card)
    New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 18, 0, 53),
        Size = UDim2.new(1, -36, 0, 94),
        Font = Enum.Font.Gotham,
        Text = Config.Language == "en"
            and "Built-in features and tracked child scripts will be stopped. Some third-party scripts may not provide a complete cleanup and can leave effects behind. Continue?"
            or "Встроенные функции и отслеживаемые дочерние скрипты будут остановлены. Некоторые сторонние скрипты не поддерживают полную очистку и могут оставить эффекты. Продолжить?",
        TextColor3 = Theme.SubText,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 9802,
    }, card)
    local dialogClosing = false
    local function closeDialog(afterClose)
        if dialogClosing then return end
        dialogClosing = true
        UILists.AnimateModalOut(overlay, card)
        task.delay(0.2, function()
            if overlay and overlay.Parent then overlay:Destroy() end
            UnloadConfirmOpen = false
            if type(afterClose) == "function" then pcall(afterClose) end
        end)
    end
    local cancel = New("TextButton", {
        Position = UDim2.new(0, 18, 1, -58),
        Size = UDim2.new(0.48, -9, 0, 40),
        BackgroundColor3 = Theme.ElementHover,
        BorderSizePixel = 0,
        Text = Config.Language == "en" and "CANCEL" or "ОТМЕНА",
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        ZIndex = 9802,
    }, card)
    Round(cancel, 8)
    cancel.MouseButton1Click:Connect(closeDialog)
    local confirm = New("TextButton", {
        Position = UDim2.new(0.52, 0, 1, -58),
        Size = UDim2.new(0.48, -18, 0, 40),
        BackgroundColor3 = Color3.fromRGB(165, 55, 62),
        BorderSizePixel = 0,
        Text = Config.Language == "en" and "UNLOAD" or "ВЫГРУЗИТЬ",
        TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        ZIndex = 9802,
    }, card)
    Round(confirm, 8)
    confirm.MouseButton1Click:Connect(function()
        closeDialog(UnloadHub)
    end)
    UILists.AnimateModalIn(overlay, card, UDim2.new(0, cardWidth, 0, 218), UDim2.new(0.5, 0, 0.5, 0), 0.24)
end

-- Мини-кнопка «выгрузить» в шапке
do
    local u = TopButton("⏏", isMobile and -114 or -94, Color3.fromRGB(120, 60, 60))
    u.MouseButton1Click:Connect(RequestUnload)
end

-- Переменные с кросс-секционным доступом (объявлены здесь, т.к. используются в разных do-блоках)
local aimbot, lockedTime
local SharedVFX, ESPColors, ESPIsSuspect, ESPDetectionState, ESPManualMarks, ESPIsManualMarked
local ESPLayoutOffsets = {}
local ESPIsTrusted, ESPHasLegitMovementOverride
local MiscCountState = {gui = nil, connections = {}, leaveConn = nil}
local MovementState = {zeroGravityEnabled = false, x4GravityEnabled = false, ApplyGravity = nil}
local ESPMinDistance, ESPMaxDistance = 0, math.huge
local RunBasicTutorial
local FPSSetMaster
local ESPLineThickness, ESPBoxThickness = 1.5, 1.5
local ESPHealthThickness, ESPHeadOutlineThickness = 3, 1.5
local ESPNameTextSize, ESPDistanceTextSize, ESPHealthTextSize = 13, 12, 10
local ESPChamsFillTransparency, ESPChamsOutlineTransparency = 0.18, 0.02
local ESPChamsStyle = "Glow + Fill"
local ESPChamsFillEnabled, ESPChamsOutlineEnabled, ESPChamsGlowEnabled = true, true, true
local ESPChamsThroughWalls, ESPChamsGlowIntensity = true, 0.6

-- ==================== ВКЛАДКИ ====================
local UI_TABS = {
    Home = CreateTab("Home", "⌂"),
    Fling = CreateTab("Fling", "💥"),
    Combat = CreateTab("Combat", "🎯"),
    Target = CreateTab("Target", "◎"),
    Rage = CreateTab("Rage", "☠"),
    Movement = CreateTab("Movement", "🏃"),
    Visuals = CreateTab("Visuals", "◉"),
    ESP = CreateTab("ESP", "◎"),
    Fun = CreateTab("Fun", "🎉"),
    Misc = CreateTab("Misc", "🧩"),
    Player = CreateTab("Player", "👤"),
    Utility = CreateTab("Utility", "🧰"),
    World = CreateTab("World", "🌍"),
    Client = CreateTab("Client", "💻"),
    Executor = CreateTab("Executor", "⌨"),
    Diagnostics = CreateTab("Diagnostics", "▣"),
    Settings = CreateTab("Settings", "⚙"),
    Extras = CreateTab("Extras", "✨"),
    Configs = CreateTab("Configs", "💾"),
}

-- ==================== TARGET MODULE ====================
;(function()
    UI_TABS.Target:Section("Выбор игрока")
    local selectedTarget = nil
    local targetSearch = ""
    local targetDropdown = UI_TABS.Target:Label("Выбран: никто")
    local targetButtons = {}
    local playerNames = {}
    local playerChooser = UI_TABS.Target:Dropdown("Браузер игроков", playerNames, "", function(value)
        local player = Players:FindFirstChild(tostring(value))
        selectedTarget = player
        if player then
            targetSearch = player.Name
            targetDropdown.Text = "Выбран: " .. player.DisplayName .. " (@" .. player.Name .. ")"
        end
    end)

    local function resolveTarget()
        if selectedTarget and selectedTarget.Parent == Players then
            return selectedTarget
        end
        local q = string.lower((targetSearch or ""):match("^%s*(.-)%s*$") or "")
        if q == "" then return nil end
        local exact, partial = nil, nil
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local name = string.lower(p.Name)
                local display = string.lower(p.DisplayName)
                if name == q or display == q then exact = p break end
                if not partial and (string.find(name, q, 1, true) or string.find(display, q, 1, true)) then
                    partial = p
                end
            end
        end
        return exact or partial
    end

    local function refreshTargetList()
        UI_TABS.Target:SetSection("Выбор игрока")
        for _, button in ipairs(targetButtons) do
            pcall(function() button:Destroy() end)
        end
        table.clear(targetButtons)
        table.clear(playerNames)
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                table.insert(playerNames, p.Name)
                local item = UI_TABS.Target:Button(p.DisplayName .. "  (@" .. p.Name .. ")", function()
                    selectedTarget = p
                    targetSearch = p.Name
                    targetDropdown.Text = "Выбран: " .. p.DisplayName .. " (@" .. p.Name .. ")"
                    Notify("Target", "Цель выбрана: " .. p.Name, 2)
                end, true)
                table.insert(targetButtons, item)
            end
        end
        playerChooser:SetOptions(playerNames)
        if #targetButtons == 0 then
            targetDropdown.Text = "В сессии нет других игроков"
            selectedTarget = nil
        elseif not resolveTarget() then
            local firstPlayer = Players:FindFirstChild(playerNames[1])
            if firstPlayer then
                selectedTarget = firstPlayer
                targetSearch = firstPlayer.Name
                targetDropdown.Text = "Выбран: " .. firstPlayer.DisplayName .. " (@" .. firstPlayer.Name .. ")"
            end
        end
    end

    UI_TABS.Target:Input("Часть ника / Display Name", "например, Alex", function(value)
        targetSearch = value or ""
        selectedTarget = nil
        local p = resolveTarget()
        if p then
            selectedTarget = p
            targetDropdown.Text = "Выбран: " .. p.DisplayName .. " (@" .. p.Name .. ")"
        else
            targetDropdown.Text = "Совпадение не найдено. Обнови список или уточни поиск."
        end
    end)

    UI_TABS.Target:Button("Обновить список игроков", refreshTargetList, true)
    refreshTargetList()

    local infoLabel = UI_TABS.Target:Label("Информация о выбранном игроке появится здесь")
    UI_TABS.Target:Button("Показать информацию о цели", function()
        local p = resolveTarget()
        if not p then error("Сначала выбери игрока", 0) end
        local char = p.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not (hum and root) then error("Персонаж игрока пока недоступен", 0) end
        local distance = 0
        local myRoot = GetRoot()
        if myRoot then distance = (myRoot.Position - root.Position).Magnitude end
        infoLabel.Text = ("@%s | HP: %d/%d | Дистанция: %.1f | Команда: %s"):format(
            p.Name, math.floor(hum.Health), math.floor(hum.MaxHealth), distance,
            p.Team and p.Team.Name or "нет"
        )
    end, true)

    UI_TABS.Target:Section("Навигация")
    UI_TABS.Target:Button("Отметить выбранного игрока", function()
        local p = resolveTarget()
        if not p then error("Сначала выбери игрока", 0) end
        local char = p.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then error("Персонаж игрока пока недоступен", 0) end
        local old = workspace:FindFirstChild("SiriusTargetMarker")
        if old then old:Destroy() end
        local marker = Instance.new("Highlight")
        marker.Name = "SiriusTargetMarker"
        marker.Adornee = char
        marker.FillTransparency = 0.82
        marker.OutlineTransparency = 0
        marker.Parent = char
        task.delay(8, function()
            if marker and marker.Parent then marker:Destroy() end
        end)
        Notify("Target", "Игрок отмечен на 8 секунд", 2)
    end, true)

    UI_TABS.Target:Button("Сбросить выбранную цель", function()
        selectedTarget = nil
        targetSearch = ""
        targetDropdown.Text = "Выбран: никто"
        infoLabel.Text = "Информация о выбранном игроке появится здесь"
    end, true)

    -- Общая функция останова всех режимов (вызывается при смене цели и выходе)
    local modeConnections = {}
    local function stopMode(modeName)
        local bucket = modeConnections[modeName]
        if not bucket then return end
        for i = #bucket, 1, -1 do
            pcall(function() bucket[i]:Disconnect() end)
        end
        modeConnections[modeName] = nil
    end
    local function stopAllModes()
        local names = {}
        for modeName in pairs(modeConnections) do table.insert(names, modeName) end
        for _, modeName in ipairs(names) do stopMode(modeName) end
    end
    local function trackConn(modeName, conn)
        local bucket = modeConnections[modeName]
        if not bucket then
            bucket = {}
            modeConnections[modeName] = bucket
        end
        table.insert(bucket, conn)
        return conn
    end
    OnUnload(stopAllModes)

    -- ==================== TARGET: ORBIT ====================
    UI_TABS.Target:Section("Орбита")
    local orbitCfg = { speed = 1.2, distance = 6, angle = 0 }
    UI_TABS.Target:Slider("Скорость орбиты", 0.1, 6, 1.2, function(v) orbitCfg.speed = v end, 1)
    UI_TABS.Target:Slider("Радиус орбиты (studs)", 2, 20, 6, function(v) orbitCfg.distance = v end, 1)
    UI_TABS.Target:Toggle("Орбита вокруг цели", false, function(on)
        stopMode("orbit")
        if not on then return end
        orbitCfg.angle = 0
        trackConn("orbit", RunService.Heartbeat:Connect(function(dt)
            local p = resolveTarget()
            local r = GetRoot()
            if not (p and r) then return end
            local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if not tr then return end
            orbitCfg.angle = orbitCfg.angle + orbitCfg.speed * dt
            local ox = math.cos(orbitCfg.angle) * orbitCfg.distance
            local oz = math.sin(orbitCfg.angle) * orbitCfg.distance
            r.CFrame = CFrame.new(tr.Position + Vector3.new(ox, 0, oz), tr.Position)
        end))
        Notify("Target", "Орбита активирована", 1.5)
    end)

    -- ==================== TARGET: ПОЗИЦИОНИРОВАНИЕ ====================
    UI_TABS.Target:Section("Позиционирование")

    -- Парить над целью
    local hoverAboveH = 10
    UI_TABS.Target:Slider("Высота над целью (studs)", 2, 40, 10, function(v) hoverAboveH = v end, 1)
    UI_TABS.Target:Toggle("Парить над целью", false, function(on)
        stopMode("hoverAbove")
        if not on then return end
        trackConn("hoverAbove", RunService.Heartbeat:Connect(function()
            local p = resolveTarget()
            local r = GetRoot()
            if not (p and r) then return end
            local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if not tr then return end
            r.CFrame = CFrame.new(tr.Position + Vector3.new(0, hoverAboveH, 0))
        end))
        Notify("Target", "Парение над целью включено", 1.5)
    end)

    -- Держаться за спиной
    -- BUG FIX: CFrame.new(0,0,dist) ставит нас ПЕРЕД целью (Roblox Z идёт назад).
    -- Нужно CFrame.new(0,0,-dist) чтобы быть сзади по LookVector.
    local hoverBehindD = 3.5
    UI_TABS.Target:Slider("Дистанция за спиной (studs)", 1, 15, 3.5, function(v) hoverBehindD = v end, 1)
    UI_TABS.Target:Toggle("Держаться за спиной цели", false, function(on)
        stopMode("behind")
        if not on then return end
        trackConn("behind", RunService.Heartbeat:Connect(function()
            local p = resolveTarget()
            local r = GetRoot()
            if not (p and r) then return end
            local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if not tr then return end
            local behindPos = tr.CFrame * CFrame.new(0, 0, -hoverBehindD)  -- FIX: было +, должно быть -
            r.CFrame = CFrame.new(behindPos.Position, tr.Position)
        end))
        Notify("Target", "Слежение за спиной включено", 1.5)
    end)

    -- Держаться перед целью
    local hoverFrontD = 3.5
    UI_TABS.Target:Slider("Дистанция перед целью (studs)", 1, 15, 3.5, function(v) hoverFrontD = v end, 1)
    UI_TABS.Target:Toggle("Держаться перед целью", false, function(on)
        stopMode("front")
        if not on then return end
        trackConn("front", RunService.Heartbeat:Connect(function()
            local p = resolveTarget()
            local r = GetRoot()
            if not (p and r) then return end
            local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if not tr then return end
            local frontPos = tr.CFrame * CFrame.new(0, 0, hoverFrontD)
            r.CFrame = CFrame.new(frontPos.Position, tr.Position)
        end))
        Notify("Target", "Слежение перед целью включено", 1.5)
    end)

    UI_TABS.Target:Button("Телепортироваться к цели", function()
        local p = resolveTarget()
        local r = GetRoot()
        if not (p and r) then error("Сначала выбери игрока", 0) end
        local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
        if not tr then error("Персонаж игрока пока недоступен", 0) end
        r.CFrame = tr.CFrame * CFrame.new(0, 0, 3)
        Notify("Target", "Телепортация к " .. p.Name, 1.5)
    end, true)

    -- ==================== TARGET: СЛЕЖЕНИЕ ====================
    UI_TABS.Target:Section("Слежение")

    -- Face Lock
    -- BUG FIX: смотрит только горизонтально — не крутит голову вверх/вниз.
    -- Добавляем вертикальный взгляд (полный CFrame.lookAt).
    UI_TABS.Target:Toggle("Face Lock — смотреть на цель", false, function(on)
        stopMode("faceLock")
        if not on then return end
        trackConn("faceLock", RunService.Heartbeat:Connect(function()
            local p = resolveTarget()
            local r = GetRoot()
            if not (p and r) then return end
            local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if not tr then return end
            -- Полный lookAt (включая вертикаль)
            r.CFrame = CFrame.lookAt(r.Position, tr.Position)
        end))
        Notify("Target", "Face Lock включён", 1.5)
    end)

    -- Distance Keeper
    local distKeeperD = 8
    UI_TABS.Target:Slider("Дистанция удержания (studs)", 2, 30, 8, function(v) distKeeperD = v end, 1)
    UI_TABS.Target:Toggle("Distance Keeper — держать дистанцию", false, function(on)
        stopMode("distanceKeeper")
        if not on then return end
        trackConn("distanceKeeper", RunService.Heartbeat:Connect(function()
            local p = resolveTarget()
            local r = GetRoot()
            if not (p and r) then return end
            local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if not tr then return end
            local dir = (r.Position - tr.Position)
            local mag = dir.Magnitude
            if mag < 0.1 then return end
            local keepPos = tr.Position + (dir / mag) * distKeeperD
            r.CFrame = CFrame.lookAt(Vector3.new(keepPos.X, r.Position.Y, keepPos.Z),
                                     Vector3.new(tr.Position.X, r.Position.Y, tr.Position.Z))
        end))
        Notify("Target", "Distance Keeper включён", 1.5)
    end)

    -- Камера следит за целью (не двигает персонажа, только взгляд камеры)
    local previousCameraType = nil
    local function restoreTargetCamera()
        local cam = workspace.CurrentCamera
        if cam then
            cam.CameraType = previousCameraType or Enum.CameraType.Custom
        end
        previousCameraType = nil
    end
    UI_TABS.Target:Toggle("Camera Lock — камера на цель", false, function(on)
        stopMode("cameraLock")
        if not on then
            restoreTargetCamera()
            return
        end
        local cam = workspace.CurrentCamera
        if not cam then
            Notify("Target", "Камера пока недоступна", 2, true)
            return
        end
        if previousCameraType == nil then previousCameraType = cam.CameraType end
        cam.CameraType = Enum.CameraType.Scriptable
        trackConn("cameraLock", RunService.RenderStepped:Connect(function()
            local p = resolveTarget()
            local currentCamera = workspace.CurrentCamera
            if not (p and currentCamera) then return end
            local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if not tr then return end
            currentCamera.CFrame = CFrame.lookAt(currentCamera.CFrame.Position, tr.Position)
        end))
        Notify("Target", "Camera Lock включён", 1.5)
    end)

    -- ==================== TARGET: ПРОЧЕЕ ====================
    UI_TABS.Target:Section("Прочее")

    -- Mirror
    -- BUG FIX: CFrame.new(0,0,-6) ставит нас перед целью (напротив), но поворачивает
    -- лицом ОТ неё. Правим: lookAt от mirrorPos к tr.Position.
    local mirrorDist = 6
    UI_TABS.Target:Slider("Дистанция Mirror (studs)", 2, 20, 6, function(v) mirrorDist = v end, 1)
    UI_TABS.Target:Toggle("Mirror — стоять напротив цели", false, function(on)
        stopMode("mirror")
        if not on then return end
        trackConn("mirror", RunService.Heartbeat:Connect(function()
            local p = resolveTarget()
            local r = GetRoot()
            if not (p and r) then return end
            local tr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if not tr then return end
            local mirrorPos = (tr.CFrame * CFrame.new(0, 0, mirrorDist)).Position
            r.CFrame = CFrame.lookAt(mirrorPos, tr.Position)
        end))
        Notify("Target", "Mirror включён", 1.5)
    end)

    -- Highlight (постоянный, не 8 сек)
    local highlightObj = nil
    local highlightedPlayer = nil
    local function removeTargetHighlight()
        stopMode("highlight")
        highlightedPlayer = nil
        if highlightObj then
            pcall(function() highlightObj:Destroy() end)
            highlightObj = nil
        end
    end
    UI_TABS.Target:Toggle("Highlight — подсветка цели", false, function(on)
        removeTargetHighlight()
        if not on then return end
        local p = resolveTarget()
        if not p then error("Сначала выбери игрока", 0) end
        highlightedPlayer = p
        highlightObj = Instance.new("Highlight")
        highlightObj.Name = "SiriusTargetHighlight"
        highlightObj.FillColor = Color3.fromRGB(255, 50, 50)
        highlightObj.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlightObj.FillTransparency = 0.5
        highlightObj.OutlineTransparency = 0
        highlightObj.Adornee = p.Character
        highlightObj.Parent = workspace
        trackConn("highlight", p.CharacterAdded:Connect(function(character)
            if highlightObj and highlightedPlayer == p then highlightObj.Adornee = character end
        end))
        trackConn("highlight", Players.PlayerRemoving:Connect(function(leavingPlayer)
            if leavingPlayer == p then removeTargetHighlight() end
        end))
    end)
    OnUnload(function()
        stopAllModes()
        restoreTargetCamera()
        removeTargetHighlight()
    end)

    -- Freeze (замораживает цель через Anchored)
    UI_TABS.Target:Button("Заморозить цель (Freeze)", function()
        local p = resolveTarget()
        if not p then error("Сначала выбери игрока", 0) end
        local char = p.Character
        if not char then error("Персонаж недоступен", 0) end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.Anchored = true end
        end
        Notify("Target", p.Name .. " заморожен", 2)
    end, true)

    UI_TABS.Target:Button("Разморозить цель (Unfreeze)", function()
        local p = resolveTarget()
        if not p then error("Сначала выбери игрока", 0) end
        local char = p.Character
        if not char then error("Персонаж недоступен", 0) end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.Anchored = false end
        end
        Notify("Target", p.Name .. " разморожен", 2)
    end, true)

    -- Fling Target (одиночный флинг через SkidFlingOne если она объявлена)
    UI_TABS.Target:Button("Флингнуть цель", function()
        local p = resolveTarget()
        if not p then error("Сначала выбери игрока", 0) end
        local flingFunction = ExecutorEnv.SiriusSkidFlingOne
        if type(flingFunction) == "function" then
            pcall(flingFunction, p)
        else
            -- Простой вариант без SkidFlingOne
            local char = p.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not root then error("Персонаж недоступен", 0) end
            local bv = Instance.new("BodyVelocity")
            bv.Velocity = Vector3.new(math.random(-1,1)*9e4, 9e4, math.random(-1,1)*9e4)
            bv.MaxForce = Vector3.new(1/0,1/0,1/0)
            bv.Parent = root
            task.delay(0.15, function() bv:Destroy() end)
        end
        Notify("Target", "Флинг: " .. p.Name, 1.5)
    end, true)

    -- Скопировать ник
    UI_TABS.Target:Button("Скопировать ник цели в буфер", function()
        local p = resolveTarget()
        if not p then error("Сначала выбери игрока", 0) end
        if setclipboard then
            setclipboard(p.Name)
            Notify("Target", "Скопировано: " .. p.Name, 2)
        else
            Notify("Target", "setclipboard недоступен", 2)
        end
    end, true)

    -- Инфо: постоянное обновление в Label
    UI_TABS.Target:Section("Авто-инфо")
    local liveInfoLabel = UI_TABS.Target:Label("Авто-инфо: выключено")
    local liveInfoConn = nil
    UI_TABS.Target:Toggle("Live Info (обновляется каждую секунду)", false, function(on)
        if liveInfoConn then liveInfoConn:Disconnect() liveInfoConn = nil end
        if not on then liveInfoLabel.Text = "Авто-инфо: выключено" return end
        local function update()
            local p = resolveTarget()
            if not p then liveInfoLabel.Text = "Цель не выбрана" return end
            local char = p.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local myRoot = GetRoot()
            if not (hum and root) then liveInfoLabel.Text = p.Name .. ": персонаж недоступен" return end
            local dist = myRoot and (myRoot.Position - root.Position).Magnitude or 0
            local spd = root.AssemblyLinearVelocity.Magnitude
            liveInfoLabel.Text = ("@%s | HP: %d/%d | Dist: %.1f | Speed: %.1f"):format(
                p.Name, math.floor(hum.Health), math.floor(hum.MaxHealth), dist, spd)
        end
        update()
        local elapsed = 0
        liveInfoConn = RunService.Heartbeat:Connect(function(dt)
            elapsed += math.max(0, tonumber(dt) or 0)
            if elapsed >= 1 then
                elapsed %= 1
                update()
            end
        end)
    end)
    OnUnload(function() if liveInfoConn then liveInfoConn:Disconnect() end end)

    OnUnload(stopAllModes)

    local playerAddedConn = Players.PlayerAdded:Connect(refreshTargetList)
    local playerRemovingConn = Players.PlayerRemoving:Connect(function(p)
        if selectedTarget == p then
            selectedTarget = nil
            targetDropdown.Text = "Цель вышла из игры"
            infoLabel.Text = "Информация о выбранном игроке появится здесь"
            stopAllModes()
            restoreTargetCamera()
            removeTargetHighlight()
        end
        refreshTargetList()
    end)
    OnUnload(function()
        if playerAddedConn then playerAddedConn:Disconnect() end
        if playerRemovingConn then playerRemovingConn:Disconnect() end
        if liveInfoConn then liveInfoConn:Disconnect() end
        stopAllModes()
        restoreTargetCamera()
        removeTargetHighlight()
        local marker = workspace:FindFirstChild("SiriusTargetMarker")
        if marker then marker:Destroy() end
    end)
end)()

-- ==================== HOME DASHBOARD ====================
;(function()
    local function makeCard(height, order, accent)
        UI_TABS.Home.Order += 1
        local card = New("Frame", {
            BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.04,
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, height),
            LayoutOrder = UI_TABS.Home.Order, ClipsDescendants = true,
        }, UI_TABS.Home.Page)
        Round(card, 13)
        New("UIStroke", {Color = accent or Theme.Accent, Transparency = 0.82, Thickness = 1}, card)
        return card
    end
    local function cardText(parent, text, pos, size, fontSize, color, bold)
        return New("TextLabel", {
            BackgroundTransparency = 1, Position = pos, Size = size,
            Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
            Text = text, TextColor3 = color or Theme.Text, TextSize = fontSize,
            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
            TextWrapped = true,
        }, parent)
    end

    local hero = makeCard(92, 1)
    New("UIGradient", {Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.Top),
        ColorSequenceKeypoint.new(1, Theme.Element),
    }), Rotation = 0}, hero)
    cardText(hero, "SIRIUSLOADER  /  CONTROL CENTER", UDim2.new(0, 18, 0, 12), UDim2.new(1, -36, 0, 18), 10, Theme.Accent, true)
    cardText(hero, "Добро пожаловать!", UDim2.new(0, 18, 0, 32), UDim2.new(1, -36, 0, 30), 21, Theme.Text, true)
    cardText(hero, "Управляй функциями, следи за состоянием клиента и настраивай интерфейс.", UDim2.new(0, 19, 0, 64), UDim2.new(1, -38, 0, 18), 10, Theme.SubText, false)

    local statsCard = makeCard(78, 2)
    cardText(statsCard, "СИСТЕМА  /  ОБЗОР", UDim2.new(0, 15, 0, 7), UDim2.new(1, -30, 0, 16), 10, Theme.Accent, true)
    local sessionLabel = cardText(statsCard, "FPS  --      PING  --      ИГРОКИ  --/--", UDim2.new(0, 15, 0, 28), UDim2.new(1, -30, 0, 35), 15, Theme.Text, true)

    local activeCard = makeCard(174, 3)
    cardText(activeCard, "АКТИВНЫЕ ФУНКЦИИ", UDim2.new(0, 15, 0, 8), UDim2.new(0.7, 0, 0, 18), 11, Theme.Text, true)
    local activeCount = cardText(activeCard, "0 ВКЛ", UDim2.new(0.72, 0, 0, 8), UDim2.new(0.25, -12, 0, 18), 10, Theme.Accent, true)
    local activeRows = {}
    for i = 1, 7 do
        local row = cardText(activeCard, "", UDim2.new(0, 16, 0, 32 + (i - 1) * 19), UDim2.new(1, -32, 0, 18), 10, Theme.SubText, false)
        table.insert(activeRows, row)
    end

    local dashMetrics = {clock = 0, frames = 0, elapsed = 0, fps = 0}
    Add(RunService.Heartbeat:Connect(function(dt)
        dashMetrics.frames += 1
        dashMetrics.elapsed += dt
        if dashMetrics.elapsed >= 0.75 then
            dashMetrics.fps = math.floor(dashMetrics.frames / dashMetrics.elapsed)
            dashMetrics.frames, dashMetrics.elapsed = 0, 0
        end
        dashMetrics.clock += dt
        if dashMetrics.clock < 0.75 then return end
        dashMetrics.clock = 0
        local ping = "--"
        pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) .. " ms" end)
        sessionLabel.Text = string.format("FPS  %d       PING  %s       PLAYERS  %d/%d",
            dashMetrics.fps, ping, #Players:GetPlayers(), Players.MaxPlayers)

        local enabled = {}
        for key, widget in pairs(WidgetRegistry) do
            local ok, state = pcall(function() return widget:Get() end)
            if ok and state == true then table.insert(enabled, key) end
        end
        table.sort(enabled)
        activeCount.Text = tostring(#enabled) .. " ВКЛ"
        for i, row in ipairs(activeRows) do
            local key = enabled[i]
            row.Text = key and ("●  " .. key) or (i == 1 and (#enabled == 0 and "Пока ничего не включено" or "Других активных функций нет") or "")
            row.Visible = key ~= nil or i == 1
            row.TextColor3 = key and Theme.Accent or Theme.SubText
        end
        if #enabled > #activeRows then
            activeRows[#activeRows].Text = "＋  И ещё " .. (#enabled - #activeRows) .. " функций"
        end
    end))
end)()

-- ==================== CONFIGS MODULE ====================
;(function()
    UI_TABS.Configs:Section("Сохранить конфиг")

    -- Поле ввода имени
    -- Input возвращает TextBox напрямую (без обёртки obj)
    local profileNameBox = UI_TABS.Configs:Input("Имя профиля", "Мой конфиг", function() end)
    local RebuildProfileList

    UI_TABS.Configs:Button("💾 Сохранить", function()
        local nm = (profileNameBox and profileNameBox.Text or ""):match("^%s*(.-)%s*$")
        if nm == "" then Notify("Конфиги", "Введи имя профиля", 2) return end
        if SaveProfile(nm) and RebuildProfileList then RebuildProfileList() end
    end, true)

    UI_TABS.Configs:Section("Загрузить / Удалить")

    -- Метка активного профиля
    local activeLabel = UI_TABS.Configs:Label("Активный: нет")
    local function RefreshActiveLabel()
        if activeLabel then
            activeLabel.Text = "Активный: " .. (ActiveProfile or "нет")
        end
    end
    RefreshActiveLabel()

    -- Список профилей — кнопки генерируются динамически
    local profileListFrame  -- контейнер кнопок
    local profileListItems = {}

    RebuildProfileList = function()
        UI_TABS.Configs:SetSection("Загрузить / Удалить")
        -- Удаляем старые кнопки и их записи из поискового индекса.
        local removedFrames = {}
        for _, obj in ipairs(profileListItems) do
            pcall(function()
                local frame = typeof(obj) == "Instance" and obj or (type(obj) == "table" and obj.Frame)
                if frame then
                    removedFrames[frame] = true
                    frame:Destroy()
                end
            end)
        end
        for i = #UI_TABS.Configs.Items, 1, -1 do
            if removedFrames[UI_TABS.Configs.Items[i].Frame] then
                table.remove(UI_TABS.Configs.Items, i)
            end
        end
        table.clear(profileListItems)
        RefreshActiveLabel()

        if #ProfileList == 0 then
            local lbl = UI_TABS.Configs:Label("  (нет сохранённых профилей)")
            table.insert(profileListItems, lbl)
            return
        end

        for _, p in ipairs(ProfileList) do
            local pName = p.name
            -- Кнопка загрузить
            local btnLoad = UI_TABS.Configs:Button(
                (ActiveProfile == pName and "✅ " or "   ") .. pName,
                function()
                    LoadProfile(pName)
                    RebuildProfileList()
                end, true)
            table.insert(profileListItems, btnLoad)

            -- Кнопка удалить
            local btnDel = UI_TABS.Configs:Button("🗑 Удалить «" .. pName .. "»", function()
                DeleteProfile(pName)
                RebuildProfileList()
            end, true)
            table.insert(profileListItems, btnDel)
        end
    end

    UI_TABS.Configs:Section("Управление")

    UI_TABS.Configs:Button("🔄 Обновить список", function()
        RebuildProfileList()
    end, true)

    UI_TABS.Configs:Button("📋 Копировать текущий конфиг", function()
        local snap = SnapshotState()
        local encodeOk, payload = pcall(function() return HttpService:JSONEncode(snap) end)
        if not encodeOk then Notify("Ошибка", "Не удалось подготовить конфиг: " .. tostring(payload), 4, true) return end
        local writers = {}
        for _, writer in pairs({ExecutorEnv.setclipboard, setclipboard, toclipboard, ExecutorEnv.writeclipboard,
            ExecutorEnv.syn and ExecutorEnv.syn.write_clipboard,
            ExecutorEnv.Clipboard and ExecutorEnv.Clipboard.set}) do
            if type(writer) == "function" then table.insert(writers, writer) end
        end
        local copied, lastError = false, nil
        for _, writer in ipairs(writers) do
            local ok, err = pcall(writer, payload)
            if ok then copied = true break end
            lastError = err
        end
        if copied then
            Notify("Конфиги", "Скопировано в буфер (" .. tostring(#payload) .. " байт)", 2.5)
        else
            Notify("Ошибка", "Буфер обмена недоступен: " .. tostring(lastError or "API отсутствует"), 4, true)
        end
    end, true)

    UI_TABS.Configs:Button("📥 Вставить конфиг из буфера", function()
        local readers = {ExecutorEnv.getclipboard, getclipboard, ExecutorEnv.readclipboard}
        local reader
        for _, candidate in pairs(readers) do
            if type(candidate) == "function" then reader = candidate break end
        end
        if not reader then Notify("Конфиги", "Буфер не поддерживается", 2) return end
        local ok, data = pcall(function()
            return HttpService:JSONDecode(reader())
        end)
        if ok and type(data) == "table" then
            ApplySnapshot(data, false)
            Notify("Конфиги", "Применено из буфера", 2)
        else
            Notify("Конфиги", "Невалидный JSON в буфере", 2)
        end
    end, true)

    UI_TABS.Configs:Button("♻ Сбросить всё к дефолту", function()
        -- Пересоздаём UI: перезапускаем хаб (если есть unload)
        -- Или просто применяем пустой снапшот (все виджеты вернутся к default при следующем Set)
        -- Реальный сброс: устанавливаем все toggle в false, slider в min
        for key, obj in pairs(WidgetRegistry) do
            pcall(function()
                -- Toggle: false; Slider: Get() вернёт число, устанавливаем минимум
                local v = obj:Get()
                if type(v) == "boolean" then
                    obj:Set(false)
                end
                -- Слайдеры не сбрасываем до 0 — это может сломать движение
                -- Пользователь может отключить нужные тоглы вручную
            end)
        end
        ActiveProfile = nil
        SaveProfileIndex()
        RebuildProfileList()
        Notify("Конфиги", "Все тоглы выключены", 2)
    end, true)

    UI_TABS.Configs:Section("Автопрофили игр")
    UI_TABS.Configs:Toggle("Автозагружать профиль для этой игры", Config.AutoGameProfiles, function(on)
        Config.AutoGameProfiles = on
        SaveConfig()
    end)
    local function refreshGameProfileStatus()
        local binding = Config.GameProfileBindings[tostring(game.PlaceId)]
        return binding and ("Игра " .. tostring(game.PlaceId) .. " → " .. binding) or ("Для PlaceId " .. tostring(game.PlaceId) .. " нет привязки")
    end
    local gameProfileStatus = UI_TABS.Configs:Label(refreshGameProfileStatus())
    UI_TABS.Configs:Button("Привязать активный профиль к этой игре", function()
        if not ActiveProfile then
            Notify("Автопрофили", "Сначала загрузи или сохрани профиль.", 3, true)
            return
        end
        Config.GameProfileBindings[tostring(game.PlaceId)] = ActiveProfile
        SaveConfig()
        gameProfileStatus.Text = refreshGameProfileStatus()
        Notify("Автопрофили", "Профиль «" .. ActiveProfile .. "» привязан к этой игре.", 3)
    end, true)
    UI_TABS.Configs:Button("Убрать привязку этой игры", function()
        Config.GameProfileBindings[tostring(game.PlaceId)] = nil
        SaveConfig()
        gameProfileStatus.Text = refreshGameProfileStatus()
        Notify("Автопрофили", "Привязка удалена.", 2)
    end, true)

    UI_TABS.Configs:Section("Профили")
    -- Динамический список строится здесь
    RebuildProfileList()

    -- Загружаем активный профиль после полной инициализации UI
    if _pendingProfile then
        task.delay(0.5, function()
            local loaded = LoadProfile(_pendingProfile)
            if not loaded and gameProfileName and ActiveProfile and ActiveProfile ~= _pendingProfile then
                -- A stale game binding should not block the last known active profile.
                Config.GameProfileBindings[tostring(game.PlaceId)] = nil
                SaveConfig()
                loaded = LoadProfile(ActiveProfile)
            end
            if loaded then RebuildProfileList() end
        end)
    end
end)() -- Configs module

-- ==================== EXTRAS MODULE: 20 ФУНКЦИЙ ====================
;(function()
UI_TABS.Extras:Section("Быстрые действия")
function CopyValue(label, value)
    local payload = tostring(value)
    local writers = {}
    for _, writer in pairs({
        setclipboard, toclipboard, ExecutorEnv.writeclipboard,
        ExecutorEnv.syn and ExecutorEnv.syn.write_clipboard,
        ExecutorEnv.Clipboard and ExecutorEnv.Clipboard.set,
    }) do
        if type(writer) == "function" then table.insert(writers, writer) end
    end
    local copied, lastError = false, nil
    for _, writer in ipairs(writers) do
        local ok, err = pcall(writer, payload)
        if ok then copied = true break end
        lastError = err
    end
    if not copied then error("Не удалось записать в буфер обмена: " .. tostring(lastError or "clipboard API недоступен"), 0) end
    Notify("Скопировано", label .. " скопировано в буфер", 2.5, true)
end

UI_TABS.Extras:Button("01 · Копировать Username", function() CopyValue("Username", LocalPlayer.Name) end, true)
UI_TABS.Extras:Button("02 · Копировать Display Name", function() CopyValue("Display Name", LocalPlayer.DisplayName) end, true)
UI_TABS.Extras:Button("03 · Копировать UserId", function() CopyValue("UserId", tostring(LocalPlayer.UserId)) end, true)
UI_TABS.Extras:Button("04 · Копировать PlaceId", function() CopyValue("PlaceId", tostring(game.PlaceId)) end, true)
UI_TABS.Extras:Button("05 · Копировать JobId", function() CopyValue("JobId", game.JobId) end, true)
UI_TABS.Extras:Button("06 · Копировать ссылку игры", function() CopyValue("Ссылка игры", "https://www.roblox.com/games/" .. tostring(game.PlaceId)) end, true)
UI_TABS.Extras:Button("07 · Копировать позицию персонажа", function()
    local r = GetRoot(); if not r then error("Персонаж не найден", 0) end
    CopyValue("Позиция персонажа", tostring(r.Position))
end, true)
UI_TABS.Extras:Button("08 · Копировать координаты XYZ", function()
    local r = GetRoot(); if not r then error("Персонаж не найден", 0) end
    CopyValue("Координаты", string.format("X: %.2f, Y: %.2f, Z: %.2f", r.Position.X, r.Position.Y, r.Position.Z))
end, true)
UI_TABS.Extras:Button("09 · Сбросить камеру", function()
    local h = GetHum(); if not h then error("Humanoid не найден", 0) end
    workspace.CurrentCamera.CameraSubject = h
    workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
    Notify("Камера", "Стандартный режим восстановлен", 2)
end, true)
UI_TABS.Extras:Button("10 · Вернуть FOV по умолчанию", function()
    workspace.CurrentCamera.FieldOfView = 70
    Notify("Камера", "FOV установлен на 70", 2)
end, true)
UI_TABS.Extras:Button("11 · Копировать данные сервера", function()
    CopyValue("Данные сервера", string.format("PlaceId: %d\nJobId: %s\nPlayers: %d/%d", game.PlaceId, game.JobId, #Players:GetPlayers(), Players.MaxPlayers))
end, true)
UI_TABS.Extras:Button("12 · Копировать число игроков", function() CopyValue("Игроков на сервере", #Players:GetPlayers() .. "/" .. Players.MaxPlayers) end, true)
UI_TABS.Extras:Button("13 · Обновить список игроков", function()
    Notify("Игроки", "Сейчас на сервере: " .. #Players:GetPlayers(), 2)
end, true)
UI_TABS.Extras:Button("14 · Вернуть стандартное освещение", function()
    Lighting.Brightness = 2
    Lighting.ClockTime = 14
    Lighting.FogStart = 0
    Lighting.FogEnd = 100000
    Lighting.OutdoorAmbient = Color3.fromRGB(127, 127, 127)
    Notify("Освещение", "Локальные базовые значения применены", 2)
end, true)

UI_TABS.Extras:Section("Локальные визуальные эффекты")
local extraEffects = {}
local function SetLocalEffect(name, className, props, enabled)
    local effect = extraEffects[name]
    if enabled then
        if not effect or not effect.Parent then
            effect = Instance.new(className)
            effect.Name = "SiriusLoader_" .. name
            for k, v in pairs(props) do effect[k] = v end
            effect.Parent = Lighting
            extraEffects[name] = effect
        end
    elseif effect then
        effect:Destroy()
        extraEffects[name] = nil
    end
end
UI_TABS.Extras:Toggle("15 · Мягкое размытие", false, function(v)
    SetLocalEffect("Blur", "BlurEffect", {Size = 8}, v)
end)
UI_TABS.Extras:Toggle("16 · Цветовой фильтр", false, function(v)
    SetLocalEffect("Color", "ColorCorrectionEffect", {Saturation = 0.15, Contrast = 0.08, TintColor = Color3.fromRGB(225, 235, 255)}, v)
end)
UI_TABS.Extras:Toggle("17 · Bloom", false, function(v)
    SetLocalEffect("Bloom", "BloomEffect", {Intensity = 0.35, Size = 24, Threshold = 1.1}, v)
end)
UI_TABS.Extras:Toggle("18 · Sun Rays", false, function(v)
    SetLocalEffect("SunRays", "SunRaysEffect", {Intensity = 0.08, Spread = 0.7}, v)
end)
UI_TABS.Extras:Button("19 · Удалить эффекты SiriusLoader", function()
    for name, effect in pairs(extraEffects) do
        if effect and effect.Parent then effect:Destroy() end
        extraEffects[name] = nil
    end
    Notify("Эффекты", "Все дополнительные эффекты выключены", 2)
end, true)
OnUnload(function()
    for _, effect in pairs(extraEffects) do pcall(function() effect:Destroy() end) end
    table.clear(extraEffects)
end)

UI_TABS.Extras:Section("Интерфейс")
UI_TABS.Extras:Button("20 · Режим скриншота (скрыть интерфейс)", function()
    if not HasValidMenuToggleKey() then
        WarnMissingMenuBind()
        return
    end
    ScreenshotMode = true
    Notify("Режим скриншота", "Нажми " .. tostring(Config.ToggleKey) .. ", чтобы вернуть меню", 3, true)
    task.delay(0.15, function() if ScreenshotMode then ScreenGui.Enabled = false end end)
end, true)
UI_TABS.Extras:Label("Все эффекты на этой вкладке локальные: они меняют только отображение на твоём клиенте.")

-- ==================== МУЗЫКА В EXTRAS ====================
UI_TABS.Extras:Section("Музыка (локальная)")

local MUSIC_LIST = {
    {name = "Relaxed Lofi #1",         id = "1843463616"},
    {name = "Relaxed Lofi #2",         id = "1843463616"},  -- placeholder, заменяй на свой ID
    {name = "Night Drive (Chill)",      id = "2461223781"},
    {name = "Ambient Calm",             id = "9032542888"},
    {name = "Soft Piano",               id = "1839448745"},
    {name = "Ocean Waves",              id = "5215231018"},
    {name = "Tokyo Nights",             id = "5174329929"},
    {name = "Dreamscape",               id = "3217298435"},
    {name = "Neon Rain",                id = "4953756906"},
    {name = "Ethereal Drift",           id = "2425607457"},
}

local extraMusicSound = nil
local extraMusicIdx = 1
local extraMusicPlaying = false

local function StopExtraMusic()
    if extraMusicSound then
        pcall(function()
            extraMusicSound:Stop()
            extraMusicSound:Destroy()
        end)
        extraMusicSound = nil
    end
    extraMusicPlaying = false
end
OnUnload(StopExtraMusic)

local musicToggleRef = nil
local musicBtnRef = nil
local musicCustomBtnRef = nil

local function StartExtraMusic(idx)
    StopExtraMusic()
    idx = math.clamp(idx or 1, 1, #MUSIC_LIST)
    extraMusicIdx = idx
    local entry = MUSIC_LIST[idx]
    local cam = workspace.CurrentCamera
    if not cam then return end
    extraMusicSound = Instance.new("Sound")
    extraMusicSound.Name = "SiriusLoaderExtraMusic"
    extraMusicSound.SoundId = "rbxassetid://" .. entry.id
    extraMusicSound.Volume = 0.45
    extraMusicSound.Looped = true
    extraMusicSound.RollOffMaxDistance = 999999
    extraMusicSound.Parent = cam
    extraMusicSound:Play()
    extraMusicPlaying = true
    if musicBtnRef then
        musicBtnRef.Text = "Трек: " .. entry.name .. " (нажми для смены)"
    end
    Notify("Музыка", "▶ " .. entry.name, 2.5)
end

musicToggleRef = UI_TABS.Extras:Toggle("🎵 Фоновая музыка", false, function(on)
    if on then
        StartExtraMusic(extraMusicIdx)
    else
        StopExtraMusic()
        Notify("Музыка", "⏹ Остановлена", 1.5)
    end
end)

musicBtnRef = UI_TABS.Extras:Button("Трек: " .. MUSIC_LIST[1].name .. " (нажми для смены)", function()
    extraMusicIdx = (extraMusicIdx % #MUSIC_LIST) + 1
    if extraMusicPlaying then
        StartExtraMusic(extraMusicIdx)
    else
        if musicBtnRef then
            musicBtnRef.Text = "Трек: " .. MUSIC_LIST[extraMusicIdx].name .. " (нажми для смены)"
        end
    end
end, true)

musicCustomBtnRef = UI_TABS.Extras:Button("Своё Asset ID трека", function()
    if not setclipboard then
        Notify("Музыка", "Введи Asset ID через консоль или поле ввода", 3)
        return
    end
    -- Читаем из буфера обмена (пользователь копирует ID заранее)
    local ok, raw = pcall(function()
        return type(getclipboard) == "function" and getclipboard() or ""
    end)
    if not ok then raw = "" end
    raw = tostring(raw):gsub("%s+", "")
    local numId = raw:match("rbxassetid://(%d+)") or raw:match("^(%d+)$")
    if not numId then
        Notify("Музыка", "Скопируй Asset ID в буфер и нажми снова", 2.5)
        return
    end
    -- Добавляем трек как Custom в список
    local customEntry = {name = "Custom (" .. numId:sub(1,10) .. ")", id = numId}
    table.insert(MUSIC_LIST, customEntry)
    extraMusicIdx = #MUSIC_LIST
    if extraMusicPlaying then
        StartExtraMusic(extraMusicIdx)
    else
        if musicBtnRef then
            musicBtnRef.Text = "Трек: " .. customEntry.name .. " (нажми для смены)"
        end
        Notify("Музыка", "Трек добавлен. Включи переключатель выше", 2.5)
    end
end, true)

-- ==================== RELAXED SCENE ====================
UI_TABS.Extras:Section("Relaxed Scene")

local relaxedActive = false
local relaxedConns = {}
local relaxedLightingSaved = {}
local relaxedEffects = {}

local function StopRelaxedScene()
    if not relaxedActive then return end
    relaxedActive = false
    StopExtraMusic()
    -- Возвращаем освещение
    for k, v in pairs(relaxedLightingSaved) do
        pcall(function() Lighting[k] = v end)
    end
    table.clear(relaxedLightingSaved)
    -- Убираем эффекты
    for _, eff in pairs(relaxedEffects) do
        pcall(function() if eff and eff.Parent then eff:Destroy() end end)
    end
    table.clear(relaxedEffects)
    -- Отключаем коннекты
    for _, conn in pairs(relaxedConns) do pcall(function() conn:Disconnect() end) end
    table.clear(relaxedConns)
    Notify("Relaxed Scene", "Режим отключён", 2)
end
OnUnload(StopRelaxedScene)

local relaxedToggleRef = nil
relaxedToggleRef = UI_TABS.Extras:Toggle("🌙 Relaxed Scene (ночь + лофи)", false, function(on)
    if on then
        if relaxedActive then return end
        relaxedActive = true

        -- Сохраняем текущее освещение
        local saveProp = {"Brightness","ClockTime","FogStart","FogEnd","OutdoorAmbient","Ambient","FogColor","GeographicLatitude"}
        for _, k in ipairs(saveProp) do
            pcall(function() relaxedLightingSaved[k] = Lighting[k] end)
        end

        -- Плавный переход освещения
        local steps = 40
        local function lerpColor(a, b, t)
            return Color3.new(
                a.R + (b.R - a.R) * t,
                a.G + (b.G - a.G) * t,
                a.B + (b.B - a.B) * t
            )
        end
        local targetAmbient = Color3.fromRGB(14, 18, 36)
        local targetOutdoor = Color3.fromRGB(20, 28, 55)
        local targetFog = Color3.fromRGB(8, 10, 22)
        local startAmbient = Lighting.Ambient
        local startOutdoor = Lighting.OutdoorAmbient

        task.spawn(function()
            for i = 1, steps do
                if not relaxedActive then break end
                local t = i / steps
                local ease = t * t * (3 - 2 * t) -- smoothstep
                pcall(function()
                    Lighting.Brightness = 2 + (0.08 - 2) * ease
                    Lighting.ClockTime = 14 + (2 - 14) * ease
                    Lighting.FogStart = 0
                    Lighting.FogEnd = 100000 + (3200 - 100000) * ease
                    Lighting.Ambient = lerpColor(startAmbient, targetAmbient, ease)
                    Lighting.OutdoorAmbient = lerpColor(startOutdoor, targetOutdoor, ease)
                end)
                task.wait(0.045)
            end
        end)

        -- Визуальные эффекты
        local function addEff(cls, props)
            local e = Instance.new(cls)
            e.Name = "SiriusRelaxed_" .. cls
            for k, v in pairs(props) do e[k] = v end
            e.Parent = Lighting
            table.insert(relaxedEffects, e)
            return e
        end
        addEff("BloomEffect",        {Intensity = 0.28, Size = 20, Threshold = 0.95})
        addEff("BlurEffect",         {Size = 4})
        addEff("ColorCorrectionEffect", {Saturation = -0.12, Contrast = 0.06, TintColor = Color3.fromRGB(180, 200, 255)})

        -- Запуск музыки (первый трек из лофи — relaxed)
        extraMusicIdx = 1
        StartExtraMusic(1)
        -- Синхронизируем тогл музыки если он существует
        if musicToggleRef and type(musicToggleRef.Set) == "function" then
            pcall(function() musicToggleRef:Set(true) end)
        end

        Notify("Relaxed Scene", "🌙 Режим релаксации активирован", 3)
    else
        StopRelaxedScene()
        -- Синхронизируем тогл музыки
        if musicToggleRef and type(musicToggleRef.Set) == "function" then
            pcall(function() musicToggleRef:Set(false) end)
        end
    end
end)

UI_TABS.Extras:Label("Relaxed Scene: затемняет мир, добавляет ночное освещение, туман и лофи-музыку. Всё локально.")

end)()
-- ==================== FLING MODULE ====================
;(function()
UI_TABS.Fling:Label("Внешние Fling GUI удалены. Встроенные инструменты Sirius: Touch Fling, Fling All и FlingTrap (защита от чужого флинга).")
local function runFlingTrap()
    -- Клиентская защита от физического fling: отслеживает контакт, резкий
    -- импульс относительно WalkSpeed и подозрительное сближение другого игрока.
    -- Обычная гравитация, прыжок и свободное падение не считаются fling.
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local lp = Players.LocalPlayer
    local childContext = SiriusChild

    local CONTACT_MEMORY = 1.25
    local SCAN_INTERVAL = 0.10
    local ATTACKER_RADIUS = 28
    local SNAP_DISTANCE = 9
    local SAFE_POSITION_AGE = 4
    local PROTECTION_TIME = 0.42
    local NOTIFY_INTERVAL = 1.4

    local active = true
    local safeCFrame, lastSafeAt = nil, 0
    local protectionUntil, lastNotifyAt = 0, -math.huge
    local previousVelocity = Vector3.zero
    local previousHorizontalVelocity = Vector3.zero
    local recentContacts = {}
    local characterConnections, connectedParts = {}, {}
    local trackedConnections, trackedThreads = {}, {}
    local cachedNearbyAttacker, lastAttackerScan = nil, 0
    local selfFlingGeneration = 0

    local legitimateAttributes = {
        "MovementOverride", "IsFlying", "Flying", "FlightActive", "IsTeleporting",
        "Teleporting", "DashActive", "IsDashing", "IsSprinting", "Sprinting",
        "SpeedBoostActive", "HasSpeedBoost", "VehicleMovement",
    }

    local function trackConnection(connection)
        if childContext then
            childContext:TrackConnection(connection)
        else
            table.insert(trackedConnections, connection)
        end
        return connection
    end

    local function trackThread(thread)
        if childContext then
            childContext:TrackThread(thread)
        else
            table.insert(trackedThreads, thread)
        end
        return thread
    end

    local function schedule(seconds, callback)
        local thread = task.delay(seconds, function()
            if active then callback() end
        end)
        return trackThread(thread)
    end

    -- Перезапуск защиты сначала аккуратно выключает старый экземпляр.
    local previousTrapCleanup = ExecutorEnv.SiriusFlingTrapCleanup
    if type(previousTrapCleanup) == "function" then pcall(previousTrapCleanup) end

    local previousSelfFlingActive = _G.selfFlingActive
    local previousSelfFlingStart = _G.selfFlingStart
    local previousSelfFlingStop = _G.selfFlingStop

    local function selfFlingStart()
        if not active then return end
        selfFlingGeneration += 1
        _G.selfFlingActive = true
    end

    local function selfFlingStop()
        if not active then return end
        selfFlingGeneration += 1
        local generation = selfFlingGeneration
        schedule(0.85, function()
            if active and selfFlingGeneration == generation then
                _G.selfFlingActive = false
            end
        end)
    end

    _G.selfFlingActive = previousSelfFlingActive == true
    _G.selfFlingStart = selfFlingStart
    _G.selfFlingStop = selfFlingStop

    local function disconnectCharacterConnections()
        for i = #characterConnections, 1, -1 do
            pcall(function() characterConnections[i]:Disconnect() end)
        end
        table.clear(characterConnections)
        table.clear(connectedParts)
    end

    local function getPlayerFromPart(part)
        local node = part
        while node and node ~= workspace do
            if node:IsA("Model") then
                local player = Players:GetPlayerFromCharacter(node)
                if player and player ~= lp then return player end
            end
            node = node.Parent
        end
        return nil
    end

    local function rememberContact(hit)
        if not active or not hit then return end
        local player = getPlayerFromPart(hit)
        if player then recentContacts[player] = os.clock() end
    end

    local function connectTouchPart(part)
        if not active or not part or not part:IsA("BasePart") or connectedParts[part] then return end
        connectedParts[part] = true
        -- Эти соединения живут только до следующего CharacterAdded; cleanupFlingTrap
        -- отключает их напрямую, чтобы список ChildScript не разрастался при респавнах.
        table.insert(characterConnections, part.Touched:Connect(rememberContact))
    end

    local function setupTouchDetect(character)
        disconnectCharacterConnections()
        if not active or not character then return end
        for _, part in ipairs(character:GetDescendants()) do connectTouchPart(part) end
        table.insert(characterConnections, character.DescendantAdded:Connect(connectTouchPart))
    end

    local function getRecentAttacker(now)
        local newestPlayer, newestTime = nil, 0
        for player, touchedAt in pairs(recentContacts) do
            if player.Parent ~= Players or now - touchedAt > CONTACT_MEMORY then
                recentContacts[player] = nil
            elseif touchedAt > newestTime then
                newestPlayer, newestTime = player, touchedAt
            end
        end
        return newestPlayer
    end

    local function scanNearbyFlinger(root)
        local bestPlayer, bestScore = nil, -math.huge
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= lp then
                local character = player.Character
                local otherRoot = character and character:FindFirstChild("HumanoidRootPart")
                if otherRoot then
                    local offset = root.Position - otherRoot.Position
                    local distance = offset.Magnitude
                    if distance > 0.1 and distance <= ATTACKER_RADIUS then
                        local otherVelocity = otherRoot.AssemblyLinearVelocity
                        local relativeVelocity = otherVelocity - root.AssemblyLinearVelocity
                        local closingSpeed = relativeVelocity:Dot(offset.Unit)
                        local otherSpeed = otherVelocity.Magnitude
                        -- Не считаем человека, который просто быстро пробегает рядом:
                        -- он должен действительно быстро сближаться с локальным персонажем.
                        if otherSpeed >= 55 and closingSpeed >= 38 then
                            local score = closingSpeed + otherSpeed * 0.15 - distance * 1.1
                            if score > bestScore then
                                bestPlayer, bestScore = player, score
                            end
                        end
                    end
                end
            end
        end
        return bestPlayer
    end

    local function hasLegitimateMotion(character, humanoid)
        if _G.selfFlingActive == true then return true end
        if humanoid.Sit or humanoid.SeatPart then return true end
        local state = humanoid:GetState()
        if state == Enum.HumanoidStateType.Seated
            or state == Enum.HumanoidStateType.Swimming
            or state == Enum.HumanoidStateType.Climbing
            or state == Enum.HumanoidStateType.Flying then
            return true
        end
        for _, object in ipairs({lp, character, humanoid}) do
            if object then
                for _, attributeName in ipairs(legitimateAttributes) do
                    if object:GetAttribute(attributeName) == true then return true end
                end
            end
        end
        return false
    end

    local function getExpectedSpeed(humanoid)
        local expected = tonumber(humanoid.WalkSpeed) or 16
        local configured = tonumber(ExecutorEnv.SiriusExpectedWalkSpeed)
        if configured and configured > 0 then expected = math.max(expected, configured) end
        return math.clamp(expected, 12, 420)
    end

    local function zeroAssemblyMotion(root)
        if not root or not root.Parent then return end
        pcall(function()
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end)
    end

    local function restoreSafePosition(root, now)
        if not safeCFrame or now - lastSafeAt > SAFE_POSITION_AGE then return false end
        if (root.Position - safeCFrame.Position).Magnitude < SNAP_DISTANCE then return false end
        local ok = pcall(function() root.CFrame = safeCFrame end)
        return ok
    end

    local function protectFromFling(root, now, reason)
        if not active or not root or not root.Parent then return end
        -- Повторный импульс во время cooldown не игнорируется: cooldown ограничивает
        -- только уведомления, а не саму защиту.
        protectionUntil = math.max(protectionUntil, now + PROTECTION_TIME)
        local restored = restoreSafePosition(root, now)
        zeroAssemblyMotion(root)
        previousVelocity = Vector3.zero
        previousHorizontalVelocity = Vector3.zero
        table.clear(recentContacts)
        if now - lastNotifyAt >= NOTIFY_INTERVAL then
            lastNotifyAt = now
            local detail = restored and "Позиция восстановлена" or "Импульс остановлен"
            Notify("FlingTrap", detail .. (reason and (" · " .. reason) or ""), 1.5)
        end
    end

    local function onCharacterAdded(character)
        if not active then return end
        safeCFrame, lastSafeAt = nil, 0
        previousVelocity = Vector3.zero
        previousHorizontalVelocity = Vector3.zero
        protectionUntil = 0
        table.clear(recentContacts)
        schedule(0.25, function()
            if not active or lp.Character ~= character then return end
            local root = character:FindFirstChild("HumanoidRootPart")
            if root then
                previousVelocity = root.AssemblyLinearVelocity
                previousHorizontalVelocity = Vector3.new(previousVelocity.X, 0, previousVelocity.Z)
                if character:FindFirstChildOfClass("Humanoid")
                    and character:FindFirstChildOfClass("Humanoid").FloorMaterial ~= Enum.Material.Air then
                    safeCFrame, lastSafeAt = root.CFrame, os.clock()
                end
            end
            setupTouchDetect(character)
        end)
    end

    trackConnection(lp.CharacterRemoving:Connect(function()
        disconnectCharacterConnections()
        safeCFrame, lastSafeAt = nil, 0
        table.clear(recentContacts)
    end))
    trackConnection(lp.CharacterAdded:Connect(onCharacterAdded))
    if lp.Character then onCharacterAdded(lp.Character) end

    trackConnection(RunService.Heartbeat:Connect(function(dt)
        if not active then return end
        local character = lp.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not (root and humanoid and humanoid.Health > 0) then return end

        local now = os.clock()
        local velocity = root.AssemblyLinearVelocity
        local horizontalVelocity = Vector3.new(velocity.X, 0, velocity.Z)
        local speed = velocity.Magnitude
        local horizontalSpeed = horizontalVelocity.Magnitude
        local angularSpeed = root.AssemblyAngularVelocity.Magnitude
        local safeDt = math.clamp(tonumber(dt) or (1 / 60), 1 / 240, 0.1)
        local horizontalAcceleration = (horizontalVelocity - previousHorizontalVelocity).Magnitude / safeDt
        -- Убираем ожидаемое ускорение свободного падения, чтобы обычное падение
        -- не выглядело как импульс от флингера.
        local verticalAcceleration = math.abs((velocity.Y - previousVelocity.Y) / safeDt + workspace.Gravity)

        if now < protectionUntil then
            if speed > 8 or angularSpeed > 18 then
                restoreSafePosition(root, now)
                zeroAssemblyMotion(root)
            end
            previousVelocity = Vector3.zero
            previousHorizontalVelocity = Vector3.zero
            return
        end

        local recentAttacker = getRecentAttacker(now)
        if now - lastAttackerScan >= SCAN_INTERVAL then
            lastAttackerScan = now
            cachedNearbyAttacker = scanNearbyFlinger(root)
        end
        local attackerDetected = recentAttacker ~= nil or cachedNearbyAttacker ~= nil
        local expectedSpeed = getExpectedSpeed(humanoid)
        local overSpeedLimit = speed > math.max(58, expectedSpeed * 1.65 + 22)
        local contactSpeedLimit = math.max(48, expectedSpeed * 1.4 + 18)

        local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
        local normalStableMotion = grounded
            and math.abs(velocity.Y) < 18
            and horizontalAcceleration < 60
            and verticalAcceleration < 85
            and angularSpeed < 45
            and not attackerDetected
            and not hasLegitimateMotion(character, humanoid)
        if normalStableMotion and speed < math.max(90, expectedSpeed * 1.7 + 30) and root.Position.Y > -100 then
            safeCFrame, lastSafeAt = root.CFrame, now
        end

        if root.Position.Y < -150 and safeCFrame and now - lastSafeAt <= SAFE_POSITION_AGE then
            protectFromFling(root, now, "падение за карту")
            restoreSafePosition(root, now)
            zeroAssemblyMotion(root)
            previousVelocity = Vector3.zero
            previousHorizontalVelocity = Vector3.zero
            return
        end

        if not hasLegitimateMotion(character, humanoid) then
            local humanoidState = humanoid:GetState()
            local isNormalJumpLaunch = humanoid.Jump or humanoidState == Enum.HumanoidStateType.Jumping
            local contactImpulse = attackerDetected and (
                speed >= contactSpeedLimit
                or horizontalAcceleration >= 48
                or (verticalAcceleration >= 115 and not isNormalJumpLaunch)
                or angularSpeed >= 62
            )
            local suddenImpulse = overSpeedLimit and (
                horizontalAcceleration >= 88
                or (verticalAcceleration >= 150 and not isNormalJumpLaunch)
                or (angularSpeed >= 125 and horizontalSpeed >= 45)
            )
            local extremeImpulse = speed >= math.max(275, expectedSpeed * 2.25 + 65)
                or (angularSpeed >= 190 and horizontalSpeed >= 75)

            if contactImpulse or suddenImpulse or extremeImpulse then
                local reason = recentAttacker and "контакт с игроком"
                    or cachedNearbyAttacker and "быстрое сближение игрока"
                    or "резкий физический импульс"
                protectFromFling(root, now, reason)
                previousVelocity = Vector3.zero
                previousHorizontalVelocity = Vector3.zero
                return
            end
        end

        previousVelocity = velocity
        previousHorizontalVelocity = horizontalVelocity
    end))

    local function cleanupFlingTrap()
        if not active then return end
        active = false
        disconnectCharacterConnections()
        if _G.selfFlingStart == selfFlingStart and _G.selfFlingStop == selfFlingStop then
            _G.selfFlingActive = previousSelfFlingActive
            _G.selfFlingStart = previousSelfFlingStart
            _G.selfFlingStop = previousSelfFlingStop
        end
        if ExecutorEnv.SiriusFlingTrapCleanup == cleanupFlingTrap then
            ExecutorEnv.SiriusFlingTrapCleanup = nil
        end
        for i = #trackedConnections, 1, -1 do
            pcall(function() trackedConnections[i]:Disconnect() end)
        end
        for i = #trackedThreads, 1, -1 do pcall(task.cancel, trackedThreads[i]) end
        table.clear(trackedConnections)
        table.clear(trackedThreads)
    end

    ExecutorEnv.SiriusFlingTrapCleanup = cleanupFlingTrap
    if childContext then childContext:AddCleanup(cleanupFlingTrap) else OnUnload(cleanupFlingTrap) end
end
UI_TABS.Fling:Script("Touch Fling", function()
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local lp = Players.LocalPlayer
    local childContext = SiriusChild
    local hiddenfling = false
    local active = true
    local flingThread = nil
    local trackedConnections = {}
    local function trackConnection(connection)
        if childContext then childContext:TrackConnection(connection)
        else table.insert(trackedConnections, connection) end
        return connection
    end

    local ScreenGui = Instance.new("ScreenGui")
    local Frame = Instance.new("Frame")
    local Frame_2 = Instance.new("Frame")
    local TextLabel = Instance.new("TextLabel")
    local TextButton = Instance.new("TextButton")
    if childContext then childContext:TrackInstance(ScreenGui) end

    ScreenGui.Name = "SiriusTouchFlingGui"
    ScreenGui.Parent = lp:WaitForChild("PlayerGui")
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.ResetOnSpawn = false
    Frame.Parent = ScreenGui
    Frame.BackgroundColor3 = Color3.fromRGB(34, 34, 34)
    Frame.BorderColor3 = Color3.fromRGB(0, 0, 0)
    Frame.BorderSizePixel = 0
    Frame.Position = UDim2.new(0.388539821, 0, 0.427821517, 0)
    Frame.Size = UDim2.new(0, 158, 0, 110)
    Frame.Active = true
    Frame.Draggable = true
    Frame_2.Parent = Frame
    Frame_2.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    Frame_2.BorderColor3 = Color3.fromRGB(0, 0, 0)
    Frame_2.BorderSizePixel = 0
    Frame_2.Size = UDim2.new(0, 158, 0, 25)
    TextLabel.Parent = Frame_2
    TextLabel.BackgroundTransparency = 1
    TextLabel.BorderSizePixel = 0
    TextLabel.Position = UDim2.new(0.112792775, 0, -0.0151660154, 0)
    TextLabel.Size = UDim2.new(0, 121, 0, 26)
    TextLabel.Font = Enum.Font.Sarpanch
    TextLabel.Text = "Touch Fling"
    TextLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    TextLabel.TextSize = 25
    TextButton.Parent = Frame
    TextButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    TextButton.BorderColor3 = Color3.fromRGB(255, 255, 255)
    TextButton.BorderSizePixel = 0
    TextButton.Position = UDim2.new(0.113924049, 0, 0.418181807, 0)
    TextButton.Size = UDim2.new(0, 121, 0, 37)
    TextButton.Font = Enum.Font.SourceSansItalic
    TextButton.Text = "OFF"
    TextButton.TextColor3 = Color3.fromRGB(0, 0, 0)
    TextButton.TextSize = 20

    local function fling()
        local character, hrp, velocity, moveY = nil, nil, nil, 0.1
        while hiddenfling and active do
            RunService.Heartbeat:Wait()
            if not hiddenfling or not active then break end
            character = lp.Character
            hrp = character and character:FindFirstChild("HumanoidRootPart")
            if hrp then
                velocity = hrp.Velocity
                hrp.Velocity = velocity * 10000 + Vector3.new(0, 10000, 0)
                RunService.RenderStepped:Wait()
                if not active then break end
                hrp.Velocity = velocity
                RunService.Stepped:Wait()
                if not active then break end
                hrp.Velocity = velocity + Vector3.new(0, moveY, 0)
                moveY = -moveY
            end
        end
    end

    trackConnection(TextButton.MouseButton1Click:Connect(function()
        if not active then return end
        hiddenfling = not hiddenfling
        TextButton.Text = hiddenfling and "ON" or "OFF"
        if hiddenfling then
            if _G.selfFlingStart then pcall(_G.selfFlingStart) end
            flingThread = task.spawn(fling)
        else
            if _G.selfFlingStop then pcall(_G.selfFlingStop) end
        end
    end))

    local function cleanupTouchFling()
        if not active then return end
        active = false
        hiddenfling = false
        if _G.selfFlingStop then pcall(_G.selfFlingStop) end
        if flingThread then pcall(task.cancel, flingThread) flingThread = nil end
        for i = #trackedConnections, 1, -1 do pcall(function() trackedConnections[i]:Disconnect() end) end
        table.clear(trackedConnections)
        pcall(function() ScreenGui:Destroy() end)
    end
    if childContext then childContext:AddCleanup(cleanupTouchFling) else OnUnload(cleanupTouchFling) end
end)
UI_TABS.Fling:Section("Встроенное")
local flingTrapChild
local flingTrapToggle

local function setFlingTrapEnabled(enabled)
    if enabled then
        if flingTrapChild and not flingTrapChild.Stopped then return end
        Notify("FlingTrap", "Загрузка защиты...", 1.5, true)
        local child = CreateChildScript("FlingTrap")
        flingTrapChild = child
        child:Spawn(function()
            local ok, result = pcall(wrapEnv(runFlingTrap, child))
            if not ok then
                local message = tostring(result)
                task.defer(function()
                    if not child.Stopped then CleanupChild(child) end
                    if flingTrapChild == child then
                        flingTrapChild = nil
                        if flingTrapToggle and flingTrapToggle:Get() then
                            flingTrapToggle:Set(false, true)
                        end
                    end
                    Notify("Ошибка FlingTrap", message:sub(1, 160), 5, true)
                end)
                return
            end
            if type(result) == "function" then
                child:AddCleanup(result)
            elseif type(result) == "table" then
                if type(result.Cleanup) == "function" then
                    child:AddCleanup(function() result:Cleanup() end)
                end
                if type(result.Destroy) == "function" then
                    child:AddCleanup(function() result:Destroy() end)
                end
            end
            if flingTrapChild == child and not child.Stopped then
                Notify("FlingTrap включён", "Защита отслеживает подозрительные физические импульсы.", 3, true)
            end
        end)
    else
        local child = flingTrapChild
        flingTrapChild = nil
        if child then CleanupChild(child) end
        Notify("FlingTrap", "Защита выключена", 2)
    end
end

flingTrapToggle = UI_TABS.Fling:Toggle(
    "FlingTrap · защита от флинга",
    false,
    setFlingTrapEnabled
)

OnUnload(function()
    local child = flingTrapChild
    flingTrapChild = nil
    if child then CleanupChild(child) end
end)
local flingModuleActive = true
local previousSkidFlingOne = ExecutorEnv.SiriusSkidFlingOne
local previousFlingOldPos = ExecutorEnv.OldPos
UI_TABS.Fling:Button("Fling All", function()
    local function SkidFling(TargetPlayer)
        local Character = LocalPlayer.Character
        local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
        local RootPart = Humanoid and Humanoid.RootPart
        local TCharacter = TargetPlayer.Character
        if not (TCharacter and Character and Humanoid and RootPart) then return end
        local THumanoid = TCharacter:FindFirstChildOfClass("Humanoid")
        local TRootPart = THumanoid and THumanoid.RootPart
        local THead = TCharacter:FindFirstChild("Head")
        if not (TRootPart or THead) then return end

        if RootPart.Velocity.Magnitude < 50 then ExecutorEnv.OldPos = RootPart.CFrame end

        local function FPos(BasePart, Pos, Ang)
            RootPart.CFrame = CFrame.new(BasePart.Position) * Pos * Ang
            Character:SetPrimaryPartCFrame(CFrame.new(BasePart.Position) * Pos * Ang)
            RootPart.Velocity = Vector3.new(9e7, 9e7 * 10, 9e7)
            RootPart.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
        end
        local function SFBasePart(BasePart)
            local Time, Angle = tick(), 0
            repeat
                if RootPart and THumanoid then
                    Angle += 100
                    FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                    task.wait()
                else break end
            until not flingModuleActive or BasePart.Velocity.Magnitude > 500 or BasePart.Parent ~= TargetPlayer.Character or Humanoid.Health <= 0 or tick() > Time + 2
        end

        local oldDestroyHeight = workspace.FallenPartsDestroyHeight
        workspace.FallenPartsDestroyHeight = 0 / 0
        local BV = Instance.new("BodyVelocity")
        BV.Velocity = Vector3.new(9e8, 9e8, 9e8)
        BV.MaxForce = Vector3.new(1 / 0, 1 / 0, 1 / 0)
        BV.Parent = RootPart
        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
        if TRootPart then SFBasePart(TRootPart) elseif THead then SFBasePart(THead) end
        BV:Destroy()
        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
        Camera.CameraSubject = Humanoid
        -- Возврат на место (раньше персонаж оставался в точке финиша)
        pcall(function()
            RootPart.Velocity, RootPart.RotVelocity = Vector3.zero, Vector3.zero
            if ExecutorEnv.OldPos then RootPart.CFrame = ExecutorEnv.OldPos end
        end)
        workspace.FallenPartsDestroyHeight = oldDestroyHeight
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if not flingModuleActive then break end
        if p ~= LocalPlayer then pcall(SkidFling, p) end
    end
end)

local loopFlingCfg = { active = false, thread = nil }

local function SkidFlingOne(TargetPlayer)
    local Character = LocalPlayer.Character
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    local RootPart = Humanoid and Humanoid.RootPart
    local TCharacter = TargetPlayer.Character
    if not (TCharacter and Character and Humanoid and RootPart) then return end
    local THumanoid = TCharacter:FindFirstChildOfClass("Humanoid")
    local TRootPart = THumanoid and THumanoid.RootPart
    local THead = TCharacter:FindFirstChild("Head")
    if not (TRootPart or THead) then return end

    if RootPart.Velocity.Magnitude < 50 then ExecutorEnv.OldPos = RootPart.CFrame end

    local function FPos(BasePart, Pos, Ang)
        RootPart.CFrame = CFrame.new(BasePart.Position) * Pos * Ang
        Character:SetPrimaryPartCFrame(CFrame.new(BasePart.Position) * Pos * Ang)
        RootPart.Velocity = Vector3.new(9e7, 9e7 * 10, 9e7)
        RootPart.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
    end
    local function SFBasePart(BasePart)
        local Time, Angle = tick(), 0
        repeat
            if RootPart and THumanoid then
                Angle += 100
                FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                task.wait()
            else break end
        until not flingModuleActive or BasePart.Velocity.Magnitude > 500 or BasePart.Parent ~= TargetPlayer.Character or Humanoid.Health <= 0 or tick() > Time + 2
    end

    local oldDestroyHeight = workspace.FallenPartsDestroyHeight
    workspace.FallenPartsDestroyHeight = 0 / 0
    -- Создаём BV и сразу сохраняем ссылку для безопасного удаления
    local BV = Instance.new("BodyVelocity")
    BV.Velocity = Vector3.new(9e8, 9e8, 9e8)
    BV.MaxForce = Vector3.new(1/0, 1/0, 1/0)
    BV.Parent = RootPart
    local hum = Character:FindFirstChildOfClass("Humanoid")
    if hum then hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false) end
    local ok, err = pcall(function()
        if TRootPart then SFBasePart(TRootPart) elseif THead then SFBasePart(THead) end
    end)
    -- Гарантированно чистим BV даже если флинг прервали
    pcall(function() BV:Destroy() end)
    if hum then hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true) end
    Camera.CameraSubject = hum
    -- Сбрасываем скорость и возвращаем позицию
    pcall(function()
        RootPart.Velocity = Vector3.zero
        RootPart.RotVelocity = Vector3.zero
        if ExecutorEnv.OldPos then RootPart.CFrame = ExecutorEnv.OldPos end
    end)
    workspace.FallenPartsDestroyHeight = oldDestroyHeight
end
ExecutorEnv.SiriusSkidFlingOne = SkidFlingOne

UI_TABS.Fling:Toggle("Loop Fling All", false, function(on)
    if on and loopFlingCfg.thread then
        Notify("Fling", "Предыдущий цикл ещё завершает очистку", 2)
        return
    end
    loopFlingCfg.active = on
    if not on then
        -- Сообщаем FlingTrap что закончили
        if _G.selfFlingStop then _G.selfFlingStop() end
        -- Сбрасываем скорость на случай если вылетели в момент флинга
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.Velocity = Vector3.zero
            hrp.RotVelocity = Vector3.zero
        end
        return
    end
    -- Сообщаем FlingTrap что мы флингаем сами
    if _G.selfFlingStart then _G.selfFlingStart() end
    loopFlingCfg.thread = task.spawn(function()
        while loopFlingCfg.active and flingModuleActive do
            for _, p in ipairs(Players:GetPlayers()) do
                if not loopFlingCfg.active then break end
                if p ~= LocalPlayer and p.Character
                    and p.Character:FindFirstChildOfClass("Humanoid")
                    and p.Character:FindFirstChildOfClass("Humanoid").Health > 0 then
                    pcall(SkidFlingOne, p)
                end
            end
            task.wait(0.1)
        end
        -- Финальный сброс скорости когда цикл завершился
        if _G.selfFlingStop then _G.selfFlingStop() end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.Velocity = Vector3.zero
            hrp.RotVelocity = Vector3.zero
            if ExecutorEnv.OldPos then hrp.CFrame = ExecutorEnv.OldPos end
        end
        loopFlingCfg.thread = nil
    end)
    Notify("Fling", "Loop Fling All запущен", 2)
end)
OnUnload(function()
    flingModuleActive = false
    loopFlingCfg.active = false
    -- Не отменяем coroutine принудительно: даём SFBasePart выйти и выполнить
    -- сброс скорости/позиции и восстановление FallenPartsDestroyHeight.
    if ExecutorEnv.SiriusSkidFlingOne == SkidFlingOne then
        ExecutorEnv.SiriusSkidFlingOne = previousSkidFlingOne
    end
    task.delay(0.35, function()
        ExecutorEnv.OldPos = previousFlingOldPos
    end)
end)

end)()
-- ==================== COMBAT MODULE ====================
;(function()
UI_TABS.Combat:Section("Aimbot")
aimbot = {Conns = {}, FOV = 150, Smooth = 0.35, TeamCheck = true, WallCheck = false, Circle = nil, Pred = 0}
local aiming = false
local aimbotInputHeld = {Q = false, Mouse2 = false}
local function refreshAimbotInput()
    aiming = aimbotInputHeld.Q or aimbotInputHeld.Mouse2
end
local function aimbotVisibleCheck(part)
    local cam = workspace.CurrentCamera
    if not cam or not part or not part.Parent then return false end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {GetChar(), cam}
    local origin = cam.CFrame.Position
    local direction = part.Position - origin
    local result = workspace:Raycast(origin, direction, params)
    return result == nil or result.Instance:IsDescendantOf(part.Parent)
end
local function StopAimbot()
    for _, c in ipairs(aimbot.Conns) do pcall(function() c:Disconnect() end) end
    aimbot.Conns = {}
    aimbotInputHeld.Q = false
    aimbotInputHeld.Mouse2 = false
    aiming = false
    if aimbot.Circle then pcall(function() aimbot.Circle:Remove() end) aimbot.Circle = nil end
end
OnUnload(StopAimbot)

UI_TABS.Combat:Toggle("Aimbot (удерживать Q / ПКМ)", false, function(on)
    StopAimbot()
    if not on then return end
    if type(Drawing) == "table" and type(Drawing.new) == "function" then
        local drawingOk, circle = pcall(Drawing.new, "Circle")
        if drawingOk and circle then
            aimbot.Circle = circle
            pcall(function()
                circle.Radius = aimbot.FOV
                circle.Color = Color3.fromRGB(255, 255, 0)
                circle.Thickness = 1
                circle.Transparency = 0.6
                circle.Visible = true
            end)
        else
            warn("[SiriusLoader Drawing] FOV circle unavailable: " .. tostring(circle))
        end
    end
    local function getClosest()
        local cam = workspace.CurrentCamera
        local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
        local closest, shortest = nil, math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("Head") then
                if not (aimbot.TeamCheck and p.Team ~= nil and p.Team == LocalPlayer.Team) then
                    local hum = p.Character:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 then
                        local head = p.Character.Head
                        local sp, onScreen = cam:WorldToViewportPoint(head.Position)
                        if onScreen then
                            local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if d <= aimbot.FOV and d < shortest
                                and (not aimbot.WallCheck or aimbotVisibleCheck(head)) then
                                shortest, closest = d, head
                            end
                        end
                    end
                end
            end
        end
        return closest
    end
    table.insert(aimbot.Conns, UIS.InputBegan:Connect(function(i, gpe)
        if gpe then return end
        if i.KeyCode == Enum.KeyCode.Q then
            aimbotInputHeld.Q = true
        elseif i.UserInputType == Enum.UserInputType.MouseButton2 then
            aimbotInputHeld.Mouse2 = true
        end
        refreshAimbotInput()
    end))
    table.insert(aimbot.Conns, UIS.InputEnded:Connect(function(i)
        if i.KeyCode == Enum.KeyCode.Q then
            aimbotInputHeld.Q = false
        elseif i.UserInputType == Enum.UserInputType.MouseButton2 then
            aimbotInputHeld.Mouse2 = false
        end
        refreshAimbotInput()
    end))
    table.insert(aimbot.Conns, UIS.WindowFocusReleased:Connect(function()
        aimbotInputHeld.Q = false
        aimbotInputHeld.Mouse2 = false
        refreshAimbotInput()
    end))
    table.insert(aimbot.Conns, RunService.RenderStepped:Connect(function()
        local cam = workspace.CurrentCamera
        if aimbot.Circle then
            aimbot.Circle.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
            aimbot.Circle.Radius = aimbot.FOV
        end
        if aiming then
            local t = getClosest()
            if t then
                local goal = CFrame.new(cam.CFrame.Position, t.Position + t.AssemblyLinearVelocity * aimbot.Pred)
                cam.CFrame = cam.CFrame:Lerp(goal, 1 - aimbot.Smooth)
            end
        end
    end))
end, true)
UI_TABS.Combat:Slider("FOV радиус", 50, 500, 150, function(v) aimbot.FOV = v end)
UI_TABS.Combat:Slider("Плавность наводки", 0, 0.95, 0.35, function(v) aimbot.Smooth = v end, 2)
UI_TABS.Combat:Slider("Упреждение движения цели", 0, 0.4, 0, function(v) aimbot.Pred = v end, 2)
UI_TABS.Combat:Toggle("Игнорировать свою команду", true, function(v) aimbot.TeamCheck = v end, true)
UI_TABS.Combat:Toggle("Wall Check (только видимые цели)", false, function(v) aimbot.WallCheck = v end, true)

local trigConn
local trig = {
    delay = 0.05,
    burstGap = 0,
    hitbox = 3.5,
    mode = "ray",
    enabled = false,
    generation = 0,
    pending = false,
    models = {},
    addedConn = nil,
}

-- Возвращает модель персонажа/NPC и живой Humanoid для любой детали внутри модели.
local function getHumanoidModel(inst)
    local current = inst
    while current and current ~= workspace do
        if current:IsA("Model") then
            local hum = current:FindFirstChildOfClass("Humanoid")
            if hum then return hum, current end
        end
        current = current.Parent
    end
    return nil, nil
end

local function isEnemy(char)
    if not char or char == LocalPlayer.Character then return false end
    if not (aimbot and aimbot.TeamCheck) then return true end
    local player = Players:GetPlayerFromCharacter(char)
    if not player then return true end -- NPC остаются допустимыми целями
    return player.Team == nil or player.Team ~= LocalPlayer.Team
end

local function registerTriggerModel(inst)
    if not inst then return end
    local hum, model = getHumanoidModel(inst)
    if hum and model and model ~= LocalPlayer.Character then
        trig.models[model] = hum
    end
end

local function refreshTriggerModels()
    table.clear(trig.models)
    for _, inst in ipairs(workspace:GetDescendants()) do
        if inst:IsA("Humanoid") then
            registerTriggerModel(inst)
        end
    end
end

local function hasClearLine(cam, myChar, targetModel, part)
    local origin = cam.CFrame.Position
    local direction = part.Position - origin
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {myChar}
    local result = workspace:Raycast(origin, direction, params)
    return result ~= nil and result.Instance:IsDescendantOf(targetModel)
end

-- Режим Raycast: срабатывает на игроках и NPC, включая детали аксессуаров.
local function trigRaycast(cam, myChar)
    local origin = cam.CFrame.Position
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {myChar}
    local result = workspace:Raycast(origin, cam.CFrame.LookVector * 1500, params)
    if not result then return false end

    local hum, model = getHumanoidModel(result.Instance)
    return hum ~= nil and hum.Health > 0 and isEnemy(model)
end

-- Режим Sphere: проверяет закешированные модели с Humanoid, включая NPC.
local function trigSphere(cam, myChar)
    local origin = cam.CFrame.Position
    local look = cam.CFrame.LookVector

    for model, cachedHum in pairs(trig.models) do
        if not model.Parent or not model:IsDescendantOf(workspace) then
            trig.models[model] = nil
            continue
        end
        local hum = model:FindFirstChildOfClass("Humanoid") or cachedHum
        if not hum or hum.Health <= 0 or not isEnemy(model) then continue end

        local checked = {}
        for _, partName in ipairs({"Head", "HumanoidRootPart", "UpperTorso", "Torso"}) do
            local part = model:FindFirstChild(partName)
            if part and part:IsA("BasePart") and not checked[part] then
                checked[part] = true
                local toTarget = part.Position - origin
                local dist = toTarget.Magnitude
                if dist > 0 and dist <= 1500 then
                    local dot = look:Dot(toTarget.Unit)
                    local threshold = math.clamp(trig.hitbox / dist, 0, 1)
                    if dot >= (1 - threshold) and hasClearLine(cam, myChar, model, part) then
                        return true
                    end
                end
            end
        end

        -- Для нестандартных NPC-моделей без стандартных имён частей.
        if not next(checked) then
            local part = model.PrimaryPart
            if part then
                local toTarget = part.Position - origin
                local dist = toTarget.Magnitude
                if dist > 0 and dist <= 1500 then
                    local dot = look:Dot(toTarget.Unit)
                    local threshold = math.clamp(trig.hitbox / dist, 0, 1)
                    if dot >= (1 - threshold) and hasClearLine(cam, myChar, model, part) then
                        return true
                    end
                end
            end
        end
    end
    return false
end

local function triggerTargetUnderCrosshair()
    local cam = workspace.CurrentCamera
    local myChar = LocalPlayer.Character
    if not cam or not myChar then return false end
    if trig.mode == "sphere" then
        return trigSphere(cam, myChar)
    end
    return trigRaycast(cam, myChar)
end

local function StopTriggerbot()
    trig.enabled = false
    trig.generation += 1 -- инвалидирует все отложенные выстрелы
    trig.pending = false
    if trigConn then
        trigConn:Disconnect()
        trigConn = nil
    end
    if trig.addedConn then
        trig.addedConn:Disconnect()
        trig.addedConn = nil
    end
    table.clear(trig.models)
end

UI_TABS.Combat:Section("Triggerbot")
UI_TABS.Combat:Toggle("Triggerbot", false, function(on)
    StopTriggerbot()
    if not on then return end

    trig.enabled = true
    trig.generation += 1
    local generation = trig.generation

    -- Первичное заполнение кэша NPC/игроков выполняется один раз при включении.
    refreshTriggerModels()
    trig.addedConn = workspace.DescendantAdded:Connect(function(inst)
        if inst:IsA("Humanoid") or inst:IsA("Model") then
            registerTriggerModel(inst)
        end
    end)

    local nextFire = 0
    trigConn = RunService.Heartbeat:Connect(function()
        if not trig.enabled or generation ~= trig.generation or trig.pending then return end
        local now = os.clock()
        if now < nextFire or not triggerTargetUnderCrosshair() then return end

        if trig.delay > 0 then
            trig.pending = true
            task.delay(trig.delay, function()
                if generation ~= trig.generation or not trig.enabled then return end
                trig.pending = false
                -- Повторная проверка verhindert выстрел по уже исчезнувшей/закрытой цели.
                if triggerTargetUnderCrosshair() then
                    ClickOnce()
                    nextFire = os.clock() + trig.burstGap
                end
            end)
        else
            ClickOnce()
            nextFire = now + trig.burstGap
        end
    end)
end)

UI_TABS.Combat:Toggle("TB · Режим: Сфера (вкл) / Рейкаст (выкл)", false, function(v)
    trig.mode = v and "sphere" or "ray"
end, true)
UI_TABS.Combat:Slider("TB · Задержка перед выстрелом (сек)", 0, 30, 5, function(v)
    trig.delay = v / 100
end, 2)
UI_TABS.Combat:Slider("TB · Пауза между выстрелами (сек)", 0, 50, 0, function(v)
    trig.burstGap = v / 100
end, 2)
UI_TABS.Combat:Slider("TB · Hitbox-порог (studs)", 1, 20, 4, function(v)
    trig.hitbox = v
end)

OnUnload(StopTriggerbot)

local spinSpeed, spinConn = 20, nil
UI_TABS.Combat:Toggle("Spinbot", false, function(on)
    if spinConn then spinConn:Disconnect() spinConn = nil end
    if not on then return end
    spinConn = RunService.Heartbeat:Connect(function()
        local root = GetRoot()
        if root then root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(spinSpeed), 0) end
    end)
end)
UI_TABS.Combat:Slider("Скорость вращения", 1, 100, 20, function(v) spinSpeed = v end)
OnUnload(function() if spinConn then spinConn:Disconnect() end end)

UI_TABS.Combat:Section("Ближний бой")

local ka = {on = false, range = 15, rate = 0.1, face = true, team = true}
UI_TABS.Combat:Toggle("Kill Aura (авто-удар инструментом)", false, function(on)
    ka.on = on
    if not on then return end
    task.spawn(function()
        while ka.on do
            local c, root = GetChar(), GetRoot()
            local tool = c and c:FindFirstChildOfClass("Tool")
            if tool and root then
                local target = nearestEnemy(ka.range, ka.team)
                if target then
                    local tr = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                    if tr then
                        if ka.face then
                            root.CFrame = CFrame.lookAt(root.Position, Vector3.new(tr.Position.X, root.Position.Y, tr.Position.Z))
                        end
                        tool:Activate()
                    end
                end
            end
            task.wait(ka.rate)
        end
    end)
end)
OnUnload(function() ka.on = false end)
UI_TABS.Combat:Slider("Радиус Kill Aura", 5, 60, 15, function(v) ka.range = v end)
UI_TABS.Combat:Slider("Задержка между ударами (сек)", 0.03, 1, 0.1, function(v) ka.rate = v end, 2)
UI_TABS.Combat:Toggle("Kill Aura: поворачиваться к цели", true, function(v) ka.face = v end, true)
UI_TABS.Combat:Toggle("Kill Aura: игнорировать свою команду", true, function(v) ka.team = v end, true)

local reach = {on = false, size = 12, saved = {}}
local function RestoreReach()
    for handle, d in pairs(reach.saved) do
        if handle and handle.Parent then handle.Size, handle.Massless, handle.CanCollide = d.Size, d.Massless, d.CanCollide end
    end
    reach.saved = {}
end
UI_TABS.Combat:Toggle("Reach (увеличить хитбокс оружия)", false, function(on)
    reach.on = on
    if not on then RestoreReach() return end
    task.spawn(function()
        while reach.on do
            local c = GetChar()
            local tool = c and c:FindFirstChildOfClass("Tool")
            local handle = tool and tool:FindFirstChild("Handle")
            if handle then
                if not reach.saved[handle] then
                    reach.saved[handle] = {Size = handle.Size, Massless = handle.Massless, CanCollide = handle.CanCollide}
                end
                handle.Size = Vector3.new(reach.size, reach.size, reach.size)
                handle.Massless = true
                handle.CanCollide = false
            end
            task.wait(0.2)
        end
    end)
end)
OnUnload(function() reach.on = false RestoreReach() end)
UI_TABS.Combat:Slider("Размер Reach", 3, 40, 12, function(v) reach.size = v end)

UI_TABS.Combat:Section("Защита")
local akConn
UI_TABS.Combat:Toggle("Анти-отбрасывание", false, function(on)
    if akConn then akConn:Disconnect() akConn = nil end
    if not on then return end
    akConn = RunService.Heartbeat:Connect(function()
        local h, r = GetHum(), GetRoot()
        if not (h and r) or h.PlatformStand then return end
        local v = r.AssemblyLinearVelocity
        local horiz = Vector3.new(v.X, 0, v.Z)
        if horiz.Magnitude > math.max(100, h.WalkSpeed * 3) then
            r.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
        end
    end)
end)
OnUnload(function() if akConn then akConn:Disconnect() end end)

UI_TABS.Combat:Section("Информация")
local thud = {frame = nil, on = false, healthTween = nil, lastUserId = nil}
local function StopTHUD()
    thud.on = false
    if thud.healthTween then pcall(function() thud.healthTween:Cancel() end) thud.healthTween = nil end
    if thud.frame then thud.frame:Destroy() thud.frame = nil end
    thud.lastUserId = nil
end
UI_TABS.Combat:Toggle("Target HUD (ближайший игрок)", false, function(on)
    StopTHUD()
    if not on then return end
    thud.on = true
    local f = New("Frame", {
        Name = "SiriusTargetHUD", BackgroundColor3 = Theme.Top, BackgroundTransparency = 0.04,
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68),
        Size = UDim2.new(0, isMobile and 286 or 326, 0, 78), ZIndex = 70,
        ClipsDescendants = true,
    }, ScreenGui)
    Round(f, 13)
    New("UIStroke", {Color = Theme.Accent, Transparency = 0.48, Thickness = 1.15}, f)
    New("UIGradient", {
        Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Theme.Top), ColorSequenceKeypoint.new(1, Theme.Element)}),
        Rotation = 12,
    }, f)
    local avatar = New("ImageLabel", {
        Name = "TargetAvatar", BackgroundColor3 = Theme.Element,
        Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(54, 54),
        Image = "", ScaleType = Enum.ScaleType.Crop, ZIndex = 72,
    }, f)
    Round(avatar, 10)
    local avatarFallback = New("TextLabel", {
        BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
        Text = "?", Font = Enum.Font.GothamBlack, TextSize = 22,
        TextColor3 = Theme.SubText, ZIndex = 71,
    }, avatar)
    local title = New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.new(0, 74, 0, 8),
        Size = UDim2.new(1, -146, 0, 22), Font = Enum.Font.GothamBold,
        Text = "ПОБЛИЗОСТИ НЕТ ИГРОКОВ", TextColor3 = Theme.Text, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 72,
    }, f)
    local sub = New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.new(0, 74, 0, 30),
        Size = UDim2.new(1, -88, 0, 16), Font = Enum.Font.Gotham,
        Text = "Ожидание цели", TextColor3 = Theme.SubText, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 72,
    }, f)
    local hpText = New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.new(0, 74, 0, 49),
        Size = UDim2.new(1, -88, 0, 13), Font = Enum.Font.GothamMedium,
        Text = "HP —", TextColor3 = Theme.SubText, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 72,
    }, f)
    local bar = New("Frame", {
        BackgroundColor3 = Theme.ElementHover, BackgroundTransparency = 0.12,
        Position = UDim2.new(0, 74, 1, -9), Size = UDim2.new(1, -88, 0, 4),
        BorderSizePixel = 0, ZIndex = 72,
    }, f)
    Round(bar, 3)
    local fill = New("Frame", {BackgroundColor3 = Color3.fromRGB(92, 205, 135), Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0, ZIndex = 73}, bar)
    Round(fill, 3)
    local close = New("TextButton", {
        BackgroundTransparency = 1, Position = UDim2.new(1, -27, 0, 5),
        Size = UDim2.fromOffset(20, 20), Text = "×", TextColor3 = Theme.SubText,
        Font = Enum.Font.GothamBold, TextSize = 16, ZIndex = 74,
    }, f)
    close.MouseButton1Click:Connect(function()
        local widget = WidgetRegistry["Combat/Target HUD (ближайший игрок)"]
        if widget and widget.Set then widget:Set(false) else StopTHUD() end
    end)
    thud.frame = f
    task.spawn(function()
        local lastTarget = nil
        while thud.on and thud.frame == f and f.Parent do
            local target, dist, hum = nearestEnemy(math.huge, false)
            if target and hum and hum.Health > 0 then
                title.Text = target.DisplayName ~= target.Name and target.DisplayName or target.Name
                sub.Text = "@" .. target.Name .. "  ·  " .. tostring(math.floor(dist + 0.5)) .. " studs"
                hpText.Text = string.format("%.0f / %.0f HP", hum.Health, hum.MaxHealth)
                local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                if thud.healthTween then pcall(function() thud.healthTween:Cancel() end) end
                thud.healthTween = Tween(fill, 0.22, {
                    Size = UDim2.new(ratio, 0, 1, 0),
                    BackgroundColor3 = Color3.fromHSV(0.34 * ratio, 0.76, 0.92),
                }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                if thud.lastUserId ~= target.UserId then
                    thud.lastUserId = target.UserId
                    avatar.Image = ""
                    avatarFallback.Visible = true
                    task.spawn(function()
                        local ok, image = pcall(function()
                            return Players:GetUserThumbnailAsync(target.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
                        end)
                        if ok and thud.on and thud.frame == f and thud.lastUserId == target.UserId then
                            avatar.Image = image
                            avatarFallback.Visible = false
                        end
                    end)
                end
            else
                title.Text = "ПОБЛИЗОСТИ НЕТ ИГРОКОВ"
                sub.Text = "Игроки могут находиться далеко"
                hpText.Text = "Ожидание цели"
                avatar.Image = ""
                avatarFallback.Visible = true
                thud.lastUserId = nil
                if thud.healthTween then pcall(function() thud.healthTween:Cancel() end) end
                thud.healthTween = Tween(fill, 0.18, {Size = UDim2.new(0, 0, 1, 0)}, Enum.EasingStyle.Quad)
            end
            task.wait(0.18)
        end
    end)
end)
OnUnload(StopTHUD)

UI_TABS.Combat:Section("Авто-кликер")
local clicker = {on = false, cps = 10, gen = 0}
UI_TABS.Combat:Toggle("Авто-кликер (Tool / клик)", false, function(on)
    clicker.on = on
    clicker.gen += 1
    if not on then return end
    local myGen = clicker.gen
    task.spawn(function()
        while clicker.on and clicker.gen == myGen do
            -- Не отправляем клики, пока открыто меню SiriusLoader:
            -- иначе VirtualUser/mouse1click нажимает элементы самого интерфейса.
            local menuOpen = ScreenGui and ScreenGui.Enabled
                and MainFrame and MainFrame.Visible
            if not menuOpen and not UIS:GetFocusedTextBox() then
                ClickOnce()
            end
            task.wait(math.max(1 / clicker.cps, 0.05))
        end
    end)
end)
OnUnload(function() clicker.on = false end)
UI_TABS.Combat:Slider("Кликов в секунду", 1, 20, 10, function(v) clicker.cps = v end)


UI_TABS.Combat:Section("Позиционирование")
UI_TABS.Combat:Slider("Макс. дистанция поиска за спину (studs)", 50, 10000, Config.JumpBehindMaxDistance, function(v)
    Config.JumpBehindMaxDistance = math.floor(v + 0.5)
    SaveConfig()
end, 0)
UI_TABS.Combat:Button("Прыгнуть за спину к ближайшему", function()
    local target, dist = nearestEnemy(Config.JumpBehindMaxDistance, false)
    local r = GetRoot()
    local tr = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not (r and tr) then
        local alive = 0
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                local th = plr.Character:FindFirstChildOfClass("Humanoid")
                local root = plr.Character:FindFirstChild("HumanoidRootPart")
                if th and th.Health > 0 and root then alive += 1 end
            end
        end
        Notify("Прыжок за спину", alive > 0 and ("Игроки есть (" .. alive .. "), но ближайший дальше " .. tostring(Config.JumpBehindMaxDistance) .. " studs") or "Нет доступных персонажей", 3, true)
        return
    end
    r.CFrame = tr.CFrame * CFrame.new(0, 0, 3.5) * CFrame.Angles(0, math.pi, 0)
    Notify("Combat", string.format("Перемещение к %s · %.0f studs", target.Name, dist), 1.7)
end)

UI_TABS.Combat:Button("Встать над ближайшим (угол атаки)", function()
    local target, _, _ = nearestEnemy(100, false)
    local r = GetRoot()
    local tr = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not (r and tr) then error("никого рядом нет", 0) end
    r.CFrame = CFrame.new(tr.Position + Vector3.new(0, 10, 0))
    Notify("Combat", "Позиция сверху", 1.5)
end)

UI_TABS.Combat:Section("Индикация урона")
local showDmgConn, dmgConns = nil, {}
UI_TABS.Combat:Toggle("Показывать урон над головами", false, function(on)
    for _, c in ipairs(dmgConns) do pcall(function() c:Disconnect() end) end
    dmgConns = {}
    if not on then return end

    local function hookHP(char)
        local h = char and char:FindFirstChildOfClass("Humanoid")
        if not h then return end
        local last = h.Health
        local c = h:GetPropertyChangedSignal("Health"):Connect(function()
            local cur = h.Health
            local diff = last - cur
            last = cur
            if diff <= 0 then return end
            local head = char:FindFirstChild("Head")
            if not head then return end
            local bb = New("BillboardGui", {Size = UDim2.new(0,60,0,24), StudsOffset = Vector3.new(math.random(-2,2),4+math.random(0,3),0), AlwaysOnTop = true}, head)
            local lbl = New("TextLabel", {BackgroundTransparency=1, Size=UDim2.new(1,0,1,0), Font=Enum.Font.GothamBlack, TextSize=13, TextColor3=Color3.fromRGB(255,60,60), Text="-"..math.floor(diff), TextStrokeTransparency=0.3}, bb)
            task.delay(0.8, function() Tween(lbl,0.4,{TextTransparency=1}) task.wait(0.4) if bb.Parent then bb:Destroy() end end)
        end)
        table.insert(dmgConns, c)
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player.Character then hookHP(player.Character) end
        table.insert(dmgConns, player.CharacterAdded:Connect(hookHP))
    end
    table.insert(dmgConns, Players.PlayerAdded:Connect(function(player)
        table.insert(dmgConns, player.CharacterAdded:Connect(hookHP))
        if player.Character then hookHP(player.Character) end
    end))
end)
OnUnload(function() for _, c in ipairs(dmgConns) do pcall(function() c:Disconnect() end) end end)



end)()
-- ==================== RAGE MODULE ====================
;(function()
local function camYaw()
    local look = workspace.CurrentCamera.CFrame.LookVector
    return math.atan2(-look.X, -look.Z)
end

UI_TABS.Rage:Section("Bunnyhop")
-- В Roblox зажатый Space и так прыгает без остановки, поэтому главное здесь — разгон скорости.
local bh = {progressive = true, step = 4, limit = 70, fixed = 32, base = 16, grace = 0.15,
    strafe = true, forceJump = false, cur = 16, conn = nil, respawnConn = (nil :: RBXScriptConnection?)}
local bhLabel = UI_TABS.Rage:Label("Скорость: 16 / 70")
local function bhRefreshLabel()
    bhLabel.Text = ("Скорость: %d / %d"):format(math.floor(bh.cur + 0.5), bh.progressive and bh.limit or bh.fixed)
end
UI_TABS.Rage:Toggle("Bunnyhop (держи Space)", false, function(on)
    if bh.conn then bh.conn:Disconnect() bh.conn = nil end
    if bh.respawnConn then bh.respawnConn:Disconnect() bh.respawnConn = nil end
    bh.cur = bh.base
    bhRefreshLabel()
    if not on then return end

    local h0 = GetHum()
    if not h0 then
        Notify("Bunnyhop", "Персонаж ещё не загружен", 2)
        return
    end

    local lastHumanoid = h0
    local wasAirborne = false
    local jumpCredited = false
    local groundedTime = 0
    local uiTimer = 0

    local respawnConn = LocalPlayer.CharacterAdded:Connect(function()
        wasAirborne = false
        jumpCredited = false
        groundedTime = 0
        bh.cur = bh.base
        bhRefreshLabel()
    end)

    bh.conn = RunService.Heartbeat:Connect(function(dt)
        local h, r = GetHum(), GetRoot()
        if not (h and r) or h.Health <= 0 then return end

        if h ~= lastHumanoid then
            lastHumanoid = h
            wasAirborne = false
            jumpCredited = false
            groundedTime = 0
            bh.cur = bh.base
        end

        local holding = (UIS:IsKeyDown(Enum.KeyCode.Space) and not UIS:GetFocusedTextBox()) or h.Jump
        local state = h:GetState()
        local airborne = state == Enum.HumanoidStateType.Jumping
            or state == Enum.HumanoidStateType.Freefall
            or state == Enum.HumanoidStateType.FallingDown

        if airborne then
            groundedTime = 0
            if not wasAirborne then
                wasAirborne = true
                if not jumpCredited then
                    jumpCredited = true
                    if holding then
                        if bh.progressive then
                            bh.cur = math.min(bh.limit, bh.cur + bh.step)
                        else
                            bh.cur = bh.fixed
                        end
                    else
                        bh.cur = bh.base
                    end
                end
            end

            -- Применяем целевую скорость к физической скорости персонажа.
            local move = h.MoveDirection
            local velocity = r.AssemblyLinearVelocity
            local horizontal = Vector3.new(velocity.X, 0, velocity.Z)
            local direction
            if move.Magnitude > 0.05 then
                direction = move.Unit
            elseif horizontal.Magnitude > 0.05 then
                direction = horizontal.Unit
            end

            if direction and bh.cur > bh.base then
                local targetVelocity = direction * bh.cur
                local alpha = math.clamp(dt * 12, 0, 1)
                local nextVelocity = horizontal:Lerp(targetVelocity, alpha)
                r.AssemblyLinearVelocity = Vector3.new(nextVelocity.X, velocity.Y, nextVelocity.Z)
            end
        else
            if wasAirborne then
                wasAirborne = false
                jumpCredited = false
                groundedTime = 0
            end

            groundedTime += dt
            if bh.forceJump and holding then
                h:ChangeState(Enum.HumanoidStateType.Jumping)
            end
            if not holding or groundedTime > bh.grace then
                bh.cur = bh.base
            end
        end

        uiTimer += dt
        if uiTimer >= 0.1 then
            uiTimer = 0
            bhRefreshLabel()
        end
    end)

    bh.respawnConn = respawnConn
end)
OnUnload(function()
    if bh.conn then bh.conn:Disconnect() bh.conn = nil end
    if bh.respawnConn then bh.respawnConn:Disconnect() bh.respawnConn = nil end
end)
UI_TABS.Rage:Toggle("Прогрессивная скорость (как в CS 2)", true, function(v) bh.progressive = v end, true)
UI_TABS.Rage:Slider("Прирост за прыжок", 1, 12, 4, function(v) bh.step = v end)
UI_TABS.Rage:Slider("Лимит скорости (прогрессивная)", 30, 120, 70, function(v) bh.limit = v end)
UI_TABS.Rage:Slider("Фикс. скорость (без прогрессии)", 16, 120, 32, function(v) bh.fixed = v end)
UI_TABS.Rage:Slider("Окно между прыжками (сек)", 0.05, 0.5, 0.15, function(v) bh.grace = v end, 2)
UI_TABS.Rage:Toggle("Контроль в воздухе (auto-strafe)", true, function(v) bh.strafe = v end, true)
UI_TABS.Rage:Toggle("Принудительный авто-прыжок", false, function(v) bh.forceJump = v end, true)

UI_TABS.Rage:Section("Anti-Aim")
local aa = {mode = 1, speed = 30, jitter = 60, conn = nil}
local aaModes = {"Backward", "Spin", "Jitter", "Sideways", "Random"}
local aaBtn
aaBtn = UI_TABS.Rage:Button("Режим: Backward (нажми для смены)", function()
    aa.mode = aa.mode % #aaModes + 1
    aaBtn.Text = "Режим: " .. aaModes[aa.mode] .. " (нажми для смены)"
end, true)
local function StopAA()
    if aa.conn then aa.conn:Disconnect() aa.conn = nil end
    local h = GetHum()
    if h then h.AutoRotate = true end
end
UI_TABS.Rage:Toggle("Anti-Aim", false, function(on)
    StopAA()
    if not on then return end
    local spinAngle, flip = 0, 1
    aa.conn = RunService.Heartbeat:Connect(function()
        local h, r = GetHum(), GetRoot()
        if not (h and r) or h.Health <= 0 then return end
        h.AutoRotate = false
        local base, mode, yaw = camYaw(), aaModes[aa.mode], 0
        if mode == "Backward" then
            yaw = base + math.pi
        elseif mode == "Spin" then
            spinAngle += math.rad(aa.speed)
            yaw = spinAngle
        elseif mode == "Jitter" then
            flip = -flip
            yaw = base + math.pi + math.rad(aa.jitter) * flip
        elseif mode == "Sideways" then
            yaw = base + math.pi / 2
        else
            yaw = math.random() * math.pi * 2
        end
        r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, yaw, 0)
    end)
end)
OnUnload(StopAA)
UI_TABS.Rage:Slider("Скорость Spin", 5, 90, 30, function(v) aa.speed = v end)
UI_TABS.Rage:Slider("Угол Jitter", 10, 180, 60, function(v) aa.jitter = v end)

UI_TABS.Rage:Section("Fake Lag")
local fl = {
    on = false,
    random = false,
    interval = 0.4,
    duration = 0.15,
    intervalMin = 0.25,
    intervalMax = 0.8,
    durationMin = 0.08,
    durationMax = 0.22,
    generation = 0,
}
local function StopFL()
    fl.on = false
    fl.generation += 1
    local r = GetRoot()
    if r then r.Anchored = false end
end
UI_TABS.Rage:Toggle("Fake Lag", false, function(on)
    if not on then StopFL() return end
    StopFL()
    fl.on = true
    fl.generation += 1
    local generation = fl.generation
    task.spawn(function()
        while fl.on and fl.generation == generation do
            local interval = fl.interval
            local duration = fl.duration
            if fl.random then
                interval = fl.intervalMin + math.random() * (fl.intervalMax - fl.intervalMin)
                duration = fl.durationMin + math.random() * (fl.durationMax - fl.durationMin)
            end

            local r = GetRoot()
            if r then
                r.Anchored = true
                task.wait(duration)
                if r.Parent then r.Anchored = false end
            end
            task.wait(interval)
        end
    end)
end)
OnUnload(StopFL)
UI_TABS.Rage:Toggle("Случайное время Fake Lag", false, function(v) fl.random = v end, true)
UI_TABS.Rage:Slider("Интервал (сек)", 0.1, 2, 0.4, function(v) fl.interval = v end, 2)
UI_TABS.Rage:Slider("Длительность заморозки (сек)", 0.05, 0.6, 0.15, function(v) fl.duration = v end, 2)
UI_TABS.Rage:Slider("Мин. интервал (сек)", 0.1, 2, 0.25, function(v) fl.intervalMin = math.min(v, fl.intervalMax) end, 2)
UI_TABS.Rage:Slider("Макс. интервал (сек)", 0.1, 3, 0.8, function(v) fl.intervalMax = math.max(v, fl.intervalMin) end, 2)
UI_TABS.Rage:Slider("Мин. длительность (сек)", 0.05, 0.6, 0.08, function(v) fl.durationMin = math.min(v, fl.durationMax) end, 2)
UI_TABS.Rage:Slider("Макс. длительность (сек)", 0.05, 0.8, 0.22, function(v) fl.durationMax = math.max(v, fl.durationMin) end, 2)

UI_TABS.Rage:Section("Rage Aimbot")
local rage = {part = 1, wall = false, auto = false, team = true, conn = nil, last = 0}
local ragePartNames = {"Head", "HumanoidRootPart"}
local ragePartLabels = {"Голова", "Торс"}
local function visibleCheck(part)
    local cam = workspace.CurrentCamera
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {GetChar(), cam}
    local origin = cam.CFrame.Position
    local res = workspace:Raycast(origin, part.Position - origin, params)
    return res == nil or res.Instance:IsDescendantOf(part.Parent)
end
local function rageTarget()
    local root = GetRoot()
    if not root then return nil end
    local best, bd = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and not (rage.team and p.Team ~= nil and p.Team == LocalPlayer.Team) then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local part = p.Character:FindFirstChild(ragePartNames[rage.part]) or p.Character:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and part then
                local d = (part.Position - root.Position).Magnitude
                if d < bd and (not rage.wall or visibleCheck(part)) then bd, best = d, part end
            end
        end
    end
    return best
end
UI_TABS.Rage:Toggle("Rage Aimbot (без FOV, мгновенный)", false, function(on)
    if rage.conn then rage.conn:Disconnect() rage.conn = nil end
    if not on then return end
    rage.conn = RunService.RenderStepped:Connect(function()
        local t = rageTarget()
        if not t then return end
        local cam = workspace.CurrentCamera
        cam.CFrame = CFrame.new(cam.CFrame.Position, t.Position)
        if rage.auto and tick() - rage.last > 0.08 then
            rage.last = tick()
            task.spawn(ClickOnce)
        end
    end)
end)
OnUnload(function() if rage.conn then rage.conn:Disconnect() end end)
local partBtn
partBtn = UI_TABS.Rage:Button("Цель: Голова (нажми для смены)", function()
    rage.part = rage.part % #ragePartNames + 1
    partBtn.Text = "Цель: " .. ragePartLabels[rage.part] .. " (нажми для смены)"
end, true)
UI_TABS.Rage:Toggle("Авто-стрельба", false, function(v) rage.auto = v end, true)
UI_TABS.Rage:Toggle("Только видимые цели (wall check)", false, function(v) rage.wall = v end, true)
UI_TABS.Rage:Toggle("Игнорировать свою команду", true, function(v) rage.team = v end, true)

UI_TABS.Rage:Section("Hitbox Expander")

-- Имена частей тела R6 + R15
local HB_BODY_PARTS = {
    "HumanoidRootPart",
    "Head",
    "Torso", "UpperTorso", "LowerTorso",
    "Left Arm", "Right Arm",
    "Left Leg", "Right Leg",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
}

local hb = {
    size      = 10,
    orig      = {},      -- [part] = {Size, Transparency, CanCollide}
    conn      = nil,
    allParts  = false,   -- расширять все BasePart или только именованные
    teamCheck = true,    -- не трогать союзников
    visible   = false,   -- показывать хитбокс (полупрозрачный) или скрыть (Transparency=1)
}

local function RestorePart(part, d)
    if part and part.Parent then
        part.Size         = d.Size
        part.Transparency = d.Transparency
        part.CanCollide   = d.CanCollide
    end
end

local function RestoreHitboxes()
    for part, d in pairs(hb.orig) do
        RestorePart(part, d)
    end
    hb.orig = {}
end

-- Восстанавливает только части конкретного игрока (используется при смене команды)
local function RestorePlayerHitbox(p)
    if not p.Character then return end
    for part, d in pairs(hb.orig) do
        if part and part.Parent and part:IsDescendantOf(p.Character) then
            RestorePart(part, d)
            hb.orig[part] = nil
        end
    end
end

local function isSameTeam(p)
    if not hb.teamCheck then return false end
    local myTeam = LocalPlayer.Team
    if not myTeam then return false end
    return p.Team == myTeam
end

local function ExpandPart(part)
    if not part or not part:IsA("BasePart") then return end
    if not hb.orig[part] then
        hb.orig[part] = {
            Size         = part.Size,
            Transparency = part.Transparency,
            CanCollide   = part.CanCollide,
        }
    end
    part.Size         = Vector3.new(hb.size, hb.size, hb.size)
    part.Transparency = 1   -- всегда невидим; визуал через ESP-хитбокс ниже
    part.CanCollide   = false
end

UI_TABS.Rage:Toggle("Hitbox Expander", false, function(on)
    if hb.conn then hb.conn:Disconnect() hb.conn = nil end
    RestoreHitboxes()
    if not on then return end

    hb.conn = RunService.Heartbeat:Connect(function()
        for _, p in ipairs(Players:GetPlayers()) do
            if p == LocalPlayer then continue end
            local char = p.Character
            if not char then continue end

            -- Союзники: восстанавливаем и пропускаем
            if isSameTeam(p) then
                RestorePlayerHitbox(p)
                continue
            end

            if hb.allParts then
                for _, desc in ipairs(char:GetDescendants()) do
                    if desc:IsA("BasePart") then ExpandPart(desc) end
                end
            else
                for _, name in ipairs(HB_BODY_PARTS) do
                    local part = char:FindFirstChild(name)
                    if part then ExpandPart(part) end
                end
            end
        end
    end)
end)

OnUnload(function()
    if hb.conn then hb.conn:Disconnect() hb.conn = nil end
    RestoreHitboxes()
end)

UI_TABS.Rage:Slider("Размер хитбокса", 2, 30, 10, function(v)
    hb.size = v
end)

UI_TABS.Rage:Toggle("Не расширять союзников", true, function(v)
    hb.teamCheck = v
    -- При включении — сразу возвращаем союзников
    if v and hb.conn then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and isSameTeam(p) then
                RestorePlayerHitbox(p)
            end
        end
    end
end, true)

UI_TABS.Rage:Toggle("Расширять все части (аксессуары, R6/R15)", false, function(v)
    hb.allParts = v
end, true)

-- ===== HITBOX VISUALIZER =====
UI_TABS.Rage:Section("Визуализация хитбоксов")

local hbVis = {
    enabled     = false,
    mode        = "3d",      -- "3d" | "2d" | "corners"
    filled      = false,     -- заливка (только 3d/corners)
    fillAlpha   = 0.15,      -- прозрачность заливки
    lineAlpha   = 0.0,       -- прозрачность рамки (0 = непрозрачная)
    color       = Color3.fromRGB(255, 50, 50),
    -- [player] = { box = SelectionBox/Frame, ... }
    objects     = {},
    conn        = nil,
}

-- Создаёт или обновляет SelectionBox (3D рамка / corners) на Root игрока
local function hbVisUpdatePlayer3D(p)
    local char = p.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then
        -- нет персонажа — удаляем
        if hbVis.objects[p] then
            pcall(function() hbVis.objects[p].box:Destroy() end)
            hbVis.objects[p] = nil
        end
        return
    end

    local entry = hbVis.objects[p]
    if not entry or not entry.box or not entry.box.Parent then
        -- Создаём SelectionBox
        local sb = Instance.new("SelectionBox")
        sb.LineThickness    = hbVis.mode == "corners" and 0.08 or 0.05
        sb.SurfaceTransparency = hbVis.filled and (1 - hbVis.fillAlpha) or 1
        sb.SurfaceColor3    = hbVis.color
        sb.Color3           = hbVis.color
        sb.Transparency     = hbVis.lineAlpha
        sb.Adornee          = root
        sb.Parent           = workspace.CurrentCamera
        hbVis.objects[p]   = { box = sb, root = root }
        entry               = hbVis.objects[p]
    end

    local sb = entry.box
    -- Обновляем адорни (мог смениться Root после респавна)
    if sb.Adornee ~= root then sb.Adornee = root end
    sb.Color3              = hbVis.color
    sb.SurfaceColor3       = hbVis.color
    sb.Transparency        = hbVis.lineAlpha
    sb.SurfaceTransparency = hbVis.filled and (1 - hbVis.fillAlpha) or 1
    sb.LineThickness       = hbVis.mode == "corners" and 0.08 or 0.05
end

-- Создаёт 2D box через BillboardGui над головой (скринспейс прямоугольник)
-- Roblox не даёт настоящий 2D screen-space box без DrawingAPI,
-- поэтому используем BillboardGui с рамкой UIStroke — хорошо видно в игре.
local function hbVisUpdatePlayer2D(p)
    local char = p.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local head = char and char:FindFirstChild("Head")
    if not root or not head then
        if hbVis.objects[p] then
            pcall(function() hbVis.objects[p].box:Destroy() end)
            hbVis.objects[p] = nil
        end
        return
    end

    local entry = hbVis.objects[p]
    if not entry or not entry.box or not entry.box.Parent then
        local bg = Instance.new("BillboardGui")
        bg.AlwaysOnTop  = true
        bg.Size         = UDim2.new(0, 60, 0, 90)
        bg.StudsOffset  = Vector3.new(0, 1, 0)
        bg.Adornee      = root
        bg.Parent       = workspace.CurrentCamera

        local frame = Instance.new("Frame", bg)
        frame.Size              = UDim2.new(1, 0, 1, 0)
        frame.BackgroundColor3  = hbVis.color
        frame.BackgroundTransparency = hbVis.filled and (1 - hbVis.fillAlpha) or 1
        frame.BorderSizePixel   = 0

        local stroke = Instance.new("UIStroke", frame)
        stroke.Color       = hbVis.color
        stroke.Thickness   = 2
        stroke.Transparency = hbVis.lineAlpha

        -- Четыре угловых маркера (опционально, всегда рисуем короткие линии в углах)
        local function corner(ax, ay)
            local c = Instance.new("Frame", frame)
            c.Size = UDim2.new(0.25, 0, 0.18, 0)
            c.Position = UDim2.new(ax == 0 and 0 or 0.75, 0, ay == 0 and 0 or 0.82, 0)
            c.BackgroundColor3 = hbVis.color
            c.BackgroundTransparency = hbVis.lineAlpha
            c.BorderSizePixel = 0
            -- вертикальная часть угла
            local cv = Instance.new("Frame", frame)
            cv.Size = UDim2.new(0.06, 0, 0.25, 0)
            cv.Position = UDim2.new(ax == 0 and 0 or 0.94, 0, ay == 0 and 0 or 0.75, 0)
            cv.BackgroundColor3 = hbVis.color
            cv.BackgroundTransparency = hbVis.lineAlpha
            cv.BorderSizePixel = 0
        end

        hbVis.objects[p] = { box = bg, frame = frame, stroke = stroke, root = root }
        entry = hbVis.objects[p]
    end

    -- Обновляем цвет/прозрачность
    local bg    = entry.box
    local frame = entry.frame
    local stroke = entry.stroke
    if bg.Adornee ~= root then bg.Adornee = root end
    frame.BackgroundColor3       = hbVis.color
    frame.BackgroundTransparency = hbVis.filled and (1 - hbVis.fillAlpha) or 1
    stroke.Color                 = hbVis.color
    stroke.Transparency          = hbVis.lineAlpha
end

local function hbVisRemoveAll()
    for _, entry in pairs(hbVis.objects) do
        pcall(function() entry.box:Destroy() end)
    end
    hbVis.objects = {}
end

local function hbVisStart()
    if hbVis.conn then hbVis.conn:Disconnect() hbVis.conn = nil end
    hbVisRemoveAll()
    hbVis.enabled = true

    hbVis.conn = RunService.Heartbeat:Connect(function()
        if not hbVis.enabled then return end
        for _, p in ipairs(Players:GetPlayers()) do
            if p == LocalPlayer then continue end
            if isSameTeam(p) then
                -- союзник — удаляем визуал
                if hbVis.objects[p] then
                    pcall(function() hbVis.objects[p].box:Destroy() end)
                    hbVis.objects[p] = nil
                end
                continue
            end
            if hbVis.mode == "2d" then
                hbVisUpdatePlayer2D(p)
            else
                hbVisUpdatePlayer3D(p)
            end
        end
        -- Удаляем вышедших игроков
        for p, _ in pairs(hbVis.objects) do
            if not p.Parent then
                pcall(function() hbVis.objects[p].box:Destroy() end)
                hbVis.objects[p] = nil
            end
        end
    end)
end

local function hbVisStop()
    hbVis.enabled = false
    if hbVis.conn then hbVis.conn:Disconnect() hbVis.conn = nil end
    hbVisRemoveAll()
end

UI_TABS.Rage:Toggle("Показывать ESP-хитбокс", false, function(on)
    if on then hbVisStart() else hbVisStop() end
end)

UI_TABS.Rage:Toggle("Режим: 2D Box (Billboard)", false, function(on)
    hbVis.mode = on and "2d" or "3d"
    if hbVis.enabled then
        hbVisRemoveAll()  -- пересоздаём с новым режимом
    end
end, true)

UI_TABS.Rage:Toggle("Угловой стиль (Corners)", false, function(on)
    -- Corners — то же что 3D, но с толстыми линиями по углам (SelectionBox уже так выглядит)
    -- Дополнительно меняем толщину
    hbVis.mode = on and "corners" or "3d"
    for _, entry in pairs(hbVis.objects) do
        if entry.box:IsA("SelectionBox") then
            entry.box.LineThickness = on and 0.1 or 0.05
        end
    end
end, true)

UI_TABS.Rage:Toggle("Заливка хитбокса", false, function(on)
    hbVis.filled = on
    -- Применяем сразу
    for _, entry in pairs(hbVis.objects) do
        if entry.box:IsA("SelectionBox") then
            entry.box.SurfaceTransparency = on and (1 - hbVis.fillAlpha) or 1
        elseif entry.frame then
            entry.frame.BackgroundTransparency = on and (1 - hbVis.fillAlpha) or 1
        end
    end
end, true)

UI_TABS.Rage:Slider("Прозрачность заливки", 0, 100, 85, function(v)
    hbVis.fillAlpha = 1 - (v / 100)
    if hbVis.filled then
        for _, entry in pairs(hbVis.objects) do
            if entry.box:IsA("SelectionBox") then
                entry.box.SurfaceTransparency = hbVis.fillAlpha
            elseif entry.frame then
                entry.frame.BackgroundTransparency = hbVis.fillAlpha
            end
        end
    end
end)

OnUnload(hbVisStop)


UI_TABS.Rage:Section(VisualText("Бросок персонажа", "Velocity Abuse"))
local velAbuse = {on=false, force=200, dir="Up", conn=nil}
local velDirs = {"Up","Down","Forward","Backward","Random"}
local velDirLabels = {
    Up = VisualText("Вверх", "Up"),
    Down = VisualText("Вниз", "Down"),
    Forward = VisualText("Вперёд", "Forward"),
    Backward = VisualText("Назад", "Backward"),
    Random = VisualText("Случайно", "Random"),
}
local function velDirectionText()
    return VisualText("Направление: ", "Direction: ") .. velDirLabels[velAbuse.dir] .. VisualText(" (нажми для смены)", " (click to change)")
end
local velDirBtn
velDirBtn = UI_TABS.Rage:Button(velDirectionText(), function()
    local i = 1
    for j, v in ipairs(velDirs) do if v == velAbuse.dir then i = j break end end
    velAbuse.dir = velDirs[i % #velDirs + 1]
    velDirBtn.Text = velDirectionText()
end, true)
local function doVelAbuse()
    local r, cam = GetRoot(), workspace.CurrentCamera
    if not r then return end
    local dir
    if velAbuse.dir == "Up" then
        dir = Vector3.new(0, 1, 0)
    elseif velAbuse.dir == "Down" then
        dir = Vector3.new(0, -1, 0)
    elseif velAbuse.dir == "Forward" or velAbuse.dir == "Backward" then
        -- Берём только горизонтальное направление камеры, чтобы наклон камеры не подбрасывал персонажа.
        local look = cam and cam.CFrame.LookVector or r.CFrame.LookVector
        local horizontal = Vector3.new(look.X, 0, look.Z)
        if horizontal.Magnitude < 0.001 then
            local fallback = r.CFrame.LookVector
            horizontal = Vector3.new(fallback.X, 0, fallback.Z)
        end
        if horizontal.Magnitude < 0.001 then return end
        dir = horizontal.Unit
        if velAbuse.dir == "Backward" then dir = -dir end
    else
        local randomDir = Vector3.new(math.random()-0.5, math.random()-0.5, math.random()-0.5)
        if randomDir.Magnitude < 0.001 then randomDir = Vector3.new(1, 0, 0) end
        dir = randomDir.Unit
    end
    r.AssemblyLinearVelocity = dir * velAbuse.force
end
UI_TABS.Rage:Toggle(VisualText("Бросок персонажа (V / кнопка ниже)", "Velocity Abuse (V / button below)"), false, function(on)
    if velAbuse.conn then velAbuse.conn:Disconnect() velAbuse.conn = nil end
    velAbuse.on = on
    if not on then return end
    velAbuse.conn = UIS.InputBegan:Connect(function(i, gpe)
        if gpe then return end
        if i.KeyCode == Enum.KeyCode.V then doVelAbuse() end
    end)
end, true)
OnUnload(function() if velAbuse.conn then velAbuse.conn:Disconnect() end end)
UI_TABS.Rage:Button(VisualText("💥 Бросить персонажа (тап / клик)", "💥 Velocity Abuse (tap / click)"), function() doVelAbuse() end)
UI_TABS.Rage:Slider(VisualText("Сила броска", "Throw force"), 50, 1000, 200, function(v) velAbuse.force = v end)

UI_TABS.Rage:Section("Orbit")
local orbit = {on=false, conn=nil, radius=8, speed=2, target=nil, angle=0}
UI_TABS.Rage:Toggle("Orbit вокруг ближайшего", false, function(on)
    if orbit.conn then orbit.conn:Disconnect() orbit.conn = nil end
    orbit.on = on
    if not on then
        local r = GetRoot()
        if r then r.Anchored = false end
        return
    end
    orbit.target = nearestEnemy(math.huge, false)
    if not orbit.target then
        Notify("Orbit", "Цель не найдена", 2, true)
        return
    end
    local r = GetRoot()
    if r then r.Anchored = true end
    orbit.conn = RunService.Heartbeat:Connect(function(dt)
        local tr = orbit.target and orbit.target.Character and orbit.target.Character:FindFirstChild("HumanoidRootPart")
        local myR = GetRoot()
        if not (tr and myR) then return end
        orbit.angle += dt * orbit.speed
        local x = tr.Position.X + math.cos(orbit.angle) * orbit.radius
        local z = tr.Position.Z + math.sin(orbit.angle) * orbit.radius
        myR.CFrame = CFrame.new(x, tr.Position.Y + 2, z)
    end)
end)
OnUnload(function()
    if orbit.conn then orbit.conn:Disconnect() end
    local r = GetRoot() if r then r.Anchored = false end
end)
UI_TABS.Rage:Slider("Радиус орбиты", 3, 30, 8, function(v) orbit.radius = v end)
UI_TABS.Rage:Slider("Скорость орбиты", 0.5, 10, 2, function(v) orbit.speed = v end)

UI_TABS.Rage:Section("Camlock")
local camlock = {conn=nil, smooth=0.15}
UI_TABS.Rage:Toggle("Camlock (камера на ближайшем)", false, function(on)
    if camlock.conn then camlock.conn:Disconnect() camlock.conn = nil end
    if not on then return end
    camlock.conn = RunService.RenderStepped:Connect(function()
        local target, _, _ = nearestEnemy(math.huge, false)
        if not target then return end
        local part = target.Character and (target.Character:FindFirstChild("Head") or target.Character:FindFirstChild("HumanoidRootPart"))
        if not part then return end
        local cam = workspace.CurrentCamera
        local goal = CFrame.new(cam.CFrame.Position, part.Position)
        cam.CFrame = cam.CFrame:Lerp(goal, 1 - camlock.smooth)
    end)
end)
OnUnload(function() if camlock.conn then camlock.conn:Disconnect() end end)
UI_TABS.Rage:Slider("Плавность Camlock", 0, 0.9, 0.15, function(v) camlock.smooth = v end, 2)

UI_TABS.Rage:Section(VisualText("Телепорт под землю", "Underground teleport"))
UI_TABS.Rage:Button(VisualText("Один шаг вниз (-4 studs)", "Single step down (-4 studs)"), function()
    local r = GetRoot()
    if r then r.CFrame = r.CFrame + Vector3.new(0, -4, 0) end
end)

-- Preserve the original collision state instead of forcing every body part
-- to CanCollide=true when this feature is disabled.
local groundConn
local groundCharacterConn
local groundDescendantConn
local groundSaved = {}
local groundCharacter = nil
local groundEnabled = false

local function restoreGroundCollisions()
    for part, wasCollidable in pairs(groundSaved) do
        if part and part.Parent then
            pcall(function() part.CanCollide = wasCollidable end)
        end
    end
    table.clear(groundSaved)
end

local function setGroundCharacter(char, disabled)
    if not char then return end
    if groundDescendantConn then
        groundDescendantConn:Disconnect()
        groundDescendantConn = nil
    end

    if groundCharacter and groundCharacter ~= char then
        restoreGroundCollisions()
    end
    groundCharacter = char

    local function trackPart(part)
        if not part:IsA("BasePart") or part.Name == "HumanoidRootPart" then return end
        if disabled then
            if groundSaved[part] == nil then
                groundSaved[part] = part.CanCollide
            end
            part.CanCollide = false
        elseif groundSaved[part] ~= nil then
            part.CanCollide = groundSaved[part]
            groundSaved[part] = nil
        end
    end

    for _, descendant in ipairs(char:GetDescendants()) do
        trackPart(descendant)
    end
    if disabled then
        groundDescendantConn = char.DescendantAdded:Connect(trackPart)
    end
end

local function stopGroundTP()
    groundEnabled = false
    if groundConn then groundConn:Disconnect() groundConn = nil end
    if groundCharacterConn then groundCharacterConn:Disconnect() groundCharacterConn = nil end
    if groundDescendantConn then groundDescendantConn:Disconnect() groundDescendantConn = nil end
    restoreGroundCollisions()
    groundCharacter = nil
end

UI_TABS.Rage:Toggle(VisualText("Непрерывный Underground TP", "Continuous underground teleport"), false, function(on)
    stopGroundTP()
    if not on then return end

    groundEnabled = true
    local currentCharacter = GetChar()
    if currentCharacter then
        setGroundCharacter(currentCharacter, true)
    end

    groundCharacterConn = LocalPlayer.CharacterAdded:Connect(function(char)
        if groundEnabled then
            setGroundCharacter(char, true)
        end
    end)

    local offset = 4
    groundConn = RunService.Heartbeat:Connect(function()
        if not groundEnabled then return end
        local root = GetRoot()
        local humanoid = GetHum()
        if not (root and humanoid and humanoid.Health > 0) then return end

        local char = GetChar()
        if char and char ~= groundCharacter then
            setGroundCharacter(char, true)
        end

        local targetY = root.Position.Y - offset
        root.CFrame = CFrame.new(root.Position.X, targetY, root.Position.Z) * root.CFrame.Rotation
    end)
end)

OnUnload(stopGroundTP)

UI_TABS.Rage:Section("Авто-парри / Авто-блок")
local parryConn
local parryKey = Enum.KeyCode.E
local parryKeyNames = {
    "E","F","Q","R","T","G","H","X","C","V","Z",
    "One","Two","Three","Four","Five",
    "MouseButton1","MouseButton2",
}
local parryKeyLabels = {
    One = "1", Two = "2", Three = "3", Four = "4", Five = "5",
    MouseButton1 = "ЛКМ", MouseButton2 = "ПКМ",
}
local parryKeyBtn
local function parryKeyLabel(name)
    return parryKeyLabels[name] or name
end
local parryKeyIndex = 1
local function updateParryKeyButton()
    local name = parryKey.Name
    parryKeyBtn.Text = "Клавиша авто-блока: " .. parryKeyLabel(name) .. " (нажми для смены)"
end
parryKeyBtn = UI_TABS.Rage:Button("Клавиша авто-блока: E (нажми для смены)", function()
    parryKeyIndex = parryKeyIndex % #parryKeyNames + 1
    local name = parryKeyNames[parryKeyIndex]
    parryKey = name == "MouseButton1" and Enum.KeyCode.Unknown
        or name == "MouseButton2" and Enum.KeyCode.Unknown
        or Enum.KeyCode[name]
    if name == "MouseButton1" or name == "MouseButton2" then
        parryKey = name
    end
    updateParryKeyButton()
end, true)
local function triggerParryInput()
    local key = parryKey
    if typeof(key) == "EnumItem" then
        if key == Enum.KeyCode.Unknown then return end
        pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendKeyEvent(true, key, false, game)
            task.wait(0.05)
            vim:SendKeyEvent(false, key, false, game)
        end)
    elseif key == "MouseButton1" or key == "MouseButton2" then
        pcall(function()
            local vim = game:GetService("VirtualInputManager")
            local button = key == "MouseButton1" and 0 or 1
            local position = UIS:GetMouseLocation()
            vim:SendMouseButtonEvent(position.X, position.Y, button, true, game, 0)
            task.wait(0.05)
            vim:SendMouseButtonEvent(position.X, position.Y, button, false, game, 0)
        end)
    end
end
UI_TABS.Rage:Toggle("Авто-блок (нажимает выбранную клавишу при получении урона)", false, function(on)
    if parryConn then parryConn:Disconnect() parryConn = nil end
    if not on then return end
    local h = GetHum()
    if not h then return end
    local lastHP = h.Health
    parryConn = h.HealthChanged:Connect(function(newHP)
        if newHP < lastHP then
            lastHP = newHP
            triggerParryInput()
        else
            lastHP = newHP
        end
    end)
end)
OnUnload(function() if parryConn then parryConn:Disconnect() parryConn = nil end end)

UI_TABS.Rage:Section("Aimbot Prediction+")
local predShoot = {on=false, conn=nil, delay=0.08}
UI_TABS.Rage:Toggle("Predicted Shot (задержка + упреждение)", false, function(on)
    if predShoot.conn then predShoot.conn:Disconnect() predShoot.conn = nil end
    if not on then return end
    predShoot.conn = RunService.RenderStepped:Connect(function()
        if not UIS:IsKeyDown(Enum.KeyCode.Q) and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
        local target, _, _ = nearestEnemy(math.huge, aimbot and aimbot.TeamCheck or true)
        if not target then return end
        local part = target.Character and target.Character:FindFirstChild("Head")
        if not part then return end
        local vel = part.AssemblyLinearVelocity
        local predicted = part.Position + vel * predShoot.delay
        local cam = workspace.CurrentCamera
        cam.CFrame = CFrame.new(cam.CFrame.Position, predicted)
    end)
end)
OnUnload(function() if predShoot.conn then predShoot.conn:Disconnect() end end)
UI_TABS.Rage:Slider("Задержка предсказания (сек)", 0.02, 0.3, 0.08, function(v) predShoot.delay = v end, 2)

end)()
-- ==================== MOVEMENT MODULE ====================
;(function()
MovementState.zeroGravityEnabled, MovementState.x4GravityEnabled = false, false

do
UI_TABS.Movement:Section("Параметры персонажа")
local speedOn, speedVal, jumpOn, jumpVal = false, 50, false, 100
local speedHack = {on = false, mult = 1.5}
local sprint, sprintHeld
local baseWalkSpeed = 16
local initialHumanoid = GetHum()
if initialHumanoid then baseWalkSpeed = initialHumanoid.WalkSpeed end
local sprintBaseSpeed = nil
local sprintHumanoid = nil
local movementHumanoid = initialHumanoid
local movementOverrideActive = false
local jumpHumanoid = initialHumanoid
local originalJumpPower = initialHumanoid and initialHumanoid.JumpPower or 50
local originalUseJumpPower = initialHumanoid and initialHumanoid.UseJumpPower or true
local jumpWasApplied = false

local function getConfiguredWalkSpeed()
    local base = speedOn and speedVal or baseWalkSpeed
    return speedHack.on and (base * speedHack.mult) or base
end

local function restoreJumpSettings()
    if jumpWasApplied and jumpHumanoid and jumpHumanoid.Parent then
        pcall(function()
            jumpHumanoid.UseJumpPower = originalUseJumpPower
            jumpHumanoid.JumpPower = originalJumpPower
        end)
    end
    jumpWasApplied = false
end

local moveConn = RunService.Heartbeat:Connect(function(dt)
    local h = GetHum()
    if not h then return end

    if movementHumanoid ~= h then
        movementHumanoid = h
        baseWalkSpeed = h.WalkSpeed
        sprintBaseSpeed, sprintHumanoid = nil, nil
        movementOverrideActive = false
        restoreJumpSettings()
        jumpHumanoid = h
        originalJumpPower = h.JumpPower
        originalUseJumpPower = h.UseJumpPower
    end

    local isSprinting = sprint and sprint.enabled and sprintHeld and sprintHeld()
    if isSprinting and sprintHumanoid ~= h then
        sprintHumanoid = h
        sprintBaseSpeed = h.WalkSpeed
        if not speedOn and not speedHack.on and not movementOverrideActive then
            baseWalkSpeed = h.WalkSpeed
        end
    end

    local configuredOverride = speedOn or speedHack.on
    local wasSprinting = sprintBaseSpeed ~= nil and sprintHumanoid == h
    local targetSpeed
    if isSprinting then
        targetSpeed = math.max(sprint.speed, getConfiguredWalkSpeed())
        movementOverrideActive = true
    elseif configuredOverride then
        targetSpeed = getConfiguredWalkSpeed()
        movementOverrideActive = true
    elseif movementOverrideActive or wasSprinting then
        targetSpeed = baseWalkSpeed
    else
        -- Когда собственных модификаторов нет, запоминаем скорость, которой
        -- управляет сама игра, и не перезаписываем её.
        baseWalkSpeed = h.WalkSpeed
        targetSpeed = h.WalkSpeed
    end

    -- Экспоненциальное сглаживание по dt: переход не зависит от числа кадров,
    -- а ограничение dt не даёт резкого скачка при единичном длинном кадре.
    if isSprinting or configuredOverride or movementOverrideActive or wasSprinting then
        local smoothDt = math.clamp(tonumber(dt) or (1 / 60), 1 / 240, 1 / 12)
        local alpha = 1 - math.exp(-16 * smoothDt)
        local currentSpeed = h.WalkSpeed
        local nextSpeed = currentSpeed + (targetSpeed - currentSpeed) * alpha
        if math.abs(targetSpeed - nextSpeed) < 0.12 then nextSpeed = targetSpeed end
        if math.abs(currentSpeed - nextSpeed) > 0.01 then h.WalkSpeed = nextSpeed end
        ExecutorEnv.SiriusExpectedWalkSpeed = targetSpeed
        if not isSprinting then sprintBaseSpeed, sprintHumanoid = nil, nil end
        if not configuredOverride and not isSprinting and math.abs(h.WalkSpeed - baseWalkSpeed) < 0.15 then
            h.WalkSpeed = baseWalkSpeed
            movementOverrideActive = false
            ExecutorEnv.SiriusExpectedWalkSpeed = baseWalkSpeed
        end
    else
        ExecutorEnv.SiriusExpectedWalkSpeed = h.WalkSpeed
    end

    if jumpOn then
        if not jumpWasApplied then
            jumpHumanoid = h
            originalJumpPower = h.JumpPower
            originalUseJumpPower = h.UseJumpPower
            jumpWasApplied = true
        end
        h.UseJumpPower = true
        h.JumpPower = jumpVal
    elseif jumpWasApplied then
        restoreJumpSettings()
    end
end)
Add(moveConn)
UI_TABS.Movement:Toggle("Кастомная скорость", false, function(on)
    local h = GetHum()
    if on and h and not movementOverrideActive and not sprintBaseSpeed then
        baseWalkSpeed = h.WalkSpeed
    end
    speedOn = on
end)
UI_TABS.Movement:Slider("WalkSpeed", 16, 300, 50, function(v)
    speedVal = v
end)
UI_TABS.Movement:Toggle("Кастомный прыжок", false, function(on)
    jumpOn = on
    if not on then restoreJumpSettings() end
end)
UI_TABS.Movement:Slider("JumpPower", 50, 400, 100, function(v) jumpVal = v end)

-- ==================== SPRINT ====================
UI_TABS.Movement:Section("Спринт")
sprint = {
    enabled = false,
    holding = false,
    keyHeld = false,
    speed = 28,
    bindId = "Move/Sprint",
    mobileBtn = nil,
    mobileConnections = {},
    touchInput = nil,
}

sprintHeld = function()
    if not sprint or not sprint.enabled or UIS:GetFocusedTextBox() then return false end
    return sprint.holding or sprint.keyHeld
end

local function createMobileSprintButton()
    if sprint.mobileBtn then return end

    local gui = Instance.new("ScreenGui")
    gui.Name = "SiriusSprintBtn"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 1001
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = PlayerGui

    local button = Instance.new("TextButton")
    button.Name = "SprintButton"
    button.AnchorPoint = Vector2.new(1, 1)
    button.Position = UDim2.new(1, -24, 1, -132)
    button.Size = UDim2.fromOffset(76, 76)
    button.BackgroundColor3 = Color3.fromRGB(44, 112, 215)
    button.BackgroundTransparency = 0.08
    button.BorderSizePixel = 0
    button.AutoButtonColor = false
    button.Text = "SPRINT"
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.TextSize = 13
    button.Font = Enum.Font.GothamBold
    button.Active = true
    button.ZIndex = 10
    button.Parent = gui
    Instance.new("UICorner", button).CornerRadius = UDim.new(1, 0)

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(160, 205, 255)
    stroke.Thickness = 1.6
    stroke.Transparency = 0.18
    stroke.Parent = button

    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(82, 157, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(37, 78, 170)),
    })
    gradient.Rotation = 35
    gradient.Parent = button

    local scale = Instance.new("UIScale")
    scale.Scale = 1
    scale.Parent = button

    local buttonTweens = {}
    local function playButtonTween(object, duration, properties)
        local previous = buttonTweens[object]
        if previous then pcall(function() previous:Cancel() end) end
        local tween = Tween(object, duration, properties, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
        buttonTweens[object] = tween
        tween.Completed:Connect(function()
            if buttonTweens[object] == tween then buttonTweens[object] = nil end
        end)
    end
    local function setHeld(on)
        if not sprint.enabled then on = false end
        sprint.holding = on
        playButtonTween(button, 0.16, {
            BackgroundColor3 = on and Color3.fromRGB(46, 174, 112) or Color3.fromRGB(44, 112, 215),
        })
        playButtonTween(scale, 0.16, {Scale = on and 0.94 or 1})
        button.Text = on and "RUNNING" or "SPRINT"
        stroke.Transparency = on and 0 or 0.18
    end

    table.insert(sprint.mobileConnections, button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            sprint.touchInput = input
            setHeld(true)
        elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
            setHeld(true)
        end
    end))

    table.insert(sprint.mobileConnections, UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch and sprint.touchInput == input then
            sprint.touchInput = nil
            setHeld(false)
        elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
            setHeld(false)
        end
    end))

    table.insert(sprint.mobileConnections, UIS.WindowFocusReleased:Connect(function()
        sprint.touchInput = nil
        setHeld(false)
    end))

    sprint.mobileBtn = gui
end

local function destroyMobileSprintButton()
    sprint.holding = false
    sprint.touchInput = nil
    for _, connection in ipairs(sprint.mobileConnections or {}) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(sprint.mobileConnections)
    if sprint.mobileBtn then
        sprint.mobileBtn:Destroy()
        sprint.mobileBtn = nil
    end
end

-- Основной тоггл спринта. Shared movement controller applies/reverts its speed.
UI_TABS.Movement:Toggle("Спринт", false, function(on)
    sprint.enabled = on
    if not on then
        sprint.holding = false
        sprint.keyHeld = false
        destroyMobileSprintButton()
        return
    end
    if UIS.TouchEnabled then createMobileSprintButton() end
end, true)
UI_TABS.Movement:Keybind("Клавиша удержания спринта", Config.Binds[sprint.bindId] or "LeftShift", "Hold", function(isHeld)
    sprint.keyHeld = isHeld == true and sprint.enabled
end)
OnUnload(function()
    destroyMobileSprintButton()
    sprint.keyHeld = false
    local h = GetHum()
    if h and movementOverrideActive then h.WalkSpeed = baseWalkSpeed end
    restoreJumpSettings()
    sprintBaseSpeed, sprintHumanoid = nil, nil
    movementOverrideActive = false
    ExecutorEnv.SiriusExpectedWalkSpeed = nil
end)

UI_TABS.Movement:Slider("Скорость спринта", 20, 200, 28, function(v)
    sprint.speed = v
end)
UI_TABS.Movement:Label(VisualText(
    "Зажми LeftShift (или назначенный бинд), чтобы бежать. На телефоне удерживай кнопку SPRINT.",
    "Hold LeftShift (or your custom bind) to sprint. On mobile, hold the SPRINT button.", true
))

-- Бинд для спринта (только клавиатура; на мобиле — кнопка выше)
if not isMobile then
do
    local bindRow = UI_TABS.Movement:Label("Бинд спринта: —")
    local sprintBindCaptureConn = nil
    local function updateBindLabel()
        local b = Config.Binds and Config.Binds[sprint.bindId] or "LeftShift"
        bindRow.Text = "Бинд спринта: " .. tostring(b):sub(1, 10)
    end
    updateBindLabel()
    UI_TABS.Movement:Button("Назначить бинд спринта", function()
        if UIS.TouchEnabled and not UIS.KeyboardEnabled then
            Notify("Спринт", "На мобиле используй кнопку на экране", 3)
            return
        end
        if sprintBindCaptureConn then sprintBindCaptureConn:Disconnect() sprintBindCaptureConn = nil end
        Notify("Спринт", "Нажми клавишу. Esc/Backspace — стандартный Shift.", 3)
        sprintBindCaptureConn = UIS.InputBegan:Connect(function(i, gp)
            if gp or i.UserInputType ~= Enum.UserInputType.Keyboard then return end
            local n = i.KeyCode.Name
            Config.Binds = type(Config.Binds) == "table" and Config.Binds or {}
            if n == "Escape" or n == "Backspace" then
                Config.Binds[sprint.bindId] = nil
            elseif n ~= "Unknown" then
                Config.Binds[sprint.bindId] = n
            end
            SaveConfig()
            updateBindLabel()
            if sprintBindCaptureConn then sprintBindCaptureConn:Disconnect() sprintBindCaptureConn = nil end
        end)
    end, true)
    UI_TABS.Movement:Button("Сбросить бинд спринта", function()
        Config.Binds = type(Config.Binds) == "table" and Config.Binds or {}
        Config.Binds[sprint.bindId] = nil
        SaveConfig()
        updateBindLabel()
        if sprintBindCaptureConn then sprintBindCaptureConn:Disconnect() sprintBindCaptureConn = nil end
    end, true)
    OnUnload(function()
        if sprintBindCaptureConn then sprintBindCaptureConn:Disconnect() sprintBindCaptureConn = nil end
    end)
end
end

-- ==================== CLIMB SPEED ====================
UI_TABS.Movement:Section("Скорость по лестницам")
-- Humanoid не имеет свойства ClimbSpeed. Вместо него временно меняем
-- WalkSpeed только в состоянии Climbing и восстанавливаем исходное значение.
local climbCfg = {
    enabled = false,
    speed = 24,
    originalWalkSpeed = nil,
    conn = nil,
}

local function climbRestore()
    local h = GetHum()
    if h and climbCfg.originalWalkSpeed ~= nil then
        h.WalkSpeed = climbCfg.originalWalkSpeed
    end
    climbCfg.originalWalkSpeed = nil
end

local function climbApply()
    local h = GetHum()
    if not h then return end

    if h:GetState() == Enum.HumanoidStateType.Climbing then
        if climbCfg.originalWalkSpeed == nil then
            climbCfg.originalWalkSpeed = h.WalkSpeed
        end
        h.WalkSpeed = climbCfg.speed
    else
        climbRestore()
    end
end

UI_TABS.Movement:Toggle("Кастомная скорость по лестницам", false, function(on)
    climbCfg.enabled = on
    if climbCfg.conn then
        climbCfg.conn:Disconnect()
        climbCfg.conn = nil
    end

    if on then
        climbCfg.conn = RunService.Heartbeat:Connect(function()
            if climbCfg.enabled then climbApply() end
        end)
    else
        climbRestore()
    end
end)

UI_TABS.Movement:Slider("Скорость карабканья", 1, 100, 24, function(v)
    climbCfg.speed = tonumber(v) or 24
    if climbCfg.enabled then climbApply() end
end)

OnUnload(function()
    climbCfg.enabled = false
    if climbCfg.conn then
        climbCfg.conn:Disconnect()
        climbCfg.conn = nil
    end
    climbRestore()
end)

local ijConn
UI_TABS.Movement:Toggle("Infinite Jump", false, function(on)
    if ijConn then ijConn:Disconnect() ijConn = nil end
    if on then
        ijConn = UIS.JumpRequest:Connect(function()
            local h = GetHum()
            if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
        end)
    end
end)
OnUnload(function() if ijConn then ijConn:Disconnect() end end)

local noclipConn
UI_TABS.Movement:Toggle("Noclip", false, function(on)
    if noclipConn then noclipConn:Disconnect() noclipConn = nil end
    if on then
        noclipConn = RunService.Stepped:Connect(function()
            local c = GetChar()
            if c then
                for _, p in ipairs(c:GetDescendants()) do
                    if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
                end
            end
        end)
    end
end)
OnUnload(function() if noclipConn then noclipConn:Disconnect() end end)

-- Wall Bypass and Ledge Grab modes removed as requested.

UI_TABS.Movement:Section("Хождение по воздуху")
local airWalkConn, airWalkPlatform = nil, nil
local airWalkY = nil
local function stopAirWalk()
    if airWalkConn then airWalkConn:Disconnect() airWalkConn = nil end
    if airWalkPlatform then
        -- Сначала отключаем столкновение, затем удаляем платформу.
        pcall(function()
            airWalkPlatform.CanCollide = false
            airWalkPlatform:Destroy()
        end)
        airWalkPlatform = nil
    end
    airWalkY = nil

    -- Убираем вертикальный импульс, который мог остаться после контакта
    -- с платформой. Горизонтальную скорость не трогаем.
    local root = GetRoot()
    if root then
        local velocity = root.AssemblyLinearVelocity
        if velocity.Y > 0 then
            root.AssemblyLinearVelocity = Vector3.new(velocity.X, 0, velocity.Z)
        end
    end
end

UI_TABS.Movement:Toggle("Ходьба по воздуху", false, function(on)
    stopAirWalk()
    if not on then return end

    local root = GetRoot()
    if not root then
        Notify("Air Walk", "Персонаж ещё не загружен.", 3, true)
        return
    end

    local platformHeight = 0.5
    local clearance = 0.2
    local function getFootPlatformY(currentRoot)
        local currentHumanoid = GetHum()
        local hipHeight = currentHumanoid and currentHumanoid.HipHeight or 2
        local feetY = currentRoot.Position.Y - hipHeight - (currentRoot.Size.Y * 0.5)
        -- Верх платформы остаётся немного НИЖЕ ступней, чтобы не толкать персонажа.
        return feetY - clearance - (platformHeight * 0.5)
    end

    airWalkY = getFootPlatformY(root)

    airWalkPlatform = Instance.new("Part")
    airWalkPlatform.Name = "SiriusAirWalkPlatform"
    airWalkPlatform.Size = Vector3.new(8, platformHeight, 8)
    airWalkPlatform.CFrame = CFrame.new(root.Position.X, airWalkY, root.Position.Z)
    airWalkPlatform.Transparency = 1
    airWalkPlatform.Anchored = true
    -- Пока игрок стоит или набирает высоту прыжком, платформа не сталкивается
    -- с персонажем. Коллизия включается только после фиксации на вершине.
    airWalkPlatform.CanCollide = false
    airWalkPlatform.CanTouch = false
    airWalkPlatform.CanQuery = true
    airWalkPlatform.CastShadow = false
    airWalkPlatform.Parent = workspace

    local jumpTracking = false
    local hasAscended = false
    airWalkConn = RunService.Stepped:Connect(function()
        if not airWalkPlatform or not airWalkPlatform.Parent then
            stopAirWalk()
            return
        end

        local currentRoot = GetRoot()
        local currentHumanoid = GetHum()
        if not currentRoot or not currentHumanoid then return end

        local state = currentHumanoid:GetState()
        local verticalSpeed = currentRoot.AssemblyLinearVelocity.Y

        if state == Enum.HumanoidStateType.Jumping and not jumpTracking then
            jumpTracking = true
            hasAscended = false
            airWalkPlatform.CanCollide = false
        end

        if jumpTracking then
            if verticalSpeed > 1 then
                hasAscended = true
                airWalkY = getFootPlatformY(currentRoot)
            elseif hasAscended then
                -- Фиксируем платформу только после реального подъёма и
                -- достижения вершины, а не в первый кадр состояния Jumping.
                airWalkY = getFootPlatformY(currentRoot)
                jumpTracking = false
                hasAscended = false
                airWalkPlatform.CanCollide = true
            end
        end

        airWalkPlatform.CFrame = CFrame.new(
            currentRoot.Position.X,
            airWalkY,
            currentRoot.Position.Z
        )
    end)
    Notify("Air Walk", "Платформа не сталкивается с персонажем в покое и включается после прыжка.", 3, true)
end)
OnUnload(stopAirWalk)

-- ==================== ANTI-TELEPORT ====================
-- Принцип: флай сам регистрирует куда он поставил Root (expectedPos).
-- PostSimulation проверяет — если Root оказался сильно дальше от expected,
-- значит кто-то ещё двигал его (сервер/скрипт). Возвращаем на expected.
-- CFrame-сигнал НЕ используется — он срабатывает на каждый шаг флая.
local antiTp = {
    enabled    = false,
    flyActive  = false,
    preConn    = nil,
    postConn   = nil,
    hpConn     = nil,
    touchConns = nil,
    deleteBtn  = nil,
    threshold  = 15,
    vThreshold = 3,
    lastDt     = 1/60,
    logLabel   = nil,
    hpMax      = 100,
}

local function antiTpInspectAndPurge()
    local TP_NAME_HINTS = {"teleport","tp","spawn","respawn","forcemove","checkpoint","zone","arena","round","lobby"}
    local function suspect(name)
        local low = name:lower()
        for _, h in ipairs(TP_NAME_HINTS) do if low:find(h,1,true) then return true end end
        return false
    end
    local deleted, serverOnly = {}, {}
    local searchRoots = {LocalPlayer:FindFirstChild("PlayerScripts"), LocalPlayer:FindFirstChild("PlayerGui"), LocalPlayer.Character}
    for _, r in ipairs(searchRoots) do
        if r then
            for _, d in ipairs(r:GetDescendants()) do
                if d:IsA("LocalScript") and d.Enabled and suspect(d.Name) then
                    pcall(function() d:Destroy() end)
                    table.insert(deleted, d.Name)
                end
            end
        end
    end
    for _, d in ipairs(workspace:GetDescendants()) do
        if (d:IsA("LocalScript") or d:IsA("Script")) and suspect(d.Name) then
            local inChar = false
            for _, p in ipairs(Players:GetPlayers()) do if p.Character and d:IsDescendantOf(p.Character) then inChar=true break end end
            if not inChar then
                if d:IsA("LocalScript") then pcall(function() d:Destroy() end) table.insert(deleted, d.Name)
                else table.insert(serverOnly, d.Name.."(сервер)") end
            end
        end
    end
    local parts = {}
    if #deleted>0 then table.insert(parts,"удалено: "..table.concat(deleted,", ")) end
    if #serverOnly>0 then table.insert(parts,table.concat(serverOnly,", ")) end
    return #parts>0 and table.concat(parts," | ") or "источник не найден"
end

local function antiTpAttachToRoot(root, hum)
    if antiTp.preConn  then antiTp.preConn:Disconnect()  antiTp.preConn  = nil end
    if antiTp.postConn then antiTp.postConn:Disconnect() antiTp.postConn = nil end
    if antiTp.hpConn   then antiTp.hpConn:Disconnect()   antiTp.hpConn   = nil end
    antiTp.hpMax = hum and hum.MaxHealth or 100

    -- Храним позицию и скорость ПОСЛЕ предыдущего кадра физики.
    -- Это то место куда игрок "должен" оказаться с учётом своей скорости.
    local prevPos = root.Position
    local prevVel = root.AssemblyLinearVelocity

    antiTp.preConn = RunService.PreSimulation:Connect(function(dt)
        if not antiTp.enabled then return end
        -- Запоминаем скорость ДО физики — она отражает то что МЫ задали (флай/ходьба).
        -- Позицию тоже фиксируем — это старт этого кадра.
        prevPos = root.Position
        prevVel = root.AssemblyLinearVelocity
        antiTp.lastDt = dt
    end)

    antiTp.postConn = RunService.PostSimulation:Connect(function()
        if not antiTp.enabled then return end

        local curPos = root.Position
        local dt = antiTp.lastDt or (1/60)

        -- Предсказанная позиция: prevPos + prevVel * dt
        -- Это куда физика сама по себе должна была нас двинуть.
        -- Если реальная позиция сильно отличается от предсказанной — кто-то вмешался.
        local predicted = prevPos + prevVel * dt
        local delta = (curPos - predicted)

        -- Проверяем только вертикаль отдельно — игра чаще всего тянет вниз.
        -- И общую дельту для резких горизонтальных телепортов.
        local vertDelta = math.abs(delta.Y)
        local totalDelta = delta.Magnitude

        -- Вертикальный порог меньше — ловим медленный снос вниз.
        -- Горизонтальный порог больше — не реагируем на рывки от физики стен и т.д.
        local vertTriggered  = vertDelta  > antiTp.vThreshold
        local totalTriggered = totalDelta > antiTp.threshold

        if vertTriggered or totalTriggered then
            -- Возвращаем на предсказанную позицию (не на prevPos — иначе тормозим движение)
            local returnPos = predicted
            pcall(function()
                root.CFrame = CFrame.new(returnPos) * CFrame.fromMatrix(Vector3.zero, root.CFrame.RightVector, root.CFrame.UpVector)
                -- Скорость сохраняем нашу (не обнуляем) — чтобы флай продолжил работать
                root.AssemblyLinearVelocity = prevVel
            end)
            local which = vertTriggered and ("↓%.1f st вертикаль"):format(vertDelta)
                       or ("→%.1f st"):format(totalDelta)
            task.spawn(function()
                local info = antiTpInspectAndPurge()
                local msg = ("Anti-TP: %s | %s"):format(which, info)
                if antiTp.logLabel then pcall(function() antiTp.logLabel.Text = msg end) end
                Notify("Anti-TP", msg:sub(1,120), 4)
            end)
        end
    end)

    -- HealthGuard + KillBrick detector
    -- Принцип: вешаем Touched на каждый BasePart персонажа.
    -- Когда что-то касается нас и HP падает — это kill brick.
    -- Восстанавливаем HP и предлагаем удалить объект.
    if hum then
        local char = hum.Parent
        local touchConns = {}
        local lastToucher = nil  -- последний объект который нас коснулся

        -- Отслеживаем касания всех частей персонажа
        local function hookTouched(part)
            local c = part.Touched:Connect(function(hit)
                if not antiTp.enabled then return end
                if not hit or not hit.Parent then return end
                -- Игнорируем части самого персонажа и других игроков
                if hit:IsDescendantOf(char) then return end
                for _, p in ipairs(Players:GetPlayers()) do
                    if p.Character and hit:IsDescendantOf(p.Character) then return end
                end
                lastToucher = hit
            end)
            table.insert(touchConns, c)
        end

        for _, desc in ipairs(char:GetDescendants()) do
            if desc:IsA("BasePart") then hookTouched(desc) end
        end

        antiTp.hpConn = hum.HealthChanged:Connect(function(hp)
            if not antiTp.enabled then return end
            local dropped = antiTp.hpMax - hp
            if dropped < antiTp.hpMax * 0.05 then return end  -- мелкий урон пропускаем

            -- Восстанавливаем HP немедленно
            pcall(function() hum.Health = antiTp.hpMax end)

            local toucher = lastToucher
            local objName = toucher and toucher.Name or "?"
            local objPath = toucher and toucher:GetFullName() or "?"

            local msg = ("Anti-TP: HP −%.0f | объект: %s"):format(dropped, objName)
            if antiTp.logLabel then
                pcall(function() antiTp.logLabel.Text = msg end)
            end

            -- Уведомление с предложением удалить
            Notify("Kill Brick обнаружен", msg .. "\nНажми кнопку ниже чтобы удалить", 8)

            -- Показываем кнопку удаления рядом с меткой
            if antiTp.logLabel and toucher and toucher.Parent then
                -- Удаляем предыдущую кнопку если была
                if antiTp.deleteBtn then
                    pcall(function() antiTp.deleteBtn:Destroy() end)
                    antiTp.deleteBtn = nil
                end
                UI_TABS.Movement:SetSection("Хождение по воздуху")
                local btn = UI_TABS.Movement:Button(("🗑 Удалить «%s»"):format(objName:sub(1, 30)), function()
                    if toucher and toucher.Parent then
                        pcall(function() toucher:Destroy() end)
                        Notify("Anti-TP", ("Удалён объект: %s"):format(objPath:sub(1, 80)), 3)
                    else
                        Notify("Anti-TP", "Объект уже не существует", 2)
                    end
                    if antiTp.deleteBtn then
                        pcall(function() antiTp.deleteBtn:Destroy() end)
                        antiTp.deleteBtn = nil
                    end
                end, true)
                antiTp.deleteBtn = btn
                -- Автоудаляем кнопку через 15 секунд
                task.delay(15, function()
                    if antiTp.deleteBtn == btn then
                        pcall(function() btn:Destroy() end)
                        antiTp.deleteBtn = nil
                    end
                end)
            end
        end)

        antiTp.touchConns = touchConns
    end
end

local function AntiTpStart()
    antiTp.enabled = true
    local root, hum = GetRoot(), GetHum()
    if root and hum then antiTpAttachToRoot(root, hum) end
end

local function AntiTpStop()
    antiTp.enabled = false
    antiTp.flyActive = false
    antiTp.expectedPos = nil
    if antiTp.preConn  then antiTp.preConn:Disconnect()  antiTp.preConn  = nil end
    if antiTp.postConn then antiTp.postConn:Disconnect() antiTp.postConn = nil end
    if antiTp.hpConn   then antiTp.hpConn:Disconnect()   antiTp.hpConn   = nil end
    if antiTp.touchConns then
        for _, c in ipairs(antiTp.touchConns) do pcall(function() c:Disconnect() end) end
        antiTp.touchConns = nil
    end
    if antiTp.deleteBtn then
        pcall(function() antiTp.deleteBtn:Destroy() end)
        antiTp.deleteBtn = nil
    end
end

OnUnload(AntiTpStop)

-- ==================== ФЛА И ПРОЧЕЕ ====================
UI_TABS.Movement:Section("Полёт и прочее")
local flySpeed = 60
local flyEnabled = false
local flyConn, flyBV, flyBG = nil, nil, nil
local flyCharConn, flyDiedConn = nil, nil  -- слушатели респавна

-- Полностью сносит моторы полёта с текущего Root (не трогает flyEnabled)
local function FlyClearMotors()
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
end

-- Выключает полёт целиком
local function StopFly()
    flyEnabled = false
    antiTp.flyActive = false
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if flyDiedConn then flyDiedConn:Disconnect() flyDiedConn = nil end
    FlyClearMotors()
    local h, r = GetHum(), GetRoot()
    if h then h.PlatformStand = false end
    if r then r.AssemblyLinearVelocity = Vector3.zero end
end

-- Инициализирует BodyVelocity и BodyGyro на текущем Root.
-- Вызывается и при первом включении, и после каждого респавна.
local function FlyAttachToCharacter()
    local h, r = GetHum(), GetRoot()
    if not (h and r) then return end

    -- Убираем старые моторы если вдруг остались
    FlyClearMotors()

    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = r

    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    flyBG.P = 9e4
    flyBG.D = 1000
    flyBG.Parent = r

    -- Сразу вешаем слушатель на смерть этого персонажа.
    -- Когда он умирает — чистим моторы, чтобы они не оставались на трупе.
    if flyDiedConn then flyDiedConn:Disconnect() flyDiedConn = nil end
    flyDiedConn = h.Died:Connect(function()
        FlyClearMotors()
        -- PlatformStand сбрасываем чтобы труп не висел колом
        pcall(function() h.PlatformStand = false end)
    end)
end

-- Слайдер порога и лог Anti-TP (общие для всех флаев)
antiTp.logLabel = UI_TABS.Movement:Label("Anti-TP: ожидание...")
UI_TABS.Movement:Slider("Anti-TP: горизонтальный порог (studs)", 5, 60, 15, function(v)
    antiTp.threshold = v
end, 1)
UI_TABS.Movement:Slider("Anti-TP: вертикальный порог (studs)", 1, 15, 3, function(v)
    antiTp.vThreshold = v
end, 1)
UI_TABS.Movement:Toggle("Anti-Teleport (активен во всех флаях)", false, function(on)
    if on then
        -- Запускаем сразу — не ждём флай, работает всегда пока тоггл включён
        AntiTpStart()
        if antiTp.logLabel then antiTp.logLabel.Text = "Anti-TP: активен" end
    else
        AntiTpStop()
        if antiTp.logLabel then antiTp.logLabel.Text = "Anti-TP: выключен" end
    end
end)

UI_TABS.Movement:Toggle("Fly (WASD + Space / Shift)", false, function(on)
    StopFly()
    if not on then return end
    flyEnabled = true
    antiTp.flyActive = true

    -- Подключаемся к CharacterAdded — при каждом респавне переинициализируем полёт
    if flyCharConn then flyCharConn:Disconnect() flyCharConn = nil end
    flyCharConn = LocalPlayer.CharacterAdded:Connect(function()
        if not flyEnabled then return end
        task.wait()
        local r = LocalPlayer.Character and LocalPlayer.Character:WaitForChild("HumanoidRootPart", 4)
        if r and flyEnabled then
            FlyAttachToCharacter()
            -- Переприкрепляем Anti-TP к новому Root/Humanoid после респавна
            if antiTp.enabled then
                local h = GetHum()
                if h then antiTpAttachToRoot(r, h) end
            end
        end
    end)

    -- Немедленно инициализируем на текущем персонаже
    FlyAttachToCharacter()
    if antiTp.enabled then
        local h, r = GetHum(), GetRoot()
        if h and r then antiTpAttachToRoot(r, h) end
    end
    flyConn = RunService.Heartbeat:Connect(function()
        local h, r = GetHum(), GetRoot()
        if not (h and r) then return end
        local cam = workspace.CurrentCamera

        -- Если Root сменился (не должно случаться, но защита на всякий случай),
        -- переприкрепляем моторы не дожидаясь CharacterAdded
        if flyBV and flyBV.Parent ~= r then
            FlyAttachToCharacter()
            return
        end
        if not flyBV or not flyBG then return end

        h.PlatformStand = true

        local dir = Vector3.zero
        if UIS.TouchEnabled and not UIS.KeyboardEnabled then
            dir = h.MoveDirection
            if h.Jump then dir += Vector3.yAxis end
        else
            if UIS:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
            if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.yAxis end
        end
        flyBV.Velocity = dir.Magnitude > 0 and dir.Unit * flySpeed or Vector3.zero
        flyBG.CFrame = cam.CFrame
    end)
end)
OnUnload(function()
    if flyCharConn then flyCharConn:Disconnect() flyCharConn = nil end
    StopFly()
end)
UI_TABS.Movement:Slider("Скорость полёта", 10, 300, 60, function(v) flySpeed = v end)

UI_TABS.Movement:Section("Дополнительные режимы полёта")
-- Общий контроллер исключает одновременную работу нескольких дополнительных режимов.
local extraFlyMode, extraFlyConn = nil, nil
local extraFlySpeed = 60
local extraFlyMover = nil
local function StopExtraFly()
    antiTp.flyActive = flyEnabled  -- если основной флай ещё активен, не снимаем флаг
    if extraFlyConn then
        extraFlyConn:Disconnect()
        extraFlyConn = nil
    end

    if extraFlyMover then
        pcall(function()
            extraFlyMover.Velocity = Vector3.zero
            extraFlyMover:Destroy()
        end)
        extraFlyMover = nil
    end

    local root = GetRoot()
    local humanoid = GetHum()
    if root then
        -- Remove any stale mover left by an interrupted toggle/script reload.
        for _, child in ipairs(root:GetChildren()) do
            if child.Name == "SiriusExtraFlyVelocity" then
                pcall(function() child:Destroy() end)
            end
        end
        root.Anchored = false
        local velocity = root.AssemblyLinearVelocity
        -- Do not freeze the character at zero vertical speed: restore gravity.
        root.AssemblyLinearVelocity = Vector3.new(velocity.X, math.min(velocity.Y, -2), velocity.Z)
    end
    if humanoid then
        humanoid.PlatformStand = false
        humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
    end
    extraFlyMode = nil
end

local function StartExtraFly(mode)
    StopExtraFly()
    extraFlyMode = mode
    antiTp.flyActive = true
    local humanoid, root = GetHum(), GetRoot()
    if not root then return end

    -- BodyVelocity удерживает заданную скорость и компенсирует гравитацию,
    -- иначе персонаж постепенно проседает между обновлениями Heartbeat.
    extraFlyMover = Instance.new("BodyVelocity")
    extraFlyMover.Name = "SiriusExtraFlyVelocity"
    extraFlyMover.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    extraFlyMover.P = 1e5
    extraFlyMover.Velocity = Vector3.zero
    extraFlyMover.Parent = root

    extraFlyConn = RunService.Heartbeat:Connect(function(dt)
        local h, currentRoot = GetHum(), GetRoot()
        local camera = workspace.CurrentCamera
        if not h or not currentRoot or not camera or not extraFlyMover then return end

        local look = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
        local right = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z)
        if look.Magnitude > 0.001 then look = look.Unit end
        if right.Magnitude > 0.001 then right = right.Unit end

        local move = Vector3.zero
        if UIS.TouchEnabled and not UIS.KeyboardEnabled then
            local md = h.MoveDirection
            move = Vector3.new(md.X, 0, md.Z)
        else
            if UIS:IsKeyDown(Enum.KeyCode.W) then move += look end
            if UIS:IsKeyDown(Enum.KeyCode.S) then move -= look end
            if UIS:IsKeyDown(Enum.KeyCode.D) then move += right end
            if UIS:IsKeyDown(Enum.KeyCode.A) then move -= right end
        end

        local vertical = 0
        if UIS:IsKeyDown(Enum.KeyCode.Space) then vertical += 1 end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then vertical -= 1 end
        local horizontal = move.Magnitude > 0.001 and move.Unit * extraFlySpeed or Vector3.zero

        if mode == "Glide" then
            local currentVelocity = currentRoot.AssemblyLinearVelocity
            extraFlyMover.Velocity = Vector3.new(horizontal.X, math.max(currentVelocity.Y, -8), horizontal.Z)
        else
            extraFlyMover.Velocity = Vector3.new(horizontal.X, vertical * extraFlySpeed, horizontal.Z)
        end

        if look.Magnitude > 0.001 then
            currentRoot.CFrame = CFrame.lookAt(currentRoot.Position, currentRoot.Position + look)
        end
    end)
end

UI_TABS.Movement:Toggle("Glide (планирование)", false, function(on)
    if on then StartExtraFly("Glide") else StopExtraFly() end
end)
UI_TABS.Movement:Toggle("Jetpack (Space вверх)", false, function(on)
    if on then StartExtraFly("Jetpack") else StopExtraFly() end
end)
UI_TABS.Movement:Toggle("Velocity Fly", false, function(on)
    if on then StartExtraFly("Velocity") else StopExtraFly() end
end)
UI_TABS.Movement:Slider("Скорость дополнительных полётов", 10, 250, 60, function(v)
    extraFlySpeed = v
end)
OnUnload(StopExtraFly)

-- CFrame Fly: BodyVelocity компенсирует гравитацию, а CFrame задаёт
-- точное положение и поворот персонажа по горизонтальному направлению камеры.
local cframeFlySpeed, cframeFlyConn = 60, nil
local cframeOldAutoRotate, cframeOldJumping = nil, nil
local cframeFlyMover = nil
local function StopCFrameFly()
    antiTp.flyActive = flyEnabled or (extraFlyMode ~= nil)
    if cframeFlyConn then
        cframeFlyConn:Disconnect()
        cframeFlyConn = nil
    end
    if cframeFlyMover then cframeFlyMover:Destroy() cframeFlyMover = nil end
    local humanoid, root = GetHum(), GetRoot()
    if humanoid then
        if cframeOldAutoRotate ~= nil then humanoid.AutoRotate = cframeOldAutoRotate end
        if cframeOldJumping ~= nil then
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, cframeOldJumping)
        end
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
    cframeOldAutoRotate, cframeOldJumping = nil, nil
    if root then root.AssemblyLinearVelocity = Vector3.zero end
end

UI_TABS.Movement:Toggle("CFrame Fly (WASD + Space / Shift)", false, function(on)
    StopCFrameFly()
    if not on then return end

    local humanoid, root = GetHum(), GetRoot()
    if not (humanoid and root) then return end
    cframeOldAutoRotate = humanoid.AutoRotate
    cframeOldJumping = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping)
    humanoid.AutoRotate = false
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
    humanoid:ChangeState(Enum.HumanoidStateType.Physics)

    cframeFlyMover = Instance.new("BodyVelocity")
    cframeFlyMover.Name = "SiriusCFrameFlyVelocity"
    cframeFlyMover.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    cframeFlyMover.P = 1e5
    cframeFlyMover.Velocity = Vector3.zero
    cframeFlyMover.Parent = root
    antiTp.flyActive = true

    cframeFlyConn = RunService.RenderStepped:Connect(function(dt)
        local h, currentRoot = GetHum(), GetRoot()
        local camera = workspace.CurrentCamera
        if not (h and currentRoot and camera and cframeFlyMover) then return end

        local cameraLook = camera.CFrame.LookVector
        local look = Vector3.new(cameraLook.X, 0, cameraLook.Z)
        local right = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z)
        if look.Magnitude > 0.001 then look = look.Unit end
        if right.Magnitude > 0.001 then right = right.Unit end

        local direction = Vector3.zero
        if UIS.TouchEnabled and not UIS.KeyboardEnabled then
            local md = h.MoveDirection
            direction = Vector3.new(md.X, 0, md.Z)
            if h.Jump then direction += Vector3.yAxis end
        else
            if UIS:IsKeyDown(Enum.KeyCode.W) then direction += look end
            if UIS:IsKeyDown(Enum.KeyCode.S) then direction -= look end
            if UIS:IsKeyDown(Enum.KeyCode.D) then direction += right end
            if UIS:IsKeyDown(Enum.KeyCode.A) then direction -= right end
            if UIS:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.yAxis end
            if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then direction -= Vector3.yAxis end
        end

        local delta = Vector3.zero
        if direction.Magnitude > 0.001 then
            delta = direction.Unit * cframeFlySpeed * math.clamp(dt, 0, 0.05)
        end
        local newPosition = currentRoot.Position + delta
        cframeFlyMover.Velocity = Vector3.zero
        if look.Magnitude > 0.001 then
            currentRoot.CFrame = CFrame.lookAt(newPosition, newPosition + look)
        else
            currentRoot.CFrame = CFrame.new(newPosition)
        end
        if h:GetState() ~= Enum.HumanoidStateType.Physics then
            h:ChangeState(Enum.HumanoidStateType.Physics)
        end
    end)
end)
OnUnload(StopCFrameFly)
UI_TABS.Movement:Slider("Скорость CFrame Fly", 10, 300, 60, function(v)
    cframeFlySpeed = v
end)

local origGravity = workspace.Gravity
local gravitySliderValue = math.floor(origGravity)


MovementState.ApplyGravity = function()
    if MovementState.zeroGravityEnabled then
        workspace.Gravity = 0
    elseif MovementState.x4GravityEnabled then
        workspace.Gravity = 785
    else
        workspace.Gravity = gravitySliderValue
    end
end

UI_TABS.Movement:Slider("Гравитация", 0, 400, gravitySliderValue, function(v)
    gravitySliderValue = v
    MovementState.ApplyGravity()
end)

UI_TABS.Movement:Button("Сбросить гравитацию", function()
    MovementState.zeroGravityEnabled = false
    MovementState.x4GravityEnabled = false
    gravitySliderValue = origGravity
    workspace.Gravity = origGravity
    Notify("Гравитация", "Восстановлено исходное значение: " .. tostring(origGravity), 3)
end)

OnUnload(function()
    MovementState.zeroGravityEnabled, MovementState.x4GravityEnabled = false, false
    gravitySliderValue = origGravity
    workspace.Gravity = origGravity
end)

local ctpConn
UI_TABS.Movement:Toggle("Click TP (Ctrl + ЛКМ)", false, function(on)
    if ctpConn then ctpConn:Disconnect() ctpConn = nil end
    if not on then return end
    ctpConn = UIS.InputBegan:Connect(function(i, gpe)
        if gpe then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1 and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
            local r, m = GetRoot(), LocalPlayer:GetMouse()
            if r and m.Hit then r.CFrame = CFrame.new(m.Hit.Position + Vector3.new(0, 3, 0)) end
        end
    end)
end)
OnUnload(function() if ctpConn then ctpConn:Disconnect() end end)
UI_TABS.Movement:Button("Сесть / встать", function()
    local h = GetHum()
    if h then h.Sit = not h.Sit end
end)
UI_TABS.Movement:Button("Сбросить персонажа", function()
    local h = GetHum()
    if h then h.Health = 0 end
end)

UI_TABS.Movement:Section("Следование за игроком")
local followName, followDist, followConn, followTg = "", 4, nil, nil
local function findPlayer(q)
    q = string.lower(q or "")
    if q == "" then return nil end
    local best
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            local n, d = string.lower(p.Name), string.lower(p.DisplayName)
            if n == q or d == q then return p end
            if not best and (string.sub(n, 1, #q) == q or string.sub(d, 1, #q) == q) then best = p end
        end
    end
    return best
end
UI_TABS.Movement:Input("Ник игрока", "часть ника...", function(t) followName = t end)
UI_TABS.Movement:Slider("Дистанция", 2, 20, 4, function(v) followDist = v end)
followTg = UI_TABS.Movement:Toggle("Следовать за игроком", false, function(on)
    if followConn then followConn:Disconnect() followConn = nil end
    if not on then return end
    local target = findPlayer(followName)
    if not target then
        Notify("Follow", "Игрок не найден", 3, true)
        task.defer(function() if followTg then followTg:Set(false, true) end end)
        return
    end
    Notify("Follow", "Следую за " .. target.Name, 2)
    followConn = RunService.Heartbeat:Connect(function()
        if not target.Parent then
            followConn:Disconnect() followConn = nil
            if followTg then followTg:Set(false, true) end
            return
        end
        local h, r = GetHum(), GetRoot()
        local tr = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if not (h and r and tr) then return end
        if (r.Position - tr.Position).Magnitude > followDist + 1 then
            h:MoveTo(tr.Position)
            if tr.Position.Y - r.Position.Y > 3 then h.Jump = true end
        end
    end)
end)
OnUnload(function() if followConn then followConn:Disconnect() end end)
UI_TABS.Movement:Button("Телепорт к игроку", function()
    local target = findPlayer(followName)
    local r = GetRoot()
    local tr = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if r and tr then r.CFrame = tr.CFrame * CFrame.new(0, 0, 3) else error("игрок не найден", 0) end
end)


UI_TABS.Movement:Section("Продвинутое передвижение")
UI_TABS.Movement:Toggle("Speed Hack (множитель скорости)", false, function(on)
    local h = GetHum()
    if on and h and not movementOverrideActive and not sprintBaseSpeed then
        baseWalkSpeed = h.WalkSpeed
    end
    speedHack.on = on
end)
OnUnload(function()
    speedHack.on = false
    sprint.enabled = false
    sprint.holding = false
    local h = GetHum()
    if h then h.WalkSpeed = speedOn and speedVal or baseWalkSpeed end
    sprintBaseSpeed = nil
    sprintHumanoid = nil
end)
UI_TABS.Movement:Slider("Множитель скорости", 1, 10, 1.5, function(v)
    speedHack.mult = v
end, 1)

local swimConn, swimBV
local swimSpeed = 35
local function stopSwimFly()
    if swimConn then swimConn:Disconnect() swimConn = nil end
    if swimBV then swimBV:Destroy() swimBV = nil end
end
UI_TABS.Movement:Toggle("Swim Fly (летать в воде/воздухе)", false, function(on)
    stopSwimFly()
    if not on then return end

    swimConn = RunService.Heartbeat:Connect(function()
        local h, r = GetHum(), GetRoot()
        if not (h and r and h.Health > 0) then
            if swimBV then swimBV:Destroy() swimBV = nil end
            return
        end

        if not swimBV or swimBV.Parent ~= r then
            if swimBV then swimBV:Destroy() end
            swimBV = Instance.new("BodyVelocity")
            swimBV.Name = "SiriusSwimFlyVelocity"
            swimBV.MaxForce = Vector3.new(1e6, 1e6, 1e6)
            swimBV.P = 1e4
            swimBV.Velocity = Vector3.zero
            swimBV.Parent = r
        end

        local cam = workspace.CurrentCamera
        local direction = Vector3.zero
        if UIS.TouchEnabled and not UIS.KeyboardEnabled then
            direction = h.MoveDirection
            if h.Jump then direction += Vector3.yAxis end
        elseif cam then
            if UIS:IsKeyDown(Enum.KeyCode.W) then direction += cam.CFrame.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.S) then direction -= cam.CFrame.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.D) then direction += cam.CFrame.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.A) then direction -= cam.CFrame.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.yAxis end
            if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then direction -= Vector3.yAxis end
        end
        swimBV.Velocity = direction.Magnitude > 0.01 and direction.Unit * swimSpeed or Vector3.zero
    end)
end)
OnUnload(stopSwimFly)
UI_TABS.Movement:Slider("Скорость Swim Fly", 10, 150, 35, function(v) swimSpeed = v end)

local longJumpConn
local longJumpMultiplier = 1.6
UI_TABS.Movement:Toggle("Long Jump (ускорение при прыжке)", false, function(on)
    if longJumpConn then longJumpConn:Disconnect() longJumpConn = nil end
    if not on then return end

    local wasAirborne = false
    local boostDirection = Vector3.zero
    local boostedThisJump = false
    longJumpConn = RunService.Heartbeat:Connect(function()
        local r, h = GetRoot(), GetHum()
        if not (r and h and h.Health > 0) then
            wasAirborne, boostedThisJump = false, false
            boostDirection = Vector3.zero
            return
        end

        local airborne = h.FloorMaterial == Enum.Material.Air
        local move = h.MoveDirection

        -- Запоминаем направление, пока игрок ещё на земле, чтобы не потерять
        -- ввод в первый кадр прыжка.
        if not airborne and move.Magnitude > 0.05 then
            boostDirection = move.Unit
            boostedThisJump = false
        end

        if airborne and not wasAirborne and not boostedThisJump then
            local velocity = r.AssemblyLinearVelocity
            local horizontal = Vector3.new(velocity.X, 0, velocity.Z)
            local direction = move.Magnitude > 0.05 and move.Unit or boostDirection
            if direction.Magnitude > 0.05 then
                local targetSpeed = math.max(horizontal.Magnitude, h.WalkSpeed) * longJumpMultiplier
                local boosted = direction.Unit * targetSpeed
                r.AssemblyLinearVelocity = Vector3.new(boosted.X, velocity.Y, boosted.Z)
                boostedThisJump = true
            end
        end

        wasAirborne = airborne
    end)
end)
OnUnload(function() if longJumpConn then longJumpConn:Disconnect() longJumpConn = nil end end)
UI_TABS.Movement:Slider("Множитель Long Jump", 1.1, 3, 1.6, function(v) longJumpMultiplier = v end, 1)

do -- Isolate auto-movement locals to stay below Luau register limit
UI_TABS.Movement:Section("Авто-движение")

-- Выполняем Move после стандартного PlayerModule, иначе его управление
-- может перезаписать направление, заданное через Heartbeat.
-- Store shared identifiers and cleanup callbacks outside the main chunk's
-- local-register pool. This section is already close to Luau's 200-local limit.
ExecutorEnv.SiriusMoveStepNames = ExecutorEnv.SiriusMoveStepNames or {
    autoWalk = "SiriusLoader_AutoWalkStep",
    circleMove = "SiriusLoader_CircleMoveStep"
}

ExecutorEnv.SiriusStopAutoWalk = function()
    pcall(function()
        RunService:UnbindFromRenderStep(ExecutorEnv.SiriusMoveStepNames.autoWalk)
    end)
end

UI_TABS.Movement:Toggle("Авто-бег (вперёд)", false, function(on)
    ExecutorEnv.SiriusStopAutoWalk()
    if not on then
        local h = GetHum()
        if h then h:Move(Vector3.zero, false) end
        return
    end

    RunService:BindToRenderStep(ExecutorEnv.SiriusMoveStepNames.autoWalk, Enum.RenderPriority.Character.Value + 1, function()
        local h = GetHum()
        local cam = workspace.CurrentCamera
        if not (h and cam) then return end

        -- Убираем вертикальную составляющую, чтобы взгляд вверх/вниз
        -- не обнулял или не менял направление наземного движения.
        local look = cam.CFrame.LookVector
        local direction = Vector3.new(look.X, 0, look.Z)
        if direction.Magnitude > 0.001 then
            h:Move(direction.Unit, false)
        else
            h:Move(Vector3.zero, false)
        end
    end)
end)
OnUnload(function() ExecutorEnv.SiriusStopAutoWalk() end)

-- Храним параметры кругового движения в окружении executor,
-- чтобы не занимать дополнительные локальные регистры основного chunk.
ExecutorEnv.SiriusCircleMoveState = ExecutorEnv.SiriusCircleMoveState or { angle = 0, radius = 8, speed = 2 }
local function StopCircleMove()
    pcall(function() RunService:UnbindFromRenderStep(ExecutorEnv.SiriusMoveStepNames.circleMove) end)
    local h = GetHum()
    if h then h:Move(Vector3.zero, false) end
end

UI_TABS.Movement:Toggle("Круговое движение", false, function(on)
    StopCircleMove()
    ExecutorEnv.SiriusCircleMoveState.angle = 0
    if not on then return end

    local center = GetRoot() and GetRoot().Position
    if not center then return end

    RunService:BindToRenderStep(ExecutorEnv.SiriusMoveStepNames.circleMove, Enum.RenderPriority.Character.Value + 1, function(dt)
        local h, root = GetHum(), GetRoot()
        if not (h and root and h.Health > 0) then return end

        local state = ExecutorEnv.SiriusCircleMoveState
        local deltaTime = math.clamp(tonumber(dt) or 0, 0, 0.05)
        local radius = math.max(0.5, tonumber(state.radius) or 8)
        local angularSpeed = math.max(0, tonumber(state.speed) or 2)
        state.angle = (state.angle + deltaTime * angularSpeed) % (math.pi * 2)

        -- Плавное движение по касательной вместо постоянной погони за
        -- быстро смещающейся точкой окружности. На малом радиусе скорость
        -- по касательной автоматически уменьшается.
        local radialOffset = Vector3.new(root.Position.X - center.X, 0, root.Position.Z - center.Z)
        local distance = radialOffset.Magnitude
        local radial = distance > 0.001 and radialOffset.Unit
            or Vector3.new(math.cos(state.angle), 0, math.sin(state.angle))
        local tangent = Vector3.new(-radial.Z, 0, radial.X)

        local radialCorrection = math.clamp((radius - distance) * 1.8, -6, 6)
        local desiredVelocity = tangent * (angularSpeed * radius) + radial * radialCorrection
        local walkSpeed = math.max(tonumber(h.WalkSpeed) or 16, 1)
        local moveVector = desiredVelocity / walkSpeed
        if moveVector.Magnitude > 1 then moveVector = moveVector.Unit end

        if moveVector.Magnitude > 0.01 then
            h:Move(moveVector, false)
        else
            h:Move(Vector3.zero, false)
        end
    end)
end)
UI_TABS.Movement:Slider("Радиус кругового движения", 2, 40, 8, function(v) ExecutorEnv.SiriusCircleMoveState.radius = v end)
UI_TABS.Movement:Slider("Скорость кругового движения", 0.2, 8, 2, function(v) ExecutorEnv.SiriusCircleMoveState.speed = v end)
OnUnload(StopCircleMove)
end -- End auto-movement scope

end -- End first Movement scope; release local registers

do
UI_TABS.Movement:Section("Трюки с физикой")
local moonConn
UI_TABS.Movement:Toggle("Moon Walk (обратное управление)", false, function(on)
    if moonConn then moonConn:Disconnect() moonConn = nil end
    if not on then return end
    moonConn = RunService.Heartbeat:Connect(function()
        local r, h = GetRoot(), GetHum()
        if not (r and h) then return end
        local md = h.MoveDirection
        if md.Magnitude > 0.1 then
            local spd = math.max(tonumber(h.WalkSpeed) or 16, 1)
            r.AssemblyLinearVelocity = Vector3.new(-md.X * spd, r.AssemblyLinearVelocity.Y, -md.Z * spd)
        end
    end)
end)
OnUnload(function() if moonConn then moonConn:Disconnect() end end)

-- Удалён дублирующий Glide: оставлен единый Glide на базе StartExtraFly.

local jetConn, jetInputBegan, jetInputEnded, jetCharacterConn = nil, nil, nil, nil
local jetForce = 55
local jetEnabled, jetSpaceHeld = false, false
local function StopJetpack()
    jetEnabled = false
    jetSpaceHeld = false
    if jetConn then jetConn:Disconnect() jetConn = nil end
    if jetInputBegan then jetInputBegan:Disconnect() jetInputBegan = nil end
    if jetInputEnded then jetInputEnded:Disconnect() jetInputEnded = nil end
    if jetCharacterConn then jetCharacterConn:Disconnect() jetCharacterConn = nil end
end

UI_TABS.Movement:Toggle("Jetpack (держи Space в воздухе)", false, function(on)
    StopJetpack()
    if not on then return end
    jetEnabled = true

    -- Keyboard input is tracked explicitly instead of polling IsKeyDown every frame.
    jetInputBegan = UIS.InputBegan:Connect(function(input, gameProcessed)
        if input.KeyCode == Enum.KeyCode.Space and not gameProcessed then
            jetSpaceHeld = true
        end
    end)
    jetInputEnded = UIS.InputEnded:Connect(function(input)
        if input.KeyCode == Enum.KeyCode.Space then
            jetSpaceHeld = false
        end
    end)

    jetConn = RunService.Heartbeat:Connect(function(dt)
        if not jetEnabled then return end
        local h, root = GetHum(), GetRoot()
        if not (h and root and h.Health > 0) then return end

        local onTouchDevice = UIS.TouchEnabled and not UIS.KeyboardEnabled
        local jumpHeld = onTouchDevice and h.Jump or jetSpaceHeld
        local state = h:GetState()
        local inAir = h.FloorMaterial == Enum.Material.Air
            or state == Enum.HumanoidStateType.Jumping
            or state == Enum.HumanoidStateType.Freefall
            or state == Enum.HumanoidStateType.FallingDown

        if inAir and jumpHeld then
            local velocity = root.AssemblyLinearVelocity
            local step = math.clamp(tonumber(dt) or 0, 0, 0.05)
            local lift = jetForce * step
            root.AssemblyLinearVelocity = Vector3.new(
                velocity.X,
                math.clamp(velocity.Y + lift, -25, 55),
                velocity.Z
            )
        end
    end)

    jetCharacterConn = LocalPlayer.CharacterAdded:Connect(function()
        jetSpaceHeld = false
    end)
end)
UI_TABS.Movement:Slider("Сила Jetpack", 10, 120, 55, function(v) jetForce = tonumber(v) or 55 end)
OnUnload(StopJetpack)

UI_TABS.Movement:Section("Телепорты и маркеры")
local markers = {}
local markerName = "home"
UI_TABS.Movement:Input("Имя маркера", "home", function(t) markerName = t ~= "" and t or "home" end)
UI_TABS.Movement:Button("📍 Поставить маркер", function()
    local r = GetRoot()
    if not r then error("персонаж не найден", 0) end
    markers[markerName] = r.CFrame
    Notify("Маркер", "'" .. markerName .. "' сохранён", 2)
end)
UI_TABS.Movement:Button("↩ TP к маркеру", function()
    local r = GetRoot()
    if not (r and markers[markerName]) then error("маркер '" .. markerName .. "' не найден", 0) end
    r.CFrame = markers[markerName]
end)
UI_TABS.Movement:Button("📋 Список маркеров", function()
    local names = {}
    for k in pairs(markers) do table.insert(names, k) end
    Notify("Маркеры", #names > 0 and table.concat(names, ", ") or "пусто", 4, true)
end)

local warpConn, warpEnabled = nil, false
local warpTarget = Vector3.new(0, 50, 0)
local warpInterval = 0.25
local warpPhase = 0
local warpElapsed = 0
local warpReturnCFrame = nil

local function StopWarpLoop()
    warpEnabled = false
    warpPhase = 0
    warpElapsed = 0
    if warpConn then warpConn:Disconnect() warpConn = nil end
    warpReturnCFrame = nil
end

UI_TABS.Movement:Input("Координаты Warp X,Y,Z", "X,Y,Z", function(value)
    local x, y, z = tostring(value):match("^%s*(-?[%d%.]+)%s*,%s*(-?[%d%.]+)%s*,%s*(-?[%d%.]+)%s*$")
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if x and y and z and math.abs(x) < 100000 and math.abs(y) < 100000 and math.abs(z) < 100000 then
        warpTarget = Vector3.new(x, y, z)
    else
        Notify("Warp Loop", "Введи координаты в формате X,Y,Z", 3, true)
    end
end)
UI_TABS.Movement:Slider("Интервал Warp Loop (сек)", 0.1, 2, 0.25, function(v)
    warpInterval = v
end)

UI_TABS.Movement:Toggle("Warp Loop (туда и обратно)", false, function(on)
    StopWarpLoop()
    if not on then return end
    if not GetRoot() then
        Notify("Warp Loop", "Персонаж не найден", 3, true)
        return
    end

    warpEnabled = true
    warpConn = RunService.Heartbeat:Connect(function(dt)
        if not warpEnabled then return end
        local root = GetRoot()
        if not root then
            warpReturnCFrame = nil
            warpPhase = 0
            return
        end

        warpElapsed += math.clamp(dt or 0, 0, 0.1)
        if warpElapsed < warpInterval then return end
        warpElapsed = 0

        if warpPhase == 0 then
            warpReturnCFrame = root.CFrame
            root.CFrame = CFrame.new(warpTarget) * warpReturnCFrame.Rotation
            warpPhase = 1
        else
            if warpReturnCFrame then
                root.CFrame = warpReturnCFrame
            end
            warpReturnCFrame = nil
            warpPhase = 0
        end
    end)
end)
OnUnload(StopWarpLoop)

end -- End second Movement scope; release local registers

UI_TABS.Movement:Section("Нативные аналоги внешних скриптов")
UI_TABS.Movement:Label("Fly, телепорт к игроку и Click TP уже реализованы внутри SiriusLoader.")
local wallHopConnection
local function setWallHopEnabled(enabled)
    if wallHopConnection then
        pcall(function() wallHopConnection:Disconnect() end)
        wallHopConnection = nil
    end
    if not enabled then return end

    wallHopConnection = UIS.JumpRequest:Connect(function()
        local humanoid, root = GetHum(), GetRoot()
        if not (humanoid and root) or humanoid.FloorMaterial ~= Enum.Material.Air then return end

        local moveDirection = humanoid.MoveDirection
        if moveDirection.Magnitude < 0.1 then moveDirection = root.CFrame.LookVector end
        moveDirection = Vector3.new(moveDirection.X, 0, moveDirection.Z)
        if moveDirection.Magnitude < 0.1 then return end

        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {LocalPlayer.Character}

        local directions = {
            moveDirection.Unit,
            root.CFrame.RightVector,
            -root.CFrame.RightVector,
        }
        local nearestHit
        local nearestDistance = 3.5
        for _, direction in ipairs(directions) do
            local horizontal = Vector3.new(direction.X, 0, direction.Z)
            if horizontal.Magnitude > 0.1 then
                local result = workspace:Raycast(root.Position, horizontal.Unit * 3.5, params)
                if result and result.Distance < nearestDistance then
                    nearestHit = result
                    nearestDistance = result.Distance
                end
            end
        end

        if nearestHit then
            local normal = nearestHit.Normal
            local velocity = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(
                normal.X * 42,
                math.max(velocity.Y, 48),
                normal.Z * 42
            )
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
end
UI_TABS.Movement:Toggle("WallHop · встроенный", false, setWallHopEnabled)
OnUnload(function()
    if wallHopConnection then
        pcall(function() wallHopConnection:Disconnect() end)
        wallHopConnection = nil
    end
end)

end)()
-- ==================== VISUALS MODULE ====================
;(function()
UI_TABS.Visuals:Section("Встроенные визуальные пресеты")
local siriusVisualPresets = {}

local function clearSiriusVisualPreset(key)
    local effects = siriusVisualPresets[key]
    if effects then
        for _, effect in ipairs(effects) do
            pcall(function() effect:Destroy() end)
        end
    end
    siriusVisualPresets[key] = nil
end

local function setSiriusVisualPreset(key, enabled, definitions)
    clearSiriusVisualPreset(key)
    if not enabled then return end

    local created = {}
    for _, definition in ipairs(definitions) do
        local ok, effect = pcall(Instance.new, definition.Class)
        if ok and effect then
            effect.Name = "SiriusNative_" .. key .. "_" .. definition.Class
            local propertiesOk = pcall(function()
                for property, value in pairs(definition.Properties) do
                    effect[property] = value
                end
                effect.Parent = Lighting
            end)
            if propertiesOk then
                table.insert(created, effect)
            else
                pcall(function() effect:Destroy() end)
            end
        end
    end
    siriusVisualPresets[key] = created
end

UI_TABS.Visuals:Toggle("Celestial · Sirius", false, function(enabled)
    setSiriusVisualPreset("Celestial", enabled, {
        {Class = "ColorCorrectionEffect", Properties = {
            Saturation = 0.18, Contrast = 0.12, Brightness = 0.025,
            TintColor = Color3.fromRGB(190, 210, 255),
        }},
        {Class = "BloomEffect", Properties = {Intensity = 0.28, Size = 24, Threshold = 0.78}},
        {Class = "SunRaysEffect", Properties = {Intensity = 0.08, Spread = 0.7}},
    })
end)

UI_TABS.Visuals:Toggle("Soft Shader · Sirius", false, function(enabled)
    setSiriusVisualPreset("SoftShader", enabled, {
        {Class = "ColorCorrectionEffect", Properties = {
            Saturation = -0.06, Contrast = 0.16, Brightness = 0.015,
            TintColor = Color3.fromRGB(235, 240, 255),
        }},
        {Class = "BloomEffect", Properties = {Intensity = 0.12, Size = 18, Threshold = 0.9}},
        {Class = "DepthOfFieldEffect", Properties = {
            FarIntensity = 0.08, FocusDistance = 30, InFocusRadius = 25, NearIntensity = 0.04,
        }},
    })
end)

OnUnload(function()
    clearSiriusVisualPreset("Celestial")
    clearSiriusVisualPreset("SoftShader")
end)

UI_TABS.Visuals:Section("Освещение")
local fbSaved
UI_TABS.Visuals:Toggle(VisualText("Полная яркость", "Fullbright"), false, function(on)
    if on then
        fbSaved = {Lighting.Brightness, Lighting.FogEnd, Lighting.OutdoorAmbient}
        Lighting.Brightness = 2
        Lighting.FogEnd = 1e6
        Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
    elseif fbSaved then
        Lighting.Brightness, Lighting.FogEnd, Lighting.OutdoorAmbient = fbSaved[1], fbSaved[2], fbSaved[3]
        fbSaved = nil
    end
end)
local timeSlider
timeSlider = UI_TABS.Visuals:Slider("Время суток", 0, 24, math.floor(Lighting.ClockTime), function(v)
    Lighting.ClockTime = v
    if lockedTime then lockedTime = v end
end)
local function setTime(t)
    Lighting.ClockTime = t
    timeSlider:Set(t)
    if lockedTime then lockedTime = t end
end
UI_TABS.Visuals:Button("☀ День", function() setTime(14) end)
UI_TABS.Visuals:Button("🌙 Ночь", function() setTime(0) end)
UI_TABS.Visuals:Toggle("Зафиксировать время", false, function(on)
    lockedTime = on and Lighting.ClockTime or nil
end)
Add(RunService.Heartbeat:Connect(function()
    if lockedTime and Lighting.ClockTime ~= lockedTime then Lighting.ClockTime = lockedTime end
end))
UI_TABS.Visuals:Slider("Поле зрения (FOV)", 30, 120, math.floor(Camera.FieldOfView), function(v) workspace.CurrentCamera.FieldOfView = v end)

local rainConn, rainFolder, rainSound, rainSaved
local rainIndoorOnly = true
UI_TABS.Visuals:Toggle(VisualText("Отключать дождь в помещении", "Disable rain indoors"), true, function(on)
    rainIndoorOnly = on
end, true)
UI_TABS.Visuals:Toggle(VisualText("Дождевая атмосфера", "Rain Atmosphere"), false, function(on)
    if rainConn then rainConn:Disconnect() rainConn = nil end
    if rainFolder then rainFolder:Destroy() rainFolder = nil end
    if rainSound then rainSound:Destroy() rainSound = nil end
    if not on then
        if rainSaved then
            Lighting.Brightness, Lighting.OutdoorAmbient = rainSaved[1], rainSaved[2]
            rainSaved = nil
        end
        return
    end
    rainSaved = {Lighting.Brightness, Lighting.OutdoorAmbient}
    Lighting.Brightness = 0.2
    Lighting.OutdoorAmbient = Color3.fromRGB(50, 50, 60)
    local cam = workspace.CurrentCamera
    rainSound = New("Sound", {SoundId = "rbxassetid://9064263922", Volume = 0.5, Looped = true}, cam)
    rainSound:Play()
    rainFolder = New("Folder", {Name = "HubRain"}, cam)
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.IgnoreWater = true
    rainConn = RunService.RenderStepped:Connect(function()
        local root = GetRoot()
        cam = workspace.CurrentCamera
        if not root or not cam then return end
        rayParams.FilterDescendantsInstances = {LocalPlayer.Character, rainFolder}
        local indoor = false
        if rainIndoorOnly then
            indoor = workspace:Raycast(root.Position, Vector3.new(0, 180, 0), rayParams) ~= nil
        end
        local rainCenter = root.Position
        if indoor then
            -- Если игрок смотрит через открытое окно/проём наружу, дождь рисуется снаружи в направлении взгляда.
            local viewPoint = cam.CFrame.Position + cam.CFrame.LookVector * 70
            local skippedWindows = {}
            local viewBlocked = false
            for _ = 1, 6 do
                local hit = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 70, rayParams)
                if not hit then break end
                local part = hit.Instance
                local isWindow = part:IsA("BasePart") and (
                    part.Material == Enum.Material.Glass
                    or part.Transparency >= 0.35
                    or string.find(string.lower(part.Name), "window", 1, true) ~= nil
                )
                if isWindow then
                    table.insert(skippedWindows, part)
                    local filters = {LocalPlayer.Character, rainFolder}
                    for _, skipped in ipairs(skippedWindows) do table.insert(filters, skipped) end
                    rayParams.FilterDescendantsInstances = filters
                else
                    viewBlocked = true
                    break
                end
            end
            local skyBlocked = workspace:Raycast(viewPoint, Vector3.new(0, 150, 0), rayParams)
            if viewBlocked or skyBlocked then
                rainSound.Volume = 0
                return
            end
            rainCenter = viewPoint
        end
        rainSound.Volume = 0.5
        for _ = 1, 6 do
            local spawnPos = rainCenter + Vector3.new(math.random(-85, 85), 60, math.random(-85, 85))
            local roofHit = workspace:Raycast(spawnPos, Vector3.new(0, -120, 0), rayParams)
            -- Близкая преграда над точкой появления означает крышу/навес: каплю не создаём.
            if not roofHit or (spawnPos - roofHit.Position).Magnitude >= 55 then
                local drop = New("Part", {
                    Size = Vector3.new(0.06, 7, 0.06), Color = Color3.fromRGB(180, 180, 200), Transparency = 0.7,
                    Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
                    Anchored = false,
                })
                drop.CFrame = CFrame.new(spawnPos)
                drop.AssemblyLinearVelocity = Vector3.new(0, -120, 0)
                drop.Parent = rainFolder
                task.delay(1.1, function() if drop.Parent then drop:Destroy() end end)
            end
        end
    end)
end)
OnUnload(function()
    if rainConn then rainConn:Disconnect() end
    if rainFolder then rainFolder:Destroy() end
    if rainSound then rainSound:Destroy() end
end)

UI_TABS.Visuals:Section("Прицел")
local xh = {frame = nil, size = 10, gap = 4}
local function buildCrosshair()
    if xh.frame then xh.frame:Destroy() end
    local f = New("Frame", {
        BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(0, 0, 0, 0), ZIndex = 40,
    }, ScreenGui)
    local sz, g, t = xh.size, xh.gap, 2
    local function line(x, y, w, h)
        local l = New("Frame", {
            BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, x, 0, y),
            Size = UDim2.new(0, w, 0, h), ZIndex = 40,
        }, f)
        BindAccent(l, "BackgroundColor3")
    end
    line(0, -(g + sz / 2), t, sz)
    line(0, g + sz / 2, t, sz)
    line(-(g + sz / 2), 0, sz, t)
    line(g + sz / 2, 0, sz, t)
    xh.frame = f
end
UI_TABS.Visuals:Toggle("Кастомный прицел", false, function(on)
    if on then buildCrosshair()
    elseif xh.frame then xh.frame:Destroy() xh.frame = nil end
end)
UI_TABS.Visuals:Slider("Длина линий", 4, 30, 10, function(v) xh.size = v if xh.frame then buildCrosshair() end end)
UI_TABS.Visuals:Slider("Зазор в центре", 0, 20, 4, function(v) xh.gap = v if xh.frame then buildCrosshair() end end)


end)()
-- ==================== VISUALS MODULE: 30 ФУНКЦИЙ ====================
;(function()
-- Локализация подписей для этого блока (предыдущая функция находится в отдельной области do...end)
-- Все эффекты ниже клиентские. Для Drawing-оверлеев нужен executor с Drawing API.
local VFX = {
    Tracers = false, TracerOrigin = "Bottom", Boxes = false, BoxStyle = "Corners", Skeleton = false, Names = false,
    HealthBars = false, Distances = false, TeamColors = false,
    Chams = false, LocalAura = false, OrbitRing = false,
    JumpCircle = false, LandingRipple = false, FootstepRings = false,
    SpeedTrail = false, JumpTrail = false, CharacterGlow = false,
    OutlineOnly = false, Vignette = false, ScreenTint = false,
    ExtraBloom = false, SoftBlur = false, AmbientParticles = false,
    StarParticles = false, Snow = false, ExtraFog = false,
    ExtraSunRays = false, NeonWorld = false, DotCrosshair = false,
    PulseCrosshair = false, CameraFocus = false,
}
SharedVFX = VFX
local VFXSkeletonR15Bones = {
    {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
    {"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
    {"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
    {"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
    {"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
}
local VFXSkeletonR6Bones = {
    {"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"},
    {"Torso", "Left Leg"}, {"Torso", "Right Leg"},
}

local VFXDrawings = {}
local VFXHighlights = {}
-- Some executors expose Drawing only in their shared environment, while others
-- expose it as a normal global. Resolve both without assuming getgenv exists.
local VFXDrawingApi
pcall(function() VFXDrawingApi = Drawing end)
if not VFXDrawingApi and type(ExecutorEnv) == "table" then
    VFXDrawingApi = ExecutorEnv.Drawing
end
local VFXParts = {}
local VFXConns = {}
local VFXGui = {}
local VFXEffects = {}
local VFXLastStep = 0
local VFXOverlayErrorReported = false
local VFXCharacterConn

local function VFXDrawing(kind)
    if not VFXDrawingApi or type(VFXDrawingApi.new) ~= "function" then return nil end
    local ok, obj = pcall(function() return VFXDrawingApi.new(kind) end)
    if ok and obj then
        table.insert(VFXDrawings, obj)
        return obj
    end
    return nil
end

-- Drawing API has no native rounded-rectangle primitive. A filled square and
-- two filled circles form a pill close to the rounded labels used in preview.
local function VFXCreatePill()
    return {
        middle = VFXDrawing("Square"),
        left = VFXDrawing("Circle"),
        right = VFXDrawing("Circle"),
    }
end

local function VFXSetPillPart(object, position, size, radius, visible)
    if not object then return end
    pcall(function() object.Position = position end)
    if size then pcall(function() object.Size = size end) end
    if radius then pcall(function() object.Radius = radius end) end
    pcall(function() object.Color = Color3.fromRGB(10, 12, 18) end)
    pcall(function() object.Transparency = 0.82 end)
    pcall(function() object.Filled = true end)
    pcall(function() object.Visible = visible end)
end

local function VFXSetPill(pill, centerX, top, width, height, visible)
    if type(pill) ~= "table" then return end
    local radius = math.max(1, height * 0.5)
    local middleWidth = math.max(1, width - height)
    VFXSetPillPart(
        pill.middle,
        Vector2.new(centerX - middleWidth * 0.5, top),
        Vector2.new(middleWidth, height),
        nil,
        visible
    )
    VFXSetPillPart(
        pill.left,
        Vector2.new(centerX - width * 0.5 + radius, top + radius),
        nil,
        radius,
        visible
    )
    VFXSetPillPart(
        pill.right,
        Vector2.new(centerX + width * 0.5 - radius, top + radius),
        nil,
        radius,
        visible
    )
end

local function VFXMeasureLabel(drawing, text, textSize, minWidth, minHeight)
    text = tostring(text or "")
    local measuredWidth = #text * textSize * 0.58
    local measuredHeight = textSize + 2
    local boundsOk, bounds = pcall(function() return drawing.TextBounds end)
    if boundsOk and typeof(bounds) == "Vector2" then
        measuredWidth = math.max(measuredWidth, bounds.X)
        measuredHeight = math.max(measuredHeight, bounds.Y)
    end
    local width = math.max(minWidth, measuredWidth + 18)
    local height = math.max(minHeight, measuredHeight + 6)
    return width, height, measuredHeight
end

local function VFXRemoveDrawings()
    for _, obj in ipairs(VFXDrawings) do pcall(function() obj:Remove() end) end
    table.clear(VFXDrawings)
end

local function VFXDestroyParts()
    for _, obj in ipairs(VFXParts) do pcall(function() obj:Destroy() end) end
    table.clear(VFXParts)
end

local function VFXMakeRing(position, radius, color, duration, thickness)
    local pieces = 32
    local folder = New("Folder", {Name = "SiriusLoader_Ring"}, workspace)
    table.insert(VFXParts, folder)
    for i = 1, pieces do
        local a1 = (i - 1) / pieces * math.pi * 2
        local a2 = i / pieces * math.pi * 2
        local p1 = Vector3.new(math.cos(a1) * radius, 0.12, math.sin(a1) * radius)
        local p2 = Vector3.new(math.cos(a2) * radius, 0.12, math.sin(a2) * radius)
        local mid = (p1 + p2) / 2
        local seg = New("Part", {
            Name = "RingSegment", Anchored = true, CanCollide = false, CanTouch = false,
            CanQuery = false, CastShadow = false, Material = Enum.Material.Neon,
            Color = color, Size = Vector3.new(thickness or 0.12, 0.08, (p2 - p1).Magnitude + 0.08),
            CFrame = CFrame.lookAt(position + mid, position + p2),
        }, folder)
    end
    task.spawn(function()
        local start = tick()
        while folder.Parent and tick() - start < duration do
            local alpha = math.clamp((tick() - start) / duration, 0, 1)
            for _, p in ipairs(folder:GetChildren()) do
                if p:IsA("BasePart") then
                    p.Transparency = alpha
                    p.Size = Vector3.new(thickness or 0.12, 0.08, p.Size.Z)
                end
            end
            task.wait(0.04)
        end
        if folder.Parent then folder:Destroy() end
    end)
end

local function VFXSetEffect(key, className, props, enabled)
    local old = VFXEffects[key]
    if old then pcall(function() old:Destroy() end) VFXEffects[key] = nil end
    if enabled then
        local effect = Instance.new(className)
        effect.Name = "SiriusLoader_" .. key
        for k, v in pairs(props) do pcall(function() effect[k] = v end) end
        effect.Parent = Lighting
        VFXEffects[key] = effect
    end
end

local function VFXSetScreenLayer(key, color, transparency)
    if VFXGui[key] then VFXGui[key]:Destroy() VFXGui[key] = nil end
    if not color then return end
    local frame = New("Frame", {
        Name = "SiriusLoader_" .. key, BackgroundColor3 = color,
        BackgroundTransparency = transparency, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0), ZIndex = 35,
    }, ScreenGui)
    VFXGui[key] = frame
end

local function VFXGetPlayerColor(player)
    if player.Team and player.TeamColor then return player.TeamColor.Color end
    return Color3.fromRGB(255, 90, 110)
end

-- Drawing overlay objects are allocated per player and reused.
local function VFXCreatePlayerDrawings()
    local entry = {
        tracer = VFXDrawing("Line"),
        boxLines = {},
        head = VFXDrawing("Circle"),
        skeletonLines = {},
        healthBack = VFXDrawing("Line"),
        healthSegments = {},
        healthText = VFXDrawing("Text"),
    }
    for index = 1, 12 do
        entry.boxLines[index] = VFXDrawing("Line")
    end
    for index = 1, #VFXSkeletonR15Bones do
        entry.skeletonLines[index] = VFXDrawing("Line")
    end
    -- More short lines make the in-game gradient look much closer to preview's
    -- continuous UIGradient while retaining support for executors with Drawing.
    for index = 1, 32 do
        entry.healthSegments[index] = VFXDrawing("Line")
    end

    -- Create label plates after the box/skeleton so they render above those lines.
    entry.nameBack = VFXCreatePill()
    entry.name = VFXDrawing("Text")
    entry.distanceBack = VFXCreatePill()
    entry.distance = VFXDrawing("Text")
    return entry
end

local function VFXHideEntry(e)
    if not e then return end
    for _, obj in pairs(e) do
        if type(obj) == "table" then
            for _, child in pairs(obj) do
                if child then pcall(function() child.Visible = false end) end
            end
        elseif obj then
            pcall(function() obj.Visible = false end)
        end
    end
end

local function VFXRemoveEntry(e)
    if not e then return end
    for _, obj in pairs(e) do
        if type(obj) == "table" then
            for _, child in pairs(obj) do
                if child then pcall(function() child:Remove() end) end
            end
        elseif obj then
            pcall(function() obj:Remove() end)
        end
    end
end

local function VFXUpdatePlayerOverlay()
    -- Executor Drawing overlays render above CoreGui/ScreenGui, so DisplayOrder
    -- cannot make the menu cover them. Hide player overlays while the full menu
    -- is open; they automatically return after the close animation finishes.
    if MainFrame and MainFrame.Visible and not minimized then
        for _, entry in pairs(VFXHighlights) do VFXHideEntry(entry) end
        return
    end
    if not (VFX.Tracers or VFX.Boxes or VFX.Skeleton or VFX.Names or VFX.HealthBars or VFX.Distances) then
        for _, e in pairs(VFXDrawings) do pcall(function() e.Visible = false end) end
        return
    end
    if not VFXDrawingApi or type(VFXDrawingApi.new) ~= "function" then
        for _, entry in pairs(VFXHighlights) do VFXHideEntry(entry) end
        return
    end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local viewport = cam.ViewportSize
    local center = Vector2.new(viewport.X / 2, viewport.Y)
    local localRoot = GetRoot()
    local tracerOrigin = center
    local tracerOriginMode = VFX.TracerOrigin or "Bottom"
    if tracerOriginMode == "Center" then
        tracerOrigin = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
    elseif tracerOriginMode == "Character" and localRoot then
        local localPoint = cam:WorldToViewportPoint(localRoot.Position)
        if localPoint.Z > 0 then
            tracerOrigin = Vector2.new(localPoint.X, localPoint.Y)
        end
    elseif tracerOriginMode == "Cursor" and UIS.MouseEnabled then
        local cursorOk, cursorPosition = pcall(function()
            return UIS:GetMouseLocation()
        end)
        if cursorOk and typeof(cursorPosition) == "Vector2"
            and cursorPosition.X == cursorPosition.X and cursorPosition.Y == cursorPosition.Y
            and math.abs(cursorPosition.X) < 100000 and math.abs(cursorPosition.Y) < 100000 then
            tracerOrigin = cursorPosition
        end
    end
    local active = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char = player.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local head = char and char:FindFirstChild("Head")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if root and head and hum and hum.Health > 0 then
                active[player] = true
                local e = VFXHighlights[player]
                if not e then
                    e = VFXCreatePlayerDrawings()
                    VFXHighlights[player] = e
                end
                -- Project the full character bounds, including Accessory handles (hair/hats).
                -- The old Head + HRP constants clipped tall hair above the ESP box.
                local minX, minY = math.huge, math.huge
                local maxX, maxY = -math.huge, -math.huge
                local projectedCorners = {}
                local boundsOk, boundsCF, boundsSize = pcall(function()
                    return char:GetBoundingBox()
                end)
                if boundsOk and typeof(boundsCF) == "CFrame" and typeof(boundsSize) == "Vector3" then
                    local half = boundsSize * 0.5
                    local cornerIndex = 1
                    for _, sx in ipairs({-1, 1}) do
                        for _, sy in ipairs({-1, 1}) do
                            for _, sz in ipairs({-1, 1}) do
                                local corner = (boundsCF * CFrame.new(half.X * sx, half.Y * sy, half.Z * sz)).Position
                                local projected = cam:WorldToViewportPoint(corner)
                                if projected.Z > 0 then
                                    projectedCorners[cornerIndex] = Vector2.new(projected.X, projected.Y)
                                    minX = math.min(minX, projected.X)
                                    minY = math.min(minY, projected.Y)
                                    maxX = math.max(maxX, projected.X)
                                    maxY = math.max(maxY, projected.Y)
                                end
                                cornerIndex += 1
                            end
                        end
                    end
                end
                local hasProjectedBounds = minX < math.huge and maxX > minX and maxY > minY
                local intersectsViewport = hasProjectedBounds
                    and maxX > 0 and minX < viewport.X and maxY > 0 and minY < viewport.Y
                local left, topY, right, bottomY
                if intersectsViewport then
                    -- Keep the un-clipped horizontal bounds so the 2D box can be
                    -- recentered around the character even when it touches a screen edge.
                    left = minX
                    topY = math.clamp(minY, 0, viewport.Y)
                    right = maxX
                    bottomY = math.clamp(maxY, 0, viewport.Y)
                end
                -- Fallback for unusual rigs whose aggregate bounds cannot be projected.
                if not intersectsViewport then
                    local fallbackTop = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.55, 0))
                    local fallbackBottom = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 2.8, 0))
                    if fallbackTop.Z > 0 and fallbackBottom.Z > 0 then
                        left = math.min(fallbackTop.X, fallbackBottom.X) - 1
                        right = math.max(fallbackTop.X, fallbackBottom.X) + 1
                        topY = math.min(fallbackTop.Y, fallbackBottom.Y)
                        bottomY = math.max(fallbackTop.Y, fallbackBottom.Y)
                        intersectsViewport = right > 0 and left < viewport.X and bottomY > 0 and topY < viewport.Y
                    end
                end
                local rootScreenPoint = cam:WorldToViewportPoint(root.Position)
                if left and right and rootScreenPoint.Z > 0 then
                    if VFX.BoxStyle ~= "Box3D" then
                        local projectedWidth = math.max(8, right - left)
                        left = rootScreenPoint.X - projectedWidth * 0.5
                        right = rootScreenPoint.X + projectedWidth * 0.5
                    end
                    intersectsViewport = right > 0 and left < viewport.X
                        and bottomY > 0 and topY < viewport.Y
                end
                local headPos = cam:WorldToViewportPoint(head.Position)
                local distance = localRoot and (localRoot.Position - root.Position).Magnitude or math.huge
                local inRange = distance >= ESPMinDistance and distance <= ESPMaxDistance
                local visible = intersectsViewport and inRange and bottomY > topY
                if visible then
                    local manuallyMarked = ESPIsManualMarked and ESPIsManualMarked(player) or false
                    local suspicious = (ESPIsSuspect and ESPIsSuspect(player) or false) or manuallyMarked
                    local teamColor = VFX.TeamColors and VFXGetPlayerColor(player) or nil
                    local colors = ESPColors or {}
                    local tracerColor = suspicious and (colors.Suspect or Color3.fromRGB(255, 45, 65))
                        or teamColor or colors.Tracer or Color3.fromRGB(255, 90, 110)
                    local boxColor = suspicious and (colors.Suspect or Color3.fromRGB(255, 45, 65))
                        or teamColor or colors.Box or Color3.fromRGB(80, 190, 255)
                    local nameColor = suspicious and (colors.Suspect or Color3.fromRGB(255, 45, 65))
                        or teamColor or colors.Name or Color3.new(1, 1, 1)
                    -- Head outline stays white by default; TeamColors only affects
                    -- the box/tracer/name layers, not the neutral head marker.
                    local headColor = suspicious and (colors.Suspect or Color3.fromRGB(255, 45, 65))
                        or colors.Head or Color3.new(1, 1, 1)
                    local skeletonColor = suspicious and (colors.Suspect or Color3.fromRGB(255, 45, 65))
                        or teamColor or colors.Skeleton or Color3.new(1, 1, 1)
                    local h = math.max(8, bottomY - topY)
                    local w = math.max(8, right - left)
                    local centerX = rootScreenPoint.Z > 0 and rootScreenPoint.X or (left + right) * 0.5
                    local offsets = ESPLayoutOffsets or {}
                    local function layoutOffset(key)
                        local value = offsets[key]
                        if type(value) ~= "table" then return Vector2.zero end
                        return Vector2.new((tonumber(value.x) or 0) * w, (tonumber(value.y) or 0) * h)
                    end
                    local boxOffset = layoutOffset("box")
                    local boxBaseX, boxBaseY = left, topY
                    local x, y = boxBaseX + boxOffset.X, boxBaseY + boxOffset.Y
                    if e.tracer then
                        local tracerOffset = layoutOffset("tracer")
                        e.tracer.From = tracerOrigin + tracerOffset
                        local rp = cam:WorldToViewportPoint(root.Position)
                        e.tracer.To = Vector2.new(rp.X, rp.Y) + tracerOffset
                        e.tracer.Color, e.tracer.Thickness = tracerColor, ESPLineThickness or 1.5
                        e.tracer.Visible = VFX.Tracers
                    end
                    local boxSegments = {}
                    local boxStyle = VFX.BoxStyle or "Corners"
                    if boxStyle == "Box3D" then
                        local edges = {
                            {1, 5}, {2, 6}, {3, 7}, {4, 8},
                            {1, 3}, {2, 4}, {5, 7}, {6, 8},
                            {1, 2}, {3, 4}, {5, 6}, {7, 8},
                        }
                        for i, edge in ipairs(edges) do
                            local fromPoint = projectedCorners[edge[1]]
                            local toPoint = projectedCorners[edge[2]]
                            boxSegments[i] = fromPoint and toPoint and {fromPoint, toPoint} or false
                        end
                    elseif boxStyle == "Box2D" then
                        boxSegments = {
                            {Vector2.new(x, y), Vector2.new(x + w, y)},
                            {Vector2.new(x + w, y), Vector2.new(x + w, y + h)},
                            {Vector2.new(x + w, y + h), Vector2.new(x, y + h)},
                            {Vector2.new(x, y + h), Vector2.new(x, y)},
                        }
                    else
                        local cornerW, cornerH = math.max(5, w * 0.24), math.max(5, h * 0.20)
                        boxSegments = {
                            {Vector2.new(x, y), Vector2.new(x + cornerW, y)},
                            {Vector2.new(x, y), Vector2.new(x, y + cornerH)},
                            {Vector2.new(x + w - cornerW, y), Vector2.new(x + w, y)},
                            {Vector2.new(x + w, y), Vector2.new(x + w, y + cornerH)},
                            {Vector2.new(x + w - cornerW, y + h), Vector2.new(x + w, y + h)},
                            {Vector2.new(x + w, y + h - cornerH), Vector2.new(x + w, y + h)},
                            {Vector2.new(x, y + h - cornerH), Vector2.new(x, y + h)},
                            {Vector2.new(x, y + h), Vector2.new(x + cornerW, y + h)},
                        }
                    end
                    for i = 1, 12 do
                        local line = e.boxLines and e.boxLines[i]
                        local segment = boxSegments[i]
                        if line then
                            if segment and segment ~= false then
                                line.From, line.To, line.Color = segment[1], segment[2], boxColor
                                line.Thickness, line.Visible = ESPBoxThickness or 1.5, VFX.Boxes
                            else
                                line.Visible = false
                            end
                        end
                    end
                    if e.head then
                        local headRight = cam:WorldToViewportPoint(head.Position + cam.CFrame.RightVector * (head.Size.X * 0.5))
                        local headUp = cam:WorldToViewportPoint(head.Position + cam.CFrame.UpVector * (head.Size.Y * 0.5))
                        local headCenter2D = Vector2.new(headPos.X, headPos.Y) + layoutOffset("head")
                        local headRadius = 4
                        if headRight.Z > 0 and headUp.Z > 0 then
                            headRadius = math.max(3,
                                (Vector2.new(headRight.X, headRight.Y) - Vector2.new(headPos.X, headPos.Y)).Magnitude,
                                (Vector2.new(headUp.X, headUp.Y) - Vector2.new(headPos.X, headPos.Y)).Magnitude
                            ) + 1
                        end
                        e.head.Position = headCenter2D
                        e.head.Radius, e.head.Color = headRadius, headColor
                        e.head.NumSides = 32
                        e.head.Thickness = ESPHeadOutlineThickness
                        e.head.Filled, e.head.Visible = false, VFX.Skeleton
                    end
                    local skeletonBones = char:FindFirstChild("UpperTorso")
                        and VFXSkeletonR15Bones or VFXSkeletonR6Bones
                    for index, pair in ipairs(skeletonBones) do
                        local line = e.skeletonLines and e.skeletonLines[index]
                        local fromPart = char:FindFirstChild(pair[1])
                        local toPart = char:FindFirstChild(pair[2])
                        if line and fromPart and toPart and fromPart:IsA("BasePart") and toPart:IsA("BasePart") then
                            local fromPoint = cam:WorldToViewportPoint(fromPart.Position)
                            local toPoint = cam:WorldToViewportPoint(toPart.Position)
                            if fromPoint.Z > 0 and toPoint.Z > 0 then
                                line.From = Vector2.new(fromPoint.X, fromPoint.Y)
                                line.To = Vector2.new(toPoint.X, toPoint.Y)
                                line.Color = skeletonColor
                                line.Thickness = math.max(1, ESPBoxThickness or 1.5)
                                line.Visible = VFX.Skeleton
                            else
                                line.Visible = false
                            end
                        elseif line then
                            line.Visible = false
                        end
                    end
                    for index = #skeletonBones + 1, #(e.skeletonLines or {}) do
                        local line = e.skeletonLines[index]
                        if line then line.Visible = false end
                    end
                    if e.name then
                        local nameText = tostring(player.DisplayName or player.Name)
                        local nameSize = ESPNameTextSize or 13
                        e.name.Text = nameText
                        e.name.Center = true
                        e.name.Size, e.name.Color = nameSize, nameColor
                        e.name.Outline = true
                        local nameWidth, nameHeight, nameTextHeight = VFXMeasureLabel(
                            e.name, nameText, nameSize, 112, nameSize + 10
                        )
                        local nameOffset = layoutOffset("name")
                        local nameCenterX = centerX + nameOffset.X
                        local nameTop = math.max(2, topY - nameHeight - 5 + nameOffset.Y)
                        VFXSetPill(e.nameBack, nameCenterX, nameTop, nameWidth, nameHeight, VFX.Names)
                        e.name.Position = Vector2.new(
                            nameCenterX,
                            nameTop + math.max(0, (nameHeight - nameTextHeight) * 0.5)
                        )
                        e.name.Visible = VFX.Names
                    end
                    local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                    local healthOffset = layoutOffset("health")
                    local healthThickness = ESPHealthThickness or 3
                    local healthX = boxBaseX - healthThickness - 9 + healthOffset.X
                    local healthTop = boxBaseY + 22 + healthOffset.Y
                    local healthHeight = math.max(65, h - 42)
                    local healthBottom = healthTop + healthHeight
                    if e.healthBack then
                        e.healthBack.From = Vector2.new(healthX, healthBottom)
                        e.healthBack.To = Vector2.new(healthX, healthTop)
                        e.healthBack.Color = Color3.fromRGB(24, 27, 34)
                        e.healthBack.Thickness = healthThickness + 2
                        e.healthBack.Visible = VFX.HealthBars
                    end
                    if e.healthSegments then
                        local segmentCount = #e.healthSegments
                        local filledTop = healthTop + healthHeight * (1 - ratio)
                        local visibleHeight = math.max(1, healthBottom - filledTop)
                        for index, segment in ipairs(e.healthSegments) do
                            if segment then
                                local segmentTop = healthTop + (index - 1) * healthHeight / segmentCount
                                local segmentBottom = healthTop + index * healthHeight / segmentCount
                                local visibleTop = math.max(segmentTop, filledTop)
                                local active = ratio > 0 and segmentBottom > filledTop
                                if active then
                                    segment.From = Vector2.new(healthX, segmentBottom)
                                    segment.To = Vector2.new(healthX, visibleTop)
                                    -- Restart the gradient at the top of the filled
                                    -- portion, matching the preview's green-to-red fill.
                                    local segmentCenter = (visibleTop + segmentBottom) * 0.5
                                    local t = 1 - math.clamp((segmentCenter - filledTop) / visibleHeight, 0, 1)
                                    segment.Color = Color3.new(1 - t, 0.08 + t * 0.88, 0.12)
                                    segment.Thickness = healthThickness
                                    segment.Visible = VFX.HealthBars
                                else
                                    segment.Visible = false
                                end
                            end
                        end
                    end
                    if e.healthText then
                        local healthTextSize = ESPHealthTextSize or 10
                        e.healthText.Text = tostring(math.floor(hum.Health + 0.5))
                        e.healthText.Position = Vector2.new(
                            healthX,
                            healthTop - healthTextSize - 3
                        )
                        e.healthText.Size = healthTextSize
                        e.healthText.Color = Color3.fromRGB(245, 247, 252)
                        e.healthText.Center = true
                        e.healthText.Outline = true
                        e.healthText.Visible = VFX.HealthBars and VFX.HealthText ~= false
                    end
                    local dist = math.floor(distance)
                    if e.distance then
                        local distanceText = tostring(dist) .. " studs"
                        local distanceSize = ESPDistanceTextSize or 12
                        e.distance.Text, e.distance.Center = distanceText, true
                        e.distance.Size = distanceSize
                        e.distance.Color = suspicious and (colors.Suspect or Color3.fromRGB(255, 45, 65))
                            or colors.Distance or Color3.new(1, 1, 1)
                        e.distance.Outline = true
                        local distanceWidth, distanceHeight, distanceTextHeight = VFXMeasureLabel(
                            e.distance, distanceText, distanceSize, 92, 21
                        )
                        local distanceOffset = layoutOffset("distance")
                        local distanceCenterX = centerX + distanceOffset.X
                        local distanceTop = math.clamp(
                            math.min(bottomY + 6, viewport.Y - distanceHeight - 2) + distanceOffset.Y,
                            0,
                            math.max(0, viewport.Y - distanceHeight)
                        )
                        VFXSetPill(
                            e.distanceBack, distanceCenterX, distanceTop,
                            distanceWidth, distanceHeight, VFX.Distances
                        )
                        e.distance.Position = Vector2.new(
                            distanceCenterX,
                            distanceTop + math.max(0, (distanceHeight - distanceTextHeight) * 0.5)
                        )
                        e.distance.Visible = VFX.Distances
                    end
                else
                    VFXHideEntry(e)
                end
            end
        end
    end
    for player, e in pairs(VFXHighlights) do
        if typeof(player) == "Instance" and player:IsA("Player") and not active[player] then
            VFXHideEntry(e)
            VFXRemoveEntry(e)
            VFXHighlights[player] = nil
        end
    end
end

-- Orbit Ring updates every rendered frame, independently from throttled overlay effects.
local orbitClock = 0
table.insert(VFXConns, RunService.RenderStepped:Connect(function(dt)
    local root = GetRoot()
    local orbit = VFXEffects.OrbitParts

    if not VFX.OrbitRing or not root or not root.Parent then
        if orbit then
            for _, part in ipairs(orbit) do
                if part and part.Parent then part:Destroy() end
            end
            VFXEffects.OrbitParts = nil
        end
        return
    end

    if not orbit then
        orbit = {}
        for i = 1, (isMobile and 16 or 24) do
            orbit[i] = New("Part", {
                Name = "SiriusLoader_Orbit", Shape = Enum.PartType.Ball,
                Size = Vector3.new(0.22, 0.22, 0.22), Material = Enum.Material.Neon,
                Color = Theme.Accent, Anchored = true, CanCollide = false,
                CanTouch = false, CanQuery = false, CastShadow = false,
            }, workspace)
        end
        VFXEffects.OrbitParts = orbit
    end

    if isMobile then
        local nextUpdate = (VFXEffects.OrbitUpdateClock or 0) + math.min(dt, 0.1)
        if nextUpdate < (1 / 30) then
            VFXEffects.OrbitUpdateClock = nextUpdate
            return
        end
        VFXEffects.OrbitUpdateClock = nextUpdate % (1 / 30)
    end
    orbitClock += math.min(dt, 0.05)
    local center = root.Position
    for i, part in ipairs(orbit) do
        if part and part.Parent then
            local angle = orbitClock * 1.6 + (i - 1) / #orbit * math.pi * 2
            local offset = Vector3.new(
                math.cos(angle) * 3.5,
                1.2 + math.sin(angle * 2) * 0.35,
                math.sin(angle) * 3.5
            )
            part.CFrame = CFrame.new(center + offset)
        end
    end
end))

table.insert(VFXConns, RunService.RenderStepped:Connect(function()
    local overlayInterval = isMobile and (1 / 30) or 0.025
    if tick() - VFXLastStep < overlayInterval then return end
    VFXLastStep = tick()
    local overlayOk, overlayError = pcall(VFXUpdatePlayerOverlay)
    if overlayOk then
        VFXOverlayErrorReported = false
    elseif not VFXOverlayErrorReported then
        warn("[SiriusLoader ESP] Overlay update failed: " .. tostring(overlayError))
        VFXOverlayErrorReported = true
    end
    local root = GetRoot()
    if root then
        local t = tick()
        local aura = VFXEffects.LocalAuraPart
        if VFX.LocalAura then
            if not aura or not aura.Parent then
                aura = New("Part", {
                    Name = "SiriusLoader_LocalAura", Shape = Enum.PartType.Ball,
                    Size = Vector3.new(7, 7, 7), Material = Enum.Material.ForceField,
                    Color = Theme.Accent, Transparency = 0.72, Anchored = true,
                    CanCollide = false, CanTouch = false, CanQuery = false,
                }, workspace)
                VFXEffects.LocalAuraPart = aura
            end
            aura.CFrame = root.CFrame
        elseif aura then aura:Destroy() VFXEffects.LocalAuraPart = nil end

        if VFX.FootstepRings and root.AssemblyLinearVelocity.Magnitude > 2 and math.random() < 0.08 then
            VFXMakeRing(root.Position - Vector3.new(0, 2.8, 0), 1.1, Theme.Accent, 0.45, 0.08)
        end
    end
end))

local function VFXBindCharacter(char)
    if VFXCharacterConn then VFXCharacterConn:Disconnect() VFXCharacterConn = nil end
    local hum = char and char:WaitForChild("Humanoid", 5)
    local root = char and char:WaitForChild("HumanoidRootPart", 5)
    if not hum or not root then return end
    local lastState = hum:GetState()
    VFXCharacterConn = hum.StateChanged:Connect(function(_, state)
        if state == Enum.HumanoidStateType.Jumping then
            if VFX.JumpCircle then VFXMakeRing(root.Position - Vector3.new(0, 2.7, 0), 2.4, Theme.Accent, 0.65, 0.14) end
            if VFX.JumpTrail then
                local a = New("Attachment", {}, root)
                local b = New("Attachment", {Position = Vector3.new(0, -1.5, 0)}, root)
                local trail = New("Trail", {
                    Attachment0 = a, Attachment1 = b, Lifetime = 0.35,
                    Color = ColorSequence.new(Theme.Accent), LightEmission = 0.8,
                    Transparency = NumberSequence.new(0.15, 1), WidthScale = NumberSequence.new(0.7, 0),
                }, root)
                task.delay(0.5, function() trail:Destroy() a:Destroy() b:Destroy() end)
            end
        elseif state == Enum.HumanoidStateType.Landed then
            if VFX.LandingRipple then VFXMakeRing(root.Position - Vector3.new(0, 2.7, 0), 3, Color3.fromRGB(130, 200, 255), 0.8, 0.16) end
        end
        lastState = state
    end)
end
if LocalPlayer.Character then task.spawn(VFXBindCharacter, LocalPlayer.Character) end
table.insert(VFXConns, LocalPlayer.CharacterAdded:Connect(VFXBindCharacter))

-- Player ESP controls are created in the dedicated ESP tab below.

-- 09–17: character and movement visuals
UI_TABS.Visuals:Section(VisualText("Эффекты персонажа · Движение", "Character FX · Movement"))
UI_TABS.Visuals:Toggle(VisualText("09 · Локальная аура", "09 · Local Aura"), false, function(v) VFX.LocalAura = v end)
UI_TABS.Visuals:Toggle(VisualText("10 · Кольцо орбиты", "10 · Orbit Ring"), false, function(v) VFX.OrbitRing = v end)
UI_TABS.Visuals:Toggle(VisualText("11 · Круг прыжка", "11 · Jump Circle"), false, function(v) VFX.JumpCircle = v end)
UI_TABS.Visuals:Toggle(VisualText("12 · Волна приземления", "12 · Landing Ripple"), false, function(v) VFX.LandingRipple = v end)
UI_TABS.Visuals:Toggle(VisualText("13 · Кольца шагов", "13 · Footstep Rings"), false, function(v) VFX.FootstepRings = v end)
UI_TABS.Visuals:Toggle(VisualText("14 · След скорости", "14 · Speed Trail"), false, function(v)
    VFX.SpeedTrail = v
    local c = LocalPlayer.Character
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if r then
        local old = r:FindFirstChild("SiriusLoader_SpeedTrail")
        if old then old:Destroy() end
        if v then
            local a = New("Attachment", {}, r)
            a.Name = "SiriusLoader_SpeedA"
            local b = New("Attachment", {Position = Vector3.new(0, -1.2, 0)}, r)
            b.Name = "SiriusLoader_SpeedB"
            local tr = New("Trail", {
                Name = "SiriusLoader_SpeedTrail", Attachment0 = a, Attachment1 = b,
                Lifetime = 0.28, Color = ColorSequence.new(Theme.Accent),
                Transparency = NumberSequence.new(0.2, 1), WidthScale = NumberSequence.new(0.8, 0),
            }, r)
        end
    end
end)
UI_TABS.Visuals:Toggle(VisualText("15 · След прыжка", "15 · Jump Trail"), false, function(v) VFX.JumpTrail = v end)
UI_TABS.Visuals:Toggle(VisualText("16 · Свечение персонажа", "16 · Character Glow"), false, function(v)
    VFX.CharacterGlow = v
    local c = LocalPlayer.Character
    if c then
        local old = c:FindFirstChild("SiriusLoader_CharacterGlow")
        if old then old:Destroy() end
        if v then New("Highlight", {
            Name = "SiriusLoader_CharacterGlow", FillColor = Theme.Accent,
            OutlineColor = Color3.new(1, 1, 1), FillTransparency = 0.78,
            DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
        }, c) end
    end
end)
UI_TABS.Visuals:Toggle(VisualText("17 · Только контур", "17 · Outline Only"), false, function(v)
    VFX.OutlineOnly = v
    local c = LocalPlayer.Character
    if c then
        local old = c:FindFirstChild("SiriusLoader_OutlineOnly")
        if old then old:Destroy() end
        if v then New("Highlight", {
            Name = "SiriusLoader_OutlineOnly", FillTransparency = 1,
            OutlineColor = Theme.Accent, OutlineTransparency = 0,
            DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
        }, c) end
    end
end)

-- 18–22: screen and camera effects
UI_TABS.Visuals:Section(VisualText("Эффекты экрана · Камера", "Screen FX · Camera"))
UI_TABS.Visuals:Toggle(VisualText("18 · Затемнение по краям", "18 · Vignette Overlay"), false, function(v)
    VFX.Vignette = v
    VFXSetScreenLayer("Vignette", v and Color3.fromRGB(10, 10, 20) or nil, 0.88)
end)
UI_TABS.Visuals:Toggle(VisualText("19 · Холодный оттенок экрана", "19 · Cool Screen Tint"), false, function(v)
    VFX.ScreenTint = v
    VFXSetEffect("ScreenTint", "ColorCorrectionEffect", {
        TintColor = Color3.fromRGB(205, 225, 255), Saturation = 0.08, Contrast = 0.04,
    }, v)
end)
UI_TABS.Visuals:Toggle(VisualText("20 · Дополнительное свечение", "20 · Extra Bloom"), false, function(v)
    VFX.ExtraBloom = v
    VFXSetEffect("ExtraBloom", "BloomEffect", {Intensity = 0.55, Size = 32, Threshold = 0.9}, v)
end)
UI_TABS.Visuals:Toggle(VisualText("21 · Мягкое размытие", "21 · Soft Blur"), false, function(v)
    VFX.SoftBlur = v
    VFXSetEffect("SoftBlur", "BlurEffect", {Size = 3}, v)
end)
UI_TABS.Visuals:Toggle(VisualText("22 · Фокус камеры", "22 · Camera Focus"), false, function(v)
    VFX.CameraFocus = v
    VFXSetEffect("CameraFocus", "DepthOfFieldEffect", {
        FarIntensity = 0.12, NearIntensity = 0.05, FocusDistance = 30,
        InFocusRadius = 24, Enabled = true,
    }, v)
end)

-- 23–27: atmosphere and world visuals
UI_TABS.Visuals:Section(VisualText("Эффекты мира · Атмосфера", "World FX · Atmosphere"))
UI_TABS.Visuals:Toggle(VisualText("23 · Частицы атмосферы", "23 · Ambient Particles"), false, function(v)
    VFX.AmbientParticles = v
    local c = LocalPlayer.Character
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if r then
        local old = r:FindFirstChild("SiriusLoader_Ambient")
        if old then old:Destroy() end
        if v then
            local em = New("ParticleEmitter", {
                Name = "SiriusLoader_Ambient", Rate = 12, Lifetime = NumberRange.new(1, 2),
                Speed = NumberRange.new(0.3, 1.2), SpreadAngle = Vector2.new(180, 180),
                LightEmission = 0.6, Size = NumberSequence.new(0.12, 0),
                Transparency = NumberSequence.new(0.2, 1),
                Color = ColorSequence.new(Theme.Accent),
                Texture = "rbxasset://textures/particles/sparkles_main.dds",
            }, r)
        end
    end
end)
UI_TABS.Visuals:Toggle(VisualText("24 · Звёздные частицы", "24 · Star Particles"), false, function(v)
    VFX.StarParticles = v
    VFXSetEffect("StarColor", "ColorCorrectionEffect", {
        Saturation = 0.22, Contrast = 0.06, TintColor = Color3.fromRGB(235, 225, 255),
    }, v)
end)
UI_TABS.Visuals:Toggle(VisualText("25 · Снежная атмосфера", "25 · Snow Atmosphere"), false, function(v)
    VFX.Snow = v
    local c = LocalPlayer.Character
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if r then
        local old = r:FindFirstChild("SiriusLoader_Snow")
        if old then old:Destroy() end
        if v then
            New("ParticleEmitter", {
                Name = "SiriusLoader_Snow", Rate = 35, Lifetime = NumberRange.new(2, 4),
                Speed = NumberRange.new(2, 5), Acceleration = Vector3.new(0, -2, 0),
                SpreadAngle = Vector2.new(180, 180), RotSpeed = NumberRange.new(-30, 30),
                Size = NumberSequence.new(0.08, 0.14), Transparency = NumberSequence.new(0.15, 0.5),
                Color = ColorSequence.new(Color3.fromRGB(235, 245, 255)),
                Texture = "rbxasset://textures/particles/sparkles_main.dds",
            }, r)
        end
    end
end)
UI_TABS.Visuals:Toggle(VisualText("26 · Дополнительный туман", "26 · Extra Fog"), false, function(v)
    VFX.ExtraFog = v
    VFXSetEffect("ExtraFog", "ColorCorrectionEffect", {
        Contrast = -0.04, Saturation = -0.08, TintColor = Color3.fromRGB(220, 230, 245),
    }, v)
end)
UI_TABS.Visuals:Toggle(VisualText("27 · Дополнительные солнечные лучи", "27 · Extra Sun Rays"), false, function(v)
    VFX.ExtraSunRays = v
    VFXSetEffect("ExtraSunRays", "SunRaysEffect", {Intensity = 0.12, Spread = 0.8}, v)
end)

-- 28–30: finishing touches
UI_TABS.Visuals:Section(VisualText("HUD · Финальные эффекты", "HUD · Finishing touches"))
UI_TABS.Visuals:Toggle(VisualText("28 · Неоновый оттенок мира", "28 · Neon World Tint"), false, function(v)
    VFX.NeonWorld = v
    VFXSetEffect("NeonWorld", "ColorCorrectionEffect", {
        Saturation = 0.35, Contrast = 0.12, TintColor = Color3.fromRGB(220, 235, 255),
    }, v)
end)
UI_TABS.Visuals:Toggle(VisualText("29 · Центральная точка", "29 · Center Dot"), false, function(v)
    VFX.DotCrosshair = v
    if VFXGui.CenterDot then VFXGui.CenterDot:Destroy() VFXGui.CenterDot = nil end
    if v then
        local dot = New("Frame", {
            Name = "SiriusLoader_CenterDot", AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 4, 0, 4),
            BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, ZIndex = 55,
        }, ScreenGui)
        Round(dot, 4)
        VFXGui.CenterDot = dot
    end
end)
UI_TABS.Visuals:Toggle(VisualText("30 · Пульсирующий прицел", "30 · Pulse Crosshair"), false, function(v)
    VFX.PulseCrosshair = v
    if VFXGui.PulseDot then VFXGui.PulseDot:Destroy() VFXGui.PulseDot = nil end
    if v then
        local dot = New("Frame", {
            Name = "SiriusLoader_PulseDot", AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 8, 0, 8),
            BackgroundColor3 = Theme.Accent, BackgroundTransparency = 0.15,
            BorderSizePixel = 0, ZIndex = 56,
        }, ScreenGui)
        Round(dot, 8)
        VFXGui.PulseDot = dot
        task.spawn(function()
            while VFX.PulseCrosshair and dot.Parent do
                Tween(dot, 0.45, {Size = UDim2.new(0, 13, 0, 13), BackgroundTransparency = 0.55})
                task.wait(0.45)
                if not (VFX.PulseCrosshair and dot.Parent) then break end
                Tween(dot, 0.45, {Size = UDim2.new(0, 6, 0, 6), BackgroundTransparency = 0.1})
                task.wait(0.45)
            end
        end)
    end
end)

OnUnload(function()
    if VFXCharacterConn then VFXCharacterConn:Disconnect() VFXCharacterConn = nil end
    for _, c in ipairs(VFXConns) do pcall(function() c:Disconnect() end) end
    table.clear(VFXConns)
    VFXRemoveDrawings()
    VFXDestroyParts()
    for _, obj in pairs(VFXHighlights) do pcall(function() if typeof(obj) == "Instance" then obj:Destroy() end end) end
    table.clear(VFXHighlights)
    for _, obj in pairs(VFXGui) do pcall(function() obj:Destroy() end) end
    table.clear(VFXGui)
    for _, obj in pairs(VFXEffects) do
        pcall(function()
            if typeof(obj) == "Instance" then
                if obj:IsA("Folder") then
                    for _, child in ipairs(obj:GetChildren()) do child:Destroy() end
                end
                obj:Destroy()
            elseif type(obj) == "table" then
                for _, child in ipairs(obj) do child:Destroy() end
            end
        end)
    end
    table.clear(VFXEffects)
    local c = LocalPlayer.Character
    if c then
        for _, d in ipairs(c:GetDescendants()) do
            if d.Name:find("^SiriusLoader_") then pcall(function() d:Destroy() end) end
        end
    end
end)




end)()

-- ==================== ESP MODULE: OVERLAYS / CHAMS / SUSPECT DETECTOR ====================
;(function()
    local VFX = SharedVFX
    if not VFX then
        warn("[SiriusLoader ESP] VFX state was not initialized.")
    else
        ESPLineThickness = math.clamp(tonumber(Config.ESPLineThickness) or ESPLineThickness, 0.5, 8)
        ESPBoxThickness = math.clamp(tonumber(Config.ESPBoxThickness) or ESPBoxThickness, 0.5, 8)
        ESPHealthThickness = math.clamp(tonumber(Config.ESPHealthThickness) or ESPHealthThickness, 2, 10)
        ESPHeadOutlineThickness = math.clamp(tonumber(Config.ESPHeadOutlineThickness) or ESPHeadOutlineThickness, 1, 5)
        ESPNameTextSize = math.clamp(tonumber(Config.ESPNameTextSize) or ESPNameTextSize, 10, 22)
        ESPDistanceTextSize = math.clamp(tonumber(Config.ESPDistanceTextSize) or ESPDistanceTextSize, 9, 20)
        ESPHealthTextSize = math.clamp(tonumber(Config.ESPHealthTextSize) or ESPHealthTextSize, 9, 18)
        local validESPBoxStyles = {Corners = true, Box2D = true, Box3D = true}
        Config.ESPBoxStyle = validESPBoxStyles[Config.ESPBoxStyle] and Config.ESPBoxStyle or "Corners"
        VFX.BoxStyle = Config.ESPBoxStyle
        local validTracerOrigins = {Character = true, Cursor = true, Bottom = true, Center = true}
        Config.ESPTracerOrigin = validTracerOrigins[Config.ESPTracerOrigin] and Config.ESPTracerOrigin or "Bottom"
        VFX.TracerOrigin = Config.ESPTracerOrigin
        Config.ESPLayoutOffsets = type(Config.ESPLayoutOffsets) == "table" and Config.ESPLayoutOffsets or {}
        ESPLayoutOffsets = Config.ESPLayoutOffsets
        for _, layoutKey in ipairs({"box", "name", "head", "health", "distance", "tracer"}) do
            local offset = ESPLayoutOffsets[layoutKey]
            if type(offset) ~= "table" then offset = {}; ESPLayoutOffsets[layoutKey] = offset end
            offset.x = math.clamp(tonumber(offset.x) or 0, -2, 2)
            offset.y = math.clamp(tonumber(offset.y) or 0, -2, 2)
        end
        Config.ESPUnlimitedDistance = Config.ESPUnlimitedDistance ~= false
        Config.ESPMaxDistance = math.clamp(tonumber(Config.ESPMaxDistance) or 2000, 100, 10000)
        Config.ESPMinDistance = math.clamp(tonumber(Config.ESPMinDistance) or 0, 0, Config.ESPMaxDistance)
        ESPMinDistance = Config.ESPMinDistance
        local espUnlimitedDistance = Config.ESPUnlimitedDistance
        ESPMaxDistance = espUnlimitedDistance and math.huge or Config.ESPMaxDistance
        if tonumber(Config.ESPChamsFillVersion) ~= 2 then
            Config.ESPChamsFillTransparency = 0.18
            Config.ESPChamsFillVersion = 2
        end
        ESPChamsFillTransparency = math.clamp(tonumber(Config.ESPChamsFillTransparency) or ESPChamsFillTransparency, 0.05, 1)
        ESPChamsOutlineTransparency = math.clamp(tonumber(Config.ESPChamsOutlineTransparency) or ESPChamsOutlineTransparency, 0, 1)

        ESPColors = {
            Tracer = Color3.fromRGB(255, 85, 105),
            Box = Color3.fromRGB(85, 190, 255),
            Head = Color3.new(1, 1, 1),
            Skeleton = Color3.new(1, 1, 1),
            Name = Color3.fromRGB(245, 245, 250),
            Health = Color3.fromRGB(100, 230, 135),
            Distance = Color3.fromRGB(230, 235, 245),
            ChamsFill = Color3.fromRGB(70, 180, 255),
            ChamsOutline = Color3.fromRGB(255, 255, 255),
            Suspect = Color3.fromRGB(255, 55, 75),
        }

        local palette = {
            {name = "Красный", color = Color3.fromRGB(255, 75, 90)},
            {name = "Оранжевый", color = Color3.fromRGB(255, 145, 70)},
            {name = "Жёлтый", color = Color3.fromRGB(255, 220, 80)},
            {name = "Лайм", color = Color3.fromRGB(130, 245, 110)},
            {name = "Зелёный", color = Color3.fromRGB(60, 205, 125)},
            {name = "Бирюзовый", color = Color3.fromRGB(55, 220, 205)},
            {name = "Голубой", color = Color3.fromRGB(75, 190, 255)},
            {name = "Синий", color = Color3.fromRGB(75, 115, 255)},
            {name = "Фиолетовый", color = Color3.fromRGB(185, 115, 255)},
            {name = "Розовый", color = Color3.fromRGB(255, 105, 195)},
            {name = "Белый", color = Color3.new(1, 1, 1)},
            {name = "Серый", color = Color3.fromRGB(145, 153, 170)},
        }
        local paletteIndex = {Tracer = 1, Box = 2, Head = 11, Skeleton = 11, Name = 6, Health = 3, Distance = 6, ChamsFill = 2, ChamsOutline = 6, Suspect = 1}
        Config.ESPColors = type(Config.ESPColors) == "table" and Config.ESPColors or {}
        for key, fallbackColor in pairs(ESPColors) do
            local saved = Config.ESPColors[key]
            if type(saved) == "table" then
                ESPColors[key] = Color3.fromRGB(
                    math.clamp(tonumber(saved[1]) or math.floor(fallbackColor.R * 255), 0, 255),
                    math.clamp(tonumber(saved[2]) or math.floor(fallbackColor.G * 255), 0, 255),
                    math.clamp(tonumber(saved[3]) or math.floor(fallbackColor.B * 255), 0, 255)
                )
                for index, entry in ipairs(palette) do
                    if math.abs(ESPColors[key].R - entry.color.R) < 0.001
                        and math.abs(ESPColors[key].G - entry.color.G) < 0.001
                        and math.abs(ESPColors[key].B - entry.color.B) < 0.001 then
                        paletteIndex[key] = index
                        break
                    end
                end
            end
        end

        local function saveESPColor(key)
            local color = ESPColors[key]
            Config.ESPColors[key] = {
                math.floor(color.R * 255 + 0.5),
                math.floor(color.G * 255 + 0.5),
                math.floor(color.B * 255 + 0.5),
            }
            SaveConfig()
        end

        local validChamsStyles = {
            ["Glow + Fill"] = true, Glow = true, Classic = true, Outline = true, Flat = true,
        }
        ESPChamsStyle = validChamsStyles[Config.ESPChamsStyle] and Config.ESPChamsStyle or "Glow + Fill"
        ESPChamsFillEnabled = Config.ESPChamsFillEnabled ~= false
        ESPChamsOutlineEnabled = Config.ESPChamsOutlineEnabled ~= false
        ESPChamsGlowEnabled = Config.ESPChamsGlowEnabled ~= false
        ESPChamsThroughWalls = Config.ESPChamsThroughWalls ~= false
        ESPChamsGlowIntensity = math.clamp(tonumber(Config.ESPChamsGlowIntensity) or 0.6, 0, 1)

        Config.ESPManualMarks = type(Config.ESPManualMarks) == "table" and Config.ESPManualMarks or {}
        ESPManualMarks = Config.ESPManualMarks
        Config.ESPTrustedPlayers = type(Config.ESPTrustedPlayers) == "table" and Config.ESPTrustedPlayers or {}
        local trustedPlayers = Config.ESPTrustedPlayers

        ESPIsManualMarked = function(player)
            return player ~= nil and ESPManualMarks[tostring(player.UserId)] == true
        end

        local function hasTrueAttribute(instance, attributeNames)
            if not instance then return false end
            for _, attributeName in ipairs(attributeNames) do
                local ok, value = pcall(function() return instance:GetAttribute(attributeName) end)
                if ok and value == true then return true end
            end
            return false
        end

        local function hasPrivilegedRole(player, character)
            local adminFlags = {"IsAdmin", "Admin", "IsModerator", "IsStaff", "IsDeveloper", "IsOwner", "StaffMember"}
            if hasTrueAttribute(player, adminFlags) or hasTrueAttribute(character, adminFlags) then
                return true
            end
            local roleAttributes = {"Role", "GroupRole", "TeamRole", "RankName", "Permission"}
            for _, instance in ipairs({player, character}) do
                if instance then
                    for _, attributeName in ipairs(roleAttributes) do
                        local ok, value = pcall(function() return instance:GetAttribute(attributeName) end)
                        if ok and type(value) == "string" then
                            local role = string.lower(value)
                            if role:find("admin", 1, true) or role:find("owner", 1, true)
                                or role:find("moderator", 1, true) or role:find("staff", 1, true)
                                or role:find("developer", 1, true) or role:find("creator", 1, true) then
                                return true
                            end
                        end
                    end
                end
            end

            local teamName = player.Team and string.lower(player.Team.Name or "") or ""
            if teamName:find("admin", 1, true) or teamName:find("moderator", 1, true)
                or teamName:find("staff", 1, true) or teamName:find("developer", 1, true)
                or teamName:find("owner", 1, true) then
                return true
            end
            return false
        end

        ESPIsTrusted = function(player)
            if not player then return false end
            if trustedPlayers[tostring(player.UserId)] == true then return true end
            return hasPrivilegedRole(player, player.Character)
        end

        ESPHasLegitMovementOverride = function(player, character, humanoid, signal)
            local attributesBySignal = {
                speed = {"IsSprinting", "Sprinting", "DashActive", "IsDashing", "SpeedBoostActive", "HasSpeedBoost", "MovementOverride"},
                jump = {"DoubleJump", "CanDoubleJump", "AirJumpEnabled", "JumpBoostActive", "MovementOverride"},
                flight = {"IsFlying", "Flying", "FlightActive", "CanFly", "AdminFly", "MovementOverride"},
                teleport = {"IsTeleporting", "Teleporting", "DashActive", "IsDashing", "InCutscene", "MovementOverride"},
                fling = {"IsKnockedBack", "KnockbackActive", "Ragdolled", "IsRagdolled", "VehicleMovement"},
                noclip = {"NoclipAllowed", "IsNoclip", "GhostMode", "MovementOverride"},
            }
            local names = attributesBySignal[signal] or {}
            return hasTrueAttribute(player, names)
                or hasTrueAttribute(character, names)
                or hasTrueAttribute(humanoid, names)
        end

        local function ESPIsSuspectFallback(player)
            if ESPIsManualMarked(player) then return true end
            if ESPIsTrusted and ESPIsTrusted(player) then return false end
            local data = ESPDetectionState and ESPDetectionState[player]
            if not data or type(data.flags) ~= "table" then return false end
            local now = os.clock()
            local activeCount = 0
            for _, expiresAt in pairs(data.flags) do
                if expiresAt > now then activeCount += 1 end
            end
            return activeCount >= 2
        end
        ESPIsSuspect = ESPIsSuspectFallback

        local ESPChams = {}
        local ESPApplyChams
        local previewChamsOutlineFrame, previewChamsGlowFrame
        local previewChamsOutlineStroke, previewChamsGlowStroke
        local refreshPreview
        local applyProjectedPreviewLayout
        local function refreshAllESPVisuals()
            for _, player in ipairs(Players:GetPlayers()) do
                if VFX.Chams then
                    ESPApplyChams(player)
                end
            end
            if refreshPreview then refreshPreview() end
        end

        UI_TABS.ESP:Section("ESP")
        UI_TABS.ESP:Label("Настройка отображения игроков. Дистанция показывается в studs.")
        UI_TABS.ESP:Toggle(VisualText("Без ограничения дистанции", "Unlimited ESP distance"), espUnlimitedDistance, function(on)
            espUnlimitedDistance = on
            Config.ESPUnlimitedDistance = on
            ESPMaxDistance = on and math.huge or Config.ESPMaxDistance
            SaveConfig()
        end, true)
        local espDistanceRange = UI_TABS.ESP:RangeSlider(
            VisualText("Диапазон ESP (studs)", "ESP distance range (studs)"),
            0, 10000, Config.ESPMinDistance, Config.ESPMaxDistance,
            function(minimum, maximum)
                Config.ESPMinDistance = math.clamp(math.floor(minimum), 0, 10000)
                Config.ESPMaxDistance = math.clamp(math.floor(maximum), 100, 10000)
                ESPMinDistance = Config.ESPMinDistance
                if not espUnlimitedDistance then ESPMaxDistance = Config.ESPMaxDistance end
            end
        )
        espDistanceRange.OnRelease = SaveConfig
        UI_TABS.ESP:Toggle(VisualText("Линии до игроков", "Player tracers"), false, function(on)
            VFX.Tracers = on
        end)
        local tracerOriginOptions = {
            {id = "Character", ru = "От персонажа", en = "From character"},
            {id = "Cursor", ru = "От курсора", en = "From cursor"},
            {id = "Bottom", ru = "От низа экрана", en = "From screen bottom"},
            {id = "Center", ru = "От центра экрана", en = "From screen center"},
        }
        local function tracerOriginText()
            for _, option in ipairs(tracerOriginOptions) do
                if option.id == VFX.TracerOrigin then
                    return Config.Language == "en" and option.en or option.ru
                end
            end
            return "От низа экрана"
        end
        local tracerOriginButton
        local function refreshTracerOriginButton()
            tracerOriginButton.Text = VisualText("Начало трейсеров: ", "Tracer origin: ") .. tracerOriginText()
        end
        tracerOriginButton = UI_TABS.ESP:Button(
            VisualText("Начало трейсеров: ", "Tracer origin: ") .. tracerOriginText(),
            function()
                local currentIndex = 1
                for index, option in ipairs(tracerOriginOptions) do
                    if option.id == VFX.TracerOrigin then currentIndex = index break end
                end
                VFX.TracerOrigin = tracerOriginOptions[currentIndex % #tracerOriginOptions + 1].id
                Config.ESPTracerOrigin = VFX.TracerOrigin
                refreshTracerOriginButton()
                if applyProjectedPreviewLayout then applyProjectedPreviewLayout(false) end
                SaveConfig()
            end,
            true
        )
        UI_TABS.ESP:Toggle("Рамки игроков", false, function(on)
            VFX.Boxes = on
        end)
        local boxStyles = {
            {id = "Corners", ru = "Углы", en = "Corners"},
            {id = "Box2D", ru = "2D коробка", en = "2D box"},
            {id = "Box3D", ru = "3D коробка", en = "3D box"},
        }
        local function boxStyleText()
            for _, style in ipairs(boxStyles) do
                if style.id == VFX.BoxStyle then
                    return Config.Language == "en" and style.en or style.ru
                end
            end
            return "Углы"
        end
        local boxStyleButton
        local function refreshBoxStyleButton()
            boxStyleButton.Text = VisualText("Тип рамки: ", "Box type: ") .. boxStyleText()
        end
        boxStyleButton = UI_TABS.ESP:Button(VisualText("Тип рамки: ", "Box type: ") .. boxStyleText(), function()
            local currentIndex = 1
            for i, style in ipairs(boxStyles) do
                if style.id == VFX.BoxStyle then currentIndex = i break end
            end
            VFX.BoxStyle = boxStyles[currentIndex % #boxStyles + 1].id
            Config.ESPBoxStyle = VFX.BoxStyle
            refreshBoxStyleButton()
            if refreshPreview then refreshPreview() end
            if applyProjectedPreviewLayout then applyProjectedPreviewLayout(false) end
            SaveConfig()
        end, true)
        UI_TABS.ESP:Toggle(VisualText("Скелет и обводка головы", "Skeleton and head outline"), false, function(on)
            VFX.Skeleton = on
        end)
        UI_TABS.ESP:Toggle("Имена игроков", false, function(on)
            VFX.Names = on
        end)
        VFX.HealthText = Config.ESPHealthText ~= false
        UI_TABS.ESP:Toggle("Полосы здоровья", false, function(on)
            VFX.HealthBars = on
        end)
        UI_TABS.ESP:Toggle("Число HP рядом с полосой", VFX.HealthText, function(on)
            VFX.HealthText = on
            Config.ESPHealthText = on
            if refreshPreview then refreshPreview() end
            SaveConfig()
        end, true)
        UI_TABS.ESP:Toggle("Дистанция до игрока", false, function(on)
            VFX.Distances = on
        end)
        UI_TABS.ESP:Toggle("Цвета команд", false, function(on)
            VFX.TeamColors = on
        end, true)

        local function ESPChamsDepthMode()
            return ESPChamsThroughWalls and Enum.HighlightDepthMode.AlwaysOnTop
                or Enum.HighlightDepthMode.Occluded
        end

        local function ESPApplyChamsVisuals(player)
            local layer = ESPChams[player]
            if not layer or not layer.base or not layer.base.Parent then return end
            local marked = ESPIsManualMarked(player)
            local suspicious = ESPIsSuspect(player)
            local activeColor = (marked or suspicious) and ESPColors.Suspect or ESPColors.ChamsFill

            local style = ESPChamsStyle
            local useGlow = ESPChamsGlowEnabled and (style == "Glow" or style == "Glow + Fill")
            local useFill = ESPChamsFillEnabled and style ~= "Outline" and style ~= "Glow"
            local useOutline = ESPChamsOutlineEnabled and style ~= "Flat"
            local glowStrength = math.clamp(ESPChamsGlowIntensity, 0, 1)
            local highlight = layer.base

            -- Keep the actual Adornee separate from its Highlight instance. Parenting
            -- Highlight under Workspace is the stable path used by the previous version.
            highlight.Adornee = player.Character
            highlight.FillColor = activeColor
            highlight.OutlineColor = ESPColors.ChamsOutline
            highlight.FillTransparency = useFill and ESPChamsFillTransparency or 1
            highlight.OutlineTransparency = useOutline
                and math.clamp(ESPChamsOutlineTransparency, 0, 1) or 1
            highlight.DepthMode = ESPChamsDepthMode()
            highlight.Enabled = useFill or useOutline

            -- Glow is a dedicated outline layer, not just a colour change on the
            -- regular outline. It is allocated only once per player and enabled
            -- only for Glow / Glow + Fill styles.
            local glow = layer.glow
            if useGlow then
                if not glow or not glow.Parent then
                    glow = Instance.new("Highlight")
                    glow.Name = "SiriusLoader_ESPChamsGlow"
                    glow.Enabled = false
                    glow.Adornee = player.Character
                    glow.FillTransparency = 1
                    glow.OutlineColor = activeColor
                    glow.OutlineTransparency = 1
                    glow.DepthMode = ESPChamsDepthMode()
                    glow.Parent = workspace
                    layer.glow = glow
                end
                glow.Adornee = player.Character
                glow.FillTransparency = 1
                glow.OutlineColor = activeColor
                glow.OutlineTransparency = math.clamp(0.76 - glowStrength * 0.48, 0.18, 0.76)
                glow.DepthMode = ESPChamsDepthMode()
                glow.Enabled = true
            elseif glow then
                pcall(function() glow:Destroy() end)
                layer.glow = nil
            end
        end

        local function ESPRemoveChams(player)
            local old = ESPChams[player]
            if old then
                for _, object in pairs(old) do
                    if typeof(object) == "Instance" then
                        pcall(function() object:Destroy() end)
                    end
                end
                ESPChams[player] = nil
            end
        end

        ESPApplyChams = function(player)
            if player == LocalPlayer then return end
            local character = player.Character
            if not VFX.Chams or not character then
                ESPRemoveChams(player)
                return
            end
            do
                local localRoot = GetRoot()
                local targetRoot = character:FindFirstChild("HumanoidRootPart")
                if localRoot and targetRoot then
                    local distance = (localRoot.Position - targetRoot.Position).Magnitude
                    if distance < ESPMinDistance or distance > ESPMaxDistance then
                        ESPRemoveChams(player)
                        return
                    end
                end
            end

            local layer = ESPChams[player]
            if not layer or not layer.base or not layer.base.Parent
                or layer.base.Adornee ~= character or layer.base.Parent ~= workspace then
                ESPRemoveChams(player)
                -- Clear orphaned layers left by older executions before rebuilding
                -- the pair managed by this ESP instance.
                local legacyHighlightNames = {
                    SiriusLoader_ESPChams = true,
                    SiriusLoader_ESPChamsGlow = true,
                    SiriusLoader_ESPChamsGlowInner = true,
                    SiriusLoader_ESPChamsGlowOuter = true,
                }
                for _, container in ipairs({workspace, character}) do
                    for _, object in ipairs(container:GetChildren()) do
                        if object:IsA("Highlight") and legacyHighlightNames[object.Name]
                            and object.Adornee == character then
                            pcall(function() object:Destroy() end)
                        end
                    end
                end
                local baseHighlight = Instance.new("Highlight")
                baseHighlight.Name = "SiriusLoader_ESPChams"
                baseHighlight.Enabled = false
                baseHighlight.Adornee = character
                baseHighlight.FillColor = ESPColors.ChamsFill
                baseHighlight.OutlineColor = ESPColors.ChamsOutline
                baseHighlight.FillTransparency = 1
                baseHighlight.OutlineTransparency = 1
                baseHighlight.DepthMode = ESPChamsDepthMode()
                baseHighlight.Parent = workspace

                layer = {base = baseHighlight}
                ESPChams[player] = layer
            end
            ESPApplyChamsVisuals(player)
        end

        UI_TABS.ESP:Toggle(VisualText("Чамсы", "Chams"), false, function(on)
            VFX.Chams = on
            for _, player in ipairs(Players:GetPlayers()) do
                if on then ESPApplyChams(player) else ESPRemoveChams(player) end
            end
            if refreshPreview then refreshPreview() end
        end)

        local chamsStyles = {
            {id = "Glow + Fill", ru = "Свечение + заливка", en = "Glow + Fill"},
            {id = "Glow", ru = "Только свечение", en = "Glow only"},
            {id = "Classic", ru = "Классика", en = "Classic"},
            {id = "Outline", ru = "Только контур", en = "Outline only"},
            {id = "Flat", ru = "Плоская заливка", en = "Flat fill"},
        }
        local function chamsStyleText()
            for _, style in ipairs(chamsStyles) do
                if style.id == ESPChamsStyle then
                    return Config.Language == "en" and style.en or style.ru
                end
            end
            return ESPChamsStyle
        end
        local function refreshChamsSettings()
            for player in pairs(ESPChams) do
                ESPApplyChams(player)
            end
            if refreshPreview then refreshPreview() end
        end
        local chamsStyleButton
        local function refreshChamsStyleButton()
            chamsStyleButton.Text = VisualText("Стиль чамсов: ", "Chams style: ") .. chamsStyleText()
        end
        chamsStyleButton = UI_TABS.ESP:Button(VisualText("Стиль чамсов: ", "Chams style: ") .. chamsStyleText(), function()
            local currentIndex = 1
            for i, style in ipairs(chamsStyles) do
                if style.id == ESPChamsStyle then currentIndex = i break end
            end
            ESPChamsStyle = chamsStyles[currentIndex % #chamsStyles + 1].id
            Config.ESPChamsStyle = ESPChamsStyle
            refreshChamsStyleButton()
            refreshChamsSettings()
            SaveConfig()
        end, true)

        UI_TABS.ESP:Toggle(VisualText("Заливка", "Fill"), ESPChamsFillEnabled, function(on)
            ESPChamsFillEnabled = on
            Config.ESPChamsFillEnabled = on
            refreshChamsSettings()
            SaveConfig()
        end, true)
        UI_TABS.ESP:Toggle(VisualText("Контур", "Outline"), ESPChamsOutlineEnabled, function(on)
            ESPChamsOutlineEnabled = on
            Config.ESPChamsOutlineEnabled = on
            refreshChamsSettings()
            SaveConfig()
        end, true)
        UI_TABS.ESP:Toggle(VisualText("Glow · мягкое свечение", "Glow · soft halo"), ESPChamsGlowEnabled, function(on)
            ESPChamsGlowEnabled = on
            Config.ESPChamsGlowEnabled = on
            refreshChamsSettings()
            SaveConfig()
        end, true)
        UI_TABS.ESP:Toggle(VisualText("Видеть сквозь стены", "Visible through walls"), ESPChamsThroughWalls, function(on)
            ESPChamsThroughWalls = on
            Config.ESPChamsThroughWalls = on
            refreshChamsSettings()
            SaveConfig()
        end, true)
        local chamsGlowSlider = UI_TABS.ESP:Slider(VisualText("Сила свечения", "Glow intensity"), 0, 1, ESPChamsGlowIntensity, function(v)
            ESPChamsGlowIntensity = v
            Config.ESPChamsGlowIntensity = v
            refreshChamsSettings()
        end, 2)
        chamsGlowSlider.OnRelease = SaveConfig
        UI_TABS.ESP:Label(VisualText(
            "Заливка становится заметнее при меньшей прозрачности. Дополнительный слой Glow создаётся только для стилей со свечением.",
            "Lower fill transparency makes chams more visible. The extra Glow layer is only allocated for glow styles."
        ))

        -- The right-hand preview uses a real Roblox Bacon avatar in a ViewportFrame.
        UI_TABS.ESP:Section("Пример · Bacon")
        local previewSection = UI_TABS.ESP.Items[#UI_TABS.ESP.Items]
        local baconModel
        local baconBasePivot
        local previewIdleTrack, previewIdleAnimation
        local previewPoseConnection
        local previewPoseAccumulator = 0
        local baconRotation = 0
        local baconPitch = 0
        local function rotateBacon(direction)
            if not baconModel or not baconModel.Parent or not baconBasePivot then
                Notify("Bacon", VisualText("Модель ещё загружается", "Avatar is still loading"), 2)
                return
            end
            baconRotation = (baconRotation + direction * 45) % 360
            baconModel:PivotTo(baconBasePivot * CFrame.Angles(math.rad(baconPitch), math.rad(baconRotation), 0))
            if applyProjectedPreviewLayout then applyProjectedPreviewLayout(false) end
        end
        UI_TABS.ESP:Button(VisualText("Повернуть Bacon влево ↶", "Rotate Bacon left ↶"), function()
            rotateBacon(-1)
        end, true)
        UI_TABS.ESP:Button(VisualText("Повернуть Bacon вправо ↷", "Rotate Bacon right ↷"), function()
            rotateBacon(1)
        end, true)
        local previewParent = (previewSection and previewSection.Content) or UI_TABS.ESP.Page
        local preview = New("ViewportFrame", {
            Name = "SiriusESPPreview",
            BackgroundColor3 = Color3.fromRGB(17, 20, 28),
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 328),
            Ambient = Color3.fromRGB(180, 180, 190),
            LightColor = Color3.fromRGB(255, 255, 255),
            LightDirection = Vector3.new(-1, -1, -1),
            ClipsDescendants = true,
            LayoutOrder = UI_TABS.ESP.Order,
        }, previewParent)
        Round(preview, 12)
        preview.ZIndex = 1
        if previewParent and previewParent:IsA("GuiObject") then previewParent.ClipsDescendants = true end
        local previewCard = previewSection and previewSection.Frame
        if previewCard and previewCard:IsA("GuiObject") then previewCard.ClipsDescendants = true end
        New("UIStroke", {Color = Color3.fromRGB(65, 75, 92), Transparency = 0.3, Thickness = 1}, preview)

        local previewWorld = Instance.new("WorldModel")
        previewWorld.Parent = preview
        baconModel = Instance.new("Model")
        baconModel.Name = "BaconLoading"
        baconModel.Parent = previewWorld

        local previewCamera = Instance.new("Camera")
        previewCamera.FieldOfView = 34
        previewCamera.CFrame = CFrame.new(Vector3.new(0, 2.8, 9), Vector3.new(0, 2.45, 0))
        previewCamera.Parent = preview
        preview.CurrentCamera = previewCamera

        -- Roblox Highlight effects do not render inside ViewportFrames.
        -- Use projected UI strokes as an honest visual approximation for this preview.
        previewChamsGlowFrame = New("Frame", {
            Name = "SiriusESPPreviewChamsGlow",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Visible = false,
            Active = false,
            ZIndex = 3,
        }, preview)
        previewChamsGlowStroke = New("UIStroke", {
            Color = ESPColors.ChamsFill,
            Thickness = 6,
            Transparency = 0.78,
            LineJoinMode = Enum.LineJoinMode.Round,
        }, previewChamsGlowFrame)
        previewChamsOutlineFrame = New("Frame", {
            Name = "SiriusESPPreviewChamsOutline",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Visible = false,
            Active = false,
            ZIndex = 4,
        }, preview)
        previewChamsOutlineStroke = New("UIStroke", {
            Color = ESPColors.ChamsOutline,
            Thickness = 2,
            Transparency = 0,
            LineJoinMode = Enum.LineJoinMode.Round,
        }, previewChamsOutlineFrame)

        if tonumber(Config.ESPPreviewLayoutVersion) ~= 6 then
            -- Version 6 fixes ViewportFrame camera projection units (normalized values
            -- were previously mistaken for pixels). Discard offsets written by that layout.
            Config.ESPPreviewLayout = {}
            Config.ESPLayoutOffsets = {}
            ESPLayoutOffsets = Config.ESPLayoutOffsets
            Config.ESPPreviewLayoutVersion = 6
        end
        -- Preview positions are recalculated from the actual avatar bounds in pixel space.
        Config.ESPPreviewLayout = {}
        Config.ESPLayoutOffsets = type(Config.ESPLayoutOffsets) == "table" and Config.ESPLayoutOffsets or {}
        ESPLayoutOffsets = Config.ESPLayoutOffsets
        local defaultLayout = {
            name = {x = 112, y = 12},
            box = {x = 100, y = 48},
            head = {x = 146, y = 65},
            health = {x = 90, y = 96},
            distance = {x = 112, y = 270},
            tracer = {x = 190, y = 245},
        }
        local projectedBaseLayout = {}
        local previewElements = {}
        local previewDragConns = {}
        local dragState = nil

        local function layoutPosition(key)
            local def = defaultLayout[key]
            return UDim2.fromOffset(def.x, def.y)
        end

        local function previewLayoutOffset(key, width, height)
            local value = ESPLayoutOffsets and ESPLayoutOffsets[key]
            if type(value) ~= "table" then return Vector2.zero end
            local x = math.clamp(tonumber(value.x) or 0, -1.5, 1.5)
            local y = math.clamp(tonumber(value.y) or 0, -1.5, 1.5)
            return Vector2.new(x * width, y * height)
        end

        local function makePreviewElement(key, className, props)
            props.Position = layoutPosition(key)
            props.Active = true
            props.Visible = false -- показываем ESP только после загрузки и проекции настоящего аватара
            props.ZIndex = 2
            local element = New(className, props, preview)
            element:SetAttribute("SiriusESPLayoutKey", key)
            previewElements[key] = element
            element.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragState = {
                        object = element,
                        key = key,
                        startInput = input.Position,
                        startPosition = element.Position,
                        touch = input.UserInputType == Enum.UserInputType.Touch and input or nil,
                        mode = key == "box" and "rotate" or "layout",
                        startRotation = key == "box" and baconRotation or nil,
                        startPitch = key == "box" and baconPitch or nil,
                    }
                end
            end)
            return element
        end

        local previewName = makePreviewElement("name", "TextLabel", {
            BackgroundColor3 = Color3.fromRGB(10, 12, 18),
            BackgroundTransparency = 0.18,
            Size = UDim2.fromOffset(112, 22),
            Font = Enum.Font.GothamBold,
            Text = "Bacon",
            TextColor3 = ESPColors.Name,
            TextSize = 11,
            TextStrokeTransparency = 0.65,
            TextXAlignment = Enum.TextXAlignment.Center,
        })
        Round(previewName, 6)

        local previewBox = makePreviewElement("box", "Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(84, 178),
        })
        local previewBoxStroke = New("UIStroke", {Color = ESPColors.Box, Thickness = ESPBoxThickness, Transparency = 1}, previewBox)
        local previewCornerLines = {}
        local preview3DLines = {}
        local function makePreviewBoxLine(name)
            return New("Frame", {
                Name = name,
                BackgroundColor3 = ESPColors.Box,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(0, 0),
                Size = UDim2.fromOffset(1, 1),
                Visible = false,
                Active = false,
                ZIndex = 5,
            }, previewBox)
        end
        for index = 1, 8 do
            previewCornerLines[index] = makePreviewBoxLine("PreviewCornerLine" .. index)
        end
        for index = 1, 12 do
            preview3DLines[index] = makePreviewBoxLine("Preview3DLine" .. index)
        end

        local previewHead = makePreviewElement("head", "Frame", {
            BackgroundColor3 = ESPColors.Head,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(12, 12),
        })
        Round(previewHead, 7)
        local previewHeadStroke = New("UIStroke", {
            Color = ESPColors.Head, Thickness = ESPHeadOutlineThickness, Transparency = 0,
        }, previewHead)
        -- This preview is built in a separate IIFE, so it needs its own
        -- rig maps instead of referencing the visuals module's local tables.
        local previewSkeletonR15Bones = {
            {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
            {"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
            {"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
            {"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
            {"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
        }
        local previewSkeletonR6Bones = {
            {"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"},
            {"Torso", "Left Leg"}, {"Torso", "Right Leg"},
        }
        local previewSkeletonLines = {}
        for index = 1, #previewSkeletonR15Bones do
            previewSkeletonLines[index] = New("Frame", {
                Name = "BaconSkeletonLine" .. index,
                BackgroundColor3 = ESPColors.Skeleton,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(0, 0),
                Size = UDim2.fromOffset(2, 2),
                Visible = false,
                Active = false,
                ZIndex = 7,
            }, preview)
        end

        local previewHealthBack = makePreviewElement("health", "Frame", {
            BackgroundColor3 = Color3.fromRGB(25, 29, 37),
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(ESPHealthThickness, 120),
        })
        Round(previewHealthBack, 3)
        local previewHealth = New("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, 0),
            Size = UDim2.new(1, 0, 0.82, 0),
            ZIndex = 11,
        }, previewHealthBack)
        Round(previewHealth, 3)
        New("UIGradient", {
            Rotation = 90,
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 225, 125)),
                ColorSequenceKeypoint.new(0.5, Color3.fromRGB(245, 205, 75)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 65, 75)),
            }),
        }, previewHealth)
        local previewHealthText = New("TextLabel", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 0, -4),
            Size = UDim2.fromOffset(58, 16),
            Font = Enum.Font.GothamBold,
            Text = "82",
            TextColor3 = Color3.fromRGB(245, 247, 252),
            TextSize = ESPHealthTextSize,
            TextStrokeTransparency = 0.5,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 12,
        }, previewHealthBack)

        local previewDistance = makePreviewElement("distance", "TextLabel", {
            BackgroundColor3 = Color3.fromRGB(10, 12, 18),
            BackgroundTransparency = 0.18,
            Size = UDim2.fromOffset(92, 21),
            Font = Enum.Font.GothamBold,
            Text = "14 studs",
            TextColor3 = ESPColors.Distance,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Center,
        })
        Round(previewDistance, 6)

        local previewTracer = makePreviewElement("tracer", "Frame", {
            BackgroundColor3 = ESPColors.Tracer,
            BorderSizePixel = 0,
            BackgroundTransparency = 0.2,
            Size = UDim2.fromOffset(10, 65),
            Rotation = 0,
        })
        Round(previewTracer, 5)

        -- A custom Camera inside a ViewportFrame reports WorldToViewportPoint X/Y
        -- as normalized values, not pixels. Project manually with the ViewportFrame's
        -- real aspect ratio and pixel dimensions so every ESP widget shares one space.
        local function projectPreviewPoint(worldPosition, viewportSize)
            local cameraSpace = previewCamera.CFrame:PointToObjectSpace(worldPosition)
            local depth = -cameraSpace.Z
            if depth <= 0.05 then return nil, depth end
            local halfHeight = viewportSize.Y * 0.5
            local focalLength = halfHeight / math.max(math.tan(math.rad(previewCamera.FieldOfView) * 0.5), 0.001)
            local x = viewportSize.X * 0.5 + (cameraSpace.X * focalLength / depth)
            local y = viewportSize.Y * 0.5 - (cameraSpace.Y * focalLength / depth)
            return Vector2.new(x, y), depth
        end

        applyProjectedPreviewLayout = function(forceReset)
            if not baconModel or not baconModel.Parent or #baconModel:GetDescendants() == 0 then return end
            local viewportSize = preview.AbsoluteSize
            if viewportSize.X < 80 or viewportSize.Y < 100 then return end
            local boxCF, boxSize = baconModel:GetBoundingBox()
            local minX, minY = math.huge, math.huge
            local maxX, maxY = -math.huge, -math.huge
            local projectedPreviewCorners = {}
            local cornerIndex = 0
            for _, sx in ipairs({-1, 1}) do
                for _, sy in ipairs({-1, 1}) do
                    for _, sz in ipairs({-1, 1}) do
                        cornerIndex += 1
                        local corner = (boxCF * CFrame.new(boxSize.X * 0.5 * sx, boxSize.Y * 0.5 * sy, boxSize.Z * 0.5 * sz)).Position
                        local point = projectPreviewPoint(corner, viewportSize)
                        if point then
                            projectedPreviewCorners[cornerIndex] = point
                            minX = math.min(minX, point.X)
                            minY = math.min(minY, point.Y)
                            maxX = math.max(maxX, point.X)
                            maxY = math.max(maxY, point.Y)
                        end
                    end
                end
            end
            if minX == math.huge or maxX <= minX or maxY <= minY then return end
            local previewRootPart = baconModel:FindFirstChild("HumanoidRootPart", true)
            local previewRootPoint = previewRootPart and projectPreviewPoint(previewRootPart.Position, viewportSize)
            if previewRootPoint and VFX.BoxStyle ~= "Box3D" then
                local projectedWidth = math.max(36, maxX - minX)
                minX = previewRootPoint.X - projectedWidth * 0.5
                maxX = previewRootPoint.X + projectedWidth * 0.5
            end
            -- Do not pin a partially visible/behind-camera model to an edge.
            if maxX < 0 or minX > viewportSize.X or maxY < 0 or minY > viewportSize.Y then return end

            local pad = 12
            local left = math.clamp(minX - pad, 0, viewportSize.X - 40)
            local right = math.clamp(maxX + pad, left + 36, viewportSize.X)
            local bottomReserve = math.min(
                math.max(44, ESPDistanceTextSize + 24),
                math.max(20, viewportSize.Y - 80)
            )
            local bottomLimit = viewportSize.Y - bottomReserve
            local topLimit = math.max(0, bottomLimit - 80)
            local top = math.clamp(minY - pad, 0, topLimit)
            local bottom = math.clamp(maxY + pad, top + 80, bottomLimit)
            local boxWidth = math.max(36, right - left)
            local boxHeight = math.max(80, bottom - top)
            previewBox.Size = UDim2.fromOffset(boxWidth, boxHeight)
            previewChamsGlowFrame.Position = UDim2.fromOffset(left - 3, top - 3)
            previewChamsGlowFrame.Size = UDim2.fromOffset(boxWidth + 6, boxHeight + 6)
            previewChamsOutlineFrame.Position = UDim2.fromOffset(left, top)
            previewChamsOutlineFrame.Size = UDim2.fromOffset(boxWidth, boxHeight)
            previewChamsGlowFrame.Visible = VFX.Chams and ESPChamsGlowEnabled
                and (ESPChamsStyle == "Glow" or ESPChamsStyle == "Glow + Fill")
            previewChamsOutlineFrame.Visible = VFX.Chams and (
                (ESPChamsOutlineEnabled and ESPChamsStyle ~= "Flat")
                or (ESPChamsGlowEnabled and (ESPChamsStyle == "Glow" or ESPChamsStyle == "Glow + Fill"))
            )
            previewHealthBack.Size = UDim2.fromOffset(ESPHealthThickness, math.max(65, boxHeight - 42))
            previewHealth.Size = UDim2.new(1, 0, 0.82, 0)
            previewHealthText.TextSize = ESPHealthTextSize
            previewBoxStroke.Thickness = ESPBoxThickness
            previewName.TextSize = ESPNameTextSize
            previewDistance.TextSize = ESPDistanceTextSize
            previewTracer.Size = UDim2.fromOffset(ESPLineThickness, math.max(8, previewTracer.AbsoluteSize.Y))
            previewName.Size = UDim2.fromOffset(math.max(112, ESPNameTextSize * 9), ESPNameTextSize + 10)
            previewDistance.Size = UDim2.fromOffset(math.max(92, ESPDistanceTextSize * 7), ESPDistanceTextSize + 9)
            previewHealthText.AnchorPoint = Vector2.new(0.5, 1)
            previewHealthText.Position = UDim2.new(0.5, 0, 0, -4)
            previewHealthText.Size = UDim2.fromOffset(58, 16)

            local function projectedPosition(worldPosition)
                local point = projectPreviewPoint(worldPosition, viewportSize)
                return point or Vector2.new((left + right) * 0.5, top + 18)
            end
            local headPart = baconModel:FindFirstChild("Head", true)
            local headPoint = headPart and projectedPosition(headPart.Position) or Vector2.new((left + right) * 0.5, top + 18)
            local headRadius = 5
            if headPart and headPart:IsA("BasePart") then
                local headRight = projectPreviewPoint(headPart.Position + previewCamera.CFrame.RightVector * (headPart.Size.X * 0.5), viewportSize)
                local headUp = projectPreviewPoint(headPart.Position + previewCamera.CFrame.UpVector * (headPart.Size.Y * 0.5), viewportSize)
                if headRight and headUp then
                    headRadius = math.max(4, (headRight - headPoint).Magnitude, (headUp - headPoint).Magnitude) + 1
                end
            end
            previewHead.Size = UDim2.fromOffset(headRadius * 2, headRadius * 2)
            local centerX = previewRootPoint and previewRootPoint.X or (left + right) * 0.5
            local positions = {
                name = Vector2.new(centerX - previewName.AbsoluteSize.X * 0.5, math.max(2, top - previewName.AbsoluteSize.Y - 5)),
                box = Vector2.new(left, top),
                head = Vector2.new(headPoint.X - headRadius, headPoint.Y - headRadius),
                health = Vector2.new(math.max(0, left - ESPHealthThickness - 9), top + 22),
                distance = Vector2.new(centerX - previewDistance.AbsoluteSize.X * 0.5, math.min(viewportSize.Y - 43, bottom + 6)),
            }

            for key, point in pairs(positions) do
                defaultLayout[key] = {x = math.floor(point.X), y = math.floor(point.Y)}
                projectedBaseLayout[key] = {x = point.X, y = point.Y}
                local element = previewElements[key]
                if element and element.Parent and not (dragState and dragState.key == key and key ~= "box") then
                    local groupOffset = previewLayoutOffset("box", boxWidth, boxHeight)
                    local elementOffset = key == "box" and Vector2.zero or previewLayoutOffset(key, boxWidth, boxHeight)
                    local maxX = math.max(0, viewportSize.X - element.AbsoluteSize.X)
                    local maxY = math.max(0, viewportSize.Y - element.AbsoluteSize.Y)
                    local x = math.clamp(point.X + groupOffset.X + elementOffset.X, 0, maxX)
                    local y = math.clamp(point.Y + groupOffset.Y + elementOffset.Y, 0, maxY)
                    element.Position = UDim2.fromOffset(x, y)
                end
            end

            local previewBones = baconModel:FindFirstChild("UpperTorso", true)
                and previewSkeletonR15Bones or previewSkeletonR6Bones
            for index, pair in ipairs(previewBones) do
                local line = previewSkeletonLines[index]
                local fromPart = baconModel:FindFirstChild(pair[1], true)
                local toPart = baconModel:FindFirstChild(pair[2], true)
                if line and fromPart and toPart and fromPart:IsA("BasePart") and toPart:IsA("BasePart") then
                    local fromPoint = projectPreviewPoint(fromPart.Position, viewportSize)
                    local toPoint = projectPreviewPoint(toPart.Position, viewportSize)
                    if fromPoint and toPoint then
                        local dx, dy = toPoint.X - fromPoint.X, toPoint.Y - fromPoint.Y
                        line.Position = UDim2.fromOffset((fromPoint.X + toPoint.X) * 0.5, (fromPoint.Y + toPoint.Y) * 0.5)
                        line.Size = UDim2.fromOffset(2, math.max(2, math.sqrt(dx * dx + dy * dy)))
                        line.Rotation = math.deg(math.atan2(-dx, dy))
                        line.Visible = true
                    else
                        line.Visible = false
                    end
                elseif line then
                    line.Visible = false
                end
            end
            for index = #previewBones + 1, #previewSkeletonLines do
                previewSkeletonLines[index].Visible = false
            end

            -- Tracer is translated as one connected line; both endpoints use pixel-space
            -- coordinates from the same preview projection as the box and other widgets.
            local groupOffset = previewLayoutOffset("box", boxWidth, boxHeight)
            local tracerOffset = previewLayoutOffset("tracer", boxWidth, boxHeight) + groupOffset
            -- The preview viewport contains only the target Bacon model, not the local
            -- player's avatar. Character origin is therefore represented at its lower edge.
            local tracerStart = Vector2.new(viewportSize.X * 0.5, viewportSize.Y - 29)
            local tracerOriginMode = VFX.TracerOrigin or "Bottom"
            if tracerOriginMode == "Center" then
                tracerStart = Vector2.new(viewportSize.X * 0.5, viewportSize.Y * 0.5)
            elseif tracerOriginMode == "Cursor" then
                local cursorOk, cursorPoint = pcall(function()
                    return UIS:GetMouseLocation() - preview.AbsolutePosition
                end)
                if cursorOk and typeof(cursorPoint) == "Vector2"
                    and cursorPoint.X >= 0 and cursorPoint.X <= viewportSize.X
                    and cursorPoint.Y >= 0 and cursorPoint.Y <= viewportSize.Y then
                    tracerStart = cursorPoint
                end
            end
            local endPoint = Vector2.new(centerX, math.min(bottom + 3, viewportSize.Y - 26))
            local startX, startY = tracerStart.X + tracerOffset.X, tracerStart.Y + tracerOffset.Y
            local endX, endY = endPoint.X + tracerOffset.X, endPoint.Y + tracerOffset.Y
            local dx, dy = endX - startX, endY - startY
            local length = math.max(8, math.sqrt(dx * dx + dy * dy))
            previewTracer.AnchorPoint = Vector2.new(0.5, 0.5)
            previewTracer.Size = UDim2.fromOffset(ESPLineThickness, length)
            previewTracer.Rotation = math.deg(math.atan2(-dx, dy))
            local tracerX, tracerY = (startX + endX) * 0.5, (startY + endY) * 0.5
            projectedBaseLayout.tracer = {
                x = (tracerStart.X + endPoint.X) * 0.5,
                y = (tracerStart.Y + endPoint.Y) * 0.5,
            }
            defaultLayout.tracer = {x = math.floor(projectedBaseLayout.tracer.x), y = math.floor(projectedBaseLayout.tracer.y)}
            if not (dragState and dragState.key == "tracer") then
                previewTracer.Position = UDim2.fromOffset(tracerX, tracerY)
            end

            local lineThickness = math.max(1, ESPBoxThickness)
            local cornerWidth = math.max(7, boxWidth * 0.24)
            local cornerHeight = math.max(7, boxHeight * 0.16)
            local cornerRects = {
                {0, 0, cornerWidth, lineThickness},
                {0, 0, lineThickness, cornerHeight},
                {boxWidth - cornerWidth, 0, cornerWidth, lineThickness},
                {boxWidth - lineThickness, 0, lineThickness, cornerHeight},
                {boxWidth - cornerWidth, boxHeight - lineThickness, cornerWidth, lineThickness},
                {boxWidth - lineThickness, boxHeight - cornerHeight, lineThickness, cornerHeight},
                {0, boxHeight - lineThickness, cornerWidth, lineThickness},
                {0, boxHeight - cornerHeight, lineThickness, cornerHeight},
            }
            for index, rect in ipairs(cornerRects) do
                local line = previewCornerLines[index]
                line.Position = UDim2.fromOffset(rect[1] + rect[3] * 0.5, rect[2] + rect[4] * 0.5)
                line.Size = UDim2.fromOffset(math.max(1, rect[3]), math.max(1, rect[4]))
            end

            local preview3DEdges = {
                {1, 5}, {2, 6}, {3, 7}, {4, 8},
                {1, 3}, {2, 4}, {5, 7}, {6, 8},
                {1, 2}, {3, 4}, {5, 6}, {7, 8},
            }
            for index, edge in ipairs(preview3DEdges) do
                local line = preview3DLines[index]
                local fromPoint, toPoint = projectedPreviewCorners[edge[1]], projectedPreviewCorners[edge[2]]
                if fromPoint and toPoint then
                    local dx, dy = toPoint.X - fromPoint.X, toPoint.Y - fromPoint.Y
                    local length = math.sqrt(dx * dx + dy * dy)
                    line.Position = UDim2.fromOffset(
                        (fromPoint.X + toPoint.X) * 0.5 - left,
                        (fromPoint.Y + toPoint.Y) * 0.5 - top
                    )
                    line.Size = UDim2.fromOffset(lineThickness, math.max(1, length))
                    line.Rotation = math.deg(math.atan2(-dx, dy))
                    line.Visible = VFX.BoxStyle == "Box3D"
                else
                    line.Visible = false
                end
            end

            for _, element in pairs(previewElements) do
                if element and element.Parent then element.Visible = true end
            end
        end

        preview:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            task.defer(function()
                if preview and preview.Parent then
                    applyProjectedPreviewLayout(false)
                end
            end)
        end)

        task.spawn(function()
            local description = Instance.new("HumanoidDescription")
            description.HairAccessory = "63690008" -- Pal Hair, классические «беконные» волосы Roblox
            description.Shirt = 144076358 -- Blue and Black Motorcycle Shirt
            description.Pants = 144076760 -- Dark Green Jeans
            description.Face = 7074764 -- классическая улыбка
            local skin = Color3.fromRGB(255, 204, 153)
            description.HeadColor = skin
            description.TorsoColor = skin
            description.LeftArmColor = skin
            description.RightArmColor = skin
            description.LeftLegColor = skin
            description.RightLegColor = skin
            description.BodyTypeScale = 0
            description.ProportionScale = 0
            description.HeightScale = 1
            description.WidthScale = 1
            description.DepthScale = 1
            description.HeadScale = 1

            local localCharacter = LocalPlayer.Character
            local localHumanoid = localCharacter and localCharacter:FindFirstChildOfClass("Humanoid")
            local preferredRigType = localHumanoid and localHumanoid.RigType or Enum.HumanoidRigType.R15
            local fallbackRigType = preferredRigType == Enum.HumanoidRigType.R15
                and Enum.HumanoidRigType.R6 or Enum.HumanoidRigType.R15
            local ok, loadedModel = pcall(function()
                return Players:CreateHumanoidModelFromDescriptionAsync(description, preferredRigType)
            end)
            if not ok or not loadedModel then
                ok, loadedModel = pcall(function()
                    return Players:CreateHumanoidModelFromDescriptionAsync(description, fallbackRigType)
                end)
            end
            pcall(function() description:Destroy() end)

            if not ok or not loadedModel or not loadedModel:IsA("Model") then
                warn("[SiriusLoader ESP Preview] Bacon avatar load failed: " .. tostring(loadedModel))
                return
            end

            loadedModel.Name = "Bacon"
            loadedModel:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(180), 0))
            -- Rebuild classic hair/hat weld offsets from the matching Head/Handle attachments.
            -- This is idempotent and avoids stale accessory weld offsets in ViewportFrame rigs.
            local previewHeadPart = loadedModel:FindFirstChild("Head", true)
            if previewHeadPart and previewHeadPart:IsA("BasePart") then
                for _, accessory in ipairs(loadedModel:GetChildren()) do
                    if accessory:IsA("Accessory") then
                        local handle = accessory:FindFirstChild("Handle")
                        if handle and handle:IsA("BasePart") then
                            local matchedHandleAttachment, matchedHeadAttachment
                            for _, handleChild in ipairs(handle:GetChildren()) do
                                if handleChild:IsA("Attachment") then
                                    local headAttachment = previewHeadPart:FindFirstChild(handleChild.Name)
                                    if headAttachment and headAttachment:IsA("Attachment") then
                                        matchedHandleAttachment = handleChild
                                        matchedHeadAttachment = headAttachment
                                        break
                                    end
                                end
                            end
                            if matchedHandleAttachment and matchedHeadAttachment then
                                handle.CFrame = previewHeadPart.CFrame
                                    * matchedHeadAttachment.CFrame
                                    * matchedHandleAttachment.CFrame:Inverse()
                                local accessoryWeld = handle:FindFirstChild("AccessoryWeld")
                                if accessoryWeld and accessoryWeld:IsA("Weld") then
                                    accessoryWeld.Part0 = previewHeadPart
                                    accessoryWeld.Part1 = handle
                                    accessoryWeld.C0 = matchedHeadAttachment.CFrame
                                    accessoryWeld.C1 = matchedHandleAttachment.CFrame
                                end
                            end
                        end
                    end
                end
            end
            for _, object in ipairs(loadedModel:GetDescendants()) do
                if object:IsA("BasePart") then
                    -- Anchor only the root. Anchoring every limb freezes the Bacon
                    -- in its bind pose and makes the preview skeleton unlike live ESP.
                    object.Anchored = object.Name == "HumanoidRootPart"
                    object.CanCollide = false
                    object.CanTouch = false
                    object.CanQuery = false
                    object.CastShadow = false
                elseif object:IsA("Humanoid") then
                    object.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
                    object.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
                    object.AutoRotate = false
                    object.WalkSpeed = 0
                    object.JumpPower = 0
                elseif object:IsA("Script") or object:IsA("LocalScript") then
                    object:Destroy()
                end
            end

            baconModel:Destroy()
            baconModel = loadedModel
            baconModel.Parent = previewWorld
            baconBasePivot = baconModel:GetPivot()
            baconRotation = 0
            baconPitch = 0

            -- Match the live character's idle pose when its Animate script exposes
            -- an idle asset. Fall back to Roblox's standard idle for this rig.
            local previewHumanoid = baconModel:FindFirstChildOfClass("Humanoid")
            local previewAnimator = previewHumanoid and previewHumanoid:FindFirstChildOfClass("Animator")
            if previewHumanoid and not previewAnimator then
                previewAnimator = Instance.new("Animator")
                previewAnimator.Parent = previewHumanoid
            end
            local liveAnimate = localCharacter and localCharacter:FindFirstChild("Animate")
            local liveIdleFolder = liveAnimate and liveAnimate:FindFirstChild("idle")
            local liveIdleId
            if liveIdleFolder then
                local idleAssets = {}
                for _, object in ipairs(liveIdleFolder:GetDescendants()) do
                    if object:IsA("Animation") and object.AnimationId ~= "" then
                        table.insert(idleAssets, object)
                    end
                end
                table.sort(idleAssets, function(a, b) return a.Name < b.Name end)
                if idleAssets[1] then liveIdleId = idleAssets[1].AnimationId end
            end
            local fallbackIdleId = previewHumanoid and previewHumanoid.RigType == Enum.HumanoidRigType.R6
                and "rbxassetid://180435571" or "rbxassetid://507766666"
            local idleIds = {}
            if liveIdleId then table.insert(idleIds, liveIdleId) end
            if not liveIdleId or liveIdleId ~= fallbackIdleId then table.insert(idleIds, fallbackIdleId) end
            if previewAnimator then
                for _, animationId in ipairs(idleIds) do
                    local animation = Instance.new("Animation")
                    animation.Name = "SiriusESPPreviewIdle"
                    animation.AnimationId = animationId
                    animation.Parent = baconModel
                    local trackOk, track = pcall(function()
                        return previewAnimator:LoadAnimation(animation)
                    end)
                    if trackOk and track then
                        track.Priority = Enum.AnimationPriority.Idle
                        track.Looped = true
                        local playOk = pcall(function() track:Play(0.18, 1, 1) end)
                        if playOk then
                            previewIdleAnimation = animation
                            previewIdleTrack = track
                            break
                        end
                        pcall(function() track:Destroy() end)
                    end
                    animation:Destroy()
                end
            end
            -- Let the first idle pose reach Motor6D transforms before framing the avatar.
            task.wait(0.12)
            local modelCF, modelSize = baconModel:GetBoundingBox()
            local target = modelCF.Position + Vector3.new(0, modelSize.Y * 0.025, 0)
            local fov = math.rad(previewCamera.FieldOfView)
            local distance = (modelSize.Y * 0.5) / math.max(math.tan(fov * 0.5), 0.1) * 1.45
            previewCamera.CFrame = CFrame.new(target + Vector3.new(0, 0, distance), target)
            previewCamera.Focus = CFrame.new(target)
            task.wait(0.12)
            if preview and preview.Parent then
                applyProjectedPreviewLayout(false)
                refreshPreview()
            end
        end)

        previewPoseConnection = RunService.RenderStepped:Connect(function(dt)
            if not previewIdleTrack or not previewIdleTrack.IsPlaying then return end
            previewPoseAccumulator += math.min(dt or 0, 0.1)
            if previewPoseAccumulator < (1 / 30) then return end
            previewPoseAccumulator %= (1 / 30)
            if preview and preview.Parent and applyProjectedPreviewLayout then
                -- Keep box, head marker, name and skeleton on the same animated pose.
                applyProjectedPreviewLayout(false)
            end
        end)
        OnUnload(function()
            if previewPoseConnection then
                pcall(function() previewPoseConnection:Disconnect() end)
                previewPoseConnection = nil
            end
            if previewIdleTrack then
                pcall(function() previewIdleTrack:Stop(0.1) previewIdleTrack:Destroy() end)
                previewIdleTrack = nil
            end
            if previewIdleAnimation then
                pcall(function() previewIdleAnimation:Destroy() end)
                previewIdleAnimation = nil
            end
        end)

        local previewAsSuspect = false
        refreshPreview = function()
            local previewColors = previewAsSuspect and {
                Box = ESPColors.Suspect, Head = ESPColors.Suspect, Skeleton = ESPColors.Suspect,
                Health = ESPColors.Suspect, Distance = ESPColors.Suspect,
                Tracer = ESPColors.Suspect, Name = ESPColors.Suspect,
            } or ESPColors
            previewBoxStroke.Color = previewColors.Box
            previewBoxStroke.Thickness = ESPBoxThickness
            previewBoxStroke.Transparency = VFX.BoxStyle == "Box2D" and 0.08 or 1
            for _, line in ipairs(previewCornerLines) do
                line.BackgroundColor3 = previewColors.Box
                line.Visible = VFX.BoxStyle == "Corners"
            end
            for _, line in ipairs(preview3DLines) do
                line.BackgroundColor3 = previewColors.Box
                -- Geometry visibility is assigned by the projection pass.
                if VFX.BoxStyle ~= "Box3D" then line.Visible = false end
            end
            previewHead.BackgroundColor3 = previewColors.Head
            previewHeadStroke.Color = previewColors.Head
            previewHeadStroke.Thickness = ESPHeadOutlineThickness
            for _, line in ipairs(previewSkeletonLines) do
                line.BackgroundColor3 = previewColors.Skeleton or Color3.new(1, 1, 1)
            end
            previewHealth.BackgroundColor3 = Color3.new(1, 1, 1)
            previewHealthText.Text = "82"
            previewHealthText.TextColor3 = Color3.fromRGB(245, 247, 252)
            previewHealthText.Visible = VFX.HealthText ~= false
            previewDistance.TextColor3 = previewColors.Distance
            previewTracer.BackgroundColor3 = previewColors.Tracer
            previewName.TextColor3 = previewColors.Name
            local previewOutline = ESPChamsOutlineEnabled and ESPChamsStyle ~= "Flat"
            local previewGlow = ESPChamsGlowEnabled and (ESPChamsStyle == "Glow" or ESPChamsStyle == "Glow + Fill")
            local previewOutlineColor = previewAsSuspect and ESPColors.Suspect or ESPColors.ChamsOutline
            local previewGlowColor = previewAsSuspect and ESPColors.Suspect or ESPColors.ChamsFill
            previewChamsOutlineStroke.Color = previewOutlineColor
            previewChamsOutlineStroke.Thickness = previewOutline and 2 or 1
            previewChamsOutlineStroke.Transparency = previewOutline and math.clamp(ESPChamsOutlineTransparency, 0, 1) or 1
            previewChamsGlowStroke.Color = previewGlowColor
            previewChamsGlowStroke.Transparency = previewGlow and (0.88 - ESPChamsGlowIntensity * 0.30) or 1
            previewChamsOutlineFrame.Visible = VFX.Chams and (previewOutline or previewGlow)
            previewChamsGlowFrame.Visible = VFX.Chams and previewGlow
        end

        UI_TABS.ESP:Toggle("Показать цвет подозрительного игрока (только пример)", false, function(on)
            previewAsSuspect = on
            if refreshPreview then refreshPreview() end
        end, true)

        local function persistPreviewLayout()
            if dragState and dragState.mode == "rotate" then return end
            if dragState and dragState.key then
                local key = dragState.key
                local current = previewElements[key] and previewElements[key].Position
                local base = projectedBaseLayout[key] or defaultLayout[key]
                if current and base then
                    local boxSize = previewBox.AbsoluteSize
                    local width = math.max(1, boxSize.X)
                    local height = math.max(1, boxSize.Y)
                    local normalized = {
                        x = math.clamp((current.X.Offset - base.x) / width, -1.5, 1.5),
                        y = math.clamp((current.Y.Offset - base.y) / height, -1.5, 1.5),
                    }
                    ESPLayoutOffsets[key] = normalized
                    Config.ESPLayoutOffsets[key] = normalized
                end
                SaveConfig()
            end
        end

        table.insert(previewDragConns, UIS.InputChanged:Connect(function(input)
            if not dragState then return end
            local isMouse = input.UserInputType == Enum.UserInputType.MouseMovement
            local isTouch = dragState.touch and input == dragState.touch
            if not isMouse and not isTouch then return end

            local delta = input.Position - dragState.startInput
            if dragState.key == "box" and dragState.mode == "rotate"
                and dragState.startRotation ~= nil and dragState.startPitch ~= nil
                and baconBasePivot and baconModel and baconModel.Parent then
                -- Dragging the Bacon/box rotates the avatar around its fixed pivot.
                -- It never translates the model through the preview viewport.
                baconRotation = (dragState.startRotation + delta.X * 0.65) % 360
                baconPitch = math.clamp(dragState.startPitch + delta.Y * 0.35, -55, 55)
                baconModel:PivotTo(baconBasePivot
                    * CFrame.Angles(math.rad(baconPitch), math.rad(baconRotation), 0))
                applyProjectedPreviewLayout(false)
                return
            end
            local maxX = math.max(0, preview.AbsoluteSize.X - dragState.object.AbsoluteSize.X)
            local maxY = math.max(0, preview.AbsoluteSize.Y - dragState.object.AbsoluteSize.Y - 20)
            local x = math.clamp(dragState.startPosition.X.Offset + delta.X, 0, maxX)
            local y = math.clamp(dragState.startPosition.Y.Offset + delta.Y, 0, maxY)
            dragState.object.Position = UDim2.fromOffset(x, y)
            local base = projectedBaseLayout[dragState.key] or defaultLayout[dragState.key]
            if base then
                local boxSize = previewBox.AbsoluteSize
                local normalized = {
                    x = math.clamp((x - base.x) / math.max(1, boxSize.X), -2, 2),
                    y = math.clamp((y - base.y) / math.max(1, boxSize.Y), -2, 2),
                }
                ESPLayoutOffsets[dragState.key] = normalized
                Config.ESPLayoutOffsets[dragState.key] = normalized
            end
        end))
        table.insert(previewDragConns, UIS.InputEnded:Connect(function(input)
            if not dragState then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or (dragState.touch and input == dragState.touch) then
                persistPreviewLayout()
                dragState = nil
                applyProjectedPreviewLayout(false)
            end
        end))

        UI_TABS.ESP:Button("Сбросить расположение элементов", function()
            Config.ESPPreviewLayout = {}
            Config.ESPLayoutOffsets = {}
            ESPLayoutOffsets = Config.ESPLayoutOffsets
            if dragState then dragState = nil end
            applyProjectedPreviewLayout(true)
            SaveConfig()
        end, true)

        UI_TABS.ESP:Section("Цвета ESP")
        local colorSection = UI_TABS.ESP.Items[#UI_TABS.ESP.Items]
        UI_TABS.ESP:Label("Сначала выбери элемент, затем цвет из палитры. Для проверки подозрительной подсветки включи режим примера выше.")
        local colorTargets = {
            {key = "Tracer", label = "Линии"},
            {key = "Box", label = "Коробки"},
            {key = "Head", label = "Обводка головы"},
            {key = "Skeleton", label = "Скелет"},
            {key = "Name", label = "Ники"},
            {key = "Health", label = "HP"},
            {key = "Distance", label = "Дистанция"},
            {key = "ChamsFill", label = "Заливка чамсов"},
            {key = "ChamsOutline", label = "Контур чамсов"},
            {key = "Suspect", label = "Подозрительные"},
        }
        local selectedColorIndex = 1
        local selectedColorTarget = colorTargets[1].key
        local targetButtons, paletteButtons = {}, {}
        local exactColorPicker
        local paletteContainer = (colorSection and colorSection.Content) or UI_TABS.ESP.Page
        UI_TABS.ESP.Order += 1
        local targetGrid = New("Frame", {
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, isMobile and 258 or 138), LayoutOrder = UI_TABS.ESP.Order,
        }, paletteContainer)
        New("UIGridLayout", {
            CellSize = isMobile and UDim2.new(0.5, -5, 0, 38) or UDim2.new(0.333, -7, 0, 30),
            CellPadding = UDim2.new(0, 7, 0, 6),
            FillDirectionMaxCells = isMobile and 2 or 3,
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, targetGrid)
        local function refreshTargetButtons()
            for index, button in ipairs(targetButtons) do
                local selected = index == selectedColorIndex
                button.BackgroundColor3 = selected and Theme.Accent or Theme.Element
                button.TextColor3 = selected and Color3.new(1, 1, 1) or Theme.Text
            end
        end
        local function refreshPaletteButtons()
            local current = ESPColors[selectedColorTarget]
            for index, entry in ipairs(palette) do
                local stroke = paletteButtons[index] and paletteButtons[index]:FindFirstChildOfClass("UIStroke")
                if paletteButtons[index] then
                    paletteButtons[index].BackgroundColor3 = entry.color
                    if stroke then
                        local same = current and math.abs(current.R - entry.color.R) < 0.01
                            and math.abs(current.G - entry.color.G) < 0.01
                            and math.abs(current.B - entry.color.B) < 0.01
                        stroke.Color = same and Theme.Text or Theme.ElementHover
                        stroke.Thickness = same and 2.5 or 1
                        stroke.Transparency = same and 0 or 0.28
                    end
                end
            end
        end
        for index, target in ipairs(colorTargets) do
            local targetButton = New("TextButton", {
                BackgroundColor3 = Theme.Element, BorderSizePixel = 0,
                Text = target.label, TextColor3 = Theme.Text, Font = Enum.Font.GothamMedium,
                TextSize = 10, TextWrapped = true, AutoButtonColor = false,
                LayoutOrder = index,
            }, targetGrid)
            Round(targetButton, 7)
            targetButton.MouseButton1Click:Connect(function()
                selectedColorIndex = index
                selectedColorTarget = target.key
                refreshTargetButtons()
                refreshPaletteButtons()
                if exactColorPicker then exactColorPicker:Set(ESPColors[selectedColorTarget], true) end
            end)
            targetButtons[index] = targetButton
        end
        UI_TABS.ESP.Order += 1
        local paletteGrid = New("Frame", {
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, isMobile and 132 or 66), LayoutOrder = UI_TABS.ESP.Order,
        }, paletteContainer)
        New("UIGridLayout", {
            CellSize = isMobile and UDim2.new(0.25, -7, 0, 38) or UDim2.new(0.166, -7, 0, 28),
            CellPadding = UDim2.new(0, 7, 0, 7),
            FillDirectionMaxCells = isMobile and 4 or 6,
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, paletteGrid)
        for index, entry in ipairs(palette) do
            local swatch = New("TextButton", {
                BackgroundColor3 = entry.color, BorderSizePixel = 0,
                Text = "", AutoButtonColor = false, LayoutOrder = index,
            }, paletteGrid)
            Round(swatch, 6)
            New("UIStroke", {Color = Theme.ElementHover, Thickness = 1, Transparency = 0.28}, swatch)
            swatch.MouseButton1Click:Connect(function()
                ESPColors[selectedColorTarget] = entry.color
                saveESPColor(selectedColorTarget)
                refreshPreview()
                refreshAllESPVisuals()
                refreshPaletteButtons()
            end)
            paletteButtons[index] = swatch
        end
        refreshTargetButtons()
        refreshPaletteButtons()

        exactColorPicker = UI_TABS.ESP:ColorPicker("Точный цвет ESP", ESPColors[selectedColorTarget], function(color)
            ESPColors[selectedColorTarget] = color
            saveESPColor(selectedColorTarget)
            refreshPreview()
            refreshAllESPVisuals()
            refreshPaletteButtons()
        end)

        local customESPHex = ""
        UI_TABS.ESP:Input("Свой HEX-цвет", "#66CCFF", function(value)
            customESPHex = tostring(value or ""):gsub("%s+", ""):gsub("^#", "")
        end)
        UI_TABS.ESP:Button("Применить HEX к выбранному элементу", function()
            if not customESPHex:match("^%x%x%x%x%x%x$") then
                Notify("ESP · Цвет", "Нужен HEX в формате #RRGGBB", 3, true)
                return
            end
            local red = tonumber(customESPHex:sub(1, 2), 16)
            local green = tonumber(customESPHex:sub(3, 4), 16)
            local blue = tonumber(customESPHex:sub(5, 6), 16)
            ESPColors[selectedColorTarget] = Color3.fromRGB(red, green, blue)
            saveESPColor(selectedColorTarget)
            refreshPreview()
            refreshAllESPVisuals()
            refreshPaletteButtons()
            Notify("ESP · Цвет", colorTargets[selectedColorIndex].label .. " обновлён: #" .. customESPHex:upper(), 3)
        end, true)

        UI_TABS.ESP:Label("Цвет команды может переопределять обычные цвета. Подозрительные игроки выделяются цветом рамки, линии, ника и других включённых элементов.")
        UI_TABS.ESP:Section("Размеры ESP")
        local lineThicknessSlider = UI_TABS.ESP:Slider("Толщина трейсеров", 1, 5, ESPLineThickness, function(v)
            ESPLineThickness = v
            applyProjectedPreviewLayout(false)
        end, 1)
        lineThicknessSlider.OnRelease = function()
            Config.ESPLineThickness = ESPLineThickness
            SaveConfig()
        end
        local boxThicknessSlider = UI_TABS.ESP:Slider("Толщина рамки", 1, 5, ESPBoxThickness, function(v)
            ESPBoxThickness = v
            applyProjectedPreviewLayout(false)
        end, 1)
        boxThicknessSlider.OnRelease = function()
            Config.ESPBoxThickness = ESPBoxThickness
            SaveConfig()
        end
        local healthThicknessSlider = UI_TABS.ESP:Slider("Толщина полосы HP", 2, 10, ESPHealthThickness, function(v)
            ESPHealthThickness = v
            Config.ESPHealthThickness = v
            applyProjectedPreviewLayout(false)
        end, 0)
        healthThicknessSlider.OnRelease = SaveConfig
        local headOutlineSlider = UI_TABS.ESP:Slider("Толщина обводки головы", 1, 5, ESPHeadOutlineThickness, function(v)
            ESPHeadOutlineThickness = v
            Config.ESPHeadOutlineThickness = v
            if refreshPreview then refreshPreview() end
        end, 0)
        headOutlineSlider.OnRelease = SaveConfig
        local nameSizeSlider = UI_TABS.ESP:Slider("Размер ника", 10, 22, ESPNameTextSize, function(v)
            ESPNameTextSize = v
            Config.ESPNameTextSize = v
            applyProjectedPreviewLayout(false)
        end, 0)
        nameSizeSlider.OnRelease = SaveConfig
        local distanceSizeSlider = UI_TABS.ESP:Slider("Размер дистанции", 9, 20, ESPDistanceTextSize, function(v)
            ESPDistanceTextSize = v
            Config.ESPDistanceTextSize = v
            applyProjectedPreviewLayout(false)
        end, 0)
        distanceSizeSlider.OnRelease = SaveConfig
        local healthTextSizeSlider = UI_TABS.ESP:Slider("Размер текста HP", 9, 18, ESPHealthTextSize, function(v)
            ESPHealthTextSize = v
            Config.ESPHealthTextSize = v
            previewHealthText.TextSize = v
        end, 0)
        healthTextSizeSlider.OnRelease = SaveConfig
        local chamsFillSlider = UI_TABS.ESP:Slider(VisualText("Прозрачность заливки чамсов", "Chams fill transparency"), 0.05, 1, ESPChamsFillTransparency, function(v)
            ESPChamsFillTransparency = v
            for player in pairs(ESPChams) do ESPApplyChams(player) end
            if refreshPreview then refreshPreview() end
        end, 2)
        chamsFillSlider.OnRelease = function()
            Config.ESPChamsFillTransparency = ESPChamsFillTransparency
            SaveConfig()
        end
        local chamsOutlineSlider = UI_TABS.ESP:Slider(VisualText("Прозрачность контура чамсов", "Chams outline transparency"), 0, 1, ESPChamsOutlineTransparency, function(v)
            ESPChamsOutlineTransparency = v
            for player in pairs(ESPChams) do ESPApplyChams(player) end
            if refreshPreview then refreshPreview() end
        end, 2)
        chamsOutlineSlider.OnRelease = function()
            Config.ESPChamsOutlineTransparency = ESPChamsOutlineTransparency
            SaveConfig()
        end

        -- Suspicion flags are deliberately heuristic, expire quickly and require two independent signals.
        ESPDetectionState = {}
        local detectorEnabled = false
        local detectorConn = nil
        local detectorAccumulator = 0
        local detectorStatus = UI_TABS.ESP:Label("Детектор выключен")
        local savedESPThresholds = type(Config.ESPThresholds) == "table" and Config.ESPThresholds or {}
        local detectorOptions = {
            WalkSpeed = tonumber(savedESPThresholds.WalkSpeed) or 28,
            JumpVelocity = tonumber(savedESPThresholds.JumpVelocity) or 72,
            JumpPower = tonumber(savedESPThresholds.JumpPower) or 90,
            FlightTime = tonumber(savedESPThresholds.FlightTime) or 2.5,
            TeleportStuds = tonumber(savedESPThresholds.TeleportStuds) or 90,
            TeleportMaxPing = tonumber(savedESPThresholds.TeleportMaxPing) or 350,
            FlingVelocity = tonumber(savedESPThresholds.FlingVelocity) or 125,
        }
        local function saveESPThresholds()
            Config.ESPThresholds = {
                WalkSpeed = detectorOptions.WalkSpeed,
                JumpVelocity = detectorOptions.JumpVelocity,
                JumpPower = detectorOptions.JumpPower,
                FlightTime = detectorOptions.FlightTime,
                TeleportStuds = detectorOptions.TeleportStuds,
                TeleportMaxPing = detectorOptions.TeleportMaxPing,
                FlingVelocity = detectorOptions.FlingVelocity,
            }
            SaveConfig()
        end

        local detectorRayParams = RaycastParams.new()
        detectorRayParams.FilterType = Enum.RaycastFilterType.Exclude
        detectorRayParams.IgnoreWater = true

        local function ESPFlag(data, key, now)
            data.flags[key] = now + 12
        end

        local function ESPUpdateSuspectCount(now, ping)
            local count = 0
            for player, data in pairs(ESPDetectionState) do
                if player.Parent == Players then
                    local active = 0
                    for key, expiry in pairs(data.flags) do
                        if expiry <= now then data.flags[key] = nil else active += 1 end
                    end
                    if active >= 2 and not (ESPIsTrusted and ESPIsTrusted(player)) then count += 1 end
                else
                    ESPDetectionState[player] = nil
                end
            end
            local pingText = ping and (math.floor(ping + 0.5) .. " ms") or "n/a"
            detectorStatus.Text = detectorEnabled
                and ("Подозрительных: " .. count .. " · ping " .. pingText .. " · TP при высоком ping пропускается")
                or "Детектор выключен"
        end

        local function ESPSamplePlayer(player, now, ping)
            local char = player.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not root or not hum or hum.Health <= 0 then
                ESPDetectionState[player] = nil
                ESPRemoveChams(player)
                return
            end

            if ESPIsTrusted and ESPIsTrusted(player) then
                ESPDetectionState[player] = nil
                ESPApplyChams(player)
                return
            end

            local data = ESPDetectionState[player]
            if not data then
                data = {
                    lastPos = root.Position,
                    lastTime = now,
                    airHover = 0,
                    speedSamples = 0,
                    flingSamples = 0,
                    jumpSamples = 0,
                    airJumpSamples = 0,
                    lastAirJumpSignal = 0,
                    lastAirborneJumping = false,
                    noclipSamples = 0,
                    pendingTeleport = nil,
                    flags = {},
                }
                ESPDetectionState[player] = data
                return
            end

            local dt = now - (data.lastTime or now)
            local pos = root.Position
            local delta = data.lastPos and (pos - data.lastPos).Magnitude or 0
            local velocity = root.AssemblyLinearVelocity
            local horizontalSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
            local pingBad = ping == nil or ping > detectorOptions.TeleportMaxPing
            local lagInterval = dt > 0.62 or dt < 0.08

            -- A candidate is confirmed by the next stable sample, not by the initial spike.
            local teleportExempt = ESPHasLegitMovementOverride
                and ESPHasLegitMovementOverride(player, char, hum, "teleport")
            if teleportExempt then data.pendingTeleport = nil end
            if data.pendingTeleport and not teleportExempt then
                local pendingAge = now - data.pendingTeleport.time
                local stayedNearCandidate = (pos - data.pendingTeleport.pos).Magnitude <= 14
                if not pingBad and not lagInterval and dt > 0
                    and pendingAge <= 0.75 and stayedNearCandidate then
                    ESPFlag(data, "teleport", now)
                    data.pendingTeleport = nil
                elseif pendingAge > 0.75 or not stayedNearCandidate or pingBad or lagInterval then
                    data.pendingTeleport = nil
                end
            elseif not teleportExempt and not pingBad and not lagInterval and dt > 0
                and delta >= detectorOptions.TeleportStuds then
                data.pendingTeleport = {pos = pos, time = now}
            end

            if not lagInterval then
                local grounded = hum.FloorMaterial ~= Enum.Material.Air
                local moving = hum.MoveDirection.Magnitude > 0.12 or horizontalSpeed > 3
                local configuredWalkSpeed = math.max(tonumber(hum.WalkSpeed) or 16, 16)
                -- A game's legitimate Sprint/Dash/Role speed is part of the baseline.
                -- Flag only measured movement well beyond that baseline, not the property itself.
                local measuredSpeedLimit = math.max(
                    detectorOptions.WalkSpeed,
                    configuredWalkSpeed * 1.55 + 5
                )
                if grounded and moving and horizontalSpeed > measuredSpeedLimit
                    and not (ESPHasLegitMovementOverride and ESPHasLegitMovementOverride(player, char, hum, "speed")) then
                    data.speedSamples += 1
                else
                    data.speedSamples = math.max(0, data.speedSamples - 1)
                end
                if data.speedSamples >= 5 then
                    ESPFlag(data, "speed", now)
                    data.speedSamples = 0
                end

                local state = hum:GetState()
                -- JumpPower/JumpHeight alone are game settings, not evidence of cheating.
                -- Compare actual upward velocity against the humanoid's configured jump strength.
                local configuredJumpPower = hum.UseJumpPower and (tonumber(hum.JumpPower) or 50) or 50
                local measuredJumpLimit = math.max(
                    detectorOptions.JumpVelocity,
                    configuredJumpPower * 1.55 + 12
                )
                if velocity.Y > measuredJumpLimit
                    and state == Enum.HumanoidStateType.Jumping
                    and not (ESPHasLegitMovementOverride and ESPHasLegitMovementOverride(player, char, hum, "jump")) then
                    ESPFlag(data, "jump", now)
                end

                local airborneJumping = state == Enum.HumanoidStateType.Jumping
                    and hum.FloorMaterial == Enum.Material.Air
                if airborneJumping and not data.lastAirborneJumping
                    and not (ESPHasLegitMovementOverride and ESPHasLegitMovementOverride(player, char, hum, "jump"))
                    and now - (data.lastAirJumpSignal or 0) > 0.5 then
                    data.airJumpSamples += 1
                    data.lastAirJumpSignal = now
                elseif not airborneJumping then
                    data.airJumpSamples = math.max(0, data.airJumpSamples - 0.15)
                end
                data.lastAirborneJumping = airborneJumping
                if data.airJumpSamples >= 3 then
                    ESPFlag(data, "airjump", now)
                    data.airJumpSamples = 0
                end

                local nativeFlyingState = state == Enum.HumanoidStateType.Flying
                local flightExempt = nativeFlyingState
                    or (ESPHasLegitMovementOverride and ESPHasLegitMovementOverride(player, char, hum, "flight"))
                if not flightExempt and hum.FloorMaterial == Enum.Material.Air
                    and horizontalSpeed > 6 and velocity.Y > -2 and velocity.Y < 8 then
                    data.airHover += math.max(dt, 0)
                else
                    data.airHover = math.max(0, data.airHover - math.max(dt, 0) * 1.5)
                end
                if data.airHover >= detectorOptions.FlightTime then
                    ESPFlag(data, "flight", now)
                    data.airHover = 0
                end

                -- Fling signals are also ignored when ping is unavailable or above the configured limit.
                local flingExempt = hum.Sit
                    or state == Enum.HumanoidStateType.Ragdoll
                    or (ESPHasLegitMovementOverride and ESPHasLegitMovementOverride(player, char, hum, "fling"))
                if not pingBad and not flingExempt then
                    local angularSpeed = root.AssemblyAngularVelocity.Magnitude
                    if velocity.Magnitude > detectorOptions.FlingVelocity
                        and angularSpeed > 8 then
                        data.flingSamples += 1
                    else
                        data.flingSamples = math.max(0, data.flingSamples - 1)
                    end
                    if data.flingSamples >= 2 then
                        ESPFlag(data, "fling", now)
                        data.flingSamples = 0
                    end
                else
                    data.flingSamples = 0
                end

                -- Repeated collision ray hits along the movement segment can indicate noclip.
                -- Require several clean samples to avoid flagging normal corner movement.
                local movement = pos - (data.lastPos or pos)
                local movementLength = movement.Magnitude
                local noclipExempt = ESPHasLegitMovementOverride
                    and ESPHasLegitMovementOverride(player, char, hum, "noclip")
                if not noclipExempt and not pingBad and dt >= 0.12 and dt <= 0.45
                    and hum.FloorMaterial ~= Enum.Material.Air
                    and movementLength >= 2 and movementLength <= 38 then
                    detectorRayParams.FilterDescendantsInstances = {char, LocalPlayer.Character}
                    local hit = workspace:Raycast(
                        (data.lastPos or pos) + Vector3.new(0, 1, 0),
                        movement,
                        detectorRayParams
                    )
                    if hit and hit.Instance and hit.Instance:IsA("BasePart")
                        and hit.Instance.CanCollide
                        and hit.Distance < movementLength - 1.5 then
                        data.noclipSamples += 1
                    else
                        data.noclipSamples = math.max(0, data.noclipSamples - 1)
                    end
                else
                    data.noclipSamples = math.max(0, data.noclipSamples - 1)
                end
                if data.noclipSamples >= 4 then
                    ESPFlag(data, "noclip", now)
                    data.noclipSamples = 0
                end
            else
                -- A slow update is ignored rather than interpreted as a movement hack.
                data.pendingTeleport = nil
                data.speedSamples = 0
                data.flingSamples = 0
                data.jumpSamples = 0
                data.noclipSamples = 0
                data.airJumpSamples = 0
            end

            data.lastPos, data.lastTime = pos, now
            ESPApplyChams(player)
        end

        local function startESPDetector(on)
            detectorEnabled = on
            if detectorConn then detectorConn:Disconnect() detectorConn = nil end
            detectorAccumulator = 0
            if not on then
                table.clear(ESPDetectionState)
                for player in pairs(ESPChams) do ESPApplyChams(player) end
                detectorStatus.Text = "Детектор выключен"
                refreshAllESPVisuals()
                return
            end

            detectorConn = RunService.Heartbeat:Connect(function(dt)
                detectorAccumulator += math.min(dt or 0, 0.5)
                if detectorAccumulator < 0.25 then return end
                detectorAccumulator = 0

                local ping
                pcall(function()
                    ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
                end)
                local now = os.clock()
                for _, player in ipairs(Players:GetPlayers()) do
                    if player ~= LocalPlayer then
                        ESPSamplePlayer(player, now, ping)
                    end
                end
                ESPUpdateSuspectCount(now, ping)
            end)
        end

        UI_TABS.ESP:Section("Детектор подозрительного поведения")
        UI_TABS.ESP:Label(VisualText(
            "Это эвристика, не доказательство. Нужны два сигнала. Админ-роли и игровые атрибуты учитываются; неизвестные админовские способности добавь в исключения вручную.",
            "Heuristics, not proof. Two signals are required. Admin roles and game attributes are respected; add unknown admin abilities to the ignore list manually."
        ))
        UI_TABS.ESP:Toggle("Определять подозрительное движение", false, function(on)
            startESPDetector(on)
        end)
        UI_TABS.ESP:Label("Проверяются Fly, скорость сверх WalkSpeed, прыжки, телепорт, флинг и noclip. Обычный Sprint/Dash и высокий JumpPower сами по себе не считаются читами.")
        local speedThresholdSlider = UI_TABS.ESP:Slider("Порог скорости (studs/s)", 20, 60, detectorOptions.WalkSpeed, function(v)
            detectorOptions.WalkSpeed = v
        end)
        speedThresholdSlider.OnRelease = saveESPThresholds
        local jumpVelocitySlider = UI_TABS.ESP:Slider("Порог скорости прыжка", 55, 120, detectorOptions.JumpVelocity, function(v)
            detectorOptions.JumpVelocity = v
        end)
        jumpVelocitySlider.OnRelease = saveESPThresholds
        local jumpPowerSlider = UI_TABS.ESP:Slider("Порог JumpPower", 60, 160, detectorOptions.JumpPower, function(v)
            detectorOptions.JumpPower = v
        end)
        jumpPowerSlider.OnRelease = saveESPThresholds
        local flightTimeSlider = UI_TABS.ESP:Slider("Время зависания для Fly (сек)", 1.5, 6, detectorOptions.FlightTime, function(v)
            detectorOptions.FlightTime = v
        end, 1)
        flightTimeSlider.OnRelease = saveESPThresholds
        local teleportThresholdSlider = UI_TABS.ESP:Slider("Порог телепорта (studs)", 40, 250, detectorOptions.TeleportStuds, function(v)
            detectorOptions.TeleportStuds = v
        end)
        teleportThresholdSlider.OnRelease = saveESPThresholds
        local pingThresholdSlider = UI_TABS.ESP:Slider("Не проверять TP выше ping (ms)", 100, 600, detectorOptions.TeleportMaxPing, function(v)
            detectorOptions.TeleportMaxPing = v
        end)
        pingThresholdSlider.OnRelease = saveESPThresholds
        local flingThresholdSlider = UI_TABS.ESP:Slider("Порог флинга (studs/s)", 80, 220, detectorOptions.FlingVelocity, function(v)
            detectorOptions.FlingVelocity = v
        end)
        flingThresholdSlider.OnRelease = saveESPThresholds
        UI_TABS.ESP:Button(VisualText("Сбросить автоматические подозрения", "Clear automatic flags"), function()
            table.clear(ESPDetectionState)
            detectorStatus.Text = detectorEnabled and "Подозрительных игроков: 0" or "Детектор выключен"
            refreshAllESPVisuals()
        end, true)

        UI_TABS.ESP:Section(VisualText("Ручная отметка игроков", "Manual player marks"))
        UI_TABS.ESP:Label(VisualText(
            "Отметка сохраняется только у тебя. Она не отправляет жалобу и не блокирует игрока.",
            "Marks are saved locally. This does not report or ban the player."
        ))
        local manualMarkQuery = ""
        local manualMarkInput = UI_TABS.ESP:Input(
            VisualText("Имя игрока или DisplayName", "Username or display name"),
            "PlayerName",
            function(value) manualMarkQuery = tostring(value or "") end
        )
        local manualMarkStatus = UI_TABS.ESP:Label("Ручных отметок: 0")

        local function refreshManualMarkStatus()
            local count = 0
            local names = {}
            for _, player in ipairs(Players:GetPlayers()) do
                if ESPIsManualMarked(player) then
                    count += 1
                    table.insert(names, player.Name)
                end
            end
            manualMarkStatus.Text = VisualText("Ручных отметок: ", "Manual marks: ") .. count
                .. (#names > 0 and (" · " .. table.concat(names, ", "):sub(1, 90)) or "")
        end

        local function resolveManualMarkPlayer(query)
            query = string.lower((tostring(query or ""):match("^%s*(.-)%s*$") or ""))
            if query == "" then return nil, "empty" end
            local partial = {}
            for _, player in ipairs(Players:GetPlayers()) do
                local userName = string.lower(player.Name)
                local displayName = string.lower(player.DisplayName)
                if userName == query or displayName == query then
                    return player
                end
                if userName:find(query, 1, true) or displayName:find(query, 1, true) then
                    table.insert(partial, player)
                end
            end
            if #partial == 1 then return partial[1] end
            if #partial > 1 then return nil, "ambiguous" end
            return nil, "notfound"
        end

        UI_TABS.ESP:Section(VisualText("Исключения детектора", "Detector exemptions"))
        UI_TABS.ESP:Label(VisualText(
            "Добавь админов, спринтеров, дэшеров и игроков с особыми способностями в исключения. Их движение не будет автоматически помечаться.",
            "Add admins, sprinters, dash users and players with special game abilities to the ignore list. Their movement will not be auto-flagged."
        ))
        local trustedStatus = UI_TABS.ESP:Label(VisualText("Исключений: ", "Ignored players: ") .. "0")

        local function refreshTrustedStatus()
            local count = 0
            local names = {}
            for _, player in ipairs(Players:GetPlayers()) do
                if trustedPlayers[tostring(player.UserId)] == true then
                    count += 1
                    table.insert(names, player.Name)
                end
            end
            trustedStatus.Text = VisualText("Исключений: ", "Ignored players: ") .. count
                .. (#names > 0 and (" · " .. table.concat(names, ", "):sub(1, 90)) or "")
        end

        UI_TABS.ESP:Button(VisualText("Добавить в исключения", "Add to ignore list"), function()
            local player, reason = resolveManualMarkPlayer(manualMarkInput.Text)
            if not player then
                Notify("ESP", reason == "ambiguous"
                    and VisualText("Несколько совпадений. Введи точный ник.", "Several matches. Enter the exact username.")
                    or VisualText("Игрок не найден.", "Player not found."), 4, true)
                return
            end
            trustedPlayers[tostring(player.UserId)] = true
            Config.ESPTrustedPlayers = trustedPlayers
            ESPDetectionState[player] = nil
            SaveConfig()
            refreshTrustedStatus()
            refreshAllESPVisuals()
            Notify("ESP", VisualText("Игрок добавлен в исключения: ", "Added to ignore list: ") .. player.Name, 3, true)
        end, true)

        UI_TABS.ESP:Button(VisualText("Убрать из исключений", "Remove from ignore list"), function()
            local player, reason = resolveManualMarkPlayer(manualMarkInput.Text)
            if not player then
                Notify("ESP", reason == "ambiguous"
                    and VisualText("Уточни ник игрока.", "Enter a more specific username.")
                    or VisualText("Игрок не найден.", "Player not found."), 3, true)
                return
            end
            trustedPlayers[tostring(player.UserId)] = nil
            SaveConfig()
            refreshTrustedStatus()
            refreshAllESPVisuals()
            Notify("ESP", VisualText("Исключение снято: ", "Ignore removed: ") .. player.Name, 3)
        end, true)

        UI_TABS.ESP:Button(VisualText("Очистить все исключения", "Clear ignore list"), function()
            table.clear(trustedPlayers)
            SaveConfig()
            refreshTrustedStatus()
            refreshAllESPVisuals()
        end, true)
        refreshTrustedStatus()

        UI_TABS.ESP:Button(VisualText("Пометить игрока как читера", "Mark player as cheater"), function()
            local player, reason = resolveManualMarkPlayer(manualMarkInput.Text)
            if not player then
                local message = reason == "ambiguous"
                    and VisualText("Несколько совпадений. Введи точный ник.", "Several matches. Enter the exact username.")
                    or VisualText("Игрок не найден.", "Player not found.")
                Notify("ESP", message, 4, true)
                return
            end
            ESPManualMarks[tostring(player.UserId)] = true
            Config.ESPManualMarks = ESPManualMarks
            SaveConfig()
            refreshManualMarkStatus()
            refreshAllESPVisuals()
            Notify("ESP", VisualText("Игрок отмечен: ", "Player marked: ") .. player.Name, 3, true)
        end, true)
        UI_TABS.ESP:Button(VisualText("Снять отметку с игрока", "Remove player mark"), function()
            local player, reason = resolveManualMarkPlayer(manualMarkInput.Text)
            if not player then
                Notify("ESP", reason == "ambiguous"
                    and VisualText("Уточни ник игрока.", "Enter a more specific username.")
                    or VisualText("Игрок не найден.", "Player not found."), 3, true)
                return
            end
            ESPManualMarks[tostring(player.UserId)] = nil
            SaveConfig()
            refreshManualMarkStatus()
            refreshAllESPVisuals()
            Notify("ESP", VisualText("Отметка снята: ", "Mark removed: ") .. player.Name, 3)
        end, true)
        UI_TABS.ESP:Button(VisualText("Очистить все ручные отметки", "Clear all manual marks"), function()
            table.clear(ESPManualMarks)
            SaveConfig()
            refreshManualMarkStatus()
            refreshAllESPVisuals()
        end, true)
        refreshManualMarkStatus()

        -- Mock-up toggles stay visible to demonstrate each ESP layer; the live ESP uses its own toggles.
        local chamsRangeAccumulator = 0
        local chamsRangeConn = RunService.Heartbeat:Connect(function(dt)
            if not VFX.Chams then return end
            chamsRangeAccumulator += math.min(dt or 0, 0.5)
            if chamsRangeAccumulator < 0.2 then return end
            chamsRangeAccumulator = 0
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then ESPApplyChams(player) end
            end
        end)

        local ESPPlayerConns = {}
        local ESPCharacterConns = {}
        local function ESPHookPlayer(player)
            if player == LocalPlayer then return end
            local previous = ESPCharacterConns[player]
            if previous then pcall(function() previous:Disconnect() end) end
            ESPCharacterConns[player] = player.CharacterAdded:Connect(function()
                task.wait(0.25)
                if player.Parent == Players then ESPApplyChams(player) end
            end)
            table.insert(ESPPlayerConns, ESPCharacterConns[player])
            if player.Character then ESPApplyChams(player) end
        end
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then ESPHookPlayer(player) end
        end
        table.insert(ESPPlayerConns, Players.PlayerAdded:Connect(ESPHookPlayer))
        table.insert(ESPPlayerConns, Players.PlayerRemoving:Connect(function(player)
            local characterConn = ESPCharacterConns[player]
            if characterConn then pcall(function() characterConn:Disconnect() end) end
            ESPCharacterConns[player] = nil
            ESPRemoveChams(player)
            ESPDetectionState[player] = nil
            task.defer(refreshManualMarkStatus)
            task.defer(refreshTrustedStatus)
        end))
        table.insert(ESPPlayerConns, Players.PlayerAdded:Connect(function()
            task.defer(refreshManualMarkStatus)
            task.defer(refreshTrustedStatus)
        end))

        OnUnload(function()
            if detectorConn then detectorConn:Disconnect() detectorConn = nil end
            if chamsRangeConn then chamsRangeConn:Disconnect() chamsRangeConn = nil end
            for player in pairs(ESPChams) do ESPRemoveChams(player) end
            for _, conn in ipairs(previewDragConns) do
                pcall(function() conn:Disconnect() end)
            end
            for _, conn in ipairs(ESPPlayerConns) do
                pcall(function() conn:Disconnect() end)
            end
            table.clear(ESPPlayerConns)
            table.clear(ESPCharacterConns)
            if preview and preview.Parent then preview:Destroy() end
            table.clear(ESPDetectionState)
        end)
    end
end)()
-- ==================== VISUALS EXTRA MODULE: 15 ФУНКЦИЙ ====================
;(function()
UI_TABS.Visuals:Section(VisualText("Дополнительная камера и цвет", "Additional camera and color"))
local extraVisualEffects = {}
local function ExtraVisualEffect(key, className, props, enabled)
    local effect = extraVisualEffects[key]
    if enabled then
        if not effect or not effect.Parent then
            effect = Instance.new(className)
            effect.Name = "SiriusLoader_Extra_" .. key
            for prop, value in pairs(props) do effect[prop] = value end
            effect.Parent = Lighting
            extraVisualEffects[key] = effect
        end
    elseif effect then
        effect:Destroy()
        extraVisualEffects[key] = nil
    end
end
UI_TABS.Visuals:Toggle("Цветовой тон: розовый", false, function(v)
    ExtraVisualEffect("PinkTone", "ColorCorrectionEffect", {TintColor = Color3.fromRGB(255, 190, 225), Saturation = 0.18}, v)
end)
UI_TABS.Visuals:Toggle("Цветовой тон: бирюзовый", false, function(v)
    ExtraVisualEffect("AquaTone", "ColorCorrectionEffect", {TintColor = Color3.fromRGB(160, 245, 235), Saturation = 0.2}, v)
end)
UI_TABS.Visuals:Toggle("Цветовой тон: фиолетовый", false, function(v)
    ExtraVisualEffect("PurpleTone", "ColorCorrectionEffect", {TintColor = Color3.fromRGB(195, 165, 255), Saturation = 0.25}, v)
end)
UI_TABS.Visuals:Toggle("Слабое размытие фона", false, function(v)
    ExtraVisualEffect("SmallBlur", "BlurEffect", {Size = 3}, v)
end)
UI_TABS.Visuals:Toggle("Кинематографичный bloom", false, function(v)
    ExtraVisualEffect("CinemaBloom", "BloomEffect", {Intensity = 0.45, Size = 36, Threshold = 1.25}, v)
end)
UI_TABS.Visuals:Toggle("Дополнительные лучи солнца", false, function(v)
    ExtraVisualEffect("SunRaysSoft", "SunRaysEffect", {Intensity = 0.06, Spread = 0.8}, v)
end)
UI_TABS.Visuals:Toggle("Небольшая насыщенность", false, function(v)
    ExtraVisualEffect("Saturation", "ColorCorrectionEffect", {Saturation = 0.3, Contrast = 0.04}, v)
end)
UI_TABS.Visuals:Toggle("Мягкий контраст", false, function(v)
    ExtraVisualEffect("SoftContrast", "ColorCorrectionEffect", {Contrast = -0.12, Brightness = 0.025}, v)
end)
UI_TABS.Visuals:Toggle("Тёплая цветовая температура", false, function(v)
    ExtraVisualEffect("WarmBalance", "ColorCorrectionEffect", {TintColor = Color3.fromRGB(255, 225, 195)}, v)
end)
UI_TABS.Visuals:Toggle("Холодная цветовая температура", false, function(v)
    ExtraVisualEffect("ColdBalance", "ColorCorrectionEffect", {TintColor = Color3.fromRGB(195, 220, 255)}, v)
end)
UI_TABS.Visuals:Toggle("Небольшая глубина резкости", false, function(v)
    ExtraVisualEffect("DepthOfField", "DepthOfFieldEffect",
        {FarIntensity = 0.12, FocusDistance = 30, InFocusRadius = 25, NearIntensity = 0.08}, v)
end)
UI_TABS.Visuals:Toggle("Сияние света", false, function(v)
    ExtraVisualEffect("LightBloom", "BloomEffect", {Intensity = 0.25, Size = 18, Threshold = 0.7}, v)
end)
UI_TABS.Visuals:Toggle("Монохромный мягкий фильтр", false, function(v)
    ExtraVisualEffect("SoftMono", "ColorCorrectionEffect", {Saturation = -0.55, Contrast = 0.08}, v)
end)
UI_TABS.Visuals:Toggle("Сумеречный фильтр", false, function(v)
    ExtraVisualEffect("Twilight", "ColorCorrectionEffect",
        {TintColor = Color3.fromRGB(180, 175, 235), Brightness = -0.04, Saturation = 0.12}, v)
end)
UI_TABS.Visuals:Button("Очистить дополнительные визуальные эффекты", function()
    for key, effect in pairs(extraVisualEffects) do
        pcall(function() effect:Destroy() end)
        extraVisualEffects[key] = nil
    end
    Notify("Визуалы", "Дополнительные фильтры отключены", 3)
end)
OnUnload(function()
    for _, effect in pairs(extraVisualEffects) do pcall(function() effect:Destroy() end) end
    table.clear(extraVisualEffects)
end)

end)()
-- ==================== FUN MODULE ====================
;(function()
UI_TABS.Fun:Section("Собственные локальные эффекты Sirius")
local heroAuraEnabled = false
local heroAuraCharacterConnection

local function clearHeroAura(character)
    local target = character or LocalPlayer.Character
    if not target then return end
    for _, object in ipairs(target:GetDescendants()) do
        if object.Name == "SiriusHeroAuraHighlight"
            or object.Name == "SiriusHeroAuraTrail"
            or object.Name == "SiriusHeroAuraTop"
            or object.Name == "SiriusHeroAuraBottom"
            or object.Name == "SiriusHeroAuraLight" then
            pcall(function() object:Destroy() end)
        end
    end
end

local function applyHeroAura(character)
    if not heroAuraEnabled or not character then return end
    clearHeroAura(character)
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = "SiriusHeroAuraHighlight"
    highlight.FillColor = Color3.fromRGB(80, 155, 255)
    highlight.OutlineColor = Color3.fromRGB(190, 225, 255)
    highlight.FillTransparency = 0.72
    highlight.OutlineTransparency = 0.08
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = character

    local top = Instance.new("Attachment")
    top.Name = "SiriusHeroAuraTop"
    top.Position = Vector3.new(0, 1.2, 0)
    top.Parent = root

    local bottom = Instance.new("Attachment")
    bottom.Name = "SiriusHeroAuraBottom"
    bottom.Position = Vector3.new(0, -1.2, 0)
    bottom.Parent = root

    local trail = Instance.new("Trail")
    trail.Name = "SiriusHeroAuraTrail"
    trail.Attachment0 = top
    trail.Attachment1 = bottom
    trail.Color = ColorSequence.new(
        Color3.fromRGB(85, 165, 255),
        Color3.fromRGB(190, 225, 255)
    )
    trail.Transparency = NumberSequence.new(0.12, 1)
    trail.Lifetime = 0.45
    trail.LightEmission = 0.85
    trail.MinLength = 0.08
    trail.Parent = root

    local light = Instance.new("PointLight")
    light.Name = "SiriusHeroAuraLight"
    light.Color = Color3.fromRGB(105, 175, 255)
    light.Brightness = 0.7
    light.Range = 10
    light.Parent = root
end

local function setHeroAuraEnabled(enabled)
    heroAuraEnabled = enabled == true
    if heroAuraCharacterConnection then
        pcall(function() heroAuraCharacterConnection:Disconnect() end)
        heroAuraCharacterConnection = nil
    end

    if not heroAuraEnabled then
        clearHeroAura()
        Notify("Hero Aura", "Локальный эффект выключен", 2)
        return
    end

    applyHeroAura(LocalPlayer.Character)
    heroAuraCharacterConnection = LocalPlayer.CharacterAdded:Connect(function(character)
        task.defer(function()
            if heroAuraEnabled then applyHeroAura(character) end
        end)
    end)
    Notify("Hero Aura", "Локальный визуальный эффект включён", 2)
end

UI_TABS.Fun:Toggle("Hero Aura · локально", false, setHeroAuraEnabled)
UI_TABS.Fun:Button("Открыть инструменты движения", function() SelectTab("Movement") end, true)
UI_TABS.Fun:Button("Открыть эмоции и анимации", function() SelectTab("Player") end, true)
OnUnload(function()
    heroAuraEnabled = false
    if heroAuraCharacterConnection then
        pcall(function() heroAuraCharacterConnection:Disconnect() end)
        heroAuraCharacterConnection = nil
    end
    clearHeroAura()
end)

-- Локальные развлекательные эффекты (не влияют на других игроков)
UI_TABS.Fun:Section("Локальные эффекты")
local FunLighting = game:GetService("Lighting")
local FunRunService = game:GetService("RunService")
local FunActive = {}
local FunToggleObjects = {}
local FunFovOwner = nil
local FunOriginalFovByCamera = setmetatable({}, {__mode = "k"})

local function rememberFunFov(camera)
    if camera and FunOriginalFovByCamera[camera] == nil then
        FunOriginalFovByCamera[camera] = camera.FieldOfView
    end
    return camera and FunOriginalFovByCamera[camera]
end

local function restoreFunFov()
    for camera, originalFov in pairs(FunOriginalFovByCamera) do
        if camera and camera.Parent then
            pcall(function() camera.FieldOfView = originalFov end)
        end
        FunOriginalFovByCamera[camera] = nil
    end
    FunFovOwner = nil
end

local function FunCleanup(key)
    local item = FunActive[key]
    if item then
        if item.conn then pcall(function() item.conn:Disconnect() end) end
        if item.object then pcall(function() item.object:Destroy() end) end
        if item.objects then
            for _, obj in ipairs(item.objects) do pcall(function() obj:Destroy() end) end
        end
        FunActive[key] = nil
    end
    if FunFovOwner == key then restoreFunFov() end
end

local function FunEffectToggle(label, key, create)
    local toggleObject = UI_TABS.Fun:Toggle(label, false, function(on)
        if key == "FovBreathing" or key == "ZoomWave" then
            local otherKey = key == "FovBreathing" and "ZoomWave" or "FovBreathing"
            if FunActive[otherKey] or FunFovOwner == otherKey then
                FunCleanup(otherKey)
                local otherToggle = FunToggleObjects[otherKey]
                if otherToggle then otherToggle:Set(false, true) end
            end
        end
        FunCleanup(key)
        if on then
            local ok, result = pcall(create)
            if ok and result then
                FunActive[key] = result
            else
                FunCleanup(key)
                Notify(label, "Не удалось включить эффект: " .. tostring(result), 4, true)
                if toggleObject then toggleObject:Set(false, true) end
            end
        end
    end)
    FunToggleObjects[key] = toggleObject
end

local function FunLightingToggle(label, key, className, properties)
    FunEffectToggle(label, key, function()
        local effect = Instance.new(className)
        effect.Name = "SiriusLoader_Fun_" .. key
        for property, value in pairs(properties) do
            effect[property] = value
        end
        effect.Parent = FunLighting
        return {object = effect}
    end)
end

FunEffectToggle("Режим дозы (переливы + покачивание)", "DoseMode", function()
    local cc = Instance.new("ColorCorrectionEffect")
    cc.Name = "SiriusLoader_Fun_DoseColor"
    cc.Saturation, cc.Contrast, cc.Brightness = 0.35, 0.08, 0.02
    cc.Parent = FunLighting

    local bloom = Instance.new("BloomEffect")
    bloom.Name = "SiriusLoader_Fun_DoseBloom"
    bloom.Intensity, bloom.Size, bloom.Threshold = 0.7, 28, 1.1
    bloom.Parent = FunLighting

    local blur = Instance.new("BlurEffect")
    blur.Name = "SiriusLoader_Fun_DoseBlur"
    blur.Size = 2
    blur.Parent = FunLighting

    local started = tick()
    local conn = FunRunService.RenderStepped:Connect(function()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local t = tick() - started
        cc.TintColor = Color3.fromHSV((t * 0.055) % 1, 0.48, 1)
        cc.Saturation = 0.25 + math.sin(t * 0.7) * 0.12
        bloom.Intensity = 0.55 + (math.sin(t * 1.1) + 1) * 0.12
        blur.Size = 1.5 + (math.sin(t * 0.8) + 1) * 0.8
        cam.CFrame = cam.CFrame * CFrame.Angles(
            math.rad(math.sin(t * 0.65) * 0.12),
            math.rad(math.sin(t * 0.42) * 0.16),
            math.rad(math.sin(t * 0.55) * 0.28)
        )
    end)
    return {conn = conn, objects = {cc, bloom, blur}}
end)

FunLightingToggle("Радужный фильтр", "RainbowFilter", "ColorCorrectionEffect",
    {Saturation = 0.65, Contrast = 0.12, TintColor = Color3.fromRGB(255, 190, 245)})
FunLightingToggle("Мягкий сон", "SoftDream", "BlurEffect", {Size = 5})
FunLightingToggle("Сильное свечение", "BigBloom", "BloomEffect",
    {Intensity = 1.2, Size = 40, Threshold = 0.85})
FunLightingToggle("Тёплый закат", "WarmSunset", "ColorCorrectionEffect",
    {TintColor = Color3.fromRGB(255, 190, 135), Saturation = 0.2, Contrast = 0.08})
FunLightingToggle("Холодный океан", "CoolOcean", "ColorCorrectionEffect",
    {TintColor = Color3.fromRGB(125, 190, 255), Saturation = 0.25, Contrast = 0.1})
FunLightingToggle("Ночной фильтр", "NightFilter", "ColorCorrectionEffect",
    {TintColor = Color3.fromRGB(145, 190, 255), Brightness = -0.08, Contrast = 0.18})
FunLightingToggle("Кинематографичный контраст", "Cinema", "ColorCorrectionEffect",
    {Contrast = 0.22, Saturation = -0.12, Brightness = -0.025})
FunLightingToggle("Мягкая дымка", "SoftFog", "Atmosphere",
    {Density = 0.32, Offset = 0.1, Color = Color3.fromRGB(190, 205, 255),
     Decay = Color3.fromRGB(110, 125, 170), Glare = 0.15, Haze = 1.2})

FunEffectToggle("Покачивание камеры", "CameraSway", function()
    local started = tick()
    local conn = FunRunService.RenderStepped:Connect(function()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local t = tick() - started
        cam.CFrame = cam.CFrame * CFrame.Angles(0, 0, math.rad(math.sin(t * 1.15) * 0.35))
    end)
    return {conn = conn}
end)

FunEffectToggle("Дыхание FOV", "FovBreathing", function()
    local cam = workspace.CurrentCamera
    if not cam then error("Камера недоступна") end
    FunFovOwner = "FovBreathing"
    rememberFunFov(cam)
    local started = tick()
    local conn = FunRunService.RenderStepped:Connect(function()
        local current = workspace.CurrentCamera
        if current then
            local original = rememberFunFov(current) or 70
            current.FieldOfView = original + math.sin((tick() - started) * 1.1) * 3
        end
    end)
    return {conn = conn}
end)

FunEffectToggle("Диско-подсветка", "DiscoLight", function()
    local effect = Instance.new("ColorCorrectionEffect")
    effect.Name = "SiriusLoader_Fun_Disco"
    effect.Parent = FunLighting
    local started = tick()
    local conn = FunRunService.RenderStepped:Connect(function()
        effect.TintColor = Color3.fromHSV(((tick() - started) * 0.18) % 1, 0.7, 1)
    end)
    return {conn = conn, object = effect}
end)

FunEffectToggle("Пульсация яркости", "BrightnessPulse", function()
    local effect = Instance.new("ColorCorrectionEffect")
    effect.Name = "SiriusLoader_Fun_Brightness"
    effect.Parent = FunLighting
    local started = tick()
    local conn = FunRunService.RenderStepped:Connect(function()
        effect.Brightness = math.sin((tick() - started) * 1.2) * 0.08
    end)
    return {conn = conn, object = effect}
end)

FunEffectToggle("Плавающий зум", "ZoomWave", function()
    local cam = workspace.CurrentCamera
    if not cam then error("Камера недоступна") end
    FunFovOwner = "ZoomWave"
    rememberFunFov(cam)
    local started = tick()
    local conn = FunRunService.RenderStepped:Connect(function()
        local current = workspace.CurrentCamera
        if current then
            local original = rememberFunFov(current) or 70
            current.FieldOfView = original + math.sin((tick() - started) * 0.55) * 6
        end
    end)
    return {conn = conn}
end)

FunLightingToggle("Лёгкая виньетка-дымка", "VignetteBlur", "BlurEffect", {Size = 1.5})
FunLightingToggle("Пастельные цвета", "Pastel", "ColorCorrectionEffect",
    {TintColor = Color3.fromRGB(255, 225, 240), Saturation = -0.18, Contrast = -0.08})
FunLightingToggle("Неоновый мир", "NeonWorld", "BloomEffect",
    {Intensity = 0.85, Size = 32, Threshold = 0.65})
FunLightingToggle("Чёрно-белое кино", "Monochrome", "ColorCorrectionEffect",
    {Saturation = -1, Contrast = 0.16})
FunLightingToggle("Лёгкий туман", "LightFog", "Atmosphere",
    {Density = 0.18, Haze = 0.8, Glare = 0.05})


FunEffectToggle("🌊 Волна экрана (качает камеру)", "ScreenWave", function()
    local cam = workspace.CurrentCamera
    local t = 0
    local origCf = cam.CFrame
    local conn = RunService.RenderStepped:Connect(function(dt)
        t += dt
        if cam.CameraType ~= Enum.CameraType.Scriptable then
            cam.CFrame = cam.CFrame
                * CFrame.Angles(math.sin(t * 2.1) * 0.018, math.sin(t * 1.7) * 0.012, math.sin(t * 3) * 0.008)
        end
    end)
    return {conn = conn}
end)

FunEffectToggle("💎 Призма (хроматическое смещение)", "Prism", function()
    local cc = Instance.new("ColorCorrectionEffect")
    cc.Name = "SiriusLoader_Fun_Prism"
    cc.Parent = FunLighting
    local t = 0
    local conn = RunService.Heartbeat:Connect(function(dt)
        t += dt
        cc.TintColor = Color3.fromHSV(t * 0.2 % 1, 0.25, 1)
        cc.Saturation = 0.4 + math.sin(t * 1.3) * 0.2
        cc.Contrast = math.sin(t * 0.9) * 0.12
    end)
    return {object = cc, conn = conn}
end)

FunEffectToggle("📷 VHS эффект (старая запись)", "VHS", function()
    local cc = Instance.new("ColorCorrectionEffect")
    cc.Name = "SL_VHS"
    cc.Saturation = -0.35
    cc.Contrast = 0.2
    cc.TintColor = Color3.fromRGB(255, 245, 210)
    cc.Parent = FunLighting
    local blur = Instance.new("BlurEffect")
    blur.Size, blur.Name = 2, "SL_VHSBlur"
    blur.Parent = FunLighting
    local t = 0
    local conn = RunService.Heartbeat:Connect(function(dt)
        t += dt
        -- имитация помех
        cc.Brightness = -0.02 + math.sin(t * 30) * 0.015
        cc.Contrast = 0.2 + math.sin(t * 7) * 0.06
    end)
    return {objects = {cc, blur}, conn = conn}
end)

FunEffectToggle("🌙 Сон (плавное угасание-восстановление)", "DreamFade", function()
    local cc = Instance.new("ColorCorrectionEffect")
    cc.Name = "SL_Dream"
    cc.Parent = FunLighting
    local t = 0
    local conn = RunService.Heartbeat:Connect(function(dt)
        t += dt
        local wave = (math.sin(t * 0.5) + 1) / 2
        cc.Brightness = -0.35 * wave
        cc.Saturation = 0.3 - 0.6 * wave
        cc.TintColor = Color3.fromHSV(0.6 + wave * 0.05, 0.2 * wave, 1)
    end)
    return {object = cc, conn = conn}
end)

FunEffectToggle("🔴 Красная тревога (мигание)", "RedAlert", function()
    local cc = Instance.new("ColorCorrectionEffect")
    cc.Name = "SL_Alert"
    cc.Parent = FunLighting
    local snd = New("Sound", {SoundId="rbxassetid://131961136", Volume=0.3, Looped=true, RollOffMaxDistance=9999}, workspace.CurrentCamera)
    snd:Play()
    local t = 0
    local conn = RunService.Heartbeat:Connect(function(dt)
        t += dt
        local pulse = math.max(0, math.sin(t * 3.14))
        cc.TintColor = Color3.fromRGB(255, math.floor(200*(1-pulse*0.7)), math.floor(200*(1-pulse*0.7)))
        cc.Brightness = -0.1 * pulse
        cc.Contrast = 0.2 * pulse
    end)
    return {objects = {cc, snd}, conn = conn}
end)

FunEffectToggle("⚡ Электро (неоновый шторм)", "Electro", function()
    local folder = New("Folder", {Name="SL_Electro"}, workspace)
    local conn = RunService.Heartbeat:Connect(function()
        local root = GetRoot()
        if not root or math.random() > 0.10 then return end
        local startPos = root.Position + Vector3.new(math.random(-22,22), math.random(13,24), math.random(-22,22))
        local endPos = startPos + Vector3.new(math.random(-9,9), -math.random(10,20), math.random(-9,9))
        local delta = endPos - startPos
        local bolt = New("Part", {
            Name="SL_ElectricBolt", Anchored=true, CanCollide=false, CanTouch=false, CanQuery=false,
            CastShadow=false, Material=Enum.Material.Neon,
            Color=Color3.fromRGB(115, 205, 255), Transparency=0.08,
            Size=Vector3.new(0.16, delta.Magnitude, 0.16),
            CFrame=CFrame.lookAt((startPos + endPos) / 2, endPos) * CFrame.Angles(math.pi/2, 0, 0),
        }, folder)
        local glow = New("PointLight", {Color=bolt.Color, Brightness=2, Range=10}, bolt)
        task.spawn(function()
            task.wait(0.10)
            if bolt.Parent then
                Tween(bolt, 0.22, {Transparency=1})
                Tween(glow, 0.22, {Brightness=0})
                task.wait(0.24)
                if bolt.Parent then bolt:Destroy() end
            end
        end)
    end)
    return {object = folder, conn = conn}
end)

FunEffectToggle("🌸 Лепестки сакуры", "Sakura", function()
    local folder = New("Folder", {Name="SL_Sakura"}, workspace)
    local conn = RunService.Heartbeat:Connect(function()
        local r = GetRoot()
        if not r or math.random() > 0.25 then return end
        local colors = {
            Color3.fromRGB(255,182,193), Color3.fromRGB(255,160,180),
            Color3.fromRGB(255,200,210), Color3.fromRGB(255,140,170),
        }
        local part = New("Part", {
            Size=Vector3.new(0.3,0.05,0.3), Anchored=false,
            CanCollide=false, CanTouch=false, CanQuery=false, CastShadow=false,
            Material=Enum.Material.Neon, Color=colors[math.random(#colors)], Transparency=0.1,
        }, folder)
        part.CFrame = CFrame.new(r.Position + Vector3.new(math.random(-8,8), 12, math.random(-8,8)))
        part.AssemblyLinearVelocity = Vector3.new(math.random(-2,2)*0.5, -3, math.random(-2,2)*0.5)
        part.AssemblyAngularVelocity = Vector3.new(math.random(), math.random(), math.random())
        task.spawn(function()
            task.wait(3)
            for i=1,8 do
                if not part.Parent then break end
                part.Transparency = i/8
                task.wait(0.08)
            end
            part:Destroy()
        end)
    end)
    return {object = folder, conn = conn}
end)

local bloodDensity = 4
UI_TABS.Fun:Slider("Плотность красных частиц", 1, 10, bloodDensity, function(v)
    bloodDensity = math.floor(v)
end)
FunEffectToggle("🔴 Красные частицы (стилизованный эффект)", "Blood", function()
    local folder = New("Folder", {Name="SL_Blood"}, workspace)
    local lastHP = (GetHum() and GetHum().Health) or 100
    local emitClock, stillClock, puddleRadius = 0, 0, 0
    local puddle
    local conn = RunService.Heartbeat:Connect(function(dt)
        local hum, root = GetHum(), GetRoot()
        if not (hum and root) then return end
        local damage = math.max(0, lastHP - hum.Health)
        lastHP = hum.Health
        emitClock += dt
        local interval = 1 / (bloodDensity * 2.2)
        local damageBurst = damage > 0 and math.min(5, math.ceil(damage / 12)) or 0
        local count = damageBurst
        while emitClock >= interval do
            emitClock -= interval
            count += 1
            if count >= bloodDensity then break end
        end
        local bodyParts = {}
        for _, part in ipairs(root.Parent:GetChildren()) do
            if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                table.insert(bodyParts, part)
            end
        end
        for i = 1, math.min(count, bloodDensity) do
            local source = #bodyParts > 0 and bodyParts[math.random(1, #bodyParts)] or root
            local drop = New("Part", {
                Name="SL_RedParticle", Shape=Enum.PartType.Ball,
                Size=Vector3.new(0.12, 0.12, 0.12), Anchored=false,
                CanCollide=false, CanTouch=false, CanQuery=false, CastShadow=false,
                Material=Enum.Material.SmoothPlastic,
                Color=Color3.fromRGB(155 + math.random(0, 45), 12, 22),
                Transparency=0.12,
            }, folder)
            drop.CFrame = source.CFrame * CFrame.new(math.random(-8,8)/20, math.random(-8,8)/20, math.random(-8,8)/20)
            drop.AssemblyLinearVelocity = Vector3.new(math.random(-5,5), math.random(1,5), math.random(-5,5))
            task.delay(1.1, function()
                if drop.Parent then
                    Tween(drop, 0.3, {Transparency = 1, Size = Vector3.new(0.03,0.03,0.03)})
                    task.delay(0.32, function() if drop.Parent then drop:Destroy() end end)
                end
            end)
        end
        local moving = root.AssemblyLinearVelocity.Magnitude > 1.2
        if moving then
            stillClock = 0
            puddleRadius = math.max(0, puddleRadius - dt * 0.25)
        else
            stillClock += dt
            puddleRadius = math.min(2.2, puddleRadius + dt * 0.12)
        end
        if stillClock > 1.2 and puddleRadius > 0.08 then
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {root.Parent, folder}
            local hit = workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
            if hit then
                if not puddle or not puddle.Parent then
                    puddle = New("Part", {
                        Name="SL_RedGroundEffect", Shape=Enum.PartType.Cylinder,
                        Anchored=true, CanCollide=false, CanTouch=false, CanQuery=false,
                        Material=Enum.Material.SmoothPlastic,
                        Color=Color3.fromRGB(105, 8, 18), Transparency=0.28,
                        Size=Vector3.new(0.035, 0.08, 0.08),
                    }, folder)
                end
                puddle.Size = Vector3.new(0.035, puddleRadius * 2, puddleRadius * 2)
                puddle.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.025, 0)) * CFrame.Angles(0, 0, math.rad(90))
            end
        elseif puddle and puddle.Parent then
            puddle:Destroy()
            puddle = nil
        end
    end)
    return {object=folder, conn=conn}
end)

FunEffectToggle("🎆 Конфетти при прыжке", "Confetti", function()
    local folder = New("Folder", {Name="SL_Confetti"}, workspace)
    local wasAir = false
    local conn = RunService.Heartbeat:Connect(function()
        local h, r = GetHum(), GetRoot()
        if not (h and r) then return end
        local inAir = h.FloorMaterial == Enum.Material.Air
        if inAir and not wasAir then
            for _ = 1, 20 do
                local part = New("Part", {
                    Size=Vector3.new(0.2,0.2,0.2), Anchored=false,
                    CanCollide=false, CanTouch=false, CanQuery=false, CastShadow=false,
                    Material=Enum.Material.Neon, Color=Color3.fromHSV(math.random(), 1, 1),
                    Transparency=0,
                }, folder)
                part.CFrame = CFrame.new(r.Position + Vector3.new(math.random(-2,2), 0, math.random(-2,2)))
                part.AssemblyLinearVelocity = Vector3.new(math.random(-12,12), math.random(8,20), math.random(-12,12))
                part.AssemblyAngularVelocity = Vector3.new(math.random(-5,5), math.random(-5,5), math.random(-5,5))
                task.spawn(function()
                    task.wait(1.2)
                    for i=1,8 do if not part.Parent then break end part.Transparency=i/8 task.wait(0.05) end
                    part:Destroy()
                end)
            end
        end
        wasAir = inAir
    end)
    return {object=folder, conn=conn}
end)

UI_TABS.Fun:Button("Сбросить эффекты Fun", function()
    local keys = {}
    for key in pairs(FunActive) do table.insert(keys, key) end
    for _, key in ipairs(keys) do
        FunCleanup(key)
        local toggleObject = FunToggleObjects[key]
        if toggleObject then toggleObject:Set(false, true) end
    end
    restoreFunFov()
    Notify("Fun", "Локальные эффекты отключены", 3)
end)
OnUnload(function()
    local keys = {}
    for key in pairs(FunActive) do table.insert(keys, key) end
    for _, key in ipairs(keys) do FunCleanup(key) end
    restoreFunFov()
    table.clear(FunToggleObjects)
end)


end)()
-- ==================== MISC MODULE ====================
MovementState.AccentState = {updateAccentGradients = nil}
;(function()
local MiscTabJoinConn
UI_TABS.Misc:Section("Информация и инструменты")
UI_TABS.Misc:Button("Скопировать PlaceId", function()
    CopyValue("PlaceId", tostring(game.PlaceId))
end)
UI_TABS.Misc:Button("Скопировать ссылку на игру", function()
    CopyValue("Ссылка на игру", "https://www.roblox.com/games/" .. tostring(game.PlaceId))
end)
UI_TABS.Misc:Button("Скопировать JobId сервера", function()
    CopyValue("JobId", game.JobId)
end)
UI_TABS.Misc:Button("Скопировать количество игроков", function()
    CopyValue("Игроки", #Players:GetPlayers() .. "/" .. Players.MaxPlayers)
end)
UI_TABS.Misc:Button("Скопировать дату и время", function()
    CopyValue("Время клиента", os.date("%Y-%m-%d %H:%M:%S"))
end)
UI_TABS.Misc:Button("Показать данные сервера", function()
    Notify("Сервер", string.format("PlaceId: %d | Игроки: %d/%d", game.PlaceId, #Players:GetPlayers(), Players.MaxPlayers), 5, true)
end)
UI_TABS.Misc:Button("Скопировать список игроков", function()
    local names = {}
    for _, p in ipairs(Players:GetPlayers()) do
        table.insert(names, p.Name .. " (" .. p.DisplayName .. ")")
    end
    CopyValue("Список игроков", table.concat(names, "\n"))
end)

UI_TABS.Misc:Section("Покупки")
local blockGamePassPrompts = Config.BlockGamePassPrompts == true
local gamePassHookInstalled = false
local gamePassOldNamecall
local MarketplaceService = game:GetService("MarketplaceService")

local function installGamePassPromptBlock()
    if gamePassHookInstalled then return true end
    if type(hookmetamethod) ~= "function" or type(newcclosure) ~= "function"
        or type(getnamecallmethod) ~= "function" then
        return false, "Executor не поддерживает необходимые hook-функции."
    end

    local ok, result = pcall(function()
        gamePassOldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local method = getnamecallmethod()
            local fromGame = type(checkcaller) ~= "function" or not checkcaller()
            if blockGamePassPrompts and self == MarketplaceService
                and method == "PromptGamePassPurchase" and fromGame then
                return nil
            end
            return gamePassOldNamecall(self, ...)
        end))
    end)
    if not ok or type(gamePassOldNamecall) ~= "function" then
        return false, tostring(result)
    end
    gamePassHookInstalled = true
    return true
end

if blockGamePassPrompts then
    local startupOk, startupError = installGamePassPromptBlock()
    if not startupOk then
        blockGamePassPrompts = false
        Config.BlockGamePassPrompts = false
        SaveConfig()
        Notify("Блокировка Game Pass", "Не удалось включить при запуске: " .. tostring(startupError), 5, true)
    end
end
UI_TABS.Misc:Toggle("Блокировать окна покупки Game Pass", blockGamePassPrompts, function(on)
    if on then
        local ok, err = installGamePassPromptBlock()
        if not ok then
            blockGamePassPrompts = false
            Config.BlockGamePassPrompts = false
            SaveConfig()
            Notify("Блокировка Game Pass", "Не удалось включить: " .. tostring(err), 5, true)
            return
        end
        blockGamePassPrompts = true
        Config.BlockGamePassPrompts = true
        SaveConfig()
        Notify("Блокировка Game Pass", "Окна покупки Game Pass блокируются на этом клиенте.", 3, true)
    else
        blockGamePassPrompts = false
        Config.BlockGamePassPrompts = false
        SaveConfig()
        Notify("Блокировка Game Pass", "Блокировка отключена.", 3, true)
    end
end)
OnUnload(function()
    blockGamePassPrompts = false
end)

UI_TABS.Misc:Section("Защита от простоя")
local miscAfkConn = nil
UI_TABS.Misc:Toggle("Anti-AFK (не отключать за бездействие)", false, function(on)
    if miscAfkConn then miscAfkConn:Disconnect() miscAfkConn = nil end
    if on then
        miscAfkConn = LocalPlayer.Idled:Connect(function()
            pcall(function()
                local virtualUser = game:GetService("VirtualUser")
                virtualUser:CaptureController()
                virtualUser:ClickButton2(Vector2.new(0, 0))
            end)
        end)
        Notify("Anti-AFK", "Защита от простоя включена", 2, true)
    else
        Notify("Anti-AFK", "Защита от простоя выключена", 2)
    end
end)
OnUnload(function()
    if miscAfkConn then miscAfkConn:Disconnect() miscAfkConn = nil end
end)

UI_TABS.Misc:Section("Здоровье персонажа")
local requestedHealth = 100
UI_TABS.Misc:Slider("Значение HP (1–100)", 1, 100, 100, function(v)
    requestedHealth = math.clamp(math.floor(v + 0.5), 1, 100)
end, 0)
UI_TABS.Misc:Button("Применить выбранное HP", function()
    local hum = GetHum()
    if not hum then Notify("HP", "Свой персонаж не найден", 3, true) return end
    local applied = math.min(requestedHealth, hum.MaxHealth)
    hum.Health = applied
    Notify("HP", string.format("Установлено %.0f / %.0f", hum.Health, hum.MaxHealth), 2, true)
end)
UI_TABS.Misc:Button("Установить себе 1 HP", function()
    local hum = GetHum()
    if not hum then Notify("HP", "Свой персонаж не найден", 3, true) return end
    hum.Health = 1
    Notify("HP", "Запрошено 1 HP", 2, true)
end)
-- Draggable HUD widgets. Positions are kept for this session and can be moved
-- with mouse or touch while the main menu remains open.
local function MakeHudDraggable(gui)
    local dragging = false
    local touchInput = nil
    local dragStart = nil
    local startPosition = nil
    local inputBeganConn, globalChangedConn, inputEndedConn

    inputBeganConn = gui.InputBegan:Connect(function(input)
        if dragging or UIS:GetFocusedTextBox() then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            touchInput = input.UserInputType == Enum.UserInputType.Touch and input or nil
            dragStart = input.Position
            startPosition = gui.Position
        end
    end)

    -- Глобальный обработчик продолжает перетаскивание, даже когда курсор
    -- или палец покинул прямоугольник самого виджета.
    globalChangedConn = UIS.InputChanged:Connect(function(input)
        if not dragging or not dragStart or not startPosition then return end
        local isMouseMove = touchInput == nil and input.UserInputType == Enum.UserInputType.MouseMovement
        local isTouchMove = touchInput ~= nil and input.UserInputType == Enum.UserInputType.Touch and input == touchInput
        if not isMouseMove and not isTouchMove then return end
        local delta = input.Position - dragStart
        gui.Position = UDim2.new(
            startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
        )
    end)

    inputEndedConn = UIS.InputEnded:Connect(function(input)
        local mouseReleased = touchInput == nil and input.UserInputType == Enum.UserInputType.MouseButton1
        local touchReleased = touchInput ~= nil and input == touchInput
        if dragging and (mouseReleased or touchReleased) then
            dragging, touchInput = false, nil
            dragStart, startPosition = nil, nil
        end
    end)

    return function()
        for _, conn in ipairs({inputBeganConn, globalChangedConn, inputEndedConn}) do
            if conn then conn:Disconnect() end
        end
        dragging, touchInput = false, nil
        dragStart, startPosition = nil, nil
    end
end

local miscClockGui, miscClockConn, miscClockDragCleanup
UI_TABS.Misc:Toggle("Часы на экране", false, function(on)
    if miscClockConn then miscClockConn:Disconnect() miscClockConn = nil end
    if miscClockDragCleanup then miscClockDragCleanup() miscClockDragCleanup = nil end
    if miscClockGui then miscClockGui:Destroy() miscClockGui = nil end
    if not on then return end
    miscClockGui = New("TextLabel", {
        Name = "SiriusLoaderClock", BackgroundColor3 = Theme.Top, BackgroundTransparency = 0.15,
        TextColor3 = Theme.Text, Font = Enum.Font.GothamBold, TextSize = 14,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12),
        Size = UDim2.new(0, 180, 0, 32), ZIndex = 60,
        Active = true, Selectable = true,
    }, ScreenGui)
    Round(miscClockGui, 8)
    miscClockDragCleanup = MakeHudDraggable(miscClockGui)
    miscClockConn = RunService.RenderStepped:Connect(function()
        if miscClockGui then
            local t = os.date("*t")
            miscClockGui.Text = string.format("%02d:%02d:%02d", t.hour, t.min, t.sec)
        end
    end)
end)
OnUnload(function()
    if miscClockConn then miscClockConn:Disconnect() end
    if miscClockDragCleanup then miscClockDragCleanup() end
    if miscClockGui then miscClockGui:Destroy() end
end)

local miscCoordsGui, miscCoordsConn, miscCoordsDragCleanup
UI_TABS.Misc:Toggle("Координаты на экране", false, function(on)
    if miscCoordsConn then miscCoordsConn:Disconnect() miscCoordsConn = nil end
    if miscCoordsDragCleanup then miscCoordsDragCleanup() miscCoordsDragCleanup = nil end
    if miscCoordsGui then miscCoordsGui:Destroy() miscCoordsGui = nil end
    if not on then return end
    miscCoordsGui = New("TextLabel", {
        Name = "SiriusLoaderCoordinates", BackgroundColor3 = Theme.Top, BackgroundTransparency = 0.15,
        TextColor3 = Theme.Text, Font = Enum.Font.Gotham, TextSize = 13,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 50),
        Size = UDim2.new(0, 230, 0, 30), ZIndex = 60,
        Active = true, Selectable = true,
    }, ScreenGui)
    Round(miscCoordsGui, 8)
    miscCoordsDragCleanup = MakeHudDraggable(miscCoordsGui)
    miscCoordsConn = RunService.RenderStepped:Connect(function()
        local root = GetRoot()
        if root and miscCoordsGui then
            local p = root.Position
            miscCoordsGui.Text = string.format("X %.1f | Y %.1f | Z %.1f", p.X, p.Y, p.Z)
        end
    end)
end)
OnUnload(function()
    if miscCoordsConn then miscCoordsConn:Disconnect() end
    if miscCoordsDragCleanup then miscCoordsDragCleanup() end
    if miscCoordsGui then miscCoordsGui:Destroy() end
end)

local miscPerfGui, miscPerfConn, miscPerfDragCleanup
local perfValueLabels, perfCardFrames = {}, {}
local function ApplyPerfTheme()
    if not miscPerfGui then return end
    miscPerfGui.BackgroundColor3 = Theme.Top
    miscPerfGui.BackgroundTransparency = isLightTheme and 0.04 or 0.12
    local stroke = miscPerfGui:FindFirstChild("PerfStroke")
    if stroke then stroke.Color = Theme.Accent; stroke.Transparency = isLightTheme and 0.42 or 0.58 end
    local accent = miscPerfGui:FindFirstChild("PerfAccent")
    if accent then accent.BackgroundColor3 = Theme.Accent end
    local title = miscPerfGui:FindFirstChild("PerfTitle")
    if title then title.TextColor3 = Theme.Accent end
    for _, card in ipairs(perfCardFrames) do
        card.BackgroundColor3 = Theme.Element
        card.BackgroundTransparency = isLightTheme and 0.02 or 0.08
        for _, child in ipairs(card:GetChildren()) do
            if child:IsA("TextLabel") then
                child.TextColor3 = child.Name == "PerfValue" and Theme.Text or Theme.SubText
            end
        end
    end
    local status = miscPerfGui:FindFirstChild("PerfStatus")
    if status then status.TextColor3 = Theme.SubText end
end
SiriusThemeHooks.RefreshSystemMonitorTheme = ApplyPerfTheme

UI_TABS.Misc:Label("Watermark отображает FPS, Ping и память процесса Roblox и автоматически следует теме меню.")

UI_TABS.Misc:Toggle("Мониторинг системы / Watermark", false, function(on)
    if miscPerfConn then miscPerfConn:Disconnect() miscPerfConn = nil end
    if miscPerfDragCleanup then miscPerfDragCleanup() miscPerfDragCleanup = nil end
    if miscPerfGui then miscPerfGui:Destroy() miscPerfGui = nil end
    if not on then return end

    perfValueLabels, perfCardFrames = {}, {}
    miscPerfGui = New("Frame", {
        Name = "SiriusLoaderPerformance", BackgroundColor3 = Theme.Top,
        BackgroundTransparency = isLightTheme and 0.04 or 0.12, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 88),
        Size = UDim2.new(0, 252, 0, 92), ZIndex = 60,
        Active = true, Selectable = true,
    }, ScreenGui)
    Round(miscPerfGui, 12)
    New("UIStroke", {Name = "PerfStroke", Color = Theme.Accent, Transparency = 0.58, Thickness = 1}, miscPerfGui)
    New("Frame", {Name = "PerfAccent", BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, -20), Position = UDim2.new(0, 0, 0, 10), ZIndex = 61}, miscPerfGui)
    local title = New("TextLabel", {
        Name = "PerfTitle", BackgroundTransparency = 1, Position = UDim2.new(0, 14, 0, 8),
        Size = UDim2.new(1, -28, 0, 18), Font = Enum.Font.GothamBold,
        Text = "SIRIUS  /  SYSTEM MONITOR", TextColor3 = Theme.Accent,
        TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 62,
    }, miscPerfGui)
    local status = New("TextLabel", {
        Name = "PerfStatus", BackgroundTransparency = 1, Position = UDim2.new(1, -48, 0, 8), Size = UDim2.new(0, 34, 0, 18),
        Font = Enum.Font.GothamBold, Text = "LIVE", TextColor3 = Theme.SubText,
        TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 62,
    }, miscPerfGui)

    local function makePerfCard(key, caption, x, y)
        local card = New("Frame", {
            BackgroundColor3 = Theme.Element, BackgroundTransparency = isLightTheme and 0.02 or 0.08,
            BorderSizePixel = 0, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, 72, 0, 42), ZIndex = 61,
        }, miscPerfGui)
        Round(card, 7)
        table.insert(perfCardFrames, card)
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 4), Size = UDim2.new(1, -16, 0, 11),
            Name = "PerfCaption", Font = Enum.Font.GothamMedium, Text = caption, TextColor3 = Theme.SubText,
            TextSize = 8, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 62,
        }, card)
        perfValueLabels[key] = New("TextLabel", {
            Name = "PerfValue", BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 16), Size = UDim2.new(1, -16, 0, 17),
            Font = Enum.Font.GothamBold, Text = "--", TextColor3 = Theme.Text,
            TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 62,
        }, card)
    end
    makePerfCard("fps", "FPS", 12, 34)
    makePerfCard("ping", "PING", 92, 34)
    makePerfCard("ram", "RAM", 172, 34)

    miscPerfDragCleanup = MakeHudDraggable(miscPerfGui)
    ApplyPerfTheme()

    local frames, elapsed, fps, refresh = 0, 0, 0, 0
    local memoryMb = 0
    miscPerfConn = RunService.RenderStepped:Connect(function(dt)
        frames += 1
        elapsed += dt
        refresh += dt
        if elapsed >= 0.75 then
            fps = math.floor(frames / elapsed + 0.5)
            frames, elapsed = 0, 0
        end
        if refresh < 0.5 then return end
        refresh = 0
        local ping = "--"
        pcall(function()
            ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
        end)
        pcall(function() memoryMb = Stats:GetTotalMemoryUsageMb() end)
        if perfValueLabels.fps then perfValueLabels.fps.Text = tostring(fps) end
        if perfValueLabels.ping then perfValueLabels.ping.Text = ping == "--" and "--" or (tostring(ping) .. " ms") end
        if perfValueLabels.ram then perfValueLabels.ram.Text = string.format("%.0f MB", memoryMb) end
    end)
end)
OnUnload(function()
    if miscPerfConn then miscPerfConn:Disconnect() end
    if miscPerfDragCleanup then miscPerfDragCleanup() end
    if miscPerfGui then miscPerfGui:Destroy() end
end)

UI_TABS.Misc:Toggle("Уведомление при входе игрока", false, function(on)
    if MiscTabJoinConn then MiscTabJoinConn:Disconnect() MiscTabJoinConn = nil end
    if on then
        MiscTabJoinConn = Players.PlayerAdded:Connect(function(p)
            Notify("Новый игрок", p.Name .. " присоединился", 3)
        end)
    end
end)
OnUnload(function() if MiscTabJoinConn then MiscTabJoinConn:Disconnect() end end)

-- Цветовые режимы акцента: однотонный, радужный и пользовательский градиент.
MovementState.AccentState.accentMode = Config.AccentMode or "solid"
local function normalizeAccentRGB(value, fallback)
    if type(value) ~= "table" then value = fallback end
    return {
        math.clamp(math.floor(tonumber(value[1]) or fallback[1]), 0, 255),
        math.clamp(math.floor(tonumber(value[2]) or fallback[2]), 0, 255),
        math.clamp(math.floor(tonumber(value[3]) or fallback[3]), 0, 255),
    }
end
MovementState.AccentState.gradientA = normalizeAccentRGB(Config.GradientA, {0, 0, 0})
MovementState.AccentState.gradientB = normalizeAccentRGB(Config.GradientB, {255, 255, 255})
Config.GradientA, Config.GradientB = MovementState.AccentState.gradientA, MovementState.AccentState.gradientB
MovementState.AccentState.gradientSpeed = math.clamp(tonumber(Config.GradientSpeed) or 0.25, 0.05, 2)
Config.GradientSpeed = MovementState.AccentState.gradientSpeed
MovementState.AccentState.gradientClock = 0
MovementState.AccentState.refreshAccentMode = nil
local function colorFromRGB(t)
    return Color3.fromRGB(
        math.clamp(tonumber(t[1]) or 0, 0, 255),
        math.clamp(tonumber(t[2]) or 0, 0, 255),
        math.clamp(tonumber(t[3]) or 0, 0, 255)
    )
end
MovementState.AccentState.parseHexColor = function(value)
    local hex = tostring(value or ""):gsub("#", ""):gsub("%s", "")
    if #hex ~= 6 or not hex:match("^%x%x%x%x%x%x$") then return nil end
    return Color3.fromRGB(tonumber(hex:sub(1,2),16), tonumber(hex:sub(3,4),16), tonumber(hex:sub(5,6),16))
end
MovementState.AccentState.updateAccentGradients = function(colorA, colorB, remove)
    local alpha = math.clamp(tonumber(Config.GradientOpacity) or 1, 0, 1)
    local transparency = NumberSequence.new(1 - alpha)
    for i = #UILists.AccentObjects, 1, -1 do
        local inst = UILists.AccentObjects[i][1]
        if inst and inst.Parent then
            if inst:IsA("GuiObject") then
                local grad = inst:FindFirstChild("SiriusAccentGradient")
                if remove then
                    if grad then grad:Destroy() end
                else
                    if not grad then
                        grad = Instance.new("UIGradient")
                        grad.Name = "SiriusAccentGradient"
                        grad.Parent = inst
                    end
                    grad.Color = ColorSequence.new(colorA, colorB)
                    grad.Transparency = transparency
                end
            end
        else
            table.remove(UILists.AccentObjects, i)
        end
    end
end
local function applyAccentDirect(color)
    Theme.Accent = color
    if SiriusThemeHooks.RefreshSystemMonitorTheme then
        pcall(SiriusThemeHooks.RefreshSystemMonitorTheme)
    end
    for i = #UILists.AccentObjects, 1, -1 do
        local o = UILists.AccentObjects[i]
        if o[1] and o[1].Parent then o[1][o[2]] = color else table.remove(UILists.AccentObjects, i) end
    end
    for _, tab in pairs(UIState.Tabs) do tab.Page.ScrollBarImageColor3 = color end
    for _, toggle in ipairs(Toggles) do toggle.Render() end
end
UI_TABS.Misc:Label("Инструменты этой вкладки работают локально и не меняют состояние других игроков.")

end)()
-- ==================== PLAYER CORE MODULE ====================
;(function()
UI_TABS.Player:Section("Мой профиль")
UI_TABS.Player:Button("Скопировать ник и Display Name", function()
    CopyValue("Профиль", LocalPlayer.Name .. " / " .. LocalPlayer.DisplayName)
end)
UI_TABS.Player:Button("Скопировать UserId", function()
    CopyValue("UserId", tostring(LocalPlayer.UserId))
end)
UI_TABS.Player:Button("Скопировать ссылку на профиль", function()
    CopyValue("Профиль Roblox", "https://www.roblox.com/users/" .. tostring(LocalPlayer.UserId) .. "/profile")
end)
UI_TABS.Player:Button("Показать характеристики персонажа", function()
    local h, root = GetHum(), GetRoot()
    if not h then Notify("Персонаж", "Персонаж не найден", 3, true) return end
    local pos = root and root.Position or Vector3.zero
    Notify("Мой персонаж", string.format("HP %.0f/%.0f | Скорость %.1f | Прыжок %.1f | Y %.1f",
        h.Health, h.MaxHealth, h.WalkSpeed, h.JumpPower, pos.Y), 5, true)
end)
UI_TABS.Player:Button("Обновить персонажа (Reset)", function()
    local h = GetHum()
    if h then h.Health = 0 else Notify("Reset", "Персонаж не найден", 3, true) end
end)

local respawnCameraAnchor = nil
local respawnCameraConnection = nil
local respawnInProgress = false
local function clearRespawnCameraAnchor()
    if respawnCameraConnection then pcall(function() respawnCameraConnection:Disconnect() end) respawnCameraConnection = nil end
    if respawnCameraAnchor then pcall(function() respawnCameraAnchor:Destroy() end) respawnCameraAnchor = nil end
end
OnUnload(function()
    clearRespawnCameraAnchor()
    respawnInProgress = false
end)

UI_TABS.Player:Button("⚡ Принудительный респавн (мой персонаж)", function()
    if respawnInProgress then Notify("Респавн", "Операция уже выполняется", 2) return end
    respawnInProgress = true
    task.spawn(function()
        local oldCharacter = LocalPlayer.Character
        local oldHumanoid = oldCharacter and oldCharacter:FindFirstChildOfClass("Humanoid")
        local oldRoot = oldCharacter and oldCharacter:FindFirstChild("HumanoidRootPart")
        if not oldCharacter or not oldHumanoid then
            Notify("Респавн", "Свой персонаж не найден", 3, true)
            respawnInProgress = false
            return
        end

        local camera = workspace.CurrentCamera
        local savedCameraCFrame = camera and camera.CFrame
        local savedCameraFocus = camera and camera.Focus
        local savedCameraType = camera and camera.CameraType or Enum.CameraType.Custom
        local oldPosition = oldRoot and oldRoot.Position or oldCharacter:GetPivot().Position
        clearRespawnCameraAnchor()

        -- Невидимая неподвижная точка наблюдения сохраняет ракурс на месте,
        -- где персонаж находился до респавна/локального fallback.
        if camera and savedCameraCFrame then
            local anchor = Instance.new("Part")
            anchor.Name = "SiriusRespawnCameraAnchor"
            anchor.Size = Vector3.new(0.2, 0.2, 0.2)
            anchor.Transparency = 1
            anchor.Anchored = true
            anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = false, false, false
            anchor.CFrame = CFrame.new(oldPosition)
            anchor.Parent = workspace
            respawnCameraAnchor = anchor
            camera.CameraType = Enum.CameraType.Custom
            camera.CameraSubject = anchor
            camera.CFrame = savedCameraCFrame
            camera.Focus = savedCameraFocus or CFrame.new(oldPosition)
        end

        local newCharacter = nil
        local cameraRestoreStarted = false
        local function restoreCameraForCharacter(char)
            if not char or cameraRestoreStarted then return end
            cameraRestoreStarted = true
            task.spawn(function()
                local newHum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 4)
                if not newHum then cameraRestoreStarted = false return end
                local currentCamera = workspace.CurrentCamera
                if currentCamera then
                    if savedCameraCFrame then currentCamera.CFrame = savedCameraCFrame end
                    if savedCameraFocus then currentCamera.Focus = savedCameraFocus end
                    currentCamera.CameraSubject = newHum
                    currentCamera.CameraType = savedCameraType
                end
                clearRespawnCameraAnchor()
            end)
        end
        local charConn = LocalPlayer.CharacterAdded:Connect(function(char)
            if char ~= oldCharacter then
                newCharacter = char
                -- Обрабатываем и поздний серверный респавн, уже после завершения fallback.
                restoreCameraForCharacter(char)
            end
        end)
        respawnCameraConnection = charConn

        local function hasRespawned()
            local current = LocalPlayer.Character
            if current and current ~= oldCharacter then
                newCharacter = current
                return true
            end
            return newCharacter ~= nil
        end
        local function waitForRespawn(seconds)
            local deadline = os.clock() + seconds
            while os.clock() < deadline do
                if hasRespawned() then return true end
                task.wait(0.05)
            end
            return hasRespawned()
        end

        Notify("Респавн", "Пробую штатную перезагрузку персонажа…", 2)
        local loadOk, loadError = pcall(function()
            LocalPlayer:LoadCharacterAsync()
        end)
        if not loadOk then
            -- Старый вызов оставлен только как совместимость с устаревшими клиентами.
            local legacyOk, legacyError = pcall(function() LocalPlayer:LoadCharacter() end)
            if not legacyOk then
                loadError = tostring(loadError) .. " | legacy: " .. tostring(legacyError)
            else
                loadOk = true
            end
        end
        local success = waitForRespawn(1.6)
        local method = success and (loadOk and "LoadCharacterAsync" or "LoadCharacter") or nil

        if not success then
            Notify("Респавн", "Штатный вызов не сработал. Пробую обычный сброс…", 2)
            pcall(function() oldHumanoid.Health = 0 end)
            pcall(function() oldHumanoid:TakeDamage(math.max(oldHumanoid.MaxHealth, 100000)) end)
            pcall(function() oldHumanoid:ChangeState(Enum.HumanoidStateType.Dead) end)
            pcall(function() oldCharacter:BreakJoints() end)
            success = waitForRespawn(1.5)
            if success then method = "Сброс персонажа" end
        end

        if not success then
            Notify("Респавн", "Обычный сброс заблокирован. Удаляю торс своего персонажа…", 2, true)
            local torso = oldCharacter:FindFirstChild("UpperTorso")
                or oldCharacter:FindFirstChild("Torso")
                or oldCharacter:FindFirstChild("LowerTorso")
            if torso then pcall(function() torso:Destroy() end) end
            success = waitForRespawn(0.9)
            if success then method = "Удаление торса" end
        end

        if not success then
            Notify("Респавн", "Последний fallback: перемещение своего персонажа вниз…", 2, true)
            local root = oldCharacter:FindFirstChild("HumanoidRootPart")
            if root then
                pcall(function()
                    root.AssemblyLinearVelocity = Vector3.new(0, -180, 0)
                    root.AssemblyAngularVelocity = Vector3.zero
                    root.CFrame = CFrame.new(oldPosition.X, -5000, oldPosition.Z)
                end)
            else
                pcall(function() oldCharacter:PivotTo(CFrame.new(oldPosition.X, -5000, oldPosition.Z)) end)
            end
            success = waitForRespawn(4)
            if success then method = "Void fallback" end
        end

        if success and newCharacter then
            restoreCameraForCharacter(newCharacter)
            Notify("Респавн", "Новый персонаж создан · " .. tostring(method), 3, true)
        else
            -- Если клиент не получил новый Character, оставляем камеру на прежнем месте
            -- через невидимую точку наблюдения, не привязывая её к падающему телу.
            if camera and respawnCameraAnchor and respawnCameraAnchor.Parent then
                camera.CameraType = Enum.CameraType.Custom
                camera.CameraSubject = respawnCameraAnchor
                if savedCameraCFrame then camera.CFrame = savedCameraCFrame end
            end
            Notify("Респавн", "Локальные fallback выполнены, но сервер не выдал новый персонаж. Может потребоваться штатный Reset/Rejoin.", 5, true)
        end
        respawnInProgress = false
    end)
end)

UI_TABS.Player:Section("Отображение моего персонажа")
local playerNameplateSaved
UI_TABS.Player:Toggle("Скрыть свою табличку имени", false, function(on)
    local h = GetHum()
    if not h then return end
    if on then
        playerNameplateSaved = h.DisplayDistanceType
        h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    elseif playerNameplateSaved then
        h.DisplayDistanceType = playerNameplateSaved
        playerNameplateSaved = nil
    end
end)
OnUnload(function()
    local h = GetHum()
    if h and playerNameplateSaved then h.DisplayDistanceType = playerNameplateSaved end
    playerNameplateSaved = nil
end)

local playerAccessorySaved = {}
local function SetOwnAccessoriesHidden(hidden)
    local char = GetChar()
    if not char then return end
    for _, obj in ipairs(char:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Parent and obj.Parent:IsA("Accessory") then
            if hidden then
                if playerAccessorySaved[obj] == nil then playerAccessorySaved[obj] = obj.LocalTransparencyModifier end
                obj.LocalTransparencyModifier = 1
            elseif playerAccessorySaved[obj] ~= nil then
                obj.LocalTransparencyModifier = playerAccessorySaved[obj]
                playerAccessorySaved[obj] = nil
            end
        end
    end
end
UI_TABS.Player:Toggle("Скрыть свои аксессуары (локально)", false, function(on)
    if on then
        SetOwnAccessoriesHidden(true)
    else
        SetOwnAccessoriesHidden(false)
    end
end)
OnUnload(function() SetOwnAccessoriesHidden(false) table.clear(playerAccessorySaved) end)

local playerFovSaved
UI_TABS.Player:Slider("Поле зрения камеры", 50, 100, 70, function(value)
    local cam = workspace.CurrentCamera
    if cam then
        if not playerFovSaved then playerFovSaved = cam.FieldOfView end
        cam.FieldOfView = value
    end
end)
UI_TABS.Player:Button("Вернуть стандартный FOV", function()
    local cam = workspace.CurrentCamera
    if cam then cam.FieldOfView = 70 end
    playerFovSaved = nil
end)
OnUnload(function()
    local cam = workspace.CurrentCamera
    if cam and playerFovSaved then cam.FieldOfView = playerFovSaved end
    playerFovSaved = nil
end)
UI_TABS.Player:Label("Изменения внешнего вида в этой вкладке видны только на твоём клиенте.")


end)()
-- ==================== MISC EXTRA MODULE: 20 ФУНКЦИЙ ====================
;(function()
UI_TABS.Misc:Section("Диагностика клиента")
local miscStatsGui, miscStatsConn
UI_TABS.Misc:Toggle("FPS на экране", false, function(on)
    if miscStatsConn then miscStatsConn:Disconnect() miscStatsConn = nil end
    if miscStatsGui then miscStatsGui:Destroy() miscStatsGui = nil end
    if not on then return end
    miscStatsGui = New("TextLabel", {
        BackgroundColor3 = Theme.Top, BackgroundTransparency = 0.12, TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold, TextSize = 13, Text = "FPS: --",
        Position = UDim2.new(0, 12, 0, 12), Size = UDim2.new(0, 110, 0, 28), ZIndex = 60,
    }, ScreenGui)
    Round(miscStatsGui, 8)
    local frames, elapsed = 0, 0
    miscStatsConn = RunService.RenderStepped:Connect(function(dt)
        frames, elapsed = frames + 1, elapsed + dt
        if elapsed >= 0.5 then
            miscStatsGui.Text = "FPS: " .. math.floor(frames / elapsed + 0.5)
            frames, elapsed = 0, 0
        end
    end)
end)
OnUnload(function() if miscStatsConn then miscStatsConn:Disconnect() end if miscStatsGui then miscStatsGui:Destroy() end end)

local miscPingGui, miscPingConn
UI_TABS.Misc:Toggle("Ping на экране", false, function(on)
    if miscPingConn then miscPingConn:Disconnect() miscPingConn = nil end
    if miscPingGui then miscPingGui:Destroy() miscPingGui = nil end
    if not on then return end
    miscPingGui = New("TextLabel", {
        BackgroundColor3 = Theme.Top, BackgroundTransparency = 0.12, TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold, TextSize = 13, Text = "Ping: --",
        Position = UDim2.new(0, 12, 0, 44), Size = UDim2.new(0, 125, 0, 28), ZIndex = 60,
    }, ScreenGui)
    Round(miscPingGui, 8)
    local elapsed = 0
    miscPingConn = RunService.Heartbeat:Connect(function(dt)
        elapsed = elapsed + dt
        if elapsed >= 1 then
            local ok, value = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValueString() end)
            if miscPingGui then miscPingGui.Text = "Ping: " .. (ok and tostring(value) or "N/A") end
            elapsed = 0
        end
    end)
end)
OnUnload(function() if miscPingConn then miscPingConn:Disconnect() end if miscPingGui then miscPingGui:Destroy() end end)

UI_TABS.Misc:Button("Скопировать FPS сейчас", function()
    local fps = 0
    pcall(function() fps = math.floor(1 / RunService.RenderStepped:Wait()) end)
    CopyValue("FPS", tostring(fps))
end)
UI_TABS.Misc:Button("Скопировать время сервера", function()
    CopyValue("Время сервера", os.date("!%Y-%m-%d %H:%M:%S UTC"))
end)
UI_TABS.Misc:Button("Скопировать название игры", function()
    CopyValue("Игра", game.Name)
end)
UI_TABS.Misc:Button("Скопировать CreatorId", function()
    CopyValue("CreatorId", tostring(game.CreatorId))
end)
UI_TABS.Misc:Button("Показать режим устройства", function()
    local mobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
    Notify("Устройство", mobile and "Сенсорное управление" or "Клавиатура/мышь или геймпад", 3)
end)
UI_TABS.Misc:Button("Показать доступную память", function()
    local ok, value = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
    Notify("Память клиента", ok and string.format("%.1f MB", value) or "Недоступно", 3)
end)
UI_TABS.Misc:Button("Скопировать версию Place", function()
    CopyValue("PlaceVersion", tostring(game.PlaceVersion))
end)
UI_TABS.Misc:Button("Скопировать MaxPlayers", function()
    CopyValue("MaxPlayers", tostring(Players.MaxPlayers))
end)
UI_TABS.Misc:Button("Скопировать количество объектов в Workspace", function()
    CopyValue("Workspace descendants", tostring(#workspace:GetDescendants()))
end)

UI_TABS.Misc:Section("Быстрые действия")
UI_TABS.Misc:Button("Переключить меню", function()
    SetVisible(not uiVisible)
end)
UI_TABS.Misc:Button("Сбросить FOV камеры", function()
    local cam = workspace.CurrentCamera
    if cam then cam.FieldOfView = 70 end
end)
UI_TABS.Misc:Button("Сбросить локальные эффекты освещения", function()
    for _, obj in ipairs(Lighting:GetChildren()) do
        if obj.Name:match("^SiriusLoader_") then obj:Destroy() end
    end
    Notify("Освещение", "Локальные эффекты SiriusLoader удалены", 3)
end)
UI_TABS.Misc:Toggle("Отключить тени локально", false, function(on)
    if on then
        if _G.SiriusLoaderOldGlobalShadows == nil then _G.SiriusLoaderOldGlobalShadows = Lighting.GlobalShadows end
        Lighting.GlobalShadows = false
    elseif _G.SiriusLoaderOldGlobalShadows ~= nil then
        Lighting.GlobalShadows = _G.SiriusLoaderOldGlobalShadows
        _G.SiriusLoaderOldGlobalShadows = nil
    end
end)
OnUnload(function()
    if _G.SiriusLoaderOldGlobalShadows ~= nil then
        Lighting.GlobalShadows = _G.SiriusLoaderOldGlobalShadows
        _G.SiriusLoaderOldGlobalShadows = nil
    end
end)
UI_TABS.Misc:Toggle("Показывать уведомления о выходе", false, function(on)
    if MiscCountState.leaveConn then MiscCountState.leaveConn:Disconnect() MiscCountState.leaveConn = nil end
    if on then MiscCountState.leaveConn = Players.PlayerRemoving:Connect(function(p)
        Notify("Игрок вышел", p.Name .. " покинул сервер", 3)
    end) end
end)
OnUnload(function() if MiscCountState.leaveConn then MiscCountState.leaveConn:Disconnect() end end)
local function stopPlayerCount()
    for _, connection in ipairs(MiscCountState.connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(MiscCountState.connections)
    if MiscCountState.gui then MiscCountState.gui:Destroy() MiscCountState.gui = nil end
end
UI_TABS.Misc:Toggle("Отображать текущее число игроков", false, function(on)
    stopPlayerCount()
    if not on then return end
    MiscCountState.gui = New("TextLabel", {
        BackgroundColor3 = Theme.Top, BackgroundTransparency = 0.12, TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold, TextSize = 13, Position = UDim2.new(0, 12, 0, 76),
        Size = UDim2.new(0, 145, 0, 28), ZIndex = 60,
    }, ScreenGui)
    Round(MiscCountState.gui, 8)
    local function updateCount()
        if MiscCountState.gui then MiscCountState.gui.Text = "Игроки: " .. #Players:GetPlayers() .. "/" .. Players.MaxPlayers end
    end
    table.insert(MiscCountState.connections, Players.PlayerAdded:Connect(updateCount))
    table.insert(MiscCountState.connections, Players.PlayerRemoving:Connect(updateCount))
    updateCount()
end)
OnUnload(stopPlayerCount)
UI_TABS.Misc:Button("Скопировать имя сервера/Place", function()
    CopyValue("Сервер", game.Name .. " | " .. tostring(game.PlaceId))
end)
UI_TABS.Misc:Button("Показать локальное время", function()
    Notify("Локальное время", os.date("%A, %d %B %Y — %H:%M:%S"), 4, true)
end)
UI_TABS.Misc:Button("Очистить свои временные оверлеи", function()
    for _, obj in ipairs(ScreenGui:GetChildren()) do
        if obj.Name:match("^SiriusLoaderTemp") then obj:Destroy() end
    end
    Notify("Оверлеи", "Временные элементы очищены", 2)
end)


end)()
-- ==================== PLAYER: 15 ДОПОЛНИТЕЛЬНЫХ ФУНКЦИЙ ====================
;(function()
UI_TABS.Player:Section("Диагностика персонажа")
UI_TABS.Player:Button("Скопировать текущие координаты", function()
    local root = GetRoot()
    if root then
        local p = root.Position
        CopyValue("Координаты", string.format("%.2f, %.2f, %.2f", p.X, p.Y, p.Z))
    else
        Notify("Координаты", "Персонаж не найден", 2, true)
    end
end)
UI_TABS.Player:Button("Скопировать здоровье", function()
    local h = GetHum()
    if h then CopyValue("Здоровье", string.format("%.0f / %.0f", h.Health, h.MaxHealth)) end
end)
UI_TABS.Player:Button("Скопировать скорость персонажа", function()
    local h = GetHum()
    if h then CopyValue("WalkSpeed", tostring(h.WalkSpeed)) end
end)
UI_TABS.Player:Button("Скопировать состояние Humanoid", function()
    local h = GetHum()
    if h then CopyValue("Humanoid state", h:GetState().Name) end
end)
UI_TABS.Player:Button("Показать имя рига", function()
    local c = GetChar()
    Notify("Риг", c and c.Name or "Персонаж не найден", 3)
end)
UI_TABS.Player:Button("Показать тип рига", function()
    local h = GetHum()
    Notify("Тип рига", h and h.RigType.Name or "Неизвестно", 3)
end)
UI_TABS.Player:Button("Показать количество аксессуаров", function()
    local c, n = GetChar(), 0
    if c then for _, obj in ipairs(c:GetChildren()) do if obj:IsA("Accessory") then n = n + 1 end end end
    Notify("Аксессуары", tostring(n), 3)
end)
UI_TABS.Player:Button("Показать количество частей персонажа", function()
    local c, n = GetChar(), 0
    if c then for _, obj in ipairs(c:GetDescendants()) do if obj:IsA("BasePart") then n = n + 1 end end end
    Notify("Части персонажа", tostring(n), 3)
end)

UI_TABS.Player:Section("Вид и камера")

-- Local visual overrides remember each object's original values. Multiple toggles
-- can overlap without one toggle accidentally re-enabling effects disabled by another.
local localVisualFlags = {
    hideShadows = false,
    disableParticles = false,
    hideTrails = false,
    invisible = false,
}
local localVisualOriginals = setmetatable({}, {__mode = "k"})
local localVisualCharacter = nil
local localVisualDescendantConn = nil

local function restoreLocalVisualObject(object)
    local saved = localVisualOriginals[object]
    if not saved then return end
    pcall(function()
        if object:IsA("BasePart") then
            if saved.CastShadow ~= nil then object.CastShadow = saved.CastShadow end
            if saved.LocalTransparencyModifier ~= nil then
                object.LocalTransparencyModifier = saved.LocalTransparencyModifier
            end
        elseif saved.Enabled ~= nil and (object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam")) then
            object.Enabled = saved.Enabled
        end
    end)
    localVisualOriginals[object] = nil
end

local function applyLocalVisualObject(object)
    if not object or not object.Parent then return end
    if not (object:IsA("BasePart") or object:IsA("ParticleEmitter")
        or object:IsA("Trail") or object:IsA("Beam")) then return end
    local saved = localVisualOriginals[object]
    if not saved then
        saved = {}
        localVisualOriginals[object] = saved
    end
    pcall(function()
        if object:IsA("BasePart") then
            if saved.CastShadow == nil then saved.CastShadow = object.CastShadow end
            if saved.LocalTransparencyModifier == nil then
                saved.LocalTransparencyModifier = object.LocalTransparencyModifier
            end
            if localVisualFlags.hideShadows then
                object.CastShadow = false
            else
                object.CastShadow = saved.CastShadow
            end
            if localVisualFlags.invisible then
                object.LocalTransparencyModifier = 1
            else
                object.LocalTransparencyModifier = saved.LocalTransparencyModifier
            end
        else
            if saved.Enabled == nil then saved.Enabled = object.Enabled end
            local shouldDisable = localVisualFlags.disableParticles
                or (localVisualFlags.hideTrails and (object:IsA("Trail") or object:IsA("Beam")))
            if shouldDisable then
                object.Enabled = false
            else
                object.Enabled = saved.Enabled
            end
        end
    end)
end

local function applyLocalVisualsToCharacter(character)
    if not character or not character.Parent then return end
    for _, object in ipairs(character:GetDescendants()) do
        applyLocalVisualObject(object)
    end
end

local function bindLocalVisualCharacter(character)
    if localVisualDescendantConn then
        pcall(function() localVisualDescendantConn:Disconnect() end)
        localVisualDescendantConn = nil
    end
    if localVisualCharacter and localVisualCharacter ~= character then
        for _, object in ipairs(localVisualCharacter:GetDescendants()) do
            restoreLocalVisualObject(object)
        end
    end
    localVisualCharacter = character
    if not character then return end
    localVisualDescendantConn = character.DescendantAdded:Connect(applyLocalVisualObject)
    applyLocalVisualsToCharacter(character)
end

local function setLocalVisualFlag(flag, enabled)
    localVisualFlags[flag] = enabled == true
    applyLocalVisualsToCharacter(GetChar())
end

local hideShadowToggle = UI_TABS.Player:Toggle("Скрыть локальную тень персонажа", false, function(on)
    setLocalVisualFlag("hideShadows", on)
end)
local disableParticlesToggle = UI_TABS.Player:Toggle("Отключить локальные частицы персонажа", false, function(on)
    setLocalVisualFlag("disableParticles", on)
end)
local hideTrailsToggle = UI_TABS.Player:Toggle("Скрыть локальные следы/трейлы", false, function(on)
    setLocalVisualFlag("hideTrails", on)
end)
local invisibleToggle = UI_TABS.Player:Toggle("Невидимый (тело, локально)", false, function(on)
    setLocalVisualFlag("invisible", on)
end)

local function clearOwnHighlight(character)
    local target = character or GetChar()
    local existing = target and target:FindFirstChild("SiriusLoaderOwnHighlight")
    if existing then pcall(function() existing:Destroy() end) end
end
local ownHighlightToggle = UI_TABS.Player:Toggle("Локальная подсветка своего персонажа", false, function(on)
    local c = GetChar()
    local existing = c and c:FindFirstChild("SiriusLoaderOwnHighlight")
    if on and c and not existing then
        New("Highlight", {Name = "SiriusLoaderOwnHighlight", FillColor = Theme.Accent,
            OutlineColor = Color3.new(1, 1, 1), FillTransparency = 0.75}, c)
    elseif not on then
        clearOwnHighlight(c)
    end
end)

local cameraLockCharacterConn
local cameraLockOriginalSubject
local cameraLockActive = false
local cameraLockToggle
local function setCameraFollowLock(on)
    if cameraLockCharacterConn then
        pcall(function() cameraLockCharacterConn:Disconnect() end)
        cameraLockCharacterConn = nil
    end
    local camera = workspace.CurrentCamera
    if not on then
        cameraLockActive = false
        if camera then
            local subject = cameraLockOriginalSubject
            if not subject or not subject.Parent then subject = GetHum() end
            if subject then camera.CameraSubject = subject end
        end
        cameraLockOriginalSubject = nil
        return
    end
    if not camera then
        Notify("Камера", "Камера пока недоступна", 3, true)
        if cameraLockToggle then cameraLockToggle:Set(false, true) end
        return
    end
    if not cameraLockActive then cameraLockOriginalSubject = camera.CameraSubject end
    cameraLockActive = true
    local humanoid = GetHum()
    if humanoid then camera.CameraSubject = humanoid end
    cameraLockCharacterConn = LocalPlayer.CharacterAdded:Connect(function(character)
        task.spawn(function()
            local nextHumanoid = character:WaitForChild("Humanoid", 5)
            if nextHumanoid and nextHumanoid:IsA("Humanoid") and cameraLockActive then
                local currentCamera = workspace.CurrentCamera
                if currentCamera then currentCamera.CameraSubject = nextHumanoid end
            end
        end)
    end)
end
cameraLockToggle = UI_TABS.Player:Toggle("Зафиксировать камеру на своём персонаже", false, setCameraFollowLock)

local playerVisualCharacterAdded = LocalPlayer.CharacterAdded:Connect(function(character)
    task.defer(function()
        if character.Parent then bindLocalVisualCharacter(character) end
        if cameraLockActive then
            local humanoid = character:WaitForChild("Humanoid", 5)
            local camera = workspace.CurrentCamera
            if humanoid and camera and cameraLockActive then camera.CameraSubject = humanoid end
        end
    end)
end)
local playerVisualCharacterRemoving = LocalPlayer.CharacterRemoving:Connect(function(character)
    if character == localVisualCharacter then bindLocalVisualCharacter(nil) end
end)
bindLocalVisualCharacter(GetChar())

UI_TABS.Player:Button("Сбросить локальные визуальные изменения персонажа", function()
    localVisualFlags.hideShadows = false
    localVisualFlags.disableParticles = false
    localVisualFlags.hideTrails = false
    localVisualFlags.invisible = false
    if hideShadowToggle then hideShadowToggle:Set(false, true) end
    if disableParticlesToggle then disableParticlesToggle:Set(false, true) end
    if hideTrailsToggle then hideTrailsToggle:Set(false, true) end
    if invisibleToggle then invisibleToggle:Set(false, true) end
    if ownHighlightToggle then ownHighlightToggle:Set(false, true) end
    if cameraLockToggle then cameraLockToggle:Set(false, true) end
    setCameraFollowLock(false)
    applyLocalVisualsToCharacter(GetChar())
    clearOwnHighlight()
    Notify("Персонаж", "Исходные локальные визуальные значения восстановлены", 3)
end)

OnUnload(function()
    localVisualFlags.hideShadows = false
    localVisualFlags.disableParticles = false
    localVisualFlags.hideTrails = false
    localVisualFlags.invisible = false
    if localVisualDescendantConn then pcall(function() localVisualDescendantConn:Disconnect() end) end
    if playerVisualCharacterAdded then pcall(function() playerVisualCharacterAdded:Disconnect() end) end
    if playerVisualCharacterRemoving then pcall(function() playerVisualCharacterRemoving:Disconnect() end) end
    if localVisualCharacter then
        for _, object in ipairs(localVisualCharacter:GetDescendants()) do
            restoreLocalVisualObject(object)
        end
    end
    for object in pairs(localVisualOriginals) do restoreLocalVisualObject(object) end
    clearOwnHighlight()
    if cameraLockActive then setCameraFollowLock(false) end
end)
UI_TABS.Player:Button("Вернуть камеру к персонажу", function()
    local cam, h = workspace.CurrentCamera, GetHum()
    if cam and h then cam.CameraSubject = h end
end)
UI_TABS.Player:Button("Сбросить локальные визуальные изменения персонажа", function()
    local c = GetChar()
    if c then
        for _, obj in ipairs(c:GetDescendants()) do
            if obj:IsA("BasePart") then
                obj.LocalTransparencyModifier = 0
                obj.CastShadow = true
            elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
                obj.Enabled = true
            end
        end
        local h = c:FindFirstChild("SiriusLoaderOwnHighlight")
        if h then h:Destroy() end
    end
    Notify("Персонаж", "Локальные визуальные настройки сброшены", 3)
end)


end)()
-- ==================== PLAYER MODULE: ДОПОЛНИТЕЛЬНЫЕ ФУНКЦИИ ====================
;(function()

UI_TABS.Player:Section("Внешний вид (локально)")

-- Цвет всех частей персонажа
local bodyColorConn
local savedBodyColors = {}
UI_TABS.Player:Toggle("Кастомный цвет тела", false, function(on)
    for part, col in pairs(savedBodyColors) do
        if part and part.Parent then part.Color = col end
    end
    savedBodyColors = {}
    if not on then return end
    local c = GetChar()
    if not c then return end
    local col = Color3.fromHSV(math.random(), 0.8, 0.9)
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
            savedBodyColors[p] = p.Color
            p.Color = col
        end
    end
end)
OnUnload(function()
    for part, col in pairs(savedBodyColors) do
        if part and part.Parent then part.Color = col end
    end
end)
UI_TABS.Player:Button("Случайный цвет тела", function()
    local c = GetChar()
    if not c then return end
    local col = Color3.fromHSV(math.random(), 0.85, 0.9)
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
            if not savedBodyColors[p] then savedBodyColors[p] = p.Color end
            p.Color = col
        end
    end
    Notify("Персонаж", "Цвет тела изменён", 2)
end)

-- Радужное тело: сохраняем исходный цвет каждого BasePart и возвращаем его при выключении.
local rainbowBodyConn
local rainbowBodySaved = {}
local function restoreRainbowBody()
    if rainbowBodyConn then rainbowBodyConn:Disconnect() rainbowBodyConn = nil end
    for part, originalColor in pairs(rainbowBodySaved) do
        if part and part.Parent then pcall(function() part.Color = originalColor end) end
    end
    table.clear(rainbowBodySaved)
end
UI_TABS.Player:Toggle("Радужное тело (анимация)", false, function(on)
    restoreRainbowBody()
    if not on then return end
    local hue = 0
    rainbowBodyConn = RunService.Heartbeat:Connect(function(dt)
        hue = (hue + dt * 0.4) % 1
        local c = GetChar()
        if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
                if rainbowBodySaved[p] == nil then rainbowBodySaved[p] = p.Color end
                p.Color = Color3.fromHSV(hue, 0.9, 0.95)
            end
        end
    end)
end)
OnUnload(restoreRainbowBody)

-- Масштабирование R15: сохраняем исходные значения отдельно для каждого Humanoid.
-- Не сбрасываем всё к 1: у аватара могут быть собственные масштабы до запуска меню.
local charScale, headScale2 = 1, 1
local bodyScaleEnabled, bigHeadEnabled = false, false
local scaleOriginals = setmetatable({}, {__mode = "k"})
local function getScaleValues(h)
    if not h then return nil end
    local depth = h:FindFirstChild("BodyDepthScale")
    local height = h:FindFirstChild("BodyHeightScale")
    local width = h:FindFirstChild("BodyWidthScale")
    local head = h:FindFirstChild("HeadScale")
    if not (depth and height and width and head) then return nil end
    return depth, height, width, head
end
local function getOrCaptureScaleOriginals(h, depth, height, width, head)
    local saved = scaleOriginals[h]
    if not saved then
        saved = {
            depth = depth.Value,
            height = height.Value,
            width = width.Value,
            head = head.Value,
        }
        scaleOriginals[h] = saved
    end
    return saved
end
local function applyCharacterScale(humanoid)
    local h = humanoid or GetHum()
    local depth, height, width, head = getScaleValues(h)
    if not depth then return false end
    local saved = getOrCaptureScaleOriginals(h, depth, height, width, head)
    if bodyScaleEnabled then
        depth.Value, height.Value, width.Value = charScale, charScale, charScale
    else
        depth.Value, height.Value, width.Value = saved.depth, saved.height, saved.width
    end
    head.Value = bigHeadEnabled and headScale2 or saved.head
    return true
end
local function restoreCharacterScale(h)
    local saved = h and scaleOriginals[h]
    if not saved then return end
    local depth, height, width, head = getScaleValues(h)
    if depth then
        pcall(function()
            depth.Value, height.Value, width.Value, head.Value =
                saved.depth, saved.height, saved.width, saved.head
        end)
    end
    scaleOriginals[h] = nil
end
local function restoreAllCharacterScales()
    for humanoid in pairs(scaleOriginals) do restoreCharacterScale(humanoid) end
end
local bodyScaleToggle = UI_TABS.Player:Toggle("Кастомный размер персонажа", false, function(on)
    bodyScaleEnabled = on
    if not applyCharacterScale() and on then
        Notify("Размер персонажа", "Нужен R15-аватар с поддержкой масштабов", 3, true)
    end
end)
UI_TABS.Player:Slider("Размер персонажа", 0.5, 2, 1, function(v)
    charScale = v
    if bodyScaleEnabled then applyCharacterScale() end
end, 2)

local headScaleToggle = UI_TABS.Player:Toggle("Кастомный размер головы", false, function(on)
    bigHeadEnabled = on
    if not applyCharacterScale() and on then
        Notify("Размер головы", "Нужен R15-аватар с поддержкой масштабов", 3, true)
    end
end)
UI_TABS.Player:Slider("Размер головы", 0.5, 3, 1, function(v)
    headScale2 = v
    if bigHeadEnabled then applyCharacterScale() end
end, 2)

local scaleCharacterAdded = LocalPlayer.CharacterAdded:Connect(function(character)
    task.spawn(function()
        local humanoid = character:WaitForChild("Humanoid", 5)
        if humanoid and humanoid:IsA("Humanoid") and (bodyScaleEnabled or bigHeadEnabled) then
            applyCharacterScale(humanoid)
        end
    end)
end)
local scaleCharacterRemoving = LocalPlayer.CharacterRemoving:Connect(function(character)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid then restoreCharacterScale(humanoid) end
end)
OnUnload(function()
    if scaleCharacterAdded then scaleCharacterAdded:Disconnect() end
    if scaleCharacterRemoving then scaleCharacterRemoving:Disconnect() end
    restoreAllCharacterScales()
end)

-- Хитбокс персонажа (HumanoidRootPart)
local hbSaved
UI_TABS.Player:Toggle("Уменьшить свой хитбокс (клиент)", false, function(on)
    local c = GetChar()
    local root = c and c:FindFirstChild("HumanoidRootPart")
    if not root then return end
    if on then
        hbSaved = root.Size
        root.Size = Vector3.new(0.1, 0.1, 0.1)
    elseif hbSaved then
        root.Size = hbSaved
        hbSaved = nil
    end
end)
OnUnload(function()
    if hbSaved then
        local c = GetChar()
        local root = c and c:FindFirstChild("HumanoidRootPart")
        if root then root.Size = hbSaved end
    end
end)

UI_TABS.Player:Section("Анимации")

-- Скорость анимаций
local animSpeedConn, animSpeed = nil, 1
UI_TABS.Player:Toggle("Кастомная скорость анимаций", false, function(on)
    if animSpeedConn then animSpeedConn:Disconnect() animSpeedConn = nil end
    if not on then return end
    animSpeedConn = RunService.Heartbeat:Connect(function()
        local c = GetChar()
        if not c then return end
        local animate = c:FindFirstChild("Animate")
        if animate then
            for _, v in ipairs(animate:GetDescendants()) do
                if v:IsA("Animation") then
                    for _, track in ipairs(c:FindFirstChildOfClass("Humanoid") and c:FindFirstChildOfClass("Humanoid"):GetPlayingAnimationTracks() or {}) do
                        track:AdjustSpeed(animSpeed)
                    end
                    break
                end
            end
            return
        end
        local h = c:FindFirstChildOfClass("Humanoid")
        if h then
            for _, track in ipairs(h:GetPlayingAnimationTracks()) do
                track:AdjustSpeed(animSpeed)
            end
        end
    end)
end)
OnUnload(function() if animSpeedConn then animSpeedConn:Disconnect() end end)
UI_TABS.Player:Slider("Скорость анимаций", 0, 5, 1, function(v) animSpeed = v end, 1)

-- Заморозить анимацию (speed = 0)
UI_TABS.Player:Button("Заморозить анимацию (стоп-кадр)", function()
    local c = GetChar()
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if not h then return end
    for _, track in ipairs(h:GetPlayingAnimationTracks()) do
        track:AdjustSpeed(0)
    end
    Notify("Анимация", "Заморожена", 2)
end)

UI_TABS.Player:Button("Возобновить анимации (x1)", function()
    local c = GetChar()
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if not h then return end
    for _, track in ipairs(h:GetPlayingAnimationTracks()) do
        track:AdjustSpeed(1)
    end
    Notify("Анимация", "Скорость x1", 2)
end)

-- Список играющих анимаций
UI_TABS.Player:Button("Показать играющие анимации", function()
    local c = GetChar()
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if not h then error("персонаж не найден", 0) end
    local tracks = h:GetPlayingAnimationTracks()
    if #tracks == 0 then Notify("Анимации", "Нет активных анимаций", 3) return end
    local lines = {}
    for _, t in ipairs(tracks) do
        table.insert(lines, t.Animation.AnimationId .. " (x" .. string.format("%.1f", t.Speed) .. ")")
    end
    local txt = table.concat(lines, "\n")
    if setclipboard then pcall(setclipboard, txt) end
    Notify("Анимации", #tracks .. " активных (скопировано)", 4, true)
end)

UI_TABS.Player:Section("Управление камерой")

-- Дистанция камеры
UI_TABS.Player:Slider("Дистанция камеры (зум)", 0, 60, 12, function(v)
    LocalPlayer.CameraMaxZoomDistance = v
    LocalPlayer.CameraMinZoomDistance = v
end)

UI_TABS.Player:Button("Сбросить дистанцию камеры", function()
    LocalPlayer.CameraMaxZoomDistance = 400
    LocalPlayer.CameraMinZoomDistance = 0
    Notify("Камера", "Дистанция сброшена", 2)
end)

-- Смещение камеры
local camOffConn, camOffX, camOffY = nil, 0, 0
UI_TABS.Player:Toggle("Смещение камеры (offset)", false, function(on)
    if camOffConn then camOffConn:Disconnect() camOffConn = nil end
    if not on then
        workspace.CurrentCamera.CFrame = workspace.CurrentCamera.CFrame
        return
    end
    camOffConn = RunService.RenderStepped:Connect(function()
        local cam = workspace.CurrentCamera
        cam.CFrame = cam.CFrame * CFrame.new(camOffX, camOffY, 0)
    end)
end)
OnUnload(function() if camOffConn then camOffConn:Disconnect() end end)
UI_TABS.Player:Slider("Смещение X", -5, 5, 0, function(v) camOffX = v end, 1)
UI_TABS.Player:Slider("Смещение Y", -5, 5, 0, function(v) camOffY = v end, 1)

-- Смещение плеча применяем после обновления штатной камеры и от исходной позиции кадра.
local shoulderEnabled, shoulderSide = false, 1.5
UI_TABS.Player:Toggle("Камера через плечо (TPS)", false, function(on)
    shoulderEnabled = on
end)
RunService:BindToRenderStep("SiriusShoulderCamera", Enum.RenderPriority.Camera.Value + 1, function()
    if not shoulderEnabled then return end
    local cam = workspace.CurrentCamera
    if cam then
        local base = cam.CFrame
        cam.CFrame = base + base.RightVector * shoulderSide
    end
end)
OnUnload(function()
    shoulderEnabled = false
    pcall(function() RunService:UnbindFromRenderStep("SiriusShoulderCamera") end)
end)
UI_TABS.Player:Slider("Смещение плеча", -4, 4, 1.5, function(v) shoulderSide = v end, 1)

UI_TABS.Player:Section("Статистика и инфо")

-- Общая дистанция пройденного пути
local distConn, totalDist, lastDistPos = nil, 0, nil
UI_TABS.Player:Toggle("Счётчик пройденного пути", false, function(on)
    if distConn then distConn:Disconnect() distConn = nil end
    totalDist, lastDistPos = 0, nil
    if not on then return end
    distConn = RunService.Heartbeat:Connect(function()
        local r = GetRoot()
        if not r then return end
        if lastDistPos then
            totalDist += (r.Position - lastDistPos).Magnitude
        end
        lastDistPos = r.Position
    end)
end)
UI_TABS.Player:Button("Показать пройденный путь", function()
    Notify("Путь", string.format("%.1f studs (≈ %.1f м)", totalDist, totalDist * 0.28), 4, true)
end)
UI_TABS.Player:Button("Сбросить счётчик пути", function()
    totalDist, lastDistPos = 0, nil
    Notify("Путь", "Счётчик сброшен", 2)
end)
OnUnload(function() if distConn then distConn:Disconnect() end end)

-- Время в сессии
local sessionStart = tick()
UI_TABS.Player:Button("Время в игре (сессия)", function()
    local elapsed = tick() - sessionStart
    local m = math.floor(elapsed / 60)
    local sc = math.floor(elapsed % 60)
    Notify("Сессия", string.format("%d мин %d сек в игре", m, sc), 4, true)
end)

-- Счётчик смертей своего персонажа. Все подключения отключаются при выгрузке.
local deathCount = 0
local deathCountCharacterConn, deathCountHumanoidConn
local function stopDeathCounter()
    if deathCountCharacterConn then pcall(function() deathCountCharacterConn:Disconnect() end) deathCountCharacterConn = nil end
    if deathCountHumanoidConn then pcall(function() deathCountHumanoidConn:Disconnect() end) deathCountHumanoidConn = nil end
end
local function hookOwnDeath(character)
    if deathCountHumanoidConn then pcall(function() deathCountHumanoidConn:Disconnect() end) deathCountHumanoidConn = nil end
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid and character then humanoid = character:WaitForChild("Humanoid", 5) end
    if humanoid and humanoid:IsA("Humanoid") then
        deathCountHumanoidConn = humanoid.Died:Connect(function() deathCount += 1 end)
    end
end
if LocalPlayer.Character then hookOwnDeath(LocalPlayer.Character) end
deathCountCharacterConn = LocalPlayer.CharacterAdded:Connect(hookOwnDeath)
OnUnload(stopDeathCounter)
UI_TABS.Player:Button("Показать счётчик смертей", function()
    Notify("Смерти", "В этой сессии: " .. deathCount, 3, true)
end)
UI_TABS.Player:Button("Сбросить счётчик смертей", function()
    deathCount = 0
    Notify("Смерти", "Сброшен", 2)
end)

-- Счётчик смертей других игроков в текущем сервере (не приписывает их себе как убийства).
local killCount = 0
local killCountConnections = {}
local function disconnectPlayerDeathCounter(player)
    local connections = killCountConnections[player]
    if not connections then return end
    for _, connection in pairs(connections) do
        if connection then pcall(function() connection:Disconnect() end) end
    end
    killCountConnections[player] = nil
end
local function hookKillCount(player)
    if player == LocalPlayer then return end
    disconnectPlayerDeathCounter(player)
    local connections = {}
    killCountConnections[player] = connections
    local function hookCharacter(character)
        if connections.humanoidDied then
            pcall(function() connections.humanoidDied:Disconnect() end)
            connections.humanoidDied = nil
        end
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid and character then humanoid = character:WaitForChild("Humanoid", 5) end
        if humanoid and humanoid:IsA("Humanoid") and killCountConnections[player] == connections then
            connections.humanoidDied = humanoid.Died:Connect(function() killCount += 1 end)
        end
    end
    if player.Character then hookCharacter(player.Character) end
    connections.characterAdded = player.CharacterAdded:Connect(hookCharacter)
end
for _, player in ipairs(Players:GetPlayers()) do hookKillCount(player) end
local killPlayerAddedConn = Players.PlayerAdded:Connect(hookKillCount)
local killPlayerRemovingConn = Players.PlayerRemoving:Connect(disconnectPlayerDeathCounter)
OnUnload(function()
    if killPlayerAddedConn then pcall(function() killPlayerAddedConn:Disconnect() end) end
    if killPlayerRemovingConn then pcall(function() killPlayerRemovingConn:Disconnect() end) end
    for player in pairs(killCountConnections) do disconnectPlayerDeathCounter(player) end
end)
UI_TABS.Player:Button("Показать счётчик смертей игроков", function()
    Notify("Смерти игроков", "Зафиксировано: " .. killCount, 3, true)
end)
UI_TABS.Player:Button("Сбросить счётчик смертей игроков", function()
    killCount = 0
    Notify("Смерти игроков", "Сброшен", 2)
end)

UI_TABS.Player:Section("Быстрые действия")

-- Авто-ресет только если игрок действительно пытался двигаться, но позиция не менялась.
local stuckConn, stuckPos, stuckTimer = nil, nil, 0
UI_TABS.Player:Toggle("Авто-ресет при застревании (5 сек)", false, function(on)
    if stuckConn then stuckConn:Disconnect() stuckConn = nil end
    stuckPos, stuckTimer = nil, 0
    if not on then return end
    stuckConn = RunService.Heartbeat:Connect(function(dt)
        local r, h = GetRoot(), GetHum()
        if not (r and h) or h.Health <= 0 then return end
        local movingInput = h.MoveDirection.Magnitude > 0.12
        local velocity = Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z).Magnitude
        if not movingInput and velocity < 0.8 then
            stuckPos, stuckTimer = r.Position, 0
            return
        end
        local pos = r.Position
        if stuckPos and (pos - stuckPos).Magnitude < 0.12 then
            stuckTimer += dt
            if stuckTimer >= 5 then
                stuckTimer = 0
                stuckPos = pos
                h.Health = 0
                Notify("Авто-ресет", "Движение заблокировано 5 секунд — перезапуск", 2)
            end
        else
            stuckPos, stuckTimer = pos, 0
        end
    end)
end)
OnUnload(function() if stuckConn then stuckConn:Disconnect() end end)

-- Авто-реконнект при падении HP ниже порога
local lowHPConn, lowHPThresh = nil, 20
UI_TABS.Player:Toggle("Авто-ресет при низком HP", false, function(on)
    if lowHPConn then lowHPConn:Disconnect() lowHPConn = nil end
    if not on then return end
    lowHPConn = RunService.Heartbeat:Connect(function()
        local h = GetHum()
        if h and h.Health > 0 and h.Health < lowHPThresh then
            h.Health = 0
            Notify("Авто-ресет", "HP < " .. lowHPThresh .. " — перезапуск", 2)
        end
    end)
end)
OnUnload(function() if lowHPConn then lowHPConn:Disconnect() end end)
UI_TABS.Player:Slider("Порог HP для авто-ресета", 1, 50, 20, function(v) lowHPThresh = v end)

-- Авто-вставать (если лежит/сидит)
local autoStandConn
UI_TABS.Player:Toggle("Авто-вставание (анти-сит)", false, function(on)
    if autoStandConn then autoStandConn:Disconnect() autoStandConn = nil end
    if not on then return end
    autoStandConn = RunService.Heartbeat:Connect(function()
        local h = GetHum()
        if h and h.Sit then h.Sit = false end
    end)
end)
OnUnload(function() if autoStandConn then autoStandConn:Disconnect() end end)

-- Выбросить в случайном направлении
UI_TABS.Player:Button("Выбросить себя в случайном направлении", function()
    local r = GetRoot()
    if not r then return end
    local dir = Vector3.new(math.random()-0.5, math.random()*0.5+0.5, math.random()-0.5).Unit
    r.AssemblyLinearVelocity = dir * 120
    Notify("Бросок", "Улетел!", 1)
end)

-- Телепорт на спавн
UI_TABS.Player:Button("Телепорт на точку спавна", function()
    local r = GetRoot()
    if not r then return end
    local spawns = workspace:FindFirstChildOfClass("SpawnLocation")
    if spawns then
        r.CFrame = spawns.CFrame + Vector3.new(0, 5, 0)
        Notify("TP", "На спавн", 2)
    else
        r.CFrame = CFrame.new(0, 10, 0)
        Notify("TP", "Спавн не найден, TP на 0,0,0", 2)
    end
end)

-- Телепорт в центр карты
UI_TABS.Player:Button("Телепорт в центр карты (0,0,0)", function()
    local r = GetRoot()
    if r then
        r.CFrame = CFrame.new(0, 10, 0)
        Notify("TP", "Центр карты (0, 10, 0)", 2)
    end
end)

UI_TABS.Player:Section("Другие игроки")

-- Показать инфо о всех
UI_TABS.Player:Button("Инфо о всех игроках на сервере", function()
    local lines = {}
    for i, p in ipairs(Players:GetPlayers()) do
        local me = p == LocalPlayer and " (ты)" or ""
        local team = p.Team and " [" .. p.Team.Name .. "]" or ""
        table.insert(lines, i .. ". " .. p.Name .. me .. team)
    end
    local txt = table.concat(lines, "\n")
    if setclipboard then pcall(setclipboard, txt) end
    Notify("Игроки", table.concat(lines, " | "):sub(1, 100), 5, true)
end)

-- Следить за HP всех (уведомление при чьей-то смерти)
local watchAllConn, watchAllHooks = nil, {}
UI_TABS.Player:Toggle("Уведомлять о смерти любого игрока", false, function(on)
    for _, c in ipairs(watchAllHooks) do pcall(function() c:Disconnect() end) end
    watchAllHooks = {}
    watchAllConn = nil
    if not on then return end
    local function hookP(p)
        if p == LocalPlayer then return end
        local function hookChar(char)
            local h = char and char:FindFirstChildOfClass("Humanoid")
            if h then
                local c = h.Died:Connect(function()
                    Notify("Смерть", p.Name .. " умер!", 3)
                end)
                table.insert(watchAllHooks, c)
            end
        end
        if p.Character then hookChar(p.Character) end
        local c = p.CharacterAdded:Connect(hookChar)
        table.insert(watchAllHooks, c)
    end
    for _, p in ipairs(Players:GetPlayers()) do hookP(p) end
    local c = Players.PlayerAdded:Connect(hookP)
    table.insert(watchAllHooks, c)
    watchAllConn = c
end)
OnUnload(function()
    for _, c in ipairs(watchAllHooks) do pcall(function() c:Disconnect() end) end
end)

-- Расстояния до всех игроков
UI_TABS.Player:Button("Показать дистанции до всех", function()
    local r = GetRoot()
    if not r then error("нет персонажа", 0) end
    local lines = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local tr = p.Character:FindFirstChild("HumanoidRootPart")
            if tr then
                local d = math.floor((r.Position - tr.Position).Magnitude)
                table.insert(lines, p.Name .. ": " .. d .. " studs")
            end
        end
    end
    table.sort(lines, function(a, b)
        return tonumber(a:match("%d+")) < tonumber(b:match("%d+"))
    end)
    if #lines == 0 then Notify("Дистанции", "Нет других игроков", 3) return end
    if setclipboard then pcall(setclipboard, table.concat(lines, "\n")) end
    Notify("Ближайший", lines[1] .. " | всего " .. #lines .. " (скопировано)", 5, true)
end)



UI_TABS.Player:Section("FE Эмоции (серверные)")
UI_TABS.Player:Label("Эмоции работают через FE — анимации видят все игроки на сервере.")

-- Список эмоций: {отображаемое имя, rbxassetid или название Roblox-эмоции}
local EMOTES = {
    -- Встроенные Roblox (через /e chat или Animate скрипт)
    {"👋 Wave",          "wave"},
    {"💃 Dance",         "dance"},
    {"💃 Dance 2",       "dance2"},
    {"💃 Dance 3",       "dance3"},
    {"😄 Laugh",         "laugh"},
    {"👍 Cheer",         "cheer"},
    {"👏 Applaud",       "applaud"},
    {"😢 Cry",           "cry"},
    {"💤 Sleep",         "sleep"},
    {"🙏 Salute",        "salute"},
    {"🤷 Shrug",         "shrug"},
    {"🧠 Think",         "think"},
    {"😤 Thumbs Up",     "thumbsup"},
    {"🚶 Walk",          "walk"},
    {"🏃 Run",           "run"},
    {"🪑 Sit",           "sit"},
    -- Анимации по rbxassetid (UGC / классические)
    {"🌀 Spin",          "rbxassetid://5915693785"},
    {"🦅 Flap",          "rbxassetid://6210680463"},
    {"🧨 Explode",       "rbxassetid://3696055862"},
    {"🐦 Bird",          "rbxassetid://5892019966"},
    {"🌊 Surf",          "rbxassetid://5963101394"},
    {"👻 Float",         "rbxassetid://5916678736"},
    {"🤸 Cartwheel",     "rbxassetid://5904521918"},
    {"🔫 Gangnam",       "rbxassetid://182435998"},
    {"🎅 Dab",           "rbxassetid://3360689775"},
    {"🐱 Cat Walk",      "rbxassetid://616010382"},
    {"🌟 Floss",         "rbxassetid://2581202222"},
    {"🤺 Fence",         "rbxassetid://616158929"},
    {"🎺 Robot",         "rbxassetid://616117076"},
    {"🏋 Lift",          "rbxassetid://616163387"},
    {"🎻 Air Guitar",    "rbxassetid://182435003"},
    {"🐢 Turtle",        "rbxassetid://5896292908"},
}

-- Текущий играющий трек и флаг зацикливания
local emotePlaying = nil
local emoteLoop = false
local emoteLoopConn = nil

local function stopCurrentEmote()
    if emoteLoopConn then emoteLoopConn:Disconnect() emoteLoopConn = nil end
    if emotePlaying then
        pcall(function() emotePlaying:Stop(0.2) end)
        emotePlaying = nil
    end
end
OnUnload(stopCurrentEmote)

local function playEmoteById(assetId)
    stopCurrentEmote()
    local c = GetChar()
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if not h then error("персонаж не найден", 0) end

    -- Для FE-репликации нужен Animator, созданный сервером и уже пришедший
    -- в Character. Не создаём локальный Animator: он не реплицируется.
    local animator = h:FindFirstChildOfClass("Animator")
    if not animator then
        animator = h:WaitForChild("Animator", 4)
    end
    if not animator or not animator:IsA("Animator") then
        error("Animator не найден. В этой игре сервер не предоставил Animator, поэтому FE-анимация не сможет реплицироваться.", 0)
    end

    local anim = Instance.new("Animation")
    anim.AnimationId = tostring(assetId)
    local ok, track = pcall(function()
        return animator:LoadAnimation(anim)
    end)
    if not ok or not track then
        anim:Destroy()
        error("Roblox не загрузил анимацию " .. tostring(assetId) .. ". Проверь доступность Asset ID, права и совместимость R6/R15.", 0)
    end

    track.Priority = Enum.AnimationPriority.Action4
    track.Looped = emoteLoop
    local playOk, playError = pcall(function()
        track:Play(0.18, 1, 1)
    end)
    if not playOk then
        pcall(function() track:Destroy() end)
        anim:Destroy()
        error("Не удалось запустить анимацию: " .. tostring(playError), 0)
    end

    emotePlaying = track
    return track
end

local function playEmoteByName(name)
    local c = GetChar()
    if not c then error("нет персонажа", 0) end
    local hum = c:FindFirstChildOfClass("Humanoid")
    if not hum then error("Humanoid не найден", 0) end
    name = tostring(name):lower():gsub("^/e%s+", ""):gsub("^%s+", ""):gsub("%s+$", "")
    local animate = c:FindFirstChild("Animate")
    if animate then
        local playEmote = animate:FindFirstChild("PlayEmote")
        if playEmote and playEmote:IsA("BindableFunction") then
            local ok, result = pcall(function() return playEmote:Invoke(name) end)
            if ok and result ~= false then return true end
        end
    end
    -- Сначала пробуем штатный механизм аватара: он работает только для доступных/экипированных эмоций.
    local ok, result = pcall(function() return hum:PlayEmote(name) end)
    if ok and result ~= false then return true end

    -- Walk/Run берём из текущего Animate-скрипта, чтобы использовать анимации самого аватара.
    if animate and (name == "walk" or name == "run") then
        local folder = animate:FindFirstChild(name)
        local animation = folder and folder:FindFirstChildWhichIsA("Animation", true)
        local animator = hum:FindFirstChildOfClass("Animator")
        if animation and animator then
            stopCurrentEmote()
            local track = animator:LoadAnimation(animation)
            track.Priority = Enum.AnimationPriority.Action
            track:Play(0.15)
            emotePlaying = track
            return true
        end
    elseif name == "sit" then
        stopCurrentEmote()
        hum.Sit = true
        return true
    end
    error("Эмоция '" .. name .. "' недоступна в этой игре/аватаре. Roblox не поддерживает произвольные /e-названия; для неё нужен доступный Asset ID анимации.", 0)
end

-- Кнопка стоп
UI_TABS.Player:Button("⏹ Остановить эмоцию", function()
    stopCurrentEmote()
    -- Восстановить обычные анимации
    local c = GetChar()
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if h then
        for _, track in ipairs(h:GetPlayingAnimationTracks()) do
            track:Stop(0.2)
        end
    end
    Notify("Эмоция", "Остановлено", 1.5)
end, true)

UI_TABS.Player:Toggle("🔁 Зациклить эмоцию", false, function(on)
    emoteLoop = on
    if emotePlaying then
        pcall(function() emotePlaying.Looped = on end)
    end
    if not on and emoteLoopConn then
        emoteLoopConn:Disconnect()
        emoteLoopConn = nil
    end
end)

-- Генерируем кнопки для всех эмоций
for _, e in ipairs(EMOTES) do
    local label, id = e[1], e[2]
    UI_TABS.Player:Button(label, function()
        if id:sub(1, 4) == "rbxa" or id:sub(1, 3) == "rbx" then
            -- Играем через LoadAnimation (FE — трек реплицируется)
            playEmoteById(id)
            Notify("Эмоция", label, 1.5)
        else
            -- Встроенная Roblox-эмоция
            local ok, err = pcall(playEmoteByName, id)
            if not ok then
                -- Запасной вариант: по rbxgameasset для стандартных эмоций
                local fallback = {
                    wave      = "rbxassetid://507770239",
                    dance     = "rbxassetid://507771019",
                    dance2    = "rbxassetid://507776043",
                    dance3    = "rbxassetid://507777268",
                    laugh     = "rbxassetid://507770818",
                    cheer     = "rbxassetid://507770677",
                    applaud   = "rbxassetid://507770880",
                    cry       = "rbxassetid://507770797",
                    sleep     = "rbxassetid://323712841",
                    salute    = "rbxassetid://3360689775",
                    shrug     = "rbxassetid://3360692915",
                    think     = "rbxassetid://616158929",
                    thumbsup  = "rbxassetid://507770677",
                }
                local fbId = fallback[id]
                if fbId then
                    playEmoteById(fbId)
                    Notify("Эмоция", label, 1.5)
                else
                    Notify("Эмоция", label .. " (/e " .. id .. ")", 2)
                end
            else
                Notify("Эмоция", label, 1.5)
            end
        end
    end)
end

-- Для Asset ID и имени эмоции предусмотрены отдельные поля ввода.
UI_TABS.Player:Section("Своя анимация (Asset ID)")
local customEmoteId, customEmoteName = "", ""
UI_TABS.Player:Input("Asset ID анимации", "Например: 507770239", function(t) customEmoteId = (t or ""):match("^%s*(.-)%s*$") end)
UI_TABS.Player:Button("▶ Сыграть свою анимацию", function()
    if customEmoteId == "" then error("введи Asset ID", 0) end
    local id = customEmoteId
    if not id:find("rbxassetid://", 1, true) then id = "rbxassetid://" .. id end
    local ok, result = pcall(playEmoteById, id)
    if not ok then error("Не удалось запустить анимацию: " .. tostring(result), 0) end
    Notify("Анимация", "Запущен Asset ID: " .. customEmoteId, 2)
end)
UI_TABS.Player:Input("Имя эмоции (/e)", "Например: wave или dance", function(t) customEmoteName = (t or ""):match("^%s*(.-)%s*$") end)
UI_TABS.Player:Button("▶ Сыграть по имени (/e ...)", function()
    if customEmoteName == "" then error("введи имя эмоции в отдельное поле", 0) end
    playEmoteByName(customEmoteName)
    Notify("Эмоция", "/e " .. customEmoteName, 2)
end)

-- Скорость своей анимации
local customAnimSpeed = 1
UI_TABS.Player:Slider("Скорость своей анимации", 0.1, 5, 1, function(v)
    customAnimSpeed = v
    if emotePlaying and emotePlaying.IsPlaying then
        emotePlaying:AdjustSpeed(v)
    end
end, 1)


end)()
-- ==================== UTILITY MODULE ====================
;(function()
UI_TABS.Utility:Section("Внешние инструменты")
UI_TABS.Utility:Script("Infinite Yield", "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source")
UI_TABS.Utility:Script("Dex++ Explorer", "https://github.com/AZYsGithub/DexPlusPlus/releases/latest/download/out.lua")

UI_TABS.Utility:Section("Командная консоль Sirius")
UI_TABS.Utility:Label("Нативные команды без loadstring и удалённого кода: help, speed, jump, gravity, fov, tp, pos, sit, stand, reset.")
local siriusCommandText = ""
local siriusCommandDefaultGravity = workspace.Gravity
UI_TABS.Utility:Input("Команда", "help / speed 32 / fov 90", function(value)
    siriusCommandText = tostring(value or "")
end)
UI_TABS.Utility:Button("Выполнить команду", function()
    local arguments = {}
    for token in string.gmatch(siriusCommandText, "%S+") do
        table.insert(arguments, token)
    end
    local command = string.lower(arguments[1] or "")
    local humanoid, root = GetHum(), GetRoot()
    local function readNumber(index, minimum, maximum, label)
        local number = tonumber(arguments[index])
        if not number or number < minimum or number > maximum then
            Notify("Sirius Console", label .. ": допустимо " .. tostring(minimum) .. "–" .. tostring(maximum), 3, true)
            return nil
        end
        return number
    end

    if command == "help" then
        Notify("Sirius Console", "speed 16–200 · jump 0–300 · gravity 0–400 · fov 30–120 · tp x y z · pos · sit · stand · reset", 6)
    elseif command == "speed" then
        local value = readNumber(2, 16, 200, "WalkSpeed")
        if value and humanoid then humanoid.WalkSpeed = value end
    elseif command == "jump" then
        local value = readNumber(2, 0, 300, "Jump")
        if value and humanoid then
            if humanoid.UseJumpPower then humanoid.JumpPower = value else humanoid.JumpHeight = value end
        end
    elseif command == "gravity" then
        local value = readNumber(2, 0, 400, "Gravity")
        if value then workspace.Gravity = value end
    elseif command == "fov" then
        local value = readNumber(2, 30, 120, "FOV")
        local camera = workspace.CurrentCamera
        if value and camera then camera.FieldOfView = value end
    elseif command == "tp" then
        local x, y, z = tonumber(arguments[2]), tonumber(arguments[3]), tonumber(arguments[4])
        if root and x and y and z and math.abs(x) <= 100000 and math.abs(y) <= 100000 and math.abs(z) <= 100000 then
            root.CFrame = CFrame.new(x, y, z)
        else
            Notify("Sirius Console", "Формат: tp X Y Z", 3, true)
        end
    elseif command == "pos" then
        if root then
            local position = root.Position
            Notify("Координаты", string.format("%.1f, %.1f, %.1f", position.X, position.Y, position.Z), 4)
        else
            Notify("Sirius Console", "Персонаж не найден", 3, true)
        end
    elseif command == "sit" then
        if humanoid then humanoid.Sit = true end
    elseif command == "stand" then
        if humanoid then humanoid.Sit = false end
    elseif command == "reset" then
        if humanoid then
            humanoid.WalkSpeed = 16
            if humanoid.UseJumpPower then humanoid.JumpPower = 50 else humanoid.JumpHeight = 7.2 end
        end
        workspace.Gravity = siriusCommandDefaultGravity
        if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = 70 end
        Notify("Sirius Console", "Базовые параметры восстановлены", 2)
    elseif command ~= "" then
        Notify("Sirius Console", "Неизвестная команда. Введи help.", 3, true)
    end
end, true)

UI_TABS.Utility:Section("Sirius Explorer · только просмотр")
UI_TABS.Utility:Label("Встроенный обозреватель объектов: просмотр и поиск по иерархии, без изменения объектов.")
local siriusExplorerOverlay

local function closeSiriusExplorer()
    if siriusExplorerOverlay then
        pcall(function() siriusExplorerOverlay:Destroy() end)
        siriusExplorerOverlay = nil
    end
end

local function openSiriusExplorer()
    closeSiriusExplorer()
    local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or bootViewport
    local panelWidth = math.min(560, math.max(270, viewport.X - 18))
    local panelHeight = math.min(470, math.max(300, viewport.Y - 22))
    siriusExplorerOverlay = New("Frame", {
        Name = "SiriusExplorerOverlay",
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.38,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 950,
    }, ScreenGui)

    local card = New("Frame", {
        Name = "SiriusExplorer",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(panelWidth, panelHeight),
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        ZIndex = 951,
    }, siriusExplorerOverlay)
    Round(card, 12)

    New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, 7),
        Size = UDim2.new(1, -92, 0, 28),
        Font = Enum.Font.GothamBold,
        Text = "SIRIUS EXPLORER",
        TextColor3 = Theme.Text,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 952,
    }, card)

    local closeButton = New("TextButton", {
        BackgroundColor3 = Theme.Element,
        BorderSizePixel = 0,
        Position = UDim2.new(1, -38, 0, 7),
        Size = UDim2.fromOffset(28, 25),
        Text = "×",
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 16,
        ZIndex = 953,
    }, card)
    Round(closeButton, 7)
    closeButton.MouseButton1Click:Connect(closeSiriusExplorer)

    local rootBar = New("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(10, 39),
        Size = UDim2.new(1, -20, 0, 25),
        ZIndex = 952,
    }, card)
    local rootLayout = New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
    }, rootBar)

    local pathStack = {workspace}
    local currentObject = workspace
    local pathLabel = New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, 68),
        Size = UDim2.new(1, -24, 0, 18),
        Font = Enum.Font.Code,
        Text = "Workspace",
        TextColor3 = Theme.SubText,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 952,
    }, card)

    local searchBox = New("TextBox", {
        BackgroundColor3 = Theme.Top,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(10, 89),
        Size = UDim2.new(1, -20, 0, 27),
        Font = Enum.Font.Gotham,
        Text = "",
        PlaceholderText = "Поиск среди текущих дочерних объектов...",
        TextColor3 = Theme.Text,
        PlaceholderColor3 = Theme.SubText,
        TextSize = 9,
        ClearTextOnFocus = false,
        ZIndex = 952,
    }, card)
    Round(searchBox, 6)

    local objectList = New("ScrollingFrame", {
        BackgroundColor3 = Theme.Top,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(10, 122),
        Size = UDim2.new(1, -20, 1, -164),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 4,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 952,
    }, card)
    Round(objectList, 7)
    local objectLayout = New("UIListLayout", {
        SortOrder = Enum.SortOrder.Name,
        Padding = UDim.new(0, 3),
    }, objectList)

    local infoLabel = New("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 12, 1, -35),
        Size = UDim2.new(1, -24, 0, 25),
        Font = Enum.Font.Code,
        Text = "Выбери объект для просмотра или открой его дочерние элементы.",
        TextColor3 = Theme.SubText,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 953,
    }, card)

    local function refreshExplorer()
        if not card.Parent then return end
        for _, child in ipairs(objectList:GetChildren()) do
            if child:IsA("GuiButton") then child:Destroy() end
        end

        local success, children = pcall(function() return currentObject:GetChildren() end)
        if not success or type(children) ~= "table" then children = {} end
        table.sort(children, function(a, b) return a.Name:lower() < b.Name:lower() end)

        local query = string.lower(searchBox.Text or "")
        local shown = 0
        for _, child in ipairs(children) do
            local name = tostring(child.Name)
            if query == "" or string.find(string.lower(name), query, 1, true)
                or string.find(string.lower(child.ClassName), query, 1, true) then
                shown += 1
                if shown > 140 then break end
                local childCount = 0
                pcall(function() childCount = #child:GetChildren() end)
                local row = New("TextButton", {
                    BackgroundColor3 = Theme.Element,
                    BackgroundTransparency = 0.08,
                    BorderSizePixel = 0,
                    Size = UDim2.new(1, -8, 0, 25),
                    Font = Enum.Font.Gotham,
                    Text = (childCount > 0 and "› " or "  ") .. name .. "   ·   " .. child.ClassName .. "   [" .. tostring(childCount) .. "]",
                    TextColor3 = Theme.Text,
                    TextSize = 9,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 953,
                }, objectList)
                Round(row, 5)
                row.MouseButton1Click:Connect(function()
                    if childCount > 0 then
                        table.insert(pathStack, child)
                        currentObject = child
                        refreshExplorer()
                    else
                        local fullName = child.Name
                        pcall(function() fullName = child:GetFullName() end)
                        infoLabel.Text = fullName .. "  ·  " .. child.ClassName
                    end
                end)
            end
        end
        local fullPath = "Instance"
        pcall(function() fullPath = currentObject:GetFullName() end)
        pathLabel.Text = fullPath
        if shown == 0 then
            infoLabel.Text = "Объекты не найдены."
        else
            infoLabel.Text = tostring(shown) .. " объектов · максимум 140 строк отображения"
        end
    end

    local backButton = New("TextButton", {
        BackgroundColor3 = Theme.Element,
        BorderSizePixel = 0,
        Position = UDim2.new(1, -104, 0, 7),
        Size = UDim2.fromOffset(58, 25),
        Text = "Назад",
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamMedium,
        TextSize = 9,
        ZIndex = 953,
    }, card)
    Round(backButton, 7)
    backButton.MouseButton1Click:Connect(function()
        if #pathStack > 1 then
            table.remove(pathStack)
            currentObject = pathStack[#pathStack]
            refreshExplorer()
        end
    end)

    local rootEntries = {
        {Name = "Workspace", Object = workspace},
        {Name = "Players", Object = Players},
        {Name = "Lighting", Object = Lighting},
        {Name = "Replicated", Object = game:GetService("ReplicatedStorage")},
    }
    for index, entry in ipairs(rootEntries) do
        local rootButton = New("TextButton", {
            BackgroundColor3 = Theme.Element,
            BorderSizePixel = 0,
            Size = UDim2.new(0.25, -4, 1, 0),
            LayoutOrder = index,
            Text = entry.Name,
            TextColor3 = Theme.Text,
            Font = Enum.Font.GothamMedium,
            TextSize = 8,
            ZIndex = 953,
        }, rootBar)
        Round(rootButton, 5)
        rootButton.MouseButton1Click:Connect(function()
            currentObject = entry.Object
            pathStack = {entry.Object}
            searchBox.Text = ""
            refreshExplorer()
        end)
    end

    searchBox.FocusLost:Connect(refreshExplorer)
    objectLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        objectList.CanvasSize = UDim2.new(0, 0, 0, objectLayout.AbsoluteContentSize.Y + 8)
    end)
    refreshExplorer()
end

UI_TABS.Utility:Button("Открыть Sirius Explorer", openSiriusExplorer, true)
OnUnload(closeSiriusExplorer)

UI_TABS.Utility:Section("Встроенные аналоги других инструментов")
UI_TABS.Utility:Label("Spectate находится ниже на этой вкладке. Anti-AFK — во вкладке Misc, локальная невидимость — Player, музыка — Extras.")
UI_TABS.Utility:Button("Открыть инструменты движения", function() SelectTab("Movement") end, true)
UI_TABS.Utility:Button("Открыть настройки персонажа", function() SelectTab("Player") end, true)
UI_TABS.Utility:Button("Открыть музыку", function() SelectTab("Extras") end, true)
UI_TABS.Utility:Button("Открыть защиту от простоя", function() SelectTab("Misc") end, true)

UI_TABS.Utility:Section("Собственные скрипты (опционально)")
local customUrl = ""
UI_TABS.Utility:Input("Ссылка (raw)", "https://...", function(t) customUrl = t end)
UI_TABS.Utility:Button("Запустить по ссылке", function()
    if customUrl == "" then error("введи ссылку выше", 0) end
    RunUrl("Свой скрипт", customUrl)
end, true)

UI_TABS.Utility:Section("Встроенное")
UI_TABS.Utility:Button("Скопировать JobId", function()
    if setclipboard then setclipboard(game.JobId) Notify("Скопировано", "JobId в буфере обмена", 2)
    else Notify("Недоступно", "setclipboard не поддерживается", 3, true) end
end)
UI_TABS.Utility:Button("Перезайти на сервер (Rejoin)", function()
    game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
end)
UI_TABS.Utility:Button("Сменить сервер (Server Hop)", function()
    local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
    local fetchOk, source = pcall(FetchSource, url)
    if not fetchOk or type(source) ~= "string" then
        Notify("Server Hop", "Не удалось получить список серверов.", 4, true)
        return
    end
    local decodeOk, data = pcall(function() return HttpService:JSONDecode(source) end)
    if not decodeOk or type(data) ~= "table" or type(data.data) ~= "table" then
        Notify("Server Hop", "Список серверов вернул некорректный ответ.", 4, true)
        return
    end
    for _, server in ipairs(data.data) do
        local playing = tonumber(server.playing) or 0
        local capacity = tonumber(server.maxPlayers) or 0
        if type(server.id) == "string" and server.id ~= game.JobId and playing < capacity then
            local ok, err = pcall(function()
                game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
            end)
            if not ok then Notify("Server Hop", tostring(err):sub(1, 120), 4, true) end
            return
        end
    end
    Notify("Server Hop", "Подходящий сервер не найден", 3, true)
end)

UI_TABS.Utility:Section("Браузер серверов")
local serverBrowserOverlay
local serverBrowserRequestToken = 0
local function closeServerBrowser()
    serverBrowserRequestToken += 1
    if serverBrowserOverlay then
        pcall(function() serverBrowserOverlay:Destroy() end)
        serverBrowserOverlay = nil
    end
end
local function openServerBrowser()
    closeServerBrowser()
    local browserToken = serverBrowserRequestToken
    local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or bootViewport
    local panelWidth = math.min(470, math.max(270, viewport.X - 24))
    local panelHeight = math.min(440, math.max(330, viewport.Y - 32))
    serverBrowserOverlay = New("Frame", {
        Name = "SiriusServerBrowserOverlay",
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.32,
        BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 930,
    }, ScreenGui)
    local card = New("Frame", {
        Name = "SiriusServerBrowser", AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.fromOffset(panelWidth, panelHeight),
        BackgroundColor3 = Theme.Background, BorderSizePixel = 0, ZIndex = 931,
    }, serverBrowserOverlay)
    Round(card, 14)
    New("UIStroke", {Color = Theme.Accent, Thickness = 1.2, Transparency = 0.25}, card)
    local title = New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 8),
        Size = UDim2.new(1, -58, 0, 28), Font = Enum.Font.GothamBold,
        Text = "БРАУЗЕР СЕРВЕРОВ", TextColor3 = Theme.Text, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 932,
    }, card)
    local close = New("TextButton", {
        BackgroundColor3 = Theme.Element, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -9, 0, 8),
        Size = UDim2.fromOffset(28, 26), Text = "×", TextColor3 = Theme.SubText,
        Font = Enum.Font.GothamBold, TextSize = 16, ZIndex = 933,
    }, card)
    Round(close, 7)
    close.MouseButton1Click:Connect(closeServerBrowser)

    local searchBox = New("TextBox", {
        BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 44), Size = UDim2.new(1, -24, 0, 29),
        Font = Enum.Font.Gotham, Text = "", PlaceholderText = "Поиск по JobId...",
        TextColor3 = Theme.Text, PlaceholderColor3 = Theme.SubText,
        TextSize = 10, ClearTextOnFocus = false, ZIndex = 932,
    }, card)
    Round(searchBox, 7)
    local sortMode = "Больше свободных"
    local sortButton = New("TextButton", {
        BackgroundColor3 = Theme.Element, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 80), Size = UDim2.new(0.56, -15, 0, 28),
        Font = Enum.Font.GothamMedium, Text = "Сортировка: " .. sortMode,
        TextColor3 = Theme.SubText, TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd,
        AutoButtonColor = false, ZIndex = 932,
    }, card)
    Round(sortButton, 7)
    local refreshButton = New("TextButton", {
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 80),
        Size = UDim2.new(0.44, -3, 0, 28), Font = Enum.Font.GothamBold,
        Text = "ОБНОВИТЬ", TextColor3 = Color3.new(1, 1, 1),
        TextSize = 9, AutoButtonColor = false, ZIndex = 932,
    }, card)
    Round(refreshButton, 7)
    local status = New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(13, 112),
        Size = UDim2.new(1, -26, 0, 20), Font = Enum.Font.Gotham,
        Text = "Нажми «Обновить», чтобы загрузить список.",
        TextColor3 = Theme.SubText, TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 932,
    }, card)
    local scroll = New("ScrollingFrame", {
        BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.18, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12, 137), Size = UDim2.new(1, -24, 1, -184),
        ScrollBarThickness = 4, ScrollBarImageColor3 = Theme.Accent,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 932,
    }, card)
    Round(scroll, 8)
    local listLayout = New("UIListLayout", {
        Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
    }, scroll)
    New("UIPadding", {PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5)}, scroll)
    local nextButton = New("TextButton", {
        BackgroundColor3 = Theme.Element, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8),
        Size = UDim2.new(1, -24, 0, 32), Font = Enum.Font.GothamBold,
        Text = "СЛЕДУЮЩАЯ СТРАНИЦА", TextColor3 = Theme.SubText,
        TextSize = 9, AutoButtonColor = false, ZIndex = 933, Visible = false,
    }, card)
    Round(nextButton, 7)

    local servers, nextCursor = {}, nil
    local loading = false
    local function serverScore(server)
        local free = (tonumber(server.maxPlayers) or 0) - (tonumber(server.playing) or 0)
        if sortMode == "Больше игроков" then return -(tonumber(server.playing) or 0) end
        if sortMode == "Меньше игроков" then return tonumber(server.playing) or 0 end
        return -free
    end
    local function renderServers()
        for _, child in ipairs(scroll:GetChildren()) do
            if child:IsA("Frame") and child.Name == "ServerBrowserRow"
                or child:IsA("TextButton") or child.Name == "ServerBrowserEmpty" then child:Destroy() end
        end
        local query = string.lower(tostring(searchBox.Text or ""))
        table.sort(servers, function(a, b)
            local favoriteA = Config.FavoriteServers[tostring(a.id)] == true
            local favoriteB = Config.FavoriteServers[tostring(b.id)] == true
            if favoriteA ~= favoriteB then return favoriteA end
            return serverScore(a) < serverScore(b)
        end)
        local shown = 0
        for _, server in ipairs(servers) do
            local id = tostring(server.id or "")
            if id ~= "" and id ~= game.JobId and (query == "" or string.find(string.lower(id), query, 1, true)) then
                shown += 1
                local playing = tonumber(server.playing) or 0
                local maxPlayers = tonumber(server.maxPlayers) or 0
                local row = New("Frame", {
                    Name = "ServerBrowserRow",
                    BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
                    Size = UDim2.new(1, -10, 0, 38), LayoutOrder = shown, ZIndex = 933,
                }, scroll)
                Round(row, 6)
                local serverLabel = New("TextLabel", {
                    BackgroundTransparency = 1, Position = UDim2.new(0, 9, 0, 0),
                    Size = UDim2.new(1, -112, 1, 0), Font = Enum.Font.GothamMedium,
                    Text = string.format("%d / %d игроков  ·  %s", playing, maxPlayers, id:sub(1, 12)),
                    TextColor3 = Theme.Text, TextSize = 9,
                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 934,
                }, row)
                local favorite = Config.FavoriteServers[id] == true
                local favoriteButton = New("TextButton", {
                    BackgroundColor3 = Theme.Element, BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -48, 0.5, 0),
                    Size = UDim2.fromOffset(30, 26),
                    Font = Enum.Font.GothamBold, Text = favorite and "★" or "☆",
                    TextColor3 = Theme.Accent, TextSize = 14, AutoButtonColor = false, ZIndex = 935,
                }, row)
                Round(favoriteButton, 6)
                favoriteButton.MouseButton1Click:Connect(function()
                    if Config.FavoriteServers[id] then
                        Config.FavoriteServers[id] = nil
                        favoriteButton.Text = "☆"
                    else
                        Config.FavoriteServers[id] = true
                        favoriteButton.Text = "★"
                    end
                    SaveConfig()
                    renderServers()
                end)
                local joinButton = New("TextButton", {
                    BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
                    Size = UDim2.fromOffset(36, 26),
                    Font = Enum.Font.GothamBold, Text = "Войти",
                    TextColor3 = Color3.new(1, 1, 1), TextSize = 8, AutoButtonColor = false, ZIndex = 935,
                }, row)
                Round(joinButton, 6)
                joinButton.MouseButton1Click:Connect(function()
                    if loading then return end
                    local recent, seen = {}, {[id] = true}
                    table.insert(recent, id)
                    for _, previousId in ipairs(Config.RecentServers) do
                        if type(previousId) == "string" and previousId ~= id and not seen[previousId] then
                            seen[previousId] = true
                            table.insert(recent, previousId)
                            if #recent >= 10 then break end
                        end
                    end
                    Config.RecentServers = recent
                    SaveConfig()
                    status.Text = "Подключение к серверу..."
                    local ok, err = pcall(function()
                        game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, id, LocalPlayer)
                    end)
                    if not ok then status.Text = "Ошибка подключения: " .. tostring(err):sub(1, 100) end
                end)
            end
        end
        if shown == 0 then
            local empty = New("TextLabel", {
                Name = "ServerBrowserEmpty", BackgroundTransparency = 1,
                Size = UDim2.new(1, -12, 0, 38), Font = Enum.Font.Gotham,
                Text = query == "" and "Серверов пока нет в списке." or "Совпадений не найдено.",
                TextColor3 = Theme.SubText, TextSize = 10, ZIndex = 933,
            }, scroll)
        end
        nextButton.Visible = nextCursor ~= nil and nextCursor ~= ""
    end
    local function loadServers(cursor, append)
        if loading then return end
        loading = true
        status.Text = "Загружаю список серверов..."
        refreshButton.Text = "ЗАГРУЗКА"
        local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
        if type(cursor) == "string" and cursor ~= "" then
            local encoded = cursor:gsub("([^%w%-_%.~])", function(char)
                return string.format("%%%02X", string.byte(char))
            end)
            url = url .. "&cursor=" .. encoded
        end
        local requestToken = serverBrowserRequestToken
        task.spawn(function()
            local fetchOk, source = pcall(FetchSource, url)
            if requestToken ~= serverBrowserRequestToken or not status.Parent then return end
            if not fetchOk then source = nil end
            local ok, data = pcall(function()
                if type(source) ~= "string" or #source < 2 then error("HTTP API недоступен") end
                return HttpService:JSONDecode(source)
            end)
            if requestToken ~= serverBrowserRequestToken or not status.Parent then return end
            if not ok or type(data) ~= "table" or type(data.data) ~= "table" then
                status.Text = "Не удалось получить серверы: " .. tostring(data):sub(1, 110)
                loading = false
                refreshButton.Text = "ОБНОВИТЬ"
                return
            end
            if not append then table.clear(servers) end
            for _, server in ipairs(data.data) do
                if type(server) == "table" and type(server.id) == "string"
                    and server.id ~= game.JobId and (tonumber(server.playing) or 0) < (tonumber(server.maxPlayers) or 0) then
                    table.insert(servers, server)
                end
            end
            nextCursor = type(data.nextPageCursor) == "string" and data.nextPageCursor or nil
            renderServers()
            status.Text = "Загружено серверов: " .. tostring(#servers)
            loading = false
            refreshButton.Text = "ОБНОВИТЬ"
        end)
    end
    refreshButton.MouseButton1Click:Connect(function() loadServers(nil, false) end)
    nextButton.MouseButton1Click:Connect(function()
        if nextCursor then loadServers(nextCursor, true) end
    end)
    sortButton.MouseButton1Click:Connect(function()
        local modes = {"Больше свободных", "Больше игроков", "Меньше игроков"}
        local index = table.find(modes, sortMode) or 1
        sortMode = modes[index % #modes + 1]
        sortButton.Text = "Сортировка: " .. sortMode
        renderServers()
    end)
    searchBox:GetPropertyChangedSignal("Text"):Connect(renderServers)
end
UI_TABS.Utility:Button("Открыть браузер серверов", openServerBrowser, true)
OnUnload(closeServerBrowser)

UI_TABS.Utility:Section("Избранное и недавние серверы")
local selectedRecentServer = Config.RecentServers[1] or ""
local recentServerDropdown = UI_TABS.Utility:Dropdown("Недавний сервер", Config.RecentServers,
    selectedRecentServer, function(value)
        selectedRecentServer = tostring(value or "")
    end)
UI_TABS.Utility:Button("Подключиться к недавнему серверу", function()
    if selectedRecentServer == "" then
        Notify("Недавние серверы", "Список пока пуст.", 3, true)
        return
    end
    if selectedRecentServer == game.JobId then
        Notify("Недавние серверы", "Ты уже находишься на этом сервере.", 3, true)
        return
    end
    local ok, err = pcall(function()
        game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, selectedRecentServer, LocalPlayer)
    end)
    if not ok then Notify("Недавние серверы", tostring(err):sub(1, 120), 4, true) end
end)
UI_TABS.Utility:Button("Копировать список недавних серверов", function()
    local payload = #Config.RecentServers > 0 and table.concat(Config.RecentServers, "\n") or "Список пуст."
    local writer = setclipboard or toclipboard or (ExecutorEnv and ExecutorEnv.setclipboard)
    if type(writer) ~= "function" then error("Буфер обмена недоступен", 0) end
    writer(payload)
    Notify("Недавние серверы", "Список скопирован.", 2)
end, true)
UI_TABS.Utility:Button("Очистить недавние серверы", function()
    table.clear(Config.RecentServers)
    selectedRecentServer = ""
    recentServerDropdown:SetOptions({})
    recentServerDropdown:Set("", true)
    SaveConfig()
    Notify("Недавние серверы", "Список очищен.", 2)
end, true)

UI_TABS.Utility:Section("Камера")
-- Freecam: ПК — ПКМ + WASD/E/Q (Shift быстрее); телефон — джойстик + свайп по экрану + кнопки ▲▼
local fc = {
    conn = nil, touchConn = nil, characterConn = nil,
    speed = 60, gui = nil, up = false, down = false,
    active = false, originalCameraType = nil, originalCameraSubject = nil,
    originalMouseBehavior = nil, rootPart = nil, rootWasAnchored = nil,
}
local freecamToggle
local function StopFreecam()
    if fc.conn then pcall(function() fc.conn:Disconnect() end) fc.conn = nil end
    if fc.touchConn then pcall(function() fc.touchConn:Disconnect() end) fc.touchConn = nil end
    if fc.characterConn then pcall(function() fc.characterConn:Disconnect() end) fc.characterConn = nil end
    if fc.gui then pcall(function() fc.gui:Destroy() end) fc.gui = nil end
    fc.up, fc.down = false, false

    if fc.active then
        local camera = workspace.CurrentCamera
        if camera then
            camera.CameraType = fc.originalCameraType or Enum.CameraType.Custom
            local subject = fc.originalCameraSubject
            if not subject or not subject.Parent then subject = GetHum() end
            if subject then camera.CameraSubject = subject end
        end
        if fc.rootPart and fc.rootPart.Parent and fc.rootWasAnchored ~= nil then
            pcall(function() fc.rootPart.Anchored = fc.rootWasAnchored end)
        end
        if fc.originalMouseBehavior then
            UIS.MouseBehavior = fc.originalMouseBehavior
        else
            UIS.MouseBehavior = Enum.MouseBehavior.Default
        end
    end
    fc.active = false
    fc.originalCameraType, fc.originalCameraSubject = nil, nil
    fc.originalMouseBehavior = nil
    fc.rootPart, fc.rootWasAnchored = nil, nil
end
freecamToggle = UI_TABS.Utility:Toggle("Freecam", false, function(on)
    StopFreecam()
    if not on then return end
    local cam = workspace.CurrentCamera
    if not cam then
        Notify("Freecam", "Камера ещё не создана", 3, true)
        task.defer(function() if freecamToggle then freecamToggle:Set(false, true) end end)
        return
    end
    local pitch, yaw = cam.CFrame:ToEulerAnglesYXZ()
    local pos = cam.CFrame.Position
    local r0 = GetRoot()
    fc.active = true
    fc.originalCameraType = cam.CameraType
    fc.originalCameraSubject = cam.CameraSubject
    fc.originalMouseBehavior = UIS.MouseBehavior
    fc.rootPart = r0
    if r0 then
        fc.rootWasAnchored = r0.Anchored
    else
        fc.rootWasAnchored = nil
    end
    cam.CameraType = Enum.CameraType.Scriptable
    if r0 then r0.Anchored = true end
    fc.characterConn = LocalPlayer.CharacterAdded:Connect(function()
        task.defer(function()
            StopFreecam()
            if freecamToggle then freecamToggle:Set(false, true) end
        end)
    end)

    if isMobile then
        fc.gui = New("Frame", {
            BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
            Size = UDim2.new(0, 56, 0, 120), ZIndex = 45,
        }, ScreenGui)
        local function mk(txt, y, key)
            local b = New("TextButton", {
                BackgroundColor3 = Theme.Top, Text = txt, Font = Enum.Font.GothamBold, TextSize = 20,
                TextColor3 = Theme.Text, Position = UDim2.new(0, 0, 0, y), Size = UDim2.new(1, 0, 0, 56),
                AutoButtonColor = false, ZIndex = 46,
            }, fc.gui)
            Round(b, 10)
            b.InputBegan:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then fc[key] = true end
            end)
            b.InputEnded:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then fc[key] = false end
            end)
        end
        mk("▲", 0, "up")
        mk("▼", 64, "down")
        fc.touchConn = UIS.InputChanged:Connect(function(i, gpe)
            if gpe then return end
            if i.UserInputType == Enum.UserInputType.Touch then
                yaw -= i.Delta.X * 0.006
                pitch = math.clamp(pitch - i.Delta.Y * 0.006, -1.5, 1.5)
            end
        end)
    end

    fc.conn = RunService.RenderStepped:Connect(function(dt)
        if not fc.active then return end
        local activeCamera = workspace.CurrentCamera
        if not activeCamera then return end
        local rot = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
        if isMobile then
            local h = GetHum()
            local md = h and h.MoveDirection or Vector3.zero
            local vy = (fc.up and 1 or 0) - (fc.down and 1 or 0)
            pos += (Vector3.new(md.X, 0, md.Z) + Vector3.new(0, vy, 0)) * fc.speed * dt
        else
            if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
                UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
                local d = UIS:GetMouseDelta()
                yaw -= d.X * 0.004
                pitch = math.clamp(pitch - d.Y * 0.004, -1.5, 1.5)
            else
                UIS.MouseBehavior = Enum.MouseBehavior.Default
            end
            rot = CFrame.fromEulerAnglesYXZ(pitch, yaw, 0)
            local mv = Vector3.zero
            if UIS:IsKeyDown(Enum.KeyCode.W) then mv += Vector3.new(0, 0, -1) end
            if UIS:IsKeyDown(Enum.KeyCode.S) then mv += Vector3.new(0, 0, 1) end
            if UIS:IsKeyDown(Enum.KeyCode.A) then mv += Vector3.new(-1, 0, 0) end
            if UIS:IsKeyDown(Enum.KeyCode.D) then mv += Vector3.new(1, 0, 0) end
            if UIS:IsKeyDown(Enum.KeyCode.E) then mv += Vector3.new(0, 1, 0) end
            if UIS:IsKeyDown(Enum.KeyCode.Q) then mv += Vector3.new(0, -1, 0) end
            local spd = fc.speed * (UIS:IsKeyDown(Enum.KeyCode.LeftShift) and 3 or 1)
            if mv.Magnitude > 0 then pos += rot:VectorToWorldSpace(mv.Unit) * spd * dt end
        end
        if activeCamera.CameraType ~= Enum.CameraType.Scriptable then
            activeCamera.CameraType = Enum.CameraType.Scriptable
        end
        activeCamera.CFrame = CFrame.new(pos) * rot
    end)
end)
OnUnload(StopFreecam)
UI_TABS.Utility:Slider("Скорость Freecam", 10, 300, 60, function(v) fc.speed = v end)

-- Spectate
local specName = ""
UI_TABS.Utility:Input("Ник для наблюдения", "часть ника...", function(t) specName = t end)
local specTg
local spectateTarget, spectateCharacterConn, spectateRemovingConn = nil, nil, nil
local spectateOriginalSubject = nil
local function StopSpectate()
    if spectateCharacterConn then pcall(function() spectateCharacterConn:Disconnect() end) spectateCharacterConn = nil end
    if spectateRemovingConn then pcall(function() spectateRemovingConn:Disconnect() end) spectateRemovingConn = nil end
    spectateTarget = nil
    local camera = workspace.CurrentCamera
    if camera then
        local subject = spectateOriginalSubject
        if not subject or not subject.Parent then subject = GetHum() end
        if subject then camera.CameraSubject = subject end
    end
    spectateOriginalSubject = nil
end
specTg = UI_TABS.Utility:Toggle("Наблюдать за игроком", false, function(on)
    StopSpectate()
    if not on then return end
    local cam = workspace.CurrentCamera
    if not cam then
        Notify("Spectate", "Камера недоступна", 3, true)
        task.defer(function() specTg:Set(false, true) end)
        return
    end
    local q, target = string.lower(tostring(specName or "")):match("^%s*(.-)%s*$"), nil
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and q ~= ""
            and (string.find(string.lower(p.Name), q, 1, true)
                or string.find(string.lower(p.DisplayName), q, 1, true)) then
            target = p
            break
        end
    end
    local hum = target and target.Character and target.Character:FindFirstChildOfClass("Humanoid")
    if not (target and hum) then
        Notify("Spectate", "Игрок или его персонаж не найден", 3, true)
        task.defer(function() specTg:Set(false, true) end)
        return
    end

    spectateOriginalSubject = cam.CameraSubject
    spectateTarget = target
    cam.CameraSubject = hum
    spectateCharacterConn = target.CharacterAdded:Connect(function(character)
        task.spawn(function()
            local newHumanoid = character:WaitForChild("Humanoid", 5)
            if newHumanoid and newHumanoid:IsA("Humanoid") and spectateTarget == target and specTg:Get() then
                local currentCamera = workspace.CurrentCamera
                if currentCamera then currentCamera.CameraSubject = newHumanoid end
            end
        end)
    end)
    spectateRemovingConn = Players.PlayerRemoving:Connect(function(leavingPlayer)
        if leavingPlayer == target then
            StopSpectate()
            if specTg then specTg:Set(false, true) end
        end
    end)
    Notify("Spectate", "Наблюдаю за " .. target.Name, 2)
end)
OnUnload(StopSpectate)

local zoomSaved
UI_TABS.Utility:Toggle("Снять лимит зума камеры", false, function(on)
    if on then
        zoomSaved = {LocalPlayer.CameraMaxZoomDistance, LocalPlayer.CameraMinZoomDistance}
        -- Roblox ограничивает CameraMaxZoomDistance собственным верхним пределом;
        -- значение выше 128 движок всё равно не принимает как бесконечный зум.
        LocalPlayer.CameraMaxZoomDistance = 128
        LocalPlayer.CameraMinZoomDistance = 0
        Notify("Камера", "Установлен максимальный поддерживаемый Roblox зум (128)", 3)
    elseif zoomSaved then
        LocalPlayer.CameraMaxZoomDistance, LocalPlayer.CameraMinZoomDistance = zoomSaved[1], zoomSaved[2]
        zoomSaved = nil
    end
end)
OnUnload(function()
    if zoomSaved then
        LocalPlayer.CameraMaxZoomDistance, LocalPlayer.CameraMinZoomDistance = zoomSaved[1], zoomSaved[2]
        zoomSaved = nil
    end
end)

UI_TABS.Utility:Section("Защита и производительность")
local avConn
UI_TABS.Utility:Toggle("Anti-Void (возврат при падении)", false, function(on)
    if avConn then avConn:Disconnect() avConn = nil end
    if not on then return end
    local limit = workspace.FallenPartsDestroyHeight + 60
    local lastSafe
    avConn = RunService.Heartbeat:Connect(function()
        local h, r = GetHum(), GetRoot()
        if not (h and r) then return end
        if h.FloorMaterial ~= Enum.Material.Air then lastSafe = r.CFrame end
        if lastSafe and r.Position.Y < limit then
            r.AssemblyLinearVelocity = Vector3.zero
            r.CFrame = lastSafe + Vector3.new(0, 5, 0)
            Notify("Anti-Void", "Возврат на безопасную позицию", 2)
        end
    end)
end)
OnUnload(function() if avConn then avConn:Disconnect() end end)

UI_TABS.Utility:Button("FPS Boost · применить выбранный профиль", function()
    if type(FPSSetMaster) == "function" then
        FPSSetMaster(true)
        Notify("FPS Boost", "Выбранные настройки оптимизации применены.", 3)
    else
        Notify("FPS Boost", "Открой Client → FPS Optimizer.", 3, true)
    end
end)
UI_TABS.Utility:Button("Восстановить исходную графику", function()
    if type(FPSSetMaster) == "function" then FPSSetMaster(false) end
    Notify("FPS Boost", "Исходные параметры графики восстановлены.", 3)
end)

end)()
-- ==================== FUN MODULE: SOUNDS & SKY ====================
;(function()
UI_TABS.Fun:Section(Lang.killSound .. " / " .. Lang.deathSound)
local ksActive, dsActive = false, false

local KS_LIST = {
    {name = "FAAAHHH",              id = "92076037937225"},
    {name = "Да всё, завали (S1mple)", id = "80374931064612"},
    {name = "А это что за пасс (S1mple)", id = "97373798529906"},
    {name = "GET OUT",              id = "17573042535"},
    {name = "Godly Respawn",        id = "73292002268424"},
    {name = "HE HE (MJ)",           id = "136156743600871"},
}
local DS_LIST = {
    {name = "FAAAHHH",              id = "92076037937225"},
    {name = "Да всё, завали (S1mple)", id = "80374931064612"},
    {name = "А это что за пасс (S1mple)", id = "97373798529906"},
    {name = "GET OUT",              id = "17573042535"},
    {name = "Godly Respawn",        id = "73292002268424"},
    {name = "HE HE (MJ)",           id = "136156743600871"},
}

local ksIdx, dsIdx = 1, 1
local ksCustomId, dsCustomId = "", ""

local function playSound(assetId)
    local value = tostring(assetId or ""):match("^%s*(.-)%s*$")
    if value == "" then error("ID звука пустой", 0) end
    local soundId = value:match("^rbxassetid://") and value or ("rbxassetid://" .. value)
    local camera = workspace.CurrentCamera
    local parent = camera or game:GetService("SoundService") or workspace
    local sound = New("Sound", {
        Name = "SiriusLoader_OneShotSound",
        SoundId = soundId,
        Volume = 1,
        RollOffMaxDistance = 9999,
        RollOffMinDistance = 9999,
    }, parent)
    local finished = false
    local endedConnection
    local function cleanup()
        if finished then return end
        finished = true
        if endedConnection then pcall(function() endedConnection:Disconnect() end) end
        if sound and sound.Parent then pcall(function() sound:Destroy() end) end
    end
    endedConnection = sound.Ended:Connect(cleanup)
    sound:Play()
    task.delay(15, cleanup)
    return sound
end

local function getCurrentKsId()
    if ksCustomId ~= "" then return ksCustomId end
    return KS_LIST[ksIdx] and KS_LIST[ksIdx].id or ""
end

local function getCurrentDsId()
    if dsCustomId ~= "" then return dsCustomId end
    return DS_LIST[dsIdx] and DS_LIST[dsIdx].id or ""
end

-- Death Sound owns and restores only the default death sounds it actually changes.
local dsCharConn
local dsGeneration = 0
local dsConnections = {}
local dsSavedVolumes = setmetatable({}, {__mode = "k"})

local function restoreDeathSoundVolumes()
    for sound, originalVolume in pairs(dsSavedVolumes) do
        if sound and sound.Parent then
            pcall(function() sound.Volume = originalVolume end)
        end
        dsSavedVolumes[sound] = nil
    end
end

local function muteDefaultDeathSound(character)
    if not character then return nil end
    local root = character:WaitForChild("HumanoidRootPart", 3)
    if not root then return nil end
    local function isDeathSound(sound)
        if not sound or not sound:IsA("Sound") then return false end
        local name = string.lower(sound.Name)
        return name:find("died", 1, true) ~= nil
            or name:find("death", 1, true) ~= nil
            or name:find("uuhhh", 1, true) ~= nil
            or name:find("oof", 1, true) ~= nil
    end
    local function silenceSound(sound)
        if not isDeathSound(sound) then return end
        if dsSavedVolumes[sound] == nil then dsSavedVolumes[sound] = sound.Volume end
        pcall(function()
            sound.Volume = 0
            sound:Stop()
        end)
    end
    for _, sound in ipairs(root:GetChildren()) do silenceSound(sound) end
    return root.ChildAdded:Connect(function(child)
        if isDeathSound(child) then task.defer(silenceSound, child) end
    end)
end

local function cleanupDeathSound()
    dsGeneration += 1
    dsActive = false
    if dsCharConn then
        pcall(function() dsCharConn:Disconnect() end)
        dsCharConn = nil
    end
    for _, connection in ipairs(dsConnections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(dsConnections)
    restoreDeathSoundVolumes()
end
-- All event connections are owned by the feature and are disconnected when it is disabled.
local ksGlobalConns = {}
local ksPlayerRecords = {}
local ksGeneration = 0

local function disconnectRecord(record)
    if not record then return end
    for _, connection in pairs(record) do
        if typeof(connection) == "RBXScriptConnection" then
            pcall(function() connection:Disconnect() end)
        end
    end
    table.clear(record)
end

local function disconnectKsConns()
    ksGeneration += 1
    ksActive = false
    for player, record in pairs(ksPlayerRecords) do
        disconnectRecord(record)
        ksPlayerRecords[player] = nil
    end
    for _, connection in ipairs(ksGlobalConns) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(ksGlobalConns)
end

local function hookKillSoundPlayer(player, generation)
    if player == LocalPlayer or not ksActive or generation ~= ksGeneration then return end
    local previous = ksPlayerRecords[player]
    if previous then disconnectRecord(previous) end
    local record = {}
    ksPlayerRecords[player] = record

    local function hookCharacter(character)
        if record.died then
            pcall(function() record.died:Disconnect() end)
            record.died = nil
        end
        if not character then return end
        task.spawn(function()
            local humanoid = character:WaitForChild("Humanoid", 5)
            if not humanoid or not humanoid:IsA("Humanoid") then return end
            if not ksActive or generation ~= ksGeneration
                or ksPlayerRecords[player] ~= record
                or player.Parent ~= Players or player.Character ~= character then
                return
            end
            record.died = humanoid.Died:Connect(function()
                if not ksActive or generation ~= ksGeneration then return end
                local id = getCurrentKsId()
                if id ~= "" then task.spawn(playSound, id) end
            end)
        end)
    end

    record.characterAdded = player.CharacterAdded:Connect(hookCharacter)
    if player.Character then hookCharacter(player.Character) end
end

local ksSoundToggle
ksSoundToggle = UI_TABS.Fun:Toggle(Lang.killSound, false, function(on)
    disconnectKsConns()
    if not on then
        Notify(Lang.killSound, Lang.soundOff, 1.5)
        return
    end
    ksActive = true
    local generation = ksGeneration
    for _, player in ipairs(Players:GetPlayers()) do
        hookKillSoundPlayer(player, generation)
    end
    table.insert(ksGlobalConns, Players.PlayerAdded:Connect(function(player)
        hookKillSoundPlayer(player, generation)
    end))
    table.insert(ksGlobalConns, Players.PlayerRemoving:Connect(function(player)
        local record = ksPlayerRecords[player]
        if record then disconnectRecord(record) end
        ksPlayerRecords[player] = nil
    end))
    Notify(Lang.killSound, Lang.soundOn, 1.5)
end)
OnUnload(disconnectKsConns)

-- Выбор Kill Sound
local ksBtnRef
ksBtnRef = UI_TABS.Fun:Button(Lang.killSound .. ": " .. KS_LIST[1].name .. " (нажми для смены)", function()
    ksIdx = ksIdx % #KS_LIST + 1
    ksCustomId = ""
    ksBtnRef.Text = Lang.killSound .. ": " .. KS_LIST[ksIdx].name .. " (нажми для смены)"
end, true)

UI_TABS.Fun:Input("Kill Sound — свой Asset ID", "92076037937225", function(t)
    ksCustomId = t
    ksBtnRef.Text = Lang.killSound .. ": Custom (" .. t:sub(1,14) .. ")"
end)

UI_TABS.Fun:Button("▶ Тест Kill Sound", function()
    local id = getCurrentKsId()
    if id == "" then error("выбери звук", 0) end
    playSound(id)
end)

-- ── Death Sound ──────────────────────────────────────────────────────────────
local dsSoundToggle
dsSoundToggle = UI_TABS.Fun:Toggle(Lang.deathSound, false, function(on)
    cleanupDeathSound()
    if not on then
        Notify(Lang.deathSound, Lang.soundOff, 1.5)
        return
    end

    dsActive = true
    local generation = dsGeneration
    local function hookDeath(character)
        if not character then return end
        task.spawn(function()
            local rootConnection = muteDefaultDeathSound(character)
            if rootConnection then
                if dsActive and generation == dsGeneration then
                    table.insert(dsConnections, rootConnection)
                else
                    pcall(function() rootConnection:Disconnect() end)
                end
            end

            local humanoid = character:WaitForChild("Humanoid", 5)
            if not humanoid or not humanoid:IsA("Humanoid") then return end
            if not dsActive or generation ~= dsGeneration or LocalPlayer.Character ~= character then return end

            local diedConnection = humanoid.Died:Connect(function()
                if not dsActive or generation ~= dsGeneration then return end
                local id = getCurrentDsId()
                if id == "" then return end
                task.delay(0.05, function()
                    if dsActive and generation == dsGeneration then playSound(id) end
                end)
            end)
            table.insert(dsConnections, diedConnection)
        end)
    end

    if LocalPlayer.Character then hookDeath(LocalPlayer.Character) end
    dsCharConn = LocalPlayer.CharacterAdded:Connect(hookDeath)
    Notify(Lang.deathSound, Lang.soundOn, 1.5)
end)
OnUnload(cleanupDeathSound)

local dsBtnRef
dsBtnRef = UI_TABS.Fun:Button(Lang.deathSound .. ": " .. DS_LIST[1].name .. " (нажми для смены)", function()
    dsIdx = dsIdx % #DS_LIST + 1
    dsCustomId = ""
    dsBtnRef.Text = Lang.deathSound .. ": " .. DS_LIST[dsIdx].name .. " (нажми для смены)"
end, true)

UI_TABS.Fun:Input("Death Sound — свой Asset ID", "92076037937225", function(t)
    dsCustomId = t
    dsBtnRef.Text = Lang.deathSound .. ": Custom (" .. t:sub(1,14) .. ")"
end)

UI_TABS.Fun:Button("▶ Тест Death Sound", function()
    local id = getCurrentDsId()
    if id == "" then error("выбери звук", 0) end
    playSound(id)
end)

-- ---- SKY ----
UI_TABS.Fun:Section(Lang.skySec)
-- Каждое небо: либо один id (кубический атлас), либо таблица {Bk,Dn,Ft,Lf,Rt,Up}
local SKY_LIST = {
    {name = "Pink Sky",  faces = {Bk="6444884337",Dn="6444884337",Ft="6444884337",Lf="6444884337",Rt="6444884337",Up="6444884337"}},
    {name = "Sunset",    faces = {Bk="159751980", Dn="159751924", Ft="159751991", Lf="159751944", Rt="159752002", Up="159751967"}},
    {name = "Minecraft", faces = {Bk="118561023", Dn="118560688", Ft="118561022", Lf="118561020", Rt="118561021", Up="118560689"}},
    {name = "Old Roblox",faces = {Bk="1012434218",Dn="1012432701",Ft="1012433982",Lf="1012433997",Rt="1012434008",Up="1012432708"}},
    {name = "Space",     faces = {Bk="159749041", Dn="159749025", Ft="159749053", Lf="159749031", Rt="159749059", Up="159749046"}},
    {name = "Bloxburg",  faces = {Bk="244221960", Dn="244221960", Ft="244221960", Lf="244221960", Rt="244221960", Up="244221960"}},
}
local currentSky   = nil
local skyLightConn = nil   -- блокирует серверную пересинхронизацию Lighting

local function removeSkyLock()
    if skyLightConn then skyLightConn:Disconnect() skyLightConn = nil end
end

local originalSky = {}
for _, obj in ipairs(Lighting:GetChildren()) do
    if obj:IsA("Sky") then
        local ok, clone = pcall(function() return obj:Clone() end)
        if ok and clone then table.insert(originalSky, clone) end
    end
end
local function applySky(faces, lockTime)
    removeSkyLock()
    for _, obj in ipairs(Lighting:GetChildren()) do
        if obj:IsA("Sky") then obj:Destroy() end
    end
    if not faces then currentSky = nil return end

    local sky = Instance.new("Sky")
    for face, id in pairs(faces) do
        -- faces = {Bk=id, Dn=id, ...}
        local prop = "Skybox" .. face
        pcall(function() sky[prop] = "rbxassetid://" .. tostring(id) end)
    end
    sky.Parent = Lighting
    currentSky  = sky

    -- Если игра пересинхронизирует Lighting с сервера каждый кадр,
    -- блокируем удаление нашего неба через Changed
    skyLightConn = Lighting.ChildRemoved:Connect(function(child)
        if child == sky then
            task.defer(function()
                if currentSky == sky and not sky.Parent then
                    sky.Parent = Lighting
                end
            end)
        end
    end)

    -- Фиксируем время если передано
    if lockTime ~= nil then
        Lighting.ClockTime = lockTime
        if lockedTime then lockedTime = lockTime end
    end
    return sky
end

-- Однофейсовый хелпер: один id на все 6 граней
local function applySkyFlat(id)
    local faces = {}
    for _, f in ipairs({"Bk","Dn","Ft","Lf","Rt","Up"}) do faces[f] = id end
    applySky(faces)
end

local skyBtnRef
local skyCustomId = ""
local skyIdx = 1
skyBtnRef = UI_TABS.Fun:Button("Небо: " .. SKY_LIST[1].name .. " (нажми для смены)", function()
    skyIdx = skyIdx % #SKY_LIST + 1
    local sk = SKY_LIST[skyIdx]
    skyBtnRef.Text = "Небо: " .. sk.name .. " (нажми для смены)"
    skyCustomId = ""
    applySky(sk.faces)
    Notify(Lang.skySec, sk.name, 2)
end, true)

UI_TABS.Fun:Input(Lang.customSkyId, "6444884337", function(t)
    skyCustomId = t:match("^%s*(.-)%s*$")
    if skyCustomId ~= "" then
        skyBtnRef.Text = "Небо: Custom ID"
    end
end)
UI_TABS.Fun:Button(Lang.applySky, function()
    if skyCustomId ~= "" then
        applySkyFlat(skyCustomId)
        Notify(Lang.skySec, "Custom: " .. skyCustomId:sub(1,14), 2)
    else
        local sk = SKY_LIST[skyIdx]
        applySky(sk.faces)
        Notify(Lang.skySec, sk.name, 2)
    end
end)
UI_TABS.Fun:Button(Lang.resetSky, function()
    removeSkyLock()
    for _, obj in ipairs(Lighting:GetChildren()) do
        if obj:IsA("Sky") then obj:Destroy() end
    end
    currentSky = nil
    for _, savedSky in ipairs(originalSky) do
        local ok, clone = pcall(function() return savedSky:Clone() end)
        if ok and clone then clone.Parent = Lighting end
    end
    Notify(Lang.skySec, "Исходное небо восстановлено", 2)
end)

OnUnload(function()
    ksActive, dsActive = false, false
    disconnectKsConns()
    if dsCharConn then dsCharConn:Disconnect() dsCharConn = nil end
end)

end)()
-- ==================== WORLD MODULE ====================
;(function()
UI_TABS.World:Section("Персонаж")

local arConn
UI_TABS.World:Toggle("Anti-Ragdoll (без падений)", false, function(on)
    if arConn then arConn:Disconnect() arConn = nil end
    local states = {Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll}
    local function setStates(enabled)
        local h = GetHum()
        if h then
            for _, st in ipairs(states) do pcall(function() h:SetStateEnabled(st, enabled) end) end
        end
    end
    if not on then setStates(true) return end
    arConn = RunService.Heartbeat:Connect(function()
        local h = GetHum()
        if not h then return end
        setStates(false)
        local st = h:GetState()
        if st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Ragdoll then
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
    end)
end)
OnUnload(function()
    if arConn then arConn:Disconnect() end
    local h = GetHum()
    if h then
        pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true) end)
        pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true) end)
    end
end)

local hideConn
local function ShowChar()
    if hideConn then hideConn:Disconnect() hideConn = nil end
    local c = GetChar()
    if c then
        for _, d in ipairs(c:GetDescendants()) do
            if d:IsA("BasePart") then d.LocalTransparencyModifier = 0 end
        end
    end
end
UI_TABS.World:Toggle("Скрыть своего персонажа (локально)", false, function(on)
    ShowChar()
    if not on then return end
    hideConn = RunService.Heartbeat:Connect(function()
        local c = GetChar()
        if c then
            for _, d in ipairs(c:GetDescendants()) do
                if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end
            end
        end
    end)
end)
OnUnload(ShowChar)

local ncConn
UI_TABS.World:Toggle("Без коллизий с игроками", false, function(on)
    if ncConn then ncConn:Disconnect() ncConn = nil end
    if not on then return end
    ncConn = RunService.Stepped:Connect(function()
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                for _, d in ipairs(p.Character:GetChildren()) do
                    if d:IsA("BasePart") and d.CanCollide then d.CanCollide = false end
                end
            end
        end
    end)
end)
OnUnload(function() if ncConn then ncConn:Disconnect() end end)

UI_TABS.World:Toggle("Камера от первого лица", false, function(on)
    LocalPlayer.CameraMode = on and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
end)
OnUnload(function() LocalPlayer.CameraMode = Enum.CameraMode.Classic end)

UI_TABS.World:Section("Телепорты")
local checkpoint
local teleportMode = "Мгновенно"
local teleportSpeed = 80
local teleportToken = 0
local teleportMethodBtn
teleportMethodBtn = UI_TABS.World:Button("Способ перемещения: " .. teleportMode .. " (нажми для смены)", function()
    local modes = {"Мгновенно", "Tween", "Lerp"}
    local idx = table.find(modes, teleportMode) or 1
    teleportMode = modes[idx % #modes + 1]
    teleportMethodBtn.Text = "Способ перемещения: " .. teleportMode .. " (нажми для смены)"
end, true)
UI_TABS.World:Slider("Скорость Tween / Lerp (studs/s)", 10, 250, teleportSpeed, function(v)
    teleportSpeed = v
end, 0)
local function MoveToCFrame(targetCFrame)
    local root = GetRoot()
    if not root then error("персонаж не найден", 0) end
    teleportToken += 1
    local token = teleportToken
    if teleportMode == "Мгновенно" then
        root.CFrame = targetCFrame
        return
    end
    local startCFrame = root.CFrame
    local distance = (targetCFrame.Position - startCFrame.Position).Magnitude
    local duration = math.max(distance / math.max(teleportSpeed, 1), 0.05)
    if teleportMode == "Tween" then
        local tween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = targetCFrame})
        tween:Play()
        tween.Completed:Wait()
    else
        local elapsed = 0
        while elapsed < duration and token == teleportToken and root.Parent do
            elapsed += RunService.Heartbeat:Wait()
            root.CFrame = startCFrame:Lerp(targetCFrame, math.clamp(elapsed / duration, 0, 1))
        end
        if token == teleportToken and root.Parent then root.CFrame = targetCFrame end
    end
end
UI_TABS.World:Button("📍 Сохранить позицию", function()
    local r = GetRoot()
    if not r then error("персонаж не найден", 0) end
    checkpoint = r.CFrame
    Notify("Позиция", "Сохранена", 2)
end)
UI_TABS.World:Button("↩ Вернуться на позицию", function()
    local r = GetRoot()
    if not (r and checkpoint) then error("позиция не сохранена", 0) end
    MoveToCFrame(checkpoint)
end)
UI_TABS.World:Button("TP к ближайшему игроку", function()
    local target = nearestEnemy(math.huge, false)
    local tr = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    local r = GetRoot()
    if not (tr and r) then error("игроки не найдены", 0) end
    MoveToCFrame(tr.CFrame * CFrame.new(0, 0, 3))
end)
UI_TABS.World:Button("TP к случайному игроку", function()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then table.insert(list, p) end
    end
    local r = GetRoot()
    if #list == 0 or not r then error("игроки не найдены", 0) end
    MoveToCFrame(list[math.random(#list)].Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3))
end)
local coordText = ""
UI_TABS.World:Input("Координаты", "x, y, z", function(t) coordText = t end)
UI_TABS.World:Button("Телепорт по координатам", function()
    local x, y, z = string.match(coordText, "(-?[%d%.]+)%s*,%s*(-?[%d%.]+)%s*,%s*(-?[%d%.]+)")
    if not x then error("формат: x, y, z", 0) end
    local nx, ny, nz = tonumber(x), tonumber(y), tonumber(z)
    if nx == nil or ny == nil or nz == nil then error("координаты должны быть числами", 0) end
    local r = GetRoot()
    if r then MoveToCFrame(CFrame.new(nx, ny, nz)) end
end)
UI_TABS.World:Button("Показать мои координаты", function()
    local r = GetRoot()
    if not r then error("персонаж не найден", 0) end
    local p = r.Position
    local txt = ("%.0f, %.0f, %.0f"):format(p.X, p.Y, p.Z)
    if setclipboard then pcall(setclipboard, txt) end
    Notify("Координаты", txt, 5, true)
end)

UI_TABS.World:Section("Мир")
local cd = {conn = nil, stack = {}}
local function UndoDelete()
    local item = table.remove(cd.stack)
    if item and item[1] then item[1].Parent = item[2] end
    return item ~= nil
end
UI_TABS.World:Toggle("Click Delete (тап удаляет объект, локально)", false, function(on)
    if cd.conn then cd.conn:Disconnect() cd.conn = nil end
    if not on then return end
    local mouse = LocalPlayer:GetMouse()
    cd.conn = UIS.InputBegan:Connect(function(i, gpe)
        if gpe then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            local t, c = mouse.Target, GetChar()
            if t and not t:IsA("Terrain") and not (c and t:IsDescendantOf(c)) then
                table.insert(cd.stack, {t, t.Parent})
                t.Parent = nil
            end
        end
    end)
end)
UI_TABS.World:Button("↩ Вернуть удалённый объект", function()
    if not UndoDelete() then error("нечего возвращать", 0) end
end)
OnUnload(function()
    if cd.conn then cd.conn:Disconnect() end
    while UndoDelete() do end
end)

local xr = {on = false, saved = {}}
local function XrRestore()
    for part, tr in pairs(xr.saved) do
        if part and part.Parent then part.Transparency = tr end
    end
    xr.saved = {}
end
UI_TABS.World:Toggle("X-Ray (прозрачные стены)", false, function(on)
    xr.on = on
    if not on then XrRestore() return end
    task.spawn(function()
        local n = 0
        for _, o in ipairs(workspace:GetDescendants()) do
            if not xr.on then break end
            if o:IsA("BasePart") and o.Transparency < 0.6 then
                local m = o:FindFirstAncestorOfClass("Model")
                if not (m and m:FindFirstChildOfClass("Humanoid")) then
                    xr.saved[o] = o.Transparency
                    o.Transparency = 0.6
                end
            end
            n += 1
            if n % 400 == 0 then task.wait() end
        end
    end)
end)
OnUnload(function() xr.on = false XrRestore() end)

local fogSaved
UI_TABS.World:Toggle("Убрать туман", false, function(on)
    if on then
        fogSaved = {Lighting.FogEnd, Lighting.FogStart, {}}
        Lighting.FogEnd, Lighting.FogStart = 1e6, 1e6
        for _, a in ipairs(Lighting:GetChildren()) do
            if a:IsA("Atmosphere") then
                fogSaved[3][a] = a.Density
                a.Density = 0
            end
        end
    elseif fogSaved then
        Lighting.FogEnd, Lighting.FogStart = fogSaved[1], fogSaved[2]
        for a, d in pairs(fogSaved[3]) do if a.Parent then a.Density = d end end
        fogSaved = nil
    end
end)

local cyc = {conn = nil, speed = 0.5}
UI_TABS.World:Toggle("Цикл дня и ночи", false, function(on)
    if cyc.conn then cyc.conn:Disconnect() cyc.conn = nil end
    if not on then return end
    cyc.conn = RunService.Heartbeat:Connect(function(dt)
        Lighting.ClockTime = (Lighting.ClockTime + dt * cyc.speed) % 24
        if lockedTime then lockedTime = Lighting.ClockTime end
    end)
end)
OnUnload(function() if cyc.conn then cyc.conn:Disconnect() end end)
UI_TABS.World:Slider("Скорость цикла (часов/сек)", 0.05, 5, 0.5, function(v) cyc.speed = v end, 2)

UI_TABS.World:Section("Соединение")
local rjConn
UI_TABS.World:Toggle("Авто-Rejoin при кике/дисконнекте", false, function(on)
    if rjConn then rjConn:Disconnect() rjConn = nil end
    if not on then return end
    local ok = pcall(function()
        local overlay = CoreGui:WaitForChild("RobloxPromptGui", 3):WaitForChild("promptOverlay", 3)
        rjConn = overlay.ChildAdded:Connect(function(c)
            if c.Name == "ErrorPrompt" then
                task.wait(1)
                game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
            end
        end)
    end)
    if not ok or not rjConn then Notify("Auto-Rejoin", "Нет доступа к CoreGui в этом экзекуторе", 4, true) end
end)
OnUnload(function() if rjConn then rjConn:Disconnect() end end)

UI_TABS.World:Section("Сервер")
UI_TABS.World:Label("PlaceId: " .. tostring(game.PlaceId))
UI_TABS.World:Label("JobId: " .. string.sub(game.JobId, 1, 20) .. "...")
UI_TABS.World:Label("Игроков на старте: " .. #Players:GetPlayers() .. "/" .. Players.MaxPlayers)


UI_TABS.World:Section("Сервер: Remote Spy")
local spyConn, spyLog = nil, {}
UI_TABS.World:Toggle("Remote Spy (лог всех RemoteEvent)", false, function(on)
    if spyConn then spyConn:Disconnect() spyConn = nil end
    spyLog = {}
    if not on then return end
    local hooked = {}
    local function hookRemote(r)
        if hooked[r] then return end
        hooked[r] = true
        pcall(function()
            r.OnClientEvent:Connect(function(...)
                local args = {...}
                local ok, res = pcall(function() return HttpService:JSONEncode(args) end)
                local line = r:GetFullName() .. " \f " .. (ok and res or "?"):sub(1, 80)
                table.insert(spyLog, 1, line)
                if #spyLog > 30 then table.remove(spyLog) end
            end)
        end)
    end
    for _, v in ipairs(game:GetDescendants()) do
        if v:IsA("RemoteEvent") then hookRemote(v) end
    end
    spyConn = game.DescendantAdded:Connect(function(v)
        if v:IsA("RemoteEvent") then hookRemote(v) end
    end)
end)
OnUnload(function() if spyConn then spyConn:Disconnect() end end)
UI_TABS.World:Button("Показать последний Remote", function()
    if #spyLog == 0 then error("лог пустой — включи Remote Spy", 0) end
    Notify("Remote Spy", spyLog[1]:sub(1, 120), 6, true)
end)
UI_TABS.World:Button("Скопировать весь лог", function()
    if not setclipboard then error("setclipboard не поддерживается", 0) end
    setclipboard(table.concat(spyLog, "\n"))
    Notify("Remote Spy", "Скопировано " .. #spyLog .. " записей", 2)
end)

UI_TABS.World:Section("Сервер: поиск Remote")
local remQuery = ""
UI_TABS.World:Input("Поиск Remote по имени", "damage, kill, attack...", function(t) remQuery = t end)
UI_TABS.World:Button("Найти и вызвать FireServer", function()
    if remQuery == "" then error("введи название", 0) end
    local q, found = string.lower(remQuery), {}
    for _, v in ipairs(game:GetDescendants()) do
        if v:IsA("RemoteEvent") and string.find(string.lower(v.Name), q, 1, true) then
            table.insert(found, v)
        end
    end
    if #found == 0 then error("Remote не найден: " .. remQuery, 0) end
    for _, r in ipairs(found) do pcall(function() r:FireServer() end) end
    Notify("Remote", "Найдено и вызвано: " .. #found, 3, true)
end)
UI_TABS.World:Button("Перечислить все Remote в игре", function()
    local list = {}
    for _, v in ipairs(game:GetDescendants()) do
        if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") then
            table.insert(list, v:GetFullName())
        end
    end
    if setclipboard then pcall(setclipboard, table.concat(list, "\n")) end
    Notify("Remotes", "Найдено: " .. #list .. " (скопировано)", 4, true)
end)

UI_TABS.World:Section("Сервер: смена времени")
local function tryServerTime(t)
    local found = false
    for _, v in ipairs(game:GetDescendants()) do
        if v:IsA("RemoteEvent") then
            local n = string.lower(v.Name)
            if n:find("time") or n:find("day") or n:find("night") or n:find("light") or n:find("clock") then
                pcall(function() v:FireServer(t) end)
                pcall(function() v:FireServer("SetTime", t) end)
                pcall(function() v:FireServer({time = t}) end)
                found = true
            end
        end
    end
    return found
end
UI_TABS.World:Button("☀ День (сервер + локально)", function()
    local ok = tryServerTime(14)
    Lighting.ClockTime = 14
    Notify("День", ok and "RemoteEvent найдены, отправлено" or "Только локально", 2)
end)
UI_TABS.World:Button("🌙 Ночь (сервер + локально)", function()
    local ok = tryServerTime(0)
    Lighting.ClockTime = 0
    Notify("Ночь", ok and "RemoteEvent найдены, отправлено" or "Только локально", 2)
end)

UI_TABS.World:Section("Визуал: следы и ауры")
local trailConn, trailFolder
local function StopTrail()
    if trailConn then trailConn:Disconnect() trailConn = nil end
    if trailFolder then trailFolder:Destroy() trailFolder = nil end
end
UI_TABS.World:Toggle("Цветной след за персонажем", false, function(on)
    StopTrail()
    if not on then return end
    trailFolder = New("Folder", {Name = "HubTrail"}, workspace)
    local hue = 0
    trailConn = RunService.Heartbeat:Connect(function()
        local r = GetRoot()
        if not r then return end
        hue = (hue + 0.02) % 1
        local part = New("Part", {
            Size = Vector3.new(0.5, 0.5, 0.5), Anchored = true, CanCollide = false,
            CanTouch = false, CanQuery = false, CastShadow = false,
            Material = Enum.Material.Neon, Color = Color3.fromHSV(hue, 1, 1), Transparency = 0.2,
        }, trailFolder)
        part.CFrame = r.CFrame
        task.spawn(function()
            for i = 1, 12 do
                if not part.Parent then break end
                part.Transparency = 0.2 + (i / 12) * 0.8
                part.Size = part.Size * 0.83
                task.wait(0.04)
            end
            part:Destroy()
        end)
    end)
end)
OnUnload(StopTrail)

local auraConn
UI_TABS.World:Toggle("Аура-кольцо вокруг персонажа", false, function(on)
    if auraConn then auraConn:Disconnect() auraConn = nil end
    local old = workspace:FindFirstChild("HubAura")
    if old then old:Destroy() end
    if not on then return end
    local folder = New("Folder", {Name = "HubAura"}, workspace)
    local N, parts = 16, {}
    for i = 1, N do
        local part = New("Part", {
            Size = Vector3.new(0.5, 0.5, 0.5), Anchored = true, CanCollide = false,
            CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon,
            Color = Color3.fromHSV((i - 1) / N, 1, 1), Transparency = 0.1,
        }, folder)
        table.insert(parts, part)
    end
    local t = 0
    auraConn = RunService.Heartbeat:Connect(function(dt)
        local r = GetRoot()
        if not r then return end
        t += dt * 2
        for i, part in ipairs(parts) do
            local angle = (i / N) * math.pi * 2 + t
            local rad = 3 + math.sin(t * 1.5 + i) * 0.5
            part.CFrame = CFrame.new(
                r.Position.X + math.cos(angle) * rad,
                r.Position.Y + 1 + math.sin(t + i * 0.4) * 0.5,
                r.Position.Z + math.sin(angle) * rad
            )
            part.Color = Color3.fromHSV(((i - 1) / N + t * 0.05) % 1, 1, 1)
        end
    end)
    OnUnload(function()
        if auraConn then auraConn:Disconnect() end
        if folder and folder.Parent then folder:Destroy() end
    end)
end)

local peConn
UI_TABS.World:Toggle("Взрывные частицы вокруг", false, function(on)
    if peConn then peConn:Disconnect() peConn = nil end
    if not on then return end
    peConn = RunService.Heartbeat:Connect(function()
        local r = GetRoot()
        if not r or math.random() > 0.3 then return end
        local part = New("Part", {
            Size = Vector3.new(0.18, 0.18, 0.18), Anchored = true, CanCollide = false,
            CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon,
            Color = Color3.fromHSV(math.random(), 1, 1), Transparency = 0,
        }, workspace)
        part.CFrame = r.CFrame * CFrame.new(math.random(-3, 3), math.random(0, 4), math.random(-3, 3))
        local goal = part.Position + Vector3.new(math.random(-4, 4), math.random(2, 6), math.random(-4, 4))
        task.spawn(function()
            for i = 1, 10 do
                if not part.Parent then break end
                part.CFrame = CFrame.new(part.Position:Lerp(goal, 0.2))
                part.Transparency = i / 10
                task.wait(0.03)
            end
            part:Destroy()
        end)
    end)
end)
OnUnload(function() if peConn then peConn:Disconnect() end end)

UI_TABS.World:Section("Визуал: молнии")
local thunderConn
UI_TABS.World:Toggle("Молнии на небе", false, function(on)
    if thunderConn then thunderConn:Disconnect() thunderConn = nil end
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
    if fpsOptions[key] == nil then fpsOptions[key] = defaultValue end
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
    return (HasValidMenuToggleKey() and tostring(Config.ToggleKey) or "не назначена")
end
if not isMobile then
    keyBtn = UI_TABS.Settings:Button("Клавиша меню: " .. MenuKeyDisplay() .. " (нажми, чтобы сменить)", function()
        if Listening then return end
        keyBtn.Text = "Нажми клавишу (Esc/Backspace — очистить)..."
        local started = BeginBindCapture(function(keyName)
            Config.ToggleKey = keyName or ""
            keyBtn.Text = "Клавиша меню: " .. MenuKeyDisplay() .. " (нажми, чтобы сменить)"
            SaveConfig()
        end, function()
            keyBtn.Text = "Клавиша меню: " .. MenuKeyDisplay() .. " (нажми, чтобы сменить)"
            Notify("Клавиша меню", "Время ожидания истекло. Настрой клавишу ещё раз.", 3)
        end)
        if not started then keyBtn.Text = "Клавиша меню: " .. MenuKeyDisplay() .. " (нажми, чтобы сменить)" end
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
    keyBtn.Text = "Клавиша меню: RightShift (нажми, чтобы сменить)"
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
    local targetHighlight = New("Frame", {
        Name = "TutorialTargetHighlight",
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.68,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 906,
    }, overlay)
    Round(targetHighlight, 9)
    local targetStroke = New("UIStroke", {
        Color = Theme.Accent,
        Transparency = 0.04,
        Thickness = 3,
    }, targetHighlight)

    local targetLine = New("Frame", {
        Name = "TutorialPointerLine",
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(0, 3),
        Visible = false,
        ZIndex = 907,
    }, overlay)
    Round(targetLine, 2)

    local targetDot = New("Frame", {
        Name = "TutorialPointerDot",
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Size = UDim2.fromOffset(9, 9),
        Visible = false,
        ZIndex = 908,
    }, overlay)
    Round(targetDot, 99)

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
        targetUpdateToken += 1
        targetHighlight.Visible = false
        targetLine.Visible = false
        targetDot.Visible = false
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
            targetLine.Visible = false
            targetDot.Visible = false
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

            -- Находим ближайшие края карточки и подсвеченного элемента.
            local cardCenter = cardPos + cardSize * 0.5
            local targetCenter = targetPos + targetSize * 0.5
            local dx, dy = targetCenter.X - cardCenter.X, targetCenter.Y - cardCenter.Y
            local absX, absY = math.max(math.abs(dx), 0.001), math.max(math.abs(dy), 0.001)
            local cardScale = math.min((cardSize.X * 0.5) / absX, (cardSize.Y * 0.5) / absY)
            local targetScale = math.min((targetSize.X * 0.5 + pad) / absX, (targetSize.Y * 0.5 + pad) / absY)
            local startPoint = cardCenter + Vector2.new(dx, dy) * cardScale
            local endPoint = targetCenter - Vector2.new(dx, dy) * targetScale
            local lineStart = Vector2.new(startPoint.X - overlayPos.X, startPoint.Y - overlayPos.Y)
            local lineEnd = Vector2.new(endPoint.X - overlayPos.X, endPoint.Y - overlayPos.Y)
            local delta = lineEnd - lineStart
            local lineLength = delta.Magnitude
            local lineMiddle = (lineStart + lineEnd) * 0.5
            targetLine.Position = UDim2.fromOffset(lineMiddle.X, lineMiddle.Y)
            targetLine.Size = UDim2.fromOffset(lineLength, 3)
            targetLine.Rotation = math.deg(math.atan2(delta.Y, delta.X))
            targetLine.Visible = lineLength > 8
            targetDot.Position = UDim2.fromOffset(lineEnd.X - 4.5, lineEnd.Y - 4.5)
            targetDot.Visible = true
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
    Tween(dimTop, 0.26, {BackgroundTransparency = 0.34}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    Tween(dimBottom, 0.26, {BackgroundTransparency = 0.34}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    Tween(dimLeft, 0.26, {BackgroundTransparency = 0.34}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    Tween(dimRight, 0.26, {BackgroundTransparency = 0.34}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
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
