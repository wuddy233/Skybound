local studs=require(script.Parent:WaitForChild("ClassicStuds"))
-- Client-only anchored cosmetics. Nothing here participates in character physics.
local Life = require(script.Parent:WaitForChild("SkyLife"))
local rgb, v, cf, rot = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local white, ink, gold = rgb(250,253,255),rgb(12,15,27),rgb(255,192,52)
local Expedition = require(script.Parent:WaitForChild("Expedition"))
local buildCreature=require(script.Parent:WaitForChild("SkyCreatures"))
local Art = {}
local qualities = {
    ["普通"]={1,rgb(226,239,255)}, ["优良"]={2,rgb(131,255,149)},
    ["稀有"]={3,rgb(86,186,255)}, ["史诗"]={4,rgb(203,132,255)},
    ["传说"]={5,rgb(255,187,48)}, ["神话"]={6,rgb(255,84,122)},
    ["星耀"]={7,rgb(97,255,248)},
}
-- A bird keeps its native sky when carried or placed in the garden.
local habitats = {}
for _,path in Life.Paths do
    habitats[path[1]] = Expedition.zone(path[2].Y)
end
function Art.quality(id)
    local q = qualities[Life.Species[id].quality]
    return q[1],q[2]
end

local function shape(parent, name, size, pose, color, material, wedge)
    local p = Instance.new("Part")
    if wedge then p.Shape=Enum.PartType.Wedge end
    p.Name, p.Size, p.CFrame, p.Color = name, size, pose, color
    p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
    -- Keep authored pet/wing colours. Cosmetic wedges use the same fine stud finish.
    studs.apply(p,"Trim")
    p.CastShadow = false
    p.Parent = parent
    return p
end
local function model(parent, name)
    local m = Instance.new("Model")
    m.Name, m.WorldPivot = name, CFrame.identity
    m.Parent = parent
    return m
end

-- Each profile is drawn in the back view. Coordinates are multiples of the
-- half-span. A raised wrist and a stepped trailing edge keep the avatar clear.
local spans={2.15,3.05,4.3,5.5,7,8.25,10,12}
local profiles={
    {{1,0.37},{0.85,0.08},{0.61,-0.17},{0.37,-0.28}},
    {{1,0.53},{0.93,0.21},{0.75,-0.07},{0.53,-0.25},{0.31,-0.33}},
    {{1,0.27},{0.93,0.04},{0.78,-0.14},{0.61,-0.21},{0.42,-0.25},{0.24,-0.28}},
    {{1,0.66},{0.94,0.33},{0.83,0.12},{0.67,-0.08},{0.54,-0.23},{0.35,-0.32},{0.19,-0.28}},
    -- The perimeter of each membrane alternates between a spur and a notch.
    {{1,0.12},{0.81,0.17},{0.75,-0.09},{0.59,0.03},{0.46,-0.26},{0.29,-0.1},{0,0}},
    {{1,0.65},{0.96,0.4},{0.82,0.22},{0.72,0.11},{0.87,-0.04},{0.7,-0.15},{0.52,-0.29},{0.32,-0.35}},
    {{1,0.42},{0.78,0.21},{0.92,0.02},{0.6,0.09},{0.66,-0.2},{0.39,-0.06},{0.31,-0.26},{0,0}},
    {{1,0.56},{0.91,0.34},{0.77,0.21},{0.92,0.12},{0.78,-0.01},{0.6,-0.09},{0.7,-0.22},{0.48,-0.27},{0.28,-0.29}},
}

-- Split along the altitude to the longest side. The thick end of each wedge
-- is at the foot of the altitude, so the two pieces share a flush seam.
local function panel(parent,a,b,c,depth,color)
    local ab,bc,ca=(a-b).Magnitude,(b-c).Magnitude,(c-a).Magnitude
    if bc>=ab and bc>=ca then a,b,c=b,c,a
    elseif ca>=ab then a,b,c=c,a,b end
    local axis=(b-a).Unit
    local foot=a+axis*(c-a):Dot(axis)
    local h=(c-foot).Magnitude
    if h<0.02 then return end
    local up=(c-foot).Unit
    for _,p in {a,b} do
        local run=(foot-p).Magnitude
        if run<0.02 then continue end
        local back=(foot-p).Unit
        shape(parent,"Sail",v(depth,h,run),CFrame.fromMatrix((p+c)/2,up:Cross(back),up,back),color,nil,true)
    end
end

local themePalette={
    {rgb(170,79,25),rgb(255,197,48)}, {rgb(39,81,152),rgb(251,96,55)},
    {rgb(16,126,84),rgb(157,226,65)}, {rgb(51,28,142),rgb(210,76,255)},
    {rgb(77,54,182),rgb(77,231,255)},
}
function Art.wings(parent,tier,trailOn,skin,lite,theme)
    local pair = model(parent,"Wings")
    local stage=Life.Wings[tier]
    local dark,bright=stage.dark,stage.color
    if theme then dark,bright=table.unpack(themePalette[theme]) end
    if skin then dark,bright=rgb(210,62,101),rgb(255,209,132) end
    local sides,trails,sparks={},{},{}
    local edges,jewels={},{}
    local fan,span=profiles[tier],spans[tier]
    local tx,ty=span*fan[1][1],span*fan[1][2]
    local membrane=tier==5 or tier==7
    for _,sign in {-1,1} do
        local m=model(pair,"Fan")
        local function point(x,y) return v(sign*x*span,y*span,0) end
        local function bar(name,a,b,z,width,depth,color)
            local d=b-a
            return shape(m,name,v(d.Magnitude,width,depth),
                cf((a+b)/2+v(0,0,z))*rot(0,0,math.atan2(d.Y,d.X)),color)
        end
        local root=point(0,0)
        local trailPoint=v(sign*tx,ty,0)
        local wrist=point(0.4,membrane and 0.53 or tier==3 and 0.25 or 0.35)
        local width=0.31+0.043*span
        if theme then
            -- Carried species change the silhouette. Tier still determines span.
            wrist=point(0.38,0.31)
            local function vein(a,b)
                table.insert(edges,bar("Plume",a,b,0.32,0.051*span,0.13,bright))
            end
            if theme==1 then
                for i=0,1 do
                    local base=point(0.19,0.16)
                    local tip=i==0 and point(0.93,0.59) or point(0.76,-0.16)
                    local core=base:Lerp(tip,0.59)
                    local w=span*(0.41-i*0.12)
                    bar("Honey",base,tip,0,w,0.23,dark)
                    bar("Cell",base:Lerp(tip,0.08),tip:Lerp(base,0.06),0.16,w*0.78,0.16,bright)
                    bar("Pollen",core,core:Lerp(tip,0.62),0.29,w*0.79,0.11,white)
                    vein(base:Lerp(tip,0.21),core)
                    if i==0 then trailPoint=tip end
                end
            elseif theme==2 then
                local mast=point(0.69,0.34)
                bar("Boom",point(0.17,0.1),mast,0,0.15*span,0.31,dark)
                for i=0,3 do
                    local a=i*math.pi/2+0.39
                    local tip=mast+point(0.37*math.cos(a),0.37*math.sin(a))
                    local corner=tip+point(-0.17*math.sin(a),0.17*math.cos(a))
                    panel(m,mast,tip,corner,0.21,i%2==0 and bright or white)
                    bar("Spar",mast,tip,0.15,0.045*span,0.16,dark)
                    vein(tip,corner)
                    if i==0 then trailPoint=tip end
                end
                shape(m,"Hub",v(width,width,0.22),cf(mast+v(0,0,0.29)),gold)
            elseif theme==3 then
                for i=0,2 do
                    local base=point(0.16,0.1)
                    local tip=point(0.95-i*0.12,0.68-i*0.44)
                    local mid=base:Lerp(tip,0.55)
                    local offset=point(-0.08+i*0.06,0.16)
                    panel(m,base,tip,mid+offset,0.18,bright)
                    panel(m,base,tip,mid-offset,0.18,dark)
                    vein(base,tip)
                    if i==0 then trailPoint=tip end
                end
                for i=0,3 do
                    local a=i*math.pi/2
                    local p=wrist+point(0.109*math.cos(a),0.109*math.sin(a))
                    shape(m,"Petal",v(span*0.116,span*0.116,0.23),cf(p+v(0,0,0.55)),rgb(255,146,182))
                end
            elseif theme==4 then
                local tip=point(1.04,0.6)
                local lower=point(0.73,-0.23)
                panel(m,root,tip,point(0.52,-0.05),0.24,dark)
                panel(m,root,lower,point(0.47,0.26),0.21,bright)
                local bolt={tip,point(0.64,0.13),point(0.81,0.16),point(0.32,-0.24)}
                for i=1,3 do
                    bar("Thunder",bolt[i],bolt[i+1],0.19,0.11*span,0.14,bright)
                    vein(bolt[i],bolt[i+1])
                end
                trailPoint=tip
            else
                local hub=point(0.59,0.28)
                for i=0,7 do
                    local a=i*math.pi/4
                    local b=a+math.pi/4
                    bar("Halo",hub+point(0.35*math.cos(a),0.35*math.sin(a)),
                        hub+point(0.35*math.cos(b),0.35*math.sin(b)),0,0.039*span,0.14,gold)
                end
                for i=0,3 do
                    local base=point(0.15,0.07)
                    local peak=point(0.59+0.47*math.sin(i*0.98),0.87-i*0.36)
                    local mid=base:Lerp(peak,0.56)
                    local side=point(-0.13+i*0.05,0.097)
                    panel(m,base,mid+side,peak,0.22,bright)
                    panel(m,base,mid-side,peak,0.22,dark)
                    vein(mid,peak)
                    if i==1 then trailPoint=peak end
                end
            end
        elseif membrane then
            local elbow=point(0.81,0.46)
            local tip=trailPoint
            panel(m,wrist,elbow,tip,0.18,bright)
            bar("Ridge",wrist,elbow,0.12,width*0.6,0.32,dark)
            bar("Ridge",elbow,tip,0.12,width*0.6,0.32,dark)
            table.insert(edges,bar("Vein",wrist,elbow,0.32,width*0.32,0.1,bright))
            for i=1,#fan-1 do
                local a,b=point(fan[i][1],fan[i][2]),point(fan[i+1][1],fan[i+1][2])
                panel(m,wrist,a,b,0.18,bright:Lerp(if tier==7 then dark else white,i%2==1 and 0.17 or 0.43))
                if i%2==1 then
                    bar("Rib",wrist,a,0.11,width*0.56,0.33,dark)
                    table.insert(edges,bar("Plume",wrist:Lerp(a,0.32),a,0.29,width*0.38,0.09,bright))
                end
            end
        else
            for i,tip in fan do
                local f=(i-1)/(#fan-1)
                local origin=wrist*(1-f*0.92)
                local endPt=point(tip[1],tip[2])
                local w=width*(1.58-f*0.48)*(tier>=4 and 1.41 or 1)
                local z=0.03*i
                local axis=(endPt-origin).Unit
                local base=origin-axis*w*0.32
                local pointy=tier>=4 and not lite
                local shoulder=pointy and endPt-axis*w*0.77 or endPt
                local color=if i%3==1 then dark else bright:Lerp(dark,0.17)
                bar("FlightFeather",base,shoulder,z,w,0.29,color)
                if pointy then
                    local norm=v(-sign*axis.Y,sign*axis.X,0)*w*0.5
                    local center=shoulder+v(0,0,z)
                    local peak=endPt+v(0,0,z)+norm*0.84
                    panel(m,center+norm,center-norm,peak,0.29,color)
                    if i==1 then trailPoint=peak end
                end
                if not lite then
                    bar("Cover",base,origin:Lerp(shoulder,0.65),z+0.19,w*0.85,0.18,bright:Lerp(white,f*0.68))
                end
                if i==1 or i==#fan or (tier>=6 and i==4) then
                    table.insert(edges,bar("Plume",origin:Lerp(shoulder,0.68),origin:Lerp(shoulder,0.91),z+0.16,w*1.01,0.09,bright))
                end
            end
        end
        bar("Shoulder",root,wrist,0.41,width*1.65,0.34,dark)
        bar("Cuff",root,wrist,0.59,width*0.94,0.16,if tier>=5 then gold else bright)
        if not theme and (tier==6 or tier==8) then
            for i=1,3 do
                local peak=point(0.27+i*0.093,0.81-i*0.09)
                local start=point(0.12*i,0.1*i)
                bar("Pinion",start,peak,-0.18,width*1.31,0.27,i==2 and bright or white)
            end
        end
        if tier>=7 and not theme then
            for i=1,3 do
                local p=wrist:Lerp(point(0.8,0.52),i*0.29)
                table.insert(jewels,shape(m,"Star",v(0.41,0.41,0.21),cf(p+v(0,0.87,0.21))*rot(0,0,math.pi/4),bright,Enum.Material.Neon))
            end
        end
        local d=width*1.44
        local socket=cf(wrist+v(0,0,0.72))*rot(0,0,math.pi/4)
        shape(m,"Socket",v(d,d,0.24),socket,dark)
        table.insert(jewels,shape(m,"Gem",v(d*0.71,d*0.71,0.32),socket,bright,Enum.Material.Neon))
        if (tier>=5 or trailOn) and not lite then
            local tip=shape(m,"Wingtip",v(0.19,0.19,0.19),cf(trailPoint),bright,Enum.Material.Neon)
            table.insert(edges,tip)
            local a,b=Instance.new("Attachment",tip),Instance.new("Attachment",tip)
            b.Position=v(-sign*0.45,-0.54,0)
            local trail=Instance.new("Trail")
            trail.Attachment0,trail.Attachment1=a,b
            trail.LightEmission,trail.Lifetime=0.72,trailOn and 0.72 or 0.18+0.05*(tier-5)
            trail.Color,trail.Transparency=ColorSequence.new(trailOn and gold or white,bright),NumberSequence.new(0.25,1)
            trail.Enabled,trail.Parent=false,tip
            table.insert(trails,trail)
            if tier>=6 then
                local sparkle=Instance.new("ParticleEmitter")
                sparkle.Texture="rbxasset://textures/particles/sparkles_main.dds"
                sparkle.Color,sparkle.LightEmission=trail.Color,0.95
                sparkle.Lifetime,sparkle.Speed=NumberRange.new(0.28,0.56),NumberRange.new(0.3,1.8)
                sparkle.Rate,sparkle.Size=4*(tier-4),NumberSequence.new(0.37,0)
                sparkle.Enabled,sparkle.Parent=false,a
                table.insert(sparks,sparkle)
            end
        end
        sides[sign]=m
    end
    local spread,air = 0,false
    local lastZone,lastBird
    local edgeColor,gemColor=bright,bright
    local transition=1
    return pair,function(root,t,flight,dt,height,carrying)
        local zone=Expedition.zone(height or 0)
        if lastZone~=zone or lastBird~=carrying then
            lastZone,lastBird=zone,carrying
            transition=0
        end
        if transition<1 then
            transition=math.min(1,transition+dt*3)
            local sky=Expedition.Zones[zone][3]
            local tint=carrying and select(2,Art.quality(carrying)) or bright
            local alpha=transition==1 and 1 or 1-math.exp(-dt*12)
            edgeColor=edgeColor:Lerp(sky,alpha)
            gemColor=gemColor:Lerp(tint,alpha)
            for _,part in edges do part.Color=edgeColor end
            for _,part in jewels do part.Color=gemColor end
        end
        if air~=flight then
            air=flight
            for _,obj in trails do obj.Enabled=air end
            for _,obj in sparks do obj.Enabled=air end
        end
        spread += ((flight and 1 or 0)-spread)*(1-math.exp(-dt*10))
        local beat = math.sin(t*(flight and 8 or 3))
        for sign,wing in sides do
            local restAngle=math.clamp(0.95-0.132*span,-0.22,0.56)
            local lift = -restAngle*(1-spread) + beat*(0.034+spread*0.21)
            wing:PivotTo(root.CFrame * cf(sign*0.48,0.73,0.81)
                *rot(0,-sign*(0.99-0.83*spread),0)*rot(0,0,sign*lift))
        end
    end
end

-- Shape families share proportions across skies, e.g. the three swallows.
local forms = {
    ["晨露燕"]="swallow", ["雷羽燕"]="swallow", ["星尘燕"]="swallow",
    ["纸鸢鹤"]="crane", ["森灵鹤"]="crane", ["月弧鹤"]="crane",
    ["暮光隼"]="falcon", ["闪电隼"]="falcon", ["日冕隼"]="sun",
    ["琥珀雕"]="eagle", ["风眼雕"]="eagle", ["苍雷鹏"]="roc",
    ["苔羽鸮"]="owl", ["紫电鸮"]="owl", ["翡翠鹦鹉"]="parrot",
    ["风铃鸥"]="gull", ["雨幕鸥"]="gull", ["流云雁"]="goose",
    ["荧光蜂鸟"]="hummer", ["松果鹊"]="magpie", ["幽兰鸫"]="orchid",
    ["云冠灵鸟"]="spirit", ["极光鸾"]="luan", ["天穹凤凰"]="phoenix",
    ["春风信使"]="messenger", ["铃兰雀"]="lily", ["霜花雀"]="frost",
}
function Art.pet(parent,id,scale,shiny)
    local s=Life.Species[id]
    local zone=habitats[id]
    local rank,jewel=Art.quality(id)
    local m=model(parent,s.name)
    if s.creature then
        return buildCreature(m,s,shape,scale,rank,jewel,shiny)
    end
    local form=forms[s.name] or "finch"
    local sky=Expedition.Zones[zone][3]
    local owl,swift,long=form=="owl",form=="swallow",form=="crane" or form=="goose"
    local hunter=form=="falcon" or form=="eagle" or form=="roc" or form=="sun"
    local regal=form=="spirit" or form=="luan" or form=="phoenix"
    local small=form=="hummer"
    local eagle=form=="eagle" or form=="roc"
    local function block(name,x,y,z,a,b,c,color,pose,material)
        return shape(m,name,v(a,b,c),cf(x,y,z)*(pose or CFrame.identity),color,material)
    end
    local function gem(name,x,y,z,d,color)
        block(name,x,y,z,d,d,0.14,color,rot(0,0,math.pi/4),Enum.Material.Neon)
    end
    local dark=s.accent:Lerp(ink,zone>=4 and 0.4 or 0.14)
    local light=s.color:Lerp(white,0.43)
    local face=if eagle or form=="gull" or long then white elseif owl then light else s.color
    local lift=if form=="goose" then 0.34 elseif long then 0.69 elseif hunter then -0.16 else 0
    local headY=0.77+lift
    local wide=owl and 2.26 or long and 1.48 or 1.91
    local span=(swift and 1.82 or hunter and 2.05 or regal and 1.86 or form=="gull" and 1.72 or 1.13)+0.102*rank
    local tail=swift and 3.01 or form=="magpie" and 2.9 or regal and 3.46 or 1.03+rank*0.13
    block("Body",0,-0.21,0.22,2,1.68,2.12,s.color)
    block("Breast",0,-0.49,-0.89,1.65,1.05,0.18,white)
    if long then block("Neck",0,0.54,-0.74,1.06,1.62,1.06,white) end
    block("Head",0,headY,-0.67,wide,1.5,1.55,face)
    block("Cap",0,headY+0.61,-0.68,wide+0.05,0.33,1.61,
        if form=="crane" then rgb(249,57,70) elseif form=="goose" then dark elseif owl or hunter or swift then dark else s.color)
    local beak=small and 1.61 or long and 1.16 or form=="gull" and 0.96 or 0.53
    block("Beak",0,headY-0.26,-1.43-beak/2,small and 0.16 or 0.55,small and 0.15 or 0.31,
        beak,small and ink or gold)
    if hunter or form=="parrot" then
        block("Hook",0,headY-0.46,-1.87,0.35,0.32,0.2,form=="parrot" and ink or rgb(255,128,22))
    end
    local arms={}
    for _,sign in {-1,1} do
        local x=sign*wide*0.291
        if owl then
            block("Disc",x,headY,-1.47,0.96,0.94,0.17,dark)
            block("Ear",sign*0.88,headY+0.92,0,0.45,0.77,0.86,dark,rot(0,0,-sign*0.42))
        end
        local eyeZ=owl and -1.61 or -1.49
        local eye=owl and 0.58 or hunter and 0.4 or 0.35
        block("Eye",x,headY+0.02,eyeZ,eye,eye,0.13,owl and jewel or ink,nil,owl and Enum.Material.Neon or nil)
        if owl then
            block("Pupil",x,headY+0.01,eyeZ-0.09,0.29,0.37,0.1,ink)
        elseif hunter then
            block("Brow",x,headY+0.23,-1.57,0.81,0.17,0.19,dark,rot(0,0,sign*0.36))
        else
            block("Pixel",x-0.07,headY+0.104,eyeZ-0.07,0.1,0.1,0.04,white)
        end
        block("Cheek",x,headY-0.31,-1.47,0.42,0.16,0.11,zone==1 and rgb(255,123,77) or sky)
        block("Foot",sign*0.53,-1.14,-0.34,0.41,0.22,0.64,gold)
        local fork=swift and 0.52 or regal and 0.36 or 0.12
        local pitch=swift and -0.36 or regal and -0.48 or -0.12
        local base=cf(sign*0.26,0.17,0.92)*rot(0,sign*fork,0)*rot(pitch,0,0)
        shape(m,"Tail",v(0.46,0.26,tail),base*cf(0,0,tail/2),dark)
        if rank>=3 then
            shape(m,"Tip",v(0.47,0.27,0.39),base*cf(0,0,tail-0.14),jewel)
        end
        if form=="roc" then
            block("StormCrest",sign*0.73,headY+1.07,0.3,0.47,1.84,0.56,white,rot(0.4,0,-sign*0.54))
        end
        if zone==2 then
            block("Wind",sign*wide*0.47,headY+0.33,0.31,0.27,0.32,1.68,white,rot(-0.33,sign*0.29,0))
        elseif zone==3 then
            block("Leaf",sign*0.62,headY+0.86,-0.38,0.38,0.87,0.52,sky,rot(0.36,0,-sign*0.88))
        elseif zone==4 then
            block("Bolt",sign*0.88,headY+0.67,-0.29,0.27,0.98,0.42,dark,rot(0.34,0,-sign*0.87))
            block("Flash",sign*1.18,headY+1.04,-0.24,0.24,0.71,0.38,jewel,rot(0.34,0,sign*0.24),Enum.Material.Neon)
        elseif zone==5 then
            local ribbon=cf(sign*0.47,-0.16,0.87)*rot(0,sign*0.29,0)*rot(0.19,0,0)
            shape(m,"Ribbon",v(0.24,0.17,tail+0.8),ribbon*cf(0,0,tail/2+0.4),sky,Enum.Material.Neon)
            gem("Star",sign*1.29,headY+0.9,-0.38,0.23,white)
        end
        if form=="phoenix" or form=="luan" then
            local fire=form=="phoenix"
            for i=1,fire and 3 or 2 do
                local plume=cf(0,0.18,0.74)*rot(0,sign*(0.33+i*0.21),0)*rot(-0.83+i*0.11,0,0)
                local color=if i%2==0 then gold else (fire and rgb(255,89,29) or sky)
                shape(m,"FanTail",v(0.55,0.24,4.2),plume*cf(0,0,2.02),color)
                shape(m,"Pearl",v(0.39,0.29,0.51),plume*cf(0,0,3.81),white,Enum.Material.Neon)
            end
        end
        local arm=model(m,"Wing")
        arms[sign]=arm
        local sweep=swift and 0.42 or zone==4 and 0.24 or 0.07
        local n=rank>=5 and 4 or 3
        for j=1,n do
            local length=span*(1.12-(j-1)*0.18)
            local baseWing=cf(0,0.06-0.054*j,-0.38+0.42*(j-1))*rot(0,-sign*sweep,0)
            shape(arm,"Primary",v(length,0.34,0.46),baseWing*cf(sign*length/2,0,0),j==1 and s.color or dark)
            if rank>=2 and j<=2 then
                shape(arm,"Stripe",v(0.36,0.35,0.47),baseWing*cf(sign*(length-0.24),0,0),j==1 and sky or jewel)
            end
        end
    end
    if not (long or owl or swift or form=="gull") then
        block("Crest",0,headY+0.84,-0.65,0.4,regal and 1.18 or 0.49,0.59,
            rank>=4 and gold or dark,rot(0.43,0,0))
    end
    if rank>=3 then gem("Heart",0,-0.52,-1.03,0.27+rank*0.023,jewel) end
    if rank>=5 then block("Mantle",0,-0.1,-0.95,1.94,0.26,0.21,dark) end
    if rank>=6 then gem("Diadem",0,headY+0.59,-1.57,0.31,jewel) end
    if form=="phoenix" or form=="sun" then
        for j=-3,3 do
            local a=j*0.46
            block("Sunburst",1.33*math.sin(a),headY+1.33*math.cos(a),-0.14,
                0.29,1.21,0.36,j%2==0 and gold or rgb(255,83,23),rot(0,0,-a))
        end
    elseif form=="messenger" then
        block("Scarf",0,0.002,-0.68,2.09,0.29,1.71,rgb(249,49,47))
    elseif form=="lily" or form=="orchid" or form=="frost" then
        block("Flower",0.81,1.49,-1.53,0.29,0.8,0.16,white)
        block("Flower",0.81,1.49,-1.54,0.8,0.29,0.17,white)
        block("Pollen",0.81,1.49,-1.64,0.26,0.26,0.13,gold)
    end
    if shiny then
        for j=1,4 do
            local a=math.pi*j/2
            gem("Starlight",math.cos(a)*1.12,2.75+lift,math.sin(a)*1.12-0.5,0.29,gold)
        end
    end
    m:ScaleTo(scale)
    local rate=small and 22 or swift and 15 or hunter and 8 or regal and 7 or 12
    return m,function(pose,t,rest)
        m:PivotTo(pose)
        local flap=rest and -0.45 or 0.13+math.sin(t*rate)*0.61
        for sign,arm in arms do
            arm:PivotTo(pose*cf(sign*0.9*scale,0.18*scale,0)
                *rot(0,rest and -sign*0.83 or 0,sign*flap))
        end
    end
end

function Art.label(parent,text,income,color,height)
    local b=Instance.new("BillboardGui")
    b.Name,b.Adornee,b.Size="Title",parent,UDim2.fromOffset(176,46)
    b.StudsOffsetWorldSpace,b.MaxDistance=Vector3.yAxis*(height or 3.5),108
    b.AlwaysOnTop=true
    local function line(y,content,hue,size)
        local l=Instance.new("TextLabel")
        l.Size,l.Position=UDim2.fromScale(1,0.5),UDim2.fromScale(0,y)
        l.BackgroundTransparency=1
        l.Font,l.TextSize,l.TextColor3,l.Text=Enum.Font.GothamBlack,size,hue,content
        local stroke=Instance.new("UIStroke")
        stroke.Color,stroke.Thickness,stroke.Parent=ink,2,l
        l.Parent=b
    end
    line(0,text,color,18)
    b.Parent=parent
    line(0.5,"+"..income.."/s",rgb(105,255,66),16)
end
return Art
