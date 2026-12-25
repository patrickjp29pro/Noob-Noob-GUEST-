--!strict
-- How a peep moves, as plain math both sides agree on. The server decides each
-- hop (from, to, start time, length, height) and stores it as attributes on the
-- peep. The server uses these functions to know where a peep is for hits; the
-- client uses them to draw a smooth, squashy hop every frame. No physics.

local PeepMotion = {}

PeepMotion.REST_HEIGHT = 0.65 -- head centre above the floor when standing

export type Hop = {
	from: number, -- x
	to: number, -- x
	start: number, -- server time
	duration: number,
	height: number,
}

function PeepMotion.readHop(part: Instance): Hop
	return {
		from = (part:GetAttribute("HopFrom") :: number?) or 0,
		to = (part:GetAttribute("HopTo") :: number?) or 0,
		start = (part:GetAttribute("HopStart") :: number?) or 0,
		duration = (part:GetAttribute("HopDuration") :: number?) or 0.5,
		height = (part:GetAttribute("HopHeight") :: number?) or 0,
	}
end

function PeepMotion.writeHop(part: Instance, hop: Hop)
	part:SetAttribute("HopFrom", hop.from)
	part:SetAttribute("HopTo", hop.to)
	part:SetAttribute("HopStart", hop.start)
	part:SetAttribute("HopDuration", hop.duration)
	part:SetAttribute("HopHeight", hop.height)
end

-- 0..1 progress through the hop (0 before it starts, 1 after it lands).
function PeepMotion.progress(hop: Hop, now: number): number
	if hop.duration <= 0 then
		return 1
	end
	return math.clamp((now - hop.start) / hop.duration, 0, 1)
end

-- Where the head centre is: x along the arena and height above the floor.
function PeepMotion.offset(hop: Hop, now: number): (number, number)
	local u = PeepMotion.progress(hop, now)
	-- Ease the sideways motion a little so take-off and landing feel weighty.
	local eased = u * u * (3 - 2 * u)
	local x = hop.from + (hop.to - hop.from) * eased
	local y = PeepMotion.REST_HEIGHT + hop.height * 4 * u * (1 - u)
	return x, y
end

-- Squash and stretch: (width scale, height scale) for the head mesh.
function PeepMotion.squash(hop: Hop, now: number): (number, number)
	local t = now - hop.start
	local landedFor = t - hop.duration
	if t < 0 then
		-- Crouch just before jumping.
		local k = math.clamp(1 + t / 0.12, 0, 1)
		return 1 + 0.18 * k, 1 - 0.2 * k
	elseif landedFor < 0 then
		-- In the air: stretched at take-off, round at the top.
		local u = t / hop.duration
		local stretch = 0.15 * (1 - math.abs(2 * u - 1))
		return 1 - stretch * 0.5, 1 + stretch
	elseif landedFor < 0.14 then
		-- Landing squish, springing back.
		local k = 1 - landedFor / 0.14
		return 1 + 0.22 * k, 1 - 0.25 * k
	end
	return 1, 1
end

return PeepMotion
