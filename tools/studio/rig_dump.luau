-- Measures the R15 rig Roblox builds today, as JSON for assets/blender/rigs/.
--
-- Run it on the SERVER of a Studio playtest (Studio's command bar, or an assistant's
-- execute_luau). It builds the character Roblox makes from an empty HumanoidDescription,
-- reads every part size and every joint, and removes the character again.
--
-- Why this exists: the Blender proxy rig is generated from these numbers, so an animation
-- authored on it lands on the same joints in the game. Re-run it if Roblox changes its
-- default rig, and regenerate the proxy with tools/blender/huss_rig.py.

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local function round(n: number): number
	return math.round(n * 10000) / 10000
end

local function v3(v: Vector3)
	return { round(v.X), round(v.Y), round(v.Z) }
end

local model = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
model.Name = "RigProbe"
model:PivotTo(CFrame.new(0, 500, 0))
for _, d in model:GetDescendants() do
	if d:IsA("BasePart") then
		d.Anchored = true
	end
end
model.Parent = workspace
task.wait(0.5)

local humanoid = model:FindFirstChildOfClass("Humanoid")
local root = model:FindFirstChild("HumanoidRootPart")
local out = {
	hipHeight = round(humanoid.HipHeight),
	rootSize = v3(root.Size),
	scale = round(model:GetScale()),
	parts = {},
	joints = {},
	jointClasses = {},
}
for _, d in model:GetDescendants() do
	if d:IsA("BasePart") and d.Parent == model then
		out.parts[d.Name] = { size = v3(d.Size) }
	elseif d:IsA("Motor6D") then
		-- Older rigs: the joint frames are C0 / C1.
		out.jointClasses.Motor6D = (out.jointClasses.Motor6D or 0) + 1
		out.joints[d.Name] = { parent = d.Part0.Name, child = d.Part1.Name, a0 = v3(d.C0.Position), a1 = v3(d.C1.Position), rotated = d.C0.Rotation ~= CFrame.identity or d.C1.Rotation ~= CFrame.identity }
	elseif d:IsA("AnimationConstraint") then
		-- Current rigs: the joint frames are two RigAttachments.
		out.jointClasses.AnimationConstraint = (out.jointClasses.AnimationConstraint or 0) + 1
		local a0, a1 = d.Attachment0, d.Attachment1
		out.joints[d.Name] = { parent = a0.Parent.Name, child = a1.Parent.Name, a0 = v3(a0.Position), a1 = v3(a1.Position), rotated = a0.CFrame.Rotation ~= CFrame.identity or a1.CFrame.Rotation ~= CFrame.identity }
	end
end
model:Destroy()
return HttpService:JSONEncode(out)
