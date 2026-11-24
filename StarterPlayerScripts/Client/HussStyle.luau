-- HussStyle: every number that shapes the HUSS, in one table. HussAnim.luau is the performer;
-- this is the performance. Nothing in here affects gameplay: it is how a tap LOOKS.
--
-- Lengths are studs on the reference body (a default blocky R15) and are scaled to each avatar.
-- Angles are radians. pitch > 0 leans back, yaw > 0 turns to the character's left, roll > 0
-- tilts to its left. "side" is +1 when the ball is in the right hand and -1 in the left, so
-- anything multiplied by it mirrors.
--
-- The lab reloads this file into a running playtest (lab command: reload), so a number can be
-- changed and seen again in a second or two.
--
-- THE REP. One tap is one crossover: the ball is pounded from the hand that has it, hits the
-- floor between the feet and is snatched by the other hand. The body's weight goes with it.
--   0 .. floorAt     the push: hips drop, chest crunches, the hand drives the ball down
--   floorAt          the ball hits the floor (sound, dust); on the big one, a stomp and a hold
--   floorAt..catchAt the ball comes up into the other hand, which has reached in to meet it
--   catchAt .. 1     the carry: the hand rides up with the ball to the hold position
-- Times are fractions of the rep's length, which follows how fast the player is tapping.

return {
	-- ---- tempo ------------------------------------------------------------------------------
	repMin = 0.17, -- seconds: the shortest a rep may be, however fast the tapping
	repMax = 0.34, -- and the longest, for a single unhurried tap
	repOfInterval = 0.94, -- a rep lasts this much of the gap between the last two taps
	floorAt = 0.30,
	catchAt = 0.64,
	releaseAt = 0.72, -- the pushing hand lets go this far along the way to the floor
	shiftBy = 0.85, -- the hips have finished crossing by here
	riseBy = 0.92, -- and the body is back up from its dip by here
	pushPower = 1.7, -- >1: the ball speeds up all the way into the floor
	risePower = 1.6, -- >1: and slows as it comes up into the hand

	-- ---- the stance ---------------------------------------------------------------------------
	drop = 0.36, -- how far the hips sit below standing
	back = 0.16, -- hips pushed back, so the weight stays over the feet with the chest forward
	feetApart = 1.14, -- each sole's centre from the middle
	feetForward = -0.05,
	toeOut = 0.34,
	kneeOut = 0.45, -- knees track outward over the toes
	pelvisPitch = -0.12,
	chestPitch = -0.20,
	headLevel = 0.82, -- how much of the body's lean and tilt the head takes back out: eyes stay up

	-- ---- weight on one side (holding the ball there) --------------------------------------------
	shift = 0.46, -- hips over the ball-side foot
	pelvisYaw = 0.10, -- opening towards the ball
	pelvisRoll = 0.07, -- the ball-side hip sinks
	chestYaw = 0.16,
	chestRoll = 0.24, -- the ball-side shoulder dips over the ball
	heel = 0.42, -- the far heel comes off the floor

	-- ---- the pound ---------------------------------------------------------------------------------
	dip = 0.26, -- extra drop of the hips as the ball goes down
	pop = 0.09, -- and how far they bounce back up past standing as it is caught
	popChest = 0.05, -- the chest opens with it
	vary = 0.14, -- each rep is this much bigger or smaller than the last, at random
	surge = 0.10, -- and forward
	pelvisCrunch = 0.03,
	crunch = 0.11, -- the chest folds over the ball
	driveYaw = 0.24, -- the pushing shoulder drives forward and across
	nod = 0.14, -- the head dips with the breath out
	thrust = 0.20, -- and punches forward (studs)
	squash = 0.07, -- chest and head sink into the body on the pound (studs)

	-- ---- at speed ----------------------------------------------------------------------------------------
	-- With the button held the reps are as short as they get. The body then keeps this much of its
	-- side-to-side and of its dip, so the hands blur and the body holds; the big one keeps it all.
	fastSway = 0.38,
	fastDip = 0.50,
	bigSway = 1.7,

	-- ---- the big one (every third) -------------------------------------------------------------------
	bigDip = 2.3, -- multipliers on the pound
	bigCrunch = 1.8,
	bigNod = 1.5,
	bigSquash = 2.2,
	bigHold = 0.05, -- seconds held at the bottom: the hit has to register
	hop = 0.26, -- the feet leave the floor before it and stomp with it
	bigWide = 0.16, -- and land wider
	bigCatchLift = 0.55, -- the ball comes up higher into the hand afterwards

	-- ---- the ball -----------------------------------------------------------------------------------
	-- Where it is held: from the shoulder of the hand that has it (x is outward).
	holdOut = 0.92,
	holdDown = 1.52,
	holdFront = 0.50,
	-- Where it is caught, lower and further in: same origin.
	catchOut = 0.55,
	catchDown = 2.05,
	catchFront = 0.62,
	-- Where it hits the floor (root space; across is towards the catching side).
	floorAcross = 0.10,
	floorFront = 1.00,
	-- The hand reaches for the ball from above and outside: a direction from hand to ball.
	gripIn = 0.50,
	gripDown = 0.82,
	gripFront = 0.12,
	gripAlong = 0.35, -- how much of that gives way to the line from shoulder to ball
	gripGap = 0.82, -- hand centre to ball centre, in ball radii, on top of half the hand
	wristHold = 0.25, -- how far a hand on the ball straightens towards its forearm (0..1)
	wristFree = 0.85, -- and a free hand
	-- After letting go the pushing hand follows the ball down to here (from the floor spot: out to
	-- its own side, up, back towards the body), holds until followUntil, then whips back out wide.
	followOut = 0.30,
	followUp = 0.55,
	followBack = 0.25,
	followUntil = 0.44,

	-- ---- the free hand ----------------------------------------------------------------------------------
	-- Out wide and ready: from its shoulder (x is outward).
	guardOut = 1.22,
	guardDown = 1.30,
	guardFront = 0.30,
	guardIn = 0.22, -- which way that hand points: mostly down, a little in and forward
	guardFwd = 0.40,
	elbowOut = 0.80, -- where elbows point: out and back, a little up
	elbowUp = 0.12,
	elbowBack = 0.75,

	-- ---- breath ----------------------------------------------------------------------------------------
	breath = 0.045, -- chest heave between reps (radians), at full exertion
	bob = 0.03, -- and the hips riding it
	breathRate = 1.5, -- breaths a second at rest
	breathRateHot = 1.3, -- more when worked up
	heatPerTap = 0.10, -- exertion builds with taps
	heatCool = 0.22, -- and fades (per second)
	-- Worked up, the whole stance changes: lower, further over the ball, swaying wider.
	hotDrop = 0.16,
	hotLean = 0.08,
	hotSway = 0.18,

	-- ---- springs: { how fast (radians a second), damping (1 = no overshoot) } --------------------------
	-- Lower damping means more overshoot and follow-through. A speed of 0 means no spring at all.
	springPelvis = { 30, 0.80 },
	springChest = { 26, 0.55 },
	springHead = { 21, 0.48 },
	springThrust = { 40, 0.50 },
	springSquash = { 34, 0.42 },
	springHeel = { 24, 0.85 },
	springHand = { 30, 0.62 }, -- the free hand
	turnHand = 26, -- how quickly a hand re-aims (per second)
}
