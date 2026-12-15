local studs=require(script.Parent:WaitForChild("ClassicStuds"))
-- Decorative stands are local. Only the foundation needs server physics.
local player=game:GetService("Players").LocalPlayer
local life=require(script.Parent:WaitForChild("SkyLife"))
local upgrades=require(script.Parent:WaitForChild("Upgrades"))
local rgb,v=Color3.fromRGB,Vector3.new
local navy,mint,lavender,gold=rgb(23,45,69),rgb(105,245,205),rgb(195,164,255),rgb(255,210,112)
local garden={}
local layout=require(script.Parent:WaitForChild('BaseLayout'))

function garden.position(home,i,index)
    if index and index<=layout.Count then return home+layout.rotation(index):VectorToWorldSpace(layout.slot(i)) end
    return home+v(i<=3 and 12 or 20,0,((i-1)%3-1)*8.5+(i<=3 and -2 or 2))
end

return table.freeze({
    position=garden.position,
    build=function(home,open,owner)
        local model=Instance.new("Model")
        model.Name=owner and ("Garden_"..owner.UserId) or "PlazaGarden"
        local function part(name,size,pose,color)
            local p=Instance.new("Part")
            p.Name,p.Size,p.CFrame,p.Color=name,size,pose,color
            p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
            p.Material=Enum.Material.SmoothPlastic
            p.Parent=model
            return p
        end
        local function stand(pos,d,accent,index,displayOnly,badge)
            local function disc(y,w,h,c)
                local p=part("Base",v(h,w,w),CFrame.new(pos+v(0,y,0))*CFrame.Angles(0,0,math.pi/2),c)
                if badge then p.Transparency=1 p.CastShadow=false end
                p.Shape=Enum.PartType.Cylinder
                return p
            end
            local base=disc(0.17,d,0.45,navy)
            local ring=disc(0.43,d-0.28,0.14,accent)
            ring.Material=Enum.Material.Neon
            disc(0.54,d-0.66,0.18,navy)
            local tag=Instance.new("BillboardGui",base)
            tag.Size,tag.StudsOffsetWorldSpace=UDim2.fromOffset(142,48),v(0,index and 4.45 or 6,0)
            tag.AlwaysOnTop,tag.MaxDistance=true,index and 23 or 50
            local text=Instance.new("TextLabel",tag)
            text.Size,text.BackgroundTransparency,text.BackgroundColor3=UDim2.fromScale(1,1),0.1,navy
            text.TextSize,text.Font,text.TextColor3=13,Enum.Font.GothamBold,accent
            Instance.new("UICorner",text).CornerRadius=UDim.new(0,10)
            if displayOnly then return {text=text,ring=ring} end
            local prompt=Instance.new("ProximityPrompt",base)
            prompt.KeyboardKeyCode=Enum.KeyCode.F
            prompt.MaxActivationDistance,prompt.RequiresLineOfSight=7,false
            prompt.UIOffset=Vector2.new(0,42)
            prompt.ActionText=index==0 and "家园传送" or (index and ("管理 "..index.." 号栏") or "羽翼进阶")
            prompt.Triggered:Connect(function() open(index) end)
            return {text=text,ring=ring,prompt=prompt}
        end
        local number=owner and owner:GetAttribute("HomePlot")
        local localBase=number and number<=layout.Count
        local rot=localBase and layout.rotation(number) or CFrame.identity
        local shrine=if localBase then home+rot:VectorToWorldSpace(v(20,0,0)) else home+v(0,0,-19)
        local altar=stand(shrine,7,lavender,owner and 0 or nil)
        altar.text.Text=owner and "家园传送" or "羽翼进阶"
        for _,side in {-1,1} do
            for n=1,4 do
                local blade=part("Feather",v(3.75-0.4*n,0.52,0.48),
                    CFrame.new(shrine)*rot*CFrame.Angles(0,localBase and math.pi/2 or 0,0)*CFrame.new(side*(2.15-0.3*n),4.6-0.66*n,0)*CFrame.Angles(0,0,side*0.65),
                    n%2==0 and lavender or mint)
                Instance.new("SpecialMesh",blade).MeshType=Enum.MeshType.Sphere
            end
        end
        local jewel=part("Crystal",v(0.91,0.91,0.91),CFrame.new(shrine+v(0,2.9,0))*CFrame.Angles(0,0,math.pi/4),gold)
        jewel.Material=Enum.Material.Neon
        local stands={}
        if not owner then
            local gate=stand(home+v(15,0,0),8,mint,0)
            gate.text.Text="我的家园  ·  拜访"
            for i=0,7 do
                local a=i*math.pi/4
                local gem=part("Gate",v(0.7,0.7,0.7),
                    CFrame.new(home+v(15+2.5*math.cos(a),3.5+2.5*math.sin(a),0))*CFrame.Angles(0,0,a),
                    i%2==0 and mint or lavender)
                gem.Material=Enum.Material.Neon
            end
            studs.model(model,"Garden")
            model.Parent=workspace
            return function(enabled)
                altar.prompt.Enabled,gate.prompt.Enabled=enabled,enabled
            end
        end
        for i=1,life.Slots+upgrades.Items.Slots.limit do
            stands[i]=stand(garden.position(home,i,number),5.25,mint,i,owner~=player)
        end
        -- A path to the return gate and a small grove behind the owner's sign.
        if not localBase then
        for step=-3,3 do
            local tile=part("Path",v(5.4,0.12,3.2),
                CFrame.new(home+v(0,0.04,step*4))*CFrame.Angles(0,0.04*step,0),rgb(178,211,189))
            tile.Material=Enum.Material.Slate
        end
        for i,pos in {v(-17,0,-11),v(-22,0,-5),v(-18,0,10)} do
            local base=home+pos
            part("Trunk",v(1.3,5,1.3),CFrame.new(base+v(0,2.5,0)),rgb(129,88,60)).Material=Enum.Material.Wood
            for n=1,2 do
                local d=9-n*1.4
                local crown=part("Crown",v(d,d,d),CFrame.new(base+v(0,3+n*2.2+i*0.4,0)),
                    n==1 and rgb(36,119,113) or rgb(80,192,149))
                crown.Shape=Enum.PartType.Ball
            end
        end
        end
        local sign=stand(home+rot:VectorToWorldSpace(localBase and v(-22,0,0) or v(-13,0,0)),6,localBase and Color3.fromHex(layout.Colors[number]) or gold,nil,true,localBase)
        sign.text.Parent.MaxDistance=owner==player and 120 or 56
        sign.text.Parent.Size=UDim2.fromOffset(220,50)
        sign.text.TextTruncate=Enum.TextTruncate.AtEnd
        local function refresh(enabled)
            altar.prompt.Enabled=enabled
            local title=owner==player and "我的家园" or ("@"..owner.Name)
            sign.text.Text=title.."  ·  "..owner:GetAttribute("HomePlot").." 号基地\n+"..(owner:GetAttribute("Income") or 0).." 金币/s"
            for i,row in stands do
                if row.prompt then row.prompt.Enabled=enabled end
                local locked=i>upgrades.value(owner,"Slots")
                local bird=life.Species[owner:GetAttribute("Perch"..i)]
                local color=locked and gold or (bird and bird.color or mint)
                row.ring.Color,row.text.TextColor3=color,color
                if locked then
                    row.text.Text=i.." 号栏  ·  待解锁"
                    if owner==player then row.text.Text..="\n"..upgrades.cost("Slots",i-life.Slots-1).." 金币" end
                elseif bird then
                    local progress=owner:GetAttribute("Progress"..i) or 0
                    local shiny=owner:GetAttribute("Shiny"..i)
                    local income=bird.income*(shiny and 2 or 1)*(owner:GetAttribute("Cash") and 2 or 1)
                    row.text.Text=(shiny and "★" or "")..bird.name.."  ·  "..bird.quality.."\n+"..income.."/s   羽毛 "..progress.."/"..bird.seconds.."s"
                else
                    row.text.Text=i.." 号栏  ·  空闲"
                end
            end
        end
        studs.model(model,"Garden")
        model.Parent=workspace
        return model,refresh
    end,
})
