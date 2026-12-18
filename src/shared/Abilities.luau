--!strict
-- Which shape casts which ability. Shared so the HUD legend, the client preview
-- and the server all agree. Swap meshes and tuning here.

export type Ability = {
	id: string,
	shape: string,
	displayName: string,
	hint: string,
	cost: number,
	targetsOwnSide: boolean, -- walls go on your side, attacks on the enemy's
}

local list: { Ability } = {
	{
		id = "BrickWall",
		shape = "Line",
		displayName = "Brick Wall",
		hint = "Draw a line",
		cost = 30,
		targetsOwnSide = true,
	},
	{
		id = "Bomb",
		shape = "Circle",
		displayName = "Classic Bomb",
		hint = "Draw a circle",
		cost = 25,
		targetsOwnSide = false,
	},
	{
		id = "Zombie",
		shape = "Triangle",
		displayName = "Retro Zombie",
		hint = "Draw a triangle",
		cost = 40,
		targetsOwnSide = false,
	},
	{
		id = "Rockets",
		shape = "Zigzag",
		displayName = "Rocket Volley",
		hint = "Draw a zigzag",
		cost = 45,
		targetsOwnSide = false,
	},
}

local byShape: { [string]: Ability } = {}
local byId: { [string]: Ability } = {}
for _, ability in list do
	byShape[ability.shape] = ability
	byId[ability.id] = ability
end

return table.freeze({
	list = list,
	byShape = byShape,
	byId = byId,

	-- Optional classic meshes. Leave nil to use plain bricks; paste asset ids
	-- (e.g. "rbxassetid://123") once the meshes are in the place.
	Meshes = {
		BombMeshId = nil :: string?,
		BombTextureId = nil :: string?,
		RocketMeshId = nil :: string?,
		RocketTextureId = nil :: string?,
	},
})
