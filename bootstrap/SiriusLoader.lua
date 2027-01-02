-- SiriusLoader bootstrap (the existing root entry point stays compatible).
local env = _G
if type(getgenv) == "function" then
    local ok, result = pcall(getgenv)
    if ok and type(result) == "table" then env = result end
end
if env.SiriusBootstrapBusy then
    warn("[SiriusLoader] Загрузка уже выполняется.")
    return
end
if type(loadstring) ~= "function" then
    warn("[SiriusLoader] Среда не поддерживает загрузку Lua.")
    return
end
local token = {}
env.SiriusBootstrapBusy = token
local previousUnload = env.HubUnload
local function start()
    local sources = {
        "https://raw.githubusercontent.com/sirius551/SiriusLoader/main/SiriusLoader.lua",
        "https://github.com/sirius551/SiriusLoader/raw/refs/heads/main/SiriusLoader.lua",
        "https://cdn.jsdelivr.net/gh/sirius551/SiriusLoader@main/SiriusLoader.lua",
    }
    for _, url in ipairs(sources) do
        local ok, source = pcall(function() return game:HttpGet(url) end)
        -- Reject HTML, empty replies, and unrelated files before compiling.
        if ok and type(source) == "string" and #source > 1000
            and source:find("SiriusLoaderHub", 1, true)
            and source:find("HubUnload", 1, true) then
            local compiled, chunk = pcall(loadstring, source)
            if compiled and type(chunk) == "function" then
                -- A runtime failure may have partially initialized the application.
                -- Never try another mirror after execution has started.
                local ran, err = pcall(chunk)
                if not ran then
                    local unload = env.HubUnload
                    if type(unload) == "function" and unload ~= previousUnload then pcall(unload) end
                    warn("[SiriusLoader] Не удалось запустить приложение: " .. tostring(err))
                    return false
                end
                return true
            end
        end
    end
    warn("[SiriusLoader] Не удалось получить рабочий файл с GitHub или jsDelivr.")
    return false
end
local ok, result = pcall(start)
if env.SiriusBootstrapBusy == token then env.SiriusBootstrapBusy = nil end
if not ok then warn("[SiriusLoader] Ошибка загрузки: " .. tostring(result)) return false end
return result
