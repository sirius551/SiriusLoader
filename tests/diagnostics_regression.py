import ctypes
import pathlib
import re
import shutil
import subprocess

source = (pathlib.Path(__file__).resolve().parents[1] / "SiriusLoader.lua").read_text(encoding="utf-8")

def extract(start, end):
    i = source.index(start)
    return source[i:source.index(end, i)]

def luau_subset(code):
    return re.sub(r"(\w+(?:\.\w+)*) ([+%])= ([^\n]+?)(?=\n| elseif| end| updateClock| updateCoords)", r"\1 = \1 \2 \3", code)

def run(code):
    executable = shutil.which("lua5.4") or shutil.which("lua54") or shutil.which("lua")
    if executable:
        subprocess.run([executable,"-"],input=code,text=True,encoding="utf-8",check=True)
        return
    lib=ctypes.CDLL("liblua5.4.so.0")
    lib.luaL_newstate.restype=ctypes.c_void_p
    lib.luaL_openlibs.argtypes=[ctypes.c_void_p]
    lib.luaL_loadstring.argtypes=[ctypes.c_void_p,ctypes.c_char_p]
    lib.lua_pcallk.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int,ctypes.c_int,ctypes.c_int64,ctypes.c_void_p]
    lib.lua_tolstring.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_void_p]
    lib.lua_tolstring.restype=ctypes.c_char_p
    lib.lua_close.argtypes=[ctypes.c_void_p]
    state=lib.luaL_newstate()
    try:
        lib.luaL_openlibs(state)
        if lib.luaL_loadstring(state,code.encode("utf-8")) or lib.lua_pcallk(state,0,-1,0,0,None):
            raise RuntimeError(lib.lua_tolstring(state,-1,None).decode())
    finally:
        lib.lua_close(state)

mock = "\ntable.clear=function(t) for k in pairs(t) do t[k]=nil end end\nlocal function eq(a,b,msg) assert(a==b,msg..\": \"..tostring(a)..\" ~= \"..tostring(b)) end\nlocal ConfigStorage={}\nlocal now=100\nos.clock=function() return now end\n@@CORE@@\nlocal d=ConfigStorage.Diagnostics\nd.Capacity=4\nd.Record(\"WARN\",\"Config\",\"first\")\nd.Record(\"WARN\",\"Config\",\"first\")\neq(d.Count,1,\"coalescing\");eq(d.Totals.WARN,2,\"event count\");eq(d.List()[1].Repeats,2,\"repeat count\")\nfor i=1,5 do now=now+3;d.Record(\"INFO\",\"Runtime\",\"event \"..i) end\neq(d.Count,4,\"fixed capacity\");eq(d.Dropped,2,\"eviction\");eq(d.List()[1].Detail,\"event 2\",\"chronological\");eq(d.List(nil,1,true)[1].Detail,\"event 5\",\"newest\")\nd.Clear();eq(d.Count,0,\"clear\");eq(d.Totals.INFO,0,\"reset counts\")\nd.Record(\"ERROR\",\"Slider\",\"[string]:12: attempt to index nil token=secret https://secret.test/x\",\"Settings/Sample\")\neq(d.List()[1].Summary,\"nil value\",\"classification\");eq(d.List()[1].Line,12,\"line parsed\")\nassert(not d.Format(d.List()[1],false):find(\"secret\",1,true),\"raw details excluded\")\nassert(not d.List()[1].Detail:find(\"secret\",1,true),\"common credentials masked locally\")\nfor i=1,2 do d.Record(\"INFO\",\"Runtime\",\"message \"..i) end\neq(#d.List({ERROR=true},1,true),1,\"filter finds older error\")\nlocal function widget(kind,value,status) return {Kind=kind,DiagnosticStatus=status,Get=function() return value end} end\nlocal WidgetRegistry={\n [\"B/Enabled\"]=widget(\"toggle\",true,\"ready\"),\n [\"A/Pending\"]=widget(\"toggle\",true,\"pending\"),\n [\"C/Failed\"]=widget(\"toggle\",false,\"error\"),\n Slider=widget(\"slider\",true),\n}\nlocal ChildScripts={{Stopped=false},{Stopped=true}}\nlocal active,failed,widgets,children=d.Active(WidgetRegistry,ChildScripts)\neq(#active,2,\"only toggles\");eq(active[1].Name,\"A/Pending\",\"stable order\");eq(active[2].Status,\"ready\",\"status\")\neq(#failed,1,\"failed disable\");eq(widgets,4,\"widget count\");eq(children,1,\"live children\")\nd.Capacity=200;d.Clear()\nlocal connections={}\nlocal function signal()\n local o={listeners={}}\n function o:Connect(fn) local c={Connected=true,fn=fn};self.listeners[#self.listeners+1]=c;function c:Disconnect() self.Connected=false end;return c end\n function o:Fire(...) for _,c in ipairs(self.listeners) do if c.Connected then c.fn(...) end end end\n return o\nend\nlocal function Add(c) connections[#connections+1]=c;return c end\nlocal gameLog=signal()\nlocal game={GetService=function() return {MessageOut=gameLog} end}\n@@CAPTURE@@\ngameLog:Fire(\"foreign user chat\",\"Warning\")\neq(d.Count,0,\"foreign log ignored\")\ngameLog:Fire(\"[SiriusLoader ESP] own warning\",\"Warning\")\neq(d.Count,1,\"own log captured\")\nd.Fail(\"Toggle\",\"Settings/Sample\",\"[string]:23: attempt to index nil private-user-data\")\nlocal MainFrame={Visible=false,changed=signal()}\nfunction MainFrame:GetPropertyChangedSignal() return self.changed end\nlocal minimized,Unloading=false,false\nlocal tab={Page={Visible=false,changed=signal()},buttons={},boxes={},labels={}}\nfunction tab.Page:GetPropertyChangedSignal() return self.changed end\nfunction tab:Section() end\nfunction tab:Label(text) local w={Text=text};self.labels[#self.labels+1]=w;return w end\nfunction tab:CodeBox(placeholder,height,registerName) local w={Text=\"\",TextEditable=true};self.boxes[#self.boxes+1]=w;return w end\nfunction tab:ProgressBar() return {Set=function()end} end\nfunction tab:Button(text,fn) self.buttons[text]=fn end\nfunction tab:MultiDropdown(_,_,_,fn) self.filter=fn end\nlocal UI_TABS={Diagnostics=tab}\nlocal UILists={Conns=connections,Metrics={fps=270,listeners={}}}\nlocal queries=0\nlocal Stats={GetTotalMemoryUsageMb=function() queries=queries+1;return 512 end}\nlocal function VisualText(ru,en) return en end\nlocal notices={}\nlocal function Notify(_,text) notices[#notices+1]=text end\nlocal copied,files=nil,{}\nlocal setclipboard=function(text) copied=text end\nlocal writefile=function(path,text) files[path]=text end\nlocal readfile=function(path) return files[path] end\nlocal ExecutorEnv={}\n@@MODULE@@\neq(queries,0,\"hidden tab does not scan\")\neq(#UILists.Metrics.listeners,1,\"shared sampler\")\nUILists.Metrics.listeners[1]();eq(queries,0,\"hidden sampler idle\")\nMainFrame.Visible=true;tab.Page.Visible=true;tab.Page.changed:Fire()\neq(queries,1,\"visible opens snapshot\");assert(tab.boxes[1].Text:find(\"B/Enabled\",1,true))\nassert(tab.boxes[2].Text:find(\"private-user-data\",1,true))\neq(tab.boxes[1].TextEditable,false,\"readonly\")\ntab.filter({\"ERROR\"});assert(not tab.boxes[2].Text:find(\"own warning\",1,true))\ntab.buttons[\"Copy report\"]();assert(copied:find(\"270\",1,true) and copied:find(\"B/Enabled\",1,true))\nassert(not copied:find(\"private-user-data\",1,true),\"sanitized export\")\nassert(not copied:find(\"own warning\",1,true),\"no raw logs\")\ntab.buttons[\"Save report (.txt)\"]();local path,payload=next(files);assert(path:find(\"%.txt$\") and payload==copied)\ntab.buttons[\"Clear log\"]();eq(d.Count,0,\"clear button\")\nMainFrame.Visible=false;local q=queries;now=now+10;d.Record(\"ERROR\",\"Test\",\"hidden failure\");UILists.Metrics.listeners[1]();eq(queries,q,\"hidden updates skipped\")\nMainFrame.Visible=true;MainFrame.changed:Fire();assert(tab.boxes[2].Text:find(\"hidden failure\",1,true),\"refresh on reopening\")\nd.Closed=true;local before=d.Count;d.Record(\"ERROR\",\"Test\",\"late\");eq(d.Count,before,\"unloaded recorder ignores late events\")\nprint(\"PASS: bounded journal, coalescing, filtering, private export, live states, hidden tab idle, clipboard/file export\")\n"
sections = {
 "@@CORE@@": extract("ConfigStorage.Diagnostics = {Capacity", "function ConfigStorage.Read"),
 "@@CAPTURE@@": extract("-- Capture legacy Sirius messages only", "function UILists.Disconnect()"),
 "@@MODULE@@": extract("-- ==================== DIAGNOSTICS MODULE", "-- ==================== SETTINGS MODULE"),
}
for marker, section in sections.items():
    mock = mock.replace(marker, luau_subset(section))
run(mock)
