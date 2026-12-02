-- The store's facts for whatever shows it (the Glaze SHOP window, the classic STORE tab, the HUD's SHOP
-- button): each item's id, the price Roblox itself reports for it, and whether a sale is on (Sale.luau,
-- Config.Sale). Nothing here sells anything or sets a price: the purchase is Roblox's own prompt.
--
-- A sale is presented only when it is true (Andrew, 2026-11-30: "Configurable genuine launch-sale
-- presentation"): Config.Sale is on with an end that has not passed, the item has a regular price there,
-- and the price Roblox reports for it now (MarketplaceService:GetProductInfo, asked once per item and
-- kept) is lower. Until that price is known the item shows its price with no sale. With every id 0, as
-- today, nothing is asked and nothing is on sale.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Sale = require(ReplicatedStorage.Shared.Sale)
local Signal = require(ReplicatedStorage.Shared.Signal)
local Hud = require(script.Parent.Hud)

local Store = {}

Store.changed = Signal.new() -- a price arrived, a sale began or ended, the lab changed its stand-ins

-- The UI lab's stand-ins (DevTools `glaze shop test`, `sale`): ids to show a product as for sale with;
-- the prices "Roblox reports" for them; a sale in Config.Sale's shape. All empty or nil outside the lab.
Store.testIds = {}
Store.testPrices = nil :: { [string]: number }?
Store.testSale = nil :: any?

local RETRY = 30 -- seconds before a price Roblox did not answer for is asked again
local live = {} -- [key] = the price Roblox reported, or false while it is asked or has failed
local shownSale = nil -- what the HUD's SHOP button last said

local function now(): number
	return workspace:GetServerTimeNow()
end

function Store.idOf(entry): number
	return Store.testIds[entry.key] or entry.id or 0
end

function Store.config()
	return Store.testSale or Config.Sale
end

local function ask(entry, isPass: boolean)
	live[entry.key] = false
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(entry.id, isPass and Enum.InfoType.GamePass or Enum.InfoType.Product)
		end)
		local price = ok and type(info) == "table" and info.PriceInRobux or nil
		if type(price) == "number" then
			live[entry.key] = price
			Store.changed:Fire()
		else
			task.wait(RETRY)
			live[entry.key] = nil
		end
	end)
end

-- What Roblox reports the item costs now, or nil while that is not known. (The lab's stand-in ids have
-- only the lab's stand-in prices: Roblox is never asked about them.)
function Store.livePrice(entry, isPass: boolean): number?
	if Store.testIds[entry.key] then
		return Store.testPrices and Store.testPrices[entry.key] or nil
	end
	if (entry.id or 0) <= 0 then
		return nil
	end
	local known = live[entry.key]
	if known == nil then
		ask(entry, isPass)
		return nil
	end
	return known or nil
end

-- The price a buy button shows: Roblox's own when it is known (it is what the prompt will charge), else ours.
function Store.price(entry, isPass: boolean): number
	return Store.livePrice(entry, isPass) or entry.price
end

-- The sale offer on an item ({ price, regular, percent, ends }), or nil and why not (Sale.offer).
function Store.offer(entry, isPass: boolean)
	return Sale.offer(entry.key, Store.livePrice(entry, isPass), Store.idOf(entry) > 0, now(), Store.config())
end

-- The sale as the shop and the HUD present it: nil unless a sale is on AND at least one item is truly on
-- offer; else { name, note, ends, left, best (the largest percentage off), count (items on offer) }.
function Store.sale()
	local window = Sale.window(now(), Store.config())
	if not window then
		return nil
	end
	local best, count = 0, 0
	for _, group in { { Config.Passes, true }, { Config.Products, false } } do
		for _, entry in group[1] do
			local offer = Store.offer(entry, group[2])
			if offer then
				count += 1
				best = math.max(best, offer.percent)
			end
		end
	end
	if count == 0 then
		return nil
	end
	return { name = window.name, note = window.note, ends = window.ends, left = window.left, best = best, count = count }
end

-- For the UI lab: every item's state in one line each.
function Store.info(): string
	local lines = {}
	local window, why = Sale.window(now(), Store.config())
	table.insert(lines, window and string.format("sale %q on, %s left", window.name, Sale.leftText(window.left)) or ("no sale: " .. tostring(why)))
	for _, group in { { Config.Passes, true }, { Config.Products, false } } do
		for _, entry in group[1] do
			local offer, reason = Store.offer(entry, group[2])
			table.insert(lines, string.format("%s id %d price %s%s", entry.key, Store.idOf(entry), tostring(Store.price(entry, group[2])),
				offer and string.format(" SALE %d%% off %d", offer.percent, offer.regular) or (window and (" (" .. tostring(reason) .. ")") or "")))
		end
	end
	return table.concat(lines, "\n")
end

-- The HUD's SHOP button says a sale is on, in the sale's own name (a one-cell SHOP: its short note).
local function refreshNote()
	local sale = Store.sale()
	local key = sale and (sale.name .. "|" .. sale.note) or ""
	if key ~= shownSale then
		shownSale = key
		Hud.setMenuNote("shop", sale and sale.name or nil, sale and sale.note or nil, "gold")
		Store.changed:Fire()
	end
end
Store.refresh = refreshNote

function Store.init()
	Store.changed:Connect(function()
		task.defer(refreshNote)
	end)
	-- Roblox's prices for whatever can be bought, asked once at the start so the shop has them when it first
	-- opens (none are asked while every id is 0).
	for _, group in { { Config.Passes, true }, { Config.Products, false } } do
		for _, entry in group[1] do
			Store.livePrice(entry, group[2])
		end
	end
	task.spawn(function()
		while true do
			refreshNote()
			-- A sale's start and end are caught within a few seconds; the shop's own countdown runs by the second.
			task.wait(5)
		end
	end)
end

return Store
