local studs=require(script.Parent:WaitForChild("ClassicStuds"))
-- A local, non-colliding landmark. The server checks the same position independently.
local upgrades = require(script.Parent:WaitForChild("Upgrades"))
local rgb, cf, rot = Color3.fromRGB, CFrame.new, CFrame.Angles
local navy, brass, sun, glow = rgb(25,51,79), rgb(201,105,27), rgb(255,192,51), rgb(255,234,133)

return function(home)
    local model = Instance.new("Model")
    model.Name = "UpgradeStation"
    local base = cf(home + upgrades.StationOffset)*rot(0,math.rad(57),0)
    local function part(name,size,pose,color,cylinder,lit)
        local p = Instance.new("Part")
        p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = name,true,false,false,false
        p.Size, p.CFrame, p.Color = size, base*pose, color
        p.Material = lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
        if cylinder then p.Shape = Enum.PartType.Cylinder end
        p.Parent = model
        return p
    end
    local function disc(y,d,h,color,lit)
        return part("Plinth",Vector3.new(h,d,d),cf(0,y,0)*rot(0,0,math.pi/2),color,true,lit)
    end
    local pad = disc(0.12,8,0.32,navy)
    disc(0.28,7.65,0.12,sun,true)
    disc(0.37,7.15,0.15,brass)
    disc(0.47,6.7,0.12,navy)
    disc(0.53,4.9,0.1,sun,true)
    disc(0.59,4.55,0.1,navy)
    -- Double-sided raised medallion with two ivory chevrons.
    part("Coin",Vector3.new(0.64,4,4),cf(0,3.6,0)*rot(0,math.pi/2,0),sun,true)
    for _,s in {-1,1} do
        local face=cf(0,3.6,0)*rot(0,s*math.pi/2,0)
        if s == 1 then
            part("Inset",Vector3.new(0.7,3.52,3.52),face,brass,true)
            part("Face",Vector3.new(0.76,3.23,3.23),face,sun,true)
        end
        for _,y in {3.12,3.95} do
            for _,k in {-1,1} do
                part("Chevron",Vector3.new(1.26,0.36,0.16),
                    cf(k*0.49,y,s*0.42)*rot(0,0,-k*0.61),glow,false,true)
            end
        end
        for i=1,3 do
            local a = s*(2.85 + (i-1)*0.43)
            part("Wing",Vector3.new(2.2-0.25*i,0.38,0.38),cf(a,2.2+i*0.61,0)*rot(0,0,s*0.46),i==3 and glow or sun)
        end
    end
    local label=Instance.new("BillboardGui")
    label.Name, label.Size, label.StudsOffsetWorldSpace="Title",UDim2.fromOffset(122,30),Vector3.yAxis*6.6
    label.MaxDistance, label.AlwaysOnTop=78,true
    local text=Instance.new("TextLabel")
    text.Size, text.BackgroundColor3, text.TextColor3=UDim2.fromScale(1,1),navy,glow
    text.Font, text.TextSize, text.Text=Enum.Font.GothamBold,16,"金币升级"
    Instance.new("UICorner",text).CornerRadius=UDim.new(1,0)
    text.Parent, label.Parent=label,pad
    local prompt=Instance.new("ProximityPrompt")
    prompt.Name, prompt.ActionText, prompt.KeyboardKeyCode="OpenUpgrades","金币升级",Enum.KeyCode.E
    prompt.ClickablePrompt, prompt.RequiresLineOfSight=true,false
    prompt.MaxActivationDistance=upgrades.Range-0.5
    prompt.Parent=pad
    prompt.PromptShown:Connect(function() label.Enabled=false end)
    prompt.PromptHidden:Connect(function() label.Enabled=true end)
    studs.model(model,"Shop")
    model.Parent=workspace
    return prompt
end
