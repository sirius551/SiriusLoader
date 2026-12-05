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

$parseBindSource = Get-SourceBlock $source "local function ParseBindName(value)" "Config.HiddenTabs ="
$parseBindTest = @"
local Enum={KeyCode={Q=true,E=true,LeftControl=true,RightControl=true,LeftShift=true,RightShift=true,LeftAlt=true,RightAlt=true}}
"@ + $newline + $parseBindSource + @"

local key,mods=ParseBindName("Ctrl+Shift+Q")
assert(key=="Q" and mods.Ctrl and mods.Shift and not mods.Alt,"valid combined modifiers failed")
print("PASS valid combined modifiers")
key,mods=ParseBindName("Alt+E")
assert(key=="E" and mods.Alt and not mods.Ctrl and not mods.Shift,"single modifier failed")
print("PASS valid single modifier")
key,mods=ParseBindName("LeftShift")
assert(key=="LeftShift" and not mods.Shift,"standalone modifier key should be allowed")
print("PASS standalone modifier key")
for _,bad in ipairs({"", "Unknown", "Shift+LeftShift", "Ctrl+LeftControl", "Alt+RightAlt", "Shift+Q+Q", "Ctrl++Q", "Meta+Q", "Q+Shift", 42, false}) do
 assert(ParseBindName(bad)==nil,"invalid bind should be rejected: "..tostring(bad))
end
print("PASS invalid, empty, duplicate, unknown, and self-modifying binds")
local firstKey,firstMods=ParseBindName("Ctrl+Q")
local secondKey,secondMods=ParseBindName("Ctrl+Q")
assert(firstKey==secondKey and firstMods.Ctrl and secondMods.Ctrl and firstMods~=secondMods,"repeated parse should be stable and return fresh modifier state")
print("PASS repeated parse does not share mutable state")
"@

$localizeSource = Get-SourceBlock $source "local function LocalizeText(value)" "local function SaveConfig()"
$englishPhraseMatch = [regex]::Match($localizeSource, '(?m)^\s*\["([^"]+)"\]\s*=\s*"Selected player",?')
$onWordMatch = [regex]::Match($localizeSource, '(?m)^\s*\["([^"]+)"\]\s*=\s*"ON",?')
$russianPhraseMatch = [regex]::Match($localizeSource, '(?m)^\s*\["Selected player"\]\s*=\s*("[^"]+"),?')
$russianWordKeyMatch = $onWordMatch
if (-not $englishPhraseMatch.Success -or -not $onWordMatch.Success -or -not $russianPhraseMatch.Success) { throw "Localization fixture phrases are missing from current LocalizeText source" }
$localizationTest = @"
local Config={Language="en"}
"@ + $newline + $localizeSource + @"

local englishPhraseKey="$($englishPhraseMatch.Groups[1].Value)"
local englishWordKey="$($onWordMatch.Groups[1].Value)"
local russianWordKey=englishWordKey
assert(LocalizeText(englishPhraseKey)=="Selected player","exact English phrase translation failed")
assert(LocalizeText(englishWordKey)=="ON","word-level English translation failed")
assert(LocalizeText("unmapped QA phrase")=="unmapped QA phrase","unknown English text should remain unchanged")
print("PASS English exact, word-level, and unknown translation")
Config.Language="ru"
assert(LocalizeText("Selected player")==$($russianPhraseMatch.Groups[1].Value),"exact Russian phrase translation failed")
assert(LocalizeText("ON")==russianWordKey,"word-level Russian translation failed")
assert(LocalizeText("")=="" and LocalizeText(nil)==nil and LocalizeText(7)==7,"empty or non-string input should pass through")
print("PASS Russian translations and empty/non-string input")
Config.Language="unsupported"
assert(LocalizeText(englishPhraseKey)==englishPhraseKey,"unsupported language should preserve source text")
Config.Language="en"
assert(LocalizeText(englishPhraseKey)=="Selected player","repeated localization should be stable")
print("PASS invalid-language fallback and repeated calls")
"@
$setupLangSource = Get-SourceBlock $source "local function SetupLang(lang)" "if Config.Language then"
$loadingMatches = [regex]::Matches($setupLangSource, '(?m)^\s*loading\s*=\s*("[^"]+")')
$soundOnMatches = [regex]::Matches($setupLangSource, '(?m)^\s*soundOn\s*=\s*("[^"]+")')
if ($loadingMatches.Count -lt 2 -or $soundOnMatches.Count -lt 2) { throw "SetupLang expected labels are missing from current source" }
$russianLoadingMatch = $loadingMatches[$loadingMatches.Count - 1]
$russianOnMatch = $soundOnMatches[$soundOnMatches.Count - 1]
$setupLangTest = @"
local Config={Language=nil}
local Lang={}
"@ + $newline + $setupLangSource + @"

SetupLang("en")
assert(Config.Language=="en" and Lang.loading=="Loading..." and Lang.soundOn=="ON" and Lang.langPromptB1=="Russian" and Lang.langPromptB2=="English","English language state was not applied")
print("PASS SetupLang applies English labels and language state")
SetupLang("ru")
assert(Config.Language=="ru" and Lang.loading==$($russianLoadingMatch.Groups[1].Value) and Lang.soundOn==$($russianOnMatch.Groups[1].Value),"Russian language state was not applied")
print("PASS SetupLang applies Russian labels and language state")
SetupLang("en")
assert(Config.Language=="en" and Lang.loading=="Loading..." and Lang.soundOn=="ON","repeated language switch did not restore English")
print("PASS repeated language switch is stable")
"@
$colorTemplate = [System.IO.File]::ReadAllText((Join-Path $testDir "fixtures\color-input.template"), [System.Text.Encoding]::UTF8)
$parseHexSource = Get-SourceBlock $source "local function parseHex()" "hexBox.FocusLost:Connect(function()"
$colorTemplate = $colorTemplate.Replace("__PARSE_HEX__", $parseHexSource)
if ($colorTemplate -match "__[A-Z_]+__") { throw "Color input test template contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "color-input-source.luau"), $colorTemplate, [System.Text.UTF8Encoding]::new($false))
$profileTemplate = [System.IO.File]::ReadAllText((Join-Path $testDir "fixtures\profile-memory.template"), [System.Text.Encoding]::UTF8)
$profilePathTemplate = [System.IO.File]::ReadAllText((Join-Path $testDir "fixtures\profile-path.template"), [System.Text.Encoding]::UTF8)
$profilePathSource = Get-SourceBlock $source "local function ProfilePath(name)" "local function EnsureProfilesDir()"
$profilePathTemplate = $profilePathTemplate.Replace("__PROFILE_PATH__", $profilePathSource)
if ($profilePathTemplate -match "__[A-Z_]+__") { throw "Profile path test template contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "profile-path-source.luau"), $profilePathTemplate, [System.Text.UTF8Encoding]::new($false))
$mobileTemplate = [System.IO.File]::ReadAllText((Join-Path $testDir "fixtures\mobile-layout.template"), [System.Text.Encoding]::UTF8)
$mobileInitialSource = Get-SourceBlock $source "local mobileMaxWidth =" "local CONFIG_FILE ="
$mobileLayoutSource = Get-SourceBlock $source 'local dashboardMode = Config.InterfaceStyle == "dashboard"' "local mobilePreferredWidth = frameWidth"
$mobileRefreshAt = $source.IndexOf("local function refreshMobileViewport()", [System.StringComparison]::Ordinal)
if ($mobileRefreshAt -lt 0) { throw "Unable to locate production mobile viewport refresher" }
$mobileRefreshRegion = $source.Substring($mobileRefreshAt)
$mobileFitSource = Get-SourceBlock $mobileRefreshRegion "local fitScale = math.min(" "local targetHeight ="
$mobileTemplate = $mobileTemplate.Replace("__MOBILE_INITIALIZATION__", $mobileInitialSource).Replace("__MOBILE_LAYOUT_INITIALIZATION__", $mobileLayoutSource).Replace("__MOBILE_FIT_SCALE__", $mobileFitSource)
if ($mobileTemplate -match "__[A-Z_]+__") { throw "Mobile layout template contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "mobile-layout-source.luau"), $mobileTemplate, [System.Text.UTF8Encoding]::new($false))
$resetTemplate = [System.IO.File]::ReadAllText((Join-Path $testDir "fixtures\reset-toggles.template"), [System.Text.Encoding]::UTF8)
$resetRegionAt = $source.IndexOf("-- Turn off registered boolean toggles only; keep sliders and other values unchanged.", [System.StringComparison]::Ordinal)
if ($resetRegionAt -lt 0) { throw "Unable to locate production toggle-reset callback" }
$resetRegion = $source.Substring($resetRegionAt)
$resetToggleSource = Get-SourceBlock $resetRegion "for key, obj in pairs(WidgetRegistry) do" "ActiveProfile = nil"
$toggleSetSource = Get-SourceBlock $source "function obj:Set(v, silent)" "function obj:Get() return state end"
$resetTemplate = $resetTemplate.Replace("__RESET_TOGGLE_LOOP__", $resetToggleSource).Replace("__TOGGLE_SET_METHOD__", $toggleSetSource)
if ($resetTemplate -match "__[A-Z_]+__") { throw "Reset toggle test template contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "reset-toggles-source.luau"), $resetTemplate, [System.Text.UTF8Encoding]::new($false))
$searchTemplate = [System.IO.File]::ReadAllText((Join-Path $testDir "fixtures\global-search.template"), [System.Text.Encoding]::UTF8)
$searchSource = Get-SourceBlock $source "local function ApplySearch()" 'SearchBox:GetPropertyChangedSignal("Text"):Connect(ApplySearch)'
$searchBindingMatches = [regex]::Matches($source, 'SearchBox:GetPropertyChangedSignal\("Text"\):Connect\(ApplySearch\)')
if ($searchBindingMatches.Count -ne 1) { throw "Expected one SearchBox Text property binding in current source, found $($searchBindingMatches.Count)" }
$searchTemplate = $searchTemplate.Replace("__APPLY_SEARCH__", $searchSource).Replace("__SEARCH_TEXT_BINDING__", $searchBindingMatches[0].Value)
if ($searchTemplate -match "__[A-Z_]+__") { throw "Global search test template contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "global-search-source.luau"), $searchTemplate, [System.Text.UTF8Encoding]::new($false))
$notificationTemplate = [System.IO.File]::ReadAllText((Join-Path $testDir "fixtures\notification.template"), [System.Text.Encoding]::UTF8)
$notificationSource = Get-SourceBlock $source "local function Notify(title, text, dur, force)" 'local MainFrame = New("Frame", {'
$notificationTemplate = $notificationTemplate.Replace("__NOTIFY_FUNCTION__", $notificationSource)
if ($notificationTemplate -match "__[A-Z_]+__") { throw "Notification test template contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "notification-source.luau"), $notificationTemplate, [System.Text.UTF8Encoding]::new($false))
$menuBlurTemplate = [System.IO.File]::ReadAllText((Join-Path $testDir "fixtures\menu-blur.template"), [System.Text.Encoding]::UTF8)
$menuBlurSource = Get-SourceBlock $source "local function SetMenuBlur(active)" "OnUnload(function()"
$menuBlurTemplate = $menuBlurTemplate.Replace("__SET_MENU_BLUR__", $menuBlurSource)
if ($menuBlurTemplate -match "__[A-Z_]+__") { throw "Menu blur test template contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "menu-blur-source.luau"), $menuBlurTemplate, [System.Text.UTF8Encoding]::new($false))
$menuBindTemplate = [System.IO.File]::ReadAllText((Join-Path $testDir "fixtures\menu-bind-guard.template"), [System.Text.Encoding]::UTF8)
$menuBindSource = Get-SourceBlock $source "local function HasValidMenuToggleKey()" "local function WarnMissingMenuBind()"
$menuBindTemplate = $menuBindTemplate.Replace("__HAS_VALID_MENU_KEY__", $menuBindSource)
if ($menuBindTemplate -match "__[A-Z_]+__") { throw "Menu bind guard test template contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "menu-bind-guard-source.luau"), $menuBindTemplate, [System.Text.UTF8Encoding]::new($false))
$menuVisibilityTemplate = [System.IO.File]::ReadAllText((Join-Path $testDir "fixtures\menu-visibility.template"), [System.Text.Encoding]::UTF8)
$menuVisibilitySource = Get-SourceBlock $source "local function SetVisible(v)" "local minimizeToken = 0"
$menuVisibilityTemplate = $menuVisibilityTemplate.Replace("__SET_VISIBLE_FUNCTION__", $menuVisibilitySource)
if ($menuVisibilityTemplate -match "__[A-Z_]+__") { throw "Menu visibility test template contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "menu-visibility-source.luau"), $menuVisibilityTemplate, [System.Text.UTF8Encoding]::new($false))
$unloadTemplate = [System.IO.File]::ReadAllText((Join-Path $testDir "fixtures\unload-cleanup.template"), [System.Text.Encoding]::UTF8)
$unloadAt = $source.IndexOf("local function UnloadHub()", [System.StringComparison]::Ordinal)
if ($unloadAt -lt 0) { throw "Unable to locate production unload routine" }
$unloadRegion = $source.Substring($unloadAt)
$cleanupCallbackSource = Get-SourceBlock $unloadRegion "for i = #UILists.Cleanups, 1, -1 do pcall(UILists.Cleanups[i]) end" "CleanupChildScripts()"
$disconnectStart = $unloadRegion.IndexOf("for i = #UILists.Conns, 1, -1 do", [System.StringComparison]::Ordinal)
if ($disconnectStart -lt 0) { throw "Unable to locate production connection-disconnect loop" }
$disconnectRegion = $unloadRegion.Substring($disconnectStart)
$disconnectSource = Get-SourceBlock $disconnectRegion "for i = #UILists.Conns, 1, -1 do" "UILists.Conns, UILists.Cleanups = {}, {}"
$clearRegistrySource = Get-SourceBlock $unloadRegion "UILists.Conns, UILists.Cleanups = {}, {}" "pcall(function() ScreenGui:Destroy() end)"
$unloadTemplate = $unloadTemplate.Replace("__CLEANUP_CALLBACK_LOOP__", $cleanupCallbackSource).Replace("__DISCONNECT_CONNECTION_LOOP__", $disconnectSource).Replace("__CLEAR_REGISTRIES__", $clearRegistrySource)
if ($unloadTemplate -match "__[A-Z_]+__") { throw "Unload cleanup test template contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "unload-cleanup-source.luau"), $unloadTemplate, [System.Text.UTF8Encoding]::new($false))
$profileBlocks = @{
    "__LOAD_PROFILE_INDEX__" = Get-SourceBlock $source "local function LoadProfileIndex()" "local function SaveProfileIndex()"
    "__SAVE_PROFILE_INDEX__" = Get-SourceBlock $source "local function SaveProfileIndex()" "local function SnapshotState()"
    "__SNAPSHOT_STATE__" = Get-SourceBlock $source "local function SnapshotState()" "local function ApplySnapshot(snap, silent)"
    "__APPLY_SNAPSHOT__" = Get-SourceBlock $source "local function ApplySnapshot(snap, silent)" "local function SaveProfile(name)"
    "__SAVE_PROFILE__" = Get-SourceBlock $source "local function SaveProfile(name)" "local function LoadProfile(name)"
    "__LOAD_PROFILE__" = Get-SourceBlock $source "local function LoadProfile(name)" "local function DeleteProfile(name)"
}
foreach ($marker in $profileBlocks.Keys) { $profileTemplate = $profileTemplate.Replace($marker, $profileBlocks[$marker]) }
if ($profileTemplate -match "__[A-Z_]+__") { throw "Profile test template contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "profile-memory-source.luau"), $profileTemplate, [System.Text.UTF8Encoding]::new($false))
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
$toggleThemeSource = Get-SourceBlock $source "local function refreshToggleColor()" "f.MouseEnter:Connect(function()"
$themeTest = @"
local THEMES = {
 dark={Background="d-bg",Top="d-top",Sidebar="d-side",Element="d-element",ElementHover="d-hover",Text="d-text",SubText="d-sub"},
 light={Background="l-bg",Top="l-top",Sidebar="l-side",Element="l-element",ElementHover="l-hover",Text="l-text",SubText="l-sub"},
}
local Theme={Accent="accent",Background="d-bg",Top="d-top",Sidebar="d-side",Element="d-element",ElementHover="d-hover",Text="d-text",SubText="d-sub"}
local isLightTheme=false
local BgObjects={}
local guiItems={
 {kind="TextLabel",TextColor3="d-text",BackgroundColor3="d-element",BackgroundTransparency=0.2},
 {kind="Frame",BackgroundColor3="d-bg",BackgroundTransparency=0.2},
 {kind="TextButton",TextColor3="custom-text",BackgroundColor3="accent",BackgroundTransparency=0.2},
 {kind="Frame",BackgroundColor3="d-hover",BackgroundTransparency=0.99},
}
for _,item in ipairs(guiItems) do item.IsA=function(self,class) return class==self.kind or class=="GuiObject" end end
local ScreenGui={Parent=true,GetDescendants=function() return guiItems end}
local MainFrame, WallpaperTint, WallpaperImage, TopBar, Sidebar, SearchBox={},{},{},{},{},{}
local Config={Transparency=0.3,WallpaperTransparency=0.25}
local dashboardMode=false
local Color3={fromRGB=function(r,g,b) return string.format("rgb-%d-%d-%d",r,g,b) end}
local themeHookCalls=0
local SiriusThemeHooks={RefreshSystemMonitorTheme=function() themeHookCalls+=1; error("controlled theme hook failure") end}
local ToggleThemeRefreshers={}
local refreshTabsCount=0
local function RefreshTabs() refreshTabsCount += 1 end
local backgroundRef={Parent=true,BackgroundColor3="old"}
table.insert(BgObjects,{backgroundRef,"BackgroundColor3","d-bg","l-bg"})
table.insert(BgObjects,{{Parent=false},"BackgroundColor3","dead","dead"})
local f={Parent=true}
local toggleStroke={}
local tHovered=true
local oldTween={cancelled=false,Cancel=function(self) self.cancelled=true end}
local oldStrokeTween={cancelled=false,Cancel=function(self) self.cancelled=true end}
local toggleColorTween,toggleStrokeTween=oldTween,oldStrokeTween
local Enum={EasingStyle={Quint={},Quad={}},EasingDirection={Out={}}}
local function Tween(target,duration,properties)
 local tween={cancelled=false,Cancel=function(self) self.cancelled=true end}
 for property,value in pairs(properties) do target[property]=value end
 return tween
end
"@ + $newline + $toggleThemeSource + $newline + $themeSource + @"

ApplyFullTheme(true)
assert(isLightTheme and Theme.Element=="l-element" and Theme.Text=="l-text","light palette was not applied")
assert(f.BackgroundColor3=="l-hover" and f.BackgroundTransparency==0.035 and toggleStroke.Color=="accent" and toggleStroke.Transparency==0.30 and oldTween.cancelled and oldStrokeTween.cancelled,"hovered toggle retained stale theme/tween")
assert(refreshTabsCount==1 and #ToggleThemeRefreshers==1,"theme refresh did not refresh tabs or preserve live refresher")
assert(guiItems[1].TextColor3=="l-text" and guiItems[1].BackgroundColor3=="l-element" and guiItems[2].BackgroundColor3=="l-bg","light theme did not repaint neutral text/surfaces")
assert(guiItems[3].TextColor3=="custom-text" and guiItems[3].BackgroundColor3=="accent" and guiItems[4].BackgroundColor3=="d-hover","custom, accent, or transparent colors were repainted")
assert(MainFrame.BackgroundTransparency==0.3 and WallpaperTint.BackgroundColor3=="rgb-242-245-251" and WallpaperTint.BackgroundTransparency==0.57 and WallpaperImage.ImageTransparency==1,"light window surface values are incorrect")
assert(TopBar.BackgroundTransparency==0 and Sidebar.BackgroundTransparency==0 and SearchBox.BackgroundTransparency==0 and backgroundRef.BackgroundColor3=="l-bg" and #BgObjects==1 and themeHookCalls==1,"light auxiliary surfaces, background refs, or hook behavior is incorrect")
print("PASS light theme repaints neutral GUI, preserves custom colors, and updates window surfaces")
tHovered=false
ApplyFullTheme(false)
assert(not isLightTheme and Theme.Element=="d-element" and f.BackgroundColor3=="d-element" and f.BackgroundTransparency==0.10 and toggleStroke.Color=="d-hover" and toggleStroke.Transparency==0.62,"dark palette did not restore idle toggle")
assert(refreshTabsCount==2 and guiItems[1].TextColor3=="d-text" and guiItems[2].BackgroundColor3=="d-bg" and guiItems[1].BackgroundColor3=="d-element","dark theme did not restore neutral GUI colors")
assert(WallpaperTint.BackgroundColor3=="d-bg" and WallpaperImage.ImageTransparency==0.25 and TopBar.BackgroundTransparency==0.04 and Sidebar.BackgroundTransparency==0.12 and SearchBox.BackgroundTransparency==0.04,"dark window surface values are incorrect")
assert(themeHookCalls==2,"theme hook should be called and its controlled error contained")
print("PASS dark theme restores neutral colors and updates window surfaces")
f.Parent=false
table.insert(ToggleThemeRefreshers,function() error("isolated callback error") end)
ApplyFullTheme(true)
assert(#ToggleThemeRefreshers==0,"dead or throwing theme callbacks were not removed")
assert(themeHookCalls==3,"throwing theme hook interrupted later theme updates")
print("PASS dead and failing theme callbacks are isolated and removed")
"@

$encoding = [System.Text.UTF8Encoding]::new($false)
$saveConfigSource = Get-SourceBlock $source "local function SaveConfig()" "if Config.__SiriusPersistMigration"
$saveConfigTest = @"
local Config = {LightTheme=false, Scale=0.9}
local CONFIG_FILE = "temporary-config.json"
local encodeFails=false
local HttpService = {JSONEncode=function(_, value) if encodeFails then error("mock encode failure") end; assert(value == Config); return "mock-json" end}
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
encodeFails=true
assert(pcall(SaveConfig) and #writes==2,"JSON encode failure escaped SaveConfig or wrote data")
encodeFails=false
print("PASS encoder failure is contained without a file write")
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

$accentNormalizeSource = Get-SourceBlock $source 'if type(Config.Accent) ~= "table" then' 'Config.Scale ='
$scalarNormalizeSource = Get-SourceBlock $source 'Config.Scale =' 'if Config.SourceFilePath ~= "" then'
$bindNormalizeSource = Get-SourceBlock $source 'Config.LightTheme =' 'Config.HiddenTabs ='
$collectionNormalizeSource = Get-SourceBlock $source 'Config.HiddenTabs =' 'if tonumber(Config.InterfaceStyleVersion)'
$uiStyleNormalizeSource = Get-SourceBlock $source 'if tonumber(Config.InterfaceStyleVersion)' 'Config.JumpBehindMaxDistance ='
$tutorialNormalizeSource = Get-SourceBlock $source 'Config.TutorialCompleted =' 'Config.BlockGamePassPrompts ='
$animationNormalizeSource = Get-SourceBlock $source 'local validMenuAnimations =' 'local dashboardMode = Config.InterfaceStyle == "dashboard"'
$configNormalizeTest = @"
local function clamp(value, minimum, maximum)
 if value < minimum then return minimum end
 if value > maximum then return maximum end
 return value
end
local math={floor=math.floor,clamp=clamp}
local Enum={KeyCode={K=true,LeftShift=true,RightControl=true,E=true}}
local function normalize()
 do
"@ + $newline + $accentNormalizeSource + $newline + $scalarNormalizeSource + $newline + $bindNormalizeSource + $newline + $collectionNormalizeSource + $newline + $uiStyleNormalizeSource + $newline + $tutorialNormalizeSource + $newline + $animationNormalizeSource + $newline + @"
end

Config={Accent={"256","-3",false},Scale=9,Transparency=-2,WallpaperTransparency=4,Notifications=nil,SourceFilePath=42,LightTheme="true",Language="xx",Binds={open="Ctrl+K",invalid="Ctrl+Ctrl+K",wrong=42,modifier="Shift+LeftShift",fallback="E"},BindModes={open="Hold",invalid="Always",wrong="Toggle",modifier="Toggle",fallback="invalid"},BindHUDEnabled=1,HiddenTabs="bad",SectionOrder=false,AutoGameProfiles=false,GameProfileBindings=1,FavoriteServers={["keep"]=true,["false"]=false,[9]=true},RecentServers={"one","one","",false,"two"},InterfaceStyleVersion=4,InterfaceStyle="classic",MenuAnimationMode="snappy",MenuBlurEnabled=false,MenuBlurSize=200,MenuAnimation="slide"}
normalize()
assert(Config.Accent[1]==255 and Config.Accent[2]==0 and Config.Accent[3]==218,"accent values were not converted, floored, clamped, and defaulted")
assert(Config.Scale==1.4 and Config.Transparency==0 and Config.WallpaperTransparency==0.9 and Config.Notifications==true,"numeric ranges or notification default are incorrect")
assert(Config.SourceFilePath=="" and Config.LightTheme==false and Config.Language==nil and Config.BindHUDEnabled==false,"invalid scalar configuration types were accepted")
assert(Config.Binds.open=="Ctrl+K" and Config.BindModes.open=="Hold" and Config.Binds.fallback=="E" and Config.BindModes.fallback=="Press","valid binds or fallback bind mode were not preserved")
assert(Config.Binds.invalid==nil and Config.BindModes.invalid==nil and Config.Binds.wrong==nil and Config.BindModes.wrong==nil and Config.Binds.modifier==nil and Config.BindModes.modifier==nil,"invalid binds or their modes were not removed")
assert(next(Config.HiddenTabs)==nil and next(Config.SectionOrder)==nil and Config.AutoGameProfiles==false and next(Config.GameProfileBindings)==nil,"malformed settings collections were not replaced safely")
assert(Config.FavoriteServers.keep==true and Config.FavoriteServers["false"]==nil and Config.FavoriteServers[9]==nil,"favorite server keys/values were not sanitized")
assert(#Config.RecentServers==2 and Config.RecentServers[1]=="one" and Config.RecentServers[2]=="two","recent server list was not deduplicated and filtered")
assert(Config.InterfaceStyle=="classic" and Config.InterfaceStyleVersion==4 and Config.MenuAnimationMode=="snappy" and Config.MenuBlurEnabled==false and Config.MenuBlurSize==56 and Config.MenuAnimation=="slide","valid current-version UI settings were not preserved or clamped")
print("PASS malformed config values normalize safely for UI, binds, and collections")

Config={Accent="bad",Scale="not-a-number",Transparency=1,WallpaperTransparency="bad",MenuAnimationMode="fast",MenuBlurEnabled=nil,MenuBlurSize=-5,InterfaceStyleVersion=1,InterfaceStyle="classic",TutorialCompleted=1,AutoGameProfiles=nil,RecentServers={[2]="skipped"},FavoriteServers={}}
normalize()
assert(Config.Accent[1]==114 and Config.Accent[2]==137 and Config.Accent[3]==218,"malformed accent table did not restore defaults")
assert(Config.Scale==1 and Config.Transparency==0.85 and Config.WallpaperTransparency==0.15 and Config.MenuBlurSize==0,"invalid numeric inputs did not use fallback/clamp bounds")
assert(Config.MenuAnimationMode=="smooth" and Config.MenuBlurEnabled==true and Config.InterfaceStyle=="dashboard" and Config.InterfaceStyleVersion==4 and Config.MenuAnimation=="book","invalid or legacy UI settings did not use current defaults")
assert(Config.TutorialCompleted==false,"non-true TutorialCompleted value was not rejected")
assert(Config.AutoGameProfiles==true,"missing AutoGameProfiles value did not default to enabled")
assert(#Config.RecentServers==0,"sparse RecentServers input was not normalized to an empty list")
normalize()
assert(Config.Scale==1 and Config.MenuBlurSize==0 and Config.InterfaceStyle=="dashboard" and Config.MenuAnimation=="book","repeated normalization changed the stable result")
print("PASS invalid and legacy config defaults and repeated normalization are stable")
"@
if ($configNormalizeTest -match "__[A-Z_]+__") { throw "Config normalization test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "config-normalization-source.luau"),$configNormalizeTest,$encoding)

$fpsOptionsSource = Get-SourceBlock $source 'local fpsOptions = Config.FPSOptions' 'local fpsFilterEnabled ='
$fpsSavePropertySource = Get-SourceBlock $source 'local function fpsSaveProperty(object, property, replacement)' 'local function fpsRestoreAll()'
$fpsApplyObjectSource = Get-SourceBlock $source 'local function fpsApplyObject(object)' 'local function fpsDisconnectWatchers()'
$fpsOptionsTest = @"
local function runFakePointLight(savedOptions)
 local Enum={Material={SmoothPlastic="SmoothPlastic"}}
 local Config={FPSOptions=savedOptions}
 local function initializeOptions()
"@ + $newline + $fpsOptionsSource + @"
  return fpsOptions
 end
 local fpsOptions=initializeOptions()
 local fpsOriginals={}
 local fpsChangedCount=0
"@ + $newline + $fpsSavePropertySource + $newline + $fpsApplyObjectSource + @"

 local pointLight={Parent=true,Enabled=true}
 function pointLight:IsA(className) return className=="PointLight" end
 fpsApplyObject(pointLight)
 return fpsOptions,pointLight,fpsChangedCount
end

local options,light,changed=runFakePointLight({Decals=false,Lights="false",MeshTextures=true})
assert(light.Enabled==true,"expected a malformed Lights setting to leave the isolated PointLight enabled; actual Enabled="..tostring(light.Enabled)..", FPSOptions.Lights="..tostring(options.Lights).." ("..type(options.Lights)..")")
assert(type(options.Lights)=="boolean" and options.Lights==false,"malformed persisted Lights value was not normalized to its safe default")
assert(options.Decals==false and options.MeshTextures==true and options.Textures==true and options.Shadows==true and changed==0,"valid false/true options or missing defaults changed unexpectedly")
print("PASS malformed FPS option types cannot activate the isolated filter; valid booleans and defaults are preserved")

local defaults,defaultLight,defaultChanges=runFakePointLight({})
assert(defaults.Decals==true and defaults.Textures==true and defaults.MeshTextures==false and defaults.Particles==false and defaults.Lights==false and defaults.Shadows==true and defaults.Materials==false and defaults.PostEffects==false,"empty persisted option map did not receive the production defaults")
assert(defaultLight.Enabled==true and defaultChanges==0,"default false options changed the isolated PointLight")
print("PASS absent FPS options receive current defaults without changing fake objects")
"@
if ($fpsOptionsTest -match "__[A-Z_]+__") { throw "FPS option test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "fps-options-source.luau"),$fpsOptionsTest,$encoding)

$bindCaptureSource = Get-SourceBlock $source 'local bindCaptureConnection = nil' 'local function AttachBind('
$bindCaptureTest = @"
local Listening=false
local timers, warnings={},{}
local unloadCallback=nil
local signal={Connections={}}
function signal:Connect(callback)
 local connection={Connected=true,Callback=callback}
 function connection:Disconnect() self.Connected=false end
 table.insert(self.Connections,connection)
 return connection
end
function signal:Fire(input)
 for _,connection in ipairs(self.Connections) do
  if connection.Connected then connection.Callback(input) end
 end
end
local Enum={UserInputType={Keyboard="keyboard",MouseButton1="mouse"}}
local UIS={InputBegan=signal}
local task={delay=function(_,callback) table.insert(timers,callback) end}
local function warn(message) table.insert(warnings,tostring(message)) end
local function OnUnload(callback) unloadCallback=callback end
"@ + $newline + $bindCaptureSource + @"

local captured,timeoutCount={},0
assert(BeginBindCapture(function(...) table.insert(captured,{...}) end,function() timeoutCount+=1 end)==true and Listening,"capture did not start")
local firstTimer=timers[1]
assert(BeginBindCapture(function() error("overlap should not start") end)==false and #signal.Connections==1,"overlapping capture should be rejected")
signal:Fire({UserInputType=Enum.UserInputType.MouseButton1,KeyCode={Name="K"}})
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="Unknown"}})
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="LeftShift"}})
assert(Listening and #captured==0 and signal.Connections[1].Connected,"non-keyboard, Unknown, or disallowed modifier ended capture")
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="K"}})
assert(not Listening and not signal.Connections[1].Connected and #captured==1 and captured[1][1]=="K" and captured[1][2]=="K","valid key was not captured and disconnected")
firstTimer()
assert(timeoutCount==0 and #captured==1,"stale timeout changed a completed capture")
print("PASS bind capture rejects invalid input, prevents overlap, captures one key, and ignores stale timeout")

assert(BeginBindCapture(function(...) table.insert(captured,{...}) end,nil,{LeftControl=true}),"explicit modifier capture did not start")
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="LeftControl"}})
assert(captured[2][1]=="LeftControl" and captured[2][2]=="LeftControl" and not Listening,"explicitly allowed modifier key was not captured")
assert(BeginBindCapture(function(...) table.insert(captured,{...}) end),"Escape capture did not start")
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="Escape"}})
assert(captured[3][1]==nil and captured[3][2]=="Escape" and not Listening,"Escape should report a nil key to clear the bind")
assert(BeginBindCapture(function(...) table.insert(captured,{...}) end),"Backspace capture did not start")
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="Backspace"}})
assert(captured[4][1]==nil and captured[4][2]=="Backspace" and not Listening,"Backspace should report a nil key to clear the bind")
print("PASS explicitly allowed modifier capture and Escape/Backspace clearing")

assert(BeginBindCapture(function() end,function() timeoutCount+=1 end),"timeout capture did not start")
timers[#timers]()
assert(not Listening and timeoutCount==1 and not signal.Connections[#signal.Connections].Connected,"active capture timeout did not stop/listen once")
assert(BeginBindCapture(function() error("controlled captured callback failure") end,function() timeoutCount+=1 end),"error-path capture did not start")
signal:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode={Name="E"}})
assert(not Listening and timeoutCount==2 and #warnings==1 and not signal.Connections[#signal.Connections].Connected,"captured callback failure did not warn and restore UI through timeout callback")
assert(BeginBindCapture(function() end),"unload cleanup capture did not start")
unloadCallback()
assert(not Listening and not signal.Connections[#signal.Connections].Connected,"registered unload cleanup did not disconnect active capture")
StopBindCapture()
assert(not Listening,"repeated StopBindCapture should remain stopped")
print("PASS timeout, callback failure, unload cleanup, and repeated stop")
"@
if ($bindCaptureTest -match "__[A-Z_]+__") { throw "Bind capture test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "bind-capture-source.luau"),$bindCaptureTest,$encoding)

$attachBindSource = Get-SourceBlock $source 'local function AttachBind(parent, id, action, pos, toggleObject, displayName, noHotkey)' 'local function readableTextColor(bg)'
$attachBindTest = @"
local function signal()
 local value={Callbacks={}}
 function value:Connect(callback) table.insert(self.Callbacks,callback) end
 function value:Fire() for _,callback in ipairs(self.Callbacks) do callback() end end
 return value
end
local Config={Binds={safe="Ctrl+K"},BindModes={safe="Toggle"}}
local Actions,BindToggleObjects,HeldBinds,PinnedWidgets={},{},{},{}
local actionCalls=0
local isMobile=false
local Enum={Font={GothamBold="bold"},TextTruncate={AtEnd="end"},KeyCode={K="K",E="E",LeftControl="LeftControl",RightControl="RightControl",LeftShift="LeftShift",RightShift="RightShift",LeftAlt="LeftAlt",RightAlt="RightAlt"}}
local UDim2={new=function(...) return {...} end}
local Vector2={new=function(...) return {...} end}
local Color3={fromRGB=function(...) return {...} end,new=function(...) return {...} end}
local Theme={SubText="sub",Top="top",Text="text",Accent="accent"}
local Unloading=false
local Listening=false
local deferred,saves,notices,made={},{},{},{}
local task={defer=function(callback) table.insert(deferred,callback) end}
local function flushDeferred() local pending=deferred deferred={} for _,callback in ipairs(pending) do callback() end end
local function SaveConfig() saves[#saves+1]=true end
local function Notify(...) notices[#notices+1]={...} end
local function Round() end
local function New(_,props)
 local object={MouseButton1Click=signal()}
 for key,value in pairs(props) do object[key]=value end
 table.insert(made,object)
 return object
end
local function EnsurePinnedPanel() error("pin panel must not be opened by these tests") end
local function RefreshPinnedPanel() end
local captureKey,captureTimeout
local function BeginBindCapture(onKey,onTimeout)
 if Listening then return false end
 Listening=true
 captureKey=function(...) Listening=false onKey(...) end
 captureTimeout=function(...) Listening=false if onTimeout then onTimeout(...) end end
 return true
end
local UIS={IsKeyDown=function(_,key) return key==Enum.KeyCode.LeftControl or key==Enum.KeyCode.RightShift end}
local validBindModes={Press=true,Hold=true,Toggle=true,Always=true}
"@ + $newline + $parseBindSource + $newline + $attachBindSource + $newline + @"
local toggle={enabled=false,sets={},BindMode=nil,Get=function(self) return self.enabled end,Set=function(self,value) self.sets[#self.sets+1]=value self.enabled=value end}
local chip=AttachBind({},"safe",function() actionCalls+=1 end,nil,toggle,"Safe test")
assert(chip and chip.Text=="Ctrl+K" and Config.Binds.safe=="Ctrl+K" and Config.BindModes.safe=="Toggle" and toggle.BindMode=="Toggle","saved bind or initial mode was not represented in the UI")
assert(Actions.safe~=nil and BindToggleObjects.safe==toggle and actionCalls==0,"binding setup executed the feature action")
chip.MouseButton1Click:Fire()
assert(Listening and chip.Text=="..." and type(captureKey)=="function" and type(captureTimeout)=="function","bind chip did not start capture or show its pending state")
captureKey("E")
assert(not Listening and Config.Binds.safe=="Ctrl+Shift+E" and chip.Text=="Ctrl+Shi" and #saves==1 and actionCalls==0,"captured key/modifiers were not persisted to the chip without running the feature")
chip.MouseButton1Click:Fire()
captureKey(nil)
assert(Config.Binds.safe==nil and #saves==2 and actionCalls==0,"clear-bind capture did not persist the cleared value")
Config.Binds.safe="Ctrl+K"
chip.MouseButton1Click:Fire()
captureTimeout()
assert(chip.Text=="Ctrl+K" and #notices==1 and actionCalls==0,"capture timeout did not restore the current bind and notify")
local modeButton
for _,child in ipairs(made) do if child.Name=="SiriusBindMode" then modeButton=child end end
assert(modeButton and modeButton.Text=="Toggle","mode selector was not created with the saved mode")
modeButton.MouseButton1Click:Fire()
assert(Config.BindModes.safe=="Hold" and toggle.BindMode=="Hold" and not toggle.enabled and modeButton.Text=="Hold" and #saves==3,"mode selector failed to save Hold or disable the isolated toggle")
modeButton.MouseButton1Click:Fire()
assert(Config.BindModes.safe=="Always" and toggle.BindMode=="Always" and toggle.enabled and modeButton.Text=="Always" and #saves==4,"mode selector failed to save Always or enable the isolated toggle")
modeButton.MouseButton1Click:Fire()
assert(Config.BindModes.safe=="Toggle" and toggle.BindMode=="Toggle" and not toggle.enabled and modeButton.Text=="Toggle" and #saves==5 and actionCalls==0,"mode cycle did not return to Toggle safely")
Config.Binds.nohotkey="E"
Config.BindModes.nohotkey="Hold"
local noHotkey=AttachBind({},"nohotkey",function() actionCalls+=1 end,nil,nil,"No hotkey",true)
flushDeferred()
assert(noHotkey==nil and Config.Binds.nohotkey==nil and Config.BindModes.nohotkey==nil and Actions.nohotkey==nil and actionCalls==0,"no-hotkey widget retained persisted bind state")
isMobile=true
Config.Binds.mobile="K"
Config.BindModes.mobile="Hold"
local mobile=AttachBind({},"mobile",function() actionCalls+=1 end,nil,toggle,"Mobile")
assert(mobile==nil and Actions.mobile==nil and BindToggleObjects.mobile==nil and HeldBinds.mobile==nil and actionCalls==0,"mobile widget exposed keyboard binding controls")
print("PASS bind chip capture/persistence, mode cycle, no-hotkey cleanup, and mobile hiding")
"@
if ($attachBindTest -match "__[A-Z_]+__") { throw "AttachBind test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "attach-bind-source.luau"),$attachBindTest,$encoding)

$sliderInputSource = Get-SourceBlock $source '        local function fmt(v)' '        local dragging = false'
$sliderInputTest = @"
local function signal()
 local value={Callbacks={}}
 function value:Connect(callback) table.insert(self.Callbacks,callback) end
 function value:Fire(...) for _,callback in ipairs(self.Callbacks) do callback(...) end end
 return value
end
local min,max,decimals,value=0,10,2,2
local text="Test slider"
local callbackValues,released,notifications,warnings={},{},{},{}
local callback=function(v) table.insert(callbackValues,v) end
local valLabel={Text="2",Focused=signal(),FocusLost=signal()}
local valueInputStroke={}
local fill,sliderKnob={},{}
local UDim2={new=function(...) return {...} end}
local Enum={EasingStyle={Quad="quad"}}
local Theme={Accent="accent",ElementHover="hover"}
local function Tween() end
local function Notify(...) table.insert(notifications,{...}) end
local function warn(message) table.insert(warnings,tostring(message)) end
local obj
"@ + $newline + $sliderInputSource + @"

obj.OnRelease=function(v) table.insert(released,v) end
assert(obj:Get()==2 and valLabel.Text=="2","slider did not initialize current value")
obj:Set(5.555)
assert(obj:Get()==5.56 and valLabel.Text=="5.56" and callbackValues[1]==5.56,"slider Set did not round and refresh")
obj:Set(100)
assert(obj:Get()==10 and callbackValues[2]==10,"slider Set did not clamp upper bound")
obj:Set(-5,true)
assert(obj:Get()==0 and #callbackValues==2,"silent slider Set did not clamp without callback")
obj:SetBounds(8,2)
assert(obj.Min==2 and obj.Max==8 and obj:Get()==2 and #callbackValues==2,"reversed bounds did not normalize and silently clamp value")
valLabel.Text="6,25"
valLabel.FocusLost:Fire()
assert(obj:Get()==6.25 and valLabel.Text=="6.25" and callbackValues[3]==6.25 and released[1]==6.25,"decimal-comma input did not update and release")
valLabel.Text="99"
valLabel.FocusLost:Fire()
assert(obj:Get()==8 and callbackValues[4]==8 and released[2]==8,"typed value did not clamp to updated bounds")
obj:Set(4,true)
valLabel.Text="not a number"
valLabel.FocusLost:Fire()
assert(obj:Get()==4 and valLabel.Text=="4" and #callbackValues==4 and #released==2 and #notifications==1,"invalid text changed slider state or skipped error feedback")
callback=function() error("controlled slider callback error") end
obj:Set(3)
assert(obj:Get()==3 and #warnings==1,"slider callback error escaped or prevented state update")
callback=function(v) table.insert(callbackValues,v) end
obj.OnRelease=function() error("controlled release callback error") end
valLabel.Text="3.5"
valLabel.FocusLost:Fire()
assert(obj:Get()==3.5 and #warnings==2 and #callbackValues==5,"release callback error escaped or corrupted slider value")
print("PASS slider rounding, bounds, silent set, numeric input, invalid input, repeat, and callback errors")
"@
if ($sliderInputTest -match "__[A-Z_]+__") { throw "Slider input test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "slider-input-source.luau"),$sliderInputTest,$encoding)

$sliderDragSource = Get-SourceBlock $source '        local dragging = false' '        register(f, text)'
$sliderGlobalSource = Get-SourceBlock $source 'local ActiveSliderTouch = nil' 'local WidgetRegistry  = {}'
$sliderPointerTest = @"
local function signal()
 local value={Callbacks={}}
 function value:Connect(callback) table.insert(self.Callbacks,callback) end
 function value:Fire(...) for _,callback in ipairs(self.Callbacks) do callback(...) end end
 return value
end
local UIS={InputChanged=signal(),InputEnded=signal()}
local Enum={UserInputType={MouseButton1="mouse1",MouseMovement="mouse-move",Touch="touch",Keyboard="keyboard"}}
local cleanupCallback
local function Add() end
local function OnUnload(callback) cleanupCallback=callback end
"@ + $newline + $sliderGlobalSource + @"

local function makeSlider()
 local min,max,decimals,value=0,10,1,0
 local text="Fake settings slider"
 local callbackValues,released={},{}
 local callback=function(v) table.insert(callbackValues,v) end
 local valLabel={Text="0",Focused=signal(),FocusLost=signal()}
 local valueInputStroke={}
 local fill,sliderKnob={},{}
 local UDim2={new=function(...) return {...} end}
 local Theme={Accent="accent",ElementHover="hover"}
 local function Tween() end
 local function Notify() end
 local function warn(message) error(message) end
 local track={InputBegan=signal(),AbsoluteSize={X=200},AbsolutePosition={X=100}}
 local trackInputArea=nil
 local page={ScrollingEnabled=true}
 local obj
"@ + $newline + $sliderInputSource + $newline + $sliderDragSource + @"

 return {Track=track,Page=page,Object=obj,Values=callbackValues,Released=released}
end
local first,second=makeSlider(),makeSlider()
first.Object.OnRelease=function(v) table.insert(first.Released,v) end
first.Track.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position={X=150}})
assert(first.Object:Get()==2.5 and not first.Page.ScrollingEnabled and ActiveSliderDrag.Owner==first.Object,"mouse press did not begin and update the first slider")
second.Track.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position={X=290}})
assert(second.Page.ScrollingEnabled and ActiveSliderDrag.Owner==first.Object,"second slider stole an active mouse drag")
UIS.InputChanged:Fire({UserInputType=Enum.UserInputType.Keyboard,Position={X=300}})
assert(first.Object:Get()==2.5,"non-movement input changed a dragging slider")
UIS.InputChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement,Position={X=250}})
assert(first.Object:Get()==7.5 and first.Values[2]==7.5,"mouse movement did not update the dragging slider")
UIS.InputEnded:Fire({UserInputType=Enum.UserInputType.MouseButton1})
assert(first.Page.ScrollingEnabled and ActiveSliderDrag==nil and first.Released[1]==7.5,"mouse release did not restore page scrolling and call OnRelease")
UIS.InputChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement,Position={X=100}})
assert(first.Object:Get()==7.5,"input after release still updated the slider")
print("PASS mouse drag updates values, excludes other sliders, and releases page scrolling")

local touchA={UserInputType=Enum.UserInputType.Touch,Position={X=120}}
local touchB={UserInputType=Enum.UserInputType.Touch,Position={X=290}}
first.Track.InputBegan:Fire(touchA)
assert(first.Object:Get()==1 and ActiveSliderTouch==touchA and not first.Page.ScrollingEnabled,"first touch did not acquire the slider")
second.Track.InputBegan:Fire(touchB)
assert(ActiveSliderTouch==touchA and ActiveSliderDrag.Owner==first.Object and second.Page.ScrollingEnabled,"second touch stole an active slider")
UIS.InputChanged:Fire(touchB)
assert(first.Object:Get()==1,"unowned touch moved the active slider")
touchA.Position={X=190}
UIS.InputChanged:Fire(touchA)
assert(first.Object:Get()==4.5,"owned touch movement did not update the slider")
UIS.InputEnded:Fire(touchB)
assert(ActiveSliderDrag~=nil and not first.Page.ScrollingEnabled,"unowned touch ended the active drag")
UIS.InputEnded:Fire(touchA)
assert(ActiveSliderDrag==nil and ActiveSliderTouch==nil and first.Page.ScrollingEnabled and first.Released[2]==4.5,"owned touch release did not clean up the drag")
print("PASS touch ownership, movement, competing touches, and release cleanup")

first.Track.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position={X=160}})
local releaseCount=#first.Released
cleanupCallback()
assert(ActiveSliderDrag==nil and ActiveSliderTouch==nil and first.Page.ScrollingEnabled and #first.Released==releaseCount,"unload did not cancel an active drag and restore page scrolling")
print("PASS unload cancels active drag without a false release callback")
"@
if ($sliderPointerTest -match "__[A-Z_]+__") { throw "Slider pointer test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "slider-pointer-source.luau"),$sliderPointerTest,$encoding)

$profileSaveUiSource = Get-SourceBlock $source 'local profileNameBox = UI_TABS.Configs:Input(' 'UI_TABS.Configs:Section('
$profileListUiSource = Get-SourceBlock $source 'RebuildProfileList = function()' 'UI_TABS.Configs:Section('
$profileUiTest = @"
local UI_TABS={Configs={Items={}}}
local profileNameBox={Text=""}
local saveButton
local buttons,labels={},{}
local saveNames,notifications={},{}
local rebuildCount=0
local saveResult=true
local function Input(_,_,_,_) return profileNameBox end
local function makeFrame()
 local frame={Parent=true,Destroyed=false}
 function frame:Destroy() self.Parent=nil self.Destroyed=true end
 return frame
end
function UI_TABS.Configs:Input(...) return Input(self,...) end
function UI_TABS.Configs:Button(label,callback)
 local item={Text=label,Callback=callback,Frame=makeFrame()}
 table.insert(self.Items,item)
 table.insert(buttons,item)
 return item
end
function UI_TABS.Configs:Label(text)
 local item={Text=text,Frame=makeFrame()}
 table.insert(self.Items,item)
 table.insert(labels,item)
 return item
end
function UI_TABS.Configs:Section() end
function UI_TABS.Configs:SetSection() buttons={} labels={} end
local function SaveProfile(name) table.insert(saveNames,name); return saveResult end
local function Notify(...) table.insert(notifications,{...}) end
local ProfileList={}
local ActiveProfile=nil
local profileListItems={}
"@ + $newline + $profileSaveUiSource + @"

RebuildProfileList=function() rebuildCount+=1 end
saveButton=buttons[1]
assert(saveButton and type(saveButton.Callback)=="function","save profile button was not wired")
profileNameBox.Text="  "
saveButton.Callback()
assert(#saveNames==0 and #notifications==1,"blank profile name was not rejected before saving")
profileNameBox.Text="  New Config  "
saveResult=false
saveButton.Callback()
assert(saveNames[1]=="New Config" and rebuildCount==0,"failed save should not rebuild the profile list")
saveResult=true
saveButton.Callback()
assert(saveNames[2]=="New Config" and rebuildCount==1,"successful save did not rebuild the profile list")
print("PASS save profile button trims input, rejects blank names, and refreshes only after success")

local activeLabel={Text=""}
local function RefreshActiveLabel() activeLabel.Text=ActiveProfile or "none" end
local loadResult=true
local loadNames={}
local function LoadProfile(name)
 if loadResult==false then return false end
 ActiveProfile=name
 table.insert(loadNames,name)
 return true
end
local function DeleteProfile(name)
 for i,profile in ipairs(ProfileList) do if profile.name==name then table.remove(ProfileList,i) break end end
 if ActiveProfile==name then ActiveProfile=nil end
end
local function typeof() return "table" end
ProfileList={{name="Alpha",file="a.json"},{name="Beta",file="b.json"}}
ActiveProfile="Alpha"
buttons={}
labels={}
local oldDynamicFrames={}
"@ + $newline + $profileListUiSource + @"

RebuildProfileList()
assert(#buttons==4 and activeLabel.Text=="Alpha","profile list did not create load/delete buttons and active label")
for _,button in ipairs(buttons) do table.insert(oldDynamicFrames,button.Frame) end
local betaLoad=buttons[3]
assert(betaLoad.Text:find("Beta",1,true) and type(betaLoad.Callback)=="function","Beta load button was not generated")
betaLoad.Callback()
assert(ActiveProfile=="Beta" and loadNames[1]=="Beta" and rebuildCount==1,"load button did not load the selected profile")
for _,frame in ipairs(oldDynamicFrames) do assert(frame.Destroyed,"rebuilding did not destroy previous dynamic profile controls") end
assert(#buttons==4 and activeLabel.Text=="Beta","load callback did not rebuild the list with updated active profile")
local deleteAlpha=buttons[2]
deleteAlpha.Callback()
assert(#ProfileList==1 and ProfileList[1].name=="Beta" and ActiveProfile=="Beta","delete button did not delete only its selected profile")
assert(#buttons==2 and buttons[1].Text:find("Beta",1,true),"delete callback did not rebuild the remaining profile")
loadResult=false
buttons[1].Callback()
assert(ActiveProfile=="Beta" and #loadNames==1,"failed load changed active profile state")
print("PASS dynamic profile load/delete buttons rebuild and dispose stale rows; failed load preserves active selection")
ProfileList={}
RebuildProfileList()
assert(activeLabel.Text=="Beta" and #buttons==0 and #labels==1,"empty profile list did not refresh without duplicating generated buttons")
print("PASS repeated profile list rebuild handles empty state")
"@
if ($profileUiTest -match "__[A-Z_]+__") { throw "Profile UI test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "profile-ui-source.luau"),$profileUiTest,$encoding)

$segmentedSource = Get-SourceBlock $source "function tab:SegmentedControl(text, options, defaultValue, callback)" "function tab:ProgressBar("
$segmentedTest = @"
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
"@ + $newline + $segmentedSource + @"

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
"@
if ($segmentedTest -match "__[A-Z_]+__") { throw "Segmented control test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "segmented-control-source.luau"),$segmentedTest,$encoding)

$russianSetupAt = $source.IndexOf('SetupLang("ru")', [System.StringComparison]::Ordinal)
$englishSetupAt = $source.IndexOf('SetupLang("en")', $russianSetupAt, [System.StringComparison]::Ordinal)
if ($russianSetupAt -lt 0 -or $englishSetupAt -lt 0) { throw "Settings language button callbacks were not found in current source" }
$languageUiStartAt = $source.LastIndexOf('UI_TABS.Settings:Button(', $russianSetupAt, [System.StringComparison]::Ordinal)
$englishCallbackEndAt = $source.IndexOf('end, true)', $englishSetupAt, [System.StringComparison]::Ordinal)
if ($languageUiStartAt -lt 0 -or $englishCallbackEndAt -lt 0) { throw "Settings language callback block boundaries were not found in current source" }
$languageUiSource = $source.Substring($languageUiStartAt, $englishCallbackEndAt + 'end, true)'.Length - $languageUiStartAt)
$languageUiTest = @"
local Config={Language="en"}
local CONFIG_FILE="qa-config"
local HttpService={JSONEncode=function(_,config) return "language="..config.Language end}
local SetupCalls,Notifications,Writes={},{},{}
local function SetupLang(language) table.insert(SetupCalls,language) end
local function Notify(...) table.insert(Notifications,{...}) end
local writefile=function(path,payload) table.insert(Writes,{path=path,payload=payload}) end
local buttons={}
local UI_TABS={Settings={}}
function UI_TABS.Settings:Button(label,callback) table.insert(buttons,{label=label,Callback=callback}) end
"@ + $newline + $languageUiSource + @"

assert(#buttons==2 and type(buttons[1].Callback)=="function" and type(buttons[2].Callback)=="function","RU/EN Settings buttons were not registered")
buttons[1].Callback()
assert(Config.Language=="ru" and SetupCalls[1]=="ru" and #Writes==1 and Writes[1].path==CONFIG_FILE and Writes[1].payload=="language=ru" and #Notifications==1,"Russian button did not apply and persist language state")
buttons[2].Callback()
assert(Config.Language=="en" and SetupCalls[2]=="en" and #Writes==2 and Writes[2].payload=="language=en" and #Notifications==2,"English button did not apply and persist language state")
local writesBeforeError=#Writes
writefile=function() error("controlled memory writer failure") end
buttons[1].Callback()
assert(Config.Language=="ru" and #Writes==writesBeforeError and #Notifications==3,"writer failure prevented language callback feedback or escaped its pcall")
writefile=nil
buttons[2].Callback()
assert(Config.Language=="en" and SetupCalls[4]=="en" and #Notifications==4,"missing writer should not block language selection/notification")
print("PASS RU/EN Settings callbacks, in-memory persistence, write error containment, and missing writer")
"@
if ($languageUiTest -match "__[A-Z_]+__") { throw "Language UI test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "language-ui-source.luau"),$languageUiTest,$encoding)

$animationStartAt = $source.IndexOf('local menuAnimationNames = {', [System.StringComparison]::Ordinal)
$animationSectionMarker = 'UI_TABS.Settings:Section("'
$animationSectionStartAt = $source.IndexOf($animationSectionMarker, $animationStartAt, [System.StringComparison]::Ordinal)
$animationEndAt = if ($animationSectionStartAt -ge 0) { $source.IndexOf($animationSectionMarker, $animationSectionStartAt + $animationSectionMarker.Length, [System.StringComparison]::Ordinal) } else { -1 }
if ($animationStartAt -lt 0 -or $animationSectionStartAt -lt 0 -or $animationEndAt -lt 0) { throw "Settings animation callback source boundaries were not found" }
$animationUiSource = $source.Substring($animationStartAt, $animationEndAt - $animationStartAt)
$animationUiTest = @"
local Config={MenuAnimationMode="smooth",MenuAnimation="book"}
local saved,notifications,controls={},{},{}
local function SaveConfig() table.insert(saved,{Mode=Config.MenuAnimationMode,Animation=Config.MenuAnimation}) end
local function Notify(...) table.insert(notifications,{...}) end
local function VisualText(_,english) return english end
local UI_TABS={Settings={}}
function UI_TABS.Settings:Section() end
function UI_TABS.Settings:Label(text) return {Text=text} end
function UI_TABS.Settings:SegmentedControl(label,options,default,callback)
 local control={Label=label,Options=options,Selected=default,Callback=callback,SetHistory={}}
 function control:Set(value,silent) self.Selected=value; table.insert(self.SetHistory,{value=value,silent=silent}) end
 table.insert(controls,control)
 return control
end
"@ + $newline + $animationUiSource + @"

assert(#controls==2 and controls[1].Selected=="smooth" and controls[2].Selected=="book","animation settings controls were not wired with saved defaults")
assert(#controls[1].Options==3 and #controls[2].Options==5,"animation setting options are incomplete")
for _,value in ipairs({"snappy","minimal","smooth"}) do
 controls[1].Callback(value)
 assert(Config.MenuAnimationMode==value and saved[#saved].Mode==value,"animation profile callback did not persist "..value)
end
assert(#saved==3 and #notifications==3,"animation profile should save and notify for each selected option")
for _,value in ipairs({"zoom","slide","fade","none","book"}) do
 controls[2].Callback(value)
 assert(Config.MenuAnimation==value and saved[#saved].Animation==value,"menu animation callback did not persist "..value)
end
assert(#saved==8 and #notifications==8,"menu animation should save and notify for each selected option")
local savesBeforeSync,notifiesBeforeSync=#saved,#notifications
Config.MenuAnimation="fade"
updateMenuAnimationButton()
local lastSync=controls[2].SetHistory[#controls[2].SetHistory]
assert(lastSync and lastSync.value=="fade" and lastSync.silent==true,"menu-animation refresh did not sync silently")
assert(#saved==savesBeforeSync and #notifications==notifiesBeforeSync,"silent menu-animation refresh caused persistence or notification side effects")
print("PASS animation profile/menu animation callbacks persist every option; silent UI sync has no side effects")
"@
if ($animationUiTest -match "__[A-Z_]+__") { throw "Animation settings UI test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "animation-settings-ui-source.luau"),$animationUiTest,$encoding)

$styleStartAt = $source.IndexOf('local uiStyleStatus', [System.StringComparison]::Ordinal)
$styleEndAt = $source.IndexOf('local menuAnimationNames = {', $styleStartAt, [System.StringComparison]::Ordinal)
if ($styleStartAt -lt 0 -or $styleEndAt -lt 0) { throw "Dashboard/Classic Settings callback source boundaries were not found" }
$styleUiSource = $source.Substring($styleStartAt, $styleEndAt - $styleStartAt)
$styleUiTest = @"
local Config={InterfaceStyle="classic",InterfaceStyleVersion=3}
local dashboardMode=false
local buttons,labels,saved,notifications={},{},{},{}
local function SaveConfig() table.insert(saved,{Style=Config.InterfaceStyle,Version=Config.InterfaceStyleVersion}) end
local function Notify(...) table.insert(notifications,{...}) end
local UI_TABS={Settings={}}
function UI_TABS.Settings:Section() end
function UI_TABS.Settings:Button(label,callback) local button={Text=label,Callback=callback}; table.insert(buttons,button); return button end
function UI_TABS.Settings:Label(text) local label={Text=text}; table.insert(labels,label); return label end
"@ + $newline + $styleUiSource + @"

assert(#buttons==2 and #labels==1,"Dashboard/Classic buttons or style label were not created")
assert(buttons[1].Text:find("Dashboard",1,true) and buttons[2].Text:find("Classic",1,true),"style button labels are mismatched")
local status=labels[1]
assert(status.Text:find("Classic",1,true),"initial style status did not reflect the selected Classic mode")
buttons[1].Callback()
assert(Config.InterfaceStyle=="dashboard" and Config.InterfaceStyleVersion==4 and saved[1].Style=="dashboard" and saved[1].Version==4,"Dashboard click did not set and persist the versioned style")
assert(status.Text:find("Dashboard",1,true) and #notifications==1 and notifications[1][2]:find("Dashboard",1,true),"Dashboard click did not refresh status and notify")
buttons[2].Callback()
assert(Config.InterfaceStyle=="classic" and Config.InterfaceStyleVersion==4 and saved[2].Style=="classic" and saved[2].Version==4,"Classic click did not set and persist the versioned style")
assert(status.Text:find("Classic",1,true) and #notifications==2,"Classic click did not refresh status and notify")
buttons[2].Callback()
assert(#saved==3 and #notifications==3 and saved[3].Style=="classic","repeated style click did not remain stable")
print("PASS Dashboard/Classic buttons update style version, status label, persistence, notification, and repeat")
"@
if ($styleUiTest -match "__[A-Z_]+__") { throw "Interface style UI test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "interface-style-ui-source.luau"),$styleUiTest,$encoding)

$blurSettingStartAt = $source.IndexOf('local menuBlurToggle = UI_TABS.Settings:Toggle(', [System.StringComparison]::Ordinal)
$blurReleaseEndMarker = 'menuBlurSlider.OnRelease = SaveConfig'
$blurReleaseEndAt = $source.IndexOf($blurReleaseEndMarker, $blurSettingStartAt, [System.StringComparison]::Ordinal)
if ($blurSettingStartAt -lt 0 -or $blurReleaseEndAt -lt 0) { throw "Menu blur toggle/slider callback source boundaries were not found" }
$blurSettingSource = $source.Substring($blurSettingStartAt, $blurReleaseEndAt + $blurReleaseEndMarker.Length - $blurSettingStartAt)
$blurSettingTest = @"
local Config={MenuBlurEnabled=true,MenuBlurSize=16}
local uiVisible=true
local blurCalls,saves={},{}
local function SaveConfig() table.insert(saves,{Enabled=Config.MenuBlurEnabled,Size=Config.MenuBlurSize}) end
local function VisualText(_,english) return english end
local function SetMenuBlur(active) table.insert(blurCalls,{active=active,enabled=Config.MenuBlurEnabled}) end
local toggle,slider
local UI_TABS={Settings={}}
function UI_TABS.Settings:Toggle(label,default,callback)
 toggle={Label=label,Value=default,Callback=callback}
 return toggle
end
function UI_TABS.Settings:Slider(label,min,max,default,callback,decimals)
 slider={Label=label,Min=min,Max=max,Value=default,Callback=callback}
 return slider
end
"@ + $newline + $blurSettingSource + @"

assert(toggle and slider and toggle.Value==true and slider.Value==16 and type(slider.OnRelease)=="function","menu blur controls or release save handler were not wired")
slider.Callback(25)
assert(Config.MenuBlurSize==25 and #blurCalls==1 and blurCalls[1].active==true and blurCalls[1].enabled==true and #saves==0,"active blur strength change did not apply without saving before release")
slider.OnRelease()
assert(#saves==1 and saves[1].Size==25,"slider release did not persist the selected blur strength")
toggle.Callback(false)
assert(Config.MenuBlurEnabled==false and blurCalls[2].active==true and blurCalls[2].enabled==false and #saves==2,"disabling blur did not update state, request application, and save")
slider.Callback(36)
assert(Config.MenuBlurSize==36 and #blurCalls==2,"disabled blur strength change should not reapply the effect")
slider.OnRelease()
assert(#saves==3 and saves[3].Size==36,"disabled blur slider release did not persist its value")
uiVisible=false
toggle.Callback(true)
assert(Config.MenuBlurEnabled==true and blurCalls[3].active==false and blurCalls[3].enabled==true and #saves==4,"enabling blur while the menu is closed used the wrong active state")
print("PASS menu blur toggle/slider state, apply guards, release persistence, and closed-menu enable")
"@
if ($blurSettingTest -match "__[A-Z_]+__") { throw "Menu blur settings test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "menu-blur-settings-source.luau"),$blurSettingTest,$encoding)

$hiddenTabsStart = $source.IndexOf('table.clear(hiddenTabToggles)', [System.StringComparison]::Ordinal)
$hiddenTabsEndMarker = 'local tutorialActive = false'
$hiddenTabsEnd = $source.IndexOf($hiddenTabsEndMarker, $hiddenTabsStart, [System.StringComparison]::Ordinal)
if ($hiddenTabsStart -lt 0 -or $hiddenTabsEnd -lt 0) { throw "Hidden-tab Settings callback source boundaries were not found" }
$hiddenTabsSource = $source.Substring($hiddenTabsStart, $hiddenTabsEnd - $hiddenTabsStart)
$hiddenTabsTest = @"
local Config={HiddenTabs={Movement=true}}
local UIState={TabOrder={"Home","Settings","Visuals","Movement"},TabButtons={Visuals={Visible=true},Movement={Visible=false}},ActiveTab="Visuals"}
local hiddenTabToggles={}
local saved,selectedTabs={},{}
local function clone(source) local result={} for key,value in pairs(source) do result[key]=value end return result end
local function SaveConfig() table.insert(saved,{HiddenTabs=clone(Config.HiddenTabs),ActiveTab=UIState.ActiveTab}) end
local function SelectTab(name) UIState.ActiveTab=name; table.insert(selectedTabs,name) end
local controls={}
local UI_TABS={Settings={}}
function UI_TABS.Settings:Toggle(label,default,callback)
 local control={Label=label,Value=default,Callback=callback}
 function control:Set(value,silent) self.Value=value; if not silent then self.Callback(value) end end
 controls[label:match("([^: ]+)$")]=control
 return control
end
"@ + $newline + $hiddenTabsSource + @"

assert(controls.Visuals and controls.Movement and not controls.Home and not controls.Settings,"protected or visible-tab controls were wired incorrectly")
assert(controls.Visuals.Value==true and controls.Movement.Value==false,"saved visibility defaults were not reflected in toggle state")
controls.Visuals.Callback(false)
assert(Config.HiddenTabs.Visuals==true and UIState.TabButtons.Visuals.Visible==false,"hiding Visuals did not update config and navigation button")
assert(UIState.ActiveTab=="Home" and selectedTabs[1]=="Home" and saved[1].ActiveTab=="Home","hiding the active tab did not restore Home before saving")
controls.Visuals.Callback(true)
assert(Config.HiddenTabs.Visuals==false and UIState.TabButtons.Visuals.Visible==true and UIState.ActiveTab=="Home","showing a tab did not restore its navigation button")
assert(#selectedTabs==1 and saved[2].HiddenTabs.Visuals==false,"showing a tab caused extra navigation or failed to persist")
controls.Movement.Callback(false)
assert(Config.HiddenTabs.Movement==true and UIState.TabButtons.Movement.Visible==false and UIState.ActiveTab=="Home","hiding a background tab changed the active tab or missed its state")
controls.Movement.Callback(true)
assert(Config.HiddenTabs.Movement==false and UIState.TabButtons.Movement.Visible==true and #saved==4,"showing a previously saved hidden tab did not restore and persist")
print("PASS hidden-tab toggles protect Home/Settings, persist state, update buttons, and return hidden active tabs to Home")
"@
if ($hiddenTabsTest -match "__[A-Z_]+__") { throw "Hidden-tab Settings test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "hidden-tabs-ui-source.luau"),$hiddenTabsTest,$encoding)

$resetConfigAnchor = 'Config.Transparency, Config.Scale, Config.Notifications, Config.ToggleKey = 0, 1, true, "RightShift"'
$resetConfigAt = $source.IndexOf($resetConfigAnchor, [System.StringComparison]::Ordinal)
$resetConfigStart = $source.LastIndexOf('UI_TABS.Settings:Button(', $resetConfigAt, [System.StringComparison]::Ordinal)
$resetConfigEndMarker = 'end, true)'
$resetConfigEnd = $source.IndexOf($resetConfigEndMarker, $resetConfigAt, [System.StringComparison]::Ordinal)
if ($resetConfigAt -lt 0 -or $resetConfigStart -lt 0 -or $resetConfigEnd -lt 0) { throw "Reset Settings button source boundaries were not found" }
$resetConfigSource = $source.Substring($resetConfigStart, $resetConfigEnd + $resetConfigEndMarker.Length - $resetConfigStart)
$resetConfigTest = @"
local Config={Transparency=0.6,Scale=0.8,Notifications=false,ToggleKey="bad",LightTheme=true,InterfaceStyle="classic",InterfaceStyleVersion=1,MenuAnimation="fade",MenuAnimationMode="minimal",MenuBlurEnabled=false,MenuBlurSize=49,AutoUpdateInterval=30,BindHUDEnabled=true,HiddenTabs={Visuals=true},SectionOrder={"old"},AccentMode="gradient",GradientSpeed=8,GradientA={1,2,3},GradientB={4,5,6},GradientOpacity=0.3,WallpaperId="123",WallpaperSpriteId="456",WallpaperTransparency=0.7,WallpaperFilePath="old.png",WallpaperFileAnimated=true,WallpaperFPS=24,WallpaperFrames=8,WallpaperColumns=2,MenuWidth=700,MenuHeight=500}
local uiVisible=true
local function clone(source) local result={} for k,v in pairs(source) do result[k]=type(v)=="table" and clone(v) or v end return result end
local saved,notifications,themeCalls,blurCalls,applyWallpaperCalls,stopHudCalls,refreshAccentCalls,updateIntervalCalls,deferred,tweens,accentCalls={},{},{},{},0,0,0,0,{}, {},{}
local function SaveConfig() table.insert(saved,clone(Config)) end
local function Notify(...) table.insert(notifications,{...}) end
local function ApplyFullTheme(light) table.insert(themeCalls,light) end
local function StopBindHUD() stopHudCalls+=1 end
local function SetMenuBlur(visible) table.insert(blurCalls,{visible=visible,enabled=Config.MenuBlurEnabled,size=Config.MenuBlurSize}) end
local function updateIntervalLabel() updateIntervalCalls+=1 end
local function refreshAccentMode() refreshAccentCalls+=1 end
local function accentModeLabel(mode) return mode=="solid" and "Solid" or mode end
local function ApplyWallpaper() applyWallpaperCalls+=1 end
local function ApplyAccent(color,save) table.insert(accentCalls,{color=color,save=save}) end
local function MenuKeyButtonText() return Config.ToggleKey end
local function ClampFrameToScreen(frame) frame.Clamped=true end
local function Tween(object,duration,properties) table.insert(tweens,{object=object,duration=duration,properties=properties}) end
local task={defer=function(callback) table.insert(deferred,callback) end}
local UDim2={new=function(...) return {...} end}
local function makeControl(name)
 local control={Name=name,Value="old",Calls={}}
 function control:Set(value,silent) self.Value=value; table.insert(self.Calls,{value=value,silent=silent}) end
 return control
end
local lightThemeToggle=makeControl("lightTheme")
local notificationsToggle=makeControl("notifications")
local animationProfileControl=makeControl("animationProfile")
local menuBlurToggle=makeControl("menuBlurToggle")
local menuBlurSlider=makeControl("menuBlurSlider")
local wallpaperAnimatedToggle=makeControl("wallpaperAnimated")
local gradientSpeedSlider=makeControl("gradientSpeed")
local sT,sS,sWp,sFps,sR,sG,sB,sW,sH=makeControl("transparency"),makeControl("scale"),makeControl("wallpaperTransparency"),makeControl("wallpaperFps"),makeControl("red"),makeControl("green"),makeControl("blue"),makeControl("width"),makeControl("height")
local uiStyleStatus={Text=""}
local updateMenuAnimationCalls=0
local function updateMenuAnimationButton() updateMenuAnimationCalls+=1 end
local hiddenTabToggles={Visuals=makeControl("hiddenVisuals")}
local UIState={TabButtons={Visuals={Parent=true,Visible=false},Hidden={Parent=false,Visible=false}}}
local tabButtonStateBefore=UIState.TabButtons.Hidden.Visible
local selectedIntervalIndex=9
local updateEnv={SiriusUpdateInterval=30}
local MovementState={AccentState={accentMode="gradient",gradientSpeed=8,gradientA={1,2,3},gradientB={4,5,6},refreshAccentMode=refreshAccentMode}}
local accentModeButton={Parent=true,Text="old"}
local gradABox,gradBBox={Text="old"},{Text="old"}
local WallpaperTint={BackgroundTransparency=0}
local WallpaperImage={Image="old",ImageTransparency=0}
local wallpaperFileBox,wallpaperBox,spriteBox={Text="old"},{Text="old"},{Text="old"}
local MainFrame={BackgroundTransparency=1}
local MainScale={Scale=0.5}
local presets={{"Default",{r=114,g=137,b=218}}}
local menuBlurDefaultsVersion=0
local isMobile=false
local desktopBounds={maxWidth=920,maxHeight=610}
local mobileDefaultWidth,mobileDefaultHeight=360,640
local mobileMaxWidth,mobileMinWidth,mobileMaxHeight,mobileMinHeight=420,320,700,400
local bootViewport={Y=800}
local menuWidthMinimum=420
local frameWidth,frameHeight=600,400
local keyBtn={Text="old"}
local buttons={}
local UI_TABS={Settings={}}
function UI_TABS.Settings:Button(label,callback,disabled) local button={Label=label,Callback=callback,Disabled=disabled}; table.insert(buttons,button); return button end
"@ + $newline + $resetConfigSource + @"

assert(#buttons==1 and type(buttons[1].Callback)=="function","Reset Settings button was not registered")
buttons[1].Callback()
assert(Config.Transparency==0 and Config.Scale==1 and Config.Notifications==true and Config.ToggleKey=="RightShift" and Config.LightTheme==false,"core interface settings were not restored")
assert(Config.InterfaceStyle=="dashboard" and Config.InterfaceStyleVersion==4 and Config.MenuAnimation=="book" and Config.MenuAnimationMode=="smooth","style and animation defaults were not restored")
assert(Config.MenuBlurEnabled==true and Config.MenuBlurSize==16 and Config.AutoUpdateInterval==120 and Config.BindHUDEnabled==false,"blur, update, or bind-HUD settings were not restored")
assert(next(Config.HiddenTabs)==nil and next(Config.SectionOrder)==nil,"hidden tabs or section order were not cleared")
assert(Config.AccentMode=="solid" and Config.GradientSpeed==1 and Config.GradientOpacity==1 and Config.GradientA[1]==114 and Config.GradientB[3]==218,"accent defaults were not restored")
assert(Config.WallpaperId=="" and Config.WallpaperSpriteId=="" and Config.WallpaperFilePath=="" and Config.WallpaperFileAnimated==false and Config.WallpaperTransparency==0.15,"wallpaper settings were not restored")
assert(Config.WallpaperFPS==12 and Config.WallpaperFrames==16 and Config.WallpaperColumns==4,"wallpaper animation defaults were not restored")
assert(Config.MenuWidth==920 and Config.MenuHeight==610 and frameWidth==920 and frameHeight==610,"desktop size defaults or layout variables were not restored")
assert(UIState.TabButtons.Visuals.Visible==true and UIState.TabButtons.Hidden.Visible==tabButtonStateBefore,"tab visibility reset did not respect existing tab-button parents")
assert(#themeCalls==1 and themeCalls[1]==false and lightThemeToggle.Value==false and notificationsToggle.Value==true,"theme/notification controls were not silently reset")
assert(animationProfileControl.Value=="smooth" and menuBlurToggle.Value==true and menuBlurSlider.Value==16 and wallpaperAnimatedToggle.Value==false and gradientSpeedSlider.Value==1,"settings widgets did not receive reset values")
assert(sT.Value==0 and sS.Value==1 and sWp.Value==0.15 and sFps.Value==12 and sR.Value==114 and sG.Value==137 and sB.Value==218 and sW.Value==920 and sH.Value==610,"sliders did not receive reset values")
assert(gradABox.Text=="#7289DA" and gradBBox.Text=="#7289DA" and accentModeButton.Text:find("Solid",1,true) and keyBtn.Text=="RightShift","input/button labels were not reset")
assert(#blurCalls==1 and blurCalls[1].visible==true and blurCalls[1].enabled==true and blurCalls[1].size==16,"blur helper did not receive reset state")
assert(applyWallpaperCalls==1 and stopHudCalls==1 and refreshAccentCalls==1 and updateIntervalCalls==1 and updateMenuAnimationCalls==1,"reset did not refresh dependent UI safely")
assert(selectedIntervalIndex==2 and updateEnv.SiriusUpdateInterval==120,"update interval state was not restored")
assert(#accentCalls==1 and accentCalls[1].color==presets[1][2] and accentCalls[1].save==true,"accent refresh did not receive the default preset")
assert(#tweens==1 and tweens[1].duration==0.2 and tweens[1].properties.Size[2]==920 and tweens[1].properties.Size[4]==610,"menu resize tween did not target reset geometry")
assert(#deferred==1 and #saved==1 and saved[1].Transparency==0 and saved[1].InterfaceStyle=="dashboard" and #notifications==1,"reset did not schedule clamp, persist defaults, and notify")
deferred[1]()
assert(MainFrame.Clamped==true,"deferred screen clamp did not run")
buttons[1].Callback()
assert(#saved==2 and #notifications==2 and Config.MenuWidth==920 and Config.InterfaceStyle=="dashboard","repeated reset accumulated errors or changed defaults")
print("PASS Reset Settings callback restores config, controls, labels, tabs, safe UI effects, persistence, and repeat state")
"@
if ($resetConfigTest -match "__[A-Z_]+__") { throw "Reset Settings test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "reset-settings-ui-source.luau"),$resetConfigTest,$encoding)

$lightThemeStartAt = $source.IndexOf('local lightThemeToggle = UI_TABS.Settings:Toggle(', [System.StringComparison]::Ordinal)
$lightThemeEndAt = $source.IndexOf('UI_TABS.Settings:Section("', $lightThemeStartAt, [System.StringComparison]::Ordinal)
if ($lightThemeStartAt -lt 0 -or $lightThemeEndAt -lt 0) { throw "Light theme Settings callback source boundaries were not found" }
$lightThemeSource = $source.Substring($lightThemeStartAt, $lightThemeEndAt - $lightThemeStartAt)
$lightThemeTest = @"
local Config={LightTheme=false}
local themeCalls,saved,notifications={},{},{}
local function ApplyFullTheme(enabled) table.insert(themeCalls,enabled) end
local function SaveConfig() table.insert(saved,{LightTheme=Config.LightTheme}) end
local function Notify(...) table.insert(notifications,{...}) end
local toggle
local UI_TABS={Settings={}}
function UI_TABS.Settings:Toggle(label,default,callback)
 toggle={Label=label,Value=default,Callback=callback}
 return toggle
end
"@ + $newline + $lightThemeSource + @"

assert(toggle and toggle.Value==false and type(toggle.Callback)=="function","light theme toggle did not use saved default or register callback")
toggle.Callback(true)
assert(themeCalls[1]==true and Config.LightTheme==true and saved[1].LightTheme==true and #notifications==1,"enabling light theme did not apply, persist, and notify")
toggle.Callback(false)
assert(themeCalls[2]==false and Config.LightTheme==false and saved[2].LightTheme==false and #notifications==2,"disabling light theme did not restore, persist, and notify")
toggle.Callback(true)
assert(themeCalls[3]==true and saved[3].LightTheme==true and #notifications==3,"repeated theme switching did not preserve the selected state")
assert(#themeCalls==3 and #saved==3,"theme callback caused unexpected extra apply or save")
print("PASS light theme Settings callback applies, persists, notifies, and repeats both directions")
"@
if ($lightThemeTest -match "__[A-Z_]+__") { throw "Light theme UI test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "light-theme-ui-source.luau"),$lightThemeTest,$encoding)

$updateOptionsSource = Get-SourceBlock $source 'local updateIntervals = {' 'local updateEnv ='
$updateIndexSource = Get-SourceBlock $source 'local configuredInterval = math.clamp(' 'updateEnv.SiriusUpdateInterval = updateIntervals[selectedIntervalIndex].seconds'
$updateInitialValueSource = Get-SourceBlock $source 'updateEnv.SiriusUpdateInterval = updateIntervals[selectedIntervalIndex].seconds' 'local updateIntervalButton'
$updateLabelSource = Get-SourceBlock $source 'local updateIntervalButton' 'updateIntervalButton = UI_TABS.Settings:Button('
$updateButtonStart = $source.IndexOf('updateIntervalButton = UI_TABS.Settings:Button(', [System.StringComparison]::Ordinal)
$updateButtonEndMarker = 'UI_TABS.Settings:Section("'
$updateButtonEnd = $source.IndexOf($updateButtonEndMarker, $updateButtonStart, [System.StringComparison]::Ordinal)
if ($updateButtonStart -lt 0 -or $updateButtonEnd -lt 0) { throw "Update interval Settings callback boundaries were not found" }
$updateButtonSource = $source.Substring($updateButtonStart, $updateButtonEnd - $updateButtonStart)
$updateIntervalTest = @"
local Config={AutoUpdateInterval=120}
local updateEnv={}
local saved,notifications={},{}
local function SaveConfig() table.insert(saved,Config.AutoUpdateInterval) end
local function Notify(...) table.insert(notifications,{...}) end
local updateIntervalButton
local UI_TABS={Settings={}}
function UI_TABS.Settings:Button(label,callback)
 updateIntervalButton={Text=label,Parent=true,Callback=callback}
 return updateIntervalButton
end
"@ + $newline + $updateOptionsSource + $newline + $updateIndexSource + $newline + $updateInitialValueSource + $newline + $updateLabelSource + $newline + $updateButtonSource + @"

assert(selectedIntervalIndex==3 and updateEnv.SiriusUpdateInterval==120 and updateIntervalButton.Text:find(updateIntervals[3].label,1,true),"saved initial update interval did not seed runtime state and button label")
local expectedSequence={300,600,900,1800,3600,0,60,120}
for index,seconds in ipairs(expectedSequence) do
 updateIntervalButton.Callback()
 assert(Config.AutoUpdateInterval==seconds and updateEnv.SiriusUpdateInterval==seconds,"interval callback selected the wrong seconds at step "..index)
 assert(saved[index]==seconds,"interval callback saved the wrong configuration at step "..index)
 assert(updateIntervalButton.Text:find(updateIntervals[selectedIntervalIndex].label,1,true),"interval button label did not follow selection at step "..index)
 assert(type(notifications[index][2])=="string" and notifications[index][2]~="" and notifications[index][3]==2 and notifications[index][4]==true,"interval callback did not send visible feedback at step "..index)
end
assert(#saved==#expectedSequence and #notifications==#expectedSequence,"interval cycling produced an unexpected number of writes or notifications")
updateIntervalButton.Callback()
assert(Config.AutoUpdateInterval==300 and updateEnv.SiriusUpdateInterval==300 and #saved==9 and #notifications==9,"repeated interval cycle did not wrap to the next option")
print("PASS update interval callback cycles all source options, persists runtime state, refreshes label, and notifies")
"@
if ($updateIntervalTest -match "__[A-Z_]+__") { throw "Update interval test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "update-interval-ui-source.luau"),$updateIntervalTest,$encoding)

$menuKeyStartAt = $source.IndexOf('local keyBtn', [System.StringComparison]::Ordinal)
$menuKeyEndMarker = 'local StopBindHUD = function() end'
$menuKeyEndAt = $source.IndexOf($menuKeyEndMarker, $menuKeyStartAt, [System.StringComparison]::Ordinal)
if ($menuKeyStartAt -lt 0 -or $menuKeyEndAt -lt 0) { throw "Menu-key button callback source boundaries were not found" }
$menuKeySource = $source.Substring($menuKeyStartAt, $menuKeyEndAt - $menuKeyStartAt)
$menuKeyTest = @"
local Config={ToggleKey="RightShift"}
local Listening=false
local nextCaptureStarts=true
local captures,notifications,saved,buttons,labels={},{},{},{},{}
local function HasValidMenuToggleKey() return type(Config.ToggleKey)=="string" and Config.ToggleKey~="" end
local function VisualText(_,english) return english end
local function SaveConfig() table.insert(saved,Config.ToggleKey) end
local function Notify(...) table.insert(notifications,{...}) end
local function BeginBindCapture(onKey,onTimeout)
 table.insert(captures,{onKey=onKey,onTimeout=onTimeout})
 if not nextCaptureStarts then Listening=false; return false end
 Listening=true
 return true
end
local UI_TABS={Settings={}}
function UI_TABS.Settings:Button(text,callback) local button={Text=text,Callback=callback,Parent=true}; table.insert(buttons,button); return button end
function UI_TABS.Settings:Label(text) table.insert(labels,{Text=text}) end
local isMobile=false
"@ + $newline + $menuKeySource + @"

assert(#buttons==1 and #labels==0 and keyBtn==buttons[1] and keyBtn.Text:find("RightShift",1,true),"desktop menu-key button did not use saved key text")
keyBtn.Callback()
assert(Listening==true and #captures==1 and keyBtn.Text~=MenuKeyButtonText(),"button click did not begin capture and show listening text")
local waitingText=keyBtn.Text
keyBtn.Callback()
assert(#captures==1 and keyBtn.Text==waitingText,"overlapping button click started a second capture")
Listening=false
captures[1].onKey("K")
assert(Config.ToggleKey=="K" and keyBtn.Text==MenuKeyButtonText() and keyBtn.Text:find("K",1,true) and saved[1]=="K","captured key did not update display and save config")
keyBtn.Callback()
assert(Listening==true and #captures==2,"timeout scenario did not start capture")
Listening=false
captures[2].onTimeout()
assert(keyBtn.Text==MenuKeyButtonText() and keyBtn.Text:find("K",1,true) and #notifications==1 and #saved==1,"timeout did not restore prior display and notify without saving")
nextCaptureStarts=false
keyBtn.Callback()
assert(Listening==false and keyBtn.Text==MenuKeyButtonText() and #captures==3,"failed capture start did not restore the current button label")
nextCaptureStarts=true
keyBtn.Callback()
Listening=false
captures[4].onKey(nil)
assert(Config.ToggleKey=="" and keyBtn.Text:find("unassigned",1,true) and saved[2]=="" and #notifications==1,"clearing the key did not persist and show unassigned state")
print("PASS menu-key button capture wiring, overlap guard, key display, timeout, failed start, clear, and persistence")
"@
if ($menuKeyTest -match "__[A-Z_]+__") { throw "Menu-key test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "menu-key-ui-source.luau"),$menuKeyTest,$encoding)

$choiceStart = $source.IndexOf("local function createChoiceWidget(")
if ($choiceStart -lt 0) { throw "Unable to locate createChoiceWidget source block" }
$choiceRegion = $source.Substring($choiceStart)
$dropdownNotifySource = Get-SourceBlock $choiceRegion "local function notifyChange(silent)" "local popup, overlay"
$dropdownCloseSource = Get-SourceBlock $choiceRegion "local function closePopup(instant)" "local function setValue(value, silent)"
$dropdownSetSource = Get-SourceBlock $choiceRegion "local function setValue(value, silent)" "local choiceRowHeight"
$dropdownRowHeightSource = Get-SourceBlock $choiceRegion "local choiceRowHeight =" "local function renderOptions(list, searchBox, scroll, layout)"
$dropdownRenderSource = Get-SourceBlock $choiceRegion "local function renderOptions(list, searchBox, scroll, layout)" "local function openPopup()"
$dropdownOpenSource = Get-SourceBlock $choiceRegion "local function openPopup()" "local obj = {Kind = multi and"
$dropdownUnloadSource = Get-SourceBlock $choiceRegion "OnUnload(function() closePopup(true) end)" "register(frame, text)"
$dropdownTest = @"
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
"@ + $newline + $dropdownNotifySource + $newline + $dropdownCloseSource + $newline + $dropdownSetSource + $newline + $dropdownRowHeightSource + $newline + $dropdownRenderSource + $newline + $dropdownOpenSource + $newline + $dropdownUnloadSource + @"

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
$accentSource = Get-SourceBlock $source "local function ApplyAccent(color, save)" "local minimized = false"
$accentTest = @"
local Theme={Accent="old"}
local Config={Accent={0,0,0}}
local liveAccent={Parent=true,TextColor3="old"}
local deadAccent={Parent=false,TextColor3="stale"}
local UILists={AccentObjects={{liveAccent,"TextColor3"},{deadAccent,"TextColor3"}}}
local UIState={Tabs={First={Page={ScrollBarImageColor3="old"}},Second={Page={ScrollBarImageColor3="old"}}}}
local renderCalls,refreshCalls,saveCalls,hookCalls=0,0,0,0
local warnings={}
local Toggles={
 {Render=function() renderCalls+=1 end},
 {Render=function() renderCalls+=1; error("controlled toggle render failure") end},
 {Render=function() renderCalls+=1 end},
}
local function warn(message) table.insert(warnings,message) end
local function RefreshTabs() refreshCalls+=1 end
local function SaveConfig() saveCalls+=1 end
local SiriusThemeHooks={RefreshSystemMonitorTheme=function() hookCalls+=1; error("controlled theme hook failure") end}
"@ + $newline + $accentSource + @"

local accent={R=0.5,G=0.25,B=1}
local ok=pcall(function() ApplyAccent(accent,true) end)
assert(ok,"ApplyAccent propagated a toggle callback failure")
assert(Theme.Accent==accent and Config.Accent[1]==128 and Config.Accent[2]==64 and Config.Accent[3]==255,"accent/config state was not updated")
assert(liveAccent.TextColor3==accent and #UILists.AccentObjects==1,"accent properties or stale object cleanup failed")
assert(UIState.Tabs.First.Page.ScrollBarImageColor3==accent and UIState.Tabs.Second.Page.ScrollBarImageColor3==accent,"tab scrollbars were not refreshed")
assert(renderCalls==3 and refreshCalls==1 and saveCalls==1 and hookCalls==1,"callback failure prevented later refresh/save work")
assert(#warnings==1,"failed toggle render was not reported")
print("PASS accent update contains callback failures and completes refresh/save")

ApplyAccent(accent,false)
assert(renderCalls==6 and refreshCalls==2 and saveCalls==1 and hookCalls==2,"repeated accent update had incorrect side effects")
assert(#UILists.AccentObjects==1 and Config.Accent[1]==128,"repeated update changed stable state")
print("PASS repeated accent update is stable and honors save flag")
"@
[System.IO.File]::WriteAllText((Join-Path $resultsDir "accent-source.luau"),$accentTest,$encoding)
$alphaCallbackSource = Get-SourceBlock $source "alphaBox.FocusLost:Connect(function()" "local obj = {Kind = "color"}"
$alphaTest = @"
local alphaBox={Text=""}
local alpha=0.4
local refreshCalls,refreshSilent=0,nil
local callback=nil
local function refreshColor(silent) refreshCalls+=1; refreshSilent=silent end
alphaBox.FocusLost={Connect=function(_,fn) callback=fn end}
"@ + $newline + $alphaCallbackSource + @"

alphaBox.Text="0.25"
callback()
assert(alpha==0.25 and refreshCalls==1 and refreshSilent==false,"valid alpha input was not applied")
alphaBox.Text="2"
callback()
assert(alpha==1 and refreshCalls==2,"alpha above range was not clamped")
alphaBox.Text="-0.2"
callback()
assert(alpha==0 and refreshCalls==3,"alpha below range was not clamped")
alphaBox.Text="invalid"
callback()
assert(alpha==0 and refreshCalls==4 and refreshSilent==false,"invalid alpha should preserve prior value and refresh")
alphaBox.Text=""
callback()
assert(alpha==0 and refreshCalls==5,"empty alpha should preserve prior value")
print("PASS alpha input valid, clamped, invalid, empty, and repeated events")
"@
[System.IO.File]::WriteAllText((Join-Path $resultsDir "alpha-input-source.luau"),$alphaTest,$encoding)
$healthBarLayoutSource = Get-SourceBlock $source "local healthBoundsHeight = math.max(1, bottomY - boxBaseY)" "if e.healthBack then"
$healthBarTest = @"
local function getHealthBarBounds(boxY, boxHeight, offsetY)
    local boxBaseY = boxY
    local bottomY = boxY + boxHeight
    local healthOffset = {Y = offsetY or 0}
"@ + $newline + $healthBarLayoutSource + @"

    return healthTop, healthBottom, healthHeight
end

local previousHeight = 0
for _, boxHeight in ipairs({6, 8, 12, 24, 40, 65, 80, 106, 110, 160, 260}) do
    local top, bottom, barHeight = getHealthBarBounds(30, boxHeight, 0)
    assert(top >= 30 and bottom <= 30 + boxHeight + 1e-6, "health bar escaped projected box at height " .. tostring(boxHeight))
    assert(barHeight > 0 and barHeight <= boxHeight, "health bar height is invalid at height " .. tostring(boxHeight))
    assert(math.abs((bottom - top) - barHeight) < 1e-6, "health bar bounds do not match computed height")
    assert(barHeight >= previousHeight, "health bar height should scale monotonically with projected box height")
    previousHeight = barHeight
end
local farTop, farBottom, farHeight = getHealthBarBounds(20, 40, 0)
local nearTop, nearBottom, nearHeight = getHealthBarBounds(20, 180, 0)
assert(farBottom <= 60 and farHeight < nearHeight, "distant target health bar must stay within its smaller projected bounds")
local baseTop, baseBottom = getHealthBarBounds(20, 80, 0)
local shiftedTop, shiftedBottom = getHealthBarBounds(20, 80, 7)
assert(shiftedTop - baseTop == 7 and shiftedBottom - baseBottom == 7, "health layout Y offset was not preserved")
print("PASS health bar scales with projected bounds, stays inside near/far boxes, and preserves layout offset")
"@
if ($healthBarTest -match "__[A-Z_]+__") { throw "Health bar layout test contains an unexpanded source marker" }
[System.IO.File]::WriteAllText((Join-Path $resultsDir "healthbar-layout-source.luau"),$healthBarTest,$encoding)

$encoding = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText((Join-Path $resultsDir "navigation-source.luau"),$navigationTest,$encoding)
[System.IO.File]::WriteAllText((Join-Path $resultsDir "theme-source.luau"),$themeTest,$encoding)
[System.IO.File]::WriteAllText((Join-Path $resultsDir "bind-parser-source.luau"),$parseBindTest,$encoding)
[System.IO.File]::WriteAllText((Join-Path $resultsDir "localization-source.luau"),$localizationTest,$encoding)
[System.IO.File]::WriteAllText((Join-Path $resultsDir "language-setup-source.luau"),$setupLangTest,$encoding)
[System.IO.File]::WriteAllText((Join-Path $resultsDir "color-input-source.luau"),$colorTemplate,$encoding)

Push-Location $testDir
try {
 $lines=[System.Collections.Generic.List[string]]::new()
 $lines.Add("SiriusLoader isolated GUI QA")
 $lines.Add("Source: current SiriusLoader.lua")
 $lines.Add("Luau CLI: $LuauPath")
$lines.Add("Generated tests extract current source blocks by exact markers; missing blocks and unexpanded template markers fail the run.")
 $lines.Add("Source blocks: health-bar projected-bounds layout; mobile layout/fit scale; config toggle reset and Toggle:Set; global ApplySearch and Text signal binding; Notify; SetMenuBlur and Settings callbacks; HasValidMenuToggleKey; bind capture and AttachBind UI; slider numeric input and drag lifecycle; profile save/list UI wiring; segmented control; RU/EN language button callbacks; animation profile/menu animation callbacks; Dashboard/Classic style buttons; hidden-tab Settings callbacks; Reset Settings button callback; light-theme Settings callback; update interval settings; menu-key Settings button/capture callback; SetVisible; UI cleanup/disconnect/registry clearing; SelectTab; ApplyFullTheme; SaveConfig; startup config load/normalization; safe FPS settings normalization; SetupLang; LocalizeText; ProfilePath/index/snapshot/save/load; dropdown state/placement; HEX/RGB/alpha input; ApplyAccent; ParseBindName")
 $lines.Add("TRACE results/healthbar-layout-source.luau <- SiriusLoader.lua: health bar bounds/inset/height from projected character bounds [fresh extract]")
  $lines.Add("TRACE results/mobile-layout-source.luau <- SiriusLoader.lua: initial mobile bounds, saved-layout normalization, and responsive fitScale [fresh extracts]")
 $lines.Add("TRACE results/reset-toggles-source.luau <- SiriusLoader.lua: Configs toggle-reset loop + Toggle:Set method [fresh extracts; safe callback/resource fakes]")
 $lines.Add("TRACE results/global-search-source.luau <- SiriusLoader.lua: ApplySearch body and SearchBox Text property binding [fresh extracts; fake GUI tree and property signal]")
 $lines.Add("TRACE results/notification-source.luau <- SiriusLoader.lua: Notify function body [fresh extract; fake GUI/timer]")
 $lines.Add("TRACE results/menu-blur-source.luau <- SiriusLoader.lua: SetMenuBlur function body [fresh extract; fake effect/tweens]")
 $lines.Add("TRACE results/menu-bind-guard-source.luau <- SiriusLoader.lua: HasValidMenuToggleKey function body [fresh extract; fake Enum]")
 $lines.Add("TRACE results/menu-visibility-source.luau <- SiriusLoader.lua: SetVisible function body [fresh extract; UI-only fake dependencies]")
 $lines.Add("TRACE results/unload-cleanup-source.luau <- SiriusLoader.lua: cleanup callbacks, connection disconnect, registry clearing [fresh extracts; no full UnloadHub]")
  $lines.Add("TRACE results/navigation-source.luau <- SiriusLoader.lua: SelectTab = function(name) .. local function CreateTab(name, icon) [fresh extract]")
 $lines.Add("TRACE results/theme-source.luau <- SiriusLoader.lua: local function ApplyFullTheme(light) .. SelectTab forward declaration [fresh extract]")
 $lines.Add("TRACE results/config-persistence-source.luau <- SiriusLoader.lua: local function SaveConfig() .. migration guard [fresh extract]")
 $lines.Add("TRACE results/config-load-source.luau <- SiriusLoader.lua: CONFIG_FILE load pcall .. before Accent normalization [fresh extract]")
 $lines.Add("TRACE results/config-normalization-source.luau <- SiriusLoader.lua: Accent/scalar normalization, bind/collection validation, interface/blur/tutorial/animation normalization [fresh extracts; executor and gameplay settings excluded]")
 $lines.Add("TRACE results/fps-options-source.luau <- SiriusLoader.lua: FPSOptions default seeding, fpsSaveProperty, fpsApplyObject [fresh extracts; only an isolated fake PointLight is used]")
 $lines.Add("TRACE results/bind-capture-source.luau <- SiriusLoader.lua: BeginBindCapture, StopBindCapture, and unload registration [fresh extract; fake input signal/timers]")
 $lines.Add("TRACE results/attach-bind-source.luau <- SiriusLoader.lua: AttachBind [fresh extract; fake UI signals/config/save/toggle callbacks; feature action never invoked]")
 $lines.Add("TRACE results/slider-input-source.luau <- SiriusLoader.lua: Slider fmt/setValue/Set/SetBounds/FocusLost production block [fresh extract; fake TextBox/tween/callbacks]")
 $lines.Add("TRACE results/slider-pointer-source.luau <- SiriusLoader.lua: Slider beginSliderInput/fromInput/release/Cancel and shared UIS InputChanged/InputEnded/OnUnload handlers [fresh extracts; fake mouse/touch signals and pages]")
 $lines.Add("TRACE results/profile-ui-source.luau <- SiriusLoader.lua: Configs profile save button callback and RebuildProfileList dynamic load/delete/cleanup function [fresh extracts; memory profile list and fake UI buttons]")
 $lines.Add("TRACE results/segmented-control-source.luau <- SiriusLoader.lua: tab:SegmentedControl method [fresh extract; fake GUI, signals, callbacks, and colors]")
 $lines.Add("TRACE results/language-ui-source.luau <- SiriusLoader.lua: RU and EN Settings button callbacks through second callback end [fresh exact source slice; in-memory writer/codec and notification fakes]")
 $lines.Add("TRACE results/animation-settings-ui-source.luau <- SiriusLoader.lua: menuAnimationNames, animation-profile/menu-animation controls, callbacks, and updateMenuAnimationButton [fresh source slice; fake Settings controls, save and notify sinks]")
 $lines.Add("TRACE results/interface-style-ui-source.luau <- SiriusLoader.lua: Dashboard/Classic Settings button callbacks and style-status label [fresh source slice; fake buttons, status labels, save and notify sinks]")
 $lines.Add("TRACE results/menu-blur-settings-source.luau <- SiriusLoader.lua: menuBlurToggle/menuBlurSlider callbacks and slider OnRelease assignment [fresh source slice; fake controls, SetMenuBlur, SaveConfig]")
 $lines.Add("TRACE results/hidden-tabs-ui-source.luau <- SiriusLoader.lua: hiddenTabToggles initialization and per-tab toggle callback loop [fresh source slice; fake UI state, SaveConfig, and SelectTab]")
 $lines.Add("TRACE results/reset-settings-ui-source.luau <- SiriusLoader.lua: complete Settings Reset button callback [fresh source slice; fake controls, config, UI effects, memory SaveConfig, no gameplay callbacks]")
 $lines.Add("TRACE results/light-theme-ui-source.luau <- SiriusLoader.lua: lightThemeToggle registration and callback [fresh source slice; fake ApplyFullTheme, SaveConfig, and Notify]")
 $lines.Add("TRACE results/update-interval-ui-source.luau <- SiriusLoader.lua: update interval option table, config-based selected index, initial environment assignment, label updater, and button callback [fresh extracts; local fake state only]")
 $lines.Add("TRACE results/menu-key-ui-source.luau <- SiriusLoader.lua: MenuKeyDisplay/MenuKeyButtonText and desktop Settings button with BeginBindCapture callbacks [fresh source slice; fake capture/state/save/notify]")
 $lines.Add("TRACE results/dropdown-source.luau <- SiriusLoader.lua: createChoiceWidget notifyChange/closePopup/setValue/renderOptions/openPopup/OnUnload [fresh extracts; fake GUI and input signals]")
 $lines.Add("TRACE results/dropdown-placement-source.luau <- SiriusLoader.lua: createChoiceWidget openPopup viewport/width/height/x/y calculations [fresh extract]")
 $lines.Add("TRACE results/rgb-input-source.luau <- SiriusLoader.lua: rgbBox.FocusLost callback through before alphaBox.FocusLost [fresh extract]")
 $lines.Add("TRACE results/accent-source.luau <- SiriusLoader.lua: ApplyAccent function body [fresh extract]")
 $lines.Add("TRACE results/alpha-input-source.luau <- SiriusLoader.lua: alphaBox.FocusLost callback through before color widget registration [fresh extract]")
 $lines.Add("TRACE results/bind-parser-source.luau <- SiriusLoader.lua: ParseBindName function body [fresh extract]")
 $lines.Add("TRACE results/localization-source.luau <- SiriusLoader.lua: LocalizeText function body [fresh extract]")
 $lines.Add("TRACE results/language-setup-source.luau <- SiriusLoader.lua: SetupLang function body [fresh extract]")
 $lines.Add("TRACE results/color-input-source.luau <- SiriusLoader.lua: ColorPicker parseHex function body [fresh extract]")
 $lines.Add("TRACE results/profile-memory-source.luau <- SiriusLoader.lua: LoadProfileIndex, SaveProfileIndex, SnapshotState, ApplySnapshot, SaveProfile, LoadProfile [fresh extracts]")
 $lines.Add("TRACE results/profile-path-source.luau <- SiriusLoader.lua: ProfilePath function body [fresh extract]")
$failed=0
 $tests=@(Get-ChildItem -File -Filter "*.luau" | Sort-Object Name)
 $tests+=Get-Item "results\navigation-source.luau","results\theme-source.luau","results\config-persistence-source.luau","results\config-load-source.luau","results\config-normalization-source.luau","results\fps-options-source.luau","results\bind-capture-source.luau","results\attach-bind-source.luau","results\slider-input-source.luau","results\slider-pointer-source.luau","results\profile-ui-source.luau","results\segmented-control-source.luau","results\language-ui-source.luau","results\animation-settings-ui-source.luau","results\interface-style-ui-source.luau","results\menu-blur-settings-source.luau","results\hidden-tabs-ui-source.luau","results\reset-settings-ui-source.luau","results\light-theme-ui-source.luau","results\update-interval-ui-source.luau","results\menu-key-ui-source.luau","results\dropdown-source.luau","results\dropdown-placement-source.luau","results\rgb-input-source.luau","results\accent-source.luau","results\alpha-input-source.luau","results\bind-parser-source.luau","results\localization-source.luau","results\language-setup-source.luau","results\profile-memory-source.luau","results\profile-path-source.luau","results\healthbar-layout-source.luau","results\color-input-source.luau","results\mobile-layout-source.luau","results\reset-toggles-source.luau","results\global-search-source.luau","results\notification-source.luau","results\menu-blur-source.luau","results\menu-bind-guard-source.luau","results\menu-visibility-source.luau","results\unload-cleanup-source.luau"
 foreach($test in $tests) {
  if($test.DirectoryName -eq (Get-Location).Path){$relative=$test.Name}else{$relative="results\$($test.Name)"}
  $ran++
  $priorErrorActionPreference = $ErrorActionPreference
  try {
   # Native stderr is an ErrorRecord in Windows PowerShell; keep it non-terminating
   # long enough to record the test output and inspect the executable's exit code.
   $ErrorActionPreference = "Continue"
   $output=(& $LuauPath $relative 2>&1 | Out-String).Trim()
   $code=$LASTEXITCODE
  } finally {
   $ErrorActionPreference = $priorErrorActionPreference
  }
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
