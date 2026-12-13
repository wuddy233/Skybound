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
    stats.TextColor3, stats.TextSize = gold, 14
    local release = script.Parent:WaitForChild("Release")
    local feedback=require(script.Parent:WaitForChild("Feedback"))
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
    script.Parent:WaitForChild("Reward").OnClientEvent:Connect(function(kind,slot)
        message=slot and ("交付成功！已放入 "..slot.." 号生产栏") or "交付成功！已收入宠物背包"
        feedback(message,mint,true)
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
            stats.Size = UDim2.fromOffset(wide and 256 or 298,50)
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
        guide.Visible, guide.Text = not Input.TouchEnabled and route ~= nil, route or ""
        state.Text = mode
        altitude.Text = string.format("%d studs",math.round(height))
        power.Text = string.format("%d / %d",math.round(energy),capacity)
        fill.Size = UDim2.fromScale(ratio,1)
        fill.BackgroundColor3 = ratio < 0.25 and rgb(255,173,80) or mint
        hint.Text = player:GetAttribute("SaveState")=="loading" and "正在加载家园，完成后即可起飞" or (Input.TouchEnabled and route) or (not pet and time()<untilTime and message) or tips or controls
    end
    return held, update
end
