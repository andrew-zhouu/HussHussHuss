-- A sale's rules, in one place: when a sale is on, and whether an item may be presented as on sale.
-- The data is Config.Sale; the presentation is the client's (UI/Store.luau, the shop, the SHOP button).
--
-- The rule behind every check here: a discount is shown only when it is true. The regular price is what
-- the item costs outside the sale (Config.Sale.regular); the sale price is the one Roblox reports for it
-- at that moment (never a number from our own files); the sale has an end that has not passed and is not
-- so far away that "sale" would be a way of writing the price. Anything missing or doubtful means the item
-- is shown at its price, with no sale. Nothing here sets or changes a price.

local Config = require(script.Parent.Config)

local Sale = {}

local DAY = 86400

-- The sale that is on at `now` (seconds since 1970, UTC): { name, note, ends, left } with `left` seconds
-- to its end; or nil and why not. config: Config.Sale's shape (the UI lab passes a stand-in).
function Sale.window(now: number, config: any?): ({ name: string, note: string, ends: number, left: number }?, string?)
	config = config or Config.Sale
	if type(config) ~= "table" or config.enabled ~= true then
		return nil, "off"
	end
	local ends = config.ends
	if type(ends) ~= "number" then
		return nil, "no end date"
	end
	local starts = type(config.starts) == "number" and config.starts or nil
	if starts and now < starts then
		return nil, "not started"
	end
	if now >= ends then
		return nil, "over"
	end
	local longest = (type(config.maxDays) == "number" and config.maxDays or 30) * DAY
	if (starts and ends - starts > longest) or (not starts and ends - now > longest) then
		return nil, "longer than maxDays"
	end
	return {
		name = type(config.name) == "string" and config.name or "SALE",
		note = type(config.note) == "string" and config.note or "SALE!",
		ends = ends,
		left = ends - now,
	}, nil
end

-- The offer on one item at `now`: { price, regular, percent, ends }, or nil and why not.
--   key        the pass's or the product's key (Config.Passes, Config.Products)
--   livePrice  what Roblox reports the item costs now, in Robux; nil while that is not known
--   canBuy     the item has a real id (it can be bought at all)
-- percent is rounded down, so it never says more than the truth.
function Sale.offer(key: string, livePrice: number?, canBuy: boolean, now: number, config: any?): ({ price: number, regular: number, percent: number, ends: number }?, string?)
	config = config or Config.Sale
	local window, why = Sale.window(now, config)
	if not window then
		return nil, why
	end
	if not canBuy then
		return nil, "not for sale yet"
	end
	local regular = type(config.regular) == "table" and config.regular[key] or nil
	if type(regular) ~= "number" or regular <= 0 then
		return nil, "no regular price"
	end
	if type(livePrice) ~= "number" then
		return nil, "the price Roblox reports is not known"
	end
	if livePrice >= regular then
		return nil, "not cheaper than its regular price"
	end
	local percent = math.floor((1 - livePrice / regular) * 100)
	if percent < 1 then
		return nil, "less than 1% off"
	end
	return { price = livePrice, regular = regular, percent = percent, ends = window.ends }, nil
end

-- "2d 4h", "4h 13m", "13:05": the time left, for a countdown.
function Sale.leftText(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	if seconds >= DAY then
		return string.format("%dd %dh", seconds // DAY, (seconds % DAY) // 3600)
	elseif seconds >= 3600 then
		return string.format("%dh %dm", seconds // 3600, (seconds % 3600) // 60)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

return Sale
