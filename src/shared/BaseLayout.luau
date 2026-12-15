-- X points away from the launch pad. Local Z runs across a 60-degree plot.
local layout={
 Count=6,Radius=95,Hub=28,Center=55,
 Colors={"23D5BB","4DABFF","A479FF","FF88AA","FFAE35","AEDC3F"}
}
function layout.rotation(index)
 return CFrame.Angles(0,(index-.5)*math.pi/3,0)
end
function layout.frame(home,index)
 return CFrame.new(home)*layout.rotation(index)*CFrame.new(layout.Center,0,0)
end
function layout.slot(i)
 return Vector3.new(((i-1)%3-1)*11,0,i<=3 and -10 or 10)
end
function layout.inside(offset,index)
 local p=layout.rotation(index):VectorToObjectSpace(offset)
 local r=Vector2.new(p.X,p.Z).Magnitude
 return r<=layout.Radius and r>=layout.Hub and p.X>0 and math.abs(p.Z)<p.X*math.tan(math.pi/6)-1.6
end
return table.freeze(layout)
