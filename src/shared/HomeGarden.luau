-- All geometry belongs to this client. Home is the origin for a future private plot.
local player=game:GetService("Players").LocalPlayer
local life=require(script.Parent:WaitForChild("SkyLife"))
local upgrades=require(script.Parent:WaitForChild("Upgrades"))
local rgb,v=Color3.fromRGB,Vector3.new
local navy,mint,lavender,gold=rgb(23,45,69),rgb(105,245,205),rgb(195,164,255),rgb(255,210,112)
local garden={}

function garden.position(home,i)
    return home+v(i<=3 and 12 or 20,0,((i-1)%3-1)*8.5+(i<=3 and -2 or 2))
end

return table.freeze({
    position=garden.position,
    build=function(home,open)
        local model=Instance.new("Model")
        model.Name="HomeGarden"
        local function part(name,size,pose,color)
            local p=Instance.new("Part")
            p.Name,p.Size,p.CFrame,p.Color=name,size,pose,color
            p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
            p.Material=Enum.Material.SmoothPlastic
            p.Parent=model
            return p
        end
        local function stand(pos,d,accent,index)
            local function disc(y,w,h,c)
                local p=part("Base",v(h,w,w),CFrame.new(pos+v(0,y,0))*CFrame.Angles(0,0,math.pi/2),c)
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
            local prompt=Instance.new("ProximityPrompt",base)
            prompt.KeyboardKeyCode=Enum.KeyCode.F
            prompt.MaxActivationDistance,prompt.RequiresLineOfSight=7,false
            prompt.UIOffset=Vector2.new(0,42)
            prompt.ActionText=index and ("管理 "..index.." 号栏") or "羽翼进阶"
            prompt.Triggered:Connect(function() open(index) end)
            return {text=text,ring=ring,prompt=prompt}
        end
        local shrine=home+v(0,0,-19)
        local altar=stand(shrine,7,lavender,nil)
        altar.text.Text="羽翼进阶"
        for _,side in {-1,1} do
            for n=1,4 do
                local blade=part("Feather",v(3.75-0.4*n,0.52,0.48),
                    CFrame.new(shrine+v(side*(2.15-0.3*n),4.6-0.66*n,0))*CFrame.Angles(0,0,side*0.65),
                    n%2==0 and lavender or mint)
                Instance.new("SpecialMesh",blade).MeshType=Enum.MeshType.Sphere
            end
        end
        local jewel=part("Crystal",v(0.91,0.91,0.91),CFrame.new(shrine+v(0,2.9,0))*CFrame.Angles(0,0,math.pi/4),gold)
        jewel.Material=Enum.Material.Neon
        local stands={}
        for i=1,life.Slots+upgrades.Items.Slots.limit do
            stands[i]=stand(garden.position(home,i),5.25,mint,i)
        end
        local function refresh()
            for i,row in stands do
                local locked=i>upgrades.value(player,"Slots")
                local bird=life.Species[player:GetAttribute("Perch"..i)]
                local color=locked and gold or (bird and bird.color or mint)
                row.ring.Color,row.text.TextColor3=color,color
                if locked then
                    row.text.Text=i.." 号栏  ·  待解锁\n"..upgrades.cost("Slots",i-life.Slots-1).." 金币"
                elseif bird then
                    local progress=player:GetAttribute("Progress"..i) or 0
                    row.text.Text=bird.name.."  ·  "..bird.quality.."\n+"..bird.income.."/s   羽毛 "..progress.."/"..bird.seconds.."s"
                else
                    row.text.Text=i.." 号栏  ·  空闲\n放入飞鸟开始生产"
                end
            end
        end
        player:GetAttributeChangedSignal("HomeRevision"):Connect(refresh)
        for i in stands do player:GetAttributeChangedSignal("Progress"..i):Connect(refresh) end
        refresh()
        model.Parent=workspace
        return function(enabled)
            altar.prompt.Enabled=enabled
            for _,row in stands do row.prompt.Enabled=enabled end
        end
    end,
})
