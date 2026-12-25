--!strict
-- The main menu. You start here and join the match by pressing Play. The
-- arena keeps running behind it, so the menu doubles as a live attract screen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RetroStyle = require(ReplicatedStorage.Shared.RetroStyle)

local MenuUi = {}

local gui: ScreenGui
local menu: Frame
local backButton: TextButton
local title: TextLabel

local function retroButton(parent: Instance, text: string, size: UDim2, position: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = size
	b.Position = position
	b.BackgroundColor3 = Color3.fromRGB(200, 200, 200)
	b.BorderColor3 = Color3.fromRGB(0, 0, 0)
	b.BorderSizePixel = 3
	b.Text = text
	b.Font = RetroStyle.FontBold
	b.TextSize = 32
	b.TextColor3 = Color3.fromRGB(0, 0, 0)
	b.Parent = parent
	return b
end

local function refresh()
	local ready = Players.LocalPlayer:GetAttribute("Ready") == true
	menu.Visible = not ready
	backButton.Visible = ready
end

function MenuUi.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "MainMenu"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5

	menu = Instance.new("Frame")
	menu.Name = "Menu"
	menu.Size = UDim2.fromScale(1, 1)
	menu.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	menu.BackgroundTransparency = 0.45
	menu.BorderSizePixel = 0
	menu.Active = true -- no drawing through the menu
	menu.Parent = gui

	title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.3)
	title.Size = UDim2.new(0.9, 0, 0, 80)
	title.BackgroundTransparency = 1
	title.Text = "Noob, Noob, GUEST !"
	title.TextSize = 64
	RetroStyle.styleText(title, true)
	title.TextColor3 = Color3.fromRGB(255, 255, 0)
	title.Parent = menu

	local subtitle = Instance.new("TextLabel")
	subtitle.AnchorPoint = Vector2.new(0.5, 0.5)
	subtitle.Position = UDim2.fromScale(0.5, 0.3)
	subtitle.Size = UDim2.new(0.9, 0, 0, 30)
	subtitle.BackgroundTransparency = 1
	subtitle.Text = "Draw shapes. Launch chaos. Save your noobs."
	subtitle.TextSize = 22
	RetroStyle.styleText(subtitle, false)
	subtitle.Parent = menu
	subtitle.Position = UDim2.new(0.5, 0, 0.3, 60)

	local play = retroButton(menu, "PLAY", UDim2.fromOffset(260, 70), UDim2.fromScale(0.5, 0.55))
	play.Activated:Connect(function()
		Remotes.get("SetReady"):FireServer(true)
	end)

	local hint = Instance.new("TextLabel")
	hint.AnchorPoint = Vector2.new(0.5, 0.5)
	hint.Position = UDim2.new(0.5, 0, 0.55, 70)
	hint.Size = UDim2.new(0.9, 0, 0, 24)
	hint.BackgroundTransparency = 1
	hint.Text = "Open crates and pick a hat with the Hats button, top left"
	hint.TextSize = 16
	RetroStyle.styleText(hint, false)
	hint.Parent = menu

	-- In-game button to go back to the menu.
	backButton = Instance.new("TextButton")
	backButton.Size = UDim2.fromOffset(90, 28)
	backButton.Position = UDim2.fromOffset(12, 108) -- under the Coins/Hats bar
	backButton.BackgroundColor3 = Color3.fromRGB(200, 200, 200)
	backButton.BorderColor3 = Color3.fromRGB(0, 0, 0)
	backButton.BorderSizePixel = 2
	backButton.Text = "Menu"
	backButton.Font = RetroStyle.FontBold
	backButton.TextSize = 16
	backButton.TextColor3 = Color3.fromRGB(0, 0, 0)
	backButton.Parent = gui
	backButton.Activated:Connect(function()
		Remotes.get("SetReady"):FireServer(false)
	end)

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function MenuUi.start()
	Players.LocalPlayer:GetAttributeChangedSignal("Ready"):Connect(refresh)
	refresh()

	-- A little bounce on the title, like an old splash screen.
	local bounce = TweenService:Create(
		title,
		TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = UDim2.new(0.5, 0, 0.3, -8) }
	)
	bounce:Play()
end

return MenuUi
