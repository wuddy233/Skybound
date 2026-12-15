local Players=game:GetService("Players")
local studio=game:GetService("RunService"):IsStudio()
local http=game:GetService("HttpService")
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Skybound")
local studs=require(shared:WaitForChild("ClassicStuds"))
local life=require(shared:WaitForChild("SkyLife"))
local upgrades=require(shared:WaitForChild("Upgrades"))
local economy=require(script.Parent:WaitForChild("Economy"))
local Data=require(script.Parent:WaitForChild("SkyboundData"))
local home=workspace:WaitForChild("SkyboundCourse"):GetAttribute("Home")
-- The editor shows a sample circuit. Each player draws the tier they own.
local preview=workspace:FindFirstChild("AirCurrentPreview")
if preview then preview:Destroy() end
local function create(class,name)
    local obj=Instance.new(class)
    obj.Name,obj.Parent=name,shared
    return obj
end
local wild=create("Folder","Wild")
local release=create("RemoteEvent","Release")
local buy=create("RemoteEvent","BuyUpgrade")
local manage=create("RemoteEvent","ManageHome")
local feedback=create("RemoteEvent","Reward")
local visit=create("RemoteEvent","VisitHome")
local perks=create("RemoteEvent","Perks")
local debugRules=studio and require(shared:WaitForChild("DebugRules"))
local expedition=require(shared:WaitForChild("Expedition"))
local ring=require(shared:WaitForChild("WindRing"))
local train=create("RemoteEvent","Train")
local sessions={}
local function today()
    return math.floor(os.time()/86400)+1
end
local layout=require(shared:WaitForChild("BaseLayout"))
local plots={}
-- Keep empty foundations until shutdown so guests never lose their footing.
local foundations=Instance.new("Folder")
foundations.Name,foundations.Parent="SkyboundHomes",workspace
local function claimPlot(player)
    local index=1
    while plots[index] do index+=1 end
    local name="Plot"..index
    if index>layout.Count and not foundations:FindFirstChild(name) then
        local center=life.plot(home,index)
        local island=Instance.new("Model")
        island.Name=name
        island.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
        local function layer(y,diameter,depth,color,solid,material)
            local p=Instance.new("Part")
            p.Shape,p.Size=Enum.PartType.Cylinder,Vector3.new(depth,diameter,diameter)
            p.CFrame=CFrame.new(center+Vector3.yAxis*y)*CFrame.Angles(0,0,math.pi/2)
            p.Material,p.Color=material,color
            p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,solid,false,solid
            studs.apply(p,solid and "Meadow" or material==Enum.Material.Slate and "Rock" or "Block")
            p.Parent=island
        end
        layer(-0.8,58,1.6,Color3.fromRGB(75,156,139),true,Enum.Material.Grass)
        layer(-1.8,58.4,0.4,Color3.fromRGB(103,237,205),false,Enum.Material.Neon)
        layer(-4,55,4,Color3.fromRGB(40,70,93),false,Enum.Material.Slate)
        layer(-7.5,44,3,Color3.fromRGB(26,48,74),false,Enum.Material.Slate)
        island.Parent=foundations
    end
    if index<=layout.Count then
        workspace:SetAttribute("SkyPlot"..index,player.UserId)
    end
    plots[index]=player
    player:SetAttribute("HomePlot",index)
    return index
end
local shuttingDown=false
local function nowMs()
    return math.floor(workspace:GetServerTimeNow()*1000)
end
local offline=studio and workspace:GetAttribute("SkyboundOffline")
local available,store=pcall(function()
    if offline then return nil end
    return game:GetService("DataStoreService"):GetDataStore(studio and "Skybound_Studio_v1" or "Skybound_v1")
end)
local data=available and store and Data.new(store,os.time,task.wait)

local function wallet(player,p)
    player:SetAttribute("Coins",p.coins)
    player:SetAttribute("Feathers",p.feathers)
    for i,uid in p.slots do
        local pet=p.pets[uid]
        player:SetAttribute("Progress"..i,pet and math.floor(pet.ms/1000) or nil)
    end
end

local function trainingStats(player,p)
    player:SetAttribute("Trained",math.floor(p.training/ring.units))
    player:SetAttribute("TrainingProgress",math.floor(p.training%ring.units*100/ring.units))
end
local function publish(player,s)
    local p=s.profile
    trainingStats(player,p)
    economy.guide(p,s.counts)
    economy.refresh(p)
    local j=p.journal
    for _,item in expedition.Goods do player:SetAttribute(item[1],j[item[1]]) end
    player:SetAttribute("Step",j.step)
    player:SetAttribute("Peak",j.highest)
    player:SetAttribute("Streak",j.streak)
    player:SetAttribute("ClaimDay",j.day)
    player:SetAttribute("GiftDay",j.giftDay)
    player:SetAttribute("PostWing",j.postWing)
    for i=1,2 do
        local pet=p.pets[p.bonus[i]]
        player:SetAttribute("Bonus"..i,pet and pet.kind or nil)
    end
    wallet(player,p)
    for key,level in p.levels do player:SetAttribute("Upgrade"..key,level) end
    for i,uid in p.slots do
        local pet=p.pets[uid]
        player:SetAttribute("Perch"..i,pet and pet.kind or nil)
        player:SetAttribute("Shiny"..i,pet and pet.shiny or false)
        player:SetAttribute("BirdId"..i,pet and uid or nil)
    end
    for id,count in s.counts do player:SetAttribute("Owned"..id,count) end
    player:SetAttribute("AutoEquip",p.auto)
    player:SetAttribute("Income",economy.income(p))
    player:SetAttribute("Delivered",#p.pets)
    player:SetAttribute("WingTier",p.tier)
    player:SetAttribute("BestHeight",p.best)
    s.revision+=1
    player:SetAttribute("HomeRevision",s.revision)
end

local function settle(player,s)
    local now=nowMs()
    if now<=s.tickAt then return end
    economy.advance(s.profile,now-s.tickAt)
    s.tickAt=now
    wallet(player,s.profile)
end

local function save(player,s,final)
    if s.practice or s.lost then return end
    while s.saving do task.wait() end
    if s.lost or (s.closing and not final) then return end
    s.saving=true
    -- Continue renewing/releasing the lease, but never persist sandbox progress.
    local ok,reason=data.save(player.UserId,s.token,s.beforeDebug or s.profile,final)
    s.saving=false
    if not ok then
        warn("Skybound save",player.UserId,reason)
        s.lost=reason=="lost" or reason=="invalid"
        if not s.closing then
            player:SetAttribute("SaveState","retry")
            s.saveAt=os.clock()+15
            if s.lost then player:Kick("存档已在其他服务器打开或无法校验，请重新加入。") end
        end
    elseif not s.closing then
        player:SetAttribute("SaveState",s.beforeDebug and "practice" or "saved")
    end
end

local function stopTraining(player,s)
    local state=s.training
    if not state then return end
    s.training=nil
    s.rejoinAt=os.clock()+.35
    trainingStats(player,s.profile)
    state.model:SetAttribute("TrainingStart",nil)
    state.model:SetAttribute("TrainingFrom",nil)
end
local function finish(player)
    local s=sessions[player]
    if not s or s.closing then return end
    s.closing=true
    if not s.profile then return end -- start() releases late loads.
    stopTraining(player,s)
    if s.plot<=layout.Count then workspace:SetAttribute("SkyPlot"..s.plot,nil) end
    plots[s.plot]=nil
    player:SetAttribute("HomePlot",nil)
    settle(player,s)
    save(player,s,true)
    sessions[player]=nil
end

local function start(player)
    if sessions[player] or shuttingDown or player.Parent~=Players then return end
    local s={token=http:GenerateGUID(false),nextAction=0,revision=0,counts=table.create(#life.Species,0)}
    sessions[player]=s
    player:SetAttribute("SaveState","loading")
    local p,reason
    if data then p,reason=data.load(player.UserId,s.token) else reason="offline" end
    if not p and studio and reason=="offline" then
        p,s.practice=economy.new(),true
        if not offline then warn("Skybound Studio: 存档服务不可用，仅本局练习，不写入存档") end
    end
    if s.closing or shuttingDown or player.Parent~=Players then
        if p and not s.practice then data.save(player.UserId,s.token,p,true) end
        sessions[player]=nil
        return
    end
    if not p then
        sessions[player]=nil
        player:Kick(reason=="busy" and "上一局还在保存，请稍后重新加入。" or "读取存档失败，未覆盖进度，请稍后重新加入。")
        return
    end
    for _,pet in p.pets do s.counts[pet.kind]+=1 end
    s.profile,s.tickAt,s.saveAt=p,nowMs(),os.clock()+math.random(48,64)
    s.joined=os.clock()
    s.plot=claimPlot(player)
    player:SetAttribute("Day",today())
    player:SetAttribute("GiftWait",300)
    player:SetAttribute("FlightSeconds",0)
    publish(player,s)
    player:SetAttribute("SaveState",s.practice and "practice" or "ready")
end
Players.PlayerAdded:Connect(start)
Players.PlayerRemoving:Connect(finish)
for _,player in Players:GetPlayers() do task.spawn(start,player) end
game:BindToClose(function()
    shuttingDown=true
    for player in sessions do task.spawn(finish,player) end
    while next(sessions) do task.wait(0.1) end
end)

local function active(player)
    local s=sessions[player]
    if s and s.profile and not s.closing and not s.lost then return s end
end
-- Only the server picks an entry point and awards elapsed training time.
train.OnServerEvent:Connect(function(player,action)
    local s=active(player)
    if not s then return end
    if s.training then
        if action==s.training.phase then stopTraining(player,s) end
        return
    end
    if action~="join" or os.clock()<(s.rejoinAt or 0) then return end
    s.rejoinAt=os.clock()+.3
    local model=player.Character
    local hum=model and model:FindFirstChildOfClass("Humanoid")
    local root=model and model:FindFirstChild("HumanoidRootPart")
    if not root or not hum or hum.Health<=0 or hum.Sit or model:GetAttribute("Carrying") then return end
    local p=root.Position-home
    local phase,deck=ring.entry(p,1.5)
    if not phase or (not deck and hum.FloorMaterial~=Enum.Material.Air) then return end
    if economy.train(s.profile,0) then train:FireClient(player,"full") return end
    local now=workspace:GetServerTimeNow()
    local start=deck and now+ring.approach or now-phase
    s.training={model=model,last=math.floor(now*1000),issued=now,phase=start,from=deck and p or nil}
    s.lastFlight=nil
    model:SetAttribute("Launched",true)
    model:SetAttribute("TrainingFrom",s.training.from)
    model:SetAttribute("TrainingStart",start)
end)

local function updateTraining(player,s,now)
    local state=s.training
    local model=player.Character
    local root=model and model:FindFirstChild("HumanoidRootPart")
    local hum=model and model:FindFirstChildOfClass("Humanoid")
    if model~=state.model or not root or not hum or hum.Health<=0 or hum.Sit
        or model:GetAttribute("Carrying") or (now-state.issued>0.65 and hum.FloorMaterial~=Enum.Material.Air) then
        stopTraining(player,s)
        return
    end
    local phase=now-state.phase
    local expected=home+ring.sample(phase,state.from).Position
    local ms=math.floor(now*1000)
    local elapsed=ms-state.last
    state.last=ms
    if phase<0 then return end
    local delta=(root.Position-expected).Magnitude
    if delta>12 then
        -- Allow transit delay on the fast descent, without awarding time off the path.
        local lag=math.min(.29,player:GetNetworkPing()+.07)
        if (root.Position-home-ring.at(phase-lag).Position).Magnitude>10 then
            state.missedAt=state.missedAt or now
            if now-state.issued>.72 and now-state.missedAt>.32 then stopTraining(player,s) end
            return
        end
    end
    state.missedAt=nil
    if elapsed<=0 then return end
    local p=s.profile
    local full=economy.train(p,math.min(elapsed,500))
    if full or ms>=(state.syncAt or 0) then
        state.syncAt=ms+250
        trainingStats(player,p)
    end
    if full then
        stopTraining(player,s)
        train:FireClient(player,"full")
    end
end

if studio then
    local remote=create("RemoteEvent","StudioDebug")
    remote.OnServerEvent:Connect(function(player,action,key,value,conditions)
        local s=active(player)
        local function reject(message)
            remote:FireClient(player,false,message)
        end
        if not s then return reject("请等待家园加载完成") end
        if os.clock()<(s.debugAt or 0) then return reject("操作过快，请稍后重试") end
        s.debugAt=os.clock()+0.15
        if action=="apply" then
            local rule,reason=debugRules.validate(key,value,conditions)
            if not rule then return reject(reason) end
            settle(player,s)
            if not s.beforeDebug then
                s.beforeDebug=economy.snapshot(s.profile)
                s.beforeCounts=table.clone(s.counts)
                s.rules={}
                player:SetAttribute("SaveState","practice")
            end
            local field=debugRules.items[key].profile
            if field then
                s.profile[field]=rule.value
                if field=="tier" then economy.train(s.profile,0) end
                publish(player,s)
            else
                s.rules[key]=rule
            end
        elseif action=="remove" and s.rules and s.rules[key] then
            s.rules[key]=nil
        elseif action=="reset" and s.beforeDebug then
            s.rules={}
            s.profile=economy.snapshot(s.beforeDebug)
            s.counts=table.clone(s.beforeCounts)
            s.tickAt=nowMs()
            publish(player,s)
        else
            return reject("没有可清除的规则")
        end
        remote:FireClient(player,true,action,s.rules)
    end)
end
release.OnServerEvent:Connect(function(player)
    local model=player.Character
    local s=active(player)
    if not s or not model or not model:GetAttribute("Carrying") then return end
    s.releaseUntil=workspace:GetServerTimeNow()+0.6
    model:SetAttribute("Carrying",nil)
    model:SetAttribute("Radiant",nil)
end)
local function authorize(player)
    local s=active(player)
    if not s or os.clock()<s.nextAction then return end
    s.nextAction=os.clock()+0.25
    return s
end
perks.OnServerEvent:Connect(function(player,revision,action,index)
    local s=authorize(player)
    if not s or s.revision~=revision then return end
    if action=="explore" then
        player:SetAttribute("Explore",not player:GetAttribute("Explore"))
        return
    end
    settle(player,s)
    if economy.action(s.profile,action,index,today(),os.clock()-s.joined) then
        publish(player,s)
        perks:FireClient(player,action)
    else
        perks:FireClient(player,"invalid")
    end
end)
-- Only resolve live owners on the server. Never accept a position from a client.
visit.OnServerEvent:Connect(function(player,target)
    local s=active(player)
    if not s or os.clock()<(s.travelAt or 0) then return end
    if s.training then visit:FireClient(player,"training") return end
    s.travelAt=os.clock()+1
    local model=player.Character
    local hum=model and model:FindFirstChildOfClass("Humanoid")
    local root=model and model:FindFirstChild("HumanoidRootPart")
    if not root or not hum or hum.Health<=0 or hum.Sit or hum.FloorMaterial==Enum.Material.Air
        or model:GetAttribute("Carrying") then
        visit:FireClient(player,"blocked")
        return
    end
    local center=home
    local landed
    if target~="Hub" then
        local owner=active(target)
        if not owner then visit:FireClient(player,"gone") return end
        center=life.plot(home,owner.plot)
        if owner.plot<=layout.Count then
            local spawn=center+Vector3.new(0,4,0)
            landed=CFrame.lookAt(spawn,home+Vector3.new(0,4,0))
        end
    end
    model:SetAttribute("Launched",nil)
    root.AssemblyLinearVelocity,root.AssemblyAngularVelocity=Vector3.zero,Vector3.zero
    model:PivotTo(landed or CFrame.new(center+Vector3.new(0,4,14)))
    visit:FireClient(player,"ok")
end)
buy.OnServerEvent:Connect(function(player,key,expected)
    if type(key)~="string" or not upgrades.Items[key] or type(expected)~="number" then return end
    local s=authorize(player)
    if not s then return end
    if s.training or not upgrades.near(player,home) then buy:FireClient(player,key,"far") return end
    settle(player,s)
    local status,level,cost=economy.buy(s.profile,key,expected)
    if status=="ok" then publish(player,s) end
    buy:FireClient(player,key,status,level,cost)
end)
manage.OnServerEvent:Connect(function(player,revision,action,slot,kind)
    if type(action)~="string" or type(revision)~="number" then return end
    local s=authorize(player)
    if not s then return end
    if s.training or not life.atHome(player,home) then manage:FireClient(player,"far") return end
    if s.revision~=revision then manage:FireClient(player,"changed") return end
    settle(player,s)
    local status=economy.manage(s.profile,action,slot,kind)
    if status=="ok" then publish(player,s) end
    manage:FireClient(player,status,action,s.profile.tier)
end)

local function update(player,session,now)
    local p=session.profile
    if now*1000-session.tickAt>=1000 then
        settle(player,session)
        local seconds=math.floor(os.clock()-session.joined)
        local day=today()
        player:SetAttribute("Day",day)
        player:SetAttribute("GiftWait",math.max(0,300-seconds))
        if p.journal.Auto and economy.action(p,"gift",nil,day,seconds) then
            publish(player,session)
            perks:FireClient(player,"gift")
        elseif p.journal.step==3 and p.feathers>0 then
            publish(player,session)
        end
    end
    if not session.practice and os.clock()>=session.saveAt and not session.saving then
        session.saveAt=os.clock()+60
        task.spawn(save,player,session,false)
    end
    if session.training then
        updateTraining(player,session,now)
        return
    end
    local model=player.Character
    local hum=model and model:FindFirstChildOfClass("Humanoid")
    local root=model and model:FindFirstChild("HumanoidRootPart")
    if not root or not hum or hum.Health<=0 or hum.Sit then return end
    local pos=root.Position
    local offset=pos-home
    local airborne=hum.FloorMaterial==Enum.Material.Air
    local launched=model:GetAttribute("Launched")
    -- Direct ascent and pad launches share tutorial, navigation and capture rules.
    if airborne and (not launched or session.grounded) and root.AssemblyLinearVelocity.Y>1 then
        model:SetAttribute("LaunchTier",p.tier)
        model:SetAttribute("Launched",true)
        launched=true
    end
    session.grounded=not airborne
    local flying=launched and airborne
    if flying and session.lastFlight then
        session.flight=(session.flight or 0)+math.min(0.25,now-session.lastFlight)
        local seconds=math.floor(session.flight)
        if seconds~=session.shown then
            session.shown=seconds
            player:SetAttribute("FlightSeconds",seconds)
        end
    end
    session.lastFlight=flying and now or nil
    if launched then
        local landing=not flying and expedition.landing(offset)
        local j=p.journal
        if landing and (landing>j.highest or (landing==1 and not j.landed))
            or j.step==0 or (j.step==1 and model:GetAttribute("Carrying")) then
            economy.guide(p,session.counts,true,model:GetAttribute("Carrying"),landing)
            publish(player,session)
        end
        if p.tier>1 and not j.postWing and model:GetAttribute("LaunchTier")==p.tier then
            j.postWing=true
            player:SetAttribute("PostWing",true)
        end
        local height=math.round(offset.Y-hum.HipHeight-root.Size.Y*0.5)
        if height>p.best and height<100000 then
            p.best=height
            player:SetAttribute("BestHeight",height)
        end
    end
    local carrying=model:GetAttribute("Carrying")
    if carrying then
        if life.atHome(player,home) then
            model:SetAttribute("Carrying",nil)
            model:SetAttribute("Launched",nil)
            settle(player,session)
            local shiny=model:GetAttribute("Radiant")
            model:SetAttribute("Radiant",nil)
            economy.deliver(p,carrying,shiny)
            local deliveredId=#p.pets
            session.counts[carrying]+=1
            publish(player,session)
            feedback:FireClient(player,carrying,table.find(p.slots,deliveredId),session.counts[carrying]==1,shiny)
        end
        return
    end
    if player:GetAttribute("Explore") or now < (session.releaseUntil or 0) or not model:GetAttribute("Launched")
        or offset.Y < 22 or hum.FloorMaterial ~= Enum.Material.Air then return end
    local radius = upgrades.value(player,"Radius")
    if session.rules and session.rules.Radius then
        radius=debugRules.resolve(session.rules.Radius,radius,player,offset.Y-hum.HipHeight-root.Size.Y*0.5)
    end
    local nearest, best = nil, radius
    for i,path in life.Paths do
        if math.abs(path[2].Y-offset.Y) <= radius+2 and (wild:GetAttribute("Until"..i) or 0) <= now then
            local d = (life.path(i,now,home)-pos).Magnitude
            if d < best then nearest,best = i,d end
        end
    end
    if nearest then
        -- No yield between claiming the shared spawn and assigning its single carrier.
        wild:SetAttribute("Until"..nearest,now+life.Respawn)
        model:SetAttribute("Radiant",expedition.shiny(nearest,now,life.Paths[nearest][2].Y))
        model:SetAttribute("Carrying",life.Paths[nearest][1])
        if p.journal.step<2 then
            economy.guide(p,session.counts,true,true)
            publish(player,session)
        end
    end
end

while task.wait(0.05) do
    local now=workspace:GetServerTimeNow()
    for player,session in sessions do
        if active(player) then update(player,session,now) end
    end
end
