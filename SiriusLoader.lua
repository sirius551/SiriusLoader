-- SiriusLoader bootstrap · загрузка SiriusX и независимая диагностика.
local env = _G
if type(getgenv) == "function" then
    local ok, result = pcall(getgenv)
    if ok and type(result) == "table" then env = result end
end

local GUI_NAME = "SiriusLoaderError"
local failures = {}
local stage = "Подготовка"
local sourceName = "SiriusLoader"
local function describe(phase, err)
    local detail = string.lower(tostring(err))
    if phase == "Подготовка" then
        return "Среда запуска не предоставляет необходимую функцию Lua."
    elseif phase == "Получение файла" then
        if detail:find("404", 1, true) then
            return "Файл не найден на источнике. Возможно, изменились путь или ветка репозитория."
        elseif detail:find("403", 1, true) then
            return "Источник отказал в доступе к файлу."
        elseif detail:find("429", 1, true) then
            return "Источник ограничил частоту запросов. Повтори попытку позже."
        end
        return "Не удалось получить исходный файл. Возможны проблемы с сетью или источником."
    elseif phase == "Проверка файла" then
        return "Ответ источника не похож на исходный код SiriusX. Он может содержать HTML, быть пустым или неполным."
    elseif phase == "Компиляция" then
        if detail:find("register", 1, true) or detail:find("local limit", 1, true) then
            return "Компилятор обнаружил превышение лимита локальных переменных или регистров. Требуется правка исходного кода."
        end
        return "Компилятор не смог преобразовать SiriusX в исполняемый код. Возможна синтаксическая ошибка или несовместимость исходника."
    elseif phase == "Запуск" then
        if detail:find("attempt to call a nil value", 1, true) then
            return "Код попытался вызвать функцию, которая отсутствует или ещё не была создана. Стек ниже поможет определить место ошибки."
        elseif detail:find("attempt to index nil", 1, true) then
            return "Код обратился к отсутствующему объекту или значению. Возможно, объект ещё не загрузился."
        elseif detail:find("playergui", 1, true) then
            return "Интерфейс игрока ещё недоступен. Дождись полной загрузки персонажа и игры."
        end
        return "Файл успешно скомпилирован, но возникла ошибка при инициализации SiriusX."
    elseif phase == "Очистка" then
        return "После сбоя не удалось полностью выгрузить частично запущенное приложение."
    end
    return "Неожиданная ошибка самого загрузчика."
end

local function record(name, phase, err, url)
    failures[#failures + 1] = {
        name = name, phase = phase, detail = tostring(err or "Точный текст ошибки не предоставлен"),
        explanation = describe(phase, err), url = url,
    }
end

local function traceback(err)
    local message = tostring(err)
    if type(debug) == "table" and type(debug.traceback) == "function" then
        local ok, result = pcall(debug.traceback, message, 2)
        if ok and type(result) == "string" then return result end
    end
    return message
end

local function removeOldWindow()
    pcall(function()
        local player = game:GetService("Players").LocalPlayer
        local gui = player and player:FindFirstChildOfClass("PlayerGui")
        local old = gui and gui:FindFirstChild(GUI_NAME)
        if old then old:Destroy() end
    end)
end

local function showError()
    -- Prefer the deepest failing stage over a later mirror's network error.
    local priority = {["Подготовка"] = 1, ["Получение файла"] = 2, ["Проверка файла"] = 3,
        ["Компиляция"] = 4, ["Запуск"] = 5, ["Очистка"] = 0}
    local primary
    for _, item in ipairs(failures) do
        if not primary or (priority[item.phase] or 0) > (priority[primary.phase] or 0) then
            primary = item
        end
    end
    if not primary then return end
    local lines = {
        "Этап: " .. primary.phase,
        "Источник: " .. primary.name,
        "",
        primary.explanation,
        "",
        "ПОДРОБНОСТИ ПОПЫТОК",
    }
    for i, item in ipairs(failures) do
        lines[#lines + 1] = ""
        lines[#lines + 1] = tostring(i) .. ". " .. item.name .. " / " .. item.phase
        if item.url then lines[#lines + 1] = item.url end
        lines[#lines + 1] = item.explanation
        lines[#lines + 1] = item.detail
    end
    local report = table.concat(lines, "\n")
    warn("[SiriusLoader] Ошибка загрузки\n" .. report)
    local screen
    local ok, guiError = pcall(function()
        local player = game:GetService("Players").LocalPlayer
        local parent = player and (player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5))
        if not parent then error("PlayerGui недоступен", 0) end
        removeOldWindow()
        local function create(class, props, owner)
            local obj = Instance.new(class)
            for key, value in pairs(props) do obj[key] = value end
            obj.Parent = owner
            return obj
        end
        screen = create("ScreenGui", {
            Name = GUI_NAME, ResetOnSpawn = false, DisplayOrder = 1000,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        }, parent)
        local panel = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.92, 0.80), BackgroundColor3 = Color3.fromRGB(20, 22, 31),
            BorderSizePixel = 0,
        }, screen)
        create("UISizeConstraint", {MaxSize = Vector2.new(680, 560)}, panel)
        create("UICorner", {CornerRadius = UDim.new(0, 12)}, panel)
        create("UIStroke", {Color = Color3.fromRGB(65, 69, 90), Thickness = 1}, panel)
        local function label(parentObject, props)
            props.BackgroundTransparency = 1
            props.Font = Enum.Font.GothamMedium
            props.TextColor3 = Color3.fromRGB(230, 232, 240)
            props.TextXAlignment = Enum.TextXAlignment.Left
            return create("TextLabel", props, parentObject)
        end
        label(panel, {
            Text = "SiriusLoader", TextSize = 12,
            Position = UDim2.fromOffset(18, 12), Size = UDim2.new(1, -80, 0, 20),
        })
        local close = create("TextButton", {
            Text = "×", TextSize = 24, Font = Enum.Font.GothamBold,
            TextColor3 = Color3.fromRGB(230, 232, 240), BackgroundColor3 = Color3.fromRGB(37, 40, 52),
            BorderSizePixel = 0, Position = UDim2.new(1, -46, 0, 12), Size = UDim2.fromOffset(32, 32),
        }, panel)
        create("UICorner", {CornerRadius = UDim.new(0, 6)}, close)
        close.Activated:Connect(function() screen:Destroy() end)
        local heading = label(panel, {
            Text = "Не удалось загрузить SiriusX", TextSize = 18,
            TextWrapped = true, Position = UDim2.fromOffset(18, 37), Size = UDim2.new(1, -72, 0, 46),
        })
        heading.TextColor3 = Color3.fromRGB(255, 151, 157)
        heading.Font = Enum.Font.GothamBold
        local scroll = create("ScrollingFrame", {
            Position = UDim2.fromOffset(18, 89), Size = UDim2.new(1, -36, 1, -141),
            BackgroundColor3 = Color3.fromRGB(13, 15, 22), BorderSizePixel = 0,
            ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 5,
            ScrollBarImageColor3 = Color3.fromRGB(114, 137, 218),
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        }, panel)
        create("UICorner", {CornerRadius = UDim.new(0, 8)}, scroll)
        local details = label(scroll, {
            Text = report, Position = UDim2.fromOffset(10, 10),
            Size = UDim2.new(1, -25, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
        })
        details.Font = Enum.Font.Code
        local footer = label(panel, {
            Text = "Полный отчёт также выведен в консоль Roblox.", TextSize = 11, TextWrapped = true,
            Position = UDim2.new(0, 18, 1, -46), Size = UDim2.new(1, -36, 0, 34),
        })
        footer.TextColor3 = Color3.fromRGB(156, 163, 183)
    end)
    if not ok then
        if screen then pcall(function() screen:Destroy() end) end
        warn("[SiriusLoader] Окно диагностики недоступно: " .. tostring(guiError))
    end
end

if env.SiriusBootstrapBusy then
    warn("[SiriusLoader] Загрузка уже выполняется.")
    return
end
removeOldWindow()
if type(loadstring) ~= "function" then
    record("SiriusLoader", "Подготовка", "loadstring недоступен")
    showError()
    return false
end

local token = {}
env.SiriusBootstrapBusy = token
local previousUnload = env.HubUnload
local function start()
    local sources = {
        {name = "GitHub Raw", url = "https://raw.githubusercontent.com/sirius551/SiriusLoader/main/SiriusX.lua"},
        {name = "GitHub", url = "https://github.com/sirius551/SiriusLoader/raw/refs/heads/main/SiriusX.lua"},
        {name = "jsDelivr", url = "https://cdn.jsdelivr.net/gh/sirius551/SiriusLoader@main/SiriusX.lua"},
    }
    for _, item in ipairs(sources) do
        sourceName, stage = item.name, "Получение файла"
        local ok, source = pcall(function() return game:HttpGet(item.url) end)
        if not ok then
            record(item.name, stage, source, item.url)
        elseif type(source) ~= "string" or #source < 1000
            or not source:find("SiriusLoaderHub", 1, true)
            or not source:find("HubUnload", 1, true) then
            stage = "Проверка файла"
            record(item.name, stage, "Тип ответа: " .. type(source) .. (type(source) == "string" and ("; размер: " .. #source .. " байт") or ""), item.url)
        else
            stage = "Компиляция"
            local compiled, chunk, compilerError = pcall(loadstring, source)
            if not compiled or type(chunk) ~= "function" then
                record(item.name, stage, compiled and (compilerError or "loadstring вернул " .. type(chunk)) or chunk, item.url)
            else
                stage = "Запуск"
                local ran, err = xpcall(chunk, traceback)
                if ran then return true end
                record(item.name, stage, err, item.url)
                -- A runtime failure can leave a partially initialized application.
                -- Do not execute another source once initialization has begun.
                local unload = env.HubUnload
                if type(unload) == "function" and unload ~= previousUnload then
                    local cleaned, cleanupError = pcall(unload)
                    if not cleaned then record(item.name, "Очистка", cleanupError, item.url) end
                end
                return false
            end
        end
    end
    return false
end

local ok, result = xpcall(start, traceback)
if env.SiriusBootstrapBusy == token then env.SiriusBootstrapBusy = nil end
if not ok then record(sourceName, stage, result) end
if not ok or not result then
    showError()
    return false
end
return true
