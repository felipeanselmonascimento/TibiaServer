-- Ordem = arvore da loja do RubinOT (prints 2026-08-15). premium_time/boost/
-- tournament sairam da lista: viraram Premium Services (VIP Account + XP Boost)
-- e o Tournament nao existe na loja deles.
local modules = {
	"rubinot_special",
	"rubinot_special_items",
	"rubinot_special_others",
	"rubinot_special_sparks",
	"rubinot_special_tokens",
	"rubinot_special_tools",
	"premium_services",
	"premium_services_vip",
	"premium_services_xp_boost",
	"consumables",
	"consumables_blessings",
	"consumables_casks",
	"consumables_exercise_weapons",
	"consumables_kegs",
	"consumables_potions",
	"consumables_runes",
	"house_customs",
	"cosmetics",
	"exclusives_outfits",
	"exclusives_mounts",
	"cosmetics_mounts",
	"cosmetics_outfits",
	"house",
	"house_decorations",
	"house_furniture",
	"beds",
	"house_upgrades",
	"house_hirelings",
	"house_hireling_dresses",
	-- House Items do RubinOT (wiki) — gerados por tools/store/gen_rubinot_house_tabs.py
	"house_rubinot_containers",
	"house_rubinot_daily_rewards",
	"house_rubinot_dummies",
	"house_rubinot_dustbins",
	"house_rubinot_imbuing_shrines",
	"house_rubinot_lockers",
	"house_rubinot_mailboxes",
	"house_rubinot_orbs",
	"house_rubinot_pedestals",
	"house_rubinot_house_others",
	"house_rubinot_reward_chests",
	"house_rubinot_thrones",
	"extras",
	"extras_extras_services",
	"extras_usefull_things",
}

local basePath = CORE_DIRECTORY .. "/modules/scripts/gamestore/catalog/"
local inlineCategories = dofile(basePath .. "parent_categories.lua")
local catalog = {}

for _, moduleName in ipairs(modules) do
	local category = inlineCategories[moduleName]
	if not category then
		category = dofile(basePath .. moduleName .. ".lua")
	end
	if category.offers ~= nil and type(category.offers) ~= "table" then
		error(string.format("Invalid offers table in Game Store category module: %s", moduleName))
	end
	if category.subclasses ~= nil and type(category.subclasses) ~= "table" then
		error(string.format("Invalid subclasses table in Game Store category module: %s", moduleName))
	end
	if not category.name or category.rookgaard == nil or (category.offers == nil and category.subclasses == nil) then
		error(string.format("Invalid Game Store category module: %s", moduleName))
	end
	table.insert(catalog, category)
end

return catalog
