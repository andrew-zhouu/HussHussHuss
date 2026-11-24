-- BASIC CROSSOVER, as choreography for ShowAnim (see ShowAnim.luau for what every control means).
--
-- The first show-off anyone does, so it is a real basketball move, played big. The poses and their
-- order come from a street-ball crossover watched frame by frame (see the vault's Animation
-- References): he hesitates TALL with the ball up by his shoulder, drops into a deep wide lunge
-- towards the side he is selling with the ball hung out at arm's length, sinks further, then the
-- ball is whipped across under him as he passes low through the middle, he catches it low on the
-- other side and RISES into a long diagonal lean, one line from the trailing toe to the ball, and
-- glides out on it. High, low and wide one way, low the other way, high again: the contrast is
-- the move. Time is spent on the poses and nearly none on the travel between them.
-- Then he stands up as if nothing happened, breathes in, and HUSSes three times.
--
-- Written with the ball starting in the right hand: he sells right and goes left.
-- Distances are studs on the reference body; ShowAnim scales them to the avatar.

local POUND = 0.14 -- one hard dribble to say something is coming
local TOP = 0.38 -- the hesitation: tall, ball up
local SELL = 0.70 -- deep in the lunge to the right
local GO = 1.00 -- the ball leaves the hand
local FLOOR = 1.09 -- it crosses under him
local CATCH = 1.24 -- the other hand has it: the big moment
local LEAN = 1.58 -- up into the long diagonal
local BACK = 1.92 -- he starts back
local UP = 2.20 -- standing, breathing in
local SET = 2.30 -- drops into the stance
local HAND = 2.40 -- the HUSS takes over

-- Feet: { right of the mark, behind it, toe-out }.
local RIGHT_OUT = { 2.25, -0.25, -0.60 } -- the lunge foot, far out
local LEFT_BACK = { -0.80, 0.05, 0.15 } -- the other one, left behind on its toe
local LEFT_OUT = { -2.40, -0.25, 0.55 } -- where the left foot lands on the far side
local RIGHT_DRAG = { 0.80, 0.05, -0.10 } -- the right foot trailing as he catches...
local RIGHT_TOE = { 0.00, 0.05, -0.05 } -- ...and dragged in under the long lean
local RIGHT_HOME = { 0.55, 0.00, -0.12 }
local LEFT_HOME = { -0.55, 0.00, 0.12 }

-- The ball in a hand: { out from the shoulder, below it, in front }.
local HIGH = { 1.05, 0.55, 0.45 } -- up by the right shoulder
local HUNG = { 1.55, 0.70, 0.25 } -- at the end of a straight right arm
local PUSHED = { 1.45, 1.20, 0.35 } -- lower, loading the snap
local LOW = { 0.80, 1.72, 0.50 } -- caught low on the left
local FAR = { 1.50, 0.55, 0.20 } -- carried out to the end of a straight left arm
local HIP = { 0.60, 1.42, 0.20 } -- tucked on the left hip

-- A free hand: { out, down, front } from its shoulder. An elbow: { out, up, back }.
local ARM_EASY = { 0.55, 1.55, 0.10 }
local ARM_READY = { 0.15, 1.60, 0.55 } -- low in front, waiting for the ball
local ARM_ACROSS = { 0.05, 1.05, 0.70 } -- folded across his front, guarding
local ARM_HANG = { 0.38, 1.70, 0.04 } -- straight down from the shoulder
local ELBOW_BACK = { 0.25, 0.00, 1.00 }
local ELBOW_DOWN = { 0.90, -0.40, 0.30 }

return {
	name = "Basic Crossover",
	length = 3.4,
	handover = HAND,
	impact = CATCH,
	notice = 0.40,
	-- The meme's own rhythm: three quick ones, a fifth of a second apart, and then he holds.
	huss = { 2.46, 2.68, 2.90 },
	events = {
		{ FLOOR, "cross" },
		{ CATCH, "impact" },
	},
	rows = {
		hips = {
			{ 0.00, { 0.46, 0.36, 0.16 } },
			{ POUND, { 0.55, 0.52, 0.14 }, "out" }, -- down with the pound
			{ TOP, { 0.40, -0.04, 0.05 }, "out" }, -- and up: a little hop
			{ 0.50, { 0.55, 0.02, 0.03 }, "linear" }, -- hanging
			{ SELL, { 1.20, 0.55, 0.00 }, "accel" }, -- falls into the lunge
			{ 0.82, { 1.27, 0.62, 0.00 }, "out" }, -- settles
			{ GO, { 1.32, 0.74, 0.00 }, "inout" }, -- and sinks deeper: the load
			{ 1.12, { 0.00, 0.80, 0.03 }, "accel" }, -- low through the middle
			{ CATCH, { -1.35, 0.66, -0.03 }, "decel" }, -- onto the left leg
			{ LEAN, { -1.68, 0.16, -0.05 }, "out" }, -- rising into the long lean
			{ BACK, { -1.76, 0.14, -0.05 }, "linear" }, -- gliding
			{ UP, { 0.00, 0.03, 0.05 }, "inout" },
			{ SET, { -0.05, 0.02, 0.05 } },
			{ HAND, { -0.42, 0.38, 0.14 }, "accel" }, -- drops into the stance
		},
		tilt = {
			{ 0.00, { -0.12, -0.10, -0.07 } },
			{ TOP, { 0.02, -0.05, -0.02 }, "out" },
			{ 0.50, { 0.02, -0.05, -0.04 } },
			{ SELL, { -0.06, -0.14, -0.20 }, "accel" },
			{ GO, { -0.10, -0.16, -0.26 }, "inout" },
			{ 1.12, { -0.18, 0.00, 0.00 }, "accel" },
			{ CATCH, { -0.12, 0.24, 0.14 }, "decel" },
			{ LEAN, { -0.02, 0.10, 0.30 }, "out" },
			{ BACK, { -0.02, 0.10, 0.31 } },
			{ UP, { 0.03, 0.00, 0.00 }, "inout" },
			{ SET, { 0.03, 0.00, 0.00 } },
			{ HAND, { -0.12, 0.10, 0.07 }, "accel" },
		},
		chest = {
			{ 0.00, { -0.20, -0.16, -0.24 } },
			{ POUND, { -0.34, -0.22, -0.28 }, "out" },
			{ TOP, { 0.08, -0.08, -0.04 }, "out" }, -- open and tall
			{ 0.50, { 0.08, -0.10, -0.08 } },
			{ SELL, { -0.10, -0.12, -0.40 }, "accel" }, -- leaning out over the right foot
			{ 0.82, { -0.12, -0.12, -0.44 }, "out" },
			{ GO, { -0.26, -0.14, -0.50 }, "inout" },
			{ 1.12, { -0.34, 0.00, 0.00 }, "accel" }, -- folded over the ball
			{ CATCH, { -0.32, 0.18, 0.22 }, "decel" },
			{ LEAN, { 0.00, 0.05, 0.36 }, "out" }, -- opening out along the line
			{ BACK, { 0.02, 0.05, 0.37 } },
			{ UP, { 0.04, 0.00, 0.00 }, "inout" },
			{ 2.28, { 0.14, 0.00, 0.00 } }, -- the breath in
			{ HAND, { -0.20, 0.16, 0.24 }, "accel" },
		},
		look = {
			{ 0.00, { 0, 0, 0 } },
			{ 0.30, { 0.04, 0, 0 } },
			{ 0.48, { 0.04, 0, 0 } },
			{ 0.62, { 0.02, -0.65, -0.10 }, "out" }, -- the head goes first: the sell is in the eyes
			{ 1.04, { 0.02, -0.65, -0.12 } },
			{ 1.20, { -0.04, 0.80, 0.08 }, "out" }, -- and whips left with the ball
			{ 1.56, { 0.00, 0.80, 0.20 } },
			{ 1.74, { 0.06, 0.04, 0.20 }, "inout" }, -- back to the crowd: did you see that
			{ BACK, { 0.06, 0.04, 0.20 } },
			{ UP, { 0.10, 0, 0 }, "inout" },
			{ 2.28, { 0.20, 0, 0 } }, -- chin up on the breath
			{ HAND, { 0, 0, 0 }, "accel" },
		},
		stretch = {
			{ 0.00, 0 },
			{ POUND, -0.05 },
			{ TOP, 0.10, "out" }, -- long at the top of the hop
			{ SELL, -0.06, "accel" },
			{ GO, -0.10 },
			{ 1.12, 0.06 },
			{ CATCH, -0.10, "accel" },
			{ LEAN, 0.12, "out" }, -- long along the lean
			{ BACK, 0.10 },
			{ UP, 0.02 },
			{ 2.28, 0.14 }, -- the breath in
			{ HAND, 0, "accel" },
		},
		footR = {
			{ 0.00, "stance" },
			{ 0.32, "stance" },
			{ 0.64, RIGHT_OUT, "decel", 0.42 }, -- hops out wide
			{ 1.04, RIGHT_OUT }, -- pushes off...
			{ 1.30, RIGHT_DRAG, "out", 0 }, -- ...trails...
			{ LEAN, RIGHT_TOE, "out", 0 }, -- ...and is dragged in under the lean
			{ BACK, RIGHT_TOE },
			{ 2.04, RIGHT_HOME, "inout", 0.08 },
			{ SET, RIGHT_HOME },
			{ HAND, "stance", "out", 0.10 },
		},
		footL = {
			{ 0.00, "stance" },
			{ 0.30, "stance" },
			{ 0.52, LEFT_BACK, "decel", 0.22 },
			{ 1.05, LEFT_BACK },
			{ 1.22, LEFT_OUT, "out", 0.22 }, -- the big step
			{ 2.00, LEFT_OUT },
			{ 2.18, LEFT_HOME, "out", 0.30 },
			{ SET, LEFT_HOME },
			{ HAND, "stance", "out", 0.10 },
		},
		heelR = { { 0.00, 0 }, { 1.00, 0 }, { 1.08, 0.50 }, { 1.30, 0.80 }, { LEAN, 0.95 }, { BACK, 0.95 }, { 2.04, 0 } },
		heelL = { { 0.00, 0 }, { 0.30, 0 }, { 0.52, 0.30 }, { SELL, 0.70 }, { 1.05, 0.80 }, { 1.22, 0, "in" } },
		handL = {
			{ 0.00, "stance" },
			{ 0.20, "stance" },
			{ TOP, ARM_EASY, "out" },
			{ 0.50, ARM_EASY },
			{ SELL, ARM_ACROSS, "inout" },
			{ 0.84, ARM_ACROSS },
			{ GO, ARM_READY, "inout" }, -- drops to meet the ball as he loads
		},
		elbowL = {
			{ 0.00, "stance" },
			{ 0.50, "stance" },
			{ SELL, ELBOW_DOWN },
			{ GO, ELBOW_DOWN },
			{ CATCH, "stance" },
		},
		handR = {
			{ 0.00, "stance" },
			{ FLOOR, "stance" },
			{ 1.40, ARM_HANG, "out" },
			{ SET, ARM_HANG },
			{ HAND, "stance" },
		},
		elbowR = {
			{ 0.00, "stance" },
			{ FLOOR, "stance" },
			{ 1.40, ELBOW_BACK },
			{ SET, ELBOW_BACK },
			{ HAND, "stance" },
		},
		ball = {
			{ 0.00, { hand = "R" } },
			{ 0.04, { hand = "R" } },
			{ POUND, { floor = { 1.85, -0.75 } } },
			{ TOP, { hand = "R", at = HIGH } },
			{ 0.50, { hand = "R", at = HIGH } },
			{ 0.74, { hand = "R", at = HUNG }, "decel" }, -- swept out: it arrives after the foot does
			{ 0.86, { hand = "R", at = HUNG } },
			{ GO, { hand = "R", at = PUSHED }, "inout" },
			{ FLOOR, { floor = { 0.05, -0.95 } } },
			{ CATCH, { hand = "L", at = LOW } },
			{ 1.28, { hand = "L", at = LOW } },
			{ LEAN + 0.04, { hand = "L", at = FAR }, "out" }, -- carried up and out, arriving after the body
			{ BACK, { hand = "L", at = FAR } },
			{ UP, { hand = "L", at = HIP }, "inout" },
			{ SET, { hand = "L", at = HIP } },
			{ HAND, { hand = "L" }, "accel" }, -- at the HUSS's own hold, so the HUSS takes it without a jump
		},
	},
}
