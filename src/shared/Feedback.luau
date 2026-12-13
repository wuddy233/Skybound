local player=game:GetService("Players").LocalPlayer
local tween=game:GetService("TweenService")
local gui=Instance.new("ScreenGui")
gui.Name,gui.ResetOnSpawn,gui.DisplayOrder="SkyboundFeedback",false,20
gui.Parent=player:WaitForChild("PlayerGui")

local output=Instance.new("AudioDeviceOutput",gui)
local audio=Instance.new("AudioPlayer",gui)
audio.Asset,audio.Volume="rbxasset://sounds/volume_slider.ogg",0.26
local wire=Instance.new("Wire",audio)
wire.SourceInstance,wire.TargetInstance=audio,output

local function fade(obj,target,seconds)
    local anim=tween:Create(obj,TweenInfo.new(seconds,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),target)
    anim.Completed:Once(function() obj:Destroy() end)
    anim:Play()
end

return function(text,color,celebrate)
    local center=UDim2.fromScale(0.5,0.35)
    local label=Instance.new("TextLabel")
    label.AnchorPoint=Vector2.new(0.5,0.5)
    label.Position=celebrate and center or UDim2.fromScale(0.5,0.63)
    label.Size,label.BackgroundTransparency=UDim2.fromOffset(300,34),1
    label.Font,label.TextSize=Enum.Font.GothamBold,celebrate and 23 or 18
    label.TextStrokeTransparency,label.TextStrokeColor3=0.2,Color3.fromRGB(13,30,52)
    label.Text,label.TextColor3,label.Parent=text,color,gui
    fade(label,{Position=label.Position-UDim2.fromOffset(0,50),TextTransparency=1,TextStrokeTransparency=1},1.55)
    if not celebrate then return end
    if not player:GetAttribute("Muted") then
        audio.TimePosition=0
        audio:Play()
    end
    if player:GetAttribute("Lite") then return end
    for i=1,16 do
        local ray=Instance.new("Frame")
        local angle=math.pi*i/8
        ray.BorderSizePixel,ray.BackgroundColor3,ray.Rotation=0,color,45+math.deg(angle)
        ray.Position,ray.Size=center,UDim2.fromOffset(7,7)
        ray.Parent=gui
        fade(ray,{Position=center+UDim2.fromOffset(math.cos(angle)*144,math.sin(angle)*80),
            BackgroundTransparency=1,Rotation=ray.Rotation+140},0.72)
    end
end
