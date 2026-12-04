local Enum={KeyCode={Q=true,E=true,LeftControl=true,RightControl=true,LeftShift=true,RightShift=true,LeftAlt=true,RightAlt=true}}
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
local key,mods=ParseBindName("Ctrl+Shift+Q")
assert(key=="Q" and mods.Ctrl and mods.Shift and not mods.Alt,"valid combined modifiers failed")
print("PASS valid combined modifiers")
key,mods=ParseBindName("Alt+E")
assert(key=="E" and mods.Alt and not mods.Ctrl and not mods.Shift,"single modifier failed")
print("PASS valid single modifier")
key,mods=ParseBindName("LeftShift")
assert(key=="LeftShift" and not mods.Shift,"standalone modifier key should be allowed")
print("PASS standalone modifier key")
for _,bad in ipairs({"", "Unknown", "Shift+LeftShift", "Ctrl+LeftControl", "Alt+RightAlt", "Shift+Q+Q", "Ctrl++Q", "Meta+Q", "Q+Shift", 42, false}) do
 assert(ParseBindName(bad)==nil,"invalid bind should be rejected: "..tostring(bad))
end
print("PASS invalid, empty, duplicate, unknown, and self-modifying binds")
local firstKey,firstMods=ParseBindName("Ctrl+Q")
local secondKey,secondMods=ParseBindName("Ctrl+Q")
assert(firstKey==secondKey and firstMods.Ctrl and secondMods.Ctrl and firstMods~=secondMods,"repeated parse should be stable and return fresh modifier state")
print("PASS repeated parse does not share mutable state")