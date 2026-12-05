local Listening=false
local timers, warnings={},{}
local unloadCallback=nil
local signal={Connections={}}
function signal:Connect(callback)
 local connection={Connected=true,Callback=callback}
 function connection:Disconnect() self.Connected=false end
 table.insert(self.Connections,connection)
 return connection
end
function signal:Fire(input)
 for _,connection in ipairs(self.Connections) do
  if connection.Connected then connection.Callback(input) end
 end
end
local Enum={UserInputType={Keyboard="keyboard",MouseButton1="mouse"}}
local UIS={InputBegan=signal}
local task={delay=function(_,callback) table.insert(timers,callback) end}
local function warn(message) table.insert(warnings,tostring(message)) end
local function OnUnload(callback) unloadCallback=callback end
local bindCaptureConnection = nil
local bindCaptureToken = 0
local function StopBindCapture()
    bindCaptureToken += 1
    if bindCaptureConnection then
        pcall(function() bindCaptureConnection:Disconnect() end)
        bindCaptureConnection = nil
    end
    Listening = false
end
OnUnload(StopBindCapture)

local function BeginBindCapture(onKey, onTimeout, allowedModifierKeys)
    if Listening then return false end
    StopBindCapture()
    Listening = true
    bindCaptureToken += 1
    local token = bindCaptureToken
    bindCaptureConnection = UIS.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local keyName = input.KeyCode.Name
        local isModifierKey = keyName == "LeftControl" or keyName == "RightControl"
            or keyName == "LeftShift" or keyName == "RightShift"
            or keyName == "LeftAlt" or keyName == "RightAlt"
        local explicitlyAllowed = type(allowedModifierKeys) == "table"
            and allowedModifierKeys[keyName] == true
        if keyName == "Unknown" or (isModifierKey and not explicitlyAllowed) then return end
        local capturedKey
        if keyName ~= "Escape" and keyName ~= "Backspace" then
            capturedKey = keyName
        end
        StopBindCapture()
        local ok, err = pcall(onKey, capturedKey, keyName)
        if not ok then
            warn("[SiriusLoader Bind Capture] " .. tostring(err))
            if onTimeout then pcall(onTimeout) end
        end
    end)
    task.delay(12, function()
        if bindCaptureToken ~= token or not Listening then return end
        StopBindCapture()
        if onTimeout then pcall(onTimeout) end
    end)
    return true
end
local captured,timeoutCount={},0
assert(BeginBindCapture(function(...) table.insert(captured,{...}) end,function() timeoutCount+=1 end)==true and Listening,"capture did not start")
local firstTimer=timers[1]
assert(BeginBindCapture(function() error("overlap should not start") end)==false and #signal.Connections==1,"overlapping capture should be rejected")
signal:Fire({UserInputType=Enum.UserInputType.MouseButton1,KeyCode={Name="K"}})
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="Unknown"}})
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="LeftShift"}})
assert(Listening and #captured==0 and signal.Connections[1].Connected,"non-keyboard, Unknown, or disallowed modifier ended capture")
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="K"}})
assert(not Listening and not signal.Connections[1].Connected and #captured==1 and captured[1][1]=="K" and captured[1][2]=="K","valid key was not captured and disconnected")
firstTimer()
assert(timeoutCount==0 and #captured==1,"stale timeout changed a completed capture")
print("PASS bind capture rejects invalid input, prevents overlap, captures one key, and ignores stale timeout")

assert(BeginBindCapture(function(...) table.insert(captured,{...}) end,nil,{LeftControl=true}),"explicit modifier capture did not start")
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="LeftControl"}})
assert(captured[2][1]=="LeftControl" and captured[2][2]=="LeftControl" and not Listening,"explicitly allowed modifier key was not captured")
assert(BeginBindCapture(function(...) table.insert(captured,{...}) end),"Escape capture did not start")
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="Escape"}})
assert(captured[3][1]==nil and captured[3][2]=="Escape" and not Listening,"Escape should report a nil key to clear the bind")
assert(BeginBindCapture(function(...) table.insert(captured,{...}) end),"Backspace capture did not start")
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="Backspace"}})
assert(captured[4][1]==nil and captured[4][2]=="Backspace" and not Listening,"Backspace should report a nil key to clear the bind")
print("PASS explicitly allowed modifier capture and Escape/Backspace clearing")

assert(BeginBindCapture(function() end,function() timeoutCount+=1 end),"timeout capture did not start")
timers[#timers]()
assert(not Listening and timeoutCount==1 and not signal.Connections[#signal.Connections].Connected,"active capture timeout did not stop/listen once")
assert(BeginBindCapture(function() error("controlled captured callback failure") end,function() timeoutCount+=1 end),"error-path capture did not start")
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="E"}})
assert(not Listening and timeoutCount==2 and #warnings==1 and not signal.Connections[#signal.Connections].Connected,"captured callback failure did not warn and restore UI through timeout callback")
assert(BeginBindCapture(function() end),"unload cleanup capture did not start")
unloadCallback()
assert(not Listening and not signal.Connections[#signal.Connections].Connected,"registered unload cleanup did not disconnect active capture")
StopBindCapture()
assert(not Listening,"repeated StopBindCapture should remain stopped")
print("PASS timeout, callback failure, unload cleanup, and repeated stop")