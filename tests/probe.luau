-- A walk probe (after Word Hinge's, code only): a body-sized flood fill over
-- the solid parts, from a start spot, stepping up at most a jump, with
-- headroom checked. Parts are measured as they really sit: oriented blocks
-- (curved walls are rotated segments) and round cylinders, so a rotated
-- wall's corners don't spill over the floor next to it.
-- Returns the spots reached as { x, z, height }.
local roblox = require("@lune/roblox")

local Probe = {}
Probe.JUMP, Probe.HEADROOM, Probe.HALF = 7, 4.6, 0.9

type Solid = {
	cf: any,
	half: any,
	round: boolean, -- an upright cylinder (axis along its local X)
	top: number,
	bottom: number,
	lo: any,
	hi: any,
}

local function solidOf(p): Solid
	local cf, half = p.CFrame, p.Size / 2
	local lo, hi = nil, nil
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local w = cf * roblox.Vector3.new(sx * half.X, sy * half.Y, sz * half.Z)
				lo = if lo then lo:Min(w) else w
				hi = if hi then hi:Max(w) else w
			end
		end
	end
	local round = p:IsA("Part") and p.Shape == roblox.Enum.PartType.Cylinder and math.abs(cf.RightVector.Y) > 0.99
	return { cf = cf, half = half, round = round, top = hi.Y, bottom = lo.Y, lo = lo, hi = hi }
end

-- Does the solid's footprint cover (x, z), grown by `margin`?
local function covers(s: Solid, x: number, z: number, margin: number): boolean
	if x < s.lo.X - margin or x > s.hi.X + margin or z < s.lo.Z - margin or z > s.hi.Z + margin then
		return false
	end
	local p = s.cf:PointToObjectSpace(roblox.Vector3.new(x, s.cf.Position.Y, z))
	if s.round then
		return math.sqrt(p.Y * p.Y + p.Z * p.Z) <= s.half.Y + margin
	end
	-- an upright block: its two horizontal local axes; a tilted one: its box
	local up = s.cf.UpVector
	if math.abs(up.Y) > 0.99 then
		return math.abs(p.X) <= s.half.X + margin and math.abs(p.Z) <= s.half.Z + margin
	end
	return true
end

Probe.solidOf = solidOf
Probe.covers = covers

function Probe.solids(root): { Solid }
	local out = {}
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide then
			table.insert(out, solidOf(p))
		end
	end
	return out
end

function Probe.reachable(root, start: { number }, startY: number, inside: (number, number) -> boolean, step: number?)
	local STEP = step or 1
	local JUMP, HEADROOM, HALF = Probe.JUMP, Probe.HEADROOM, Probe.HALF
	local solids = Probe.solids(root)
	local B = 4
	-- (+ 0 turns -0 into 0: tostring(-0) is "-0", which would miss the bucket)
	local function bkey(x: number, z: number): string
		return (math.floor(x / B) + 0) .. ":" .. (math.floor(z / B) + 0)
	end
	local buckets: { [string]: { Solid } } = {}
	for _, sd in solids do
		for bx = math.floor((sd.lo.X - HALF) / B), math.floor((sd.hi.X + HALF) / B) do
			for bz = math.floor((sd.lo.Z - HALF) / B), math.floor((sd.hi.Z + HALF) / B) do
				local k = (bx + 0) .. ":" .. (bz + 0)
				buckets[k] = buckets[k] or {}
				table.insert(buckets[k], sd)
			end
		end
	end
	local cache: { [string]: { number } } = {}
	local function stands(x: number, z: number): { number }
		local k = x .. "," .. z
		if cache[k] then
			return cache[k]
		end
		local list = buckets[bkey(x, z)] or {}
		local ok = {}
		for _, sd in list do
			if sd.top > -30 and sd.top < 80 and covers(sd, x, z, 0) then
				local h = sd.top
				local clear = true
				for _, o in list do
					if o.top > h + 0.3 and o.bottom < h + HEADROOM and covers(o, x, z, HALF) then
						clear = false
						break
					end
				end
				if clear then
					table.insert(ok, h)
				end
			end
		end
		cache[k] = ok
		return ok
	end
	-- nothing in the way of a body at height h in this column (a body
	-- stepping off a ledge passes through its own height first)
	local function clearAt(x: number, z: number, h: number): boolean
		for _, o in buckets[bkey(x, z)] or {} do
			if o.top > h + 0.3 and o.bottom < h + HEADROOM and covers(o, x, z, HALF) then
				return false
			end
		end
		return true
	end
	local h0 = nil
	for _, h in stands(start[1], start[2]) do
		if math.abs(h - startY) < 2 and (h0 == nil or math.abs(h - startY) < math.abs(h0 - startY)) then
			h0 = h
		end
	end
	if not h0 then
		return {}
	end
	local sx, sz = start[1] + 0, start[2] + 0
	local seen = { [sx .. "," .. sz .. "," .. h0] = true }
	local queue = { { sx, sz, h0 } }
	local head = 1
	while queue[head] do
		local x, z, h = queue[head][1], queue[head][2], queue[head][3]
		head += 1
		for _, d in { { STEP, 0 }, { -STEP, 0 }, { 0, STEP }, { 0, -STEP } } do
			local nx, nz = x + d[1], z + d[2]
			if inside(nx, nz) then
				local best = nil
				for _, h2 in stands(nx, nz) do
					if h2 <= h + JUMP and (best == nil or h2 > best) then
						best = h2
					end
				end
				if best and best < h - 0.5 and not clearAt(nx, nz, h) then
					best = nil
				end
				if best then
					local k = nx .. "," .. nz .. "," .. best
					if not seen[k] then
						seen[k] = true
						table.insert(queue, { nx, nz, best })
					end
				end
			end
		end
	end
	return queue
end

return Probe
