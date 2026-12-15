-- One local appearance per pilot. The path itself never changes on an upgrade.
local Ring=require(script.Parent:WaitForChild("WindRing"))
local Styles=require(script.Parent:WaitForChild("AirStyles"))
local Gate=require(script.Parent:WaitForChild("AirGate"))
local V,CF,R=Vector3.new,CFrame.new,CFrame.Angles
local pi,sin,cos=math.pi,math.sin,math.cos
local view={}
local function object(parent,name,frame,size,c)
 local p=Instance.new("Part")
 p.Name,p.CFrame,p.Size,p.Color=name,frame,size,c
 p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
 p.Material=Enum.Material.Neon
 p.Parent=parent
 return p
end
local function label(p,name)
 local b=Instance.new("BillboardGui")
 b.Name="TrainingSign"
 b.MaxDistance=118
 b.Size=UDim2.fromOffset(182,38)
 b.StudsOffsetWorldSpace=V(0,3.6,0)
 b.Parent=p
 local l=Instance.new("TextLabel")
 l.BackgroundColor3=Color3.fromHex("102745")
 l.BackgroundTransparency=.12
 l.TextColor3=Color3.fromHex("C7FFF4")
 l.Size=UDim2.fromScale(1,1)
 l.Font=Enum.Font.GothamBold
 l.TextSize=15
 l.Text=name
 Instance.new("UICorner",l).CornerRadius=UDim.new(0,11)
 l.Parent=b
 return b
end
function view.make(center,level,lite,preview)
 local t=Styles[level]
 local scale=Ring.diameterScale
 local model=Instance.new("Model")
 model.Name=preview and "AirCurrentPreview" or "TrainingCurrent"
 model:SetAttribute("Tier",level)
 model:SetAttribute("DiameterScale",scale)
 model:SetAttribute("Style",t.name)
 local main,small
 for i,time in Ring.gates do
  local m
  if i>2 then m=small:Clone() else
   m=Instance.new("Model")
   m.WorldPivot=CFrame.identity
   Gate.compose(m,level,scale*(i==1 and 1 or .78),nil,i>1)
   if i==2 then small=m else main=m end
  end
  m.Name=string.format("Gate%02d",i)
  m:PivotTo(Ring.at(time)+center)
  m.Parent=model
 end
 local anchor=object(model,"Wind",CF(center),V(.2,.2,.2),t.primary)
 anchor.Transparency=1
 local b=object(model,"Board",CF(center+Ring.deck+V(0,1.42,0)),V(.2,.2,.2),t.primary)
 b.Transparency=1
 local board=label(b,"气流训练  ·  Lv."..level.."  "..t.name)
 local steps=lite and 40 or 64
 local stride=Ring.lap/steps
 local function lane(x,y,w,c,alpha,face,twist,facets)
  local prev,first
  for i=0,steps do
   local ph=i*stride
   local cur=Ring.at(ph)
   local angle=(twist or 0)+i/steps*pi*(level==7 and 18 or 10)
   local amp=level==7 and 1.12 or level==5 and .8 or level==6 and .68 or .31
   if level==5 then angle=i*pi*.75+(twist or 0) end
   local offset=V(x+cos(angle)*amp*.51,y+sin(angle)*amp,0)*scale
   local pos=cur*offset
   local attach
   if i==steps then attach=first else
    attach=Instance.new("Attachment")
    attach.Name="WindPath"
    attach.CFrame=CFrame.fromMatrix(pos,cur.LookVector,face and cur.UpVector or cur.RightVector)
    attach.Parent=anchor
    first=first or attach
   end
   if prev then
    local beam=Instance.new("Beam")
    beam.Name="AirRibbon"
    beam.Attachment0,beam.Attachment1=prev,attach
    local size=facets and 0 or (attach.Position-prev.Position).Magnitude*.34
    beam.CurveSize0,beam.CurveSize1=size,size
    beam.Segments=lite and 3 or 5
    beam.Width0,beam.Width1=w*scale,w*scale
    beam.FaceCamera=face
    beam.Color=ColorSequence.new(c)
    beam.LightEmission=level==9 and .07 or .18
    beam.LightInfluence=0
    beam.Transparency=NumberSequence.new(alpha)
    beam.Parent=anchor
   end
   prev=attach
  end
 end
 if not lite then lane(0,-2.73,10.58,t.primary,level==1 and .94 or .87,false) end
 for s=-1,1,2 do
  if level==9 then
   for i,c in Styles.rainbow do
    if not lite or i%2==1 then lane(s*(4.55+i*.39),-2.56+i*.43,lite and 1.03 or .64,c,.17,true,.26) end
   end
  else
   lane(s*5.45,-1.44,level==1 and .61 or 1.52,t.primary,.27,true,0,level==4)
   if not lite or level>=3 then lane(s*6.31,-.5,level==1 and .21 or .63,t.shine,.18,true,level==7 and pi or 1.88,level==5) end
   if not lite and level>=4 then lane(s*6.74,-1.99,.26,t.tip,.19,true,3,level==5) end
  end
 end
 local motes,orbs={},{}
 local count=lite and 28 or 68
 for i=1,count do
  local small=i%4==0
  local col=level==9 and Styles.rainbow[1+(i%7)] or (small and t.shine or t.tip)
  local p=object(model,"Slipstream",Ring.at(i/count*Ring.lap)*CF((i%2==1 and -5.3 or 5.3)*scale,0,0)+center,
    (small and V(.27,.42,.32) or V(.105,.13,1.4+i%4*.72))*scale,col)
  p.Transparency=.23
  motes[i]=p
 end
 if level>=7 then
  for i=1,10 do
   local k=object(main,"Orb",main:GetPivot(),V(.94,.94,.94)*scale,level==9 and Styles.rainbow[1+i%7] or i%2==0 and t.tip or t.shine)
   k.Shape=Enum.PartType.Ball
   orbs[i]=k
  end
 end
 local mainCF=main:GetPivot()
 local function update(now,active,dt)
  board.Enabled=not active
  for i,p in motes do
   local a=i/count*Ring.lap+now*(1.22+i%3*.12)
   local sign=i%2==0 and 1 or -1
   local x=sign*(5.07+.97*sin(i*3+a*2))
   local y=-.62+1.41*sin(a*2.5+i*1.39)
   p.CFrame=Ring.at(a)*CF(x*scale,y*scale,0)*R(0,0,now*2+i)+center
  end
  for i,p in orbs do
   local a=i*pi*.2+now*.67
   local u=level==7 and 24.6 or 15.68
   local v=level==7 and 12.82 or 15.68
   p.CFrame=mainCF*R(0,0,level==7 and (i%2==1 and .4 or -.4) or 0)*CF(V(u*cos(a),v*sin(a),1.13)*scale)
  end
 end
 update(0,false,0)
 return model,update
end
return view
