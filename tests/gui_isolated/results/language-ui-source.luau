local Config={Language="en"}
local CONFIG_FILE="qa-config"
local HttpService={JSONEncode=function(_,config) return "language="..config.Language end}
local SetupCalls,Notifications,Writes={},{},{}
local function SetupLang(language) table.insert(SetupCalls,language) end
local function Notify(...) table.insert(Notifications,{...}) end
local writefile=function(path,payload) table.insert(Writes,{path=path,payload=payload}) end
local buttons={}
local UI_TABS={Settings={}}
function UI_TABS.Settings:Button(label,callback) table.insert(buttons,{label=label,Callback=callback}) end
UI_TABS.Settings:Button("Русский интерфейс", function()
    SetupLang("ru")
    Config.Language = "ru"
    pcall(function() if writefile then writefile(CONFIG_FILE, HttpService:JSONEncode(Config)) end end)
    Notify("Язык", "Интерфейс переключён на русский. Перезапусти скрипт для полного применения.", 4, true)
end, true)
UI_TABS.Settings:Button("English interface", function()
    SetupLang("en")
    Config.Language = "en"
    pcall(function() if writefile then writefile(CONFIG_FILE, HttpService:JSONEncode(Config)) end end)
    Notify("Language", "Interface switched to English. Restart the script to fully apply.", 4, true)
end, true)
assert(#buttons==2 and type(buttons[1].Callback)=="function" and type(buttons[2].Callback)=="function","RU/EN Settings buttons were not registered")
buttons[1].Callback()
assert(Config.Language=="ru" and SetupCalls[1]=="ru" and #Writes==1 and Writes[1].path==CONFIG_FILE and Writes[1].payload=="language=ru" and #Notifications==1,"Russian button did not apply and persist language state")
buttons[2].Callback()
assert(Config.Language=="en" and SetupCalls[2]=="en" and #Writes==2 and Writes[2].payload=="language=en" and #Notifications==2,"English button did not apply and persist language state")
local writesBeforeError=#Writes
writefile=function() error("controlled memory writer failure") end
buttons[1].Callback()
assert(Config.Language=="ru" and #Writes==writesBeforeError and #Notifications==3,"writer failure prevented language callback feedback or escaped its pcall")
writefile=nil
buttons[2].Callback()
assert(Config.Language=="en" and SetupCalls[4]=="en" and #Notifications==4,"missing writer should not block language selection/notification")
print("PASS RU/EN Settings callbacks, in-memory persistence, write error containment, and missing writer")