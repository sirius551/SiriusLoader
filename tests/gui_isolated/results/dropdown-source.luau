local function makeChoice(isMulti, inputValues)
 local multi=isMulti
 local values=inputValues or {{value="alpha"},{value="beta"}}
 local selected=multi and {"alpha"} or (values[1] and values[1].value or "")
 local callbacks,warnings={},{}
 local refreshCount=0
 local text="QA dropdown"
 local callback=function(value) table.insert(callbacks,value) end
 local function warn(message) table.insert(warnings,message) end
 local function isValid(value)
  for _,item in ipairs(values) do if item.value==tostring(value) then return true end end
  return false
 end
 local function refreshButton() refreshCount+=1 end
local function notifyChange(silent)
            refreshButton()
            if not silent and type(callback) == "function" then
                local ok, err = pcall(callback, multi and table.clone(selected) or selected)
                if not ok then warn("[SiriusLoader Dropdown Error] " .. tostring(text) .. ": " .. tostring(err)) end
            end
        end
local function setValue(value, silent)
            if multi then
                local nextValues = {}
                local seen = {}
                if type(value) == "table" then
                    for _, candidate in ipairs(value) do
                        candidate = tostring(candidate)
                        if isValid(candidate) and not seen[candidate] then
                            seen[candidate] = true
                            table.insert(nextValues, candidate)
                        end
                    end
                end
                selected = nextValues
            else
                value = tostring(value or "")
                selected = isValid(value) and value or (values[1] and values[1].value or "")
            end
            notifyChange(silent)
        end
 local api={}
 function api:Set(value,silent) setValue(value,silent) end
 function api:Get() return selected end
 function api:SetCallback(fn) callback=fn end
 function api:Callbacks() return callbacks end
 function api:Warnings() return warnings end
 function api:RefreshCount() return refreshCount end
 return api
end

local single=makeChoice(false)
single:Set("beta",false)
assert(single:Get()=="beta" and single:Callbacks()[1]=="beta" and single:RefreshCount()==1,"single dropdown valid set/callback failed")
single:Set("invalid",false)
assert(single:Get()=="alpha" and single:Callbacks()[2]=="alpha" and single:RefreshCount()==2,"invalid single value should fall back to the first option")
single:Set("alpha",true)
assert(single:Get()=="alpha" and #single:Callbacks()==2 and single:RefreshCount()==3,"silent single set should update and render without callback")
single:Set(nil,false)
assert(single:Get()=="alpha" and single:Callbacks()[3]=="alpha","empty single value changed selection unexpectedly")
print("PASS single dropdown valid, invalid, empty, silent, and repeated updates")

local multi=makeChoice(true)
multi:Set({"beta","beta","invalid",7,"alpha"},false)
local selected=multi:Get()
assert(#selected==2 and selected[1]=="beta" and selected[2]=="alpha","multi dropdown did not filter and deduplicate values")
local callbackCopy=multi:Callbacks()[1]
table.clear(callbackCopy)
assert(#multi:Get()==2 and multi:Get()[1]=="beta","callback could mutate internal multi selection")
local callsBefore=#multi:Callbacks()
multi:Set({"alpha","alpha"},true)
assert(#multi:Get()==1 and multi:Get()[1]=="alpha" and #multi:Callbacks()==callsBefore,"silent multi set did not normalize or fired callback")
multi:Set("invalid",false)
assert(#multi:Get()==0 and #multi:Callbacks()==callsBefore+1,"invalid non-table multi value did not normalize to empty")
multi:SetCallback(function() error("controlled callback failure") end)
assert(pcall(function() multi:Set({"beta"},false) end) and #multi:Warnings()==1,"callback failure escaped instead of being reported")
assert(#multi:Get()==1 and multi:Get()[1]=="beta","callback failure should preserve the applied selection")
print("PASS multi dropdown filtering, clone isolation, silent update, and callback error containment")

local empty=makeChoice(false,{})
empty:Set("missing",false)
assert(empty:Get()=="","empty options did not preserve empty selection")