local files, payloads = {}, {}
local serial, writeCount, waitCount = 0, 0, 0
local encodeFails, decodeFails, writeFails, readFails, indexFails, nonTableDecode = false, false, false, false, false, false
local PROFILE_INDEX = "temporary-profile-index.json"
local HttpService = {}
function HttpService:JSONEncode(value)
    if encodeFails then error("controlled encode failure") end
    serial += 1
    local key = "payload-" .. tostring(serial)
    payloads[key] = value
    return key
end
function HttpService:JSONDecode(key)
    if decodeFails then error("controlled decode failure") end
    if nonTableDecode then return 42 end
    if payloads[key] == nil then error("invalid test payload") end
    return payloads[key]
end
local ProfileList, ActiveProfile = {}, nil
local Config = {BindModes = {forceOn = "Always"}}
local notifications = {}
local WidgetRegistry, HeldBinds, BindToggleObjects = {}, {}, {}
local suppressSnapshotNotifications = false
local task = {wait = function() waitCount += 1 end}
local function ProfilePath(name) return "SiriusLoader_Profiles/" .. name .. ".json" end
local function EnsureProfilesDir() return true end
local function Notify(...) table.insert(notifications, {...}) end
local function writefile(path, payload)
    if writeFails or (indexFails and path == PROFILE_INDEX) then error("controlled write failure") end
    files[path] = payload
    writeCount += 1
end
local function readfile(path)
    if readFails or not files[path] then error("controlled read failure") end
    return files[path]
end
local function isfile(path) return files[path] ~= nil end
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
ProfileList = {{name = "direct", file = "direct.json"}, {name = "second", file = "second.json"}}
ActiveProfile = "direct"
local directWriteCount = writeCount
local directSaveOk = SaveProfileIndex()
local directIndexPayload = files[PROFILE_INDEX]
assert(directSaveOk and writeCount == directWriteCount + 1 and directIndexPayload ~= nil, "direct index save did not write once")
assert(payloads[directIndexPayload].active == "direct" and #payloads[directIndexPayload].profiles == 2, "direct index save did not encode current entries and active name")
ProfileList, ActiveProfile = {}, nil
LoadProfileIndex()
assert(#ProfileList == 2 and ProfileList[1].name == "direct" and ActiveProfile == "direct", "direct index load did not restore saved state")
print("PASS direct profile-index save/load uses current source and memory filesystem")

local savedIndexBeforeFailure = files[PROFILE_INDEX]
encodeFails = true
local encodeOk = SaveProfileIndex()
assert(not encodeOk and files[PROFILE_INDEX] == savedIndexBeforeFailure, "index encode error changed stored payload")
encodeFails = false
writeFails = true
local writerOk = SaveProfileIndex()
assert(not writerOk and files[PROFILE_INDEX] == savedIndexBeforeFailure, "index write error changed stored payload")
writeFails = false
local profileIndexWriter = writefile
writefile = nil
local missingWriterOk = SaveProfileIndex()
assert(not missingWriterOk and files[PROFILE_INDEX] == savedIndexBeforeFailure, "missing index writer should fail without changing stored payload")
writefile = profileIndexWriter
payloads["invalid-entry-index"] = {profiles = {{name = "  normalized  ", file = 7}, {name = "   "}, {name = 42}, {name = "valid", file = "valid.json"}}, active = 42}
files[PROFILE_INDEX] = "invalid-entry-index"
LoadProfileIndex()
assert(#ProfileList == 2 and ProfileList[1].name == "normalized" and ProfileList[1].file == nil and ProfileList[2].name == "valid" and ProfileList[2].file == "valid.json" and ActiveProfile == nil, "invalid profile-index entries were not filtered and normalized")
print("PASS profile-index encode/write/missing-writer errors and malformed entries")
ProfileList, ActiveProfile = {}, nil
files[PROFILE_INDEX] = nil

local function widget(value)
    return {
        value = value,
        Get = function(self) return self.value end,
        Set = function(self, nextValue, silent) self.value = nextValue; self.lastSilent = silent end,
    }
end
local enabled, scale, always = widget(true), widget(0.75), widget(false)
local brokenGet = {Get = function() error("controlled getter failure") end}
local brokenSet = {Get = function() return "sentinel" end, Set = function() error("controlled setter failure") end}
WidgetRegistry["Settings/Enabled"] = enabled
WidgetRegistry["Settings/Scale"] = scale
WidgetRegistry["Settings/Always"] = always
WidgetRegistry["Settings/BrokenGet"] = brokenGet
WidgetRegistry["Settings/BrokenSet"] = brokenSet
BindToggleObjects.forceOn = always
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
assert(saved["Settings/BrokenGet"] == nil, "snapshot retained a value from a failed getter")
local beforeWrites = writeCount
assert(SaveProfile("qa-smoke"), "in-memory profile save failed")
assert(writeCount == beforeWrites + 2 and #ProfileList == 1 and ActiveProfile == "qa-smoke", "save did not write profile data and index")
local persistedIndex = files[PROFILE_INDEX]
local indexData = payloads[persistedIndex]
assert(type(indexData) == "table" and indexData.active == "qa-smoke" and #indexData.profiles == 1, "profile index did not persist active name and entry")
ProfileList, ActiveProfile = {}, nil
LoadProfileIndex()
assert(#ProfileList == 1 and ProfileList[1].name == "qa-smoke" and ActiveProfile == "qa-smoke", "profile index did not restore from memory filesystem")
print("PASS profile index save and restore")
ProfileList, ActiveProfile = {{name="keep", file="keep.json"}}, "keep"
files[PROFILE_INDEX] = "malformed-index"
decodeFails = true
LoadProfileIndex()
assert(#ProfileList == 1 and ProfileList[1].name == "keep" and ActiveProfile == "keep", "decode error partially replaced profile index state")
decodeFails = false
readFails = true
LoadProfileIndex()
assert(#ProfileList == 1 and ProfileList[1].name == "keep" and ActiveProfile == "keep", "read error partially replaced profile index state")
readFails = false
nonTableDecode = true
LoadProfileIndex()
assert(#ProfileList == 1 and ProfileList[1].name == "keep" and ActiveProfile == "keep", "non-table index replaced current state")
nonTableDecode = false
files[PROFILE_INDEX] = persistedIndex
ProfileList, ActiveProfile = {}, nil
LoadProfileIndex()
assert(#ProfileList == 1 and ProfileList[1].name == "qa-smoke" and ActiveProfile == "qa-smoke", "valid index was not restored after invalid cases")
print("PASS malformed index read/decode/type errors preserve state")
local firstSavedPayload = files[ProfilePath("qa-smoke")]
assert(SaveProfile("qa-smoke") and writeCount == beforeWrites + 4, "repeated save did not write the updated profile and index")
assert(#ProfileList == 1 and ActiveProfile == "qa-smoke" and files[ProfilePath("qa-smoke")] ~= firstSavedPayload, "repeated save duplicated metadata or failed to replace saved data")
print("PASS repeated save replaces profile data without duplicate index entries")
enabled:Set(false, true)
scale:Set(1.25, true)
HeldBinds.temporary = true
assert(LoadProfile("qa-smoke"), "in-memory profile load failed")
assert(enabled:Get() == true and scale:Get() == 0.75, "load did not restore widget values")
assert(always:Get() == true and brokenSet:Get() == "sentinel", "Always mode or setter error isolation regressed")
assert(next(HeldBinds) == nil and suppressSnapshotNotifications == false and waitCount == 1, "load left transient state or suppression changed")
print("PASS profile snapshot/restore, Always bind, and widget callback failure isolation")

local priorEnabled, priorScale = enabled:Get(), scale:Get()
assert(not LoadProfile("missing") and enabled:Get() == priorEnabled and scale:Get() == priorScale, "missing profile changed widget state")
print("PASS missing profile leaves state unchanged")
assert(LoadProfile("qa-smoke") and #ProfileList == 1, "repeated load failed or duplicated profile metadata")
assert(enabled:Get() == priorEnabled and scale:Get() == priorScale and waitCount == 2, "repeated load changed restored values")
print("PASS repeated profile load is stable")

local writesBeforeInvalid = writeCount
assert(not SaveProfile("   ") and writeCount == writesBeforeInvalid and #ProfileList == 1, "empty name caused a profile write")
encodeFails = true
assert(not SaveProfile("encode-fails") and writeCount == writesBeforeInvalid and #ProfileList == 1, "encode failure changed persistent state")
encodeFails = false
writeFails = true
assert(not SaveProfile("write-fails") and writeCount == writesBeforeInvalid and #ProfileList == 1, "write failure changed profile metadata")
writeFails = false
local originalWriter = writefile
writefile = nil
assert(not SaveProfile("no-writer") and #ProfileList == 1, "missing writer changed profile metadata")
writefile = originalWriter
print("PASS empty name, encode/write failures, and missing writer are contained")

local loadedPath, savedPayload = ProfilePath("qa-smoke"), files[ProfilePath("qa-smoke")]
local beforeFailEnabled, beforeFailScale = enabled:Get(), scale:Get()
decodeFails = true
assert(not LoadProfile("qa-smoke") and enabled:Get() == beforeFailEnabled and scale:Get() == beforeFailScale, "decode failure changed widget state")
decodeFails = false
readFails = true
assert(not LoadProfile("qa-smoke") and enabled:Get() == beforeFailEnabled and scale:Get() == beforeFailScale, "read failure changed widget state")
readFails = false
nonTableDecode = true
assert(not LoadProfile("qa-smoke") and enabled:Get() == beforeFailEnabled and scale:Get() == beforeFailScale, "non-table payload changed widget state")
nonTableDecode = false
payloads[savedPayload] = nil
assert(not LoadProfile("qa-smoke") and enabled:Get() == beforeFailEnabled and scale:Get() == beforeFailScale, "invalid payload changed widget state")
print("PASS profile read/decode/type errors preserve widget state")

indexFails = true
assert(not SaveProfile("index-fails"), "profile index error should be reported")
assert(files[ProfilePath("index-fails")] ~= nil and #ProfileList == 2 and ActiveProfile == "index-fails", "index error should leave written profile and report exact state")
indexFails = false
assert(#notifications > 0, "error paths did not report notifications")
print("PASS profile-index failure reports error after data file write")
