-- The wing rig of ASCENSION "GLORY" (move 8): the two wings that grow from the gold ball. The ball is
-- the disc of the winged sun; these are its wings. Engine parts only (flattened spheres: a Block part
-- with a Sphere SpecialMesh is a soft feather blade), all moved with one BulkMoveTo per frame.
--
-- Design (review/showoff-advanced/production/BRIEF_GLORY.md, "The wing"):
--   * three joints per wing (the root on the ball's side, the elbow, the wrist) and three feather
--     groups in tiers: ten primaries from the hand, eight secondaries (and two tertials) along the
--     forearm and the upper arm, two rows of short coverts over the roots, plus the hand's coverts;
--   * pearl white at the roots shading to warm gold at the tips, a faint glow on the outline;
--   * at full spread the silhouette of the winged sun: two broad level wings in banded tiers, short
--     feathers along the top edge, long ones below; about two ball diameters per wing, about five
--     for the whole span, about 0.9 of a diameter deep;
--   * the wing folds in a Z in its own plane and its feathers stack like a closing fan; unfurling and
--     folding go by overlap (the arm, then the hand, then the fan, the tips last);
--   * every joint and feather LAGS the one before it by one to three frames (each samples the driving
--     values a little later in the past), and the elbow, the wrist and each primary ride a soft
--     spring, so the tips trail, flick and settle on every change of direction;
--   * a stroke: the quick downstroke with the primaries closed into one surface (a shallow arch),
--     the slower upstroke with the wrist folding and the primaries parting (a wide M).
--
-- Interface:
--   local rig = GloryWings.new({ parent = folder?, light = false? })   -- light = a pair of pure light
--   rig:step(t, pose, base, diameter)   -- every frame. t: seconds on the move's own clock (a jump or
--                                       -- a rewind snaps); base: a CFrame at the ball's centre whose
--                                       -- LookVector points to the front (the wings spread across it,
--                                       -- behind its centre); diameter: the ball's real diameter
--   rig:snap(pose, base, diameter)      -- the pose at once, no lag, no spring (stills)
--   rig:occlude(lens, targets, radius)  -- hide what lies between the lens and any target point
--                                       -- (applied by the next step)
--   rig:tips(n) -> { Vector3 }          -- where feathers can shake loose (the primaries' and
--                                       -- secondaries' tips)
--   rig:destroy()
-- pose: { open, stroke, wrist, fan, part, sweep, tilt, flex, size, alpha } (missing = DEFAULT):
--   open   0 folded .. 1 spread            stroke -1 bottom of the downstroke .. 1 top of the upstroke
--   wrist  0 .. 1 the fold at the wrist     fan    0 primaries stacked .. 1 fanned
--   part   0 .. 1 the primaries parted      sweep  0 .. 1 swept up-and-back (the dive's V uses it)
--   tilt  -1 .. 1 the wing's surface turned about its long axis (-1: its face toward the floor)
--   flex   0 .. 1 the strongman's flex     size   0 .. 1 grown out of the ball   alpha 0 .. 1 seen
-- GloryWings.strokes(f, starts, rest) gives { stroke, wrist, part } for downstrokes starting at the
-- frames in `starts` (numbers, or { at, amp }).
--
-- Every look value is in GloryWings.TUNE (live-tunable: require(this).TUNE.x = y).

local GloryWings = {}
GloryWings.__index = GloryWings

local TUNE = {
	-- proportions in ball diameters
	root = Vector3.new(0.34, 0.1, 0.16), -- the root on the ball's side, a little up and behind its centre
	humerus = 0.42,
	forearm = 0.6,
	hand = 0.5,
	edgeWidth = 0.1, -- the leading edge along the bones
	edgeThick = 0.07,
	thick = 0.035, -- a feather's thickness
	secondaryScale = 1.25, -- lengths of each group (x its table) and widths
	primaryScale = 1.22,
	covertScale = 1.2,
	-- in-plane joint angles (degrees, + is up/inward for the right wing)
	shoulderSpread = 14,
	shoulderFolded = -84,
	elbowSpread = -5,
	elbowFolded = 162,
	wristSpread = -12,
	wristFolded = -172,
	foldSweep = 62, -- a folded wing tucks this far back behind the disc
	foldTilt = 0,
	strokeUp = 50, -- stroke = 1
	strokeDown = 36, -- stroke = -1
	sweepMax = 52,
	sweepRaise = 34, -- the V: swept back AND raised
	tiltMax = 70,
	wristFoldElbow = 16, -- the upstroke's M: the elbow opens a little ...
	wristFoldWrist = -66, -- ... and the hand folds down
	flexShoulder = 4,
	flexElbow = 96,
	flexWrist = 92,
	partTwist = 64, -- degrees the outermost primary turns about its shaft when parted
	partSpread = 5, -- and how much further apart the tips go
	-- the stagger of the unfurl: each joint's share of `open`
	openShoulder = { 0, 0.55 },
	openElbow = { 0.15, 0.78 },
	openWrist = { 0.35, 0.92 },
	openFan = { 0.6, 1 },
	-- lags, in frames (30 a second) behind the driving values
	lagElbow = 1.5,
	lagWrist = 3,
	lagHandCoverts = 3.4,
	lagPrimary = 3.6, -- P1; each further primary 0.27 more (P10 about 6)
	lagPrimaryStep = 0.27,
	lagSecondary = 2.2,
	lagSecondaryStep = 0.12,
	lagCovertsArm = 0.6,
	lagCovertsForearm = 2,
	spring = 3.6, -- Hz, the elbow, the wrist and each primary
	damping = 0.55,
	-- the stroke's timing, frames
	down = 5,
	up = 11,
	archWrist = 0.12, -- the downstroke's shallow arch
	upWrist = 0.85,
	-- look
	pearl = Color3.fromRGB(252, 248, 238),
	champagne = Color3.fromRGB(240, 212, 150),
	gold = Color3.fromRGB(226, 158, 56),
	material = Enum.Material.SmoothPlastic,
	reflectance = 0.06,
	tipNeon = 0, -- how many of the outermost primaries are drawn in Neon
	edge = 0.55, -- the outline glow's transparency (1 = none)
	edgeColor = Color3.fromRGB(255, 214, 140),
	-- a pair of pure light (the optional second pair)
	lightColor = Color3.fromRGB(255, 232, 170),
	lightTransparency = 0.55,
	lightScale = 1.6,
}
GloryWings.TUNE = TUNE

local DEFAULT = { open = 1, stroke = 0, wrist = 0, fan = 1, part = 0, sweep = 0, tilt = 0, flex = 0, size = 1, alpha = 1 }
GloryWings.DEFAULT = DEFAULT
local FIELDS = { "open", "stroke", "wrist", "fan", "part", "sweep", "tilt", "flex" }

local FPS = 30
local rad = math.rad

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- The mirror image of a right wing's CFrame (base space) for the left wing: x -> -x, as a proper rotation.
local function mirror(cf: CFrame): CFrame
	local p = cf.Position
	local r, u, b = cf.XVector, cf.YVector, cf.ZVector
	return CFrame.fromMatrix(Vector3.new(-p.X, p.Y, p.Z), Vector3.new(r.X, -r.Y, -r.Z), Vector3.new(-u.X, u.Y, u.Z), Vector3.new(-b.X, b.Y, b.Z))
end

-- The elements of one wing, root to tip. bone: 1 upper arm, 2 forearm, 3 hand, 0 the bone itself.
-- spread / folded: the in-plane angle relative to the bone (degrees); u: where along the bone;
-- length / width in ball diameters; z: stacking toward the back (- is toward the lens); w: root
-- (0) to tip (1) for the colour; lag in frames.
local function layout()
	local T = TUNE
	local list = {}
	local function add(e)
		table.insert(list, e)
		return e
	end
	-- the leading edge along the three bones
	for bone = 1, 2 do
		add({ kind = "edge", bone = bone, u = 0, spread = 0, folded = 0, z = -0.035, w = (bone - 1) * 0.25 })
	end
	-- tertials on the upper arm, secondaries along the forearm: the long feathers below
	for i, u in { 0.5, 0.88 } do
		add({ kind = "secondary", bone = 1, u = u, spread = -104 + 6 * (i - 1), folded = -12, length = 0.5 + 0.08 * (i - 1), width = 0.17,
			z = 0.02 - 0.002 * i, w = 0.08 + 0.04 * i, lag = T.lagSecondary - 0.8 })
	end
	local nS = 8
	for i = 1, nS do
		local x = (i - 1) / (nS - 1)
		add({ kind = "secondary", bone = 2, u = 0.04 + 0.94 * x, spread = -96 + 13 * x, folded = -171 + 2 * x, length = 0.72 - 0.08 * x,
			width = 0.17, z = 0.016 - 0.0015 * i, w = 0.25 + 0.3 * x, lag = T.lagSecondary + T.lagSecondaryStep * (i - 1) })
	end
	-- primaries from the hand: P1 innermost .. P10 outermost (the long fingers of the tip)
	local lengths = { 0.52, 0.55, 0.58, 0.61, 0.64, 0.66, 0.68, 0.68, 0.65, 0.58 }
	for i = 1, 10 do
		local x = (i - 1) / 9
		add({ kind = "primary", index = i, bone = 3, u = 0.1 + 0.9 * x, spread = -80 + 74 * x, closed = -11 + 7 * x, folded = -8 + 4 * x,
			length = lengths[i], width = 0.15 - 0.02 * x, z = 0.008 + 0.0025 * i, w = 0.6 + 0.4 * x,
			lag = T.lagPrimary + T.lagPrimaryStep * (i - 1), neon = i > 10 - T.tipNeon })
	end
	-- greater coverts (row two) over the secondaries' roots
	for i, spec in { { 1, 0.35 }, { 1, 0.8 }, { 2, 0.1 }, { 2, 0.28 }, { 2, 0.46 }, { 2, 0.64 }, { 2, 0.82 }, { 2, 0.98 } } do
		local bone, u = spec[1], spec[2]
		add({ kind = "covert", bone = bone, u = u, spread = -64 + 2 * i, folded = bone == 1 and -14 or -168, length = 0.33, width = 0.13,
			z = -0.012 - 0.001 * i, w = 0.12 + 0.03 * i, lag = bone == 1 and T.lagCovertsArm or T.lagCovertsForearm })
	end
	-- marginal coverts (row one): the short scales along the top edge
	for i, spec in { { 1, 0.15 }, { 1, 0.5 }, { 1, 0.85 }, { 2, 0.05 }, { 2, 0.22 }, { 2, 0.39 }, { 2, 0.56 }, { 2, 0.73 }, { 2, 0.9 } } do
		local bone, u = spec[1], spec[2]
		add({ kind = "covert", bone = bone, u = u, spread = -30 + i, folded = bone == 1 and -8 or -172, length = 0.21, width = 0.095,
			z = -0.026 - 0.001 * i, w = 0.04 + 0.03 * i, lag = bone == 1 and T.lagCovertsArm or T.lagCovertsForearm })
	end
	-- the hand's coverts over the primaries' roots
	for i, u in { 0.12, 0.45, 0.78 } do
		add({ kind = "covert", bone = 3, u = u, spread = -36 + 8 * i, folded = -6, length = 0.24, width = 0.1, z = -0.02 - 0.001 * i,
			w = 0.5 + 0.1 * i, lag = T.lagHandCoverts })
	end
	for _, e in list do
		local k = e.kind == "secondary" and T.secondaryScale or e.kind == "primary" and T.primaryScale or e.kind == "covert" and T.covertScale or nil
		if k then
			e.length *= k
			e.width *= 1 + (k - 1) * 0.6
		end
	end
	return list
end

local function colorOf(w: number): Color3
	if w < 0.45 then
		return TUNE.pearl:Lerp(TUNE.champagne, w / 0.45)
	end
	return TUNE.champagne:Lerp(TUNE.gold, math.clamp((w - 0.45) / 0.55, 0, 1) ^ 1.2)
end

local function newPart(model: Model, light: boolean, neon: boolean): BasePart
	local p = Instance.new("Part")
	p.Name = "Feather"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = (light or neon) and Enum.Material.Neon or TUNE.material
	p.Reflectance = (light or neon) and 0 or TUNE.reflectance
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.Parent = model
	return p
end

function GloryWings.new(options)
	options = options or {}
	local self = setmetatable({}, GloryWings)
	self.light = options.light == true
	local model = Instance.new("Model")
	model.Name = self.light and "GloryWingsOfLight" or "GloryWings"
	self.model = model
	self.elements = layout()
	self.parts = {}
	self.base = {} -- per part: its own transparency
	for side = 1, 2 do
		for i, e in self.elements do
			local p = newPart(model, self.light, e.neon == true)
			p.Color = self.light and TUNE.lightColor or (e.kind == "edge" and TUNE.pearl or colorOf(e.w))
			p.Transparency = 1
			table.insert(self.parts, p)
			table.insert(self.base, self.light and TUNE.lightTransparency or 0)
			e.side = side
			self.parts[#self.parts].Name = (side == 1 and "R" or "L") .. e.kind .. i
		end
	end
	if not self.light and TUNE.edge < 1 then
		local h = Instance.new("Highlight")
		h.FillTransparency = 1
		h.OutlineTransparency = TUNE.edge
		h.OutlineColor = TUNE.edgeColor
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Adornee = model
		h.Parent = model
		self.highlight = h
	end
	self.cframes = table.create(#self.parts)
	self.shown = table.create(#self.parts, -1)
	self.hidden = {}
	self.history = {}
	self.springs = {}
	self.sizeKey = nil
	model.Parent = options.parent or workspace
	return self
end

-- The driving values at t - lag (seconds), from the history.
local function sample(self, t: number, lagFrames: number)
	local h = self.history
	local at = t - lagFrames / FPS
	local n = #h
	if n == 0 then
		return DEFAULT
	end
	if at >= h[n].t then
		return h[n].pose
	end
	if at <= h[1].t then
		return h[1].pose
	end
	local lo, hi = 1, n
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if h[mid].t <= at then
			lo = mid
		else
			hi = mid
		end
	end
	local a, b = h[lo], h[hi]
	local k = (at - a.t) / math.max(1e-6, b.t - a.t)
	local out = {}
	for _, key in FIELDS do
		out[key] = a.pose[key] + (b.pose[key] - a.pose[key]) * k
	end
	return out
end

local function full(pose)
	local out = {}
	for key, value in DEFAULT do
		local v = pose and pose[key]
		out[key] = type(v) == "number" and v or value
	end
	return out
end

-- A soft spring toward `goal` (degrees) over dt; snaps when dt is nil.
local function spring(self, key: string, goal: number, dt: number?): number
	local s = self.springs[key]
	if not s or not dt then
		self.springs[key] = { x = goal, v = 0 }
		return goal
	end
	local w = 2 * math.pi * TUNE.spring
	local z = TUNE.damping
	local steps = math.max(1, math.ceil(dt / (1 / 120)))
	local h = dt / steps
	for _ = 1, steps do
		local a = w * w * (goal - s.x) - 2 * z * w * s.v
		s.v += a * h
		s.x += s.v * h
	end
	return s.x
end

-- The right wing's joints in base space (studs) for the driving values each joint sees.
local function joints(self, D: number, p0, p1, p2, dt: number?)
	local T = TUNE
	local o0 = smooth(T.openShoulder[1], T.openShoulder[2], p0.open)
	local o1 = smooth(T.openElbow[1], T.openElbow[2], p1.open)
	local o2 = smooth(T.openWrist[1], T.openWrist[2], p2.open)
	local stroke = p0.stroke >= 0 and p0.stroke * T.strokeUp or p0.stroke * T.strokeDown
	local shoulder = lerp(T.shoulderFolded, T.shoulderSpread, o0) + stroke * o0 + p0.flex * T.flexShoulder + p0.sweep * T.sweepRaise
	local sweep = p0.sweep * T.sweepMax + (1 - o0) * T.foldSweep
	local tilt = p0.tilt * T.tiltMax + (1 - o0) * T.foldTilt
	local elbow = lerp(T.elbowFolded, T.elbowSpread, o1) + p1.wrist * T.wristFoldElbow * o1 + p1.flex * T.flexElbow
	local wrist = lerp(T.wristFolded, T.wristSpread, o2) + p2.wrist * T.wristFoldWrist * o2 + p2.flex * T.flexWrist
	elbow = spring(self, "elbow", elbow, dt)
	wrist = spring(self, "wrist", wrist, dt)
	local c0 = CFrame.new(T.root * D) * CFrame.Angles(0, -rad(sweep), 0) * CFrame.Angles(0, 0, rad(shoulder)) * CFrame.Angles(rad(tilt), 0, 0)
	local c1 = c0 * CFrame.new(T.humerus * D, 0, 0) * CFrame.Angles(0, 0, rad(elbow))
	local c2 = c1 * CFrame.new(T.forearm * D, 0, 0) * CFrame.Angles(0, 0, rad(wrist))
	return { c0, c1, c2 }, { T.humerus * D, T.forearm * D, T.hand * D }, { o0, o1, o2 }
end

local function compute(self, t: number, base: CFrame, diameter: number, now, dt: number?)
	local T = TUNE
	local size = math.clamp(now.size, 0, 1)
	local D = diameter * (self.light and T.lightScale or 1)
	local G = D * (0.05 + 0.95 * size) -- the wing's own scale as it grows out of the ball
	local p0 = sample(self, t, 0)
	local p1 = sample(self, t, T.lagElbow)
	local p2 = sample(self, t, T.lagWrist)
	-- the joints at the wing's own scale, rooted at full scale on the ball's side
	local bones, lengths = joints(self, G, p0, p1, p2, dt)
	local shift = T.root * (D - G)
	local n = #self.elements
	local cframes = self.cframes
	local sizes = {}
	for i, e in self.elements do
		local bone = bones[e.bone]
		local cf
		if e.kind == "edge" then
			local L = lengths[e.bone]
			cf = bone * CFrame.new(L / 2, 0, e.z * G)
			sizes[i] = Vector3.new(L * 1.08, T.edgeWidth * G, T.edgeThick * G)
		else
			local p = sample(self, t, e.lag)
			local open = e.bone == 1 and smooth(T.openShoulder[1], T.openShoulder[2], p.open)
				or e.bone == 2 and smooth(T.openElbow[1], T.openElbow[2], p.open)
				or smooth(T.openWrist[1], T.openWrist[2], p.open)
			local angle, twist = lerp(e.folded, e.spread, open), 0
			if e.kind == "primary" then
				local fanOpen = smooth(T.openFan[1], T.openFan[2], p.open) * math.clamp(p.fan, 0, 1) * (1 - 0.6 * p.flex)
				local x = (e.index - 1) / 9
				angle = lerp(lerp(e.folded, e.closed, open), e.spread, fanOpen) - p.part * T.partSpread * x * fanOpen
				angle = spring(self, "p" .. e.index, angle, dt)
				twist = p.part * T.partTwist * (0.3 + 0.7 * x) * fanOpen
			end
			local L = e.length * G
			cf = bone * CFrame.new(e.u * lengths[e.bone], 0, e.z * G) * CFrame.Angles(0, 0, rad(angle)) * CFrame.Angles(rad(twist), 0, 0)
				* CFrame.new(L * 0.46, 0, 0)
			sizes[i] = Vector3.new(L, e.width * G, T.thick * G)
		end
		cf = cf + shift
		cframes[i] = base * cf
		cframes[i + n] = base * mirror(cf)
	end
	-- sizes only when the scale changes
	local key = math.floor(G * 200 + 0.5)
	if key ~= self.sizeKey then
		self.sizeKey = key
		for i = 1, n do
			self.parts[i].Size = sizes[i]
			self.parts[i + n].Size = sizes[i]
		end
	end
	-- transparency: the whole wing's alpha, a part hidden for the lens, nothing while it has no size
	local alpha = math.clamp(now.alpha, 0, 1) * (size > 0.01 and 1 or 0)
	for i, part in self.parts do
		local tr = 1 - (1 - self.base[i]) * alpha
		if self.hidden[i] then
			tr = 1
		end
		tr = math.floor(tr * 50 + 0.5) / 50
		if self.shown[i] ~= tr then
			self.shown[i] = tr
			part.Transparency = tr
		end
	end
	if self.highlight then
		self.highlight.Enabled = alpha > 0.05
		self.highlight.OutlineTransparency = 1 - (1 - TUNE.edge) * alpha
	end
	workspace:BulkMoveTo(self.parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
end

function GloryWings:step(t: number, pose, base: CFrame, diameter: number)
	if self.dead then
		return
	end
	local now = full(pose)
	local last = self.lastT
	local dt = last and (t - last) or nil
	if dt and (dt < 0 or dt > 0.5) then
		-- a rewind or a jump: no lag across it
		self.history = {}
		self.springs = {}
		dt = nil
	end
	if dt == 0 and #self.history > 0 then
		dt = nil -- a held frame (a frozen clip): nothing moves
		self.history[#self.history].pose = now
	else
		table.insert(self.history, { t = t, pose = now })
	end
	while #self.history > 2 and self.history[2].t < t - 0.4 do
		table.remove(self.history, 1)
	end
	self.lastT = t
	compute(self, t, base, diameter, now, dt ~= 0 and dt or nil)
	self.hidden = {}
end

function GloryWings:snap(pose, base: CFrame, diameter: number)
	self.history = {}
	self.springs = {}
	self.lastT = nil
	self:step(0, pose, base, diameter)
	self.lastT = nil
end

-- Hide every part whose centre lies within `radius` of a line from the lens to one of `targets`, on
-- the lens's side of the target (applied by the next step).
function GloryWings:occlude(lens: Vector3, targets, radius: number)
	local hidden = {}
	for i, cf in self.cframes do
		local c = cf.Position
		for _, target in targets do
			local d = target - lens
			local len2 = d:Dot(d)
			if len2 > 1e-4 then
				local k = (c - lens):Dot(d) / len2
				if k > 0 and k < 0.98 then
					local reach = radius + self.parts[i].Size.X * 0.35
					if ((lens + d * k) - c).Magnitude < reach then
						hidden[i] = true
						break
					end
				end
			end
		end
	end
	self.hidden = hidden
end

-- Tips of the long feathers (world), for feathers that shake loose.
function GloryWings:tips(count: number?)
	local out = {}
	local n = #self.elements
	for i, e in self.elements do
		if e.kind == "primary" or e.kind == "secondary" then
			for _, j in { i, i + n } do
				local cf = self.cframes[j]
				if cf and self.shown[j] < 0.9 then
					table.insert(out, (cf * CFrame.new(self.parts[j].Size.X * 0.4, 0, 0)).Position)
				end
			end
		end
	end
	if count and #out > count then
		local picked = {}
		for _ = 1, count do
			table.insert(picked, table.remove(out, math.random(1, #out)))
		end
		return picked
	end
	return out
end

function GloryWings:destroy()
	self.dead = true
	self.model:Destroy()
end

-- The stroke for downstrokes starting at `starts` (frames: numbers, or { at = frame, amp = 0..1.3 }),
-- with the wing at `rest` between them: each downstroke is preceded by an upstroke into the top
-- (TUNE.up frames: the wrist folds, the primaries part), is TUNE.down frames long (closed, a shallow
-- arch), and is followed by an upstroke back to rest unless the next one follows at once.
function GloryWings.strokes(f: number, starts, rest: number?)
	local U, Dn = TUNE.up, TUNE.down
	rest = rest or 0
	local list = {}
	for _, s in starts do
		if type(s) == "table" then
			table.insert(list, { at = s.at, amp = s.amp or 1 })
		else
			table.insert(list, { at = s, amp = 1 })
		end
	end
	table.sort(list, function(a, b)
		return a.at < b.at
	end)
	-- an upstroke from `from` to `to` over [a, b]: the wrist folds and the primaries part on the way up
	local function up(from: number, to: number, a: number, b: number)
		local x = math.clamp((f - a) / math.max(1e-3, b - a), 0, 1)
		local rising = to > from and 1 or 0
		return { stroke = lerp(from, to, smooth(0, 1, x)), wrist = TUNE.upWrist * math.sin(math.pi * x) * rising,
			part = math.sin(math.pi * math.min(1, x * 1.15)) * rising }
	end
	for i, s in list do
		local prev = list[i - 1]
		-- where this beat's upstroke into the top starts: U frames before it, or at once after the
		-- previous downstroke if that ends later
		local upStart, from = s.at - U, rest
		if prev and prev.at + Dn + U > s.at - U then
			upStart, from = math.max(prev.at + Dn, s.at - U), -prev.amp
		end
		if f < upStart then
			if prev then
				-- the previous beat's recovery to rest
				return up(-prev.amp, rest, prev.at + Dn, prev.at + Dn + U)
			end
			return { stroke = rest, wrist = 0, part = 0 }
		elseif f < s.at then
			return up(from, s.amp, upStart, s.at)
		elseif f < s.at + Dn then
			local x = (f - s.at) / Dn
			local e = x < 0.5 and 2 * x * x or 1 - 2 * (1 - x) * (1 - x)
			return { stroke = lerp(s.amp, -s.amp, e), wrist = TUNE.archWrist, part = 0 }
		end
	end
	local last = list[#list]
	if not last then
		return { stroke = rest, wrist = 0, part = 0 }
	end
	return up(-last.amp, rest, last.at + Dn, last.at + Dn + U)
end

return GloryWings
