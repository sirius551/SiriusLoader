local Config={HiddenTabs={Movement=true}}
local UIState={TabOrder={"Home","Settings","Visuals","Movement"},TabButtons={Visuals={Visible=true},Movement={Visible=false}},ActiveTab="Visuals"}
local hiddenTabToggles={}
local saved,selectedTabs={},{}
local function clone(source) local result={} for key,value in pairs(source) do result[key]=value end return result end
local function SaveConfig() table.insert(saved,{HiddenTabs=clone(Config.HiddenTabs),ActiveTab=UIState.ActiveTab}) end
local function SelectTab(name) UIState.ActiveTab=name; table.insert(selectedTabs,name) end
local controls={}
local UI_TABS={Settings={}}
function UI_TABS.Settings:Toggle(label,default,callback)
 local control={Label=label,Value=default,Callback=callback}
 function control:Set(value,silent) self.Value=value; if not silent then self.Callback(value) end end
 controls[label:match("([^: ]+)$")]=control
 return control
end
table.clear(hiddenTabToggles)
for _, tabName in ipairs(UIState.TabOrder) do
    if tabName ~= "Home" and tabName ~= "Settings" then
        hiddenTabToggles[tabName] = UI_TABS.Settings:Toggle("Показывать: " .. tabName, Config.HiddenTabs[tabName] ~= true, function(show)
            Config.HiddenTabs[tabName] = not show
            local tabButton = UIState.TabButtons[tabName]
            if tabButton then tabButton.Visible = show end
            if not show and UIState.ActiveTab == tabName then SelectTab("Home") end
            SaveConfig()
        end, true)
    end
end


assert(controls.Visuals and controls.Movement and not controls.Home and not controls.Settings,"protected or visible-tab controls were wired incorrectly")
assert(controls.Visuals.Value==true and controls.Movement.Value==false,"saved visibility defaults were not reflected in toggle state")
controls.Visuals.Callback(false)
assert(Config.HiddenTabs.Visuals==true and UIState.TabButtons.Visuals.Visible==false,"hiding Visuals did not update config and navigation button")
assert(UIState.ActiveTab=="Home" and selectedTabs[1]=="Home" and saved[1].ActiveTab=="Home","hiding the active tab did not restore Home before saving")
controls.Visuals.Callback(true)
assert(Config.HiddenTabs.Visuals==false and UIState.TabButtons.Visuals.Visible==true and UIState.ActiveTab=="Home","showing a tab did not restore its navigation button")
assert(#selectedTabs==1 and saved[2].HiddenTabs.Visuals==false,"showing a tab caused extra navigation or failed to persist")
controls.Movement.Callback(false)
assert(Config.HiddenTabs.Movement==true and UIState.TabButtons.Movement.Visible==false and UIState.ActiveTab=="Home","hiding a background tab changed the active tab or missed its state")
controls.Movement.Callback(true)
assert(Config.HiddenTabs.Movement==false and UIState.TabButtons.Movement.Visible==true and #saved==4,"showing a previously saved hidden tab did not restore and persist")
print("PASS hidden-tab toggles protect Home/Settings, persist state, update buttons, and return hidden active tabs to Home")