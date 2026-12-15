local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local shared = script.Parent
local upgrades = require(shared:WaitForChild("Upgrades"))
local air=require(shared:WaitForChild("AirStyles"))
local rgb = Color3.fromRGB
local ink, slate, soft = rgb(13,30,52),rgb(28,52,79),rgb(172,196,218)
local snow, mint, gold = rgb(245,251,255),rgb(103,237,205),rgb(255,211,105)

local function element(parent,class,name,color,radius)
    local obj = Instance.new(class)
    obj.Name, obj.BorderSizePixel = name,0
    obj.BackgroundColor3, obj.BackgroundTransparency = color or ink,color and 0 or 1
    if radius then Instance.new("UICorner",obj).CornerRadius=UDim.new(0,radius) end
    if class ~= "Frame" then
        obj.Text, obj.Font, obj.TextColor3="",Enum.Font.GothamBold,snow
    end
    obj.Parent=parent
    return obj
end
local function label(parent,name,size,color,alignment)
    local obj=element(parent,"TextLabel",name)
    obj.TextSize, obj.TextColor3=size,color
    obj.TextXAlignment=alignment or Enum.TextXAlignment.Left
    return obj
end
local function place(obj,x,y,w,h)
    obj.Position, obj.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)
end

return function(home)
    local player=Players.LocalPlayer
    local gui=player:WaitForChild("PlayerGui")
    local hud=gui:WaitForChild("SkyboundHUD")
    local buy=shared:WaitForChild("BuyUpgrade")
    local feedback=require(shared:WaitForChild("Feedback"))
    local prompt=require(shared:WaitForChild("UpgradeStation"))(home)
    local screen=Instance.new("ScreenGui")
    screen.Name,screen.DisplayOrder,screen.ResetOnSpawn="UpgradeShop",12,false
    screen.Enabled=false
    screen.Parent=gui
    local shade=element(screen,"TextButton","Shade",ink)
    shade.Size,shade.BackgroundTransparency,shade.AutoButtonColor=UDim2.fromScale(1,1),0.38,false
    local panel=element(screen,"Frame","Panel",ink,20)
    panel.Active=true
    panel.AnchorPoint,panel.Position=Vector2.new(0.5,0.5),UDim2.fromScale(0.5,0.5)
    local trim=Instance.new("UIStroke",panel)
    trim.Color,trim.Transparency,trim.Thickness=rgb(107,166,196),0.5,1.5
    local title=label(panel,"Title",22,snow)
    title.Text="金币升级"
    local coin=element(panel,"Frame","Coin",gold,18)
    local stamp=element(coin,"Frame","Stamp",rgb(203,118,27),2)
    stamp.Rotation=45
    place(stamp,7,7,10,10)
    local wallet=label(panel,"Wallet",16,gold,Enum.TextXAlignment.Right)
    local close=element(panel,"TextButton","Close",slate,12)
    close.Text,close.TextSize="×",27
    local info=label(panel,"Feedback",14,soft,Enum.TextXAlignment.Center)
    local rows={}
    local pending, nextClick, noticeUntil = nil,0,0
    local refresh
    local function note(text,color)
        info.Text,info.TextColor3=text,color
        noticeUntil=time()+2.6
    end
    for i,key in upgrades.Order do
        local item=upgrades.Items[key]
        local row=element(panel,"Frame",key,slate,12)
        local name=label(row,"NameLabel",16,snow)
        local level=label(row,"Level",13,soft)
        local effect=label(row,"Effect",15,mint)
        local action=element(row,"TextButton","Buy",gold,10)
        action.TextSize=15
        name.Text=item.name
        local pips={}
        for n=1,item.limit do
            pips[n]=element(row,"Frame","Step"..n,ink,3)
        end
        rows[i]={frame=row,name=name,level=level,effect=effect,action=action,pips=pips}
        action.Activated:Connect(function()
            if pending or time()<nextClick or not screen.Enabled then return end
            local current=upgrades.level(player,key)
            local cost=upgrades.cost(key,current)
            if not cost then return end
            local balance=player:GetAttribute("Coins") or 0
            if balance < cost then
                note("还差 "..(cost-balance).." 金币，交付宠物可持续赚取金币",gold)
                return
            end
            pending=key
            nextClick=time()+0.4
            buy:FireServer(key,current)
            refresh()
            local token=nextClick
            task.delay(4,function()
                if pending and nextClick==token then
                    pending=nil
                    note("请核对当前等级后重试",gold)
                    refresh()
                end
            end)
        end)
    end

    local function layout()
        local size=shade.AbsoluteSize
        if size.X<1 or size.Y<1 then return end
        local width=math.min(size.X-18,490)
        local height=math.min(size.Y-12,468)
        local compact=height<390
        local header=compact and 46 or 64
        local footer=compact and 26 or 40
        local step=(height-header-footer)/#rows
        panel.Size=UDim2.fromOffset(width,height)
        place(coin,15,(header-24)/2,24,24)
        title.TextSize=width<360 and 18 or 22
        place(title,47,0,90,header)
        place(close,width-49,(header-36)/2,36,36)
        wallet.TextSize=width<360 and 13 or 16
        place(wallet,132,0,width-194,header)
        place(info,4,height-footer,width-8,footer)
        info.TextSize=width<366 and 12 or 14
        for i,r in rows do
            local h=step-(compact and 4 or 7)
            place(r.frame,12,header+(i-1)*step,width-24,h)
            local buttonWidth=width<380 and 86 or 107
            local right=width-32-buttonWidth
            local inset=compact and 2 or 5
            place(r.action,right,inset,buttonWidth,h-2*inset)
            if width<420 then
                place(r.name,10,1,93,h/2)
                place(r.level,101,1,65,h/2)
                place(r.effect,10,h/2,right-14,h/2-1)
            else
                place(r.name,14,0,112,h*0.57)
                place(r.level,14,h*0.47,100,h*0.5)
                place(r.effect,126,0,right-129,h*0.74)
            end
            for n,pip in r.pips do
                pip.Visible=width>=420
                local spacing=math.min(22,(right-135)/#r.pips)
                place(pip,126+(n-1)*spacing,h*0.7,spacing-3,5)
            end
            r.name.TextSize=compact and 14 or 16
            r.effect.TextSize=compact and 14 or 15
        end
    end
    shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

    refresh=function()
        local coins=player:GetAttribute("Coins") or 0
        wallet.Text=coins.." 金币"
        for i,key in upgrades.Order do
            local row,item=rows[i],upgrades.Items[key]
            local current=upgrades.level(player,key)
            local value=upgrades.value(player,key)
            local cost=upgrades.cost(key,current)
            row.level.Text=string.format("等级 %d/%d",current,item.limit)
            for n,pip in row.pips do pip.BackgroundColor3=n<=current and mint or rgb(63,93,123) end
            row.effect.Text=(cost and (value.."  →  "..(value+item.step)) or tostring(value)).." "..item.unit
            if key=="Training" then
                local theme=air[current+1]
                row.level.Text=string.format("Lv.%d  %s",current+1,theme.name)
                row.level.TextColor3=theme.shine
                row.level.TextScaled=true
                if cost then row.effect.Text=value.."% → "..(value+item.step).."%  "..air[current+2].name end
                row.effect.TextScaled=true
            end
            local canBuy=cost and cost<=coins
            row.action.BackgroundColor3=canBuy and gold or rgb(44,70,98)
            row.action.TextColor3=canBuy and ink or (cost and soft or mint)
            row.action.Text=pending==key and "升级中" or (cost and cost.." 金币" or "已满级")
            row.action.AutoButtonColor=canBuy and not pending or false
        end
        if time()>=noticeUntil then
            local income=player:GetAttribute("Income") or 0
            info.TextColor3=soft
            info.Text=income>0 and ("家园每秒产出 "..income.." 金币") or "交付宠物并放入生产栏赚取金币"
            if player:GetAttribute("SaveState")=="practice" then info.Text..="  ·  练习模式" end
        end
    end

    local function toggle(open)
        prompt.Enabled=not open
        hud.Enabled=not open
        screen.Enabled=open
        if open then
            noticeUntil=0
            layout()
            refresh()
        end
    end
    hud:GetPropertyChangedSignal("Enabled"):Connect(function()
        prompt.Enabled=hud.Enabled
    end)
    prompt.Triggered:Connect(function()
        if hud.Enabled and upgrades.near(player,home) then toggle(true) end
    end)
    close.Activated:Connect(function() toggle(false) end)
    shade.Activated:Connect(function() toggle(false) end)
    Input.InputBegan:Connect(function(key,processed)
        if screen.Enabled and not processed and (key.KeyCode==Enum.KeyCode.E or key.KeyCode==Enum.KeyCode.ButtonB) then
            toggle(false)
        end
    end)
    buy.OnClientEvent:Connect(function(key,status,level,cost)
        if key~=pending then return end
        pending=nil
        if status=="ok" then
            feedback(upgrades.Items[key].name.."  +"..upgrades.Items[key].step,gold,true)
            if key=="Training" then
                note("解锁 Lv."..(level+1).."  "..air[level+1].name.."  ·  前往青色训练台试飞",mint)
            else
                note(string.format("%s已升至 %d 级，花费 %d 金币",upgrades.Items[key].name,level,cost),mint)
            end
        else
            local errors={far="请回到升级台旁",poor="金币不足",max="已经满级",changed="等级已变更，请重新选择"}
            note(errors[status] or "请重试",gold)
        end
        refresh()
    end)
    local elapsed=0
    Run.Heartbeat:Connect(function(dt)
        if not screen.Enabled then return end
        if not upgrades.near(player,home) then toggle(false) return end
        elapsed+=dt
        if elapsed>=0.15 then
            elapsed=0
            refresh()
        end
    end)
end
