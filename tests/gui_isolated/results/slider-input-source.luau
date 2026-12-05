local function signal()
 local value={Callbacks={}}
 function value:Connect(callback) table.insert(self.Callbacks,callback) end
 function value:Fire(...) for _,callback in ipairs(self.Callbacks) do callback(...) end end
 return value
end
local min,max,decimals,value=0,10,2,2
local text="Test slider"
local callbackValues,released,notifications,warnings={},{},{},{}
local callback=function(v) table.insert(callbackValues,v) end
local valLabel={Text="2",Focused=signal(),FocusLost=signal()}
local valueInputStroke={}
local fill,sliderKnob={},{}
local UDim2={new=function(...) return {...} end}
local Enum={EasingStyle={Quad="quad"}}
local Theme={Accent="accent",ElementHover="hover"}
local function Tween() end
local function Notify(...) table.insert(notifications,{...}) end
local function warn(message) table.insert(warnings,tostring(message)) end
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
obj.OnRelease=function(v) table.insert(released,v) end
assert(obj:Get()==2 and valLabel.Text=="2","slider did not initialize current value")
obj:Set(5.555)
assert(obj:Get()==5.56 and valLabel.Text=="5.56" and callbackValues[1]==5.56,"slider Set did not round and refresh")
obj:Set(100)
assert(obj:Get()==10 and callbackValues[2]==10,"slider Set did not clamp upper bound")
obj:Set(-5,true)
assert(obj:Get()==0 and #callbackValues==2,"silent slider Set did not clamp without callback")
obj:SetBounds(8,2)
assert(obj.Min==2 and obj.Max==8 and obj:Get()==2 and #callbackValues==2,"reversed bounds did not normalize and silently clamp value")
valLabel.Text="6,25"
valLabel.FocusLost:Fire()
assert(obj:Get()==6.25 and valLabel.Text=="6.25" and callbackValues[3]==6.25 and released[1]==6.25,"decimal-comma input did not update and release")
valLabel.Text="99"
valLabel.FocusLost:Fire()
assert(obj:Get()==8 and callbackValues[4]==8 and released[2]==8,"typed value did not clamp to updated bounds")
obj:Set(4,true)
valLabel.Text="not a number"
valLabel.FocusLost:Fire()
assert(obj:Get()==4 and valLabel.Text=="4" and #callbackValues==4 and #released==2 and #notifications==1,"invalid text changed slider state or skipped error feedback")
callback=function() error("controlled slider callback error") end
obj:Set(3)
assert(obj:Get()==3 and #warnings==1,"slider callback error escaped or prevented state update")
callback=function(v) table.insert(callbackValues,v) end
obj.OnRelease=function() error("controlled release callback error") end
valLabel.Text="3.5"
valLabel.FocusLost:Fire()
assert(obj:Get()==3.5 and #warnings==2 and #callbackValues==5,"release callback error escaped or corrupted slider value")
print("PASS slider rounding, bounds, silent set, numeric input, invalid input, repeat, and callback errors")