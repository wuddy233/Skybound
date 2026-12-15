-- Studio sandbox. Both sides evaluate the same bounded, declarative rules.
local flight = require(script.Parent:WaitForChild("FlightConfig"))
local upgrades = require(script.Parent:WaitForChild("Upgrades"))
local life = require(script.Parent:WaitForChild("SkyLife"))
local Rules = {}

Rules.order = {
    "Speed", "Climb", "Launch", "Glide", "Dive", "Regen",
    "ClimbCost", "GlideCost", "Radius", "Coins", "Feathers", "WingTier",
}
Rules.items = {
    Speed = {name="水平速度", min=0, max=300},
    Climb = {name="上升速度", min=0, max=250},
    Launch = {name="弹射高度", min=0, max=2000},
    Glide = {name="滑翔降速", min=0, max=150},
    Dive = {name="俯冲降速", min=0, max=300},
    Regen = {name="落地回体", min=0, max=1000},
    ClimbCost = {name="上升耗体", min=0, max=500},
    GlideCost = {name="滑翔耗体", min=0, max=500},
    Radius = {name="捕捉半径", min=0, max=250},
    Coins = {name="金币", min=0, max=100000000, profile="coins"},
    Feathers = {name="羽毛", min=0, max=1000000, profile="feathers"},
    WingTier = {name="羽翼阶数", min=1, max=#life.Wings, profile="tier"},
}
Rules.fields = {"Height", "WingTier", "Carrying", "Coins", "Feathers", "Trained"}
Rules.names = {Height="高度", WingTier="羽翼阶数", Carrying="携带宠物 (1/0)", Coins="金币", Feathers="羽毛", Trained="训练加成"}
Rules.operators = {">=", "<=", "=", ">", "<", "~="}
Rules.limit = 3
local compare = {
    [">="]=function(a,b) return a>=b end, ["<="]=function(a,b) return a<=b end,
    ["="]=function(a,b) return a==b end, ["~="]=function(a,b) return a~=b end,
    [">"]=function(a,b) return a>b end, ["<"]=function(a,b) return a<b end,
}

local function inRange(n, low, high)
    return type(n)=="number" and n>=low and n<=high
end

-- Copy only recognized fields. Never retain arbitrary tables from a remote.
function Rules.validate(key, value, conditions)
    local item = Rules.items[key]
    if not item then return nil, "未知参数" end
    if not inRange(value,item.min,item.max) then
        return nil, "请输入 "..item.min.." 到 "..item.max.." 之间的数值"
    end
    if item.profile and value%1~=0 then return nil, "资源和阶数必须是整数" end
    if type(conditions)~="table" then return nil, "条件格式错误" end
    local clean, count = {}, 0
    for i,c in conditions do
        if item.profile or not inRange(i,1,Rules.limit) or i%1~=0
            or type(c)~="table" or not Rules.names[c.field] or not compare[c.op]
            or not inRange(c.value,-1e9,1e9) then
            return nil, "请检查条件和阈值"
        end
        if c.field=="Carrying" and c.value~=0 and c.value~=1 then
            return nil, "携带宠物请填 1（有）或 0（无）"
        end
        clean[i] = {field=c.field, op=c.op, value=c.value}
        count+=1
    end
    for i=1,count do
        if not clean[i] then return nil, "条件序号错误" end
    end
    return {value=value, conditions=clean}
end

function Rules.base(player, key)
    if Rules.items[key].profile then return player:GetAttribute(key) or 0 end
    if upgrades.Items[key] then return upgrades.value(player,key) end
    return flight[key]
end

function Rules.read(player, height, field)
    if field=="Height" then return math.max(0,height) end
    if field=="Carrying" then
        return player.Character and player.Character:GetAttribute("Carrying") and 1 or 0
    end
    return player:GetAttribute(field) or 0
end

function Rules.resolve(rule, base, player, height)
    if not rule then return base, false end
    for _,c in rule.conditions do
        if not compare[c.op](Rules.read(player,height,c.field),c.value) then
            return base, false
        end
    end
    return rule.value, true
end

return Rules
