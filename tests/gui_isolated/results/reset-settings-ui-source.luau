local Config={Transparency=0.6,Scale=0.8,Notifications=false,ToggleKey="bad",LightTheme=true,InterfaceStyle="classic",InterfaceStyleVersion=1,MenuAnimation="fade",MenuAnimationMode="minimal",MenuBlurEnabled=false,MenuBlurSize=49,AutoUpdateInterval=30,BindHUDEnabled=true,HiddenTabs={Visuals=true},SectionOrder={"old"},AccentMode="gradient",GradientSpeed=8,GradientA={1,2,3},GradientB={4,5,6},GradientOpacity=0.3,WallpaperId="123",WallpaperSpriteId="456",WallpaperTransparency=0.7,WallpaperFilePath="old.png",WallpaperFileAnimated=true,WallpaperFPS=24,WallpaperFrames=8,WallpaperColumns=2,MenuWidth=700,MenuHeight=500}
local uiVisible=true
local function clone(source) local result={} for k,v in pairs(source) do result[k]=type(v)=="table" and clone(v) or v end return result end
local saved,notifications,themeCalls,blurCalls,applyWallpaperCalls,stopHudCalls,refreshAccentCalls,updateIntervalCalls,deferred,tweens,accentCalls={},{},{},{},0,0,0,0,{}, {},{}
local function SaveConfig() table.insert(saved,clone(Config)) end
local function Notify(...) table.insert(notifications,{...}) end
local function ApplyFullTheme(light) table.insert(themeCalls,light) end
local function StopBindHUD() stopHudCalls+=1 end
local function SetMenuBlur(visible) table.insert(blurCalls,{visible=visible,enabled=Config.MenuBlurEnabled,size=Config.MenuBlurSize}) end
local function updateIntervalLabel() updateIntervalCalls+=1 end
local function refreshAccentMode() refreshAccentCalls+=1 end
local function accentModeLabel(mode) return mode=="solid" and "Solid" or mode end
local function ApplyWallpaper() applyWallpaperCalls+=1 end
local function ApplyAccent(color,save) table.insert(accentCalls,{color=color,save=save}) end
local function MenuKeyButtonText() return Config.ToggleKey end
local function ClampFrameToScreen(frame) frame.Clamped=true end
local function Tween(object,duration,properties) table.insert(tweens,{object=object,duration=duration,properties=properties}) end
local task={defer=function(callback) table.insert(deferred,callback) end}
local UDim2={new=function(...) return {...} end}
local function makeControl(name)
 local control={Name=name,Value="old",Calls={}}
 function control:Set(value,silent) self.Value=value; table.insert(self.Calls,{value=value,silent=silent}) end
 return control
end
local lightThemeToggle=makeControl("lightTheme")
local notificationsToggle=makeControl("notifications")
local animationProfileControl=makeControl("animationProfile")
local menuBlurToggle=makeControl("menuBlurToggle")
local menuBlurSlider=makeControl("menuBlurSlider")
local wallpaperAnimatedToggle=makeControl("wallpaperAnimated")
local gradientSpeedSlider=makeControl("gradientSpeed")
local sT,sS,sWp,sFps,sR,sG,sB,sW,sH=makeControl("transparency"),makeControl("scale"),makeControl("wallpaperTransparency"),makeControl("wallpaperFps"),makeControl("red"),makeControl("green"),makeControl("blue"),makeControl("width"),makeControl("height")
local uiStyleStatus={Text=""}
local updateMenuAnimationCalls=0
local function updateMenuAnimationButton() updateMenuAnimationCalls+=1 end
local hiddenTabToggles={Visuals=makeControl("hiddenVisuals")}
local UIState={TabButtons={Visuals={Parent=true,Visible=false},Hidden={Parent=false,Visible=false}}}
local tabButtonStateBefore=UIState.TabButtons.Hidden.Visible
local selectedIntervalIndex=9
local updateEnv={SiriusUpdateInterval=30}
local MovementState={AccentState={accentMode="gradient",gradientSpeed=8,gradientA={1,2,3},gradientB={4,5,6},refreshAccentMode=refreshAccentMode}}
local accentModeButton={Parent=true,Text="old"}
local gradABox,gradBBox={Text="old"},{Text="old"}
local WallpaperTint={BackgroundTransparency=0}
local WallpaperImage={Image="old",ImageTransparency=0}
local wallpaperFileBox,wallpaperBox,spriteBox={Text="old"},{Text="old"},{Text="old"}
local MainFrame={BackgroundTransparency=1}
local MainScale={Scale=0.5}
local presets={{"Default",{r=114,g=137,b=218}}}
local menuBlurDefaultsVersion=0
local isMobile=false
local desktopBounds={maxWidth=920,maxHeight=610}
local mobileDefaultWidth,mobileDefaultHeight=360,640
local mobileMaxWidth,mobileMinWidth,mobileMaxHeight,mobileMinHeight=420,320,700,400
local bootViewport={Y=800}
local menuWidthMinimum=420
local frameWidth,frameHeight=600,400
local keyBtn={Text="old"}
local buttons={}
local UI_TABS={Settings={}}
function UI_TABS.Settings:Button(label,callback,disabled) local button={Label=label,Callback=callback,Disabled=disabled}; table.insert(buttons,button); return button end
UI_TABS.Settings:Button("Сбросить настройки", function()
    Config.Transparency, Config.Scale, Config.Notifications, Config.ToggleKey = 0, 1, true, "RightShift"
    Config.LightTheme = false
    if lightThemeToggle then lightThemeToggle:Set(false, true) end
    if notificationsToggle then notificationsToggle:Set(true, true) end
    ApplyFullTheme(false)
    Config.InterfaceStyle = "dashboard"
    Config.InterfaceStyleVersion = 4
    if uiStyleStatus then uiStyleStatus.Text = "Выбранный стиль: Dashboard · нужен перезапуск" end
    Config.MenuAnimation = "book"
    updateMenuAnimationButton()
    Config.MenuAnimationMode = "smooth"
    if animationProfileControl then animationProfileControl:Set("smooth", true) end
    Config.MenuBlurEnabled, Config.MenuBlurSize = true, 16
    Config.MenuBlurDefaultsVersion = 2
    Config.AutoUpdateInterval = 120
    Config.BindHUDEnabled = false
    StopBindHUD()
    Config.HiddenTabs = {}
    Config.SectionOrder = {}
    for tabName, tabButton in pairs(UIState.TabButtons) do
        if tabButton and tabButton.Parent then tabButton.Visible = true end
        if hiddenTabToggles[tabName] then hiddenTabToggles[tabName]:Set(true, true) end
    end
    selectedIntervalIndex = 2
    updateEnv.SiriusUpdateInterval = 120
    updateIntervalLabel()
    MovementState.AccentState.accentMode = "solid"
    MovementState.AccentState.gradientSpeed = 1
    MovementState.AccentState.gradientA = {114, 137, 218}
    MovementState.AccentState.gradientB = {114, 137, 218}
    Config.AccentMode = "solid"
    Config.GradientSpeed = 1
    Config.GradientA = {114, 137, 218}
    Config.GradientB = {114, 137, 218}
    Config.GradientOpacity = 1
    gradABox.Text = "#7289DA"
    gradBBox.Text = "#7289DA"
    if accentModeButton and accentModeButton.Parent then accentModeButton.Text = "Режим акцента: " .. accentModeLabel("solid") end
    if gradientSpeedSlider then gradientSpeedSlider:Set(1, true) end
    if MovementState.AccentState.refreshAccentMode then MovementState.AccentState.refreshAccentMode() end
    menuBlurToggle:Set(true, true)
    menuBlurSlider:Set(16, true)
    SetMenuBlur(uiVisible)
    Config.WallpaperId, Config.WallpaperSpriteId, Config.WallpaperTransparency = "", "", 0.15
    Config.WallpaperFilePath = ""
    Config.WallpaperFileAnimated = false
    if wallpaperAnimatedToggle then wallpaperAnimatedToggle:Set(false, true) end
    Config.MenuWidth = isMobile and mobileDefaultWidth or math.clamp(math.min(920, desktopBounds.maxWidth), 420, desktopBounds.maxWidth)
    Config.MenuHeight = isMobile and mobileDefaultHeight or math.clamp(math.min(610, desktopBounds.maxHeight), 340, desktopBounds.maxHeight)
    frameWidth = isMobile and math.clamp(math.min(Config.MenuWidth, mobileMaxWidth), mobileMinWidth, mobileMaxWidth) or Config.MenuWidth
    frameHeight = isMobile and math.clamp(math.min(math.max(Config.MenuHeight, math.floor(bootViewport.Y * 0.78)), mobileMaxHeight), mobileMinHeight, mobileMaxHeight) or Config.MenuHeight
    Config.WallpaperFPS, Config.WallpaperFrames, Config.WallpaperColumns = 12, 16, 4
    MainFrame.BackgroundTransparency, MainScale.Scale = Config.Transparency, 1
    WallpaperTint.BackgroundTransparency = math.clamp(0.42 + Config.Transparency * 0.5, 0.42, 0.9)
    WallpaperImage.Image = ""
    WallpaperImage.ImageTransparency = Config.WallpaperTransparency
    ApplyWallpaper()
    wallpaperFileBox.Text = ""
    wallpaperBox.Text = ""
    spriteBox.Text = ""
    sT:Set(0, true) sS:Set(1, true)
    sWp:Set(0.15, true)
    sFps:Set(12, true)
    ApplyAccent(presets[1][2], true)
    sR:Set(114) sG:Set(137) sB:Set(218)
    sW:Set(math.max(frameWidth, menuWidthMinimum)) sH:Set(frameHeight)
    Tween(MainFrame, 0.2, {Size = UDim2.new(0, frameWidth, 0, frameHeight)})
    task.defer(function() ClampFrameToScreen(MainFrame) end)
    if keyBtn then keyBtn.Text = MenuKeyButtonText() end
    SaveConfig()
    Notify("Настройки", "Сброшено. Перезапусти скрипт, чтобы применить стиль Dashboard.", 4, true)
end, true)
assert(#buttons==1 and type(buttons[1].Callback)=="function","Reset Settings button was not registered")
buttons[1].Callback()
assert(Config.Transparency==0 and Config.Scale==1 and Config.Notifications==true and Config.ToggleKey=="RightShift" and Config.LightTheme==false,"core interface settings were not restored")
assert(Config.InterfaceStyle=="dashboard" and Config.InterfaceStyleVersion==4 and Config.MenuAnimation=="book" and Config.MenuAnimationMode=="smooth","style and animation defaults were not restored")
assert(Config.MenuBlurEnabled==true and Config.MenuBlurSize==16 and Config.AutoUpdateInterval==120 and Config.BindHUDEnabled==false,"blur, update, or bind-HUD settings were not restored")
assert(next(Config.HiddenTabs)==nil and next(Config.SectionOrder)==nil,"hidden tabs or section order were not cleared")
assert(Config.AccentMode=="solid" and Config.GradientSpeed==1 and Config.GradientOpacity==1 and Config.GradientA[1]==114 and Config.GradientB[3]==218,"accent defaults were not restored")
assert(Config.WallpaperId=="" and Config.WallpaperSpriteId=="" and Config.WallpaperFilePath=="" and Config.WallpaperFileAnimated==false and Config.WallpaperTransparency==0.15,"wallpaper settings were not restored")
assert(Config.WallpaperFPS==12 and Config.WallpaperFrames==16 and Config.WallpaperColumns==4,"wallpaper animation defaults were not restored")
assert(Config.MenuWidth==920 and Config.MenuHeight==610 and frameWidth==920 and frameHeight==610,"desktop size defaults or layout variables were not restored")
assert(UIState.TabButtons.Visuals.Visible==true and UIState.TabButtons.Hidden.Visible==tabButtonStateBefore,"tab visibility reset did not respect existing tab-button parents")
assert(#themeCalls==1 and themeCalls[1]==false and lightThemeToggle.Value==false and notificationsToggle.Value==true,"theme/notification controls were not silently reset")
assert(animationProfileControl.Value=="smooth" and menuBlurToggle.Value==true and menuBlurSlider.Value==16 and wallpaperAnimatedToggle.Value==false and gradientSpeedSlider.Value==1,"settings widgets did not receive reset values")
assert(sT.Value==0 and sS.Value==1 and sWp.Value==0.15 and sFps.Value==12 and sR.Value==114 and sG.Value==137 and sB.Value==218 and sW.Value==920 and sH.Value==610,"sliders did not receive reset values")
assert(gradABox.Text=="#7289DA" and gradBBox.Text=="#7289DA" and accentModeButton.Text:find("Solid",1,true) and keyBtn.Text=="RightShift","input/button labels were not reset")
assert(#blurCalls==1 and blurCalls[1].visible==true and blurCalls[1].enabled==true and blurCalls[1].size==16,"blur helper did not receive reset state")
assert(applyWallpaperCalls==1 and stopHudCalls==1 and refreshAccentCalls==1 and updateIntervalCalls==1 and updateMenuAnimationCalls==1,"reset did not refresh dependent UI safely")
assert(selectedIntervalIndex==2 and updateEnv.SiriusUpdateInterval==120,"update interval state was not restored")
assert(#accentCalls==1 and accentCalls[1].color==presets[1][2] and accentCalls[1].save==true,"accent refresh did not receive the default preset")
assert(#tweens==1 and tweens[1].duration==0.2 and tweens[1].properties.Size[2]==920 and tweens[1].properties.Size[4]==610,"menu resize tween did not target reset geometry")
assert(#deferred==1 and #saved==1 and saved[1].Transparency==0 and saved[1].InterfaceStyle=="dashboard" and #notifications==1,"reset did not schedule clamp, persist defaults, and notify")
deferred[1]()
assert(MainFrame.Clamped==true,"deferred screen clamp did not run")
buttons[1].Callback()
assert(#saved==2 and #notifications==2 and Config.MenuWidth==920 and Config.InterfaceStyle=="dashboard","repeated reset accumulated errors or changed defaults")
print("PASS Reset Settings callback restores config, controls, labels, tabs, safe UI effects, persistence, and repeat state")