--!nocheck
-- The other 18 auras (build prompt 15), drawn to the graphics standard in
-- CLAUDE.md: energy line art tinted in the engine, big, a dark filled pool
-- under a bright ground turning the other way, a shimmer shell, body energy,
-- a light, a pulse, then each aura's own signature layers, more of them the
-- higher the tier; a flare staged in phases that matches what the aura is.
-- Every aura draws only its own sheets (prefix below; tests/auras checks).
-- Auras.luau calls this with its Designs table and its toolkit `T`, and
-- merges the returned prefixes into Auras.TexturePrefix.
return function(Designs: any, T: any): { [string]: string }
	local P = {}
	local holder, emitter, sprite, plate, disc = T.holder, T.emitter, T.sprite, T.plate, T.disc
	local seq, hot, span = T.seq, T.hot, T.span
	local SPHERE, CYLINDER, DISC, PARALLEL = T.SPHERE, T.CYLINDER, T.DISC, T.PARALLEL
	local BOTTOM = T.BOTTOM
	local FRONT, BACK = Enum.NormalId.Front, Enum.NormalId.Back
	local GOLD, PINK = T.GOLD, T.PINK
	local TAU = math.pi * 2

	local function C(r: number, g: number, b: number): Color3
		return Color3.fromRGB(r, g, b)
	end

	------------------------------------------------------------ shared builders
	-- The layers every aura has: the dark pool and bright ground, the
	-- shimmer shell and glow skin, body energy, a light at the feet.
	local function base(rig, p: string, o)
		T.grounds(rig, p .. "_pool", p .. "_ground", o.dark, o.bright, o.darkSize or 14, o.brightSize or 10)
		T.shell(rig, p .. "_mote", p .. "_glow", o.colour, o.shell or 9)
		T.bodyEnergy(rig, p .. "_glow", o.colour)
		local foot = holder(rig, "Foot", Vector3.new(3, 0.2, 3))
		table.insert(rig.followers, { part = foot, offset = CFrame.new(0, -rig.feet + 0.3, 0) })
		T.light(rig, foot, o.light or o.colour, o.range or 15, 1)
		return foot
	end

	-- A ring waving out from the feet every `period` seconds.
	local function wave(rig, tex: string, period: number, reach: number, colours: { Color3 }, lift: number?)
		local w, imgs = disc(rig, "Wave", 1, tex, colours[1], 1)
		table.insert(rig.steps, function(t: number, cf: CFrame)
			local k = (t % period) / (period * 0.6)
			local s = 2 + reach * math.clamp(k, 0, 1) ^ 0.6
			w.Size = Vector3.new(s, 0.02, s)
			w.CFrame = cf * CFrame.new(0, -rig.feet + (lift or 0.2), 0)
			local c = colours[math.floor(t / period) % #colours + 1]
			for _, img in imgs do
				img.ImageColor3 = c
				img.ImageTransparency = if k > 1 then 1 else 0.1 + 0.9 * k
			end
		end)
		return w
	end

	-- Energy drawn as a tinted camera-facing image (marked Glow).
	local function glow(rig, name: string, tex: string, size: number, colour: Color3, tr: number?)
		local p, img = sprite(rig, name, tex, Vector2.new(size, size), true)
		p:SetAttribute("Glow", true)
		if img then
			img.ImageColor3 = colour
			img.ImageTransparency = tr or 0
		end
		return p, img
	end

	-- A real object drawn in colour (white tint).
	local function solid(rig, name: string, tex: string, w: number, h: number?)
		return sprite(rig, name, tex, Vector2.new(w, h or w), true)
	end

	local function resize(p: Instance, w: number, h: number?)
		local bb = p:FindFirstChild("Sprite")
		if bb then
			bb.Size = UDim2.new(w, 0, h or w, 0)
		end
	end

	-- Sparkle flashes popping in a sphere round you.
	local function sparkle(rig, tex: string, colour: Color3, rate: number, size: number?)
		local h = holder(rig, "Sparkles", Vector3.new(7, 7, 7))
		table.insert(rig.followers, { part = h, offset = CFrame.new(0, 1.5, 0) })
		emitter(rig, h, "Sparkle", {
			texture = tex,
			color = hot(colour),
			size = seq({ { 0, 0 }, { 0.3, size or 1.4 }, { 1, 0 } }),
			transparency = NumberSequence.new(0.1),
			rate = rate,
			life = { 0.25, 0.4 },
			speed = { 0.01, 0.02 },
			emission = 0.8,
			brightness = 2.5,
			shape = SPHERE,
			volume = true,
		}, true)
		return h
	end

	-- Motes rising from the feet.
	local function rising(rig, foot, name: string, tex: string, colour: Color3, rate: number, size: number?)
		return emitter(rig, foot, name, {
			texture = tex,
			color = hot(colour),
			size = seq({ { 0, 0 }, { 0.3, size or 0.6 }, { 1, 0 } }),
			rate = rate,
			life = { 1.4, 2 },
			speed = { 2.5, 4 },
			spread = 8,
			emission = 0.8,
			brightness = 2.2,
			shape = CYLINDER,
		}, true)
	end

	-- A holder that follows you at an offset.
	local function follower(rig, name: string, offset: CFrame, size: Vector3?)
		local h = holder(rig, name, size)
		table.insert(rig.followers, { part = h, offset = offset })
		return h
	end

	-- Builds flare pieces with the toolkit, then hands them to the flare's
	-- folder (so they clear with it and the steady lists never hold them).
	local function flarePieces(rig, f: Instance, fn: () -> ...any): ...any
		local n = {
			parts = #rig.parts,
			sprites = #rig.sprites,
			beams = #rig.beams,
			trails = #rig.trails,
			emitters = #rig.emitters,
		}
		local out = table.pack(fn())
		for i = #rig.parts, n.parts + 1, -1 do
			rig.parts[i].Parent = f
			table.remove(rig.parts, i)
		end
		for _, k in { "sprites", "beams", "trails", "emitters" } do
			while #rig[k] > n[k] do
				table.remove(rig[k])
			end
		end
		return table.unpack(out, 1, out.n)
	end

	-- A flat ring growing across the floor during a flare: set(q, at, reach).
	local function expander(rig, f: Instance, name: string, tex: string, colour: Color3)
		local p, imgs = flarePieces(rig, f, function()
			return disc(rig, name, 1, tex, colour, 1)
		end)
		return function(q: number, at: CFrame, reach: number)
			local s = 1 + reach * q ^ 0.6
			p.Size = Vector3.new(s, 0.02, s)
			p.CFrame = at
			for _, img in imgs do
				img.ImageTransparency = if q <= 0 or q >= 1 then 1 else 0.05 + 0.95 * q
			end
		end
	end

	local function feetOf(rig, cf: CFrame, lift: number?): CFrame
		return cf * CFrame.new(0, -rig.feet + (lift or 0.3), 0)
	end

	-- The camera's right, flattened (for shapes drawn in the plane you see).
	local function camRight(cf: CFrame): Vector3
		local cam = workspace.CurrentCamera
		if cam then
			local look = cf.Position - cam.CFrame.Position
			local flat = Vector3.new(look.X, 0, look.Z)
			if flat.Magnitude > 0.01 then
				flat = flat.Unit
				return Vector3.new(-flat.Z, 0, flat.X)
			end
		end
		return Vector3.new(1, 0, 0)
	end

	------------------------------------------------------------ Spotlight (Common)
	-- A warm stage light pours down on you from a lamp overhead, dust drifting
	-- in the beam. Flare: the light snaps bright, sweeps round, a ring rolls out.
	P.spotlight = "spt_"
	Designs.spotlight = function(rig)
		local WARM = C(255, 226, 160)
		base(
			rig,
			"spt",
			{ dark = C(55, 30, 8), bright = WARM, colour = WARM, darkSize = 13, brightSize = 9, shell = 8 }
		)
		local top = holder(rig, "LampTop")
		local bottom = holder(rig, "LampFoot")
		local cone = T.beam(rig, "Cone", top, bottom, "spt_cone", {
			width = 1.2,
			width1 = 8,
			length = 14,
			speed = -0.4,
			color = WARM,
			transparency = 0.55,
			emission = 0.5,
			brightness = 1.4,
		})
		if cone then
			cone.Transparency = NumberSequence.new(0.8, 0.45)
		end
		local dust = follower(rig, "Dust", CFrame.new(0, 6, 0), Vector3.new(4, 0.2, 4))
		emitter(rig, dust, "Dust", {
			texture = "spt_mote",
			color = WARM,
			size = seq({ { 0, 0 }, { 0.5, 0.35 }, { 1, 0 } }),
			transparency = seq({ { 0, 1 }, { 0.3, 0.3 }, { 1, 1 } }),
			rate = 14,
			life = { 2.5, 3.5 },
			speed = { 0.6, 1.2 },
			spread = 25,
			direction = BOTTOM,
			emission = 0.8,
			brightness = 2,
			shape = DISC,
			volume = true,
		}, true)
		local lamp, lampImg = glow(rig, "Lamp", "spt_glow", 3.2, WARM, 0.2)
		sparkle(rig, "spt_mote", WARM, 3, 1.1)
		wave(rig, "spt_ground", 3.4, 10, { WARM }, 0.25)
		local sweep, bright = 0, 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local a = t * 0.4
			top.CFrame = cf
				* CFrame.new(
					math.cos(a) * 1.2 + math.cos(t * 1.7) * sweep * 9,
					14,
					math.sin(a) * 1.2 + math.sin(t * 1.7) * sweep * 9
				)
			lamp.CFrame = top.CFrame
			bottom.CFrame = feetOf(rig, cf, 0.1)
			if cone then
				cone.Width1 = 8 + bright * 6
				cone.Brightness = 1.4 + bright
			end
			if lampImg then
				lampImg.ImageTransparency = 0.2 - bright * 0.2
			end
			sweep = math.max(0, sweep - dt * 0.5)
			bright = math.max(0, bright - dt * 0.6)
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.4, function(f)
				local w = expander(rig, f, "FlareWave", "spt_ground", WARM)
				local fired = false
				return function(k, _dt, cf)
					bright = math.max(bright, span(k, 0, 0.15))
					sweep = math.max(sweep, span(k, 0.15, 0.5) * (1 - span(k, 0.85, 1)))
					w(span(k, 0.1, 0.9), feetOf(rig, cf), 22)
					if k > 0.1 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 3, 0), "spt_mote", WARM, 40, 14)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Confetti Drift (Common)
	-- A slow swirl of confetti round your feet in four colours, big flakes
	-- tumbling round you. Flare: a confetti cannon blast up from the floor.
	P.confetti_drift = "cft_"
	Designs.confetti_drift = function(rig)
		local COLS = { C(255, 90, 170), C(255, 215, 60), C(60, 210, 255), C(130, 230, 90) }
		base(rig, "cft", {
			dark = C(50, 10, 45),
			bright = C(255, 180, 220),
			colour = C(255, 140, 200),
			darkSize = 13,
			brightSize = 10,
			shell = 8,
		})
		local swirl = holder(rig, "Swirl", Vector3.new(7, 0.2, 7))
		for i, c in COLS do
			emitter(rig, swirl, "Confetti" .. i, {
				texture = "cft_piece",
				color = c,
				size = seq({ { 0, 0.35 }, { 1, 0.25 } }),
				transparency = seq({ { 0, 1 }, { 0.1, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
				rate = 7,
				life = { 2.2, 3 },
				speed = { 1.2, 2.2 },
				spread = 30,
				accel = Vector3.new(0, -0.6, 0),
				rotSpeed = 260,
				emission = 0.15,
				brightness = 1.4,
				shape = DISC,
			}, true)
		end
		local flakes = {}
		for i = 1, 6 do
			local p, img = glow(rig, "Flake" .. i, "cft_piece", 0.9, COLS[(i - 1) % 4 + 1], 0)
			table.insert(flakes, { p = p, img = img, ph = i })
		end
		sparkle(rig, "cft_mote", C(255, 230, 250), 4, 1)
		wave(rig, "cft_ground", 3, 9, COLS, 0.25)
		local spin = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			swirl.CFrame = feetOf(rig, cf, 0.6) * CFrame.Angles(0, t * (1.2 + spin * 6), 0)
			for _, fl in flakes do
				local a = t * (0.9 + spin * 4) + fl.ph * 1.05
				local u = (t * 0.25 + fl.ph * 0.37) % 1
				fl.p.CFrame = cf * CFrame.new(math.cos(a) * 3.3, -rig.feet + 0.8 + u * 4.5, math.sin(a) * 3.3)
				if fl.img then
					fl.img.Rotation = (t * 200 + fl.ph * 60) % 360
					fl.img.ImageTransparency = if u < 0.1 then 1 - u / 0.1 elseif u > 0.85 then (u - 0.85) / 0.15 else 0
				end
			end
			spin = math.max(0, spin - dt * 0.6)
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.4, function(f)
				local w = expander(rig, f, "FlareWave", "cft_ground", COLS[2])
				local fired = false
				return function(k, _dt, cf)
					spin = math.max(spin, span(k, 0, 0.2))
					w(span(k, 0.05, 0.8), feetOf(rig, cf), 20)
					if k > 0.05 and not fired then
						fired = true
						for _, c in COLS do
							T.burst(rig, f, feetOf(rig, cf, 0.5), {
								texture = "cft_piece",
								color = c,
								size = seq({ { 0, 0.6 }, { 1, 0.4 } }),
								transparency = seq({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }),
								rate = 0,
								life = { 1.6, 2.4 },
								speed = { 14, 24 },
								spread = 35,
								accel = Vector3.new(0, -14, 0),
								rotSpeed = 400,
								emission = 0.15,
								brightness = 1.4,
							}, 30)
						end
						T.blast(rig, f, cf, "cft_mote", C(255, 240, 250), 30, 10)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Neon Outline (Common)
	-- A buzzing neon tube traces your shape in the plane you see, flickering
	-- now and then. Flare: a second, bigger outline flickers on in pink.
	P.neon_outline = "neo_"
	Designs.neon_outline = function(rig)
		local CY, PK = C(40, 235, 255), C(255, 60, 200)
		base(rig, "neo", { dark = C(5, 20, 45), bright = CY, colour = CY, darkSize = 13, brightSize = 10, shell = 8 })
		-- points round the silhouette: x to the side, y up from the feet
		local SHAPE = {
			{ 0, 5.9 },
			{ 1.1, 5.4 },
			{ 2.4, 4.5 },
			{ 2.4, 2.5 },
			{ 1.4, 2.2 },
			{ 1.3, 0.05 },
			{ -1.3, 0.05 },
			{ -1.4, 2.2 },
			{ -2.4, 2.5 },
			{ -2.4, 4.5 },
			{ -1.1, 5.4 },
		}
		local function loop(name: string, colour: Color3, scale: number)
			local pts, beams = {}, {}
			for i = 1, #SHAPE do
				pts[i] = holder(rig, name .. "Pt" .. i)
			end
			for i = 1, #SHAPE do
				beams[i] = T.beam(rig, name .. i, pts[i], pts[i % #SHAPE + 1], "neo_tube", {
					width = 0.35,
					length = 3,
					speed = 2,
					color = colour,
					transparency = 0.05,
					emission = 0.6,
					brightness = 2,
				})
			end
			return { pts = pts, beams = beams, scale = scale }
		end
		local inner = loop("Outline", CY, 1)
		local outer = loop("Outer", PK, 1.3)
		local buzz = follower(rig, "Buzz", CFrame.new(0, 0.6, 0), Vector3.new(4, 6, 1))
		emitter(rig, buzz, "Buzz", {
			texture = "neo_mote",
			color = hot(CY),
			size = seq({ { 0, 0.4 }, { 1, 0 } }),
			rate = 16,
			life = { 0.3, 0.6 },
			speed = { 0.5, 1.5 },
			spread = 180,
			emission = 0.8,
			brightness = 2.4,
			shape = Enum.ParticleEmitterShape.Box,
		}, true)
		sparkle(rig, "neo_mote", CY, 4, 1)
		wave(rig, "neo_ground", 2.8, 10, { CY, PK }, 0.25)
		local double = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local right = camRight(cf)
			local foot = cf.Position + Vector3.new(0, -rig.feet, 0)
			local flick = if (t * 1.3) % 1 < 0.06 and (t * 17) % 1 < 0.5 then 0.7 else 0.05
			for _, L in { inner, outer } do
				local s = L.scale + (if L == outer then double * 0.2 else 0)
				for i, pt in L.pts do
					local sx, sy = SHAPE[i][1] * s, 0.05 + SHAPE[i][2] * (1 + (s - 1) * 0.45)
					pt.CFrame = CFrame.new(foot + right * sx + Vector3.new(0, sy, 0))
				end
			end
			for _, b in inner.beams do
				if b then
					b.Transparency = NumberSequence.new(flick)
					b.Width0, b.Width1 = 0.35 + double * 0.25, 0.35 + double * 0.25
				end
			end
			local on = if double > 0 then (if (t * 11) % 1 < 0.25 then 0.5 else 0.05) else 0.85
			for _, b in outer.beams do
				if b then
					b.Transparency = NumberSequence.new(on)
				end
			end
			double = math.max(0, double - dt * 0.5)
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.4, function(f)
				local w = expander(rig, f, "FlareWave", "neo_ground", PK)
				local fired = false
				return function(k, _dt, cf)
					double = math.max(double, span(k, 0, 0.1))
					w(span(k, 0.2, 0.9), feetOf(rig, cf), 20)
					if k > 0.2 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 1, 0), "neo_mote", PK, 50, 12)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Bubble Pop (Common)
	-- Candy bubbles float up round you and pop; three big bubbles bob along.
	-- Flare: a ring of bubbles swells out round you and bursts all at once.
	P.bubble_pop = "bub_"
	Designs.bubble_pop = function(rig)
		local PK, BL = C(255, 130, 210), C(120, 200, 255)
		local foot = base(rig, "bub", {
			dark = C(45, 15, 60),
			bright = C(255, 170, 230),
			colour = PK,
			darkSize = 13,
			brightSize = 10,
			shell = 8,
		})
		emitter(rig, foot, "Bubbles", {
			texture = "bub_bubble",
			color = ColorSequence.new(PK, BL),
			size = seq({ { 0, 0.3 }, { 0.8, 1.1 }, { 1, 1.3 } }),
			transparency = seq({ { 0, 1 }, { 0.1, 0.1 }, { 0.85, 0.15 }, { 1, 1 } }),
			rate = 9,
			life = { 2, 2.8 },
			speed = { 1.5, 2.5 },
			spread = 12,
			emission = 0.25,
			brightness = 1.4,
			shape = CYLINDER,
			rotSpeed = 20,
		}, true)
		sparkle(rig, "bub_mote", C(255, 230, 250), 6, 1.2)
		local big = {}
		for i = 1, 3 do
			local p = solid(rig, "BigBubble" .. i, "bub_bubble", 2.2)
			table.insert(big, { p = p, ph = i * 2.09 })
		end
		wave(rig, "bub_ground", 3.2, 9, { PK, BL }, 0.25)
		rig.step = function(t: number, _dt: number, cf: CFrame)
			for _, b in big do
				local a = t * 0.5 + b.ph
				b.p.CFrame = cf * CFrame.new(math.cos(a) * 3, 1.2 + math.sin(t * 1.3 + b.ph) * 1.4, math.sin(a) * 3)
				resize(b.p, 2.2 + math.sin(t * 2.2 + b.ph) * 0.15)
			end
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.4, function(f)
				local ring = {}
				for i = 1, 12 do
					local p = flarePieces(rig, f, function()
						return solid(rig, "FlareBubble" .. i, "bub_bubble", 1.6)
					end)
					ring[i] = { p = p, a = (i - 1) / 12 * TAU, popped = false }
				end
				local w = expander(rig, f, "FlareWave", "bub_ground", PK)
				return function(k, _dt, cf)
					local q = span(k, 0, 0.55)
					for _, b in ring do
						local r = 1 + q * 8
						b.p.CFrame = cf * CFrame.new(math.cos(b.a) * r, 0.5 + q * 1.5, math.sin(b.a) * r)
						resize(b.p, 1.2 + q * 1.6)
						if k > 0.6 and not b.popped then
							b.popped = true
							resize(b.p, 0)
							T.burst(rig, f, b.p.CFrame, {
								texture = "bub_mote",
								color = hot(PK),
								size = seq({ { 0, 0.8 }, { 1, 0 } }),
								rate = 0,
								life = { 0.3, 0.5 },
								speed = { 6, 10 },
								spread = 180,
								emission = 0.8,
								brightness = 2.4,
							}, 10)
						end
					end
					w(span(k, 0.6, 1), feetOf(rig, cf), 20)
				end
			end)
		end
	end

	------------------------------------------------------------ Marquee (Uncommon)
	-- Two rings of marquee bulbs orbit you, the light chasing round them.
	-- Flare: the bulbs race round, the ring swells and every bulb flashes gold.
	P.marquee = "mrq_"
	Designs.marquee = function(rig)
		local BULB, RED = C(255, 220, 120), C(255, 70, 90)
		base(
			rig,
			"mrq",
			{ dark = C(60, 10, 20), bright = C(255, 200, 120), colour = BULB, darkSize = 14, brightSize = 10 }
		)
		local rings = {
			{ n = 16, r = 3.4, y = -0.6, tilt = 0.12, speed = 0.8, size = 0.9, bulbs = {} },
			{ n = 12, r = 2.3, y = 2.4, tilt = -0.25, speed = -1.2, size = 0.7, bulbs = {} },
		}
		for ri, ring in rings do
			for k = 1, ring.n do
				local p, img = glow(rig, "Bulb" .. ri .. "_" .. k, "mrq_bulb", ring.size, BULB, 0)
				table.insert(ring.bulbs, { p = p, img = img, k = k })
			end
		end
		sparkle(rig, "mrq_mote", BULB, 5, 1.2)
		wave(rig, "mrq_ground", 2.6, 10, { BULB, RED }, 0.25)
		local race = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			for _, ring in rings do
				local spin = t * ring.speed * (1 + race * 4)
				local r = ring.r + race * 2.5
				local centre = cf * CFrame.new(0, ring.y, 0) * CFrame.Angles(ring.tilt, 0, 0)
				local chase = math.floor(t * 8 * (1 + race * 3))
				for _, b in ring.bulbs do
					local a = (b.k - 1) / ring.n * TAU + spin
					b.p.CFrame = centre * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)
					if b.img then
						local lit = (b.k + chase) % 4 == 0
						b.img.ImageColor3 = if race > 0.3 then GOLD elseif b.k % 2 == 0 then RED else BULB
						b.img.ImageTransparency = if race > 0.3
							then (if (t * 12) % 1 < 0.5 then 0 else 0.3)
							elseif lit then 0
							else 0.55
					end
				end
			end
			race = math.max(0, race - dt * 0.6)
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.4, function(f)
				local w = expander(rig, f, "FlareWave", "mrq_ground", GOLD)
				local fired = false
				return function(k, _dt, cf)
					race = math.max(race, span(k, 0, 0.3))
					w(span(k, 0.35, 1), feetOf(rig, cf), 20)
					if k > 0.35 and not fired then
						fired = true
						T.blast(rig, f, cf, "mrq_mote", GOLD, 60, 14)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Ticker Tape (Uncommon)
	-- Streamers of tape spiral up round you; paper bits flutter down.
	-- Flare: a storm of ticker tape bursts upward, the streamers shooting high.
	P.ticker_tape = "tkt_"
	Designs.ticker_tape = function(rig)
		local COLS = { GOLD, C(255, 255, 255), C(255, 90, 160), C(70, 200, 255) }
		local foot = base(rig, "tkt", {
			dark = C(40, 30, 10),
			bright = C(255, 230, 150),
			colour = C(255, 220, 120),
			darkSize = 14,
			brightSize = 10,
		})
		local heads = {}
		for i = 1, 4 do
			local h = holder(rig, "Streamer" .. i)
			local tr = T.trail(rig, h, "tkt_tape", COLS[i], 0.55)
			if tr then
				tr.Lifetime = 0.9
				tr.LightEmission = 0.3
			end
			table.insert(heads, { h = h, tr = tr, ph = (i - 1) / 4 })
		end
		local paper = follower(rig, "Paper", CFrame.new(0, 7, 0), Vector3.new(6, 0.2, 6))
		emitter(rig, paper, "Paper", {
			texture = "tkt_mote",
			color = ColorSequence.new(C(255, 240, 200), C(255, 160, 210)),
			size = NumberSequence.new(0.35),
			transparency = seq({ { 0, 1 }, { 0.1, 0 }, { 0.85, 0 }, { 1, 1 } }),
			rate = 10,
			life = { 2.5, 3.5 },
			speed = { 1, 2 },
			spread = 30,
			direction = BOTTOM,
			rotSpeed = 300,
			emission = 0.2,
			brightness = 1.4,
			shape = DISC,
			volume = true,
		}, true)
		rising(rig, foot, "Glints", "tkt_mote", GOLD, 6, 0.4)
		sparkle(rig, "tkt_mote", GOLD, 3, 1)
		wave(rig, "tkt_ground", 3, 9, COLS, 0.25)
		local storm = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			for _, s in heads do
				local u = (t * (0.4 + storm * 1.2) + s.ph) % 1
				local a = u * TAU * 2 + s.ph * TAU
				local r = 2.6 - u * 0.8
				s.h.CFrame = cf * CFrame.new(math.cos(a) * r, -rig.feet + 0.4 + u * (7 + storm * 10), math.sin(a) * r)
				if s.tr then
					s.tr.Enabled = u > 0.04 and u < 0.97 -- (no streak back down)
				end
			end
			storm = math.max(0, storm - dt * 0.6)
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.4, function(f)
				local w = expander(rig, f, "FlareWave", "tkt_ground", GOLD)
				local fired = false
				return function(k, _dt, cf)
					storm = math.max(storm, span(k, 0, 0.2))
					w(span(k, 0.05, 0.8), feetOf(rig, cf), 18)
					if k > 0.05 and not fired then
						fired = true
						for _, c in COLS do
							T.burst(rig, f, feetOf(rig, cf, 0.5), {
								texture = "tkt_mote",
								color = c,
								size = NumberSequence.new(0.6),
								transparency = seq({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }),
								rate = 0,
								life = { 1.8, 2.6 },
								speed = { 16, 26 },
								spread = 25,
								accel = Vector3.new(0, -10, 0),
								rotSpeed = 500,
								emission = 0.2,
								brightness = 1.4,
							}, 26)
						end
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Alphabet Orbit (Uncommon)
	-- Glowing letters orbit you on tilted paths, fading in and out as if
	-- spelling and unspelling. Flare: they snap into W-O-R-D over your head.
	P.alphabet_orbit = "abc_"
	Designs.alphabet_orbit = function(rig)
		local B = T.BAND
		local LETTERS = {
			{ "abc_w", B.cold },
			{ "abc_o", B.warm },
			{ "abc_r", B.hot },
			{ "abc_d", GOLD },
			{ "abc_mote", PINK },
		}
		local foot = base(rig, "abc", {
			dark = C(20, 15, 60),
			bright = C(190, 200, 255),
			colour = C(160, 180, 255),
			darkSize = 14,
			brightSize = 11,
		})
		local letters = {}
		for i, l in LETTERS do
			local p, img = glow(rig, "Letter" .. i, l[1], 1.5, l[2], 0)
			table.insert(letters, { p = p, img = img, i = i, tilt = (i - 3) * 0.3, speed = 0.7 + i * 0.12 })
		end
		rising(rig, foot, "Glyphs", "abc_mote", C(200, 210, 255), 5, 0.5)
		sparkle(rig, "abc_glow", C(200, 210, 255), 4, 1)
		wave(rig, "abc_ground", 3.4, 10, { B.cold, B.warm, B.hot, GOLD }, 0.25)
		local snap = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local right = camRight(cf)
			for _, l in letters do
				local a = t * l.speed + l.i * 1.26
				local orbit = cf
					* CFrame.new(0, 0.6, 0)
					* CFrame.Angles(l.tilt, 0, 0)
					* CFrame.new(math.cos(a) * 3.3, 0, math.sin(a) * 3.3)
				local word = CFrame.new(cf.Position + Vector3.new(0, 4.2, 0) + right * ((math.min(l.i, 4) - 2.5) * 1.7))
				if l.i == 5 then
					word = CFrame.new(cf.Position + Vector3.new(0, 6, 0))
				end
				l.p.CFrame = orbit:Lerp(word, snap)
				resize(l.p, 1.5 + snap * 0.8)
				if l.img then
					local fade = math.abs(math.sin(t * 0.6 + l.i))
					l.img.ImageTransparency = (1 - snap) * (if fade < 0.2 then 0.6 else 0)
						+ (if l.i == 5 then snap else 0)
				end
			end
			snap = math.max(0, snap - dt * 0.9)
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.4, function(f)
				local w = expander(rig, f, "FlareWave", "abc_ground", GOLD)
				local fired = false
				return function(k, _dt, cf)
					snap = math.max(snap, span(k, 0, 0.25) * (1 - span(k, 0.8, 1)))
					w(span(k, 0.3, 1), feetOf(rig, cf), 18)
					if k > 0.3 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 4.2, 0), "abc_glow", GOLD, 50, 12)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Soundwave (Rare)
	-- Rings of sound pulse out from your waist to a beat, a ring of equalizer
	-- bars bounces round your feet, notes float up. Flare: the bass drop: the
	-- bars and rings suck in to nothing, then a shockwave crosses the floor.
	P.soundwave = "snd_"
	Designs.soundwave = function(rig)
		local CY, MAG = C(80, 220, 255), C(200, 90, 255)
		local BEAT = 0.5
		local foot =
			base(rig, "snd", { dark = C(15, 10, 50), bright = CY, colour = CY, darkSize = 15, brightSize = 11 })
		local rings = {}
		for i = 1, 4 do
			local p, imgs = disc(rig, "Beat" .. i, 2, "snd_ring", CY, 1)
			rings[i] = { p = p, imgs = imgs, i = i }
		end
		local bars = {}
		for i = 1, 10 do
			local a, b = holder(rig, "BarFoot" .. i), holder(rig, "BarTop" .. i)
			local bm = T.beam(rig, "Bar" .. i, a, b, "snd_glow", {
				width = 0.55,
				length = 4,
				speed = 0,
				color = if i % 2 == 0 then MAG else CY,
				transparency = 0.15,
				emission = 0.6,
				brightness = 1.8,
			})
			if bm then
				bm.TextureMode = Enum.TextureMode.Stretch
			end
			bars[i] = { a = a, b = b, i = i }
		end
		emitter(rig, foot, "Notes", {
			texture = "snd_mote",
			color = ColorSequence.new(CY, MAG),
			size = seq({ { 0, 0 }, { 0.2, 0.7 }, { 1, 0.4 } }),
			transparency = seq({ { 0, 1 }, { 0.15, 0 }, { 0.8, 0.2 }, { 1, 1 } }),
			rate = 6,
			life = { 1.8, 2.4 },
			speed = { 2, 3 },
			spread = 20,
			rotSpeed = 30,
			emission = 0.6,
			brightness = 1.8,
			shape = CYLINDER,
		}, true)
		sparkle(rig, "snd_mote", CY, 3, 1)
		wave(rig, "snd_ground", 2, 12, { CY, MAG }, 0.25)
		local drop = 0 -- 0..1: everything pulled in before the shockwave
		rig.step = function(t: number, _dt: number, cf: CFrame)
			local beat = (t % BEAT) / BEAT
			local kick = (1 - beat) ^ 3
			for _, r in rings do
				local u = ((t / BEAT + (r.i - 1)) % 4) / 4
				local s = (2 + u * 12) * (1 - drop)
				r.p.Size = Vector3.new(s, 0.02, s)
				r.p.CFrame = cf * CFrame.new(0, 0.2, 0)
				for _, img in r.imgs do
					img.ImageColor3 = if r.i % 2 == 0 then MAG else CY
					img.ImageTransparency = 0.05 + 0.95 * u
				end
			end
			for _, b in bars do
				local a = (b.i - 1) / 10 * TAU + t * 0.3
				local h = (0.4 + 2.6 * math.abs(math.sin(t * 3.1 + b.i * 1.7)) * (0.5 + 0.5 * kick)) * (1 - drop)
				local at = cf * CFrame.new(math.cos(a) * 2.9, -rig.feet + 0.15, math.sin(a) * 2.9)
				b.a.CFrame = at
				b.b.CFrame = at * CFrame.new(0, h + 0.05, 0)
			end
			if rig.light then
				rig.light.Brightness = 0.6 + 0.6 * kick
			end
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.4, function(f)
				local w1 = expander(rig, f, "Shock1", "snd_ring", CY)
				local w2 = expander(rig, f, "Shock2", "snd_ground", MAG)
				local fired = false
				return function(k, _dt, cf)
					drop = span(k, 0, 0.35) * (1 - span(k, 0.42, 0.7))
					w1(span(k, 0.4, 0.9), feetOf(rig, cf), 34)
					w2(span(k, 0.45, 1), feetOf(rig, cf, 0.35), 26)
					if k > 0.4 and not fired then
						fired = true
						T.blast(rig, f, cf, "snd_mote", CY, 60, 18)
						T.shake(rig, 0.5, 0.8)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Crystal Facets (Rare)
	-- Faceted crystals turn round you on two tilted orbits, catching light;
	-- light is drawn into your chest. Flare: the crystals fly out and shatter
	-- into sparkles, then re-form round you.
	P.crystal_facets = "cry_"
	Designs.crystal_facets = function(rig)
		local ICE, LIL = C(140, 220, 255), C(200, 150, 255)
		base(rig, "cry", { dark = C(10, 25, 60), bright = ICE, colour = ICE, darkSize = 15, brightSize = 11 })
		local crystals = {}
		for i = 1, 8 do
			local p, img = solid(rig, "Crystal" .. i, "cry_crystal", 1.1, 2.2)
			table.insert(crystals, { p = p, img = img, i = i, ring = if i <= 5 then 1 else 2 })
		end
		local heart = follower(rig, "Heart", CFrame.new(0, 0.5, 0))
		T.pullIn(rig, heart, "cry_mote", ICE, C(255, 255, 255), 18)
		sparkle(rig, "cry_mote", ICE, 8, 1.3)
		local glints = follower(rig, "GlintRing", CFrame.new(0, 0.4, 0), Vector3.new(7, 0.2, 7))
		emitter(rig, glints, "Glints", {
			texture = "cry_glow",
			color = LIL,
			size = seq({ { 0, 0.2 }, { 0.5, 0.9 }, { 1, 0 } }),
			rate = 8,
			life = { 0.8, 1.2 },
			speed = { 0.3, 0.6 },
			emission = 0.6,
			brightness = 1.8,
			shape = DISC,
		}, true)
		wave(rig, "cry_ground", 3, 11, { ICE, LIL }, 0.25)
		local out, gone = 0, 0
		rig.step = function(t: number, _dt: number, cf: CFrame)
			for _, c in crystals do
				local n = if c.ring == 1 then 5 else 3
				local idx = if c.ring == 1 then c.i else c.i - 5
				local a = (idx - 1) / n * TAU + t * (if c.ring == 1 then 0.6 else -0.9)
				local r = (if c.ring == 1 then 3.2 else 2.2) + out * 11
				local y = (if c.ring == 1 then 0 else 2.6) + math.sin(t * 1.5 + c.i) * 0.3
				local centre = cf * CFrame.Angles(if c.ring == 1 then 0.15 else -0.3, 0, 0)
				c.p.CFrame = centre * CFrame.new(math.cos(a) * r, y, math.sin(a) * r)
				if c.img then
					c.img.Rotation = math.sin(t * 1.2 + c.i) * 15
					c.img.ImageTransparency = gone
				end
			end
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.4, function(f)
				local w = expander(rig, f, "FlareWave", "cry_ground", ICE)
				local fired = false
				return function(k, _dt, cf)
					out = span(k, 0, 0.3) * (1 - span(k, 0.55, 0.9))
					gone = span(k, 0.25, 0.35) * (1 - span(k, 0.55, 0.85))
					w(span(k, 0.3, 1), feetOf(rig, cf), 22)
					if k > 0.3 and not fired then
						fired = true
						for _, c in crystals do
							T.burst(rig, f, c.p.CFrame, {
								texture = "cry_mote",
								color = hot(ICE),
								size = seq({ { 0, 0.9 }, { 1, 0 } }),
								rate = 0,
								life = { 0.4, 0.7 },
								speed = { 4, 9 },
								spread = 180,
								emission = 0.8,
								brightness = 2.4,
							}, 12)
						end
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Firework Fountain (Rare)
	-- A fountain of sparks rises behind you; small fireworks pop overhead.
	-- Flare: three rockets launch and burst in a crown overhead.
	P.firework_fountain = "fwk_"
	Designs.firework_fountain = function(rig)
		local COLS = { C(255, 80, 80), GOLD, C(90, 160, 255), C(110, 230, 120) }
		base(rig, "fwk", {
			dark = C(40, 15, 10),
			bright = C(255, 200, 120),
			colour = C(255, 170, 80),
			darkSize = 14,
			brightSize = 10,
		})
		local fountain = follower(rig, "Fountain", CFrame.new(0, -rig.feet + 0.3, 1.2), Vector3.new(1, 0.2, 1))
		emitter(rig, fountain, "Fountain", {
			texture = "fwk_mote",
			color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, C(255, 255, 255)),
				ColorSequenceKeypoint.new(0.3, GOLD),
				ColorSequenceKeypoint.new(1, C(255, 90, 60)),
			}),
			size = seq({ { 0, 0.5 }, { 1, 0.1 } }),
			rate = 45,
			life = { 1, 1.4 },
			speed = { 12, 16 },
			spread = 12,
			accel = Vector3.new(0, -18, 0),
			emission = 0.8,
			brightness = 2.4,
		}, true)
		local pops = {}
		for i = 1, 3 do
			local p, img = glow(rig, "Pop" .. i, "fwk_burst", 1, COLS[i], 1)
			pops[i] = { p = p, img = img, ph = (i - 1) / 3 }
		end
		sparkle(rig, "fwk_mote", GOLD, 4, 1.2)
		wave(rig, "fwk_ground", 3, 10, COLS, 0.25)
		rig.step = function(t: number, _dt: number, cf: CFrame)
			for i, p in pops do
				local period = 1.6
				local u = ((t / period) + p.ph) % 1
				local n = math.floor(t / period + p.ph)
				local a = n * 2.4 + i
				p.p.CFrame = cf * CFrame.new(math.cos(a) * 2.5, 6.5 + (n % 3) * 0.8, math.sin(a) * 2.5)
				resize(p.p, 0.5 + 4.5 * math.min(u / 0.4, 1) ^ 0.5)
				if p.img then
					p.img.ImageColor3 = COLS[(n + i) % 4 + 1]
					p.img.ImageTransparency = if u < 0.4 then 0.05 else math.min(1, 0.05 + (u - 0.4) * 2.5)
				end
			end
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.6, function(f)
				local rockets = {}
				for i = 1, 3 do
					local h, bloom, bloomImg = flarePieces(rig, f, function()
						local h = holder(rig, "Rocket" .. i)
						emitter(rig, h, "Sparks", {
							texture = "fwk_mote",
							color = hot(GOLD),
							size = seq({ { 0, 0.6 }, { 1, 0 } }),
							rate = 60,
							life = { 0.3, 0.5 },
							speed = { 2, 4 },
							spread = 20,
							direction = BOTTOM,
							emission = 0.8,
							brightness = 2.4,
						})
						local b, bi = glow(rig, "Bloom" .. i, "fwk_burst", 1, COLS[i], 1)
						return h, b, bi
					end)
					rockets[i] =
						{ h = h, bloom = bloom, img = bloomImg, at = 0.12 * (i - 1), x = (i - 2) * 4, done = false }
				end
				local w = expander(rig, f, "FlareWave", "fwk_ground", GOLD)
				return function(k, _dt, cf)
					for i, r in rockets do
						local up = span(k, r.at, r.at + 0.3)
						local top = cf * CFrame.new(r.x, 18 + i, (i - 2) * 1.5)
						r.h.CFrame = feetOf(rig, cf):Lerp(top, up ^ 0.7)
						local e = r.h:FindFirstChildOfClass("ParticleEmitter")
						if e then
							e.Enabled = up > 0 and up < 1
						end
						local q = span(k, r.at + 0.3, r.at + 0.75)
						r.bloom.CFrame = top
						resize(r.bloom, 1 + 14 * q ^ 0.5)
						if r.img then
							r.img.ImageTransparency = if q <= 0 then 1 else 0.05 + 0.95 * q
						end
						if q > 0 and not r.done then
							r.done = true
							T.burst(rig, f, top, {
								texture = "fwk_mote",
								color = hot(COLS[i]),
								size = seq({ { 0, 0.9 }, { 1, 0 } }),
								rate = 0,
								life = { 0.9, 1.3 },
								speed = { 10, 16 },
								spread = 180,
								accel = Vector3.new(0, -8, 0),
								emission = 0.8,
								brightness = 2.4,
							}, 50)
							T.shake(rig, 0.2, 0.3)
						end
					end
					w(span(k, 0.4, 1), feetOf(rig, cf), 20)
				end
			end)
		end
	end

	------------------------------------------------------------ Starburst (Epic)
	-- A turning star of light blazes behind you, rays wheeling out from it,
	-- light drawn into its heart. Flare: the star swells and its rays stretch
	-- out across the room, sweeping round.
	P.starburst = "stb_"
	Designs.starburst = function(rig)
		local STAR, ORANGE = C(255, 230, 120), C(255, 150, 60)
		local foot =
			base(rig, "stb", { dark = C(60, 25, 0), bright = STAR, colour = STAR, darkSize = 15, brightSize = 11 })
		local star, starImg = glow(rig, "Star", "stb_star", 7, STAR, 0.1)
		local inner, innerImg = glow(rig, "StarCore", "stb_star", 4.5, ORANGE, 0.1)
		local heart = holder(rig, "StarHeart")
		T.pullIn(rig, heart, "stb_mote", C(255, 255, 255), STAR, 22)
		local tips, rays = {}, {}
		for i = 1, 8 do
			tips[i] = holder(rig, "RayTip" .. i)
			rays[i] = T.beam(rig, "Ray" .. i, heart, tips[i], "stb_ray", {
				width = 1,
				width1 = 0.1,
				length = 6,
				speed = 0,
				color = if i % 2 == 0 then ORANGE else STAR,
				transparency = 0.2,
				emission = 0.6,
				brightness = 1.8,
			})
			if rays[i] then
				rays[i].TextureMode = Enum.TextureMode.Stretch
			end
		end
		rising(rig, foot, "Embers", "stb_mote", STAR, 10, 0.5)
		sparkle(rig, "stb_mote", STAR, 6, 1.5)
		wave(rig, "stb_ground", 2.8, 12, { STAR, ORANGE }, 0.25)
		local swell = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local back = cf * CFrame.new(0, 2.2, 0.9)
			star.CFrame = back
			inner.CFrame = back
			heart.CFrame = back
			if starImg then
				starImg.Rotation = (t * 15) % 360
				resize(star, 7 * (1 + swell * 0.8))
			end
			if innerImg then
				innerImg.Rotation = (-t * 25) % 360
			end
			for i, tip in tips do
				local a = (i - 1) / 8 * TAU + t * (0.3 + swell * 2)
				local len = (if i % 2 == 0 then 4.5 else 6) * (1 + math.sin(t * 2 + i) * 0.1) + swell * 26
				tip.CFrame = back * CFrame.new(math.cos(a) * len, math.sin(a) * len, 0.2)
				local r = rays[i]
				if r then
					r.Width0 = 1 + swell * 1.5
				end
			end
			swell = math.max(0, swell - dt * 0.6)
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.4, function(f)
				local w = expander(rig, f, "FlareWave", "stb_ground", STAR)
				local fired = false
				return function(k, _dt, cf)
					swell = math.max(swell, span(k, 0.1, 0.4))
					w(span(k, 0.3, 1), feetOf(rig, cf), 26)
					if k > 0.3 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 2.2, 0.9), "stb_mote", STAR, 80, 20)
						T.shake(rig, 0.4, 0.5)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Storm Cell (Epic)
	-- A small thundercloud churns over your head, rain falling, lightning
	-- forking down round you now and then. Flare: a lightning strike lands at
	-- your feet from high above, with a flash and a shockwave.
	P.storm_cell = "stc_"
	Designs.storm_cell = function(rig)
		local CLOUD, BOLT = C(80, 86, 115), C(170, 210, 255)
		base(rig, "stc", { dark = C(10, 15, 40), bright = BOLT, colour = BOLT, darkSize = 15, brightSize = 11 })
		local cloud = follower(rig, "Cloud", CFrame.new(0, 6.6, 0), Vector3.new(5, 1, 5))
		emitter(rig, cloud, "CloudBody", {
			texture = "stc_cloud",
			color = CLOUD,
			size = seq({ { 0, 3 }, { 1, 4.2 } }),
			transparency = seq({ { 0, 1 }, { 0.3, 0.25 }, { 0.7, 0.3 }, { 1, 1 } }),
			rate = 7,
			life = { 2.5, 3.2 },
			speed = { 0.1, 0.3 },
			spread = 180,
			emission = 0,
			brightness = 1,
			shape = Enum.ParticleEmitterShape.Box,
			volume = true,
		}, true)
		local puffs = {}
		for i = 1, 4 do
			local p, img = glow(rig, "Puff" .. i, "stc_cloud", 3.4, CLOUD, 0.1)
			puffs[i] = { p = p, img = img, i = i }
		end
		local flash, flashImg = glow(rig, "CloudFlash", "stc_glow", 7, BOLT, 1)
		emitter(rig, cloud, "Rain", {
			texture = "stc_mote",
			color = C(190, 220, 255),
			size = NumberSequence.new(0.25),
			squash = 2.5,
			transparency = seq({ { 0, 0.3 }, { 1, 0.7 } }),
			rate = 40,
			life = { 0.5, 0.6 },
			speed = { 12, 14 },
			spread = 4,
			direction = BOTTOM,
			orient = PARALLEL,
			emission = 0.5,
			brightness = 1.6,
			shape = Enum.ParticleEmitterShape.Box,
			volume = true,
		}, true)
		-- forked lightning: straight segments of a smooth strand, re-forked
		local SEG = 5
		local bolts = {}
		for b = 1, 2 do
			local pts, segs = {}, {}
			for i = 0, SEG do
				pts[i] = holder(rig, "Bolt" .. b .. "Pt" .. i)
			end
			for i = 1, SEG do
				segs[i] = T.beam(rig, "Bolt" .. b .. "_" .. i, pts[i - 1], pts[i], "stc_bolt", {
					width = 0.5 - i * 0.06,
					width1 = 0.45 - i * 0.06,
					length = 2,
					speed = 0,
					color = BOLT,
					transparency = 1,
					emission = 0.8,
					brightness = 2.4,
				})
				if segs[i] then
					segs[i].TextureMode = Enum.TextureMode.Stretch
				end
			end
			bolts[b] = { pts = pts, segs = segs, b = b }
		end
		sparkle(rig, "stc_mote", BOLT, 3, 1)
		wave(rig, "stc_ground", 3.2, 11, { BOLT }, 0.25)
		local strike = 0
		local seed = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local top = cf * CFrame.new(0, 6.6, 0)
			for _, p in puffs do
				local a = p.i * 1.57 + t * 0.25
				p.p.CFrame = top * CFrame.new(math.cos(a) * 1.6, math.sin(t + p.i) * 0.2, math.sin(a) * 1.6)
			end
			local period = 1.4
			local u = t % period
			local on = u < 0.18
			seed = math.floor(t * 9)
			local rnd = Random.new(seed)
			for _, bo in bolts do
				local visible = on and ((math.floor(t / period) + bo.b) % 2 == 0 or bo.b == 1)
				local a = rnd:NextNumber() * TAU
				local endAt = cf * CFrame.new(math.cos(a) * 3, -rig.feet + 0.1, math.sin(a) * 3)
				for i = 0, SEG do
					local q = i / SEG
					local p = top.Position:Lerp(endAt.Position, q)
					local jit = if i == 0 or i == SEG then 0 else 0.7
					bo.pts[i].CFrame = CFrame.new(
						p + Vector3.new((rnd:NextNumber() - 0.5) * jit * 2, 0, (rnd:NextNumber() - 0.5) * jit * 2)
					)
				end
				for _, s in bo.segs do
					if s then
						s.Transparency = NumberSequence.new(if visible then 0.05 else 1)
					end
				end
			end
			flash.CFrame = top
			if flashImg then
				flashImg.ImageTransparency = if on then 0.3 else (1 - strike * 0.7)
			end
			strike = math.max(0, strike - dt * 1.5)
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.4, function(f)
				local N = 7
				local pts, segs = flarePieces(rig, f, function()
					local pts, segs = {}, {}
					for i = 0, N do
						pts[i] = holder(rig, "StrikePt" .. i)
					end
					for i = 1, N do
						segs[i] = T.beam(rig, "Strike" .. i, pts[i - 1], pts[i], "stc_bolt", {
							width = 1.6 - i * 0.12,
							width1 = 1.5 - i * 0.12,
							length = 2,
							speed = 0,
							color = C(220, 235, 255),
							transparency = 1,
							emission = 0.9,
							brightness = 2.5,
						})
						if segs[i] then
							segs[i].TextureMode = Enum.TextureMode.Stretch
						end
					end
					return pts, segs
				end)
				local w = expander(rig, f, "Shock", "stc_ground", BOLT)
				local fired = false
				return function(k, _dt, cf)
					local on = k > 0.3 and k < 0.45
					local rnd = Random.new(math.floor(k * 40))
					local foot = feetOf(rig, cf, 0.1).Position
					local sky = foot + Vector3.new(4, 30, -2)
					for i = 0, N do
						local q = i / N
						local jit = if i == 0 or i == N then 0 else 1.6
						pts[i].CFrame = CFrame.new(
							sky:Lerp(foot, q)
								+ Vector3.new((rnd:NextNumber() - 0.5) * jit, 0, (rnd:NextNumber() - 0.5) * jit)
						)
					end
					for _, s in segs do
						if s then
							s.Transparency = NumberSequence.new(if on then 0 else 1)
						end
					end
					if k > 0.3 and not fired then
						fired = true
						strike = 1
						T.blast(rig, f, CFrame.new(foot), "stc_mote", BOLT, 70, 18)
						T.shake(rig, 0.6, 1)
					end
					w(span(k, 0.3, 0.9), feetOf(rig, cf), 26)
				end
			end)
		end
	end

	------------------------------------------------------------ Hologram (Epic)
	-- A turning cylinder of hologram grid wraps you, a scan ring sweeping up
	-- and down it, data motes rising; now and then it glitches sideways.
	-- Flare: you glitch into three copies, then snap back together.
	P.hologram = "hlg_"
	Designs.hologram = function(rig)
		local CY, MINT = C(60, 230, 255), C(120, 255, 200)
		local foot = base(rig, "hlg", { dark = C(0, 25, 45), bright = CY, colour = CY, darkSize = 14, brightSize = 11 })
		local PANELS, R = 8, 2.6
		local function column(name: string, alpha: number)
			local panels = {}
			for i = 1, PANELS do
				local w = 2 * R * math.sin(math.pi / PANELS) + 0.05
				local p, imgs = plate(rig, name .. i, Vector3.new(w, 6.4, 0.02), "hlg_grid", { FRONT, BACK })
				for _, img in imgs do
					img.ImageColor3 = CY
					img.ImageTransparency = alpha
				end
				panels[i] = { p = p, imgs = imgs, i = i }
			end
			return panels
		end
		local main = column("Grid", 0.55)
		local scan, scanImgs = disc(rig, "Scan", 2 * R + 0.6, "hlg_scan", MINT, 0.05)
		rising(rig, foot, "Data", "hlg_mote", CY, 16, 0.4)
		sparkle(rig, "hlg_mote", MINT, 4, 1)
		wave(rig, "hlg_ground", 3, 10, { CY, MINT }, 0.25)
		local split = 0
		local function place(panels, centre: CFrame, t: number, alpha: number)
			for _, pn in panels do
				local a = (pn.i - 0.5) / PANELS * TAU + t * 0.3
				pn.p.CFrame = centre * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -R)
				for _, img in pn.imgs do
					img.ImageTransparency = alpha
				end
			end
		end
		rig.copies = nil
		rig.step = function(t: number, _dt: number, cf: CFrame)
			local glitch = (t % 4.3) < 0.15
			local jx = if glitch then math.sin(t * 90) * 0.4 else 0
			local centre = cf * CFrame.new(jx, -rig.feet + 3.2, 0)
			place(main, centre, t, if glitch then 0.35 else 0.55)
			local u = (t % 2.4) / 2.4
			local y = math.abs(u * 2 - 1)
			scan.CFrame = cf * CFrame.new(jx, -rig.feet + 0.1 + y * 6.3, 0)
			for _, img in scanImgs do
				img.ImageTransparency = 0.05 + (if glitch then 0.4 else 0)
			end
			if rig.copies then
				local right = camRight(cf)
				local flick = if (t * 14) % 1 < 0.5 then 0.45 else 0.75
				for side, panels in rig.copies do
					local off = right * (if side == 1 then -1 else 1) * split * 4.5
					place(panels, centre + off, t, flick)
				end
			end
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.4, function(f)
				rig.copies = flarePieces(rig, f, function()
					return { column("CopyL", 1), column("CopyR", 1) }
				end)
				local w = expander(rig, f, "FlareWave", "hlg_ground", CY)
				local fired = false
				return function(k, _dt, cf)
					split = span(k, 0, 0.2) * (1 - span(k, 0.7, 0.8))
					if k >= 0.8 then
						rig.copies = nil
					end
					w(span(k, 0.8, 1), feetOf(rig, cf), 18)
					if k > 0.8 and not fired then
						fired = true
						T.blast(rig, f, cf, "hlg_mote", CY, 50, 14)
						T.shake(rig, 0.3, 0.5)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Jackpot (Legendary)
	-- Slot reels turn round you, gold coins orbit and trickle down, gold
	-- light drawn in. Flare: the reels line up 9-5-9-5 in front of you, then
	-- coins pour out across the floor.
	P.jackpot = "jkp_"
	Designs.jackpot = function(rig)
		local RED = C(230, 40, 60)
		local foot = base(rig, "jkp", {
			dark = C(70, 35, 0),
			bright = GOLD,
			colour = GOLD,
			darkSize = 15,
			brightSize = 11,
			shell = 10,
		})
		local reels = {}
		for i = 1, 4 do
			local p = solid(rig, "Reel" .. i, "jkp_reel", 1, 2)
			reels[i] = { p = p, i = i }
		end
		local coins = {}
		for i = 1, 6 do
			local p = solid(rig, "Coin" .. i, "jkp_coin", 0.9)
			coins[i] = { p = p, i = i }
		end
		local rain = follower(rig, "CoinRain", CFrame.new(0, 7.5, 0), Vector3.new(5, 0.2, 5))
		emitter(rig, rain, "Coins", {
			texture = "jkp_coin",
			color = C(255, 255, 255),
			size = NumberSequence.new(0.45),
			transparency = seq({ { 0, 1 }, { 0.1, 0 }, { 0.85, 0 }, { 1, 1 } }),
			rate = 8,
			life = { 1.2, 1.6 },
			speed = { 1, 2 },
			spread = 20,
			direction = BOTTOM,
			accel = Vector3.new(0, -6, 0),
			rotSpeed = 200,
			emission = 0.1,
			brightness = 1.2,
			shape = DISC,
			volume = true,
		}, true)
		local heart = follower(rig, "Heart", CFrame.new(0, 0.5, 0))
		T.pullIn(rig, heart, "jkp_mote", C(255, 250, 220), GOLD, 20)
		rising(rig, foot, "Glitter", "jkp_mote", GOLD, 10, 0.5)
		sparkle(rig, "jkp_mote", GOLD, 6, 1.5)
		wave(rig, "jkp_ground", 2.8, 12, { GOLD, RED }, 0.25)
		local line = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local right = camRight(cf)
			local cam = workspace.CurrentCamera
			local toward = if cam then (cam.CFrame.Position - cf.Position) else Vector3.new(0, 0, -1)
			toward = Vector3.new(toward.X, 0, toward.Z)
			toward = if toward.Magnitude > 0.01 then toward.Unit else Vector3.new(0, 0, -1)
			for _, r in reels do
				local a = (r.i - 1) / 4 * TAU + t * 0.7
				local orbit = cf * CFrame.new(math.cos(a) * 3.2, 1 + math.sin(t + r.i) * 0.2, math.sin(a) * 3.2)
				local row = CFrame.new(cf.Position + toward * 3 + right * ((r.i - 2.5) * 1.3) + Vector3.new(0, 1.6, 0))
				r.p.CFrame = orbit:Lerp(row, line)
				local flip = math.abs(math.cos(t * 5 + r.i))
				resize(r.p, 1 + line * 0.4, (2 * (if line > 0.9 then 1 else flip * 0.85 + 0.15)) * (1 + line * 0.4))
			end
			for _, c in coins do
				local a = (c.i - 1) / 6 * TAU - t * 1.1
				c.p.CFrame = cf * CFrame.new(math.cos(a) * 2.4, -1.4 + math.sin(t * 2 + c.i) * 0.3, math.sin(a) * 2.4)
				resize(c.p, 0.9 * math.abs(math.cos(t * 3 + c.i)) + 0.1, 0.9)
			end
			line = math.max(0, line - dt * 0.8)
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.6, function(f)
				local w = expander(rig, f, "FlareWave", "jkp_ground", GOLD)
				local fired = false
				return function(k, _dt, cf)
					line = math.max(line, span(k, 0, 0.3) * (1 - span(k, 0.8, 1)))
					w(span(k, 0.4, 1), feetOf(rig, cf), 24)
					if k > 0.4 and not fired then
						fired = true
						T.burst(rig, f, cf * CFrame.new(0, 1.5, 0), {
							texture = "jkp_coin",
							color = C(255, 255, 255),
							size = NumberSequence.new(0.7),
							transparency = seq({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
							rate = 0,
							life = { 1.4, 2 },
							speed = { 12, 20 },
							spread = 60,
							accel = Vector3.new(0, -24, 0),
							rotSpeed = 400,
							emission = 0.1,
							brightness = 1.2,
						}, 80)
						T.blast(rig, f, cf * CFrame.new(0, 1.5, 0), "jkp_mote", GOLD, 50, 16)
						T.shake(rig, 0.4, 0.5)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Phoenix Script (Legendary)
	-- Wings of fiery handwriting spread from your back, beating slowly, flames
	-- licking off them; a pen of fire writes loops over your head; embers rise.
	-- Flare: the wings beat hard, a column of flame bursts up and the pen
	-- writes a great loop of fire.
	P.phoenix_script = "phx_"
	Designs.phoenix_script = function(rig)
		local FIRE, HOT = C(255, 120, 40), C(255, 210, 110)
		local foot = base(
			rig,
			"phx",
			{ dark = C(60, 12, 0), bright = FIRE, colour = FIRE, darkSize = 15, brightSize = 11, shell = 10 }
		)
		local WING = Vector3.new(7, 3.5, 0.02)
		local wings = {}
		local leftTex = T.url("phx_wingl")
		for side = -1, 1, 2 do
			local p, imgs = plate(rig, "Wing" .. (if side > 0 then "R" else "L"), WING, "phx_wing", { BACK, FRONT })
			-- (images in face order: back, front; each face shows the root at the body)
			for fi, img in imgs do
				img.ImageColor3 = HOT
				if leftTex and ((side > 0 and fi == 2) or (side < 0 and fi == 1)) then
					img.Image = leftTex
				end
			end
			emitter(rig, p, "WingFlame", {
				texture = "phx_flame",
				color = hot(FIRE),
				size = seq({ { 0, 0.9 }, { 1, 0.2 } }),
				squash = 0.6,
				transparency = seq({ { 0, 1 }, { 0.2, 0.3 }, { 1, 1 } }),
				rate = 18,
				life = { 0.5, 0.8 },
				speed = { 1.5, 3 },
				spread = 15,
				emission = 0.7,
				brightness = 2.2,
				shape = Enum.ParticleEmitterShape.Box,
				volume = true,
			}, true)
			wings[side] = p
		end
		local pen = holder(rig, "Pen")
		local penFx = emitter(rig, pen, "Ink", {
			texture = "phx_mote",
			color = hot(FIRE),
			size = seq({ { 0, 0.5 }, { 1, 0 } }),
			rate = 60,
			life = { 0.5, 0.7 },
			speed = { 0.05, 0.1 },
			emission = 0.8,
			brightness = 2.4,
		}, true)
		local pen2 = holder(rig, "Pen2")
		emitter(rig, pen2, "Ink2", {
			texture = "phx_flame",
			color = hot(HOT),
			size = seq({ { 0, 0.6 }, { 1, 0 } }),
			rate = 30,
			life = { 0.4, 0.6 },
			speed = { 0.05, 0.1 },
			emission = 0.8,
			brightness = 2.2,
		}, true)
		rising(rig, foot, "Embers", "phx_mote", FIRE, 14, 0.5)
		emitter(rig, foot, "FootFlame", {
			texture = "phx_flame",
			color = hot(FIRE),
			size = seq({ { 0, 1.2 }, { 1, 0.2 } }),
			transparency = seq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
			rate = 14,
			life = { 0.6, 0.9 },
			speed = { 2, 3 },
			spread = 10,
			emission = 0.7,
			brightness = 2,
			shape = DISC,
		}, true)
		sparkle(rig, "phx_mote", HOT, 4, 1.2)
		wave(rig, "phx_ground", 3, 12, { FIRE, HOT }, 0.25)
		local beat = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local flap = math.sin(t * (1.6 + beat * 6)) * (0.18 + beat * 0.4)
			for side, w in wings do
				w.CFrame = cf
					* CFrame.new(side * 0.4, 1.3, 0.6)
					* CFrame.Angles(0, side * (0.4 + flap), side * (0.2 + beat * 0.2))
					* CFrame.new(side * WING.X / 2, 0.7, 0)
				w.Size = WING * (1 + beat * 0.35)
			end
			local a = t * (2.2 + beat * 4)
			local s = 1.4 + beat * 3
			pen.CFrame = cf * CFrame.new(math.sin(a) * s * 1.4, 5.6 + math.sin(a * 2) * s * 0.5, 0.4)
			pen2.CFrame = cf * CFrame.new(-math.sin(a + 1) * s, 5.3 + math.cos(a * 2) * s * 0.4, 0.6)
			if penFx then
				penFx.Rate = math.min(60 + beat * 120, 300)
			end
			beat = math.max(0, beat - dt * 0.5)
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.6, function(f)
				local w = expander(rig, f, "FlareWave", "phx_ground", FIRE)
				local fired = false
				return function(k, _dt, cf)
					beat = math.max(beat, span(k, 0, 0.25))
					w(span(k, 0.3, 1), feetOf(rig, cf), 24)
					if k > 0.3 and not fired then
						fired = true
						T.burst(rig, f, feetOf(rig, cf), {
							texture = "phx_flame",
							color = hot(FIRE),
							size = seq({ { 0, 2 }, { 1, 0.4 } }),
							rate = 0,
							life = { 0.8, 1.2 },
							speed = { 14, 22 },
							spread = 15,
							emission = 0.8,
							brightness = 2.4,
						}, 50)
						T.blast(rig, f, cf * CFrame.new(0, 2, 0), "phx_mote", HOT, 60, 16)
						T.shake(rig, 0.5, 0.7)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Nebula Crown (Mythical)
	-- A crown of light floats above you inside swirling nebula, stars orbiting
	-- it and twinkling round it; a galaxy turns behind your back; light is
	-- drawn up into the crown. Flare: the nebula spreads into a galaxy round
	-- you, turning flat across the floor.
	P.nebula_crown = "nbc_"
	Designs.nebula_crown = function(rig)
		local VIO, PKN, BLU = C(170, 90, 255), C(255, 110, 200), C(90, 160, 255)
		local foot = base(rig, "nbc", {
			dark = C(30, 5, 60),
			bright = VIO,
			colour = VIO,
			darkSize = 15,
			brightSize = 12,
			shell = 10,
		})
		local crown, crownImgs = disc(rig, "Crown", 3.4, "nbc_crown", C(230, 210, 255), 0.05)
		local crownTop = holder(rig, "CrownHeart", Vector3.new(3, 1, 3))
		emitter(rig, crownTop, "Nebula", {
			texture = "nbc_cloud",
			color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, PKN),
				ColorSequenceKeypoint.new(0.5, VIO),
				ColorSequenceKeypoint.new(1, BLU),
			}),
			size = seq({ { 0, 1.5 }, { 1, 3 } }),
			transparency = seq({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
			rate = 10,
			life = { 1.6, 2.2 },
			speed = { 0.3, 0.6 },
			spread = 180,
			rotSpeed = 30,
			emission = 0.5,
			brightness = 1.6,
			shape = SPHERE,
		}, true)
		emitter(rig, crownTop, "Twinkle", {
			texture = "nbc_mote",
			color = hot(C(220, 200, 255)),
			size = seq({ { 0, 0 }, { 0.5, 0.6 }, { 1, 0 } }),
			rate = 24,
			life = { 0.6, 1 },
			speed = { 0.05, 0.1 },
			emission = 0.8,
			brightness = 2.4,
			shape = SPHERE,
			volume = true,
		}, true)
		T.pullIn(rig, crownTop, "nbc_mote", BLU, C(255, 255, 255), 18)
		local clouds = {}
		for i = 1, 3 do
			local p, img = glow(rig, "Cloud" .. i, "nbc_cloud", 3, ({ VIO, PKN, BLU })[i], 0.35)
			clouds[i] = { p = p, img = img, i = i }
		end
		local stars = {}
		for i = 1, 5 do
			local p = glow(rig, "Star" .. i, "nbc_mote", 0.9, C(240, 230, 255), 0)
			stars[i] = { p = p, i = i }
		end
		local galaxy, galaxyImgs = plate(rig, "Galaxy", Vector3.new(6.5, 6.5, 0.02), "nbc_ground", { FRONT, BACK })
		for _, img in galaxyImgs do
			img.ImageColor3 = VIO
			img.ImageTransparency = 0.45
		end
		rising(rig, foot, "Stardust", "nbc_mote", C(200, 170, 255), 10, 0.45)
		sparkle(rig, "nbc_mote", PKN, 5, 1.3)
		wave(rig, "nbc_ground", 3.2, 12, { VIO, PKN, BLU }, 0.25)
		local spread = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local head = cf * CFrame.new(0, 4.4 + math.sin(t * 1.3) * 0.12, 0)
			crown.CFrame = head * CFrame.Angles(0, t * 0.6, 0)
			crownTop.CFrame = head * CFrame.new(0, 0.6, 0)
			for _, img in crownImgs do
				img.ImageTransparency = 0.05 + 0.15 * math.abs(math.sin(t * 1.7))
			end
			for _, c in clouds do
				local a = c.i * 2.09 + t * 0.5
				local r = 1.4 + spread * 6
				c.p.CFrame = head * CFrame.new(math.cos(a) * r, 0.6, math.sin(a) * r)
				resize(c.p, 3 + spread * 5)
				if c.img then
					c.img.Rotation = (t * 20 + c.i * 120) % 360
				end
			end
			for _, s in stars do
				local a = s.i * 1.26 + t * 1.4
				s.p.CFrame = head
					* CFrame.Angles(0.4 * math.sin(s.i), 0, 0)
					* CFrame.new(math.cos(a) * 2.4, 0.4, math.sin(a) * 2.4)
			end
			local g = 6.5 + spread * 24
			galaxy.Size = Vector3.new(g, g, 0.02)
			local behind = cf * CFrame.new(0, 2.2, 1)
			local flat = cf * CFrame.new(0, 0.3, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
			galaxy.CFrame = behind:Lerp(flat, math.min(spread * 1.5, 1)) * CFrame.Angles(0, 0, -t * (0.4 + spread * 2))
			spread = math.max(0, spread - dt * 0.45)
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.6, function(f)
				local w = expander(rig, f, "FlareWave", "nbc_ground", PKN)
				local fired = false
				return function(k, _dt, cf)
					spread = math.max(spread, span(k, 0.05, 0.4))
					w(span(k, 0.2, 1), feetOf(rig, cf), 28)
					if k > 0.2 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 4.4, 0), "nbc_mote", C(230, 210, 255), 90, 18)
						T.shake(rig, 0.5, 0.6)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Clockwork Halo (Mythical)
	-- A halo of three meshing brass gears turns over your head; a clock face
	-- stands behind you, its hands ticking round; each second a tick ring
	-- pulses out. Flare: time stops: everything freezes mid-air, the clock
	-- rings out, then time snaps back with a burst.
	P.clockwork_halo = "clk_"
	Designs.clockwork_halo = function(rig)
		local BRASS, BRIGHT, TEAL = C(230, 180, 90), C(255, 225, 150), C(90, 230, 210)
		local foot = base(rig, "clk", {
			dark = C(60, 35, 5),
			bright = BRASS,
			colour = BRASS,
			darkSize = 15,
			brightSize = 12,
			shell = 10,
		})
		local gears = {}
		for i, g in
			{
				{ size = 3.2, x = 0, z = 0, speed = 0.8 },
				{ size = 1.8, x = 2.35, z = 0.4, speed = -1.42 },
				{ size = 1.8, x = -2.35, z = 0.4, speed = -1.42 },
			}
		do
			local p, imgs = disc(rig, "Gear" .. i, g.size, "clk_gear", if i == 1 then BRIGHT else BRASS, 0.05)
			gears[i] = { p = p, imgs = imgs, g = g }
		end
		local dial, dialImgs = plate(rig, "Dial", Vector3.new(6, 6, 0.02), "clk_ground", { FRONT, BACK })
		for _, img in dialImgs do
			img.ImageColor3 = BRASS
			img.ImageTransparency = 0.25
		end
		local hands = {}
		for i, h in { { len = 2.2, w = 0.45 }, { len = 2.7, w = 0.3 } } do
			local p, imgs = plate(rig, "Hand" .. i, Vector3.new(h.w, h.len, 0.02), "clk_hand", { FRONT, BACK })
			for _, img in imgs do
				img.ImageColor3 = if i == 1 then BRIGHT else TEAL
			end
			hands[i] = { p = p, h = h }
		end
		local tick, tickImgs = disc(rig, "Tick", 2, "clk_ground", TEAL, 1)
		local heart = follower(rig, "Heart", CFrame.new(0, 4.6, 0))
		T.pullIn(rig, heart, "clk_mote", TEAL, BRIGHT, 14)
		rising(rig, foot, "Cogs", "clk_mote", BRASS, 10, 0.5)
		sparkle(rig, "clk_mote", BRIGHT, 5, 1.3)
		wave(rig, "clk_ground", 3, 12, { BRASS, TEAL }, 0.25)
		local frozen = false
		local clockT = 0 -- (the aura's own time, stopped by the flare)
		rig.step = function(_t: number, dt: number, cf: CFrame)
			if not frozen then
				clockT += dt
			end
			local head = cf * CFrame.new(0, 4.6, 0)
			for _, g in gears do
				g.p.CFrame = head * CFrame.new(g.g.x, 0, g.g.z) * CFrame.Angles(0, clockT * g.g.speed, 0)
			end
			local back = cf * CFrame.new(0, 2.3, 1.1)
			dial.CFrame = back
			local sec = math.floor(clockT)
			local angles = { clockT / 60 * TAU * 5, sec / 60 * TAU * 12 }
			for i, h in hands do
				h.p.CFrame = back * CFrame.Angles(0, 0, -angles[i]) * CFrame.new(0, h.h.len / 2 - 0.2, -0.03 * i)
			end
			local u = clockT % 1
			local s = 2 + u * 9
			tick.Size = Vector3.new(s, 0.02, s)
			tick.CFrame = feetOf(rig, cf, 0.22)
			for _, img in tickImgs do
				img.ImageTransparency = if frozen then 0.3 else 0.3 + 0.7 * u
			end
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.6, function(f)
				local w = expander(rig, f, "RingOut", "clk_gear", BRIGHT)
				local released = false
				return function(k, _dt, cf)
					local stop = k > 0.1 and k < 0.7
					if stop ~= frozen then
						frozen = stop
						for _, e in rig.emitters do
							e.e.TimeScale = if stop then 0 else 1
						end
					end
					w(span(k, 0.15, 0.7), cf * CFrame.new(0, 0.3, 0), 22)
					if k >= 0.7 and not released then
						released = true
						T.blast(rig, f, cf * CFrame.new(0, 2.3, 0), "clk_mote", BRIGHT, 80, 18)
						T.shake(rig, 0.5, 0.7)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Supernova (Celestial)
	-- A white star burns behind you, ringed by a gyroscope of plasma rings,
	-- a corona streaming off it, light pulled in from all round; a flare of
	-- light crosses it. Flare: the star collapses to a point, dragging the
	-- light in, then explodes in a ring of light across the room.
	P.supernova = "snv_"
	Designs.supernova = function(rig)
		local PLASMA, HOTP, PALE = C(120, 200, 255), C(255, 140, 90), C(230, 240, 255)
		local foot = base(rig, "snv", {
			dark = C(5, 15, 50),
			bright = PLASMA,
			colour = PLASMA,
			darkSize = 15,
			brightSize = 12,
			shell = 10,
		})
		local star = solid(rig, "Star", "snv_star", 4.5)
		local halo, haloImg = glow(rig, "StarGlow", "snv_glow", 10, PLASMA, 0.4)
		local cross, crossImg = glow(rig, "StarFlare", "snv_flare", 9, PALE, 0.2)
		local heart = holder(rig, "StarHeart", Vector3.new(2, 2, 2))
		local pull = T.pullIn(rig, heart, "snv_mote", PLASMA, C(255, 255, 255), 26)
		emitter(rig, heart, "Corona", {
			texture = "snv_mote",
			color = hot(HOTP),
			size = seq({ { 0, 0.6 }, { 1, 0 } }),
			rate = 30,
			life = { 0.6, 0.9 },
			speed = { 3, 5 },
			spread = 180,
			emission = 0.8,
			brightness = 2.4,
			shape = SPHERE,
		}, true)
		local rings = {}
		for i, spec in
			{
				{ size = 6.5, tilt = 1.1, speed = 1.2, colour = PLASMA },
				{ size = 8, tilt = -0.7, speed = -0.8, colour = HOTP },
				{ size = 9.5, tilt = 0.3, speed = 0.5, colour = PALE },
			}
		do
			local p, imgs = disc(rig, "Plasma" .. i, spec.size, "snv_plasma", spec.colour, 0.1)
			rings[i] = { p = p, imgs = imgs, spec = spec }
		end
		rising(rig, foot, "Stardust", "snv_mote", PLASMA, 12, 0.5)
		sparkle(rig, "snv_mote", PALE, 6, 1.6)
		wave(rig, "snv_ground", 2.8, 13, { PLASMA, HOTP }, 0.25)
		local collapse, nova = 0, 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local back = cf * CFrame.new(0, 2.4, 1.1)
			star.CFrame = back
			halo.CFrame = back
			cross.CFrame = back
			heart.CFrame = back
			local k = (1 - collapse * 0.93) * (1 + nova * 2.5)
			resize(star, 4.5 * k * (1 + math.sin(t * 3) * 0.03))
			resize(halo, 10 * k)
			resize(cross, 9 * k + nova * 20)
			if crossImg then
				crossImg.Rotation = (t * 6) % 360
			end
			if haloImg then
				haloImg.ImageTransparency = 0.4 - nova * 0.3
			end
			if pull then
				pull.Rate = math.min(26 + collapse * 200, 300)
			end
			for _, r in rings do
				local sp = r.spec
				local s = sp.size * (1 - collapse * 0.8) * (1 + nova * 1.5)
				r.p.Size = Vector3.new(s, 0.02, s)
				r.p.CFrame = back * CFrame.Angles(0, t * sp.speed, 0) * CFrame.Angles(sp.tilt, 0, 0)
			end
			nova = math.max(0, nova - dt * 0.9)
		end
		rig.flare = function()
			T.stagedFlare(rig, 2.6, function(f)
				local w1 = expander(rig, f, "NovaRing", "snv_plasma", PALE)
				local w2 = expander(rig, f, "NovaFloor", "snv_ground", PLASMA)
				local fired = false
				return function(k, _dt, cf)
					collapse = span(k, 0, 0.4) * (1 - span(k, 0.42, 0.46))
					w1(span(k, 0.44, 0.95), cf * CFrame.new(0, 2.4, 1.1), 36)
					w2(span(k, 0.46, 1), feetOf(rig, cf), 30)
					if k > 0.44 and not fired then
						fired = true
						nova = 1
						T.blast(rig, f, cf * CFrame.new(0, 2.4, 1.1), "snv_mote", PALE, 100, 24)
						T.shake(rig, 0.7, 1)
					end
				end
			end)
		end
	end

	return P
end
