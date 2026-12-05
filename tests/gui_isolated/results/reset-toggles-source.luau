local fakeResources={active="owned-resource",releases=0}
local callbackWarnings, refreshCalls = {}, 0
local task={spawn=function(callback)callback()end}
local function RefreshPinnedPanel() refreshCalls+=1 end
local function warn(message) table.insert(callbackWarnings,tostring(message)) end
local function makeToggle(initial, onChanged)
    local state, callback, text = initial, onChanged, "isolated toggle"
    local obj={Kind="toggle",test={renderCalls=0}}
    local function render(animate) obj.test.renderCalls+=1; obj.test.lastAnimate=animate end
    function obj:Set(v, silent)
            state = v and true or false
            render(true)
            if RefreshPinnedPanel then RefreshPinnedPanel() end
            if not silent then
                task.spawn(function()
                    local ok, err = pcall(callback, state)
                    if not ok then warn("[ScriptHub Toggle Error]: " .. text .. " -> " .. tostring(err)) end
                end)
            end
        end
    function obj:Get() return state end
    return obj
end
local activeToggle=makeToggle(true,function(value)
    if not value and fakeResources.active then fakeResources.active=nil; fakeResources.releases+=1 end
end)
local inactiveToggle=makeToggle(false,function()end)
local callbackFailure=makeToggle(true,function()error("controlled callback failure")end)
local slider={value=37,sets=0,Get=function(self)return self.value end,Set=function(self,value)self.sets+=1;self.value=value end}
local text={value="keep",sets=0,Get=function(self)return self.value end,Set=function(self,value)self.sets+=1;self.value=value end}
local brokenGet={Get=function()error("controlled getter failure")end}
local brokenSet={Get=function()return true end,Set=function()error("controlled setter failure")end}
local WidgetRegistry={active=activeToggle,inactive=inactiveToggle,callbackFailure=callbackFailure,slider=slider,text=text,brokenGet=brokenGet,brokenSet=brokenSet}
local registryOrder={"brokenGet","brokenSet","callbackFailure","active","inactive","slider","text"}
local pairs=function(registry)
    local index=0
    return function()
        index+=1
        local key=registryOrder[index]
        if key~=nil then return key,registry[key] end
    end
end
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
assert(activeToggle:Get()==false and activeToggle.test.renderCalls==1 and fakeResources.active==nil and fakeResources.releases==1,"active toggle was not disabled through current Set or its safe callback did not release the fake resource")
assert(inactiveToggle:Get()==false and inactiveToggle.test.renderCalls==1,"already-false toggle was not normalized through current Set")
assert(callbackFailure:Get()==false and callbackFailure.test.renderCalls==1 and #callbackWarnings==1,"callback failure was not contained and reported by current Toggle:Set")
assert(refreshCalls==3,"current Toggle:Set did not refresh the pinned panel for each boolean toggle")
assert(slider.value==37 and slider.sets==0 and text.value=="keep" and text.sets==0,"non-boolean widget state changed")
print("PASS current-source reset and Toggle:Set disable booleans, contain callback failures, release fake resources, and preserve other values")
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
assert(activeToggle:Get()==false and inactiveToggle:Get()==false and activeToggle.test.renderCalls==2 and inactiveToggle.test.renderCalls==2 and fakeResources.active==nil and fakeResources.releases==1,"repeated reset was not stable or reallocated a fake resource")
assert(callbackFailure:Get()==false and callbackFailure.test.renderCalls==2 and #callbackWarnings==2,"repeated callback failure changed toggle state or escaped containment")
assert(refreshCalls==6,"repeated reset did not refresh the registered toggle states")
assert(slider.value==37 and slider.sets==0 and text.value=="keep" and text.sets==0,"repeat reset changed non-boolean widget state")
print("PASS repeated reset is stable and contains getter, setter, and callback errors")
