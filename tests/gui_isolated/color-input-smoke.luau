local function run(value, alphaText, initialAlpha)
    local hexBox = {Text = value}
    local alphaBox = {Text = alphaText}
    local red, green, blue, alpha = 1, 2, 3, initialAlpha or 0.5
    local refreshed = 0
    local function refreshColor() refreshed += 1 end        local function parseHex()
            local value = tostring(hexBox.Text or ""):gsub("#", ""):gsub("%s", "")
            if #value ~= 6 or not value:match("^%x%x%x%x%x%x$") then return false end
            red = tonumber(value:sub(1, 2), 16)
            green = tonumber(value:sub(3, 4), 16)
            blue = tonumber(value:sub(5, 6), 16)
            alpha = math.clamp(tonumber(alphaBox.Text) or alpha, 0, 1)
            refreshColor(false)
            return true
        end
    local ok = parseHex()
    return ok, red, green, blue, alpha, refreshed
end
local ok, r, g, b, a, refreshed = run("#12abEF", "0.25", 0.5)
assert(ok and r == 18 and g == 171 and b == 239 and a == 0.25 and refreshed == 1, "valid mixed-case HEX failed")
print("PASS HEX input parses RGB and alpha")
local okBad, br, bg, bb, ba, badRefresh = run("#12GGef", "0.1", 0.5)
assert(not okBad and br == 1 and bg == 2 and bb == 3 and ba == 0.5 and badRefresh == 0, "invalid HEX mutated color")
print("PASS invalid HEX is rejected without mutation")
local okShort = run("12345", "", 0.7)
assert(not okShort, "short HEX input should be rejected")
print("PASS short HEX input is rejected")
local okClamp, cr, cg, cb, ca = run("123456", "2", 0.5)
assert(okClamp and cr == 18 and cg == 52 and cb == 86 and ca == 1, "HEX input or alpha clamp failed")
print("PASS optional prefix and alpha clamping")