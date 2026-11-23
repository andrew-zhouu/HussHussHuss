-- The payout card shown after your own show-off: every multiplier lands one by one, then the
-- total counts up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Venues = require(ReplicatedStorage.Shared.Venues)
local Audio = require(script.Parent.Parent.Audio)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local Results = {}

Results.closed = Signal.new()
Results.visible = false

local C = Theme.colors
local card
local token = 0

function Results.hide()
	if card then
		card:Destroy()
		card = nil
	end
	if Results.visible then
		Results.visible = false
		Hud.suppressShowButton = false
		Results.closed:Fire()
	end
end

function Results.show(result, info)
	Results.hide()
	token += 1
	local myToken = token
	Results.visible = true
	Hud.suppressShowButton = true
	local move = Config.Moves[info.move]
	local venue = Venues.get(result.venue or info.venue) or Venues.list[1]
	local lines = {
		{ "HUSS Energy spent", Format.number(result.spent), C.energy },
		{ move.name, Format.mult(result.movePower * result.conversion), C.purple },
		{ string.format("Crowd inspired  %d / %d", result.inspired, result.npcCount), Format.mult(result.crowdMult), C.pink },
	}
	if result.rehyped > 0 then
		lines[3][1] ..= string.format("  (%d already HUSSing!)", result.rehyped)
	end
	if (result.venueMult or 1) > 1 then
		table.insert(lines, { venue.name .. " stage", Format.mult(result.venueMult), venue.color })
	end
	if result.fullMult > 1 then
		table.insert(lines, { "FULL SEND", Format.mult(result.fullMult), C.orange })
	end
	if result.chainMult > 1 then
		table.insert(lines, { "Show-off chain", Format.mult(result.chainMult), C.green })
	end
	if result.powerMult > 1.001 then
		table.insert(lines, { "Rank & boosts", Format.mult(result.powerMult), C.power })
	end
	if result.townBonus > 1 then
		table.insert(lines, { "EVERYONE HERE LOCKED IN", Format.mult(result.townBonus), C.red })
	end

	local height = 150 + #lines * 34 + 96
	card = Kit.make("TextButton", {
		Name = "Results",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.46),
		Size = UDim2.fromOffset(520, height),
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 25,
		Parent = Hud.elements().root,
	})
	Kit.corner(card, 24)
	Kit.stroke(card, C.stroke, 5)
	local title = Kit.text({ Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 56), Font = Theme.fontComic, Text = result.townBonus > 1 and (string.upper(venue.name) .. " LOCKED IN!") or ((result.firstHere and venue.order > 1) and (venue.name .. " DEBUT!") or (result.inspired >= 10 and "THEY'RE HUSSING!" or "SHOWED OFF!")), TextSize = 54, TextColor3 = C.orange, ZIndex = 26, Parent = card })
	Kit.textStroke(title, C.stroke, 4)
	local scale = Kit.scaleOf(card)
	scale.Scale = 0.6
	Kit.tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)

	local rows = {}
	for index, line in lines do
		local y = 78 + (index - 1) * 34
		local name = Kit.text({ Position = UDim2.fromOffset(34, y), Size = UDim2.new(1, -190, 0, 30), Text = line[1], TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, ZIndex = 26, Parent = card })
		local value = Kit.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -34, 0, y), Size = UDim2.fromOffset(150, 30), Font = Theme.fontNumber, Text = line[2], TextSize = 22, TextColor3 = line[3], TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 1, ZIndex = 26, Parent = card })
		Kit.textStroke(value, C.stroke, 2)
		rows[index] = { name, value }
	end
	local totalY = 78 + #lines * 34 + 12
	local divider = Kit.frame({ Position = UDim2.fromOffset(30, totalY), Size = UDim2.new(1, -60, 0, 3), BackgroundColor3 = C.panelLighter, ZIndex = 26, Parent = card })
	Kit.corner(divider, 2)
	local total = Kit.text({ Position = UDim2.fromOffset(0, totalY + 10), Size = UDim2.new(1, 0, 0, 60), Font = Theme.fontComic, Text = "", TextSize = 60, TextColor3 = C.power, ZIndex = 26, Parent = card })
	Kit.textStroke(total, C.stroke, 4)
	local caption = Kit.text({ Position = UDim2.fromOffset(0, totalY + 70), Size = UDim2.new(1, 0, 0, 22), Font = Theme.fontBody, Text = "HUSS POWER", TextSize = 16, TextColor3 = C.sub, ZIndex = 26, Parent = card })
	local tapHint = Kit.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.new(1, 0, 0, 20), Font = Theme.fontBody, Text = "tap to continue", TextSize = 14, TextColor3 = C.sub, TextTransparency = 1, ZIndex = 26, Parent = card })
	caption.TextTransparency = 0

	card.Activated:Connect(function()
		if token == myToken then
			Results.hide()
		end
	end)

	task.spawn(function()
		for index, pair in rows do
			if token ~= myToken then
				return
			end
			Kit.tween(pair[1], 0.12, { TextTransparency = 0 })
			Kit.tween(pair[2], 0.12, { TextTransparency = 0 })
			Kit.pop(pair[2], 0.3, 0.2)
			Audio.play("ding", { pitch = 0.9 + index * 0.08 })
			task.wait(0.16)
		end
		-- Count the total up.
		local start = os.clock()
		local duration = 0.7
		while token == myToken and os.clock() - start < duration do
			local k = (os.clock() - start) / duration
			total.Text = "+" .. Format.number(result.payout * (1 - (1 - k) ^ 3)) .. " ⚡"
			RunService.RenderStepped:Wait()
		end
		if token ~= myToken then
			return
		end
		total.Text = "+" .. Format.number(result.payout) .. " ⚡"
		Kit.pop(total, 0.35, 0.3)
		Audio.play("chime")
		Kit.tween(tapHint, 0.3, { TextTransparency = 0.2 })
		task.wait(result.firstShow and 6 or 3.2)
		if token == myToken then
			Results.hide()
		end
	end)
end

return Results
