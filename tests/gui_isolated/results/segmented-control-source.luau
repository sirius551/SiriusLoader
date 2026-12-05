local Theme={Element="element",Top="top",Accent="accent",SubText="subtext"}
local Color3={new=function(r,g,b) return {r=r,g=g,b=b} end}
local Enum={Font={GothamMedium=1,GothamBold=2},TextXAlignment={Left=1},TextTruncate={AtEnd=1}}
local UDim2={new=function(...) return {...} end}
local dashboardMode=false
local isMobile=false
local currentSectionContainer={}
local WidgetRegistry={}
local registered={}
local warnings={}
local objects={}
local function New(class,properties,parent)
 local object={ClassName=class,Parent=parent}
 for key,value in pairs(properties or {}) do object[key]=value end
 if class=="TextButton" then
  local signal={}
  function signal:Connect(callback) self.Callback=callback; return {Disconnect=function() end} end
  function signal:Fire() if self.Callback then self.Callback() end end
  object.MouseButton1Click=signal
 end
 table.insert(objects,object)
 return object
end
local function Round() end
local function nextOrder() return 1 end
local function register(frame,text) table.insert(registered,{frame=frame,text=text}) end
local function warn(message) table.insert(warnings,message) end
local name="Settings"
local tab={}
function tab:SegmentedControl(text, options, defaultValue, callback)
        local choices = {}
        local choiceLabels = {}
        for _, option in ipairs(type(options) == "table" and options or {}) do
            if type(option) == "table" then
                local value = tostring(option.id or option.value or option.label or "")
                if value ~= "" then
                    table.insert(choices, value)
                    choiceLabels[value] = tostring(option.label or option.name or value)
                end
            else
                local value = tostring(option)
                table.insert(choices, value)
                choiceLabels[value] = value
            end
        end
        local selected = tostring(defaultValue or choices[1] or "")
        if not table.find(choices, selected) then selected = choices[1] or "" end
        local frame = New("Frame", {
            BackgroundColor3 = Theme.Element, BackgroundTransparency = dashboardMode and 1 or 0.10,
            BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, isMobile and 72 or 58), LayoutOrder = nextOrder(),
        }, currentSectionContainer)
        Round(frame, 10)
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 2),
            Size = UDim2.new(1, -24, 0, 18), Font = Enum.Font.GothamMedium,
            Text = text, TextColor3 = Theme.SubText, TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, frame)
        local holder = New("Frame", {
            BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
            Position = UDim2.new(0, 8, 0, isMobile and 28 or 24),
            Size = UDim2.new(1, -16, 0, isMobile and 38 or 28),
        }, frame)
        Round(holder, 7)
        local buttons = {}
        local function render()
            for _, entry in ipairs(buttons) do
                local active = entry.Value == selected
                entry.Button.BackgroundColor3 = active and Theme.Accent or Theme.Top
                entry.Button.TextColor3 = active and Color3.new(1, 1, 1) or Theme.SubText
            end
        end
        local function setValue(value, silent)
            value = tostring(value or "")
            local matched = false
            for _, choice in ipairs(choices) do
                if choice == value then
                    selected = value
                    matched = true
                    break
                end
            end
            if not matched then return end
            render()
            if not silent and type(callback) == "function" then
                local ok, err = pcall(callback, selected)
                if not ok then warn("[SiriusLoader Segmented Error] " .. tostring(text) .. ": " .. tostring(err)) end
            end
        end
        for index, choice in ipairs(choices) do
            local button = New("TextButton", {
                BackgroundColor3 = Theme.Top, BorderSizePixel = 0,
                Position = UDim2.new((index - 1) / math.max(#choices, 1), 2, 0, 2),
                Size = UDim2.new(1 / math.max(#choices, 1), -4, 1, -4),
                Font = Enum.Font.GothamBold, Text = choiceLabels[choice] or choice, TextColor3 = Theme.SubText,
                TextSize = isMobile and 11 or 9, TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false,
            }, holder)
            Round(button, 6)
            table.insert(buttons, {Value = choice, Button = button})
            button.MouseButton1Click:Connect(function() setValue(choice, false) end)
        end
        local obj = {Kind = "segmented"}
        function obj:Get() return selected end
        function obj:Set(value, silent) setValue(value, silent) end
        render()
        register(frame, text)
        WidgetRegistry[name .. "/" .. text] = obj
        return obj
    end
local callbacks={}
local control=tab:SegmentedControl("Animation profile",{{id="smooth",label="Smooth"},{value="snappy",label="Snappy"},{id="minimal",name="Minimal"}},"missing",function(value) table.insert(callbacks,value) end)
assert(control:Get()=="smooth" and #registered==1,"invalid default did not fall back to the first choice")
local buttons={}
for _,object in ipairs(objects) do if object.ClassName=="TextButton" then table.insert(buttons,object) end end
assert(#buttons==3 and buttons[1].Text=="Smooth" and buttons[2].Text=="Snappy" and buttons[3].Text=="Minimal","choice IDs/labels were not wired to buttons")
assert(buttons[1].BackgroundColor3=="accent" and buttons[2].BackgroundColor3=="top","initial selected styling is incorrect")
buttons[2].MouseButton1Click:Fire()
assert(control:Get()=="snappy" and callbacks[1]=="snappy" and #callbacks==1,"button click did not update state and notify exactly once")
assert(buttons[2].BackgroundColor3=="accent" and buttons[1].BackgroundColor3=="top","selected button style did not move")
control:Set("minimal",true)
assert(control:Get()=="minimal" and #callbacks==1,"silent Set changed callback count")
control:Set("not-an-option")
assert(control:Get()=="minimal","invalid Set changed the selected option")
assert(#callbacks==1,"invalid Set invoked a callback despite leaving selection unchanged")
control:Set("snappy")
assert(control:Get()=="snappy" and #callbacks==2 and callbacks[2]=="snappy","valid Set did not invoke the callback")
control:Set("snappy")
assert(control:Get()=="snappy" and #callbacks==3,"repeated valid Set behavior changed")
local failed=tab:SegmentedControl("Error isolation",{"one","two"},"one",function() error("expected QA callback error") end)
failed:Set("two")
assert(failed:Get()=="two" and #warnings==1 and warnings[1]:find("Segmented Error",1,true),"callback error escaped or prevented selected-state update")
local buttonCountBeforeEmpty=0
for _,object in ipairs(objects) do if object.ClassName=="TextButton" then buttonCountBeforeEmpty+=1 end end
local empty=tab:SegmentedControl("Empty options",{},"missing",function() error("must not be called") end)
local buttonCountAfterEmpty=0
for _,object in ipairs(objects) do if object.ClassName=="TextButton" then buttonCountAfterEmpty+=1 end end
assert(empty:Get()=="" and buttonCountAfterEmpty==buttonCountBeforeEmpty,"empty choices did not produce a control without buttons")
print("PASS segmented choice wiring, defaults, styling, silent/invalid/repeated Set, callback errors, and empty options")