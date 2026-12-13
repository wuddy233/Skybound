local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Skybound")
local life = require(shared:WaitForChild("SkyLife"))
local upgrades = require(shared:WaitForChild("Upgrades"))
local home = workspace:WaitForChild("SkyboundCourse"):GetAttribute("Home")
local wild = Instance.new("Folder")
wild.Name = "Wild"
wild.Parent = shared

local sessions = {}
local release = Instance.new("RemoteEvent")
release.Name = "Release"
release.Parent = shared
release.OnServerEvent:Connect(function(player)
    local model = player.Character
    local session = sessions[player]
    if not session or not model or not model:GetAttribute("Carrying") then return end
    session.releaseUntil = workspace:GetServerTimeNow() + 0.6
    model:SetAttribute("Carrying",nil)
end)
local function start(player)
    if sessions[player] then return end
    sessions[player] = {tickAt=workspace:GetServerTimeNow(), nextPurchase=0}
    for _,key in upgrades.Order do player:SetAttribute("Upgrade"..key,0) end
    for key,value in {Coins=0, Income=0, Delivered=0, WingTier=1} do
        player:SetAttribute(key,value)
    end
end
Players.PlayerAdded:Connect(start)
Players.PlayerRemoving:Connect(function(player) sessions[player] = nil end)
for _, player in Players:GetPlayers() do start(player) end

local function collect(player, session, now)
    local seconds = math.floor(now-session.tickAt)
    if seconds >= 1 then
        session.tickAt += seconds
        local rate = player:GetAttribute("Income")
        if rate > 0 then player:SetAttribute("Coins",player:GetAttribute("Coins")+rate*seconds) end
    end
end

local ranked = {}
for id in life.Species do table.insert(ranked,id) end
table.sort(ranked,function(a,b)
    return life.Species[a].income > life.Species[b].income
end)

-- Rebuild from ownership, so a newly purchased perch can use past deliveries.
local function fillPerches(player, session, now)
    local capacity = upgrades.value(player,"Slots")
    local used, rate = 0, 0
    for _,id in ranked do
        local owned = player:GetAttribute("Owned"..id) or 0
        for _=1,math.min(owned,capacity-used) do
            used += 1
            player:SetAttribute("Perch"..used,id)
            rate += life.Species[id].income
        end
        if used == capacity then break end
    end
    if player:GetAttribute("Income") == 0 then session.tickAt = now end
    player:SetAttribute("Income",rate)
end

local function bank(player, session, species, now)
    local count = player:GetAttribute("Delivered")+1
    local key = "Owned"..species
    player:SetAttribute(key,(player:GetAttribute(key) or 0)+1)
    fillPerches(player, session, now)
    player:SetAttribute("WingTier",life.tier(count))
    player:SetAttribute("LastSpecies",species)
    player:SetAttribute("Delivered",count)
end

local buy = Instance.new("RemoteEvent")
buy.Name = "BuyUpgrade"
buy.OnServerEvent:Connect(function(player,key,expected)
    local session = sessions[player]
    if not session or type(key) ~= "string" or not upgrades.Items[key] then return end
    if type(expected) ~= "number" or os.clock() < session.nextPurchase then return end
    session.nextPurchase = os.clock()+0.25
    if not upgrades.near(player,home) then buy:FireClient(player,key,"far") return end
    local level = upgrades.level(player,key)
    if expected ~= level then buy:FireClient(player,key,"changed") return end
    local cost = upgrades.cost(key,level)
    if not cost then buy:FireClient(player,key,"max") return end
    local now = workspace:GetServerTimeNow()
    collect(player,session,now)
    local coins = player:GetAttribute("Coins")
    if coins < cost then buy:FireClient(player,key,"poor") return end
    -- No yield between the balance check and the two authoritative writes.
    player:SetAttribute("Coins",coins-cost)
    player:SetAttribute("Upgrade"..key,level+1)
    if key == "Slots" then fillPerches(player,session,now) end
    buy:FireClient(player,key,"ok",level+1,cost)
end)
buy.Parent = shared

local function update(player, session, now)
    collect(player,session,now)
    local model = player.Character
    local hum = model and model:FindFirstChildOfClass("Humanoid")
    local root = model and model:FindFirstChild("HumanoidRootPart")
    if not root or not hum or hum.Health <= 0 or hum.Sit then return end
    local pos = root.Position
    local offset = pos-home
    local carrying = model:GetAttribute("Carrying")
    if carrying then
        if offset.Y > 0 and offset.Y < 8 and Vector2.new(offset.X,offset.Z).Magnitude <= life.HomeRadius
            and hum.FloorMaterial ~= Enum.Material.Air then
            model:SetAttribute("Carrying",nil)
            model:SetAttribute("Launched",nil)
            bank(player,session,carrying,now)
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
    local now = workspace:GetServerTimeNow()
    for player,session in sessions do update(player,session,now) end
end
