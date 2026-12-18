--!strict
-- The 2006-2008 look in one place. Anything visual (parts, UI, text) should pull
-- its colours, fonts and surfaces from here so the whole game stays consistent.

local RetroStyle = {}

-- Classic BrickColors from the era.
RetroStyle.Colors = table.freeze({
	Baseplate = BrickColor.new("Dark stone grey"),
	NoobHead = BrickColor.new("Bright yellow"),
	NoobTorso = BrickColor.new("Bright blue"),
	NoobLegs = BrickColor.new("Br. yellowish green"),
	GuestHead = BrickColor.new("Institutional white"),
	GuestBlack = BrickColor.new("Black"),
	TeamNoob = BrickColor.new("Bright blue"),
	TeamGuest = BrickColor.new("Bright red"),
})

-- Old Roblox UI was Arial / Arial Bold on flat grey or translucent black panels.
RetroStyle.Font = Enum.Font.Arial
RetroStyle.FontBold = Enum.Font.ArialBold
RetroStyle.PanelColor = Color3.fromRGB(0, 0, 0)
RetroStyle.PanelTransparency = 0.5
RetroStyle.TextColor = Color3.fromRGB(255, 255, 255)
RetroStyle.TextStroke = Color3.fromRGB(0, 0, 0)

-- Studs on top, inlets on the bottom, plastic material: the classic brick.
function RetroStyle.applyToPart(part: BasePart)
	part.Material = Enum.Material.Plastic
	part.TopSurface = Enum.SurfaceType.Studs
	part.BottomSurface = Enum.SurfaceType.Inlet
end

-- Apply the classic look to every BasePart under a model or folder.
function RetroStyle.applyToTree(root: Instance)
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") and not descendant:IsA("Terrain") then
			RetroStyle.applyToPart(descendant)
		end
	end
end

-- Style a TextLabel / TextButton the old way.
function RetroStyle.styleText(label: TextLabel | TextButton, bold: boolean?)
	label.Font = if bold then RetroStyle.FontBold else RetroStyle.Font
	label.TextColor3 = RetroStyle.TextColor
	label.TextStrokeColor3 = RetroStyle.TextStroke
	label.TextStrokeTransparency = 0
end

return RetroStyle
