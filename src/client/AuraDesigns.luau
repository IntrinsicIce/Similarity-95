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
	-- The layers every aura has: the dark pool, breathing glow core and bright
	-- blooming ground, shimmer shell and glow skin, body energy, and a light.
	local function base(rig, p: string, o)
		T.grounds(
			rig,
			p .. "_pool",
			p .. "_ground",
			o.dark,
			o.bright,
			o.darkSize or 14.5,
			o.brightSize or 10.5,
			p .. "_glow"
		)
		T.shell(rig, p .. "_mote", p .. "_glow", o.colour, o.shell or 9.2, o.accent)
		T.bodyEnergy(rig, p .. "_glow", o.colour)
		local foot = holder(rig, "Foot", Vector3.new(3, 0.2, 3))
		table.insert(rig.followers, { part = foot, offset = CFrame.new(0, -rig.feet + 0.3, 0) })
		T.light(rig, foot, o.light or o.colour, o.range or 16, o.lightBright or 1.15)
		return foot
	end

	-- A ring waving out from the feet every `period` seconds.
	local function wave(rig, tex: string, period: number, reach: number, colours: { Color3 }, lift: number?)
		local w, imgs = disc(rig, "Wave", 1, tex, colours[1], 1, 1.9)
		table.insert(rig.steps, function(t: number, cf: CFrame)
			local k = (t % period) / (period * 0.6)
			local s = 2 + reach * math.clamp(k, 0, 1) ^ 0.6
			w.Size = Vector3.new(s, 0.02, s)
			w.CFrame = cf * CFrame.new(0, -rig.feet + (lift or 0.2), 0)
			local c = colours[math.floor(t / period) % #colours + 1]
			for _, img in imgs do
				img.ImageColor3 = c
				img.ImageTransparency = if k > 1 then 1 else 0.08 + 0.92 * k
			end
		end)
		return w
	end

	-- Energy drawn as a tinted camera-facing image (marked Glow).
	local function glow(rig, name: string, tex: string, size: number, colour: Color3, tr: number?, brightness: number?)
		local p, img = sprite(rig, name, tex, Vector2.new(size, size), true, brightness or 1.85)
		p:SetAttribute("Glow", true)
		if img then
			img.ImageColor3 = colour
			img.ImageTransparency = tr or 0
		end
		return p, img
	end

	-- A real object drawn in colour (white tint).
	local function solid(rig, name: string, tex: string, w: number, h: number?, brightness: number?)
		return sprite(rig, name, tex, Vector2.new(w, h or w), true, brightness or 1.15)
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
			surfaces = if rig.surfaces then #rig.surfaces else 0,
			beams = #rig.beams,
			trails = #rig.trails,
			emitters = #rig.emitters,
		}
		local out = table.pack(fn())
		for i = #rig.parts, n.parts + 1, -1 do
			rig.parts[i].Parent = f
			table.remove(rig.parts, i)
		end
		for _, k in { "sprites", "surfaces", "beams", "trails", "emitters" } do
			if rig[k] then
				while #rig[k] > n[k] do
					table.remove(rig[k])
				end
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

	-- Pushes a billboard `dist` studs away from the camera along the look ray
	-- (positive = behind, negative = in front), preventing Z-fighting from
	-- every 360-degree camera angle.
	local function camPush(pos: Vector3, dist: number): CFrame
		local cam = workspace.CurrentCamera
		if cam then
			local dir = pos - cam.CFrame.Position
			if dir.Magnitude > 0.01 then
				return CFrame.new(pos + dir.Unit * dist)
			end
		end
		return CFrame.new(pos + Vector3.new(0, 0, dist))
	end

	-- Avatar head CFrame (tracks real R15/R6 Head proportions for eye glints).
	local function headCFrame(rig, cf: CFrame): CFrame
		local head = rig.body and rig.body:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			return head.CFrame
		end
		return cf * CFrame.new(0, 1.5, 0)
	end

	local function ease(x: number): number
		local c = math.clamp(x, 0, 1)
		return c * c * (3 - 2 * c)
	end

	------------------------------------------------------------ Spotlight (Common)
	-- A warm stage light pours down on you from a lamp overhead with a dual
	-- volumetric cone, a tracking floor spotlight pool and drifting dust.
	-- Flare: the light snaps bright, sweeps round, a ring rolls out.
	P.spotlight = "spt_"
	Designs.spotlight = function(rig)
		local WARM, GOLDW = C(255, 228, 165), C(255, 195, 95)
		local foot = base(rig, "spt", {
			dark = C(55, 30, 8),
			bright = WARM,
			colour = WARM,
			accent = GOLDW,
			darkSize = 13.5,
			brightSize = 9.5,
			shell = 8.4,
		})
		local top = holder(rig, "LampTop")
		local bottom = holder(rig, "LampFoot")
		local cone = T.beam(rig, "Cone", top, bottom, "spt_cone", {
			width = 1.4,
			width1 = 7.6,
			length = 14,
			speed = -0.5,
			color = WARM,
			transparency = 0.45,
			emission = 0.65,
			brightness = 1.85,
		})
		if cone then
			cone.Transparency = NumberSequence.new(0.75, 0.38)
		end
		local coneOut = T.beam(rig, "ConeOuter", top, bottom, "spt_cone", {
			width = 2.2,
			width1 = 10.8,
			length = 16,
			speed = -0.25,
			color = GOLDW,
			transparency = 0.72,
			emission = 0.55,
			brightness = 1.4,
		})
		if coneOut then
			coneOut.Transparency = NumberSequence.new(0.9, 0.68)
		end
		local floorSpot, spotImgs = disc(rig, "FloorSpot", 6.2, "spt_glow", WARM, 0.25, 1.95)
		local dust = follower(rig, "Dust", CFrame.new(0, 6.5, 0), Vector3.new(4.4, 0.2, 4.4))
		emitter(rig, dust, "Dust", {
			texture = "spt_mote",
			color = hot(WARM),
			size = seq({ { 0, 0 }, { 0.5, 0.38 }, { 1, 0 } }),
			transparency = seq({ { 0, 1 }, { 0.3, 0.25 }, { 1, 1 } }),
			rate = 18,
			life = { 2.5, 3.5 },
			speed = { 0.6, 1.2 },
			spread = 25,
			direction = BOTTOM,
			emission = 0.85,
			brightness = 2.2,
			shape = DISC,
			volume = true,
		}, true)
		rising(rig, foot, "WarmMotes", "spt_mote", GOLDW, 7, 0.4)
		local lamp, lampImg = glow(rig, "Lamp", "spt_glow", 4, WARM, 0.12, 2.05)
		sparkle(rig, "spt_mote", WARM, 4, 1.2)
		wave(rig, "spt_ground", 3.4, 10.5, { WARM, GOLDW }, 0.25)
		local sweep, bright = 0, 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local a = t * 0.4
			local sx = math.cos(a) * 1.2 + math.cos(t * 1.7) * sweep * 9
			local sz = math.sin(a) * 1.2 + math.sin(t * 1.7) * sweep * 9
			top.CFrame = cf * CFrame.new(sx, 14, sz)
			lamp.CFrame = top.CFrame
			bottom.CFrame = feetOf(rig, cf, 0.1)
			floorSpot.CFrame = feetOf(rig, cf, 0.16) * CFrame.new(sx * 0.12, 0, sz * 0.12)
			local fs = 6.2 + bright * 4.5 + math.sin(t * 2) * 0.3
			floorSpot.Size = Vector3.new(fs, 0.02, fs)
			for _, img in spotImgs do
				img.ImageTransparency = math.max(0.05, 0.25 - bright * 0.2)
			end
			if cone then
				cone.Width1 = 7.6 + bright * 5.5
				cone.Brightness = math.min(1.85 + bright * 0.65, 2.5)
			end
			if coneOut then
				coneOut.Width1 = 10.8 + bright * 7
			end
			if lampImg then
				lampImg.ImageTransparency = math.max(0, 0.12 - bright * 0.12)
			end
			sweep = math.max(0, sweep - dt * 0.5)
			bright = math.max(0, bright - dt * 0.6)
		end
		rig.flare = function()
			-- Center Stage Encore: 3 converging golden spotlights sweep onto you from sky
			-- corners, a blazing floor spotlight floods wide, and twin rings roll out!
			T.stagedFlare(rig, 2.8, function(f)
				local lamps, beams = flarePieces(rig, f, function()
					local ls, bs = {}, {}
					local bot = holder(rig, "EncoreBot")
					for i = 1, 3 do
						local lp = holder(rig, "EncoreLamp" .. i)
						local bm = T.beam(rig, "EncoreCone" .. i, lp, bot, "spt_cone", {
							width = 1.6,
							width1 = 8.4,
							length = 16,
							speed = -2,
							color = if i == 2 then WARM else GOLDW,
							transparency = 1,
							emission = 0.78,
							brightness = 2.2,
						})
						ls[i] = lp
						bs[i] = bm
					end
					ls[4] = bot
					return ls, bs
				end)
				local w1 = expander(rig, f, "FlareWave1", "spt_ground", WARM)
				local w2 = expander(rig, f, "FlareWave2", "spt_ground", GOLDW)
				local fired = false
				return function(k, _dt, cf)
					bright = math.max(bright, span(k, 0, 0.2) * (1 - span(k, 0.8, 1)))
					sweep = math.max(sweep, span(k, 0.1, 0.45) * (1 - span(k, 0.85, 1)))
					local vis = span(k, 0.05, 0.18) * (1 - span(k, 0.76, 0.98))
					lamps[4].CFrame = feetOf(rig, cf, 0.12)
					for i = 1, 3 do
						local a = (i - 1) / 3 * TAU + k * 2.2
						lamps[i].CFrame = cf
							* CFrame.new(math.cos(a) * (12 - vis * 5), 18, math.sin(a) * (12 - vis * 5))
						if beams[i] then
							beams[i].Transparency = NumberSequence.new(1 - 0.55 * vis, 1 - 0.78 * vis)
						end
					end
					w1(span(k, 0.12, 0.85), feetOf(rig, cf, 0.24), 26)
					w2(span(k, 0.28, 1), feetOf(rig, cf, 0.3), 22)
					if k > 0.14 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 3.5, 0), "spt_mote", WARM, 70, 18)
						T.shake(rig, 0.45, 0.55)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Confetti Drift (Common)
	-- A festive swirl of confetti round your feet in four colours, big flakes
	-- tumbling on dual orbits and gentle confetti raining from above.
	-- Flare: a confetti cannon blast up from the floor.
	P.confetti_drift = "cft_"
	Designs.confetti_drift = function(rig)
		local COLS = { C(255, 90, 170), C(255, 215, 60), C(60, 210, 255), C(130, 230, 90) }
		base(rig, "cft", {
			dark = C(50, 10, 45),
			bright = C(255, 180, 220),
			colour = C(255, 140, 200),
			accent = COLS[2],
			darkSize = 13.5,
			brightSize = 10.5,
			shell = 8.4,
		})
		local swirl = holder(rig, "Swirl", Vector3.new(7.4, 0.2, 7.4))
		local canopy = follower(rig, "Canopy", CFrame.new(0, 6.2, 0), Vector3.new(6, 0.2, 6))
		for i, c in COLS do
			emitter(rig, swirl, "Confetti" .. i, {
				texture = "cft_piece",
				color = c,
				size = seq({ { 0, 0.38 }, { 1, 0.28 } }),
				transparency = seq({ { 0, 1 }, { 0.1, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
				rate = 8,
				life = { 2.2, 3 },
				speed = { 1.3, 2.3 },
				spread = 30,
				accel = Vector3.new(0, -0.6, 0),
				rotSpeed = 260,
				emission = 0.25,
				brightness = 1.6,
				shape = DISC,
			}, true)
			emitter(rig, canopy, "Rain" .. i, {
				texture = "cft_piece",
				color = c,
				size = NumberSequence.new(0.32),
				transparency = seq({ { 0, 1 }, { 0.15, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
				rate = 3,
				life = { 2.4, 3.2 },
				speed = { 0.8, 1.5 },
				spread = 35,
				direction = BOTTOM,
				rotSpeed = 220,
				emission = 0.2,
				brightness = 1.5,
				shape = DISC,
				volume = true,
			}, true)
		end
		local flakes = {}
		for i = 1, 8 do
			local c = COLS[(i - 1) % 4 + 1]
			local p, img = glow(rig, "Flake" .. i, "cft_piece", 1.05, c, 0, 1.75)
			local g = if i % 2 == 0 then glow(rig, "FlakeGlow" .. i, "cft_glow", 1.8, c, 0.5, 1.5) else nil
			table.insert(flakes, { p = p, img = img, g = g, ph = i, r = if i % 2 == 0 then 3.7 else 2.9 })
		end
		sparkle(rig, "cft_mote", C(255, 230, 250), 5, 1.1)
		wave(rig, "cft_ground", 3, 9.5, COLS, 0.25)
		local spin = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			swirl.CFrame = feetOf(rig, cf, 0.6) * CFrame.Angles(0, t * (1.2 + spin * 6), 0)
			for _, fl in flakes do
				local a = t * (0.9 + spin * 4) + fl.ph * 0.785
				local u = (t * 0.24 + fl.ph * 0.27) % 1
				local pos = cf * CFrame.new(math.cos(a) * fl.r, -rig.feet + 0.7 + u * 5, math.sin(a) * fl.r)
				fl.p.CFrame = pos
				if fl.g then
					fl.g.CFrame = camPush(pos.Position, 0.22)
				end
				if fl.img then
					fl.img.Rotation = (t * 210 + fl.ph * 45) % 360
					fl.img.ImageTransparency = if u < 0.1 then 1 - u / 0.1 elseif u > 0.85 then (u - 0.85) / 0.15 else 0
				end
			end
			spin = math.max(0, spin - dt * 0.6)
		end
		rig.flare = function()
			-- Party Popper Explosion: dual-wave 4-color confetti cannons + rising party
			-- halo & double rainbow shockwave!
			T.stagedFlare(rig, 2.8, function(f)
				local halo, haloImgs = flarePieces(rig, f, function()
					return disc(rig, "PartyHalo", 4, "cft_ground", COLS[1], 1, 2.1)
				end)
				local w1 = expander(rig, f, "FlareWave1", "cft_ground", COLS[2])
				local w2 = expander(rig, f, "FlareWave2", "cft_ground", COLS[3])
				local shot1, shot2 = false, false
				return function(k, _dt, cf)
					spin = math.max(spin, span(k, 0, 0.25))
					local hs = 4 + 14 * span(k, 0.05, 0.65)
					halo.Size = Vector3.new(hs, 0.02, hs)
					halo.CFrame = feetOf(rig, cf, 0.4 + k * 9) * CFrame.Angles(0, k * 8, 0)
					local hVis = span(k, 0.05, 0.15) * (1 - span(k, 0.65, 0.95))
					for _, img in haloImgs do
						img.ImageColor3 = COLS[math.floor(k * 12) % 4 + 1]
						img.ImageTransparency = 1 - 0.9 * hVis
					end
					w1(span(k, 0.06, 0.78), feetOf(rig, cf, 0.24), 24)
					w2(span(k, 0.34, 1), feetOf(rig, cf, 0.3), 26)
					if k > 0.06 and not shot1 then
						shot1 = true
						for _, c in COLS do
							T.burst(rig, f, feetOf(rig, cf, 0.5), {
								texture = "cft_piece",
								color = c,
								size = seq({ { 0, 0.65 }, { 1, 0.4 } }),
								transparency = seq({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }),
								rate = 0,
								life = { 1.6, 2.5 },
								speed = { 16, 26 },
								spread = 32,
								accel = Vector3.new(0, -14, 0),
								rotSpeed = 420,
								emission = 0.25,
								brightness = 1.7,
							}, 34)
						end
						T.blast(rig, f, cf * CFrame.new(0, 2, 0), "cft_mote", C(255, 240, 250), 45, 14)
						T.shake(rig, 0.35, 0.45)
					end
					if k > 0.36 and not shot2 then
						shot2 = true
						for _, c in COLS do
							T.burst(rig, f, cf * CFrame.new(0, 4.5, 0), {
								texture = "cft_piece",
								color = c,
								size = seq({ { 0, 0.6 }, { 1, 0.35 } }),
								transparency = seq({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }),
								rate = 0,
								life = { 1.4, 2.2 },
								speed = { 12, 20 },
								spread = 80,
								accel = Vector3.new(0, -12, 0),
								rotSpeed = 450,
								emission = 0.3,
								brightness = 1.75,
							}, 22)
						end
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Neon Outline (Common)
	-- A buzzing dual-tone neon tube traces your shape in the plane you see,
	-- with pulsing cyan/pink neon accent pillars round your feet.
	-- Flare: the outer pink outline blazes bright and pulses outward.
	P.neon_outline = "neo_"
	Designs.neon_outline = function(rig)
		local CY, PK = C(40, 235, 255), C(255, 60, 200)
		base(rig, "neo", {
			dark = C(5, 20, 45),
			bright = CY,
			colour = CY,
			accent = PK,
			darkSize = 13.5,
			brightSize = 10.5,
			shell = 8.4,
		})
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
					width = 0.4,
					length = 3,
					speed = 2.4,
					color = colour,
					transparency = 0.05,
					emission = 0.75,
					brightness = 2.2,
				})
			end
			return { pts = pts, beams = beams, scale = scale }
		end
		local inner = loop("Outline", CY, 1)
		local outer = loop("Outer", PK, 1.28)
		local pillars = {}
		for i = 1, 4 do
			local a, b = holder(rig, "NeonFoot" .. i), holder(rig, "NeonTop" .. i)
			local bm = T.beam(rig, "NeonPillar" .. i, a, b, "neo_tube", {
				width = 0.35,
				width1 = 0.1,
				length = 3,
				speed = 2,
				color = if i % 2 == 0 then PK else CY,
				transparency = 0.3,
				emission = 0.7,
				brightness = 2,
			})
			pillars[i] = { a = a, b = b, bm = bm, i = i }
		end
		local buzz = follower(rig, "Buzz", CFrame.new(0, 0.6, 0), Vector3.new(4.2, 6, 1.2))
		emitter(rig, buzz, "Buzz", {
			texture = "neo_mote",
			color = ColorSequence.new(CY, PK),
			size = seq({ { 0, 0.45 }, { 1, 0 } }),
			rate = 18,
			life = { 0.3, 0.6 },
			speed = { 0.5, 1.5 },
			spread = 180,
			emission = 0.85,
			brightness = 2.4,
			shape = Enum.ParticleEmitterShape.Box,
		}, true)
		sparkle(rig, "neo_mote", PK, 5, 1.1)
		wave(rig, "neo_ground", 2.8, 10.5, { CY, PK }, 0.25)
		local double = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local right = camRight(cf)
			local foot = cf.Position + Vector3.new(0, -rig.feet, 0)
			local flick = if (t * 1.3) % 1 < 0.06 and (t * 17) % 1 < 0.5 then 0.65 else 0.04
			for _, L in { inner, outer } do
				local s = L.scale + (if L == outer then double * 0.22 + math.sin(t * 2.2) * 0.03 else 0)
				for i, pt in L.pts do
					local sx, sy = SHAPE[i][1] * s, 0.05 + SHAPE[i][2] * (1 + (s - 1) * 0.45)
					pt.CFrame = CFrame.new(foot + right * sx + Vector3.new(0, sy, 0))
				end
			end
			for _, b in inner.beams do
				if b then
					b.Transparency = NumberSequence.new(flick)
					b.Width0, b.Width1 = 0.4 + double * 0.25, 0.4 + double * 0.25
				end
			end
			local idleOuter = 0.45 + 0.14 * math.sin(t * 2.8)
			local on = if double > 0 then (if (t * 11) % 1 < 0.2 then 0.4 else 0.02) else idleOuter
			for _, b in outer.beams do
				if b then
					b.Transparency = NumberSequence.new(on)
					b.Width0, b.Width1 = 0.32 + double * 0.3, 0.32 + double * 0.3
				end
			end
			for _, p in pillars do
				local a = (p.i - 1) / 4 * TAU + t * 0.35
				local h = 2.6 + 1.2 * math.abs(math.sin(t * 2 + p.i)) + double * 3
				p.a.CFrame = cf * CFrame.new(math.cos(a) * 3.8, -rig.feet + 0.15, math.sin(a) * 3.8)
				p.b.CFrame = cf * CFrame.new(math.cos(a) * 3.8, -rig.feet + 0.15 + h, math.sin(a) * 3.8)
			end
			double = math.max(0, double - dt * 0.5)
		end
		rig.flare = function()
			-- Cyber Neon Overdrive: 6 towering cyan/pink neon laser pillars ignite in a
			-- hex cage while twin neon grid rings race skyward & blast outward!
			T.stagedFlare(rig, 2.8, function(f)
				local cage, riseRing, riseImgs = flarePieces(rig, f, function()
					local cg = {}
					for i = 1, 6 do
						local a, b = holder(rig, "CageBot" .. i), holder(rig, "CageTop" .. i)
						local bm = T.beam(rig, "CageBeam" .. i, a, b, "neo_tube", {
							width = 0.9,
							width1 = 0.35,
							length = 4,
							speed = 8,
							color = if i % 2 == 0 then PK else CY,
							transparency = 1,
							emission = 0.9,
							brightness = 2.4,
						})
						cg[i] = { a = a, b = b, bm = bm }
					end
					local rr, rri = disc(rig, "NeonRise", 10, "neo_ground", CY, 1, 2.2)
					return cg, rr, rri
				end)
				local w1 = expander(rig, f, "FlareWave1", "neo_ground", PK)
				local w2 = expander(rig, f, "FlareWave2", "neo_ground", CY)
				local fired = false
				return function(k, _dt, cf)
					double = math.max(double, span(k, 0, 0.15) * (1 - span(k, 0.8, 1)))
					local vis = span(k, 0.08, 0.22) * (1 - span(k, 0.72, 0.96))
					local rad = 5.5 + span(k, 0.2, 0.95) * 4.5
					local h = 2 + vis * 18
					for i, c in cage do
						local a = (i - 1) / 6 * TAU + k * 2.5
						c.a.CFrame = cf * CFrame.new(math.cos(a) * rad, -rig.feet + 0.15, math.sin(a) * rad)
						c.b.CFrame = cf * CFrame.new(math.cos(a) * rad, -rig.feet + 0.15 + h, math.sin(a) * rad)
						if c.bm then
							c.bm.Transparency = NumberSequence.new(1 - 0.92 * vis)
						end
					end
					riseRing.Size = Vector3.new(rad * 2.1, 0.02, rad * 2.1)
					riseRing.CFrame = feetOf(rig, cf, 0.4 + span(k, 0.12, 0.88) * 14) * CFrame.Angles(0, -k * 6, 0)
					for _, img in riseImgs do
						img.ImageTransparency = 1 - 0.85 * vis
					end
					w1(span(k, 0.18, 0.85), feetOf(rig, cf, 0.24), 24)
					w2(span(k, 0.35, 1), feetOf(rig, cf, 0.3), 26)
					if k > 0.18 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 1.5, 0), "neo_mote", PK, 65, 16)
						T.blast(rig, f, cf * CFrame.new(0, 3, 0), "neo_mote", CY, 45, 14)
						T.shake(rig, 0.45, 0.6)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Bubble Pop (Common)
	-- Iridescent candy bubbles float up and pop; six wobbling bubbles with
	-- pastel glow halos bob round you at varied heights.
	-- Flare: a ring of bubbles swells out round you and bursts all at once.
	P.bubble_pop = "bub_"
	Designs.bubble_pop = function(rig)
		local PK, BL, MINT = C(255, 130, 210), C(120, 200, 255), C(140, 245, 225)
		local foot = base(rig, "bub", {
			dark = C(45, 15, 60),
			bright = C(255, 175, 235),
			colour = PK,
			accent = BL,
			darkSize = 13.5,
			brightSize = 10.5,
			shell = 8.4,
		})
		emitter(rig, foot, "Bubbles", {
			texture = "bub_bubble",
			color = ColorSequence.new(PK, BL),
			size = seq({ { 0, 0.3 }, { 0.8, 1.15 }, { 1, 1.4 } }),
			transparency = seq({ { 0, 1 }, { 0.1, 0.08 }, { 0.85, 0.15 }, { 1, 1 } }),
			rate = 11,
			life = { 2, 2.8 },
			speed = { 1.5, 2.6 },
			spread = 14,
			emission = 0.35,
			brightness = 1.6,
			shape = CYLINDER,
			rotSpeed = 20,
		}, true)
		sparkle(rig, "bub_mote", C(255, 230, 250), 7, 1.25)
		local big = {}
		local specs = {
			{ sz = 2.4, r = 3.1, y = 1.8, sp = 0.5, col = PK },
			{ sz = 2.1, r = 3.3, y = 0.6, sp = -0.45, col = BL },
			{ sz = 2.5, r = 2.8, y = 2.7, sp = 0.55, col = MINT },
			{ sz = 1.45, r = 3.7, y = -0.3, sp = 0.72, col = BL },
			{ sz = 1.35, r = 2.4, y = 3.4, sp = -0.68, col = PK },
			{ sz = 1.6, r = 3.5, y = 1.4, sp = 0.6, col = MINT },
		}
		for i, sp in specs do
			local p = solid(rig, "BigBubble" .. i, "bub_bubble", sp.sz, sp.sz, 1.2)
			local g = if i <= 3 then glow(rig, "BubbleGlow" .. i, "bub_glow", sp.sz * 1.45, sp.col, 0.55, 1.55) else nil
			table.insert(big, { p = p, g = g, sp = sp, ph = i * 1.05 })
		end
		wave(rig, "bub_ground", 3.2, 9.5, { PK, BL, MINT }, 0.25)
		rig.step = function(t: number, _dt: number, cf: CFrame)
			for _, b in big do
				local a = t * b.sp.sp + b.ph
				local pos = cf
					* CFrame.new(math.cos(a) * b.sp.r, b.sp.y + math.sin(t * 1.3 + b.ph) * 1.1, math.sin(a) * b.sp.r)
				b.p.CFrame = pos
				if b.g then
					b.g.CFrame = camPush(pos.Position, 0.25)
				end
				local w = b.sp.sz * (1 + math.sin(t * 2.4 + b.ph) * 0.08)
				local h = b.sp.sz * (1 - math.sin(t * 2.4 + b.ph) * 0.08)
				resize(b.p, w, h)
			end
		end
		rig.flare = function()
			-- Iridescent Bubble Storm: 2-tier sphere of 16 shimmering giant bubbles expands
			-- outward and chain-pops in a glittering cascade of pastel sparkles!
			T.stagedFlare(rig, 2.8, function(f)
				local ring = {}
				for i = 1, 16 do
					local p = flarePieces(rig, f, function()
						return solid(rig, "FlareBubble" .. i, "bub_bubble", 1.8)
					end)
					local hi = i > 8
					ring[i] = {
						p = p,
						a = ((if hi then i - 8 else i) - 1) / 8 * TAU + (if hi then 0.39 else 0),
						hi = hi,
						popAt = 0.46 + (i % 4) * 0.06,
						popped = false,
					}
				end
				local w1 = expander(rig, f, "FlareWave1", "bub_ground", PK)
				local w2 = expander(rig, f, "FlareWave2", "bub_ground", MINT)
				return function(k, _dt, cf)
					local q = span(k, 0, 0.5)
					for _, b in ring do
						local r = 1.2 + q * (if b.hi then 7.5 else 10.5)
						local y = (if b.hi then 3.2 else 0.6) + q * (if b.hi then 4.5 else 1.8)
						b.p.CFrame = cf * CFrame.new(math.cos(b.a + q * 1.2) * r, y, math.sin(b.a + q * 1.2) * r)
						if not b.popped then
							resize(b.p, 1.4 + q * 2.4)
						end
						if k > b.popAt and not b.popped then
							b.popped = true
							resize(b.p, 0)
							local col = if b.hi then MINT else (if b.a > 3 then BL else PK)
							T.burst(rig, f, b.p.CFrame, {
								texture = "bub_mote",
								color = hot(col),
								size = seq({ { 0, 0.95 }, { 1, 0 } }),
								rate = 0,
								life = { 0.35, 0.6 },
								speed = { 7, 12 },
								spread = 180,
								emission = 0.85,
								brightness = 2.4,
							}, 14)
						end
					end
					w1(span(k, 0.48, 0.92), feetOf(rig, cf, 0.24), 24)
					w2(span(k, 0.6, 1), feetOf(rig, cf, 0.3), 22)
				end
			end)
		end
	end

	------------------------------------------------------------ Marquee (Uncommon)
	-- Three rings of showtime marquee bulbs orbit you, a glowing chase wave
	-- sweeping round them above four rising theatre beams.
	-- Flare: the bulbs race round, the rings swell and every bulb flashes gold.
	P.marquee = "mrq_"
	Designs.marquee = function(rig)
		local BULB, RED = C(255, 224, 130), C(255, 70, 95)
		base(rig, "mrq", {
			dark = C(60, 10, 20),
			bright = C(255, 205, 125),
			colour = BULB,
			accent = RED,
			darkSize = 14.5,
			brightSize = 10.5,
		})
		local rings = {
			{ n = 16, r = 3.5, y = -0.6, tilt = 0.12, speed = 0.8, size = 1.0, bulbs = {} },
			{ n = 12, r = 2.5, y = 2.2, tilt = -0.24, speed = -1.2, size = 0.82, bulbs = {} },
			{ n = 8, r = 1.75, y = 4.1, tilt = 0.18, speed = 1.5, size = 0.72, bulbs = {} },
		}
		for ri, ring in rings do
			for k = 1, ring.n do
				local p, img = glow(rig, "Bulb" .. ri .. "_" .. k, "mrq_bulb", ring.size, BULB, 0, 2)
				table.insert(ring.bulbs, { p = p, img = img, k = k })
			end
		end
		local chaseGlow = glow(rig, "ChaseGlow", "mrq_glow", 3, GOLD, 0.35, 1.9)
		local posts = {}
		for i = 1, 4 do
			local a, b = holder(rig, "MarqFoot" .. i), holder(rig, "MarqTop" .. i)
			T.beam(rig, "MarqBeam" .. i, a, b, "mrq_glow", {
				width = 0.55,
				width1 = 0.1,
				length = 4,
				speed = 0,
				color = if i % 2 == 0 then RED else BULB,
				transparency = 0.45,
				emission = 0.65,
				brightness = 1.8,
			})
			posts[i] = { a = a, b = b, i = i }
		end
		sparkle(rig, "mrq_mote", BULB, 6, 1.3)
		wave(rig, "mrq_ground", 2.6, 10.5, { BULB, RED }, 0.25)
		local race = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			for ri, ring in rings do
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
							then (if (t * 12) % 1 < 0.5 then 0 else 0.25)
							elseif lit then 0
							else 0.5
					end
				end
				if ri == 1 then
					local ca = (-t * 2.6) + spin
					chaseGlow.CFrame = centre * CFrame.new(math.cos(ca) * r, 0, math.sin(ca) * r)
				end
			end
			for _, po in posts do
				local a = (po.i - 1) / 4 * TAU + t * 0.25
				local h = 2.4 + 1.2 * math.abs(math.sin(t * 2.2 + po.i)) + race * 3.5
				po.a.CFrame = cf * CFrame.new(math.cos(a) * 4.2, -rig.feet + 0.15, math.sin(a) * 4.2)
				po.b.CFrame = cf * CFrame.new(math.cos(a) * 3.8, -rig.feet + 0.15 + h, math.sin(a) * 3.8)
			end
			race = math.max(0, race - dt * 0.6)
		end
		rig.flare = function()
			-- Opening Night Spotlight Premiere: 6 crossing theatre searchlights sweep the
			-- sky overhead as the marquee bulbs flash gold & dual red-carpet shockwaves roll out!
			T.stagedFlare(rig, 2.8, function(f)
				local lights = flarePieces(rig, f, function()
					local ls = {}
					for i = 1, 6 do
						local a, b = holder(rig, "PremBot" .. i), holder(rig, "PremTop" .. i)
						local bm = T.beam(rig, "PremBeam" .. i, a, b, "mrq_glow", {
							width = 0.8,
							width1 = 3.2,
							length = 12,
							speed = 0,
							color = if i % 2 == 0 then RED else GOLD,
							transparency = 1,
							emission = 0.85,
							brightness = 2.3,
						})
						ls[i] = { a = a, b = b, bm = bm }
					end
					return ls
				end)
				local w1 = expander(rig, f, "FlareWave1", "mrq_ground", GOLD)
				local w2 = expander(rig, f, "FlareWave2", "mrq_ground", RED)
				local fired = false
				return function(k, _dt, cf)
					race = math.max(race, span(k, 0, 0.25) * (1 - span(k, 0.82, 1)))
					local vis = span(k, 0.08, 0.22) * (1 - span(k, 0.74, 0.98))
					for i, l in lights do
						local a = (i - 1) / 6 * TAU + k * 1.4
						local sw = math.sin(k * 9 + i) * 6
						l.a.CFrame = cf * CFrame.new(math.cos(a) * 6.8, -rig.feet + 0.15, math.sin(a) * 6.8)
						l.b.CFrame = cf * CFrame.new(-math.cos(a) * 6 + sw, 26, -math.sin(a) * 6)
						if l.bm then
							l.bm.Transparency = NumberSequence.new(1 - 0.82 * vis, 1)
						end
					end
					w1(span(k, 0.22, 0.88), feetOf(rig, cf, 0.24), 26)
					w2(span(k, 0.36, 1), feetOf(rig, cf, 0.3), 24)
					if k > 0.24 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 2.5, 0), "mrq_mote", GOLD, 80, 18)
						T.shake(rig, 0.45, 0.6)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Ticker Tape (Uncommon)
	-- Six luminous streamers spiral up round you with glowing tips and a
	-- spinning waist ribbon ring; paper bits flutter down.
	-- Flare: a storm of ticker tape bursts upward, the streamers shooting high.
	P.ticker_tape = "tkt_"
	Designs.ticker_tape = function(rig)
		local COLS = { GOLD, C(255, 255, 255), C(255, 90, 160), C(70, 200, 255) }
		local foot = base(rig, "tkt", {
			dark = C(40, 30, 10),
			bright = C(255, 232, 155),
			colour = C(255, 220, 120),
			accent = COLS[3],
			darkSize = 14.5,
			brightSize = 10.5,
		})
		local heads = {}
		for i = 1, 6 do
			local c = COLS[(i - 1) % 4 + 1]
			local h, hImg = glow(rig, "Streamer" .. i, "tkt_mote", 0.9, c, 0.05, 1.9)
			local g = glow(rig, "StreamerGlow" .. i, "tkt_glow", 1.7, c, 0.45, 1.65)
			local tr = T.trail(rig, h, "tkt_tape", c, 0.6)
			if tr then
				tr.Lifetime = 0.95
				tr.LightEmission = 0.45
			end
			table.insert(heads, { h = h, img = hImg, g = g, tr = tr, ph = (i - 1) / 6 })
		end
		local halo, haloImgs = disc(rig, "TapeHalo", 6.2, "tkt_ground", GOLD, 0.2, 1.8)
		local paper = follower(rig, "Paper", CFrame.new(0, 7, 0), Vector3.new(6, 0.2, 6))
		emitter(rig, paper, "Paper", {
			texture = "tkt_mote",
			color = ColorSequence.new(C(255, 240, 200), C(255, 160, 210)),
			size = NumberSequence.new(0.38),
			transparency = seq({ { 0, 1 }, { 0.1, 0 }, { 0.85, 0 }, { 1, 1 } }),
			rate = 12,
			life = { 2.5, 3.5 },
			speed = { 1, 2 },
			spread = 30,
			direction = BOTTOM,
			rotSpeed = 300,
			emission = 0.25,
			brightness = 1.6,
			shape = DISC,
			volume = true,
		}, true)
		rising(rig, foot, "Glints", "tkt_mote", GOLD, 8, 0.45)
		sparkle(rig, "tkt_mote", GOLD, 4, 1.1)
		wave(rig, "tkt_ground", 3, 9.5, COLS, 0.25)
		local storm = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			for _, s in heads do
				local u = (t * (0.4 + storm * 1.2) + s.ph) % 1
				local a = u * TAU * 2 + s.ph * TAU
				local r = 2.8 - u * 0.8
				local pos = cf * CFrame.new(math.cos(a) * r, -rig.feet + 0.4 + u * (7.2 + storm * 10), math.sin(a) * r)
				s.h.CFrame = pos
				s.g.CFrame = camPush(pos.Position, 0.22)
				if s.img then
					s.img.Rotation = (t * 240 + s.ph * 360) % 360
				end
				if s.tr then
					s.tr.Enabled = u > 0.04 and u < 0.97 -- (no streak back down)
				end
			end
			halo.CFrame = cf * CFrame.new(0, 0.9, 0) * CFrame.Angles(0.22, t * (0.8 + storm * 3), 0.1)
			for _, img in haloImgs do
				img.ImageTransparency = 0.22 + 0.15 * math.sin(t * 2)
			end
			storm = math.max(0, storm - dt * 0.6)
		end
		rig.flare = function()
			-- Championship Parade Tornado: rising spiral ribbon tornado rockets 22 studs
			-- skyward with dual staggered multi-color ticker-tape cannon blasts!
			T.stagedFlare(rig, 2.8, function(f)
				local rings = flarePieces(rig, f, function()
					local rs = {}
					for i = 1, 3 do
						local p, imgs = disc(rig, "TornadoRing" .. i, 4, "tkt_ground", COLS[i], 1, 2.05)
						rs[i] = { p = p, imgs = imgs, off = (i - 1) * 0.14 }
					end
					return rs
				end)
				local w1 = expander(rig, f, "FlareWave1", "tkt_ground", GOLD)
				local w2 = expander(rig, f, "FlareWave2", "tkt_ground", COLS[3])
				local s1, s2 = false, false
				return function(k, _dt, cf)
					storm = math.max(storm, span(k, 0, 0.25) * (1 - span(k, 0.8, 1)))
					for i, r in rings do
						local u = span(k, r.off, math.min(1, r.off + 0.72))
						local s = 4 + u * 13
						r.p.Size = Vector3.new(s, 0.02, s)
						r.p.CFrame = feetOf(rig, cf, 0.4 + u * 18) * CFrame.Angles(0.15, k * (9 + i * 2), 0)
						for _, img in r.imgs do
							img.ImageTransparency = if u <= 0 or u >= 1 then 1 else 0.08 + 0.92 * u
						end
					end
					w1(span(k, 0.06, 0.8), feetOf(rig, cf, 0.24), 24)
					w2(span(k, 0.35, 1), feetOf(rig, cf, 0.3), 22)
					if k > 0.06 and not s1 then
						s1 = true
						for _, c in COLS do
							T.burst(rig, f, feetOf(rig, cf, 0.5), {
								texture = "tkt_mote",
								color = c,
								size = NumberSequence.new(0.65),
								transparency = seq({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }),
								rate = 0,
								life = { 1.8, 2.6 },
								speed = { 18, 28 },
								spread = 28,
								accel = Vector3.new(0, -10, 0),
								rotSpeed = 520,
								emission = 0.3,
								brightness = 1.75,
							}, 34)
						end
						T.shake(rig, 0.4, 0.5)
					end
					if k > 0.38 and not s2 then
						s2 = true
						T.blast(rig, f, cf * CFrame.new(0, 6, 0), "tkt_mote", GOLD, 55, 16)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Alphabet Orbit (Uncommon)
	-- Glowing letters with halos and ribbons orbit you on tilted paths inside
	-- a floating glyph ring. Flare: they snap into W-O-R-D over your head.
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
			bright = C(195, 205, 255),
			colour = C(160, 180, 255),
			accent = GOLD,
			darkSize = 14.5,
			brightSize = 11.2,
		})
		local letters = {}
		for i, l in LETTERS do
			local p, img = glow(rig, "Letter" .. i, l[1], 1.95, l[2], 0, 2)
			local g, gImg = glow(rig, "LetterGlow" .. i, "abc_glow", 3.2, l[2], 0.45, 1.65)
			if i <= 4 then
				T.trail(rig, p, "abc_mote", l[2], 0.45)
			end
			table.insert(
				letters,
				{ p = p, img = img, g = g, gImg = gImg, i = i, tilt = (i - 3) * 0.3, speed = 0.75 + i * 0.12 }
			)
		end
		local glyphRing, glyphImgs = disc(rig, "GlyphRing", 7.4, "abc_ground", C(185, 200, 255), 0.22, 1.85)
		rising(rig, foot, "Glyphs", "abc_mote", C(200, 210, 255), 7, 0.55)
		sparkle(rig, "abc_glow", C(200, 210, 255), 5, 1.1)
		wave(rig, "abc_ground", 3.4, 10.5, { B.cold, B.warm, B.hot, GOLD }, 0.25)
		local snap = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local right = camRight(cf)
			for _, l in letters do
				local a = t * l.speed + l.i * 1.26
				local orbit = cf
					* CFrame.new(0, 0.7, 0)
					* CFrame.Angles(l.tilt, 0, 0)
					* CFrame.new(math.cos(a) * 3.4, 0, math.sin(a) * 3.4)
				local word = CFrame.new(cf.Position + Vector3.new(0, 4.3, 0) + right * ((math.min(l.i, 4) - 2.5) * 1.8))
				if l.i == 5 then
					word = CFrame.new(cf.Position + Vector3.new(0, 6, 0))
				end
				local pos = orbit:Lerp(word, snap)
				l.p.CFrame = pos
				l.g.CFrame = camPush(pos.Position, 0.25)
				resize(l.p, 1.95 + snap * 1.1)
				resize(l.g, 3.2 + snap * 1.4)
				if l.img then
					local fade = math.abs(math.sin(t * 0.6 + l.i))
					local tr = (1 - snap) * (if fade < 0.18 then 0.5 else 0) + (if l.i == 5 then snap else 0)
					l.img.ImageTransparency = tr
					if l.gImg then
						l.gImg.ImageTransparency = math.min(1, 0.45 + tr * 0.55)
					end
				end
			end
			glyphRing.CFrame = cf * CFrame.new(0, 0.9, 0) * CFrame.Angles(0.28, -t * 0.5, 0.14)
			for _, img in glyphImgs do
				img.ImageTransparency = 0.22 + 0.15 * math.sin(t * 1.4)
			end
			snap = math.max(0, snap - dt * 0.9)
		end
		rig.flare = function()
			-- Word Master Flash: W-O-R-D snaps huge overhead backed by 4 vertical
			-- band-colored light columns + dual glyph shockwaves!
			T.stagedFlare(rig, 2.8, function(f)
				local cols = { B.cold, B.warm, B.hot, GOLD }
				local beams, crown, crownImgs = flarePieces(rig, f, function()
					local bs = {}
					for i = 1, 4 do
						local a, b = holder(rig, "WordBot" .. i), holder(rig, "WordTop" .. i)
						local bm = T.beam(rig, "WordBeam" .. i, a, b, "abc_glow", {
							width = 1.6,
							width1 = 0.4,
							length = 8,
							speed = 0,
							color = cols[i],
							transparency = 1,
							emission = 0.85,
							brightness = 2.2,
						})
						bs[i] = { a = a, b = b, bm = bm }
					end
					local cr, cri = disc(rig, "WordHalo", 8, "abc_ground", GOLD, 1, 2.1)
					return bs, cr, cri
				end)
				local w1 = expander(rig, f, "FlareWave1", "abc_ground", GOLD)
				local w2 = expander(rig, f, "FlareWave2", "abc_ground", B.cold)
				local fired = false
				return function(k, _dt, cf)
					snap = math.max(snap, span(k, 0, 0.22) * (1 - span(k, 0.78, 0.98)))
					local right = camRight(cf)
					local vis = span(k, 0.18, 0.3) * (1 - span(k, 0.74, 0.96))
					for i, b in beams do
						local baseP = cf.Position + right * ((i - 2.5) * 2.1) + Vector3.new(0, -rig.feet + 0.2, 0)
						b.a.CFrame = CFrame.new(baseP)
						b.b.CFrame = CFrame.new(baseP + Vector3.new(0, 6 + vis * 16, 0))
						if b.bm then
							b.bm.Transparency = NumberSequence.new(1 - 0.85 * vis, 1)
						end
					end
					crown.Size = Vector3.new(8 + vis * 6, 0.02, 8 + vis * 6)
					crown.CFrame = cf * CFrame.new(0, 4.4, 0) * CFrame.Angles(0, k * 6, 0)
					for _, img in crownImgs do
						img.ImageTransparency = 1 - 0.85 * vis
					end
					w1(span(k, 0.24, 0.88), feetOf(rig, cf, 0.24), 24)
					w2(span(k, 0.38, 1), feetOf(rig, cf, 0.3), 22)
					if k > 0.25 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 4.3, 0), "abc_glow", GOLD, 75, 17)
						T.shake(rig, 0.45, 0.55)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Soundwave (Rare)
	-- Rings of sound pulse out from your waist to a beat, sixteen equalizer
	-- bars with glowing peak caps bounce round your feet, tilted harmonic
	-- rings shimmer at shoulder height, and notes float up.
	-- Flare: the bass drop sucks everything in, then a shockwave crosses the floor.
	P.soundwave = "snd_"
	Designs.soundwave = function(rig)
		local CY, MAG = C(80, 225, 255), C(210, 90, 255)
		local BEAT = 0.5
		local foot = base(rig, "snd", {
			dark = C(15, 10, 50),
			bright = CY,
			colour = CY,
			accent = MAG,
			darkSize = 15,
			brightSize = 11.5,
		})
		local rings = {}
		for i = 1, 4 do
			local p, imgs = disc(rig, "Beat" .. i, 2, "snd_ring", CY, 1, 2)
			rings[i] = { p = p, imgs = imgs, i = i }
		end
		local harmonics = {}
		for i, sp in
			{
				{ size = 6.2, tilt = 0.35, speed = 0.7, y = 2.1, col = CY },
				{ size = 5.4, tilt = -0.4, speed = -0.95, y = 2.6, col = MAG },
			}
		do
			local p, imgs = disc(rig, "Harmonic" .. i, sp.size, "snd_ring", sp.col, 0.25, 1.95)
			harmonics[i] = { p = p, imgs = imgs, sp = sp }
		end
		local bars = {}
		local NBARS = 16
		for i = 1, NBARS do
			local col = if i % 2 == 0 then MAG else CY
			local a, b = holder(rig, "BarFoot" .. i), holder(rig, "BarTop" .. i)
			local bm = T.beam(rig, "Bar" .. i, a, b, "snd_glow", {
				width = 0.48,
				length = 4,
				speed = 0,
				color = col,
				transparency = 0.12,
				emission = 0.75,
				brightness = 2.05,
			})
			if bm then
				bm.TextureMode = Enum.TextureMode.Stretch
			end
			local cap = glow(rig, "BarCap" .. i, "snd_glow", 0.8, col, 0.15, 2.1)
			bars[i] = { a = a, b = b, cap = cap, i = i }
		end
		emitter(rig, foot, "Notes", {
			texture = "snd_mote",
			color = ColorSequence.new(CY, MAG),
			size = seq({ { 0, 0 }, { 0.2, 0.75 }, { 1, 0.45 } }),
			transparency = seq({ { 0, 1 }, { 0.15, 0 }, { 0.8, 0.2 }, { 1, 1 } }),
			rate = 8,
			life = { 1.8, 2.4 },
			speed = { 2, 3 },
			spread = 20,
			rotSpeed = 30,
			emission = 0.7,
			brightness = 2,
			shape = CYLINDER,
		}, true)
		sparkle(rig, "snd_mote", CY, 4, 1.15)
		wave(rig, "snd_ground", 2, 12.5, { CY, MAG }, 0.25)
		local drop = 0 -- 0..1: everything pulled in before the shockwave
		rig.step = function(t: number, _dt: number, cf: CFrame)
			local beat = (t % BEAT) / BEAT
			local kick = (1 - beat) ^ 3
			for _, r in rings do
				local u = ((t / BEAT + (r.i - 1)) % 4) / 4
				local s = (2 + u * 12.5) * (1 - drop)
				r.p.Size = Vector3.new(s, 0.02, s)
				r.p.CFrame = cf * CFrame.new(0, 0.2, 0)
				for _, img in r.imgs do
					img.ImageColor3 = if r.i % 2 == 0 then MAG else CY
					img.ImageTransparency = 0.04 + 0.96 * u
				end
			end
			for _, hm in harmonics do
				local sp = hm.sp
				local s = (sp.size + kick * 0.6) * (1 - drop * 0.7)
				hm.p.Size = Vector3.new(s, 0.02, s)
				hm.p.CFrame = cf * CFrame.new(0, sp.y, 0) * CFrame.Angles(sp.tilt, t * sp.speed, 0)
			end
			for _, b in bars do
				local a = (b.i - 1) / NBARS * TAU + t * 0.3
				local h = (0.45 + 2.8 * math.abs(math.sin(t * 3.4 + b.i * 1.3)) * (0.45 + 0.55 * kick)) * (1 - drop)
				local at = cf * CFrame.new(math.cos(a) * 3.1, -rig.feet + 0.15, math.sin(a) * 3.1)
				local topAt = at * CFrame.new(0, h + 0.08, 0)
				b.a.CFrame = at
				b.b.CFrame = topAt
				b.cap.CFrame = topAt * CFrame.new(0, 0.15, 0)
			end
			if rig.light then
				rig.light.Brightness = 0.75 + 0.65 * kick
			end
		end
		rig.flare = function()
			-- Sub-Bass Festival Drop: everything pulls tightly in during the build, then
			-- 8 towering cyan/magenta festival laser columns blast 24 studs into the sky
			-- with 3 rapid staggered bass shockwaves!
			T.stagedFlare(rig, 3.0, function(f)
				local lasers = flarePieces(rig, f, function()
					local ls = {}
					for i = 1, 8 do
						local a, b = holder(rig, "DropBot" .. i), holder(rig, "DropTop" .. i)
						local bm = T.beam(rig, "DropLaser" .. i, a, b, "snd_glow", {
							width = 1.2,
							width1 = 0.35,
							length = 10,
							speed = 0,
							color = if i % 2 == 0 then MAG else CY,
							transparency = 1,
							emission = 0.9,
							brightness = 2.4,
						})
						ls[i] = { a = a, b = b, bm = bm }
					end
					return ls
				end)
				local w1 = expander(rig, f, "Shock1", "snd_ring", CY)
				local w2 = expander(rig, f, "Shock2", "snd_ground", MAG)
				local w3 = expander(rig, f, "Shock3", "snd_ring", CY)
				local fired = false
				return function(k, _dt, cf)
					drop = span(k, 0, 0.32) * (1 - span(k, 0.35, 0.52))
					local vis = span(k, 0.34, 0.42) * (1 - span(k, 0.74, 0.96))
					local rad = 5.2 + span(k, 0.35, 0.96) * 5
					for i, l in lasers do
						local a = (i - 1) / 8 * TAU + k * 2.2
						local h = (14 + 10 * math.abs(math.sin(k * 18 + i))) * vis
						l.a.CFrame = cf * CFrame.new(math.cos(a) * rad, -rig.feet + 0.15, math.sin(a) * rad)
						l.b.CFrame = cf
							* CFrame.new(math.cos(a) * (rad + 2.5), -rig.feet + 0.15 + h, math.sin(a) * (rad + 2.5))
						if l.bm then
							l.bm.Transparency = NumberSequence.new(1 - 0.92 * vis, 1)
						end
					end
					w1(span(k, 0.35, 0.78), feetOf(rig, cf, 0.24), 36)
					w2(span(k, 0.44, 0.9), feetOf(rig, cf, 0.3), 30)
					w3(span(k, 0.56, 1), feetOf(rig, cf, 0.36), 34)
					if k > 0.35 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 1.5, 0), "snd_mote", CY, 85, 22)
						T.blast(rig, f, cf * CFrame.new(0, 3, 0), "snd_mote", MAG, 50, 18)
						T.shake(rig, 0.65, 0.9)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Crystal Facets (Rare)
	-- Faceted crystals with soft prism halos turn round you on two tilted
	-- orbits, upper shards tethered to your chest inside a floating prism ring.
	-- Flare: the crystals fly out and shatter into sparkles, then re-form.
	P.crystal_facets = "cry_"
	Designs.crystal_facets = function(rig)
		local ICE, LIL = C(140, 225, 255), C(205, 150, 255)
		base(rig, "cry", {
			dark = C(10, 25, 60),
			bright = ICE,
			colour = ICE,
			accent = LIL,
			darkSize = 15,
			brightSize = 11.5,
		})
		local heart = follower(rig, "Heart", CFrame.new(0, 0.6, 0))
		local crystals = {}
		for i = 1, 8 do
			local p, img = solid(rig, "Crystal" .. i, "cry_crystal", 1.2, 2.35, 1.2)
			local g, gImg = glow(rig, "CrystalGlow" .. i, "cry_glow", 2.7, if i % 2 == 0 then LIL else ICE, 0.45, 1.7)
			local tether = nil
			if i > 5 then
				tether = T.beam(rig, "Tether" .. i, p, heart, "cry_glow", {
					width = 0.22,
					width1 = 0.08,
					length = 3,
					speed = 2,
					color = LIL,
					transparency = 0.45,
					emission = 0.7,
					brightness = 1.8,
				})
			end
			table.insert(
				crystals,
				{ p = p, img = img, g = g, gImg = gImg, tether = tether, i = i, ring = if i <= 5 then 1 else 2 }
			)
		end
		local prismRing, prismImgs = disc(rig, "PrismRing", 8.2, "cry_ground", LIL, 0.24, 1.9)
		T.pullIn(rig, heart, "cry_mote", ICE, C(255, 255, 255), 22)
		sparkle(rig, "cry_mote", ICE, 9, 1.35)
		local glints = follower(rig, "GlintRing", CFrame.new(0, 0.4, 0), Vector3.new(7.4, 0.2, 7.4))
		emitter(rig, glints, "Glints", {
			texture = "cry_glow",
			color = ColorSequence.new(ICE, LIL),
			size = seq({ { 0, 0.2 }, { 0.5, 0.95 }, { 1, 0 } }),
			rate = 10,
			life = { 0.8, 1.2 },
			speed = { 0.3, 0.6 },
			emission = 0.7,
			brightness = 1.9,
			shape = DISC,
		}, true)
		wave(rig, "cry_ground", 3, 11.5, { ICE, LIL }, 0.25)
		local out, gone = 0, 0
		rig.step = function(t: number, _dt: number, cf: CFrame)
			for _, c in crystals do
				local n = if c.ring == 1 then 5 else 3
				local idx = if c.ring == 1 then c.i else c.i - 5
				local a = (idx - 1) / n * TAU + t * (if c.ring == 1 then 0.6 else -0.9)
				local r = (if c.ring == 1 then 3.3 else 2.3) + out * 11
				local y = (if c.ring == 1 then 0.1 else 2.7) + math.sin(t * 1.5 + c.i) * 0.3
				local centre = cf * CFrame.Angles(if c.ring == 1 then 0.15 else -0.3, 0, 0)
				local pos = centre * CFrame.new(math.cos(a) * r, y, math.sin(a) * r)
				c.p.CFrame = pos
				c.g.CFrame = camPush(pos.Position, 0.25)
				if c.img then
					c.img.Rotation = math.sin(t * 1.2 + c.i) * 15
					c.img.ImageTransparency = gone
				end
				if c.gImg then
					c.gImg.ImageTransparency = math.min(1, 0.42 + gone * 0.58)
				end
				if c.tether then
					c.tether.Transparency = NumberSequence.new(math.min(1, 0.45 + gone * 0.55))
				end
			end
			prismRing.CFrame = cf * CFrame.new(0, 1.1, 0) * CFrame.Angles(0.24, -t * 0.45, -0.15)
			for _, img in prismImgs do
				img.ImageTransparency = 0.24 + 0.14 * math.sin(t * 1.6)
			end
		end
		rig.flare = function()
			-- Prismatic Shatter Cathedral: 8 crystal shards expand into a laser-linked
			-- octagonal prism cage with a central spire beam, then shatter in a diamond storm!
			T.stagedFlare(rig, 3.0, function(f)
				local nodes, beams, spireBot, spireTop, spireBeam = flarePieces(rig, f, function()
					local ns, bs = {}, {}
					for i = 1, 8 do
						ns[i] = holder(rig, "PrismNode" .. i)
					end
					for i = 1, 8 do
						bs[i] = T.beam(rig, "PrismEdge" .. i, ns[i], ns[i % 8 + 1], "cry_glow", {
							width = 0.7,
							length = 4,
							speed = 4,
							color = if i % 2 == 0 then LIL else ICE,
							transparency = 1,
							emission = 0.9,
							brightness = 2.3,
						})
					end
					local sb, st = holder(rig, "SpireBot"), holder(rig, "SpireTop")
					local sbm = T.beam(rig, "PrismSpire", sb, st, "cry_glow", {
						width = 3.5,
						width1 = 0.8,
						length = 10,
						speed = 0,
						color = ICE,
						transparency = 1,
						emission = 0.85,
						brightness = 2.3,
					})
					return ns, bs, sb, st, sbm
				end)
				local w1 = expander(rig, f, "FlareWave1", "cry_ground", ICE)
				local w2 = expander(rig, f, "FlareWave2", "cry_ground", LIL)
				local fired = false
				return function(k, _dt, cf)
					out = span(k, 0, 0.34) * (1 - span(k, 0.65, 0.95))
					gone = span(k, 0.34, 0.42) * (1 - span(k, 0.65, 0.9))
					local cageVis = span(k, 0.05, 0.2) * (1 - span(k, 0.34, 0.42))
					local r = 3.5 + out * 9.5
					for i = 1, 8 do
						local a = (i - 1) / 8 * TAU + k * 2.4
						nodes[i].CFrame = cf
							* CFrame.new(math.cos(a) * r, 2.2 + math.sin(k * 6 + i) * 0.8, math.sin(a) * r)
						if beams[i] then
							beams[i].Transparency = NumberSequence.new(1 - 0.9 * cageVis)
						end
					end
					local sVis = span(k, 0.34, 0.44) * (1 - span(k, 0.72, 0.94))
					spireBot.CFrame = feetOf(rig, cf, 0.15)
					spireTop.CFrame = cf * CFrame.new(0, 28, 0)
					if spireBeam then
						spireBeam.Transparency = NumberSequence.new(1 - 0.85 * sVis, 1)
					end
					w1(span(k, 0.34, 0.88), feetOf(rig, cf, 0.24), 28)
					w2(span(k, 0.46, 1), feetOf(rig, cf, 0.3), 24)
					if k > 0.35 and not fired then
						fired = true
						for _, c in crystals do
							T.burst(rig, f, c.p.CFrame, {
								texture = "cry_mote",
								color = hot(ICE),
								size = seq({ { 0, 1.05 }, { 1, 0 } }),
								rate = 0,
								life = { 0.45, 0.8 },
								speed = { 6, 13 },
								spread = 180,
								emission = 0.88,
								brightness = 2.45,
							}, 18)
						end
						T.blast(rig, f, cf * CFrame.new(0, 2.2, 0), "cry_mote", LIL, 55, 19)
						T.shake(rig, 0.55, 0.7)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Firework Fountain (Rare)
	-- Twin showtime fountains of sparks fan out behind you while colourful
	-- comet trails climb into luminous firework blooms overhead.
	-- Flare: three rockets launch and burst in a grand crown overhead.
	P.firework_fountain = "fwk_"
	Designs.firework_fountain = function(rig)
		local COLS = { C(255, 80, 90), GOLD, C(90, 175, 255), C(110, 235, 130) }
		base(rig, "fwk", {
			dark = C(40, 15, 10),
			bright = C(255, 205, 125),
			colour = C(255, 170, 80),
			accent = COLS[1],
			darkSize = 14.5,
			brightSize = 11,
		})
		for i, off in
			{
				CFrame.new(-1.1, -rig.feet + 0.3, 1.1) * CFrame.Angles(0, 0, 0.22),
				CFrame.new(1.1, -rig.feet + 0.3, 1.1) * CFrame.Angles(0, 0, -0.22),
			}
		do
			local fountain = follower(rig, "Fountain" .. i, off, Vector3.new(0.8, 0.2, 0.8))
			emitter(rig, fountain, "Fountain" .. i, {
				texture = "fwk_mote",
				color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, C(255, 255, 255)),
					ColorSequenceKeypoint.new(0.3, GOLD),
					ColorSequenceKeypoint.new(1, C(255, 90, 60)),
				}),
				size = seq({ { 0, 0.55 }, { 1, 0.1 } }),
				rate = 32,
				life = { 1, 1.4 },
				speed = { 12, 16 },
				spread = 10,
				accel = Vector3.new(0, -18, 0),
				emission = 0.85,
				brightness = 2.4,
			}, true)
		end
		local pops = {}
		for i = 1, 4 do
			local p, img = glow(rig, "Pop" .. i, "fwk_burst", 1, COLS[i], 1, 2.05)
			local core, coreImg = glow(rig, "PopCore" .. i, "fwk_glow", 1, COLS[i], 1, 2.15)
			pops[i] = { p = p, img = img, core = core, coreImg = coreImg, ph = (i - 1) / 4 }
		end
		local comets = {}
		for i = 1, 2 do
			local h = glow(rig, "Comet" .. i, "fwk_glow", 1.2, COLS[i], 0.1, 2)
			local tr = T.trail(rig, h, "fwk_mote", GOLD, 0.45)
			if tr then
				tr.Lifetime = 0.45
			end
			comets[i] = { h = h, tr = tr, ph = (i - 1) * 0.5 }
		end
		sparkle(rig, "fwk_mote", GOLD, 6, 1.3)
		wave(rig, "fwk_ground", 3, 11, COLS, 0.25)
		rig.step = function(t: number, _dt: number, cf: CFrame)
			for i, p in pops do
				local period = 1.6
				local u = ((t / period) + p.ph) % 1
				local n = math.floor(t / period + p.ph)
				local a = n * 2.4 + i
				local col = COLS[(n + i) % 4 + 1]
				local pos = cf * CFrame.new(math.cos(a) * 2.7, 5.8 + (n % 3) * 0.9, math.sin(a) * 2.7)
				p.p.CFrame = pos
				p.core.CFrame = camPush(pos.Position, 0.25)
				local sz = 0.7 + 5.2 * math.min(u / 0.4, 1) ^ 0.5
				resize(p.p, sz)
				resize(p.core, sz * 0.65)
				if p.img then
					p.img.ImageColor3 = col
					p.img.ImageTransparency = if u < 0.4 then 0.04 else math.min(1, 0.04 + (u - 0.4) * 2.4)
				end
				if p.coreImg then
					p.coreImg.ImageColor3 = col
					p.coreImg.ImageTransparency = if u < 0.25 then 0.15 else math.min(1, 0.15 + (u - 0.25) * 2.6)
				end
			end
			for i, cm in comets do
				local u = (t * 0.75 + cm.ph) % 1
				local a = u * TAU + i * 3.14
				local r = 2.6 * (1 - u * 0.25)
				cm.h.CFrame = cf * CFrame.new(math.cos(a) * r, -rig.feet + 0.5 + u * 6.5, math.sin(a) * r)
				if cm.tr then
					cm.tr.Enabled = u > 0.05 and u < 0.94
				end
			end
		end
		rig.flare = function()
			-- Grand Finale Barrage: 5 staggered rockets fan across the sky and detonate
			-- into towering twin-layer firework blooms + golden willow showers!
			T.stagedFlare(rig, 3.2, function(f)
				local rockets = {}
				for i = 1, 5 do
					local col = COLS[(i - 1) % 4 + 1]
					local h, bloom, bloomImg, flash, flashImg = flarePieces(rig, f, function()
						local h = holder(rig, "Rocket" .. i)
						emitter(rig, h, "Sparks", {
							texture = "fwk_mote",
							color = hot(GOLD),
							size = seq({ { 0, 0.65 }, { 1, 0 } }),
							rate = 65,
							life = { 0.35, 0.55 },
							speed = { 2, 4 },
							spread = 20,
							direction = BOTTOM,
							emission = 0.85,
							brightness = 2.45,
						})
						local b, bi = glow(rig, "Bloom" .. i, "fwk_burst", 1, col, 1, 2.2)
						local fl, fli = glow(rig, "BloomGlow" .. i, "fwk_glow", 1, col, 1, 2.1)
						return h, b, bi, fl, fli
					end)
					rockets[i] = {
						h = h,
						bloom = bloom,
						img = bloomImg,
						flash = flash,
						flashImg = flashImg,
						col = col,
						at = 0.08 * (i - 1),
						x = (i - 3) * 4.5,
						z = math.abs(i - 3) * 1.4,
						y = 18 + (if i == 3 then 5 else (i % 2) * 2.5),
						done = false,
					}
				end
				local w1 = expander(rig, f, "FlareWave1", "fwk_ground", GOLD)
				local w2 = expander(rig, f, "FlareWave2", "fwk_ground", COLS[1])
				return function(k, _dt, cf)
					for _, r in rockets do
						local up = span(k, r.at, r.at + 0.26)
						local top = cf * CFrame.new(r.x, r.y, r.z)
						r.h.CFrame = feetOf(rig, cf):Lerp(top, up ^ 0.7)
						local e = r.h:FindFirstChildOfClass("ParticleEmitter")
						if e then
							e.Enabled = up > 0 and up < 1
						end
						local q = span(k, r.at + 0.26, r.at + 0.74)
						r.bloom.CFrame = top
						r.flash.CFrame = camPush(top.Position, 0.35)
						local sz = 2 + 18 * q ^ 0.5
						resize(r.bloom, sz)
						resize(r.flash, sz * 0.85)
						if r.img then
							r.img.ImageTransparency = if q <= 0 or q >= 1 then 1 else 0.04 + 0.96 * q
						end
						if r.flashImg then
							r.flashImg.ImageTransparency = if q <= 0 or q >= 1 then 1 else 0.2 + 0.8 * q
						end
						if q > 0 and not r.done then
							r.done = true
							T.burst(rig, f, top, {
								texture = "fwk_mote",
								color = hot(r.col),
								size = seq({ { 0, 1.05 }, { 1, 0 } }),
								rate = 0,
								life = { 1.0, 1.5 },
								speed = { 12, 20 },
								spread = 180,
								accel = Vector3.new(0, -8, 0),
								emission = 0.85,
								brightness = 2.45,
							}, 60)
							T.shake(rig, 0.25, 0.4)
						end
					end
					w1(span(k, 0.28, 0.88), feetOf(rig, cf, 0.24), 26)
					w2(span(k, 0.45, 1), feetOf(rig, cf, 0.3), 24)
				end
			end)
		end
	end

	------------------------------------------------------------ Starburst (Epic)
	-- A blazing triple-layered star wheels behind you with twelve sweeping rays,
	-- orbiting starlight comets and light drawn into its heart.
	-- Flare: the star swells and its rays stretch out across the room.
	P.starburst = "stb_"
	Designs.starburst = function(rig)
		local STAR, ORANGE, HOTW = C(255, 234, 130), C(255, 145, 55), C(255, 250, 220)
		local foot = base(rig, "stb", {
			dark = C(60, 25, 0),
			bright = STAR,
			colour = STAR,
			accent = ORANGE,
			darkSize = 15.5,
			brightSize = 11.5,
		})
		local auraGlow, auraGlowImg = glow(rig, "StarAura", "stb_glow", 11, ORANGE, 0.42, 1.75)
		local star, starImg = glow(rig, "Star", "stb_star", 8.2, STAR, 0.08, 2.05)
		local mid, midImg = glow(rig, "StarMid", "stb_star", 5.8, ORANGE, 0.1, 2.1)
		local inner, innerImg = glow(rig, "StarCore", "stb_star", 3.6, HOTW, 0.04, 2.2)
		local heart = holder(rig, "StarHeart")
		T.pullIn(rig, heart, "stb_mote", C(255, 255, 255), STAR, 26)
		local tips, rays = {}, {}
		local NRAYS = 12
		for i = 1, NRAYS do
			tips[i] = holder(rig, "RayTip" .. i)
			rays[i] = T.beam(rig, "Ray" .. i, heart, tips[i], "stb_ray", {
				width = if i % 2 == 0 then 0.85 else 1.15,
				width1 = 0.1,
				length = 6,
				speed = 0,
				color = if i % 2 == 0 then ORANGE else STAR,
				transparency = 0.16,
				emission = 0.72,
				brightness = 2.05,
			})
			if rays[i] then
				rays[i].TextureMode = Enum.TextureMode.Stretch
			end
		end
		local comets = {}
		for i = 1, 4 do
			local c = if i % 2 == 0 then ORANGE else HOTW
			local p = glow(rig, "StarComet" .. i, "stb_mote", 1.15, c, 0.05, 2.1)
			T.trail(rig, p, "stb_ray", c, 0.45)
			comets[i] = { p = p, i = i, tilt = (i - 2.5) * 0.45 }
		end
		rising(rig, foot, "Embers", "stb_mote", STAR, 12, 0.55)
		sparkle(rig, "stb_mote", STAR, 7, 1.55)
		wave(rig, "stb_ground", 2.8, 12.5, { STAR, ORANGE }, 0.25)
		local swell = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local back = cf * CFrame.new(0, 2.2, 0.95)
			inner.CFrame = back
			mid.CFrame = camPush(back.Position, 0.22)
			star.CFrame = camPush(back.Position, 0.48)
			auraGlow.CFrame = camPush(back.Position, 0.78)
			heart.CFrame = back
			if auraGlowImg then
				auraGlowImg.ImageTransparency = math.max(0.1, 0.42 + 0.12 * math.sin(t * 2.2) - swell * 0.3)
				resize(auraGlow, 11 * (1 + swell * 0.85))
			end
			if starImg then
				starImg.Rotation = (t * 15) % 360
				resize(star, 8.2 * (1 + swell * 1.1))
			end
			if midImg then
				midImg.Rotation = (-t * 24) % 360
				resize(mid, 5.8 * (1 + swell * 0.95))
			end
			if innerImg then
				innerImg.Rotation = (t * 38) % 360
				resize(inner, 3.6 * (1 + swell * 0.8))
			end
			for i, tip in tips do
				local a = (i - 1) / NRAYS * TAU + t * (0.3 + swell * 2.4)
				local len = (if i % 2 == 0 then 4.6 else 6.6) * (1 + math.sin(t * 2 + i) * 0.12) + swell * 28
				tip.CFrame = back * CFrame.new(math.cos(a) * len, math.sin(a) * len, 0.2)
				local r = rays[i]
				if r then
					r.Width0 = (if i % 2 == 0 then 0.85 else 1.15) + swell * 1.6
				end
			end
			for _, cm in comets do
				local a = t * (1.4 + swell * 2) + cm.i * 1.57
				cm.p.CFrame = cf
					* CFrame.new(0, 1.5, 0)
					* CFrame.Angles(cm.tilt, 0, 0)
					* CFrame.new(math.cos(a) * 3.5, 0, math.sin(a) * 3.5)
			end
			swell = math.max(0, swell - dt * 0.6)
		end
		rig.flare = function()
			-- Solar Flare Cataclysm: blazing solar pillar drops from the heavens onto
			-- you as 12 rays stretch 30 studs wide & dual counter-spinning solar rings erupt!
			T.stagedFlare(rig, 3.0, function(f)
				local sTop, sBot, sBeam, sunRing, sunImgs = flarePieces(rig, f, function()
					local st, sb = holder(rig, "SunTop"), holder(rig, "SunBot")
					local bm = T.beam(rig, "SolarPillar", st, sb, "stb_ray", {
						width = 5.5,
						width1 = 9.5,
						length = 12,
						speed = 0,
						color = STAR,
						transparency = 1,
						emission = 0.9,
						brightness = 2.45,
					})
					local sr, sri = disc(rig, "SolarCrown", 4, "stb_ground", ORANGE, 1, 2.2)
					return st, sb, bm, sr, sri
				end)
				local w1 = expander(rig, f, "FlareWave1", "stb_ground", STAR)
				local w2 = expander(rig, f, "FlareWave2", "stb_ground", ORANGE)
				local fired = false
				return function(k, _dt, cf)
					swell = math.max(swell, span(k, 0.06, 0.35) * (1 - span(k, 0.78, 1)))
					local vis = span(k, 0.14, 0.28) * (1 - span(k, 0.74, 0.96))
					sTop.CFrame = cf * CFrame.new(0, 38, 0)
					sBot.CFrame = feetOf(rig, cf, 0.15)
					if sBeam then
						sBeam.Width0 = 3 + vis * 5
						sBeam.Width1 = 6 + vis * 8
						sBeam.Transparency = NumberSequence.new(1 - 0.85 * vis, 1 - 0.5 * vis)
					end
					local ss = 4 + 18 * span(k, 0.22, 0.7)
					sunRing.Size = Vector3.new(ss, 0.02, ss)
					sunRing.CFrame = cf * CFrame.new(0, 2.4, 0) * CFrame.Angles(0.3, k * 8, 0.18)
					for _, img in sunImgs do
						img.ImageTransparency = 1 - 0.88 * vis
					end
					w1(span(k, 0.22, 0.86), feetOf(rig, cf, 0.24), 32)
					w2(span(k, 0.36, 1), feetOf(rig, cf, 0.3), 28)
					if k > 0.24 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 2.2, 0.9), "stb_mote", STAR, 95, 23)
						T.blast(rig, f, cf * CFrame.new(0, 4, 0), "stb_mote", ORANGE, 55, 19)
						T.shake(rig, 0.6, 0.8)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Storm Cell (Epic)
	-- A dense thundercloud churns over your head with rain, crackling sky arcs,
	-- forked ground lightning and swirling wind-vortex rings round your body.
	-- Flare: a lightning strike lands at your feet from high above.
	P.storm_cell = "stc_"
	Designs.storm_cell = function(rig)
		local CLOUD, CLOUD_LIT, BOLT, DEEP_CY = C(70, 78, 112), C(110, 130, 185), C(165, 220, 255), C(95, 165, 255)
		base(rig, "stc", {
			dark = C(10, 15, 42),
			bright = BOLT,
			colour = BOLT,
			accent = DEEP_CY,
			darkSize = 15.5,
			brightSize = 11.5,
		})
		local cloud = follower(rig, "Cloud", CFrame.new(0, 5.9, 0), Vector3.new(5.4, 1.1, 5.4))
		emitter(rig, cloud, "CloudBody", {
			texture = "stc_cloud",
			color = ColorSequence.new(CLOUD, CLOUD_LIT),
			size = seq({ { 0, 3.2 }, { 1, 4.5 } }),
			transparency = seq({ { 0, 1 }, { 0.3, 0.22 }, { 0.7, 0.28 }, { 1, 1 } }),
			rate = 8,
			life = { 2.5, 3.2 },
			speed = { 0.1, 0.3 },
			spread = 180,
			emission = 0.08,
			brightness = 1.1,
			shape = Enum.ParticleEmitterShape.Box,
			volume = true,
		}, true)
		local puffs = {}
		for i = 1, 6 do
			local p, img = glow(
				rig,
				"Puff" .. i,
				"stc_cloud",
				if i <= 2 then 4.2 else 3.4,
				if i % 2 == 0 then CLOUD_LIT else CLOUD,
				0.12,
				1.25
			)
			puffs[i] = { p = p, img = img, i = i, r = if i <= 2 then 0.8 else 2.0, dy = if i <= 2 then 0.35 else -0.1 }
		end
		local flash, flashImg = glow(rig, "CloudFlash", "stc_glow", 8, BOLT, 1, 2.2)
		local vortex1, v1Imgs = disc(rig, "VortexLow", 7.8, "stc_ground", DEEP_CY, 0.3, 1.85)
		local vortex2, v2Imgs = disc(rig, "VortexMid", 5.6, "stc_ground", BOLT, 0.35, 1.95)
		emitter(rig, cloud, "Rain", {
			texture = "stc_mote",
			color = C(195, 228, 255),
			size = NumberSequence.new(0.28),
			squash = 2.5,
			transparency = seq({ { 0, 0.25 }, { 1, 0.65 } }),
			rate = 46,
			life = { 0.45, 0.58 },
			speed = { 12, 14 },
			spread = 4,
			direction = BOTTOM,
			orient = PARALLEL,
			emission = 0.6,
			brightness = 1.8,
			shape = Enum.ParticleEmitterShape.Box,
			volume = true,
		}, true)
		-- forked lightning: 2 ground bolts + 1 crackling intra-cloud arc
		local SEG = 5
		local bolts = {}
		for b = 1, 3 do
			local pts, segs = {}, {}
			for i = 0, SEG do
				pts[i] = holder(rig, "Bolt" .. b .. "Pt" .. i)
			end
			for i = 1, SEG do
				segs[i] = T.beam(rig, "Bolt" .. b .. "_" .. i, pts[i - 1], pts[i], "stc_bolt", {
					width = if b == 3 then 0.35 else 0.55 - i * 0.06,
					width1 = if b == 3 then 0.3 else 0.48 - i * 0.06,
					length = 2,
					speed = 0,
					color = if b == 3 then C(225, 245, 255) else BOLT,
					transparency = 1,
					emission = 0.9,
					brightness = 2.5,
				})
				if segs[i] then
					segs[i].TextureMode = Enum.TextureMode.Stretch
				end
			end
			bolts[b] = { pts = pts, segs = segs, b = b }
		end
		sparkle(rig, "stc_mote", BOLT, 5, 1.15)
		wave(rig, "stc_ground", 3.2, 12, { BOLT, DEEP_CY }, 0.25)
		local strike = 0
		local seed = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local top = cf * CFrame.new(0, 5.9, 0)
			for _, p in puffs do
				local a = p.i * 1.05 + t * 0.28
				p.p.CFrame = top
					* CFrame.new(math.cos(a) * p.r, p.dy + math.sin(t * 1.2 + p.i) * 0.2, math.sin(a) * p.r)
			end
			vortex1.CFrame = cf * CFrame.new(0, -rig.feet + 1.4, 0) * CFrame.Angles(0.12, t * 1.35, 0.06)
			vortex2.CFrame = cf * CFrame.new(0, 0.5, 0) * CFrame.Angles(-0.16, -t * 1.9, -0.08)
			for _, img in v1Imgs do
				img.ImageTransparency = 0.3 + 0.15 * math.sin(t * 2.2)
			end
			for _, img in v2Imgs do
				img.ImageTransparency = 0.35 + 0.15 * math.cos(t * 2.7)
			end
			local period = 1.3
			local u = t % period
			local on = u < 0.2
			local cloudArc = (t % 0.75) < 0.14
			seed = math.floor(t * 10)
			local rnd = Random.new(seed)
			for _, bo in bolts do
				local visible = if bo.b == 3
					then cloudArc
					else (on and ((math.floor(t / period) + bo.b) % 2 == 0 or bo.b == 1))
				local startAt, endAt
				if bo.b == 3 then
					local a1 = rnd:NextNumber() * TAU
					startAt = top * CFrame.new(math.cos(a1) * 2.4, -0.1, math.sin(a1) * 2.4)
					endAt = top * CFrame.new(-math.cos(a1) * 2.4, 0.1, -math.sin(a1) * 2.4)
				else
					local a = rnd:NextNumber() * TAU
					startAt = top
					endAt = cf * CFrame.new(math.cos(a) * 3.1, -rig.feet + 0.1, math.sin(a) * 3.1)
				end
				for i = 0, SEG do
					local q = i / SEG
					local p = startAt.Position:Lerp(endAt.Position, q)
					local jit = if i == 0 or i == SEG then 0 else (if bo.b == 3 then 0.45 else 0.75)
					bo.pts[i].CFrame = CFrame.new(
						p
							+ Vector3.new(
								(rnd:NextNumber() - 0.5) * jit * 2,
								(rnd:NextNumber() - 0.5) * jit,
								(rnd:NextNumber() - 0.5) * jit * 2
							)
					)
				end
				for _, s in bo.segs do
					if s then
						s.Transparency = NumberSequence.new(if visible then 0.04 else 1)
					end
				end
			end
			flash.CFrame = top
			if flashImg then
				flashImg.ImageTransparency = if on or cloudArc then 0.2 else math.max(0.15, 0.85 - strike * 0.7)
			end
			strike = math.max(0, strike - dt * 1.5)
		end
		rig.flare = function()
			-- Supercell Thunderstrike: 3 staggered sky-to-ground mega lightning bolts
			-- slam down around you while a spinning cyclone funnel climbs 18 studs high!
			T.stagedFlare(rig, 3.0, function(f)
				local N = 7
				local strikes, funnel = flarePieces(rig, f, function()
					local st = {}
					for b = 1, 3 do
						local pts, segs = {}, {}
						for i = 0, N do
							pts[i] = holder(rig, "Strike" .. b .. "Pt" .. i)
						end
						for i = 1, N do
							segs[i] = T.beam(rig, "Strike" .. b .. "_" .. i, pts[i - 1], pts[i], "stc_bolt", {
								width = (if b == 3 then 2.2 else 1.5) - i * 0.12,
								width1 = (if b == 3 then 2.0 else 1.4) - i * 0.12,
								length = 2,
								speed = 0,
								color = if b == 3 then C(235, 248, 255) else BOLT,
								transparency = 1,
								emission = 0.95,
								brightness = 2.5,
							})
							if segs[i] then
								segs[i].TextureMode = Enum.TextureMode.Stretch
							end
						end
						st[b] = {
							pts = pts,
							segs = segs,
							at = ({ 0.12, 0.28, 0.44 })[b],
							off = ({ Vector3.new(-6, 0, -2), Vector3.new(6, 0, 2), Vector3.new(0, 0, 0) })[b],
							fired = false,
						}
					end
					local fn = {}
					for i = 1, 3 do
						local p, imgs =
							disc(rig, "CycloneRing" .. i, 6, "stc_ground", if i == 2 then BOLT else DEEP_CY, 1, 2.1)
						fn[i] = { p = p, imgs = imgs, idx = i }
					end
					return st, fn
				end)
				local w1 = expander(rig, f, "Shock1", "stc_ground", BOLT)
				local w2 = expander(rig, f, "Shock2", "stc_ground", DEEP_CY)
				return function(k, _dt, cf)
					local vis = span(k, 0.08, 0.2) * (1 - span(k, 0.78, 0.98))
					for _, fl in funnel do
						local y = -rig.feet + 1 + (fl.idx - 1) * 5.2 + span(k, 0.1, 0.9) * 5
						local sz = 5 + fl.idx * 3.8 + span(k, 0.44, 0.95) * 6
						fl.p.Size = Vector3.new(sz, 0.02, sz)
						fl.p.CFrame = cf * CFrame.new(0, y, 0) * CFrame.Angles(0.08 * fl.idx, k * (12 + fl.idx * 3), 0)
						for _, img in fl.imgs do
							img.ImageTransparency = 1 - 0.82 * vis
						end
					end
					for b, st in strikes do
						local on = k > st.at and k < st.at + 0.16
						local rnd = Random.new(math.floor(k * 45) + b * 31)
						local target = feetOf(rig, cf, 0.1).Position + st.off
						local sky = target + Vector3.new((b - 2) * 5, 36, -2)
						for i = 0, N do
							local q = i / N
							local jit = if i == 0 or i == N then 0 else 1.8
							st.pts[i].CFrame = CFrame.new(
								sky:Lerp(target, q)
									+ Vector3.new((rnd:NextNumber() - 0.5) * jit, 0, (rnd:NextNumber() - 0.5) * jit)
							)
						end
						for _, s in st.segs do
							if s then
								s.Transparency = NumberSequence.new(if on then 0 else 1)
							end
						end
						if k > st.at and not st.fired then
							st.fired = true
							strike = 1
							T.blast(
								rig,
								f,
								CFrame.new(target),
								"stc_mote",
								BOLT,
								if b == 3 then 90 else 45,
								if b == 3 then 22 else 16
							)
							T.shake(rig, if b == 3 then 0.65 else 0.3, if b == 3 then 1.0 else 0.6)
						end
					end
					w1(span(k, 0.44, 0.92), feetOf(rig, cf, 0.24), 32)
					w2(span(k, 0.56, 1), feetOf(rig, cf, 0.3), 26)
				end
			end)
		end
	end

	------------------------------------------------------------ Hologram (Epic)
	-- A sleek turning hologram cylinder wraps you with twin counter-sweeping
	-- scan rings, four vertical projector beams and orbiting hex data nodes.
	-- Flare: you glitch into three copies, then snap back together.
	P.hologram = "hlg_"
	Designs.hologram = function(rig)
		local CY, MINT = C(60, 235, 255), C(120, 255, 205)
		local foot = base(rig, "hlg", {
			dark = C(0, 25, 45),
			bright = CY,
			colour = CY,
			accent = MINT,
			darkSize = 15,
			brightSize = 11.5,
		})
		local PANELS, R = 8, 2.7
		local function column(name: string, alpha: number)
			local panels = {}
			for i = 1, PANELS do
				local w = 2 * R * math.sin(math.pi / PANELS) + 0.05
				local p, imgs = plate(rig, name .. i, Vector3.new(w, 6.4, 0.02), "hlg_grid", { FRONT, BACK }, 1.85)
				for _, img in imgs do
					img.ImageColor3 = CY
					img.ImageTransparency = alpha
				end
				panels[i] = { p = p, imgs = imgs, i = i }
			end
			return panels
		end
		local main = column("Grid", 0.64)
		local scan1, scan1Imgs = disc(rig, "Scan1", 2 * R + 0.7, "hlg_scan", MINT, 0.04, 2.1)
		local scan2, scan2Imgs = disc(rig, "Scan2", 2 * R + 0.4, "hlg_scan", CY, 0.1, 2)
		local projs = {}
		for i = 1, 4 do
			local a, b = holder(rig, "ProjFoot" .. i), holder(rig, "ProjTop" .. i)
			T.beam(rig, "ProjBeam" .. i, a, b, "hlg_glow", {
				width = 0.45,
				width1 = 0.12,
				length = 6,
				speed = 2,
				color = if i % 2 == 0 then MINT else CY,
				transparency = 0.42,
				emission = 0.75,
				brightness = 1.9,
			})
			projs[i] = { a = a, b = b, i = i }
		end
		local nodes = {}
		for i = 1, 6 do
			local c = if i % 2 == 0 then MINT else CY
			local p, img = glow(rig, "HexNode" .. i, "hlg_mote", 0.95, c, 0.08, 2)
			nodes[i] = { p = p, img = img, i = i }
		end
		rising(rig, foot, "Data", "hlg_mote", CY, 18, 0.42)
		sparkle(rig, "hlg_mote", MINT, 5, 1.1)
		wave(rig, "hlg_ground", 3, 11, { CY, MINT }, 0.25)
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
			place(main, centre, t, if glitch then 0.4 else 0.64)
			local u1 = (t % 2.4) / 2.4
			local y1 = math.abs(u1 * 2 - 1)
			local u2 = ((t + 1.2) % 2.4) / 2.4
			local y2 = math.abs(u2 * 2 - 1)
			scan1.CFrame = cf * CFrame.new(jx, -rig.feet + 0.15 + y1 * 6.3, 0)
			scan2.CFrame = cf * CFrame.new(jx, -rig.feet + 0.15 + y2 * 6.3, 0)
			for _, img in scan1Imgs do
				img.ImageTransparency = 0.04 + (if glitch then 0.35 else 0)
			end
			for _, img in scan2Imgs do
				img.ImageTransparency = 0.12 + (if glitch then 0.35 else 0)
			end
			for _, pr in projs do
				local a = (pr.i - 1) / 4 * TAU - t * 0.25
				pr.a.CFrame = cf * CFrame.new(math.cos(a) * 4.4, -rig.feet + 0.15, math.sin(a) * 4.4)
				pr.b.CFrame = cf * CFrame.new(math.cos(a) * 3.1, -rig.feet + 6.4, math.sin(a) * 3.1)
			end
			for _, nd in nodes do
				local a = (nd.i - 1) / 6 * TAU + t * 0.85
				local y = -rig.feet + 1 + ((nd.i * 0.9 + t * 0.7) % 5.2)
				nd.p.CFrame = cf * CFrame.new(math.cos(a) * 3.6, y, math.sin(a) * 3.6)
				if nd.img then
					nd.img.Rotation = (t * 60 + nd.i * 60) % 360
				end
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
			-- System Overclock Matrix: twin glitch copies split outward inside a towering
			-- 18-stud holographic containment ring with 3 rising laser scan bands & snap-shock!
			T.stagedFlare(rig, 3.0, function(f)
				rig.flareCleanup = function()
					rig.copies = nil
					split = 0
				end
				local copies, scans, cage = flarePieces(rig, f, function()
					local cp = { column("CopyL", 1), column("CopyR", 1) }
					local sc = {}
					for i = 1, 3 do
						local p, imgs =
							disc(rig, "MatrixScan" .. i, 14, "hlg_scan", if i == 2 then MINT else CY, 1, 2.2)
						sc[i] = { p = p, imgs = imgs, off = (i - 1) * 0.14 }
					end
					local cg = {}
					for i = 1, 6 do
						local a, b = holder(rig, "MatBot" .. i), holder(rig, "MatTop" .. i)
						local bm = T.beam(rig, "MatBeam" .. i, a, b, "hlg_glow", {
							width = 0.65,
							width1 = 0.25,
							length = 6,
							speed = 5,
							color = if i % 2 == 0 then MINT else CY,
							transparency = 1,
							emission = 0.9,
							brightness = 2.3,
						})
						cg[i] = { a = a, b = b, bm = bm }
					end
					return cp, sc, cg
				end)
				rig.copies = copies
				local w1 = expander(rig, f, "FlareWave1", "hlg_ground", CY)
				local w2 = expander(rig, f, "FlareWave2", "hlg_scan", MINT)
				local fired = false
				return function(k, _dt, cf)
					split = span(k, 0, 0.2) * (1 - span(k, 0.68, 0.78))
					if k >= 0.78 then
						rig.copies = nil
					end
					local vis = span(k, 0.06, 0.18) * (1 - span(k, 0.74, 0.94))
					for i, c in cage do
						local a = (i - 1) / 6 * TAU + k * 1.8
						local r = 7.4
						c.a.CFrame = cf * CFrame.new(math.cos(a) * r, -rig.feet + 0.15, math.sin(a) * r)
						c.b.CFrame = cf * CFrame.new(math.cos(a) * r, -rig.feet + 0.15 + 18 * vis, math.sin(a) * r)
						if c.bm then
							c.bm.Transparency = NumberSequence.new(1 - 0.85 * vis)
						end
					end
					for _, s in scans do
						local u = span(k, s.off, math.min(1, s.off + 0.65))
						s.p.Size = Vector3.new(15, 0.02, 15)
						s.p.CFrame = feetOf(rig, cf, 0.3 + u * 16) * CFrame.Angles(0, k * 4, 0)
						for _, img in s.imgs do
							img.ImageTransparency = if u <= 0 or u >= 1 then 1 else 0.08 + 0.92 * u
						end
					end
					w1(span(k, 0.74, 0.98), feetOf(rig, cf, 0.24), 28)
					w2(span(k, 0.78, 1), feetOf(rig, cf, 0.3), 24)
					if k > 0.76 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 2, 0), "hlg_mote", CY, 85, 20)
						T.shake(rig, 0.5, 0.75)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Jackpot (Legendary)
	-- Slot reels backed by golden halos turn round you, eight spinning gold
	-- coins orbit on dual tilted rings above casino spotlight beams and a
	-- tilted golden halo. Flare: reels line up 9-5-9-5 and coins pour out.
	P.jackpot = "jkp_"
	Designs.jackpot = function(rig)
		local RED, HOTG = C(245, 50, 75), C(255, 235, 145)
		local foot = base(rig, "jkp", {
			dark = C(70, 35, 0),
			bright = GOLD,
			colour = GOLD,
			accent = RED,
			darkSize = 15.5,
			brightSize = 11.8,
			shell = 10.4,
		})
		local reels = {}
		for i = 1, 4 do
			local p = solid(rig, "Reel" .. i, "jkp_reel", 1.15, 2.25, 1.2)
			local g = glow(rig, "ReelGlow" .. i, "jkp_glow", 2.8, if i % 2 == 0 then RED else GOLD, 0.45, 1.8)
			reels[i] = { p = p, g = g, i = i }
		end
		local coins = {}
		for i = 1, 8 do
			local p = solid(rig, "Coin" .. i, "jkp_coin", 0.95, 0.95, 1.2)
			coins[i] = { p = p, i = i, hi = i > 4 }
		end
		local halo, haloImgs = disc(rig, "JackpotRing", 8.4, "jkp_ground", HOTG, 0.22, 1.95)
		local beams = {}
		for i = 1, 4 do
			local a, b = holder(rig, "JkpFoot" .. i), holder(rig, "JkpTop" .. i)
			T.beam(rig, "JkpBeam" .. i, a, b, "jkp_glow", {
				width = 0.65,
				width1 = 0.15,
				length = 5,
				speed = 0,
				color = if i % 2 == 0 then RED else GOLD,
				transparency = 0.42,
				emission = 0.7,
				brightness = 1.9,
			})
			beams[i] = { a = a, b = b, i = i }
		end
		local rain = follower(rig, "CoinRain", CFrame.new(0, 7.5, 0), Vector3.new(5.4, 0.2, 5.4))
		emitter(rig, rain, "Coins", {
			texture = "jkp_coin",
			color = C(255, 255, 255),
			size = NumberSequence.new(0.48),
			transparency = seq({ { 0, 1 }, { 0.1, 0 }, { 0.85, 0 }, { 1, 1 } }),
			rate = 10,
			life = { 1.2, 1.6 },
			speed = { 1, 2 },
			spread = 20,
			direction = BOTTOM,
			accel = Vector3.new(0, -6, 0),
			rotSpeed = 200,
			emission = 0.15,
			brightness = 1.35,
			shape = DISC,
			volume = true,
		}, true)
		local heart = follower(rig, "Heart", CFrame.new(0, 0.5, 0))
		T.pullIn(rig, heart, "jkp_mote", C(255, 250, 220), GOLD, 24)
		rising(rig, foot, "Glitter", "jkp_mote", GOLD, 12, 0.55)
		sparkle(rig, "jkp_mote", HOTG, 7, 1.55)
		wave(rig, "jkp_ground", 2.8, 12.5, { GOLD, RED }, 0.25)
		local line = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local right = camRight(cf)
			local cam = workspace.CurrentCamera
			local toward = if cam then (cam.CFrame.Position - cf.Position) else Vector3.new(0, 0, -1)
			toward = Vector3.new(toward.X, 0, toward.Z)
			toward = if toward.Magnitude > 0.01 then toward.Unit else Vector3.new(0, 0, -1)
			for _, r in reels do
				local a = (r.i - 1) / 4 * TAU + t * 0.7
				local orbit = cf * CFrame.new(math.cos(a) * 3.3, 1.1 + math.sin(t + r.i) * 0.22, math.sin(a) * 3.3)
				local row = CFrame.new(cf.Position + toward * 3 + right * ((r.i - 2.5) * 1.4) + Vector3.new(0, 1.7, 0))
				local pos = orbit:Lerp(row, line)
				r.p.CFrame = pos
				r.g.CFrame = camPush(pos.Position, 0.25)
				local flip = math.abs(math.cos(t * 5 + r.i))
				resize(
					r.p,
					1.15 + line * 0.55,
					(2.25 * (if line > 0.9 then 1 else flip * 0.85 + 0.15)) * (1 + line * 0.55)
				)
				resize(r.g, 2.8 + line * 1.1)
			end
			for _, c in coins do
				local idx = if c.hi then c.i - 4 else c.i
				local a = (idx - 1) / 4 * TAU + t * (if c.hi then 1.2 else -1.1)
				local tilt = if c.hi then -0.3 else 0.2
				local r = if c.hi then 2.8 else 2.5
				local y = (if c.hi then 2.6 else -1.1) + math.sin(t * 2 + c.i) * 0.3
				c.p.CFrame = cf * CFrame.Angles(tilt, 0, 0) * CFrame.new(math.cos(a) * r, y, math.sin(a) * r)
				resize(c.p, 0.95 * math.abs(math.cos(t * 3 + c.i)) + 0.12, 0.95)
			end
			halo.CFrame = cf * CFrame.new(0, 1.6, 0) * CFrame.Angles(0.24, -t * 0.55, -0.1)
			for _, img in haloImgs do
				img.ImageTransparency = 0.22 + 0.15 * math.sin(t * 2.1)
			end
			for _, bm in beams do
				local a = (bm.i - 1) / 4 * TAU + t * 0.3
				local h = 3.2 + 1.4 * math.abs(math.sin(t * 2 + bm.i)) + line * 4.5
				bm.a.CFrame = cf * CFrame.new(math.cos(a) * 4.5, -rig.feet + 0.15, math.sin(a) * 4.5)
				bm.b.CFrame = cf * CFrame.new(math.cos(a) * 4.1, -rig.feet + 0.15 + h, math.sin(a) * 4.1)
			end
			line = math.max(0, line - dt * 0.8)
		end
		rig.flare = function()
			-- MEGA 9-5-9-5 JACKPOT CASINO: reels lock huge in front of you, 6 gold/crimson
			-- searchlights sweep the sky, a volcano of 120 spinning 95-coins erupts & dual waves roll!
			T.stagedFlare(rig, 3.2, function(f)
				local spots, jackpotGlow, jackpotGlowImg = flarePieces(rig, f, function()
					local sp = {}
					for i = 1, 6 do
						local a, b = holder(rig, "CasBot" .. i), holder(rig, "CasTop" .. i)
						local bm = T.beam(rig, "CasSpot" .. i, a, b, "jkp_glow", {
							width = 1.0,
							width1 = 4.2,
							length = 12,
							speed = 0,
							color = if i % 2 == 0 then RED else GOLD,
							transparency = 1,
							emission = 0.88,
							brightness = 2.35,
						})
						sp[i] = { a = a, b = b, bm = bm }
					end
					local jg, jgi = glow(rig, "JackpotBurstGlow", "jkp_glow", 14, HOTG, 1, 2.2)
					return sp, jg, jgi
				end)
				local w1 = expander(rig, f, "FlareWave1", "jkp_ground", GOLD)
				local w2 = expander(rig, f, "FlareWave2", "jkp_ground", RED)
				local burst1, burst2 = false, false
				return function(k, _dt, cf)
					line = math.max(line, span(k, 0, 0.25) * (1 - span(k, 0.78, 0.98)))
					local vis = span(k, 0.22, 0.34) * (1 - span(k, 0.76, 0.98))
					for i, s in spots do
						local a = (i - 1) / 6 * TAU + k * 1.8
						s.a.CFrame = cf * CFrame.new(math.cos(a) * 6.4, -rig.feet + 0.15, math.sin(a) * 6.4)
						s.b.CFrame = cf * CFrame.new(math.cos(a + 1.2) * 14, 30, math.sin(a + 1.2) * 14)
						if s.bm then
							s.bm.Transparency = NumberSequence.new(1 - 0.86 * vis, 1)
						end
					end
					jackpotGlow.CFrame = camPush((cf * CFrame.new(0, 2.5, 0)).Position, 0.8)
					if jackpotGlowImg then
						jackpotGlowImg.ImageTransparency = 1 - 0.65 * vis
						resize(jackpotGlow, 10 + vis * 10)
					end
					w1(span(k, 0.3, 0.88), feetOf(rig, cf, 0.24), 30)
					w2(span(k, 0.44, 1), feetOf(rig, cf, 0.3), 26)
					if k > 0.3 and not burst1 then
						burst1 = true
						T.burst(rig, f, cf * CFrame.new(0, 1.8, 0), {
							texture = "jkp_coin",
							color = C(255, 255, 255),
							size = NumberSequence.new(0.85),
							transparency = seq({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
							rate = 0,
							life = { 1.6, 2.3 },
							speed = { 15, 25 },
							spread = 65,
							accel = Vector3.new(0, -24, 0),
							rotSpeed = 440,
							emission = 0.2,
							brightness = 1.45,
						}, 90)
						T.blast(rig, f, cf * CFrame.new(0, 2, 0), "jkp_mote", GOLD, 70, 20)
						T.shake(rig, 0.55, 0.7)
					end
					if k > 0.55 and not burst2 then
						burst2 = true
						T.burst(rig, f, cf * CFrame.new(0, 2.5, 0), {
							texture = "jkp_coin",
							color = C(255, 255, 255),
							size = NumberSequence.new(0.75),
							transparency = seq({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
							rate = 0,
							life = { 1.4, 2.0 },
							speed = { 12, 20 },
							spread = 80,
							accel = Vector3.new(0, -22, 0),
							rotSpeed = 420,
							emission = 0.2,
							brightness = 1.45,
						}, 45)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Phoenix Script (Legendary)
	-- Double-layered blazing wings of fiery script spread from your back,
	-- beating with trailing ember plumes; twin comet pens write glowing loops
	-- of fire above you inside a rising flame halo.
	-- Flare: the wings beat hard, a column of flame bursts up.
	P.phoenix_script = "phx_"
	Designs.phoenix_script = function(rig)
		local FIRE, HOT, EMBER = C(255, 115, 35), C(255, 225, 130), C(255, 65, 20)
		local foot = base(rig, "phx", {
			dark = C(60, 12, 0),
			bright = FIRE,
			colour = FIRE,
			accent = HOT,
			darkSize = 15.5,
			brightSize = 11.8,
			shell = 10.5,
		})
		local WING = Vector3.new(7.6, 3.8, 0.02)
		local WING_OUT = Vector3.new(8.8, 4.4, 0.02)
		local wings, outerWings = {}, {}
		local leftTex = T.url("phx_wingl")
		for side = -1, 1, 2 do
			local p, imgs =
				plate(rig, "Wing" .. (if side > 0 then "R" else "L"), WING, "phx_wing", { BACK, FRONT }, 2.15)
			for fi, img in imgs do
				img.ImageColor3 = HOT
				if leftTex and ((side > 0 and fi == 2) or (side < 0 and fi == 1)) then
					img.Image = leftTex
				end
			end
			local op, oImgs =
				plate(rig, "WingOut" .. (if side > 0 then "R" else "L"), WING_OUT, "phx_wing", { BACK, FRONT }, 1.9)
			for fi, img in oImgs do
				img.ImageColor3 = EMBER
				img.ImageTransparency = 0.28
				if leftTex and ((side > 0 and fi == 2) or (side < 0 and fi == 1)) then
					img.Image = leftTex
				end
			end
			emitter(rig, p, "WingFlame", {
				texture = "phx_flame",
				color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, HOT),
					ColorSequenceKeypoint.new(0.45, FIRE),
					ColorSequenceKeypoint.new(1, EMBER),
				}),
				size = seq({ { 0, 1.0 }, { 1, 0.25 } }),
				squash = 0.6,
				transparency = seq({ { 0, 1 }, { 0.2, 0.25 }, { 1, 1 } }),
				rate = 22,
				life = { 0.5, 0.85 },
				speed = { 1.6, 3.2 },
				spread = 16,
				emission = 0.8,
				brightness = 2.35,
				shape = Enum.ParticleEmitterShape.Box,
				volume = true,
			}, true)
			wings[side] = p
			outerWings[side] = op
		end
		local fireHalo, haloImgs = disc(rig, "FireHalo", 7.4, "phx_ground", FIRE, 0.24, 1.95)
		local pen = glow(rig, "Pen", "phx_glow", 1.9, HOT, 0.08, 2.15)
		T.trail(rig, pen, "phx_flame", FIRE, 0.75)
		local penFx = emitter(rig, pen, "Ink", {
			texture = "phx_mote",
			color = hot(FIRE),
			size = seq({ { 0, 0.55 }, { 1, 0 } }),
			rate = 64,
			life = { 0.5, 0.7 },
			speed = { 0.05, 0.1 },
			emission = 0.85,
			brightness = 2.45,
		}, true)
		local pen2 = glow(rig, "Pen2", "phx_glow", 1.6, FIRE, 0.12, 2.05)
		T.trail(rig, pen2, "phx_flame", HOT, 0.6)
		emitter(rig, pen2, "Ink2", {
			texture = "phx_flame",
			color = hot(HOT),
			size = seq({ { 0, 0.65 }, { 1, 0 } }),
			rate = 34,
			life = { 0.4, 0.6 },
			speed = { 0.05, 0.1 },
			emission = 0.85,
			brightness = 2.3,
		}, true)
		rising(rig, foot, "Embers", "phx_mote", FIRE, 16, 0.55)
		emitter(rig, foot, "FootFlame", {
			texture = "phx_flame",
			color = hot(FIRE),
			size = seq({ { 0, 1.3 }, { 1, 0.25 } }),
			transparency = seq({ { 0, 1 }, { 0.2, 0.4 }, { 1, 1 } }),
			rate = 16,
			life = { 0.6, 0.9 },
			speed = { 2, 3.2 },
			spread = 12,
			emission = 0.75,
			brightness = 2.15,
			shape = DISC,
		}, true)
		sparkle(rig, "phx_mote", HOT, 6, 1.35)
		wave(rig, "phx_ground", 3, 12.5, { FIRE, HOT, EMBER }, 0.25)
		local beat = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local flap = math.sin(t * (1.6 + beat * 6)) * (0.18 + beat * 0.4)
			local lagFlap = math.sin(t * (1.6 + beat * 6) - 0.35) * (0.22 + beat * 0.44)
			for side, w in wings do
				w.CFrame = cf
					* CFrame.new(side * 0.35, 1.35, 0.6)
					* CFrame.Angles(0, side * (0.38 + flap), side * (0.2 + beat * 0.2))
					* CFrame.new(side * WING.X / 2, 0.75, 0)
				w.Size = WING * (1 + beat * 0.35)
				local ow = outerWings[side]
				ow.CFrame = cf
					* CFrame.new(side * 0.4, 1.25, 0.82)
					* CFrame.Angles(0, side * (0.48 + lagFlap), side * (0.14 + beat * 0.22))
					* CFrame.new(side * WING_OUT.X / 2, 0.85, 0)
				ow.Size = WING_OUT * (1 + beat * 0.38)
			end
			fireHalo.CFrame = cf * CFrame.new(0, 2.2, 1.05) * CFrame.Angles(math.pi / 2, 0, t * 0.55)
			for _, img in haloImgs do
				img.ImageTransparency = 0.24 + 0.16 * math.sin(t * 2.2)
			end
			local a = t * (2.2 + beat * 4)
			local s = 1.5 + beat * 3
			pen.CFrame = cf * CFrame.new(math.sin(a) * s * 1.4, 5.6 + math.sin(a * 2) * s * 0.5, 0.4)
			pen2.CFrame = cf * CFrame.new(-math.sin(a + 1) * s, 5.3 + math.cos(a * 2) * s * 0.4, 0.6)
			if penFx then
				penFx.Rate = math.min(64 + beat * 120, 300)
			end
			beat = math.max(0, beat - dt * 0.5)
		end
		rig.flare = function()
			-- Solar Rebirth Inferno: wings double in span, a roaring twin-layer phoenix
			-- fire pillar rockets 34 studs into the sky wrapped by 3 rising flame halos!
			T.stagedFlare(rig, 3.2, function(f)
				local pBot, pTop, pOuter, pCore, rings = flarePieces(rig, f, function()
					local pb, pt = holder(rig, "PhxBot"), holder(rig, "PhxTop")
					local po = T.beam(rig, "PhoenixPillarOut", pb, pt, "phx_flame", {
						width = 7.5,
						width1 = 12,
						length = 10,
						speed = 12,
						color = EMBER,
						transparency = 1,
						emission = 0.85,
						brightness = 2.3,
					})
					local pc = T.beam(rig, "PhoenixPillarCore", pb, pt, "phx_flame", {
						width = 3.2,
						width1 = 5.4,
						length = 8,
						speed = 18,
						color = HOT,
						transparency = 1,
						emission = 0.95,
						brightness = 2.5,
					})
					local rs = {}
					for i = 1, 3 do
						local p, imgs =
							disc(rig, "RebirthHalo" .. i, 5, "phx_ground", if i == 2 then HOT else FIRE, 1, 2.2)
						rs[i] = { p = p, imgs = imgs, off = 0.18 + (i - 1) * 0.12 }
					end
					return pb, pt, po, pc, rs
				end)
				local w1 = expander(rig, f, "FlareWave1", "phx_ground", FIRE)
				local w2 = expander(rig, f, "FlareWave2", "phx_ground", HOT)
				local fired = false
				return function(k, _dt, cf)
					beat = math.max(beat, span(k, 0, 0.25) * (1 - span(k, 0.78, 1)))
					local vis = span(k, 0.2, 0.3) * (1 - span(k, 0.72, 0.96))
					pBot.CFrame = feetOf(rig, cf, 0.1)
					pTop.CFrame = cf * CFrame.new(0, 6 + vis * 32, 0)
					if pOuter then
						pOuter.Transparency = NumberSequence.new(1 - 0.82 * vis, 1)
					end
					if pCore then
						pCore.Transparency = NumberSequence.new(1 - 0.92 * vis, 1)
					end
					for i, r in rings do
						local u = span(k, r.off, math.min(1, r.off + 0.65))
						local s = 5 + u * 16
						r.p.Size = Vector3.new(s, 0.02, s)
						r.p.CFrame = feetOf(rig, cf, 0.5 + u * 24) * CFrame.Angles(0, k * (8 + i * 3), 0)
						for _, img in r.imgs do
							img.ImageTransparency = if u <= 0 or u >= 1 then 1 else 0.06 + 0.94 * u
						end
					end
					w1(span(k, 0.22, 0.86), feetOf(rig, cf, 0.24), 32)
					w2(span(k, 0.38, 1), feetOf(rig, cf, 0.3), 26)
					if k > 0.22 and not fired then
						fired = true
						T.burst(rig, f, feetOf(rig, cf), {
							texture = "phx_flame",
							color = hot(FIRE),
							size = seq({ { 0, 2.4 }, { 1, 0.5 } }),
							rate = 0,
							life = { 0.9, 1.4 },
							speed = { 16, 28 },
							spread = 18,
							emission = 0.88,
							brightness = 2.45,
						}, 75)
						T.blast(rig, f, cf * CFrame.new(0, 2.5, 0), "phx_mote", HOT, 80, 21)
						T.shake(rig, 0.65, 0.85)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Nebula Crown (Mythical)
	-- A radiant crown floats inside five swirling nebula clouds with eight
	-- twinkling stars, a double-layered giant galaxy behind your back and a
	-- tilted planetary ring round your waist. Flare: the galaxy spreads flat.
	P.nebula_crown = "nbc_"
	Designs.nebula_crown = function(rig)
		local VIO, PKN, BLU, STARW = C(175, 95, 255), C(255, 110, 205), C(85, 175, 255), C(240, 232, 255)
		local foot = base(rig, "nbc", {
			dark = C(30, 5, 62),
			bright = VIO,
			colour = VIO,
			accent = PKN,
			darkSize = 15.5,
			brightSize = 12.2,
			shell = 10.6,
		})
		local crown, crownImgs = disc(rig, "Crown", 4, "nbc_crown", STARW, 0.04, 2.1)
		local crownGlow = glow(rig, "CrownGlow", "nbc_glow", 6.2, VIO, 0.42, 1.8)
		local crownTop = holder(rig, "CrownHeart", Vector3.new(3.2, 1, 3.2))
		emitter(rig, crownTop, "Nebula", {
			texture = "nbc_cloud",
			color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, PKN),
				ColorSequenceKeypoint.new(0.5, VIO),
				ColorSequenceKeypoint.new(1, BLU),
			}),
			size = seq({ { 0, 1.6 }, { 1, 3.2 } }),
			transparency = seq({ { 0, 1 }, { 0.3, 0.5 }, { 1, 1 } }),
			rate = 12,
			life = { 1.6, 2.2 },
			speed = { 0.3, 0.6 },
			spread = 180,
			rotSpeed = 30,
			emission = 0.6,
			brightness = 1.85,
			shape = SPHERE,
		}, true)
		emitter(rig, crownTop, "Twinkle", {
			texture = "nbc_mote",
			color = hot(STARW),
			size = seq({ { 0, 0 }, { 0.5, 0.65 }, { 1, 0 } }),
			rate = 28,
			life = { 0.6, 1 },
			speed = { 0.05, 0.1 },
			emission = 0.85,
			brightness = 2.45,
			shape = SPHERE,
			volume = true,
		}, true)
		T.pullIn(rig, crownTop, "nbc_mote", BLU, C(255, 255, 255), 22)
		local clouds = {}
		local cloudCols = { VIO, PKN, BLU, PKN, VIO }
		for i = 1, 5 do
			local p, img = glow(rig, "Cloud" .. i, "nbc_cloud", 3.4, cloudCols[i], 0.32, 1.75)
			clouds[i] = { p = p, img = img, i = i }
		end
		local stars = {}
		for i = 1, 8 do
			local c = if i % 3 == 0 then BLU elseif i % 2 == 0 then PKN else STARW
			local p, img = glow(rig, "Star" .. i, "nbc_mote", 1.05, c, 0, 2.15)
			stars[i] = { p = p, img = img, i = i, r = if i <= 5 then 2.6 else 3.8 }
		end
		local galaxy, galaxyImgs =
			plate(rig, "Galaxy", Vector3.new(9.2, 9.2, 0.02), "nbc_ground", { FRONT, BACK }, 1.95)
		for _, img in galaxyImgs do
			img.ImageColor3 = VIO
			img.ImageTransparency = 0.28
		end
		local galaxyIn, galaxyInImgs =
			plate(rig, "GalaxyInner", Vector3.new(6, 6, 0.02), "nbc_ground", { FRONT, BACK }, 2.1)
		for _, img in galaxyInImgs do
			img.ImageColor3 = PKN
			img.ImageTransparency = 0.24
		end
		local galaxyGlow = glow(rig, "GalaxyGlow", "nbc_glow", 8.5, VIO, 0.45, 1.75)
		local planetRing, planetImgs = disc(rig, "PlanetRing", 9.2, "nbc_ground", BLU, 0.26, 1.9)
		rising(rig, foot, "Stardust", "nbc_mote", C(205, 175, 255), 12, 0.5)
		sparkle(rig, "nbc_mote", PKN, 6, 1.4)
		wave(rig, "nbc_ground", 3.2, 13, { VIO, PKN, BLU }, 0.25)
		local spread = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local head = cf * CFrame.new(0, 4.4 + math.sin(t * 1.3) * 0.12, 0)
			crown.CFrame = head * CFrame.Angles(0, t * 0.6, 0)
			crownGlow.CFrame = camPush(head.Position, 0.35)
			crownTop.CFrame = head * CFrame.new(0, 0.6, 0)
			for _, img in crownImgs do
				img.ImageTransparency = 0.04 + 0.14 * math.abs(math.sin(t * 1.7))
			end
			for _, c in clouds do
				local a = c.i * 1.256 + t * 0.5
				local r = 1.6 + spread * 7.5
				c.p.CFrame = head * CFrame.new(math.cos(a) * r, 0.5 + math.sin(t + c.i) * 0.2, math.sin(a) * r)
				resize(c.p, 3.4 + spread * 5.5)
				if c.img then
					c.img.Rotation = (t * 20 + c.i * 72) % 360
				end
			end
			for _, s in stars do
				local a = s.i * 0.785 + t * (if s.i <= 5 then 1.4 else -0.95)
				s.p.CFrame = (if s.i <= 5 then head else cf * CFrame.new(0, 1.5, 0))
					* CFrame.Angles(0.45 * math.sin(s.i), 0, 0)
					* CFrame.new(math.cos(a) * s.r, 0.3, math.sin(a) * s.r)
				if s.img then
					s.img.ImageTransparency = 0.05 + 0.35 * math.abs(math.sin(t * 3.5 + s.i * 1.7))
				end
			end
			local g = 9.2 + spread * 28
			local gi = 6 + spread * 18
			galaxy.Size = Vector3.new(g, g, 0.02)
			galaxyIn.Size = Vector3.new(gi, gi, 0.02)
			local behind = cf * CFrame.new(0, 2.3, 1.1)
			local flat = cf * CFrame.new(0, 0.32, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
			local baseCf = behind:Lerp(flat, math.min(spread * 1.5, 1))
			galaxy.CFrame = baseCf * CFrame.Angles(0, 0, -t * (0.4 + spread * 2.5))
			galaxyIn.CFrame = baseCf * CFrame.new(0, 0, -0.14) * CFrame.Angles(0, 0, t * (0.75 + spread * 3.5))
			galaxyGlow.CFrame = camPush(baseCf.Position, 0.55)
			planetRing.CFrame = cf * CFrame.new(0, 0.7, 0) * CFrame.Angles(0.28, t * 0.5, -0.18)
			for _, img in planetImgs do
				img.ImageTransparency = 0.26 + 0.14 * math.sin(t * 1.5)
			end
			spread = math.max(0, spread - dt * 0.45)
		end
		rig.flare = function()
			-- Galactic Domain Unfold: the galaxy flattens into a 36-stud swirling cosmic
			-- nebula sea while 6 starlight constellation pillars & a rising star dome awaken!
			T.stagedFlare(rig, 3.6, function(f)
				local pillars, dome, domeFx, crownBig, crownBigImgs = flarePieces(rig, f, function()
					local ps = {}
					local cols = { VIO, PKN, BLU }
					for i = 1, 6 do
						local a, b = holder(rig, "NebBot" .. i), holder(rig, "NebTop" .. i)
						local bm = T.beam(rig, "NebPillar" .. i, a, b, "nbc_glow", {
							width = 2.4,
							width1 = 0.8,
							length = 10,
							speed = 0,
							color = cols[(i - 1) % 3 + 1],
							transparency = 1,
							emission = 0.85,
							brightness = 2.25,
						})
						ps[i] = { a = a, b = b, bm = bm }
					end
					local dm = holder(rig, "NebulaDome", Vector3.new(28, 18, 28))
					local fx = emitter(rig, dm, "CosmicStars", {
						texture = "nbc_mote",
						color = ColorSequence.new(STARW, PKN),
						size = seq({ { 0, 0 }, { 0.5, 1.1 }, { 1, 0 } }),
						rate = 80,
						life = { 0.6, 1.0 },
						speed = { 0.01, 0.03 },
						emission = 0.9,
						brightness = 2.5,
						shape = SPHERE,
					}, true)
					local cb, cbi = disc(rig, "CosmicCrown", 10, "nbc_crown", STARW, 1, 2.2)
					return ps, dm, fx, cb, cbi
				end)
				local w1 = expander(rig, f, "FlareWave1", "nbc_ground", PKN)
				local w2 = expander(rig, f, "FlareWave2", "nbc_ground", BLU)
				local fired = false
				return function(k, _dt, cf)
					spread = math.max(spread, span(k, 0.05, 0.35) * (1 - span(k, 0.78, 1)))
					local vis = span(k, 0.14, 0.28) * (1 - span(k, 0.76, 0.96))
					local rad = 12 * ease(span(k, 0.08, 0.35)) + 2
					for i, p in pillars do
						local a = (i - 1) / 6 * TAU + k * 1.4
						p.a.CFrame = cf * CFrame.new(math.cos(a) * rad, -rig.feet + 0.15, math.sin(a) * rad)
						p.b.CFrame = cf * CFrame.new(math.cos(a) * (rad * 0.85), 24 * vis, math.sin(a) * (rad * 0.85))
						if p.bm then
							p.bm.Transparency = NumberSequence.new(1 - 0.82 * vis, 1)
						end
					end
					dome.CFrame = cf * CFrame.new(0, 6, 0)
					if domeFx then
						domeFx.Enabled = vis > 0.15
					end
					local cs = 6 + 14 * vis
					crownBig.Size = Vector3.new(cs, 0.02, cs)
					crownBig.CFrame = cf * CFrame.new(0, 10 + vis * 4, 0) * CFrame.Angles(0, k * 5, 0)
					for _, img in crownBigImgs do
						img.ImageTransparency = 1 - 0.9 * vis
					end
					w1(span(k, 0.18, 0.85), feetOf(rig, cf, 0.24), 36)
					w2(span(k, 0.35, 1), feetOf(rig, cf, 0.3), 30)
					if k > 0.2 and not fired then
						fired = true
						T.blast(rig, f, cf * CFrame.new(0, 4.4, 0), "nbc_mote", C(230, 210, 255), 110, 23)
						T.shake(rig, 0.65, 0.8)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Clockwork Halo (Mythical)
	-- A halo of five meshing brass and teal gears turns over your head; a
	-- glowing chronometer dial with a counter-spinning inner gear stands behind
	-- you inside twin precessing astrolabe rings. Flare: time freezes mid-air.
	P.clockwork_halo = "clk_"
	Designs.clockwork_halo = function(rig)
		local BRASS, BRIGHT, TEAL = C(240, 190, 95), C(255, 232, 160), C(90, 240, 220)
		local foot = base(rig, "clk", {
			dark = C(60, 35, 5),
			bright = BRASS,
			colour = BRASS,
			accent = TEAL,
			darkSize = 15.5,
			brightSize = 12.2,
			shell = 10.6,
		})
		local gears = {}
		for i, g in
			{
				{ size = 3.5, x = 0, y = 0, z = 0, speed = 0.8, col = BRIGHT },
				{ size = 2.0, x = 2.55, y = 0, z = 0.35, speed = -1.4, col = BRASS },
				{ size = 2.0, x = -2.55, y = 0, z = 0.35, speed = -1.4, col = BRASS },
				{ size = 1.35, x = 1.65, y = 0.45, z = -1.1, speed = 2.1, col = TEAL },
				{ size = 1.35, x = -1.65, y = 0.45, z = -1.1, speed = 2.1, col = TEAL },
			}
		do
			local p, imgs = disc(rig, "Gear" .. i, g.size, "clk_gear", g.col, 0.04, 2)
			gears[i] = { p = p, imgs = imgs, g = g }
		end
		local dial, dialImgs = plate(rig, "Dial", Vector3.new(7.4, 7.4, 0.02), "clk_ground", { FRONT, BACK }, 1.9)
		for _, img in dialImgs do
			img.ImageColor3 = BRIGHT
			img.ImageTransparency = 0.14
		end
		local dialGear, dialGearImgs =
			plate(rig, "DialGear", Vector3.new(4.4, 4.4, 0.02), "clk_gear", { FRONT, BACK }, 2)
		for _, img in dialGearImgs do
			img.ImageColor3 = TEAL
			img.ImageTransparency = 0.2
		end
		local dialCore = glow(rig, "DialCore", "clk_glow", 3.6, TEAL, 0.35, 1.9)
		local hands = {}
		for i, h in { { len = 2.6, w = 0.5 }, { len = 3.2, w = 0.34 } } do
			local p, imgs = plate(rig, "Hand" .. i, Vector3.new(h.w, h.len, 0.02), "clk_hand", { FRONT, BACK }, 2.1)
			for _, img in imgs do
				img.ImageColor3 = if i == 1 then BRIGHT else TEAL
			end
			hands[i] = { p = p, h = h }
		end
		local astro1, astro1Imgs = disc(rig, "Astrolabe1", 8.8, "clk_ground", BRASS, 0.25, 1.9)
		local astro2, astro2Imgs = disc(rig, "Astrolabe2", 7, "clk_ground", TEAL, 0.28, 1.95)
		local tick, tickImgs = disc(rig, "Tick", 2, "clk_ground", TEAL, 1, 2)
		local heart = follower(rig, "Heart", CFrame.new(0, 4.6, 0))
		T.pullIn(rig, heart, "clk_mote", TEAL, BRIGHT, 16)
		rising(rig, foot, "Cogs", "clk_mote", BRASS, 12, 0.55)
		sparkle(rig, "clk_mote", BRIGHT, 6, 1.4)
		wave(rig, "clk_ground", 3, 12.5, { BRASS, TEAL }, 0.25)
		local frozen = false
		local clockT = 0 -- (the aura's own time, stopped by the flare)
		rig.step = function(_t: number, dt: number, cf: CFrame)
			if not frozen then
				clockT += dt
			end
			local head = cf * CFrame.new(0, 4.65, 0)
			for _, g in gears do
				g.p.CFrame = head * CFrame.new(g.g.x, g.g.y, g.g.z) * CFrame.Angles(0, clockT * g.g.speed, 0)
			end
			local back = cf * CFrame.new(0, 2.35, 1.15)
			dial.CFrame = back
			dialGear.CFrame = back * CFrame.new(0, 0, 0.16) * CFrame.Angles(0, 0, -clockT * 0.55)
			dialCore.CFrame = camPush(back.Position, 0.45)
			local sec = math.floor(clockT)
			local angles = { clockT / 60 * TAU * 5, sec / 60 * TAU * 12 }
			for i, h in hands do
				h.p.CFrame = back * CFrame.Angles(0, 0, -angles[i]) * CFrame.new(0, h.h.len / 2 - 0.2, -0.12 * i)
			end
			astro1.CFrame = cf * CFrame.new(0, 0.8, 0) * CFrame.Angles(0.32, clockT * 0.4, 0.14)
			astro2.CFrame = cf * CFrame.new(0, 1.5, 0) * CFrame.Angles(-0.36, -clockT * 0.55, -0.18)
			for _, img in astro1Imgs do
				img.ImageTransparency = if frozen then 0.15 else 0.25 + 0.12 * math.sin(clockT * 1.5)
			end
			for _, img in astro2Imgs do
				img.ImageTransparency = if frozen then 0.12 else 0.28 + 0.12 * math.cos(clockT * 1.8)
			end
			local u = clockT % 1
			local s = 2 + u * 9.5
			tick.Size = Vector3.new(s, 0.02, s)
			tick.CFrame = feetOf(rig, cf, 0.22)
			for _, img in tickImgs do
				img.ImageTransparency = if frozen then 0.25 else 0.25 + 0.75 * u
			end
		end
		rig.flare = function()
			-- Grand Chronos Time-Stop: a 34-stud golden astrolabe domain locks across the
			-- floor, 4 giant brass chronometer gears rise around you, ALL particles freeze
			-- mid-air in teal stasis, then time shatters back in a blazing chime shockwave!
			T.stagedFlare(rig, 3.6, function(f)
				local function unfreeze()
					frozen = false
					for _, e in rig.emitters do
						if e.e and e.e.Parent then
							e.e.TimeScale = 1
						end
					end
				end
				rig.flareCleanup = unfreeze
				local domain, domainImgs, monoliths, stasis, stasisImg = flarePieces(rig, f, function()
					local dm, dmi = disc(rig, "ChronosFloor", 4, "clk_ground", BRIGHT, 1, 2.05)
					local ms = {}
					for i = 1, 4 do
						local p, imgs =
							plate(rig, "TimeGear" .. i, Vector3.new(8.5, 8.5, 0.02), "clk_gear", { FRONT, BACK }, 2.15)
						for _, img in imgs do
							img.ImageColor3 = if i % 2 == 0 then TEAL else BRASS
							img.ImageTransparency = 1
						end
						ms[i] = { p = p, imgs = imgs }
					end
					local st, sti = glow(rig, "StasisDome", "clk_glow", 22, TEAL, 1, 1.85)
					return dm, dmi, ms, st, sti
				end)
				local w1 = expander(rig, f, "RingOut1", "clk_gear", BRIGHT)
				local w2 = expander(rig, f, "RingOut2", "clk_ground", TEAL)
				local released = false
				return function(k, _dt, cf)
					local stop = k > 0.12 and k < 0.7
					if stop ~= frozen then
						frozen = stop
						for _, e in rig.emitters do
							e.e.TimeScale = if stop then 0 else 1
						end
					end
					local open = ease(span(k, 0.04, 0.18))
					local close = ease(span(k, 0.72, 0.96))
					local vis = open * (1 - close)
					local diam = 4 + 32 * open
					domain.Size = Vector3.new(diam, 0.02, diam)
					domain.CFrame = feetOf(rig, cf, 0.2) * CFrame.Angles(0, if stop then 0.5 else k * 4, 0)
					for _, img in domainImgs do
						img.ImageTransparency = 1 - 0.88 * vis
					end
					for i, m in monoliths do
						local a = (i - 1) / 4 * TAU + 0.785
						local r = 11.5 * open + 2
						m.p.CFrame = cf
							* CFrame.new(math.cos(a) * r, 4.5 * open, math.sin(a) * r)
							* CFrame.Angles(0, -a + math.pi / 2, if stop then 0 else k * 8)
						for _, img in m.imgs do
							img.ImageTransparency = 1 - 0.9 * vis
						end
					end
					stasis.CFrame = camPush((cf * CFrame.new(0, 2.5, 0)).Position, 0.9)
					if stasisImg then
						stasisImg.ImageTransparency = if stop then 0.62 else 1
					end
					w1(span(k, 0.08, 0.32), feetOf(rig, cf, 0.26), 34)
					w2(span(k, 0.7, 1), feetOf(rig, cf, 0.3), 36)
					if k >= 0.7 and not released then
						released = true
						T.blast(rig, f, cf * CFrame.new(0, 2.3, 0), "clk_mote", BRIGHT, 110, 24)
						T.blast(rig, f, cf * CFrame.new(0, 4, 0), "clk_mote", TEAL, 60, 19)
						T.shake(rig, 0.6, 0.85)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Supernova (Celestial)
	-- A blazing white star burns behind you with a twin cross-flare, ringed by
	-- four glowing plasma gyroscope & accretion rings and four plasma comets.
	-- Flare: the star collapses to a point, then explodes across the room.
	P.supernova = "snv_"
	Designs.supernova = function(rig)
		local PLASMA, SOLAR, PALE, VIOLET = C(90, 215, 255), C(255, 195, 75), C(235, 248, 255), C(155, 115, 255)
		local foot = base(rig, "snv", {
			dark = C(5, 15, 52),
			bright = PLASMA,
			colour = PLASMA,
			accent = SOLAR,
			darkSize = 16,
			brightSize = 12.6,
			shell = 11,
		})
		local star = solid(rig, "Star", "snv_star", 5, 5, 1.25)
		local halo, haloImg = glow(rig, "StarGlow", "snv_glow", 11.5, PLASMA, 0.3, 1.95)
		local cross1, cross1Img = glow(rig, "StarFlare", "snv_flare", 10.8, PALE, 0.12, 2.2)
		local cross2, cross2Img = glow(rig, "StarFlare2", "snv_flare", 8.6, SOLAR, 0.18, 2.15)
		local heart = holder(rig, "StarHeart", Vector3.new(2, 2, 2))
		local pull = T.pullIn(rig, heart, "snv_mote", PLASMA, C(255, 255, 255), 30)
		emitter(rig, heart, "Corona", {
			texture = "snv_mote",
			color = hot(SOLAR),
			size = seq({ { 0, 0.65 }, { 1, 0 } }),
			rate = 34,
			life = { 0.6, 0.9 },
			speed = { 3.2, 5.4 },
			spread = 180,
			emission = 0.85,
			brightness = 2.45,
			shape = SPHERE,
		}, true)
		local rings = {}
		for i, spec in
			{
				{ size = 6.8, tilt = 1.1, speed = 1.25, colour = PLASMA, around = "back" },
				{ size = 8.4, tilt = -0.7, speed = -0.85, colour = SOLAR, around = "back" },
				{ size = 10, tilt = 0.32, speed = 0.55, colour = PALE, around = "back" },
				{ size = 11.8, tilt = 0.22, speed = -0.45, colour = VIOLET, around = "body" },
			}
		do
			local p, imgs = disc(rig, "Plasma" .. i, spec.size, "snv_plasma", spec.colour, 0.08, 2.15)
			rings[i] = { p = p, imgs = imgs, spec = spec }
		end
		local comets = {}
		for i = 1, 4 do
			local c = if i % 2 == 0 then SOLAR else PLASMA
			local p = glow(rig, "NovaComet" .. i, "snv_mote", 1.25, c, 0.04, 2.2)
			local g = glow(rig, "NovaCometGlow" .. i, "snv_glow", 2.4, c, 0.45, 1.7)
			T.trail(rig, p, "snv_trail", c, 0.55)
			comets[i] = { p = p, g = g, i = i, tilt = (i - 2.5) * 0.55, speed = 1.5 + i * 0.2 }
		end
		rising(rig, foot, "Stardust", "snv_mote", PLASMA, 14, 0.55)
		sparkle(rig, "snv_mote", PALE, 7, 1.7)
		wave(rig, "snv_ground", 2.8, 13.5, { PLASMA, SOLAR, PALE }, 0.25)
		local collapse, nova = 0, 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			local back = cf * CFrame.new(0, 2.45, 1.15)
			-- Strict camera-ray depth ordering prevents all billboard Z-fighting / flicker
			star.CFrame = back
			cross2.CFrame = camPush(back.Position, 0.28)
			cross1.CFrame = camPush(back.Position, 0.56)
			halo.CFrame = camPush(back.Position, 0.88)
			heart.CFrame = back
			local k = (1 - collapse * 0.93) * (1 + nova * 1.9)
			resize(star, 5 * k * (1 + math.sin(t * 3) * 0.03))
			resize(halo, 11.5 * k)
			resize(cross1, 10.2 * k + nova * 14)
			resize(cross2, 7.8 * k + nova * 11)
			if cross1Img then
				cross1Img.Rotation = (t * 8) % 360
			end
			if cross2Img then
				cross2Img.Rotation = (45 - t * 11) % 360
			end
			if haloImg then
				haloImg.ImageTransparency = math.max(0.08, 0.3 - nova * 0.22)
			end
			if pull then
				pull.Rate = math.min(30 + collapse * 220, 320)
			end
			for _, r in rings do
				local sp = r.spec
				local s = sp.size * (1 - collapse * 0.8) * (1 + nova * 1.45)
				r.p.Size = Vector3.new(s, 0.02, s)
				local centre = if sp.around == "body" then cf * CFrame.new(0, 0.9, 0) else back
				r.p.CFrame = centre * CFrame.Angles(0, t * sp.speed, 0) * CFrame.Angles(sp.tilt, 0, 0)
			end
			for _, cm in comets do
				local a = t * cm.speed + cm.i * 1.57
				local rad = (4.2 * (1 - collapse * 0.85)) + nova * 6.5
				local pos = back * CFrame.Angles(cm.tilt, 0, 0) * CFrame.new(math.cos(a) * rad, 0, math.sin(a) * rad)
				cm.p.CFrame = pos
				cm.g.CFrame = camPush(pos.Position, 0.25)
			end
			nova = math.max(0, nova - dt * 0.8)
		end
		rig.flare = function()
			-- Hypernova Core Collapse & Detonation: gravitational collapse drags rings &
			-- starlight into a blinding white point, then explodes into dual plasma shockwaves,
			-- a vertical accretion blast ring & 6 erupting solar plasma columns!
			T.stagedFlare(rig, 3.6, function(f)
				local cols = { PLASMA, SOLAR, VIOLET }
				local implRing, implImgs, vertRing, vertImgs, jets = flarePieces(rig, f, function()
					local ir, iri = disc(rig, "ImplodeRing", 24, "snv_plasma", VIOLET, 1, 2.2)
					local vr, vri = disc(rig, "VertNovaRing", 2, "snv_plasma", SOLAR, 1, 2.25)
					local js = {}
					for i = 1, 6 do
						local a, b = holder(rig, "NovaJetBot" .. i), holder(rig, "NovaJetTop" .. i)
						local bm = T.beam(rig, "NovaJet" .. i, a, b, "snv_trail", {
							width = 2.2,
							width1 = 0.6,
							length = 8,
							speed = 18,
							color = cols[(i - 1) % 3 + 1],
							transparency = 1,
							emission = 0.92,
							brightness = 2.45,
						})
						js[i] = { a = a, b = b, bm = bm }
					end
					return ir, iri, vr, vri, js
				end)
				local w1 = expander(rig, f, "NovaRing", "snv_plasma", PALE)
				local w2 = expander(rig, f, "NovaFloor", "snv_ground", PLASMA)
				local w3 = expander(rig, f, "NovaViolet", "snv_plasma", VIOLET)
				local fired = false
				return function(k, _dt, cf)
					local back = cf * CFrame.new(0, 2.45, 1.15)
					collapse = span(k, 0, 0.36) * (1 - span(k, 0.38, 0.42))
					-- Gravitational implosion ring shrinking into the star
					local iq = span(k, 0, 0.38)
					local isz = 26 * (1 - iq ^ 0.8) + 1.5
					implRing.Size = Vector3.new(isz, 0.02, isz)
					implRing.CFrame = back * CFrame.Angles(math.pi / 2, 0, -k * 10)
					for _, img in implImgs do
						img.ImageTransparency = if k > 0.39 then 1 else 0.1 + 0.5 * (1 - iq)
					end
					-- Vertical detonation ring + 6 erupting plasma jets
					local bq = span(k, 0.4, 0.92)
					local vsz = 2 + 34 * bq ^ 0.52
					vertRing.Size = Vector3.new(vsz, 0.02, vsz)
					vertRing.CFrame = back * CFrame.Angles(math.pi / 2, k * 4, 0)
					for _, img in vertImgs do
						img.ImageTransparency = if bq <= 0 or bq >= 1 then 1 else 0.04 + 0.96 * bq
					end
					local jVis = span(k, 0.4, 0.48) * (1 - span(k, 0.74, 0.96))
					for i, j in jets do
						local a = (i - 1) / 6 * TAU + k * 2.2
						local r0 = 2 + bq * 6
						local r1 = 4 + bq * 24
						j.a.CFrame = back * CFrame.new(math.cos(a) * r0, 0, math.sin(a) * r0)
						j.b.CFrame = back * CFrame.new(math.cos(a) * r1, 10 + (i % 2) * 8, math.sin(a) * r1)
						if j.bm then
							j.bm.Transparency = NumberSequence.new(1 - 0.9 * jVis, 1)
						end
					end
					w1(span(k, 0.4, 0.88), back, 40)
					w2(span(k, 0.42, 0.94), feetOf(rig, cf, 0.24), 38)
					w3(span(k, 0.5, 1), feetOf(rig, cf, 0.32), 34)
					if k > 0.4 and not fired then
						fired = true
						nova = 1
						T.blast(rig, f, back, "snv_mote", PALE, 110, 26)
						T.blast(rig, f, back, "snv_mote", SOLAR, 65, 22)
						T.shake(rig, 0.75, 1)
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Limitless (Sovereign)
	-- Showpiece homage (original name & bespoke sheets): always wrapped in
	-- Infinity (a shimmering hexagonal spatial barrier, orthogonal convergence
	-- rings and blazing sapphire eyes on the avatar's head). Every 12 seconds:
	-- Lapse Blue manifests left pulling space into a vortex; Reversal Red
	-- manifests right blasting crimson sparks; they whip into a tightening
	-- 3D helix and collide in a flash; Hollow Purple forms crackling with six
	-- violet arcs and cosmic debris, then fires forward as a dual-layered
	-- Erasure cannon carving seven spinning spatial tunnel rings!
	-- Flare: Domain Expansion (Infinite Void) unfolds 46 studs across with a
	-- cosmic singularity, star dome, horizon streams and shattering collapse.
	P.limitless = "lmt_"
	Designs.limitless = function(rig)
		local BLUE, RED, PURPLE = C(65, 160, 255), C(255, 50, 75), C(185, 75, 255)
		local ICE, LAV, WHITE = C(175, 230, 255), C(235, 195, 255), C(255, 255, 255)
		local PERIOD = 12
		base(rig, "lmt", {
			dark = C(10, 12, 48),
			bright = ICE,
			colour = BLUE,
			accent = PURPLE,
			darkSize = 16,
			brightSize = 12.6,
			shell = 11,
			light = ICE,
			range = 18,
			lightBright = 1.3,
		})
		-- Infinity: shimmering hexagonal spatial dome + twin orthogonal convergence rings
		local bubble, bubbleImg = glow(rig, "InfinityBubble", "lmt_glow", 9.6, C(155, 210, 255), 0.56, 1.55)
		local infRing1, infImgs1 = disc(rig, "InfinityRing1", 7.6, "lmt_ring", ICE, 0.25, 2)
		local infRing2, infImgs2 = disc(rig, "InfinityRing2", 6.2, "lmt_ring", LAV, 0.3, 1.95)
		-- Blazing Six Eyes tracked directly to the avatar's Head
		local eyes = {}
		for _, side in { -1, 1 } do
			local p =
				glow(rig, "SixEye" .. (if side < 0 then "L" else "R"), "lmt_glow", 0.78, C(145, 225, 255), 0.05, 2.35)
			eyes[side] = p
		end
		-- Lapse Blue (left), Reversal Red (right), Hollow Purple (merged)
		local function orbUnit(name: string, col: Color3, sz: number, gSz: number, tex: string)
			local p, img = solid(rig, name, tex, sz, sz, 1.2)
			local g, gImg = glow(rig, name .. "Glow", "lmt_glow", gSz, col, 1, 1.85)
			if img then
				img.ImageTransparency = 1
			end
			return { p = p, img = img, g = g, gImg = gImg, sz = sz, gSz = gSz }
		end
		local blueO = orbUnit("BlueOrb", BLUE, 4.6, 9.4, "lmt_blue")
		local redO = orbUnit("RedOrb", RED, 4.6, 9.4, "lmt_red")
		local purpO = orbUnit("PurpleOrb", PURPLE, 10.5, 19, "lmt_purple")
		local blueTrail = T.trail(rig, blueO.p, "lmt_stream", BLUE, 2.2)
		local redTrail = T.trail(rig, redO.p, "lmt_stream", RED, 2.2)
		if blueTrail then
			blueTrail.Lifetime = 0.42
		end
		if redTrail then
			redTrail.Lifetime = 0.42
		end
		local blueVortex, blueVortexImg = glow(rig, "BlueVortex", "lmt_vortex", 8.6, C(130, 195, 255), 1, 2.05)
		local blueRing, blueRingImgs = disc(rig, "BlueRing", 5.8, "lmt_ring", BLUE, 1, 2)
		local redRing, redRingImgs = disc(rig, "RedRing", 5.8, "lmt_ring", RED, 1, 2)
		local bluePull = T.pullIn(rig, blueO.p, "lmt_mote", WHITE, BLUE, 42)
		local redPush = emitter(rig, redO.p, "RedPush", {
			texture = "lmt_mote",
			color = hot(RED),
			size = seq({ { 0, 0.65 }, { 1, 0 } }),
			squash = 1.8,
			rate = 44,
			life = { 0.3, 0.5 },
			speed = { 9, 14 },
			spread = 180,
			emission = 0.9,
			brightness = 2.5,
			orient = PARALLEL,
			shape = SPHERE,
		}, true)
		local purpCrackle = emitter(rig, purpO.p, "PurpleCrackle", {
			texture = "lmt_mote",
			color = hot(PURPLE),
			size = seq({ { 0, 0.7 }, { 1, 0 } }),
			squash = 2.1,
			rate = 68,
			life = { 0.25, 0.45 },
			speed = { 9, 15 },
			spread = 180,
			emission = 0.9,
			brightness = 2.5,
			orient = PARALLEL,
		}, true)
		local purpDebris = emitter(rig, purpO.p, "PurpleDebris", {
			texture = "lmt_debris",
			color = WHITE,
			size = seq({ { 0, 0.9 }, { 1, 0.25 } }),
			transparency = seq({ { 0, 1 }, { 0.2, 0 }, { 1, 0.25 } }),
			rate = 26,
			life = { 0.4, 0.7 },
			speed = { 8, 13 },
			rotSpeed = 280,
			emission = 0.15,
			brightness = 1.2,
			shape = SPHERE,
			inward = true,
		}, true)
		local purpRing1, purpRing1Imgs = disc(rig, "PurpleHalo1", 11.5, "lmt_ring", LAV, 1, 2.15)
		local purpRing2, purpRing2Imgs = disc(rig, "PurpleHalo2", 9.2, "lmt_ring", PURPLE, 1, 2.15)
		-- 6 jagged crackling violet arcs jumping off Hollow Purple
		local ARC_SEGS = 4
		local purpArcs = {}
		for a = 1, 6 do
			local pts, segs = {}, {}
			for i = 0, ARC_SEGS do
				pts[i] = holder(rig, "PurpArc" .. a .. "Pt" .. i)
			end
			for i = 1, ARC_SEGS do
				segs[i] = T.beam(rig, "PurpArc" .. a .. "_" .. i, pts[i - 1], pts[i], "lmt_arc", {
					width = 0.75 - i * 0.1,
					width1 = 0.65 - i * 0.1,
					length = 2,
					speed = 0,
					color = if a % 2 == 0 then LAV else PURPLE,
					transparency = 1,
					emission = 0.95,
					brightness = 2.5,
				})
				if segs[i] then
					segs[i].TextureMode = Enum.TextureMode.Stretch
				end
			end
			purpArcs[a] = { pts = pts, segs = segs }
		end
		-- Erasure Cannon (dual-layered beam) + 7 spatial tunnel rings + collision shockwave
		local beamStart = holder(rig, "ErasureStart")
		local beamEnd = holder(rig, "ErasureEnd")
		local erasureSheath = T.beam(rig, "ErasureSheath", beamStart, beamEnd, "lmt_beam", {
			width = 7.5,
			width1 = 10.5,
			length = 10,
			speed = 26,
			color = PURPLE,
			transparency = 1,
			emission = 0.85,
			brightness = 2.2,
		})
		local erasureCore = T.beam(rig, "ErasureCore", beamStart, beamEnd, "lmt_stream", {
			width = 2.4,
			width1 = 3.2,
			length = 8,
			speed = 40,
			color = LAV,
			transparency = 1,
			emission = 0.95,
			brightness = 2.5,
		})
		local tunnels = {}
		for i = 1, 7 do
			local p, imgs =
				disc(rig, "SpatialTunnel" .. i, 4, "lmt_tunnel", if i % 2 == 0 then LAV else PURPLE, 1, 2.05)
			tunnels[i] = { p = p, imgs = imgs, spin = if i % 2 == 0 then 5.5 else -6.5 }
		end
		local shock, shockImgs = disc(rig, "CollideShock", 2, "lmt_ring", WHITE, 1, 2.2)
		local convergeRing, convImgs = disc(rig, "ConvergeRing", 12, "lmt_ring", ICE, 1, 2.1)
		local impactGlow, impactGlowImg = glow(rig, "ErasureImpact", "lmt_glow", 22, LAV, 1, 2.2)
		local impactSparks = emitter(rig, purpO.p, "ImpactSparks", {
			texture = "lmt_mote",
			color = hot(PURPLE),
			size = seq({ { 0, 1.0 }, { 1, 0 } }),
			squash = 2.4,
			rate = 0,
			life = { 0.45, 0.85 },
			speed = { 20, 34 },
			spread = 180,
			emission = 0.95,
			brightness = 2.5,
			orient = PARALLEL,
		}, true)
		local M = Vector3.new(0, 4.3, -2.7)
		local L = Vector3.new(-3.1, 3.4, -0.6)
		local R = Vector3.new(3.1, 3.4, -0.6)
		local lastCycle = -1
		local domainOn = false
		rig.step = function(t: number, _dt: number, cf: CFrame)
			-- Infinity barrier & convergence rings
			bubble.CFrame = cf * CFrame.new(0, 0.7, 0)
			if bubbleImg then
				resize(bubble, 9.6 * (1 + math.sin(t * 2.6) * 0.045))
			end
			infRing1.CFrame = cf * CFrame.new(0, 0.9, 0) * CFrame.Angles(0.35, t * 0.7, 0.18)
			infRing2.CFrame = cf * CFrame.new(0, 1.5, 0) * CFrame.Angles(-0.42, -t * 0.95, -0.22)
			for _, img in infImgs1 do
				img.ImageTransparency = 0.25 + 0.14 * math.sin(t * 1.9)
			end
			for _, img in infImgs2 do
				img.ImageTransparency = 0.3 + 0.14 * math.cos(t * 2.3)
			end
			-- Six Eyes tracked to avatar Head
			local hcf = headCFrame(rig, cf)
			for side, ep in eyes do
				ep.CFrame = hcf * CFrame.new(side * 0.23, 0.08, -0.64)
			end
			-- 12-second Blue -> Red -> Convergence -> Hollow Purple Erasure cycle
			local x = t % PERIOD
			local cycle = math.floor(t / PERIOD)
			local suppress = domainOn
			local meet = ease((x - 5.5) / 1.5)
			local function orbPos(home: Vector3, spinOff: number): CFrame
				local wob = Vector3.new(math.cos(t * 2.1 + spinOff) * 0.35, math.sin(t * 2.7 + spinOff) * 0.3, 0)
				local helixR = (1 - meet) * meet * 3.2
				local helix = Vector3.new(math.cos(t * 11 + spinOff) * helixR, math.sin(t * 11 + spinOff) * helixR, 0)
				return cf * CFrame.new(home:Lerp(M, meet) + wob * (1 - meet) + helix)
			end
			local blueVis = (not suppress) and x < 7.0
			local redVis = (not suppress) and x >= 1.8 and x < 7.0
			local blueIn = math.clamp(x / 0.55, 0, 1)
			local redIn = math.clamp((x - 1.8) / 0.55, 0, 1)
			local bCf = orbPos(L, 0)
			local rCf = orbPos(R, math.pi)
			blueO.p.CFrame = bCf
			blueO.g.CFrame = camPush(bCf.Position, 0.25)
			blueVortex.CFrame = camPush(bCf.Position, 0.18)
			blueRing.CFrame = bCf * CFrame.Angles(0.6, t * 2.4, 0.3)
			redO.p.CFrame = rCf
			redO.g.CFrame = camPush(rCf.Position, 0.25)
			redRing.CFrame = rCf * CFrame.Angles(-0.5, -t * 2.8, -0.4)
			if blueO.img then
				blueO.img.ImageTransparency = if blueVis then 1 - blueIn else 1
			end
			if blueO.gImg then
				blueO.gImg.ImageTransparency = if blueVis then 1 - blueIn * 0.72 else 1
			end
			if blueVortexImg then
				blueVortexImg.ImageTransparency = if blueVis then 1 - blueIn * 0.85 else 1
				blueVortexImg.Rotation = (-t * 240) % 360
			end
			for _, img in blueRingImgs do
				img.ImageTransparency = if blueVis then 1 - blueIn * 0.8 else 1
			end
			if redO.img then
				redO.img.ImageTransparency = if redVis then 1 - redIn else 1
			end
			if redO.gImg then
				redO.gImg.ImageTransparency = if redVis then 1 - redIn * 0.72 else 1
			end
			for _, img in redRingImgs do
				img.ImageTransparency = if redVis then 1 - redIn * 0.8 else 1
			end
			if bluePull then
				bluePull.Enabled = blueVis
			end
			if redPush then
				redPush.Enabled = redVis
			end
			if blueTrail then
				blueTrail.Enabled = blueVis and x > 0.2
			end
			if redTrail then
				redTrail.Enabled = redVis and x > 2.0
			end
			-- Convergence ring closing onto M between 5.5 and 7.0
			local convVis = (not suppress) and x >= 5.5 and x < 7.05
			if convVis then
				local cs = 14 * (1 - meet) + 1.8
				convergeRing.Size = Vector3.new(cs, 0.02, cs)
				convergeRing.CFrame = (cf * CFrame.new(M)) * CFrame.Angles(math.pi / 2, 0, t * 5)
			end
			for _, img in convImgs do
				img.ImageTransparency = if convVis then 0.1 + 0.3 * (1 - meet) else 1
			end
			-- Collision shockwave at 7.0..7.7
			local shk = span(x, 7.0, 7.7)
			local shkVis = (not suppress) and x >= 7.0 and x < 7.7
			if shkVis then
				local ss = 2 + 22 * shk ^ 0.5
				shock.Size = Vector3.new(ss, 0.02, ss)
				shock.CFrame = (cf * CFrame.new(M)) * CFrame.Angles(math.pi / 2, 0, t * 4)
			end
			for _, img in shockImgs do
				img.ImageTransparency = if shkVis then 0.05 + 0.95 * shk else 1
			end
			-- Hollow Purple birth (7.0..8.0) & Erasure launch (8.0..9.6)
			local purpVis = (not suppress) and x >= 7.0 and x < 9.6
			local grow = ease((x - 7.0) / 0.75)
			local fly = ease((x - 8.0) / 1.1)
			local fadeOut = span(x, 9.0, 9.6)
			local origin = cf * CFrame.new(M)
			local pPos = origin * CFrame.new(0, 0, -fly * 44)
			purpO.p.CFrame = pPos
			purpO.g.CFrame = camPush(pPos.Position, 0.35)
			local pScale = (0.3 + 0.7 * grow) * (1 + fadeOut * 0.6)
			resize(purpO.p, purpO.sz * pScale)
			resize(purpO.g, purpO.gSz * pScale)
			if purpO.img then
				purpO.img.ImageTransparency = if purpVis then fadeOut else 1
			end
			if purpO.gImg then
				purpO.gImg.ImageTransparency = if purpVis then 0.22 + 0.78 * fadeOut else 1
			end
			if purpCrackle then
				purpCrackle.Enabled = purpVis and fadeOut < 0.5
			end
			if purpDebris then
				purpDebris.Enabled = purpVis and fadeOut < 0.4
			end
			purpRing1.CFrame = pPos * CFrame.Angles(0.5, t * 3.8, 0.25)
			purpRing2.CFrame = pPos * CFrame.Angles(-0.7, -t * 4.6, -0.35)
			purpRing1.Size = Vector3.new(11.5 * pScale, 0.02, 11.5 * pScale)
			purpRing2.Size = Vector3.new(9.2 * pScale, 0.02, 9.2 * pScale)
			for _, img in purpRing1Imgs do
				img.ImageTransparency = if purpVis then 0.1 + 0.9 * fadeOut else 1
			end
			for _, img in purpRing2Imgs do
				img.ImageTransparency = if purpVis then 0.12 + 0.88 * fadeOut else 1
			end
			-- 6 jagged crackling violet arcs around Hollow Purple
			local rnd = Random.new(math.floor(t * 14))
			for _, arc in purpArcs do
				local arcVis = purpVis and fadeOut < 0.65
				local dir = Vector3.new(rnd:NextNumber(-1, 1), rnd:NextNumber(-1, 1), rnd:NextNumber(-1, 1))
				if dir.Magnitude < 0.1 then
					dir = Vector3.new(0, 1, 0)
				end
				local tip = pPos.Position + dir.Unit * (4.2 + rnd:NextNumber() * 3.5) * pScale
				for i = 0, ARC_SEGS do
					local q = i / ARC_SEGS
					local jit = if i == 0 or i == ARC_SEGS then 0 else 0.75
					arc.pts[i].CFrame = CFrame.new(
						pPos.Position:Lerp(tip, q)
							+ Vector3.new(
								(rnd:NextNumber() - 0.5) * jit,
								(rnd:NextNumber() - 0.5) * jit,
								(rnd:NextNumber() - 0.5) * jit
							)
					)
				end
				for _, seg in arc.segs do
					if seg then
						seg.Transparency = NumberSequence.new(if arcVis then 0.05 else 1)
					end
				end
			end
			-- Erasure beam & 7 spinning spatial tunnel rings along the flight path
			local firing = purpVis and x >= 8.0
			beamStart.CFrame = origin
			beamEnd.CFrame = pPos
			if erasureSheath then
				erasureSheath.Transparency = NumberSequence.new(if firing then 0.18 + 0.82 * fadeOut else 1)
			end
			if erasureCore then
				erasureCore.Transparency = NumberSequence.new(if firing then 0.02 + 0.98 * fadeOut else 1)
			end
			for i, tn in tunnels do
				local frac = i / (#tunnels + 1)
				local passed = firing and fly >= frac
				if passed then
					local ts = (7 + (i % 2) * 2.5) * (1 - fadeOut * 0.3)
					tn.p.Size = Vector3.new(ts, 0.02, ts)
					tn.p.CFrame = (origin * CFrame.new(0, 0, -frac * 44)) * CFrame.Angles(math.pi / 2, 0, t * tn.spin)
				end
				for _, img in tn.imgs do
					img.ImageTransparency = if passed then 0.15 + 0.85 * fadeOut else 1
				end
			end
			-- Impact flash & spark burst at 9.05s
			local impVis = purpVis and x >= 8.95
			impactGlow.CFrame = camPush(pPos.Position, 0.2)
			if impactGlowImg then
				local iq = span(x, 8.95, 9.6)
				resize(impactGlow, 8 + iq * 24)
				impactGlowImg.ImageTransparency = if impVis then 0.05 + 0.95 * iq else 1
			end
			if impVis and lastCycle ~= cycle then
				lastCycle = cycle
				if impactSparks then
					impactSparks:Emit(math.floor(42 * T.rateScale()))
				end
			end
		end
		rig.flare = function()
			T.stagedFlare(rig, 4.8, function(f)
				domainOn = true
				rig.flareCleanup = function()
					domainOn = false
				end
				local vFloor, vFloorImgs, vStream, vStreamImgs, vEdge, vEdgeImgs, sing, singImg, singVort, singVortImg, dome, domeStars, domeIn, hTop, hBot, hBeam = flarePieces(
					rig,
					f,
					function()
						local vf, vfi = disc(rig, "VoidFloor", 2, "lmt_void", C(14, 10, 38), 1, 1.45)
						local vs, vsi = disc(rig, "VoidStreams", 2, "lmt_vortex", C(200, 190, 255), 1, 2.05)
						local ve, vei = disc(rig, "VoidEdge", 2, "lmt_ring", LAV, 1, 2.2)
						local sg, sgi = solid(rig, "Singularity", "lmt_purple", 10, 10, 1.25)
						local sv, svi = glow(rig, "SingularityVortex", "lmt_vortex", 20, ICE, 1, 2.15)
						local dm = holder(rig, "VoidDome", Vector3.new(34, 24, 34))
						local ds = emitter(rig, dm, "VoidStars", {
							texture = "lmt_mote",
							color = hot(LAV),
							size = seq({ { 0, 0 }, { 0.5, 1.05 }, { 1, 0 } }),
							rate = 70,
							life = { 0.7, 1.1 },
							speed = { 0.01, 0.02 },
							emission = 0.9,
							brightness = 2.5,
							shape = SPHERE,
						}, true)
						local di = emitter(rig, dm, "VoidInflow", {
							texture = "lmt_mote",
							color = ColorSequence.new(WHITE, C(165, 145, 255)),
							size = seq({ { 0, 0.65 }, { 1, 0.15 } }),
							squash = 2.6,
							rate = 90,
							life = { 0.5, 0.85 },
							speed = { 16, 26 },
							emission = 0.9,
							brightness = 2.5,
							orient = PARALLEL,
							shape = SPHERE,
							inward = true,
						}, true)
						local ht = holder(rig, "HorizonTop")
						local hb = holder(rig, "HorizonBot")
						local hbm = T.beam(rig, "HorizonPillar", ht, hb, "lmt_beam", {
							width = 8,
							width1 = 14,
							length = 12,
							speed = -12,
							color = ICE,
							transparency = 1,
							emission = 0.85,
							brightness = 2.2,
						})
						return vf, vfi, vs, vsi, ve, vei, sg, sgi, sv, svi, dm, ds, di, ht, hb, hbm
					end
				)
				local snapWave = expander(rig, f, "DomainSnap", "lmt_ring", WHITE)
				local endWave = expander(rig, f, "DomainCollapse", "lmt_ring", PURPLE)
				local opened, closed = false, false
				return function(k, _dt, cf)
					local open = ease(span(k, 0.05, 0.18))
					local close = ease(span(k, 0.86, 0.98))
					local vis = open * (1 - close)
					local diam = 4 + 42 * open * (1 - close * 0.7)
					vFloor.Size = Vector3.new(diam, 0.02, diam)
					vFloor.CFrame = feetOf(rig, cf, 0.18) * CFrame.Angles(0, k * 2, 0)
					vStream.Size = Vector3.new(diam * 0.96, 0.02, diam * 0.96)
					vStream.CFrame = feetOf(rig, cf, 0.24) * CFrame.Angles(0, -k * 5, 0)
					vEdge.Size = Vector3.new(diam * 1.03, 0.02, diam * 1.03)
					vEdge.CFrame = feetOf(rig, cf, 0.3) * CFrame.Angles(0, k * 3.5, 0)
					for _, img in vFloorImgs do
						img.ImageTransparency = 1 - 0.94 * vis
					end
					for _, img in vStreamImgs do
						img.ImageTransparency = 1 - 0.78 * vis
					end
					for _, img in vEdgeImgs do
						img.ImageTransparency = 1 - 0.92 * vis
					end
					local skyPos = cf * CFrame.new(0, 13.5, 6)
					sing.CFrame = skyPos
					singVort.CFrame = camPush(skyPos.Position, 0.4)
					resize(sing, 2 + 9.5 * vis)
					resize(singVort, 4 + 20 * vis)
					if singImg then
						singImg.ImageTransparency = 1 - vis
					end
					if singVortImg then
						singVortImg.ImageTransparency = 1 - 0.88 * vis
						singVortImg.Rotation = (k * 600) % 360
					end
					hTop.CFrame = skyPos * CFrame.new(0, 22, 0)
					hBot.CFrame = feetOf(rig, cf, 0.2)
					if hBeam then
						hBeam.Transparency = NumberSequence.new(1 - 0.45 * vis, 1)
					end
					dome.CFrame = cf * CFrame.new(0, 4, 0)
					if domeStars then
						domeStars.Enabled = vis > 0.15
					end
					if domeIn then
						domeIn.Enabled = vis > 0.15
					end
					snapWave(span(k, 0, 0.25), feetOf(rig, cf, 0.32), 46)
					endWave(span(k, 0.86, 1), feetOf(rig, cf, 0.32), 42)
					if k > 0.06 and not opened then
						opened = true
						T.blast(rig, f, cf * CFrame.new(0, 2, 0), "lmt_mote", ICE, 85, 24)
						T.shake(rig, 0.7, 0.85)
					end
					if k > 0.88 and not closed then
						closed = true
						domainOn = false
						T.blast(rig, f, cf * CFrame.new(0, 3, 0), "lmt_mote", PURPLE, 95, 26)
						T.shake(rig, 0.6, 0.9)
					end
					if k >= 0.99 then
						domainOn = false
					end
				end
			end)
		end
	end

	------------------------------------------------------------ Eternal Eye (Celestial)
	-- Showpiece homage (original name & bespoke sheets): a towering blood-red
	-- pinwheel eye turns behind your head over a dark space-time vortex with
	-- three orbiting tomoe seals trailing scarlet fire; crimson eyes on your
	-- avatar's head; a full 3D volumetric spectral ribcage of curved violet
	-- spirit bones & shoulder plates breathing round your torso; a ring of ten
	-- eternal black flames with crimson cores; drifting obsidian crow feathers;
	-- four crackling red lightning arcs.
	-- Flare: Blood Moon Eclipse & Spectral Colossus rise out of surging fire!
	P.eternal_eye = "ete_"
	Designs.eternal_eye = function(rig)
		local RED, VIOLET, AMETHYST, GOLD_EYE, OBSID =
			C(235, 25, 42), C(155, 65, 255), C(220, 165, 255), C(255, 232, 130), C(14, 6, 18)
		local foot = base(rig, "ete", {
			dark = C(42, 4, 14),
			bright = RED,
			colour = VIOLET,
			accent = RED,
			darkSize = 16,
			brightSize = 12.5,
			shell = 10.8,
			light = C(210, 45, 95),
			range = 18,
			lightBright = 1.25,
		})
		-- Giant Eternal Pinwheel Eye + counter-twisting dimensional vortex + eclipse glow
		local eyeP, eyeImg = solid(rig, "EternalEye", "ete_eye", 7, 7, 1.35)
		local vortexP, vortexImg = glow(rig, "DimVortex", "ete_vortex", 13, C(75, 18, 115), 0.25, 1.55)
		local eyeGlow = glow(rig, "EyeEclipse", "ete_glow", 14.5, RED, 0.32, 1.95)
		-- Three orbiting Tomoe seals with fiery crimson trails
		local tomoes = {}
		for i = 1, 3 do
			local p, img = solid(rig, "Tomoe" .. i, "ete_tomoe", 1.65, 1.65, 1.2)
			T.trail(rig, p, "ete_flame", RED, 0.65)
			tomoes[i] = { p = p, img = img, i = i }
		end
		-- Crimson eyes tracked directly to the avatar's Head
		local redEyes = {}
		for _, side in { -1, 1 } do
			redEyes[side] =
				glow(rig, "CrimsonEye" .. (if side < 0 then "L" else "R"), "ete_glow", 0.78, RED, 0.05, 2.35)
		end
		-- Full 3D Volumetric Spectral Ribcage (curved spirit-bone beams + shoulder pauldrons)
		local function buildRibcage(name: string, scale: number, alpha: number)
			local h = holder(rig, name)
			local list = {}
			local function bone(p0: Vector3, p1: Vector3, axis: Vector3?, w: number, bow: number)
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				if axis then
					a0.CFrame = CFrame.fromMatrix(p0 * scale, axis, Vector3.new(0, 1, 0))
					a1.CFrame = CFrame.fromMatrix(p1 * scale, axis, Vector3.new(0, 1, 0))
				else
					a0.Position = p0 * scale
					a1.Position = p1 * scale
				end
				a0.Parent = h
				a1.Parent = h
				local tex = T.url("ete_bone")
				if tex then
					local bm = Instance.new("Beam")
					bm.Name = name .. "Bone"
					bm.Attachment0 = a0
					bm.Attachment1 = a1
					bm.Texture = tex
					bm.TextureMode = Enum.TextureMode.Wrap
					bm.TextureLength = 3.2
					bm.TextureSpeed = 0.8
					bm.Width0 = w * scale
					bm.Width1 = w * scale * 0.8
					bm.Color = ColorSequence.new(AMETHYST, VIOLET)
					bm.Transparency = NumberSequence.new(alpha, math.min(1, alpha + 0.12))
					bm.LightEmission = 0.8
					bm.LightInfluence = 0
					bm.Brightness = 2
					bm.FaceCamera = true
					bm.Segments = 14
					bm.CurveSize0 = bow * scale
					bm.CurveSize1 = -bow * scale
					bm.Parent = h
					table.insert(rig.beams, bm)
					table.insert(list, bm)
				end
			end
			-- Spine
			bone(Vector3.new(0, 1.85, 0.65), Vector3.new(0, -1.25, 0.65), nil, 0.46, 0)
			-- Six pairs of curved ribs + collarbones + spectral shoulder pauldrons
			for _, side in { -1, 1 } do
				local axis = Vector3.new(side, 0, 0)
				for k = 1, 6 do
					local y = 1.35 - (k - 1) * 0.42
					bone(
						Vector3.new(side * 0.08, y, 0.65),
						Vector3.new(side * 0.18, y - 0.25, -0.65),
						axis,
						0.36 - k * 0.025,
						1.6 - math.abs(k - 3) * 0.12
					)
				end
				bone(Vector3.new(0, 1.65, 0.3), Vector3.new(side * 1.45, 1.55, 0), nil, 0.34, 0)
				bone(Vector3.new(side * 0.9, 1.95, 0.4), Vector3.new(side * 1.8, 1.25, -0.35), axis, 0.42, 0.65)
			end
			return h, list
		end
		local ribs = buildRibcage("SpiritRibs", 1.05, 0.2)
		local ribFlames = follower(rig, "RibFlames", CFrame.new(0, 0.8, 0), Vector3.new(5.4, 7.2, 3.2))
		emitter(rig, ribFlames, "ChakraFlames", {
			texture = "ete_flame",
			color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, AMETHYST),
				ColorSequenceKeypoint.new(0.4, VIOLET),
				ColorSequenceKeypoint.new(1, C(45, 0, 95)),
			}),
			size = seq({ { 0, 1.3 }, { 0.45, 2.4 }, { 1, 0.35 } }),
			squash = 0.7,
			transparency = seq({ { 0, 1 }, { 0.18, 0.22 }, { 0.75, 0.45 }, { 1, 1 } }),
			rate = 32,
			life = { 0.5, 0.8 },
			speed = { 1.6, 3.2 },
			accel = Vector3.new(0, 5, 0),
			emission = 0.75,
			brightness = 2.1,
			shape = Enum.ParticleEmitterShape.Box,
		}, true)
		-- Ring of 10 Eternal Black Flames (dark obsidian flames + glowing crimson core)
		local blackFires = {}
		for i = 1, 10 do
			local a = (i - 1) / 10 * TAU
			local fh = follower(
				rig,
				"BlackFire" .. i,
				CFrame.new(math.cos(a) * 4.0, -rig.feet + 0.35, math.sin(a) * 4.0),
				Vector3.new(1.1, 0.25, 1.1)
			)
			local bf = emitter(rig, fh, "BlackFlame", {
				texture = "ete_flame",
				color = ColorSequence.new(C(35, 0, 8), OBSID),
				size = seq({ { 0, 1.3 }, { 0.45, 2.3 }, { 1, 0.4 } }),
				squash = 0.8,
				transparency = seq({ { 0, 1 }, { 0.15, 0.08 }, { 0.8, 0.35 }, { 1, 1 } }),
				rate = 8,
				life = { 0.5, 0.8 },
				speed = { 2, 3.4 },
				accel = Vector3.new(0, 4, 0),
				emission = 0,
				brightness = 1,
				shape = Enum.ParticleEmitterShape.Box,
			})
			emitter(rig, fh, "BlackCore", {
				texture = "ete_flame",
				color = ColorSequence.new(C(255, 110, 60), RED),
				size = seq({ { 0, 0.55 }, { 1, 0.15 } }),
				rate = 5,
				life = { 0.3, 0.5 },
				speed = { 1.2, 2.2 },
				emission = 0.7,
				brightness = 1.9,
				shape = Enum.ParticleEmitterShape.Box,
			})
			blackFires[i] = bf
		end
		-- Drifting obsidian crow feathers
		local crows = follower(rig, "Crows", CFrame.new(0, 4.8, 0), Vector3.new(10, 5.5, 10))
		emitter(rig, crows, "CrowFeathers", {
			texture = "ete_feather",
			color = C(24, 14, 34),
			size = NumberSequence.new(1.15),
			transparency = seq({ { 0, 1 }, { 0.15, 0.05 }, { 0.85, 0.15 }, { 1, 1 } }),
			rate = 7,
			life = { 2.2, 3 },
			speed = { 0.5, 1.1 },
			accel = Vector3.new(0, -1.2, 0),
			rotSpeed = 120,
			emission = 0,
			brightness = 1,
			shape = Enum.ParticleEmitterShape.Box,
			volume = true,
		}, true)
		-- 4 crackling crimson lightning arcs round the body
		local BSEG = 4
		local bolts = {}
		for b = 1, 4 do
			local pts, segs = {}, {}
			for i = 0, BSEG do
				pts[i] = holder(rig, "RedBolt" .. b .. "Pt" .. i)
			end
			for i = 1, BSEG do
				segs[i] = T.beam(rig, "RedBolt" .. b .. "_" .. i, pts[i - 1], pts[i], "ete_bolt", {
					width = 0.55 - i * 0.07,
					width1 = 0.48 - i * 0.07,
					length = 2,
					speed = 0,
					color = RED,
					transparency = 1,
					emission = 0.9,
					brightness = 2.5,
				})
				if segs[i] then
					segs[i].TextureMode = Enum.TextureMode.Stretch
				end
			end
			bolts[b] = { pts = pts, segs = segs, b = b }
		end
		rising(rig, foot, "SpiritEmbers", "ete_mote", VIOLET, 12, 0.55)
		sparkle(rig, "ete_mote", RED, 6, 1.45)
		wave(rig, "ete_ground", 3, 13, { RED, VIOLET }, 0.25)
		local surge = 0
		rig.step = function(t: number, dt: number, cf: CFrame)
			-- Giant Pinwheel Eye cleanly depth-ordered above the vortex & glow
			local eyeCenter = cf * CFrame.new(0, 4.4 + math.sin(t * 1.4) * 0.12, 1.55)
			eyeP.CFrame = eyeCenter
			vortexP.CFrame = camPush(eyeCenter.Position, 0.35)
			eyeGlow.CFrame = camPush(eyeCenter.Position, 0.65)
			local eScale = 7 * (1 + surge * 0.35)
			resize(eyeP, eScale)
			if eyeImg then
				eyeImg.Rotation = (t * (42 + surge * 260)) % 360
			end
			if vortexImg then
				vortexImg.Rotation = (-t * (65 + surge * 180)) % 360
			end
			-- Three orbiting Tomoe seals around the eye
			for _, tm in tomoes do
				local a = t * (1.85 + surge * 4) + tm.i * 2.094
				local r = 4.5 + surge * 1.6
				tm.p.CFrame = eyeCenter * CFrame.new(math.cos(a) * r, math.sin(a) * r, -0.15)
				if tm.img then
					tm.img.Rotation = (-math.deg(a)) % 360
				end
			end
			-- Crimson avatar eyes tracked to Head
			local hcf = headCFrame(rig, cf)
			for side, ep in redEyes do
				ep.CFrame = hcf * CFrame.new(side * 0.23, 0.08, -0.64)
			end
			-- Breathing 3D Spectral Ribcage
			ribs.CFrame = cf * CFrame.new(0, 0.55 + math.sin(t * 2) * 0.08, 0)
			-- Crackling crimson lightning arcs
			local rnd = Random.new(math.floor(t * 11))
			for _, bo in bolts do
				local on = ((t + bo.b * 0.37) % 1.1) < (0.2 + surge * 0.5)
				local p0 = cf.Position
					+ Vector3.new(rnd:NextNumber(-2.2, 2.2), rnd:NextNumber(-1.5, 3.8), rnd:NextNumber(-2, 2))
				local p1 = p0 + Vector3.new(rnd:NextNumber(-3, 3), rnd:NextNumber(-2, 2.5), rnd:NextNumber(-2.5, 2.5))
				for i = 0, BSEG do
					local q = i / BSEG
					local jit = if i == 0 or i == BSEG then 0 else 0.55
					bo.pts[i].CFrame = CFrame.new(
						p0:Lerp(p1, q)
							+ Vector3.new(
								(rnd:NextNumber() - 0.5) * jit,
								(rnd:NextNumber() - 0.5) * jit,
								(rnd:NextNumber() - 0.5) * jit
							)
					)
				end
				for _, s in bo.segs do
					if s then
						s.Transparency = NumberSequence.new(if on then 0.04 else 1)
					end
				end
			end
			surge = math.max(0, surge - dt * 0.5)
		end
		rig.flare = function()
			T.stagedFlare(rig, 5, function(f)
				rig.flareCleanup = function()
					for _, bf in blackFires do
						if bf and bf.Parent then
							bf.Rate = math.min(8 * T.rateScale(), T.RateCap)
						end
					end
				end
				local giant, giantImg, moon, moonImg, gRibs, gFlames, gFlameFx, gEyeL, gEyeLImg, gEyeR, gEyeRImg = flarePieces(
					rig,
					f,
					function()
						local gr = buildRibcage("ColossusRibs", 2.35, 0.14)
						local g, gi = solid(rig, "SpectralColossus", "ete_warrior", 24, 24, 1.2)
						if gi then
							gi.ImageTransparency = 1
						end
						local m, mi = solid(rig, "BloodMoon", "ete_moon", 28, 28, 1.15)
						if mi then
							mi.ImageTransparency = 1
						end
						local gf = holder(rig, "ColossusFlames", Vector3.new(12, 16, 4))
						local gfe = emitter(rig, gf, "ColossusFire", {
							texture = "ete_flame",
							color = ColorSequence.new({
								ColorSequenceKeypoint.new(0, AMETHYST),
								ColorSequenceKeypoint.new(0.4, VIOLET),
								ColorSequenceKeypoint.new(1, C(40, 0, 80)),
							}),
							size = seq({ { 0, 2.8 }, { 0.45, 5.5 }, { 1, 1 } }),
							squash = 0.75,
							transparency = seq({ { 0, 1 }, { 0.2, 0.25 }, { 0.75, 0.5 }, { 1, 1 } }),
							rate = 34,
							life = { 0.6, 1 },
							speed = { 3, 6 },
							accel = Vector3.new(0, 6, 0),
							emission = 0.65,
							brightness = 1.9,
							shape = Enum.ParticleEmitterShape.Box,
						}, true)
						local el, eli = glow(rig, "ColossusEyeL", "ete_glow", 2.2, GOLD_EYE, 1, 2.35)
						local er, eri = glow(rig, "ColossusEyeR", "ete_glow", 2.2, GOLD_EYE, 1, 2.35)
						return g, gi, m, mi, gr, gf, gfe, el, eli, er, eri
					end
				)
				local openWave = expander(rig, f, "EclipseWave", "ete_ground", RED)
				local cleaveWave = expander(rig, f, "CleaveWave", "ete_ground", VIOLET)
				local roused, cleaved = false, false
				return function(k, _dt, cf)
					surge = math.max(surge, span(k, 0, 0.15) * (1 - span(k, 0.85, 1)))
					local rise = ease(span(k, 0.08, 0.24))
					local fade = 1 - ease(span(k, 0.86, 1))
					local vis = rise * fade
					local sz = 5 + 19 * rise
					local right = camRight(cf)
					local at = cf * CFrame.new(0, -2.5 + sz * 0.44 + math.sin(k * 12) * 0.25, 1.8)
					gRibs.CFrame = cf * CFrame.new(0, 1.4 * rise, 0)
					giant.CFrame = at
					resize(giant, sz)
					if giantImg then
						giantImg.ImageTransparency = 1 - 0.94 * vis
					end
					-- Moon pushed 22 studs behind along camera ray so it frames cleanly
					moon.CFrame = camPush(at.Position + Vector3.new(0, -2 + rise * 10, 0), 22)
					resize(moon, 10 + 18 * rise)
					if moonImg then
						moonImg.ImageTransparency = 1 - 0.65 * vis
					end
					gFlames.CFrame = at
					if gFlameFx then
						gFlameFx.Enabled = vis > 0.15
					end
					-- Blazing golden eyes cleanly in front of the Colossus's face
					for side, pair in { [-1] = { gEyeL, gEyeLImg }, [1] = { gEyeR, gEyeRImg } } do
						local eyePos = at.Position + right * (side * 0.042 * sz) + Vector3.new(0, 0.265 * sz, 0)
						pair[1].CFrame = camPush(eyePos, -0.55)
						if pair[2] then
							pair[2].ImageTransparency = 1 - vis
						end
					end
					for _, bf in blackFires do
						if bf then
							bf.Rate = math.min((if vis > 0.1 then 18 else 8) * T.rateScale(), T.RateCap)
						end
					end
					openWave(span(k, 0.04, 0.35), feetOf(rig, cf, 0.28), 30)
					cleaveWave(span(k, 0.82, 1), feetOf(rig, cf, 0.3), 36)
					if k > 0.08 and not roused then
						roused = true
						T.burst(rig, f, cf * CFrame.new(0, 3, 0), {
							texture = "ete_feather",
							color = C(24, 14, 34),
							size = NumberSequence.new(1.3),
							transparency = seq({ { 0, 0 }, { 0.85, 0.1 }, { 1, 1 } }),
							rate = 0,
							life = { 1.4, 2.2 },
							speed = { 10, 18 },
							spread = 180,
							accel = Vector3.new(0, -4, 0),
							rotSpeed = 240,
							emission = 0,
							brightness = 1,
						}, 45)
						T.blast(rig, f, cf * CFrame.new(0, 2, 0), "ete_mote", RED, 75, 22)
						T.shake(rig, 0.7, 0.85)
					end
					if k > 0.84 and not cleaved then
						cleaved = true
						for _, bf in blackFires do
							if bf then
								bf.Rate = math.min(8 * T.rateScale(), T.RateCap)
							end
						end
						T.blast(rig, f, cf * CFrame.new(0, 3, 0), "ete_mote", VIOLET, 95, 25)
						T.shake(rig, 0.6, 0.9)
					end
				end
			end)
		end
	end

	return P
end
