local Config={AutoUpdateInterval=120}
local updateEnv={}
local saved,notifications={},{}
local function SaveConfig() table.insert(saved,Config.AutoUpdateInterval) end
local function Notify(...) table.insert(notifications,{...}) end
local updateIntervalButton
local UI_TABS={Settings={}}
function UI_TABS.Settings:Button(label,callback)
 updateIntervalButton={Text=label,Parent=true,Callback=callback}
 return updateIntervalButton
end
local updateIntervals = {
    {label = "Никогда", seconds = 0},
    {label = "1 минута", seconds = 60},
    {label = "2 минуты", seconds = 120},
    {label = "5 минут", seconds = 300},
    {label = "10 минут", seconds = 600},
    {label = "15 минут", seconds = 900},
    {label = "30 минут", seconds = 1800},
    {label = "1 час", seconds = 3600},
}
local configuredInterval = math.clamp(tonumber(Config.AutoUpdateInterval) or 120, 0, 3600)
local selectedIntervalIndex = 2
for i, option in ipairs(updateIntervals) do
    if option.seconds == configuredInterval then selectedIntervalIndex = i break end
end
updateEnv.SiriusUpdateInterval = updateIntervals[selectedIntervalIndex].seconds
local updateIntervalButton
local function updateIntervalLabel()
    local option = updateIntervals[selectedIntervalIndex]
    if updateIntervalButton and updateIntervalButton.Parent then
        updateIntervalButton.Text = "Интервал: " .. option.label
    end
end
updateIntervalButton = UI_TABS.Settings:Button("Интервал: " .. updateIntervals[selectedIntervalIndex].label, function()
    selectedIntervalIndex = selectedIntervalIndex % #updateIntervals + 1
    local option = updateIntervals[selectedIntervalIndex]
    updateEnv.SiriusUpdateInterval = option.seconds
    Config.AutoUpdateInterval = option.seconds
    SaveConfig()
    updateIntervalLabel()
    Notify("Автообновление", option.seconds == 0 and "Автоматические проверки отключены" or "Интервал: " .. option.label, 2, true)
end, true)



assert(selectedIntervalIndex==3 and updateEnv.SiriusUpdateInterval==120 and updateIntervalButton.Text:find(updateIntervals[3].label,1,true),"saved initial update interval did not seed runtime state and button label")
local expectedSequence={300,600,900,1800,3600,0,60,120}
for index,seconds in ipairs(expectedSequence) do
 updateIntervalButton.Callback()
 assert(Config.AutoUpdateInterval==seconds and updateEnv.SiriusUpdateInterval==seconds,"interval callback selected the wrong seconds at step "..index)
 assert(saved[index]==seconds,"interval callback saved the wrong configuration at step "..index)
 assert(updateIntervalButton.Text:find(updateIntervals[selectedIntervalIndex].label,1,true),"interval button label did not follow selection at step "..index)
 assert(type(notifications[index][2])=="string" and notifications[index][2]~="" and notifications[index][3]==2 and notifications[index][4]==true,"interval callback did not send visible feedback at step "..index)
end
assert(#saved==#expectedSequence and #notifications==#expectedSequence,"interval cycling produced an unexpected number of writes or notifications")
updateIntervalButton.Callback()
assert(Config.AutoUpdateInterval==300 and updateEnv.SiriusUpdateInterval==300 and #saved==9 and #notifications==9,"repeated interval cycle did not wrap to the next option")
print("PASS update interval callback cycles all source options, persists runtime state, refreshes label, and notifies")