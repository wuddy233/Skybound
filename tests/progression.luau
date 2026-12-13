local load=require("./loader")
local life=load("SkyLife")
local economy=load("Economy")
local upgrades=load("Upgrades")
local Data=load("SkyboundData")
local serde=require("@lune/serde")
local checks=0
local function eq(a,b)
    checks+=1
    assert(a==b,"got "..tostring(a)..", expected "..tostring(b))
end
local p=economy.new()
eq(economy.valid(p),true)
eq(economy.manage(p,"wing"),"poor")
economy.deliver(p,1)
economy.advance(p,29999)
eq(economy.buy(p,"Launch",0),"poor")
economy.advance(p,1)
eq(p.coins,150)
eq(economy.buy(p,"Launch",0),"ok")
eq(economy.buy(p,"Launch",0),"changed")
eq(p.coins,0)
economy.advance(p,14999)
eq(p.feathers,0)
economy.advance(p,1)
eq(p.feathers,1)
eq(economy.manage(p,"wing"),"ok")
eq(p.feathers,0)
eq(p.tier,2)
for _,id in {1,2,5,4} do economy.deliver(p,id) end
eq(p.tier,2)
eq(economy.income(p),220)
eq(economy.manage(p,"equip",4,1),"locked")
eq(economy.manage(p,"equip",0/0,1),"locked")
eq(economy.manage(p,"equip",2,5),"missing")
eq(economy.manage(p,"equip",2,1),"ok")
eq(economy.manage(p,"equip",3,1),"ok")
eq(p.slots[2]~=p.slots[3],true)
eq(economy.manage(p,"equip",1,1),"missing")
economy.advance(p,11050)
local removed=p.slots[2]
eq(economy.manage(p,"remove",2),"ok")
economy.deliver(p,5)
eq(p.slots[2],0)
economy.advance(p,45000)
eq(p.pets[removed].ms,11050)
eq(p.feathers,5)
eq(economy.manage(p,"equip",2,1),"ok")
eq(p.pets[p.slots[2]].ms,11050)
eq(economy.manage(p,"auto"),"ok")
eq(economy.income(p),360)
p.coins=10000000
for _,key in upgrades.Order do
    for i=p.levels[key],upgrades.Items[key].limit-1 do
        local before=p.coins
        eq(economy.buy(p,key,i),"ok")
        eq(p.coins,before-upgrades.cost(key,i))
    end
    eq(economy.buy(p,key,p.levels[key]),"max")
end
eq(economy.income(p),380)
eq(economy.valid(p),true)
for i=3,8 do
    p.feathers=life.Wings[i].cost
    eq(economy.manage(p,"wing"),"ok")
    eq(p.feathers,0)
    eq(p.tier,i)
end
eq(life.capacity(p.tier),1300)
eq(economy.manage(p,"wing"),"max")
print("Progression, duplicates, production and caps passed",checks)

-- In-memory UpdateAsync with JSON serialization and injected transport failures.
local t,failures,committed=100,0,false
local store={}
function store:UpdateAsync(key,transform)
    if failures>0 then failures-=1 error("offline") end
    local nextRecord,ids=transform(self[key])
    if nextRecord then
        eq(key,"User_"..ids[1])
        self[key]=serde.decode("json",serde.encode("json",nextRecord))
        if committed then committed=false error("response lost") end
        return self[key]
    end
end
local data=Data.new(store,function() return t end,function(n) t+=n end)
failures=3
local failed,why=data.load(7,"x")
eq(failed,nil)
eq(why,"offline")
eq(store.User_7,nil)
failures=2
local first=data.load(7,"x")
eq(first.coins,0)
local _,busy=data.load(7,"y")
eq(busy,"busy")
p.best=510
eq(economy.manage(p,"remove",3),"ok")
eq(data.save(7,"x",p,false),true)
p.coins+=1
eq(store.User_7.profile.coins,p.coins-1)
committed=true
eq(data.save(7,"x",p,true),true)
local restored=data.load(7,"y")
eq(restored.best,510)
eq(restored.coins,p.coins)
eq(restored.tier,8)
eq(restored.auto,false)
eq(restored.levels.Slots,3)
for i,uid in p.slots do eq(restored.slots[i],uid) end
for uid,pet in p.pets do
    eq(restored.pets[uid].kind,pet.kind)
    eq(restored.pets[uid].ms,pet.ms)
end
t+=181
eq(data.load(7,"z").coins,p.coins)
eq(data.save(7,"y",restored,true),false)
eq(store.User_7.owner,"z")
eq(data.load(8,"q").coins,0)
store.User_8.profile.version=9
local _,invalid=data.load(8,"q")
eq(invalid,"invalid")
eq(store.User_8.profile.version,9)
restored.slots[1]=restored.slots[2]
eq(economy.valid(restored),false)
eq(data.save(7,"z",restored,true),false)
print("Save, restore, retry, conflict and corruption passed. Total checks",checks)
