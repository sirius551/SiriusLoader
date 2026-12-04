local function loadConfig(data)
    local Config = {HiddenTabs = {}}
    if tonumber(data.HiddenTabsVersion) ~= 2 then
                data.HiddenTabs = {}
                data.HiddenTabsVersion = 2
            end
    for k, v in pairs(data) do Config[k] = v end
    Config.HiddenTabs = type(Config.HiddenTabs) == "table" and Config.HiddenTabs or {}
    return Config
end
local preserved = loadConfig({HiddenTabs = {Movement = true}, HiddenTabsVersion = 2})
assert(preserved.HiddenTabs.Movement == true, "v2 preferences should persist")
local migrated = loadConfig({HiddenTabs = {Legacy = true}})
assert(next(migrated.HiddenTabs) == nil and migrated.HiddenTabsVersion == 2, "legacy values should migrate to v2 defaults")
local malformed = loadConfig({HiddenTabs = "invalid", HiddenTabsVersion = 2})
assert(type(malformed.HiddenTabs) == "table" and next(malformed.HiddenTabs) == nil, "invalid hidden tab type should normalize")
local toggle = {value = true, sets = 0, Get = function(self) return self.value end, Set = function(self, value) self.sets += 1; self.value = value end}
local slider = {value = 37, sets = 0, Get = function(self) return self.value end, Set = function(self, value) self.sets += 1; self.value = value end}
local text = {value = "keep", sets = 0, Get = function(self) return self.value end, Set = function(self, value) self.sets += 1; self.value = value end}
local broken = {Get = function() error("broken widget") end}
local WidgetRegistry = {toggle = toggle, slider = slider, text = text, broken = broken}
for key, obj in pairs(WidgetRegistry) do
            pcall(function()
                -- Toggle controls return a boolean; slider controls return a number and are preserved.
                local v = obj:Get()
                if type(v) == "boolean" then
                    obj:Set(false)
                end
                -- Слайдеры не сбрасываем до 0 — это может сломать движение
                -- Пользователь может отключить нужные тоглы вручную
            end)
        end
assert(toggle.value == false and toggle.sets == 1, "boolean toggle should turn off")
assert(slider.value == 37 and slider.sets == 0, "slider should remain unchanged")
assert(text.value == "keep" and text.sets == 0, "non-boolean widget should remain unchanged")
print("PASS hidden-tab v2 preservation")
print("PASS legacy hidden-tab migration")
print("PASS malformed hidden-tab normalization")
print("PASS toggle-only reset with isolated widget errors")