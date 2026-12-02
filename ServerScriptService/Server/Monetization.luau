-- Game passes and developer products.
--
-- IDs live in Config.Passes / Config.Products and are 0 until the items are created on the
-- Creator Dashboard; anything with id 0 is simply inactive. Purchases are only ever prompted by
-- the player pressing a clearly priced button in the store tab.
--
-- Developer products are granted exactly once: the receipt id is recorded in the profile and the
-- profile is saved before the purchase is acknowledged, so a crash or a failed save makes Roblox
-- retry the receipt instead of losing (or duplicating) the purchase.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local DataService = require(script.Parent.DataService)
local PartyService = require(script.Parent.PartyService)
local Profiles = require(script.Parent.Profiles)

local Monetization = {}

local MAX_RECEIPTS = 80

local passById, productById = {}, {}
for _, pass in Config.Passes do
	if pass.id and pass.id > 0 then
		passById[pass.id] = pass
	end
end
for _, product in Config.Products do
	if product.id and product.id > 0 then
		productById[product.id] = product
	end
end

local function loadPasses(session)
	local player = session.player
	for id, pass in passById do
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
		end)
		if ok and owns then
			session.passes[pass.key] = true
		end
	end
end

-- Applies a product's effect. Returns a short description for the confirmation banner.
local function grantProduct(session, product): string
	local profile = session.profile
	if product.key == "refill" then
		profile.energy = session.stats.capacity
		Profiles.dirty(session, "energy")
		return "HUSS Energy filled to the top!"
	elseif product.boost then
		Profiles.addBoost(session, product.boost.kind, product.boost.minutes)
		return string.format("2x %s for %d minutes", product.boost.kind == "power" and "HUSS Power" or "HUSS Energy", product.boost.minutes)
	elseif product.showMult then
		-- Sized like the rewards (Profiles.rewardBasis: this run's best show-off since 2026-12-01).
		local amount = math.floor(product.showMult * Profiles.rewardBasis(session))
		Profiles.addReward(session, amount)
		return "+" .. Format.number(amount) .. " HUSS Power"
	elseif product.serverMinutes then
		PartyService.startServerHype(product.serverMinutes, session.player.DisplayName)
		return "The whole server is hyped!"
	end
	return product.name
end
Monetization.grantProduct = grantProduct

local function processReceipt(receipt)
	local product = productById[receipt.ProductId]
	if not product then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local session = player and Profiles.get(player)
	if not session then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- retried when they are back in a server
	end
	local profile = session.profile
	local purchaseId = tostring(receipt.PurchaseId)
	if not table.find(profile.receipts, purchaseId) then
		local ok, description = pcall(grantProduct, session, product)
		if not ok then
			warn("[Monetization] grant failed: " .. tostring(description))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		table.insert(profile.receipts, purchaseId)
		while #profile.receipts > MAX_RECEIPTS do
			table.remove(profile.receipts, 1)
		end
		Profiles.notify(player, "reward", { title = string.upper(product.name), text = description })
	end
	-- Acknowledge only once the grant (and its receipt id) is safely stored.
	if DataService.save(player.UserId, profile, false) then
		session.lastSave = os.clock()
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Monetization.init()
	Profiles.passLoader = loadPasses

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local pass = passById[passId]
		local session = Profiles.get(player)
		if purchased and pass and session then
			session.passes[pass.key] = true
			session.dirty.passes = true
			Profiles.recompute(session)
			Profiles.notify(player, "reward", { title = string.upper(pass.name), text = "Unlocked forever. Thank you!" })
		end
	end)

	if next(productById) ~= nil then
		MarketplaceService.ProcessReceipt = processReceipt
	end
end

return Monetization
