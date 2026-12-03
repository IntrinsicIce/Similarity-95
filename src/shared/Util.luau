-- Small helpers shared by server and client. No Roblox APIs here so the
-- module can be unit-tested outside Studio.
local Util = {}

local DAY = 86400

-- Days since the Unix epoch (UTC). Daily content resets at 00:00 UTC.
function Util.dayNumber(t: number?): number
	return math.floor((t or os.time()) / DAY)
end

function Util.secondsUntilReset(t: number?): number
	local now = t or os.time()
	return DAY - (now % DAY)
end

-- 32-bit multiply that stays exact in double precision.
local function mul32(a: number, b: number): number
	local aLo, aHi = a % 65536, math.floor(a / 65536) % 65536
	local bLo, bHi = b % 65536, math.floor(b / 65536) % 65536
	local mid = (aHi * bLo + aLo * bHi) % 65536
	return (mid * 65536 + aLo * bLo) % 4294967296
end

-- Deterministic integer hash (same result on every server and client).
function Util.hash32(n: number): number
	local x = math.floor(n) % 4294967296
	x = bit32.bxor(x, bit32.rshift(x, 16))
	x = mul32(x, 0x45d9f3b)
	x = bit32.bxor(x, bit32.rshift(x, 16))
	x = mul32(x, 0x45d9f3b)
	x = bit32.bxor(x, bit32.rshift(x, 16))
	return x
end

-- Deterministic PRNG (xorshift32). Returns a function giving [0, 1).
function Util.seededRandom(seed: number): () -> number
	local state = Util.hash32(seed)
	if state == 0 then
		state = 0x9E3779B9
	end
	return function()
		state = bit32.bxor(state, bit32.lshift(state, 13))
		state = bit32.bxor(state, bit32.rshift(state, 17))
		state = bit32.bxor(state, bit32.lshift(state, 5))
		return state / 4294967296
	end
end

function Util.shuffle<T>(list: { T }, rand: () -> number): { T }
	for i = #list, 2, -1 do
		local j = math.floor(rand() * i) + 1
		list[i], list[j] = list[j], list[i]
	end
	return list
end

function Util.deepCopy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value :: any do
		out[k] = Util.deepCopy(v)
	end
	return out :: any
end

-- Fills in any keys missing from `target` using `template`.
function Util.reconcile(target: { [any]: any }, template: { [any]: any })
	for k, v in template do
		if target[k] == nil then
			target[k] = Util.deepCopy(v)
		elseif type(v) == "table" and type(target[k]) == "table" and #v == 0 then
			Util.reconcile(target[k], v)
		end
	end
end

function Util.formatNumber(n: number): string
	n = math.floor(n)
	local negative = n < 0
	n = math.abs(n)
	local s
	if n >= 1e9 then
		s = string.format("%.1fB", n / 1e9)
	elseif n >= 1e6 then
		s = string.format("%.1fM", n / 1e6)
	elseif n >= 100000 then
		s = string.format("%.0fK", n / 1e3)
	else
		s = tostring(n)
		local formatted, count = s, 1
		while count > 0 do
			formatted, count = string.gsub(formatted, "^(%d+)(%d%d%d)", "%1,%2")
		end
		s = formatted
	end
	s = string.gsub(s, "%.0([KMB])", "%1")
	return if negative then "-" .. s else s
end

function Util.formatClock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

function Util.formatDuration(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	if h >= 24 then
		return string.format("%dd %dh", h // 24, h % 24)
	end
	if h > 0 then
		return string.format("%dh %02dm", h, m)
	end
	local s = seconds % 60
	return string.format("%dm %02ds", m, s)
end

function Util.formatPercent(chance: number): string
	local pct = chance * 100
	if pct >= 10 then
		return string.format("%.1f%%", pct)
	elseif pct >= 0.1 then
		return string.format("%.2f%%", pct)
	end
	return string.format("%.3f%%", pct)
end

function Util.ordinal(n: number): string
	local suffix = "th"
	local mod100 = n % 100
	if mod100 < 11 or mod100 > 13 then
		local mod10 = n % 10
		if mod10 == 1 then
			suffix = "st"
		elseif mod10 == 2 then
			suffix = "nd"
		elseif mod10 == 3 then
			suffix = "rd"
		end
	end
	return tostring(n) .. suffix
end

-- Week number (UTC, weeks start Monday 00:00).
function Util.weekNumber(t: number?): number
	-- Day 0 (1 Jan 1970) was a Thursday, so shift by 3 days to start weeks on Monday.
	return math.floor((Util.dayNumber(t) + 3) / 7)
end

function Util.secondsUntilWeekReset(t: number?): number
	local now = t or os.time()
	local day = Util.dayNumber(now)
	local daysLeft = 7 - ((day + 3) % 7)
	return (day + daysLeft) * DAY - now
end

-- Weighted pick from { [key] = weight }. Keys are sorted so the result only
-- depends on `rand`.
function Util.weightedPick(weights: { [string]: number }, rand: () -> number): string?
	local keys = {}
	local total = 0
	for k, w in weights do
		if w > 0 then
			table.insert(keys, k)
			total += w
		end
	end
	if total <= 0 then
		return nil
	end
	table.sort(keys)
	local pick = rand() * total
	for _, k in keys do
		pick -= weights[k]
		if pick < 0 then
			return k
		end
	end
	return keys[#keys]
end

function Util.clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

function Util.count(t: { [any]: any }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- Five-character party codes without letters that are easy to misread.
local CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
function Util.partyCode(rand: () -> number): string
	local out = {}
	for i = 1, 5 do
		local idx = math.floor(rand() * #CODE_CHARS) + 1
		out[i] = string.sub(CODE_CHARS, idx, idx)
	end
	return table.concat(out)
end

function Util.normalizeCode(text: string): string
	return string.upper((string.gsub(text or "", "[^%w]", "")))
end

return Util
