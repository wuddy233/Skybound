local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local shared = script.Parent
local life = require(shared:WaitForChild("SkyLife"))
local upgrades = require(shared:WaitForChild("Upgrades"))
local expedition=require(shared:WaitForChild("Expedition"))
local garden=require(shared:WaitForChild("HomeGarden"))
local art = require(shared:WaitForChild("Plumage"))

return function(home,open)
    local wild = shared:WaitForChild("Wild")
    local hud=Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("SkyboundHUD")
    local visuals = Instance.new("Folder")
    visuals.Name, visuals.Parent = "SkyboundVisuals", workspace
    local tracks, birds, perches = {}, {}, {}
    local visiblePlayers={}
    local tint=Instance.new("ColorCorrectionEffect",game:GetService("Lighting"))
    tint.Name="SkyboundWeather"
    local colors={
        ["雷雨"]=Color3.fromRGB(198,206,255),["星辉"]=Color3.fromRGB(253,224,255),
        ["顺风"]=Color3.fromRGB(222,250,255),["晴朗"]=Color3.fromRGB(255,255,255),
    }
    local function clear(obj)
        if obj then obj.model:Destroy() end
    end
    local function cleanup(player)
        local track=tracks[player]
        if track then
            clear(track.wings)
            clear(track.friend)
            tracks[player]=nil
        end
    end
    local function removeGarden(player)
        local plot=perches[player]
        if not plot then return end
        for _,bird in plot.birds do clear(bird) end
        plot.model:Destroy()
        perches[player]=nil
    end
    Players.PlayerRemoving:Connect(function(player)
        visiblePlayers[player]=nil
        cleanup(player)
        removeGarden(player)
    end)

    local function makeBird(id,scale,shiny)
        local m,step=art.bird(visuals,id,scale,shiny)
        return {id=id,model=m,step=step,shiny=shiny}
    end
    local function drawPlayer(player,t,dt)
        local avatar=player.Character
        local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
        local hum=avatar and avatar:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health<=0 then cleanup(player) return end
        local lite=Players.LocalPlayer:GetAttribute("Lite")
        local record=tracks[player]
        if not record or record.root~=root then
            cleanup(player)
            record={root=root}
            tracks[player]=record
        end
        local tier=player:GetAttribute("WingTier") or 1
        local trail,skin=player:GetAttribute("Trail"),player:GetAttribute("Skin")
        if record.tier~=tier or record.trail~=trail or record.skin~=skin or record.lite~=lite then
            record.trail,record.skin,record.lite=trail,skin,lite
            clear(record.wings)
            local m,step=art.wings(visuals,tier,trail,skin,lite)
            record.wings,record.tier={model=m,step=step},tier
        end
        record.wings.step(root,t,hum.FloorMaterial==Enum.Material.Air,dt)
        local id=avatar:GetAttribute("Carrying")
        local radiant=avatar:GetAttribute("Radiant")
        if record.id~=id or record.radiant~=radiant then
            record.radiant=radiant
            clear(record.friend)
            record.id,record.friend=id,id and makeBird(id,0.67,radiant)
        end
        local f=record.friend
        if f then
            local goal=root.CFrame*CFrame.new(3.7,2.75+0.23*math.sin(t*4),1.3)*CFrame.Angles(0,2.51,0)
            f.pose=(f.pose or goal):Lerp(goal,1-math.exp(-dt*9))
            f.step(f.pose,t)
        end
    end

    local function refresh(t)
        local camera=workspace.CurrentCamera.CFrame.Position
        local avatar=Players.LocalPlayer.Character
        local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
        local origin=root and root.Position or camera
        local lite=Players.LocalPlayer:GetAttribute("Lite")
        local zone=expedition.Zones[expedition.zone(origin.Y-home.Y)]
        local sky=expedition.weather(t,origin.Y-home.Y)
        tint.Enabled=not lite
        tint.TintColor=colors[sky]:Lerp(zone[3],0.065)
        tint.Brightness=sky=="雷雨" and -0.07 or 0.01
        tint.Saturation=sky=="星辉" and 0.16 or 0.04
        for i,path in life.Paths do
            local id=path[1]
            local species=life.Species[id]
            local visible=(wild:GetAttribute("Until"..i) or 0)<=t and
                (camera-home-path[2]).Magnitude<(lite and 150 or 245)
            if visible and species.hidden then visible=(origin-life.path(i,t,home)).Magnitude<65 end
            local shiny=expedition.shiny(i,t,path[2].Y)
            if visible and (not birds[i] or birds[i].shiny~=shiny) then
                clear(birds[i])
                local b=makeBird(id,1.22+0.09*math.min(id,6),shiny)
                art.label(b.model.Body,(shiny and "★" or "")..species.name.." +"..species.income*(shiny and 2 or 1).."/s",Color3.fromRGB(255,239,159))
                birds[i]=b
            elseif not visible and birds[i] then
                clear(birds[i])
                birds[i]=nil
            end
        end
        local nearby={}
        for _,owner in Players:GetPlayers() do
            local model=owner.Character
            local hrp=model and model:FindFirstChild("HumanoidRootPart")
            if hrp and owner~=Players.LocalPlayer then
                local distance=(camera-hrp.Position).Magnitude
                if distance<(lite and 75 or 180) then
                    table.insert(nearby,{owner,distance})
                end
            end
            local index=owner:GetAttribute("HomePlot")
            local center=index and life.plot(home,index)
            local plot=perches[owner]
            if not center or (camera-center).Magnitude>(lite and 60 or 100) then
                removeGarden(owner)
                continue
            end
            if not plot or plot.center~=center then
                removeGarden(owner)
                local model,update=garden.build(center,open,owner)
                plot={center=center,model=model,refresh=update,birds={}}
                perches[owner]=plot
            end
            plot.refresh(hud.Enabled)
            for i=1,life.Slots+upgrades.Items.Slots.limit do
                local id=owner:GetAttribute("Perch"..i)
                local shiny=owner:GetAttribute("Shiny"..i)
                if id~=(plot.birds[i] and plot.birds[i].id) or (id and plot.birds[i].shiny~=shiny) then
                    clear(plot.birds[i])
                    plot.birds[i]=id and makeBird(id,0.91,shiny)
                end
            end
        end
        table.sort(nearby,function(a,b) return a[2]<b[2] end)
        table.clear(visiblePlayers)
        visiblePlayers[Players.LocalPlayer]=true
        for i=1,math.min(#nearby,lite and 4 or 10) do visiblePlayers[nearby[i][1]]=true end
        for player in tracks do if not visiblePlayers[player] then cleanup(player) end end
    end
    local nextCheck,nextPerch=0,0
    RunService.PreRender:Connect(function(dt)
        local t=workspace:GetServerTimeNow()
        if t>=nextCheck then refresh(t) nextCheck=t+0.1 end
        for i,b in birds do
            local pos,dir=life.path(i,t,home)
            b.step(CFrame.lookAt(pos,pos+dir),t+i)
        end
        if t>=nextPerch then
            nextPerch=t+1/20
            for _,plot in perches do
                for i,b in plot.birds do
                    local pt=garden.position(plot.center,i)+Vector3.new(0,1.68+0.08*math.sin(t*3+i),0)
                    b.step(CFrame.lookAt(pt,pt+Vector3.new(-1,0,0.45)),t,true)
                end
            end
        end
        for player in visiblePlayers do drawPlayer(player,t,dt) end
    end)
end
