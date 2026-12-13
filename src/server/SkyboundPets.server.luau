local Players=game:GetService("Players")
local studio=game:GetService("RunService"):IsStudio()
local http=game:GetService("HttpService")
local shared=game:GetService("ReplicatedStorage"):WaitForChild("Skybound")
local life=require(shared:WaitForChild("SkyLife"))
local upgrades=require(shared:WaitForChild("Upgrades"))
local economy=require(script.Parent:WaitForChild("Economy"))
local Data=require(script.Parent:WaitForChild("SkyboundData"))
local home=workspace:WaitForChild("SkyboundCourse"):GetAttribute("Home")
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
local sessions={}
local shuttingDown=false
local function nowMs()
    return math.floor(workspace:GetServerTimeNow()*1000)
end
local available,store=pcall(function()
    return game:GetService("DataStoreService"):GetDataStore(studio and "Skybound_Studio_v1" or "Skybound_v1")
end)
local data=available and Data.new(store,os.time,task.wait)

local function wallet(player,p)
    player:SetAttribute("Coins",p.coins)
    player:SetAttribute("Feathers",p.feathers)
    for i,uid in p.slots do
        local pet=p.pets[uid]
        player:SetAttribute("Progress"..i,pet and math.floor(pet.ms/1000) or nil)
    end
end

local function publish(player,s)
    local p=s.profile
    wallet(player,p)
    for key,level in p.levels do player:SetAttribute("Upgrade"..key,level) end
    for i,uid in p.slots do
        local pet=p.pets[uid]
        player:SetAttribute("Perch"..i,pet and pet.kind or nil)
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
    local ok,reason=data.save(player.UserId,s.token,s.profile,final)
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
        player:SetAttribute("SaveState","saved")
    end
end

local function finish(player)
    local s=sessions[player]
    if not s or s.closing then return end
    s.closing=true
    if not s.profile then return end -- start() releases late loads.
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
        warn("Skybound Studio: 存档服务不可用，仅本局练习，不写入存档")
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
release.OnServerEvent:Connect(function(player)
    local model=player.Character
    local s=active(player)
    if not s or not model or not model:GetAttribute("Carrying") then return end
    s.releaseUntil=workspace:GetServerTimeNow()+0.6
    model:SetAttribute("Carrying",nil)
end)
local function authorize(player)
    local s=active(player)
    if not s or os.clock()<s.nextAction then return end
    s.nextAction=os.clock()+0.25
    return s
end
buy.OnServerEvent:Connect(function(player,key,expected)
    if type(key)~="string" or not upgrades.Items[key] or type(expected)~="number" then return end
    local s=authorize(player)
    if not s then return end
    if not upgrades.near(player,home) then buy:FireClient(player,key,"far") return end
    settle(player,s)
    local status,level,cost=economy.buy(s.profile,key,expected)
    if status=="ok" then publish(player,s) end
    buy:FireClient(player,key,status,level,cost)
end)
manage.OnServerEvent:Connect(function(player,revision,action,slot,kind)
    if type(action)~="string" or type(revision)~="number" then return end
    local s=authorize(player)
    if not s then return end
    if not life.atHome(player,home) then manage:FireClient(player,"far") return end
    if s.revision~=revision then manage:FireClient(player,"changed") return end
    settle(player,s)
    local status=economy.manage(s.profile,action,slot,kind)
    if status=="ok" then publish(player,s) end
    manage:FireClient(player,status,action,s.profile.tier)
end)

local function update(player,session,now)
    local p=session.profile
    if now*1000-session.tickAt>=1000 then settle(player,session) end
    if not session.practice and os.clock()>=session.saveAt and not session.saving then
        session.saveAt=os.clock()+60
        task.spawn(save,player,session,false)
    end
    local model=player.Character
    local hum=model and model:FindFirstChildOfClass("Humanoid")
    local root=model and model:FindFirstChild("HumanoidRootPart")
    if not root or not hum or hum.Health<=0 or hum.Sit then return end
    local pos=root.Position
    local offset=pos-home
    if model:GetAttribute("Launched") then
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
            economy.deliver(p,carrying)
            session.counts[carrying]+=1
            publish(player,session)
            feedback:FireClient(player,carrying,table.find(p.slots,#p.pets))
        end
        return
    end
    if now < (session.releaseUntil or 0) or not model:GetAttribute("Launched")
        or offset.Y < 22 or hum.FloorMaterial ~= Enum.Material.Air then return end
    local radius = upgrades.value(player,"Radius")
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
        model:SetAttribute("Carrying",life.Paths[nearest][1])
    end
end

while task.wait(0.05) do
    local now=workspace:GetServerTimeNow()
    for player,session in sessions do
        if active(player) then update(player,session,now) end
    end
end
