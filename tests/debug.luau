local load=require("./loader")
local rules=load("DebugRules")
local state={WingTier=3,Coins=220,Feathers=6,Trained=10}
local player={GetAttribute=function(_,k) return state[k] end}
local bird
player.Character={GetAttribute=function(_,k) return k=="Carrying" and bird end}
for _,key in rules.order do
    local item=rules.items[key]
    assert(rules.validate(key,item.min,{}))
    assert(rules.validate(key,item.max,{}))
    assert(not rules.validate(key,item.min-1,{}))
    assert(not rules.validate(key,item.max+1,{}))
    assert(type(rules.base(player,key))=="number")
end
for _,n in {0/0,math.huge,-math.huge,"50",false,{}} do
    assert(not rules.validate("Speed",n,{}))
    assert(not rules.validate("Speed",80,{{field="Height",op=">",value=n}}))
end
local c={field="Height",op=">=",value=100}
assert(not rules.validate("Coins",100,{c}))
assert(not rules.validate("Feathers",1.2,{}))
assert(not rules.validate("Other",1,{}))
assert(not rules.validate("Speed",80,{c,c,c,c}))
assert(not rules.validate("Speed",80,{[2]=c}))
assert(not rules.validate("Speed",80,{{field="Other",op="=",value=1}}))
assert(not rules.validate("Speed",80,{{field="Coins",op="?",value=1}}))
assert(not rules.validate("Speed",80,{{field="Carrying",op="=",value=2}}))
local rule=assert(rules.validate("Speed",0,{c,{field="WingTier",op=">",value=2},{field="Carrying",op="=",value=1}}))
c.value=0
assert(rules.resolve(rule,36,player,100)==36)
bird=7
assert(rules.resolve(rule,36,player,99)==36)
assert(rules.resolve(rule,36,player,100)==0)
state.WingTier=2
assert(rules.resolve(rule,36,player,100)==36)
local other=assert(rules.validate("Radius",30,{
    {field="Coins",op="~=",value=0},{field="Feathers",op="<=",value=6},{field="Trained",op="<",value=11},
}))
assert(rules.resolve(other,14,player,0)==30)
state.Trained=11
assert(rules.resolve(other,14,player,0)==14)
print("Debug rules OK: ranges, malformed inputs, zero, AND, comparisons and fallback")
