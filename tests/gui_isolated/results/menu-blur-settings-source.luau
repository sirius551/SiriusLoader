local Config={MenuBlurEnabled=true,MenuBlurSize=16}
local uiVisible=true
local blurCalls,saves={},{}
local function SaveConfig() table.insert(saves,{Enabled=Config.MenuBlurEnabled,Size=Config.MenuBlurSize}) end
local function VisualText(_,english) return english end
local function SetMenuBlur(active) table.insert(blurCalls,{active=active,enabled=Config.MenuBlurEnabled}) end
local toggle,slider
local UI_TABS={Settings={}}
function UI_TABS.Settings:Toggle(label,default,callback)
 toggle={Label=label,Value=default,Callback=callback}
 return toggle
end
function UI_TABS.Settings:Slider(label,min,max,default,callback,decimals)
 slider={Label=label,Min=min,Max=max,Value=default,Callback=callback}
 return slider
end
local menuBlurToggle = UI_TABS.Settings:Toggle(VisualText("Размытие за меню", "Blur behind menu"), Config.MenuBlurEnabled, function(on)
    Config.MenuBlurEnabled = on
    SetMenuBlur(uiVisible)
    SaveConfig()
end, true)
local menuBlurSlider = UI_TABS.Settings:Slider(VisualText("Сила размытия", "Blur strength"), 0, 56, Config.MenuBlurSize, function(v)
    Config.MenuBlurSize = v
    if uiVisible and Config.MenuBlurEnabled then SetMenuBlur(true) end
end, 0)
menuBlurSlider.OnRelease = SaveConfig
assert(toggle and slider and toggle.Value==true and slider.Value==16 and type(slider.OnRelease)=="function","menu blur controls or release save handler were not wired")
slider.Callback(25)
assert(Config.MenuBlurSize==25 and #blurCalls==1 and blurCalls[1].active==true and blurCalls[1].enabled==true and #saves==0,"active blur strength change did not apply without saving before release")
slider.OnRelease()
assert(#saves==1 and saves[1].Size==25,"slider release did not persist the selected blur strength")
toggle.Callback(false)
assert(Config.MenuBlurEnabled==false and blurCalls[2].active==true and blurCalls[2].enabled==false and #saves==2,"disabling blur did not update state, request application, and save")
slider.Callback(36)
assert(Config.MenuBlurSize==36 and #blurCalls==2,"disabled blur strength change should not reapply the effect")
slider.OnRelease()
assert(#saves==3 and saves[3].Size==36,"disabled blur slider release did not persist its value")
uiVisible=false
toggle.Callback(true)
assert(Config.MenuBlurEnabled==true and blurCalls[3].active==false and blurCalls[3].enabled==true and #saves==4,"enabling blur while the menu is closed used the wrong active state")
print("PASS menu blur toggle/slider state, apply guards, release persistence, and closed-menu enable")