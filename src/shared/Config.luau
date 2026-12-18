--!strict
-- Tunable gameplay values. NOTE: replicated to clients — nothing secret here,
-- and the server never trusts a client-reported value from this file.

return table.freeze({
	AUTOSAVE_INTERVAL = 60,
	COINS_PER_WIN = 25,
	PREMIUM_COIN_MULTIPLIER = 2,
})
