--!strict
-- UI kit in the Showtime style (owner's pick): chunky candy panels, thick
-- dark outlines, Rubik for display text and Nunito for body text.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Palette = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Palette") :: any)
local IconIds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("IconIds") :: any)

local Kit = {}

local U = Palette.UI
Kit.Colors = U
Kit.Bands = Palette.Bands

-- Rubik (Roblox Creator Store font family) and Nunito (built in).
local RUBIK_ID = 12187365977
local ok, display = pcall(function()
	return Font.fromId(RUBIK_ID, Enum.FontWeight.Heavy)
end)
Kit.Display = if ok then display else Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
Kit.Body = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Bold)
Kit.BodyHeavy = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)

function Kit.new(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	for k, v in props or {} do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function Kit.corner(radius: number): UICorner
	return Kit.new("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Kit.stroke(color: Color3?, thickness: number?, border: boolean?): UIStroke
	return Kit.new("UIStroke", {
		Color = color or U.ink,
		Thickness = thickness or 3,
		ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual,
		LineJoinMode = Enum.LineJoinMode.Round,
	})
end

-- Outlined display text.
function Kit.label(props: { [string]: any }): TextLabel
	local stroke = props.Stroke
	local maxText = props.MaxText
	props.Stroke = nil
	props.MaxText = nil
	local l = Kit.new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Kit.Display,
		TextColor3 = U.text,
		TextScaled = true,
		Text = "",
	})
	for k, v in props do
		(l :: any)[k] = v
	end
	-- Scaled text always wraps. Roblox turns wrapping on with TextScaled, and
	-- a scaled label with wrapping turned back off shrinks long lines to
	-- almost nothing (the owner's tiny goal line and scoreboard names).
	if l.TextScaled then
		l.TextWrapped = true
	end
	if stroke ~= false and stroke ~= 0 then
		Kit.stroke(U.ink, stroke or 3).Parent = l
	end
	Kit.new("UITextSizeConstraint", { MaxTextSize = maxText or 64, MinTextSize = 8 }).Parent = l
	return l
end

function Kit.panel(props: { [string]: any }): Frame
	local f = Kit.new("Frame", {
		BackgroundColor3 = U.panel,
		BorderSizePixel = 0,
	})
	for k, v in props do
		(f :: any)[k] = v
	end
	Kit.corner(18).Parent = f
	Kit.stroke(U.ink, 4, true).Parent = f
	return f
end

-- A chunky button that dips slightly when pressed (handoff 4.3).
-- A sound hook (init.client points it at Sfx.play): UI code calls
-- Kit.sound("click") without needing the sound module.
Kit.sound = function(_name: string, _opts: any?) end

-- An icon (tools/icons3d, uploaded into IconIds): a square ImageLabel named
-- "Icon" with its icon name in the Icon attribute. Locked items show grey.
function Kit.icon(name: string, props: { [string]: any }?): ImageLabel
	local img = Kit.new("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = IconIds.url(name) or "",
		ScaleType = Enum.ScaleType.Fit,
	})
	img:SetAttribute("Icon", name)
	for k, v in props or {} do
		(img :: any)[k] = v
	end
	return img
end
function Kit.setIconLocked(img: Instance?, locked: boolean)
	if img and img:IsA("ImageLabel") then
		img.ImageColor3 = if locked then Color3.fromRGB(120, 112, 150) else Color3.new(1, 1, 1)
		img.ImageTransparency = if locked then 0.25 else 0
	end
end

-- Buttons. props.Icon names an icon that pops out over the button's left
-- edge (the label moves right to make room); with props.IconOnly the icon
-- fills the button instead of text.
function Kit.button(props: { [string]: any }, onClick: (() -> ())?): TextButton
	local color = props.Color or U.button
	-- the lip is a darker shade of the button's own colour (grey buttons once
	-- took the gold button's lip: a yellow strip under CLOSE in the owner's
	-- screenshot)
	local shadow = props.Shadow
		or if color == U.button then U.buttonShadow else Color3.new(color.R * 0.62, color.G * 0.62, color.B * 0.62)
	props.Color = nil
	props.Shadow = nil
	local text = props.Text or ""
	props.Text = nil
	local iconName = props.Icon
	local iconOnly = props.IconOnly
	props.Icon = nil
	props.IconOnly = nil
	local b = Kit.new("TextButton", {
		BackgroundColor3 = color,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
	})
	for k, v in props do
		(b :: any)[k] = v
	end
	Kit.corner(16).Parent = b
	Kit.stroke(U.ink, 4, true).Parent = b
	-- depth: a soft shade down the face and a darker lip along the bottom,
	-- drawn by the button's own gradient (a separate shadow strip drew over
	-- the button's bottom edge with squarer corners: the owner's "weird line")
	b:SetAttribute("ShadowColor", shadow)
	Kit.depth(b, color, shadow)
	local label = Kit.label({
		Name = "Label",
		Text = text,
		Size = UDim2.new(1, -16, 0.7, 0),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = b.ZIndex + 1,
	})
	label.Parent = b
	if iconName then
		local h = if b.Size.Y.Offset > 0 then b.Size.Y.Offset else 44
		if iconOnly then
			Kit.icon(iconName, {
				Size = UDim2.new(0, math.floor(h * 1.05), 0, math.floor(h * 1.05)),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ZIndex = b.ZIndex + 2,
			}).Parent =
				b
		else
			local side = math.floor(h * 1.3)
			Kit.icon(iconName, {
				Size = UDim2.new(0, side, 0, side),
				Position = UDim2.new(0, -math.floor(side * 0.42), 0.5, -2),
				AnchorPoint = Vector2.new(0, 0.5),
				ZIndex = b.ZIndex + 2,
			}).Parent =
				b
			local room = math.floor(side * 0.5)
			label.Size = UDim2.new(1, -16 - room, 0.7, 0)
			label.Position = UDim2.new(0.5, math.floor(room / 2), 0.5, 0)
			b:SetAttribute("LabelShift", math.floor(room / 2))
		end
	end
	local enabled = true
	b:SetAttribute("Enabled", true)
	local shift = b:GetAttribute("LabelShift") or 0
	b.MouseButton1Down:Connect(function()
		if enabled then
			label.Position = UDim2.new(0.5, shift, 0.5, 3)
		end
	end)
	b.MouseButton1Up:Connect(function()
		label.Position = UDim2.new(0.5, shift, 0.5, 0)
	end)
	b.MouseLeave:Connect(function()
		label.Position = UDim2.new(0.5, shift, 0.5, 0)
	end)
	if onClick then
		b.Activated:Connect(function()
			if b:GetAttribute("Enabled") then
				Kit.sound("click")
				onClick()
			end
		end)
	end
	return b
end

-- Disabled buttons look disabled: flat grey, no shadow (handoff 8.2).
-- The button's gradient: white to a little darker down the face, then a
-- hard step to the shadow colour for the bottom lip (UIGradient multiplies
-- BackgroundColor3, so the lip is the shadow colour divided by the face's).
function Kit.depth(b: GuiObject, color: Color3, shadow: Color3?)
	local found = b:FindFirstChild("Depth") :: UIGradient?
	local g: UIGradient
	if found then
		g = found
	else
		g = Instance.new("UIGradient")
		g.Name = "Depth"
		g.Rotation = 90
		g.Parent = b
	end
	local function ratio(a: number, c: number): number
		return if c > 0.01 then math.clamp(a / c, 0, 1) else 0.6
	end
	if shadow then
		local lip = Color3.new(ratio(shadow.R, color.R), ratio(shadow.G, color.G), ratio(shadow.B, color.B))
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.8, Color3.new(0.86, 0.86, 0.86)),
			ColorSequenceKeypoint.new(0.82, lip),
			ColorSequenceKeypoint.new(1, lip),
		})
	else
		-- disabled: flat, no lip (handoff 8.2)
		g.Color = ColorSequence.new(Color3.new(1, 1, 1))
	end
end

function Kit.setEnabled(b: TextButton, on: boolean, color: Color3?)
	b:SetAttribute("Enabled", on)
	local face = if on then (color or U.button) else U.disabled
	b.BackgroundColor3 = face
	local shadow = b:GetAttribute("ShadowColor")
	Kit.depth(b, face, if on and typeof(shadow) == "Color3" then shadow else nil)
	Kit.setIconLocked(b:FindFirstChild("Icon"), not on)
end

function Kit.setText(b: Instance, text: string)
	local l = b:FindFirstChild("Label") :: TextLabel?
	if l then
		l.Text = text
	elseif b:IsA("TextLabel") or b:IsA("TextButton") then
		(b :: any).Text = text
	end
end

function Kit.bandColor(key: string): Color3
	return Palette.Bands[key] or Palette.Bands.cold
end

function Kit.tween(
	inst: Instance,
	time: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
)
	local t = TweenService:Create(
		inst,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

function Kit.clear(parent: Instance, keepLayouts: boolean?)
	for _, c in parent:GetChildren() do
		if not (keepLayouts and (c:IsA("UIListLayout") or c:IsA("UIGridLayout") or c:IsA("UIPadding"))) then
			c:Destroy()
		end
	end
end

return Kit
