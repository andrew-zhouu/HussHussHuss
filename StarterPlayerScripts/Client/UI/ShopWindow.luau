-- SHOP in the Glaze mode (UI Overhaul 2.0, Stage 3B; board `shop`): the honest coming-soon storefront.
-- A striped awning with its scalloped edge, the NOT OPEN YET sign while nothing can be bought, the game
-- passes (five tall cards) and the boosts (six wide ones). A product whose id is 0 has no price and no
-- button: a COMING SOON ribbon. A product with a real id shows its price on a green button that calls
-- the existing purchase path (the Robux prompt, as the classic store does); an owned pass says OWNED.
-- While a real sale is on (Store.luau, Config.Sale: off until Andrew fills it in) the sign under the awning
-- names it with the time left, and each item truly on offer wears its percentage off and its regular price
-- struck through beside the price on its button. Nothing is shown as on sale that is not.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Sale = require(ReplicatedStorage.Shared.Sale)
local State = require(script.Parent.Parent.State)
local Glaze = require(script.Parent.Glaze)
local Kit = require(script.Parent.Kit)
local Store = require(script.Parent.Store)
local Theme = require(script.Parent.Theme)

local ShopWindow = {}

local GW = Theme.glazeWindow
local INK = Theme.ink

-- Each product's tile colour (the board's; the icon is the product's own, Config's).
local TILE = {
	doubleEnergy = "cyan", doublePower = "gold", turboAuto = "purple", bigLungs = "blue", vip = "pink",
	refill = "cyan", boostPower = "gold", boostEnergy = "cyan", powerSmall = "gold", powerBig = "gold", serverHype = "pink",
}

-- The lab's stand-ins (DevTools `shop test`): ids to show a product as for sale with (Store's table), and a
-- function that receives a purchase instead of the Robux prompt. Empty outside the lab.
ShopWindow.testIds = Store.testIds
ShopWindow.testPrompt = nil

-- The board's geometry (menus.css `.awn`, `.scl`, `.soon`, `.pg`, `.it`), design pixels inside the window.
local function layout(compact: boolean)
	local passHeight = compact and 168 or 142
	local productHeight = compact and 112 or 90
	local passTop = 190
	-- As many rows as the game has passes and boosts (the board draws one and two); the window grows and
	-- its body scrolls when they do not fit.
	local passRows = math.max(1, math.ceil(#Config.Passes / 5))
	local productRows = math.max(1, math.ceil(#Config.Products / 3))
	local productHead = passTop + passRows * passHeight + (passRows - 1) * 18 + 30
	local productTop = productHead + 40
	return {
		window = Vector2.new(1184, productTop + productRows * productHeight + (productRows - 1) * 16 + 18 + (compact and 16 or 0)),
		drop = compact and 0 or 10,
		awning = { height = 66, stripe = 48, scallop = 48, scallopStep = 44, scallopHeight = 22 },
		sign = { y = 100, height = 40, width = 660 },
		passes = { head = 152, top = passTop, columns = 5, gap = 16, height = passHeight },
		products = { head = productHead, top = productTop, columns = 3, gapX = 18, gapY = 16, height = productHeight },
		card = { tile = 62, name = 18, line = 12, nameTop = compact and 12 or 16 },
	}
end
local LAYOUTS = { wide = layout(false), compact = layout(true) }

local function idOf(entry): number
	return Store.idOf(entry)
end

-- What a buy button says: the price, and before it, while the item is truly on offer, its regular price
-- struck through and smaller.
local SALE = { flagText = 15, flagHeight = 26, flagTilt = 7, wasSize = 15, wasColour = "#DFF7C8" }
local function priceText(entry, isPass: boolean, offer): string
	if offer then
		return string.format('<font size="%d" color="%s"><s>R$ %d</s></font>  R$ %d', SALE.wasSize, SALE.wasColour, offer.regular, offer.price)
	end
	return "R$ " .. tostring(Store.price(entry, isPass))
end

-- The existing purchase path (Rewards.luau's store): a pass's or a product's Robux prompt.
local function purchase(entry, isPass: boolean)
	local id = idOf(entry)
	if id <= 0 then
		return
	end
	if isPass and (State.get("passes") or {})[entry.key] then
		return
	end
	if ShopWindow.testPrompt then
		ShopWindow.testPrompt(entry.key, id, isPass)
		return
	end
	if isPass then
		MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, id)
	else
		MarketplaceService:PromptProductPurchase(Players.LocalPlayer, id)
	end
end

local function awning(ctx, L, inside: Vector2)
	local a = L.awning
	local z = ctx.z
	local G = GW.awning
	-- The scallops first (under the awning's bottom edge), clipped to the window's width.
	local clip = Kit.frame({ Name = "Scallops", Position = UDim2.fromOffset(0, a.height - 4 - 24), Size = UDim2.new(1, 0, 0, 24 + 4 + a.scallopHeight + 4), ClipsDescendants = true, ZIndex = z + 1, Parent = ctx.face })
	local count = math.ceil(inside.X / a.scallopStep) + 1
	local total = count * a.scallop - (count - 1) * 4
	local x0 = math.floor((inside.X - total) / 2)
	for i = 0, count - 1 do
		local even = i % 2 == 1
		local s = Kit.frame({ Name = "Scallop", Position = UDim2.fromOffset(x0 + i * a.scallopStep + 2, 2), Size = UDim2.fromOffset(a.scallop - 4, 24 + a.scallopHeight - 2), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z + 1, Parent = clip })
		Kit.corner(s, a.scallop / 2)
		Kit.stroke(s, INK, 4)
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = even and ColorSequence.new(G[2], G[4]) or ColorSequence.new(G[1], G[3])
		g.Parent = s
	end
	-- The awning: stripes in a rounded-top band (a CanvasGroup rounds the corners; the frame round it
	-- cuts the bottom straight).
	local holder = Kit.frame({ Name = "Awning", Size = UDim2.new(1, 0, 0, a.height), ClipsDescendants = true, ZIndex = z + 2, Parent = ctx.face })
	local band = Kit.make("CanvasGroup", { Name = "Band", Size = UDim2.new(1, 0, 0, a.height + 40), BackgroundColor3 = G[2], BorderSizePixel = 0, ZIndex = z + 2, Parent = holder })
	Kit.corner(band, Glaze.WINDOW[ctx.compact and "compact" or "wide"].radius - Glaze.WINDOW.border)
	for i = 0, math.ceil(inside.X / (2 * a.stripe)) do
		Kit.frame({ Name = "Stripe", Position = UDim2.fromOffset(i * 2 * a.stripe, 0), Size = UDim2.new(0, a.stripe, 1, 0), BackgroundColor3 = G[1], ZIndex = z + 2, Parent = band })
	end
	local light = Kit.frame({ Name = "Light", Size = UDim2.new(1, 0, 0, a.height), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = z + 3, Parent = band })
	local lg = Instance.new("UIGradient")
	lg.Rotation = 90
	lg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.6, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.61, Color3.fromRGB(120, 0, 70)), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 0, 70)) })
	lg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 0.82) })
	lg.Parent = light
	Kit.frame({ Name = "Edge", Position = UDim2.fromOffset(0, a.height - 4), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = INK, ZIndex = z + 3, Parent = holder })
end

local function card(ctx, entry, isPass: boolean, position: UDim2, size: Vector2, L)
	local z = ctx.z
	local c = L.card
	local face = Glaze.plate({ Name = "Store_" .. entry.key, Position = position, Size = size, ZIndex = z + 4, Parent = ctx.face })
	Glaze.tile({ Position = UDim2.fromOffset(8, 8), Size = c.tile, Radius = 17, Color = TILE[entry.key] or "blue", Icon = entry.icon, ZIndex = z + 6, Parent = face })
	local nameText = string.upper(entry.name)
	if isPass then
		Kit.text({ Name = "Name", Position = UDim2.fromOffset(82, c.nameTop - 4), Size = UDim2.new(1, -82 - 6, 0, 44), Font = Theme.fontDisplay, Text = nameText, TextSize = c.name, TextWrapped = true, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 6, Parent = face })
		Kit.text({ Name = "Line", Position = UDim2.fromOffset(10, 80), Size = UDim2.new(1, -18, 0, size.Y - 80 - 20), Font = Theme.fontBody, Text = entry.desc, TextSize = ctx.size(c.line), TextWrapped = true, TextColor3 = GW.soft, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 6, Parent = face })
	else
		Kit.text({ Name = "Name", Position = UDim2.fromOffset(82, 10), Size = UDim2.new(1, -82 - 10, 0, c.name + 4), Font = Theme.fontDisplay, Text = nameText, TextSize = c.name, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z + 6, Parent = face })
		Kit.text({ Name = "Line", Position = UDim2.fromOffset(82, 34), Size = UDim2.new(1, -82 - 8, 0, size.Y - 34 - 18), Font = Theme.fontBody, Text = entry.desc, TextSize = ctx.size(c.line), TextWrapped = true, TextColor3 = GW.soft, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = z + 6, Parent = face })
	end
	-- Where the ribbon or the button sits: centred under a tall card, at the right under a wide one.
	local anchor = isPass and Vector2.new(0.5, 0.5) or Vector2.new(1, 0.5)
	local at = isPass and UDim2.new(0.5, 0, 1, 0) or UDim2.new(1, -12, 1, 0)
	local id = idOf(entry)
	local item = { entry = entry, isPass = isPass }
	if id <= 0 then
		Glaze.ribbon({ AnchorPoint = anchor, Position = at, TextSize = ctx.size(13), ZIndex = z + 8, Parent = face })
		return item
	end
	-- For sale: the price on a green button (no lip-less look-alike: it is pressable), OWNED once owned. On offer
	-- in a real sale (Store.offer): the regular price struck through before the price, on a wider button, and
	-- the percentage off on a red flag on the card's corner.
	local offer = Store.offer(entry, isPass)
	item.offer = offer
	item.button = Kit.chunky({
		Name = "Buy_" .. entry.key,
		AnchorPoint = anchor,
		Position = at + UDim2.fromOffset(0, 2),
		Size = UDim2.fromOffset((isPass and 150 or 132) + (offer and 30 or 0), 40),
		Color = "green",
		Text = priceText(entry, isPass, offer),
		RichText = true,
		TextSize = 21,
		Radius = 13,
		Lip = 6,
		ZIndex = z + 8,
		Parent = face,
	}, function()
		purchase(entry, isPass)
	end)
	if offer then
		item.flag = Kit.tag({ Name = "Off", Text = string.format("-%d%%", offer.percent), Color = "red", Font = Theme.fontDisplay, TextSize = SALE.flagText, Height = SALE.flagHeight, PadX = 9, StrokeThickness = 3, ZIndex = z + 9, Parent = face })
		item.flag.AnchorPoint = Vector2.new(1, 0)
		item.flag.Position = UDim2.new(1, 8, 0, -9)
		item.flag.Rotation = SALE.flagTilt
	end
	if isPass then
		item.owned = Glaze.statePlate({ Name = "Owned", AnchorPoint = anchor, Position = at, Size = UDim2.fromOffset(150, 34), Kind = "list", Icon = "check", IconSize = 24, Text = "OWNED", TextSize = 16, ZIndex = z + 8, Parent = face })
	end
	return item
end

local function build(ctx)
	local L = ctx.compact and LAYOUTS.compact or LAYOUTS.wide
	local z = ctx.z
	local inside = ctx.inside
	awning(ctx, L, inside)

	local anySoon = false
	for _, list in { Config.Passes, Config.Products } do
		for _, entry in list do
			if idOf(entry) <= 0 then
				anySoon = true
			end
		end
	end
	-- The sign under the awning: a sale that is truly on (its name, the most it takes off, the time left, by the
	-- second), else NOT OPEN YET while anything here is still coming.
	local sale = Store.sale()
	if sale then
		local s = L.sign
		local width = ctx.compact and 760 or s.width
		local sign = Glaze.plate({ Name = "SaleSign", Position = UDim2.new(0.5, -width / 2, 0, s.y), Size = Vector2.new(width, s.height), Radius = 14, ZIndex = z + 4, Parent = ctx.face })
		local row = Kit.frame({ Name = "Row", Size = UDim2.fromScale(1, 1), ZIndex = z + 6, Parent = sign })
		Kit.list(row, Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
		Kit.icon("timer", { Size = 30, LayoutOrder = 1, ZIndex = z + 6, Parent = row })
		Kit.text({ Name = "Name", Size = UDim2.new(0, 0, 1, 0), Position = UDim2.fromOffset(0, 2), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = sale.name, TextSize = 20, TextColor3 = GW.soonPink, LayoutOrder = 2, ZIndex = z + 6, Parent = row })
		local line = Kit.text({ Name = "Line", Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontBody, Text = "", TextSize = ctx.size(14), TextColor3 = INK, LayoutOrder = 3, ZIndex = z + 6, Parent = row })
		local over = false
		local function tick()
			if over or not line.Parent then
				return
			end
			local left = sale.ends - workspace:GetServerTimeNow()
			if left <= 0 then
				-- Over: the shop as it is without it (built again from another thread: this one is the countdown's,
				-- which the rebuild stops).
				over = true
				task.defer(ctx.rebuild)
				return
			end
			line.Text = string.format("Up to %d%% off  ·  ends in %s", sale.best, Sale.leftText(left))
		end
		tick()
		ctx.every(1, tick)
	elseif anySoon then
		local s = L.sign
		local width = ctx.compact and 760 or s.width
		local sign = Glaze.plate({ Name = "Sign", Position = UDim2.new(0.5, -width / 2, 0, s.y), Size = Vector2.new(width, s.height), Radius = 14, ZIndex = z + 4, Parent = ctx.face })
		local row = Kit.frame({ Name = "Row", Size = UDim2.fromScale(1, 1), ZIndex = z + 6, Parent = sign })
		Kit.list(row, Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
		Kit.icon("calendar", { Size = 30, LayoutOrder = 1, ZIndex = z + 6, Parent = row })
		Kit.text({ Size = UDim2.new(0, 0, 1, 0), Position = UDim2.fromOffset(0, 2), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontDisplay, Text = "NOT OPEN YET", TextSize = 20, TextColor3 = GW.soonPink, LayoutOrder = 2, ZIndex = z + 6, Parent = row })
		Kit.text({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Font = Theme.fontBody, Text = "Everything here will be available when the game launches.", TextSize = ctx.size(14), TextColor3 = INK, LayoutOrder = 3, ZIndex = z + 6, Parent = row })
	end

	local items = {}
	local p = L.passes
	Glaze.head({ Position = UDim2.fromOffset(30, p.head), Text = "GAME PASSES", Chip = "YOURS FOREVER", ChipColor = "gold", ChipSize = ctx.size(13), ZIndex = z + 4, Parent = ctx.face })
	local passWidth = (inside.X - 48 - (p.columns - 1) * p.gap) / p.columns
	for index, pass in Config.Passes do
		local column = (index - 1) % p.columns
		local row = (index - 1) // p.columns
		table.insert(items, card(ctx, pass, true, UDim2.fromOffset(24 + column * (passWidth + p.gap), p.top + row * (p.height + 18)), Vector2.new(passWidth, p.height), L))
	end
	local q = L.products
	Glaze.head({ Position = UDim2.fromOffset(30, q.head), Text = "BOOSTS", Chip = "ONE-TIME", ChipColor = "cyan", ChipSize = ctx.size(13), ZIndex = z + 4, Parent = ctx.face })
	local productWidth = (inside.X - 48 - (q.columns - 1) * q.gapX) / q.columns
	for index, product in Config.Products do
		local column = (index - 1) % q.columns
		local row = (index - 1) // q.columns
		table.insert(items, card(ctx, product, false, UDim2.fromOffset(24 + column * (productWidth + q.gapX), q.top + row * (q.height + q.gapY)), Vector2.new(productWidth, q.height), L))
	end

	-- A price arriving from Roblox, a sale beginning or ending: the shop is built again with what is now true.
	ctx.connect(Store.changed, function()
		task.defer(ctx.rebuild)
	end)

	local content = {}
	function content.refresh()
		local passes = State.get("passes") or {}
		for _, item in items do
			if item.owned then
				local owned = passes[item.entry.key] == true
				item.owned.Visible = owned
				item.button.Visible = not owned
			end
		end
	end
	function content.info(): string
		local forSale, offers = 0, 0
		for _, item in items do
			if item.button then
				forSale += 1
			end
			if item.offer then
				offers += 1
			end
		end
		return string.format("%d items, %d on sale", #items, forSale) .. (offers > 0 and string.format(", %d in the sale (%s)", offers, sale and sale.name or "?") or "")
	end
	return content
end

ShopWindow.view = { name = "ShopWindow", title = "SHOP", icon = "shopbag", color = "orange", layouts = LAYOUTS, build = build }

return ShopWindow
