-- The avatar and the wind ribbons follow the same circle in plaza coordinates.
local v=Vector3.new
local ring={radius=48,height=27,halfWidth=5,halfHeight=4.5,lap=12}
ring.units=ring.lap*1000*100

function ring.limit(base)
    return math.floor(base*0.3)
end
function ring.pose(center,angle)
    local c,s=math.cos(angle),math.sin(angle)
    local position=center+v(c*ring.radius,ring.height+0.55*math.sin(2*angle),s*ring.radius)
    local tangent=v(-s,0,c)
    return position,tangent
end
function ring.angle(start,now)
    return (now-start)*2*math.pi/ring.lap
end
function ring.inLane(offset,margin)
    margin=margin or 0
    if math.abs(offset.Y-ring.height)>ring.halfHeight+margin then return false end
    return math.abs(Vector2.new(offset.X,offset.Z).Magnitude-ring.radius)<=ring.halfWidth+margin
end
function ring.build(center,parent)
    local cf,rot,rgb=CFrame.new,CFrame.Angles,Color3.fromRGB
    local model=Instance.new("Model")
    model.Name="TrainingCurrent"
    local teal,ice,violet=rgb(38,217,198),rgb(182,255,247),rgb(128,128,255)
    local function part(name,size,color,alpha)
        local p=Instance.new("Part")
        p.Name,p.Anchored,p.CanTouch,p.CanQuery,p.CanCollide=name,true,false,false,false
        p.Size,p.Color,p.Transparency=size,color,alpha
        p.Material,p.CastShadow=Enum.Material.Neon,false
        p.Parent=model
        return p
    end
    local function frame(angle,radius,y)
        return cf(center+v(radius*math.cos(angle),y,radius*math.sin(angle)))*rot(0,-angle,0)
    end
    local segments=72
    for i=1,segments do
        local a=i*2*math.pi/segments
        for _,side in {-1,1} do
            local radius=ring.radius+side*ring.halfWidth
            local edge=part("Stream",v(0.18,0.15,2*radius*math.tan(math.pi/segments)+0.04),
                side==1 and teal or violet,0.24)
            edge.CFrame=frame(a,radius,ring.height-2.6)
        end
        local ribbon=part("Current",v(ring.halfWidth*2,0.09,2*ring.radius*math.tan(math.pi/segments)),teal,0.89)
        ribbon.CFrame=frame(a,ring.radius,ring.height-2.7)
        if i%4==0 then
            for _,side in {-1,1} do
                local arrow=part("Draft",v(0.33,0.1,1.6),ice,0.22)
                arrow.CFrame=frame(a,ring.radius+side*0.5,ring.height-2.45)*rot(0,-side*0.72,0)
            end
        end
    end
    local gate=part("Marker",v(0.2,0.2,0.2),teal,1)
    gate.CFrame=frame(-math.pi/2,ring.radius,ring.height)
    local board=Instance.new("BillboardGui",gate)
    board.Size,board.StudsOffsetWorldSpace=UDim2.fromOffset(168,48),v(0,5,0)
    board.AlwaysOnTop,board.MaxDistance=true,92
    local label=Instance.new("TextLabel",board)
    label.Size,label.BackgroundColor3,label.TextColor3=UDim2.fromScale(1,1),rgb(22,41,71),ice
    label.TextSize,label.Font=14,Enum.Font.GothamBold
    label.Text="环形气流  ·  挂机训练\n飞入光环提升体力上限"
    Instance.new("UICorner",label).CornerRadius=UDim.new(0,12)
    local streaks={}
    for i=1,24 do
        local a=i*math.pi/12
        local wisp=part("Slipstream",v(0.16,0.14,4+i%3),i%2==0 and ice or teal,0.22)
        wisp.CFrame=frame(a,ring.radius,ring.height)
        table.insert(streaks,wisp)
    end
    model.Parent=parent or workspace
    local nextDraw=0
    return function(t,distance,lite,active)
        board.Enabled=not active
        if distance>130 or t<nextDraw then return end
        nextDraw=t+(lite and 1/12 or 1/30)
        for i,wisp in streaks do
            local a=i*math.pi/12+t*0.68
            wisp.CFrame=frame(a,ring.radius+3.6*math.sin(i+2*a),ring.height+2.1*math.sin(i*3+a*2))*rot(0.14*math.sin(a),0,0)
        end
    end
end
return ring
