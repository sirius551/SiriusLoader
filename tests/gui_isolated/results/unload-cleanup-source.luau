local disconnected = 0
local ignoredDisconnected = 0
local function typeof(value) return value.kind or "table" end
local order = {}
local good = {kind="RBXScriptConnection",Disconnect=function() disconnected += 1 end}
local ignored = {kind="Other",Disconnect=function() ignoredDisconnected += 1 end}
local UILists = {
    Cleanups = {
        function() table.insert(order,"first") end,
        function() error("controlled cleanup callback failure") end,
        function() table.insert(order,"last") end,
    },
    Conns = {good,ignored},
}
for i = #UILists.Cleanups, 1, -1 do pcall(UILists.Cleanups[i]) end
for i = #UILists.Conns, 1, -1 do
        local connection = UILists.Conns[i]
        if typeof(connection) == "RBXScriptConnection" then pcall(function() connection:Disconnect() end) end
    end
UILists.Conns, UILists.Cleanups = {}, {}
assert(table.concat(order,",")=="last,first","production cleanup loop order/continuation changed")
assert(disconnected==1 and ignoredDisconnected==0,"connection disconnect filtering changed")
assert(#UILists.Cleanups==0 and #UILists.Conns==0,"cleanup registries were not cleared")
print("PASS current-source cleanup order, error isolation, and registry clearing")
for i = #UILists.Cleanups, 1, -1 do pcall(UILists.Cleanups[i]) end
for i = #UILists.Conns, 1, -1 do
        local connection = UILists.Conns[i]
        if typeof(connection) == "RBXScriptConnection" then pcall(function() connection:Disconnect() end) end
    end
assert(table.concat(order,",")=="last,first" and disconnected==1,"empty repeated cleanup changed state")
print("PASS repeated cleanup is an empty no-op")