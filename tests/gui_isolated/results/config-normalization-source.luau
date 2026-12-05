local function clamp(value, minimum, maximum)
 if value < minimum then return minimum end
 if value > maximum then return maximum end
 return value
end
local math={floor=math.floor,clamp=clamp}
local Enum={KeyCode={K=true,LeftShift=true,RightControl=true,E=true}}
local function normalize()
 do
if type(Config.Accent) ~= "table" then Config.Accent = {114, 137, 218} end
    local accentDefaults = {114, 137, 218}
    for i = 1, 3 do
        Config.Accent[i] = math.clamp(math.floor(tonumber(Config.Accent[i]) or accentDefaults[i]), 0, 255)
    end
end
Config.Scale = math.clamp(tonumber(Config.Scale) or 1, 0.6, 1.4)
Config.Transparency = math.clamp(tonumber(Config.Transparency) or 0, 0, 0.85)
Config.WallpaperTransparency = math.clamp(tonumber(Config.WallpaperTransparency) or 0.15, 0, 0.9)
Config.WallHopRotationSmoothness = math.clamp(tonumber(Config.WallHopRotationSmoothness) or 0.5, 0, 1)
Config.Notifications = Config.Notifications ~= false
Config.SourceFilePath = type(Config.SourceFilePath) == "string" and Config.SourceFilePath or ""
Config.LightTheme = Config.LightTheme == true
if Config.Language ~= "en" and Config.Language ~= "ru" then Config.Language = nil end
Config.Binds = type(Config.Binds) == "table" and Config.Binds or {}
Config.BindModes = type(Config.BindModes) == "table" and Config.BindModes or {}
Config.BindHUDEnabled = Config.BindHUDEnabled == true
local validBindModes = {Press = true, Hold = true, Toggle = true, Always = true}
local function ParseBindName(value)
    if type(value) ~= "string" or value == "" then return nil end
    local parts = string.split(value, "+")
    local keyName = parts[#parts]
    if keyName == "" or keyName == "Unknown" or not Enum.KeyCode[keyName] then return nil end
    local modifiers = {Ctrl = false, Shift = false, Alt = false}
    for i = 1, #parts - 1 do
        local modifier = parts[i]
        if modifiers[modifier] == nil or modifiers[modifier] then return nil end
        modifiers[modifier] = true
    end
    -- A modifier key cannot also be its own modifier (for example Shift+LeftShift).
    if (keyName == "LeftControl" or keyName == "RightControl") and modifiers.Ctrl then return nil end
    if (keyName == "LeftShift" or keyName == "RightShift") and modifiers.Shift then return nil end
    if (keyName == "LeftAlt" or keyName == "RightAlt") and modifiers.Alt then return nil end
    return keyName, modifiers
end
Config.HiddenTabs = type(Config.HiddenTabs) == "table" and Config.HiddenTabs or {}
Config.SectionOrder = type(Config.SectionOrder) == "table" and Config.SectionOrder or {}
Config.AutoGameProfiles = Config.AutoGameProfiles ~= false
Config.GameProfileBindings = type(Config.GameProfileBindings) == "table" and Config.GameProfileBindings or {}
Config.FavoriteServers = type(Config.FavoriteServers) == "table" and Config.FavoriteServers or {}
Config.RecentServers = type(Config.RecentServers) == "table" and Config.RecentServers or {}
do
    local cleaned, seen = {}, {}
    for _, serverId in ipairs(Config.RecentServers) do
        if type(serverId) == "string" and serverId ~= "" and not seen[serverId] then
            seen[serverId] = true
            table.insert(cleaned, serverId)
            if #cleaned >= 10 then break end
        end
    end
    Config.RecentServers = cleaned
    for serverId, isFavorite in pairs(Config.FavoriteServers) do
        if type(serverId) ~= "string" or isFavorite ~= true then
            Config.FavoriteServers[serverId] = nil
        end
    end
end
for bindId, keyName in pairs(Config.Binds) do
    if type(bindId) ~= "string" or not ParseBindName(keyName) then
        Config.Binds[bindId] = nil
        Config.BindModes[bindId] = nil
    elseif not validBindModes[Config.BindModes[bindId]] then
        Config.BindModes[bindId] = "Press"
    end
end
if tonumber(Config.InterfaceStyleVersion) ~= 4 then
    Config.InterfaceStyle = "dashboard"
    Config.InterfaceStyleVersion = 4
end
Config.InterfaceStyle = Config.InterfaceStyle == "classic" and "classic" or "dashboard"
Config.MenuAnimationMode = (Config.MenuAnimationMode == "snappy" or Config.MenuAnimationMode == "minimal") and Config.MenuAnimationMode or "smooth"
Config.MenuBlurEnabled = Config.MenuBlurEnabled ~= false
Config.MenuBlurSize = math.clamp(tonumber(Config.MenuBlurSize) or 16, 0, 56)
Config.TutorialCompleted = Config.TutorialCompleted == true
local validMenuAnimations = {book = true, zoom = true, slide = true, fade = true, none = true}
if not validMenuAnimations[Config.MenuAnimation] then Config.MenuAnimation = "book" end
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