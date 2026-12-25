--!strict
-- Shape recognizer for drawn strokes. Pure Luau (no Roblox APIs) so it runs the
-- same on client (instant feedback) and server (the authoritative answer), and
-- can be unit tested anywhere.
--
-- Based on the "$1 Unistroke Recognizer" (Wobbrock, Wilson & Li, 2007), plus two
-- cheap features that make it far more forgiving for kids and touchscreens:
--   * straightness: a stroke whose ends are nearly as far apart as its length
--     is a Line, whatever its angle;
--   * closedness: a stroke that ends near where it started can only match closed
--     shapes (circle, triangle), and an open one only open shapes (zigzag).

export type Point = { x: number, y: number }
export type Result = { shape: string, score: number }

local Gestures = {}

local NUM_POINTS = 48
local SQUARE_SIZE = 250
local HALF_DIAGONAL = 0.5 * math.sqrt(SQUARE_SIZE * SQUARE_SIZE * 2)
local ANGLE_RANGE = math.rad(45)
local ANGLE_PRECISION = math.rad(2)
local PHI = 0.5 * (-1 + math.sqrt(5))

Gestures.MIN_STROKE_LENGTH = 40 -- pixels; shorter strokes are taps or accidents
Gestures.MIN_SCORE = 0.72
Gestures.LINE_STRAIGHTNESS = 0.8
Gestures.CLOSED_GAP = 0.22 -- end gap / path length below this counts as closed

local function distance(a: Point, b: Point): number
	local dx, dy = b.x - a.x, b.y - a.y
	return math.sqrt(dx * dx + dy * dy)
end

local function pathLength(points: { Point }): number
	local total = 0
	for i = 2, #points do
		total += distance(points[i - 1], points[i])
	end
	return total
end

local function resample(input: { Point }, n: number): { Point }
	local points = table.clone(input)
	local interval = pathLength(points) / (n - 1)
	local accumulated = 0
	local out: { Point } = { { x = points[1].x, y = points[1].y } }
	local i = 2
	while i <= #points do
		local prev, cur = points[i - 1], points[i]
		local d = distance(prev, cur)
		if d > 0 and accumulated + d >= interval then
			local t = (interval - accumulated) / d
			local q = { x = prev.x + t * (cur.x - prev.x), y = prev.y + t * (cur.y - prev.y) }
			table.insert(out, q)
			table.insert(points, i, q)
			accumulated = 0
		else
			accumulated += d
		end
		i += 1
	end
	while #out < n do
		local last = points[#points]
		table.insert(out, { x = last.x, y = last.y })
	end
	while #out > n do
		table.remove(out)
	end
	return out
end

local function centroid(points: { Point }): Point
	local sx, sy = 0, 0
	for _, p in points do
		sx += p.x
		sy += p.y
	end
	return { x = sx / #points, y = sy / #points }
end

local function rotateBy(points: { Point }, radians: number): { Point }
	local c = centroid(points)
	local cos, sin = math.cos(radians), math.sin(radians)
	local out = table.create(#points)
	for i, p in points do
		local dx, dy = p.x - c.x, p.y - c.y
		out[i] = { x = dx * cos - dy * sin + c.x, y = dx * sin + dy * cos + c.y }
	end
	return out
end

local function scaleAndCenter(points: { Point }): { Point }
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	for _, p in points do
		minX, minY = math.min(minX, p.x), math.min(minY, p.y)
		maxX, maxY = math.max(maxX, p.x), math.max(maxY, p.y)
	end
	local w, h = math.max(maxX - minX, 1e-6), math.max(maxY - minY, 1e-6)
	local scaled = table.create(#points)
	for i, p in points do
		scaled[i] = { x = p.x * (SQUARE_SIZE / w), y = p.y * (SQUARE_SIZE / h) }
	end
	local c = centroid(scaled)
	for _, p in scaled do
		p.x -= c.x
		p.y -= c.y
	end
	return scaled
end

local function normalize(points: { Point }): { Point }
	local sampled = resample(points, NUM_POINTS)
	local c = centroid(sampled)
	local angle = math.atan2(c.y - sampled[1].y, c.x - sampled[1].x)
	return scaleAndCenter(rotateBy(sampled, -angle))
end

local function pathDistance(a: { Point }, b: { Point }): number
	local total = 0
	for i = 1, #a do
		total += distance(a[i], b[i])
	end
	return total / #a
end

local function distanceAtAngle(points: { Point }, template: { Point }, radians: number): number
	return pathDistance(rotateBy(points, radians), template)
end

local function distanceAtBestAngle(points: { Point }, template: { Point }): number
	local a, b = -ANGLE_RANGE, ANGLE_RANGE
	local x1 = PHI * a + (1 - PHI) * b
	local f1 = distanceAtAngle(points, template, x1)
	local x2 = (1 - PHI) * a + PHI * b
	local f2 = distanceAtAngle(points, template, x2)
	while math.abs(b - a) > ANGLE_PRECISION do
		if f1 < f2 then
			b, x2, f2 = x2, x1, f1
			x1 = PHI * a + (1 - PHI) * b
			f1 = distanceAtAngle(points, template, x1)
		else
			a, x1, f1 = x1, x2, f2
			x2 = (1 - PHI) * a + PHI * b
			f2 = distanceAtAngle(points, template, x2)
		end
	end
	return math.min(f1, f2)
end

-- Templates -----------------------------------------------------------------

type Template = { shape: string, closed: boolean, points: { Point } }
local templates: { Template } = {}

local function polyline(corners: { Point }, perSegment: number): { Point }
	local out: { Point } = {}
	for i = 1, #corners - 1 do
		local a, b = corners[i], corners[i + 1]
		for s = 0, perSegment - 1 do
			local t = s / perSegment
			table.insert(out, { x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t })
		end
	end
	table.insert(out, corners[#corners])
	return out
end

local function reversed(points: { Point }): { Point }
	local out = table.create(#points)
	for i = #points, 1, -1 do
		table.insert(out, points[i])
	end
	return out
end

local function addTemplate(shape: string, closed: boolean, points: { Point })
	table.insert(templates, { shape = shape, closed = closed, points = normalize(points) })
	table.insert(
		templates,
		{ shape = shape, closed = closed, points = normalize(reversed(points)) }
	)
end

do
	-- Circle, started at a few different points so any start position matches.
	for _, startAngle in { 0, math.pi / 2, math.pi, 3 * math.pi / 2 } do
		local circle: { Point } = {}
		for i = 0, 64 do
			local t = startAngle + (i / 64) * math.pi * 2
			table.insert(circle, { x = math.cos(t) * 100, y = math.sin(t) * 100 })
		end
		addTemplate("Circle", true, circle)
	end

	-- Triangle, from each corner.
	local tri = { { x = 0, y = -100 }, { x = 87, y = 50 }, { x = -87, y = 50 } }
	for start = 1, 3 do
		local corners = {}
		for k = 0, 3 do
			table.insert(corners, tri[((start - 1 + k) % 3) + 1])
		end
		addTemplate("Triangle", true, polyline(corners, 16))
	end

	-- Zigzag (lightning bolt), horizontal and vertical.
	addTemplate(
		"Zigzag",
		false,
		polyline(
			{ { x = 0, y = 0 }, { x = 50, y = 100 }, { x = 100, y = 0 }, { x = 150, y = 100 } },
			16
		)
	)
	addTemplate(
		"Zigzag",
		false,
		polyline(
			{ { x = 0, y = 0 }, { x = 100, y = 50 }, { x = 0, y = 100 }, { x = 100, y = 150 } },
			16
		)
	)
	addTemplate(
		"Zigzag",
		false,
		polyline({
			{ x = 0, y = 0 },
			{ x = 60, y = 100 },
			{ x = 120, y = 0 },
			{ x = 180, y = 100 },
			{ x = 240, y = 0 },
		}, 12)
	)
end

-- Outlines for the dotted guide, in a 0..1 box (y down, like the screen).
local OUTLINES: { [string]: { Point } } = {}
do
	local circle: { Point } = {}
	for i = 0, 48 do
		local t = (i / 48) * math.pi * 2
		table.insert(circle, { x = 0.5 + math.cos(t) * 0.5, y = 0.5 + math.sin(t) * 0.5 })
	end
	OUTLINES.Circle = circle
	OUTLINES.Triangle =
		polyline({ { x = 0.5, y = 0 }, { x = 1, y = 1 }, { x = 0, y = 1 }, { x = 0.5, y = 0 } }, 12)
	OUTLINES.Zigzag = polyline(
		{ { x = 0, y = 0 }, { x = 0.33, y = 1 }, { x = 0.66, y = 0 }, { x = 1, y = 1 } },
		12
	)
end

-- Public API ----------------------------------------------------------------

-- The ideal outline of a shape fitted over a stroke, for the dotted guide.
-- Returns a list of points in the stroke's own coordinates.
function Gestures.outlineFor(shape: string, stroke: { Point }): { Point }?
	if #stroke < 2 then
		return nil
	end
	if shape == "Line" then
		return { stroke[1], stroke[#stroke] }
	end
	local outline = OUTLINES[shape]
	if not outline then
		return nil
	end
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	for _, p in stroke do
		minX, minY = math.min(minX, p.x), math.min(minY, p.y)
		maxX, maxY = math.max(maxX, p.x), math.max(maxY, p.y)
	end
	-- Keep circles round and triangles even: use a square box.
	local size = math.max(maxX - minX, maxY - minY, 20)
	local w = if shape == "Zigzag" then math.max(maxX - minX, 20) else size
	local h = if shape == "Zigzag" then math.max(maxY - minY, 20) else size
	local cx, cy = (minX + maxX) / 2, (minY + maxY) / 2
	local out = table.create(#outline)
	for i, p in outline do
		out[i] = { x = cx + (p.x - 0.5) * w, y = cy + (p.y - 0.5) * h }
	end
	return out
end

-- Returns the recognized shape and a 0..1 confidence, or nil if nothing fits.
function Gestures.recognize(points: { Point }): Result?
	if #points < 2 then
		return nil
	end
	local length = pathLength(points)
	if length < Gestures.MIN_STROKE_LENGTH then
		return nil
	end

	local endGap = distance(points[1], points[#points])
	local straightness = endGap / length
	if straightness >= Gestures.LINE_STRAIGHTNESS then
		return { shape = "Line", score = straightness }
	end
	local closed = straightness <= Gestures.CLOSED_GAP

	local candidate = normalize(points)
	local best: string? = nil
	local bestDistance = math.huge
	for _, template in templates do
		if template.closed == closed then
			local d = distanceAtBestAngle(candidate, template.points)
			if d < bestDistance then
				bestDistance = d
				best = template.shape
			end
		end
	end

	if not best then
		return nil
	end
	local score = 1 - bestDistance / HALF_DIAGONAL
	if score < Gestures.MIN_SCORE then
		return nil
	end
	return { shape = best, score = score }
end

-- Converts Roblox Vector2s (or anything with X/Y) into plain points.
function Gestures.fromXY(list: { any }): { Point }
	local out = table.create(#list)
	for i, v in list do
		out[i] = { x = v.X, y = v.Y }
	end
	return out
end

return Gestures
