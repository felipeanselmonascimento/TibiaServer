if not HuntInfo then
	HuntInfo = {
		showingCharms = false,
		monsters = {}
	}
	HuntInfo.__index = HuntInfo
end

local var_0_0 = HuntInfo
local var_0_1 = {
	wound = {
		description = "Your attacks have a %d%% chance to deal physical damage equal to 5%% of the target's initial hit points.",
		id = 0,
		name = "Wound",
		bonus = 5
	},
	enflame = {
		description = "Your attacks have a %d%% chance to deal fire damage equal to 5%% of the target's initial hit points.",
		id = 1,
		name = "Enflame",
		bonus = 5
	},
	poison = {
		description = "Your attacks have a %d%% chance to deal earth damage equal to 5%% of the target's initial hit points.",
		id = 2,
		name = "Poison",
		bonus = 5
	},
	freeze = {
		description = "Your attacks have a %d%% chance to deal ice damage equal to 5%% of the target's initial hit points.",
		id = 3,
		name = "Freeze",
		bonus = 5
	},
	zap = {
		description = "Your attacks have a %d%% chance to deal energy damage equal to 5%% of the target's initial hit points.",
		id = 4,
		name = "Zap",
		bonus = 5
	},
	curse = {
		description = "Your attacks have a %d%% chance to deal death damage equal to 5%% of the target's initial hit points.",
		id = 5,
		name = "Curse",
		bonus = 5
	},
	parry = {
		description = "Each time you take damage, you have a %d%% chance to reflect it back to the aggressor.",
		id = 7,
		name = "Parry",
		bonus = 5
	},
	dodge = {
		description = "Grants a %d%% chance to dodge an attack.",
		id = 8,
		name = "Dodge",
		bonus = 5
	},
	["low blow"] = {
		description = "Adds %d%% critical hit chance to attacks with critical hit weapons.",
		id = 15,
		name = "Low Blow",
		bonus = 4
	},
	["divine wrath"] = {
		description = "Your attacks have a %d%% chance to deal holy damage equal to 5%% of the target's initial hit points.",
		id = 16,
		name = "Divine Wrath",
		bonus = 5
	},
	["savage blow"] = {
		description = "Adds %d%% critical extra damage to attacks with critical hit weapons.",
		id = 19,
		name = "Savage Blow",
		bonus = 20
	},
	carnage = {
		description = "Killing a monster has %d%% chance to deal physical damage equal to 15%% of its maximum health to all monsters in small radius.",
		id = 22,
		name = "Carnage",
		bonus = 10
	},
	overpower = {
		description = "Your attacks have a %d%% chance to deal damage equal to 5%% of your maximum health.",
		id = 23,
		name = "Overpower",
		bonus = 5
	},
	overflux = {
		description = "Your attacks have a %d%% chance to deal damage equal to 2.5%% of your maximum mana.",
		id = 24,
		name = "Overflux",
		bonus = 5
	},
	cripple = {
		description = "Your attacks have a %d%% chance to paralyse the target for 10 seconds.",
		id = 6,
		name = "Cripple",
		bonus = 6
	},
	["adrenaline burst"] = {
		description = "Each time you're hit you have a %d%% chance to trigger a burst of adrenaline, boosting your speed by 150%% for 10 seconds.",
		id = 9,
		name = "Adrenaline Burst",
		bonus = 6
	},
	numb = {
		description = "After being attacked, you have a %d%% chance to paralyse the aggressor for 10 seconds.",
		id = 10,
		name = "Numb",
		bonus = 6
	},
	cleanse = {
		description = "Each time you're hit, you have a %d%% chance to cleanse one random negative status effect and gain temporary immunity to it for 11 seconds.",
		id = 11,
		name = "Cleanse",
		bonus = 6
	},
	bless = {
		description = "Blesses you, reducing skill and experience loss by %d%% when killed by the chosen creature.",
		id = 12,
		name = "Bless",
		bonus = 6
	},
	scavenge = {
		description = "Increases your chance of successfully skinning/dusting a skinnable/dustable creature by %d%%.",
		id = 13,
		name = "Scavenge",
		bonus = 60
	},
	gut = {
		description = "Gutting the creature yields %d%% more creature products.",
		id = 14,
		name = "Gut",
		bonus = 6
	},
	["vampiric embrace"] = {
		description = "Increases your current life leech by %.1f%%.",
		id = 17,
		name = "Vampiric Embrace",
		bonus = 1.6
	},
	["void's call"] = {
		description = "Increases your current mana leech by %.1f%%.",
		id = 18,
		name = "Void's Call",
		bonus = 0.8
	},
	["fatal hold"] = {
		description = "Your attacks have a %d%% chance to prevent creatures from fleeing due to low health for 30 seconds.",
		id = 20,
		name = "Fatal Hold",
		bonus = 30
	},
	["void inversion"] = {
		description = "%d%% chance to gain mana instead of losing it when taking mana drain damage.",
		id = 21,
		name = "Void Inversion",
		bonus = 20
	}
}
-- nome do imbuement -> frame do imbuement-icons-64. Cada imbuement ocupa TRES
-- frames consecutivos (basico/intenso/poderoso, 1/2/3 pontinhos na arte) e a
-- recomendacao do huntfinder sempre mostra o poderoso -- por isso os valores sao
-- o `iconid` do server/data/XML/imbuements.xml MAIS 2.
--
-- `strike` faltava e caia no default 3, que por sorte e o proprio Strike poderoso
-- (e o imbuement mais recomendado do json, 652 usos -- ninguem notou). `reap`
-- estava 24, frame de outro imbuement: pelo nosso imbuements.xml Reap e 4..6.
local var_0_2 = {
	strike = 3,
	reap = 6,
	epiphany = 66,
	["demon presence"] = 39,
	["quara scale"] = 42,
	["lich shroud"] = 27,
	["snake skin"] = 30,
	["cloud fabric"] = 33,
	["dragon hide"] = 36,
	vampirism = 48,
	void = 51
}

function HuntInfo.init()
	var_0_0.widget = HuntFinder.widget:recursiveGetChildById("huntInfoPanel")
	var_0_0.radioSelected = UIRadioGroup.create()
	var_0_0.statsPanel = var_0_0.widget:recursiveGetChildById("statsPanel")
	var_0_0.creatureCharmPanel = var_0_0.widget:recursiveGetChildById("creatureCharmPanel")
	var_0_0.creatureInfoButton = var_0_0.widget:recursiveGetChildById("creatureInfoButton")
	var_0_0.charmImage = var_0_0.widget:recursiveGetChildById("charmImage")
	var_0_0.charmOpacity = var_0_0.widget:recursiveGetChildById("charmOpacity")
	var_0_0.trackerKillsWidget = var_0_0.widget:recursiveGetChildById("trackerKills")
	var_0_0.floorUp = var_0_0.widget:recursiveGetChildById("floorUp")
	var_0_0.floorDown = var_0_0.widget:recursiveGetChildById("floorDown")

	function var_0_0.floorUp.onClick()
		local var_2_0 = var_0_0.widget:recursiveGetChildById("minimap")

		if var_2_0 then
			var_2_0:floorUp(1)
		end
	end

	function var_0_0.floorDown.onClick()
		local var_3_0 = var_0_0.widget:recursiveGetChildById("minimap")

		if var_3_0 then
			var_3_0:floorDown(1)
		end
	end

	connect(var_0_0.radioSelected, {
		onSelectionChange = onSelectionChange
	})

	var_0_0.showingCharms = false

	var_0_0:updateButtonState()

	function var_0_0.creatureInfoButton.onClick()
		var_0_0.showingCharms = not var_0_0.showingCharms

		var_0_0:updatePanels()
		var_0_0:updateButtonState()

		if var_0_0.showingCharms and var_0_0.radioSelected:getSelectedWidget() then
			onSelectionChange(nil, var_0_0.radioSelected:getSelectedWidget())
		end
	end
end

function HuntInfo.clear(arg_5_0)
	if arg_5_0.widget then
		arg_5_0.widget:destroyChildren()

		arg_5_0.widget = nil
	end

	if arg_5_0.radioSelected then
		disconnect(arg_5_0.radioSelected, {
			onSelectionChange = onSelectionChange
		})
		arg_5_0.radioSelected:destroy()

		arg_5_0.radioSelected = nil
	end

	if arg_5_0.lastMonsterWidget then
		arg_5_0.lastMonsterWidget = nil
	end

	arg_5_0.trackedHunt = nil
	arg_5_0.showingCharms = false
	arg_5_0.trackerKillsWidget = nil
end

function HuntInfo.updatePanels(arg_6_0)
	arg_6_0.statsPanel:setVisible(not arg_6_0.showingCharms)
	arg_6_0.creatureCharmPanel:setVisible(arg_6_0.showingCharms)
end

function HuntInfo.updateButtonState(arg_7_0)
	if arg_7_0.showingCharms then
		arg_7_0.creatureInfoButton:setImageSource("/images/game/wiki/hunt-finder/health-info-button")
		arg_7_0.creatureInfoButton:setTooltip("Click to show monster stats and hide charm")
	else
		arg_7_0.creatureInfoButton:setImageSource("/images/game/wiki/hunt-finder/charm-info-button")
		arg_7_0.creatureInfoButton:setTooltip("Click to show charm and hide monster stats")
	end
end

-- Os imbuements recomendados nao cabem todos: o painel tem 3 slots e 394 das 653
-- combinacoes hunt/vocacao do json pedem de 4 a 6. Ate agora os extras eram
-- descartados em silencio; agora paginam, como no huntfinder v2 deles (o "1 - 2"
-- ao lado do titulo), e o repetido vira "2x" no canto do slot.
HuntInfo.IMBUES_POR_PAGINA = 3

function HuntInfo.updateImbues(arg_0, hunt)
	local painel = arg_0.widget:recursiveGetChildById("imbuiContentPanel")
	local pager = arg_0.widget:recursiveGetChildById("imbuesPager")
	local lista = hunt:getRecommendedImbuesByVocation(HuntFinder.vocation)
	local porPagina = HuntInfo.IMBUES_POR_PAGINA
	local paginas = math.max(1, math.ceil(#lista / porPagina))

	arg_0.imbuePage = math.min(arg_0.imbuePage or 1, paginas)

	local base = (arg_0.imbuePage - 1) * porPagina

	for i = 1, porPagina do
		local slot = painel:getChildById("slot" .. i - 1)
		local entrada = lista[base + i]

		slot:setImageSource("/images/game/imbuing/imbuement-icons-64")

		if not entrada then
			slot:setImageClip("0 0 64 64")
			slot:setTooltip("")
			slot.countLabel:setVisible(false)
		else
			local frame = var_0_2[entrada.name:lower()] or 3

			slot:setImageClip(getFramePosition(frame, 64, 64, 21) .. " 64 64")
			slot:setTooltip(entrada.count > 1
				and string.format("%s (%dx)", entrada.name, entrada.count)
				or entrada.name)
			slot.countLabel:setText(entrada.count .. "x")
			slot.countLabel:setVisible(entrada.count > 1)
		end
	end

	if pager then
		pager:setVisible(paginas > 1)
		pager:setText(string.format("%d - %d", arg_0.imbuePage, paginas))

		function pager.onClick()
			arg_0.imbuePage = arg_0.imbuePage % paginas + 1

			arg_0:updateImbues(hunt)
		end
	end
end

function HuntInfo.displayHunt(arg_8_0, arg_8_1)
	arg_8_0.currentHunt = arg_8_1

	MapFinder:setHuntPosition(arg_8_1:getPosition())

	local var_8_0 = arg_8_0.widget:getChildById("huntName")
	local var_8_1 = arg_8_0.widget:recursiveGetChildById("huntLevel")
	local var_8_2 = arg_8_0.widget:recursiveGetChildById("huntXpHour")
	local var_8_3 = arg_8_0.widget:recursiveGetChildById("huntLootHour")
	local var_8_4 = arg_8_0.widget:recursiveGetChildById("huntLocation")
	local var_8_5 = arg_8_0.widget:recursiveGetChildById("trackHuntOnMap")

	var_8_0:setText(arg_8_1:getName())
	var_8_1:setText(arg_8_1:getLevel() .. " +")
	var_8_2:setText(arg_8_1:getXPHour())
	var_8_3:setText(arg_8_1:getLootHour())
	var_8_4:setText(arg_8_1:getLocation())
	var_8_5:setChecked(arg_8_0.trackedHunt == arg_8_1)

	local var_8_6 = arg_8_0.widget:recursiveGetChildById("creaturesInfo")

	var_8_6:destroyChildren()
	arg_8_0.radioSelected:destroy()

	arg_8_0.lastMonsterWidget = nil

	for iter_8_0, iter_8_1 in ipairs(arg_8_1:getMonsters()) do
		local var_8_7 = g_ui.createWidget("UIWidget", var_8_6)

		var_8_7:setText(iter_8_1.Name)
		var_8_7:setId(iter_8_1.Name)
		var_8_7:setTooltip(iter_8_1.Name)
		var_8_7:setFont("$var-cip-font")
		var_8_7:setColor("$var-text-cip-color")
		var_8_7:setTextOverflowLength(13)

		local var_8_8 = g_things.getMonsterByName(iter_8_1.Name)

		var_8_7:setActionId(var_8_8.id)
		var_8_7:setTextAlign(AlignLeft)
		arg_8_0.radioSelected:addWidget(var_8_7)
	end

	arg_8_0.radioSelected:selectWidget(arg_8_0.radioSelected:getFirstWidget())

	arg_8_0.imbuePage = 1
	arg_8_0:updateImbues(arg_8_1)

	local var_8_14 = arg_8_0.widget:recursiveGetChildById("suppliesContentPanel")
	local var_8_15 = arg_8_1:getRecommendedSuppliesByVocation(HuntFinder.vocation)

	for iter_8_3, iter_8_4 in ipairs(var_8_14:getChildren()) do
		local var_8_16 = var_8_15[iter_8_3]

		if not var_8_16 then
			iter_8_4:setItemId(0)
			iter_8_4:setTooltip("")
		else
			local var_8_17 = g_things.getItemByName(var_8_16)

			if var_8_17 then
				iter_8_4:setItemId(var_8_17)
				iter_8_4:setTooltip(var_8_16)

				function iter_8_4.onMouseRelease(arg_9_0, arg_9_1, arg_9_2)
					if arg_9_2 == MouseRightButton then
						local var_9_0 = g_ui.createWidget("PopupMenu")

						var_9_0:setGameMenu(true)
						var_9_0:addOption(tr("Cyclopedia Info"), function()
							modules.game_cyclopedia.CyclopediaItems.onRedirect(var_8_17)
						end)
						var_9_0:display(arg_9_1)
					end
				end
			else
				iter_8_4:setItemId(0)
				iter_8_4:setTooltip("")
			end
		end
	end

	local var_8_18 = arg_8_0.widget:recursiveGetChildById("lootContentPanel")
	local var_8_19 = arg_8_1:getValuableDrops()

	for iter_8_5, iter_8_6 in ipairs(var_8_18:getChildren()) do
		local var_8_20 = var_8_19[iter_8_5]

		if not var_8_20 then
			iter_8_6:setItemId(0)
		else
			local var_8_21 = g_things.getItemByName(var_8_20)

			if var_8_21 then
				iter_8_6:setItemId(var_8_21)
				iter_8_6:setTooltip(var_8_20)

				function iter_8_6.onMouseRelease(arg_11_0, arg_11_1, arg_11_2)
					if arg_11_2 == MouseRightButton then
						local var_11_0 = g_ui.createWidget("PopupMenu")

						var_11_0:setGameMenu(true)
						var_11_0:addOption(tr("Cyclopedia Info"), function()
							modules.game_cyclopedia.CyclopediaItems.onRedirect(var_8_21)
						end)

						local var_11_1 = modules.game_quickloot.inWhiteList(var_8_21) and "Remove from Loot List" or "Add to Loot List"

						var_11_0:addOption(tr(var_11_1), function()
							arg_8_0:onAddToLootList(var_8_21)
						end)
						var_11_0:display(arg_11_1)
					end
				end
			end
		end
	end

	MapFinder:setRoutePath(arg_8_1:getRouteCoordinates())

	local var_8_22 = arg_8_0.widget:recursiveGetChildById("howToGetButton")
	local var_8_23 = true

	function var_8_22.onClick()
		if var_8_23 then
			MapFinder:setPath(arg_8_1:getCoordinates())
			MapFinder:setHuntPosition(arg_8_1:getTemplePosition())
			var_8_22:setText("Show Route")
		else
			MapFinder:setPath(arg_8_1:getPosition())
			MapFinder:setHuntPosition(arg_8_1:getPosition())
			var_8_22:setText("How To Get Here")
		end

		var_8_23 = not var_8_23
	end

	function var_8_5.onCheckChange(arg_15_0, arg_15_1)
		if arg_15_1 then
			arg_8_0.trackedHunt = arg_8_1

			modules.game_minimap.setPath(arg_8_1:getCoordinates())
			modules.game_minimap.setRoutePath(arg_8_1:getRouteCoordinates())
		else
			arg_8_0.trackedHunt = nil

			modules.game_minimap.clearPath()
			modules.game_minimap.clearRoutePath()
		end

		ListPanel:displayHunts()
	end

	local var_8_24 = {
		body = "/images/game/slots/body",
		finger = "/images/game/slots/finger",
		backpack = "/images/game/slots/back",
		ammo = "/images/game/slots/ammo",
		head = "/images/game/slots/head",
		neck = "/images/game/slots/neck",
		feet = "/images/game/slots/feet",
		leg = "/images/game/slots/legs",
		rightHand = "/images/game/slots/right-hand",
		leftHand = "/images/game/slots/left-hand"
	}
	local var_8_25 = arg_8_0.widget:recursiveGetChildById("equipmentsPanel")
	local var_8_26 = arg_8_1:getEquipmentsByVocation(HuntFinder.vocation)

	for iter_8_7, iter_8_8 in ipairs(var_8_25:getChildren()) do
		local var_8_27 = var_8_26[iter_8_8:getId()]

		if not var_8_27 or var_8_27 == "" then
			iter_8_8:setItemId(0)
			iter_8_8:setImageSource(var_8_24[iter_8_8:getId()])
		else
			local var_8_28 = g_things.getItemByName(var_8_27)

			if var_8_28 then
				iter_8_8:setItemId(var_8_28)
				iter_8_8:setTooltip(string.capitalize(var_8_27))
				iter_8_8:setImageSource("/images/ui/item")

				function iter_8_8.onMouseRelease(arg_16_0, arg_16_1, arg_16_2)
					if arg_16_2 == MouseRightButton then
						local var_16_0 = g_ui.createWidget("PopupMenu")

						var_16_0:setGameMenu(true)
						var_16_0:addOption(tr("Cyclopedia Info"), function()
							modules.game_cyclopedia.CyclopediaItems.onRedirect(var_8_28)
						end)
						var_16_0:display(arg_16_1)
					end
				end
			end
		end
	end

	local var_8_29 = var_8_25:getChildById("ammo")
	local var_8_30 = arg_8_0.widget:recursiveGetChildById("trinketItem")

	if var_8_29 and var_8_30 then
		var_8_30:setItemId(var_8_29:getItemId())
		var_8_30:setTooltip(var_8_29:getTooltip())
	end

	arg_8_0:updatePanels()
end

local var_0_3 = {
	[0] = "physical",
	"fire",
	"earth",
	"energy",
	"ice",
	"holy",
	"death",
	"healing"
}

function onSelectionChange(arg_18_0, arg_18_1)
	if var_0_0.lastMonsterWidget then
		var_0_0.lastMonsterWidget:setBackgroundColor("#363636")
		var_0_0.lastMonsterWidget:setColor("$var-text-cip-color")
	end

	function var_0_0.trackerKillsWidget.onCheckChange(arg_19_0)
		return
	end

	if arg_18_1 then
		local var_18_0 = var_0_0.monsters[arg_18_1:getActionId()]
		local var_18_1 = g_things.getMonsterByName(arg_18_1:getText())

		if not var_18_0 then
			return
		end

		local var_18_2 = var_0_0.widget:recursiveGetChildById("creatureInfoOutfit")

		if var_18_1 and var_18_1.id > 0 then
			var_18_2:setOutfit({
				type = var_18_1.type,
				auxType = var_18_1.auxType,
				head = var_18_1.head,
				body = var_18_1.body,
				legs = var_18_1.legs,
				feet = var_18_1.feet,
				addons = var_18_1.addons
			})
		else
			var_18_2:setOutfit({
				auxType = 13
			})
		end

		if var_18_1 and var_18_1.id > 0 then
			var_0_0.trackerKillsWidget:setChecked(modules.game_cyclopedia.Bestiary.monsterInTracker(var_18_1.id))
			var_0_0.trackerKillsWidget:setEnabled(true)

			function var_0_0.trackerKillsWidget.onCheckChange(arg_20_0)
				modules.game_cyclopedia.Bestiary.onTrackMonster(arg_20_0:isChecked(), var_18_1.id)
			end
		else
			var_0_0.trackerKillsWidget:setChecked(false)
			var_0_0.trackerKillsWidget:setEnabled(false)
		end

		local var_18_3 = var_0_0.widget:recursiveGetChildById("creatureName")
		local var_18_4 = var_0_0.widget:recursiveGetChildById("health")
		local var_18_5 = var_0_0.widget:recursiveGetChildById("experience")
		local var_18_6 = var_0_0.widget:recursiveGetChildById("speed")
		local var_18_7 = var_0_0.widget:recursiveGetChildById("armor")
		local var_18_8 = var_0_0.widget:recursiveGetChildById("mitigation")

		var_18_3:setText(arg_18_1:getText())
		var_18_4:setText(var_18_0[1])
		var_18_5:setText(var_18_0[2])
		var_18_6:setText(var_18_0[3])
		var_18_7:setText(var_18_0[4])
		var_18_8:setText(var_18_0[5])

		local var_18_9 = var_0_0.widget:recursiveGetChildById("elements")

		var_18_9:destroyChildren()

		for iter_18_0, iter_18_1 in pairs(var_18_0[6]) do
			local var_18_10 = g_ui.createWidget("ElementInfo", var_18_9)

			var_18_10.progress:setBackgroundColor("white")
			var_18_10:setId(iter_18_0)
			var_18_10:setActionId(iter_18_0)

			local var_18_11 = var_0_3[iter_18_0]

			var_18_10.icon:setImageSource("/images/game/cyclopedia/icons/monster-icon-" .. var_18_11 .. "-resist")
			var_18_10.icon:setTooltip(string.capitalize(var_18_11))
			var_18_10.progress:setValue(iter_18_1, 0, 150)
			var_18_10.progress:setTooltip(tr("Sensitive to %s: %d%% (neutral)", var_18_11, iter_18_1))

			if iter_18_1 < 50 then
				var_18_10.progress:setBackgroundColor("red")
				var_18_10.progress:setTooltip(tr("Sensitive to %s: %d%% (strong)", var_18_11, iter_18_1))
			elseif iter_18_1 < 100 then
				var_18_10.progress:setBackgroundColor("#e4c00a")
				var_18_10.progress:setTooltip(tr("Sensitive to %s: %d%% (strong)", var_18_11, iter_18_1))
			elseif iter_18_1 > 100 then
				var_18_10.progress:setBackgroundColor("#18ce18")
				var_18_10.progress:setTooltip(tr("Sensitive to %s: %d%% (weak)", var_18_11, iter_18_1))
			end
		end

		if var_0_0.showingCharms then
			local var_18_12 = arg_18_1:getText()
			local var_18_13 = var_0_0.currentHunt or var_0_0.trackedHunt
			local var_18_14

			if var_18_13 then
				local var_18_15 = var_18_13:getMonsters()

				for iter_18_2, iter_18_3 in ipairs(var_18_15) do
					if iter_18_3.Name == var_18_12 then
						var_18_14 = iter_18_3.Charm

						break
					end
				end
			end

			local var_18_16 = var_18_14 and var_0_1[var_18_14:lower()] or nil

			if var_18_16 then
				var_0_0.charmOpacity:setVisible(false)
				var_0_0.charmImage:setImageSource(string.format("/images/game/cyclopedia/monster-bonus-effects/monster-bonus-effects-%d", var_18_16.id))
				var_0_0.charmImage:setTooltip(string.todivide(var_18_16.name .. ": " .. string.format(var_18_16.description, var_18_16.bonus), 10))
			else
				var_0_0.charmOpacity:setVisible(true)
				var_0_0.charmImage:setImageSource("")
				var_0_0.charmImage:setTooltip("")
			end
		end

		arg_18_1:setBackgroundColor("#585858")
		arg_18_1:setColor("$var-text-cip-color-orange")
	end

	var_0_0.lastMonsterWidget = arg_18_1
end

function HuntInfo.setMonsters(arg_21_0, arg_21_1)
	arg_21_0.monsters = arg_21_1
end

function HuntInfo.onAddToLootList(arg_22_0, arg_22_1)
	if not modules.game_quickloot.inWhiteList(arg_22_1) then
		modules.game_quickloot.addToQuickLoot(arg_22_1)
	else
		modules.game_quickloot.removeItemInList(arg_22_1)
	end
end
