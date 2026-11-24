-- ShowAnim: an authored show-off move, performed.
--
-- A show is choreography written the way an animator blocks a shot: key poses at chosen moments,
-- on a few controls that say what the body is DOING rather than what each joint's angle is. Where
-- the hips are and how they are tilted, how the chest is turned on them, where the head looks,
-- where each foot is planted, and what the ball does. Hands are not keyed while they have the
-- ball: the ball is, and the hands go to it, so they meet it on any avatar. The chest, the head
-- and a free hand chase their keys through springs, which is where overlap and follow-through
-- come from: a key says where a thing is going, the spring decides how it gets there and how it
-- settles. Body.luau solves each frame for the avatar's own proportions.
--
-- ShowAnim shares its controls and their names with HussAnim, so a show hands its last pose
-- straight to the HUSS: a show-off ends in three real HUSSes, not in an imitation of them.
--
-- A show's data (Shows/*.luau, plain tables so the lab can reload them while it runs):
--   length     seconds, the move's length in Config
--   handover   seconds: from here on the HUSS has the body (the finishing beats are real taps)
--   impact     seconds: the big moment (the crowd's reaction is timed from it)
--   notice     seconds: when the crowd starts to watch
--   huss       { t1, t2, t3 }: the finishing beats
--   events     { { t, "name" }, ... }: effects and sounds, by name (Moves.luau gives them bodies)
--   springs    optional { pelvis = { speed, damping }, chest = ..., head = ..., hand = ... }
--   rows       { <control> = { { seconds, value [, ease [, step]] }, ... }, ... }: one row of keys per
--              control, like the rows of a dope sheet. Each control moves from its own previous key
--              to its own next one; to hold, repeat the value. (Always name the ease before a step.)
--   keys       the same keys written as poses instead: { { t = seconds, ease = "...", <control> =
--              value, ... }, ... }. A key only mentions what changes at it. Both may be used together.
--   hips   { x, drop, z }         studs on the reference body: x to the character's right, drop below standing, z behind
--   tilt   { pitch, yaw, roll }   the pelvis (pitch > 0 leans back, yaw > 0 turns left, roll > 0 tilts left)
--   chest  { pitch, yaw, roll }   on top of the pelvis
--   look   { pitch, yaw, roll }   where the head FACES, in the room: it holds that whatever the body does
--   level  0..1                   how firmly it holds it (default HussStyle.headLevel; 0 = the head just rides on the chest)
--   turn   radians                the whole body's heading, for spins. Hands and elbows turn with it; feet do not
--   stretch studs                 the spine longer (+) or shorter (-): stretch and squash
--   push   studs                  the head pushed forward on the neck
--   footR / footL  { x, z, yaw } | "stance"    sole centre and toe-out. A foot that moves between keys steps:
--   step   studs                  how high it lifts on the way to THIS key (0 = it slides)
--   heelR / heelL  radians        heel off the floor, pivoting on the toes
--   liftR / liftL  studs          the whole foot held off the floor (a tucked leg, a swinging one)
--   handR / handL  { out, down, front } | "stance"   where a FREE hand goes, from its own shoulder
--   elbowR / elbowL { out, up, back } | "stance"     which way that elbow points
--   ball   { hand = "R" | "L" [, at = { out, down, front }] }   in that hand (at the usual hold, or there)
--          { floor = { x, z } }                                 hitting the floor at that spot
--          { free = { x, y, z } }                               in the air at that point
--          { hip = { x, y, z } }                                in the air at that point from his hips,
--                                                               wherever they are: behind his back, round his waist
--          any of them may add arc = studs: extra height half-way to this key
--          a hand key may add under = true (the hand is beneath the ball: holding it up, not
--          dribbling it) and both = true (the other hand comes to the ball as well)
-- ease names how a control ARRIVES at the key: "inout", "out" (fast then soft), "in" (slow then
-- fast), "snap" (nearly at once), "linear".
--
-- A show is written with the ball starting in the right hand. If the performer has it in the left
-- when the show starts, the whole show is played as its mirror image.

local Body = require(script.Parent.Body)
local HussAnim = require(script.Parent.HussAnim)

local ShowAnim = {}
ShowAnim.__index = ShowAnim

local Y = Vector3.yAxis
local FORWARD = Vector3.new(0, 0, -1)
local sin, clamp, exp, sqrt, max = math.sin, math.clamp, math.exp, math.sqrt, math.max
local spring = HussAnim.spring

local START_BLEND = 0.16 -- seconds for the ball to get from wherever it was to where the show has it
local NECK_PITCH, NECK_YAW, NECK_ROLL = 0.8, 1.3, 0.5 -- as far as a head turns on its chest
local PELVIS_SPRING = { 44, 0.9 } -- the hips follow their keys closely: contacts are keyed against them
local REACH = 0.988 -- a leg is never straighter than this (of its full length)

local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local EASE = {
	linear = function(x: number)
		return x
	end,
	inout = smooth,
	out = function(x: number)
		return 1 - (1 - x) ^ 2.6
	end,
	["in"] = function(x: number)
		return x ^ 2.6
	end,
	snap = function(x: number)
		return 1 - (1 - x) ^ 5
	end,
	-- Gentler versions of "in" and "out", for the body's mass.
	accel = function(x: number)
		return x ^ 1.7
	end,
	decel = function(x: number)
		return 1 - (1 - x) ^ 1.7
	end,
}

local VECTORS = { "hips", "tilt", "chest", "look", "footR", "footL", "handR", "handL", "elbowR", "elbowL" }
local NUMBERS = { "turn", "stretch", "push", "level", "heelR", "heelL", "liftR", "liftL" }
-- The mirror image: left and right change places, and so does the sign of anything sideways.
local SWAP = { footR = "footL", footL = "footR", handR = "handL", handL = "handR", heelR = "heelL", heelL = "heelR", elbowR = "elbowL", elbowL = "elbowR", liftR = "liftL", liftL = "liftR" }
local FLIP = {
	hips = Vector3.new(-1, 1, 1),
	tilt = Vector3.new(1, -1, -1),
	chest = Vector3.new(1, -1, -1),
	look = Vector3.new(1, -1, -1),
	footR = Vector3.new(-1, 1, -1),
	footL = Vector3.new(-1, 1, -1),
}

-- Poses the HUSS owns, by name, so a show can start from and end on exactly what the HUSS does.
local function named(name: string, control: string, S): Vector3?
	if name ~= "stance" then
		return nil
	end
	if control == "footR" then
		return Vector3.new(S.feetApart, S.feetForward, -S.toeOut)
	elseif control == "footL" then
		return Vector3.new(-S.feetApart, S.feetForward, S.toeOut)
	elseif control == "handR" or control == "handL" then
		return Vector3.new(S.guardOut, S.guardDown, S.guardFront)
	elseif control == "elbowR" or control == "elbowL" then
		return Vector3.new(S.elbowOut, S.elbowUp, S.elbowBack)
	end
	return nil
end

-- Turns the keys into one track per control: { { t, value, ease, step }, ... }.
local function compile(data, mirror: boolean, S)
	local tracks = {}
	for _, name in VECTORS do
		tracks[name] = {}
	end
	for _, name in NUMBERS do
		tracks[name] = {}
	end
	local ball = {}
	local function add(key)
		local ease = EASE[key.ease or "inout"] or smooth
		for _, name in VECTORS do
			local v = key[name]
			if v ~= nil then
				local value = type(v) == "string" and named(v, name, S) or (type(v) == "table" and Vector3.new(v[1], v[2], v[3])) or nil
				if value then
					local target = name
					if mirror then
						value *= FLIP[name] or Vector3.one
						target = SWAP[name] or name
					end
					table.insert(tracks[target], { t = key.t, value = value, ease = ease, step = key.step })
				end
			end
		end
		for _, name in NUMBERS do
			local v = key[name]
			if v ~= nil then
				local target = name
				if mirror then
					target = SWAP[name] or name
					if name == "turn" then
						v = -v
					end
				end
				table.insert(tracks[target], { t = key.t, value = v, ease = ease })
			end
		end
		local b = key.ball
		if b then
			local hand = b.hand
			local side = mirror and -1 or 1
			if mirror and hand then
				hand = hand == "R" and "L" or "R"
			end
			table.insert(ball, {
				t = key.t,
				ease = ease,
				hand = hand,
				at = hand and b.at and Vector3.new(b.at[1], b.at[2], b.at[3]) or nil,
				floor = b.floor and Vector3.new(b.floor[1] * side, 0, b.floor[2]) or nil,
				free = b.free and Vector3.new(b.free[1] * side, b.free[2], b.free[3]) or nil,
				hip = b.hip and Vector3.new(b.hip[1] * side, b.hip[2], b.hip[3]) or nil,
				arc = b.arc,
				under = b.under == true,
				both = b.both == true,
			})
		end
	end
	for _, key in data.keys or {} do
		add(key)
	end
	-- The same thing written the other way round: one row per control.
	for name, row in data.rows or {} do
		for _, entry in row do
			add({ t = entry[1], [name] = entry[2], ease = entry[3], step = entry[4] })
		end
	end
	local function byTime(a, b)
		return a.t < b.t
	end
	for _, track in tracks do
		table.sort(track, byTime)
	end
	table.sort(ball, byTime)
	if #ball == 0 then
		ball[1] = { t = 0, ease = smooth, hand = mirror and "L" or "R" }
	end
	return tracks, ball
end

-- A control's value at time t; for a foot, also how far through its step it is and how high the step is.
local function sample(track, t: number)
	local n = #track
	if n == 0 then
		return nil, 0, 0
	end
	if t <= track[1].t then
		return track[1].value, 0, 0
	end
	for i = 1, n - 1 do
		local a, b = track[i], track[i + 1]
		if t < b.t then
			local s = (t - a.t) / (b.t - a.t)
			local value = a.value + (b.value - a.value) * b.ease(s)
			if typeof(a.value) ~= "Vector3" then
				return value, s, 0
			end
			local moved = (Vector3.new(b.value.X, b.value.Y, 0) - Vector3.new(a.value.X, a.value.Y, 0)).Magnitude
			return value, s, moved > 0.03 and (b.step or 0.3) or 0
		end
	end
	return track[n].value, 0, 0
end

-- mirror: play the show's mirror image (the performer has the ball in the left hand).
function ShowAnim.new(body, data, ballRadius: number, mirror: boolean?)
	local self = setmetatable({}, ShowAnim)
	self.body = body
	self.data = data
	self.radius = ballRadius
	self.mirror = mirror == true
	self.tracks, self.ballKeys = compile(data, self.mirror, HussAnim.style)
	self.value, self.speed = {}, {}
	self.hands = { R = { vel = Vector3.zero }, L = { vel = Vector3.zero } }
	self.ball = nil :: Vector3? -- root space
	self.ballFrom = nil :: Vector3?
	local last = self.ballKeys[#self.ballKeys]
	self.side = last.hand == "L" and -1 or 1 -- the hand that has the ball when the show is over
	self.heel = { R = 0, L = 0 }
	self.pose = {}
	self.nextEvent = 1
	self.ballIndex = 1
	self.fired = {} -- names of the events that fell due on this step
	self.bounced, self.caught = false, false
	self.bouncePoint = Vector3.zero
	return self
end

-- Starts from the pose a HUSS left the body in, instead of cutting to the show's first key.
function ShowAnim:takeFrom(anim)
	for name, value in anim.value do
		self.value[name], self.speed[name] = value, anim.speed[name]
	end
	for _, key in { "R", "L" } do
		local from = anim.hands[key]
		self.hands[key] = { pos = from.pos, vel = from.vel or Vector3.zero, dir = from.dir, locked = true }
	end
	self.ballFrom = anim.ball
end

-- Hands the body to the HUSS, exactly as it is: every spring keeps its position and its speed.
function ShowAnim:handTo(anim, clock: number)
	table.clear(anim.value)
	table.clear(anim.speed)
	for name, value in self.value do
		anim.value[name], anim.speed[name] = value, self.speed[name]
	end
	anim.value.heelR, anim.speed.heelR = self.heel.R, 0
	anim.value.heelL, anim.speed.heelL = self.heel.L, 0
	for _, key in { "R", "L" } do
		local from = self.hands[key]
		anim.hands[key] = { pos = from.pos, vel = from.vel or Vector3.zero, dir = from.dir }
	end
	anim.ball = self.ball
	anim.side = self.side
	anim.rep, anim.queued, anim.queuedBig = nil, false, false
	anim.lastStep = clock
	anim.sway = nil
end

local function channel(self, name: string, target, omega: number, zeta: number, dt: number)
	local value = self.value[name]
	if value == nil then
		self.value[name], self.speed[name] = target, target * 0
		return target
	end
	local speed
	value, speed = spring(value, self.speed[name], target, omega, zeta, dt)
	self.value[name], self.speed[name] = value, speed
	return value
end

-- Performs the show at time t (seconds from its start) and solves the body. Afterwards
--   self.body.out     holds the joints (Body:apply writes them)
--   self.ball         is where the ball is (root space)
--   self.fired        lists the events that fell due
--   self.bounced      is true if the ball hit the floor on this step, at self.bouncePoint
--   self.caught       is true if it landed in a hand
function ShowAnim:step(dt: number, t: number)
	local S = HussAnim.style
	local data = self.data
	local body = self.body
	local unit, reach, r = body.unit, body.reach, self.radius
	local tracks = self.tracks
	local springs = data.springs or {}
	dt = clamp(dt, 1 / 4000, 1 / 15)

	table.clear(self.fired)
	local events = data.events
	while events and self.nextEvent <= #events and events[self.nextEvent][1] <= t do
		table.insert(self.fired, events[self.nextEvent][2])
		self.nextEvent += 1
	end

	-- ---- the body's core ---------------------------------------------------------------------------
	local hips = sample(tracks.hips, t) or Vector3.zero
	local tilt = sample(tracks.tilt, t) or Vector3.zero
	local chestKey = sample(tracks.chest, t) or Vector3.zero
	local look = sample(tracks.look, t) or Vector3.zero
	local sp = springs.pelvis or PELVIS_SPRING
	local sc = springs.chest or S.springChest
	local sh = springs.head or S.springHead
	local px = channel(self, "px", hips.X * unit, sp[1], sp[2], dt)
	local py = channel(self, "py", -hips.Y * unit, sp[1], sp[2], dt)
	local pz = channel(self, "pz", hips.Z * unit, sp[1], sp[2], dt)
	local ppitch = channel(self, "ppitch", tilt.X, sp[1], sp[2], dt)
	local pyaw = channel(self, "pyaw", tilt.Y, sp[1], sp[2], dt)
	local proll = channel(self, "proll", tilt.Z, sp[1], sp[2], dt)
	local heading = sample(tracks.turn, t) or 0 -- as keyed: the feet are keyed against it
	local cpitch = channel(self, "cpitch", chestKey.X, sc[1], sc[2], dt)
	local cyaw = channel(self, "cyaw", chestKey.Y, sc[1], sc[2], dt)
	local croll = channel(self, "croll", chestKey.Z, sc[1], sc[2], dt)
	local squash = channel(self, "squash", (sample(tracks.stretch, t) or 0) * unit, S.springSquash[1], S.springSquash[2], dt)
	local thrust = channel(self, "thrust", (sample(tracks.push, t) or 0) * unit, S.springThrust[1], S.springThrust[2], dt)

	local pelvisRot = Body.rot(ppitch, heading + pyaw, proll)
	local chestRot = Body.rot(cpitch, cyaw, croll)
	-- The head faces where the show says, in the room. Seen from the chest it sits on, that is a
	-- turn the other way to everything the body is doing: the eyes stay on the crowd while the
	-- body works. It gets there late (a spring), and only as far as a neck goes: turn the body
	-- further and the head is dragged round, then whips ahead to find the crowd again.
	local want = (pelvisRot * chestRot):Inverse() * Body.rot(look.X, look.Y, look.Z)
	local wx, wy, wz = want:ToEulerAnglesYXZ()
	local level = sample(tracks.level, t) or S.headLevel
	local hpitch = channel(self, "hpitch", clamp(wx * level, -NECK_PITCH, NECK_PITCH), sh[1], sh[2], dt)
	local hyaw = channel(self, "hyaw", clamp(wy * level, -NECK_YAW, NECK_YAW), sh[1], sh[2], dt)
	local hroll = channel(self, "hroll", clamp(wz * level, -NECK_ROLL, NECK_ROLL), sh[1], sh[2], dt)

	local pose = self.pose
	pose.pelvis = Vector3.new(px, py, pz)
	pose.pelvisRot = pelvisRot
	pose.chestRot = chestRot
	pose.headRot = Body.rot(hpitch, hyaw, hroll)
	pose.chestLift, pose.headLift, pose.headPush = squash, squash * 0.8, thrust
	body:torso(pose)
	local facing = CFrame.Angles(0, heading, 0) -- hands, elbows and the ball's holds turn with the body

	-- ---- the ball ---------------------------------------------------------------------------------
	local function spot(side: number, v: Vector3): Vector3
		local shoulder = side > 0 and body.shoulderR or body.shoulderL
		return shoulder + facing * Vector3.new(side * v.X, -v.Y, -v.Z) * reach
	end
	local hold = Vector3.new(S.holdOut, S.holdDown, S.holdFront)
	local function place(key): Vector3
		if key.floor then
			return Vector3.new(key.floor.X * unit, r, key.floor.Z * unit)
		elseif key.free then
			return key.free * unit
		elseif key.hip then
			return body.pelvis.Position + facing * (key.hip * unit)
		end
		return spot(key.hand == "L" and -1 or 1, key.at or hold)
	end
	local keys = self.ballKeys
	local index = self.ballIndex
	self.bounced, self.caught = false, false
	while index < #keys and keys[index + 1].t <= t do
		index += 1
		local key, before = keys[index], keys[index - 1]
		if key.floor then
			self.bounced = true
			self.bouncePoint = place(key)
		elseif key.hand and before.hand ~= key.hand then
			self.caught = true
		end
	end
	self.ballIndex = index

	local a, b = keys[index], keys[index + 1]
	local ball: Vector3
	local owner: string? = nil -- the hand that has the ball
	local reaching: string? = nil -- the hand going to meet it
	local through: string? = nil -- the hand that has just let it go
	local reachTo: Vector3? = nil -- where the ball will be when the reaching hand gets it
	local reachK, pull = 0, 0
	local s = 0
	local floorSpot: Vector3? = nil
	local pushing = false
	local under, both = a.under, a.both
	if not b or t <= a.t then
		ball = place(a)
		owner = a.hand
	else
		under, both = b.under, b.both
		s = clamp((t - a.t) / (b.t - a.t), 0, 1)
		local from, to = place(a), place(b)
		local k = b.ease(s)
		if a.hand and b.floor then
			-- Pushed at the floor: it leaves the hand slowly and arrives fast.
			k = s ^ S.pushPower
			floorSpot = to
			pushing = true
			if s < S.releaseAt then
				owner = a.hand
			else
				through = a.hand
			end
			-- If the other hand is the one that will take it, it is already on its way.
			local after = keys[index + 2]
			if after and after.hand and after.hand ~= a.hand then
				reaching, reachTo, reachK = after.hand, place(after), s * 0.5
			end
		elseif a.floor and b.hand then
			-- Off the floor: fast at first, slowing into the hand.
			k = 1 - (1 - s) ^ S.risePower
			floorSpot = from
			reaching, reachTo = b.hand, to
			pull = smooth((s - 0.6) / 0.4)
			local before = keys[index - 1]
			if before and before.hand and before.hand ~= b.hand then
				reachK = 0.5 + s * 0.5
				if s < 0.5 then
					through = before.hand -- still following its push through
				end
			else
				reachK = 1 -- the hand that pushed it: straight back to meet it
			end
		elseif a.hand and b.hand then
			if a.hand == b.hand then
				owner = a.hand -- carried
			elseif s < 0.5 then
				owner, reaching, reachTo, reachK = a.hand, b.hand, to, 1
				pull = smooth(s / 0.5)
			else
				owner = b.hand
			end
		elseif a.hand then
			-- Thrown, or taken most of the way round his body before it is let go.
			if s < (b.hip and 0.6 or 0.2) then
				owner = a.hand
			end
		elseif b.hand then
			reaching, reachTo, reachK = b.hand, to, 1 -- caught out of the air
			pull = smooth((s - 0.5) / 0.5)
		end
		ball = from:Lerp(to, k)
		if b.arc then
			ball += Y * (b.arc * unit * 4 * s * (1 - s))
		end
	end
	if self.ballFrom and t < START_BLEND then
		ball = self.ballFrom:Lerp(ball, smooth(t / START_BLEND))
	end
	if ball.Y < r then
		ball = Vector3.new(ball.X, r, ball.Z)
	end
	self.ball = ball

	-- ---- the hands --------------------------------------------------------------------------------------
	local shand = springs.hand or S.springHand
	local turnRate = 1 - exp(-S.turnHand * dt)
	local guard = Vector3.new(S.guardOut, S.guardDown, S.guardFront)
	for _, key in { "R", "L" } do
		local sgn = key == "R" and 1 or -1
		local hand = self.hands[key]
		local gap = body.hand[key].Y / 2 + S.gripGap * r
		local shoulder = sgn > 0 and body.shoulderR or body.shoulderL
		local along = ball - shoulder
		-- From above and outside, bent towards the line of the arm so the wrist is not broken.
		local grip = (facing * Vector3.new(-sgn * S.gripIn, -S.gripDown, -S.gripFront).Unit * (1 - S.gripAlong) + (along.Magnitude > 0.1 and along.Unit or -Y) * S.gripAlong).Unit
		local restDir = facing * Vector3.new(-sgn * S.guardIn, -1, -S.guardFwd).Unit
		local free = spot(sgn, sample(tracks["hand" .. key], t) or guard)
		local attached, toward, target, pullNow = false, restDir, free, 0
		if owner == key and under then
			-- Holding it up: the hand is beneath the ball.
			attached = true
			toward = (facing * Vector3.new(-sgn * 0.12, 1, -0.08)).Unit
		elseif both and owner and owner ~= key then
			-- Two hands on it: this one comes in from its own side.
			toward = (facing * Vector3.new(-sgn, -0.25, -0.1)).Unit
			target = ball - toward * gap
		elseif owner == key then
			attached = true
			toward = grip
			if pushing and floorSpot then
				-- The hand turns into the push as it drives the ball down.
				local push = floorSpot - ball
				toward = push.Magnitude > 0.05 and grip:Lerp(push.Unit, s / S.releaseAt * 0.85).Unit or grip
			end
		elseif through == key and floorSpot then
			-- Straight down after the ball, then away to wherever this hand is going next.
			local down = floorSpot + facing * Vector3.new(sgn * S.followOut, S.followUp + r, S.followBack) * reach
			local k = pushing and 0 or smooth(s / 0.5)
			target = down:Lerp(free, k)
			toward = (floorSpot - shoulder).Unit:Lerp(restDir, k).Unit
		elseif reaching == key and reachTo then
			local k = smooth(reachK)
			target = free:Lerp(reachTo - grip * gap, k ^ 0.7)
			toward = restDir:Lerp(grip, k).Unit
			pullNow = pull
		end
		hand.dir = hand.dir and hand.dir:Lerp(toward, turnRate).Unit or toward
		local at = ball - hand.dir * gap
		if attached then
			if hand.pos and not hand.locked and (hand.pos - at).Magnitude > 0.1 then
				-- Given the ball before it has got to it: it closes in fast, it never teleports.
				local closer = hand.pos:Lerp(at, 1 - exp(-45 * dt))
				hand.vel = (closer - hand.pos) / dt
				hand.pos = closer
			else
				hand.vel = hand.pos and (at - hand.pos) / dt or Vector3.zero
				hand.pos = at
				hand.locked = true
			end
		else
			hand.locked = false
			local pos, vel = spring(hand.pos or target, hand.vel, target, shand[1], shand[2], dt)
			if pullNow > 0 then
				pos = pos:Lerp(at, pullNow)
			end
			hand.pos, hand.vel = pos, vel
		end
		pose["hand" .. key] = CFrame.new(hand.pos) * Body.aim(-Y, -Vector3.zAxis, hand.dir, facing * FORWARD)
		local elbow = sample(tracks["elbow" .. key], t)
		pose["pole" .. key] = facing * (elbow and Vector3.new(sgn * elbow.X, elbow.Y, elbow.Z) or Vector3.new(sgn * S.elbowOut, S.elbowUp, S.elbowBack))
		pose["relax" .. key] = attached and S.wristHold or S.wristFree
	end

	-- ---- the feet -----------------------------------------------------------------------------------------
	for _, key in { "R", "L" } do
		local sgn = key == "R" and 1 or -1
		local foot, progress, step = sample(tracks["foot" .. key], t)
		foot = foot or Vector3.new(sgn * S.feetApart, S.feetForward, -sgn * S.toeOut)
		local heel = sample(tracks["heel" .. key], t) or 0
		local lift = (step > 0 and sin(progress * math.pi) * step * unit or 0) + (sample(tracks["lift" .. key], t) or 0) * unit
		local x, z = foot.X * unit, foot.Y * unit
		local frame = body:footFrame(key, x, z, foot.Z, heel, lift)
		-- A leg is only so long. A foot keyed further from its hip than that is dragged in along the
		-- floor (and, if the hips are simply too high, comes off it), instead of the leg stretching.
		local ankleKey = key == "R" and "ra" or "la"
		local hip = (body.pelvis * body.c0[key == "R" and "rh" or "lh"]).Position
		local leg = body.legs[key]
		local longest = (leg.l1 + leg.l2) * REACH
		local d = (frame * body.c1[ankleKey]).Position - hip
		if d.Magnitude > longest then
			local flat = Vector3.new(d.X, 0, d.Z)
			local far = flat.Magnitude
			local can = sqrt(max(longest * longest - d.Y * d.Y, 0))
			if far > 1e-3 and can < far then
				local pullIn = flat / far * (far - can)
				x, z = x - pullIn.X, z - pullIn.Z
			end
			if -d.Y > longest then
				lift += -d.Y - longest
			end
			frame = body:footFrame(key, x, z, foot.Z, heel, lift)
		end
		pose["foot" .. key] = frame
		pose["knee" .. key] = CFrame.Angles(0, foot.Z, 0) * Vector3.new(sgn * S.kneeOut, 0, -1)
		self.heel[key] = heel
	end

	body:solve(pose)
end

return ShowAnim
