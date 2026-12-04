param([string]$LuauPath = "..\..\..\luau-tools\luau.exe")
$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false
$testDir = $PSScriptRoot
$repoRoot = (Resolve-Path (Join-Path $testDir "..\..")).Path
$source = [System.IO.File]::ReadAllText((Join-Path $repoRoot "SiriusLoader.lua"), [System.Text.Encoding]::UTF8)
$resultsDir = Join-Path $testDir "results"
New-Item -ItemType Directory -Force $resultsDir | Out-Null
trap {
    try {
        $failureText = ($_ | Out-String).Trim()
        [System.IO.File]::WriteAllText((Join-Path $resultsDir "latest.txt"), "FAIL runner setup/source check" + [Environment]::NewLine + $failureText, [System.Text.UTF8Encoding]::new($false))
    } catch {}
    exit 1
}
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
    @{ File="color-input-smoke.luau"; Start="local function parseHex()"; End="hexBox.FocusLost:Connect(function()" },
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
$configStart = $source.IndexOf("local CONFIG_FILE =")
$configLoadStart = $source.IndexOf("pcall(function()", $configStart)
$configNormalizeStart = $source.IndexOf('if type(Config.Accent) ~= "table"', $configLoadStart)
$configLoadEnd = $source.LastIndexOf("end)", $configNormalizeStart, [System.StringComparison]::Ordinal)
if ($configStart -lt 0 -or $configLoadStart -lt 0 -or $configNormalizeStart -lt 0 -or $configLoadEnd -lt $configLoadStart) { throw "Unable to locate startup config-load block" }
$configLoadSource = $source.Substring($configLoadStart, $configLoadEnd + 4 - $configLoadStart)
$configLoadTest = @"
local CONFIG_FILE="temporary-config.json"
local payload=nil
local decodeCount=0
local Config={LightTheme=false,Language=nil,HiddenTabs={Keep=true},HiddenTabsVersion=2,MenuBlurEnabled=true,MenuBlurSize=16,MenuBlurDefaultsVersion=2}
local function resetConfig()
 Config={LightTheme=false,Language=nil,HiddenTabs={Keep=true},HiddenTabsVersion=2,MenuBlurEnabled=true,MenuBlurSize=16,MenuBlurDefaultsVersion=2}
end
local function isfile(path) assert(path==CONFIG_FILE); return payload~=nil end
local function readfile(path) assert(path==CONFIG_FILE); return payload end
local HttpService={JSONDecode=function(_,value) decodeCount+=1; if value=="invalid-json" then error("controlled decode error") end; return value end}
local function loadConfig()
"@ + $newline + $configLoadSource + @"
end

resetConfig(); payload=nil
assert(pcall(loadConfig) and Config.HiddenTabs.Keep and decodeCount==0,"missing file changed defaults")
print("PASS absent config preserves defaults without decoding")
payload={LightTheme=true,Language="ru",HiddenTabs={Movement=true},HiddenTabsVersion=2,MenuBlurEnabled=false,MenuBlurSize=22,MenuBlurDefaultsVersion=2}
assert(pcall(loadConfig),"valid config load raised")
assert(Config.LightTheme and Config.Language=="ru" and Config.HiddenTabs.Movement and not Config.HiddenTabs.Keep,"valid persisted settings were not restored")
assert(Config.MenuBlurEnabled==false and Config.MenuBlurSize==22 and Config.__SiriusPersistMigration==nil,"current schema triggered migration")
local savedDecodeCount=decodeCount
assert(pcall(loadConfig) and decodeCount==savedDecodeCount+1 and Config.HiddenTabs.Movement,"repeated load did not remain stable")
print("PASS current config restore and repeated load")
resetConfig()
payload={LightTheme=true,HiddenTabs={Legacy=true},HiddenTabsVersion=1,MenuBlurEnabled=false,MenuBlurSize=2,MenuBlurDefaultsVersion=1}
assert(pcall(loadConfig),"legacy config migration raised")
assert(next(Config.HiddenTabs)==nil and Config.HiddenTabsVersion==2,"stale hidden tabs were not reset")
assert(Config.MenuBlurEnabled==true and Config.MenuBlurSize==16 and Config.MenuBlurDefaultsVersion==2 and Config.__SiriusPersistMigration==true,"legacy blur defaults were not migrated")
print("PASS legacy config migration applies current safe defaults")
resetConfig(); payload="invalid-json"
assert(pcall(loadConfig) and Config.LightTheme==false and Config.HiddenTabs.Keep,"decode error escaped or partially changed config")
payload=42
assert(pcall(loadConfig) and Config.LightTheme==false and Config.HiddenTabs.Keep,"non-table config changed defaults")
readfile=function() error("controlled read error") end
payload={}
assert(pcall(loadConfig) and Config.LightTheme==false,"read error escaped or partially changed config")
print("PASS malformed config, non-table payload, and read errors are contained")
"@
[System.IO.File]::WriteAllText((Join-Path $resultsDir "config-load-source.luau"),$configLoadTest,$encoding)

$choiceStart = $source.IndexOf("local function createChoiceWidget(")
if ($choiceStart -lt 0) { throw "Unable to locate createChoiceWidget source block" }
$choiceRegion = $source.Substring($choiceStart)
$dropdownNotifySource = Get-SourceBlock $choiceRegion "local function notifyChange(silent)" "local popup, overlay"
$dropdownSetSource = Get-SourceBlock $choiceRegion "local function setValue(value, silent)" "local choiceRowHeight"
$dropdownTest = @"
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
"@ + $newline + $dropdownNotifySource + $newline + $dropdownSetSource + @"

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
"@
[System.IO.File]::WriteAllText((Join-Path $resultsDir "dropdown-source.luau"),$dropdownTest,$encoding)
$popupGeometrySource = Get-SourceBlock $choiceRegion "local viewport = workspace.CurrentCamera" "overlay = New("
$popupTest = @"
local function calculatePopup(viewportX,viewportY,buttonX,buttonY,buttonW,buttonH,optionCount,mobile)
 local workspace={CurrentCamera={ViewportSize={X=viewportX,Y=viewportY}}}
 local bootViewport={X=viewportX,Y=viewportY}
 local isMobile=mobile
 local values={}
 for i=1,optionCount do table.insert(values,{value=tostring(i)}) end
 local choiceRowHeight=isMobile and 42 or 34
 local chooseButton={AbsolutePosition={X=buttonX,Y=buttonY},AbsoluteSize={X=buttonW,Y=buttonH}}
"@ + $newline + $popupGeometrySource + @"

 return x,y,width,height
end
local x,y,w,h=calculatePopup(800,600,250,280,200,30,3,false)
assert(w==360 and h==175 and x==90 and y==314,"desktop popup should open below with expected bounds")
print("PASS desktop dropdown popup placement below anchor")
local topX,topY,topW,topH=calculatePopup(800,600,250,550,200,30,3,false)
assert(topY==371 and topY+topH<=592,"popup near bottom should flip above and remain in viewport")
print("PASS dropdown popup flips above when bottom space is insufficient")
local narrowX,narrowY,narrowW,narrowH=calculatePopup(220,180,205,140,100,25,4,false)
assert(narrowX>=20 and narrowX+narrowW<=200 and narrowY>=8 and narrowY+narrowH<=172,"narrow viewport popup escaped margins")
print("PASS dropdown popup fits narrow viewport margins")
local mobileX,mobileY,mobileW,mobileH=calculatePopup(320,568,100,500,180,32,2,true)
assert(mobileX>=10 and mobileX+mobileW<=310 and mobileY>=8 and mobileY+mobileH<=560,"mobile popup escaped viewport")
print("PASS mobile dropdown popup fits viewport")
"@
[System.IO.File]::WriteAllText((Join-Path $resultsDir "dropdown-placement-source.luau"),$popupTest,$encoding)
$rgbCallbackSource = Get-SourceBlock $source "rgbBox.FocusLost:Connect(function()" "alphaBox.FocusLost:Connect(function()"
$rgbTest = @"
local rgbBox={Text=""}
local notifyCalls,refreshCalls={},0
local red,green,blue=10,20,30
local refreshSilent=nil
local function Notify(...) table.insert(notifyCalls,{...}) end
local function refreshColor(silent) refreshCalls+=1; refreshSilent=silent end
local focusLostCallback=nil
rgbBox.FocusLost={Connect=function(_,callback) focusLostCallback=callback end}
"@ + $newline + $rgbCallbackSource + @"

rgbBox.Text="10.4, 20.5 300"
focusLostCallback()
assert(red==10 and green==21 and blue==255 and refreshCalls==1 and refreshSilent==false,"valid RGB input did not round/clamp and refresh")
print("PASS RGB field valid values round, clamp, and refresh")
rgbBox.Text="-6, 260, 8.7"
focusLostCallback()
assert(red==0 and green==255 and blue==9 and refreshCalls==2,"out-of-range RGB values did not clamp")
print("PASS RGB field out-of-range values clamp")
rgbBox.Text="1, nope, 3"
focusLostCallback()
assert(red==0 and green==255 and blue==9 and refreshCalls==3 and refreshSilent==true and #notifyCalls==1,"invalid RGB input changed color or missed error handling")
rgbBox.Text="1,2,3,4"
focusLostCallback()
assert(red==0 and green==255 and blue==9 and refreshCalls==4 and #notifyCalls==2,"wrong RGB arity changed color")
print("PASS RGB field invalid and repeated events preserve state and notify")
"@
[System.IO.File]::WriteAllText((Join-Path $resultsDir "rgb-input-source.luau"),$rgbTest,$encoding)
$encoding = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText((Join-Path $resultsDir "navigation-source.luau"),$navigationTest,$encoding)
[System.IO.File]::WriteAllText((Join-Path $resultsDir "theme-source.luau"),$themeTest,$encoding)

Push-Location $testDir
try {
 $lines=[System.Collections.Generic.List[string]]::new()
 $lines.Add("SiriusLoader isolated GUI QA")
 $lines.Add("Source: current SiriusLoader.lua")
 $lines.Add("Luau CLI: $LuauPath")
$lines.Add("Generated tests link to current source by exact marker-delimited block extraction; guarded fixtures fail on drift.")
 $lines.Add("Source blocks: SelectTab; ApplyFullTheme; SaveConfig; startup config load; createChoiceWidget notifyChange/setValue and popup geometry; guarded LocalizeText, ParseBindName, ProfilePath, color parseHex, SnapshotState, ApplySnapshot, SaveProfile, LoadProfile")
  $lines.Add("TRACE results/navigation-source.luau <- SiriusLoader.lua: SelectTab = function(name) .. local function CreateTab(name, icon) [fresh extract]")
 $lines.Add("TRACE results/theme-source.luau <- SiriusLoader.lua: local function ApplyFullTheme(light) .. SelectTab forward declaration [fresh extract]")
 $lines.Add("TRACE results/config-persistence-source.luau <- SiriusLoader.lua: local function SaveConfig() .. migration guard [fresh extract]")
 $lines.Add("TRACE results/config-load-source.luau <- SiriusLoader.lua: CONFIG_FILE load pcall .. before Accent normalization [fresh extract]")
 $lines.Add("TRACE results/dropdown-source.luau <- SiriusLoader.lua: createChoiceWidget local notifyChange/setValue [fresh extracts]")
 $lines.Add("TRACE results/dropdown-placement-source.luau <- SiriusLoader.lua: createChoiceWidget openPopup viewport/width/height/x/y calculations [fresh extract]")
 $lines.Add("TRACE results/rgb-input-source.luau <- SiriusLoader.lua: rgbBox.FocusLost callback through before alphaBox.FocusLost [fresh extract]")
 $lines.Add("TRACE guarded copies: LocalizeText, ParseBindName, parseHex, ProfilePath, SnapshotState, ApplySnapshot, SaveProfile, LoadProfile [exact-body match required]")
 $lines.Add("TRACE model-only: mobile-layout, safe-config reset model, toggle-theme refresher, unload cleanup loop")
$failed=0
 $tests=@(Get-ChildItem -File -Filter "*.luau" | Sort-Object Name)
 $tests+=Get-Item "results\navigation-source.luau","results\theme-source.luau","results\config-persistence-source.luau","results\config-load-source.luau","results\dropdown-source.luau","results\dropdown-placement-source.luau","results\rgb-input-source.luau"
 foreach($test in $tests) {
  if($test.DirectoryName -eq (Get-Location).Path){$relative=$test.Name}else{$relative="results\$($test.Name)"}
  $ran++
  $output=(& $LuauPath $relative 2>&1 | Out-String).Trim()
  $code=$LASTEXITCODE
  if($code -eq 0){$lines.Add("PASS $relative")}
  else {
   $failed++
   $lines.Add("FAIL $relative (exit $code)")
   if($output){$lines.Add($output)}
   $lines.Add("")
   break
  }
  if($output){$lines.Add($output)}
  $lines.Add("")
 }
 $lines.Insert(4,"Tests run: $ran of $($tests.Count); failed: $failed")
 while($lines.Count -gt 0 -and $lines[$lines.Count-1] -eq ""){$lines.RemoveAt($lines.Count-1)}
 $path=Join-Path $resultsDir "latest.txt"
 [System.IO.File]::WriteAllLines($path,$lines,$encoding)
 Get-Content $path
 if($failed -gt 0){exit 1}
} finally {Pop-Location}
