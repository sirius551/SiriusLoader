local Config={Language=nil}
local Lang={}
local function SetupLang(lang)
    Config.Language = lang
    if lang == "en" then
        Lang = {
            hubName       = "SiriusLoader",
            by            = "by",
            loading       = "Loading...",
            search        = "🔍 Search all tabs...",
            fpsLabel      = "FPS: %d | Ping: %s | Players: %d",
            speed         = "Speed: %d / %d",
            status        = "Status: waiting",
            statusOk      = "Status: done (%s)",
            statusSynErr  = "Status: syntax error",
            statusRunErr  = "Status: runtime error",
            saved         = "Saved",
            notFound      = "Not found",
            hidden        = "Menu hidden",
            hiddenHint    = "Press %s or ☰ to open",
            unloaded      = "Hub unloaded",
            killSound     = "Kill Sound",
            deathSound    = "Death Sound",
            skySec        = "Sky",
            customSkyId   = "Custom Sky Asset ID",
            applySky      = "Apply Sky",
            resetSky      = "Reset Sky",
            soundOn       = "ON",
            soundOff      = "OFF",
            langPromptT   = "Language",
            langPromptB1  = "Russian",
            langPromptB2  = "English",
        }
    else
        Lang = {
            hubName       = "SiriusLoader",
            by            = "by",
            loading       = "Загрузка...",
            search        = "🔍 Поиск по всем вкладкам...",
            fpsLabel      = "FPS: %d | Ping: %s | Игроков: %d",
            speed         = "Скорость: %d / %d",
            status        = "Статус: ожидание",
            statusOk      = "Статус: выполнено (%s)",
            statusSynErr  = "Статус: ошибка синтаксиса",
            statusRunErr  = "Статус: ошибка выполнения",
            saved         = "Сохранено",
            notFound      = "Не найдено",
            hidden        = "Меню скрыто",
            hiddenHint    = "Нажми %s или ☰, чтобы открыть",
            unloaded      = "Хаб выгружен",
            killSound     = "Kill Sound",
            deathSound    = "Death Sound",
            skySec        = "Небо",
            customSkyId   = "Asset ID своего неба",
            applySky      = "Применить небо",
            resetSky      = "Сбросить небо",
            soundOn       = "ВКЛ",
            soundOff      = "ВЫКЛ",
            langPromptT   = "Language",
            langPromptB1  = "Russian",
            langPromptB2  = "English",
        }
    end
end

-- Читаем сохранённый язык или показываем выбор
SetupLang("en")
assert(Config.Language=="en" and Lang.loading=="Loading..." and Lang.soundOn=="ON" and Lang.langPromptB1=="Russian" and Lang.langPromptB2=="English","English language state was not applied")
print("PASS SetupLang applies English labels and language state")
SetupLang("ru")
assert(Config.Language=="ru" and Lang.loading=="Загрузка..." and Lang.soundOn=="ВКЛ","Russian language state was not applied")
print("PASS SetupLang applies Russian labels and language state")
SetupLang("en")
assert(Config.Language=="en" and Lang.loading=="Loading..." and Lang.soundOn=="ON","repeated language switch did not restore English")
print("PASS repeated language switch is stable")