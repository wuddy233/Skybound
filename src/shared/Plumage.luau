-- Client-only anchored cosmetics. Nothing here participates in character physics.
local Life = require(script.Parent:WaitForChild("SkyLife"))
local rgb, v, cf, rot = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local white, ink, gold = rgb(255,249,219),rgb(29,35,61),rgb(255,192,52)
local Art = {}

local function shape(parent, name, size, pose, color, material)
    local p = Instance.new("Part")
    Instance.new("SpecialMesh",p).MeshType = Enum.MeshType.Sphere
    p.Name, p.Size, p.CFrame, p.Color = name, size, pose, color
    p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
    p.Material = material or Enum.Material.SmoothPlastic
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

function Art.wings(parent,tier)
    local pair = model(parent,"Wings")
    local dark = ({rgb(32,99,165),rgb(56,72,182),rgb(174,70,29)})[tier]
    local bright = ({rgb(51,220,211),rgb(126,147,255),rgb(255,188,52)})[tier]
    local scale = 0.86+(tier-1)*0.21
    local sides = {}
    for _,sign in {-1,1} do
        local m = model(pair,"Fan")
        local function feather(x,y,z,length,width,angle,color)
            shape(m,"Plume",v(length,width,0.23)*scale,
                cf(v(x*sign,y,z)*scale)*rot(0,0,math.rad(angle)*sign),color)
        end
        for i=0,5 do
            local f = i/5
            local angle = 30-63*f
            local x,y = 2.58-1.34*f,1.09-1.85*f
            local length = 3.1-1.45*f
            feather(x,y,0,length,0.63,angle,dark)
            feather(x,y+0.035,0.08,length*0.91,0.49,angle,bright:Lerp(white,0.10+0.55*f))
            feather(1.52-0.87*f,0.72-1.04*f,0.21,2.06-0.83*f,0.53,angle,white)
        end
        feather(1.02,0.58,0.31,2.34,0.37,32,bright)
        feather(0.56,0.33,0.41,1.47,0.27,31,gold)
        shape(m,"Gem",v(0.39,0.53,0.22)*scale,cf(sign*0.25,0.07,0.51),bright,Enum.Material.Neon)
        sides[sign]=m
    end
    local spread = 0
    return pair,function(root,t,flight,dt)
        spread += ((flight and 1 or 0)-spread)*(1-math.exp(-dt*10))
        local beat = math.sin(t*(flight and 8 or 3))
        for sign,wing in sides do
            local lift = -0.82 + spread*0.89 + beat*(0.045+spread*0.24)
            wing:PivotTo(root.CFrame * cf(sign*0.48,0.73,0.6)
                *rot(0,-sign*(0.73-0.52*spread),0)*rot(0,0,sign*lift))
        end
    end
end

function Art.bird(parent,id,scale)
    local s=Life.Species[id]
    local m=model(parent,s.name)
    local function ball(name,x,y,z,a,b,c,color,pose)
        return shape(m,name,v(a,b,c),cf(x,y,z)*(pose or CFrame.identity),color)
    end
    ball("Body",0,0,0,2.4,2.18,2.66,s.color)
    ball("Breast",0,-0.24,-0.57,1.97,1.72,1.76,white)
    ball("Head",0,0.66,-0.67,2.28,1.99,2.04,s.color)
    ball("Beak",0,0.41,-1.67,0.69,0.42,0.72,gold)
    local arms={}
    for _,sign in {-1,1} do
        ball("Eye",sign*0.64,0.81,-1.46,0.38,0.49,0.28,ink)
        ball("Spark",sign*0.65,0.91,-1.59,0.13,0.15,0.09,white)
        ball("Cheek",sign*0.84,0.52,-1.25,0.38,0.17,0.26,rgb(255,133,109))
        ball("Tail",sign*0.29,0.07,1.32,0.65,0.37,1.85,s.accent,rot(-0.29,sign*0.23,0))
        ball("Foot",sign*0.43,-1,-0.35,0.45,0.28,0.65,gold)
        arms[sign]=ball("Wing",sign*1.52,0.12,0,1.87,0.47,1.22,s.accent)
        if id>=3 then
            ball("Crest",sign*0.24,1.61,-0.56,0.36,0.94,0.4,s.accent,rot(0.51,0,-sign*0.43))
        end
    end
    ball("Tuft",0,1.64,-0.53,0.42,id==5 and 1.5 or 0.79,0.44,id==5 and gold or s.color,rot(0.55,0,0))
    if id==5 then
        for _,x in {-0.45,0,0.45} do
            ball("Streamer",x,-0.22,2.34,0.45,0.32,3.25,gold,rot(0.18,x*0.7,0))
        end
    end
    m:ScaleTo(scale)
    return m,function(pose,t,rest)
        m:PivotTo(pose)
        local flap=rest and -0.72 or math.sin(t*12)*0.67
        for sign,arm in arms do
            arm.CFrame=pose*cf(sign*scale,0.18*scale,0)*rot(0,0,sign*flap)*cf(sign*0.69*scale,0,0)
        end
    end
end

function Art.label(parent,text,color)
    local b=Instance.new("BillboardGui")
    b.Name,b.Adornee,b.Size="Title",parent,UDim2.fromOffset(126,25)
    b.StudsOffsetWorldSpace,b.MaxDistance=Vector3.yAxis*3.5,108
    b.AlwaysOnTop=true
    local l=Instance.new("TextLabel")
    l.Size,l.BackgroundColor3,l.BackgroundTransparency=UDim2.fromScale(1,1),rgb(16,32,57),0.14
    l.Font,l.TextSize,l.TextColor3,l.Text=Enum.Font.GothamBold,14,color,text
    Instance.new("UICorner",l).CornerRadius=UDim.new(1,0)
    l.Parent=b
    b.Parent=parent
end
return Art
