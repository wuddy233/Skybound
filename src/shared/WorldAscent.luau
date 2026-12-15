-- Spatial overlay for the vertical route only. The original expedition and pet IDs are unchanged.
local W={}
local colors=Color3.fromHex
W.bands={
    {170,"晴空草原",colors("8debbb"),"初羽天门"},
    {278,"风车群岛",colors("ffb549"),"风轮时钟"},
    {410,"倒悬之海",colors("42ebfd"),"鲸潮漩涡"},
    {570,"巨木云林",colors("ff92be"),"浮空花冠"},
    {760,"雷暴云海",colors("c394ff"),"风暴双角"},
    {980,"极光天域",colors("61f2ec"),"天顶星仪"},
}
W.home=workspace:WaitForChild("SkyboundCourse"):GetAttribute("Home")
W.radius=24
W.base=104
W.top=W.bands[#W.bands][1]
W.entry=118
W.exit=W.top+24
W.last=W.top+80
-- Keep the launch energy budget on the longer, local vertical current.
W.currentCost=0.20*(564-W.base)/(W.exit-W.base)
function W.position(h)
    if h<=W.bands[1][1] then return 1 end
    for i=2,#W.bands do
        local lo,hi=W.bands[i-1][1],W.bands[i][1]
        if h<hi then return (i-1)+(h-lo)/(hi-lo) end
    end
    return #W.bands
end
function W.near(d,r)
    return d.X*d.X+d.Z*d.Z<=r*r
end
function W.active(d,h)
    if not W.near(d,188) or h<W.entry or h>W.last or not workspace:FindFirstChild("SkyboundWorlds") then return nil end
    return math.floor(W.position(h)+.5)
end
function W.atPlayer(h)
    local player=game:GetService("Players").LocalPlayer
    local char=player and player.Character
    local hrp=char and char:FindFirstChild("HumanoidRootPart")
    if hrp then return W.bands[W.active(hrp.Position-W.home,h)] end
end
function W.updraft(d,h)
    return h>=W.base and h<=W.exit and W.near(d,W.radius) and workspace:FindFirstChild("SkyboundWorlds")~=nil
end
function W.guide(d,h)
    if h>W.last or not W.near(d,W.radius) or not workspace:FindFirstChild("SkyboundWorlds") then return end
    for i,w in W.bands do
        local dy=w[1]-h
        if dy>3 then return string.format("↑  %s   ·   %s   ·   %d studs",w[2],w[4],math.round(dy)) end
        if dy>=-8 then return string.format("%02d / 06   ·   %s   ·   %s",i,w[2],w[4]) end
    end
    return "已穿过天顶星仪   ·   周围浮岛可落脚"
end
return W