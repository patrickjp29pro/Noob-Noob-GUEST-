--!strict
-- Fixed camera behind the noob side, looking across at the guests. Players have
-- no avatar in a match: you play as the hand that draws.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local ArenaCamera = {}

local origin = Config.ARENA_ORIGIN
local EYE = origin + Vector3.new(0, 40, Config.ARENA_LENGTH / 2 + 20)
local LOOK_AT = origin + Vector3.new(0, 0, -4)
local VIEW = CFrame.lookAt(EYE, LOOK_AT)

function ArenaCamera.start()
	RunService:BindToRenderStep("ArenaCamera", Enum.RenderPriority.Camera.Value + 1, function()
		local camera = workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Scriptable
			camera.FieldOfView = 60
			camera.CFrame = VIEW
		end
	end)
end

return ArenaCamera
