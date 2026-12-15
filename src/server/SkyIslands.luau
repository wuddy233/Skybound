local studs=require(game:GetService("ReplicatedStorage"):WaitForChild("Skybound"):WaitForChild("ClassicStuds"))
-- Construct the extension once before the launch script indexes the pads.
local expedition=require(game:GetService("ReplicatedStorage"):WaitForChild("Skybound"):WaitForChild("Expedition"))
local v,cf,rot,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local stone,cream=rgb(45,66,99),rgb(255,248,209)
return function(course)
    local home=course:GetAttribute("Home")
    for i,entry in expedition.Islands do
        local name,offset=entry[1],entry[2]
        local center=home+offset
        local zone=expedition.zone(offset.Y)
        local tone=expedition.Zones[zone][3]
        local island=course:FindFirstChild(name)
        if not island then
            island=Instance.new("Model")
            island.Name=name
        end
        course:SetAttribute(name,center)
        local function block(label,pos,size,color,angle,lit,solid)
            local p=Instance.new("Part")
            p.Name,p.Size,p.Color=label,size,color
            p.CFrame=cf(center+pos)*(angle or CFrame.identity)
            p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch=true,solid==true,solid==true,false
            p.Material=lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
            p.CastShadow=solid==true
            p.Parent=island
            return p
        end
        local function disk(label,pos,d,h,color,lit,solid)
            local p=block(label,pos,v(h,d,d),color,rot(0,0,math.pi/2),lit,solid)
            p.Shape=Enum.PartType.Cylinder
            return p
        end
        if i>3 then
            disk("Shelf",v(0,-5,0),46,7,stone)
            disk("Core",v(0,-10,0),34,4,stone:Lerp(tone,0.2))
            disk("Halo",v(0,-2,0),51,0.55,tone,true)
            local field=disk("Landing",v(0,-0.8,0),50,1.6,stone:Lerp(tone,0.62),false,true)
            local gui=Instance.new("BillboardGui",field)
            gui.Size,gui.StudsOffsetWorldSpace=UDim2.fromOffset(186,32),v(0,16,0)
            gui.MaxDistance,gui.AlwaysOnTop=360,true
            local label=Instance.new("TextLabel",gui)
            label.Size,label.BackgroundColor3,label.TextColor3=UDim2.fromScale(1,1),stone,tone
            label.TextSize,label.Font=15,Enum.Font.GothamBold
            label.Text=name.."  ·  "..expedition.Zones[zone][2].."  "..offset.Y
            Instance.new("UICorner",label).CornerRadius=UDim.new(1,0)
            for j=1,9 do
                local a=j*2*math.pi/9
                block("Basalt",v(16*math.cos(a),-10,16*math.sin(a)),v(6,9+j%4*2,6),
                    stone:Lerp(tone,0.05*(j%4)),rot(0,-a,0.35))
            end
        end
        if i>=3 and i<#expedition.Islands then
            disk("Rim",v(0,0.22,-10),14,0.44,stone,false,true)
            disk("LaunchPad",v(0,0.54,-10),12.6,0.22,rgb(32,175,191),false,true)
            for _,sign in {-1,1} do
                for j=-1,1 do
                    block("Arrow",v(sign*1.4,0.7,-10+2*j),v(3.3,0.1,0.7),cream,rot(0,-sign*0.5,0),true)
                end
            end
        end
        if i==2 then
            block("Mill",v(16,9,0),v(4,18,4),cream)
            for j=1,4 do
                local a=math.pi*j/2+0.48
                block("Sail",v(16+5*math.cos(a),17+5*math.sin(a),2.3),v(9,2,0.5),tone,rot(0,0,a))
                local ring=disk("Wind",v(0,7*j,-10),14+4*j,0.18,tone,true)
                ring.Transparency=0.78
            end
        elseif zone==3 then
            for _,x in {-18,18} do
                block("Bough",v(x,11,3),v(4,22,4),rgb(138,90,64))
                for j=-1,1 do
                    block("Canopy",v(x+j*4,22-math.abs(j)*4,3+j*3),v(14,13,14),
                        tone:Lerp(stone,0.15*(j+1))).Shape=Enum.PartType.Ball
                end
            end
        elseif zone>=4 then
            for j=0,6 do
                local a=j*math.pi/6
                local pos=v(18*math.cos(a),2+18*math.sin(a),10)
                block("Prism",pos,v(4,8,4),tone:Lerp(cream,j/9),rot(0,0,a-math.pi/2),true)
                if zone==5 then
                    local curtain=block("Aurora",pos+v(0,13,0),v(5,23+j%3*5,0.4),
                        tone:Lerp(rgb(212,122,255),j/6),rot(0,0,-0.2),true)
                    curtain.Transparency=0.62
                end
            end
        end
        studs.model(island,"Course")
        island.Parent=course
    end
end
