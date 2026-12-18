--!strict
-- Old-school HUD: translucent black panels, Arial Bold, white text with black
-- outline. Shows the match banner, peep counts, ink and the shape legend.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Abilities = require(ReplicatedStorage.Shared.Abilities)
local Config = require(ReplicatedStorage.Shared.Config)
local MatchState = require(ReplicatedStorage.Shared.MatchState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RetroStyle = require(ReplicatedStorage.Shared.RetroStyle)

local MatchHud = {}

local gui: ScreenGui
local banner: TextLabel
local counts: TextLabel
local inkFill: Frame
local inkText: TextLabel
local popup: TextLabel

local function panel(name: string, size: UDim2, position: UDim2, anchor: Vector2): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.Position = position
	frame.AnchorPoint = anchor
	frame.BackgroundColor3 = RetroStyle.PanelColor
	frame.BackgroundTransparency = RetroStyle.PanelTransparency
	frame.BorderSizePixel = 0
	frame.Parent = gui
	return frame
end

local function label(
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2,
	textSize: number
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = position
	l.Text = text
	l.TextSize = textSize
	RetroStyle.styleText(l, true)
	l.Parent = parent
	return l
end

local function refresh()
	local holder = MatchState.Holder
	banner.Text = (holder:GetAttribute("StatusText") :: string?) or ""
	local noobs = (holder:GetAttribute("NoobsAlive") :: number?) or 0
	local guests = (holder:GetAttribute("GuestsAlive") :: number?) or 0
	counts.Text = string.format("Noobs: %d     Guests: %d", noobs, guests)
end

local function refreshInk()
	local ink = (Players.LocalPlayer:GetAttribute("Ink") :: number?) or 0
	inkFill.Size = UDim2.fromScale(math.clamp(ink / Config.INK_MAX, 0, 1), 1)
	inkText.Text = string.format("Ink: %d", ink)
end

local function showPopup(text: string, good: boolean)
	popup.Text = text
	popup.TextColor3 = if good then Color3.fromRGB(120, 255, 120) else Color3.fromRGB(255, 120, 120)
	popup.TextTransparency = 0
	popup.TextStrokeTransparency = 0
	local tween = TweenService:Create(
		popup,
		TweenInfo.new(1.2, Enum.EasingStyle.Linear),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	)
	tween:Play()
end

function MatchHud.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "MatchHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4

	local top =
		panel("Banner", UDim2.fromOffset(420, 56), UDim2.new(0.5, 0, 0, 8), Vector2.new(0.5, 0))
	banner = label(top, "", UDim2.new(1, 0, 0.6, 0), UDim2.fromScale(0, 0), 24)
	counts = label(top, "", UDim2.new(1, 0, 0.4, 0), UDim2.fromScale(0, 0.6), 16)

	local ink = panel("Ink", UDim2.fromOffset(220, 28), UDim2.new(0, 12, 1, -12), Vector2.new(0, 1))
	inkFill = Instance.new("Frame")
	inkFill.BorderSizePixel = 0
	inkFill.BackgroundColor3 = Color3.fromRGB(0, 120, 255)
	inkFill.Size = UDim2.fromScale(1, 1)
	inkFill.Parent = ink
	inkText = label(ink, "", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), 16)
	inkText.ZIndex = 2

	local legend = panel(
		"Legend",
		UDim2.fromOffset(240, 22 * #Abilities.list + 10),
		UDim2.new(1, -12, 1, -12),
		Vector2.new(1, 1)
	)
	for i, ability in Abilities.list do
		local row = label(
			legend,
			string.format("%s  =  %s (%d)", ability.hint, ability.displayName, ability.cost),
			UDim2.new(1, -12, 0, 22),
			UDim2.fromOffset(8, 5 + (i - 1) * 22),
			14
		)
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Font = RetroStyle.Font
	end

	popup = Instance.new("TextLabel")
	popup.BackgroundTransparency = 1
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.Position = UDim2.fromScale(0.5, 0.3)
	popup.Size = UDim2.fromOffset(500, 50)
	popup.TextSize = 32
	popup.Text = ""
	RetroStyle.styleText(popup, true)
	popup.TextTransparency = 1
	popup.Parent = gui

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function MatchHud.start()
	local holder = MatchState.Holder
	for _, name in { "StatusText", "NoobsAlive", "GuestsAlive", "MatchState" } do
		holder:GetAttributeChangedSignal(name):Connect(refresh)
	end
	Players.LocalPlayer:GetAttributeChangedSignal("Ink"):Connect(refreshInk)
	refresh()
	refreshInk()

	Remotes.get("CastResult").OnClientEvent:Connect(function(result: any)
		if typeof(result) == "table" and typeof(result.message) == "string" then
			showPopup(result.message, result.ok == true)
		end
	end)
end

return MatchHud
