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
local events={Pressed=true}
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
    if k=="Position" and self.raw:IsA("Attachment") then return self.raw.CFrame.Position end
    if k=="CurrentPhysicalProperties" then return r.PhysicalProperties.new(0.7,0.3,0.5,1,1) end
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
function methods:Clone() return wrap(self.raw:Clone()) end
function methods:GetNetworkPing() return 0.05 end
function methods:GetPivot() return self.values.pivot or r.CFrame.identity end
function methods:ScaleTo(_) end
function methods:PivotTo(cf)
    assert(typeof(cf)=="CFrame")
    self.values.pivot=cf
    local hrp=self:FindFirstChild("HumanoidRootPart")
    if hrp then hrp.Position=cf.Position end
end
function methods:IsA(class) return self.raw:IsA(class) end
function methods:GetChildren()
    local objects={}
    for _,obj in self.raw:GetChildren() do table.insert(objects,wrap(obj)) end
    return objects
end
function methods:GetDescendants()
    local objects={}
    for _,obj in self.raw:GetDescendants() do table.insert(objects,wrap(obj)) end
    return objects
end
function methods:GetServerTimeNow() return now end

local shared=wrap(model:GetService("ReplicatedStorage").Skybound)
local server=wrap(model:GetService("ServerScriptService"))
local world=wrap(model:GetService("Workspace"))
local packaged=args[2]=="offline"
local live=args[2]=="live"
local course=packaged and world:WaitForChild("SkyboundCourse") or new("Folder",world,"SkyboundCourse")
course:SetAttribute("Home",V.zero)
world.values.CurrentCamera={CFrame=r.CFrame.identity}
world.Gravity=196.2
local players=new("Folder")
local run=new("Folder")
function run:IsStudio() return not live end
function run:BindToRenderStep(_,_,fn) self.PreRender:Connect(fn) end
world.values.CurrentCamera.CameraType=Enum.CameraType.Custom
world.values.CurrentCamera.FieldOfView=70
world.values.CurrentCamera.Parent=world
local online={}
function players:GetPlayers() return table.clone(online) end
me=new("Player",players)
me.values.UserId=42
online[1]=me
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
input.values.PreferredInput=input.TouchEnabled and Enum.PreferredInput.Touch or Enum.PreferredInput.KeyboardAndMouse
function input:GetFocusedTextBox() return nil end
local space=false
function input:IsKeyDown(code) return code==Enum.KeyCode.Space and space end
local finger={UserInputType=Enum.UserInputType.Touch}
local function holdUp(pressed)
    if not input.TouchEnabled then
        space=pressed
    elseif pressed then
        gui.SkyboundHUD.Up.InputBegan:fire(finger)
    else
        input.InputEnded:fire(finger)
    end
end
local services={
    Lighting=wrap(model:GetService("Lighting")),
    Debris={AddItem=function(_,obj) obj:Destroy() end},
    ReplicatedStorage=wrap(model:GetService("ReplicatedStorage")),Players=players,RunService=run,UserInputService=input,
    HttpService={GenerateGUID=function() return tostring(now) end},
    DataStoreService={GetDataStore=function(_,name)
        assert(not packaged and name==(live and "Skybound_v1" or "Skybound_Studio_v1"))
        return db
    end},
    TweenService={Create=function() return {Completed=signal(),Play=function() end} end},
}
local shutdown
local env={
    game={ReplicatedStorage=services.ReplicatedStorage,GetService=function(_,k) return assert(services[k],k) end,BindToClose=function(_,fn) shutdown=fn end},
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
local pad=packaged and course.LaunchPad or new("Part",course,"LaunchPad")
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
assert(me:GetAttribute("SaveState")==(packaged and "practice" or "ready"))
local expedition=env.require(shared.Expedition)
for i,item in expedition.Islands do
    local island=course:WaitForChild(item[1])
    assert(course:GetAttribute(item[1])==item[2])
    if i>=3 or packaged then
        assert((island:FindFirstChild("LaunchPad")~=nil)==(i<#expedition.Islands))
    end
end
local life=env.require(shared.SkyLife)
local flight=wrap(model:GetService("StarterPlayer").StarterPlayerScripts.SkyboundFlight)
execute(flight)
if live then
    assert(not shared:FindFirstChild("StudioDebug") and not gui:FindFirstChild("SkyboundDebug"))
else
    assert(shared.StudioDebug and not gui.SkyboundDebug.Panel.Visible)
end
run.PreSimulation:fire(0.1)
tick(0.1)
launchLoop(0.05)
assert(char:GetAttribute("Launched"))
assert(root.AssemblyLinearVelocity.Y>150)
holdUp(true)
root.values.AssemblyLinearVelocity=V.new(0,-1,0)
hum.FloorMaterial=Enum.Material.Air
run.PreSimulation:fire(0.2)
assert(root.FlightVelocity.Enabled and root.FlightVelocity.VectorVelocity.Y==28)
if args[2]=="debug" then
    local panel=gui.SkyboundDebug.Panel
    input.InputBegan:fire({KeyCode=Enum.KeyCode.G},false)
    assert(panel.Visible and panel.Value.Text=="36")
    local function click(obj) obj.Activated:fire() end
    local function apply(n)
        panel.Value.Text=tostring(n)
        click(panel.Apply)
        assert(panel.Message.Text:find("已应用") or panel.Message.Text=="已设置一次",panel.Message.Text)
        tick(0.2)
    end
    click(panel.Climb)
    click(panel.Add)
    click(panel.Add)
    click(panel.Field2)
    panel.Threshold2.Text="2"
    apply(80)
    root.Position=V.new(0,120,0)
    run.PreSimulation:fire(0.1)
    assert(root.FlightVelocity.VectorVelocity.Y==28 and panel.Preview.Text:find("未命中"))
    click(panel.WingTier)
    apply(3)
    click(panel.Climb)
    run.PreSimulation:fire(0.1)
    assert(root.FlightVelocity.VectorVelocity.Y==80 and panel.Preview.Text:find("·    命中"))
    root.Position=V.new(0,50,0)
    run.PreSimulation:fire(0.1)
    assert(root.FlightVelocity.VectorVelocity.Y==28)
    click(panel.Delete1)
    apply(55)
    run.PreSimulation:fire(0.1)
    assert(root.FlightVelocity.VectorVelocity.Y==55)
    click(panel.Remove)
    tick(0.2)
    run.PreSimulation:fire(0.1)
    assert(root.FlightVelocity.VectorVelocity.Y==28)
    click(panel.Radius)
    apply(0)
    root.Position=life.path(1,now+0.2,V.zero)
    tick(0.2)
    assert(not char:GetAttribute("Carrying"))
    click(panel.Remove)
    tick(0.2)
    assert(char:GetAttribute("Carrying")==1)
    land()
    tick(0.2)
    assert(me:GetAttribute("Owned1")==1)
    click(panel.Coins)
    apply(12345)
    assert(me:GetAttribute("Coins")==12345)
    tick(70)
    assert(me:GetAttribute("SaveState")=="practice")
    assert(db.User_42.owner and db.User_42.profile.coins==0 and db.User_42.profile.tier==1)
    assert(#db.User_42.profile.pets==0)
    click(panel.Reset)
    click(panel.Reset)
    assert(me:GetAttribute("Coins")==0 and me:GetAttribute("WingTier")==1 and me:GetAttribute("Owned1")==0)
    tick(0.2)
    shared.StudioDebug:FireServer("apply","Coins",math.huge,{})
    assert(me:GetAttribute("Coins")==0)
    tick(0.2)
    click(panel.Feathers)
    apply(123)
    shutdown()
    assert(not db.User_42.owner and db.User_42.profile.feathers==0)
    print("Studio sandbox OK: AND, rollback, radius, progression, autosave and final lease release")
    return
end
hum.FloorMaterial=Enum.Material.Air
root.Position=life.path(1,now+0.1,V.zero)
tick(0.1)
assert(char:GetAttribute("Carrying")==1 and me:GetAttribute("Step")==2)
holdUp(false)
assert(me:GetAttribute("Owned1")==0)
local discoveries={}
shared.Reward.OnClientEvent:Connect(function(kind,slot,first)
    table.insert(discoveries,{kind,first})
end)
shared.ManageHome:FireServer(1,"auto",1)
assert(me:GetAttribute("AutoEquip")==true)
land()
run.PreSimulation:fire(0.1)
assert(not root.FlightVelocity.Enabled)
tick(0.5)
assert(me:GetAttribute("Income")==5)
assert(#discoveries==1 and discoveries[1][1]==1 and discoveries[1][2])
tick(45)
assert(me:GetAttribute("Coins")==225 and me:GetAttribute("Feathers")==1)
local panel=gui.HomePanel
local card=panel.Card
local content=card.Content
for _,size in {U.new(1280,720),U.new(390,764),U.new(760,323),U.new(320,520)} do
    screen=size
    gui.SkyboundHUD:GetPropertyChangedSignal("AbsoluteSize"):fire()
    if not live then
        local debugGui=gui.SkyboundDebug
        debugGui:GetPropertyChangedSignal("AbsoluteSize"):fire()
        local p=debugGui.Panel
        assert(p.Size.X.Offset*p.UIScale.Scale<=size.X and p.Size.Y.Offset*p.UIScale.Scale<=size.Y)
    end
    gui.SkyboundHUD.Flock.Activated:fire()
    assert(panel.Enabled and content.Flock.Visible)
    local scale=card.UIScale.Scale
    assert(card.Size.X.Offset*scale<=size.X and card.Size.Y.Offset*scale<=size.Y)
    assert(content.Size.Y.Offset>=160)
    card.Book.Activated:fire()
    assert(content.Collection.Visible and not content.Flock.Visible)
    assert(content.Collection.Summary.Text:find("1 / "..#life.Species))
    assert(content.Collection.Entry1:FindFirstChild("Name").Text:find("蜜羽雀"))
    assert(content.Collection.Entry2.Count.Text=="待交付")
    assert(content.Collection.Entry2.Details.Text:find("96–109"))
    card.Rewards.Activated:fire()
    assert(content.Rewards.Visible and not content.Collection.Visible)
    card.Store.Activated:fire()
    assert(content.Store.Visible and not content.Rewards.Visible)
    card.Visit.Activated:fire()
    assert(content.Directory.Visible and not content.Collection.Visible)
    assert(content.Directory.Title.Text=="暂无其他基地主人在线")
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
-- Relay impulse, wind and the optional burst share one velocity calculation.
holdUp(true)
shared.Launch:FireClient(me,char,"B")
hum.FloorMaterial=Enum.Material.Air
root.Position=expedition.Islands[2][2]+V.new(0,12,-10)
root.values.AssemblyLinearVelocity=V.new(0,-1,0)
run.PreSimulation:fire(0.25)
assert(root.FlightVelocity.VectorVelocity.Y==48)
gui.SkyboundHUD.Burst.Activated:fire()
run.PreSimulation:fire(0.1)
assert(root.FlightVelocity.VectorVelocity.Y==60)
holdUp(false)
land()
run.PreSimulation:fire(0.1)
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
assert(me:GetAttribute("Step")==5)
local ring=env.require(shared.WindRing)
local hud=gui.SkyboundHUD
land()
run.PreSimulation:fire(0.1)
assert(world:FindFirstChild("TrainingCurrent") and not hud:FindFirstChild("Training"))
shared.Train:FireServer(true)
assert(not char:GetAttribute("TrainingStart"))
-- Direct takeoff does not opt the player into training.
char:SetAttribute("Launched",nil)
hum.values.MoveDirection=V.new(0,0,1)
holdUp(true)
run.PreSimulation:fire(1/60)
assert(root.FlightVelocity.Enabled and root.FlightVelocity.VectorVelocity.Y==28)
hum.FloorMaterial=Enum.Material.Air
root.Position=ring.at(0).Position
tick(0.4)
run.PreSimulation:fire(0.05)
assert(hud.RideCurrent.Visible and not char:GetAttribute("TrainingStart"))
hud.RideCurrent.Activated:fire()
run.PreSimulation:fire(0.05)
assert(char:GetAttribute("Launched") and char:GetAttribute("TrainingStart"))
assert(ring.nearest(root.Position)<0.1 and root.TrainingHeading.Enabled)
local activeSeconds=me:GetAttribute("FlightSeconds")
local best=me:GetAttribute("BestHeight")
local startCoins=me:GetAttribute("Coins")
hum.values.MoveDirection=V.zero
holdUp(false)
local function orbit(steps)
    local start=char:GetAttribute("TrainingStart")
    hum.FloorMaterial=Enum.Material.Air
    for i=1,steps do
        local baseTime=now
        for frame=1,15 do
            now=baseTime+(frame-1)/60
            run.PreSimulation:fire(1/60)
            assert(root.FlightVelocity.Enabled and root.TrainingHeading.Enabled and not hum.AutoRotate)
            root.Position+=root.FlightVelocity.VectorVelocity/60
        end
        now=baseTime
        tick(0.25)
        local point=ring.sample(now-start,char:GetAttribute("TrainingFrom")).Position
        if i>2 then assert((root.Position-point).Magnitude<1) end
    end
end
orbit(48)
assert(me:GetAttribute("Trained")==1 and me:GetAttribute("Coins")>=startCoins+55)
assert(me:GetAttribute("FlightSeconds")==activeSeconds and me:GetAttribute("BestHeight")==best)
assert(not char:GetAttribute("Carrying"))
shared.VisitHome:FireServer("Hub")
assert(char:GetAttribute("TrainingStart"))
run.PreSimulation:fire(0.1)
assert(hud.Status.Stamina.Text=="151 / 151")
local beforeExit=root.Position
hum.values.MoveDirection=V.new(1,0,0)
run.PreSimulation:fire(0.1)
assert(not char:GetAttribute("TrainingStart") and not root.TrainingHeading.Enabled and hum.AutoRotate)
assert(root.Position==beforeExit and root.FlightVelocity.Enabled and root.FlightVelocity.VectorVelocity.X>0)
tick(0.1)
shared.Train:FireServer("join")
assert(not char:GetAttribute("TrainingStart"),"rejoin cooldown")
hum.values.MoveDirection=V.zero
root.Position=V.new(0,30,0)
tick(0.4)
-- A bird in transit must not be interrupted by the current.
char:SetAttribute("Carrying",1)
root.Position=ring.at(0).Position
shared.Train:FireServer("join")
assert(not char:GetAttribute("TrainingStart") and char:GetAttribute("Carrying")==1)
char:SetAttribute("Carrying",nil)
tick(0.4)
shared.Train:FireServer("join")
assert(char:GetAttribute("TrainingStart"))
orbit(24)
holdUp(true)
run.PreSimulation:fire(0.1)
assert(not char:GetAttribute("TrainingStart") and root.FlightVelocity.VectorVelocity.Y==28)
holdUp(false)
assert(me:GetAttribute("TrainingProgress")==50)
root.Position=ring.deck+V.new(0,3,0)
hum.FloorMaterial=Enum.Material.Grass
tick(1)
shared.Train:FireServer("join")
assert(char:GetAttribute("TrainingStart")>now and char:GetAttribute("TrainingFrom")==root.Position)
orbit(4)
root.Position=V.new(0,4,100)
tick(0.4)
tick(0.4)
assert(not char:GetAttribute("TrainingStart") and me:GetAttribute("TrainingProgress")==50)
assert(root.Position==V.new(0,4,100))
land()
root.values.AssemblyLinearVelocity=V.zero
run.PreSimulation:fire(0.2)
print("Air ring OK: direct takeoff, opt-in orbit, idle growth, steering exit, re-entry, carrying, deck approach, no teleport")
if packaged then
    assert(world:GetAttribute("SkyboundOffline") and not db.User_42)
    shutdown()
    print("Packaged practice demo OK, launch to first upgrade, isolated save")
    return
end
assert(db.User_42.profile.tier==2 and db.User_42.owner)
tick(1.1) -- Flush the periodic wallet update before comparing the saved balance.
local coins=me:GetAttribute("Coins")
players.PlayerRemoving:fire(me)
assert(not db.User_42.owner)
now+=60
players.PlayerAdded:fire(me)
assert(me:GetAttribute("Coins")==coins and me:GetAttribute("WingTier")==2)
assert(me:GetAttribute("Trained")==1 and me:GetAttribute("TrainingProgress")==50)
assert(me:GetAttribute("UpgradeLaunch")==1 and me:GetAttribute("BestHeight")>45)
assert(me:GetAttribute("Perch1")==1 and me:GetAttribute("AutoEquip")==false)
-- Returning collectors keep their discoveries. Guests cannot operate or
-- deliver on someone else's plot, even with a valid personal revision.
assert(me:GetAttribute("Owned1")==1 and me:GetAttribute("HomePlot")==1)
local function join(id)
    local guest=new("Player",players,"Guest"..id)
    guest.values.UserId=id
    table.insert(online,guest)
    players.PlayerAdded:fire(guest)
    return guest
end
local function leave(guest)
    players.PlayerRemoving:fire(guest)
    table.remove(online,table.find(online,guest))
    guest.Parent=nil
end
local other=join(43)
local avatar=new("Model",world)
other.values.Character=avatar
local body=new("Humanoid",avatar)
body.Health,body.Sit,body.FloorMaterial=100,false,Enum.Material.Grass
local torso=new("Part",avatar,"HumanoidRootPart")
local mine=life.plot(V.zero,1)
local theirs=life.plot(V.zero,2)
assert(other:GetAttribute("HomePlot")==2)
torso.Position=theirs+V.new(0,3,0)
avatar:SetAttribute("Carrying",3)
tick(1)
assert(other:GetAttribute("Income")==25 and me:GetAttribute("Income")==5)
gui.SkyboundHUD.Flock.Activated:fire()
card.Visit.Activated:fire()
local directory=content.Directory
directory.Host_43.Visit.Activated:fire()
assert(not panel.Enabled and (root.Position-theirs).Magnitude<20)
world.CurrentCamera.CFrame=r.CFrame.new(root.Position)
tick(1.2)
local function promptCount(garden)
    local n=0
    for _,p in garden:GetDescendants() do if p:IsA("ProximityPrompt") then n+=1 end end
    return n
end
assert(promptCount(world.Garden_43)==1 and promptCount(world.Garden_42)==7)
-- Wild parrots near the shared plaza have a nameplate. Perched parrots do not.
local function perchedParrot()
    for _,obj in world.SkyboundVisuals:GetChildren() do
        if obj.Name=="翡翠鹦鹉" and not obj.Body:FindFirstChildOfClass("BillboardGui") then return obj end
    end
end
assert(perchedParrot())
local rev=me:GetAttribute("HomeRevision")
shared.ManageHome:FireServer(rev,"remove",1)
assert(me:GetAttribute("HomeRevision")==rev and other:GetAttribute("Income")==25)
char:SetAttribute("Carrying",2)
tick(1.2)
shared.VisitHome:FireServer("Hub")
assert(char:GetAttribute("Carrying")==2 and (root.Position-theirs).Magnitude<20)
shared.Release:FireServer()
tick(1.2)
assert(me:GetAttribute("Owned2")==0)
hum.FloorMaterial=Enum.Material.Air
shared.VisitHome:FireServer(me)
assert((root.Position-theirs).Magnitude<20)
hum.FloorMaterial=Enum.Material.Grass
tick(1.2)
gui.SkyboundHUD.Flock.Activated:fire()
card.Visit.Activated:fire()
leave(other)
tick(1.2)
assert(not directory:FindFirstChild("Host_43") and not world:FindFirstChild("Garden_43"))
assert(not perchedParrot())
local replacement=join(44)
assert(replacement:GetAttribute("HomePlot")==2 and replacement:GetAttribute("Income")==0)
shared.VisitHome:FireServer(other)
assert(card.Hint.Text:find("基地主人已离开"))
tick(1.2)
directory.Mine.Activated:fire()
assert(not panel.Enabled and (root.Position-mine).Magnitude<20)
char:SetAttribute("Carrying",1)
tick(1.2)
assert(me:GetAttribute("Owned1")==2 and not discoveries[2][2])
for kind=2,#life.Species do
    char:SetAttribute("Carrying",kind)
    tick(0.3)
    assert(discoveries[kind+1][2])
end
gui.SkyboundHUD.Flock.Activated:fire()
card.Book.Activated:fire()
assert(content.Collection.Summary.Text:find("全图鉴达成"))
assert(content.Collection.Entry1.Count.Text:find("2 只"))
card.Visit.Activated:fire()
directory.Hub.Activated:fire()
assert(not panel.Enabled and root.Position.Magnitude<20)
leave(replacement)
local guests={}
for i=2,60 do
    local guest=join(100+i)
    assert(guest:GetAttribute("HomePlot")==i)
    local layout=env.require(shared.BaseLayout)
    for j=1,i-1 do
        local center=life.plot(V.zero,i)
        if i<=layout.Count then
            assert(layout.inside(center,i) and not layout.inside(center,j))
        else
            assert((center-life.plot(V.zero,j)).Magnitude>58)
        end
    end
    local character=new("Model",world)
    guest.values.Character=character
    local person=new("Humanoid",character)
    person.Health,person.Sit,person.FloorMaterial=100,false,Enum.Material.Grass
    local part=new("Part",character,"HumanoidRootPart")
    part.Position,part.CFrame=V.new(0,3,0),r.CFrame.identity
    table.insert(guests,guest)
end
world.CurrentCamera.CFrame=r.CFrame.identity
local function checkCrowd(expected)
    local wings=0
    for _,obj in world.SkyboundVisuals:GetDescendants() do
        if obj.Name=="Wings" then wings+=1 end
    end
    assert(wings==expected,"Unexpected wing count "..wings)
end
tick(1.2)
checkCrowd(11)
me:SetAttribute("Lite",true)
tick(0.2)
checkCrowd(5)
me:SetAttribute("Lite",false)
gui.SkyboundHUD.Flock.Activated:fire()
card.Visit.Activated:fire()
assert(directory:FindFirstChild("Host_160") and content.CanvasSize.Y.Offset>4000)
directory.Host_160.Visit.Activated:fire()
assert((root.Position-life.plot(V.zero,60)).Magnitude<20)
world.CurrentCamera.CFrame=r.CFrame.new(root.Position)
tick(1.2)
assert(world:FindFirstChild("Garden_160") and not world:FindFirstChild("Garden_42"))
shared.VisitHome:FireServer("Hub")
assert(root.Position.Magnitude<20)
world.CurrentCamera.CFrame=r.CFrame.identity
for _,guest in guests do leave(guest) end
print("Multiplayer OK: 60 plots, visiting, ownership, departure, reuse, collection and duplicates")
-- Verify the extra pages through their real GUI and server handlers.
tick(1)
gui.SkyboundHUD.Mission.Activated:fire()
assert(content.Rewards.Visible)
local money=me:GetAttribute("Coins")
content.Rewards.Daily.Activated:fire()
assert(me:GetAttribute("Coins")==money+80)
tick(0.6)
assert(not content.Rewards.Daily.Interactable)
local dailyDay=me:GetAttribute("ClaimDay")
shared.Perks:FireServer(me:GetAttribute("HomeRevision"),"daily")
assert(me:GetAttribute("ClaimDay")==dailyDay and me:GetAttribute("Streak")==1)
card.Store.Activated:fire()
for i,item in expedition.Goods do
    tick(0.6)
    content.Store:WaitForChild("Item"..i).Toggle.Activated:fire()
    assert(me:GetAttribute(item[1])==true,item[1])
end
tick(301)
assert(me:GetAttribute("GiftDay")==me:GetAttribute("Day") and me:GetAttribute("Bonus2"))
content.Store.Mute.Activated:fire()
content.Store.Lite.Activated:fire()
tick(0.6)
assert(me:GetAttribute("Muted") and me:GetAttribute("Lite"))
card.Close.Activated:fire()
gui.SkyboundHUD.Explore.Activated:fire()
assert(me:GetAttribute("Explore"))
char:SetAttribute("Launched",true)
char:SetAttribute("LaunchTier",2)
hum.FloorMaterial=Enum.Material.Air
root.Position=life.path(34,now+0.1,V.zero)
tick(0.1)
assert(not char:GetAttribute("Carrying") and me:GetAttribute("PostWing"))
tick(0.6)
gui.SkyboundHUD.Explore.Activated:fire()
assert(not me:GetAttribute("Explore"))
root.Position=life.path(34,now+0.1,V.zero)
tick(0.1)
assert(char:GetAttribute("Carrying")==28)
shared.Release:FireServer()
-- Catch an actual creature on each new route, fly back across a zone
-- boundary and release. The local player is alone at these heights.
for index=37,#life.Paths do
    local kind=life.Paths[index][1]
    local zone=life.Species[kind].wingTheme
    root.Position=life.path(index,now+0.75,V.zero)
    world.CurrentCamera.CFrame=r.CFrame.new(root.Position)
    tick(0.75)
    assert(char:GetAttribute("Carrying")==kind)
    local visuals=world.SkyboundVisuals
    local marker=({"Honey","Spar","Petal","Thunder","Halo"})[zone]
    assert(visuals.Wings.Fan:FindFirstChild(marker))
    root.Position=V.new(0,if zone==1 then 540 else 140,0)
    world.CurrentCamera.CFrame=r.CFrame.new(root.Position)
    tick(0.4)
    assert(visuals.Wings.Fan:FindFirstChild(marker))
    shared.Release:FireServer()
    tick(0.1)
    assert(not char:GetAttribute("Carrying") and not visuals.Wings.Fan:FindFirstChild(marker))
end
hum.FloorMaterial=Enum.Material.Grass
root.Position=expedition.Islands[1][2]+V.new(0,3,0)
tick(0.1)
assert(me:GetAttribute("Step")==7 and me:GetAttribute("Owned8")==2)
for i,island in expedition.Islands do
    root.Position=island[2]+V.new(0,3,0)
    world.CurrentCamera.CFrame=r.CFrame.new(root.Position)
    tick(0.2)
    assert(me:GetAttribute("Peak")==i)
end
print("Demo session OK: 10 islands, quests, daily, online gift, 6 shop toggles, exploration, high capture")
local art=env.require(shared.Plumage)
local function sameColor(a,b)
    return math.abs(a.R-b.R)+math.abs(a.G-b.G)+math.abs(a.B-b.B)<0.01
end
for id,s in life.Species do
    local rank,tint=art.quality(id)
    for _,shiny in {false,true} do
        local bird,step,top=art.pet(world,id,0.91,shiny)
        step(r.CFrame.identity,now,false)
        step(r.CFrame.identity,now,true)
        assert(bird.Name==s.name and bird:FindFirstChild("Body"))
        if s.creature then
            assert(top and top>1 and bird:FindFirstChild("Eye"))
        else
            assert(bird:FindFirstChild("Wing"))
        end
        assert(not bird.Body:FindFirstChildOfClass("SpecialMesh"))
        assert(bird.Body.MaterialVariant=="Skybound_Studs_Trim")
        assert((bird:FindFirstChild("Starlight")~=nil)==shiny)
        assert((bird:FindFirstChild("Heart")~=nil)==(rank>=3))
        if rank>=3 then assert(sameColor(bird.Heart.Color,tint)) end
        bird:Destroy()
    end
end
for tier=1,#life.Wings do
    for _,lite in {false,true} do
        local wings,step=art.wings(world,tier,true,lite,lite)
        local fan=wings.Fan
        local sail=fan:FindFirstChild("Sail")
        if tier==5 or tier==7 then
            assert(sail and sail.Shape==Enum.PartType.Wedge and fan:FindFirstChild("Rib"))
        else
            assert(fan:FindFirstChild("FlightFeather"))
        end
        assert((fan:FindFirstChild("Wingtip")==nil)==lite)
        for zone,sky in expedition.Zones do
            local id=({1,4,13,19,30})[zone]
            local _,tint=art.quality(id)
            step(root,now,true,0.4,sky[1],id)
            assert(sameColor(fan.Plume.Color,sky[3]) and sameColor(fan.Gem.Color,tint))
        end
        step(root,now,false,0.4,199,nil)
        assert(sameColor(fan.Plume.Color,expedition.Zones[1][3]))
        assert(sameColor(fan.Gem.Color,lite and r.Color3.fromRGB(255,209,132) or life.Wings[tier].color))
        wings:Destroy()
        for zone,partName in {"Honey","Spar","Petal","Thunder","Halo"} do
            local id=30+zone*3
            local special,animate=art.wings(world,tier,false,lite,lite,life.Species[id].wingTheme)
            assert(special.Fan:FindFirstChild(partName))
            local _,tint=art.quality(id)
            animate(root,now,true,0.4,0,id)
            assert(sameColor(special.Fan.Gem.Color,tint))
            assert(sameColor(special.Fan.Plume.Color,expedition.Zones[1][3]))
            animate(root,now,false,0.4,2000,id)
            assert(sameColor(special.Fan.Plume.Color,expedition.Zones[5][3]))
            special:Destroy()
        end
    end
end
print("Plumage OK: 45 species, shiny variants, 5 carry themes, 8 tiers, lite and altitude")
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
