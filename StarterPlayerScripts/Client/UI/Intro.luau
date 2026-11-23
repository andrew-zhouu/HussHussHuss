-- Opening card for brand-new players: three lines that set up the whole joke, then the court.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local State = require(script.Parent.Parent.State)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Intro = {}

local C = Theme.colors

local LINES = {
	{ text = "IN THIS TOWN...", size = 46, color = Color3.fromRGB(235, 238, 255), at = 0.2, y = -70 },
	{ text = "EVERYONE'S OUT PARTYING.", size = 52, color = C.pink, at = 1.25, y = -8 },
	{ text = "EXCEPT ME.", size = 92, color = C.orange, at = 2.45, y = 76 },
}
local HOLD_UNTIL = 3.9

local function play()
	local root = Hud.elements().root
	local overlay = Kit.frame({
		Name = "Intro",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		ZIndex = 100,
		Parent = root,
	})
	local labels = {}
	for _, line in LINES do
		local label = Kit.text({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, line.y),
			Size = UDim2.fromOffset(1100, line.size + 16),
			Font = Theme.fontComic,
			Text = line.text,
			TextSize = line.size,
			TextColor3 = line.color,
			TextTransparency = 1,
			ZIndex = 101,
			Parent = overlay,
		})
		local stroke = Kit.textStroke(label, C.stroke, 4)
		stroke.Transparency = 1
		table.insert(labels, { label = label, stroke = stroke, line = line })
	end

	local skipped = false
	local connection = UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.Keyboard then
			skipped = true
		end
	end)

	local start = os.clock()
	local shown = 0
	while not skipped and os.clock() - start < HOLD_UNTIL do
		local t = os.clock() - start
		for index, entry in labels do
			if index > shown and t >= entry.line.at then
				shown = index
				Kit.tween(entry.label, 0.25, { TextTransparency = 0 })
				Kit.tween(entry.stroke, 0.25, { Transparency = 0 })
				Kit.pop(entry.label, index == #labels and 0.5 or 0.15, 0.3)
			end
		end
		task.wait()
	end
	connection:Disconnect()
	Kit.tween(overlay, 0.7, { BackgroundTransparency = 1 })
	for _, entry in labels do
		Kit.tween(entry.label, 0.5, { TextTransparency = 1 })
		Kit.tween(entry.stroke, 0.5, { Transparency = 1 })
	end
	task.wait(0.75)
	overlay:Destroy()
end

function Intro.init()
	State.onReady(function()
		local counters = State.get("counters") or {}
		if (State.get("tutorial") or Config.Tutorial.DONE) == Config.Tutorial.HUSS and (counters.showOffs or 0) == 0 then
			play()
		end
	end)
end

return Intro
