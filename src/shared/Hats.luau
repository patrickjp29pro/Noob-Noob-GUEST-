--!strict
-- The hat catalog: every Accessory in ReplicatedStorage.Hats. Cosmetic only, so
-- it is fine for clients to see it (they use it for previews).
--
-- Per-hat attributes (set them in Studio):
--   Rarity  : "Common" | "Rare" | "Epic" | "Legendary"  (default Common)
--   Premium : true for the Premium-only hat (never drops from crates)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

export type HatInfo = { name: string, rarity: string, premium: boolean }

local Hats = {}

Hats.RARITY_ORDER = table.freeze({ "Common", "Rare", "Epic", "Legendary" })
Hats.RARITY_COLORS = table.freeze({
	Common = Color3.fromRGB(200, 200, 200),
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(190, 90, 255),
	Legendary = Color3.fromRGB(255, 190, 0),
})

function Hats.folder(): Folder?
	local folder = ReplicatedStorage:FindFirstChild("Hats")
	return if folder and folder:IsA("Folder") then folder else nil
end

function Hats.find(name: string): Accessory?
	local folder = Hats.folder()
	if not folder then
		return nil
	end
	local hat = folder:FindFirstChild(name)
	return if hat and hat:IsA("Accessory") then hat else nil
end

local function infoFor(hat: Accessory): HatInfo
	local rarity = hat:GetAttribute("Rarity")
	if typeof(rarity) ~= "string" or Hats.RARITY_COLORS[rarity] == nil then
		rarity = "Common"
	end
	return {
		name = hat.Name,
		rarity = rarity :: string,
		premium = hat:GetAttribute("Premium") == true,
	}
end

function Hats.info(name: string): HatInfo?
	local hat = Hats.find(name)
	return if hat then infoFor(hat) else nil
end

function Hats.all(): { HatInfo }
	local out = {}
	local folder = Hats.folder()
	if folder then
		for _, child in folder:GetChildren() do
			if child:IsA("Accessory") then
				table.insert(out, infoFor(child))
			end
		end
	end
	table.sort(out, function(a, b)
		return a.name < b.name
	end)
	return out
end

function Hats.premiumHat(): string?
	for _, info in Hats.all() do
		if info.premium then
			return info.name
		end
	end
	return nil
end

-- Puts a copy of a hat on a classic-sized head (2x1x1 with a head mesh).
-- Works with modern accessories (matching Attachment) and old hats that only
-- have AttachmentPoint.
function Hats.wear(head: BasePart, template: Accessory): Accessory?
	local accessory = template:Clone()
	local handle = accessory:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then
		accessory:Destroy()
		return nil
	end
	handle.Anchored = false
	handle.CanCollide = false
	handle.Massless = true

	local placed = false
	for _, child in handle:GetChildren() do
		if child:IsA("Attachment") then
			local target = head:FindFirstChild(child.Name)
			if target and target:IsA("Attachment") then
				handle.CFrame = target.WorldCFrame * child.CFrame:Inverse()
				placed = true
				break
			end
		end
	end
	if not placed then
		local top = head.CFrame * CFrame.new(0, head.Size.Y / 2, 0)
		handle.CFrame = top * accessory.AttachmentPoint:Inverse()
	end

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = handle
	weld.Parent = handle
	accessory.Parent = head
	return accessory
end

return Hats
