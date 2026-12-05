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
local menuAnimationNames = {
    book = "Раскрытие",
    zoom = "Масштаб",
    slide = "Сдвиг",
    fade = "Плавное появление",
    none = "Без анимации",
}
UI_TABS.Settings:Section("Режим анимаций")
local animationProfileControl = UI_TABS.Settings:SegmentedControl("Профиль анимаций", {
    {id = "smooth", label = VisualText("Плавный · Smooth", "Smooth")},
    {id = "snappy", label = VisualText("Чёткий · Snappy", "Snappy")},
    {id = "minimal", label = VisualText("Минимальный · Minimal", "Minimal")},
}, Config.MenuAnimationMode, function(value)
    Config.MenuAnimationMode = value
    SaveConfig()
    Notify("Режим анимаций", value == "smooth" and "Плавный" or (value == "snappy" and "Чёткий" or "Минимальный"), 2, true)
end)
UI_TABS.Settings:Label(VisualText(
    "Smooth — плавные переходы. Snappy — быстрые и отзывчивые. Minimal — короткое появление без эффектов раскрытия.",
    "Smooth — fluid transitions. Snappy — fast and responsive. Minimal — short fade with reduced motion."
))
local menuAnimationOrder = {"book", "zoom", "slide", "fade", "none"}
local menuAnimationControl
local function updateMenuAnimationButton()
    if menuAnimationControl then
        menuAnimationControl:Set(Config.MenuAnimation, true)
    end
end
menuAnimationControl = UI_TABS.Settings:SegmentedControl("Анимация меню", {
    {id = "book", label = VisualText("Раскрытие", "Unfold")},
    {id = "zoom", label = VisualText("Масштаб", "Zoom")},
    {id = "slide", label = VisualText("Сдвиг", "Slide")},
    {id = "fade", label = VisualText("Плавное появление", "Fade")},
    {id = "none", label = VisualText("Без анимации", "None")},
}, Config.MenuAnimation, function(value)
    Config.MenuAnimation = value
    SaveConfig()
    Notify("Анимация меню", menuAnimationNames[Config.MenuAnimation], 2, true)
end)
UI_TABS.Settings:Label("Стиль появления и скрытия меню.")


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