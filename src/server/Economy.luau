-- Append-only pet array: its 1-based indices are permanent pet IDs.
-- Perches reference those IDs, including when several birds share a species.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Skybound")
local life = require(shared:WaitForChild("SkyLife"))
local upgrades = require(shared:WaitForChild("Upgrades"))
local Economy = {}
local maxSlots = life.Slots + upgrades.Items.Slots.limit
local ranked = {}
for id in life.Species do table.insert(ranked,id) end
table.sort(ranked,function(a,b) return life.Species[a].income > life.Species[b].income end)

function Economy.new()
    local levels = {}
    for _,key in upgrades.Order do levels[key]=0 end
    return {
        version=1, coins=0, fraction=0, feathers=0, tier=1, best=0,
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
    for key,item in upgrades.Items do
        if not integer(p.levels[key],item.limit) then return false end
    end
    local count=0
    for uid,pet in p.pets do
        if not integer(uid,#p.pets) or uid==0 or type(pet)~="table" then return false end
        local species=life.Species[pet.kind]
        if not species or not integer(pet.ms,species.seconds*1000-1) then return false end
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
    copy.levels=table.clone(p.levels)
    copy.slots=table.clone(p.slots)
    copy.pets={}
    for i,pet in p.pets do copy.pets[i]=table.clone(pet) end
    return copy
end

function Economy.income(p)
    local rate=0
    for _,uid in p.slots do
        local pet=p.pets[uid]
        if pet then rate+=life.Species[pet.kind].income end
    end
    return rate
end

-- Settle elapsed server time before every change of occupants.
function Economy.advance(p,ms)
    local milliCoins=p.fraction
    for _,uid in p.slots do
        local pet=p.pets[uid]
        if pet then
            local species=life.Species[pet.kind]
            local period=species.seconds*1000
            milliCoins+=ms*species.income
            pet.ms+=ms
            p.feathers+=math.floor(pet.ms/period)
            pet.ms%=period
        end
    end
    p.coins+=math.floor(milliCoins/1000)
    p.fraction=milliCoins%1000
end

local function arrange(p)
    table.clear(p.slots)
    for _,kind in ranked do
        for uid,pet in p.pets do
            if pet.kind==kind then
                table.insert(p.slots,uid)
                if #p.slots==life.Slots+p.levels.Slots then break end
            end
        end
        if #p.slots==life.Slots+p.levels.Slots then break end
    end
    for i=#p.slots+1,maxSlots do p.slots[i]=0 end
end

function Economy.deliver(p,kind)
    table.insert(p.pets,{kind=kind,ms=0})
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

return Economy
