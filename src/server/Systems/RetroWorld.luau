--!strict
-- Gives the map the classic look on server start: studded plastic parts tagged
-- "Retro" (or everything in workspace.Map if it exists), and no modern post-FX.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RetroStyle = require(ReplicatedStorage.Shared.RetroStyle)

local RetroWorld = {}

local function stripModernEffects()
	for _, child in Lighting:GetChildren() do
		if
			child:IsA("Atmosphere")
			or child:IsA("BloomEffect")
			or child:IsA("SunRaysEffect")
			or child:IsA("DepthOfFieldEffect")
		then
			child:Destroy()
		end
	end
end

function RetroWorld.init()
	stripModernEffects()
end

function RetroWorld.start()
	local map = workspace:FindFirstChild("Map")
	if map then
		RetroStyle.applyToTree(map)
	end

	for _, instance in CollectionService:GetTagged("Retro") do
		if instance:IsA("BasePart") then
			RetroStyle.applyToPart(instance)
		else
			RetroStyle.applyToTree(instance)
		end
	end
	CollectionService:GetInstanceAddedSignal("Retro"):Connect(function(instance: Instance)
		if instance:IsA("BasePart") then
			RetroStyle.applyToPart(instance)
		else
			RetroStyle.applyToTree(instance)
		end
	end)
end

return RetroWorld
