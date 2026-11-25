-- HussAnim: the HUSS, performed.
--
-- The meme this game comes from is a character crossing a basketball over, hand to hand, low and
-- fast, breathing out hard on every dribble. So one tap is one crossover. The ball is the lead:
-- its path is worked out first, the hands go to it (so they meet it on any avatar), and the body
-- throws its weight after it. Nothing here is a recorded clip. A tap can come at any moment and
-- at any speed, so the body is driven towards poses by springs: tap slowly and every pose lands
-- and settles with its overshoot; hold the button and the springs never catch up, which is what
-- makes it look frantic instead of looking like a slow animation played fast.
--
-- Every number is in HussStyle.luau. Poses are solved by Body.luau.

local Body = require(script.Parent.Body)

local HussAnim = {}
HussAnim.__index = HussAnim

HussAnim.style = require(script.Parent.HussStyle)
HussAnim.scrub = nil -- lab: { u = 0..1, from = 1 or -1, big = boolean } freezes every performer mid-rep
HussAnim.timeScale = 1 -- lab: below 1 plays everything in slow motion, to look at the in-betweens

local Y = Vector3.yAxis
local FORWARD = Vector3.new(0, 0, -1)
local exp, sin, cos, sqrt, clamp, max, min = math.exp, math.sin, math.cos, math.sqrt, math.clamp, math.max, math.min

local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- A damped spring, stepped exactly, so it behaves the same at any frame rate. Works on numbers
-- and on Vector3s. omega = how fast, zeta = damping (below 1 it overshoots).
local function spring(pos, vel, target, omega: number, zeta: number, dt: number)
	if omega <= 0 then
		return target, vel * 0
	end
	local offset = pos - target
	if zeta < 0.999 then
		local wd = omega * sqrt(1 - zeta * zeta)
		local decay = exp(-zeta * omega * dt)
		local c, s = cos(wd * dt), sin(wd * dt)
		local b = (vel + offset * (zeta * omega)) / wd
		return target + (offset * c + b * s) * decay, ((b * wd - offset * (zeta * omega)) * c - (offset * wd + b * (zeta * omega)) * s) * decay
	end
	local decay = exp(-omega * dt)
	local b = vel + offset * omega
	local now = offset + b * dt
	return target + now * decay, (b - now * omega) * decay
end
HussAnim.spring = spring

function HussAnim.new(body, ballRadius: number)
	local self = setmetatable({}, HussAnim)
	self.body = body
	self.radius = ballRadius
	self.side = 1 -- +1: the ball is in (or on its way from) the right hand
	self.rep = nil
	self.queued, self.queuedBig = false, false
	self.lastTap = -100
	self.lastStep = -100
	self.rate = 1 -- time runs this much faster or slower for this performer (a show-off played in slow motion)
	self.primed = false
	self.interval = 0.36
	self.heat = 0 -- exertion, 0..1
	self.breath = 0
	self.value, self.speed = {}, {} -- spring channels
	self.hands = { R = { vel = Vector3.zero }, L = { vel = Vector3.zero } }
	self.ball = nil :: Vector3? -- root space
	self.bounced, self.caught = false, false -- true on the frame it happens
	self.bigBounce = false
	self.pose = {}
	self.random = Random.new()
	return self
end

function HussAnim:start(big: boolean)
	local S = HussAnim.style
	if self.rep then
		self.side = -self.rep.from -- that one is in the other hand already
	end
	self.rep = {
		from = self.side,
		u = 0,
		length = clamp(self.interval * S.repOfInterval, S.repMin, S.repMax),
		big = big,
		hold = big and S.bigHold or 0,
		start = self.ball,
		-- No two reps quite alike.
		vary = 1 + (self.random:NextNumber() - 0.5) * 2 * S.vary,
	}
end

-- Says how far apart the next taps will come (seconds), before the first of them: a show-off
-- knows its finishing beats in advance, so the first one is already as quick as the rest.
function HussAnim:expect(interval: number)
	self.interval = interval
	self.primed = true
end

-- One tap. `clock` is os.clock().
function HussAnim:tap(big: boolean, clock: number)
	local S = HussAnim.style
	local gap = (clock - self.lastTap) * HussAnim.timeScale * self.rate
	self.lastTap = clock
	if self.primed then
		self.primed = false
	elseif gap < 1.2 then
		self.interval += (gap - self.interval) * 0.6
	else
		self.interval = S.repMax / S.repOfInterval
	end
	self.heat = min(1, self.heat + S.heatPerTap)
	local rep = self.rep
	if rep and rep.u < S.catchAt then
		-- The ball is still on its way across: this tap is the next rep, the moment it lands.
		self.queued = true
		self.queuedBig = self.queuedBig or big
		rep.length = clamp(self.interval * S.repOfInterval, S.repMin, rep.length)
	else
		self:start(big)
		-- It began now, between frames: its first step counts only the time since (see step), so the
		-- ball meets the floor when `untilFloor` says, not a frame early.
		self.rep.began = clock
	end
end

-- Seconds until the ball of the latest tap meets the floor, from where the performance is now; nil
-- if no ball is on its way down. A tap that came while the last ball was still crossing waits for
-- that catch first (see `tap`). HussFeel lands the voice on this.
function HussAnim:untilFloor(): number?
	local S = HussAnim.style
	local rep = self.rep
	if not rep then
		return nil
	end
	local speed = HussAnim.timeScale * self.rate
	if self.queued then
		local nextLength = clamp(self.interval * S.repOfInterval, S.repMin, S.repMax)
		return (math.max(0, S.catchAt - rep.u) * rep.length + S.floorAt * nextLength) / speed
	end
	if rep.bounced or rep.u >= S.floorAt then
		return nil
	end
	return (S.floorAt - rep.u) * rep.length / speed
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

--[[ Advances the performance and solves the body. Returns nothing; afterwards
	self.body.out   holds the joint transforms (Body:apply writes them)
	self.ball       is where the ball is, in root space
	self.bounced    is true on the frame the ball hits the floor (self.bigBounce if it was the big one)
options.walking   0..1: how much the legs and hips belong to the walk animation instead of us
options.hips      the hips' current Transform from that animation (needed when walking > 0) ]]
function HussAnim:step(dt: number, clock: number, options)
	local S = HussAnim.style
	local body = self.body
	local unit, reach, r = body.unit, body.reach, self.radius
	dt = clamp(dt, 1 / 240, 1 / 15) * HussAnim.timeScale * self.rate
	if clock - self.lastStep > 0.5 then
		self.queued, self.queuedBig = false, false
		table.clear(self.value) -- stale: start from the pose itself instead of springing in from an old one
		self.hands.R.pos, self.hands.L.pos = nil, nil
		self.ball = nil
		self.rep = self.rep and self.rep.u == 0 and self.rep or nil
	end
	self.lastStep = clock
	self.bounced, self.caught = false, false

	-- ---- time -------------------------------------------------------------------------------------
	local rep = self.rep
	local scrub = HussAnim.scrub
	if scrub then
		self.queued, self.queuedBig = false, false
		if not rep or rep.from ~= scrub.from or rep.big ~= scrub.big or not rep.scrubbed then
			self.side = scrub.from
			self.rep, self.ball = nil, nil
			self.rep = { from = scrub.from, u = 0, length = 0.3, big = scrub.big, hold = 0, scrubbed = true, bounced = true, caught = true }
			rep = self.rep
		end
		rep.u = scrub.u
		if scrub.u < S.floorAt * S.releaseAt then
			rep.letGo = nil
		end
	elseif rep and rep.scrubbed then
		self.rep, rep = nil, nil
	elseif rep then
		local advance = dt
		if rep.began then
			-- A rep begun between frames has only run since its tap, not the whole frame.
			advance = min(dt, max(0, clock - rep.began) * HussAnim.timeScale * self.rate)
			rep.began = nil
		end
		local u = rep.u + advance / rep.length
		if rep.hold > 0 and rep.u <= S.floorAt and u >= S.floorAt then
			u = S.floorAt -- the big one sits on the floor for a moment
			rep.hold -= dt
		end
		if not rep.bounced and u >= S.floorAt then
			rep.bounced = true
			self.bounced, self.bigBounce = true, rep.big
		end
		if not rep.caught and u >= S.catchAt then
			rep.caught = true
			self.caught = true
			if self.queued then
				local big = self.queuedBig
				self.queued, self.queuedBig = false, false
				rep.u = u
				self:start(big)
				rep, u = self.rep, 0
			end
		end
		if u >= 1 then
			self.side = -rep.from
			self.rep, rep = nil, nil
		else
			rep.u = u
		end
	end
	self.heat = max(0, self.heat - S.heatCool * dt)
	self.breath += dt * (S.breathRate + S.breathRateHot * self.heat) * math.pi * 2

	-- ---- where the weight is, and how hard the pound is right now -----------------------------------
	local from = rep and rep.from or self.side
	local u = rep and rep.u or 0
	local big = rep ~= nil and rep.big
	local lat, pound, hop = self.side, 0, 0 -- lat: +1 = weight on the right foot
	if rep then
		lat = from * (1 - 2 * smooth(u / S.shiftBy))
		local h = u / S.floorAt
		if h < 1 then
			if big then
				-- Up off the floor first, then all the way down with the ball.
				pound = h < 0.4 and -0.28 * sin(h / 0.4 * math.pi) or ((h - 0.4) / 0.6) ^ 1.4
				hop = sin(h * math.pi) ^ 0.8
			else
				pound = h ^ 1.5
			end
		else
			pound = 1 - smooth((u - S.floorAt) / (S.riseBy - S.floorAt))
		end
	end
	local down = max(pound, 0)
	-- The body bounces with the ball: down with the pound, and UP a little past where it stands as
	-- the ball comes into the hand.
	local pop = 0
	if rep and u > S.catchAt then
		pop = sin((u - S.catchAt) / (1 - S.catchAt) * math.pi)
	end
	local vary = rep and rep.vary or 1
	local heat = self.heat
	-- Nobody throws their whole weight across five times a second. The faster the tapping, the
	-- more the body holds its ground and lets the hands do the work, and the big one, which still
	-- gets everything, becomes the beat: small, small, BIG.
	local calm = rep and clamp((rep.length - S.repMin) / (S.repMax - S.repMin), 0, 1) or 1
	local sway = S.fastSway + (1 - S.fastSway) * calm
	local sink = S.fastDip + (1 - S.fastDip) * calm
	if big then
		sway, sink = min(1, sway * S.bigSway), 1
	end
	self.sway = self.sway and self.sway + (sway - self.sway) * min(1, dt * 14) or sway
	sway = self.sway
	lat *= sway
	local heave = sin(self.breath) * S.breath * (0.3 + 0.7 * self.heat) * (rep and 0.3 or 1)

	-- ---- the body's core, through springs ---------------------------------------------------------------
	local wp, zp = S.springPelvis[1], S.springPelvis[2]
	local wc, zc = S.springChest[1], S.springChest[2]
	local wh, zh = S.springHead[1], S.springHead[2]
	local dipScale = big and S.bigDip or 1
	local px = channel(self, "px", lat * S.shift * (1 + S.hotSway * heat) * unit, wp, zp, dt)
	local py = channel(self, "py", -(S.drop + S.hotDrop * heat + S.dip * dipScale * vary * sink * pound - S.pop * sink * pop - sin(self.breath) * S.bob * (rep and 0 or 1)) * unit, wp, zp, dt)
	local pz = channel(self, "pz", (S.back - S.surge * down) * unit, wp, zp, dt)
	local ppitch = channel(self, "ppitch", S.pelvisPitch - S.pelvisCrunch * down, wp, zp, dt)
	local pyaw = channel(self, "pyaw", -lat * S.pelvisYaw, wp, zp, dt)
	local proll = channel(self, "proll", -lat * S.pelvisRoll, wp, zp, dt)
	local cpitch = channel(self, "cpitch", S.chestPitch - S.hotLean * heat - S.crunch * (big and S.bigCrunch or 1) * vary * down + S.popChest * pop + heave, wc, zc, dt)
	local cyaw = channel(self, "cyaw", -lat * S.chestYaw + from * S.driveYaw * down, wc, zc, dt)
	local croll = channel(self, "croll", -lat * S.chestRoll * (1 + S.hotSway * heat), wc, zc, dt)
	-- The head takes most of the lean back out (the eyes stay on the target) and nods with the breath.
	local hpitch = channel(self, "hpitch", -(ppitch + cpitch) * S.headLevel - S.nod * (big and S.bigNod or 1) * down, wh, zh, dt)
	local hyaw = channel(self, "hyaw", -(pyaw + cyaw) * S.headLevel, wh, zh, dt)
	local hroll = channel(self, "hroll", -(proll + croll) * S.headLevel, wh, zh, dt)
	local squash = channel(self, "squash", -S.squash * (big and S.bigSquash or 1) * down * unit, S.springSquash[1], S.springSquash[2], dt)
	local heelR = channel(self, "heelR", S.heel * clamp(-lat, 0, 1) * (1 - down), S.springHeel[1], S.springHeel[2], dt)
	local heelL = channel(self, "heelL", S.heel * clamp(lat, 0, 1) * (1 - down), S.springHeel[1], S.springHeel[2], dt)

	local pose = self.pose
	local walking = options and options.walking or 0
	if walking > 0 and options.hips then
		-- Walking: the hips and legs are the walk animation's; we ride on top from the waist up.
		local hips: CFrame = options.hips
		pose.pelvis = Vector3.new(px, py, pz):Lerp(hips.Position, walking)
		pose.pelvisRot = Body.rot(ppitch, pyaw, proll):Lerp(hips.Rotation, walking)
	else
		pose.pelvis = Vector3.new(px, py, pz)
		pose.pelvisRot = Body.rot(ppitch, pyaw, proll)
	end
	pose.chestRot = Body.rot(cpitch, cyaw, croll)
	pose.headRot = Body.rot(hpitch, hyaw, hroll)
	pose.chestLift = squash
	pose.headLift = squash * 0.8
	-- The breath out: the head punches forward, like a boxer's on a jab.
	pose.headPush = channel(self, "thrust", S.thrust * (big and S.bigNod or 1) * down * unit, S.springThrust[1], S.springThrust[2], dt)
	body:torso(pose)

	-- ---- the ball ----------------------------------------------------------------------------------------
	local function spot(side: number, out: number, drop: number, front: number): Vector3
		local shoulder = side > 0 and body.shoulderR or body.shoulderL
		return shoulder + Vector3.new(side * out, -drop, -front) * reach
	end
	local floor = Vector3.new(-from * S.floorAcross * unit, r, -S.floorFront * unit)
	local ball: Vector3
	local catch: Vector3? = nil
	if rep then
		catch = spot(-from, S.catchOut, S.catchDown - (big and S.bigCatchLift or 0), S.catchFront)
		if u < S.floorAt then
			ball = (rep.start or spot(from, S.holdOut, S.holdDown, S.holdFront)):Lerp(floor, (u / S.floorAt) ^ S.pushPower)
		elseif u < S.catchAt then
			local k = (u - S.floorAt) / (S.catchAt - S.floorAt)
			ball = floor:Lerp(catch, 1 - (1 - k) ^ S.risePower)
		else
			ball = catch:Lerp(spot(-from, S.holdOut, S.holdDown, S.holdFront), smooth((u - S.catchAt) / (1 - S.catchAt)))
		end
	else
		ball = spot(self.side, S.holdOut, S.holdDown, S.holdFront)
	end
	if ball.Y < r then
		ball = Vector3.new(ball.X, r, ball.Z)
	end
	self.ball = ball
	if rep and not rep.start then
		rep.start = ball
	end

	-- ---- the hands ---------------------------------------------------------------------------------------------
	local wHand, zHand = S.springHand[1], S.springHand[2]
	local turn = 1 - exp(-S.turnHand * dt)
	local release = S.floorAt * S.releaseAt
	for _, key in { "R", "L" } do
		local s = key == "R" and 1 or -1
		local hand = self.hands[key]
		local gap = body.hand[key].Y / 2 + S.gripGap * r
		local shoulder = s > 0 and body.shoulderR or body.shoulderL
		local along = ball - shoulder
		-- From above and outside, bent towards the line of the arm so the wrist is not broken.
		local grip = (Vector3.new(-s * S.gripIn, -S.gripDown, -S.gripFront).Unit * (1 - S.gripAlong) + (along.Magnitude > 0.1 and along.Unit or -Y) * S.gripAlong).Unit
		local guardDir = Vector3.new(-s * S.guardIn, -1, -S.guardFwd).Unit
		local guard = spot(s, S.guardOut, S.guardDown + sin(self.breath) * 0.05 * self.heat, S.guardFront)
		local attached, toward, target, pull = false, guardDir, guard, 0
		if rep then
			if s == from then
				if u < release then
					-- Pushing: the hand turns into the push as it drives the ball down.
					attached = true
					local push = floor - ball
					toward = push.Magnitude > 0.05 and grip:Lerp(push.Unit, (u / release) * 0.85).Unit or grip
				else
					-- Let go: carry on down the same line, then back out wide.
					if not rep.letGo then
						rep.letGo = hand.pos or guard
						local push = floor - ball
						rep.letGoDir = push.Magnitude > 0.05 and push.Unit or -Y
					end
					-- The hand stays with the push until the ball has bounced, then whips back out.
					local k = smooth((u - S.followUntil) / (0.97 - S.followUntil))
					-- All the way down after the ball: a straight arm pointing at the spot it hit.
					local through = floor + Vector3.new(s * S.followOut, S.followUp + r, S.followBack) * reach
					target = through:Lerp(guard, k)
					toward = rep.letGoDir:Lerp(guardDir, k).Unit
				end
			else
				if u >= S.catchAt then
					attached, toward = true, grip
				else
					-- Reaching in for it. By the catch the hand is exactly on the ball: `pull` hauls it
					-- off its spring and onto the ball over the last stretch.
					local k = smooth(u / S.catchAt)
					target = guard:Lerp((catch :: Vector3) - grip * gap, k ^ 0.7)
					toward = guardDir:Lerp(grip, k).Unit
					pull = smooth((u / S.catchAt - 0.6) / 0.4)
				end
			end
		elseif s == self.side then
			attached, toward = true, grip
		end
		hand.dir = hand.dir and hand.dir:Lerp(toward, turn).Unit or toward
		if attached then
			local at = ball - hand.dir * gap
			hand.vel = hand.pos and (at - hand.pos) / dt or Vector3.zero
			hand.pos = at
		else
			local at, vel = spring(hand.pos or target, hand.vel, target, wHand, zHand, dt)
			if pull > 0 then
				at = at:Lerp(ball - hand.dir * gap, pull)
			end
			hand.pos, hand.vel = at, vel
		end
		pose["hand" .. key] = CFrame.new(hand.pos) * Body.aim(-Y, -Vector3.zAxis, hand.dir, FORWARD)
		pose["pole" .. key] = Vector3.new(s * S.elbowOut, S.elbowUp, S.elbowBack)
		pose["relax" .. key] = attached and S.wristHold or S.wristFree
	end

	-- ---- the feet ------------------------------------------------------------------------------------------------
	local apart = (S.feetApart + (big and S.bigWide * down or 0)) * unit
	local lift = hop * S.hop * unit
	pose.footR = body:footFrame("R", apart, S.feetForward * unit, -S.toeOut, heelR, lift)
	pose.footL = body:footFrame("L", -apart, S.feetForward * unit, S.toeOut, heelL, lift)
	pose.kneeR = CFrame.Angles(0, -S.toeOut, 0) * Vector3.new(S.kneeOut, 0, -1)
	pose.kneeL = CFrame.Angles(0, S.toeOut, 0) * Vector3.new(-S.kneeOut, 0, -1)

	body:solve(pose)
end

return HussAnim
