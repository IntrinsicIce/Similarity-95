--!strict
-- Decodes standard base64 (A-Z a-z 0-9 + /, '=' padding) into a buffer.
-- Used for the word data, which is stored as base64 in ModuleScripts.
local Base64 = {}

local LOOKUP = buffer.create(256)
do
	local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 0, 255 do
		buffer.writeu8(LOOKUP, i, 255)
	end
	for i = 1, #alphabet do
		buffer.writeu8(LOOKUP, string.byte(alphabet, i), i - 1)
	end
end

-- Returns the decoded size for an encoded string.
function Base64.decodedSize(s: string): number
	local n = #s
	if n == 0 then
		return 0
	end
	local pad = 0
	if string.byte(s, n) == 61 then
		pad += 1
	end
	if n > 1 and string.byte(s, n - 1) == 61 then
		pad += 1
	end
	return (n // 4) * 3 - pad
end

-- Decodes s into out starting at byte offset; returns the number of bytes written.
function Base64.decodeInto(s: string, out: buffer, offset: number): number
	local src = buffer.fromstring(s)
	local n = #s
	local size = Base64.decodedSize(s)
	local full = (n // 4) - ((size % 3 ~= 0) and 1 or 0)
	local o = offset
	local lk = LOOKUP
	for q = 0, full - 1 do
		local i = q * 4
		local a = buffer.readu8(lk, buffer.readu8(src, i))
		local b = buffer.readu8(lk, buffer.readu8(src, i + 1))
		local c = buffer.readu8(lk, buffer.readu8(src, i + 2))
		local d = buffer.readu8(lk, buffer.readu8(src, i + 3))
		local v = bit32.bor(bit32.lshift(a, 18), bit32.lshift(b, 12), bit32.lshift(c, 6), d)
		buffer.writeu8(out, o, bit32.rshift(v, 16))
		buffer.writeu8(out, o + 1, bit32.band(bit32.rshift(v, 8), 255))
		buffer.writeu8(out, o + 2, bit32.band(v, 255))
		o += 3
	end
	local rest = size - (o - offset)
	if rest > 0 then
		local i = full * 4
		local a = buffer.readu8(lk, buffer.readu8(src, i))
		local b = buffer.readu8(lk, buffer.readu8(src, i + 1))
		local c = rest > 1 and buffer.readu8(lk, buffer.readu8(src, i + 2)) or 0
		local v = bit32.bor(bit32.lshift(a, 18), bit32.lshift(b, 12), bit32.lshift(c, 6))
		buffer.writeu8(out, o, bit32.rshift(v, 16))
		if rest > 1 then
			buffer.writeu8(out, o + 1, bit32.band(bit32.rshift(v, 8), 255))
		end
		o += rest
	end
	return o - offset
end

function Base64.decode(s: string): buffer
	local out = buffer.create(Base64.decodedSize(s))
	Base64.decodeInto(s, out, 0)
	return out
end

return Base64
