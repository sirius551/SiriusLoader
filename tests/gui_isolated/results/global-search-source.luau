local function makeContainer()
    local container = {Children = {}, Visible = false}
    function container:GetChildren() return table.clone(self.Children) end
    function container:Add(child) table.insert(self.Children, child); child.Parent = self; return child end
    return container
end

local Theme = {Element = "element", ElementHover = "hover", Background = "background", Text = "text", Accent = "accent"}
local UIState = {
    ActiveTab = "Settings",
    TabOrder = {"Home", "Settings"},
    Tabs = {
        Home = {Page = {Visible = false}, Items = {}},
        Settings = {Page = {Visible = true}, Items = {}},
    },
}
local SearchBox = {Text = ""}
local searchTextSignal = {Callback = nil}
function SearchBox:GetPropertyChangedSignal(property)
    assert(property == "Text", "search binding requested an unexpected property")
    return searchTextSignal
end
function searchTextSignal:Connect(callback) self.Callback = callback; return {Disconnect = function() self.Callback = nil end} end
function searchTextSignal:Fire() if self.Callback then self.Callback() end end
local searchResults = makeContainer()
local emptyState = {Name = "GlobalSearchEmpty", Visible = false, LayoutOrder = 0}
searchResults:Add(emptyState)
local GlobalSearchUI = {Results = searchResults, Empty = emptyState}
local function isEffectivelyVisible(object)
    local current = object
    while current do
        if current.Visible == false then return false end
        current = current.Parent
    end
    return true
end
local function countResultRows()
    local count = 0
    for _, child in ipairs(GlobalSearchUI.Results:GetChildren()) do
        if child.Name == "GlobalSearchResultRow" then count += 1 end
    end
    return count
end
local function firstResultRow()
    for _, child in ipairs(GlobalSearchUI.Results:GetChildren()) do
        if child.Name == "GlobalSearchResultRow" then return child end
    end
end
local dashboardMode = false
local Enum = {Font = {GothamMedium = {}, GothamBold = {}}, TextXAlignment = {Left = {}, Center = {}}, TextYAlignment = {Center = {}}, TextTruncate = {AtEnd = {}}}
local UDim2 = {new = function(...) return {...} end, fromOffset = function(...) return {...} end}
local Vector2 = {new = function(x,y) return {x,y,X=x,Y=y} end}
local task = {spawn = function(callback) callback() end}
local RunService = {RenderStepped = {Wait = function() end}}
local SelectTab
local function Round() end
local function LocalizeText(value)
    if value == "Светлая тема" then return "Light theme" end
    return value
end
local function New(className, properties, parent)
    local object = properties or {}
    object.ClassName = className
    object.Parent = parent
    function object:Destroy()
        if self.Parent and self.Parent.Children then
            for index, child in ipairs(self.Parent.Children) do
                if child == self then table.remove(self.Parent.Children, index); break end
            end
        end
        self.Parent = nil
    end
    function object:IsA(kind) return self.ClassName == kind end
    local function makeSignal()
        return {
            Connect = function(self, callback) self.Callback = callback; return {Callback = callback} end,
            Fire = function(self, ...) if self.Callback then return self.Callback(...) end end,
        }
    end
    object.MouseButton1Click, object.MouseEnter = makeSignal(), makeSignal()
    if parent and parent.Add then parent:Add(object) end
    return object
end

local function ApplySearch()
    local q = string.lower(tostring(SearchBox.Text or "")):match("^%s*(.-)%s*$") or ""
    local function matches(value)
        if q == "" then return true end
        local original = tostring(value or "")
        if string.find(string.lower(original), q, 1, true) then return true end
        local localized = LocalizeText(original)
        return type(localized) == "string" and string.find(string.lower(localized), q, 1, true) ~= nil
    end

    -- Ненулевой запрос ищет по всему реестру всех вкладок. Сами панели вкладок
    -- временно скрываются, а выбор результата открывает нужный раздел и элемент.
    for _, child in ipairs(GlobalSearchUI.Results:GetChildren()) do
        if child.Name == "GlobalSearchResultRow" then child:Destroy() end
    end
    if q ~= "" then
        for _, tab in pairs(UIState.Tabs) do
            if tab.Page then tab.Page.Visible = false end
        end
        GlobalSearchUI.Results.Visible = true
        local resultCount = 0
        for _, tabName in ipairs(UIState.TabOrder) do
            local tab = UIState.Tabs[tabName]
            if tab then
                for _, item in ipairs(tab.Items) do
                    if item.Frame and item.Frame.Parent and (matches(item.Name) or matches(tabName)) then
                        resultCount += 1
                        local row = New("TextButton", {
                            Name = "GlobalSearchResultRow",
                            BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.08,
                            BorderSizePixel = 0, AutoButtonColor = false,
                            Size = UDim2.new(1, -8, 0, 46), LayoutOrder = resultCount + 2,
                            Text = "",
                        }, GlobalSearchUI.Results)
                        Round(row, 10)
                        New("UIStroke", {Color = Theme.ElementHover, Transparency = 0.62, Thickness = 1}, row)
                        New("TextLabel", {
                            BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 0),
                            Size = UDim2.new(1, -112, 1, 0),
                            Font = Enum.Font.GothamMedium, Text = tostring(item.Name or ""),
                            TextColor3 = Theme.Text, TextSize = 12, TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
                        }, row)
                        local category = New("TextLabel", {
                            BackgroundColor3 = Theme.Background, BackgroundTransparency = 0.12,
                            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0),
                            Size = UDim2.fromOffset(86, 24),
                            Font = Enum.Font.GothamBold, Text = tostring(tabName),
                            TextColor3 = Theme.Accent, TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd,
                            TextXAlignment = Enum.TextXAlignment.Center,
                        }, row)
                        Round(category, 7)

                        local targetItem, targetTab = item, tab
                        row.MouseButton1Click:Connect(function()
                            if not SelectTab then return end
                            SelectTab(tabName)
                            task.spawn(function()
                                RunService.RenderStepped:Wait()
                                RunService.RenderStepped:Wait()
                                if not targetItem.Frame or not targetItem.Frame.Parent or not targetTab.Page then return end

                                -- Если результат находится внутри свёрнутой карточки, раскрываем её.
                                if targetItem.Section then
                                    for _, sectionItem in ipairs(targetTab.Items) do
                                        if sectionItem.IsSection and sectionItem.Frame == targetItem.Section then
                                            local state, content = sectionItem.CollapseState, sectionItem.Content
                                            if state then
                                                state.Collapsed = false
                                                state.Generation = (state.Generation or 0) + 1
                                                if state.Tween then pcall(function() state.Tween:Cancel() end) state.Tween = nil end
                                            end
                                            if content then
                                                content.Visible = true
                                                content.AutomaticSize = Enum.AutomaticSize.Y
                                                content.Size = UDim2.new(1, 0, 0, 0)
                                            end
                                            for _, descendant in ipairs(sectionItem.Frame:GetDescendants()) do
                                                if descendant:IsA("TextLabel") and (descendant.Text == ">" or descendant.Text == "v") then
                                                    descendant.Text = "v"
                                                end
                                            end
                                            break
                                        end
                                    end
                                end

                                RunService.RenderStepped:Wait()
                                local page = targetTab.Page
                                local relativeY = targetItem.Frame.AbsolutePosition.Y - page.AbsolutePosition.Y
                                local desiredY = page.CanvasPosition.Y + relativeY - 18
                                local maxY = math.max(0, page.AbsoluteCanvasSize.Y - page.AbsoluteSize.Y)
                                page.CanvasPosition = Vector2.new(page.CanvasPosition.X, math.clamp(desiredY, 0, maxY))
                            end)
                        end)
                    end
                end
            end
        end
        GlobalSearchUI.Empty.Visible = resultCount == 0
        GlobalSearchUI.Empty.LayoutOrder = 2
        return
    end

    GlobalSearchUI.Results.Visible = false
    for name, tab in pairs(UIState.Tabs) do
        if tab.Page then tab.Page.Visible = (name == UIState.ActiveTab) end
    end

    -- Сброс запроса возвращает обычное содержимое активной вкладки с учётом сворачивания.
    local tab = UIState.Tabs[UIState.ActiveTab]
    if not tab then return end
    if dashboardMode then
        for _, item in ipairs(tab.Items) do
            if item.Frame then item.Frame.Visible = true end
            if item.IsSection and item.Content and item.CollapseState then
                local state, content = item.CollapseState, item.Content
                state.Generation += 1
                if state.Tween then pcall(function() state.Tween:Cancel() end) state.Tween = nil end
                if state.Collapsed then
                    content.Visible = false
                    content.AutomaticSize = Enum.AutomaticSize.None
                    content.Size = UDim2.new(1, 0, 0, 0)
                else
                    content.Visible = true
                    content.AutomaticSize = Enum.AutomaticSize.Y
                    content.Size = UDim2.new(1, 0, 0, 0)
                end
            end
        end
    else
        for _, item in ipairs(tab.Items) do
            if item.Frame then item.Frame.Visible = true end
        end
    end
end
SearchBox:GetPropertyChangedSignal("Text"):Connect(ApplySearch)

SelectTab = function(name)
    UIState.ActiveTab = name
    for tabName, tab in pairs(UIState.Tabs) do tab.Page.Visible = tabName == name end
    SearchBox.Text = ""
    ApplySearch()
end

local function addItem(tabName, itemName)
    local frame = {Parent = true, Visible = true}
    local item = {Name = itemName, Frame = frame}
    table.insert(UIState.Tabs[tabName].Items, item)
    return item
end
local settingsItem = addItem("Settings", "Светлая тема")
local homeItem = addItem("Home", "Menu scale")
settingsItem.Frame.AbsolutePosition = {Y = 125}
homeItem.Frame.AbsolutePosition = {Y = 260}
UIState.Tabs.Settings.Page.AbsolutePosition = {Y = 100}
UIState.Tabs.Settings.Page.CanvasPosition = Vector2.new(0, 0)
UIState.Tabs.Settings.Page.AbsoluteCanvasSize = {Y = 500}
UIState.Tabs.Settings.Page.AbsoluteSize = {Y = 200}
UIState.Tabs.Home.Page.AbsolutePosition = {Y = 100}
UIState.Tabs.Home.Page.CanvasPosition = Vector2.new(0, 5)
UIState.Tabs.Home.Page.AbsoluteCanvasSize = {Y = 500}
UIState.Tabs.Home.Page.AbsoluteSize = {Y = 200}

ApplySearch()
assert(GlobalSearchUI.Results.Visible == false and UIState.Tabs.Settings.Page.Visible and not UIState.Tabs.Home.Page.Visible, "empty search should restore active page")
assert(settingsItem.Frame.Visible and homeItem.Frame.Visible, "empty search should restore active tab items")
print("PASS empty query restores active page and items")

SearchBox.Text = "  light THEME  "
ApplySearch()
assert(GlobalSearchUI.Results.Visible and not UIState.Tabs.Settings.Page.Visible and not UIState.Tabs.Home.Page.Visible, "non-empty query should replace pages with global results")
assert(GlobalSearchUI.Empty.Visible == false and countResultRows() == 1, "localized case-insensitive query should produce one result")
assert(firstResultRow() and firstResultRow().ClassName == "TextButton", "search result should be a button")
print("PASS trimmed, case-insensitive localized query returns expected result")

SearchBox.Text = "home"
ApplySearch()
assert(countResultRows() == 1 and firstResultRow().Parent == GlobalSearchUI.Results, "tab-name match should replace prior result rows")
print("PASS global tab-name match replaces prior result rows")

SearchBox.Text = "menu scale"
ApplySearch()
assert(countResultRows() == 1 and firstResultRow().Parent == GlobalSearchUI.Results, "global search should find a result outside the active tab")
local homeResult = firstResultRow()
homeResult.MouseButton1Click:Fire()
assert(UIState.ActiveTab == "Home" and UIState.Tabs.Home.Page.Visible and not UIState.Tabs.Settings.Page.Visible, "result action should navigate to its owning tab")
assert(SearchBox.Text == "" and not GlobalSearchUI.Results.Visible and countResultRows() == 0, "result navigation should clear and remove search results")
assert(UIState.Tabs.Home.Page.CanvasPosition[2] == 147, "result action should scroll the target row into the expected viewport position")
print("PASS result selection clears search, navigates globally, and scrolls to the item")

SearchBox.Text = "no such component"
ApplySearch()
assert(#GlobalSearchUI.Results:GetChildren() == 1 and GlobalSearchUI.Empty.Visible and isEffectivelyVisible(GlobalSearchUI.Empty), "unmatched query should show empty state and no result rows")
SearchBox.Text = "   "
ApplySearch()
assert(not GlobalSearchUI.Results.Visible and not isEffectivelyVisible(GlobalSearchUI.Empty) and UIState.Tabs[UIState.ActiveTab].Page.Visible, "whitespace query should hide empty state and restore the current active page")
print("PASS no-match and whitespace queries update empty state and restore navigation")

SearchBox.Text = 5
ApplySearch()
assert(GlobalSearchUI.Results.Visible and GlobalSearchUI.Empty.Visible and countResultRows() == 0, "numeric malformed query should be safely stringified to a no-match")
SearchBox.Text = {}
ApplySearch()
assert(GlobalSearchUI.Results.Visible and GlobalSearchUI.Empty.Visible and countResultRows() == 0, "table malformed query should be safely stringified to a no-match")
SearchBox.Text = false
ApplySearch()
assert(not GlobalSearchUI.Results.Visible and UIState.Tabs[UIState.ActiveTab].Page.Visible, "false malformed query should follow the empty-query fallback")
print("PASS malformed query types are contained and clear back to the active tab")

SearchBox.Text = "light theme"
ApplySearch()
assert(countResultRows() == 1, "repeat query after clear should rebuild results")
print("PASS repeated search after clear is stable")

SearchBox.Text = "signal-no-match"
searchTextSignal:Fire()
assert(GlobalSearchUI.Results.Visible and GlobalSearchUI.Empty.Visible and countResultRows() == 0, "Text property signal did not invoke the production search callback")
SearchBox.Text = ""
searchTextSignal:Fire()
assert(not GlobalSearchUI.Results.Visible and UIState.Tabs[UIState.ActiveTab].Page.Visible, "Text property signal did not restore pages after clearing search")
print("PASS production Text property signal invokes ApplySearch and restores state")
