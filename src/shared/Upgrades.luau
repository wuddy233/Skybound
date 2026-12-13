local flight = require(script.Parent:WaitForChild("FlightConfig"))
local life = require(script.Parent:WaitForChild("SkyLife"))

local upgrades = {
    StationOffset = Vector3.new(-14, 0, 4),
    Range = 11,
    Order = {"Launch", "Speed", "Radius", "Regen", "Slots", "Training"},
    Items = {
        Launch = {name="蹦床高度", base=flight.LaunchHeight, step=30, price=150, limit=5, unit="studs"},
        Speed = {name="飞行速度", base=flight.Speed, step=3, price=300, limit=8, unit="studs/s"},
        Radius = {name="捕捉范围", base=life.Radius, step=1, price=500, limit=6, unit="studs"},
        Regen = {name="体力恢复", base=flight.Regen, step=5, price=800, limit=5, unit="点/秒"},
        Training = {name="气流训练", base=100, step=25, price=50, limit=4, unit="%"},
        Slots = {name="宠物生产栏", base=life.Slots, step=1, price=2500, limit=3, unit="栏"},
    },
}

function upgrades.level(player, key)
    return player:GetAttribute("Upgrade"..key) or 0
end

function upgrades.value(player, key)
    local item = upgrades.Items[key]
    return item.base + upgrades.level(player,key) * item.step
end

function upgrades.cost(key, level)
    local item = upgrades.Items[key]
    if level >= item.limit then return nil end
    return math.round(item.price * 1.65 ^ level)
end

function upgrades.near(player, home)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    return root ~= nil and humanoid ~= nil and humanoid.Health > 0
        and (root.Position - (home + upgrades.StationOffset)).Magnitude <= upgrades.Range
end

return upgrades
