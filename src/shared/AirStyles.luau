-- Tier is the saved upgrade count plus one. Colours are shared between the UI, wind and gate silhouettes.
local catalog={}
local colors={
 {"初风","61C0F3","D4FAFF","326386","F9FFFF","FFFFFF"},
 {"新叶","39CA51","D9FF54","116740","ECB754","BAFF7C"},
 {"碧空","0ABFB5","64FFDA","1B5281","FFBE39","FBFFF5"},
 {"霜晶","2264F7","3BE6FF","163480","B5EEFF","F2FEFF"},
 {"雷暴","7240F5","FFE33D","2D1462","F5AC26","FFF79A"},
 {"炎羽","F33816","FF9A08","971930","FFCD34","FFF292"},
 {"星轨","761ADC","FC60DD","25114B","939CFF","FDEDF8"},
 {"曜阳","FA9608","FFDF41","A95315","FFC135","FFFFF1"},
 {"虹冠","F339BA","28F6FF","2C1471","FFCA45","FFFFFF"}
}
for i,v in colors do
 catalog[i]={name=v[1],primary=Color3.fromHex(v[2]),shine=Color3.fromHex(v[3]),dark=Color3.fromHex(v[4]),trim=Color3.fromHex(v[5]),tip=Color3.fromHex(v[6])}
end
catalog.rainbow={}
for i,c in {"FF357F","FF7318","FFE345","50F877","21EEFF","396FFF","B333FC"} do catalog.rainbow[i]=Color3.fromHex(c) end
function catalog.tier(player) return math.clamp((player:GetAttribute("UpgradeTraining") or 0)+1,1,#catalog) end
return catalog
