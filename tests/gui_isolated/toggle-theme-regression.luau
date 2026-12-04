local ToggleThemeRefreshers = {}
local Theme = {Element = "dark-idle", ElementHover = "dark-hover", Accent = "accent"}
local rowColor = "stale-dark-hover-blend"
local oldTween = {cancelled = false}
function oldTween:Cancel() self.cancelled = true end
local toggleColorTween = oldTween
local hovered = true
local f = {Parent = true}
local function refreshToggleColor()
    if toggleColorTween then pcall(function() toggleColorTween:Cancel() end) end
    rowColor = hovered and (Theme.ElementHover .. "+" .. Theme.Accent) or Theme.Element
end
table.insert(ToggleThemeRefreshers, function()
    if not f or not f.Parent then return false end
    refreshToggleColor()
    return true
end)
Theme.Element, Theme.ElementHover, Theme.Accent = "light-idle", "light-hover", "accent"
for i = #ToggleThemeRefreshers, 1, -1 do
    local refresh = ToggleThemeRefreshers[i]
    local ok, alive = pcall(refresh)
    if not ok or alive == false then table.remove(ToggleThemeRefreshers, i) end
end
assert(oldTween.cancelled, "old hover tween was not cancelled")
assert(rowColor == "light-hover+accent", "hovered toggle kept old palette")
print("PASS theme hover refresh cancels stale tween")
hovered = false
refreshToggleColor()
assert(rowColor == "light-idle", "idle toggle did not restore current palette")
print("PASS idle toggle uses current theme")
f.Parent = false
for i = #ToggleThemeRefreshers, 1, -1 do
    local refresh = ToggleThemeRefreshers[i]
    local ok, alive = pcall(refresh)
    if not ok or alive == false then table.remove(ToggleThemeRefreshers, i) end
end
assert(#ToggleThemeRefreshers == 0, "destroyed toggle refresher was not removed")
print("PASS destroyed toggle refresher cleanup")