param([string]$LuauPath = "..\luau-tools\luau.exe")
$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $false
$testDir = $PSScriptRoot
$repoRoot = (Resolve-Path (Join-Path $testDir "..\..")).Path
$source = [System.IO.File]::ReadAllText((Join-Path $repoRoot "SiriusLoader.lua"), [System.Text.Encoding]::UTF8)
$resultsDir = Join-Path $testDir "results"
New-Item -ItemType Directory -Force $resultsDir | Out-Null
$encoding = [System.Text.UTF8Encoding]::new($false)
$newline = [Environment]::NewLine
trap {
    $failure = ($_ | Out-String).Trim()
    [System.IO.File]::WriteAllText((Join-Path $resultsDir "latest.txt"), "FAIL runner setup/source check" + [Environment]::NewLine + $failure, $encoding)
    exit 1
}

function Get-SourceBlock([string]$Text, [string]$Start, [string]$End) {
    $startAt = $Text.IndexOf($Start, [System.StringComparison]::Ordinal)
    if ($startAt -lt 0) { throw "Source marker not found: $Start" }
    $endAt = $Text.IndexOf($End, $startAt + $Start.Length, [System.StringComparison]::Ordinal)
    if ($endAt -lt 0) { throw "End marker not found: $End" }
    return $Text.Substring($startAt, $endAt - $startAt).TrimEnd()
}

if (-not $source.Contains("WallHopRotationSmoothness = 0.5,")) { throw "WallHop default setting fixture is stale" }
$impulseSource = Get-SourceBlock $source "local function applyWallHopImpulse(" "local function getWallHopRotationDuration("
$durationSource = Get-SourceBlock $source "local function getWallHopRotationDuration(" "local function applyWallHopRotation("
$rotationSource = Get-SourceBlock $source "local function stopWallHopRotation()" "local function setWallHopEnabled(enabled)"
$handlerSource = Get-SourceBlock $source "local function setWallHopEnabled(enabled)" 'UI_TABS.Movement:Toggle("WallHop'
$configSource = Get-SourceBlock $source "Config.WallHopRotationSmoothness = math.clamp" "Config.Notifications ="
$saveSource = Get-SourceBlock $source "local function SaveConfig()" "if Config.__SiriusPersistMigration"
$sliderSource = (Get-SourceBlock $source 'local wallHopRotationSmoothnessSlider = UI_TABS.Movement:Slider("WallHop Rotation Smoothness"' "wallHopRotationSmoothnessSlider.OnRelease = SaveConfig") + $newline + "wallHopRotationSmoothnessSlider.OnRelease = SaveConfig"
$loadStart = $source.IndexOf("local CONFIG_FILE =")
$loadBegin = $source.IndexOf("pcall(function()", $loadStart)
$loadNormalize = $source.IndexOf('if type(Config.Accent) ~= "table"', $loadBegin)
$loadEnd = $source.LastIndexOf("end)", $loadNormalize, [System.StringComparison]::Ordinal)
if ($loadStart -lt 0 -or $loadBegin -lt 0 -or $loadNormalize -lt 0 -or $loadEnd -lt $loadBegin) { throw "Unable to locate current startup config loading block" }
$loadSource = $source.Substring($loadBegin, $loadEnd + 4 - $loadBegin)

$motionTest = @"
local Vector3
local vectorMeta={}
vectorMeta.__index=function(self,key)
 if key=="Magnitude" then return math.sqrt(self.X*self.X+self.Y*self.Y+self.Z*self.Z) end
 if key=="Unit" then local m=self.Magnitude if m==0 then return Vector3.new(0,0,0) end return self/m end
 return rawget(vectorMeta,key)
end
vectorMeta.__add=function(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
vectorMeta.__sub=function(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
vectorMeta.__unm=function(a) return Vector3.new(-a.X,-a.Y,-a.Z) end
vectorMeta.__div=function(a,b) return Vector3.new(a.X/b,a.Y/b,a.Z/b) end
vectorMeta.__mul=function(a,b) if type(a)=="number" then return Vector3.new(a*b.X,a*b.Y,a*b.Z) end return Vector3.new(a.X*b,a.Y*b,a.Z*b) end
Vector3={new=function(x,y,z) return setmetatable({X=x,Y=y,Z=z},vectorMeta) end}
function vectorMeta:Dot(other) return self.X*other.X+self.Y*other.Y+self.Z*other.Z end
local frameMeta={}
frameMeta.__index=function(self,key)
 if key=="Rotation" then return setmetatable({Yaw=self.Yaw},frameMeta) end
 if key=="LookVector" then return Vector3.new(-math.sin(self.Yaw),0,-math.cos(self.Yaw)) end
 if key=="RightVector" then return Vector3.new(math.cos(self.Yaw),0,-math.sin(self.Yaw)) end
 return rawget(frameMeta,key)
end
frameMeta.__mul=function(a,b) return setmetatable({Position=a.Position or b.Position,Yaw=a.Yaw+b.Yaw},frameMeta) end
function frameMeta:Lerp(other,alpha) return setmetatable({Yaw=self.Yaw+(other.Yaw-self.Yaw)*alpha},frameMeta) end
local CFrame={
 new=function(position) return setmetatable({Position=position,Yaw=0},frameMeta) end,
 lookAt=function(position,target) local delta=target-position return setmetatable({Position=position,Yaw=math.atan2(-delta.X,-delta.Z)},frameMeta) end,
 Angles=function(_,yaw,_) return setmetatable({Yaw=yaw},frameMeta) end,
}
local beat={Connections={}}
function beat:Connect(callback) local c={Connected=true,Callback=callback}; function c:Disconnect() self.Connected=false end; table.insert(self.Connections,c); return c end
function beat:Fire(dt) for _,c in ipairs(self.Connections) do if c.Connected then c.Callback(dt) end end end
local RunService={Heartbeat=beat}
local Config={WallHopRotationSmoothness=0}
local Enum={HumanoidStateType={Jumping="jumping"},Material={Air="air"},RaycastFilterType={Exclude="exclude"}}
local wallHopConnection,wallHopRotationConnection,wallHopRotationHumanoid,wallHopPreviousAutoRotate=nil,nil,nil,nil
local RaycastParams={new=function() return {} end}
local LocalPlayer={Character={}}
local humanoid,root
local GetHum=function() return humanoid end
local GetRoot=function() return root end
local hitAxis,hitSign,hitNormal,hitDistance="z",-1,Vector3.new(0,0,1),2
local workspace={}
function workspace:Raycast(_,direction) local component=hitAxis=="x" and direction.X or direction.Z; if component*hitSign>0 then return {Normal=hitNormal,Distance=hitDistance} end return nil end
local UIS={JumpRequest={Connections={}}}
function UIS.JumpRequest:Connect(callback) local c={Connected=true,Callback=callback}; function c:Disconnect() self.Connected=false end; table.insert(self.Connections,c); return c end
function UIS.JumpRequest:Fire() for _,c in ipairs(self.Connections) do if c.Connected then c.Callback() end end end
"@ + $newline + $rotationSource + $newline + $handlerSource + @"

local function makeCharacter(move,velocity,yaw)
 local events={}
 root={Parent=true,Position=Vector3.new(0,0,0),CFrame=setmetatable({Position=Vector3.new(0,0,0),Yaw=yaw or 0},frameMeta),AssemblyLinearVelocity=velocity}
 humanoid={Parent=true,FloorMaterial=Enum.Material.Air,MoveDirection=move,AutoRotate=true}
 function humanoid:ChangeState(state) table.insert(events,"state:"..state); self.State=state; root.AssemblyLinearVelocity=Vector3.new(0,0,0) end
 return events
end
local wallCases={
 {axis="z",sign=-1,normal=Vector3.new(0,0,1),move=Vector3.new(0,0,-1),velocity=Vector3.new(5,0,-20),tangent=Vector3.new(5,0,0)},
 {axis="x",sign=1,normal=Vector3.new(-1,0,0),move=Vector3.new(1,0,0),velocity=Vector3.new(20,0,7),tangent=Vector3.new(0,0,7)},
 {axis="z",sign=1,normal=Vector3.new(0,0,-1),move=Vector3.new(0,0,1),velocity=Vector3.new(-4,-12,18),tangent=Vector3.new(-4,0,0)},
}
setWallHopEnabled(true)
for _,case in ipairs(wallCases) do
 hitAxis,hitSign,hitNormal,hitDistance=case.axis,case.sign,case.normal,2
 local events=makeCharacter(case.move,case.velocity)
 UIS.JumpRequest:Fire()
 local result=root.AssemblyLinearVelocity
 assert(events[1]=="state:jumping","state transition did not occur before the velocity write")
 assert(result.Y>=55,"wall contact did not produce upward velocity")
 assert(math.abs(result.X-case.tangent.X)<0.001 and math.abs(result.Z-case.tangent.Z)<0.001,"wall-hop velocity was not projected along the wall")
 assert(result:Dot(Vector3.new(case.normal.X,0,case.normal.Z))<=0.001,"wall-hop still pushes away from the wall")
 assert(humanoid.State==Enum.HumanoidStateType.Jumping,"wall contact did not enter Jumping state")
end
print("PASS wall contacts from front/side/opposite directions climb and retain wall-tangent motion")
makeCharacter(Vector3.new(0,0,-1),Vector3.new(0,0,0))
hitAxis,hitSign,hitNormal,hitDistance="z",-1,Vector3.new(0,0,1),3.5
UIS.JumpRequest:Fire()
assert(root.AssemblyLinearVelocity.Y==0,"out-of-range ray contact incorrectly triggered a wall-hop")
setWallHopEnabled(false)
assert(wallHopConnection==nil,"disable did not disconnect the jump signal")
print("PASS out-of-range contact is ignored and disable releases jump connection")

Config.WallHopRotationSmoothness=0
makeCharacter(Vector3.new(0,0,-1),Vector3.new(0,0,0),0)
applyWallHopRotation(humanoid,root,Vector3.new(0,0,1))
local instantYaw=root.CFrame.Yaw
assert(math.abs(instantYaw-math.pi/2)<0.001 and wallHopRotationConnection==nil and humanoid.AutoRotate,"smoothness zero did not turn immediately and stably")
applyWallHopRotation(humanoid,root,Vector3.new(0,0,1))
assert(math.abs(root.CFrame.Yaw-instantYaw)<0.001,"repeated hops accumulated unintended rotation")
print("PASS smoothness zero turns immediately to a fixed left-facing direction")
for _,smoothness in ipairs({0.25,0.5,0.75,1}) do
 stopWallHopRotation()
 Config.WallHopRotationSmoothness=smoothness
 makeCharacter(Vector3.new(0,0,-1),Vector3.new(0,0,0),0)
 local duration=getWallHopRotationDuration(smoothness)
 assert(math.abs(duration-0.4*smoothness)<0.0001,"rotation duration did not scale across 0-1")
 applyWallHopRotation(humanoid,root,Vector3.new(0,0,1))
 assert(wallHopRotationConnection and humanoid.AutoRotate==false and math.abs(root.CFrame.Yaw)<0.001,"smooth rotation did not start gradually")
 root.Position=Vector3.new(0,3,0)
 beat:Fire(0.05)
 local expectedAlpha=math.min(0.05/duration,1)
 assert(math.abs(root.CFrame.Yaw-math.pi/2*expectedAlpha)<0.002 and root.CFrame.Position.Y==3,"rotation interpolation changed position or did not match smoothness")
 local steps=0
 while wallHopRotationConnection and steps<12 do beat:Fire(0.05); steps+=1 end
 assert(math.abs(root.CFrame.Yaw-math.pi/2)<0.002 and wallHopRotationConnection==nil and humanoid.AutoRotate,"rotation did not finish or restore AutoRotate")
end
assert(getWallHopRotationDuration(-2)==0 and getWallHopRotationDuration(2)==0.4,"rotation duration did not clamp endpoints")
local previousDuration=-1
for step=0,20 do
 local duration=getWallHopRotationDuration(step/20)
 assert(duration>=previousDuration and math.abs(duration-0.4*step/20)<0.0001,"rotation smoothness scale is not continuous and monotonic from 0 through 1")
 previousDuration=duration
end
Config.WallHopRotationSmoothness=1
makeCharacter(Vector3.new(0,0,-1),Vector3.new(0,0,0),0)
applyWallHopRotation(humanoid,root,Vector3.new(0,0,1))
beat:Fire(0.05)
stopWallHopRotation()
assert(wallHopRotationConnection==nil and humanoid.AutoRotate,"cancelled rotation did not restore AutoRotate")
setWallHopEnabled(true)
Config.WallHopRotationSmoothness=1
makeCharacter(Vector3.new(0,0,-1),Vector3.new(0,0,0),0)
applyWallHopRotation(humanoid,root,Vector3.new(0,0,1))
local activeRotation=wallHopRotationConnection
setWallHopEnabled(false)
assert(activeRotation and not activeRotation.Connected and humanoid.AutoRotate and wallHopConnection==nil,"disabling WallHop did not cancel rotation and restore AutoRotate")
print("PASS intermediate/max smoothness interpolate gradually, finish on a stable target, and restore AutoRotate on cancel")
"@

$configTest = @"
local CONFIG_FILE="wallhop-test.json"
local Config={WallHopRotationSmoothness=0.72}
local encoded=nil
local savedPayload=nil
local writes=0
local HttpService={
 JSONEncode=function(_,value) encoded=table.clone(value); return "wallhop-payload" end,
 JSONDecode=function(_,payload) assert(payload=="wallhop-payload"); return table.clone(encoded) end,
}
local function writefile(path,payload) assert(path==CONFIG_FILE); savedPayload=payload; writes+=1 end
local function isfile(path) assert(path==CONFIG_FILE); return savedPayload~=nil end
local function readfile(path) assert(path==CONFIG_FILE); return savedPayload end
"@ + $newline + $saveSource + $newline + @"

SaveConfig()
assert(writes==1 and savedPayload=="wallhop-payload" and encoded.WallHopRotationSmoothness==0.72,"SaveConfig did not persist WallHop smoothness")
local Config={WallHopRotationSmoothness=0.5}
local CONFIG_FILE="wallhop-test.json"
"@ + $newline + $loadSource + $newline + $configSource + $newline + @"
assert(Config.WallHopRotationSmoothness==0.72,"startup config load did not restore WallHop smoothness")
Config.WallHopRotationSmoothness=-4
"@ + $newline + $configSource + $newline + @"
assert(Config.WallHopRotationSmoothness==0,"below-range config did not clamp")
Config.WallHopRotationSmoothness=4
"@ + $newline + $configSource + $newline + @"
assert(Config.WallHopRotationSmoothness==1,"above-range config did not clamp")
Config.WallHopRotationSmoothness="invalid"
"@ + $newline + $configSource + $newline + @"
assert(Config.WallHopRotationSmoothness==0.5,"invalid config did not fall back to the default")
local selected
local savedValues={}
local UI_TABS={Movement={Slider=function(_,name,min,max,default,callback,decimals) selected={name=name,min=min,max=max,default=default,callback=callback,decimals=decimals}; return selected end}}
local SaveConfig=function() savedValues[#savedValues+1]=Config.WallHopRotationSmoothness end
"@ + $newline + $sliderSource + $newline + @"

assert(selected.name=="WallHop Rotation Smoothness" and selected.min==0 and selected.max==1 and selected.default==0.5 and selected.decimals==2,"slider range/default does not match its contract")
selected.callback(0.35)
assert(Config.WallHopRotationSmoothness==0.35 and #savedValues==0,"slider callback did not update in-memory setting cleanly")
selected.OnRelease(Config.WallHopRotationSmoothness)
assert(savedValues[1]==0.35,"slider release did not persist the smoothness setting")
selected.callback(1)
selected.OnRelease(Config.WallHopRotationSmoothness)
assert(Config.WallHopRotationSmoothness==1 and savedValues[2]==1,"slider maximum was not persisted")
print("PASS WallHop defaults, bounds, slider updates, and save/load round trip")
"@

[System.IO.File]::WriteAllText((Join-Path $resultsDir "wallhop-motion-source.luau"),$motionTest,$encoding)
[System.IO.File]::WriteAllText((Join-Path $resultsDir "wallhop-config-source.luau"),$configTest,$encoding)
$tests=@("wallhop-motion-source.luau","wallhop-config-source.luau")
$luauExecutable=(Resolve-Path $LuauPath).Path
$lines=[System.Collections.Generic.List[string]]::new()
$lines.Add("SiriusLoader isolated WallHop tests")
$lines.Add("Source: current SiriusLoader.lua")
$lines.Add("Luau: $LuauPath")
$lines.Add("Tests: source-linked impulse/rotation and config/persistence")
$failed=0
Push-Location $resultsDir
try {
    foreach($test in $tests) {
        $output=(& $luauExecutable $test 2>&1 | Out-String).Trim()
        $exit=$LASTEXITCODE
        if($exit -ne 0) { $failed++; $lines.Add("FAIL $test"); $lines.Add($output) }
        else { $lines.Add("PASS $test"); $lines.Add($output) }
    }
} finally {
    Pop-Location
}
$lines.Insert(3,"Tests run: $($tests.Count); failed: $failed")
$result=($lines -join [Environment]::NewLine)+[Environment]::NewLine
[System.IO.File]::WriteAllText((Join-Path $resultsDir "latest.txt"),$result,$encoding)
Write-Output $result
if($failed -gt 0) { exit 1 }
