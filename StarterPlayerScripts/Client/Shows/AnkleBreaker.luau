-- ANKLE BREAKER, as choreography for ShowAnim (see ShowAnim.luau for what every control means).
--
-- "The floor moves. Not you." The third show-off: three changes of direction, each harder than the
-- last, against a defender who is not there, and then the only part that matters, which is him
-- standing perfectly still and looking down at the spot where that defender would be lying.
--   1. Two quick low crossovers on the spot: the rhythm, and the rock.
--   2. THE FAKE: a hard jab to the left, low, the ball pushed out wide with it. He is going left.
--   3. THE BREAK: he is not. The ball goes behind his back and he is gone the other way, long and
--      low, skidding to a stop two strides to the right.
--   4. THE SNATCH: he plants, yanks the ball back across under him and hops back to where he
--      started, landing tall.
--   5. He stands. He looks down and to the right, slowly, at the floor. He looks back up.
-- Then three HUSSes.
--
-- Written with the ball in the right hand: he fakes left and breaks right.
-- Distances are studs on the reference body; ShowAnim scales them to the avatar.

local FAKE = 0.68 -- the jab has landed, the ball is in the left hand
local BREAK = 0.92 -- the ball goes behind him
local GONE = 1.20 -- he is two strides to the right
local SKID = 1.36 -- and has stopped
local PLANT = 1.44 -- sinks on the plant
local AIR = 1.54 -- hopping back
local LAND = 1.66 -- lands on the mark
local TALL = 1.88 -- standing
local LOOK = 2.16 -- looking down at the floor
local UP = 2.60 -- looking back up
local SET = 2.80 -- breath in, then drops into the stance
local HAND = 2.90 -- the HUSS takes over

-- Feet: { right of the mark, behind it, toe-out }.
local JAB_L = { -2.10, -0.70, 0.50 } -- the jab foot
local JAB_R = { 0.70, -0.10, -0.20 } -- the other one, dragged after it on its toe
local DRIVE_R = { 2.30, -1.30, -0.50 } -- the stride to the right
local DRIVE_L = { -0.55, -0.55, 0.20 } -- the trailing foot, left far behind: one long line
local SKID_R = { 2.70, -1.45, -0.50 } -- where they both slide to
local SKID_L = { -0.15, -0.70, 0.20 }
local HOME_R = { 0.60, 0.10, -0.15 }
local HOME_L = { -0.55, 0.15, 0.15 }

-- The ball in a hand: { out from the shoulder, below it, in front }.
local LOW = { 0.75, 1.55, 0.45 } -- a low dribble
local WIDE = { 1.35, 1.25, 0.40 } -- pushed out wide with the jab
local BEHIND = { 0.55, 1.45, -0.25 } -- drawn back to the hip, on its way behind him
local HIP = { 0.60, 1.42, 0.20 } -- tucked on the hip

-- A free hand: { out, down, front } from its shoulder. An elbow: { out, up, back }.
local ARM_BALANCE = { 1.20, 1.10, -0.20 }
local ARM_BACK = { 1.10, 0.80, -0.90 } -- a sprinter's back arm
local ARM_UP = { 1.15, 0.95, 0.15 } -- out for balance in the air
local ARM_POINT = { 0.85, 1.40, 0.95 } -- a straight arm, pointing at the floor
local ARM_HANG = { 0.38, 1.70, 0.04 }
local ELBOW_BACK = { 0.25, 0.00, 1.00 }

return {
	name = "Ankle Breaker",
	length = 4.0,
	handover = HAND,
	impact = PLANT,
	notice = 0.60,
	huss = { 2.96, 3.18, 3.40 },
	events = {
		{ BREAK + 0.06, "burst" },
		{ GONE + 0.04, "skid" },
		{ PLANT, "impact" },
		{ LAND, "land" },
	},
	rows = {
		hips = {
			{ 0.00, { 0.46, 0.36, 0.16 } },
			{ 0.10, { 0.30, 0.50, 0.14 }, "out" }, -- rocking with the two crossovers
			{ 0.22, { -0.30, 0.40, 0.14 } },
			{ 0.32, { -0.20, 0.52, 0.14 }, "out" },
			{ 0.46, { 0.30, 0.40, 0.14 } },
			{ FAKE, { -1.15, 0.64, -0.30 }, "inout" }, -- the jab
			{ 0.80, { -1.22, 0.70, -0.32 }, "out" }, -- sinks into it
			{ BREAK, { -1.18, 0.66, -0.30 } },
			{ GONE, { 1.50, 0.72, -1.00 }, "inout" }, -- gone
			{ SKID, { 1.90, 0.66, -1.15 }, "out" }, -- skidding
			{ PLANT, { 1.82, 0.82, -1.10 }, "in" }, -- the plant
			{ AIR, { 0.90, 0.08, -0.40 }, "out" }, -- up and back
			{ LAND, { 0.10, 0.52, 0.14 }, "accel" }, -- down
			{ TALL, { 0.05, 0.05, 0.12 }, "out" }, -- and up, slowly
			{ SET, { 0.03, 0.03, 0.12 } },
			{ HAND, { -0.42, 0.38, 0.14 }, "accel" },
		},
		tilt = {
			{ 0.00, { -0.12, -0.10, -0.07 } },
			{ 0.22, { -0.12, 0.08, 0.05 } },
			{ 0.46, { -0.12, -0.08, -0.05 } },
			{ FAKE, { -0.10, 0.30, 0.16 }, "inout" },
			{ BREAK, { -0.10, 0.30, 0.18 } },
			{ GONE, { -0.20, -0.45, -0.12 }, "inout" },
			{ SKID, { -0.16, -0.40, -0.10 } },
			{ PLANT, { -0.22, -0.20, -0.04 }, "in" },
			{ AIR, { 0.06, 0.00, 0.00 }, "out" },
			{ LAND, { -0.12, 0.00, 0.00 }, "accel" },
			{ TALL, { 0.02, 0.00, 0.00 }, "out" },
			{ SET, { 0.02, 0.00, 0.00 } },
			{ HAND, { -0.12, 0.10, 0.07 }, "accel" },
		},
		chest = {
			{ 0.00, { -0.20, -0.16, -0.24 } },
			{ 0.10, { -0.30, -0.05, -0.10 }, "out" },
			{ 0.22, { -0.22, 0.14, 0.18 } },
			{ 0.32, { -0.30, 0.05, 0.10 }, "out" },
			{ 0.46, { -0.22, -0.14, -0.18 } },
			{ FAKE, { -0.26, 0.26, 0.28 }, "inout" }, -- over the jab foot
			{ 0.80, { -0.30, 0.28, 0.32 }, "out" },
			{ BREAK, { -0.28, 0.28, 0.30 } },
			{ GONE, { -0.42, -0.30, -0.22 }, "inout" }, -- flat out the other way
			{ SKID, { -0.36, -0.26, -0.18 } },
			{ PLANT, { -0.46, -0.16, -0.08 }, "in" },
			{ AIR, { 0.12, 0.00, 0.00 }, "out" }, -- leaning back in the air
			{ LAND, { -0.22, 0.00, 0.00 }, "accel" },
			{ TALL, { 0.05, 0.00, 0.00 }, "out" },
			{ LOOK, { 0.02, -0.14, -0.05 }, "inout" }, -- the shoulders go a little way with the look
			{ UP - 0.16, { 0.02, -0.14, -0.05 } },
			{ UP, { 0.05, 0.00, 0.00 }, "inout" },
			{ SET, { 0.14, 0.00, 0.00 } }, -- the breath in
			{ HAND, { -0.20, 0.16, 0.24 }, "accel" },
		},
		look = {
			{ 0.00, { 0, 0, 0 } },
			{ 0.48, { 0, 0, 0 } },
			{ 0.60, { 0.00, 0.65, 0.06 }, "out" }, -- eyes left: he is going left
			{ BREAK + 0.02, { 0.00, 0.65, 0.06 } },
			{ BREAK + 0.14, { -0.05, -0.60, -0.06 }, "out" }, -- he is not
			{ SKID, { -0.05, -0.60, -0.06 } },
			{ AIR, { 0.05, 0, 0 }, "inout" },
			{ TALL + 0.06, { 0.05, 0, 0 } },
			{ LOOK, { -0.55, -0.85, -0.12 }, "inout" }, -- down at the floor, where he would be
			{ UP - 0.16, { -0.55, -0.85, -0.12 } },
			{ UP, { 0.10, 0, 0 }, "inout" }, -- and back up at the crowd
			{ SET, { 0.20, 0, 0 } },
			{ HAND, { 0, 0, 0 }, "accel" },
		},
		stretch = {
			{ 0.00, 0 },
			{ FAKE, -0.08 },
			{ BREAK, -0.06 },
			{ 1.06, 0.16, "out" }, -- long through the break
			{ GONE, 0.04 },
			{ PLANT, -0.14, "in" },
			{ AIR, 0.14, "out" },
			{ LAND, -0.16, "accel" },
			{ TALL, 0.04, "out" },
			{ UP, 0.02 },
			{ SET, 0.14 },
			{ HAND, 0, "accel" },
		},
		footL = {
			{ 0.00, "stance" },
			{ 0.48, "stance" },
			{ 0.64, JAB_L, "decel", 0.26 }, -- the jab
			{ 0.98, JAB_L }, -- pushes off it...
			{ 1.26, DRIVE_L, "out", 0.10 }, -- ...trails...
			{ SKID, SKID_L, "out", 0 }, -- ...and skids
			{ PLANT, SKID_L },
			{ LAND - 0.04, HOME_L, "inout", 0.40 }, -- hops back
			{ SET, HOME_L },
			{ HAND, "stance", "out", 0.10 },
		},
		footR = {
			{ 0.00, "stance" },
			{ 0.52, "stance" },
			{ 0.72, JAB_R, "out", 0 }, -- dragged after the jab
			{ BREAK + 0.02, JAB_R },
			{ 1.14, DRIVE_R, "decel", 0.30 }, -- the big stride
			{ GONE, DRIVE_R },
			{ SKID, SKID_R, "out", 0 }, -- skids
			{ PLANT - 0.02, SKID_R },
			{ LAND, HOME_R, "inout", 0.45 }, -- hops back
			{ SET, HOME_R },
			{ HAND, "stance", "out", 0.10 },
		},
		heelL = { { 0.00, 0 }, { 0.98, 0 }, { 1.08, 0.60 }, { 1.26, 0.85 }, { PLANT, 0.70 }, { LAND - 0.04, 0, "in" } },
		heelR = { { 0.00, 0 }, { 0.52, 0 }, { 0.72, 0.70 }, { BREAK + 0.02, 0.75 }, { 1.14, 0, "in" } },
		handR = {
			{ 0.00, "stance" },
			{ 0.56, "stance" },
			{ 0.76, ARM_BALANCE, "out" },
			{ BREAK, ARM_BALANCE },
			{ PLANT, "stance" },
			{ AIR, ARM_UP, "out" }, -- thrown up as he hops
			{ LAND, ARM_UP },
			{ TALL + 0.10, ARM_HANG, "inout" },
			{ LOOK - 0.14, ARM_HANG },
			{ LOOK + 0.02, ARM_POINT, "out" }, -- and points at it, in case anyone missed it
			{ UP - 0.16, ARM_POINT },
			{ UP + 0.04, ARM_HANG, "inout" },
			{ SET, ARM_HANG },
			{ HAND, "stance" },
		},
		elbowR = { { 0.00, "stance" }, { LAND, "stance" }, { TALL + 0.10, ELBOW_BACK }, { SET, ELBOW_BACK }, { HAND, "stance" } },
		handL = {
			{ 0.00, "stance" },
			{ BREAK, "stance" },
			{ 1.14, ARM_BACK, "out" }, -- thrown back as he goes
			{ PLANT, ARM_BACK },
		},
		ball = {
			{ 0.00, { hand = "R" } },
			{ 0.02, { hand = "R" } },
			{ 0.10, { floor = { 0.15, -0.95 } } }, -- two quick ones on the spot
			{ 0.22, { hand = "L", at = LOW } },
			{ 0.24, { hand = "L", at = LOW } },
			{ 0.32, { floor = { -0.15, -0.95 } } },
			{ 0.44, { hand = "R", at = LOW } },
			{ 0.48, { hand = "R", at = LOW } },
			{ 0.57, { floor = { -0.45, -1.05 } } }, -- across, with the jab
			{ FAKE, { hand = "L", at = { 0.90, 1.60, 0.50 } } },
			{ 0.80, { hand = "L", at = WIDE }, "out" }, -- and pushed out wide: going left
			{ BREAK, { hand = "L", at = WIDE } },
			{ BREAK + 0.06, { hand = "L", at = BEHIND }, "in" },
			{ 1.04, { hip = { 0.00, 0.05, 0.80 } } }, -- behind his back
			{ 1.13, { hand = "R", at = BEHIND } },
			{ 1.18, { hand = "R", at = LOW } },
			{ 1.27, { floor = { 3.30, -1.75 } } }, -- one hard one, going right
			{ SKID + 0.02, { hand = "R", at = { 0.90, 1.55, 0.45 } } },
			{ PLANT - 0.02, { hand = "R", at = { 0.90, 1.55, 0.45 } } },
			{ PLANT + 0.07, { floor = { 1.15, -0.85 } } }, -- yanked back under him
			{ LAND - 0.02, { hand = "L", at = { 0.70, 1.50, 0.35 } } },
			{ TALL, { hand = "L", at = HIP }, "inout" },
			{ SET, { hand = "L", at = HIP } },
			{ HAND, { hand = "L" }, "accel" }, -- at the HUSS's own hold
		},
	},
}
