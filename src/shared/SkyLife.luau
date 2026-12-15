-- Shared flight paths. Clients draw these at server time; the server alone awards catches.
local rgb = Color3.fromRGB
local Life = {
    Radius = 14, Respawn = 12, HomeRadius = 28, Slots = 3,
    Species = {
        {name="蜜羽雀", color=rgb(255,162,48), accent=rgb(197,65,36), income=5, quality="普通", seconds=45},
        {name="晴空蓝鸟", color=rgb(60,191,255), accent=rgb(45,75,197), income=10, quality="优良", seconds=35},
        {name="翡翠鹦鹉", color=rgb(55,217,154), accent=rgb(0,114,113), income=25, quality="稀有", seconds=25},
        {name="暮光隼", color=rgb(194,144,255), accent=rgb(80,53,156), income=60, quality="史诗", seconds=18},
        {name="云冠灵鸟", color=rgb(255,233,151), accent=rgb(234,113,50), income=150, quality="传说", seconds=12},
    },
    Wings = {
        {name="初生羽翼", cost=0,   stamina=100,  color=rgb(51,220,211), dark=rgb(32,99,165)},
        {name="幼鸟羽翼", cost=1,   stamina=150,  color=rgb(126,147,255), dark=rgb(56,72,182)},
        {name="展翅羽翼", cost=5,   stamina=220,  color=rgb(105,232,165), dark=rgb(11,122,119)},
        {name="苍风羽翼", cost=15,  stamina=320,  color=rgb(163,231,255), dark=rgb(45,119,221)},
        {name="黄金羽翼", cost=40,  stamina=450,  color=rgb(255,188,52), dark=rgb(174,70,29)},
        {name="灵光羽翼", cost=100, stamina=650,  color=rgb(255,148,204), dark=rgb(180,55,152)},
        {name="星辰羽翼", cost=250, stamina=900,  color=rgb(193,142,255), dark=rgb(66,43,159)},
        {name="天空之翼", cost=600, stamina=1300, color=rgb(255,240,176), dark=rgb(71,167,233)},
    },
    -- Species, center relative to the home launch pad, orbit radius, angular velocity.
    Paths = {
        {1, Vector3.new(0,59,-19), 5, 1.1},
        {1, Vector3.new(-30,46,8), 9, 0.7},
        {1, Vector3.new(28,41,-5), 8, 0.8},
        {2, Vector3.new(0,96,-59), 7, 0.9},
        {2, Vector3.new(-42,109,-97), 12, 0.65},
        {3, Vector3.new(0,143,-121), 10, 0.7},
        {3, Vector3.new(46,168,-175), 12, 0.8},
        {4, Vector3.new(24,216,-211), 10, 0.9},
        {4, Vector3.new(75,277,-265), 14, 0.7},
        {5, Vector3.new(93,365,-342), 10, 0.85},
        {5, Vector3.new(5,459,-413), 14, 0.8},
    },
}
require(script.Parent:WaitForChild("Expedition")).populate(Life)
function Life.path(index, t, home)
    local p = Life.Paths[index]
    local a = t*p[4] + index*2.4
    local facing = Vector3.new(-math.sin(a), 0, math.cos(a))
    local position = home + p[2] + Vector3.new(math.cos(a)*p[3], 2*math.sin(2*a), math.sin(a)*p[3])
    return position, facing
end
function Life.capacity(tier)
    return Life.Wings[tier].stamina
end
local layout=require(script.Parent:WaitForChild("BaseLayout"))
-- First six owners live on the common island. Overflow keeps the original per-player islands.
function Life.plot(home,index)
    if index<=layout.Count then return layout.frame(home,index).Position end
    index-=layout.Count
    local column=(index-1)%9
    local x=math.ceil(column/2)*(column%2==1 and -1 or 1)
    return home+Vector3.new(x*64,0,180+math.floor((index-1)/9)*64)
end

function Life.altitudes(kind)
    local low,high=math.huge,-math.huge
    for _,path in Life.Paths do
        if path[1]==kind then
            low=math.min(low,path[2].Y)
            high=math.max(high,path[2].Y)
        end
    end
    if low==math.huge then return "暂无航线" end
    return (low==high and tostring(low) or low.."–"..high).." studs"
end

function Life.atHome(player,home)
    local model=player.Character
    local root=model and model:FindFirstChild("HumanoidRootPart")
    local hum=model and model:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health<=0 or hum.FloorMaterial==Enum.Material.Air then return false end
    local function near(center)
        local d=root.Position-center
        return d.Y>0 and d.Y<8 and Vector2.new(d.X,d.Z).Magnitude<=Life.HomeRadius
    end
    local index=player:GetAttribute("HomePlot")
    if near(home) then return true end
    if not index then return false end
    if index>layout.Count then return near(Life.plot(home,index)) end
    local delta=root.Position-home
    return delta.Y>0 and delta.Y<8 and layout.inside(delta,index)
end
return Life
