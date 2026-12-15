-- Client-only lighting, sky and moving landmarks for the vertical lobby course.
local Players=game:GetService("Players")
local Light=game:GetService("Lighting")
local Run=game:GetService("RunService")
local W=require(game:GetService("ReplicatedStorage"):WaitForChild("Skybound"):WaitForChild("WorldAscent"))
local user=Players.LocalPlayer
local root=workspace:WaitForChild("SkyboundWorlds")
local atmosphere=Light:FindFirstChildOfClass("Atmosphere")
local sky=Light:FindFirstChildOfClass("Sky")
local post=Instance.new("ColorCorrectionEffect")
post.Name="WorldAscentLight"
post.Enabled=false
post.Parent=Light
local c=Color3.fromHex
local function skyData(hour,brightness,ambient,outdoor,density,air,haze,scatter,filter,stars)
    return {hour,brightness,c(ambient),c(outdoor),density,c(air),haze,c(scatter),c(filter),stars}
end
local bands={
    skyData(13.7,3.1,"788eac","a3bdde",.255,"a6dcff",.62,"6589b3","f4fdff",150),
    skyData(17.22,3.45,"b07a6e","f1b478",.285,"ffd19b",.94,"ed9056","fff0d7",320),
    skyData(12.4,2.76,"489eb2","72dbe8",.3,"53f1fc",1.05,"036aa9","bdffff",80),
    skyData(14.6,2.9,"68997f","adde96",.268,"aeffda",.94,"548e73","e5ffea",160),
    skyData(17.85,2.1,"706398","9c89c6",.32,"9d84ec",1.17,"45306d","e3dbff",660),
    skyData(21.38,2.3,"546aa1","758ec5",.18,"64b9e4",.38,"1b295c","dff6ff",5000),
}
local baseline,phase
local assets=game:GetService("ContentProvider")
local templates=game:GetService("ReplicatedStorage"):WaitForChild("Skybound"):WaitForChild("WorldSkyTextures")
local props={"SkyboxBk","SkyboxDn","SkyboxFt","SkyboxLf","SkyboxRt","SkyboxUp"}
local original,applied={},0
local requested,ready,skySets={},{},{}
for i=1,#W.bands do
    local tpl=templates:WaitForChild("World0"..i)
    local row={}
    for _,prop in props do row[prop]=tpl[prop] end
    row.CelestialBodiesShown=tpl.CelestialBodiesShown
    skySets[i]=row
end
local function prepare(i)
    if not skySets[i] or requested[i] or i==applied then return end
    if i==1 then ready[i]=true return end
    if ready[i] then
        local warm=true
        for _,key in props do
            if assets:GetAssetFetchStatus(skySets[i][key])~=Enum.AssetFetchStatus.Success then warm=false break end
        end
        if warm then return end
    end
    ready[i]=false
    requested[i]=true
    task.spawn(function()
        local list={}
        for _,key in props do table.insert(list,skySets[i][key]) end
        -- Let the content provider resolve the cube as well as the individual image IDs.
        pcall(function()
            assets:PreloadAsync({templates["World0"..i]})
            assets:PreloadAsync(list)
        end)
        for attempt=1,20 do
            local all=true
            for _,uri in list do
                if assets:GetAssetFetchStatus(uri)~=Enum.AssetFetchStatus.Success then all=false break end
            end
            if all then ready[i]=true requested[i]=nil return end
            task.wait(.25)
        end
        -- Leave the last complete cube visible during a temporary content failure.
        task.delay(10,function() requested[i]=nil end)
    end)
end
local function setCube(i)
    if not sky or i==applied then return end
    if i>0 and not ready[i] then return end
    if applied==0 then
        for _,key in props do original[key]=sky[key] end
        original.CelestialBodiesShown=sky.CelestialBodiesShown
    end
    local row=i==0 and original or skySets[i]
    for _,key in props do sky[key]=row[key] end
    sky.CelestialBodiesShown=row.CelestialBodiesShown
    applied=i
    script:SetAttribute("SkyIndex",i)
end
prepare(1)
local function capture()
    return {Light.ClockTime,Light.Brightness,Light.Ambient,Light.OutdoorAmbient,
        atmosphere and atmosphere.Density or .3,atmosphere and atmosphere.Color or c("ffffff"),
        atmosphere and atmosphere.Haze or 0,atmosphere and atmosphere.Decay or c("878787"),
        c("ffffff"),sky and sky.StarCount or 0}
end
local function mix(a,b,x)
    local t={}
    for k,u in a do
        t[k]=typeof(u)=="Color3" and u:Lerp(b[k],x) or u+(b[k]-u)*x
    end
    return t
end
local function apply(v)
    Light.ClockTime=v[1]
    Light.Brightness=v[2]
    Light.Ambient=v[3]
    Light.OutdoorAmbient=v[4]
    if atmosphere then
        atmosphere.Density=v[5]
        atmosphere.Color=v[6]
        atmosphere.Haze=v[7]
        atmosphere.Decay=v[8]
    end
    post.TintColor=v[9]
    if sky then sky.StarCount=math.round(v[10]) end
end
local function restore()
    setCube(0)
    if baseline then apply(baseline) baseline=nil end
    post.Enabled=false
    phase=nil
    script:SetAttribute("Realm",nil)
end
local function smooth(t)
    local x=math.clamp(t,0,1)
    return x*x*(3-2*x)
end
local function show(d,h)
    local k=W.active(d,h)
    if k~=phase then
        phase=k
        script:SetAttribute("Realm",k and W.bands[k][2] or nil)
    end
    local weight=smooth((h-W.entry+22)/32)*smooth((W.last+18-h)/35)*smooth((211-Vector2.new(d.X,d.Z).Magnitude)/40)
    if weight<.001 then if baseline then restore() end return end
    if h>W.entry-20 and h<W.bands[1][1] then prepare(2) end
    if not baseline then baseline=capture() end
    local t=W.position(h)
    if k then
        prepare(k)
        prepare(k+1)
        prepare(k-1)
        -- A short height buffer prevents repeated swaps when hovering at a boundary.
        local steady=applied>0 and math.abs(t-applied)<.535
        if not steady then setCube(k) end
    elseif h<W.entry-3 or h>W.last+3 or not W.near(d,192) then
        setCube(0)
    end
    local lower=math.floor(t)
    local fraction=smooth(((t-lower)-.28)/.44)
    local goal=mix(bands[lower],bands[math.min(6,lower+1)],fraction)
    -- Soften the seam between adjacent worlds without tinting the lobby.
    local veil=1-math.abs(fraction*2-1)
    goal[5]=math.min(.55,goal[5]+.082*veil)
    goal[7]+=1.15*veil
    post.Enabled=true
    post.Saturation=weight*.085
    post.Contrast=weight*.027
    apply(mix(baseline,goal,weight))
end
local moving={}
local function track(obj)
    if not obj:IsA("Model") then return end
    local y,z=obj:GetAttribute("SpinY"),obj:GetAttribute("SpinZ")
    if y or z then
        local base=obj:GetPivot()
        moving[obj]={base,y or 0,z or 0,base.Position}
    end
end
root.DescendantAdded:Connect(track)
root.DescendantRemoving:Connect(function(obj)moving[obj]=nil end)
for _,obj in root:GetDescendants() do track(obj) end
local acc,shade=0,0
local timer=0
Run.Heartbeat:Connect(function(dt)
    acc+=dt
    shade+=dt
    timer+=dt
    local lite=user:GetAttribute("Lite")
    if acc<(lite and .1 or .033) then return end
    acc=0
    local ch=user.Character
    local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
    if not hrp or not root.Parent then
        if baseline then restore() end
        return
    end
    local pos=hrp.Position
    local d=pos-W.home
    local hum=ch:FindFirstChildOfClass("Humanoid")
    if shade>=.05 then
        shade=0
        show(d,d.Y-(hum and hum.HipHeight or 2)-hrp.Size.Y*.5)
    end
    if math.abs(d.X)>320 or math.abs(d.Z)>320 then return end
    for obj,data in moving do
        if (pos-data[4]).Magnitude<(lite and 66 or 136) then
            obj:PivotTo(data[1]*CFrame.Angles(0,timer*data[2],timer*data[3]))
        end
    end
end)
script.Destroying:Connect(function() restore() post:Destroy() end)