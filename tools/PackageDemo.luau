-- Build a playable local place from a script-only Rojo build. No Studio or network.
local fs=require("@lune/fs")
local roblox=require("@lune/roblox")
local luau=require("@lune/luau")
local args=require("@lune/process").args
local model=roblox.deserializePlace(fs.readFile(assert(args[1])))
local world=model:GetService("Workspace")
local function create(class,parent,name)
    local obj=roblox.Instance.new(class)
    obj.Name=name or class
    obj.Parent=parent
    return obj
end
assert(not world:FindFirstChild("SkyboundCourse"),"Expected a clean Rojo build")
local v,cf,rgb,enum=roblox.Vector3.new,roblox.CFrame,roblox.Color3.fromRGB,roblox.Enum
local camera=create("Camera",world)
world.CurrentCamera=camera
local spawn=create("SpawnLocation",world)
spawn.Anchored,spawn.Neutral,spawn.Duration=true,true,0
spawn.CanCollide=false
local center=create("Folder",world,"中心")
local function disk(name,y,d,h,color,solid)
    local p=create("Part",center,name)
    p.Shape,p.Size=enum.PartType.Cylinder,v(h,d,d)
    p.Anchored,p.CanCollide=true,solid
    p.CFrame=cf.new(0,y,0)*cf.Angles(0,0,math.pi/2)
    p.Color=color
    return p
end
-- The first six plots now share the plaza. Give them a solid floor in practice too.
local shared=model:GetService("ReplicatedStorage").Skybound
local layout=luau.load(shared.BaseLayout.Source,{environment={Vector3=roblox.Vector3,CFrame=roblox.CFrame}})()
local diameter=2*layout.Radius
disk("pCylinder1",7.78,diameter,2,rgb(102,186,156),true)
disk("Rim",6.55,diameter+1,0.48,rgb(126,255,223),false).Material=enum.Material.Neon
disk("Cliff",2.7,diameter-5,7,rgb(64,86,112),false)
disk("Core",-2,diameter-19,4,rgb(50,63,98),false)
-- The standalone build lacks the Studio-only sky templates and landmarks.
local atmosphereClient=model:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("SkyboundWorldAtmosphere")
if atmosphereClient then atmosphereClient.Disabled=true end
local env={workspace=world,offlinePackage=true}
for _,key in {"CFrame","Color3","Vector3","UDim","UDim2","Enum","Instance"} do env[key]=roblox[key] end
-- Use the project's original generator with a local scene and its own camera.
luau.load(fs.readFile("tools/BuildCourse.luau"),{environment=env})()
local folder=world.SkyboundCourse
assert(folder:FindFirstChild("LaunchPad") and folder:GetAttribute("C"))
-- Unpublished places use a practice session without contacting a datastore.
world:SetAttribute("SkyboundOffline",true)
local lighting=model:GetService("Lighting")
lighting.Brightness=2.3
lighting.ClockTime=14
lighting.OutdoorAmbient=rgb(151,157,183)
local atmosphere=create("Atmosphere",lighting)
atmosphere.Density,atmosphere.Haze,atmosphere.Glare=0.23,0.8,0.12
atmosphere.Color=rgb(191,225,255)
local bytes=roblox.serializePlace(model)
local check=roblox.deserializePlace(bytes)
assert(check:GetService("Workspace").SkyboundCourse:GetAttribute("Home").Y>8)
assert(check:GetService("ServerScriptService").SkyIslands.Source:find("LaunchPad"))
assert(check:GetService("StarterPlayer").StarterPlayerScripts.SkyboundFlight)
fs.writeFile(assert(args[2]),bytes)
print("Local Demo:",#bytes,"bytes",#check:GetDescendants(),"instances")
