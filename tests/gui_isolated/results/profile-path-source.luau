local ProfileList = {}
local PROFILES_DIR = "SiriusLoader_Profiles/"
local isfile = function(_) return true end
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
local function eq(actual, expected, label)
    assert(actual == expected, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
    print("PASS " .. label)
end
eq(ProfilePath("demo"), "SiriusLoader_Profiles/demo.json", "ASCII profile path")
eq(ProfilePath("  "), "SiriusLoader_Profiles/profile.json", "empty profile name fallback")
local unicodePath = ProfilePath("Профиль")
assert(unicodePath:match("^SiriusLoader_Profiles/[0-9A-F]+%.json$"), "Unicode profile path must be hex-encoded")
print("PASS Unicode profile path encoding")
local longPrefix = string.rep("A", 100)
local longPathA = ProfilePath(longPrefix .. "left")
local longPathB = ProfilePath(longPrefix .. "right")
assert(#longPathA <= 180 and #longPathB <= 180 and longPathA ~= longPathB, "long names should be bounded and remain distinct")
assert(longPathA:match("^SiriusLoader_Profiles/[0-9A-F_]+%.json$"), "long name path should use bounded hex/hash encoding")
print("PASS long names are bounded and collision-resistant for shared prefixes")
ProfileList = {{name = "Unsafe", file = "SiriusLoader_Profiles/../SiriusLoader_Config.json"}}
eq(ProfilePath("Unsafe"), "SiriusLoader_Profiles/Unsafe.json", "unsafe indexed path rejected")
ProfileList = {{name = "Safe", file = "SiriusLoader_Profiles/safe.json"}}
eq(ProfilePath("Safe"), "SiriusLoader_Profiles/safe.json", "valid indexed path reused")
isfile = function() error("controlled isfile failure") end
eq(ProfilePath("Safe"), "SiriusLoader_Profiles/Safe.json", "isfile failure safely falls back")
