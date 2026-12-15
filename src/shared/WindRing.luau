-- Shared course in plaza-local space. One lap measures 804 studs. Progress uses the original fixed-point save format.
local ring = {lap=16, units=1200000, deck=Vector3.new(55,0,0), approach=1.05}
-- Radial scale only. The spline, platform and lap timing stay in world units.
ring.diameterScale=1.5
local V=Vector3.new
local cf=CFrame.new
local points={
 {78,19,0,12},{79,23,-24,15},{72,48,-43,10},{60,81,-58,13},{37,86,-68,32},
 {19,65,-75,25},{6,17,-82,4},{-12,9,-85,10},{-34,14,-82,37},
 {-53,35,-65,42},{-62,55,-39,0},{-80,50,-20,-26},{-96,22,0,54},{-88,13,29,53},{-65,28,52,16},
 {-43,23,69,0},{-24,14,73,0},{0,14,73,0},{16,14,73,0},{28,26,75,0},{28,45,77,0},{17,62,80,0},{0,68,83,0},
 {-18,62,86,0},{-28,44,88,0},{-27,25,90,0},{-15,14,92,0},{0,14,94,0},{22,14,94,12},{44,33,83,35},{66,48,57,45},{76,28,24,18}
}
local function spline(s)
 local i=math.floor(s)
 local u=s-i
 local weights={(1-u)^3,4-6*u^2+3*u^3,1+3*u+3*u^2-3*u^3,u^3}
 local p,bank=Vector3.zero,0
 for j=1,4 do
  local b=points[(i+j-2)%#points+1]
  p+=V(b[1],b[2],b[3])*weights[j]
  bank+=weights[j]*b[4]
 end
 return p/6,math.rad(bank/6)
end
local function smooth(x)
 x=math.clamp(x,0,1)
 return x*x*(3-2*x)
end
local function frame(s)
 local p,b=spline(s)
 local dir=(spline(s+.001)-spline(s-.001)).Unit
 local right=dir:Cross(Vector3.yAxis)
 if s>15 and s<29 then
  local axis=Vector3.zAxis
  local blend=smooth((s-15)/1.56)*smooth((29-s)/1.78)
  local loopRight=(axis-dir*dir.Z).Unit
  right=if blend>.999 then loopRight else right.Unit:Lerp(loopRight,blend)
 end
 right=right.Unit
 return CFrame.fromMatrix(p,right,right:Cross(dir),-dir)*CFrame.Angles(0,0,b)
end
local steps=12
local total=#points*steps
local poses,ts={},{}
poses[0],ts[0]=frame(0),0
for i=1,total do
 local c=frame(i/steps)
 poses[i]=c
 local speed=math.sqrt(1.3+math.max(0,(85-c.Y)*.043))*(1-.085*c.LookVector.Y)
 ts[i]=ts[i-1]+(c.Position-poses[i-1].Position).Magnitude/speed
end
local scale=ring.lap/ts[total]
for i=0,total do ts[i]*=scale end
function ring.at(phase)
 local t=phase%ring.lap
 local l,r=0,total
 while r-l>1 do
  local mid=math.floor((l+r)/2)
  if ts[mid]<=t then l=mid else r=mid end
 end
 return poses[l]:Lerp(poses[r],(t-ts[l])/(ts[r]-ts[l]))
end
ring.gates={}
for i,s in {0,2.88,5.08,7.81,10.63,13.65,15.56,22,29.55} do
 local x=s*steps
 local lo=math.floor(x)
 ring.gates[i]=ts[lo]+(x-lo)*(ts[lo+1]-ts[lo])
end
-- Follow the existing spline to clear the plot flags and turf with the wider crests.
ring.gates[1]+=0.56
ring.gates[4]+=0.20
ring.gates[7]-=0.20
-- Resolve actual 3D distance, including both sides of the vertical loop.
function ring.nearest(p)
 if p.Y < -5 or p.Y>102 or math.abs(p.X)>116 or math.abs(p.Z)>116 then return math.huge,0 end
 local minDist,index=math.huge,0
 for i=0,total-1,4 do
  local d=(poses[i].Position-p).Magnitude
  if d<minDist then minDist,index=d,i end
 end
 if minDist>24 then return minDist,ts[index] end
 local time=ts[index]
 for i=index-5,index+4 do
  local n=i%total
  local a=poses[n].Position
  local v=poses[n+1].Position-a
  local t=math.clamp((p-a):Dot(v)/v:Dot(v),0,1)
  local d=(p-a-v*t).Magnitude
  if d<minDist then minDist,time=d,ts[n]+(ts[n+1]-ts[n])*t end
 end
 return minDist,time%ring.lap
end
function ring.entry(p,margin)
 if (p-ring.deck).Magnitude<=10+(margin or 0) then return 0,true end
 local d,t=ring.nearest(p)
 if d<=11*ring.diameterScale+(margin or 0) then return t,false end
 return nil
end
function ring.sample(time,from)
 if time<0 and from then
  local f=math.clamp(1+time/ring.approach,0,1)
  local c=ring.at(0)
  local a=from:Lerp(c.Position,f)
  a+=Vector3.yAxis*(math.sin(f*math.pi)*2)
  return c.Rotation+a
 end
 return ring.at(time)
end
function ring.limit(base) return math.floor(base*.3) end
return ring
