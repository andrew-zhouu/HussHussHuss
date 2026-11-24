-- SPIN CYCLE, as choreography for ShowAnim (see ShowAnim.luau for what every control means).
--
-- "Spin until someone notices." The second show-off: it starts as a real spin move and then goes
-- one step past what a body can do.
--   1. A hard dribble, and he winds up AGAINST the turn.
--   2. A real spin move: a reverse pivot on the left foot, low and closed, the ball pinned to his
--      hip, the head holding the crowd as long as the neck allows and then whipping round.
--   3. He lands it, stands up, and looks left, then right. Nobody noticed.
--   4. So he coils, lower and further, and goes again: two full turns on one toe, tall and tight
--      as a figure skater, the ball hugged to his chest.
--   5. And stops dead: both feet slammed down wide, the ball held up at the end of one arm, the
--      other arm out the other way, chin up. Closed while it turns, open when it stops.
-- Then three HUSSes.
--
-- Written with the ball in the right hand: he spins to his right (clockwise seen from above).
-- Distances are studs on the reference body; ShowAnim scales them to the avatar.

local TAU = math.pi * 2

local POUND = 0.14
local WOUND = 0.36 -- wound up against the turn
local SPIN1 = 0.38 -- the spin move starts...
local LAND1 = 0.82 -- ...and lands
local STAND = 0.96 -- he is up, facing the front
local LOOK_L = 1.04 -- looking left...
local LOOK_R = 1.30 -- ...looking right
local COIL = 1.46 -- he starts to coil for the second
local SPIN2 = 1.62 -- two turns start...
local STOP = 2.18 -- ...and stop dead
local DOWN = 2.62 -- the pose comes down
local HAND = 2.80 -- the HUSS takes over

-- (x, z) turned by `angle` about a pivot on the floor, the way the body's heading turns.
local function around(pivot, x, z, angle)
	local c, s = math.cos(angle), math.sin(angle)
	return pivot[1] + x * c + z * s, pivot[2] - x * s + z * c
end

local STANCE_R = { 1.14, -0.05, -0.34 }
local STANCE_L = { -1.14, -0.05, 0.34 }
local PIVOT1 = { -0.35, -0.45 } -- the left foot, stepped in under him: the first spin turns on it
local PIVOT2 = { 0.00, -0.10 } -- and the second is on the mark

local turn, footL, footR = {}, {}, {}

-- ---- the setup ------------------------------------------------------------------------------------
table.insert(turn, { 0.00, 0 })
table.insert(turn, { SPIN1, 0 })
table.insert(footL, { 0.00, "stance" })
table.insert(footL, { 0.16, "stance" })
table.insert(footL, { 0.34, { PIVOT1[1], PIVOT1[2], 0.20 }, "inout", 0.15 })
table.insert(footL, { SPIN1, { PIVOT1[1], PIVOT1[2], 0.20 } })
table.insert(footR, { 0.00, "stance" })
table.insert(footR, { SPIN1, "stance" })

-- ---- the first spin: one turn, the right foot swept round the left ---------------------------------
do
	local startX, startZ = STANCE_R[1] - PIVOT1[1], STANCE_R[2] - PIVOT1[2]
	local reach = { 1.05, 1.12, 1.05, 1.00 } -- the swinging leg reaches out: it is what shows the turn
	local quarter = (LAND1 - SPIN1) / 4
	for k = 1, 4 do
		local t = SPIN1 + quarter * k
		local angle = -TAU / 4 * k
		local ease = (k == 1 and "accel") or (k == 4 and "decel") or "linear"
		table.insert(turn, { t, angle, ease })
		table.insert(footL, { t, { PIVOT1[1], PIVOT1[2], 0.20 + angle }, "linear", 0 })
		local x, z = around(PIVOT1, startX * reach[k], startZ * reach[k], angle)
		table.insert(footR, { t, { x, z, STANCE_R[3] + angle }, "linear", 0 })
	end
end
-- He lands it in the stance again (one whole turn later: the angles carry on from there).
table.insert(footL, { STAND, { STANCE_L[1], STANCE_L[2], STANCE_L[3] - TAU }, "out", 0.18 })
table.insert(footL, { COIL, { STANCE_L[1], STANCE_L[2], STANCE_L[3] - TAU } })
table.insert(footL, { SPIN2 - 0.02, { PIVOT2[1], PIVOT2[2], 0.10 - TAU }, "inout", 0.16 })
table.insert(footR, { SPIN2, { STANCE_R[1], STANCE_R[2], STANCE_R[3] - TAU } })
table.insert(turn, { SPIN2, -TAU })

-- ---- the second: two turns on the left toe, the right foot tucked up by the knee --------------------
do
	local quarter = (STOP - SPIN2) / 8
	for k = 1, 8 do
		local t = SPIN2 + quarter * k
		local angle = -TAU - TAU / 4 * k
		local ease = (k == 1 and "accel") or (k == 8 and "decel") or "linear"
		table.insert(turn, { t, angle, ease })
		table.insert(footL, { t, { PIVOT2[1], PIVOT2[2], 0.10 + angle }, "linear", 0 })
		local x, z = around(PIVOT2, 0.34, -0.12, angle)
		table.insert(footR, { t, { x, z, -0.20 + angle }, "linear", 0 })
	end
end
-- The stop: both feet down, wide, exactly where the HUSS wants them.
table.insert(footL, { STOP + 0.05, { STANCE_L[1], STANCE_L[2], STANCE_L[3] - 3 * TAU }, "accel", 0.14 })
table.insert(footR, { STOP + 0.05, { STANCE_R[1], STANCE_R[2], STANCE_R[3] - 3 * TAU }, "accel", 0 })

local HIPSIDE = { 0.60, 1.42, 0.12 } -- the ball pinned to the right hip
local CHEST = { 0.35, 0.80, 0.50 } -- hugged to his chest
local ALOFT = { 1.10, -0.60, 0.10 } -- held up at the end of the arm
local TUCKED = { 0.30, 1.10, 0.55 } -- the free arm folded in
local ARM_EASY = { 0.60, 1.50, 0.10 }
local ARM_SWUNG = { 1.45, 0.85, -0.25 } -- thrown out wide by the first spin
local ARM_FLUNG = { 1.35, 1.00, -0.05 } -- out and down: the other end of the line from the ball
local ELBOW_IN = { 0.50, -0.50, 0.60 }

return {
	name = "Spin Cycle",
	length = 3.8,
	handover = HAND,
	impact = STOP + 0.04,
	notice = 1.60, -- it takes the second one before anybody looks
	huss = { 2.86, 3.08, 3.30 },
	springs = { head = { 30, 0.7 } }, -- a quicker, steadier neck: it has a whole turn to find the crowd again
	events = {
		{ SPIN1, "spin" },
		{ SPIN2, "spin" },
		{ STOP + 0.04, "impact" },
	},
	rows = {
		turn = turn,
		footL = footL,
		footR = footR,
		hips = {
			{ 0.00, { 0.46, 0.36, 0.16 } },
			{ POUND, { 0.50, 0.52, 0.14 }, "out" }, -- down with the dribble
			{ WOUND, { -0.30, 0.50, -0.20 }, "inout" }, -- over the left foot, wound up
			{ LAND1, { -0.30, 0.56, -0.25 } }, -- low all the way round
			{ STAND, { 0.05, 0.16, 0.05 }, "out" }, -- up, facing the front
			{ LOOK_L, { -0.10, 0.14, 0.05 }, "inout" }, -- a little of his weight goes with each look
			{ LOOK_R - 0.10, { -0.10, 0.14, 0.05 } },
			{ LOOK_R, { 0.18, 0.14, 0.05 }, "inout" },
			{ COIL, { 0.18, 0.14, 0.05 } },
			{ SPIN2 - 0.02, { -0.10, 0.74, -0.10 }, "inout" }, -- coils
			{ SPIN2 + 0.10, { 0.00, -0.20, -0.10 }, "out" }, -- and up on the toe
			{ STOP - 0.04, { 0.00, -0.22, -0.10 } },
			{ STOP + 0.05, { 0.10, 0.64, 0.05 }, "accel" }, -- slams down
			{ STOP + 0.20, { 0.10, 0.42, 0.08 }, "out" }, -- and settles
			{ DOWN, { 0.12, 0.40, 0.08 } },
			{ HAND, { 0.46, 0.38, 0.14 }, "inout" },
		},
		tilt = {
			{ 0.00, { -0.12, -0.10, -0.07 } },
			{ WOUND, { -0.10, 0.36, 0.05 }, "inout" }, -- the hips wind left...
			{ SPIN1 + 0.10, { -0.14, -0.18, 0.00 }, "out" }, -- ...and lead the turn
			{ LAND1, { -0.12, -0.08, 0.00 } },
			{ STAND, { -0.02, 0.00, 0.00 }, "out" },
			{ LOOK_L, { -0.02, 0.08, 0.00 }, "inout" },
			{ LOOK_R - 0.10, { -0.02, 0.08, 0.00 } },
			{ LOOK_R, { -0.02, -0.08, 0.00 }, "inout" },
			{ COIL, { -0.02, -0.08, 0.00 } },
			{ SPIN2 - 0.02, { -0.16, 0.42, 0.05 }, "inout" },
			{ SPIN2 + 0.10, { 0.00, -0.15, 0.00 }, "out" },
			{ STOP - 0.04, { 0.00, -0.08, 0.00 } },
			{ STOP + 0.05, { -0.14, 0.00, 0.00 }, "accel" },
			{ STOP + 0.20, { -0.06, 0.00, 0.00 }, "out" },
			{ DOWN, { -0.06, 0.00, 0.00 } },
			{ HAND, { -0.12, -0.10, -0.07 }, "inout" },
		},
		chest = {
			{ 0.00, { -0.20, -0.16, -0.24 } },
			{ POUND, { -0.34, -0.22, -0.28 }, "out" },
			{ WOUND, { -0.22, 0.62, 0.10 }, "inout" }, -- shoulders wound further than the hips
			{ SPIN1 + 0.12, { -0.26, -0.32, -0.04 }, "out" }, -- and thrown into it
			{ LAND1, { -0.22, -0.18, 0.00 } },
			{ STAND, { 0.02, 0.00, 0.00 }, "out" }, -- the spring does the unwinding
			{ LOOK_L, { 0.02, 0.16, 0.00 }, "inout" },
			{ LOOK_R - 0.10, { 0.02, 0.16, 0.00 } },
			{ LOOK_R, { 0.02, -0.16, 0.00 }, "inout" },
			{ COIL, { 0.02, -0.16, 0.00 } },
			{ SPIN2 - 0.02, { -0.30, 0.66, 0.08 }, "inout" },
			{ SPIN2 + 0.12, { 0.06, -0.26, 0.00 }, "out" },
			{ STOP - 0.04, { 0.06, -0.14, 0.00 } },
			{ STOP + 0.05, { -0.18, 0.00, 0.00 }, "accel" },
			{ STOP + 0.20, { 0.08, 0.00, -0.06 }, "out" }, -- chest out
			{ DOWN, { 0.10, 0.00, -0.06 } },
			{ HAND, { -0.20, -0.16, -0.24 }, "inout" },
		},
		look = {
			{ 0.00, { 0, 0, 0 } },
			{ 0.16, { 0, 0, 0 } },
			{ WOUND, { -0.04, 0.45, 0 }, "inout" }, -- a glance the wrong way
			{ SPIN1 + 0.08, { 0, 0, 0 }, "out" }, -- then eyes on the crowd all the way round
			{ STAND - 0.04, { 0.04, 0, 0 } },
			{ LOOK_L, { 0.06, 0.95, 0.06 }, "out" }, -- anybody? left...
			{ LOOK_R - 0.10, { 0.06, 0.95, 0.06 } },
			{ LOOK_R, { 0.06, -0.95, -0.06 }, "out" }, -- ...right. No.
			{ COIL + 0.04, { 0.06, -0.95, -0.06 } },
			{ SPIN2 - 0.02, { -0.06, 0, 0 }, "inout" },
			{ STOP, { 0, 0, 0 } },
			{ STOP + 0.20, { 0.18, 0, 0 }, "out" }, -- chin up
			{ DOWN, { 0.18, 0, 0 } },
			{ HAND, { 0, 0, 0 }, "inout" },
		},
		-- The first time round his eyes hold the crowd. The second is too fast for that: the head goes with the body.
		level = { { 0.00, 0.82 }, { SPIN2 - 0.02, 0.82 }, { SPIN2 + 0.08, 0 }, { STOP - 0.08, 0 }, { STOP + 0.06, 0.82 } },
		stretch = {
			{ 0.00, 0 },
			{ WOUND, -0.06 },
			{ SPIN1 + 0.13, 0 },
			{ LAND1, 0 },
			{ STAND, 0.06, "out" },
			{ COIL, 0.02 },
			{ SPIN2 - 0.02, -0.12, "inout" }, -- coiled
			{ SPIN2 + 0.12, 0.20, "out" }, -- long and thin while it turns
			{ STOP - 0.04, 0.18 },
			{ STOP + 0.05, -0.18, "accel" }, -- squashed by the stop
			{ STOP + 0.20, 0.05, "out" },
			{ DOWN, 0.06 },
			{ HAND, 0 },
		},
		heelL = {
			{ 0.00, 0 },
			{ 0.32, 0 },
			{ SPIN1, 0.45 }, -- on the ball of the foot to turn
			{ LAND1, 0.45 },
			{ STAND, 0 },
			{ COIL, 0 },
			{ SPIN2, 0.40 },
			{ SPIN2 + 0.10, 1.00, "out" }, -- right up on the toe
			{ STOP - 0.04, 1.00 },
			{ STOP + 0.05, 0, "accel" },
		},
		liftR = {
			{ 0.00, 0 },
			{ SPIN1, 0 },
			{ SPIN1 + 0.08, 0.16, "out" }, -- skims the floor on its way round
			{ LAND1 - 0.08, 0.16 },
			{ LAND1, 0, "accel" },
			{ SPIN2, 0 },
			{ SPIN2 + 0.12, 0.95, "out" }, -- tucked up by the other knee
			{ STOP - 0.04, 0.95 },
			{ STOP + 0.05, 0, "accel" }, -- and stamped down
		},
		handL = {
			{ 0.00, "stance" },
			{ 0.16, "stance" },
			{ WOUND, TUCKED, "inout" },
			{ SPIN1 + 0.14, ARM_SWUNG, "out" }, -- thrown out by the turn
			{ LAND1 - 0.10, ARM_SWUNG },
			{ STAND, ARM_EASY, "out" },
			{ COIL, ARM_EASY },
			{ SPIN2 - 0.02, TUCKED, "inout" },
			{ STOP - 0.02, TUCKED },
			{ STOP + 0.10, ARM_FLUNG, "snap" },
			{ DOWN, ARM_FLUNG },
			{ HAND, "stance", "inout" },
		},
		elbowL = {
			{ 0.00, "stance" },
			{ 0.16, "stance" },
			{ WOUND, ELBOW_IN },
			{ SPIN1 + 0.14, "stance" },
			{ STAND, "stance" },
			{ COIL, "stance" },
			{ SPIN2 - 0.02, ELBOW_IN },
			{ STOP - 0.02, ELBOW_IN },
			{ STOP + 0.10, "stance" },
		},
		elbowR = {
			{ 0.00, "stance" },
			{ COIL, "stance" },
			{ SPIN2 - 0.02, ELBOW_IN },
			{ STOP - 0.02, ELBOW_IN },
			{ STOP + 0.10, "stance" },
		},
		ball = {
			{ 0.00, { hand = "R" } },
			{ 0.04, { hand = "R" } },
			{ POUND, { floor = { 1.70, -0.70 } } },
			{ 0.34, { hand = "R", at = HIPSIDE } },
			{ LAND1, { hand = "R", at = HIPSIDE } }, -- pinned all the way round
			{ STAND, { hand = "R", at = { 0.85, 1.45, 0.40 } } },
			{ STAND + 0.12, { floor = { 1.75, -0.55 } } }, -- one idle bounce while he looks
			{ STAND + 0.32, { hand = "R", at = { 0.85, 1.35, 0.35 } } },
			{ COIL, { hand = "R", at = { 0.85, 1.35, 0.35 } } },
			{ SPIN2 - 0.02, { hand = "R", at = { 0.10, 1.20, 0.55 } }, "inout" }, -- gathered in as he coils
			{ SPIN2 + 0.12, { hand = "R", at = CHEST, both = true }, "out" },
			{ STOP - 0.02, { hand = "R", at = CHEST, both = true } },
			{ STOP + 0.10, { hand = "R", at = ALOFT, under = true }, "snap" },
			{ DOWN, { hand = "R", at = ALOFT, under = true } },
			{ HAND, { hand = "R" }, "inout" }, -- at the HUSS's own hold
		},
	},
}
