local CONFIG_FILE="wallhop-test.json"
local Config={WallHopRotationSmoothness=0.72}
local encoded=nil
local savedPayload=nil
local writes=0
local HttpService={
 JSONEncode=function(_,value) encoded=table.clone(value); return "wallhop-payload" end,
 JSONDecode=function(_,payload) assert(payload=="wallhop-payload"); return table.clone(encoded) end,
}
local function writefile(path,payload) assert(path==CONFIG_FILE); savedPayload=payload; writes+=1 end
local function isfile(path) assert(path==CONFIG_FILE); return savedPayload~=nil end
local function readfile(path) assert(path==CONFIG_FILE); return savedPayload end
local function SaveConfig()
    pcall(function()
        if writefile then writefile(CONFIG_FILE, HttpService:JSONEncode(Config)) end
    end)
end

SaveConfig()
assert(writes==1 and savedPayload=="wallhop-payload" and encoded.WallHopRotationSmoothness==0.72,"SaveConfig did not persist WallHop smoothness")
local Config={WallHopRotationSmoothness=0.5}
local CONFIG_FILE="wallhop-test.json"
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
end)
Config.WallHopRotationSmoothness = math.clamp(tonumber(Config.WallHopRotationSmoothness) or 0.5, 0, 1)
assert(Config.WallHopRotationSmoothness==0.72,"startup config load did not restore WallHop smoothness")
Config.WallHopRotationSmoothness=-4
Config.WallHopRotationSmoothness = math.clamp(tonumber(Config.WallHopRotationSmoothness) or 0.5, 0, 1)
assert(Config.WallHopRotationSmoothness==0,"below-range config did not clamp")
Config.WallHopRotationSmoothness=4
Config.WallHopRotationSmoothness = math.clamp(tonumber(Config.WallHopRotationSmoothness) or 0.5, 0, 1)
assert(Config.WallHopRotationSmoothness==1,"above-range config did not clamp")
Config.WallHopRotationSmoothness="invalid"
Config.WallHopRotationSmoothness = math.clamp(tonumber(Config.WallHopRotationSmoothness) or 0.5, 0, 1)
assert(Config.WallHopRotationSmoothness==0.5,"invalid config did not fall back to the default")
local selected
local savedValues={}
local UI_TABS={Movement={Slider=function(_,name,min,max,default,callback,decimals) selected={name=name,min=min,max=max,default=default,callback=callback,decimals=decimals}; return selected end}}
local SaveConfig=function() savedValues[#savedValues+1]=Config.WallHopRotationSmoothness end
local wallHopRotationSmoothnessSlider = UI_TABS.Movement:Slider("WallHop Rotation Smoothness", 0, 1, Config.WallHopRotationSmoothness, function(value)
    Config.WallHopRotationSmoothness = math.clamp(tonumber(value) or 0.5, 0, 1)
end, 2)
wallHopRotationSmoothnessSlider.OnRelease = SaveConfig

assert(selected.name=="WallHop Rotation Smoothness" and selected.min==0 and selected.max==1 and selected.default==0.5 and selected.decimals==2,"slider range/default does not match its contract")
selected.callback(0.35)
assert(Config.WallHopRotationSmoothness==0.35 and #savedValues==0,"slider callback did not update in-memory setting cleanly")
selected.OnRelease(Config.WallHopRotationSmoothness)
assert(savedValues[1]==0.35,"slider release did not persist the smoothness setting")
selected.callback(1)
selected.OnRelease(Config.WallHopRotationSmoothness)
assert(Config.WallHopRotationSmoothness==1 and savedValues[2]==1,"slider maximum was not persisted")
print("PASS WallHop defaults, bounds, slider updates, and save/load round trip")