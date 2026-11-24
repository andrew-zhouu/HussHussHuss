-- Short reaction clips for the crowd's figures: what one of them does in the second after a
-- show-off's big moment reaches it.
--
-- A figure is six boxes posed by a handful of numbers (Crowd.luau turns them into CFrames):
--   bounce      hips up (+) or down (-), in body units; below zero the legs splay to fake a crouch
--   lean        torso pitch: + back, - forward          twist    torso yaw        sway   torso roll
--   headPitch   + looks up                              headYaw
--   armRx/armLx shoulder swing: + forward and up (about 2.8 is straight overhead)
--   armRz/armLz + out to the side, - in across the body
--   legRx/legLx + leg forward                           spread   legs apart
--   offsetX     step to its right                       offsetZ  step BACK, away from the stage
--
-- A clip is keys over time: { seconds, { channel = value, ... } }. A channel a key leaves out is
-- carried by its neighbours, and a channel a clip never mentions is left to whatever the figure was
-- doing. Values ease between keys. Every clip that converts someone ends in the HUSS stance (END),
-- so the hand-over to HUSSing is not a pop.
--
-- These are keyed by hand, here. They did not come through Blender: the crowd has no skeleton to
-- animate there yet (see the vault's Crowd Choreography note).

local CrowdClips = {}

-- The HUSS stance a converted figure settles into (matches Crowd.luau's hussPose at rest).
local END = { bounce = -0.26, lean = -0.42, twist = -0.04, sway = 0, headPitch = 0.3, headYaw = 0, armRx = 0.55, armRz = 0.12, armLx = 1.25, armLz = 0.25, legRx = 0, legLx = 0, spread = 0, offsetX = 0, offsetZ = 0 }

local function finish(keys, at: number)
	table.insert(keys, { at, END })
	return keys
end

local RAW = {
	-- Knocked back: the wave takes them off their feet for a step, arms wheeling, then they dig in.
	blown = finish({
		{ 0.00, { lean = 0, bounce = 0, offsetZ = 0 } },
		{ 0.07, { lean = 0.55, headPitch = 0.4, bounce = 0.3, offsetZ = 0.5, armRx = 1.5, armLx = 1.5, armRz = 0.6, armLz = 0.6, legRx = 0.3, legLx = -0.2 } },
		{ 0.24, { lean = 0.42, headPitch = 0.2, bounce = 0.05, offsetZ = 1.35, armRx = -0.7, armLx = 2.3, armRz = 0.9, armLz = 0.4, legRx = -0.6, legLx = 0.45, twist = 0.25 } },
		{ 0.44, { lean = 0.12, headPitch = 0, bounce = -0.2, offsetZ = 1.6, armRx = 0.9, armLx = 0.2, armRz = 0.5, armLz = 0.8, legRx = 0.2, legLx = -0.35, twist = -0.15, spread = 0.2 } },
		{ 0.68, { lean = -0.3, headPitch = 0.25, bounce = -0.32, offsetZ = 0.9, armRx = 0.3, armLx = 0.9, armRz = 0.2, armLz = 0.3, legRx = 0.35, legLx = 0, twist = 0, spread = 0.1 } },
	}, 0.95),
	-- Straight up with both arms: the classic.
	jump = finish({
		{ 0.00, { bounce = 0, lean = 0 } },
		{ 0.09, { bounce = -0.32, lean = -0.2, armRx = -0.4, armLx = -0.4, armRz = 0.3, armLz = 0.3, headPitch = 0.2 } },
		{ 0.27, { bounce = 1.25, lean = 0.18, armRx = 2.9, armLx = 2.9, armRz = 0.45, armLz = 0.45, headPitch = 0.4, spread = 0.3, legRx = 0.3, legLx = -0.25 } },
		{ 0.42, { bounce = 1.4, lean = 0.22, armRx = 3.0, armLx = 2.8, armRz = 0.6, armLz = 0.6, headPitch = 0.42, spread = 0.36, legRx = -0.2, legLx = 0.3 } },
		{ 0.62, { bounce = -0.38, lean = -0.3, armRx = 2.2, armLx = 2.2, armRz = 0.7, armLz = 0.7, headPitch = 0.1, spread = 0.1, legRx = 0, legLx = 0 } },
	}, 0.9),
	-- Hands on the head, rocked back on the heels, then folding forward: "no. NO."
	mindblown = finish({
		{ 0.00, { lean = 0, bounce = 0 } },
		{ 0.11, { lean = 0.4, headPitch = 0.5, bounce = 0.12, armRx = 2.85, armLx = 2.85, armRz = -0.42, armLz = -0.42, offsetZ = 0.35 } },
		{ 0.30, { lean = 0.48, headPitch = 0.55, bounce = 0, sway = 0.14, offsetZ = 0.55 } },
		{ 0.48, { lean = 0.4, headPitch = 0.45, sway = -0.14, offsetZ = 0.5 } },
		{ 0.70, { lean = -0.62, headPitch = -0.2, bounce = -0.3, sway = 0, armRx = 2.6, armLx = 2.6, armRz = -0.35, armLz = -0.35, offsetZ = 0.2 } },
	}, 0.98),
	-- Duck and cover, then pop up with the arms thrown wide.
	duck = finish({
		{ 0.00, { bounce = 0, lean = 0 } },
		{ 0.09, { bounce = -0.95, lean = -0.6, headPitch = -0.45, armRx = 2.7, armLx = 2.7, armRz = -0.3, armLz = -0.3 } },
		{ 0.36, { bounce = -1.0, lean = -0.64, headPitch = -0.3 } },
		{ 0.52, { bounce = 0.42, lean = 0.2, headPitch = 0.35, armRx = 1.5, armLx = 1.5, armRz = 1.25, armLz = 1.25 } },
		{ 0.70, { bounce = 0.05, lean = 0.05, headPitch = 0.3, armRx = 1.3, armLx = 1.3, armRz = 1.1, armLz = 1.1 } },
	}, 0.95),
	-- Points at the stage and bounces on the spot: "did you SEE that?"
	point = finish({
		{ 0.00, { bounce = 0, lean = 0 } },
		{ 0.10, { bounce = 0.35, lean = 0.2, headPitch = 0.3, armRx = 1.62, armRz = -0.1, armLx = 0.3, armLz = 0.5, offsetZ = 0.3 } },
		{ 0.26, { bounce = -0.1, lean = 0.05, armRx = 1.5, offsetZ = 0.45 } },
		{ 0.40, { bounce = 0.5, lean = 0.12, armRx = 1.75, armLx = 2.4, armLz = 0.5, headYaw = 0.5 } },
		{ 0.56, { bounce = -0.1, lean = 0, armRx = 1.55, headYaw = -0.4 } },
		{ 0.72, { bounce = 0.4, lean = -0.1, armRx = 1.7, armLx = 1.2, headYaw = 0, offsetZ = 0.2 } },
	}, 0.95),
	-- Not converted: a flinch and a second look, then back to whatever they were doing.
	flinch = {
		{ 0.00, { lean = 0, bounce = 0, offsetZ = 0, armRx = 0, armLx = 0, headPitch = 0 } },
		{ 0.08, { lean = 0.32, bounce = 0.18, offsetZ = 0.4, armRx = 1.1, armLx = 1.0, armRz = 0.5, armLz = 0.5, headPitch = 0.3 } },
		{ 0.30, { lean = 0.2, bounce = 0, offsetZ = 0.5, armRx = 0.7, armLx = 0.5, headPitch = 0.2 } },
		{ 0.65, { lean = 0, bounce = 0, offsetZ = 0, armRx = 0, armLx = 0, armRz = 0.08, armLz = 0.08, headPitch = 0 } },
	},
}

-- Compiled: for each channel, its times and values.
local function compile(keys)
	local channels = {}
	for _, key in keys do
		for channel, value in key[2] do
			local track = channels[channel]
			if not track then
				track = { times = {}, values = {} }
				channels[channel] = track
			end
			table.insert(track.times, key[1])
			table.insert(track.values, value)
		end
	end
	return { length = keys[#keys][1], channels = channels }
end

for name, keys in RAW do
	CrowdClips[name] = compile(keys)
end

-- The reactions that convert someone, to pick from.
CrowdClips.converting = { "blown", "jump", "mindblown", "duck", "point" }

-- Channels that swap or flip when a figure plays a clip mirrored.
local MIRROR = { armRx = "armLx", armLx = "armRx", armRz = "armLz", armLz = "armRz", legRx = "legLx", legLx = "legRx" }
local FLIP = { twist = true, sway = true, headYaw = true, offsetX = true }

-- Writes the clip's pose at `seconds` into `out`. amplitude scales how far each value is from the
-- stance the clip ends in, so a figure at the back reacts less than one at the front.
function CrowdClips.sample(clip, seconds: number, out, mirrored: boolean?, amplitude: number?)
	local scale = amplitude or 1
	for channel, track in clip.channels do
		local times, values = track.times, track.values
		local count = #times
		local value
		if seconds <= times[1] then
			value = values[1]
		elseif seconds >= times[count] then
			value = values[count]
		else
			for i = 2, count do
				if seconds <= times[i] then
					local k = (seconds - times[i - 1]) / (times[i] - times[i - 1])
					k = k * k * (3 - 2 * k)
					value = values[i - 1] + (values[i] - values[i - 1]) * k
					break
				end
			end
		end
		local name = channel
		if mirrored then
			name = MIRROR[channel] or channel
			if FLIP[channel] then
				value = -value
			end
		end
		if scale ~= 1 then
			local rest = END[channel] or 0
			value = rest + (value - rest) * scale
		end
		out[name] = value
	end
end

return CrowdClips
