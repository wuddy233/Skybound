local player=game:GetService("Players").LocalPlayer
local shared=script.Parent
local expedition=require(shared:WaitForChild("Expedition"))
local feedback=require(shared:WaitForChild("Feedback"))
local rgb=Color3.fromRGB
local ink,slate,soft=rgb(13,30,52),rgb(28,52,79),rgb(176,201,222)
local mint,gold=rgb(103,237,205),rgb(255,211,105)

return function(scroll,box,note)
    local remote=shared:WaitForChild("Perks")
    local rewards=box(scroll,"Frame","Rewards",0,0,412,540)
    local store=box(scroll,"Frame","Store",0,0,412,490)
    local nextClick=0
    local function request(action,index)
        if time()<nextClick then return end
        nextClick=time()+0.4
        remote:FireServer(player:GetAttribute("HomeRevision"),action,index)
    end
    remote.OnClientEvent:Connect(function(result)
        if result=="gift" then feedback("在线礼物   +400 金币  +3 羽毛",gold)
        elseif result=="daily" then feedback("今日奖励已领取",mint)
        elseif result=="try" then note("体验效果已更新，可随时关闭")
        else note("尚未满足领取条件") end
    end)
    local mission=box(rewards,"Frame","Mission",0,0,412,100,slate)
    local heading=box(mission,"TextLabel","Heading",16,6,380,28,nil,"",14,mint)
    local goal=box(mission,"TextLabel","Goal",16,34,380,32,nil,"",20)
    local progress=box(mission,"Frame","Track",16,77,380,8,ink)
    local fill=box(progress,"Frame","Fill",0,0,0,8,mint)
    box(rewards,"TextLabel","DailyTitle",4,107,404,30,nil,"连续签到   ·   七日循环",16,gold)
    local days={}
    for i,reward in expedition.Days do
        local tile=box(rewards,"TextLabel","Day"..i,(i-1)*59,143,56,76,slate,
            i.." 天\n"..reward[1].." 币\n"..reward[2].." 羽",13)
        tile.TextXAlignment=Enum.TextXAlignment.Center
        days[i]=tile
    end
    local daily=box(rewards,"TextButton","Daily",0,228,412,42,gold,"",16,ink)
    local gift=box(rewards,"TextButton","Gift",0,278,412,42,slate,"",15)
    daily.Activated:Connect(function() request("daily") end)
    gift.Activated:Connect(function() request("gift") end)
    box(rewards,"TextLabel","RouteTitle",4,329,408,30,nil,"A 岛首登 +300 币   /   三种交付送闪耀春风信使",14,mint)
    for i,zone in expedition.Zones do
        local row=box(rewards,"Frame","Zone"..i,0,365+(i-1)*34,412,30,slate)
        box(row,"TextLabel","Title",10,0,104,30,nil,zone[2],14,zone[3])
        box(row,"TextLabel","Height",114,0,70,30,nil,zone[1].." studs",13,soft)
        box(row,"TextLabel","Hint",180,0,230,30,nil,zone[4],14)
    end
    box(store,"TextLabel","Title",6,0,400,38,nil,"体验商店    /    免费切换 · 不消耗 Robux",17,gold)
    local buttons={}
    for i,item in expedition.Goods do
        local row=box(store,"Frame","Item"..i,0,44+(i-1)*64,412,58,slate)
        box(row,"TextLabel","Item",13,3,256,26,nil,item[2],16)
        box(row,"TextLabel","Detail",13,29,282,24,nil,item[3],13,soft)
        local button=box(row,"TextButton","Toggle",304,7,100,44,mint,"",15,ink)
        button.Activated:Connect(function() request("try",i) end)
        buttons[i]=button
    end
    local mute=box(store,"TextButton","Mute",0,436,200,42,slate,"")
    local lite=box(store,"TextButton","Lite",212,436,200,42,slate,"")
    mute.Activated:Connect(function() player:SetAttribute("Muted",not player:GetAttribute("Muted")) end)
    lite.Activated:Connect(function() player:SetAttribute("Lite",not player:GetAttribute("Lite")) end)

    local function attr(name) return player:GetAttribute(name) or 0 end
    return function(page)
        rewards.Visible,store.Visible=page=="rewards",page=="store"
        if rewards.Visible then
            local step=attr("Step")
            local peak=expedition.Islands[attr("Peak")]
            heading.Text="飞行手册    "..step.." / 7     ·     登岛 "..(peak and peak[1] or "—").."     ·     飞行 "..attr("FlightSeconds").." 秒"
            goal.Text=expedition.Tasks[step+1] or (attr("Peak")==#expedition.Islands and "天顶已抵达，继续收集飞鸟！" or "教学完成，挑战天顶 J 岛！")
            fill.Size=UDim2.fromScale(step/7,1)
            local day,claimed=attr("Day"),attr("ClaimDay")
            local streak=attr("Streak")
            local done=day<=claimed
            local cursor=done and streak or (claimed==day-1 and streak%7+1 or 1)
            for i,tile in days do
                tile.BackgroundColor3=i==cursor and gold or slate
                tile.TextColor3=i==cursor and ink or (i<cursor and mint or soft)
            end
            daily.Text=done and "今天已签到" or ("领取第 "..cursor.." 天奖励")
            daily.Interactable=not done
            local waitTime=attr("GiftWait")
            local received=day<=attr("GiftDay")
            gift.Text=received and "在线礼物已领取" or
                (waitTime>0 and (waitTime.." 秒后可领") or "领取在线礼物").."    +400 币   +3 羽毛"
            gift.Interactable=not received and waitTime==0
            return rewards.Size.Y.Offset
        elseif store.Visible then
            for i,button in buttons do
                local enabled=player:GetAttribute(expedition.Goods[i][1])
                button.Text=enabled and "关闭体验" or "免费开启"
                button.TextColor3=enabled and mint or ink
                button.BackgroundColor3=enabled and ink or mint
            end
            mute.Text=player:GetAttribute("Muted") and "音效  ·  关" or "音效  ·  开"
            lite.Text=player:GetAttribute("Lite") and "低特效  ·  开" or "低特效  ·  关"
            return store.Size.Y.Offset
        end
    end
end
