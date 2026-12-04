local THEMES = {
 dark={Background="d-bg",Top="d-top",Sidebar="d-side",Element="d-element",ElementHover="d-hover",Text="d-text",SubText="d-sub"},
 light={Background="l-bg",Top="l-top",Sidebar="l-side",Element="l-element",ElementHover="l-hover",Text="l-text",SubText="l-sub"},
}
local Theme={Accent="accent",Background="d-bg",Top="d-top",Sidebar="d-side",Element="d-element",ElementHover="d-hover",Text="d-text",SubText="d-sub"}
local isLightTheme=false
local BgObjects={}
local guiItems={
 {kind="TextLabel",TextColor3="d-text",BackgroundColor3="d-element",BackgroundTransparency=0.2},
 {kind="Frame",BackgroundColor3="d-bg",BackgroundTransparency=0.2},
 {kind="TextButton",TextColor3="custom-text",BackgroundColor3="accent",BackgroundTransparency=0.2},
 {kind="Frame",BackgroundColor3="d-hover",BackgroundTransparency=0.99},
}
for _,item in ipairs(guiItems) do item.IsA=function(self,class) return class==self.kind or class=="GuiObject" end end
local ScreenGui={Parent=true,GetDescendants=function() return guiItems end}
local MainFrame, WallpaperTint, WallpaperImage, TopBar, Sidebar, SearchBox={},{},{},{},{},{}
local Config={Transparency=0.3,WallpaperTransparency=0.25}
local dashboardMode=false
local Color3={fromRGB=function(r,g,b) return string.format("rgb-%d-%d-%d",r,g,b) end}
local themeHookCalls=0
local SiriusThemeHooks={RefreshSystemMonitorTheme=function() themeHookCalls+=1; error("controlled theme hook failure") end}
local ToggleThemeRefreshers={}
local refreshTabsCount=0
local function RefreshTabs() refreshTabsCount += 1 end
local backgroundRef={Parent=true,BackgroundColor3="old"}
table.insert(BgObjects,{backgroundRef,"BackgroundColor3","d-bg","l-bg"})
table.insert(BgObjects,{{Parent=false},"BackgroundColor3","dead","dead"})
local f={Parent=true}
local toggleStroke={}
local tHovered=true
local oldTween={cancelled=false,Cancel=function(self) self.cancelled=true end}
local oldStrokeTween={cancelled=false,Cancel=function(self) self.cancelled=true end}
local toggleColorTween,toggleStrokeTween=oldTween,oldStrokeTween
local Enum={EasingStyle={Quint={},Quad={}},EasingDirection={Out={}}}
local function Tween(target,duration,properties)
 local tween={cancelled=false,Cancel=function(self) self.cancelled=true end}
 for property,value in pairs(properties) do target[property]=value end
 return tween
end
local function refreshToggleColor()
            if not f or not f.Parent then return end
            if toggleColorTween then pcall(function() toggleColorTween:Cancel() end) end
            if toggleStrokeTween then pcall(function() toggleStrokeTween:Cancel() end) end
            local idleToggleColor = dashboardMode and Theme.ElementHover or Theme.Element
            local hoverToggleColor = dashboardMode and Theme.ElementHover:Lerp(Theme.Accent, 0.12) or Theme.ElementHover
            toggleColorTween = Tween(f, 0.18, {
                BackgroundColor3 = tHovered and hoverToggleColor or idleToggleColor,
                BackgroundTransparency = dashboardMode and 0 or (tHovered and 0.035 or 0.10),
            }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            toggleStrokeTween = Tween(toggleStroke, 0.18, {
                Color = tHovered and Theme.Accent or Theme.ElementHover,
                Transparency = tHovered and 0.30 or (dashboardMode and 0.78 or 0.62),
            }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        end
        table.insert(ToggleThemeRefreshers, function()
            if not f or not f.Parent then return false end
            refreshToggleColor()
            return true
        end)
local function ApplyFullTheme(light)
    local previousText = Theme.Text
    local previousSubText = Theme.SubText
    isLightTheme = light
    local t = light and THEMES.light or THEMES.dark
    Theme.Background, Theme.Top = t.Background, t.Top
    Theme.Sidebar, Theme.Element = t.Sidebar, t.Element
    Theme.ElementHover, Theme.Text = t.ElementHover, t.Text
    Theme.SubText = t.SubText
    for i = #BgObjects, 1, -1 do
        local e = BgObjects[i]
        if e[1] and e[1].Parent then
            e[1][e[2]] = light and e[4] or e[3]
        else
            table.remove(BgObjects, i)
        end
    end

    -- Repaint neutral UI surfaces and text.
    -- Используем luminance (яркость) вместо saturation — надёжнее определяет
    -- нейтральные элементы (Element, ElementHover, Background оттенки).
    -- Accent-цвета имеют высокую насыщенность и не попадут под перекраску.
    if ScreenGui and ScreenGui.Parent then
        local darkElem  = THEMES.dark.Element
        local lightElem = THEMES.light.Element
        local darkHover  = THEMES.dark.ElementHover
        local lightHover = THEMES.light.ElementHover

        -- Множество нейтральных цветов обеих тем — если BackgroundColor3 совпадает
        -- с одним из них, перекрашиваем на актуальный аналог.
        local neutralMap = {
            [darkElem]  = {dark = darkElem,  light = lightElem},
            [lightElem] = {dark = darkElem,  light = lightElem},
            [darkHover] = {dark = darkHover, light = lightHover},
            [lightHover]= {dark = darkHover, light = lightHover},
            [THEMES.dark.Background]  = {dark = THEMES.dark.Background,  light = THEMES.light.Background},
            [THEMES.light.Background] = {dark = THEMES.dark.Background,  light = THEMES.light.Background},
            [THEMES.dark.Top]  = {dark = THEMES.dark.Top,  light = THEMES.light.Top},
            [THEMES.light.Top] = {dark = THEMES.dark.Top,  light = THEMES.light.Top},
            [THEMES.dark.Sidebar]  = {dark = THEMES.dark.Sidebar,  light = THEMES.light.Sidebar},
            [THEMES.light.Sidebar] = {dark = THEMES.dark.Sidebar,  light = THEMES.light.Sidebar},
        }

        local darkText = THEMES.dark.Text
        local lightText = THEMES.light.Text
        local darkSubText = THEMES.dark.SubText
        local lightSubText = THEMES.light.SubText
        local textMap = {
            [darkText] = {dark = darkText, light = lightText},
            [lightText] = {dark = darkText, light = lightText},
            [darkSubText] = {dark = darkSubText, light = lightSubText},
            [lightSubText] = {dark = darkSubText, light = lightSubText},
            [previousText] = {dark = darkText, light = lightText},
            [previousSubText] = {dark = darkSubText, light = lightSubText},
        }
        for _, obj in ipairs(ScreenGui:GetDescendants()) do
            -- Меняем только цвета текста, которые принадлежат нейтральной теме.
            -- Акценты, статусы, цвета ESP и пользовательские цвета остаются нетронутыми.
            if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                local textEntry = textMap[obj.TextColor3]
                if textEntry then obj.TextColor3 = light and textEntry.light or textEntry.dark end
            end

            if obj:IsA("GuiObject") and obj.BackgroundTransparency < 0.95 then
                local entry = neutralMap[obj.BackgroundColor3]
                if entry then obj.BackgroundColor3 = light and entry.light or entry.dark end
            end
        end
    end

    -- Make light mode intentionally opaque and remove the game scene from behind controls.
    if MainFrame then
        local transparency = math.clamp(tonumber(Config.Transparency) or 0, 0, 0.85)
        MainFrame.BackgroundTransparency = transparency
        WallpaperTint.BackgroundColor3 = light and Color3.fromRGB(242, 245, 251) or THEMES.dark.Background
        WallpaperTint.BackgroundTransparency = math.clamp(0.42 + transparency * 0.5, 0.42, 0.9)
        WallpaperImage.ImageTransparency = light and 1 or math.clamp(tonumber(Config.WallpaperTransparency) or 0.15, 0, 0.9)
        TopBar.BackgroundTransparency = light and 0 or (dashboardMode and 0.12 or 0.04)
        Sidebar.BackgroundTransparency = light and 0 or (dashboardMode and 0 or 0.12)
        SearchBox.BackgroundTransparency = light and 0 or (dashboardMode and 0 or 0.04)
    end
    -- Перекрашиваем таб-кнопки через RefreshTabs чтобы активный таб
    -- и SubText получили правильные цвета для новой темы.
    RefreshTabs()
    -- A hover tween can finish after the palette changes and repaint the old theme color.
    for i = #ToggleThemeRefreshers, 1, -1 do
        local refresh = ToggleThemeRefreshers[i]
        local ok, alive = pcall(refresh)
        if not ok or alive == false then table.remove(ToggleThemeRefreshers, i) end
    end
    if SiriusThemeHooks.RefreshSystemMonitorTheme then
        pcall(SiriusThemeHooks.RefreshSystemMonitorTheme)
    end
end
ApplyFullTheme(true)
assert(isLightTheme and Theme.Element=="l-element" and Theme.Text=="l-text","light palette was not applied")
assert(f.BackgroundColor3=="l-hover" and f.BackgroundTransparency==0.035 and toggleStroke.Color=="accent" and toggleStroke.Transparency==0.30 and oldTween.cancelled and oldStrokeTween.cancelled,"hovered toggle retained stale theme/tween")
assert(refreshTabsCount==1 and #ToggleThemeRefreshers==1,"theme refresh did not refresh tabs or preserve live refresher")
assert(guiItems[1].TextColor3=="l-text" and guiItems[1].BackgroundColor3=="l-element" and guiItems[2].BackgroundColor3=="l-bg","light theme did not repaint neutral text/surfaces")
assert(guiItems[3].TextColor3=="custom-text" and guiItems[3].BackgroundColor3=="accent" and guiItems[4].BackgroundColor3=="d-hover","custom, accent, or transparent colors were repainted")
assert(MainFrame.BackgroundTransparency==0.3 and WallpaperTint.BackgroundColor3=="rgb-242-245-251" and WallpaperTint.BackgroundTransparency==0.57 and WallpaperImage.ImageTransparency==1,"light window surface values are incorrect")
assert(TopBar.BackgroundTransparency==0 and Sidebar.BackgroundTransparency==0 and SearchBox.BackgroundTransparency==0 and backgroundRef.BackgroundColor3=="l-bg" and #BgObjects==1 and themeHookCalls==1,"light auxiliary surfaces, background refs, or hook behavior is incorrect")
print("PASS light theme repaints neutral GUI, preserves custom colors, and updates window surfaces")
tHovered=false
ApplyFullTheme(false)
assert(not isLightTheme and Theme.Element=="d-element" and f.BackgroundColor3=="d-element" and f.BackgroundTransparency==0.10 and toggleStroke.Color=="d-hover" and toggleStroke.Transparency==0.62,"dark palette did not restore idle toggle")
assert(refreshTabsCount==2 and guiItems[1].TextColor3=="d-text" and guiItems[2].BackgroundColor3=="d-bg" and guiItems[1].BackgroundColor3=="d-element","dark theme did not restore neutral GUI colors")
assert(WallpaperTint.BackgroundColor3=="d-bg" and WallpaperImage.ImageTransparency==0.25 and TopBar.BackgroundTransparency==0.04 and Sidebar.BackgroundTransparency==0.12 and SearchBox.BackgroundTransparency==0.04,"dark window surface values are incorrect")
assert(themeHookCalls==2,"theme hook should be called and its controlled error contained")
print("PASS dark theme restores neutral colors and updates window surfaces")
f.Parent=false
table.insert(ToggleThemeRefreshers,function() error("isolated callback error") end)
ApplyFullTheme(true)
assert(#ToggleThemeRefreshers==0,"dead or throwing theme callbacks were not removed")
assert(themeHookCalls==3,"throwing theme hook interrupted later theme updates")
print("PASS dead and failing theme callbacks are isolated and removed")