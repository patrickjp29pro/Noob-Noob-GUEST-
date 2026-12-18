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

	-- Arena (studs). Noob side is +Z, Guest side is -Z, split at Z = 0.
	ARENA_ORIGIN = Vector3.new(0, 0.5, 150), -- away from the hat display stand
	ARENA_WIDTH = 44, -- X
	ARENA_LENGTH = 60, -- Z, both halves together
	NO_BUILD_GAP = 4, -- distance from the middle line where walls may not go

	-- Match
	PEEPS_PER_TEAM = 6,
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
