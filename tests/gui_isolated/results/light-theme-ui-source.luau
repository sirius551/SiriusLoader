local Config={LightTheme=false}
local themeCalls,saved,notifications={},{},{}
local function ApplyFullTheme(enabled) table.insert(themeCalls,enabled) end
local function SaveConfig() table.insert(saved,{LightTheme=Config.LightTheme}) end
local function Notify(...) table.insert(notifications,{...}) end
local toggle
local UI_TABS={Settings={}}
function UI_TABS.Settings:Toggle(label,default,callback)
 toggle={Label=label,Value=default,Callback=callback}
 return toggle
end
local lightThemeToggle = UI_TABS.Settings:Toggle("☀ Светлая тема", Config.LightTheme, function(on)
    ApplyFullTheme(on)
    Config.LightTheme = on
    SaveConfig()
    Notify(on and "Светлая ☀" or "Тёмная 🌙",
           on and "Светлая тема включена" or "Тёмная тема включена", 2)
end, true)


assert(toggle and toggle.Value==false and type(toggle.Callback)=="function","light theme toggle did not use saved default or register callback")
toggle.Callback(true)
assert(themeCalls[1]==true and Config.LightTheme==true and saved[1].LightTheme==true and #notifications==1,"enabling light theme did not apply, persist, and notify")
toggle.Callback(false)
assert(themeCalls[2]==false and Config.LightTheme==false and saved[2].LightTheme==false and #notifications==2,"disabling light theme did not restore, persist, and notify")
toggle.Callback(true)
assert(themeCalls[3]==true and saved[3].LightTheme==true and #notifications==3,"repeated theme switching did not preserve the selected state")
assert(#themeCalls==3 and #saved==3,"theme callback caused unexpected extra apply or save")
print("PASS light theme Settings callback applies, persists, notifies, and repeats both directions")