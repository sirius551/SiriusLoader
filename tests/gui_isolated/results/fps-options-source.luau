local function runFakePointLight(savedOptions)
 local Enum={Material={SmoothPlastic="SmoothPlastic"}}
 local Config={FPSOptions=savedOptions}
 local function initializeOptions()
local fpsOptions = Config.FPSOptions
local fpsDefaults = {
    Decals = true,
    Textures = true,
    MeshTextures = false,
    Particles = false,
    Lights = false,
    Shadows = true,
    Materials = false,
    PostEffects = false,
}
for key, defaultValue in pairs(fpsDefaults) do
    if type(fpsOptions[key]) ~= "boolean" then fpsOptions[key] = defaultValue end
end
Config.FPSOptions = fpsOptions  return fpsOptions
 end
 local fpsOptions=initializeOptions()
 local fpsOriginals={}
 local fpsChangedCount=0
local function fpsSaveProperty(object, property, replacement)
    local ok, current = pcall(function() return object[property] end)
    if not ok then return end

    local saved = fpsOriginals[object]
    if not saved then
        saved = {}
        fpsOriginals[object] = saved
    end
    if saved[property] == nil then saved[property] = current end

    local changed = pcall(function() object[property] = replacement end)
    if changed then fpsChangedCount += 1 end
end
local function fpsApplyObject(object)
    if not object or not object.Parent then return end

    -- Texture inherits from Decal in Roblox's object model, so test it first
    -- to keep the two checkboxes genuinely independent.
    if object:IsA("Texture") then
        if fpsOptions.Textures then
            fpsSaveProperty(object, "Transparency", 1)
        end
    elseif object:IsA("Decal") then
        if fpsOptions.Decals then
            fpsSaveProperty(object, "Transparency", 1)
        end
    end

    if fpsOptions.MeshTextures then
        if object:IsA("MeshPart") then
            fpsSaveProperty(object, "TextureID", "")
        elseif object:IsA("SpecialMesh") then
            fpsSaveProperty(object, "TextureId", "")
        end
    end

    if fpsOptions.Particles then
        if object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam")
            or object:IsA("Smoke") or object:IsA("Fire") or object:IsA("Sparkles") then
            fpsSaveProperty(object, "Enabled", false)
        end
    end

    if fpsOptions.Lights then
        if object:IsA("PointLight") or object:IsA("SpotLight") or object:IsA("SurfaceLight") then
            fpsSaveProperty(object, "Enabled", false)
        end
    end

    if object:IsA("BasePart") then
        if fpsOptions.Shadows then
            fpsSaveProperty(object, "CastShadow", false)
        end
        if fpsOptions.Materials then
            fpsSaveProperty(object, "Material", Enum.Material.SmoothPlastic)
        end
    end

    if fpsOptions.PostEffects and object:IsA("PostEffect") then
        fpsSaveProperty(object, "Enabled", false)
    end
end
 local pointLight={Parent=true,Enabled=true}
 function pointLight:IsA(className) return className=="PointLight" end
 fpsApplyObject(pointLight)
 return fpsOptions,pointLight,fpsChangedCount
end

local options,light,changed=runFakePointLight({Decals=false,Lights="false",MeshTextures=true})
assert(light.Enabled==true,"expected a malformed Lights setting to leave the isolated PointLight enabled; actual Enabled="..tostring(light.Enabled)..", FPSOptions.Lights="..tostring(options.Lights).." ("..type(options.Lights)..")")
assert(type(options.Lights)=="boolean" and options.Lights==false,"malformed persisted Lights value was not normalized to its safe default")
assert(options.Decals==false and options.MeshTextures==true and options.Textures==true and options.Shadows==true and changed==0,"valid false/true options or missing defaults changed unexpectedly")
print("PASS malformed FPS option types cannot activate the isolated filter; valid booleans and defaults are preserved")

local defaults,defaultLight,defaultChanges=runFakePointLight({})
assert(defaults.Decals==true and defaults.Textures==true and defaults.MeshTextures==false and defaults.Particles==false and defaults.Lights==false and defaults.Shadows==true and defaults.Materials==false and defaults.PostEffects==false,"empty persisted option map did not receive the production defaults")
assert(defaultLight.Enabled==true and defaultChanges==0,"default false options changed the isolated PointLight")
print("PASS absent FPS options receive current defaults without changing fake objects")