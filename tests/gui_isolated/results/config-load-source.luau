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
pcall(function()
    if isfile and readfile and isfile(CONFIG_FILE) then
        local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
        if type(data) == "table" then
            -- Older configs could contain stale HiddenTabs values from pre-release UI builds.
            -- Without an explicit schema marker, start with every category visible.
            if tonumber(data.HiddenTabsVersion) ~= 2 then
                data.HiddenTabs = {}
                data.HiddenTabsVersion = 2
            end
            -- One-time migration: configs created before the blur default was reliable
            -- may contain a stale false value. Persist the new default exactly once.
            local migrateBlurDefaults = tonumber(data.MenuBlurDefaultsVersion) ~= 2
            if migrateBlurDefaults then
                data.MenuBlurEnabled = true
                data.MenuBlurSize = 16
                data.MenuBlurDefaultsVersion = 2
            end
            for k, v in pairs(data) do Config[k] = v end
            if migrateBlurDefaults then Config.__SiriusPersistMigration = true end
        end
    end
end)end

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