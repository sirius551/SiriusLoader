local Config={ToggleKey="RightShift"}
local Listening=false
local nextCaptureStarts=true
local captures,notifications,saved,buttons,labels={},{},{},{},{}
local function HasValidMenuToggleKey() return type(Config.ToggleKey)=="string" and Config.ToggleKey~="" end
local function VisualText(_,english) return english end
local function SaveConfig() table.insert(saved,Config.ToggleKey) end
local function Notify(...) table.insert(notifications,{...}) end
local function BeginBindCapture(onKey,onTimeout)
 table.insert(captures,{onKey=onKey,onTimeout=onTimeout})
 if not nextCaptureStarts then Listening=false; return false end
 Listening=true
 return true
end
local UI_TABS={Settings={}}
function UI_TABS.Settings:Button(text,callback) local button={Text=text,Callback=callback,Parent=true}; table.insert(buttons,button); return button end
function UI_TABS.Settings:Label(text) table.insert(labels,{Text=text}) end
local isMobile=false
local keyBtn
local function MenuKeyDisplay()
    return (HasValidMenuToggleKey() and tostring(Config.ToggleKey) or VisualText("не назначена", "unassigned"))
end
local function MenuKeyButtonText()
    return VisualText("Клавиша меню: " .. MenuKeyDisplay() .. " (нажми, чтобы сменить)",
        "Menu key: " .. MenuKeyDisplay() .. " (click to change)")
end
if not isMobile then
    keyBtn = UI_TABS.Settings:Button(MenuKeyButtonText(), function()
        if Listening then return end
        keyBtn.Text = "Нажми клавишу (Esc/Backspace — очистить)..."
        local started = BeginBindCapture(function(keyName)
            Config.ToggleKey = keyName or ""
            keyBtn.Text = MenuKeyButtonText()
            SaveConfig()
        end, function()
            keyBtn.Text = MenuKeyButtonText()
            Notify("Клавиша меню", "Время ожидания истекло. Настрой клавишу ещё раз.", 3)
        end)
        if not started then keyBtn.Text = MenuKeyButtonText() end
    end, true)
else
    UI_TABS.Settings:Label("На телефоне меню открывается плавающей кнопкой.")
end

assert(#buttons==1 and #labels==0 and keyBtn==buttons[1] and keyBtn.Text:find("RightShift",1,true),"desktop menu-key button did not use saved key text")
keyBtn.Callback()
assert(Listening==true and #captures==1 and keyBtn.Text~=MenuKeyButtonText(),"button click did not begin capture and show listening text")
local waitingText=keyBtn.Text
keyBtn.Callback()
assert(#captures==1 and keyBtn.Text==waitingText,"overlapping button click started a second capture")
Listening=false
captures[1].onKey("K")
assert(Config.ToggleKey=="K" and keyBtn.Text==MenuKeyButtonText() and keyBtn.Text:find("K",1,true) and saved[1]=="K","captured key did not update display and save config")
keyBtn.Callback()
assert(Listening==true and #captures==2,"timeout scenario did not start capture")
Listening=false
captures[2].onTimeout()
assert(keyBtn.Text==MenuKeyButtonText() and keyBtn.Text:find("K",1,true) and #notifications==1 and #saved==1,"timeout did not restore prior display and notify without saving")
nextCaptureStarts=false
keyBtn.Callback()
assert(Listening==false and keyBtn.Text==MenuKeyButtonText() and #captures==3,"failed capture start did not restore the current button label")
nextCaptureStarts=true
keyBtn.Callback()
Listening=false
captures[4].onKey(nil)
assert(Config.ToggleKey=="" and keyBtn.Text:find("unassigned",1,true) and saved[2]=="" and #notifications==1,"clearing the key did not persist and show unassigned state")
print("PASS menu-key button capture wiring, overlap guard, key display, timeout, failed start, clear, and persistence")