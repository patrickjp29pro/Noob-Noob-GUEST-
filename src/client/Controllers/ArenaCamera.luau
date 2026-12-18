--!strict
-- Fixed side-on camera that makes the 3D arena read like a 2D game: it sits
-- far away with a very narrow lens, so depth almost disappears. Players have
-- no avatar in a match: you play as the hand that draws.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local ArenaCamera = {}

local origin = Config.ARENA_ORIGIN
local LOOK_AT = origin + Vector3.new(0, Config.CAMERA_HEIGHT, 0)
local VIEW = CFrame.lookAt(LOOK_AT + Vector3.new(0, 0, Config.CAMERA_DISTANCE), LOOK_AT)

function ArenaCamera.start()
	RunService:BindToRenderStep("ArenaCamera", Enum.RenderPriority.Camera.Value + 1, function()
		local camera = workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Scriptable
			camera.FieldOfView = Config.CAMERA_FOV
			camera.CFrame = VIEW
		end
	end)
end

return ArenaCamera
