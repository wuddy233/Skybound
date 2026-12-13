local input = game:GetService("UserInputService")
local rules = require(script.Parent:WaitForChild("DebugRules"))
local rgb = Color3.fromRGB
local ink, slate, line = rgb(14,30,49), rgb(32,56,80), rgb(51,80,105)
local white, muted, mint, gold = rgb(240,249,255), rgb(183,207,226), rgb(96,239,205), rgb(255,206,121)

local function widget(parent, class, name, x, y, w, h, text, bg, color)
    local obj = Instance.new(class)
    obj.Name, obj.Position, obj.Size = name, UDim2.fromOffset(x,y), UDim2.fromOffset(w,h)
    obj.BorderSizePixel = 0
    if bg then
        obj.BackgroundColor3 = bg
        Instance.new("UICorner",obj).CornerRadius = UDim.new(0,8)
    else
        obj.BackgroundTransparency = 1
    end
    if text then
        obj.Text, obj.TextColor3, obj.TextSize = text, color or white, 14
        obj.Font = Enum.Font.GothamMedium
        if class=="TextBox" then obj.ClearTextOnFocus=true end
    end
    obj.Parent = parent
    return obj
end

return function(player)
    local remote = script.Parent:WaitForChild("StudioDebug")
    local gui = Instance.new("ScreenGui")
    gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "SkyboundDebug", false, 50
    local toggle = widget(gui,"TextButton","Toggle",0,0,84,34,"调试  G",ink,mint)
    local panel = widget(gui,"Frame","Panel",0,0,364,492,nil,ink)
    panel.AnchorPoint, panel.Position = Vector2.new(1,0.5), UDim2.new(1,-8,0.5,0)
    panel.Active, panel.Visible = true, false
    local scale = Instance.new("UIScale",panel)
    local function arrange()
        local size = gui.AbsoluteSize
        if size.X<=0 or size.Y<=0 then return end
        scale.Scale = math.min(1,(size.X-16)/364,(size.Y-12)/492)
        if input.TouchEnabled and (size.X<size.Y or size.X<540) then
            toggle.Position = UDim2.new(0.5,-42,0,191)
        else
            toggle.Position = UDim2.new(1,-96,0,108)
        end
    end
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
    gui.Parent = player:WaitForChild("PlayerGui")
    arrange()

    local function button(name,x,y,w,text,bg,color)
        return widget(panel,"TextButton",name,x,y,w,30,text,bg or slate,color)
    end
    local function label(name,y,text,color)
        local obj=widget(panel,"TextLabel",name,14,y,336,24,text,nil,color or muted)
        obj.TextXAlignment=Enum.TextXAlignment.Left
        obj.TextSize=13
        return obj
    end
    local title=label("Title",12,"开发者调试    /    STUDIO",mint)
    title.TextSize=16
    local close=button("Close",290,8,60,"收起")
    local preview=label("Preview",186,"",white)
    local value=widget(panel,"TextBox","Value",14,214,142,34,"",line)
    local apply=button("Apply",164,216,100,"应用",mint,ink)
    local remove=button("Remove",272,216,78,"撤销")
    local caption=label("Caption",256,"条件 · 全部满足时覆盖")
    local add=button("Add",248,252,102,"+ 添加条件")
    local message=label("Message",392,"",gold)
    local notice=label("Notice",421,"首次应用后，本局后续进度不保存",muted)
    local reset=button("Reset",14,450,336,"还原调试前进度并清空规则",slate,gold)

    local selected, active = "Speed", {}
    local fields, rows, count = {}, {}, 0
    local height, pending, confirm = 0, false, false
    local function update(y)
        height=y
        if not panel.Visible then return end
        local base=rules.base(player,selected)
        local current,hit=rules.resolve(active[selected],base,player,height)
        local status=active[selected] and (hit and "命中" or "未命中") or "默认"
        preview.Text=rules.items[selected].profile and ("当前持有  "..base)
            or string.format("基础 %g    →    当前 %g    ·    %s",base,current,status)
        preview.TextColor3=hit and mint or white
        for i=1,count do
            local row=rows[i]
            local n=rules.read(player,height,row.field)
            row.live.Text=string.format("%g",math.floor(n*10)/10)
        end
    end
    local function disarm()
        confirm=false
        reset.Text="还原调试前进度并清空规则"
    end
    local function showRows()
        for i,row in rows do
            for _,obj in row.objects do obj.Visible=i<=count end
            row.fieldButton.Text=rules.names[row.field]
        end
        add.Visible=not rules.items[selected].profile and count<rules.limit
        update(height)
    end
    local function cycle(list,current)
        return list[table.find(list,current)%#list+1]
    end
    for i=1,rules.limit do
        local y=287+(i-1)*35
        local field=button("Field"..i,14,y,106,"高度")
        local op=button("Op"..i,125,y,44,">=")
        local threshold=widget(panel,"TextBox","Threshold"..i,174,y,76,30,"0",line)
        local live=widget(panel,"TextLabel","Live"..i,252,y,62,30,"",nil,mint)
        live.TextSize=12
        local delete=button("Delete"..i,318,y,32,"×")
        local row={field="Height",fieldButton=field,op=op,threshold=threshold,live=live,
            objects={field,op,threshold,live,delete}}
        rows[i]=row
        field.Activated:Connect(function()
            row.field=cycle(rules.fields,row.field)
            showRows()
        end)
        op.Activated:Connect(function() op.Text=cycle(rules.operators,op.Text) end)
        delete.Activated:Connect(function()
            for j=i,count-1 do
                local a,b=rows[j],rows[j+1]
                a.field,a.op.Text,a.threshold.Text=b.field,b.op.Text,b.threshold.Text
            end
            count-=1
            showRows()
        end)
    end
    add.Activated:Connect(function()
        if count>=rules.limit then return end
        count+=1
        local row=rows[count]
        row.field,row.op.Text,row.threshold.Text="Height",">=","100"
        showRows()
    end)

    local function selectItem(key)
        disarm()
        selected=key
        for k,btn in fields do
            btn.BackgroundColor3=k==key and line or slate
            btn.TextColor3=active[k] and mint or white
            btn.Text=(active[k] and "●  " or "")..rules.items[k].name
        end
        local item,rule=rules.items[key],active[key]
        value.Text=tostring(rule and rule.value or rules.base(player,key))
        count=rule and #rule.conditions or 0
        for i=1,count do
            local row,c=rows[i],rule.conditions[i]
            row.field,row.op.Text,row.threshold.Text=c.field,c.op,tostring(c.value)
        end
        apply.Text=item.profile and "设置一次" or "应用规则"
        remove.Visible=rule~=nil
        caption.Text=item.profile and "直接设置当前值，之后随游戏正常变化" or "全部满足才覆盖  ·  绿色为实时值"
        message.Text=item.name.."   "..item.min.." – "..item.max..(item.profile and "  整数" or "")
        showRows()
    end
    for i,key in rules.order do
        local btn=button(key,14+(i-1)%3*114,46+math.floor((i-1)/3)*35,108,rules.items[key].name)
        fields[key]=btn
        btn.Activated:Connect(function() if not pending then selectItem(key) end end)
    end
    local function send(action,n,conditions)
        if pending then return end
        disarm()
        pending=true
        message.Text="等待服务器确认…"
        remote:FireServer(action,selected,n,conditions)
    end
    apply.Activated:Connect(function()
        local conditions={}
        for i=1,count do
            local row=rows[i]
            conditions[i]={field=row.field,op=row.op.Text,value=tonumber(row.threshold.Text)}
        end
        local n=tonumber(value.Text)
        local rule,reason=rules.validate(selected,n,conditions)
        if not rule then message.Text=reason return end
        send("apply",n,conditions)
    end)
    remove.Activated:Connect(function() send("remove") end)
    reset.Visible=false
    reset.Activated:Connect(function()
        if confirm then send("reset") return end
        confirm=true
        reset.Text="再次点击确认丢弃调试期间的进度"
    end)
    remote.OnClientEvent:Connect(function(ok,result,accepted)
        pending=false
        if not ok then message.Text=result return end
        active=accepted
        reset.Visible=true
        notice.Text="调试中  ·  本局后续进度不保存，停止试玩退出"
        notice.TextColor3=gold
        toggle.Text,toggle.TextColor3="调试中",gold
        local once=result=="apply" and rules.items[selected].profile
        local submitted=value.Text
        selectItem(selected)
        -- Replicated attributes may arrive after the server acknowledgment.
        if once then value.Text=submitted end
        message.Text=({reset="已还原进度并清空规则",remove="已撤销此规则",
            apply=once and "已设置一次" or "已应用  ·  收起面板后仍生效"})[result]
    end)
    local function switch()
        panel.Visible=not panel.Visible
        toggle.Visible=not panel.Visible
        disarm()
        if panel.Visible then selectItem(selected) end
    end
    toggle.Activated:Connect(switch)
    close.Activated:Connect(switch)
    input.InputBegan:Connect(function(key,processed)
        if not processed and key.KeyCode==Enum.KeyCode.G and not input:GetFocusedTextBox() then switch() end
    end)
    return {
        update=update,
        value=function(key,base,y)
            if not active[key] then return base end
            return rules.resolve(active[key],base,player,y)
        end,
    }
end
