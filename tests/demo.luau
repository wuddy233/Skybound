local load=require("./loader")
local life=load("SkyLife")
local expedition=load("Expedition")
local economy=load("Economy")
local flight=load("FlightConfig")
local v=require("@lune/roblox").Vector3
local count=0
local function check(value)
    count+=1
    assert(value,"Demo check "..count.." failed")
end
local zones,creatures={0,0,0,0,0},{0,0,0,0,0}
local seen={}
for i,path in life.Paths do
    local kind=path[1]
    local zone=expedition.zone(path[2].Y)
    if not seen[kind] then zones[zone]+=1 end
    local pet=life.Species[kind]
    if pet.creature then
        check(kind>30 and pet.wingTheme==zone and expedition.CreatureWings[zone]~=nil)
        creatures[zone]+=1
    end
    seen[kind]=true
    local position,dir=life.path(i,127,v.zero)
    check((position-path[2]).Magnitude<20 and dir.Magnitude>0.99)
end
for i,n in zones do check(n==9 and creatures[i]==3) end
check(#life.Species==45 and #life.Paths==51 and #expedition.Islands==10)
check(life.Species[30].name=="天穹凤凰" and life.Paths[36][1]==30)
check(expedition.weather(120,1500)=="雷雨" and expedition.weather(120,100)=="顺风")
check(expedition.weather(240,100)=="星辉")
check(expedition.wind(expedition.Islands[2][2])==20)
check(expedition.wind(expedition.Islands[8][2])==12)
local previous=v.zero
for i,item in expedition.Islands do
    local pos=item[2]
    check(expedition.landing(pos+v.new(0,3,0))==i)
    check(not expedition.landing(pos+v.new(30,3,0)))
    -- Conservative full-stamina bound with no launch bonus or wind.
    local diff=pos-previous
    local up=diff.Y/flight.Climb
    local horizontal=v.new(diff.X,0,diff.Z).Magnitude/flight.Speed
    check(up*flight.ClimbCost+math.max(horizontal-up,0)*flight.GlideCost<life.capacity(6))
    previous=pos
end

local profile=economy.new()
local counts=table.create(#life.Species,0)
for i=1,3 do
    economy.deliver(profile,i)
    counts[i]=1
end
profile.journal=nil
check(economy.valid(profile))
local p=economy.snapshot(profile)
check(economy.guide(p,counts) and p.journal.step==3)
p.feathers=1
check(economy.guide(p,counts) and p.journal.step==4)
check(economy.manage(p,"wing")=="ok")
check(economy.guide(p,counts,true,nil,1) and p.journal.step==7)
check(p.coins==300 and #p.pets==4 and p.pets[4].shiny and counts[8]==1)
check(not economy.guide(p,counts,true,nil,1) and p.coins==300)
local old=economy.snapshot(p)
for day=50,57 do
    check(economy.action(p,"daily",nil,day,0))
    check(not economy.action(p,"daily",nil,day,0))
    check(p.journal.streak==(day-50)%7+1)
end
check(economy.action(p,"daily",nil,60,0) and p.journal.streak==1)
check(not economy.action(p,"daily",nil,59,0))
check(not economy.action(p,"gift",nil,60,299))
check(economy.action(p,"gift",nil,60,300))
check(not economy.action(p,"gift",nil,60,600))
check(old.journal.day==0 and old.coins==300)
check(not economy.action(p,"try",0,60,600))
check(not economy.action(p,"try",0/0,60,600))
check(not economy.action(p,"try",7,60,600))
check(not economy.action(p,"freeCash",2,60,600))
for i,item in expedition.Goods do
    check(economy.action(p,"try",i,60,600) and p.journal[item[1]])
end
check(#p.bonus==1 and economy.income(p)==(64+25+10+5)*2)
local before,feathers=p.coins,p.feathers
economy.advance(p,45000)
check(p.coins-before==208*45 and p.feathers-feathers==8)
local copy=economy.snapshot(p)
check(economy.valid(copy) and copy.bonus==nil)
economy.refresh(copy)
check(economy.income(copy)==208)
for i,item in expedition.Goods do
    check(economy.action(p,"try",i,60,600) and not p.journal[item[1]])
end
check(#p.bonus==0 and economy.income(p)==99)
copy.journal.step=8
check(not economy.valid(copy))
copy.journal.step=7
copy.pets[1].shiny=1
check(not economy.valid(copy))
-- Profiles predating the wind ring do not have a training meter or upgrade.
local ring=load("WindRing")
local legacy=economy.new()
legacy.training,legacy.levels.Training=nil,nil
check(economy.valid(legacy))
local trainee=economy.snapshot(legacy)
check(trainee.training==0 and trainee.levels.Training==0)
check(not economy.train(trainee,6000) and trainee.training==ring.units/2)
trainee.coins=50
check(economy.buy(trainee,"Training",0)=="ok" and trainee.coins==0)
check(not economy.train(trainee,4800) and trainee.training==ring.units)
check(economy.train(trainee,10000000) and trainee.training==30*ring.units)
trainee.feathers=1
check(economy.manage(trainee,"wing")=="ok")
check(not economy.train(trainee,9600) and trainee.training==31*ring.units)
check(economy.train(trainee,500000) and trainee.training==45*ring.units)
check(economy.valid(trainee))
trainee.training+=1
check(not economy.valid(trainee))
print("Demo checks",count,"passed: routes, weather, migration, quests, claims and 6 perks")
