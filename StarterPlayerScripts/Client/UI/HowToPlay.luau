-- HOW TO PLAY (build spec section 5): a button in SETTINGS (the Glaze window and the classic settings) that opens a
-- small card: four short lines with icons and the keys of the input in use, and GOT IT. It changes nothing in the
-- profile. The Glaze window's button stands under the code card (SettingsWindow.addFooter, one line there); the
-- classic settings have no room for another card, so there the button stands at the right end of the credit line
-- (found by its text while that window is open, no edit to Panels).

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local HowToPlay = {}

HowToPlay.LINES = {
	{ icon = "energy", text = "HUSS to fill your Energy", keys = { mouse = "F", touch = "TAP", gamepad = Enum.KeyCode.ButtonR2 } },
	{ icon = "party", text = "Take it to a stage", keys = { mouse = "W A S D", touch = "DRAG", gamepad = Enum.KeyCode.Thumbstick1 } },
	{ icon = "power", text = "SHOW OFF for HUSS Power", keys = { mouse = "E", touch = "TAP", gamepad = Enum.KeyCode.ButtonY } },
	{ icon = "upgrades", text = "Spend it", keys = {} },
}

local gui = nil
HowToPlay.isOpen = false

local function inputMode(): string
	local last = UserInputService:GetLastInputType()
	if Hud.class == "console" or string.find(last.Name, "Gamepad") ~= nil then
		return "gamepad"
	elseif Hud.touchLayout then
		return "touch"
	end
	return "mouse"
end

function HowToPlay.close()
	if gui then
		gui:Destroy()
		gui = nil
	end
	HowToPlay.isOpen = false
end

function HowToPlay.open()
	HowToPlay.close()
	local glaze = Theme.look == "glaze"
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = Kit.make("ScreenGui", { Name = "HussHowToPlay", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 7 })
	local dim = Kit.make("TextButton", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, Selectable = false, Parent = gui })
	dim.Activated:Connect(HowToPlay.close)
	-- The card, at the HUD's scale.
	local holder = Kit.frame({ Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(560, 420), BackgroundColor3 = glaze and Color3.fromHex("#FFF6E6") or Color3.fromRGB(32, 36, 56), ZIndex = 2, Parent = gui })
	Kit.corner(holder, 26)
	Kit.stroke(holder, Theme.ink, glaze and 5 or 3)
	local scale = Instance.new("UIScale")
	scale.Scale = math.max(0.5, Hud.elements().root.UIScale.Scale)
	scale.Parent = holder
	local textColor = glaze and Theme.ink or Color3.new(1, 1, 1)
	Kit.text({ Name = "Title", Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 44), Font = Theme.fontDisplay, Text = "HOW TO PLAY", TextSize = 38, TextColor3 = textColor, ZIndex = 3, Parent = holder })
	local mode = inputMode()
	for index, line in HowToPlay.LINES do
		local y = 76 + (index - 1) * 64
		local row = Kit.frame({ Name = "Line" .. index, Position = UDim2.fromOffset(28, y), Size = UDim2.new(1, -56, 0, 56), ZIndex = 3, Parent = holder })
		Kit.icon(line.icon, { Name = "Icon", Size = 54, Look = glaze and "glaze" or nil, Position = UDim2.fromOffset(0, 1), ZIndex = 4, Parent = row })
		Kit.text({ Name = "Text", Position = UDim2.fromOffset(68, 0), Size = UDim2.new(1, -170, 1, 0), Font = Theme.fontDisplay, Text = string.upper(line.text), TextSize = 22, TextColor3 = textColor, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 4, Parent = row })
		local key = line.keys[mode]
		if typeof(key) == "EnumItem" then
			local ok, image = pcall(function()
				return UserInputService:GetImageForKeyCode(key)
			end)
			if ok and type(image) == "string" and image ~= "" then
				Kit.make("ImageLabel", { Name = "Key", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Image = image, ZIndex = 4, Parent = row })
			else
				key = key.Name
			end
		end
		if type(key) == "string" then
			local cap = Kit.frame({ Name = "Key", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromRGB(236, 238, 248), ZIndex = 4, Parent = row })
			Kit.corner(cap, 9)
			Kit.stroke(cap, Theme.ink, 2.5)
			local label = Kit.text({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontUI, Text = key, TextSize = 20, TextColor3 = Theme.ink, ZIndex = 5, Parent = cap })
			Kit.padding(label, 10, 0, 10, 0)
		end
	end
	local gotIt = Kit.chunky({ Name = "HowToPlayGotIt", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(220, 62), Color = "green", Font = Theme.fontDisplay, Text = "GOT IT", TextSize = 30, ZIndex = 4, Parent = holder }, HowToPlay.close)
	gui.Parent = playerGui
	HowToPlay.isOpen = true
	if mode == "gamepad" then
		GuiService.SelectedObject = gotIt
	end
	if not Kit.still() then
		Kit.pop(holder, 0.08, 0.3)
	end
end

-- The settings' button: a chunky HOW TO PLAY.
function HowToPlay.button(props)
	return Kit.chunky({
		Name = "HowToPlay",
		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size or UDim2.fromOffset(260, 56),
		Color = "blue",
		Font = Theme.fontDisplay,
		Icon = "star",
		Text = "HOW TO PLAY",
		TextSize = props.TextSize or 24,
		ZIndex = props.ZIndex,
		Parent = props.Parent,
	}, HowToPlay.open)
end

function HowToPlay.init()
	-- The Glaze SETTINGS window: under the code card (its footer hook).
	local SettingsWindow = require(script.Parent.SettingsWindow)
	SettingsWindow.addFooter = function(face, z, L)
		local cd = L.codes
		HowToPlay.button({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -cd.right, 0, cd.y + cd.height + 14),
			Size = UDim2.fromOffset(cd.width, 54),
			TextSize = 24,
			ZIndex = z + 4,
			Parent = face,
		})
	end
	-- The classic settings (a tab of the classic REWARDS window, no room for another card): the button at the right
	-- end of its credit line, found by its text while that window is open (no edit to Panels).
	local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
	local Panels = require(script.Parent.Panels)
	local credit = Config.GAME_NAME .. "  ·  by " .. Config.STUDIO_NAME
	task.spawn(function()
		while true do
			task.wait(0.25)
			if Theme.look == "classic" and Panels.current == "more" then
				local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
				for _, item in playerGui and playerGui:GetDescendants() or {} do
					if item:IsA("TextLabel") and item.Text == credit and item.Parent and not item.Parent:FindFirstChild("HowToPlay") then
						HowToPlay.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0, item.Position.Y.Offset + item.Size.Y.Offset / 2), Size = UDim2.fromOffset(190, 40), TextSize = 19, ZIndex = item.ZIndex + 1, Parent = item.Parent })
					end
				end
			end
		end
	end)
end

return HowToPlay
