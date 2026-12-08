local Theme={Accent="old"}
local Config={Accent={0,0,0}}
local liveAccent={Parent=true,TextColor3="old"}
local deadAccent={Parent=false,TextColor3="stale"}
local UILists={AccentObjects={{liveAccent,"TextColor3"},{deadAccent,"TextColor3"}}}
local UIState={Tabs={First={Page={ScrollBarImageColor3="old"}},Second={Page={ScrollBarImageColor3="old"}}}}
local renderCalls,refreshCalls,saveCalls,hookCalls=0,0,0,0
local warnings={}
local Toggles={
 {Render=function() renderCalls+=1 end},
 {Render=function() renderCalls+=1; error("controlled toggle render failure") end},
 {Render=function() renderCalls+=1 end},
}
local function warn(message) table.insert(warnings,message) end
local function RefreshTabs() refreshCalls+=1 end
local function SaveConfig() saveCalls+=1 end
local SiriusThemeHooks={RefreshSystemMonitorTheme=function() hookCalls+=1; error("controlled theme hook failure") end}
local function ApplyAccent(color, save)
    Theme.Accent = color
    Config.Accent = {math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5)}
    for i = #UILists.AccentObjects, 1, -1 do
        local o = UILists.AccentObjects[i]
        if o[1] and o[1].Parent then
            o[1][o[2]] = color
        else
            table.remove(UILists.AccentObjects, i)
        end
    end
    for _, t in pairs(UIState.Tabs) do t.Page.ScrollBarImageColor3 = color end
    for _, tg in ipairs(Toggles) do
        local ok, err = pcall(tg.Render)
        if not ok then warn("[SiriusLoader Accent Error] " .. tostring(err)) end
    end
    RefreshTabs()
    if SiriusThemeHooks.RefreshSystemMonitorTheme then
        pcall(SiriusThemeHooks.RefreshSystemMonitorTheme)
    end
    if save then SaveConfig() end
end

-- ==================== ОТКРЫТИЕ / ЗАКРЫТИЕ / СВОРАЧИВАНИЕ ====================
local accent={R=0.5,G=0.25,B=1}
local ok=pcall(function() ApplyAccent(accent,true) end)
assert(ok,"ApplyAccent propagated a toggle callback failure")
assert(Theme.Accent==accent and Config.Accent[1]==128 and Config.Accent[2]==64 and Config.Accent[3]==255,"accent/config state was not updated")
assert(liveAccent.TextColor3==accent and #UILists.AccentObjects==1,"accent properties or stale object cleanup failed")
assert(UIState.Tabs.First.Page.ScrollBarImageColor3==accent and UIState.Tabs.Second.Page.ScrollBarImageColor3==accent,"tab scrollbars were not refreshed")
assert(renderCalls==3 and refreshCalls==1 and saveCalls==1 and hookCalls==1,"callback failure prevented later refresh/save work")
assert(#warnings==1,"failed toggle render was not reported")
print("PASS accent update contains callback failures and completes refresh/save")

ApplyAccent(accent,false)
assert(renderCalls==6 and refreshCalls==2 and saveCalls==1 and hookCalls==2,"repeated accent update had incorrect side effects")
assert(#UILists.AccentObjects==1 and Config.Accent[1]==128,"repeated update changed stable state")
print("PASS repeated accent update is stable and honors save flag")