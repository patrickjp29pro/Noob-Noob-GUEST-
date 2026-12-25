--!strict
-- Tunable gameplay values. NOTE: replicated to clients — nothing secret here,
-- and the server never trusts a client-reported value from this file.

return table.freeze({
	AUTOSAVE_INTERVAL = 60,
	COINS_PER_WIN = 25,
	COINS_PER_LOSS = 5, -- a little something for trying
	PREMIUM_COIN_MULTIPLIER = 2,

	-- Crates and hats. Hats are Accessories in ReplicatedStorage.Hats.
	-- Set a "Rarity" attribute on each (Common, Rare, Epic, Legendary).
	-- The Premium hat is the one with attribute Premium = true.
	CRATE_COST = 100,
	CRATE_COOLDOWN = 1,
	DUPLICATE_REFUND = 0.5, -- share of the crate cost given back on a duplicate
	RARITY_WEIGHTS = table.freeze({ Common = 60, Rare = 28, Epic = 10, Legendary = 2 }),
	PREMIUM_HAT = "Robux Hat",
	-- Rarity by hat name (a Rarity attribute on the hat wins over this).
	-- Hats not listed are Common.
	HAT_RARITIES = table.freeze({
		["Sombrero"] = "Legendary",
		["Straw Hat"] = "Legendary",
		["Storm Hat"] = "Legendary",

		["100K Day Sign"] = "Epic",
		["Shadow Mask"] = "Epic",
		["Purple Teapot"] = "Epic",
		["Purple Banded Tophat"] = "Epic",
		["Lightbulb"] = "Epic",

		["White Tophat"] = "Rare",
		["Cheese Hat"] = "Rare",
		["Pilgrim Hat"] = "Rare",
		["PirateHat"] = "Rare",
		["Red Stetson"] = "Rare",
		["Cat Hat"] = "Rare",
		["Arrow Head"] = "Rare",
		["Traffic Cone"] = "Rare",
		["Teapot"] = "Rare",
	}),
	-- Parts in the Hats folder that are not hats (bits of the display stand).
	NOT_HATS = table.freeze({ "MeshPart", "Handle", "Smooth Block Model", "Part" }),

	-- Arena (studs). The game is played side-on, like a 2D game: everything
	-- lives on a thin slice along X. Noobs on the left, Guests on the right.
	ARENA_ORIGIN = Vector3.new(0, 0.5, 150), -- away from the hat display stand
	ARENA_LENGTH = 58, -- X, both halves together
	ARENA_DEPTH = 6, -- Z, how thick the 2D slice is
	SKY_HEIGHT = 30, -- how high things can fly or be drawn
	NO_BUILD_GAP = 3, -- distance from the middle line where walls may not go
	MAX_WALL_LENGTH = 22,
	BARRIER_HEIGHT = 5, -- the wall in the middle between the teams

	-- Fixed 2D camera: far away with a narrow lens, so it looks flat.
	CAMERA_DISTANCE = 420,
	CAMERA_FOV = 5.8,
	CAMERA_HEIGHT = 9, -- the height the camera looks at, above the floor
	CAMERA_PITCH = 12, -- degrees the camera looks down, to see the stage top
	TRY_ORTHOGRAPHIC = true, -- use the real orthographic camera if Roblox allows it

	-- Match
	PEEPS_PER_TEAM = 6,
	PEEP_WANDER = 5, -- how far peeps roam from their spot
	PEEP_MAX_STEP = 2.5, -- longest single hop
	EXTRA_PEEPS_PER_PLAYER = 2,
	MIN_PLAYERS = 1,
	COUNTDOWN_SECONDS = 3,
	MATCH_SECONDS = 180,
	RESULTS_SECONDS = 6,

	-- Ink: every shape costs ink, which refills over time.
	INK_MAX = 100,
	INK_REGEN_PER_SECOND = 14,
	CAST_COOLDOWN = 0.6,

	-- Drawing
	MAX_STROKE_POINTS = 256,
	GAMEPAD_CURSOR_SPEED = 900, -- pixels per second at full stick

	-- Guest AI
	GUEST_THINK_MIN = 3.5,
	GUEST_THINK_MAX = 5.5,
	GUEST_AIM_ERROR = 8,
	GUEST_FIRST_MOVE_DELAY = 5, -- seconds of calm at the start
})
