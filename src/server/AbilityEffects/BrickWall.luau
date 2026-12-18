--!strict
-- Line: a studded brick wall on your own side. Loose bricks, so explosions and
-- zombies knock them about like the old physics days.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Systems = script.Parent.Parent.Systems
local Arena = require(Systems.Arena)
local RetroStyle = require(ReplicatedStorage.Shared.RetroStyle)

local COLUMNS = 3
local ROWS = 5
local BRICK = Vector3.new(4, 1.2, 2)
local LIFETIME = 20

local BrickWall = {}

function BrickWall.cast(_team: Arena.Team, target: Vector3)
	local walls = Arena.Walls
	if not walls then
		return
	end
	local model = Instance.new("Model")
	model.Name = "BrickWall"
	local width = COLUMNS * BRICK.X
	for row = 0, ROWS - 1 do
		-- Offset every other row, like real brickwork.
		local offset = if row % 2 == 1 then BRICK.X / 2 else 0
		local count = if row % 2 == 1 then COLUMNS - 1 else COLUMNS
		for col = 0, count - 1 do
			local brick = Instance.new("Part")
			brick.Name = "Brick"
			brick.Size = BRICK
			brick.BrickColor = BrickColor.new("Bright red")
			RetroStyle.applyToPart(brick)
			local x = target.X - width / 2 + BRICK.X / 2 + col * BRICK.X + offset
			local y = Arena.FloorY + BRICK.Y / 2 + row * BRICK.Y
			brick.CFrame = CFrame.new(x, y, target.Z)
			brick.Parent = model
		end
	end
	model.Parent = walls
	for _, brick in model:GetChildren() do
		if brick:IsA("BasePart") then
			brick:SetNetworkOwner(nil)
		end
	end
	Debris:AddItem(model, LIFETIME)
end

return BrickWall
