-- Read-only collection and live list of destinations for the home panel.
local players=game:GetService("Players")
local me=players.LocalPlayer
local life=require(script.Parent:WaitForChild("SkyLife"))
local rgb=Color3.fromRGB
local ink,slate,soft=rgb(13,30,52),rgb(28,52,79),rgb(176,201,222)
local mint,gold=rgb(103,237,205),rgb(255,211,105)

return function(scroll,box,note,hide)
    local visit=script.Parent:WaitForChild("VisitHome")
    local book=box(scroll,"Frame","Collection",0,0,412,68+#life.Species*82)
    local heading=box(book,"TextLabel","Summary",4,0,404,34,nil,"",19,mint)
    local track=box(book,"Frame","Track",4,40,404,8,slate)
    local fill=box(track,"Frame","Fill",0,0,0,8,mint)
    local cards={}
    for i in life.Species do
        local row=box(book,"Frame","Entry"..i,0,62+(i-1)*82,412,75,slate)
        local number=box(row,"TextLabel","Number",10,12,49,50,ink,string.format("%02d",i),18)
        number.TextXAlignment=Enum.TextXAlignment.Center
        local name=box(row,"TextLabel","Name",72,6,201,28,nil,"",17)
        local count=box(row,"TextLabel","Count",274,6,124,28,nil,"",15)
        count.TextXAlignment=Enum.TextXAlignment.Right
        local detail=box(row,"TextLabel","Details",72,37,330,28,nil,"",14,soft)
        local range="航线 "..life.altitudes(i)
        cards[i]={number=number,name=name,count=count,detail=detail,range=range}
    end
    local function collection()
        local total=0
        for i,row in cards do
            local bird=life.Species[i]
            local count=me:GetAttribute("Owned"..i) or 0
            local known=count>0
            if known then total+=1 end
            local color=known and bird.color or soft
            row.number.TextColor3,row.name.TextColor3=color,color
            row.name.Text=(known and bird.name or "未发现").."  ·  "..bird.quality
            row.count.TextColor3=known and mint or soft
            row.count.Text=known and ("已收集 "..count.." 只") or "待交付"
            local hint=bird.hidden and "    进入 65 studs 内可见" or "    带回一只即可点亮"
            row.detail.Text=row.range..(known and ("    +"..bird.income.." 金币/s    "..bird.seconds.."s/羽") or hint)
        end
        heading.Text=(total==#cards and "全图鉴达成" or "天空图鉴").."   "..total.." / "..#cards
        fill.Size=UDim2.fromScale(total/#cards,1)
        return book.Size.Y.Offset
    end

    local directory=box(scroll,"Frame","Directory",0,0,412,150)
    local readyAt=0
    local function travel(target)
        if time()<readyAt then note("请稍后再传送") return end
        if not me:GetAttribute("HomePlot") then note("正在分配家园") return end
        readyAt=time()+1.1
        visit:FireServer(target)
    end
    visit.OnClientEvent:Connect(function(result)
        if result=="ok" then hide()
        elseif result=="training" then note("请先退出环形气流训练")
        elseif result=="gone" then note("基地主人已离开，请选择其他家园")
        else note("请先落地，交付或放飞携带的宠物后再传送") end
    end)
    local own=box(directory,"TextButton","Mine",0,2,202,48,mint,"我的家园",16,ink)
    local hub=box(directory,"TextButton","Hub",210,2,202,48,gold,"返回广场",16,ink)
    own.Activated:Connect(function() travel(me) end)
    hub.Activated:Connect(function() travel("Hub") end)
    local title=box(directory,"TextLabel","Title",4,60,404,38,nil,"",16,soft)
    local rows={}
    local function destinations()
        local index=me:GetAttribute("HomePlot")
        own.Text=index and ("我的家园  ·  "..index.." 号基地") or "分配中…"
        local owners,present={},{}
        for _,owner in players:GetPlayers() do
            if owner~=me and owner:GetAttribute("HomePlot") then
                present[owner]=owner:GetAttribute("HomePlot")
                table.insert(owners,owner)
            end
        end
        table.sort(owners,function(a,b) return present[a]<present[b] end)
        for owner,row in rows do
            if not present[owner] then
                row.frame:Destroy()
                rows[owner]=nil
            end
        end
        title.Text=#owners>0 and ("可拜访的家园  ·  "..#owners) or "暂无其他基地主人在线"
        for i,owner in owners do
            local row=rows[owner]
            if not row then
                local frame=box(directory,"Frame","Host_"..owner.UserId,0,0,412,62,slate)
                local name=box(frame,"TextLabel","Owner",14,4,274,27,nil,"",16)
                name.TextTruncate=Enum.TextTruncate.AtEnd
                local stats=box(frame,"TextLabel","Stats",14,31,274,24,nil,"",14,soft)
                local button=box(frame,"TextButton","Visit",298,9,104,44,ink,"拜访",15,mint)
                button.Activated:Connect(function() travel(owner) end)
                row={frame=frame,name=name,stats=stats}
                rows[owner]=row
            end
            row.frame.Position=UDim2.fromOffset(0,104+(i-1)*70)
            row.name.Text=present[owner].." 号基地   @"..owner.Name
            row.stats.Text=string.format("羽翼 %d 阶     +%d 金币/s",owner:GetAttribute("WingTier") or 1,owner:GetAttribute("Income") or 0)
        end
        directory.Size=UDim2.fromOffset(412,106+#owners*70)
        return directory.Size.Y.Offset
    end

    return function(page)
        book.Visible,directory.Visible=page=="book",page=="visit"
        if book.Visible then return collection() end
        if directory.Visible then return destinations() end
    end
end
