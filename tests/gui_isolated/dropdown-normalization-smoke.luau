local function makeChoice(isMulti)
    local multi = isMulti
    local values = {{value = "alpha"}, {value = "beta"}}
    local selected = multi and {} or ""
    local changes = 0
    local function isValid(value)
        for _, item in ipairs(values) do if item.value == value then return true end end
        return false
    end
    local function notifyChange(silent) if not silent then changes += 1 end end        local function setValue(value, silent)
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
    return function(value, silent) setValue(value, silent); return selected, changes end
end
local setSingle = makeChoice(false)
local single, calls = setSingle("invalid", false)
assert(single == "alpha" and calls == 1, "single dropdown did not fall back to the first valid option")
single, calls = setSingle("beta", true)
assert(single == "beta" and calls == 1, "silent dropdown set emitted a callback")
print("PASS single dropdown fallback and silent update")
local setMulti = makeChoice(true)
local multi, multiCalls = setMulti({"beta", "beta", "invalid", 7, "alpha"}, false)
assert(#multi == 2 and multi[1] == "beta" and multi[2] == "alpha" and multiCalls == 1, "multi dropdown did not filter and deduplicate")
multi, multiCalls = setMulti("invalid", false)
assert(#multi == 0 and multiCalls == 2, "multi dropdown invalid value did not normalize to empty")
print("PASS multi dropdown filtering, deduplication, and invalid-value normalization")