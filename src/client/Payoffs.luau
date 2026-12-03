--!strict
-- Payoffs you can feel (build prompt 13, handoff 4.3 and 8.5), on this
-- screen only:
--   * confetti that bursts and tumbles down the screen (95%, the results);
--   * a full-screen flash in a colour (95%, a correct answer);
--   * the clue word flying from the setter's lectern to the Core while it
--     spins up;
--   * reveal cards over each lectern that flip one by one: the answer, a
--     tick and the points if it was right, a cross if it wasn't.
-- Everything moves in Payoffs.step(dt) and clears itself when it's done.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: any)
local Kit = require(script.Parent:WaitForChild("Kit") :: any)

local Payoffs = {}

Payoffs.ConfettiColors = {
	Color3.fromRGB(255, 95, 174),
	Color3.fromRGB(255, 210, 63),
	Color3.fromRGB(47, 224, 200),
	Color3.fromRGB(143, 99, 255),
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 154, 31),
}
Payoffs.ConfettiLife = 2.6
Payoffs.CardFlip = 0.35 -- seconds for a card to flip
Payoffs.CardGap = 0.8 -- seconds between cards
Payoffs.CardLife = 4.5
Payoffs.lastError = nil :: string?
Payoffs.sound = function(_name: string, _opts: any?) end -- (init.client points it at Sfx.play)

type Item = { kind: string, age: number, life: number, update: (Item, number) -> (), done: () -> () }
local items: { Item } = {}
local layer: ScreenGui? = nil
local seed = 1

local function rand(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end

-- The screen layer the confetti and flashes draw on (above the HUD).
function Payoffs.attach(gui: ScreenGui)
	layer = gui
end

local function add(item: Item)
	table.insert(items, item)
end

function Payoffs.count(kind: string?): number
	local n = 0
	for _, it in items do
		if not kind or it.kind == kind then
			n += 1
		end
	end
	return n
end

-- A burst of confetti from the top middle (or `from`, a screen fraction).
function Payoffs.confetti(n: number, from: Vector2?)
	if not layer then
		return
	end
	local origin = from or Vector2.new(0.5, 0.18)
	for _ = 1, n do
		local f = Instance.new("Frame")
		f.Name = "Confetti"
		f.BorderSizePixel = 0
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundColor3 = Payoffs.ConfettiColors[math.floor(rand() * #Payoffs.ConfettiColors) + 1]
		local w = 8 + rand() * 8
		f.Size = UDim2.new(0, w, 0, w * (0.4 + rand() * 0.5))
		f.Position = UDim2.new(origin.X, 0, origin.Y, 0)
		f.ZIndex = 60
		f.Parent = layer
		local vx = (rand() - 0.5) * 1.3
		local vy = -0.35 - rand() * 0.45
		local spin = (rand() - 0.5) * 900
		local x, y = origin.X, origin.Y
		local sway = rand() * math.pi * 2
		add({
			kind = "confetti",
			age = 0,
			life = Payoffs.ConfettiLife * (0.8 + rand() * 0.4),
			update = function(it, dt)
				vy += 0.9 * dt -- gravity (screen heights a second squared)
				vx *= 1 - 1.4 * dt
				x += (vx + math.sin(it.age * 6 + sway) * 0.05) * dt
				y += vy * dt
				f.Position = UDim2.new(x, 0, y, 0)
				f.Rotation += spin * dt
				f.BackgroundTransparency = math.clamp((it.age / it.life - 0.75) * 4, 0, 1)
			end,
			done = function()
				f:Destroy()
			end,
		})
	end
end

-- A quick full-screen flash.
function Payoffs.flash(color: Color3, strength: number?)
	if not layer then
		return
	end
	local f = Instance.new("Frame")
	f.Name = "Flash"
	f.Size = UDim2.new(1, 0, 1, 0)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.ZIndex = 55
	f.Parent = layer
	local s = strength or 0.55
	add({
		kind = "flash",
		age = 0,
		life = 0.5,
		update = function(it)
			f.BackgroundTransparency = 1 - s * (1 - it.age / it.life) ^ 2
		end,
		done = function()
			f:Destroy()
		end,
	})
end

local function billboard(holder: BasePart, size: UDim2, offset: Vector3?): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Size = size
	bb.StudsOffset = offset or Vector3.new()
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = holder
	bb.Parent = holder
	return bb
end

local function holderAt(parent: Instance, pos: Vector3): BasePart
	local p = Instance.new("Part")
	p.Name = "PayoffHolder"
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CFrame = CFrame.new(pos)
	p.Parent = parent
	return p
end

-- Where a flying clue word is at k (0..1) of its flight (an arc); clue
-- styles ride the same path.
function Payoffs.flightPos(from: Vector3, to: Vector3, k: number, lift: number?): Vector3
	local e = k * k * (3 - 2 * k)
	return from:Lerp(to, e) + Vector3.new(0, math.sin(k * math.pi) * (lift or 4), 0)
end

-- The clue word flies from the setter's lectern to the Core (an arc), over
-- `time` seconds, shrinking into it.
function Payoffs.flyWord(parent: Instance, word: string, from: Vector3, to: Vector3, time: number?)
	local holder = holderAt(parent, from)
	local bb = billboard(holder, UDim2.new(0, 260, 0, 70))
	local label = Kit.label({ Size = UDim2.new(1, 0, 1, 0), Text = word, MaxText = 54, Parent = bb })
	local t = time or Config.Feel.SpinUp
	add({
		kind = "fly",
		age = 0,
		life = t,
		update = function(it)
			local k = math.clamp(it.age / it.life, 0, 1)
			local e = k * k * (3 - 2 * k)
			local pos = from:Lerp(to, e) + Vector3.new(0, math.sin(k * math.pi) * 4, 0)
			holder.CFrame = CFrame.new(pos)
			local s = 1 - 0.55 * e
			bb.Size = UDim2.new(0, 260 * s, 0, 70 * s)
			label.TextTransparency = math.max(0, (k - 0.85) * 6)
		end,
		done = function()
			holder:Destroy()
		end,
	})
end

-- Reveal cards over the lecterns: results is the reveal's list
-- ({ key, answers = { { word, correct, fixed } }, correct }), podiums the
-- chamber info's ({ key, stand }). Cards flip one after another.
function Payoffs.revealCards(parent: Instance, results: { any }, podiums: { any }, points: number?)
	local byKey = {}
	for _, p in podiums do
		byKey[p.key] = p
	end
	local order = 0
	for _, r in results do
		local pod = byKey[r.key]
		if pod then
			order += 1
			local pos = (pod.stand :: CFrame).Position + Vector3.new(0, 9.5, 0)
			local holder = holderAt(parent, pos)
			local bb = billboard(holder, UDim2.new(0, 220, 0, 96))
			local card = Kit.new("Frame", {
				Name = "Card",
				Size = UDim2.new(0, 0, 1, 0),
				Position = UDim2.new(0.5, 0, 0, 0),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = Color3.fromRGB(40, 18, 96),
				Parent = bb,
			})
			Kit.corner(14).Parent = card
			local stroke = Kit.stroke(Color3.fromRGB(255, 255, 255), 4, true)
			stroke.Parent = card
			local words = {}
			for _, a in r.answers or {} do
				table.insert(words, a.word)
			end
			local text = if #words > 0 then table.concat(words, " / ") else "NO ANSWER"
			local face = Kit.label({
				Name = "Face",
				Size = UDim2.new(1, -16, 0.55, 0),
				Position = UDim2.new(0.5, 0, 0, 6),
				AnchorPoint = Vector2.new(0.5, 0),
				Text = "?",
				MaxText = 40,
				Parent = card,
			})
			local verdict = Kit.label({
				Name = "Verdict",
				Size = UDim2.new(1, -16, 0.38, 0),
				Position = UDim2.new(0.5, 0, 1, -4),
				AnchorPoint = Vector2.new(0.5, 1),
				Text = "",
				MaxText = 32,
				Parent = card,
			})
			local at = (order - 1) * Payoffs.CardGap
			local flipped = false
			add({
				kind = "card",
				age = 0,
				life = at + Payoffs.CardLife,
				update = function(it)
					local t = it.age - at
					if t < 0 then
						card.Size = UDim2.new(0, 0, 1, 0)
						return
					end
					-- the card spins on its edge: shrinks to nothing, turns over,
					-- opens again showing the answer
					local half = Payoffs.CardFlip / 2
					local w
					if t < half then
						w = 1 - t / half
					else
						if not flipped then
							flipped = true
							Payoffs.sound("flip")
							task.delay(0.12, function()
								Payoffs.sound(if r.correct then "correct" else "wrong")
							end)
							face.Text = text
							if r.correct then
								card.BackgroundColor3 = Color3.fromRGB(34, 170, 90)
								verdict.Text = "RIGHT! +" .. tostring(points or 1)
								verdict.TextColor3 = Color3.fromRGB(255, 236, 140)
							else
								card.BackgroundColor3 = Color3.fromRGB(190, 40, 70)
								verdict.Text = "WRONG"
							end
							card:SetAttribute("Flipped", true)
							card:SetAttribute("Correct", r.correct == true)
						end
						w = math.clamp((t - half) / half, 0, 1)
					end
					card.Size = UDim2.new(w, 0, 1, 0)
					-- fade at the end
					local fade = math.clamp((it.age - (it.life - 0.5)) / 0.5, 0, 1)
					card.BackgroundTransparency = fade
					stroke.Transparency = fade
					face.TextTransparency = fade
					verdict.TextTransparency = fade
				end,
				done = function()
					holder:Destroy()
				end,
			})
		end
	end
end

function Payoffs.step(dt: number)
	local ok, err = pcall(function()
		for i = #items, 1, -1 do
			local it = items[i]
			it.age += dt
			if it.age >= it.life then
				it.done()
				table.remove(items, i)
			else
				it.update(it, dt)
			end
		end
	end)
	if not ok then
		Payoffs.lastError = tostring(err)
	end
end

function Payoffs.clear()
	for _, it in items do
		it.done()
	end
	items = {}
end

return Payoffs
