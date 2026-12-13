local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local shared = script.Parent
local life = require(shared:WaitForChild("SkyLife"))
local upgrades = require(shared:WaitForChild("Upgrades"))
local garden=require(shared:WaitForChild("HomeGarden"))
local art = require(shared:WaitForChild("Plumage"))

return function(home)
    local wild = shared:WaitForChild("Wild")
    local me = Players.LocalPlayer
    local visuals = Instance.new("Folder")
    visuals.Name, visuals.Parent = "SkyboundVisuals", workspace
    local tracks, birds, perches = {}, {}, {}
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
    Players.PlayerRemoving:Connect(cleanup)

    local function makeBird(id,scale)
        local m,step=art.bird(visuals,id,scale)
        return {id=id,model=m,step=step}
    end
    local function drawPlayer(player,t,dt)
        local avatar=player.Character
        local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
        local hum=avatar and avatar:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health<=0 then cleanup(player) return end
        local record=tracks[player]
        if not record or record.root~=root then
            cleanup(player)
            record={root=root}
            tracks[player]=record
        end
        local tier=player:GetAttribute("WingTier") or 1
        if record.tier~=tier then
            clear(record.wings)
            local m,step=art.wings(visuals,tier)
            record.wings,record.tier={model=m,step=step},tier
        end
        record.wings.step(root,t,hum.FloorMaterial==Enum.Material.Air,dt)
        local id=avatar:GetAttribute("Carrying")
        if record.id~=id then
            clear(record.friend)
            record.id,record.friend=id,id and makeBird(id,0.67)
        end
        local f=record.friend
        if f then
            local goal=root.CFrame*CFrame.new(3.7,2.75+0.23*math.sin(t*4),1.3)*CFrame.Angles(0,2.51,0)
            f.pose=(f.pose or goal):Lerp(goal,1-math.exp(-dt*9))
            f.step(f.pose,t)
        end
    end

    local function refresh(t)
        for i,path in life.Paths do
            local id=path[1]
            local pos=life.path(i,t,home)
            local visible=(wild:GetAttribute("Until"..i) or 0)<=t and (workspace.CurrentCamera.CFrame.Position-pos).Magnitude<245
            if visible and not birds[i] then
                local b=makeBird(id,1.22+0.09*id)
                art.label(b.model.Body,life.Species[id].name.."   +"..life.Species[id].income.."/s",Color3.fromRGB(255,239,159))
                birds[i]=b
            elseif not visible and birds[i] then
                clear(birds[i])
                birds[i]=nil
            end
        end
        for i=1,life.Slots+upgrades.Items.Slots.limit do
            local id=me:GetAttribute("Perch"..i)
            if id~=(perches[i] and perches[i].id) then
                clear(perches[i])
                perches[i]=id and makeBird(id,0.91)
            end
        end
    end
    local nextCheck=0
    RunService.PreRender:Connect(function(dt)
        local t=workspace:GetServerTimeNow()
        if t>=nextCheck then refresh(t) nextCheck=t+0.1 end
        for i,b in birds do
            local pos,dir=life.path(i,t,home)
            b.step(CFrame.lookAt(pos,pos+dir),t+i)
        end
        for i,b in perches do
            local pt=garden.position(home,i)+Vector3.new(0,1.68+0.08*math.sin(t*3+i),0)
            b.step(CFrame.lookAt(pt,pt+Vector3.new(-1,0,0.45)),t,true)
        end
        for _,player in Players:GetPlayers() do drawPlayer(player,t,dt) end
    end)
end
