local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Skybound")
local life = require(shared:WaitForChild("SkyLife"))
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
    sessions[player] = {slots={}, tickAt=workspace:GetServerTimeNow()}
    for key,value in {Coins=0, Income=0, Delivered=0, WingTier=1} do
        player:SetAttribute(key,value)
    end
end
Players.PlayerAdded:Connect(start)
Players.PlayerRemoving:Connect(function(player) sessions[player] = nil end)
for _, player in Players:GetPlayers() do start(player) end

local function bank(player, session, species, now)
    local slots = session.slots
    table.insert(slots,species)
    table.sort(slots,function(a,b)
        return life.Species[a].income > life.Species[b].income
    end)
    -- Keep the strongest three active. Species counts include all deliveries.
    if #slots > life.Slots then table.remove(slots) end
    local rate = 0
    for i,id in slots do
        player:SetAttribute("Perch"..i,id)
        rate += life.Species[id].income
    end
    if player:GetAttribute("Income") == 0 then session.tickAt = now end
    local count = player:GetAttribute("Delivered")+1
    local key = "Owned"..species
    player:SetAttribute(key,(player:GetAttribute(key) or 0)+1)
    player:SetAttribute("Income",rate)
    player:SetAttribute("WingTier",life.tier(count))
    player:SetAttribute("LastSpecies",species)
    player:SetAttribute("Delivered",count)
end

local function update(player, session, now)
    local seconds = math.floor(now-session.tickAt)
    if seconds >= 1 then
        session.tickAt += seconds
        local rate = player:GetAttribute("Income")
        if rate > 0 then player:SetAttribute("Coins",player:GetAttribute("Coins")+rate*seconds) end
    end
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
    local nearest, best = nil, life.Radius
    for i,path in life.Paths do
        if math.abs(path[2].Y-offset.Y) <= life.Radius+2 and (wild:GetAttribute("Until"..i) or 0) <= now then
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
