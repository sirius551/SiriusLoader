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
local profileNameBox = UI_TABS.Configs:Input("Имя профиля", "Мой конфиг", function() end)
    local RebuildProfileList

    UI_TABS.Configs:Button("💾 Сохранить", function()
        local nm = (profileNameBox and profileNameBox.Text or ""):match("^%s*(.-)%s*$")
        if nm == "" then Notify("Конфиги", "Введи имя профиля", 2) return end
        if SaveProfile(nm) and RebuildProfileList then RebuildProfileList() end
    end, true)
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
RebuildProfileList = function()
        UI_TABS.Configs:SetSection("Загрузить / Удалить")
        -- Удаляем старые кнопки и их записи из поискового индекса.
        local removedFrames = {}
        for _, obj in ipairs(profileListItems) do
            pcall(function()
                local frame = typeof(obj) == "Instance" and obj or (type(obj) == "table" and obj.Frame)
                if frame then
                    removedFrames[frame] = true
                    frame:Destroy()
                end
            end)
        end
        for i = #UI_TABS.Configs.Items, 1, -1 do
            if removedFrames[UI_TABS.Configs.Items[i].Frame] then
                table.remove(UI_TABS.Configs.Items, i)
            end
        end
        table.clear(profileListItems)
        RefreshActiveLabel()

        if #ProfileList == 0 then
            local lbl = UI_TABS.Configs:Label("  (нет сохранённых профилей)")
            table.insert(profileListItems, lbl)
            return
        end

        for _, p in ipairs(ProfileList) do
            local pName = p.name
            -- Кнопка загрузить
            local btnLoad = UI_TABS.Configs:Button(
                (ActiveProfile == pName and "✅ " or "   ") .. pName,
                function()
                    LoadProfile(pName)
                    RebuildProfileList()
                end, true)
            table.insert(profileListItems, btnLoad)

            -- Кнопка удалить
            local btnDel = UI_TABS.Configs:Button("🗑 Удалить «" .. pName .. "»", function()
                DeleteProfile(pName)
                RebuildProfileList()
            end, true)
            table.insert(profileListItems, btnDel)
        end
    end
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