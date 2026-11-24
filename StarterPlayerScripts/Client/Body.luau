-- Body: an R15 character's skeleton, posed by intent instead of by joint angle.
--
-- A pose says where things ARE: the pelvis, how the chest and head are turned, where each wrist
-- and each foot is, and which way elbows and knees point. Body works out the fifteen joint
-- transforms that put this particular avatar there. That is what lets a hand reach the ball and a
-- foot stay on its mark on any avatar: arms and legs are solved for the lengths this body has.
--
-- Space: everything here is in ROOT SPACE, the HumanoidRootPart's own frame moved down to the
-- floor: +X is the character's right, +Y up from the floor, -Z the way it faces.
--
-- Rotations follow one convention everywhere: pitch > 0 leans BACK, yaw > 0 turns to the
-- character's LEFT, roll > 0 tilts to its LEFT.

local Body = {}
Body.__index = Body

-- The default blocky R15 (measured: assets/blender/rigs/r15_default.json). Poses are written for
-- it and scaled to the avatar being posed.
Body.REF_LEG = 1.930 -- hip joint to ankle joint, straight
Body.REF_ARM = 1.729 -- shoulder joint to wrist joint, straight
Body.REF_HIP_HEIGHT = 2.1924

local IDENTITY = CFrame.new()
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis

local function frames(joint): (CFrame, CFrame)
	if joint:IsA("Motor6D") then
		return joint.C0, joint.C1
	end
	local a0, a1 = joint.Attachment0, joint.Attachment1
	return a0 and a0.CFrame or IDENTITY, a1 and a1.CFrame or IDENTITY
end

-- Rotation in the house convention.
function Body.rot(pitch: number, yaw: number, roll: number): CFrame
	return CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, 0, roll)
end

local function perpendicular(v: Vector3): Vector3
	local other = math.abs(v.Y) < 0.9 and Y or X
	return (other - v * other:Dot(v)).Unit
end

-- An orthonormal frame whose X is `axis` and whose Y is `hint` with the part along `axis` removed.
local function basis(axis: Vector3, hint: Vector3): CFrame
	axis = axis.Unit
	local up = hint - axis * hint:Dot(axis)
	up = up.Magnitude > 1e-4 and up.Unit or perpendicular(axis)
	return CFrame.fromMatrix(Vector3.zero, axis, up, axis:Cross(up))
end

-- The rotation that takes localAxis to worldAxis and, as nearly as it can, localHint to worldHint.
local function aim(localAxis: Vector3, localHint: Vector3, worldAxis: Vector3, worldHint: Vector3): CFrame
	return basis(worldAxis, worldHint) * basis(localAxis, localHint):Inverse()
end
Body.aim = aim

-- Where the middle joint of a two-bone limb goes. Returns the joint and the end the limb can
-- actually reach (the target, pulled in if it is too far or pushed out if it is too near).
local function bend(origin: Vector3, target: Vector3, l1: number, l2: number, pole: Vector3): (Vector3, Vector3)
	local to = target - origin
	local distance = to.Magnitude
	local dir = distance > 1e-4 and to / distance or -Y
	local d = math.clamp(distance, math.abs(l1 - l2) + 0.02, l1 + l2 - 0.004)
	local along = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
	local out = math.sqrt(math.max(l1 * l1 - along * along, 0))
	local side = pole - dir * pole:Dot(dir)
	side = side.Magnitude > 1e-4 and side.Unit or perpendicular(dir)
	return origin + dir * along + side * out, origin + dir * d
end

-- joints: { root = joint, waist = joint, neck, rs, re, rw, ls, le, lw, rh, rk, ra, lh, lk, la }
-- (Motor6D or AnimationConstraint), as CharacterFX collects them.
function Body.new(character: Model, humanoid: Humanoid, root: BasePart, joints)
	local self = setmetatable({}, Body)
	self.character = character
	self.humanoid = humanoid
	self.root = root
	self.joints = joints
	self.ok = false
	self.out = {} -- [key] = Transform, filled by solve()
	self:measure()
	return self
end

-- Reads the skeleton's proportions. Call again if the avatar is rescaled or re-dressed.
function Body:measure()
	local c0, c1 = {}, {}
	for _, key in { "root", "waist", "neck", "rs", "re", "rw", "ls", "le", "lw", "rh", "rk", "ra", "lh", "lk", "la" } do
		local joint = self.joints[key]
		if not joint then
			self.ok = false
			return
		end
		c0[key], c1[key] = frames(joint)
	end
	self.c0, self.c1 = c0, c1
	local rootHalf = self.root.Size.Y / 2
	self.floorY = -(self.humanoid.HipHeight + rootHalf) -- the floor, in the root part's own space
	-- The pelvis at rest, in root space (origin on the floor).
	self.restPelvis = CFrame.new(0, -self.floorY, 0) * c0.root * c1.root:Inverse()
	local function limb(top: string, mid: string, bottom: string)
		local upper = c0[mid].Position - c1[top].Position -- in the upper part's space
		local lower = c0[bottom].Position - c1[mid].Position -- in the lower part's space
		return { upper = upper, lower = lower, l1 = upper.Magnitude, l2 = lower.Magnitude }
	end
	self.arms = { R = limb("rs", "re", "rw"), L = limb("ls", "le", "lw") }
	self.legs = { R = limb("rh", "rk", "ra"), L = limb("lh", "lk", "la") }
	local function size(name: string): Vector3
		local part = self.character:FindFirstChild(name)
		return part and part:IsA("BasePart") and part.Size or Vector3.new(1, 0.3, 1)
	end
	self.hand = { R = size("RightHand"), L = size("LeftHand") }
	self.foot = { R = size("RightFoot"), L = size("LeftFoot") }
	self.legLength = (self.legs.R.l1 + self.legs.R.l2 + self.legs.L.l1 + self.legs.L.l2) / 2
	self.armLength = (self.arms.R.l1 + self.arms.R.l2 + self.arms.L.l1 + self.arms.L.l2) / 2
	self.unit = self.legLength / Body.REF_LEG -- how big this body is next to the reference one
	self.reach = self.armLength / Body.REF_ARM
	-- Ankle joint above the sole with the foot flat, and the hip joints' place in the pelvis.
	self.ankleHeight = (c1.ra.Position.Y + self.foot.R.Y / 2 + c1.la.Position.Y + self.foot.L.Y / 2) / 2
	self.ok = true
end

-- The Foot part's frame for a foot whose sole is centred at (x, 0, z) in root space, turned
-- `yaw` (toes to the character's left when positive), with the heel lifted `heel` radians about
-- the toes and the whole foot raised `lift`.
function Body:footFrame(side: string, x: number, z: number, yaw: number, heel: number?, lift: number?): CFrame
	local size = self.foot[side]
	local half = size.Y / 2
	local flat = CFrame.new(x, half + (lift or 0), z) * CFrame.Angles(0, yaw, 0)
	if heel and heel ~= 0 then
		local toe = CFrame.new(0, -half, -size.Z / 2 + 0.08)
		flat = flat * toe * CFrame.Angles(-heel, 0, 0) * toe:Inverse()
	end
	return flat
end

-- The Hand part's frame for a hand that holds something centred at `at`, reaching for it along
-- `toward` (a direction from the hand to the thing), `gap` from its own centre. `front` is where
-- the back of the hand should face as nearly as possible.
function Body:handFrame(side: string, at: Vector3, toward: Vector3, gap: number, front: Vector3): CFrame
	local rotation = aim(-Y, -Z, toward, front)
	return CFrame.new(at - toward.Unit * gap) * rotation
end

--[[ Solves a pose. `pose` is:
	pelvis    Vector3   offset of the pelvis from where it rests (root space)
	pelvisRot CFrame    its rotation
	chestRot  CFrame    the chest, relative to the pelvis
	headRot   CFrame    the head, relative to the chest
	chestLift number?   chest pushed up (+) or down (-) on the pelvis: squash and stretch
	headLift  number?   the same for the head on the chest
	headPush  number?   the head pushed forward on the neck
	handR, handL   CFrame   each Hand part's frame (root space)
	relaxR, relaxL number?  0..1: how far that hand gives up its own angle to line up with the forearm
	poleR, poleL   Vector3  where each elbow points
	footR, footL   CFrame   each Foot part's frame (root space)
	kneeR, kneeL   Vector3  where each knee points
Fills self.out with a Transform per joint and returns it. Also leaves self.chest, self.shoulderR
and self.shoulderL (root space) for whoever wants to place things relative to the upper body. ]]
function Body:solve(pose)
	local c0, c1, out = self.c0, self.c1, self.out
	self:torso(pose)
	local pelvis, chest = self.pelvis, self.chest

	for _, side in { "R", "L" } do
		local s, e, w = side == "R" and "rs" or "ls", side == "R" and "re" or "le", side == "R" and "rw" or "lw"
		local arm = self.arms[side]
		local hand: CFrame = pose["hand" .. side]
		local shoulderFrame = chest * c0[s]
		local shoulder = shoulderFrame.Position
		local elbow, wrist = bend(shoulder, (hand * c1[w]).Position, arm.l1, arm.l2, pose["pole" .. side])
		local handRot = hand.Rotation
		local relax: number = pose["relax" .. side] or 0
		if relax > 0 then
			-- A relaxed wrist: the hand lines up with the forearm (it is a slab on the end of it, and
			-- any other angle reads as a wrist bent to hold a tray).
			handRot = handRot:Lerp(aim(-Y, -Z, wrist - elbow, handRot * -Z), relax)
		end
		-- The elbow points along the pole, so the BACK of the upper arm (+Z) faces it.
		local upperRot = aim(arm.upper, Z, elbow - shoulder, elbow - (shoulder + wrist) / 2)
		local upper = CFrame.new(shoulder) * upperRot * CFrame.new(-c1[s].Position)
		local lowerRot = aim(arm.lower, Z, wrist - elbow, elbow - (shoulder + wrist) / 2)
		local lower = CFrame.new(elbow) * lowerRot * CFrame.new(-c1[e].Position)
		-- If the wrist could not get there, the hand goes where the arm ends, turned as asked.
		local handFrame = CFrame.new(wrist) * handRot * CFrame.new(-c1[w].Position)
		out[s] = shoulderFrame:Inverse() * upper * c1[s]
		out[e] = (upper * c0[e]):Inverse() * lower * c1[e]
		out[w] = (lower * c0[w]):Inverse() * handFrame * c1[w]
		self["shoulder" .. side] = shoulder

		local h, k, a = side == "R" and "rh" or "lh", side == "R" and "rk" or "lk", side == "R" and "ra" or "la"
		local leg = self.legs[side]
		local foot: CFrame = pose["foot" .. side]
		local hipFrame = pelvis * c0[h]
		local hip = hipFrame.Position
		local knee, ankle = bend(hip, (foot * c1[a]).Position, leg.l1, leg.l2, pose["knee" .. side])
		-- The knee points along the pole, so the FRONT of the thigh (-Z) faces it.
		local thighRot = aim(leg.upper, -Z, knee - hip, knee - (hip + ankle) / 2)
		local thigh = CFrame.new(hip) * thighRot * CFrame.new(-c1[h].Position)
		local shinRot = aim(leg.lower, -Z, ankle - knee, knee - (hip + ankle) / 2)
		local shin = CFrame.new(knee) * shinRot * CFrame.new(-c1[k].Position)
		local footFrame = CFrame.new(ankle) * foot.Rotation * CFrame.new(-c1[a].Position)
		out[h] = hipFrame:Inverse() * thigh * c1[h]
		out[k] = (thigh * c0[k]):Inverse() * shin * c1[k]
		out[a] = (shin * c0[a]):Inverse() * footFrame * c1[a]
	end
	return out
end

-- The first half of solve(): pelvis, chest and head only. Afterwards self.pelvis, self.chest,
-- self.shoulderR and self.shoulderL (root space) say where the upper body is, which is what a
-- pose needs to know before it can say where the hands go.
function Body:torso(pose)
	local c0, c1, out = self.c0, self.c1, self.out
	out.root = CFrame.new(pose.pelvis) * pose.pelvisRot
	local pelvis = self.restPelvis * c1.root * out.root * c1.root:Inverse()
	out.waist = CFrame.new(0, pose.chestLift or 0, 0) * pose.chestRot
	local chest = pelvis * c0.waist * out.waist * c1.waist:Inverse()
	out.neck = CFrame.new(0, pose.headLift or 0, -(pose.headPush or 0)) * pose.headRot
	self.pelvis, self.chest = pelvis, chest
	self.shoulderR = (chest * c0.rs).Position
	self.shoulderL = (chest * c0.ls).Position
end

-- Writes the solved pose to the joints. weight 0..1 blends from whatever each joint holds now
-- (the default animation, usually). `lower` scales the weight of the hips and legs, for when
-- those belong to the walk animation.
local LOWER = { root = true, rh = true, rk = true, ra = true, lh = true, lk = true, la = true }

function Body:apply(weight: number, lower: number?)
	for key, target in self.out do
		local w = weight
		if lower and LOWER[key] then
			w *= lower
		end
		if w > 0.001 then
			local joint = self.joints[key]
			joint.Transform = w >= 0.999 and target or joint.Transform:Lerp(target, w)
		end
	end
end

-- Root space (origin on the floor under the root part) as a world frame.
function Body:space(): CFrame
	return self.root.CFrame * CFrame.new(0, self.floorY, 0)
end

return Body
