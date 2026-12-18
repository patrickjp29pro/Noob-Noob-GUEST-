--!strict
-- Draw a shape anywhere on screen to cast an ability where the shape's centre
-- lands on the arena.
--   Mouse: hold left button and draw.
--   Touch: draw with one finger.
--   Controller: hold R2 (right trigger) and steer the cursor with the left stick.
-- The shape is recognized here only for instant colour feedback; the server
-- recognizes it again and decides what happens.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Abilities = require(ReplicatedStorage.Shared.Abilities)
local Config = require(ReplicatedStorage.Shared.Config)
local Gestures = require(ReplicatedStorage.Shared.Gestures)
local MatchState = require(ReplicatedStorage.Shared.MatchState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local DrawController = {}

local MIN_POINT_SPACING = 4
local INK_COLOR = Color3.fromRGB(255, 255, 255)
local GOOD_COLOR = Color3.fromRGB(80, 255, 80)
local BAD_COLOR = Color3.fromRGB(255, 70, 70)

local gui: ScreenGui
local cursor: Frame
local castShape: RemoteEvent

local drawing = false
local activeTouch: InputObject? = nil
local points: { Vector2 } = {}
local segments: { Frame } = {}
local stick = Vector2.zero
local cursorPosition = Vector2.new(400, 300)
local usingGamepad = false

local function addSegment(a: Vector2, b: Vector2)
	local delta = b - a
	local segment = Instance.new("Frame")
	segment.AnchorPoint = Vector2.new(0.5, 0.5)
	segment.BorderSizePixel = 0
	segment.BackgroundColor3 = INK_COLOR
	segment.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	segment.Size = UDim2.fromOffset(delta.Magnitude + 2, 5)
	segment.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	segment.Parent = gui
	table.insert(segments, segment)
end

local function addPoint(p: Vector2)
	local last = points[#points]
	if last and (p - last).Magnitude < MIN_POINT_SPACING then
		return
	end
	if last then
		addSegment(last, p)
	end
	table.insert(points, p)
end

local function fadeStroke(color: Color3)
	local old = segments
	segments = {}
	for _, segment in old do
		segment.BackgroundColor3 = color
		local tween =
			TweenService:Create(segment, TweenInfo.new(0.45), { BackgroundTransparency = 1 })
		tween.Completed:Once(function()
			segment:Destroy()
		end)
		tween:Play()
	end
end

-- Keep at most MAX_STROKE_POINTS, evenly spread.
local function decimate(list: { Vector2 }): { Vector2 }
	local max = Config.MAX_STROKE_POINTS
	if #list <= max then
		return list
	end
	local out = table.create(max)
	for i = 1, max do
		out[i] = list[math.floor(1 + (i - 1) * (#list - 1) / (max - 1) + 0.5)]
	end
	return out
end

local function aimPoint(screen: Vector2): Vector3?
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local ray = camera:ScreenPointToRay(screen.X, screen.Y)
	local arena = workspace:FindFirstChild("Arena")
	if arena then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { arena }
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
		if hit then
			return hit.Position
		end
	end
	-- Fall back to the floor plane.
	local floorY = Config.ARENA_ORIGIN.Y + 0.5
	if math.abs(ray.Direction.Y) < 1e-4 then
		return nil
	end
	local t = (floorY - ray.Origin.Y) / ray.Direction.Y
	if t <= 0 then
		return nil
	end
	return ray.Origin + ray.Direction * t
end

local function beginStroke(at: Vector2)
	if not MatchState.isPlaying() then
		return
	end
	drawing = true
	table.clear(points)
	addPoint(at)
end

local function endStroke()
	if not drawing then
		return
	end
	drawing = false
	activeTouch = nil
	local stroke = points
	points = {}
	if #stroke < 2 then
		fadeStroke(BAD_COLOR)
		return
	end

	local result = Gestures.recognize(Gestures.fromXY(stroke))
	local known = result ~= nil and Abilities.byShape[result.shape] ~= nil
	fadeStroke(if known then GOOD_COLOR else BAD_COLOR)

	local sum = Vector2.zero
	for _, p in stroke do
		sum += p
	end
	local aim = aimPoint(sum / #stroke)
	if aim then
		castShape:FireServer(decimate(stroke), aim)
	end
end

local function onInputBegan(input: InputObject, processed: boolean)
	if processed then
		return
	end
	local kind = input.UserInputType
	if kind == Enum.UserInputType.MouseButton1 then
		usingGamepad = false
		beginStroke(Vector2.new(input.Position.X, input.Position.Y))
	elseif kind == Enum.UserInputType.Touch and activeTouch == nil then
		usingGamepad = false
		activeTouch = input
		beginStroke(Vector2.new(input.Position.X, input.Position.Y))
	elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
		usingGamepad = true
		beginStroke(cursorPosition)
	end
end

local function onInputChanged(input: InputObject)
	local kind = input.UserInputType
	if kind == Enum.UserInputType.MouseMovement then
		if drawing and not usingGamepad then
			addPoint(Vector2.new(input.Position.X, input.Position.Y))
		end
	elseif kind == Enum.UserInputType.Touch then
		if drawing and input == activeTouch then
			addPoint(Vector2.new(input.Position.X, input.Position.Y))
		end
	elseif input.KeyCode == Enum.KeyCode.Thumbstick1 then
		local v = Vector2.new(input.Position.X, -input.Position.Y)
		stick = if v.Magnitude > 0.15 then v else Vector2.zero
		if stick ~= Vector2.zero then
			usingGamepad = true
		end
	end
end

local function onInputEnded(input: InputObject)
	local kind = input.UserInputType
	local mouseUp = kind == Enum.UserInputType.MouseButton1 and not usingGamepad
	local touchUp = kind == Enum.UserInputType.Touch and input == activeTouch
	local triggerUp = input.KeyCode == Enum.KeyCode.ButtonR2 and usingGamepad
	if mouseUp or touchUp or triggerUp then
		endStroke()
	end
end

local function stepGamepadCursor(dt: number)
	cursor.Visible = usingGamepad and MatchState.isPlaying()
	if not usingGamepad then
		return
	end
	local size = gui.AbsoluteSize
	cursorPosition += stick * Config.GAMEPAD_CURSOR_SPEED * dt
	cursorPosition = Vector2.new(
		math.clamp(cursorPosition.X, 0, size.X),
		math.clamp(cursorPosition.Y, 0, size.Y)
	)
	cursor.Position = UDim2.fromOffset(cursorPosition.X, cursorPosition.Y)
	if drawing then
		addPoint(cursorPosition)
	end
end

function DrawController.init()
	castShape = Remotes.get("CastShape")

	gui = Instance.new("ScreenGui")
	gui.Name = "DrawLayer"
	gui.IgnoreGuiInset = false
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5

	cursor = Instance.new("Frame")
	cursor.Name = "GamepadCursor"
	cursor.AnchorPoint = Vector2.new(0.5, 0.5)
	cursor.Size = UDim2.fromOffset(14, 14)
	cursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	cursor.BorderColor3 = Color3.fromRGB(0, 0, 0)
	cursor.BorderSizePixel = 2
	cursor.Visible = false
	cursor.ZIndex = 10
	cursor.Parent = gui

	local player = Players.LocalPlayer
	gui.Parent = player:WaitForChild("PlayerGui")
end

function DrawController.start()
	local size = gui.AbsoluteSize
	cursorPosition = Vector2.new(size.X / 2, size.Y / 2)
	UserInputService.InputBegan:Connect(onInputBegan)
	UserInputService.InputChanged:Connect(onInputChanged)
	UserInputService.InputEnded:Connect(onInputEnded)
	RunService.RenderStepped:Connect(stepGamepadCursor)

	-- Drop a half-drawn stroke if the match ends mid-draw.
	MatchState.Holder:GetAttributeChangedSignal("MatchState"):Connect(function()
		if not MatchState.isPlaying() and drawing then
			drawing = false
			activeTouch = nil
			points = {}
			fadeStroke(BAD_COLOR)
		end
	end)
end

return DrawController
