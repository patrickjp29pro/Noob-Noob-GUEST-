--!strict
-- Coins counter and the Hats window: open crates, pick a hat for your peeps.
-- Old-school look: grey buttons with black borders, Arial Bold.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Hats = require(ReplicatedStorage.Shared.Hats)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RetroStyle = require(ReplicatedStorage.Shared.RetroStyle)
local Types = require(ReplicatedStorage.Shared.Types)

local HatsUi = {}

local gui: ScreenGui
local coinsLabel: TextLabel
local windowFrame: Frame
local grid: ScrollingFrame
local resultLabel: TextLabel
local snapshot: Types.ProfileSnapshot? = nil

local BUTTON_GREY = Color3.fromRGB(200, 200, 200)

local function button(parent: Instance, text: string, size: UDim2, position: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = position
	b.BackgroundColor3 = BUTTON_GREY
	b.BorderColor3 = Color3.fromRGB(0, 0, 0)
	b.BorderSizePixel = 2
	b.AutoButtonColor = true
	b.Text = text
	b.TextSize = 18
	b.Font = RetroStyle.FontBold
	b.TextColor3 = Color3.fromRGB(0, 0, 0)
	b.Parent = parent
	return b
end

local function text(
	parent: Instance,
	value: string,
	size: UDim2,
	position: UDim2,
	textSize: number
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = position
	l.Text = value
	l.TextSize = textSize
	RetroStyle.styleText(l, true)
	l.Parent = parent
	return l
end

local function preview(parent: Instance, hatName: string)
	local viewport = Instance.new("ViewportFrame")
	viewport.Size = UDim2.new(1, -8, 1, -26)
	viewport.Position = UDim2.fromOffset(4, 4)
	viewport.BackgroundColor3 = Color3.fromRGB(230, 230, 230)
	viewport.BorderSizePixel = 0
	viewport.Parent = parent

	local template = Hats.find(hatName)
	local handle = template and template:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		return
	end
	local copy = handle:Clone()
	copy.Anchored = true
	copy.CFrame = CFrame.new()
	copy.Parent = viewport
	local camera = Instance.new("Camera")
	local distance = math.max(copy.Size.Magnitude, 1) * 1.3
	camera.CFrame =
		CFrame.lookAt(Vector3.new(distance * 0.6, distance * 0.4, -distance), Vector3.zero)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
end

local function cell(name: string?, label: string, color: Color3, equipped: boolean)
	local frame = Instance.new("TextButton")
	frame.Text = ""
	frame.AutoButtonColor = true
	frame.BackgroundColor3 = if equipped then Color3.fromRGB(255, 255, 140) else BUTTON_GREY
	frame.BorderColor3 = Color3.fromRGB(0, 0, 0)
	frame.BorderSizePixel = 2
	frame.Parent = grid
	if name then
		preview(frame, name)
	end
	local caption = text(frame, label, UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 1, -21), 13)
	caption.TextColor3 = color
	caption.TextScaled = true
	frame.Activated:Connect(function()
		Remotes.get("EquipHat"):FireServer(name)
	end)
end

local function rebuildGrid()
	for _, child in grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local snap = snapshot
	if not snap then
		return
	end
	cell(nil, "No hat", Color3.fromRGB(255, 255, 255), snap.equippedHat == nil)
	for _, info in Hats.all() do
		local usable = if info.premium
			then snap.isPremium
			else table.find(snap.ownedHats, info.name) ~= nil
		if usable then
			local label = if info.premium then info.name .. " (Premium)" else info.name
			cell(info.name, label, Hats.RARITY_COLORS[info.rarity], snap.equippedHat == info.name)
		end
	end
end

local function showResult(message: string, color: Color3)
	resultLabel.Text = message
	resultLabel.TextColor3 = color
	resultLabel.TextTransparency = 0
	resultLabel.TextStrokeTransparency = 0
	TweenService:Create(
		resultLabel,
		TweenInfo.new(3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	):Play()
end

function HatsUi.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "HatsUi"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6

	-- Coins + Hats button, top left under the Roblox menu.
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromOffset(230, 36)
	bar.Position = UDim2.fromOffset(12, 8)
	bar.BackgroundColor3 = RetroStyle.PanelColor
	bar.BackgroundTransparency = RetroStyle.PanelTransparency
	bar.BorderSizePixel = 0
	bar.Active = true
	bar.Parent = gui
	coinsLabel = text(bar, "Coins: 0", UDim2.new(0.55, 0, 1, 0), UDim2.fromScale(0, 0), 18)
	local open = button(bar, "Hats", UDim2.new(0.4, 0, 1, -8), UDim2.new(0.58, 0, 0, 4))

	-- The window.
	windowFrame = Instance.new("Frame")
	windowFrame.Name = "HatsWindow"
	windowFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	windowFrame.Position = UDim2.fromScale(0.5, 0.5)
	windowFrame.Size = UDim2.fromOffset(520, 400)
	windowFrame.BackgroundColor3 = Color3.fromRGB(160, 160, 160)
	windowFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
	windowFrame.BorderSizePixel = 3
	windowFrame.Visible = false
	windowFrame.Active = true -- clicks on the window don't start a drawing
	windowFrame.Parent = gui

	local titleBar = Instance.new("Frame")
	titleBar.Size = UDim2.new(1, 0, 0, 32)
	titleBar.BackgroundColor3 = Color3.fromRGB(0, 0, 128)
	titleBar.BorderSizePixel = 0
	titleBar.Parent = windowFrame
	local title = text(titleBar, "My Hats", UDim2.new(1, -40, 1, 0), UDim2.fromOffset(10, 0), 20)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local close = button(titleBar, "X", UDim2.fromOffset(26, 24), UDim2.new(1, -30, 0, 4))

	local crate = button(
		windowFrame,
		`Open Crate ({Config.CRATE_COST} coins)`,
		UDim2.fromOffset(240, 36),
		UDim2.fromOffset(10, 42)
	)
	resultLabel = text(windowFrame, "", UDim2.new(1, -270, 0, 36), UDim2.fromOffset(260, 42), 16)
	resultLabel.TextWrapped = true

	grid = Instance.new("ScrollingFrame")
	grid.Position = UDim2.fromOffset(10, 88)
	grid.Size = UDim2.new(1, -20, 1, -98)
	grid.BackgroundColor3 = Color3.fromRGB(120, 120, 120)
	grid.BorderColor3 = Color3.fromRGB(0, 0, 0)
	grid.ScrollBarThickness = 10
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.CanvasSize = UDim2.new()
	grid.Parent = windowFrame
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(110, 120)
	layout.CellPadding = UDim2.fromOffset(8, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingTop = UDim.new(0, 6)
	padding.Parent = grid

	open.Activated:Connect(function()
		windowFrame.Visible = not windowFrame.Visible
	end)
	close.Activated:Connect(function()
		windowFrame.Visible = false
	end)
	crate.Activated:Connect(function()
		Remotes.get("OpenCrate"):FireServer()
	end)

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function HatsUi.start()
	Remotes.get("ProfileSync").OnClientEvent:Connect(function(snap: Types.ProfileSnapshot)
		snapshot = snap
		coinsLabel.Text = `Coins: {snap.coins}`
		rebuildGrid()
	end)
	Remotes.get("CrateResult").OnClientEvent:Connect(function(result: Types.CrateResult)
		local color = if result.ok and result.rarity
			then Hats.RARITY_COLORS[result.rarity] or Color3.new(1, 1, 1)
			else Color3.fromRGB(255, 120, 120)
		showResult(result.message, color)
	end)
end

return HatsUi
