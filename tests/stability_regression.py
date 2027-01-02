"""Run deterministic mocks against extracted production Lua functions."""
import ctypes
import pathlib
import shutil
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parents[1]
source = (root / "SiriusLoader.lua").read_text(encoding="utf-8")
bootstrap = (root / "bootstrap" / "SiriusLoader.lua").read_text(encoding="utf-8")

def extract(start, end):
    first = source.index(start)
    return source[first:source.index(end, first)]

def run(code):
    executable = shutil.which("lua5.4") or shutil.which("lua54") or shutil.which("lua")
    if executable:
        subprocess.run([executable, "-"], input=code, text=True, encoding="utf-8", check=True)
        return
    lib = ctypes.CDLL("liblua5.4.so.0")
    lib.luaL_newstate.restype = ctypes.c_void_p
    lib.luaL_openlibs.argtypes = [ctypes.c_void_p]
    lib.luaL_loadstring.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
    lib.lua_pcallk.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int64, ctypes.c_void_p]
    lib.lua_tolstring.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p]
    lib.lua_tolstring.restype = ctypes.c_char_p
    lib.lua_close.argtypes = [ctypes.c_void_p]
    state = lib.luaL_newstate()
    try:
        lib.luaL_openlibs(state)
        if lib.luaL_loadstring(state, code.encode("utf-8")) or lib.lua_pcallk(state, 0, -1, 0, 0, None):
            raise RuntimeError(lib.lua_tolstring(state, -1, None).decode())
    finally:
        lib.lua_close(state)

stability = "\nlocal function eq(a,b,msg) assert(a==b,msg..\": \"..tostring(a)..\" != \"..tostring(b)) end\ntable.clear=function(t) for k in pairs(t) do t[k]=nil end end\nlocal warnings={}\nwarn=function(s) warnings[#warnings+1]=s end\nlocal fs={}\nlocal verificationFail=false\nreadfile=function(p) if not fs[p] then error(\"missing\") end return fs[p] end\nwritefile=function(p,v) fs[p]=verificationFail and p==\"config\" and \"broken\" or v end\nHttpService={\n JSONEncode=function(_,data) if type(data)~=\"table\" then error(\"bad\") end;return \"ok:\"..tostring(data.value) end,\n JSONDecode=function(_,raw) local x=raw:match(\"^ok:(.*)$\");if not x then error(\"bad JSON\") end;return {value=x} end\n}\nlocal ExecutorEnv={}\nlocal taskQueue={}\ntask={spawn=function(fn) taskQueue[#taskQueue+1]=coroutine.create(fn) end, wait=function() end,cancel=function(thread) coroutine.close(thread) end}\nlocal function drain() while #taskQueue>0 do local t=table.remove(taskQueue,1);if coroutine.status(t)~=\"dead\" then local ok,e=coroutine.resume(t);assert(ok,e);if coroutine.status(t)~=\"dead\" then taskQueue[#taskQueue+1]=t end end end end\n@@CONFIG@@\n@@LIFECYCLE@@\n\neq(ConfigStorage.Write(\"config\",{value=\"one\"},true),true,\"first save\")\neq(ConfigStorage.Write(\"config\",{value=\"two\"},true),true,\"second save\")\neq(fs[\"config.bak\"],\"ok:one\",\"backup\")\nfs.config=\"corrupted\"\nlocal recovered,_,backup=ConfigStorage.Read(\"config\",true)\neq(recovered.value,\"one\",\"recovery\");eq(backup,true,\"backup flag\")\neq(ConfigStorage.Write(\"config\",{value=\"three\"},true),true,\"repair\")\neq(fs[\"config.bak\"],\"ok:one\",\"valid backup preserved\")\nverificationFail=true;eq(ConfigStorage.Write(\"config\",{value=\"four\"},true),false,\"verification failure\");verificationFail=false\neq(ConfigStorage.Read(\"config\",true).value,\"three\",\"failed write recovery\")\nlocal disconnected=0;local cleaned={}\nlocal function conn() return {Disconnect=function() disconnected=disconnected+1 end} end\nAdd(conn());OnUnload(function() cleaned[#cleaned+1]=\"first\" end);OnUnload(function() error(\"cleanup fail\") end);OnUnload(function() cleaned[#cleaned+1]=\"last\" end)\nlocal state=false\nlocal obj={}\nlocal text=\"test\"\nlocal events={}\nlocal function callback(v) events[#events+1]=v; if v then coroutine.yield() end end\nlocal function render() end\n@@TOGGLE@@\n\nobj:Set(true);obj:Set(false);obj:Set(true);drain();eq(#events,1,\"coalesced\");eq(events[1],true,\"latest\")\nobj:Set(false);drain();eq(events[2],false,\"disable\")\nobj:Set(true);local t=table.remove(taskQueue,1);assert(coroutine.resume(t));eq(events[3],true,\"running enable\")\ntaskQueue[#taskQueue+1]=t\nobj:Set(false);drain();eq(events[4],false,\"serialized disable\")\nlocal HeldBinds={x=true}\nlocal suppressSnapshotNotifications=false\nlocal calls={}\nlocal function widget(kind,key) return {Kind=kind,Set=function(_,v) calls[#calls+1]=key end} end\nlocal WidgetRegistry={a=widget(\"toggle\",\"enable\"),b=widget(\"slider\",\"parameter\"),c=widget(\"toggle\",\"disable\"),d=widget(\"toggle\",\"invalid\")}\nlocal BindToggleObjects={}\nlocal Config={BindModes={}}\n@@SNAPSHOT@@\n\neq(ApplySnapshot({a=true,b=5,c=false,d=\"bad\"},false),true,\"snapshot\");eq(table.concat(calls,\",\"),\"disable,parameter,enable\",\"snapshot order\")\nobj:Set(true);Unloading=true;obj:StopForUnload();drain();eq(events[#events],false,\"unload pending\")\nUILists.Release();UILists.Release();eq(disconnected,1,\"connection cleaned once\");eq(table.concat(cleaned,\",\"),\"last,first\",\"LIFO and failure isolation\")\nAdd(conn());eq(disconnected,2,\"late connection disconnected\")\nOnUnload(function() cleaned[#cleaned+1]=\"late\" end);eq(cleaned[3],\"late\",\"late cleanup\")\neq(ApplySnapshot({},false),false,\"closed snapshot\")\nprint(\"PASS: config backup/recovery/write check, toggle serialization, snapshot ordering, idempotent unloading\")\n\n"
sections = {
    "@@CONFIG@@": extract("local ConfigStorage = {}", "pcall(function()\n    local data, _, recovered"),
    "@@LIFECYCLE@@": extract("local Unloading = false", "-- CurrentCamera"),
    "@@TOGGLE@@": extract("        local pending, running, attempted", "        local tHovered"),
    "@@SNAPSHOT@@": extract("local function ApplySnapshot", "local function SaveProfile(name)"),
}
for marker, code in sections.items():
    stability = stability.replace(marker, code)
run(stability)
run("\nlocal warnings={}\nwarn=function(s) warnings[#warnings+1]=s end\nlocal env={}\ngetgenv=function() return env end\nlocal attempts,runs,cleanup=0,0,0\nlocal mode=\"fallback\"\nlocal good=string.rep(\" \",1005)..\"SiriusLoaderHub HubUnload\"\ngame={HttpGet=function(_,url) attempts=attempts+1\n if mode==\"fallback\" and attempts<3 then error(\"offline\") end\n if mode==\"invalid\" then return \"<html>\" end\n return good\nend}\nloadstring=function(s)\n return function()\n  runs=runs+1\n  if mode==\"runtime\" then env.HubUnload=function() cleanup=cleanup+1 end;error(\"startup\") end\n end\nend\nlocal function start()\n@@LOADER@@\n\nend\nassert(start()==true and attempts==3 and runs==1 and env.SiriusBootstrapBusy==nil,\"fallback\")\nattempts=0;mode=\"runtime\";assert(start()==false and attempts==1 and runs==2 and cleanup==1 and env.SiriusBootstrapBusy==nil,\"no runtime retry\")\nattempts=0;mode=\"invalid\";assert(start()==false and attempts==3 and runs==2,\"bad responses\")\nenv.SiriusBootstrapBusy={};attempts=0;assert(start()==nil and attempts==0,\"concurrent guard\")\nprint(\"PASS: GitHub/CDN fallback, bad response rejection, runtime cleanup, single launch\")\n\n".replace("@@LOADER@@", bootstrap))
