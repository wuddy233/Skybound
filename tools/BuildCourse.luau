-- The offline packager injects its own fresh Workspace and has no DataModel services.
local archive
if not offlinePackage then
    assert(game.PlaceId==85193588251702 and not game:GetService('RunService'):IsRunning())
    archive=game.ServerStorage:WaitForChild("SkyboundArchive")
end
local sp = workspace.SpawnLocation
local center = workspace["中心"].pCylinder1.CFrame.Position
local home = Vector3.new(center.X, 8.78, center.Z)
assert(not workspace:FindFirstChild("SkyboundCourse"), "Course already exists")
local course = Instance.new("Folder")
course.Name = "SkyboundCourse"
course:SetAttribute("Home", home)

local rgb = Color3.fromRGB
local function part(parent, name, size, cf, color, solid, material, shape)
    local p = Instance.new("Part")
    p.Name, p.Anchored, p.Size, p.CFrame = name, true, size, cf
    p.Material, p.Color = material or Enum.Material.SmoothPlastic, color
    p.CanCollide, p.CanTouch, p.CanQuery = solid, solid, solid
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    if shape then p.Shape = shape end
    p.Parent = parent
    return p
end
local function disk(parent, name, pos, d, h, color, solid, material)
    return part(parent, name, Vector3.new(h,d,d), CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2),
        color, solid, material, Enum.PartType.Cylinder)
end
local function marker(p, text, range, height, tint)
    local board = Instance.new("BillboardGui")
    board.Name = "Marker"
    board.Size, board.StudsOffsetWorldSpace = UDim2.fromOffset(148,32), Vector3.yAxis*height
    board.MaxDistance, board.AlwaysOnTop = range, true
    local title = Instance.new("TextLabel")
    title.Size, title.BackgroundColor3 = UDim2.fromScale(1,1), rgb(17,35,60)
    title.Text, title.TextColor3 = text, tint
    title.TextSize=16
    if not offlinePackage then title.Font=Enum.Font.GothamBold end
    title.BackgroundTransparency = 0.12
    Instance.new("UICorner", title).CornerRadius = UDim.new(1,0)
    title.Parent, board.Parent = board, p
end
local function pad(parent, base, label)
    local dark, light = rgb(26,52,81), rgb(100,255,237)
    disk(parent,"Rim",base+Vector3.yAxis*0.24, 14,0.48,dark,true)
    disk(parent,"Light",base+Vector3.yAxis*0.49, 13.4,0.12,light,false,Enum.Material.Neon)
    local top = disk(parent,"LaunchPad",base+Vector3.yAxis*0.56, 12.6,0.18,rgb(24,153,185),true)
    for _,z in {-2,0.4,2.8} do
        for _,sign in {-1,1} do
            part(parent,"Chevron",Vector3.new(3.25,0.06,0.75),
                CFrame.new(base+Vector3.new(sign*1.32,0.68,z))*CFrame.Angles(0,-sign*0.52,0),
                light,false,Enum.Material.Neon)
        end
    end
    if label then marker(top,label,62,5,light) end
end
pad(course,home,"踏上圆台起飞")
local function island(name, offset, tint, grass, label, nextPad)
    local model = Instance.new("Model")
    model.Name, model.Parent = name, course
    local top = home + offset
    course:SetAttribute(name, top)
    disk(model,"Stone",top-Vector3.yAxis*4.5,49,7,rgb(95,88,108),true,Enum.Material.Slate)
    disk(model,"Base",top-Vector3.yAxis*10,36,5,rgb(70,75,98),true,Enum.Material.Slate)
    disk(model,"Halo",top-Vector3.yAxis*1.7,50.3,0.56,tint,false,Enum.Material.Neon)
    local field = disk(model,"Landing",top-Vector3.yAxis*0.8,51,1.6,grass,true,Enum.Material.Grass)
    marker(field,label,325,13,tint)
    for i=1,9 do
        local a=i*math.pi*2/9
        local pos=top+Vector3.new(math.cos(a)*13,-11,math.sin(a)*13)
        part(model,"Crag",Vector3.new(10,12+i%3*3,10),CFrame.new(pos)*CFrame.Angles(0,a,0.34),
            rgb(78+i%3*9,80+i%3*9,104+i%3*9),true,Enum.Material.Slate)
    end
    for _,v in {Vector3.new(-19,0,-5),Vector3.new(-16,0,-13),Vector3.new(18,0,9)} do
        local pt=top+v
        part(model,"Trunk",Vector3.new(1.4,6,1.4),CFrame.new(pt+Vector3.yAxis*3),rgb(124,81,59),true,Enum.Material.Wood)
        part(model,"Crown",Vector3.new(8,9,8),CFrame.new(pt+Vector3.yAxis*8),grass:Lerp(tint,0.45),false,Enum.Material.Grass,Enum.PartType.Ball)
    end
    if nextPad then pad(model,top+Vector3.new(0,0,-10),"再次起飞") end
end
island("A",Vector3.new(0,150,-172),rgb(134,255,198),rgb(100,186,93),"A   ·   150 studs",true)
island("B",Vector3.new(119,300,-301),rgb(255,217,115),rgb(220,166,66),"B   ·   300 studs",true)
island("C",Vector3.new(-32,500,-443),rgb(240,175,255),rgb(172,115,215),"C   ·   500 studs",false)
sp.Size, sp.Transparency = Vector3.new(6,0.2,6), 1
sp.CFrame = CFrame.new(home+Vector3.new(0,-0.08,17))
for _,decal in sp:GetChildren() do
    if archive and decal:IsA("Decal") then
        archive:SetAttribute("SpawnDecalTransparency",decal.Transparency)
        decal.Transparency=1
    end
end
course.Parent = workspace
workspace.CurrentCamera.CFrame = CFrame.lookAt(home+Vector3.new(19,28,39),home)
return #course:GetDescendants()
