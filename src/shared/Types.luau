--!strict
-- Shared type definitions. Types that cross the client/server boundary
-- (remote payloads, profile schema) live here so both sides agree.

export type PlayerProfile = {
	version: number,
	coins: number,
	wins: number,
	ownedHats: { string },
	equippedHat: string?,
}

-- What the server sends the client about its own profile.
export type ProfileSnapshot = {
	coins: number,
	wins: number,
	ownedHats: { string },
	equippedHat: string?,
	isPremium: boolean,
}

export type CrateResult = {
	ok: boolean,
	message: string,
	hat: string?,
	rarity: string?,
	duplicate: boolean?,
}

return nil
