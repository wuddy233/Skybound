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
    gui.Parent = playerGui
    local controls = Input.TouchEnabled and "按住上升  ·  松开滑翔  ·  按住俯冲" or "空格上升   /   松开滑翔   /   Q 俯冲"
    local function update(mode,height,ratio,tips,route)
        guide.Visible, guide.Text = not Input.TouchEnabled and route ~= nil, route or ""
        state.Text = mode
        altitude.Text = string.format("%d studs",math.round(height))
        power.Text = string.format("体力 %d",math.round(ratio*100))
        fill.Size = UDim2.fromScale(ratio,1)
        fill.BackgroundColor3 = ratio < 0.25 and rgb(255,173,80) or mint
        hint.Text = (Input.TouchEnabled and route) or tips or controls
    end
    return held, update
end
