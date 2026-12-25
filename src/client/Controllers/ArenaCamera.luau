--!strict
-- Fixed side-on camera for the 2D look, tipped down a little so you see the
-- top of the stage (a 2.5D feel). Uses Roblox's real orthographic projection
-- when the engine allows it (Studio beta at the time of writing); otherwise it
-- fakes it with a far-away camera and a very narrow lens, which looks almost
-- the same. Players have no avatar in a match: you play as the hand that draws.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local ArenaCamera = {}

local origin = Config.ARENA_ORIGIN
local LOOK_AT = origin + Vector3.new(0, Config.CAMERA_HEIGHT, 0)
local PITCH = math.rad(Config.CAMERA_PITCH)
local OFFSET = Vector3.new(0, math.sin(PITCH), math.cos(PITCH)) * Config.CAMERA_DISTANCE
local VIEW = CFrame.lookAt(LOOK_AT + OFFSET, LOOK_AT)

-- Visible height in studs that matches the narrow-lens view.
local VIEW_HEIGHT = 2 * Config.CAMERA_DISTANCE * math.tan(math.rad(Config.CAMERA_FOV) / 2)

local function tryOrthographic(camera: Camera): boolean
	if not Config.TRY_ORTHOGRAPHIC then
		return false
	end
	local ok = pcall(function()
		local cam = camera :: any
		cam.ProjectionType = (Enum :: any).ProjectionType.Orthographic
		cam.OrthographicSize = VIEW_HEIGHT
	end)
	return ok
end

function ArenaCamera.start()
	local orthographic: boolean? = nil
	RunService:BindToRenderStep("ArenaCamera", Enum.RenderPriority.Camera.Value + 1, function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		if orthographic == nil then
			orthographic = tryOrthographic(camera)
		end
		camera.CameraType = Enum.CameraType.Scriptable
		-- Always set the narrow lens too: where the orthographic property exists
		-- but the beta is off, setting it succeeds yet renders in perspective.
		camera.FieldOfView = Config.CAMERA_FOV
		camera.CFrame = VIEW
	end)
end

return ArenaCamera
