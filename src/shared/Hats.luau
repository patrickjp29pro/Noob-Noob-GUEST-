--!strict
-- The hat catalog: everything in ReplicatedStorage.Hats (a Folder or Model).
-- A hat can be an Accessory, or just a bare part with a mesh (like hats taken
-- off an old display stand); parts without a mesh are ignored. Cosmetic only,
-- so it is fine for clients to see it (they use it for previews).
--
-- Per-hat attributes (set them in Studio, all optional):
--   Rarity    : "Common" | "Rare" | "Epic" | "Legendary"  (default Common)
--   Premium   : true for the Premium-only hat (never drops from crates)
--   HatOffset : Vector3 nudge for a bare-part hat that sits too high/low

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)

export type HatInfo = { name: string, rarity: string, premium: boolean }

local Hats = {}

Hats.RARITY_ORDER = table.freeze({ "Common", "Rare", "Epic", "Legendary" })
Hats.RARITY_COLORS = table.freeze({
	Common = Color3.fromRGB(200, 200, 200),
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(190, 90, 255),
	Legendary = Color3.fromRGB(255, 190, 0),
})

export type HatTemplate = Accessory | BasePart

function Hats.folder(): Instance?
	local folder = ReplicatedStorage:FindFirstChild("Hats")
	return if folder and (folder:IsA("Folder") or folder:IsA("Model")) then folder else nil
end

local function hasMesh(part: BasePart): boolean
	return part:IsA("MeshPart") or part:FindFirstChildWhichIsA("DataModelMesh") ~= nil
end

local function isHat(child: Instance): boolean
	if table.find(Config.NOT_HATS, child.Name) then
		return false
	end
	if child:IsA("Accessory") then
		return child:FindFirstChild("Handle") ~= nil
	end
	return child:IsA("BasePart") and hasMesh(child)
end

function Hats.find(name: string): HatTemplate?
	local folder = Hats.folder()
	if not folder then
		return nil
	end
	local hat = folder:FindFirstChild(name)
	if hat and isHat(hat) then
		return hat :: any
	end
	return nil
end

-- The visible part of a hat: the Accessory's Handle, or the bare part itself.
function Hats.handleOf(template: HatTemplate): BasePart?
	if template:IsA("Accessory") then
		local handle = template:FindFirstChild("Handle")
		return if handle and handle:IsA("BasePart") then handle else nil
	end
	return template
end

local function infoFor(hat: Instance): HatInfo
	local rarity = hat:GetAttribute("Rarity")
	if typeof(rarity) ~= "string" or Hats.RARITY_COLORS[rarity] == nil then
		rarity = Config.HAT_RARITIES[hat.Name] or "Common"
	end
	return {
		name = hat.Name,
		rarity = rarity :: string,
		premium = hat:GetAttribute("Premium") == true or hat.Name == Config.PREMIUM_HAT,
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
			if isHat(child) then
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
-- Accessories use their matching Attachment, or the old AttachmentPoint.
-- Bare-part hats sit on top of the head, nudged by their HatOffset attribute.
function Hats.wear(head: BasePart, template: HatTemplate): Instance?
	local copy = template:Clone()
	local handle: BasePart
	local placed = false

	if copy:IsA("Accessory") then
		local found = copy:FindFirstChild("Handle")
		if not found or not found:IsA("BasePart") then
			copy:Destroy()
			return nil
		end
		handle = found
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
			handle.CFrame = top * copy.AttachmentPoint:Inverse()
		end
	else
		handle = copy :: BasePart
		local offset = template:GetAttribute("HatOffset")
		local nudge = if typeof(offset) == "Vector3" then offset else Vector3.zero
		local lift = head.Size.Y / 2 + handle.Size.Y / 2 - 0.2
		handle.CFrame = head.CFrame * CFrame.new(Vector3.new(0, lift, 0) + nudge)
	end

	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("JointInstance") or descendant:IsA("WeldConstraint") then
			descendant:Destroy()
		end
	end
	handle.Anchored = false
	handle.CanCollide = false
	handle.CanTouch = false
	handle.Massless = true

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = handle
	weld.Parent = handle
	copy.Parent = head
	return copy
end

return Hats
