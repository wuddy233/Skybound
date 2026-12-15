-- Local block models. Moving pieces are posed relative to the body pivot,
-- including at garden scale and on the smaller carried companion.
local rgb,v,cf,rot=Color3.fromRGB,Vector3.new,CFrame.new,CFrame.Angles
local white,ink,gold=rgb(255,251,231),rgb(21,19,42),rgb(255,186,31)
local foam,pink,mint=rgb(167,244,255),rgb(255,110,163),rgb(82,255,189)
local leaf,wood,navy=rgb(35,163,88),rgb(135,68,36),rgb(34,44,102)
local neon=Enum.Material.Neon
local signs={-1,1}
local function diamond(a) return rot(0,0,a or math.pi/4) end

return function(m,s,shape,scale,rank,jewel,shiny)
    local kind,color=s.creature,s.color
    local moving={}
    local function part(name,x,y,z,w,h,d,hue,angle,material)
        return shape(m,name,v(w,h,d),cf(x,y,z)*(angle or CFrame.identity),hue,material)
    end
    local function move(p,pose)
        table.insert(moving,{piece=p,pose=pose})
    end
    local function flap(p,sign,hinge,speed,angle,amount)
        local offset=hinge:Inverse()*p.CFrame
        move(p,function(t) return hinge*diamond(sign*(angle+amount*math.sin(t*speed)))*offset end)
    end
    local function eyes(y,z,x,size,angry)
        for _,k in signs do
            part("Eye",k*x,y,z,size,size*1.12,0.12,ink)
            part("Glint",k*x-size*0.18,y+size*0.2,z-0.07,size*0.3,size*0.3,0.04,white)
            if angry then
                part("Brow",k*x,y+size*0.61,z-0.08,size*1.73,0.105,0.13,navy,diamond(0.31*k))
            end
        end
    end
    local bodyY
    local function body(x,y,z,w,h,d,hue)
        bodyY=y
        part("Body",x,y,z,w,h,d,hue)
    end
    local function propeller(x,y,z)
        for i=0,1 do
            local blade=part("Rotor",x,y,z,1.68,0.27,0.13,i==0 and white or foam)
            move(blade,function(t) return cf(x,y,z)*diamond(t*6+i*math.pi/2) end)
        end
        part("Hub",x,y,z-0.11,0.34,0.34,0.23,gold)
    end
    local function flower(x,y,z,hue)
        part("Petals",x,y,z,0.99,0.35,0.24,hue)
        part("Petals",x,y,z,0.35,0.99,0.25,hue)
        part("Pollen",x,y,z-0.14,0.34,0.34,0.17,gold)
    end
    local function orbit(x,y,z,r,tilt,hue)
        local plane=cf(x,y,z)*rot(0,0,tilt)
        for i=1,12 do
            local pose=plane*rot(0,i*math.pi/6,0)*cf(0,0,r)
            shape(m,"Orbit",v(r*0.55,0.095,0.095),pose,hue,neon)
        end
        local moon=part("Moon",0,0,0,0.4,0.4,0.4,white)
        move(moon,function(t) return plane*rot(0,1+t*1.3,0)*cf(0,0,r) end)
    end
    local heartY,heartZ,top=-0.63,-1.09,2.55
    if kind=="toast" then
        body(0,0,0,2.05,1.89,1.81,wood)
        part("Crust",0,0.76,0,2.46,0.68,1.9,rgb(200,99,30))
        part("Bread",0,0,-0.96,1.8,1.68,0.18,rgb(255,214,123))
        part("Bread",0,0.72,-0.98,2.07,0.48,0.16,rgb(255,214,123))
        part("Butter",0,1.22,-0.15,0.89,0.27,0.74,rgb(255,240,92),rot(0,0.31,0))
        eyes(0.1,-1.09,0.51,0.31)
        part("Smile",0,-0.21,-1.08,0.35,0.1,0.09,wood)
        for _,k in signs do
            part("Blush",0.66*k,-0.19,-1.09,0.32,0.14,0.08,pink)
            for j=1,2 do
                local wing=part("Wing",1.61*k,0.41,0.57*j-0.65,1.31,0.16,0.47,j==1 and foam or white)
                flap(wing,k,cf(k,0.41,0),20,0.42,0.52)
            end
        end
        for i=1,2 do part("Honey",0,-0.25,0.9-i*0.67,2.1,1.41,0.36,color) end
    elseif kind=="bunny" or kind=="melon" or kind=="corgi" then
        local rabbit,pig=kind=="bunny",kind=="melon"
        body(0,-0.22,0.24,1.91,1.44,2.17,pig and leaf or color)
        part("Head",0,0.18,-0.82,1.95,1.63,1.21,color)
        if not pig then part("Muzzle",0,-0.19,-1.48,1.2,0.61,0.18,white) end
        if not (rabbit or pig) then part("Blaze",0,0.51,-1.45,0.44,0.98,0.12,white) end
        eyes(0.29,-1.49,0.55,0.33)
        part("Nose",0,-0.08,-1.66,pig and 0.84 or 0.33,pig and 0.48 or 0.23,0.33,
            pig and rgb(244,67,117) or rabbit and pink or ink)
        for _,k in signs do
            local length=rabbit and 1.32 or 0.67
            local tilt=diamond(-k*(rabbit and 0.15 or 0.42))
            part("Ear",0.67*k,0.83+length/2,-0.78,0.56,length,0.42,color,tilt)
            part("EarInside",0.67*k,0.88+length/2,-1,0.31,length*0.66,0.07,pink,tilt)
            for j=0,1 do part("Paw",k*0.63,-0.94,j*1.29-0.45,0.48,0.39,0.53,pig and wood or white) end
            if pig then
                part("Nostril",k*0.2,-0.08,-1.85,0.105,0.22,0.08,ink)
                for j=1,2 do part("Rind",0,-0.2,j*0.68-0.36,1.99,1.49,0.26,mint) end
                local wing=part("Wing",1.42*k,0.19,0.4,1.21,0.26,1.05,white)
                flap(wing,k,cf(k,0.19,0.4),11,0.35,0.52)
            elseif not rabbit then
                part("Pack",k*1.08,0.12,0.27,0.53,1.19,1.55,navy)
                propeller(k*1.56,0.65,-0.55)
            end
        end
        heartZ=-1.47
        if rabbit then
            part("Stem",0,1.43,0.68,0.13,2.13,0.13,leaf)
            for i=1,4 do
                local stem=part("Seed",0,2.49,0.68,2.04,0.28,0.25,white)
                move(stem,function(t) return cf(0,2.49,0.68)*diamond(i*math.pi/4+t) end)
            end
            part("SeedHead",0,2.49,0.68,0.63,0.63,0.57,gold)
            top=3.97
        elseif not pig then
            part("Scarf",0,-0.56,-0.76,2.08,0.29,1.63,rgb(255,52,67))
            heartZ=-1.65
        end
    elseif kind=="puffer" then
        body(0,0.39,0,2.24,1.99,2.18,color)
        part("Belly",0,-0.31,-0.06,2.31,0.7,2.26,white)
        eyes(0.62,-1.12,0.57,0.4)
        part("Lips",0,0.24,-1.22,0.51,0.4,0.27,pink)
        part("Mouth",0,0.24,-1.38,0.25,0.17,0.07,ink)
        for _,k in signs do
            for j=-1,1 do
                part("Spike",k*0.86,1.47,j*0.77,0.37,0.37,0.29,white,diamond())
            end
            local fin=part("Fin",k*1.45,0.21,0,0.76,0.22,1.1,rgb(255,104,33))
            flap(fin,k,cf(k,0,0),9,0.33,0.36)
            part("Rope",k*0.52,-0.94,-0.23,0.07,0.88,0.07,wood,diamond(-k*0.24))
        end
        part("Basket",0,-1.45,0,1.12,0.58,0.91,wood)
        heartY,heartZ=-1.44,-0.49
    elseif kind=="captain" then
        body(0,-0.68,0,2.19,0.84,2.3,white)
        part("Hull",0,-0.97,0,2.03,0.37,2.13,navy)
        part("Head",0,0.39,-0.34,1.56,1.38,1.31,color)
        eyes(0.45,-1.01,0.39,0.27)
        part("Patch",-0.39,0.44,-1.11,0.57,0.47,0.12,ink,diamond(0.16))
        part("Nose",0,0.18,-1.06,0.24,0.17,0.14,pink)
        for _,k in signs do
            part("Bow",k*1.28,-0.43,0,1.11,0.64,2.32,white,diamond(k*0.55))
            part("Ear",k*0.56,1.02,-0.42,0.57,0.57,0.46,color,diamond())
        end
        part("Mast",0,1.04,0.86,0.16,3.4,0.17,wood)
        part("Sail",0,1.59,0.75,2.21,1.48,0.17,navy)
        part("Flag",0.4,2.56,0.86,0.86,0.49,0.18,rgb(255,56,47))
        part("Emblem",0,1.85,0.61,0.46,0.46,0.12,gold,diamond())
        heartZ,top=-1.23,3.12
    elseif kind=="mushroom" then
        body(0,-0.14,0,1.62,1.99,1.63,white)
        part("Glow",0,0.71,0,2.64,0.23,2.29,gold,nil,neon)
        part("Cap",0,1.05,0,3.22,0.54,2.61,color)
        part("Cap",0,1.52,0,2.19,0.62,2.12,color)
        eyes(0.03,-0.86,0.39,0.33)
        for _,k in signs do
            part("Spot",k*0.86,1.06,-1.33,0.52,0.34,0.08,white)
            part("Cord",k*1.37,0,0,0.08,1.79,0.08,wood)
            local lamp=part("Lamp",k*1.37,-0.84,0,0.52,0.63,0.52,gold,nil,neon)
            flap(lamp,k,cf(k*1.37,-0.74,0),4,0,0.41)
        end
        flower(0.51,1.77,-0.96,white)
        heartZ=-0.89
    elseif kind=="moth" then
        body(0,0,0,1.12,2.27,1.16,navy)
        part("Head",0,0.48,-0.19,1.48,1.22,1.27,white)
        eyes(0.49,-0.87,0.37,0.33)
        for _,k in signs do
            part("Antenna",k*0.52,1.41,-0.3,0.17,1.11,0.21,navy,diamond(-k*0.46))
            part("Glow",k*0.78,1.88,-0.3,0.31,0.31,0.31,gold,diamond(),neon)
            local function lobe(x,y,z,w,h,hue)
                local p=part("Wing",x*k,y,z,w,h,0.24,hue,diamond(k*0.68))
                local base=cf(k*0.52,0,0)
                local offset=base:Inverse()*p.CFrame
                move(p,function(t) return base*rot(0,-k*(0.32+0.56*math.sin(10*t)),0)*offset end)
            end
            lobe(1.82,0.81,0,2.72,1.69,color)
            lobe(1.62,-0.64,0,1.26,1.96,foam)
            lobe(2.07,0.96,-0.15,1.19,1.14,navy)
            lobe(2.07,0.96,-0.29,0.61,0.61,gold)
        end
        heartZ=-0.65
    elseif kind=="island" then
        body(0,0,0,2.86,1.22,3.14,wood)
        part("Grass",0,0.6,0,3.09,0.41,3.29,color)
        part("Head",0,-0.21,-1.97,1.58,1.32,1.31,mint)
        eyes(-0.12,-2.68,0.43,0.28)
        for _,k in signs do
            local fin=part("Fin",k*1.93,-0.21,-0.49,1.64,0.32,1.17,leaf)
            flap(fin,k,cf(k,-0.21,0),3,-0.07,0.36)
            part("Fin",k*1.42,-0.21,1.12,1.13,0.32,0.73,leaf,rot(0,-k*0.55,0))
            part("Tree",k*0.66,1.35,k*0.54,0.35,1.26,0.37,wood)
            part("Leaves",k*0.66,2.02+k*0.33,k*0.54,1.21,1.15,1.15,leaf)
        end
        part("Falls",1.01,0,-1.66,0.49,1.66,0.17,foam)
        flower(0.46,1.05,-1.21,pink)
        heartY,heartZ,top=-0.6,-2.66,3.39
    elseif kind=="jelly" then
        body(0,0.74,0,2.48,1.22,2.12,color)
        part("Dome",0,1.4,0,1.69,0.59,1.54,foam)
        part("Base",0,0.13,0,2.83,0.33,2.44,navy)
        eyes(0.76,-1.12,0.58,0.32)
        for i=-2,2 do
            local x=i*0.51
            local length=1.67-0.17*math.abs(i)
            local tentacle=part("Tendril",x,-length*0.5,0,0.22,length,0.29,i%2==0 and mint or pink,nil,neon)
            move(tentacle,function(t)
                return cf(x,0,0)*diamond(math.sin(4*t+i)*0.33)*cf(0,-length*0.5,0)
            end)
        end
        heartY,heartZ=0.13,-1.28
    elseif kind=="shark" or kind=="whale" then
        local shark=kind=="shark"
        body(0,0,0,2.39,1.91,3.67,color)
        part("Belly",0,-0.67,-0.03,2.48,0.59,3.81,white)
        part("Snout",0,-0.06,-1.98,2.37,0.49,0.62,color)
        eyes(0.47,-1.89,0.68,0.34,shark)
        part("Smile",0,-0.37,-1.95,1.84,0.35,0.28,ink)
        if shark then
            for i=-2,2 do part("Tooth",i*0.36,-0.32,-2.13,0.21,0.21,0.16,white,diamond()) end
            part("Dorsal",0,1.31,0.32,0.32,1.29,0.81,navy,rot(0.51,0,0))
        else
            orbit(0,-0.25,0.18,2.97,0.19,gold)
            part("Spout",0,1.43,0.21,0.21,1.24,0.21,foam,nil,neon)
        end
        for _,k in signs do
            local fin=part("Fin",k*1.72,-0.18,0,1.69,0.27,0.89,navy,rot(0,-k*0.54,0))
            flap(fin,k,cf(k,0,0),3,0,0.28)
            local tail=part("Tail",k*0.66,0.53,2.42,1.51,0.31,0.78,color,rot(0,-k*0.63,0))
            flap(tail,k,cf(0,0.4,2),4,0.17,0.26)
            if shark then
                part("Engine",k*1.49,0.27,0.62,1.01,1,2.35,navy)
                part("Turbine",k*1.49,0.27,-0.59,0.76,0.76,0.16,foam,diamond(),neon)
                part("Fan",k*1.49,0.27,-0.68,0.42,0.42,0.17,ink,diamond())
                part("Jet",k*1.49,0.27,2.19,0.57,0.57,1.01,pink,nil,neon)
            else
                part("Spray",k*0.4,2.06,0.21,0.95,0.26,0.25,foam,diamond(k*0.41),neon)
                part("Star",k*1.07,2.28,0.21,0.35,0.35,0.23,gold,diamond(),neon)
            end
        end
        heartY,heartZ,top=-0.78,-2,2.96
    elseif kind=="ray" then
        body(0,0,0,2.07,1.06,2.49,navy)
        eyes(0.12,-1.31,0.58,0.29,true)
        part("Spine",0,0.48,0,0.43,0.21,2.36,pink,nil,neon)
        for _,k in signs do
            for i=1,4 do
                local p=part("Wing",k*(0.54+i*0.71),0,i*0.36-0.42,0.89,0.61-i*0.08,2.89-i*0.51,
                    i==3 and pink or color,nil,i==3 and neon or nil)
                flap(p,k,cf(k,0,0),4,0.13,0.28)
            end
            part("Horn",k*0.91,-0.14,-1.46,0.35,0.34,1.19,mint,rot(-0.21,0,0),neon)
        end
        for i=1,3 do
            part("Thunder",0,0.3*i,0.55+i*1.07,0.27,0.22,1.52,gold,rot(-0.3,0.42*(-1)^i,0),neon)
        end
        heartY,heartZ=-0.26,-1.32
    elseif kind=="fox" then
        body(0,-0.22,0,1.76,1.49,2.14,white)
        part("Face",0,0.21,-1,2.02,1.67,1.35,color)
        eyes(0.29,-1.72,0.58,0.33,true)
        part("Muzzle",0,-0.11,-1.81,0.93,0.44,0.49,white)
        part("Nose",0,-0.02,-2.11,0.27,0.23,0.14,ink)
        for _,k in signs do
            part("Ear",k*0.73,1.21,-0.82,0.59,1.11,0.49,navy,diamond(-k*0.36))
            part("Ear",k*0.73,1.21,-1.08,0.31,0.74,0.08,pink,diamond(-k*0.36))
            part("Paw",k*0.56,-0.89,-0.79,0.49,0.48,0.56,navy)
        end
        for i=-4,4 do
            local length=3.49-0.16*math.abs(i)
            local function tail(name,y,h,hue,material)
                local p=part(name,0,0,0,0.57,h,0.52,hue,nil,material)
                move(p,function(t)
                    return cf(0,0,0.69)*diamond(i*0.36+0.05*math.sin(t*3+i))*rot(0.41,0,0)*cf(0,y,0)
                end)
            end
            tail("Tail",length/2,length,i%2==0 and color or navy)
            tail("MoonFire",length,0.51,i%2==0 and white or mint,neon)
        end
        heartZ,top=-1.74,3.91
    elseif kind=="dragon" then
        body(0,0.15,-0.79,2.16,1.71,1.87,color)
        part("Jaw",0,-0.21,-2.02,1.75,0.82,1.12,white)
        eyes(0.57,-1.78,0.64,0.31,true)
        for _,k in signs do
            part("Nostril",0.49*k,-0.04,-2.61,0.22,0.13,0.13,ink)
            part("Horn",k*0.88,1.39,-0.46,0.34,1.67,0.34,gold,rot(0.44,0,-k*0.51))
            part("Antler",k*1.29,1.78,-0.21,0.91,0.22,0.26,gold,diamond(k*0.15))
            part("Whisker",k*1.59,-0.11,-2.11,1.89,0.13,0.15,mint,diamond(k*0.24),neon)
            for j=1,3 do
                part("Mane",k*1.11,0.98-j*0.39,-0.32,1.21,0.35,1.13,navy,rot(0,-k*0.61,0))
            end
        end
        for i=1,7 do
            local w=1.52-i*0.13
            local p=part("Scale",0,0,0,w,w,0.94,i%2==0 and navy or color)
            local crest=part("Fin",0,0,0,w*0.43,w*0.62,0.38,gold,diamond(),neon)
            local function segment(t)
                local a=0.89*i-2.9*t
                return cf(0.77*math.sin(a),0.23*i+0.28*math.sin(a),0.64*i-0.24)*rot(-0.31,0.54*math.cos(a),0)
            end
            move(p,segment)
            move(crest,function(t) return segment(t)*cf(0,w*0.54,0)*diamond() end)
        end
        orbit(0,0.82,2.07,2.41,0.65,gold)
        heartY,heartZ,top=-0.36,-2.63,3.04
    else
        error("Unknown sky creature "..kind)
    end

    if rank>=3 then part("Heart",0,heartY,heartZ,0.33,0.33,0.14,jewel,diamond(),neon) end
    if shiny then
        for i=1,4 do
            local a=i*math.pi/2
            part("Starlight",math.cos(a),top,math.sin(a),0.29,0.29,0.15,gold,diamond(),neon)
        end
    end
    m:ScaleTo(scale)
    return m,function(pose,t,rest)
        m:PivotTo(pose)
        local phase=rest and t*0.28 or t
        for _,joint in moving do
            local offset=joint.pose(phase)
            joint.piece.CFrame=pose*(cf(offset.Position*scale)*offset.Rotation)
        end
    end,top-bodyY
end
