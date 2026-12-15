local styles=require(script.Parent:WaitForChild("AirStyles"))
local Input = game:GetService("UserInputService")
local rgb = Color3.fromRGB
local ink, snow, mint = rgb(15,33,56), rgb(241,251,255), rgb(92,241,209)
local function box(parent, class, name, x, y, w, h, color, radius)
    local obj = Instance.new(class)
    obj.Name, obj.Size = name, UDim2.fromOffset(w,h)
    obj.Position = UDim2.fromOffset(x,y)
    obj.BorderSizePixel = 0
    obj.BackgroundColor3 = color or ink
    if radius then
        Instance.new("UICorner",obj).CornerRadius = UDim.new(0,radius)
    else
        obj.BackgroundTransparency = 1
    end
    if class ~= "Frame" then
        obj.Font, obj.TextSize, obj.TextColor3 = Enum.Font.GothamBold, 15, snow
        obj.Text = ""
    end
    obj.Parent = parent
    return obj
end

return function(playerGui)
    local gui = Instance.new("ScreenGui")
    gui.Name, gui.ResetOnSpawn = "SkyboundHUD", false
    local card = box(gui,"Frame","Status",0,0,298,80,ink,16)
    card.AnchorPoint, card.Position = Vector2.new(0.5,1), UDim2.new(0.5,0,1,-20)
    card.BackgroundTransparency = 0.06
    local state = box(card,"TextLabel","State",16,6,84,26)
    state.TextXAlignment, state.TextColor3 = Enum.TextXAlignment.Left, mint
    local altitude = box(card,"TextLabel","Altitude",90,6,110,26)
    local power = box(card,"TextLabel","Stamina",200,6,82,26)
    power.TextXAlignment = Enum.TextXAlignment.Right
    local track = box(card,"Frame","Track",16,35,266,8,rgb(52,78,96),4)
    local fill = box(track,"Frame","Fill",0,0,266,8,mint,4)
    local hint = box(card,"TextLabel","Hint",4,48,290,25)
    hint.TextSize, hint.TextColor3 = 13, rgb(187,212,230)
    local guide = box(card,"TextLabel","Guide",0,0,242,28,ink,14)
    guide.AnchorPoint, guide.Position = Vector2.new(0.5,1), UDim2.new(0.5,0,0,-5)
    guide.TextSize, guide.TextColor3 = 14, mint
    local held = {}
    if Input.TouchEnabled then
        card.Position, card.AnchorPoint = UDim2.new(0.5,0,0,6), Vector2.new(0.5,0)
        guide.AnchorPoint, guide.Position = Vector2.new(0.5,0), UDim2.new(0.5,0,1,4)
        local function button(name, label, x)
            local btn = box(gui,"TextButton",name,0,0,66,50,ink,16)
            btn.Position, btn.Text = UDim2.new(1,x,1,-192), label
            btn.TextColor3 = mint
            btn.InputBegan:Connect(function(key)
                if key.UserInputType == Enum.UserInputType.Touch then held[name] = key end
            end)
        end
        button("Up","上升",-82)
        button("Down","俯冲",-156)
        Input.InputEnded:Connect(function(key)
            for name, touch in held do
                if touch == key then held[name] = nil end
            end
        end)
        Input.WindowFocusReleased:Connect(function() table.clear(held) end)
    end
    local player = game:GetService("Players").LocalPlayer
    local stats = box(gui,"TextButton","Flock",16,14,260,36,ink,14)
    local gold = rgb(255,223,136)
    local mission=box(gui,"TextButton","Mission",16,76,260,48,ink,12)
    local expedition=require(script.Parent:WaitForChild("Expedition"))
    local ascent=require(script.Parent:WaitForChild("WorldAscent"))
    mission.TextColor3,mission.TextSize=mint,14
    local burst=box(gui,"TextButton","Burst",0,0,102,42,ink,14)
    burst.AnchorPoint,burst.Position=Vector2.new(1,0),UDim2.new(1,-12,0,12)
    burst.TextColor3=mint
    burst.Activated:Connect(function() held.Burst=true end)
    local explore=box(gui,"TextButton","Explore",0,0,102,40,ink,14)
    explore.AnchorPoint,explore.Position=Vector2.new(1,0),UDim2.new(1,-12,0,60)
    local train=script.Parent:WaitForChild("Train")
    local ring=require(script.Parent:WaitForChild("WindRing"))
    local upgrades=require(script.Parent:WaitForChild("Upgrades"))
    local perks=script.Parent:WaitForChild("Perks")
    explore.Activated:Connect(function()
        perks:FireServer(player:GetAttribute("HomeRevision"),"explore")
    end)
    stats.TextColor3, stats.TextSize = gold, 14
    local release = script.Parent:WaitForChild("Release")
    local feedback=require(script.Parent:WaitForChild("Feedback"))
    train.OnClientEvent:Connect(function(code)
        if code=="full" then feedback("训练已满  ·  进阶后可继续",gold) end
    end)
    local function trained() return player:GetAttribute("Trained") or 0 end
    local before=trained()
    player:GetAttributeChangedSignal("Trained"):Connect(function()
        local value=trained()
        if value>before and player.Character and player.Character:GetAttribute("TrainingStart") then
            feedback("体力上限 +"..(value-before),mint)
        end
        before=value
    end)
    local carrying
    stats.TextWrapped=true
    stats.Size=UDim2.fromOffset(260,58)
    power.TextSize=13
    local function letGo()
        if carrying then release:FireServer() end
    end
    stats.Activated:Connect(letGo)
    Input.InputBegan:Connect(function(key,processed)
        if not processed and key.KeyCode == Enum.KeyCode.X then letGo() end
    end)
    local untilTime, message = 0, ""
    local function refresh()
        stats.AutoButtonColor = true
        stats.TextColor3 = carrying and mint or gold
        if carrying then
            stats.Text = carrying..(Input.TouchEnabled and "   /   点此放飞" or "   /   按 X 放飞")
            return
        end
        local status=player:GetAttribute("SaveState")
        local suffix=({practice="家园 · 练习不保存",retry="家园 · 保存重试中",loading="读取中"})[status] or "打开家园"
        stats.Text=string.format("金币 %d  +%d/s    羽毛 %d\n羽翼 %d 阶    ·    %s",
            player:GetAttribute("Coins") or 0,player:GetAttribute("Income") or 0,
            player:GetAttribute("Feathers") or 0,player:GetAttribute("WingTier") or 1,suffix)
    end
    for _,key in {"WingTier","Coins","Income","Feathers","SaveState"} do
        player:GetAttributeChangedSignal(key):Connect(refresh)
    end
    local life=require(script.Parent:WaitForChild("SkyLife"))
    player:GetAttributeChangedSignal("Step"):Connect(function()
        local step=player:GetAttribute("Step")
        if step==6 then feedback("A 岛首登  +300 金币",gold)
        elseif step==7 then feedback("获得闪耀春风信使",gold,true) end
    end)
    script.Parent:WaitForChild("Reward").OnClientEvent:Connect(function(kind,slot,first,shiny)
        message=slot and ("交付成功！已放入 "..slot.." 号生产栏") or "交付成功！已收入宠物背包"
        if shiny then
            feedback("闪耀  ·  "..life.Species[kind].name.."   产币 ×2",gold,true)
        elseif first then
            feedback("图鉴点亮  ·  "..life.Species[kind].name,life.Species[kind].color,true)
        else
            feedback(message,mint,true)
        end
        untilTime=time()+3.5
    end)
    local previous,earned,last=nil,0,0
    local feathers
    local function track()
        local coins=player:GetAttribute("Coins") or 0
        local count=player:GetAttribute("Feathers") or 0
        if player:GetAttribute("HomeRevision") and player:GetAttribute("SaveState")~="loading" then
            if previous then earned+=math.max(0,coins-previous) end
            if feathers and count>feathers then
                feedback("羽毛 +"..(count-feathers),mint)
                last=time()
            elseif earned>0 and time()-last>=5 and gui.Enabled and not carrying then
                feedback("金币 +"..earned,gold)
                earned,last=0,time()
            end
            previous,feathers=coins,count
        end
    end
    for _,key in {"HomeRevision","Coins","Feathers","SaveState"} do
        player:GetAttributeChangedSignal(key):Connect(track)
    end
    track()
    refresh()
    if Input.TouchEnabled then
        local scale = Instance.new("UIScale",card)
        local originalMinZoom = player.CameraMinZoomDistance
        local function arrange()
            local size = gui.AbsoluteSize
            if size.X <= 0 or size.Y <= 0 then return end
            -- Fit the wing tips and companion in a narrow portrait viewport.
            player.CameraMinZoomDistance = size.X < size.Y and math.max(originalMinZoom,20) or originalMinZoom
            local wide = size.X > size.Y and size.X >= 540
            local anchor = wide and 0 or 0.5
            local x = wide and 10 or 0
            scale.Scale = wide and 0.86 or 1
            card.AnchorPoint = Vector2.new(anchor,0)
            card.Position = UDim2.new(anchor,x,0,6)
            stats.AnchorPoint = card.AnchorPoint
            stats.Position = UDim2.new(anchor,x,0,wide and 79 or 90)
            stats.Size = UDim2.fromOffset(wide and 256 or 298,46)
            mission.AnchorPoint=card.AnchorPoint
            mission.Position=UDim2.new(anchor,x,0,wide and 128 or 139)
            mission.Size=UDim2.fromOffset(wide and 256 or 298,42)
            burst.Position=wide and UDim2.new(1,-12,0,12) or UDim2.new(1,-12,0,188)
            explore.Position=wide and UDim2.new(1,-12,0,60) or UDim2.new(0,12,0,188)
            explore.AnchorPoint=Vector2.new(wide and 1 or 0,0)
        end
        stats.TextSize = 13
        gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
        arrange()
    end
    gui.Parent = playerGui
    local controls = Input.TouchEnabled and "按住上升  ·  松开滑翔  ·  按住俯冲" or "空格上升   /   松开滑翔   /   Q 俯冲"
    local function update(mode,height,energy,capacity,tips,route,pet)
        local ratio=energy/capacity
        if carrying~=pet then
            carrying=pet
            refresh()
        end
        local step=player:GetAttribute("Step") or 0
        local zone=ascent.atPlayer(height) or expedition.Zones[expedition.zone(height)]
        local weather=expedition.weather(workspace:GetServerTimeNow(),height)
        mission.TextColor3=zone[3]
        mission.Text=zone[2].."   ·   "..weather.."   /   奖励\n"..(step<7 and ((step+1).."/7  "..expedition.Tasks[step+1]) or zone[4])
        local active=mode=="气流训练"
        explore.Visible=not active
        local exploring=player:GetAttribute("Explore")
        explore.Text=exploring and "探路 · 不抓" or "自动捕捉"
        explore.TextColor3=exploring and gold or mint
        burst.Visible=not active and (player:GetAttribute("WingTier") or 1)>=2
        local cooldown=math.ceil((held.NextBurst or 0)-time())
        burst.Text=cooldown>0 and ("疾风 "..cooldown.."s") or (Input.TouchEnabled and "疾风" or "疾风  [R]")
        guide.Visible, guide.Text = not Input.TouchEnabled and route ~= nil, route or ""
        state.Text = mode
        altitude.Text = string.format("%d studs",math.round(height))
        power.Text = string.format("%d / %d",math.round(energy),capacity)
        fill.Size = UDim2.fromScale(ratio,1)
        fill.BackgroundColor3 = ratio < 0.25 and rgb(255,173,80) or mint
        if active then
            local percent=player:GetAttribute("TrainingProgress") or 0
            local limit=ring.limit(capacity-trained())
            local speed=upgrades.value(player,"Training")
            altitude.Text="已练 +"..trained().." / "..limit
            fill.Size,fill.BackgroundColor3=UDim2.fromScale(percent/100,1),gold
            hint.Text=string.format("训练效率 %d%%   ·   下次体力上限 +1   %d%%",speed,percent)
            local tier=styles.tier(player)
            mission.TextColor3=styles[tier].shine
            mission.Text="Lv."..tier.."  "..styles[tier].name.."   ·   自动训练中\n转向或点离开可退出，进度保留"
            return
        end
        hint.Text = player:GetAttribute("SaveState")=="loading" and "正在加载家园，完成后即可起飞" or (Input.TouchEnabled and route) or (not pet and time()<untilTime and message) or tips or controls
    end
    return held, update
end
