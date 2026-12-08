local Config = {ToggleKey = "RightShift"}
local Enum = {KeyCode = {RightShift = {}, Unknown = {}}}
local function HasValidMenuToggleKey()
    local keyName = Config and Config.ToggleKey
    if type(keyName) ~= "string" or keyName == "" or keyName == "Unknown" then
        return false
    end
    local ok, keyCode = pcall(function() return Enum.KeyCode[keyName] end)
    return ok and keyCode ~= nil and keyCode ~= Enum.KeyCode.Unknown
end

assert(HasValidMenuToggleKey(), "known menu key should be accepted")
Config.ToggleKey = ""
assert(not HasValidMenuToggleKey(), "empty menu key should be rejected")
Config.ToggleKey = "Unknown"
assert(not HasValidMenuToggleKey(), "Unknown menu key should be rejected")
Config.ToggleKey = nil
assert(not HasValidMenuToggleKey(), "missing menu key should be rejected")
for _, invalid in ipairs({false, 17, {}, "MissingKey"}) do
    Config.ToggleKey = invalid
    assert(not HasValidMenuToggleKey(), "invalid menu key should be rejected: " .. tostring(invalid))
end
print("PASS valid, blank, missing, unknown, and wrong-type menu key values")

Config.ToggleKey = "LookupFailure"
Enum.KeyCode = setmetatable({}, {__index = function() error("controlled Enum lookup failure") end})
assert(not HasValidMenuToggleKey(), "Enum lookup failure should be contained")
print("PASS Enum lookup failure is safely rejected")
