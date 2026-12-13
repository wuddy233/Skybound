local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Skybound")
local config = require(shared:WaitForChild("FlightConfig"))
local course = workspace:WaitForChild("SkyboundCourse")
require(script.Parent:WaitForChild("SkyIslands"))(course)
local launch = Instance.new("RemoteEvent")
launch.Name = "Launch"
launch.Parent = shared

-- Re-arm only after leaving the pad horizontally. Landing straight back
-- onto the same pad must not trap the player in a bounce loop.
local pads = {}
for _, item in course:GetDescendants() do
    if item:IsA("BasePart") and item.Name == "LaunchPad" then
        table.insert(pads, item)
    end
end
local locks = setmetatable({}, {__mode = "k"})
local previous = setmetatable({}, {__mode = "k"})
local function check(player)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or character:GetAttribute("TrainingStart") or not humanoid or humanoid.Health <= 0 or humanoid.Sit then return end
    local last = previous[character]
    previous[character] = root.Position
    if not last or not player:GetAttribute("HomeRevision") then return end
    local lock = locks[character]
    if lock then
        local offset = root.Position - lock.origin
        if os.clock() < lock.untilTime or Vector2.new(offset.X, offset.Z).Magnitude < config.PadRadius + 1 then return end
        locks[character] = nil
    end
    for _, pad in pads do
        local offset = root.Position - pad.Position
        if offset.Y > 0 and offset.Y < 6 and Vector2.new(offset.X, offset.Z).Magnitude < config.PadRadius then
            locks[character] = {origin = pad.Position, untilTime = os.clock() + config.PadCooldown}
            -- Landing from above should allow rest, even at the center.
            if math.abs(last.Y - pad.Position.Y) < 6 and root.AssemblyLinearVelocity.Y > -6 then
                character:SetAttribute("LaunchTier",player:GetAttribute("WingTier"))
                character:SetAttribute("Launched", true)
                launch:FireClient(player, character, pad.Parent.Name)
            end
            return
        end
    end
end
while task.wait(0.05) do
    for _, player in Players:GetPlayers() do check(player) end
end
