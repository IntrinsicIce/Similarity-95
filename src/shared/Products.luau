--!strict
-- Robux purchases (build prompt 15). Prices are proposals for the owner; the
-- passes and products are created on Roblox only on their yes (then their ids
-- go below). While an id is 0 the BUY buttons work in Studio (the server
-- grants the item directly, so the whole flow can be tested); in a live game
-- an id of 0 says "Not on sale yet".
--
-- Coins are never sold: they buy the coin crates, and keeping them earn-only
-- keeps those crates from being paid random items. Gems are bought and buy
-- the Gem Crate, so gem packs, the Starter Pack and the Lucky pass are hidden
-- where PolicyService says paid random items aren't allowed. Nothing here
-- changes scoring: no Extra Guess tokens, hints or time.
local Products = {}

Products.GamePasses = {
	VIP = {
		id = 2120813794,
		name = "VIP",
		price = 299,
		description = "A gold VIP tag, a bigger daily gift and the VIP podium skin.",
		perks = { "The VIP podium skin (only here)", "A gold VIP tag over your head", "+50% daily gift coins" },
		random = false,
	},
	Luck = {
		id = 2120795879,
		name = "Lucky Pass",
		price = 499,
		description = "Legendary and rarer are twice as likely in every crate.",
		perks = { "x2 Legendary and rarer in crates", "Every crate's odds show it" },
		random = true, -- (it changes paid random items' odds)
	},
}

-- VIP's daily gift multiplier.
Products.VipGiftBonus = 1.5

Products.DevProducts = {
	Gems100 = { id = 3744948604, name = "Pouch of Gems", price = 99, gems = 100 },
	Gems550 = { id = 3744948621, name = "Bag of Gems", price = 449, gems = 550, bonus = "+10% EXTRA" },
	Gems1200 = { id = 3744948641, name = "Chest of Gems", price = 899, gems = 1200, bonus = "+20% EXTRA" },
	Gems2600 = { id = 3744948659, name = "Vault of Gems", price = 1799, gems = 2600, bonus = "+30% EXTRA" },
	StarterPack = {
		id = 3744948585,
		name = "Starter Pack",
		price = 199,
		gems = 400,
		oneTime = true,
		-- one Epic item of the buyer's choice
		picks = { "gold_rush", "neon_sign" },
		description = "400 gems and an Epic item of your choice. Once per player.",
	},
}

Products.GemOrder = { "Gems100", "Gems550", "Gems1200", "Gems2600" }

Products.PassKeyById = {} :: { [number]: string }
Products.ProductKeyById = {} :: { [number]: string }
for key, def in Products.GamePasses do
	if def.id ~= 0 then
		Products.PassKeyById[def.id] = key
	end
end
for key, def in Products.DevProducts do
	if def.id ~= 0 then
		Products.ProductKeyById[def.id] = key
	end
end

-- Is this item random (hidden where paid random items aren't allowed)?
function Products.isRandom(kind: string, key: string): boolean
	if kind == "pass" then
		local def = Products.GamePasses[key]
		return def ~= nil and def.random
	end
	return Products.DevProducts[key] ~= nil -- (every product is or buys gems)
end

return Products
