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
task.spawn(function() require(shared:WaitForChild("Flock"))(home) end)
task.spawn(function() require(shared:WaitForChild("UpgradePanel"))(home) end)
task.spawn(function() require(shared:WaitForChild("HomePanel"))(home) end)
local function capacity()
    return life.capacity(player:GetAttribute("WingTier") or 1)
end
local nextIsland = {SkyboundCourse = "A", A = "B", B = "C"}
local directions = {"正前", "右前", "右侧", "右后", "后方", "左后", "左侧", "左前"}
local target
local function routeTo(pos, height, carrying)
    local goal = carrying and home or (target and course:GetAttribute(target))
    if not goal then return end
    local delta = (goal-pos) * Vector3.new(1,0,1)
    local distance = math.round(delta.Magnitude)
    local dy = math.round(goal.Y-home.Y-height)
    local right = workspace.CurrentCamera.CFrame.RightVector
    local forward = Vector3.yAxis:Cross(right)
    local angle = math.atan2(delta:Dot(right),delta:Dot(forward))
    local dir = directions[math.round(angle*4/math.pi)%8+1]
    if carrying then
        if distance <= 23 then return "家园上方   ·   降落到圆台交付" end
        return string.format("返回家园   ·   %s %d   ·   高度 %d",dir,distance,math.max(0,math.round(height)))
    end
    if distance < 15 and dy <= 0 then return target.." 岛   ·   松开上升，准备降落" end
    local vertical = dy > 0 and "上升 "..dy or "下降 "..(-dy)
    return string.format("%s 岛   ·   %s %d   ·   %s",target,dir,distance,vertical)
end
local launch = shared:WaitForChild("Launch")
local character, root, humanoid, velocity
local mode, elapsed, power = "地面", 0, cfg.Stamina

player:GetAttributeChangedSignal("WingTier"):Connect(function()
    if mode=="地面" then power=capacity() end
end)
local function bind(model)
    local hrp = model:WaitForChild("HumanoidRootPart")
    local hum = model:WaitForChild("Humanoid")
    if player.Character ~= model or character == model then return end
    character, root, humanoid = model, hrp, hum
    mode, elapsed, power = "地面", 0, capacity()
    local anchor = Instance.new("Attachment")
    anchor.Name, anchor.Parent = "FlightAnchor", root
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
    local speed = math.sqrt(2 * workspace.Gravity * upgrades.value(player,"Launch"))
    root:ApplyImpulse(Vector3.yAxis * root.AssemblyMass * (speed - root.AssemblyLinearVelocity.Y))
end)

local function key(code)
    return not input:GetFocusedTextBox() and input:IsKeyDown(code)
end
local lastUpdate = 0
run.PreSimulation:Connect(function(dt)
    if not root or not root.Parent or not humanoid.Parent or humanoid.Health <= 0 or humanoid.Sit then
        if velocity then velocity.Enabled = false end
        mode = "地面"
        return
    end
    elapsed += dt
    local ground = humanoid.FloorMaterial ~= Enum.Material.Air
    local falling = root.AssemblyLinearVelocity.Y <= 0
    local height = root.Position.Y - home.Y - humanoid.HipHeight - root.Size.Y*0.5
    local tips
    local nextWing=life.Wings[(player:GetAttribute("WingTier") or 1)+1]
    if mode == "弹射" and (elapsed < 0.12 or not falling) then
        tips = input.TouchEnabled and "按住上升，飞向浮岛" or "按住空格上升，WASD 控制方向"
    elseif ground and (mode == "地面" or falling or math.abs(root.AssemblyLinearVelocity.Y) < 3) then
        velocity.Enabled = false
        mode = "地面"
        power = math.min(capacity(), power + dt * upgrades.value(player,"Regen"))
        if height > 480 then
            tips = "已抵达 C 岛！"
        elseif nextWing and (player:GetAttribute("Feathers") or 0)>=nextWing.cost and life.atHome(player,home) then
            tips = "羽毛够了！打开家园 → 羽翼，消耗 "..nextWing.cost.." 根进阶"
        elseif (root.Position-home).Magnitude <= life.HomeRadius and upgrades.level(player,"Launch")==0
            and (player:GetAttribute("Coins") or 0) >= upgrades.Items.Launch.price then
            tips = "金币够了！前往金色升级台提升蹦床高度"
        else
            tips = power < capacity() and "落地恢复体力" or "踏上蹦床，靠近飞鸟自动捕捉"
        end
    elseif mode == "弹射" or mode == "滑翔" or mode == "上升" or mode == "俯冲" then
        local dive = held.Down or key(Enum.KeyCode.Q)
        local climb = not dive and (held.Up or key(Enum.KeyCode.Space))
        mode = dive and "俯冲" or climb and "上升" or "滑翔"
        local y = dive and -cfg.Dive or climb and cfg.Climb or -cfg.Glide
        power = math.max(0, power - dt * (climb and cfg.ClimbCost or cfg.GlideCost))
        if power <= 0 then
            mode = "下坠"
            velocity.Enabled = false
        else
            velocity.MaxForce = root.AssemblyMass * 530
            velocity.VectorVelocity = humanoid.MoveDirection * upgrades.value(player,"Speed") + Vector3.yAxis*y
            velocity.Enabled = true
        end
    else
        tips = mode == "下坠" and "体力耗尽，落地后恢复" or "走上青色蹦床起飞"
    end
    lastUpdate += dt
    if lastUpdate >= 0.05 then
        local route
        local id = character:GetAttribute("Carrying")
        if id or (mode ~= "地面" and mode ~= "下坠") then route = routeTo(root.Position,height,id) end
        if id then
            tips = "已捕捉 "..life.Species[id].name.."   ·   回家落地交付"
        end
        display(mode,math.max(0,height),power,capacity(),tips,route,id and life.Species[id].name)
        lastUpdate = 0
    end
end)
