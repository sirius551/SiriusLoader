local disconnected = 0
local ignoredDisconnected = 0
local function typeof(value) return value.kind or "table" end
local CleanupChildScripts = function() end
local good = {kind = "RBXScriptConnection", Disconnect = function() disconnected += 1 end}
local ignored = {kind = "Other", Disconnect = function() ignoredDisconnected += 1 end}
local order = {}
local UILists = {
    Cleanups = {
        function() table.insert(order, "first") end,
        function() error("isolated cleanup failure") end,
        function() table.insert(order, "last") end,
    },
    Conns = {good, ignored},
}for i = #UILists.Cleanups, 1, -1 do pcall(UILists.Cleanups[i]) end
    CleanupChildScripts()
    for i = #UILists.Conns, 1, -1 do
        local connection = UILists.Conns[i]
        if typeof(connection) == "RBXScriptConnection" then pcall(function() connection:Disconnect() end) end
    end
    UILists.Conns, UILists.Cleanups = {}, {}

assert(table.concat(order, ",") == "last,first", "cleanups did not run in reverse or continue after an error")
assert(disconnected == 1, "registered connection was not disconnected")
assert(ignoredDisconnected == 0, "non-RBX connection should be ignored")
assert(#UILists.Cleanups == 0 and #UILists.Conns == 0, "cleanup registries were not released")
print("PASS unload cleanup order, failure isolation, disconnect, and registry release")