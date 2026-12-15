-- Authored for Demo001. The two source textures contain eight cells per side.
-- Use only on scene models supplied by the builders, never on Workspace in bulk.
local Studs = {}
local density = 1.82
Studs.tileSize = table.freeze({
    Meadow = 8, Block = 8/density, Rock = 8*1.88/density, Leaves = 8*.82/density,
    Trim = 8*.49/density, Paving = 8*.76/density, Cloud = 8*4/density
})
Studs.prefix = "Skybound_Studs_"
local names = {}
for key in Studs.tileSize do names[key]=Studs.prefix..key end
local category = {}
for key,list in {
    Meadow={"Sod","Turf","Landing"},
    Rock={"Cliff","Keel","Strata","Basalt","Earth","Crag","Stone","Shelf","Core"},
    Trim={"Sill","Window","Cap","Flower","Bollard","Post","Parapet","Finial","Lantern","Brass","Inlay","Spar","Hem","Stripe"},
    Leaves={"Bush","Leaf","Bough","Trunk","Cedar","Sail","Header","Banner","Hub","Shingle","Eaves","Crown","Canopy"},
    Paving={"Threshold","PlotEdge","OuterBand","OuterStripe","Highlight","Insignia","Inset","Paving"},
    Cloud={"Cloud","CloudSea"}
} do
    for _,label in list do category[label]=key end
end
local ignoreCourse = {LaunchPad=true,Rim=true,Chevron=true,Light=true,Arrow=true,Halo=true,Wind=true}
local ignorePlaza = {
    LaunchBezel=true,LaunchHalo=true,TrainPlinth=true,TrainSurface=true,TrainBorder=true,
    WingEmblem=true,Fin=true,Emerald=true
}
local lime=Color3.fromRGB(80,207,0)
local plastic=Enum.Material.SmoothPlastic
function Studs.apply(p,key)
    if p.Transparency>=1 then return end
    local variant=names[key or category[p.Name] or "Block"]
    if p.MaterialVariant==variant and p.Material==plastic then return end
    if p.CanCollide and p.Material~=plastic and not p.CustomPhysicalProperties then
        p.CustomPhysicalProperties=p.CurrentPhysicalProperties
    end
    if variant==names.Meadow then p.Color=lime end
    p.Material=plastic
    p.MaterialVariant=variant
end

-- Filter by assembly, since a pet stand also has a Rim and the shop has Chevrons.
function Studs.classify(p,kind,home)
    if p.Transparency>=1 then return nil end
    local label=p.Name
    if kind=="Course" then
        if ignoreCourse[label] then return nil end
        if label=="Base" then return "Rock" end
        -- Keep the distinct biome colours on the upper islands generated in play.
        if label=="Landing" and p.Parent.Name~="A" and p.Parent.Name~="B" and p.Parent.Name~="C" then return "Block" end
    elseif kind=="Lobby" and p.Parent.Name=="Meadow" then
        if ignorePlaza[label] then return nil end
        if label=="Brass" and (p.Position-home).X>50 then return nil end
    end
    return category[label] or "Block"
end

function Studs.model(root,kind,home)
    for _,p in root:GetDescendants() do
        if p:IsA("BasePart") then
            local key=Studs.classify(p,kind,home)
            if key then Studs.apply(p,key) end
        end
    end
end
return table.freeze(Studs)