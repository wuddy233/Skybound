-- Run from the project root with Lune. No Roblox account or network calls.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local roblox=require("@lune/roblox")
local folder={WaitForChild=function(_,key) return key end}
local cache={}
local function loadModule(name)
    if cache[name] then return cache[name] end
    local path="src/shared/"..name..".luau"
    if not fs.isFile(path) then path="src/server/"..name..".luau" end
    local env={
        Color3=roblox.Color3,Vector3=roblox.Vector3,Vector2=roblox.Vector2,Enum=roblox.Enum,CFrame=roblox.CFrame,
        game={GetService=function() return {WaitForChild=function() return folder end} end},script={Parent=folder},require=loadModule,
    }
    local value=luau.load(fs.readFile(path),{debugName=path,environment=env})()
    cache[name]=value
    return value
end
for _,dir in {"src/shared","src/client","src/server"} do
    for _,name in fs.readDir(dir) do
        luau.load(fs.readFile(dir.."/"..name),{debugName=name})
    end
end
return loadModule
