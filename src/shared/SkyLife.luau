-- Shared flight paths. Clients draw these at server time; the server alone awards catches.
local rgb = Color3.fromRGB
local Life = {
    Radius = 14, Respawn = 12, HomeRadius = 28, Slots = 3,
    Species = {
        {name="蜜羽雀", color=rgb(255,162,48), accent=rgb(197,65,36), income=5},
        {name="晴空蓝鸟", color=rgb(60,191,255), accent=rgb(45,75,197), income=10},
        {name="翡翠鹦鹉", color=rgb(55,217,154), accent=rgb(0,114,113), income=25},
        {name="暮光隼", color=rgb(194,144,255), accent=rgb(80,53,156), income=60},
        {name="云冠灵鸟", color=rgb(255,233,151), accent=rgb(234,113,50), income=150},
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
function Life.path(index, t, home)
    local p = Life.Paths[index]
    local a = t*p[4] + index*2.4
    local facing = Vector3.new(-math.sin(a), 0, math.cos(a))
    local position = home + p[2] + Vector3.new(math.cos(a)*p[3], 2*math.sin(2*a), math.sin(a)*p[3])
    return position, facing
end
function Life.tier(delivered)
    return delivered >= 4 and 3 or delivered >= 1 and 2 or 1
end
function Life.capacity(tier, base)
    return base + 50 * (tier-1)
end
return Life
