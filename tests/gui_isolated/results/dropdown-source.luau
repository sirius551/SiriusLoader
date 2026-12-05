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
local function makeChoice(isMulti, inputValues, mobileMode)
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
 local isMobile=mobileMode==true
 local Theme={Accent="accent",Element="element",Text="text",SubText="subtext"}
 local Enum={EasingStyle={Quint="quint",Quad="quad",Back="back"},EasingDirection={In="in",Out="out"},Font={GothamMedium="medium",Gotham="normal"},TextXAlignment={Left="left"},TextTruncate={AtEnd="end"},AutomaticSize={None="none"},SortOrder={LayoutOrder="layout"},HorizontalAlignment={Center="center"}}
 local UDim={new=function(...) return {...} end}
 local UDim2={new=function(...) return {...} end,fromOffset=function(x,y) return {X={Offset=x},Y={Offset=y}} end}
 local tweenCalls,delayedCallbacks={},{}
 local task={delay=function(duration,callback) table.insert(delayedCallbacks,{duration=duration,callback=callback}) end}
 local function Tween(target,duration,properties)
  table.insert(tweenCalls,{target=target,duration=duration,properties=properties})
  for key,value in pairs(properties) do target[key]=value end
 end
 local scroll,searchBox,layout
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
  if className=="TextBox" then
   object.TextChanged=makeSignal()
   function object:GetPropertyChangedSignal(property) assert(property=="Text"); return self.TextChanged end
   function object:CaptureFocus() self.FocusCaptured=true end
   searchBox=object
  end
  if className=="ScrollingFrame" then scroll=object end
  if className=="UIListLayout" then object.AbsoluteContentSize={Y=68} end
  if className=="UIListLayout" then layout=object end
  if parent and parent.Children then table.insert(parent.Children,object) end
  return object
 end
 local function Round() end
 local function contains(candidate)
  for _,value in ipairs(selected) do if value==candidate then return true end end
  return false
 end
 local screen=makeGuiContainer()
 local ScreenGui=screen
 local viewport=isMobile and {X=320,Y=568} or {X=800,Y=600}
 local workspace={CurrentCamera={ViewportSize=viewport}}
 local bootViewport=viewport
 local anchorPosition=isMobile and {X=80,Y=480} or {X=250,Y=280}
 local anchorSize=isMobile and {X=180,Y=32} or {X=200,Y=30}
 local chooseButton={AbsolutePosition=anchorPosition,AbsoluteSize=anchorSize,MouseButton1Click=makeSignal()}
 local popup,overlay
 local unloadCallbacks={}
 local function OnUnload(callback) table.insert(unloadCallbacks,callback) end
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
local function openPopup()
            closePopup(true)
            local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or bootViewport
            local popupMargin = isMobile and 10 or 20
            local availableWidth = math.max(1, viewport.X - popupMargin * 2)
            local width = math.min(isMobile and 420 or 360, availableWidth)
            local contentHeight = #values * (choiceRowHeight + 3) + 64
            local viewportHeight = math.max(128, viewport.Y - (isMobile and 20 or 24))
            local height = math.min(isMobile and 420 or 380, viewportHeight,
                math.max(isMobile and 128 or 148, contentHeight))
            local x = math.clamp(chooseButton.AbsolutePosition.X + chooseButton.AbsoluteSize.X - width, popupMargin, math.max(popupMargin, viewport.X - width - popupMargin))
            local y = chooseButton.AbsolutePosition.Y + chooseButton.AbsoluteSize.Y + 4
            if y + height > viewport.Y - 8 then
                y = math.max(8, chooseButton.AbsolutePosition.Y - height - 4)
            end
            overlay = New("TextButton", {
                Name = "SiriusChoiceOverlay", BackgroundTransparency = 1, BorderSizePixel = 0,
                Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 0), ZIndex = 900,
            }, ScreenGui)
            overlay.MouseButton1Click:Connect(function() closePopup(false) end)
            popup = New("Frame", {
                Name = "SiriusChoicePopup", Position = UDim2.fromOffset(x, y),
                Size = UDim2.fromOffset(width, 42), BackgroundColor3 = Theme.Background,
                BackgroundTransparency = 1,
                BorderSizePixel = 0, ZIndex = 901, ClipsDescendants = true,
            }, overlay)
            Round(popup, 10)
            local popupScale = New("UIScale", {Scale = 0.96}, popup)
            local popupStroke = New("UIStroke", {Color = Theme.Accent, Thickness = 1, Transparency = 1}, popup)
            local searchBox = New("TextBox", {
                BackgroundColor3 = Theme.Top, BackgroundTransparency = 0.08, BorderSizePixel = 0,
                Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 0, 32),
                Font = Enum.Font.Gotham, Text = "", PlaceholderText = "Поиск...",
                TextColor3 = Theme.Text, PlaceholderColor3 = Theme.SubText,
                TextSize = isMobile and 13 or 10, ClearTextOnFocus = false, ZIndex = 903,
            }, popup)
            Round(searchBox, 6)
            local scroll = New("ScrollingFrame", {
                BackgroundTransparency = 1, BorderSizePixel = 0,
                Position = UDim2.fromOffset(5, 46), Size = UDim2.new(1, -10, 1, -51),
                ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent,
                CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.None,
                ZIndex = 902,
            }, popup)
            local layout = New("UIListLayout", {
                Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
            }, scroll)
            New("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4)}, scroll)
            searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                renderOptions(values, searchBox, scroll, layout)
            end)
            renderOptions(values, searchBox, scroll, layout)
            Tween(popup, 0.24, {
                Size = UDim2.fromOffset(width, height),
                BackgroundTransparency = 0,
            }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            Tween(popupScale, 0.24, {Scale = 1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            Tween(popupStroke, 0.24, {Transparency = 0.38}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            -- Do not summon the mobile keyboard immediately: it covers the results.
            -- The user can still tap the search box when they actually need to search.
            if not isMobile then searchBox:CaptureFocus() end
        end

        chooseButton.MouseButton1Click:Connect(openPopup)
OnUnload(function() closePopup(true) end)
 local api={}
 function api:Set(value,silent) setValue(value,silent) end
 function api:Get() return selected end
 function api:SetCallback(fn) callback=fn end
 function api:Callbacks() return callbacks end
 function api:Warnings() return warnings end
 function api:RefreshCount() return refreshCount end
 function api:OpenForTest()
  chooseButton.MouseButton1Click:Fire()
  return popup,overlay,searchBox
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
 function api:ClickOverlay() overlay.MouseButton1Click:Fire() end
 function api:Search(value) searchBox.Text=value; searchBox.TextChanged:Fire() end
 function api:PopupState() return popup,overlay end
 function api:SearchState() return searchBox end
 function api:FocusCaptured() return searchBox and searchBox.FocusCaptured==true end
 function api:PopupGeometry()
  return popup.Position.X.Offset,popup.Position.Y.Offset,popup.Size.X.Offset,popup.Size.Y.Offset
 end
 function api:ScreenChildCount() return #screen:GetChildren() end
 function api:CloseForTest(instant) closePopup(instant) end
 function api:RunDelayed()
  for _,entry in ipairs(delayedCallbacks) do entry.callback() end
 end
 function api:RunUnload() for _,callback in ipairs(unloadCallbacks) do callback() end end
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
local singlePopup,singleOverlay,singleSearch=clickSingle:OpenForTest()
 assert(#clickSingle:OptionRows()==2,"single popup should render every option")
assert(clickSingle:FocusCaptured() and singleSearch==clickSingle:SearchState(),"desktop popup should focus its search box")
clickSingle:Search("beta")
assert(#clickSingle:OptionRows()==1 and string.find(clickSingle:OptionRows()[1].Text,"Beta",1,true),"popup text search did not rerender matching options")
clickSingle:Search("")
assert(#clickSingle:OptionRows()==2,"clearing popup search did not restore all option rows")
print("PASS anchor click opens popup and search input filters/restores rows")
 local staleSingleRow=clickSingle:ClickOption("beta")
 assert(clickSingle:Get()=="beta" and clickSingle:Callbacks()[1]=="beta","single popup click should apply and report the selected value")
 assert(clickSingle:PopupState()==nil and singlePopup.Parent~=nil and singleOverlay.Parent~=nil,"single popup click should begin animated close without discarding its old GUI prematurely")
 clickSingle:RunDelayed()
 assert(singlePopup.Parent==nil and singleOverlay.Parent==nil and staleSingleRow.Parent==nil,"single popup close completion should remove the overlay and its option rows")
 print("PASS single popup click applies selection and closes after delayed cleanup")

 local clickMulti=makeChoice(true)
 local multiPopup,multiOverlay=clickMulti:OpenForTest()
assert(#clickMulti:OptionRows()==2,"multi popup open did not render option rows")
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

local outsideClick=makeChoice(false)
local outsidePopup,outsideOverlay=outsideClick:OpenForTest()
outsideClick:ClickOverlay()
assert(outsideClick:PopupState()==nil and outsidePopup.Parent~=nil and outsideOverlay.Parent~=nil,"outside overlay click should start animated close")
outsideClick:RunDelayed()
assert(outsidePopup.Parent==nil and outsideOverlay.Parent==nil,"outside overlay delayed cleanup did not destroy the popup")
print("PASS outside overlay click closes popup and cleans up after animation")

local mobileChoice=makeChoice(false,nil,true)
local mobilePopup,mobileOverlay,mobileSearch=mobileChoice:OpenForTest()
local mobileX,mobileY,mobileWidth,mobileHeight=mobileChoice:PopupGeometry()
assert(mobilePopup.Parent==mobileOverlay and mobileChoice:ScreenChildCount()==1 and mobileSearch.Text=="","mobile anchor click should create one popup with an empty search")
assert(not mobileChoice:FocusCaptured() and mobileX>=10 and mobileX+mobileWidth<=310 and mobileY>=8 and mobileY+mobileHeight<=560,"mobile popup should avoid opening keyboard and fit viewport")
mobileChoice:RunUnload()
assert(mobileChoice:PopupState()==nil and mobilePopup.Parent==nil and mobileOverlay.Parent==nil,"registered popup unload cleanup did not destroy the mobile popup")
print("PASS mobile popup placement, keyboard deferral, and unload cleanup")

local empty=makeChoice(false,{})
empty:Set("missing",false)
assert(empty:Get()=="","empty options did not preserve empty selection")