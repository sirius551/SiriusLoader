local function makeGuiContainer()
 local container={Children={},Parent=true}
 function container:GetChildren() return table.clone(self.Children) end
 return container
end
local function makeSignal()
 return {
  Connect=function(self,callback) self.Callback=callback; return {Callback=callback} end,
  Fire=function(self,...) if self.Callback then return self.Callback(...) end end,
 }
end
local function makeChoice(isMulti, inputValues)
 local multi=isMulti
 local values=inputValues or {{value="alpha",label="Alpha"},{value="beta",label="Beta"}}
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
 local isMobile=false
 local Theme={Accent="accent",Element="element",Text="text",SubText="subtext"}
 local Enum={EasingStyle={Quint="quint",Quad="quad"},EasingDirection={In="in"},Font={GothamMedium="medium",Gotham="normal"},TextXAlignment={Left="left"},TextTruncate={AtEnd="end"}}
 local UDim={new=function(...) return {...} end}
 local UDim2={new=function(...) return {...} end,fromOffset=function(x,y) return {X={Offset=x},Y={Offset=y}} end}
 local tweenCalls,delayedCallbacks={},{}
 local task={delay=function(duration,callback) table.insert(delayedCallbacks,{duration=duration,callback=callback}) end}
 local function Tween(target,duration,properties)
  table.insert(tweenCalls,{target=target,duration=duration,properties=properties})
  for key,value in pairs(properties) do target[key]=value end
 end
 local function New(className,properties,parent)
  local object=properties or {}
  object.Name=object.Name or className
  object.ClassName=className
  object.Children=object.Children or {}
  object.Parent=parent
  function object:GetChildren() return table.clone(self.Children) end
  function object:IsA(kind) return self.ClassName==kind end
  function object:Destroy()
   if self.Parent and self.Parent.Children then
    for index,child in ipairs(self.Parent.Children) do if child==self then table.remove(self.Parent.Children,index); break end end
   end
   self.Parent=nil
   for _,child in ipairs(table.clone(self.Children)) do child:Destroy() end
  end
  function object:FindFirstChildOfClass() return nil end
  if className=="TextButton" then object.MouseButton1Click=makeSignal() end
  if parent and parent.Children then table.insert(parent.Children,object) end
  return object
 end
 local function Round() end
 local function contains(candidate)
  for _,value in ipairs(selected) do if value==candidate then return true end end
  return false
 end
 local screen=makeGuiContainer()
 local popup,overlay
 local scroll=makeGuiContainer()
 local searchBox={Text=""}
 local layout={AbsoluteContentSize={Y=68}}
local function notifyChange(silent)
            refreshButton()
            if not silent and type(callback) == "function" then
                local ok, err = pcall(callback, multi and table.clone(selected) or selected)
                if not ok then warn("[SiriusLoader Dropdown Error] " .. tostring(text) .. ": " .. tostring(err)) end
            end
        end
local function closePopup(instant)
            local oldPopup, oldOverlay = popup, overlay
            popup, overlay = nil, nil
            if not oldPopup and oldOverlay then
                pcall(function() oldOverlay:Destroy() end)
                return
            end
            if not oldPopup then return end
            if instant or not oldPopup.Parent then
                pcall(function()
                    if oldOverlay and oldOverlay.Parent then oldOverlay:Destroy()
                    elseif oldPopup.Parent then oldPopup:Destroy() end
                end)
                return
            end

            local currentSize = oldPopup.Size
            local scale = oldPopup:FindFirstChildOfClass("UIScale")
            local stroke = oldPopup:FindFirstChildOfClass("UIStroke")
            Tween(oldPopup, 0.16, {
                Size = UDim2.fromOffset(currentSize.X.Offset, math.min(52, currentSize.Y.Offset)),
                BackgroundTransparency = 1,
            }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            if scale then
                Tween(scale, 0.16, {Scale = 0.96}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            end
            if stroke then
                Tween(stroke, 0.13, {Transparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            end
            task.delay(0.18, function()
                pcall(function()
                    if oldOverlay and oldOverlay.Parent then oldOverlay:Destroy()
                    elseif oldPopup.Parent then oldPopup:Destroy() end
                end)
            end)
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
local choiceRowHeight = isMobile and 42 or 34
local function renderOptions(list, searchBox, scroll, layout)
            for _, child in ipairs(scroll:GetChildren()) do
                if child:IsA("TextButton") or child.Name == "SiriusChoiceEmpty" then
                    child:Destroy()
                end
            end
            local query = string.lower(tostring(searchBox.Text or ""))
            local order = 0
            for _, option in ipairs(list) do
                if query == "" or string.find(string.lower(option.label), query, 1, true)
                    or string.find(string.lower(option.value), query, 1, true) then
                    order += 1
                    local chosen = multi and contains(option.value) or (not multi and selected == option.value)
                    local row = New("TextButton", {
                        Name = "SiriusChoiceOption", BackgroundColor3 = chosen and Theme.Accent or Theme.Element,
                        BackgroundTransparency = chosen and 0.12 or 0.08, BorderSizePixel = 0,
                        Size = UDim2.new(1, -6, 0, choiceRowHeight), LayoutOrder = order,
                        Font = Enum.Font.GothamMedium, Text = (chosen and "✓  " or "    ") .. option.label,
                        TextColor3 = Theme.Text, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false, ZIndex = 904,
                    }, scroll)
                    Round(row, 6)
                    New("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 6)}, row)
                    row.MouseButton1Click:Connect(function()
                        if multi then
                            if contains(option.value) then
                                for i = #selected, 1, -1 do
                                    if selected[i] == option.value then table.remove(selected, i) end
                                end
                            else
                                table.insert(selected, option.value)
                            end
                            notifyChange(false)
                            renderOptions(values, searchBox, scroll, layout)
                        else
                            setValue(option.value, false)
                            closePopup(false)
                        end
                    end)
                end
            end
            if order == 0 then
                local empty = New("TextLabel", {
                    Name = "SiriusChoiceEmpty",
                    BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, choiceRowHeight),
                    Font = Enum.Font.Gotham, Text = "Ничего не найдено",
                    TextColor3 = Theme.SubText, TextSize = 10, ZIndex = 904,
                }, scroll)
            end
            scroll.CanvasSize = UDim2.new(0, 0, 0, math.max(layout.AbsoluteContentSize.Y + 4, 0))
        end
 local api={}
 function api:Set(value,silent) setValue(value,silent) end
 function api:Get() return selected end
 function api:SetCallback(fn) callback=fn end
 function api:Callbacks() return callbacks end
 function api:Warnings() return warnings end
 function api:RefreshCount() return refreshCount end
 function api:OpenForTest()
  overlay=New("Frame",{Name="Overlay"},screen)
  popup=New("Frame",{Name="Popup",Size=UDim2.fromOffset(320,220)},overlay)
  scroll=New("ScrollingFrame",{Name="Options"},popup)
  return popup,overlay
 end
 function api:RenderOptions(query)
  searchBox.Text=query or ""
  renderOptions(values,searchBox,scroll,layout)
 end
 function api:OptionRows()
  local rows={}
  for _,child in ipairs(scroll:GetChildren()) do if child.Name=="SiriusChoiceOption" then table.insert(rows,child) end end
  return rows
 end
 function api:ClickOption(value)
  for _,row in ipairs(api:OptionRows()) do
   if string.find(string.lower(row.Text),string.lower(value),1,true) then row.MouseButton1Click:Fire(); return row end
  end
  error("option row not found: "..tostring(value))
 end
 function api:PopupState() return popup,overlay end
 function api:CloseForTest(instant) closePopup(instant) end
 function api:RunDelayed()
  for _,entry in ipairs(delayedCallbacks) do entry.callback() end
 end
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

 local clickSingle=makeChoice(false)
 local singlePopup,singleOverlay=clickSingle:OpenForTest()
 clickSingle:RenderOptions()
 assert(#clickSingle:OptionRows()==2,"single popup should render every option")
 local staleSingleRow=clickSingle:ClickOption("beta")
 assert(clickSingle:Get()=="beta" and clickSingle:Callbacks()[1]=="beta","single popup click should apply and report the selected value")
 assert(clickSingle:PopupState()==nil and singlePopup.Parent~=nil and singleOverlay.Parent~=nil,"single popup click should begin animated close without discarding its old GUI prematurely")
 clickSingle:RunDelayed()
 assert(singlePopup.Parent==nil and singleOverlay.Parent==nil and staleSingleRow.Parent==nil,"single popup close completion should remove the overlay and its option rows")
 print("PASS single popup click applies selection and closes after delayed cleanup")

 local clickMulti=makeChoice(true)
 local multiPopup,multiOverlay=clickMulti:OpenForTest()
 clickMulti:RenderOptions()
 local staleMultiRow=clickMulti:ClickOption("beta")
 assert(#clickMulti:Get()==2 and clickMulti:Get()[2]=="beta" and #clickMulti:Callbacks()==1,"multi popup click should add the option and notify once")
 assert(staleMultiRow.Parent==nil and clickMulti:PopupState()==multiPopup and multiOverlay.Parent~=nil,"multi popup should refresh rows and remain open")
 clickMulti:ClickOption("beta")
 assert(#clickMulti:Get()==1 and clickMulti:Get()[1]=="alpha" and #clickMulti:Callbacks()==2,"second multi click should remove the selected option")
 clickMulti:RenderOptions("not found")
 assert(#clickMulti:OptionRows()==0 and clickMulti:PopupState()==multiPopup,"popup search no-match should show empty state without closing the popup")
 clickMulti:CloseForTest(true)
 assert(clickMulti:PopupState()==nil and multiPopup.Parent==nil and multiOverlay.Parent==nil,"instant popup cleanup should destroy popup and overlay")
 print("PASS multi popup click toggles selection, filters rows, and stays open")

local empty=makeChoice(false,{})
empty:Set("missing",false)
assert(empty:Get()=="","empty options did not preserve empty selection")