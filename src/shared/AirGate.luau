-- Nine silhouettes. All sizes are measured around the clear aperture, along local -Z.
local styles=require(script.Parent:WaitForChild("AirStyles"))
local V,CF,R=Vector3.new,CFrame.new,CFrame.Angles
local pi,sin,cos=math.pi,math.sin,math.cos
local gate={Attributes={Tier=3}}
function gate.compose(root,L,scale,params,secondary)
 local t=styles[L]
 local P,S,D,G,W=t.primary,t.shine,t.dark,t.trim,t.tip
 local rainbow=styles.rainbow
 local n=0
 local function part(tag,cf,size,color,luminous,class)
  n+=1
  if params and n%32==0 then params:Pause() end
  local p=Instance.new(class or "Part")
  p.Name=tag
  p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
  p.Material=luminous and Enum.Material.Neon or Enum.Material.SmoothPlastic
  p.Color=color
  p.Size=size*scale
  p.CFrame=cf.Rotation+cf.Position*scale
  p.Parent=root
  return p
 end
 local function orb(tag,x,y,z,r,c,lit)
  local p=part(tag,CF(x,y,z),V(r,r,r)*2,c,lit)
  p.Shape=Enum.PartType.Ball
  return p
 end
 local function edge(tag,a,b,w,d,c,lit)
  local x=(b-a).Unit
  part(tag,CFrame.fromMatrix((a+b)/2,x,V(-x.Y,x.X,0),Vector3.zAxis),V((a-b).Magnitude+.04,w,d),c,lit)
 end
 local function band(r,w,d,c,lit,count,z,rx,ry,angle,split)
  local a=R(0,0,angle or 0)
  local function pos(i)
   local x=2*pi*i/count
   return a*V((rx or r)*cos(x),(ry or r)*sin(x),z or 0)
  end
  for j=0,count-1 do
   if not split or j%split~=0 then
    local color=if type(c)=="table" then c[1+math.floor(j*#c/count)] else c
    edge("Arc",pos(j),pos(j+1),w,d,color,lit)
   end
  end
 end
 local function gem(x,y,z,r,c)
  local f=CF(x,y,z)*R(0,0,pi/4)
  part("Setting",f,V(1.62*r,1.62*r,1.22*r),G)
  part("Bezel",f,V(1.28*r,1.28*r,1.42*r),D)
  part("Crystal",f,V(.94*r,.94*r,1.64*r),c,true)
 end
 -- Two tapered ends with an integral ridge running from the root to the tip.
 local function fan(x,y,a,b,width,depth,c,z,lit,peak)
  local v=V(a-x,b-y,0)
  local dir=v.Unit
  local cross=V(-dir.Y,dir.X,0)
  local foot=V(x,y,z)
  local spine=foot+v*(peak or .58)
  for _,e in {foot,foot+v} do
   local back=(spine-e).Unit
   for s=-1,1,2 do
    local u=cross*s
    local right=u:Cross(back)
    local thick=depth*(s==1 and 1 or .94)
    local cf=CFrame.fromMatrix((spine+e)/2+u*width*.25,right,u,back)
    part("Vane",cf,V(thick,width*.5,(e-spine).Magnitude+.02),c,lit,"WedgePart")
   end
  end
 end
 local function radial(a,r,len,w,c,z,lit)
  fan(cos(a)*r,sin(a)*r,cos(a)*(r+len),sin(a)*(r+len),w,1.04,c,z,lit,.36)
 end
 if secondary then
  local edgeCount=L==4 and 8 or L==5 and 12 or 20
  band(10,.83,.96,L==9 and rainbow or D,false,edgeCount)
  band(9.47,.31,1.1,S,true,edgeCount)
  if L==7 then
   for j=-1,1,2 do band(0,.25,.38,S,true,20,0,17,10,j*.43) end
  end
  for s=-1,1,2 do
   local count=({1,3,4,4,3,5,1,5,7})[L]
   for j=1,count do
    local u=(j-1)/math.max(1,count-1)
    local height=(.66-u)*math.min(16,2+L*2)
    local reach=(3+L*.92)*(1.05-.48*u)
    local c=L==9 and rainbow[j] or L==8 and (j%2==0 and G or W) or L==3 and W or (j%2==0 and S or P)
    fan(s*9.45,1.12-u*3,s*(10+reach),height,2.8,.91,c,.15*j)
   end
   if L==5 then
    edge("Bolt",V(s*10,0,1),V(s*14,4,1),1,.5,S,true)
    edge("Bolt",V(s*13,3,1),V(s*18,5,1),1,.5,S,true)
   elseif L==7 then orb("Planet",s*14,0,0,1.73,P,true) end
   if L>=3 then
    radial(pi*.5*s,9.97,2.1+.41*L,2.5,G,0)
    gem(0,s*10.29,.21,1.05,S)
   end
  end
  return
 end
 if L==1 then
  band(9.8,.37,.46,D,false,32)
  band(10.15,.52,.51,W,false,32,0,nil,nil,nil,8)
  band(9.53,.19,.58,P,true,32)
  for i=0,3 do gem(10*cos(i*pi/2),10*sin(i*pi/2),0,.74,S) end
  for s=-1,1,2 do
   fan(s*9.6,-1,s*13.9,1.9,1.72,.96,W,.33)
   fan(s*9.65,-1.5,s*13,-.61,1.43,.82,P,.21)
  end
  return
 end
 local sides=L==4 and 8 or L==5 and 12 or 32
 band(10.13,1.34,1.25,D,false,sides)
 band(10.72,.38,1.44,G,false,sides)
 band(9.57,.4,1.55,S,true,sides)
 if L>=4 then band(10.13,.43,1.36,L==9 and rainbow or P,false,sides) end
 if L==2 then
  for s=-1,1,2 do
   for i=0,5 do local a=-1.28+.4*i
    fan(s*9.9*cos(a),9.9*sin(a),s*12.15*cos(a+.22),12.15*sin(a+.22),1.77,.76,i%2==0 and P or S,.6)
   end
   for j=0,2 do
    fan(9.73*s,-1.14,s*(15+j*.46),6.67-j*3.68,3,.95,({S,P,Color3.fromHex("1FAA55")})[j+1],j*.17)
    edge("Vein",V(s*10,-1,.88),V(s*(13.42+j*.53),4.09-2.49*j,.88),.18,.13,W)
   end
   fan(0,9.7,s*2.88,14.2,2.5,.9,P,0)
   gem(s*10,0,.65,1.1,S)
  end
  gem(0,10,.57,1.02,S)
 elseif L==3 then
  for s=-1,1,2 do
   for j=0,4 do
    fan(s*9.85,.41-j*.83,s*(21.1-1.88*j),10.6-j*3.35,3.6,1.04,W,.07*j)
    if j<4 then fan(s*9.92,1-j*1.12,s*(17.42-1.68*j),4.6-j*2.69,2.66,.81,j==0 and G or S,.98) end
   end
   fan(0,11,s*5.55,13.55,2.57,.8,W,0)
   gem(s*10.34,0,1,1.17,S)
   fan(s*12.84,-4.13,s*12.84,-8.03,1.46,.94,P,0,true)
  end
  gem(0,11.28,.43,1.73,S)
  fan(-4,-10.53,4,-10.53,2.53,2.9,W,0)
  fan(0,-11,0,-16,2.51,1.46,P,0,true)
 elseif L==4 then
  for j=0,7 do
   local a=j*pi/4
   radial(a,10.08,5.47,2.37,S,0)
   gem(10.2*cos(a),10.2*sin(a),.7,1.07,P)
  end
  for s=-1,1,2 do
   for i=0,4 do
    local a=.36+i*.54
    local d=({12.6,13.63,12.52,10.4,8.17})[i+1]
    local x=s*(10+d*sin(a))
    local y=d*cos(a)
    fan(10*s,0,x,y,3.4,1.65,i%2==0 and P or S,i*.18,false,.47)
    fan(10*s,0,x,y,1.15,1,i%2==0 and S or W,1.16,false,.48)
   end
   gem(10*s,0,1.81,1.56,S)
  end
 elseif L==5 then
  band(11.53,.84,1,D,false,24,0,nil,nil,nil,3)
  band(12.06,.24,1.12,S,true,24,0,nil,nil,nil,3)
  for s=-1,1,2 do
   for i=0,2 do
    local a=1.13+i*.54
    local d=15.26-i*1.72
    fan(s*10,0,s*(10+d*sin(a)),d*cos(a),4.6,1.4,i==1 and P or D,.35*i)
    fan(s*10,0,s*(10+(d-2)*sin(a)),(d-2)*cos(a),2.81,.81,P,1.02+.29*i)
   end
   for _,f in {1,-1} do
    local v={V(s*10,0,1.92),V(s*19,3.43*f,1.92),V(s*16,4.64*f,1.92),V(s*24.55,10*f,1.92)}
    for j=1,3 do edge("Thunder",v[j],v[j+1],1.22,.66,S,true) end
   end
   gem(s*10.65,0,2.04,1.64,S)
   radial(s*pi/2,10,6,3.12,P,0)
   radial(s*pi/2,10,5.1,1.26,S,.82,true)
  end
 elseif L==7 then
  band(12.12,.48,.61,G,false,36)
  band(12.73,.21,.5,S,true,36)
  for s=-1,1,2 do
   band(0,.27,.35,S,true,40,0,24.8,12.82,.4*s)
   for i=0,3 do
    fan(s*10,0,s*((i==0 or i==3) and 19.8 or 23),({8.75,3.4,-3.4,-8.75})[i+1],3.42,.9,i%3==0 and D or P,0)
   end
   orb("Planet",s*19,0,1,3.03,D)
   local p=CF(s*19,0,1.07)*R(0,0,.47)
   for j=0,19 do
    local function pos(i)return p*V(5.72*cos(i*pi/10),1.31*sin(i*pi/10),-3.38*sin(i*pi/10)) end
    edge("Orbit",pos(j),pos(j+1),.31,.31,S,true)
   end
   for _,a in {0,pi*.5} do fan(s*19-2.16*cos(a),-2.16*sin(a),s*19+2.16*cos(a),2.16*sin(a),.99,.4,W,4.1,true) end
  end
  for j=0,7 do local a=pi*j/4 gem(11.39*cos(a),11.39*sin(a),.41,j%2==0 and 1.35 or .58,S) end
  for s=-1,1,2 do radial(pi/2*s,11,5.36,1.79,W,.2,true) end
 else
  local hot=L==6
  local last=L==9
  if not hot then
   band(11.55,1.45,.94,last and rainbow or P,false,32)
   band(12.28,.34,.92,S,true,32)
   for j=0,23 do radial(j*pi/12,11.7,j%2==0 and 3.3 or 1.72,j%2==0 and 1.43 or .78,G,-.55) end
  end
  for s=-1,1,2 do
   for i=1,last and 8 or 7 do
    local x=({8.2,13.33,17.82,17.2,15.3,12.3,10.45,6.45})[i]*(hot and .93 or last and 1.16 or 1)
    local y=({15.1,14,10.93,6.16,1.8,-2.3,-7.2,-10.4})[i]
    local k=rainbow[(i-1)%7+1]
    local base=hot and (i%2==0 and D or P) or last and k or P
    local q=1.2-i*.42
    local function layer(f,w,d,c,z)fan(9.18*s,q,s*(9.18+x*f),q+y*f,w,d,c,z+.13*i)end
    layer(1.02,4.44,1.45,base,-.65)
    layer(.92,3.16,1.27,hot and Color3.fromHex("FF7910") or last and k:Lerp(W,.27) or W,.17)
    layer(.69,2.81,1.05,G,1.09)
    if not hot then layer(.55,1.9,.86,last and k or W,1.78) end
   end
   for j=0,2 do
    fan(9.56*s,-3.52,s*(19.9-j*3.8),-10.67-j*2.48,2.5,1.21,hot and (j==1 and S or P) or last and rainbow[j+5] or (j==1 and G or W),.16*j)
   end
   gem(s*10.86,0,2.42,2.05,hot and S or last and S or P)
   fan(0,10.7,s*6.12,15.82,2.33,1.25,hot and P or G,.31)
   if last then fan(2.8*s,11.5,s*5,17.8,1.41,.94,rainbow[7],.12) end
  end
  if L==8 then
   orb("Sun",0,13.61,.11,2.41,S,true)
   for j=0,11 do
    local a=j*pi/6
    edge("Sunray",V(2.52*cos(a),13.61+2.52*sin(a),0),V(3.49*cos(a),13.61+3.49*sin(a),0),.4,.56,G)
   end
  else
   radial(pi/2,10.21,last and 8.4 or 5.7,3.47,S,0)
  end
  gem(0,11.2,1.42,1.8,hot and P or S)
  for j=-1,1 do fan(j*1.68,-10,j*3.95,-16.47+1.92*math.abs(j),2.41,1.28,last and rainbow[j+5] or (j==0 and S or G),.22) end
  gem(0,-11.37,1,1.47,hot and P or last and P or S)
 end
end
function gate.OnGenerate(params,targetContainer)
 gate.compose(targetContainer,math.clamp(math.round(params.Attributes.Tier),1,9),params.Size.X/60,params)
end
return gate
