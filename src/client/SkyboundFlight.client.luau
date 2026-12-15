local player = game:GetService("Players").LocalPlayer
local input = game:GetService("UserInputService")
local run = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Skybound")
local cfg = require(shared:WaitForChild("FlightConfig"))
local upgrades = require(shared:WaitForChild("Upgrades"))
local held, display = require(shared:WaitForChild("FlightHud"))(player:WaitForChild("PlayerGui"))
local course = workspace:WaitForChild("SkyboundCourse")
local home = course:GetAttribute("Home")
local life = require(shared:WaitForChild("SkyLife"))
task.spawn(function()
    local open=require(shared:WaitForChild("HomePanel"))(home)
    require(shared:WaitForChild("Flock"))(home,open)
end)
task.spawn(function() require(shared:WaitForChild("UpgradePanel"))(home) end)
local ring=require(shared:WaitForChild("WindRing"))
local drawCurrent=require(shared:WaitForChild("AirPilot"))(home)
local train=shared:WaitForChild("Train")
local function capacity()
    return life.capacity(player:GetAttribute("WingTier") or 1)+(player:GetAttribute("Trained") or 0)
end
local expedition=require(shared:WaitForChild("Expedition"))
local ascent=require(shared:WaitForChild("WorldAscent"))
local nextIsland={SkyboundCourse="A"}
for i,item in expedition.Islands do
    local following=expedition.Islands[i+1]
    if following then nextIsland[item[1]]=following[1] end
end
local burstEnd=0
input.InputBegan:Connect(function(key,processed)
    if not processed and key.KeyCode==Enum.KeyCode.R then held.Burst=true end
end)
local directions = {"正前", "右前", "右侧", "右后", "后方", "左后", "左侧", "左前"}
local layout=require(shared:WaitForChild('BaseLayout'))
local target
local function routeTo(pos, height, carrying)
    if not carrying then
        local guide=ascent.guide(pos-home,height)
        if guide then return guide end
    end
    local goal = carrying and home or (target and course:GetAttribute(target))
    local plot=player:GetAttribute("HomePlot")
    local mine=false
    if carrying and plot and plot<=layout.Count then
        local myBase=life.plot(home,plot)
        if (pos-myBase).Magnitude<(pos-home).Magnitude then
            mine=true
            goal=myBase
        end
    end
    if not goal then return end
    local delta = (goal-pos) * Vector3.new(1,0,1)
    local distance = math.round(delta.Magnitude)
    local dy = math.round(goal.Y-home.Y-height)
    local right = workspace.CurrentCamera.CFrame.RightVector
    local forward = Vector3.yAxis:Cross(right)
    local angle = math.atan2(delta:Dot(right),delta:Dot(forward))
    local dir = directions[math.round(angle*4/math.pi)%8+1]
    if carrying then
        if mine then
            if layout.inside(pos-home,plot) then return "我的基地上方   ·   落地交付" end
            return string.format("%d 号基地   ·   %s %d   ·   落地交付",plot,dir,distance)
        end
        if distance <= 23 then return "广场上方   ·   降落到圆台交付" end
        return string.format("返回广场   ·   %s %d   ·   高度 %d",dir,distance,math.max(0,math.round(height)))
    end
    if distance < 15 and dy <= 0 then return target.." 岛   ·   松开上升，准备降落" end
    local vertical = dy > 0 and "上升 "..dy or "下降 "..(-dy)
    return string.format("%s 岛   ·   %s %d   ·   %s",target,dir,distance,vertical)
end
local launch = shared:WaitForChild("Launch")
local character, root, humanoid, velocity, facing
local restoreRotation,releasedPhase,entryDirection,entryClimb,entryDive
local mode, elapsed, power = "地面", 0, cfg.Stamina
local tuning
if run:IsStudio() then
    task.spawn(function()
        tuning = require(shared:WaitForChild("DebugPanel"))(player)
    end)
end
local function tuned(key, base, height)
    if tuning then return tuning.value(key,base,height) end
    return base
end

player:GetAttributeChangedSignal("WingTier"):Connect(function()
    if mode=="地面" then power=capacity() else power=math.min(power,capacity()) end
end)
local function bind(model)
    local hrp = model:WaitForChild("HumanoidRootPart")
    local hum = model:WaitForChild("Humanoid")
    if player.Character ~= model or character == model then return end
    character, root, humanoid = model, hrp, hum
    mode, elapsed, power = "地面", 0, capacity()
    local anchor = Instance.new("Attachment")
    anchor.Name, anchor.Parent = "FlightAnchor", root
    restoreRotation,releasedPhase=nil,nil
    facing=Instance.new("AlignOrientation")
    facing.Name,facing.Enabled="TrainingHeading",false
    facing.Mode=Enum.OrientationAlignmentMode.OneAttachment
    facing.Attachment0,facing.MaxTorque,facing.Responsiveness=anchor,50000,18
    facing.Parent=root
    velocity = Instance.new("LinearVelocity")
    velocity.Name = "FlightVelocity"
    velocity.Enabled = false
    velocity.Attachment0 = anchor
    velocity.RelativeTo = Enum.ActuatorRelativeTo.World
    velocity.ForceLimitsEnabled = true
    velocity.MaxForce = root.AssemblyMass * 530
    velocity.Parent = root
end
player.CharacterAdded:Connect(bind)
if player.Character then task.spawn(bind,player.Character) end

launch.OnClientEvent:Connect(function(model, origin)
    if model ~= player.Character then return end
    if model ~= character then bind(model) end
    if model ~= character or humanoid.Health <= 0 then return end
    velocity.Enabled = false
    target = nextIsland[origin]
    mode, elapsed = "弹射", 0
    humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
    local height = root.Position.Y - home.Y - humanoid.HipHeight - root.Size.Y*0.5
    local speed = math.sqrt(2 * workspace.Gravity * tuned("Launch",upgrades.value(player,"Launch"),height))
    root:ApplyImpulse(Vector3.yAxis * root.AssemblyMass * (speed - root.AssemblyLinearVelocity.Y))
end)

local function key(code)
    return not input:GetFocusedTextBox() and input:IsKeyDown(code)
end
local function leaveCurrent()
    if restoreRotation==nil then return end
    facing.Enabled,velocity.Enabled=false,false
    humanoid.AutoRotate=restoreRotation
    restoreRotation=nil
    mode,elapsed="滑翔",0
end

-- Releasing the controls used to enter the ring must not interrupt the orbit.
-- A new steering input takes over immediately, without waiting for replication.
local function steerOut(direction,climb,dive)
    if direction.Magnitude<0.15 then
        entryDirection=Vector3.zero
    elseif entryDirection.Magnitude<0.15 or direction.Unit:Dot(entryDirection.Unit)<0.65 then
        return true
    end
    if (climb and not entryClimb) or (dive and not entryDive) then return true end
    entryClimb,entryDive=climb,dive
    return false
end

local lastUpdate = 0
run.PreSimulation:Connect(function(dt)
    if not root or not root.Parent or not humanoid.Parent or humanoid.Health <= 0 or humanoid.Sit then
        leaveCurrent()
        drawCurrent(workspace:GetServerTimeNow(),999,true,false,nil,nil)
        if velocity then velocity.Enabled = false end
        mode = "地面"
        return
    end
    elapsed += dt
    local ground = humanoid.FloorMaterial ~= Enum.Material.Air
    local falling = root.AssemblyLinearVelocity.Y <= 0
    local height = root.Position.Y - home.Y - humanoid.HipHeight - root.Size.Y*0.5
    local now=workspace:GetServerTimeNow()
    local start=character:GetAttribute("TrainingStart")
    local offset=root.Position-home
    local climb=held.Up~=nil or key(Enum.KeyCode.Space)
    local dive=held.Down~=nil or key(Enum.KeyCode.Q)
    if not start then releasedPhase=nil end
    if start and start~=releasedPhase then
        if restoreRotation==nil then
            restoreRotation=humanoid.AutoRotate
            humanoid.AutoRotate=false
            entryDirection,entryClimb,entryDive=humanoid.MoveDirection,climb,dive
            burstEnd=0
        elseif steerOut(humanoid.MoveDirection,climb,dive) then
            releasedPhase=start
            train:FireServer(start)
        end
    end
    local orbiting=start~=nil and start~=releasedPhase
    drawCurrent(now,offset.Magnitude,player:GetAttribute("Lite"),orbiting,offset,start)
    if orbiting then
        local phase=now-start
        local from=character:GetAttribute("TrainingFrom")
        local pose=ring.sample(phase,from)
        local step=math.clamp(dt,.008,.05)
        local ahead=ring.sample(phase+step,from)
        local errorVector=pose.Position-offset
        local correction=errorVector*math.min(10,57/math.max(0.1,errorVector.Magnitude))
        velocity.VectorVelocity=(ahead.Position-pose.Position)/step+correction
        velocity.MaxForce=root.AssemblyMass*900
        facing.CFrame=pose.Rotation*CFrame.Angles(-.89,0,0)
        velocity.Enabled,facing.Enabled=true,true
        mode,power,held.Burst="气流训练",capacity(),false
        lastUpdate+=dt
        if lastUpdate>=0.05 then
            display(mode,math.max(0,height),power,power)
            if tuning then tuning.update(height) end
            lastUpdate=0
        end
        return
    end
    leaveCurrent()
    if mode=="地面" and climb and not dive and power>0 and player:GetAttribute("HomeRevision") then
        local island=expedition.landing(offset)
        local origin=island and expedition.Islands[island][1] or "SkyboundCourse"
        target=nextIsland[origin]
        mode,elapsed="上升",0
        humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
    end
    local tips
    if held.Burst then
        held.Burst=false
        if not ground and mode~="地面" and mode~="下坠" and (player:GetAttribute("WingTier") or 1)>=2
            and time()>=(held.NextBurst or 0) then
            burstEnd,held.NextBurst=time()+3,time()+18
        end
    end
    local nextWing=life.Wings[(player:GetAttribute("WingTier") or 1)+1]
    if mode == "弹射" and (elapsed < 0.12 or not falling) then
        tips = input.TouchEnabled and "按住上升，飞向浮岛" or "按住空格上升，WASD 控制方向"
    elseif ground and (mode=="地面" or (elapsed>=0.15 and (falling or math.abs(root.AssemblyLinearVelocity.Y)<3))) then
        velocity.Enabled = false
        mode = "地面"
        power = math.min(capacity(), power + dt * tuned("Regen",upgrades.value(player,"Regen"),height))
        local landing=expedition.landing(root.Position-home)
        if landing then
            local island=expedition.Islands[landing]
            tips=nextIsland[island[1]] and ("已抵达 "..island[1].." 岛  ·  按住上升继续飞行") or "天顶 J 岛  ·  4000 studs 达成！"
        elseif root.Position.Z>=life.plot(home,layout.Count+1).Z-life.HomeRadius then
            tips = "可直接起飞，或从互访返回广场"
        elseif nextWing and (player:GetAttribute("Feathers") or 0)>=nextWing.cost and life.atHome(player,home) then
            tips = "羽毛够了！打开家园 → 羽翼，消耗 "..nextWing.cost.." 根进阶"
        elseif (root.Position-home).Magnitude <= life.HomeRadius and upgrades.level(player,"Launch")==0
            and (player:GetAttribute("Coins") or 0) >= upgrades.Items.Launch.price then
            tips = "金币够了！前往金色升级台提升蹦床高度"
        else
            tips = power < capacity() and "落地恢复体力" or (input.PreferredInput==Enum.PreferredInput.Touch and "按住上升起飞，青色训练台可练体力" or "空格起飞  ·  青色训练台按 F 训练")
        end
    elseif mode == "弹射" or mode == "滑翔" or mode == "上升" or mode == "俯冲" then
        climb=climb and not dive
        mode = dive and "俯冲" or climb and "上升" or "滑翔"
        local wind=expedition.wind(root.Position-home)
        local weather=expedition.weather(workspace:GetServerTimeNow(),height)
        local boost=time()<burstEnd
        local y=dive and -tuned("Dive",cfg.Dive,height)
            or climb and (tuned("Climb",cfg.Climb,height)+wind+(boost and 12 or 0))
            or -tuned("Glide",cfg.Glide,height)
        local speed=tuned("Speed",upgrades.value(player,"Speed"),height)*(weather=="顺风" and 1.15 or 1)*(boost and 1.65 or 1)
        if boost then tips="疾风加速中"
        elseif wind>0 then tips="上升气流  ·  按住上升加速" end
        local cost=climb and tuned("ClimbCost",cfg.ClimbCost,height) or tuned("GlideCost",cfg.GlideCost,height)
        -- Only the marked vertical current above the plaza helps climbers.
        if climb and ascent.updraft(offset,height) then
            cost *= ascent.currentCost
            if not boost then tips="世界树上升气流  ·  持续上升省体力" end
        end
        power = math.max(0, power - dt * cost)
        if power <= 0 then
            mode = "下坠"
            velocity.Enabled = false
        else
            velocity.MaxForce = root.AssemblyMass * 530
            velocity.VectorVelocity = humanoid.MoveDirection * speed + Vector3.yAxis*y
            velocity.Enabled = true
        end
    else
        tips = mode == "下坠" and "体力耗尽，落地后恢复" or "按住上升即可起飞"
    end
    lastUpdate += dt
    if lastUpdate >= 0.05 then
        local route
        local id = character:GetAttribute("Carrying")
        if id or (mode ~= "地面" and mode ~= "下坠") then route = routeTo(root.Position,height,id) end
        if id then
            local species=life.Species[id]
            local theme=expedition.CreatureWings[species.wingTheme]
            tips = (character:GetAttribute("Radiant") and "闪耀 " or "已捕捉 ")..species.name
                ..(theme and "  ·  "..theme or "").."  ·  回广场交付"
        end
        display(mode,math.max(0,height),power,capacity(),tips,route,id and life.Species[id].name)
        if tuning then tuning.update(height) end
        lastUpdate = 0
    end
end)
