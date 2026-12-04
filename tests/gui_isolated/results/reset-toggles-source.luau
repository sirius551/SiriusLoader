local activeToggle={value=true,sets=0,Get=function(self)return self.value end,Set=function(self,value)self.sets+=1;self.value=value end}
local inactiveToggle={value=false,sets=0,Get=function(self)return self.value end,Set=function(self,value)self.sets+=1;self.value=value end}
local slider={value=37,sets=0,Get=function(self)return self.value end,Set=function(self,value)self.sets+=1;self.value=value end}
local text={value="keep",sets=0,Get=function(self)return self.value end,Set=function(self,value)self.sets+=1;self.value=value end}
local brokenGet={Get=function()error("controlled getter failure")end}
local brokenSet={Get=function()return true end,Set=function()error("controlled setter failure")end}
local WidgetRegistry={active=activeToggle,inactive=inactiveToggle,slider=slider,text=text,brokenGet=brokenGet,brokenSet=brokenSet}
for key, obj in pairs(WidgetRegistry) do
            pcall(function()
                -- Toggle controls return a boolean; slider controls return a number and are preserved.
                local v = obj:Get()
                if type(v) == "boolean" then
                    obj:Set(false)
                end
                -- Слайдеры не сбрасываем до 0 — это может сломать движение
                -- Пользователь может отключить нужные тоглы вручную
            end)
        end
assert(activeToggle.value==false and activeToggle.sets==1,"active boolean toggle was not disabled")
assert(inactiveToggle.value==false and inactiveToggle.sets==1,"already-false toggle was not normalized safely")
assert(slider.value==37 and slider.sets==0 and text.value=="keep" and text.sets==0,"non-boolean widget state changed")
print("PASS current-source reset disables boolean widgets and preserves other values")
for key, obj in pairs(WidgetRegistry) do
            pcall(function()
                -- Toggle controls return a boolean; slider controls return a number and are preserved.
                local v = obj:Get()
                if type(v) == "boolean" then
                    obj:Set(false)
                end
                -- Слайдеры не сбрасываем до 0 — это может сломать движение
                -- Пользователь может отключить нужные тоглы вручную
            end)
        end
assert(activeToggle.value==false and inactiveToggle.value==false and activeToggle.sets==2 and inactiveToggle.sets==2,"repeated reset was not stable")
assert(slider.value==37 and slider.sets==0 and text.value=="keep" and text.sets==0,"repeat reset changed non-boolean widget state")
print("PASS repeated reset is stable and contains getter/setter errors")