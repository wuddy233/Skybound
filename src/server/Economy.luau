-- Append-only pet array: its 1-based indices are permanent pet IDs.
-- Perches reference those IDs, including when several birds share a species.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Skybound")
local life = require(shared:WaitForChild("SkyLife"))
local upgrades = require(shared:WaitForChild("Upgrades"))
local ring=require(shared:WaitForChild("WindRing"))
local Economy = {}
local maxSlots = life.Slots + upgrades.Items.Slots.limit
local expedition=require(shared:WaitForChild("Expedition"))
local function journal()
    return {step=0,day=0,streak=0,giftDay=0,landed=false,postWing=false,highest=0,
        Auto=false,Reserve=false,Cash=false,Plume=false,Trail=false,Skin=false}
end

function Economy.new()
    local levels = {}
    for _,key in upgrades.Order do levels[key]=0 end
    return {
        training=0,journal=journal(),version=1, coins=0, fraction=0, feathers=0, tier=1, best=0,
        levels=levels, auto=true, pets={}, slots=table.create(maxSlots,0),
    }
end

local function integer(v,max)
    return type(v)=="number" and v>=0 and v<=(max or 2^53-1) and v%1==0
end

-- Never repair unknown or corrupt records by silently writing a fresh profile.
function Economy.valid(p)
    if type(p)~="table" or p.version~=1 or type(p.auto)~="boolean"
        or not integer(p.coins) or not integer(p.fraction,999) or not integer(p.feathers)
        or not integer(p.tier,#life.Wings) or p.tier<1 or not integer(p.best)
        or type(p.levels)~="table" or type(p.slots)~="table" or #p.slots~=maxSlots
        or type(p.pets)~="table" then return false end
    if p.journal~=nil then
        local j=p.journal
        if type(j)~="table" then return false end
        for key,default in journal() do
            if type(default)=="boolean" then
                if type(j[key])~="boolean" then return false end
            elseif not integer(j[key]) then return false end
        end
        if j.step>7 or j.streak>7 or j.highest>#expedition.Islands then return false end
    end
    if p.training~=nil and not integer(p.training,ring.limit(life.capacity(p.tier))*ring.units) then return false end
    for key,item in upgrades.Items do
        if key=="Training" and p.levels[key]==nil and p.training==nil then continue end
        if not integer(p.levels[key],item.limit) then return false end
    end
    local count=0
    for uid,pet in p.pets do
        if not integer(uid,#p.pets) or uid==0 or type(pet)~="table" then return false end
        local species=life.Species[pet.kind]
        if not species or not integer(pet.ms,species.seconds*1000-1) then return false end
        if pet.shiny~=nil and type(pet.shiny)~="boolean" then return false end
        count+=1
    end
    if count~=#p.pets then return false end
    local seen={}
    for i=1,maxSlots do
        local uid=p.slots[i]
        if not integer(uid,count) then return false end
        if uid>0 then
            if i>life.Slots+p.levels.Slots or seen[uid] then return false end
            seen[uid]=true
        end
    end
    return true
end

function Economy.snapshot(p)
    local copy=table.clone(p)
    copy.journal=p.journal and table.clone(p.journal) or journal()
    copy.bonus=nil -- derived at load and whenever the lineup changes
    copy.levels=table.clone(p.levels)
    copy.training=p.training or 0
    copy.levels.Training=p.levels.Training or 0
    copy.slots=table.clone(p.slots)
    copy.pets={}
    for i,pet in p.pets do copy.pets[i]=table.clone(pet) end
    return copy
end

local function rate(pet)
    return life.Species[pet.kind].income*(pet.shiny and 2 or 1)
end

-- Bounded top-k selection, with oldest ID winning ties.
local function top(p,limit,exclude)
    local selected={}
    for id,pet in p.pets do
        if not exclude or not table.find(exclude,id) then
            local at=#selected+1
            while at>1 and rate(pet)>rate(p.pets[selected[at-1]]) do at-=1 end
            if at<=limit then
                table.insert(selected,at,id)
                selected[limit+1]=nil
            end
        end
    end
    return selected
end
function Economy.refresh(p)
    p.bonus=p.journal.Reserve and top(p,2,p.slots) or {}
end
-- Fixed-point progress preserves unfinished training across stops and upgrades.
function Economy.train(p,ms)
    local item=upgrades.Items.Training
    local limit=ring.limit(life.capacity(p.tier))*ring.units
    p.training=math.min(limit,p.training+ms*(item.base+p.levels.Training*item.step))
    return p.training==limit
end

function Economy.income(p)
    local total=0
    for _,uid in p.slots do
        if uid>0 then total+=rate(p.pets[uid]) end
    end
    for _,uid in p.bonus or {} do total+=rate(p.pets[uid]) end
    return total*(p.journal.Cash and 2 or 1)
end

-- Settle elapsed server time before every change of occupants.
function Economy.advance(p,ms)
    local milliCoins=p.fraction+ms*Economy.income(p)
    local function produce(uid)
        if uid==0 then return end
        local pet=p.pets[uid]
        local period=life.Species[pet.kind].seconds*1000
        pet.ms+=ms
        p.feathers+=math.floor(pet.ms/period)*(p.journal.Plume and 2 or 1)
        pet.ms%=period
    end
    for _,uid in p.slots do produce(uid) end
    for _,uid in p.bonus or {} do produce(uid) end
    p.coins+=math.floor(milliCoins/1000)
    p.fraction=milliCoins%1000
end

local function arrange(p)
    p.slots=top(p,life.Slots+p.levels.Slots)
    for i=#p.slots+1,maxSlots do p.slots[i]=0 end
end

function Economy.deliver(p,kind,shiny)
    table.insert(p.pets,{kind=kind,ms=0,shiny=shiny==true})
    if p.auto then arrange(p) end
end

function Economy.buy(p,key,expected)
    local level=p.levels[key]
    if not level or expected~=level then return "changed" end
    local cost=upgrades.cost(key,level)
    if not cost then return "max" end
    if p.coins<cost then return "poor" end
    p.coins-=cost
    p.levels[key]+=1
    if key=="Slots" and p.auto then arrange(p) end
    return "ok",level+1,cost
end

function Economy.manage(p,action,slot,kind)
    if action=="wing" then
        local nextWing=life.Wings[p.tier+1]
        if not nextWing then return "max" end
        if p.feathers<nextWing.cost then return "poor" end
        p.feathers-=nextWing.cost
        p.tier+=1
        return "ok"
    end
    if action=="auto" then
        p.auto=not p.auto
        if p.auto then arrange(p) end
        return "ok"
    end
    if not integer(slot,life.Slots+p.levels.Slots) or slot==0 then return "locked" end
    if action=="remove" and p.slots[slot]~=0 then
        p.slots[slot]=0
    elseif action=="equip" and integer(kind,#life.Species) and kind>0 then
        local best
        for uid,pet in p.pets do
            if pet.kind==kind and not table.find(p.slots,uid)
                and (not best or pet.ms>p.pets[best].ms) then best=uid end
        end
        if not best then return "missing" end
        p.slots[slot]=best
    else
        return "changed"
    end
    p.auto=false
    return "ok"
end


function Economy.action(p,action,index,day,seconds)
    local j=p.journal
    if action=="daily" and day>j.day then
        j.streak=j.day==day-1 and j.streak%7+1 or 1
        j.day=day
        local gift=expedition.Days[j.streak]
        p.coins+=gift[1]
        p.feathers+=gift[2]
    elseif action=="gift" and day>j.giftDay and seconds>=300 then
        j.giftDay=day
        p.coins+=400
        p.feathers+=3
    elseif action=="try" and integer(index,#expedition.Goods) and index>0 then
        local key=expedition.Goods[index][1]
        j[key]=not j[key]
        Economy.refresh(p)
    else
        return false
    end
    return true
end

-- Later steps can already be true on an older save. Only transition once.
function Economy.guide(p,counts,launched,carried,landed)
    local j=p.journal
    local before=j.step
    if landed then
        j.highest=math.max(j.highest,landed)
        if landed==1 then j.landed=true end
    end
    if j.step==0 and (launched or #p.pets>0) then j.step=1 end
    if j.step==1 and (carried or #p.pets>0) then j.step=2 end
    if j.step==2 and #p.pets>0 then j.step=3 end
    if j.step==3 and (p.feathers>0 or p.tier>1) then j.step=4 end
    if j.step==4 and p.tier>1 then j.step=5 end
    if j.step==5 and j.landed then
        j.step=6
        p.coins+=300
    end
    if j.step==6 then
        local discovered=0
        for _,n in counts do if n>0 then discovered+=1 end end
        if discovered>=3 then
            j.step=7
            Economy.deliver(p,8,true)
            counts[8]+=1
        end
    end
    return j.step~=before
end
return Economy
