local valid = {E = {}, F = {}, LeftShift = {}, RightShift = {}, LeftControl = {}, RightControl = {}, LeftAlt = {}, RightAlt = {}, Backspace = {}}
local Enum = {KeyCode = setmetatable({}, {__index = function(_, key) return valid[key] end})}local function ParseBindName(value)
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
local function check(value, expectedKey, expectedCtrl, expectedShift, expectedAlt, label)
    local key, mods = ParseBindName(value)
    assert(key == expectedKey, label .. ": unexpected parsed key")
    if expectedKey then
        assert(mods.Ctrl == expectedCtrl and mods.Shift == expectedShift and mods.Alt == expectedAlt, label .. ": unexpected modifiers")
    end
    print("PASS " .. label)
end
check("Ctrl+Shift+E", "E", true, true, false, "valid combined modifiers")
check("Alt+F", "F", false, false, true, "valid single modifier")
check("LeftShift", "LeftShift", false, false, false, "standalone modifier key")
check("Shift+LeftShift", nil, false, false, false, "reject self-modifying Shift")
check("Ctrl+RightControl", nil, false, false, false, "reject self-modifying Control")
check("Ctrl+Ctrl+E", nil, false, false, false, "reject duplicate modifier")
check("Ctrl++E", nil, false, false, false, "reject empty modifier")
check("Ctrl+Unknown", nil, false, false, false, "reject unknown key")
check("", nil, false, false, false, "reject empty bind")