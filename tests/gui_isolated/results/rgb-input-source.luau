local rgbBox={Text=""}
local notifyCalls,refreshCalls={},0
local red,green,blue=10,20,30
local refreshSilent=nil
local function Notify(...) table.insert(notifyCalls,{...}) end
local function refreshColor(silent) refreshCalls+=1; refreshSilent=silent end
local focusLostCallback=nil
rgbBox.FocusLost={Connect=function(_,callback) focusLostCallback=callback end}
rgbBox.FocusLost:Connect(function()
            local values = {}
            for part in tostring(rgbBox.Text or ""):gmatch("[^,%s]+") do
                table.insert(values, tonumber(part))
            end
            if #values ~= 3 or not values[1] or not values[2] or not values[3] then
                Notify("Color Picker", "RGB должен быть в формате 114, 137, 218", 3, true)
                refreshColor(true)
                return
            end
            red = math.clamp(math.floor(values[1] + 0.5), 0, 255)
            green = math.clamp(math.floor(values[2] + 0.5), 0, 255)
            blue = math.clamp(math.floor(values[3] + 0.5), 0, 255)
            refreshColor(false)
        end)
rgbBox.Text="10.4, 20.5 300"
focusLostCallback()
assert(red==10 and green==21 and blue==255 and refreshCalls==1 and refreshSilent==false,"valid RGB input did not round/clamp and refresh")
print("PASS RGB field valid values round, clamp, and refresh")
rgbBox.Text="-6, 260, 8.7"
focusLostCallback()
assert(red==0 and green==255 and blue==9 and refreshCalls==2,"out-of-range RGB values did not clamp")
print("PASS RGB field out-of-range values clamp")
rgbBox.Text="1, nope, 3"
focusLostCallback()
assert(red==0 and green==255 and blue==9 and refreshCalls==3 and refreshSilent==true and #notifyCalls==1,"invalid RGB input changed color or missed error handling")
rgbBox.Text="1,2,3,4"
focusLostCallback()
assert(red==0 and green==255 and blue==9 and refreshCalls==4 and #notifyCalls==2,"wrong RGB arity changed color")
print("PASS RGB field invalid and repeated events preserve state and notify")