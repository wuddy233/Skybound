-- Integration smoke test. Run with the Rojo .rbxl path as the first argument.
-- Lune supplies instance types, properties, vector math and script sources.
-- Events, networking, time, floor contact and datastore I/O are simulated here.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local r=require("@lune/roblox")
local args=require("@lune/process").args
local model=r.deserializePlace(fs.readFile(assert(args[1],"provide Rojo build path")))
local V,U,Enum=r.Vector3,r.Vector2,r.Enum
local screen=U.new(1280,720)
local now=500
local function signal()
    local handlers={}
    return {
        Connect=function(_,f) table.insert(handlers,f) end,
        Once=function(_,f) table.insert(handlers,f) end,
        fire=function(_,...)
            for _,fn in handlers do fn(...) end
        end,
    }
end
local events={}
for name in string.gmatch("Activated Triggered InputBegan InputEnded WindowFocusReleased CharacterAdded CharacterRemoving PlayerRemoving PlayerAdded PromptShown PromptHidden OnServerEvent OnClientEvent PreRender PreSimulation Heartbeat","%w+") do
    events[name]=true
end
local me
local wrappers={}
local methods={}
local mt={}
local function wrap(raw)
    if not raw then return nil end
    if not wrappers[raw] then
        wrappers[raw]=setmetatable({raw=raw,values={},signals={}},mt)
    end
    return wrappers[raw]
end
function mt:__index(k)
    if methods[k] then return methods[k] end
    if events[k] then return self:GetPropertyChangedSignal(k) end
    if k=="AbsoluteSize" then return screen end
    if self.values[k]~=nil then return self.values[k] end
    local value=self.raw[k]
    if typeof(value)=="Instance" then return wrap(value) end
    return value
end
function mt:__newindex(k,v)
    if k=="FloorMaterial" or k=="Position" and self.raw:IsA("BasePart") or type(v)=="function" then
        self.values[k]=v
    else
        self.raw[k]=type(v)=="table" and v.raw or v
    end
end
local function new(class,parent,name)
    local obj=wrap(r.Instance.new(class))
    if parent then obj.Parent=parent end
    if name then obj.Name=name end
    return obj
end
function methods:GetPropertyChangedSignal(k)
    self.signals[k]=self.signals[k] or signal()
    return self.signals[k]
end
methods.GetAttributeChangedSignal=methods.GetPropertyChangedSignal
function methods:GetAttribute(k) return self.raw:GetAttribute(k) end
function methods:SetAttribute(k,v)
    if self:GetAttribute(k)==v then return end
    self.raw:SetAttribute(k,v)
    self:GetPropertyChangedSignal(k):fire()
end
function methods:WaitForChild(k) return assert(wrap(self.raw:FindFirstChild(k)),k) end
function methods:FindFirstChild(k) return wrap(self.raw:FindFirstChild(k)) end
function methods:FindFirstChildOfClass(k) return wrap(self.raw:FindFirstChildOfClass(k)) end
function methods:FireClient(target,...) if target==me then self.OnClientEvent:fire(...) end end
function methods:FireServer(...) self.OnServerEvent:fire(me,...) end
function methods:Destroy() self.raw:Destroy() end
function methods:Play() end
function methods:ScaleTo(_) end
function methods:PivotTo(cf) assert(typeof(cf)=="CFrame") end
function methods:IsA(class) return self.raw:IsA(class) end
function methods:GetDescendants()
    local objects={}
    for _,obj in self.raw:GetDescendants() do table.insert(objects,wrap(obj)) end
    return objects
end
function methods:GetServerTimeNow() return now end

local shared=wrap(model:GetService("ReplicatedStorage").Skybound)
local server=wrap(model:GetService("ServerScriptService"))
local world=wrap(model:GetService("Workspace"))
local course=new("Folder",world,"SkyboundCourse")
course:SetAttribute("Home",V.zero)
world.values.CurrentCamera={CFrame=r.CFrame.identity}
world.Gravity=196.2
local players=new("Folder")
local run=new("Folder")
function run:IsStudio() return true end
function players:GetPlayers() return {me} end
me=new("Player",players)
me.values.UserId=42
me.CameraMinZoomDistance=0.5
players.values.LocalPlayer=me
local gui=new("PlayerGui",me)
local char=new("Model",world)
me.values.Character=char
local hum=new("Humanoid",char)
hum.Health,hum.Sit,hum.HipHeight=100,false,2
local root=new("Part",char,"HumanoidRootPart")
root.Size,root.CFrame=V.new(2,2,1),r.CFrame.identity
root.values.AssemblyMass=40
root.values.AssemblyLinearVelocity=V.zero
hum.values.MoveDirection=V.new(0,0,-1)
function root:ApplyImpulse(impulse) self.values.AssemblyLinearVelocity=impulse/self.AssemblyMass end
function hum:ChangeState(state) self.values.state=state end
local function land()
    root.Position,hum.FloorMaterial=V.new(0,3,14),Enum.Material.Grass
end
land()
local db={}
function db:UpdateAsync(key,fn)
    local result=fn(self[key])
    if result then self[key]=result end
    return result
end
local input=new("Folder")
input.values.TouchEnabled=args[2]=="touch"
function input:GetFocusedTextBox() return nil end
function input:IsKeyDown(code) return code==Enum.KeyCode.Space end
local services={
    ReplicatedStorage=wrap(model:GetService("ReplicatedStorage")),Players=players,RunService=run,UserInputService=input,
    HttpService={GenerateGUID=function() return tostring(now) end},
    DataStoreService={GetDataStore=function(_,name) assert(name=="Skybound_Studio_v1") return db end},
    TweenService={Create=function() return {Completed=signal(),Play=function() end} end},
}
local shutdown
local env={
    game={GetService=function(_,k) return assert(services[k],k) end,BindToClose=function(_,fn) shutdown=fn end},
    Instance={new=new},workspace=world,os={clock=function() return now end,time=function() return math.floor(now) end},
    time=function() return now end,task={wait=coroutine.yield,spawn=function(fn,...) fn(...) end,delay=function() end},
    TweenInfo={new=function() return {} end},
}
for _,k in {"Vector3","Vector2","Color3","CFrame","UDim","UDim2","Enum","NumberRange","NumberSequence","ColorSequence"} do env[k]=r[k] end
local modules={}
local function execute(obj)
    local scope=table.clone(env)
    scope.script=obj
    return luau.load(obj.Source,{debugName=obj.Name,environment=scope})()
end
function env.require(obj)
    if not modules[obj] then modules[obj]=execute(obj) end
    return modules[obj]
end
local pad=new("Part",course,"LaunchPad")
pad.Position=V.zero
root.Position=V.new(0,3,0)
local launchLoop=coroutine.wrap(function() execute(server.SkyboundLaunch) end)
launchLoop()
launchLoop(0.05)
assert(not char:GetAttribute("Launched"))
local loop=coroutine.wrap(function() execute(server.SkyboundPets) end)
loop()
local function tick(dt)
    now+=dt
    loop(dt)
    run.Heartbeat:fire(dt)
    run.PreRender:fire(0.05)
end
assert(me:GetAttribute("SaveState")=="ready")
local life=env.require(shared.SkyLife)
local flight=wrap(model:GetService("StarterPlayer").StarterPlayerScripts.SkyboundFlight)
execute(flight)
run.PreSimulation:fire(0.1)
tick(0.1)
launchLoop(0.05)
assert(char:GetAttribute("Launched"))
assert(root.AssemblyLinearVelocity.Y>150)
root.values.AssemblyLinearVelocity=V.new(0,-1,0)
hum.FloorMaterial=Enum.Material.Air
run.PreSimulation:fire(0.2)
assert(root.FlightVelocity.Enabled and root.FlightVelocity.VectorVelocity.Y==28)
hum.FloorMaterial=Enum.Material.Air
root.Position=life.path(1,now+0.1,V.zero)
tick(0.1)
assert(char:GetAttribute("Carrying")==1)
shared.ManageHome:FireServer(1,"auto",1)
assert(me:GetAttribute("AutoEquip")==true)
land()
run.PreSimulation:fire(0.1)
assert(not root.FlightVelocity.Enabled)
tick(0.5)
assert(me:GetAttribute("Income")==5)
tick(45)
assert(me:GetAttribute("Coins")==225 and me:GetAttribute("Feathers")==1)
local panel=gui.HomePanel
local card=panel.Card
local content=card.Content
for _,size in {U.new(1280,720),U.new(390,764),U.new(760,323),U.new(320,520)} do
    screen=size
    gui.SkyboundHUD:GetPropertyChangedSignal("AbsoluteSize"):fire()
    gui.SkyboundHUD.Flock.Activated:fire()
    assert(panel.Enabled and content.Flock.Visible)
    local scale=card.UIScale.Scale
    assert(card.Size.X.Offset*scale<=size.X and card.Size.Y.Offset*scale<=size.Y)
    assert(content.Size.Y.Offset>=160)
    card.Wings.Activated:fire()
    assert(content.Stages.Visible and content.Stages.Promote.Interactable)
    card.Close.Activated:fire()
end
gui.SkyboundHUD.Flock.Activated:fire()
local stale=me:GetAttribute("HomeRevision")
content.Flock.Remove.Activated:fire()
tick(1)
assert(me:GetAttribute("Income")==0 and me:GetAttribute("Perch1")==nil)
shared.ManageHome:FireServer(stale,"auto",1)
assert(me:GetAttribute("HomeRevision")==stale+1)
tick(0.5)
content.Flock.Species1.Equip.Activated:fire()
tick(0.5)
assert(me:GetAttribute("Perch1")==1)
card.Wings.Activated:fire()
content.Stages.Promote.Activated:fire()
tick(0.5)
assert(me:GetAttribute("WingTier")==2 and me:GetAttribute("Feathers")==0)
run.PreSimulation:fire(0.1)
assert(gui.SkyboundHUD.Status.Stamina.Text=="150 / 150")
card.Close.Activated:fire()
root.Position=V.new(-14,3,4)
world.UpgradeStation:FindFirstChild("Plinth").OpenUpgrades.Triggered:fire()
assert(gui.UpgradeShop.Enabled)
gui.UpgradeShop.Panel.Launch.Buy.Activated:fire()
assert(me:GetAttribute("UpgradeLaunch")==1)
tick(0.45)
shared.BuyUpgrade:FireServer("Launch",0)
assert(me:GetAttribute("UpgradeLaunch")==1)
gui.UpgradeShop.Panel.Close.Activated:fire()
tick(65)
assert(db.User_42.profile.tier==2 and db.User_42.owner)
local coins=me:GetAttribute("Coins")
players.PlayerRemoving:fire(me)
assert(not db.User_42.owner)
now+=60
players.PlayerAdded:fire(me)
assert(me:GetAttribute("Coins")==coins and me:GetAttribute("WingTier")==2)
assert(me:GetAttribute("UpgradeLaunch")==1 and me:GetAttribute("BestHeight")>45)
assert(me:GetAttribute("Perch1")==1 and me:GetAttribute("AutoEquip")==false)
for tier=1,8 do
    local wings,step=env.require(shared.Plumage).wings(world,tier)
    step(root,now,true,0.05)
    step(root,now,false,0.05)
    wings:Destroy()
end
if not input.TouchEnabled then
    shutdown()
    assert(not db.User_42.owner and db.User_42.profile.tier==2)
    print("Session OK desktop: launch, flight, capture, shop, wings, slots, save, rejoin, shutdown and 4 viewport sizes")
    return
end
players.PlayerRemoving:fire(me)
local saved=db.User_42
local attempts=0
function db:UpdateAsync()
    attempts+=1
    error("Studio API disabled")
end
local reconnect=coroutine.wrap(function() players.PlayerAdded:fire(me) end)
reconnect()
assert(me:GetAttribute("SaveState")=="loading")
reconnect()
reconnect()
assert(me:GetAttribute("SaveState")=="practice")
tick(90)
shutdown()
assert(db.User_42==saved and not saved.owner and attempts==3)
print("Session OK",args[2],"launch, flight, capture, delivery, production, slots, wings, shop, autosave, rejoin, practice mode, 4 viewport sizes")
