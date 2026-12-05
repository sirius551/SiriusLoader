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
local function stopWallHopRotation()
    if wallHopRotationConnection then
        pcall(function() wallHopRotationConnection:Disconnect() end)
        wallHopRotationConnection = nil
    end
    if wallHopRotationHumanoid and wallHopPreviousAutoRotate ~= nil then
        pcall(function() wallHopRotationHumanoid.AutoRotate = wallHopPreviousAutoRotate end)
    end
    wallHopRotationHumanoid = nil
    wallHopPreviousAutoRotate = nil
end

local function applyWallHopImpulse(humanoid, root, normal)
    local wallNormal = Vector3.new(normal.X, 0, normal.Z)
    if wallNormal.Magnitude < 0.1 then return nil end
    wallNormal = wallNormal.Unit

    local velocity = root.AssemblyLinearVelocity
    local horizontalVelocity = Vector3.new(velocity.X, 0, velocity.Z)
    local alongWall = horizontalVelocity - wallNormal * horizontalVelocity:Dot(wallNormal)

    -- ChangeState can replace the pending velocity; apply the wall-hop impulse after it.
    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    root.AssemblyLinearVelocity = Vector3.new(
        alongWall.X,
        math.max(velocity.Y, 55),
        alongWall.Z
    )
    return wallNormal
end

local function getWallHopRotationDuration(smoothness)
    return 0.4 * math.clamp(tonumber(smoothness) or 0.5, 0, 1)
end

local function applyWallHopRotation(humanoid, root, wallNormal)
    stopWallHopRotation()
    local smoothness = math.clamp(tonumber(Config.WallHopRotationSmoothness) or 0.5, 0, 1)
    local faceWall = CFrame.lookAt(root.Position, root.Position - wallNormal)
    local targetRotation = (faceWall * CFrame.Angles(0, math.rad(90), 0)).Rotation

    if smoothness == 0 then
        root.CFrame = CFrame.new(root.Position) * targetRotation
        return
    end

    local startRotation = root.CFrame.Rotation
    local duration = getWallHopRotationDuration(smoothness)
    local elapsed = 0
    wallHopRotationHumanoid = humanoid
    wallHopPreviousAutoRotate = humanoid.AutoRotate
    humanoid.AutoRotate = false
    wallHopRotationConnection = RunService.Heartbeat:Connect(function(dt)
        if not root.Parent or not humanoid.Parent then
            stopWallHopRotation()
            return
        end

        elapsed += math.clamp(dt or 0, 0, 0.1)
        local alpha = math.clamp(elapsed / duration, 0, 1)
        root.CFrame = CFrame.new(root.Position) * startRotation:Lerp(targetRotation, alpha)
        if alpha >= 1 then
            stopWallHopRotation()
        end
    end)
end
local function setWallHopEnabled(enabled)
    if wallHopConnection then
        pcall(function() wallHopConnection:Disconnect() end)
        wallHopConnection = nil
    end
    stopWallHopRotation()
    if not enabled then return end

    wallHopConnection = UIS.JumpRequest:Connect(function()
        local humanoid, root = GetHum(), GetRoot()
        if not (humanoid and root) or humanoid.FloorMaterial ~= Enum.Material.Air then return end

        local moveDirection = humanoid.MoveDirection
        if moveDirection.Magnitude < 0.1 then moveDirection = root.CFrame.LookVector end
        moveDirection = Vector3.new(moveDirection.X, 0, moveDirection.Z)
        if moveDirection.Magnitude < 0.1 then return end

        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {LocalPlayer.Character}

        local directions = {
            moveDirection.Unit,
            root.CFrame.RightVector,
            -root.CFrame.RightVector,
        }
        local nearestHit
        local nearestDistance = 3.5
        for _, direction in ipairs(directions) do
            local horizontal = Vector3.new(direction.X, 0, direction.Z)
            if horizontal.Magnitude > 0.1 then
                local result = workspace:Raycast(root.Position, horizontal.Unit * 3.5, params)
                if result and result.Distance < nearestDistance then
                    nearestHit = result
                    nearestDistance = result.Distance
                end
            end
        end

        if nearestHit then
            local wallNormal = applyWallHopImpulse(humanoid, root, nearestHit.Normal)
            if wallNormal then
                applyWallHopRotation(humanoid, root, wallNormal)
            end
        end
    end)
end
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