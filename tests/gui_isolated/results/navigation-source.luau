local SelectTab
local Config = {HiddenTabs = {Home = true, Settings = true, Movement = true}}
local UIState = {ActiveTab="Home", Tabs={Home={Page={Visible=true}}, Settings={Page={Visible=false}}, Movement={Page={Visible=false}}}, TabButtons={}}
local releaseCount = 0
local ActiveSliderDrag = {Release=function() releaseCount += 1 end}
local isMobile, dashboardMode = false, true
local PageTitle, SearchBox = {Text=""}, {Text="stale query"}
local applySearchCount, refreshCount = 0, 0
local function ApplySearch() applySearchCount += 1; assert(SearchBox.Text == "", "tab selection must clear stale search") end
local function RefreshTabs() refreshCount += 1 end
SelectTab = function(name)
    if Config.HiddenTabs[name] == true and name ~= "Home" and name ~= "Settings" then name = "Home" end
    if UIState.ActiveTab ~= name and ActiveSliderDrag and ActiveSliderDrag.Release then
        pcall(ActiveSliderDrag.Release)
    end
    UIState.ActiveTab = name
    if isMobile and UIState.TabButtons[name] then
        task.defer(function()
            local selectedButton = UIState.TabButtons[name]
            if selectedButton and selectedButton.Parent == Sidebar then
                local relativeX = selectedButton.AbsolutePosition.X - Sidebar.AbsolutePosition.X
                local targetX = math.max(0, relativeX - (Sidebar.AbsoluteSize.X - selectedButton.AbsoluteSize.X) * 0.5)
                local maxX = math.max(0, Sidebar.AbsoluteCanvasSize.X - Sidebar.AbsoluteSize.X)
                Sidebar.CanvasPosition = Vector2.new(math.clamp(targetX, 0, maxX), 0)
            end
        end)
    end
    if PageTitle then PageTitle.Text = name end
    for n, t in pairs(UIState.Tabs) do
        t.Page.Visible = (n == name)
        if n == name and not dashboardMode then
            t.Page.Position = UDim2.new(0, 7, 0, 0)
            Tween(t.Page, 0.2, {Position = UDim2.new(0, 0, 0, 0)}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        elseif not dashboardMode then
            t.Page.Position = UDim2.new(0, 0, 0, 0)
        end
    end
    SearchBox.Text = ""
    ApplySearch()
    RefreshTabs()
end
SelectTab("Settings")
assert(UIState.ActiveTab == "Settings", "Settings must remain reachable when hidden")
assert(UIState.Tabs.Settings.Page.Visible and not UIState.Tabs.Home.Page.Visible and not UIState.Tabs.Movement.Page.Visible, "only selected page should be visible")
assert(PageTitle.Text == "Settings" and releaseCount == 1, "selection must update title and release active drag")
assert(SearchBox.Text == "" and applySearchCount == 1 and refreshCount == 1, "selection must clear search and refresh tabs")
print("PASS settings navigation, visibility, search reset, and drag release")
SelectTab("Movement")
assert(UIState.ActiveTab == "Home", "hidden category must fall back to Home")
assert(UIState.Tabs.Home.Page.Visible and not UIState.Tabs.Settings.Page.Visible and not UIState.Tabs.Movement.Page.Visible, "fallback must show Home only")
assert(releaseCount == 2 and refreshCount == 2, "fallback should release and refresh")
print("PASS hidden category fallback and page visibility")
SelectTab("Home")
assert(releaseCount == 2 and refreshCount == 3, "reselecting current tab must not release drag again")
print("PASS repeated selection does not repeat drag release")