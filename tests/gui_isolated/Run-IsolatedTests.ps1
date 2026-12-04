param([string]$LuauPath = "..\..\..\luau-tools\luau.exe")
$ErrorActionPreference = "Stop"
$testDir = $PSScriptRoot
$repoRoot = (Resolve-Path (Join-Path $testDir "..\..")).Path
$source = [System.IO.File]::ReadAllText((Join-Path $repoRoot "SiriusLoader.lua"), [System.Text.Encoding]::UTF8)
$resultsDir = Join-Path $testDir "results"
New-Item -ItemType Directory -Force $resultsDir | Out-Null
$newline = [Environment]::NewLine

function Get-SourceBlock([string]$Text, [string]$Start, [string]$End) {
    $startAt = $Text.IndexOf($Start, [System.StringComparison]::Ordinal)
    if ($startAt -lt 0) { throw "Source marker not found: $Start" }
    $endAt = $Text.IndexOf($End, $startAt + $Start.Length, [System.StringComparison]::Ordinal)
    if ($endAt -lt 0) { throw "End marker not found: $End" }
    return $Text.Substring($startAt, $endAt - $startAt).TrimEnd()
}

$sourceLinkedFixtures = @(
    @{ File="localization-smoke.luau"; Start="local function LocalizeText(value)"; End="local function SaveConfig()" },
    @{ File="bind-parser-smoke.luau"; Start="local function ParseBindName(value)"; End="Config.HiddenTabs =" },
    @{ File="profile-path-smoke.luau"; Start="local function ProfilePath(name)"; End="local function EnsureProfilesDir()" }
)
foreach ($fixture in $sourceLinkedFixtures) {
    $snippet = Get-SourceBlock $source $fixture.Start $fixture.End
    $fixtureText = [System.IO.File]::ReadAllText((Join-Path $testDir $fixture.File), [System.Text.Encoding]::UTF8)
    if (-not $fixtureText.Contains($snippet)) { throw "Fixture is stale relative to source: $($fixture.File)" }
}
$navigationSource = Get-SourceBlock $source "SelectTab = function(name)" "local function CreateTab(name, icon)"
$navigationTest = @"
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
"@ + $newline + $navigationSource + @"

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
"@

$themeSource = Get-SourceBlock $source "local function ApplyFullTheme(light)" "local SelectTab -- forward declaration"
$themeTest = @"
local THEMES = {
 dark={Background="d-bg",Top="d-top",Sidebar="d-side",Element="d-element",ElementHover="d-hover",Text="d-text",SubText="d-sub"},
 light={Background="l-bg",Top="l-top",Sidebar="l-side",Element="l-element",ElementHover="l-hover",Text="l-text",SubText="l-sub"},
}
local Theme={Accent="accent",Background="d-bg",Top="d-top",Sidebar="d-side",Element="d-element",ElementHover="d-hover",Text="d-text",SubText="d-sub"}
local isLightTheme=false
local BgObjects={}
local ScreenGui, MainFrame=nil,nil
local SiriusThemeHooks, ToggleThemeRefreshers={},{}
local refreshTabsCount=0
local function RefreshTabs() refreshTabsCount += 1 end
local toggleFrame={Parent=true}
local hovered, toggleRowColor=true,"stale"
local oldTween={cancelled=false,Cancel=function(self) self.cancelled=true end}
local toggleColorTween=oldTween
local function refreshToggleColor()
 if toggleColorTween then pcall(function() toggleColorTween:Cancel() end) end
 toggleRowColor=hovered and (Theme.ElementHover.."+"..Theme.Accent) or Theme.Element
end
table.insert(ToggleThemeRefreshers,function()
 if not toggleFrame or not toggleFrame.Parent then return false end
 refreshToggleColor()
 return true
end)
"@ + $newline + $themeSource + @"

ApplyFullTheme(true)
assert(isLightTheme and Theme.Element=="l-element" and Theme.Text=="l-text","light palette was not applied")
assert(toggleRowColor=="l-hover+accent" and oldTween.cancelled,"hovered toggle retained stale theme/tween")
assert(refreshTabsCount==1 and #ToggleThemeRefreshers==1,"theme refresh did not refresh tabs or preserve live refresher")
print("PASS light theme refreshes hovered toggle and cancels stale tween")
hovered=false
ApplyFullTheme(false)
assert(not isLightTheme and Theme.Element=="d-element" and toggleRowColor=="d-element","dark palette did not restore idle toggle")
assert(refreshTabsCount==2,"dark theme must refresh tabs")
print("PASS dark theme refreshes idle toggle")
toggleFrame.Parent=false
table.insert(ToggleThemeRefreshers,function() error("isolated callback error") end)
ApplyFullTheme(true)
assert(#ToggleThemeRefreshers==0,"dead or throwing theme callbacks were not removed")
print("PASS dead and failing theme callbacks are isolated and removed")
"@

$encoding = [System.Text.UTF8Encoding]::new($false)
$saveConfigSource = Get-SourceBlock $source "local function SaveConfig()" "if Config.__SiriusPersistMigration"
$saveConfigTest = @"
local Config = {LightTheme=false, Scale=0.9}
local CONFIG_FILE = "temporary-config.json"
local HttpService = {JSONEncode=function(_, value) assert(value == Config); return "mock-json" end}
local writes, shouldFail = {}, false
local function writefile(path, payload)
 if shouldFail then error("mock writer failure") end
 table.insert(writes, {path=path, payload=payload})
end
"@ + $newline + $saveConfigSource + @"

SaveConfig()
assert(#writes==1 and writes[1].path==CONFIG_FILE and writes[1].payload=="mock-json", "config was not written to the temporary sink")
Config.LightTheme=true
SaveConfig()
assert(#writes==2, "repeated save did not persist updated config")
print("PASS repeated config saves persist updated test state")
shouldFail=true
local ok=pcall(SaveConfig)
assert(ok and #writes==2, "writer failure escaped SaveConfig or recorded a write")
print("PASS writer failure is contained")
writefile=nil
assert(pcall(SaveConfig), "missing writer should be a safe no-op")
print("PASS missing writer is a safe no-op")
"@
[System.IO.File]::WriteAllText((Join-Path $resultsDir "config-persistence-source.luau"), $saveConfigTest, $encoding)
$encoding = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText((Join-Path $resultsDir "navigation-source.luau"),$navigationTest,$encoding)
[System.IO.File]::WriteAllText((Join-Path $resultsDir "theme-source.luau"),$themeTest,$encoding)

Push-Location $testDir
try {
 $lines=[System.Collections.Generic.List[string]]::new()
 $lines.Add("SiriusLoader isolated GUI QA")
 $lines.Add("Source: current SiriusLoader.lua")
 $lines.Add("Luau CLI: $LuauPath")
 $lines.Add("Harnesses: current SelectTab and ApplyFullTheme source bodies")
 $failed=0
 $tests=@(Get-ChildItem -File -Filter "*.luau" | Sort-Object Name)
 $tests+=Get-Item "results\navigation-source.luau","results\theme-source.luau","results\config-persistence-source.luau"
 foreach($test in $tests) {
  if($test.DirectoryName -eq (Get-Location).Path){$relative=$test.Name}else{$relative="results\$($test.Name)"}
  $output=(& $LuauPath $relative 2>&1 | Out-String).Trim()
  $code=$LASTEXITCODE
  if($code -eq 0){$lines.Add("PASS $relative")}else{$failed++;$lines.Add("FAIL $relative (exit $code)")}
  if($output){$lines.Add($output)}
  $lines.Add("")
 }
 $lines.Insert(4,"Tests: $($tests.Count); failed: $failed")
 while($lines.Count -gt 0 -and $lines[$lines.Count-1] -eq ""){$lines.RemoveAt($lines.Count-1)}
 $path=Join-Path $resultsDir "latest.txt"
 [System.IO.File]::WriteAllLines($path,$lines,$encoding)
 Get-Content $path
 if($failed -gt 0){exit 1}
} finally {Pop-Location}
