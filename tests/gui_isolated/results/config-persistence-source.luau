local Config = {LightTheme=false, Scale=0.9}
local CONFIG_FILE = "temporary-config.json"
local encodeFails=false
local HttpService = {JSONEncode=function(_, value) if encodeFails then error("mock encode failure") end; assert(value == Config); return "mock-json" end}
local writes, shouldFail = {}, false
local function writefile(path, payload)
 if shouldFail then error("mock writer failure") end
 table.insert(writes, {path=path, payload=payload})
end
local function SaveConfig()
    pcall(function()
        if writefile then writefile(CONFIG_FILE, HttpService:JSONEncode(Config)) end
    end)
end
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