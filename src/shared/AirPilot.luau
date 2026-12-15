local Run=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local Players=game:GetService("Players")
local ring=require(script.Parent:WaitForChild("WindRing"))
local art=require(script.Parent:WaitForChild("AirVisuals"))
local styles=require(script.Parent:WaitForChild("AirStyles"))
local V,CF,R=Vector3.new,CFrame.new,CFrame.Angles

return function(home)
 local player=Players.LocalPlayer
 local gui=player:WaitForChild("PlayerGui"):WaitForChild("SkyboundHUD")
 local train=script.Parent:WaitForChild("Train")
 local style=styles.tier(player)
 local button=Instance.new("TextButton")
 button.Name="RideCurrent"
 button.AnchorPoint=Vector2.new(.5,.5)
 button.Size=UDim2.fromOffset(166,44)
 button.TextSize=17
 button.TextColor3=Color3.new(1,1,1)
 button.Font=Enum.Font.GothamBold
 button.BackgroundColor3=Color3.fromHex("102840")
 button.Visible=false
 Instance.new("UICorner",button).CornerRadius=UDim.new(0,15)
 local stroke=Instance.new("UIStroke")
 stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 stroke.Thickness=2
 stroke.Parent=button
 button.Parent=gui
 local context=Instance.new("InputContext")
 context.Name="SkyboundTrainInputs"
 context.Enabled=false
 local action=Instance.new("InputAction")
 action.Name="Ride"
 action.Type=Enum.InputActionType.Bool
 action.Parent=context
 for k,code in {Keyboard=Enum.KeyCode.F,Gamepad=Enum.KeyCode.ButtonY} do
  local binding=Instance.new("InputBinding")
  binding.Name=k
  binding.KeyCode=code
  binding.Parent=action
 end
 local press=Instance.new("InputBinding")
 press.Name="Tap"
 press.UIButton=button
 press.Parent=action
 context.Parent=game.ReplicatedStorage
 local last=-1
 local function request()
  if time()-last<.26 or Input:GetFocusedTextBox() or not gui.Enabled or not button.Visible then return end
  local model=player.Character
  if not model then return end
  last=time()
  train:FireServer(model:GetAttribute("TrainingStart") or "join")
 end
 action.Pressed:Connect(request)
 button.Activated:Connect(request)
 local model,update
 local function redraw()
  local nextStyle=styles.tier(player)
  if Run:IsStudio() then
   local preview=workspace:GetAttribute("TrainingPreviewTier")
   if type(preview)=="number" and preview>=1 and preview<=9 then nextStyle=math.floor(preview) end
  end
  style=nextStyle
  stroke.Color=styles[style].shine
  local replacement,tick=art.make(home,style,player:GetAttribute("Lite")==true,false)
  replacement.Parent=workspace
  if model then model:Destroy() end
  model,update=replacement,tick
 end
 player:GetAttributeChangedSignal("UpgradeTraining"):Connect(redraw)
 player:GetAttributeChangedSignal("Lite"):Connect(redraw)
 if Run:IsStudio() then workspace:GetAttributeChangedSignal("TrainingPreviewTier"):Connect(redraw) end
 redraw()
 local cameraState
 local function restore()
  if cameraState then
   local cam=cameraState.cam
   if cam and cam.Parent then
    cam.FieldOfView=cameraState.fov
    cam.CameraType=cameraState.kind
   end
   cameraState=nil
  end
 end
 local lastGate,active,phase
 local function shine(position,color,sz)
  local bubble=Instance.new("Part")
  bubble.Name="WindPulse"
  bubble.Shape=Enum.PartType.Ball
  bubble.Material=Enum.Material.Neon
  bubble.CanCollide,bubble.CanQuery,bubble.CanTouch,bubble.CastShadow,bubble.Anchored=false,false,false,false,true
  bubble.Size=Vector3.one*sz
  bubble.Transparency=.32
  bubble.Color=color
  bubble.Position=position
  bubble.Parent=model
  Tween:Create(bubble,TweenInfo.new(.45),{Size=Vector3.one*sz*3,Transparency=1}):Play()
  game:GetService("Debris"):AddItem(bubble,.49)
 end
 local trained=player:GetAttribute("Trained") or 0
 player:GetAttributeChangedSignal("Trained"):Connect(function()
  local new=player:GetAttribute("Trained") or 0
  if new>trained and active and player.Character then
   local hrp=player.Character:FindFirstChild("HumanoidRootPart")
   if hrp then
    for j=0,4 do task.delay(.061*j,function()
     if hrp.Parent and active then for s=-1,1,2 do shine(hrp.CFrame*V(s*(.62+.78*j),.92,.84),Color3.fromHex("FFDA52"),.8) end end
    end) end
   end
  end
  trained=new
 end)
 local sails={}
 local function windmills()
  table.clear(sails)
  local hub=workspace:FindFirstChild("Lobby")
  local islands=hub and hub:FindFirstChild("WindmillIsles")
  if islands then for _,node in islands:GetChildren() do
   if node.Name=="Sails" and node:GetAttribute("Axle") then sails[node]=node:GetAttribute("Axle") end
  end end
 end
 local nextScan,nextDraw,nextHint=0,0,0
 local function tick(now,distance,lite,riding,offset,start)
  active=riding
  if active then phase=now-start end
  if now>=nextHint then
   nextHint=now+.085
   local pilot=player.Character
   local entry
   if offset and not riding and pilot then
    local phaseAtEntry,deck=ring.entry(offset)
    local hum=pilot:FindFirstChildOfClass("Humanoid")
    if deck or (hum and hum.FloorMaterial==Enum.Material.Air) then entry=phaseAtEntry end
   end
   local visible=pilot and gui.Enabled and player:GetAttribute("HomeRevision")~=nil and not pilot:GetAttribute("Carrying") and (riding or entry~=nil)
   button.Visible=visible==true
   context.Enabled=button.Visible
   local device=Input.PreferredInput
   local key=if device==Enum.PreferredInput.Touch then "" elseif device==Enum.PreferredInput.Gamepad then "[Y]  " else "[F]  "
   button.Text=key..(riding and "离开训练" or "加入训练")
   button.Position=if device==Enum.PreferredInput.Touch then UDim2.new(.5,0,.7,0) else UDim2.new(.5,0,1,-167)
  end
  if now>=nextScan then nextScan=now+3 windmills() end
  if distance<310 and now>=nextDraw then
   nextDraw=now+(lite and .08 or .033)
   update(now%1600,active,0)
   for s,base in sails do if s.Parent then s:PivotTo(base*R(0,0,now*.56)) end end
  end
  if active and phase>=0 then
   local t=phase%ring.lap
   local gate=#ring.gates
   for i,g in ring.gates do if g<=t then gate=i end end
   if gate~=lastGate and (t-ring.gates[gate])%ring.lap<.3 and not lite then
    local f=ring.at(ring.gates[gate])+home
    for i=0,11 do
     local a=i*math.pi/6
     shine(f*(V(8*math.cos(a),8*math.sin(a),0)*ring.diameterScale),styles[style].shine,.9*ring.diameterScale)
    end
   end
   lastGate=gate
  else lastGate=nil end
 end
 Run:BindToRenderStep("SkyboundFlightView",Enum.RenderPriority.Camera.Value+1,function(dt)
  local avatar=player.Character
  local root=avatar and avatar:FindFirstChild("HumanoidRootPart")
  if not active or not root or not avatar:GetAttribute("TrainingStart") then restore() return end
  if phase<0 then return end
  local cam=workspace.CurrentCamera
  if not cameraState then
   cameraState={cam=cam,kind=cam.CameraType,fov=cam.FieldOfView}
   cam.CameraType=Enum.CameraType.Scriptable
  end
  local t=phase%ring.lap
  local p=root.Position
  local loop=t>8.98 and t<13.76
  local eye
  if loop then
   eye=home+V((t-11)*8,30,155)+V((p.X-home.X)*.13,(p.Y-home.Y)*.53,0)
  else
   local f=ring.at(t)
   local speed=(ring.at(t+.05).Position-f.Position).Magnitude*20
   local behind=ring.at(t-18/math.max(speed,29))
   eye=home+behind.Position+behind.UpVector*4.7
  end
  local target=loop and (home+V(0,32,83)):Lerp(p,.64) or p+V(0,1.65,0)+ring.at(t).LookVector*2.35
  local pose=CFrame.lookAt(eye,target)
  if not loop then pose*=R(0,0,ring.at(t).RightVector.Y*.31) end
  if cameraState.loop==nil or cameraState.loop~=loop then cam.CFrame=pose else
   cam.CFrame=cam.CFrame:Lerp(pose,1-math.exp(-dt*16))
  end
  cam.Focus=CF(p)
  cam.FieldOfView=loop and 53 or 62+math.max(0,-ring.at(t).LookVector.Y)*7
  cameraState.loop=loop
 end)
 player.CharacterRemoving:Connect(function() active=false button.Visible=false context.Enabled=false restore() end)
 return tick
end
