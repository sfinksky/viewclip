--!nonstrict
-- Optional game passes. Only Roblox decides who owns a pass; the client can never claim one.
-- While every Id in Config.Store is 0 this service does nothing at all.
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Store = require(Shared.Config.Store)

local Passes = {}
-- returns all content keys the player owns, or nil if Roblox could not be asked
-- (then the last confirmed state stays as it is)
function Passes.Owned(userId: number): { [string]: boolean }?
	local owned = {}
	for _, item in Store.List do
		if item.Id > 0 then
			local ok, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(userId, item.Id)
			end)
			if not ok then
				return nil
			elseif has then
				owned[item.Key] = true
			end
		end
	end
	return Store.Contents(owned)
end
-- calls back after a finished purchase window; ownership passes through Roblox's own event
function Passes.Watch(onBought: (player: Player, contents: { [string]: boolean }, price: number) -> ())
	if not Store.Any() then
		return
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
		for _, item in Store.List do
			if bought and item.Id > 0 and item.Id == passId then
				onBought(player, Store.Contents({ [item.Key] = true }), item.Price)
			end
		end
	end)
end
function Passes.Prompt(player: Player, key: unknown): boolean
	for _, item in Store.List do
		if item.Key == key and item.Id > 0 then
			MarketplaceService:PromptGamePassPurchase(player, item.Id)
			return true
		end
	end
	return false
end
-- Developer Products. Roblox calls this until it hears "granted", so every purchase arrives exactly once:
-- give(player, product, receiptId) returns true only when the thing is given AND saved.
function Passes.Receipts(give: (player: Player, product: Store.Product, receiptId: string, robux: number) -> boolean)
	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		for _, product in Store.Products do
			if player and product.Id > 0 and product.Id == receipt.ProductId then
				local ok, done = pcall(give, player, product, receipt.PurchaseId, receipt.CurrencySpent or product.Price)
				if ok and done then
					return Enum.ProductPurchaseDecision.PurchaseGranted
				end
			end
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end
function Passes.PromptProduct(player: Player, product: Store.Product)
	MarketplaceService:PromptProductPurchase(player, product.Id)
end
-- may this player buy things that have to do with chance? When in doubt: no.
function Passes.RandomAllowed(player: Player): boolean
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	return ok and info ~= nil and info.ArePaidRandomItemsRestricted == false
end
return Passes
