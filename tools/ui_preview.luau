-- Renders Roblox UI built under Lune to an HTML file, so layouts can be
-- looked at in a browser (tools/render_html.js turns it into a PNG). From
-- Delivery Chaos (code only); fonts are local copies in .cache/fonts
-- (python3 tools/fetch_fonts.py): Rubik for display text, Nunito for body.
-- It understands enough to preview icons and simple screens: Frame,
-- TextLabel, TextButton, TextBox, ImageLabel, UDim2 position/size,
-- AnchorPoint, Rotation, UICorner, UIStroke, UIGradient (first colour),
-- UIPadding, UIListLayout and UIGridLayout. It is a preview, not Roblox.
local Enum = require("@lune/roblox").Enum

local Preview = {}

local function c3(c): string
	return string.format(
		"rgb(%d,%d,%d)",
		math.floor(c.R * 255 + 0.5),
		math.floor(c.G * 255 + 0.5),
		math.floor(c.B * 255 + 0.5)
	)
end

local FONTS = {
	FredokaOne = "'HFredoka', 'Arial Rounded MT Bold', sans-serif",
	LuckiestGuy = "'HLuckiest', 'Impact', sans-serif",
	Bodoni = "'Bodoni Moda', 'Times New Roman', serif",
	Oswald = "'HOswald', 'Arial Narrow', sans-serif",
	Bangers = "'HBangers', 'Impact', sans-serif",
	PermanentMarker = "'HMarker', 'Comic Sans MS', cursive",
	Merriweather = "'Merriweather', Georgia, serif",
	SpecialElite = "'Special Elite', 'Courier New', monospace",
	Code = "'Courier New', monospace",
}

local function safe(inst, key)
	local ok, v = pcall(function()
		return inst[key]
	end)
	return if ok then v else nil
end

-- A text label with AutomaticSize X grows to fit its text (roughly).
local function autoWidth(ch, cw: number): number
	if safe(ch, "AutomaticSize") == Enum.AutomaticSize.X and (ch:IsA("TextLabel") or ch:IsA("TextButton")) then
		return math.max(cw, #(ch.Text or "") * (ch.TextSize or 14) * 0.6)
	end
	return cw
end

local function esc(s: string): string
	return (string.gsub(string.gsub(string.gsub(s, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
end

-- Lays out children with list/grid layouts by computing explicit pixel
-- positions, the way Roblox would (roughly).
local function layout(inst, w: number, h: number, out: { string }, depth: number)
	local children = inst:GetChildren()
	local list, grid, pad = nil, nil, nil
	for _, ch in children do
		if ch.ClassName == "UIListLayout" then
			list = ch
		elseif ch.ClassName == "UIGridLayout" then
			grid = ch
		elseif ch.ClassName == "UIPadding" then
			pad = ch
		end
	end
	local pl, pt, pr, pb = 0, 0, 0, 0
	if pad then
		pl = pad.PaddingLeft.Scale * w + pad.PaddingLeft.Offset
		pr = pad.PaddingRight.Scale * w + pad.PaddingRight.Offset
		pt = pad.PaddingTop.Scale * h + pad.PaddingTop.Offset
		pb = pad.PaddingBottom.Scale * h + pad.PaddingBottom.Offset
	end
	local iw, ih = w - pl - pr, h - pt - pb
	local guis = {}
	for _, ch in children do
		if ch:IsA("GuiObject") and safe(ch, "Visible") ~= false then
			table.insert(guis, ch)
		end
	end
	table.sort(guis, function(a, b)
		return (safe(a, "LayoutOrder") or 0) < (safe(b, "LayoutOrder") or 0)
	end)
	local cursor = 0
	local positions = {}
	if list then
		local horizontal = list.FillDirection == Enum.FillDirection.Horizontal
		local gap = list.Padding.Scale * (if horizontal then iw else ih) + list.Padding.Offset
		local total = 0
		for _, ch in guis do
			local s = ch.Size
			local cw, chh = s.X.Scale * iw + s.X.Offset, s.Y.Scale * ih + s.Y.Offset
			cw = autoWidth(ch, cw)
			total += (if horizontal then cw else chh) + gap
		end
		total -= gap
		local start = 0
		local align = if horizontal then list.HorizontalAlignment else list.VerticalAlignment
		local name = tostring(align)
		if string.find(name, "Center") then
			start = ((if horizontal then iw else ih) - total) / 2
		elseif string.find(name, "Right") or string.find(name, "Bottom") then
			start = (if horizontal then iw else ih) - total
		end
		cursor = start
		for _, ch in guis do
			local s = ch.Size
			local cw, chh = s.X.Scale * iw + s.X.Offset, s.Y.Scale * ih + s.Y.Offset
			cw = autoWidth(ch, cw)
			local cross = 0
			local crossName = tostring(if horizontal then list.VerticalAlignment else list.HorizontalAlignment)
			if string.find(crossName, "Center") then
				cross = ((if horizontal then ih else iw) - (if horizontal then chh else cw)) / 2
			end
			if horizontal then
				positions[ch] = { pl + cursor, pt + cross, cw, chh }
				cursor += cw + gap
			else
				positions[ch] = { pl + cross, pt + cursor, cw, chh }
				cursor += chh + gap
			end
		end
	elseif grid then
		local cw = grid.CellSize.X.Scale * iw + grid.CellSize.X.Offset
		local chh = grid.CellSize.Y.Scale * ih + grid.CellSize.Y.Offset
		local gx = grid.CellPadding.X.Scale * iw + grid.CellPadding.X.Offset
		local gy = grid.CellPadding.Y.Scale * ih + grid.CellPadding.Y.Offset
		local cols = math.max(1, math.floor((iw + gx) / (cw + gx)))
		local usedW = cols * cw + (cols - 1) * gx
		local x0 = if string.find(tostring(grid.HorizontalAlignment), "Center") then (iw - usedW) / 2 else 0
		for i, ch in guis do
			local col = (i - 1) % cols
			local row = math.floor((i - 1) / cols)
			positions[ch] = { pl + x0 + col * (cw + gx), pt + row * (chh + gy), cw, chh }
		end
	end
	-- draw by ZIndex (creation order breaking ties), like Roblox's Sibling
	-- mode; the layout above used LayoutOrder
	local created = {}
	for i, ch in inst:GetChildren() do
		created[ch] = i
	end
	local drawOrder = table.clone(guis)
	table.sort(drawOrder, function(a, b)
		if a.ZIndex ~= b.ZIndex then
			return a.ZIndex < b.ZIndex
		end
		return created[a] < created[b]
	end)
	for _, ch in drawOrder do
		local pos = positions[ch]
		if not pos then
			local s, p, a = ch.Size, ch.Position, ch.AnchorPoint
			local cw, chh = s.X.Scale * iw + s.X.Offset, s.Y.Scale * ih + s.Y.Offset
			if safe(ch, "SizeConstraint") == Enum.SizeConstraint.RelativeXX then
				cw, chh = s.X.Scale * iw + s.X.Offset, s.Y.Scale * iw + s.Y.Offset
			end
			local x = p.X.Scale * iw + p.X.Offset - a.X * cw + pl
			local y = p.Y.Scale * ih + p.Y.Offset - a.Y * chh + pt
			pos = { x, y, cw, chh }
		end
		Preview.node(ch, pos[1], pos[2], pos[3], pos[4], out, depth + 1)
	end
end

function Preview.node(inst, x: number, y: number, w: number, h: number, out: { string }, depth: number)
	local style = {
		string.format("left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx", x, y, w, h),
	}
	local rot = safe(inst, "Rotation") or 0
	local uiScale = inst:FindFirstChildOfClass("UIScale")
	local transforms = {}
	if uiScale and uiScale.Scale ~= 1 then
		-- Roblox scales about the anchor point
		local a = safe(inst, "AnchorPoint")
		table.insert(transforms, string.format("scale(%.3f)", uiScale.Scale))
		table.insert(
			style,
			string.format("transform-origin:%.0f%% %.0f%%", (a and a.X or 0) * 100, (a and a.Y or 0) * 100)
		)
	end
	if rot ~= 0 then
		table.insert(transforms, string.format("rotate(%.1fdeg)", rot))
	end
	if #transforms > 0 then
		table.insert(style, "transform:" .. table.concat(transforms, " "))
	end
	local bgT = safe(inst, "BackgroundTransparency") or 1
	local bg = safe(inst, "BackgroundColor3")
	local grad = inst:FindFirstChildOfClass("UIGradient")
	if bg and bgT < 1 then
		-- The background's own transparency only (CSS opacity would fade
		-- everything inside the frame too, which Roblox doesn't do).
		local alpha = 1 - bgT
		local col = string.format("rgba(%d,%d,%d,%.2f)", bg.R * 255, bg.G * 255, bg.B * 255, alpha)
		if grad then
			local kp = grad.Color.Keypoints
			local a, b = kp[1].Value, kp[#kp].Value
			col = string.format(
				"linear-gradient(%ddeg, rgba(%d,%d,%d,%.2f), rgba(%d,%d,%d,%.2f))",
				(grad.Rotation or 0) + 90,
				a.R * bg.R * 255,
				a.G * bg.G * 255,
				a.B * bg.B * 255,
				alpha,
				b.R * bg.R * 255,
				b.G * bg.G * 255,
				b.B * bg.B * 255,
				alpha
			)
		end
		table.insert(style, string.format("background:%s", col))
	end
	local corner = inst:FindFirstChildOfClass("UICorner")
	if corner then
		local r = corner.CornerRadius.Scale * math.min(w, h) + corner.CornerRadius.Offset
		table.insert(style, string.format("border-radius:%.1fpx", math.min(r, math.min(w, h) / 2)))
	end
	local stroke = inst:FindFirstChildOfClass("UIStroke")
	local isText = inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")
	local text = if isText then safe(inst, "Text") else nil
	if stroke and not (text and stroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual) then
		table.insert(style, string.format("box-shadow:0 0 0 %.1fpx %s", stroke.Thickness, c3(stroke.Color)))
	end
	if safe(inst, "ClipsDescendants") then
		table.insert(style, "overflow:hidden")
	end
	local inner = ""
	if text and text ~= "" then
		local font = FONTS[tostring(safe(inst, "Font")):match("%.(%w+)$") or ""] or "sans-serif"
		local face = safe(inst, "FontFace")
		local weight = 700
		if face then
			local family = tostring(face.Family)
			if string.find(family, "12187365977") or string.find(family, "Rubik") then
				font = "'HRubik', sans-serif"
			elseif string.find(family, "Nunito") then
				font = "'HNunito', sans-serif"
			end
			local wname = tostring(face.Weight)
			weight = if string.find(wname, "Heavy")
				then 900
				elseif string.find(wname, "ExtraBold") then 800
				elseif string.find(wname, "SemiBold") then 600
				else 700
		end
		table.insert(style, string.format("font-weight:%d", weight))
		local wraps = safe(inst, "TextWrapped") ~= false
		local size = if inst.TextScaled
			then math.min(h * 0.8, w / math.max(1, #text) * (if wraps then 1.9 else 1.45))
			else inst.TextSize
		-- Roblox's scaled text takes the biggest size that fits, so a short
		-- label that fits on one line big enough stays on one line
		if inst.TextScaled and wraps and not string.find(text, "\n") then
			local oneLine = w / (math.max(1, #text) * 0.66)
			if oneLine >= h * 0.4 then
				size = math.min(h * 0.8, oneLine)
				wraps = false
			end
		end
		-- (scaled text never grows past its UITextSizeConstraint, as in Roblox)
		local cap = inst:FindFirstChildOfClass("UITextSizeConstraint")
		if inst.TextScaled and cap then
			size = math.min(size, cap.MaxTextSize)
		end
		local align = tostring(inst.TextXAlignment):match("%.(%w+)$") or "Center"
		table.insert(
			style,
			string.format(
				"color:%s;font-family:%s;font-size:%.1fpx;display:flex;align-items:center;justify-content:%s;text-align:%s;white-space:%s;line-height:1.1",
				c3(inst.TextColor3),
				font,
				size,
				if align == "Left" then "flex-start" elseif align == "Right" then "flex-end" else "center",
				string.lower(align),
				if wraps then "pre-wrap" else "pre"
			)
		)
		if inst.TextTransparency and inst.TextTransparency > 0 then
			table.insert(
				style,
				string.format(
					"color:rgba(%d,%d,%d,%.2f)",
					inst.TextColor3.R * 255,
					inst.TextColor3.G * 255,
					inst.TextColor3.B * 255,
					1 - inst.TextTransparency
				)
			)
		end
		-- Text outlines (UIStroke on a text object) as a thick text shadow.
		if stroke and stroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
			local t = stroke.Thickness
			local col = c3(stroke.Color)
			local shadows = {}
			for _, d in
				{ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 0.7, 0.7 }, { -0.7, 0.7 }, { 0.7, -0.7 }, { -0.7, -0.7 } }
			do
				table.insert(shadows, string.format("%.1fpx %.1fpx 0 %s", d[1] * t, d[2] * t, col))
			end
			table.insert(style, "text-shadow:" .. table.concat(shadows, ","))
		end
		inner = esc(text)
	end
	-- Uploaded images, shown from the local copies: icons (tools/icons3d ->
	-- build/icons3d) and Street Pop textures (tools/street -> build/street),
	-- the textures tiled / tinted the way Roblox draws them.
	if inst:IsA("ImageLabel") then
		local id = string.match(safe(inst, "Image") or "", "rbxassetid://(%d+)")
		local icon = id and Preview.iconNames()[id]
		local street = id and Preview.streetNames()[id]
		local tint = safe(inst, "ImageColor3")
		local alpha = 1 - (safe(inst, "ImageTransparency") or 0)
		if icon then
			local grey = tint and (tint.R < 0.9 or tint.G < 0.9 or tint.B < 0.9)
			inner = string.format(
				'<img src="file://%s/build/icons3d/%s.png" style="width:100%%;height:100%%;object-fit:contain;opacity:%.2f%s">',
				Preview.root,
				icon,
				alpha,
				if grey then ";filter:grayscale(1) brightness(0.6)" else ""
			)
		elseif street then
			local url = string.format("file://%s/build/street/%s.png", Preview.root, street)
			local tile = safe(inst, "ScaleType") == Enum.ScaleType.Tile
			local ts = safe(inst, "TileSize")
			local size = if tile and ts then string.format("%dpx %dpx", ts.X.Offset, ts.Y.Offset) else "100% 100%"
			inner = string.format(
				'<div style="position:absolute;inset:0;background:%s;opacity:%.2f;-webkit-mask-image:url(%s);-webkit-mask-size:%s;-webkit-mask-repeat:%s"></div>',
				if tint then c3(tint) else "#fff",
				alpha,
				url,
				size,
				if tile then "repeat" else "no-repeat"
			)
		end
	end
	table.insert(
		out,
		string.format(
			'<div title="%s" style="position:absolute;%s">%s',
			esc(inst.Name),
			table.concat(style, ";"),
			inner
		)
	)
	layout(inst, w, h, out, depth)
	table.insert(out, "</div>")
end

-- The repo folder, for the icon pictures.
Preview.root = require("@lune/process").cwd
local iconNames: { [string]: string }? = nil
function Preview.iconNames(): { [string]: string }
	if not iconNames then
		local names = {}
		local ok, text = pcall(require("@lune/fs").readFile, "src/shared/IconIds.luau")
		if ok then
			for k, v in string.gmatch(text, "(%w[%w_]*) = (%d+)") do
				names[v] = k
			end
		end
		iconNames = names
	end
	return iconNames :: { [string]: string }
end

local streetNames = nil
function Preview.streetNames(): { [string]: string }
	if not streetNames then
		local names = {}
		local ok, text = pcall(require("@lune/fs").readFile, "src/shared/StreetIds.luau")
		if ok then
			for k, v in string.gmatch(text, "(%w[%w_]*) = (%d+)") do
				names[v] = k
			end
		end
		streetNames = names
	end
	return streetNames :: { [string]: string }
end

function Preview.html(root, w: number, h: number, background: string?): string
	local out = {}
	table.insert(out, '<!doctype html><html><head><meta charset="utf-8">')
	table.insert(
		out,
		(
			string.gsub(
				"<style>@font-face{font-family:'HRubik';font-weight:700;src:url('F/Rubik-700.woff2')}"
					.. "@font-face{font-family:'HRubik';font-weight:800;src:url('F/Rubik-800.woff2')}"
					.. "@font-face{font-family:'HRubik';font-weight:900;src:url('F/Rubik-900.woff2')}"
					.. "@font-face{font-family:'HNunito';font-weight:700;src:url('F/Nunito-700.woff2')}"
					.. "@font-face{font-family:'HNunito';font-weight:800;src:url('F/Nunito-800.woff2')}"
					.. "@font-face{font-family:'HNunito';font-weight:900;src:url('F/Nunito-900.woff2')}</style>",
				"F/",
				"file://" .. Preview.root .. "/.cache/fonts/"
			)
		)
	)
	table.insert(
		out,
		string.format(
			'</head><body style="margin:0;background:%s"><div style="position:relative;width:%dpx;height:%dpx;overflow:hidden">',
			background or "#222",
			w,
			h
		)
	)
	Preview.node(root, 0, 0, w, h, out, 0)
	table.insert(out, "</div></body></html>")
	return table.concat(out, "\n")
end

return Preview
