local Config={InterfaceStyle="classic",InterfaceStyleVersion=3}
local dashboardMode=false
local buttons,labels,saved,notifications={},{},{},{}
local function SaveConfig() table.insert(saved,{Style=Config.InterfaceStyle,Version=Config.InterfaceStyleVersion}) end
local function Notify(...) table.insert(notifications,{...}) end
local UI_TABS={Settings={}}
function UI_TABS.Settings:Section() end
function UI_TABS.Settings:Button(label,callback) local button={Text=label,Callback=callback}; table.insert(buttons,button); return button end
function UI_TABS.Settings:Label(text) local label={Text=text}; table.insert(labels,label); return label end
local uiStyleStatus
UI_TABS.Settings:Button("Dashboard · карточки и боковая навигация", function()
    Config.InterfaceStyle = "dashboard"
    Config.InterfaceStyleVersion = 4
    if uiStyleStatus then uiStyleStatus.Text = "Выбранный стиль: Dashboard · нужен перезапуск" end
    SaveConfig()
    Notify("Стиль интерфейса", "Dashboard сохранён. Перезапусти SiriusLoader для применения.", 4, true)
end, true)
UI_TABS.Settings:Button("Classic · прежний компактный вид", function()
    Config.InterfaceStyle = "classic"
    Config.InterfaceStyleVersion = 4
    if uiStyleStatus then uiStyleStatus.Text = "Выбранный стиль: Classic · нужен перезапуск" end
    SaveConfig()
    Notify("Стиль интерфейса", "Классический стиль сохранён. Перезапусти SiriusLoader для применения.", 4, true)
end, true)
uiStyleStatus = UI_TABS.Settings:Label("Текущий стиль: " .. (dashboardMode and "Dashboard" or "Classic"))


assert(#buttons==2 and #labels==1,"Dashboard/Classic buttons or style label were not created")
assert(buttons[1].Text:find("Dashboard",1,true) and buttons[2].Text:find("Classic",1,true),"style button labels are mismatched")
local status=labels[1]
assert(status.Text:find("Classic",1,true),"initial style status did not reflect the selected Classic mode")
buttons[1].Callback()
assert(Config.InterfaceStyle=="dashboard" and Config.InterfaceStyleVersion==4 and saved[1].Style=="dashboard" and saved[1].Version==4,"Dashboard click did not set and persist the versioned style")
assert(status.Text:find("Dashboard",1,true) and #notifications==1 and notifications[1][2]:find("Dashboard",1,true),"Dashboard click did not refresh status and notify")
buttons[2].Callback()
assert(Config.InterfaceStyle=="classic" and Config.InterfaceStyleVersion==4 and saved[2].Style=="classic" and saved[2].Version==4,"Classic click did not set and persist the versioned style")
assert(status.Text:find("Classic",1,true) and #notifications==2,"Classic click did not refresh status and notify")
buttons[2].Callback()
assert(#saved==3 and #notifications==3 and saved[3].Style=="classic","repeated style click did not remain stable")
print("PASS Dashboard/Classic buttons update style version, status label, persistence, notification, and repeat")