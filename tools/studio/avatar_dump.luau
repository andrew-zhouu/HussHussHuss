-- Measures a PLAYER's live avatar as a rig spec for assets/blender/rigs/ (the same JSON shape as
-- r15_default.json, which tools/studio/rig_dump.luau makes), plus the accessories.
--
-- Run it on the SERVER of a Studio playtest (Studio's command bar, or an assistant's
-- execute_luau) while the player stands still. Set PLAYER below (nil = the first player).
-- Nothing is created or changed. The result is numbers only: no meshes, no asset ids.
--
--   hipHeight, rootSize, scale   Humanoid.HipHeight, the HumanoidRootPart's size, Model:GetScale()
--   parts[name].size             the 15 R15 parts (and the root)
--   joints                       parent first, as r15_default.json: a0 / a1 are the joint frames'
--                                positions in the parent's / child's space. a0cf / a1cf are the
--                                full frames (x, y, z, R00..R22), kept because a real avatar's
--                                RigAttachments may be rotated; `rotated` says whether either is.
--   accessories                  one per Accessory: the body part its handle is attached to, the
--                                handle's size, and the handle's CFrame in that part's space
--                                (x, y, z, R00..R22). The handle's box is what tools/blender draws.
--   bodyScales                   the HumanoidDescription's scale numbers, for the record
--
-- tools/blender/huss_replay.py reads this file to replay a clip on this avatar.

local PLAYER: string? = nil

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local function round(n: number): number
	return math.round(n * 10000) / 10000
end

local function v3(v: Vector3)
	return { round(v.X), round(v.Y), round(v.Z) }
end

local function cf12(cf: CFrame)
	local c = { cf:GetComponents() }
	for i, v in c do
		c[i] = round(v)
	end
	return c
end

local ORDER = {
	"Root", "Waist", "Neck", "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist",
	"RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle",
}

local player = PLAYER and Players:FindFirstChild(PLAYER) or Players:GetPlayers()[1]
assert(player, "no player")
local model = player.Character
assert(model, "no character")
local humanoid = model:FindFirstChildOfClass("Humanoid")
local root = model:FindFirstChild("HumanoidRootPart")

local out = {
	name = "avatar_" .. string.lower(player.Name),
	about = string.format("The live R15 avatar of %s, measured with tools/studio/avatar_dump.luau on %s. Roblox coordinates in studs: +X is the character's right, +Y is up, the character faces -Z.", player.Name, os.date("!%Y-%m-%d")),
	units = "studs",
	hipHeight = round(humanoid.HipHeight),
	rootSize = v3(root.Size),
	scale = round(model:GetScale()),
	rigType = humanoid.RigType.Name,
	parts = {},
	joints = {},
	accessories = {},
}

local found = {}
for _, d in model:GetDescendants() do
	if d:IsA("BasePart") and d.Parent == model then
		out.parts[d.Name] = { size = v3(d.Size) }
	elseif d:IsA("Motor6D") and d.Part0 and d.Part1 then
		found[d.Name] = { parent = d.Part0.Name, child = d.Part1.Name, f0 = d.C0, f1 = d.C1 }
	elseif d:IsA("AnimationConstraint") and d.Attachment0 and d.Attachment1 then
		found[d.Name] = { parent = d.Attachment0.Parent.Name, child = d.Attachment1.Parent.Name, f0 = d.Attachment0.CFrame, f1 = d.Attachment1.CFrame }
	end
end
for _, name in ORDER do
	local j = found[name]
	if j then
		table.insert(out.joints, {
			name = name, parent = j.parent, child = j.child,
			a0 = v3(j.f0.Position), a1 = v3(j.f1.Position),
			a0cf = cf12(j.f0), a1cf = cf12(j.f1),
			rotated = j.f0.Rotation ~= CFrame.identity or j.f1.Rotation ~= CFrame.identity,
		})
	end
end

for _, accessory in model:GetChildren() do
	if accessory:IsA("Accessory") then
		local handle = accessory:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			-- The handle is held by an AccessoryRigidConstraint (or, on older avatars, an AccessoryWeld).
			local part
			for _, joint in handle:GetDescendants() do
				if joint:IsA("RigidConstraint") and joint.Attachment0 and joint.Attachment1 then
					part = joint.Attachment0.Parent ~= handle and joint.Attachment0.Parent or joint.Attachment1.Parent
				elseif joint:IsA("JointInstance") and joint.Part0 and joint.Part1 then
					part = joint.Part0 ~= handle and joint.Part0 or joint.Part1
				end
			end
			if part and part ~= handle then
				table.insert(out.accessories, {
					name = accessory.Name,
					type = accessory.AccessoryType.Name,
					part = part.Name,
					size = v3(handle.Size),
					cframe = cf12(part.CFrame:ToObjectSpace(handle.CFrame)),
				})
			end
		end
	end
end
table.sort(out.accessories, function(a, b)
	return a.name < b.name
end)

local ok, description = pcall(function()
	return humanoid:GetAppliedDescription()
end)
if ok and description then
	out.bodyScales = {
		height = round(description.HeightScale), width = round(description.WidthScale), depth = round(description.DepthScale),
		head = round(description.HeadScale), bodyType = round(description.BodyTypeScale), proportion = round(description.ProportionScale),
	}
end
return HttpService:JSONEncode(out)
