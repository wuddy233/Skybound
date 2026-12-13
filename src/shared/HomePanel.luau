local player=game:GetService("Players").LocalPlayer
local input=game:GetService("UserInputService")
local run=game:GetService("RunService")
local shared=script.Parent
local life=require(shared:WaitForChild("SkyLife"))
local upgrades=require(shared:WaitForChild("Upgrades"))
local garden=require(shared:WaitForChild("HomeGarden"))
local feedback=require(shared:WaitForChild("Feedback"))
local rgb=Color3.fromRGB
local ink,slate,soft=rgb(13,30,52),rgb(28,52,79),rgb(176,201,222)
local snow,mint,gold=rgb(245,251,255),rgb(103,237,205),rgb(255,211,105)
local function box(parent,class,name,x,y,w,h,bg,text,size,color)
    local obj=Instance.new(class)
    obj.Name,obj.BorderSizePixel=name,0
    obj.Size,obj.Position=UDim2.fromOffset(w,h),UDim2.fromOffset(x,y)
    obj.BackgroundTransparency,obj.BackgroundColor3=bg and 0 or 1,bg or ink
    if bg then Instance.new("UICorner",obj).CornerRadius=UDim.new(0,10) end
    if text then
        obj.Text,obj.Font,obj.TextSize,obj.TextColor3=text,Enum.Font.GothamBold,size or 15,color or snow
        if class=="TextLabel" then obj.TextXAlignment=Enum.TextXAlignment.Left end
    end
    obj.Parent=parent
    return obj
end

return function(home)
    local gui=player:WaitForChild("PlayerGui")
    local hud=gui:WaitForChild("SkyboundHUD")
    local remote=shared:WaitForChild("ManageHome")
    local screen=Instance.new("ScreenGui")
    screen.Name,screen.ResetOnSpawn,screen.DisplayOrder,screen.Enabled="HomePanel",false,12,false
    screen.Parent=gui
    local shade=box(screen,"TextButton","Shade",0,0,0,0,ink,"")
    shade.Size,shade.BackgroundTransparency,shade.AutoButtonColor=UDim2.fromScale(1,1),0.35,false
    local card=box(screen,"Frame","Card",0,0,444,540,ink)
    card.Active,card.AnchorPoint,card.Position=true,Vector2.new(0.5,0.5),UDim2.fromScale(0.5,0.5)
    local scale=Instance.new("UIScale",card)
    local pets=box(card,"TextButton","Backpack",12,10,130,40,slate,"生产栏与背包")
    local wings=box(card,"TextButton","Wings",150,10,116,40,slate,"羽翼进阶")
    local close=box(card,"TextButton","Close",390,10,42,40,slate,"×",26)
    local status=box(card,"TextLabel","Save",272,10,116,40,nil,"",13,soft)
    status.TextXAlignment=Enum.TextXAlignment.Center
    local balance=box(card,"TextLabel","Resources",16,54,412,30,nil,"",15,gold)
    local info=box(card,"TextLabel","Hint",10,0,424,36,nil,"",14,mint)
    info.TextXAlignment=Enum.TextXAlignment.Center
    local scroll=box(card,"ScrollingFrame","Content",12,88,420,404)
    scroll.ScrollBarThickness,scroll.ScrollBarImageColor3=4,soft
    scroll.ScrollingDirection=Enum.ScrollingDirection.Y
    local flock=box(scroll,"Frame","Flock",0,0,412,482)
    local stages=box(scroll,"Frame","Stages",0,0,412,458)
    local function layout()
        local size=shade.AbsoluteSize
        if size.X<=0 or size.Y<=0 then return end
        scale.Scale=math.min(1,(size.X-14)/444,(size.Y-12)/298)
        local h=math.min(610,(size.Y-12)/scale.Scale)
        card.Size=UDim2.fromOffset(444,h)
        scroll.Size=UDim2.fromOffset(420,h-128)
        info.Position=UDim2.fromOffset(10,h-38)
    end
    shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    local selected,page,pending,stamp,notice=1,"pets",false,-1,0
    local prompts
    local function note(text)
        info.Text,notice=text,time()+3
    end
    local function send(action,kind)
        if pending or not screen.Enabled or time()<stamp+0.35 then return end
        local revision=player:GetAttribute("HomeRevision")
        if not revision then note("正在读取存档") return end
        if not life.atHome(player,home) then note("回到家园圆台落地后可操作") return end
        pending,stamp=true,time()
        remote:FireServer(revision,action,selected,kind)
    end
    local slots,rows,levels={},{},{}
    for i=1,life.Slots+upgrades.Items.Slots.limit do
        local btn=box(flock,"TextButton","Slot"..i,((i-1)%3)*139,math.floor((i-1)/3)*65,134,59,slate,"",14)
        slots[i]=btn
        btn.Activated:Connect(function()
            if i>upgrades.value(player,"Slots") then note("请到金色升级台按顺序解锁生产栏") return end
            selected,notice=i,0
        end)
    end
    local auto=box(flock,"TextButton","Auto",0,133,202,42,slate,"")
    local remove=box(flock,"TextButton","Remove",210,133,202,42,slate,"")
    auto.Activated:Connect(function() send("auto") end)
    remove.Activated:Connect(function() send("remove") end)
    local title=box(flock,"TextLabel","Heading",3,179,406,32,nil,"",15,snow)
    for kind,species in life.Species do
        local row=box(flock,"Frame","Species"..kind,0,212+(kind-1)*54,412,49,slate)
        box(row,"Frame","Stripe",0,7,5,35,species.color)
        box(row,"TextLabel","Name",14,2,180,23,nil,species.name.." · "..species.quality,15,species.color)
        box(row,"TextLabel","Yield",14,24,180,22,nil,"+"..species.income.." 金币/s   "..species.seconds.."s/羽",13,soft)
        local count=box(row,"TextLabel","Count",190,0,124,49,nil,"",14,snow)
        local equip=box(row,"TextButton","Equip",318,5,88,39,ink,"")
        rows[kind]={count=count,equip=equip}
        equip.Activated:Connect(function() send("equip",kind) end)
    end
    local current=box(stages,"TextLabel","Current",5,0,405,32,nil,"",20)
    local target=box(stages,"TextLabel","Next",5,34,405,28,nil,"",15,soft)
    local bar=box(stages,"Frame","Track",4,69,404,9,slate)
    local fill=box(bar,"Frame","Fill",0,0,0,9,mint)
    local promote=box(stages,"TextButton","Promote",4,91,404,46,mint,"",17,ink)
    promote.Activated:Connect(function() send("wing") end)
    for i,stage in life.Wings do
        local row=box(stages,"Frame","Tier"..i,0,151+38*(i-1),412,34,slate)
        box(row,"TextLabel","Name",10,0,155,34,nil,i.."   "..stage.name,15,stage.color)
        box(row,"TextLabel","Stamina",168,0,116,34,nil,stage.stamina.." 体力",14,snow)
        levels[i]=box(row,"TextLabel","Cost",286,0,120,34,nil,"",14,soft)
    end

    local function render()
        local function attr(key) return player:GetAttribute(key) or 0 end
        local tier=math.max(1,attr("WingTier"))
        local nextWing=life.Wings[tier+1]
        local ready=nextWing and attr("Feathers")>=nextWing.cost
        local atHome=life.atHome(player,home)
        balance.Text=string.format("金币 %d  +%d/s     羽毛 %d     最高 %d studs",attr("Coins"),attr("Income"),attr("Feathers"),attr("BestHeight"))
        status.Text=({practice="练习 · 不保存",loading="读取中",ready="自动存档",saved="已自动保存",retry="保存重试中"})[player:GetAttribute("SaveState")] or "读取中"
        status.TextColor3=(status.Text=="练习 · 不保存" or status.Text=="保存重试中") and gold or soft
        wings.Text=ready and "羽翼可进阶" or "羽翼进阶"
        if pending and time()-stamp>4 then pending=false note("请核对当前状态后再试") end
        if time()>=notice then
            info.Text=not atHome and "当前仅可查看，回到家园圆台后可操作"
                or pending and "处理中…"
                or page=="pets" and "先选栏位，再点放入或替换。手动操作会关闭自动安排。"
                or "生产中的飞鸟持续产出羽毛，进阶后体力上限提高。"
        end
        if page=="pets" then
            local used={}
            for i,btn in slots do
                local kind=attr("Perch"..i)
                local bird=life.Species[kind]
                local locked=i>upgrades.value(player,"Slots")
                btn.BackgroundColor3=selected==i and mint or slate
                btn.TextColor3=selected==i and ink or (locked and gold or (bird and bird.color or snow))
                if locked then
                    btn.Text=i.." 号栏 · 锁定\n"..upgrades.cost("Slots",i-life.Slots-1).." 金币"
                elseif bird then
                    used[kind]=(used[kind] or 0)+1
                    btn.Text=i.."  "..bird.name.."  #"..attr("BirdId"..i).."\n羽毛 "..attr("Progress"..i).." / "..bird.seconds.."s"
                else
                    btn.Text=i.." 号栏\n空闲"
                end
            end
            local occupied=attr("Perch"..selected)>0
            local enabled=player:GetAttribute("AutoEquip")
            auto.Text=enabled and "自动择优 · 已开启" or "开启自动择优"
            auto.TextColor3=enabled and mint or soft
            remove.Text=occupied and ("收回 "..selected.." 号栏的鸟") or "当前栏位空闲"
            remove.TextColor3=occupied and snow or soft
            remove.Interactable=occupied and not pending
            title.Text="宠物背包  ·  共 "..attr("Delivered").." 只      选中 "..selected.." 号栏"
            for kind,row in rows do
                local total=attr("Owned"..kind)
                local free=total-(used[kind] or 0)
                row.count.Text="空闲 "..free.." / 共 "..total
                row.equip.Text=free>0 and (occupied and "替换" or "放入") or (total>0 and "生产中" or "未收集")
                row.equip.BackgroundColor3=free>0 and mint or ink
                row.equip.TextColor3=free>0 and ink or soft
                row.equip.Interactable=free>0 and not pending
            end
        else
            local stage=life.Wings[tier]
            current.Text=tier.." 阶  "..stage.name.."     体力 "..stage.stamina
            current.TextColor3=stage.color
            target.Text=nextWing and ("下一阶  "..nextWing.name.."     体力 "..stage.stamina.." → "..nextWing.stamina) or "天空之翼已达到最高阶"
            fill.Size=UDim2.fromScale(nextWing and math.min(1,attr("Feathers")/nextWing.cost) or 1,1)
            promote.Text=not nextWing and "已满阶" or (ready and ("消耗 "..nextWing.cost.." 根羽毛进阶") or
                ("还差 "..(nextWing.cost-attr("Feathers")).." 根羽毛"))
            promote.BackgroundColor3=ready and mint or slate
            promote.TextColor3=ready and ink or soft
            promote.Interactable=ready and not pending or false
            for i,label in levels do
                label.Text=i<tier and "已解锁" or (i==tier and "当前" or life.Wings[i].cost.." 羽毛")
                label.TextColor3=i==tier and mint or soft
            end
        end
    end

    local function switch(tab)
        page,notice=tab,0
        flock.Visible,stages.Visible=tab=="pets",tab=="wings"
        pets.TextColor3,wings.TextColor3=flock.Visible and mint or soft,stages.Visible and mint or soft
        scroll.CanvasSize=UDim2.fromOffset(0,flock.Visible and 483 or 458)
        scroll.CanvasPosition=Vector2.zero
        render()
    end
    local function hide()
        if not screen.Enabled then return end
        screen.Enabled,hud.Enabled=false,true
        prompts(true)
    end
    local function open(index)
        if not hud.Enabled then return end
        if index and index<=upgrades.value(player,"Slots") then selected=index end
        hud.Enabled,screen.Enabled=false,true
        prompts(false)
        layout()
        switch(index and "pets" or "wings")
        if index and index>upgrades.value(player,"Slots") then note("请前往左侧金色升级台解锁生产栏") end
    end
    prompts=garden.build(home,open)
    hud:WaitForChild("Flock").Activated:Connect(function()
        if not (player.Character and player.Character:GetAttribute("Carrying")) then open(selected) end
    end)
    pets.Activated:Connect(function() switch("pets") end)
    wings.Activated:Connect(function() switch("wings") end)
    close.Activated:Connect(hide)
    shade.Activated:Connect(hide)
    player.CharacterRemoving:Connect(hide)
    input.InputBegan:Connect(function(key,processed)
        if processed then return end
        if screen.Enabled and (key.KeyCode==Enum.KeyCode.F or key.KeyCode==Enum.KeyCode.ButtonB) then hide()
        elseif key.KeyCode==Enum.KeyCode.B then
            if screen.Enabled then hide() else open(selected) end
        end
    end)
    remote.OnClientEvent:Connect(function(result,action,tier)
        pending=false
        if result=="ok" then
            if action=="wing" then
                feedback("进阶成功  ·  "..life.Wings[tier].name,life.Wings[tier].color,true)
                note("进阶成功！体力上限提升至 "..life.Wings[tier].stamina)
            else
                note(action=="auto" and "自动安排设置已更新" or "生产栏已更新，已切换为手动安排")
            end
        else
            local hints={poor="羽毛不足",max="已满阶",missing="没有空闲的同种飞鸟",far="请先返回家园",locked="栏位尚未解锁",changed="状态已变化，请重新选择"}
            note(hints[result] or "请稍后重试")
        end
        if screen.Enabled then render() end
    end)
    local elapsed=0
    run.Heartbeat:Connect(function(dt)
        if not screen.Enabled then return end
        elapsed+=dt
        if elapsed>=0.15 then elapsed=0 render() end
    end)
end
