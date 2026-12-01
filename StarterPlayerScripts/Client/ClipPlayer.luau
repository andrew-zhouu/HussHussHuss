-- Plays animation clips made in Blender (tools/blender/huss_export.py writes them into Clips/).
--
-- A clip is the pose of an R15 character sampled at a fixed frame rate: for every frame, the
-- rotation of each joint's Transform, the translation of the Root joint (the pelvis moving), the
-- ball, a camera and named events. Nothing here uses Roblox animation assets, so a clip needs no
-- upload and plays the same in Studio and in a live game. CharacterFX applies the joints,
-- ShowOffController the camera.
--
-- Spaces
--   joint rotations  the joint's own space: exactly what goes into Transform
--   rootPos          studs on the rig the clip was authored on (clip.hipHeight). Scale it by
--                    humanoid.HipHeight / clip.hipHeight so the feet meet the floor on any avatar
--   ball.pos, camera "root space": X = the performer's right, Y = up from the floor they stand
--                    on, Z = behind them. The show-off origin CFrame maps it into the world
--   ball.inRight/inLeft  the ball in that hand's own space, used while the hand holds it
--   ball.size, ball.under  optional: the ball's size (1 = normal) and how far its top is under the
--                    soles (0..1), per frame; a clip without them plays as before
--
-- Cameras per venue: a clip may carry its camera for each venue the move is designed for.
-- `camera` is then the first venue's track (it names its `venue`) and `cameras` holds the others
-- by venue id; such tracks also have `aim`, the point each frame looks at (root space), so a
-- camera the venue's walls moved can be turned back onto it (ClipPlayer.aimed). A clip with one
-- camera plays it everywhere, exactly as exported.

local ClipPlayer = {}
ClipPlayer.__index = ClipPlayer

local function vectors(flat, count: number)
	local out = table.create(count)
	for i = 1, count do
		local k = (i - 1) * 3
		out[i] = Vector3.new(flat[k + 1], flat[k + 2], flat[k + 3])
	end
	return out
end

local function rotations(flat, count: number, offset: number?, stride: number?)
	local out = table.create(count)
	local step = stride or 4
	for i = 1, count do
		local k = (i - 1) * step + (offset or 0)
		out[i] = CFrame.new(0, 0, 0, flat[k + 1], flat[k + 2], flat[k + 3], flat[k + 4])
	end
	return out
end

function ClipPlayer.load(data)
	local self = setmetatable({}, ClipPlayer)
	local frames = data.frames
	self.name = data.name
	self.fps = data.fps
	self.frames = frames
	self.duration = data.duration
	self.hipHeight = data.hipHeight
	self.jointNames = data.joints
	local jointCount = #data.joints
	-- joints[name] = { CFrame per frame }
	self.joints = {}
	for j, name in data.joints do
		self.joints[name] = rotations(data.rot, frames, (j - 1) * 4, jointCount * 4)
	end
	self.rootPos = vectors(data.rootPos, frames)
	if data.ball then
		self.ball = {
			pos = vectors(data.ball.pos, frames),
			rot = rotations(data.ball.rot, frames),
			inRight = vectors(data.ball.inRight, frames),
			inLeft = vectors(data.ball.inLeft, frames),
			holdRight = data.ball.holdRight,
			holdLeft = data.ball.holdLeft,
			-- Only in a clip that uses them (nil otherwise): the ball's size per frame (1 = normal),
			-- and how far (0..1) its top is put under his soles (CharacterFX.updateBalls).
			size = data.ball.size,
			under = data.ball.under,
		}
	end
	local function track(camera)
		local cut = {}
		for _, frame in camera.cuts do
			cut[frame + 1] = true -- this frame starts a new shot: never blend into it
		end
		return {
			pos = vectors(camera.pos, frames),
			rot = rotations(camera.rot, frames),
			fov = camera.fov,
			cut = cut,
			aim = camera.aim and vectors(camera.aim, frames) or nil,
		}
	end
	if data.camera then
		self.camera = track(data.camera)
		self.cameras = {}
		if data.camera.venue then
			self.cameras[data.camera.venue] = self.camera
		end
		for venue, camera in data.cameras or {} do
			self.cameras[venue] = track(camera)
		end
		-- Made per venue (the advanced show-offs' pipeline): the venue's own limits apply to it in
		-- full (WorldSpec.keepOutOfGate as well as clampCamera).
		self.venueCameras = data.camera.venue ~= nil
	end
	self.events = {}
	self.eventTimes = {}
	for _, event in data.events do
		table.insert(self.events, { name = event[1], time = event[2] })
		self.eventTimes[event[1]] = event[2]
	end
	table.sort(self.events, function(a, b)
		return a.time < b.time
	end)
	return self
end

-- The two frames around clip time t (seconds) and how far between them t is.
function ClipPlayer:at(t: number): (number, number, number)
	local f = math.clamp(t * self.fps, 0, self.frames - 1)
	local i = math.floor(f)
	local a = f - i
	if i >= self.frames - 1 then
		return self.frames, self.frames, 0
	end
	return i + 1, i + 2, a
end

function ClipPlayer:joint(name: string, i0: number, i1: number, a: number): CFrame
	local track = self.joints[name]
	if a <= 0 then
		return track[i0]
	end
	return track[i0]:Lerp(track[i1], a)
end

function ClipPlayer:root(i0: number, i1: number, a: number): Vector3
	return self.rootPos[i0]:Lerp(self.rootPos[i1], a)
end

-- A clip whose flight keeps its own altitude on every avatar (opt-in, per clip: Moves). Its travel
-- is scaled to the avatar like any clip's, except the height it climbs above where it stood on
-- `event` (the takeoff): that is the clip's own, because the venue it was designed against (a ring,
-- a ceiling) does not grow with him. ClipPlayer:drop says by how much.
function ClipPlayer:keepAltitude(event: string)
	local at = self.eventTimes[event]
	local frame = at and math.clamp(math.floor(at * self.fps + 0.5) + 1, 1, self.frames) or 1
	self.altitudeBase = self.rootPos[frame].Y
end

-- How far below where `reach` alone would put them everything the clip places on this frame goes:
-- the body's root, a ball on its own path, the camera's eye and its aim point. 0 for any clip that
-- does not keep its altitude.
function ClipPlayer:drop(i0: number, i1: number, a: number, reach: number): number
	local base = self.altitudeBase
	if not base then
		return 0
	end
	local d0 = math.max(0, self.rootPos[i0].Y - base) * (reach - 1)
	local d1 = math.max(0, self.rootPos[i1].Y - base) * (reach - 1)
	return d0 + (d1 - d0) * a
end

-- Time of a named event in seconds, or nil.
function ClipPlayer:eventTime(name: string): number?
	return self.eventTimes[name]
end

-- Camera in root space: position, rotation, vertical field of view, and the point it looks at
-- (nil when the clip has none). Shots cut, so the frame before a cut is held rather than blended
-- into the next shot. venueId picks that venue's track when the clip has one per venue.
function ClipPlayer:cameraAt(i0: number, i1: number, a: number, venueId: string?): (Vector3, CFrame, number, Vector3?)
	local camera = venueId and self.cameras[venueId] or self.camera
	local aim = camera.aim
	if a <= 0 or camera.cut[i1] then
		return camera.pos[i0], camera.rot[i0], camera.fov[i0], aim and aim[i0]
	end
	return camera.pos[i0]:Lerp(camera.pos[i1], a),
		camera.rot[i0]:Lerp(camera.rot[i1], a),
		camera.fov[i0] + (camera.fov[i1] - camera.fov[i0]) * a,
		aim and aim[i0]:Lerp(aim[i1], a)
end

-- The camera in the world: its CFrame and vertical field of view. `wanted` is where the clip puts
-- the lens, `position` where it may be (the venue keeps it inside its walls: WorldSpec.clampCamera),
-- `rotation` and `fov` as exported. Where nothing moved the lens, or the clip has no aim point, both
-- are used exactly. Where the lens was moved, it is turned to look at `aim` (the aim point in the
-- world), keeping the exported roll as near as it can, and the lens closes by as much as the aim
-- point got farther away, so he keeps his size: never under REAIM_MIN_FOV, never wider than exported.
ClipPlayer.REAIM_MIN_FOV = 20
function ClipPlayer.aimed(wanted: Vector3, position: Vector3, rotation: CFrame, aim: Vector3?, fov: number): (CFrame, number)
	if aim and (position - wanted).Magnitude > 1e-3 then
		local look = aim - position
		local up = rotation.UpVector
		if look.Magnitude > 1e-3 and math.abs(look.Unit:Dot(up)) < 0.999 then
			local ratio = (aim - wanted).Magnitude / look.Magnitude
			local zoomed = math.deg(2 * math.atan(math.tan(math.rad(fov) / 2) * ratio))
			return CFrame.lookAt(position, aim, up), math.clamp(zoomed, math.min(ClipPlayer.REAIM_MIN_FOV, fov), fov)
		end
	end
	return CFrame.new(position) * rotation, fov
end

return ClipPlayer
