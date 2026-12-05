local function signal()
 local value={Callbacks={}}
 function value:Connect(callback) table.insert(self.Callbacks,callback) end
 function value:Fire() for _,callback in ipairs(self.Callbacks) do callback() end end
 return value
end
local Config={Binds={safe="Ctrl+K"},BindModes={safe="Toggle"}}
local Actions,BindToggleObjects,HeldBinds,PinnedWidgets={},{},{},{}
local actionCalls=0
local isMobile=false
local Enum={Font={GothamBold="bold"},TextTruncate={AtEnd="end"},KeyCode={K="K",E="E",LeftControl="LeftControl",RightControl="RightControl",LeftShift="LeftShift",RightShift="RightShift",LeftAlt="LeftAlt",RightAlt="RightAlt"}}
local UDim2={new=function(...) return {...} end}
local Vector2={new=function(...) return {...} end}
local Color3={fromRGB=function(...) return {...} end,new=function(...) return {...} end}
local Theme={SubText="sub",Top="top",Text="text",Accent="accent"}
local Unloading=false
local Listening=false
local deferred,saves,notices,made={},{},{},{}
local task={defer=function(callback) table.insert(deferred,callback) end}
local function flushDeferred() local pending=deferred deferred={} for _,callback in ipairs(pending) do callback() end end
local function SaveConfig() saves[#saves+1]=true end
local function Notify(...) notices[#notices+1]={...} end
local function Round() end
local function New(_,props)
 local object={MouseButton1Click=signal()}
 for key,value in pairs(props) do object[key]=value end
 table.insert(made,object)
 return object
end
local function EnsurePinnedPanel() error("pin panel must not be opened by these tests") end
local function RefreshPinnedPanel() end
local captureKey,captureTimeout
local function BeginBindCapture(onKey,onTimeout)
 if Listening then return false end
 Listening=true
 captureKey=function(...) Listening=false onKey(...) end
 captureTimeout=function(...) Listening=false if onTimeout then onTimeout(...) end end
 return true
end
local UIS={IsKeyDown=function(_,key) return key==Enum.KeyCode.LeftControl or key==Enum.KeyCode.RightShift end}
local validBindModes={Press=true,Hold=true,Toggle=true,Always=true}
local function ParseBindName(value)
    if type(value) ~= "string" or value == "" then return nil end
    local parts = string.split(value, "+")
    local keyName = parts[#parts]
    if keyName == "" or keyName == "Unknown" or not Enum.KeyCode[keyName] then return nil end
    local modifiers = {Ctrl = false, Shift = false, Alt = false}
    for i = 1, #parts - 1 do
        local modifier = parts[i]
        if modifiers[modifier] == nil or modifiers[modifier] then return nil end
        modifiers[modifier] = true
    end
    -- A modifier key cannot also be its own modifier (for example Shift+LeftShift).
    if (keyName == "LeftControl" or keyName == "RightControl") and modifiers.Ctrl then return nil end
    if (keyName == "LeftShift" or keyName == "RightShift") and modifiers.Shift then return nil end
    if (keyName == "LeftAlt" or keyName == "RightAlt") and modifiers.Alt then return nil end
    return keyName, modifiers
end
local function AttachBind(parent, id, action, pos, toggleObject, displayName, noHotkey)
    local desktop = not isMobile
    local bindEnabled = desktop and noHotkey ~= true
    if bindEnabled then
        Actions[id] = action
        BindToggleObjects[id] = toggleObject
    else
        Actions[id] = nil
        BindToggleObjects[id] = nil
        HeldBinds[id] = nil
    end

    if noHotkey == true and (Config.Binds[id] ~= nil or Config.BindModes[id] ~= nil) then
        Config.Binds[id] = nil
        Config.BindModes[id] = nil
        task.defer(SaveConfig)
    end
    local saved = bindEnabled and Config.Binds[id] or nil
    if bindEnabled and not ParseBindName(saved) then
        saved = nil
        Config.Binds[id] = nil
    end

    local mode = bindEnabled and (validBindModes[Config.BindModes[id]] and Config.BindModes[id]
        or (toggleObject and "Toggle" or "Press")) or nil
    if bindEnabled and toggleObject and mode == "Press" then
        -- Toggle rows expose only the three useful state modes inline.
        mode = "Toggle"
    end
    if bindEnabled then Config.BindModes[id] = mode end
    if toggleObject then toggleObject.BindMode = mode end

    if bindEnabled and toggleObject and mode == "Always" then
        task.defer(function()
            if not Unloading and toggleObject:Get() ~= true then
                pcall(function() toggleObject:Set(true) end)
            end
        end)
    end

    local chip
    if bindEnabled then
        local chipPosition = toggleObject and UDim2.new(1, -132, 0.5, 0) or pos
        chip = New("TextButton", {
            Name = "SiriusBindChip",
            BackgroundColor3 = Color3.fromRGB(28, 28, 37), BorderSizePixel = 0, AutoButtonColor = false,
            AnchorPoint = Vector2.new(1, 0.5), Position = chipPosition, Size = UDim2.new(0, 46, 0, 20),
            Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = Theme.SubText,
            Text = saved and string.sub(saved, 1, 8) or "—", ZIndex = 5,
        }, parent)
        Round(chip, 5)
    end

    if toggleObject then
        -- Keep the favorite star on touch devices; only keyboard controls disappear.
        local pinPosition = desktop and UDim2.new(1, -54, 0.5, 0) or UDim2.new(1, -62, 0.5, 0)
        local pin = New("TextButton", {
            BackgroundColor3 = Color3.fromRGB(35, 40, 52), BorderSizePixel = 0,
            AnchorPoint = Vector2.new(1, 0.5), Position = pinPosition,
            Size = UDim2.new(0, 24, 0, 20),
            Text = PinnedWidgets[id] and "★" or "☆", TextColor3 = Theme.Accent,
            Font = Enum.Font.GothamBold, TextSize = 13, ZIndex = 5,
        }, parent)
        Round(pin, 6)
        pin.MouseButton1Click:Connect(function()
            if PinnedWidgets[id] then
                PinnedWidgets[id] = nil
                pin.Text = "☆"
            else
                EnsurePinnedPanel()
                PinnedWidgets[id] = {Object = toggleObject, Name = displayName or id, PinButton = pin}
                pin.Text = "★"
            end
            RefreshPinnedPanel()
        end)

        if bindEnabled then
            local modeButton = New("TextButton", {
                Name = "SiriusBindMode",
                BackgroundColor3 = Theme.Top, BorderSizePixel = 0, AutoButtonColor = false,
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -84, 0.5, 0),
                Size = UDim2.new(0, 40, 0, 20),
                Font = Enum.Font.GothamBold, Text = mode, TextColor3 = Theme.Text,
                TextSize = 8, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5,
            }, parent)
            Round(modeButton, 5)

            local modeChoices = {"Toggle", "Hold", "Always"}
            modeButton.MouseButton1Click:Connect(function()
                local oldMode = mode
                local index = table.find(modeChoices, mode) or 1
                mode = modeChoices[index % #modeChoices + 1]

                HeldBinds[id] = nil
                if oldMode ~= mode then
                    pcall(function() toggleObject:Set(false) end)
                end
                Config.BindModes[id] = mode
                toggleObject.BindMode = mode
                if mode == "Always" then
                    pcall(function() toggleObject:Set(true) end)
                end

                modeButton.Text = mode
                modeButton.BackgroundColor3 = mode == "Always" and Theme.Accent or Theme.Top
                modeButton.TextColor3 = mode == "Always" and Color3.new(1, 1, 1) or Theme.Text
                SaveConfig()
            end)
            modeButton.BackgroundColor3 = mode == "Always" and Theme.Accent or Theme.Top
            modeButton.TextColor3 = mode == "Always" and Color3.new(1, 1, 1) or Theme.Text
        end
    end

    if bindEnabled and chip then
        chip.MouseButton1Click:Connect(function()
            if Listening then return end
            chip.Text = "..."
            local started = BeginBindCapture(function(keyName)
                if keyName then
                    local modifiers = {}
                    local primaryIsControl = keyName == "LeftControl" or keyName == "RightControl"
                    local primaryIsShift = keyName == "LeftShift" or keyName == "RightShift"
                    local primaryIsAlt = keyName == "LeftAlt" or keyName == "RightAlt"
                    if not primaryIsControl and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then
                        table.insert(modifiers, "Ctrl")
                    end
                    if not primaryIsShift and (UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)) then
                        table.insert(modifiers, "Shift")
                    end
                    if not primaryIsAlt and (UIS:IsKeyDown(Enum.KeyCode.LeftAlt) or UIS:IsKeyDown(Enum.KeyCode.RightAlt)) then
                        table.insert(modifiers, "Alt")
                    end
                    table.insert(modifiers, keyName)
                    keyName = table.concat(modifiers, "+")
                end
                Config.Binds[id] = keyName
                chip.Text = keyName and string.sub(keyName, 1, 8) or "—"
                SaveConfig()
            end, function()
                local current = Config.Binds[id]
                chip.Text = type(current) == "string" and string.sub(current, 1, 8) or "—"
                Notify("Назначение бинда", "Время ожидания истекло. Нажми на кнопку бинда и выбери клавишу ещё раз.", 3)
            end)
            if not started then
                local current = Config.Binds[id]
                chip.Text = type(current) == "string" and string.sub(current, 1, 8) or "—"
            end
        end)
    end
    return chip
end

-- Определяет читаемый цвет текста поверх заданного фона (белый или тёмный)
local toggle={enabled=false,sets={},BindMode=nil,Get=function(self) return self.enabled end,Set=function(self,value) self.sets[#self.sets+1]=value self.enabled=value end}
local chip=AttachBind({},"safe",function() actionCalls+=1 end,nil,toggle,"Safe test")
assert(chip and chip.Text=="Ctrl+K" and Config.Binds.safe=="Ctrl+K" and Config.BindModes.safe=="Toggle" and toggle.BindMode=="Toggle","saved bind or initial mode was not represented in the UI")
assert(Actions.safe~=nil and BindToggleObjects.safe==toggle and actionCalls==0,"binding setup executed the feature action")
chip.MouseButton1Click:Fire()
assert(Listening and chip.Text=="..." and type(captureKey)=="function" and type(captureTimeout)=="function","bind chip did not start capture or show its pending state")
captureKey("E")
assert(not Listening and Config.Binds.safe=="Ctrl+Shift+E" and chip.Text=="Ctrl+Shi" and #saves==1 and actionCalls==0,"captured key/modifiers were not persisted to the chip without running the feature")
chip.MouseButton1Click:Fire()
captureKey(nil)
assert(Config.Binds.safe==nil and #saves==2 and actionCalls==0,"clear-bind capture did not persist the cleared value")
Config.Binds.safe="Ctrl+K"
chip.MouseButton1Click:Fire()
captureTimeout()
assert(chip.Text=="Ctrl+K" and #notices==1 and actionCalls==0,"capture timeout did not restore the current bind and notify")
local modeButton
for _,child in ipairs(made) do if child.Name=="SiriusBindMode" then modeButton=child end end
assert(modeButton and modeButton.Text=="Toggle","mode selector was not created with the saved mode")
modeButton.MouseButton1Click:Fire()
assert(Config.BindModes.safe=="Hold" and toggle.BindMode=="Hold" and not toggle.enabled and modeButton.Text=="Hold" and #saves==3,"mode selector failed to save Hold or disable the isolated toggle")
modeButton.MouseButton1Click:Fire()
assert(Config.BindModes.safe=="Always" and toggle.BindMode=="Always" and toggle.enabled and modeButton.Text=="Always" and #saves==4,"mode selector failed to save Always or enable the isolated toggle")
modeButton.MouseButton1Click:Fire()
assert(Config.BindModes.safe=="Toggle" and toggle.BindMode=="Toggle" and not toggle.enabled and modeButton.Text=="Toggle" and #saves==5 and actionCalls==0,"mode cycle did not return to Toggle safely")
Config.Binds.nohotkey="E"
Config.BindModes.nohotkey="Hold"
local noHotkey=AttachBind({},"nohotkey",function() actionCalls+=1 end,nil,nil,"No hotkey",true)
flushDeferred()
assert(noHotkey==nil and Config.Binds.nohotkey==nil and Config.BindModes.nohotkey==nil and Actions.nohotkey==nil and actionCalls==0,"no-hotkey widget retained persisted bind state")
isMobile=true
Config.Binds.mobile="K"
Config.BindModes.mobile="Hold"
local mobile=AttachBind({},"mobile",function() actionCalls+=1 end,nil,toggle,"Mobile")
assert(mobile==nil and Actions.mobile==nil and BindToggleObjects.mobile==nil and HeldBinds.mobile==nil and actionCalls==0,"mobile widget exposed keyboard binding controls")
print("PASS bind chip capture/persistence, mode cycle, no-hotkey cleanup, and mobile hiding")