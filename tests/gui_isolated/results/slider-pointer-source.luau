local function signal()
 local value={Callbacks={}}
 function value:Connect(callback) table.insert(self.Callbacks,callback) end
 function value:Fire(...) for _,callback in ipairs(self.Callbacks) do callback(...) end end
 return value
end
local UIS={InputChanged=signal(),InputEnded=signal()}
local Enum={UserInputType={MouseButton1="mouse1",MouseMovement="mouse-move",Touch="touch",Keyboard="keyboard"}}
local cleanupCallback
local function Add() end
local function OnUnload(callback) cleanupCallback=callback end
local ActiveSliderTouch = nil
local ActiveSliderDrag = nil

-- Один общий обработчик обслуживает любой активный слайдер.
-- Раньше каждый Slider создавал две глобальные связи UIS, что на длинном меню
-- превращалось в сотни постоянных слушателей ввода.
Add(UIS.InputChanged:Connect(function(input)
    local active = ActiveSliderDrag
    if not active then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or (input.UserInputType == Enum.UserInputType.Touch and input == active.Touch) then
        active.Update(input.Position.X)
    end
end))
Add(UIS.InputEnded:Connect(function(input)
    local active = ActiveSliderDrag
    if not active then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or (input.UserInputType == Enum.UserInputType.Touch and input == active.Touch) then
        active.Release()
    end
end))
OnUnload(function()
    local active = ActiveSliderDrag
    ActiveSliderDrag = nil
    ActiveSliderTouch = nil
    if active and active.Cancel then pcall(active.Cancel) end
end)

-- ==================== СИСТЕМА КОНФИГОВ ====================
-- Реестры виджетов: key = "TabName/LabelText", value = obj с :Get()/:Set()
local function makeSlider()
 local min,max,decimals,value=0,10,1,0
 local text="Fake settings slider"
 local callbackValues,released={},{}
 local callback=function(v) table.insert(callbackValues,v) end
 local valLabel={Text="0",Focused=signal(),FocusLost=signal()}
 local valueInputStroke={}
 local fill,sliderKnob={},{}
 local UDim2={new=function(...) return {...} end}
 local Theme={Accent="accent",ElementHover="hover"}
 local function Tween() end
 local function Notify() end
 local function warn(message) error(message) end
 local track={InputBegan=signal(),AbsoluteSize={X=200},AbsolutePosition={X=100}}
 local trackInputArea=nil
 local page={ScrollingEnabled=true}
 local obj
        local function fmt(v)
            local m = 10 ^ decimals
            return math.floor(v * m + 0.5) / m
        end
        local obj = {Kind = "slider", Min = min, Max = max, OnRelease = (nil :: any)}
        local function setValue(v, silent)
            v = tonumber(v) or value or min
            value = fmt(math.clamp(v, min, max))
            local a = max == min and 0 or (value - min) / (max - min)
            fill.Size = UDim2.new(a, 0, 1, 0)
            if sliderKnob then sliderKnob.Position = UDim2.new(a, 0, 0.5, 0) end
            local displayText = string.format("%." .. tostring(decimals) .. "f", value)
            if decimals > 0 then
                displayText = displayText:gsub("0+$", ""):gsub("%.$", "")
            end
            valLabel.Text = displayText
            if not silent and type(callback) == "function" then
                local ok, err = pcall(callback, value)
                if not ok then warn("[ScriptHub Slider Error]: " .. text .. " -> " .. tostring(err)) end
            end
        end
        function obj:Set(v, silent) setValue(v, silent) end
        function obj:Get() return value end
        function obj:SetBounds(nextMin, nextMax)
            nextMin = tonumber(nextMin) or min
            nextMax = tonumber(nextMax) or max
            if nextMax < nextMin then nextMin, nextMax = nextMax, nextMin end
            min, max = nextMin, nextMax
            obj.Min, obj.Max = min, max
            setValue(value, true)
        end

        valLabel.Focused:Connect(function()
            Tween(valLabel, 0.12, {BackgroundTransparency = 0}, Enum.EasingStyle.Quad)
            Tween(valueInputStroke, 0.12, {Color = Theme.Accent, Transparency = 0.12}, Enum.EasingStyle.Quad)
        end)
        valLabel.FocusLost:Connect(function()
            local raw = tostring(valLabel.Text or ""):gsub(",", "."):match("^%s*(.-)%s*$")
            local parsed = tonumber(raw)
            if parsed == nil then
                setValue(value, true)
                Notify("Числовое поле", "Введи корректное число от " .. tostring(min) .. " до " .. tostring(max), 2, true)
            else
                setValue(parsed, false)
                if obj.OnRelease then
                    local ok, err = pcall(obj.OnRelease, value)
                    if not ok then warn("[SiriusLoader Slider Input Error]: " .. tostring(err)) end
                end
            end
            Tween(valLabel, 0.12, {BackgroundTransparency = 0.12}, Enum.EasingStyle.Quad)
            Tween(valueInputStroke, 0.12, {Color = Theme.ElementHover, Transparency = 0.72}, Enum.EasingStyle.Quad)
        end)
        local dragging = false
        local myTouchId = nil  -- TouchInputObject, захваченный этим слайдером
        local function fromInput(x)
            local trackWidth = math.max(track.AbsoluteSize.X, 1)
            local alpha = math.clamp((x - track.AbsolutePosition.X) / trackWidth, 0, 1)
            setValue(min + (max - min) * alpha)
        end
        local function release()
            if not dragging then return end
            dragging = false
            if ActiveSliderTouch == myTouchId then ActiveSliderTouch = nil end
            if ActiveSliderDrag and ActiveSliderDrag.Owner == obj then ActiveSliderDrag = nil end
            myTouchId = nil
            page.ScrollingEnabled = true
            if obj.OnRelease then
                local ok, err = pcall(obj.OnRelease, value)
                if not ok then warn("[SiriusLoader Slider Release Error]: " .. tostring(err)) end
            end
        end
        local function beginSliderInput(input)
            if dragging or ActiveSliderDrag ~= nil then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
            elseif input.UserInputType == Enum.UserInputType.Touch then
                if ActiveSliderTouch ~= nil then return end
                ActiveSliderTouch = input
                myTouchId = input
                dragging = true
            else
                return
            end
            page.ScrollingEnabled = false
            ActiveSliderDrag = {
                Owner = obj,
                Touch = myTouchId,
                Update = fromInput,
                Release = release,
                Cancel = function()
                    if dragging then
                        dragging = false
                        page.ScrollingEnabled = true
                    end
                    if ActiveSliderTouch == myTouchId then ActiveSliderTouch = nil end
                    if ActiveSliderDrag and ActiveSliderDrag.Owner == obj then ActiveSliderDrag = nil end
                    myTouchId = nil
                end,
            }
            fromInput(input.Position.X)
        end
        track.InputBegan:Connect(beginSliderInput)
        if trackInputArea then trackInputArea.InputBegan:Connect(beginSliderInput) end

        setValue(value, true)
 return {Track=track,Page=page,Object=obj,Values=callbackValues,Released=released}
end
local first,second=makeSlider(),makeSlider()
first.Object.OnRelease=function(v) table.insert(first.Released,v) end
first.Track.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position={X=150}})
assert(first.Object:Get()==2.5 and not first.Page.ScrollingEnabled and ActiveSliderDrag.Owner==first.Object,"mouse press did not begin and update the first slider")
second.Track.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position={X=290}})
assert(second.Page.ScrollingEnabled and ActiveSliderDrag.Owner==first.Object,"second slider stole an active mouse drag")
UIS.InputChanged:Fire({UserInputType=Enum.UserInputType.Keyboard,Position={X=300}})
assert(first.Object:Get()==2.5,"non-movement input changed a dragging slider")
UIS.InputChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement,Position={X=250}})
assert(first.Object:Get()==7.5 and first.Values[2]==7.5,"mouse movement did not update the dragging slider")
UIS.InputEnded:Fire({UserInputType=Enum.UserInputType.MouseButton1})
assert(first.Page.ScrollingEnabled and ActiveSliderDrag==nil and first.Released[1]==7.5,"mouse release did not restore page scrolling and call OnRelease")
UIS.InputChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement,Position={X=100}})
assert(first.Object:Get()==7.5,"input after release still updated the slider")
print("PASS mouse drag updates values, excludes other sliders, and releases page scrolling")

local touchA={UserInputType=Enum.UserInputType.Touch,Position={X=120}}
local touchB={UserInputType=Enum.UserInputType.Touch,Position={X=290}}
first.Track.InputBegan:Fire(touchA)
assert(first.Object:Get()==1 and ActiveSliderTouch==touchA and not first.Page.ScrollingEnabled,"first touch did not acquire the slider")
second.Track.InputBegan:Fire(touchB)
assert(ActiveSliderTouch==touchA and ActiveSliderDrag.Owner==first.Object and second.Page.ScrollingEnabled,"second touch stole an active slider")
UIS.InputChanged:Fire(touchB)
assert(first.Object:Get()==1,"unowned touch moved the active slider")
touchA.Position={X=190}
UIS.InputChanged:Fire(touchA)
assert(first.Object:Get()==4.5,"owned touch movement did not update the slider")
UIS.InputEnded:Fire(touchB)
assert(ActiveSliderDrag~=nil and not first.Page.ScrollingEnabled,"unowned touch ended the active drag")
UIS.InputEnded:Fire(touchA)
assert(ActiveSliderDrag==nil and ActiveSliderTouch==nil and first.Page.ScrollingEnabled and first.Released[2]==4.5,"owned touch release did not clean up the drag")
print("PASS touch ownership, movement, competing touches, and release cleanup")

first.Track.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position={X=160}})
local releaseCount=#first.Released
cleanupCallback()
assert(ActiveSliderDrag==nil and ActiveSliderTouch==nil and first.Page.ScrollingEnabled and #first.Released==releaseCount,"unload did not cancel an active drag and restore page scrolling")
print("PASS unload cancels active drag without a false release callback")