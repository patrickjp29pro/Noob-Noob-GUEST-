--!strict
-- Match state lives in attributes on ReplicatedStorage so every client can read
-- it without extra remotes.
--   MatchState: "Waiting" | "Countdown" | "Playing" | "Results"
--   StatusText: string for the HUD banner
--   NoobsAlive / GuestsAlive: number
-- Per player: attribute "Ink" (number).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchState = {}

MatchState.Holder = ReplicatedStorage

function MatchState.get(): string
	return (ReplicatedStorage:GetAttribute("MatchState") :: string?) or "Waiting"
end

function MatchState.isPlaying(): boolean
	return MatchState.get() == "Playing"
end

return MatchState
