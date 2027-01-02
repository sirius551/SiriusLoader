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


code = r"""
math.clamp=function(x,a,b) return math.max(a,math.min(x,b)) end
table.clear=function(t) for k in pairs(t) do t[k]=nil end end
local UILists, WidgetRegistry = {}, {}
local Config={HiddenTabs={}}
local isMobile, Unloading = true, false
local MainFrame, SearchBox = {}, {}
local function signal() return {Connect=function(_,fn) return {Disconnect=function()end} end} end
function MainFrame:GetPropertyChangedSignal() return signal() end
function SearchBox:GetPropertyChangedSignal() return signal() end
local function Add(x) return x end
local cleanup
local function OnUnload(fn) cleanup=fn end
local function LocalizeText(x) return x end
local function VisualText(ru,en) return en end
local last
local GlobalSearchUI={Navigate=function(v) last=v end}
@@BRAND@@
@@UX@@
local ux=UILists.FeatureUX
assert(BrandText("SiriusLoader | author")=="SiriusX | author")
assert(BrandText("SL")=="SX")
assert(BrandText("SiriusLoader.lua")=="SiriusLoader.lua")
assert(BrandText("SiriusLoader/config.json")=="SiriusLoader/config.json")
assert(BrandText("SiriusLoader_config")=="SiriusLoader_config")
for i=1,10 do
    local k="Test/"..i
    ux.Attach(k,{tabName="Test",item={Name=k,Frame={}},tab={Page={}}},"button")
    ux.Remember(k)
end
assert(#ux.Recent==8 and ux.Recent[1]=="Test/10")
ux.Remember("Test/5")
assert(ux.Recent[1]=="Test/5" and #ux.Recent==8)
ux.Remember("Test/5")
assert(#ux.Recent==8 and ux.Recent[2]=="Test/10")
assert(ux.Open("Test/5") and last==ux.Items["Test/5"])
Config.HiddenTabs.Test=true
assert(not ux.Open("Test/5"))
local a,b="Visuals/Celestial · Sirius","Visuals/Soft Shader · Sirius"
local enabled=true
WidgetRegistry[a]={Get=function() return true end}
WidgetRegistry[b]={Get=function() return enabled end}
ux.Badges[a]={}; ux.Badges[b]={}
ux.RefreshConflicts()
assert(ux.Badges[a].Visible and ux.Badges[b].Visible)
enabled=false; ux.RefreshConflicts()
assert(not ux.Badges[a].Visible and not ux.Badges[b].Visible)
local big=ux.ComputeDesktopFit(1920,1080,920,610,1)
assert(big.width==920 and big.height==610 and big.scale==1)
local small=ux.ComputeDesktopFit(320,240,920,610,1)
assert(small.width*small.scale<=304 and small.height*small.scale<=168)
local restored=ux.ComputeDesktopFit(1920,1080,920,610,1)
assert(restored.width==920 and restored.height==610 and restored.scale==1)
cleanup()
assert(#ux.Recent==0 and next(ux.Items)==nil and next(ux.Badges)==nil)
print("PASS: branding preserves file paths; bounded recent history; navigation; conflict badges; viewport fit; cleanup")
"""
code=code.replace("@@BRAND@@", extract("local function BrandText(value)", "local function LocalizeText(value)"))
code=code.replace("@@UX@@",luau_subset(extract("UILists.FeatureUX = {Items", "local function CreateTab(name, icon)")))
run(code)
