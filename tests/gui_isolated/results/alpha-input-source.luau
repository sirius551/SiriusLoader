local alphaBox={Text=""}
local alpha=0.4
local refreshCalls,refreshSilent=0,nil
local callback=nil
local function refreshColor(silent) refreshCalls+=1; refreshSilent=silent end
alphaBox.FocusLost={Connect=function(_,fn) callback=fn end}
alphaBox.FocusLost:Connect(function()
            alpha = math.clamp(tonumber(alphaBox.Text) or alpha, 0, 1)
            refreshColor(false)
        end)
alphaBox.Text="0.25"
callback()
assert(alpha==0.25 and refreshCalls==1 and refreshSilent==false,"valid alpha input was not applied")
alphaBox.Text="2"
callback()
assert(alpha==1 and refreshCalls==2,"alpha above range was not clamped")
alphaBox.Text="-0.2"
callback()
assert(alpha==0 and refreshCalls==3,"alpha below range was not clamped")
alphaBox.Text="invalid"
callback()
assert(alpha==0 and refreshCalls==4 and refreshSilent==false,"invalid alpha should preserve prior value and refresh")
alphaBox.Text=""
callback()
assert(alpha==0 and refreshCalls==5,"empty alpha should preserve prior value")
print("PASS alpha input valid, clamped, invalid, empty, and repeated events")