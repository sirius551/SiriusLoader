local files, payloads = {}, {}
local serial = 0
local HttpService = {}
function HttpService:JSONEncode(value)
    serial += 1
    local key = "payload-" .. tostring(serial)
    payloads[key] = value
    return key
end
function HttpService:JSONDecode(key)
    if payloads[key] == nil then error("invalid test payload") end
    return payloads[key]
end
local ProfileList, ActiveProfile = {}, nil
local WidgetRegistry, HeldBinds, BindToggleObjects = {}, {}, {}
local suppressSnapshotNotifications = false
local task = {wait = function() end}
local function ProfilePath(name) return "SiriusLoader_Profiles/" .. name .. ".json" end
local function EnsureProfilesDir() return true end
local function SaveProfileIndex() return true end
local function Notify(...) end
local function writefile(path, payload) files[path] = payload end
local function readfile(path) if not files[path] then error("missing file") end return files[path] end
local function isfile(path) return files[path] ~= nil end
local function widget(value)
    return {
        value = value,
        Get = function(self) return self.value end,
        Set = function(self, nextValue, silent) self.value = nextValue; self.lastSilent = silent end,
    }
end
local enabled = widget(true)
local scale = widget(0.75)
WidgetRegistry["Settings/Enabled"] = enabled
WidgetRegistry["Settings/Scale"] = scale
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

local saved = SnapshotState()
assert(saved["Settings/Enabled"] == true and saved["Settings/Scale"] == 0.75, "snapshot missed widget values")
assert(SaveProfile("qa-smoke"), "in-memory profile save failed")
assert(#ProfileList == 1 and ActiveProfile == "qa-smoke", "save did not update profile metadata")
enabled:Set(false, true)
scale:Set(1.25, true)
assert(LoadProfile("qa-smoke"), "in-memory profile load failed")
assert(enabled:Get() == true and scale:Get() == 0.75, "load did not restore values")
assert(ActiveProfile == "qa-smoke", "load did not set active profile")
print("PASS in-memory save/load restores registered widget values")
local priorEnabled, priorScale = enabled:Get(), scale:Get()
assert(not LoadProfile("missing"), "missing profile unexpectedly loaded")
assert(enabled:Get() == priorEnabled and scale:Get() == priorScale, "missing profile changed current values")
print("PASS missing profile leaves current values unchanged")
assert(SaveProfile("qa-smoke") and #ProfileList == 1, "saving same profile created a duplicate")
print("PASS repeated save updates existing profile record")