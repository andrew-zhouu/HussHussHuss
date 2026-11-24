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
		}
	end
	if data.camera then
		local cut = {}
		for _, frame in data.camera.cuts do
			cut[frame + 1] = true -- this frame starts a new shot: never blend into it
		end
		self.camera = {
			pos = vectors(data.camera.pos, frames),
			rot = rotations(data.camera.rot, frames),
			fov = data.camera.fov,
			cut = cut,
		}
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

-- Time of a named event in seconds, or nil.
function ClipPlayer:eventTime(name: string): number?
	return self.eventTimes[name]
end

-- Camera in root space: position, rotation, vertical field of view. Shots cut, so the frame
-- before a cut is held rather than blended into the next shot.
function ClipPlayer:cameraAt(i0: number, i1: number, a: number): (Vector3, CFrame, number)
	local camera = self.camera
	if a <= 0 or camera.cut[i1] then
		return camera.pos[i0], camera.rot[i0], camera.fov[i0]
	end
	return camera.pos[i0]:Lerp(camera.pos[i1], a), camera.rot[i0]:Lerp(camera.rot[i1], a), camera.fov[i0] + (camera.fov[i1] - camera.fov[i0]) * a
end

return ClipPlayer
