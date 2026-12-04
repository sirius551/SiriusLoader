local THEMES = {
 dark={Background="d-bg",Top="d-top",Sidebar="d-side",Element="d-element",ElementHover="d-hover",Text="d-text",SubText="d-sub"},
 light={Background="l-bg",Top="l-top",Sidebar="l-side",Element="l-element",ElementHover="l-hover",Text="l-text",SubText="l-sub"},
}
local Theme={Accent="accent",Background="d-bg",Top="d-top",Sidebar="d-side",Element="d-element",ElementHover="d-hover",Text="d-text",SubText="d-sub"}
local isLightTheme=false
local BgObjects={}
local ScreenGui, MainFrame=nil,nil
local SiriusThemeHooks, ToggleThemeRefreshers={},{}
local refreshTabsCount=0
local function RefreshTabs() refreshTabsCount += 1 end
local toggleFrame={Parent=true}
local hovered, toggleRowColor=true,"stale"
local oldTween={cancelled=false,Cancel=function(self) self.cancelled=true end}
local toggleColorTween=oldTween
local function refreshToggleColor()
 if toggleColorTween then pcall(function() toggleColorTween:Cancel() end) end
 toggleRowColor=hovered and (Theme.ElementHover.."+"..Theme.Accent) or Theme.Element
end
table.insert(ToggleThemeRefreshers,function()
 if not toggleFrame or not toggleFrame.Parent then return false end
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
assert(toggleRowColor=="l-hover+accent" and oldTween.cancelled,"hovered toggle retained stale theme/tween")
assert(refreshTabsCount==1 and #ToggleThemeRefreshers==1,"theme refresh did not refresh tabs or preserve live refresher")
print("PASS light theme refreshes hovered toggle and cancels stale tween")
hovered=false
ApplyFullTheme(false)
assert(not isLightTheme and Theme.Element=="d-element" and toggleRowColor=="d-element","dark palette did not restore idle toggle")
assert(refreshTabsCount==2,"dark theme must refresh tabs")
print("PASS dark theme refreshes idle toggle")
toggleFrame.Parent=false
table.insert(ToggleThemeRefreshers,function() error("isolated callback error") end)
ApplyFullTheme(true)
assert(#ToggleThemeRefreshers==0,"dead or throwing theme callbacks were not removed")
print("PASS dead and failing theme callbacks are isolated and removed")