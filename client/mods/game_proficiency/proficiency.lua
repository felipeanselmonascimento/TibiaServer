if not WeaponProficiency then
	WeaponProficiency = {}
	WeaponProficiency.__index = WeaponProficiency
	WeaponProficiency.window = nil
	WeaponProficiency.warningWindow = nil
	WeaponProficiency.displayItemPanel = nil
	WeaponProficiency.perkPanel = nil
	WeaponProficiency.bonusDetailPanel = nil
	WeaponProficiency.starProgressPanel = nil
	WeaponProficiency.optionFilter = nil
	WeaponProficiency.itemListScroll = nil
	WeaponProficiency.vocationWarning = nil
	WeaponProficiency.effectiveLevel = 0
	WeaponProficiency.itemList = {}
	WeaponProficiency.cacheList = {}
	WeaponProficiency.allProficiencyRequested = false
	WeaponProficiency.firstItemRequested = nil
	WeaponProficiency.saveWeaponMissing = false
	WeaponProficiency.ItemCategory = {
		Clubs = 18,
		Axes = 17,
		FistWeapons = 27,
		WandsRods = 21,
		Swords = 20,
		DistanceWeapons = 19
	}
	WeaponProficiency.perkPanelsName = {
		"oneBonusIconPanel",
		"twoBonusIconPanel",
		"threeBonusIconPanel"
	}
	WeaponProficiency.filters = {
		oneButton = false,
		vocButton = false,
		levelButton = false,
		twoButton = false
	}
	WeaponProficiency.listWidgetHeight = 34
	WeaponProficiency.listCapacity = 0
	WeaponProficiency.listMinWidgets = 0
	WeaponProficiency.listMaxWidgets = 0
	WeaponProficiency.offset = 0
	WeaponProficiency.listPool = {}
	WeaponProficiency.listData = {}
end

function init()
	WeaponProficiency.window = g_ui.displayUI("weapon_proficiency")
	WeaponProficiency.displayItemPanel = WeaponProficiency.window:recursiveGetChildById("itemPanel")
	WeaponProficiency.perkPanel = WeaponProficiency.window:recursiveGetChildById("bonusProgressBackground")
	WeaponProficiency.bonusDetailPanel = WeaponProficiency.window:recursiveGetChildById("bonusDetailBackground")
	WeaponProficiency.optionFilter = WeaponProficiency.window:recursiveGetChildById("classFilter")
	WeaponProficiency.starProgressPanel = WeaponProficiency.window:recursiveGetChildById("starsPanelBackground")
	WeaponProficiency.itemListScroll = WeaponProficiency.window:recursiveGetChildById("itemListScroll")
	WeaponProficiency.vocationWarning = WeaponProficiency.window:recursiveGetChildById("vocationWarning")
	WeaponProficiency.modifyRow = WeaponProficiency.window:recursiveGetChildById("modifyRow")

	-- texto oficial do "?" da linha Modify (multilinha via Lua: pelo OTML os \n
	-- corrompem — armadilha do heredoc ja paga duas vezes)
	if WeaponProficiency.modifyRow then
		local help = WeaponProficiency.modifyRow:getChildById("modifyHelp")

		if help then
			help:setTooltip("You can modify up to 2 perks, replacing their bonus with another\nrandomly selected one.\nThe first modification requires proficiency level 3 and costs 250 dust;\nthe second requires that you have mastered the weapon and costs 1,000 dust.\nYou can always restore the perk to its original state and choose\nanother one to modify.")
		end

		WeaponProficiency:updateModifyRow()
	end

	WeaponProficiency.window:hide()
	connect(g_game, {
		onInspection = onInspection,
		onGameStart = onGameStart,
		onGameEnd = onGameEnd,
		onWeaponProficiency = onWeaponProficiency,
		-- o 0x5C (ganho de XP da arma) chega como onWeaponProficiencyExperience:
		-- o nome onProficiencyNotification do client do RubinOT nunca e emitido
		-- aqui, e por isso a porcentagem da top bar ficava parada em 0%
		onWeaponProficiencyExperience = onProficiencyNotification
	})
	connect(g_things, {
		onLoadDat = loadProficiencyJson
	})

	if g_things.isDatLoaded() then
		loadProficiencyJson()
	end
end

function terminate()
	disconnect(g_game, {
		onInspection = onInspection,
		onGameStart = onGameStart,
		onGameEnd = onGameEnd,
		onWeaponProficiency = onWeaponProficiency,
		-- o 0x5C (ganho de XP da arma) chega como onWeaponProficiencyExperience:
		-- o nome onProficiencyNotification do client do RubinOT nunca e emitido
		-- aqui, e por isso a porcentagem da top bar ficava parada em 0%
		onWeaponProficiencyExperience = onProficiencyNotification
	})
	disconnect(g_things, {
		onLoadDat = loadProficiencyJson
	})
end

function onGameStart()
	WeaponProficiency.allProficiencyRequested = false
	WeaponProficiency.saveWeaponMissing = false
	WeaponProficiency.firstItemRequested = nil

	-- o g_things.onLoadDat so e emitido pelo loadDat legado: o caminho de
	-- appearances (1281+, que e o nosso) nao emite nada, entao o cache de itens
	-- nunca era montado no 15.25 e a janela abria com a lista vazia. Aqui o dat
	-- ja esta carregado.
	if table.empty(WeaponProficiency.itemList) then
		loadProficiencyJson()
	end
end

function onGameEnd()
	WeaponProficiency.window:hide()
	WeaponProficiency:reset()

	if WeaponProficiency.warningWindow then
		WeaponProficiency:destroy()

		WeaponProficiency.warningWindow = nil
	end

	g_client.setInputLockWidget(nil)
end

function loadProficiencyJson()
	ProficiencyData:loadProficiencyJson()
end

function show()
	WeaponProficiency.window:show(true)
	WeaponProficiency.window:raise()
	WeaponProficiency.window:focus()
end

function hide()
	WeaponProficiency.window:hide()
end

function getUnknownMarketCategory(arg_8_0)
	return UnknownCategories[arg_8_0:getWeaponType()]
end

function sortWeaponProficiency(arg_9_0)
	local var_9_0 = WeaponProficiency.itemList[arg_9_0]

	if not var_9_0 then
		return
	end

	table.sort(var_9_0, function(arg_10_0, arg_10_1)
		local var_10_0 = arg_10_0.marketData.showAs
		local var_10_1 = arg_10_1.marketData.showAs
		local var_10_2 = WeaponProficiency.cacheList[var_10_0] and WeaponProficiency.cacheList[var_10_0].exp or 0
		local var_10_3 = WeaponProficiency.cacheList[var_10_1] and WeaponProficiency.cacheList[var_10_1].exp or 0

		if var_10_2 == var_10_3 then
			return arg_10_0.marketData.name:lower() < arg_10_1.marketData.name:lower()
		end

		return var_10_3 < var_10_2
	end)
end

function requestOpenWindow(arg_11_0)
	local var_11_0 = "Weapons: All"
	local var_11_1
	local var_11_2 = modules.game_inventory.getLeftSlotItem()

	-- item cujo tipo de arma nao esta no UnknownCategories devolve categoria nil:
	-- sem o fallback o onWeaponCategoryChange saia na primeira linha e a janela
	-- abria com a lista vazia
	if var_11_2 then
		var_11_0 = WeaponCategoryToString[getUnknownMarketCategory(var_11_2)] or var_11_0
		var_11_1 = var_11_2:getId()
	end

	if arg_11_0 then
		var_11_0 = WeaponCategoryToString[getUnknownMarketCategory(arg_11_0)] or var_11_0
		var_11_1 = arg_11_0:getId()
	end

	if WeaponProficiency.firstItemRequested then
		var_11_0 = WeaponCategoryToString[getUnknownMarketCategory(WeaponProficiency.firstItemRequested)] or var_11_0
		var_11_1 = WeaponProficiency.firstItemRequested:getId()
		WeaponProficiency.firstItemRequested = nil
	end

	if not WeaponProficiency.allProficiencyRequested then
		-- o pedido 0x01 devolve um 0xC4 por arma JA treinada -- e nada quando o
		-- personagem nao tem nenhuma. Como nao existe ack de "lista completa" no
		-- nosso protocolo (o onInspection do client do RubinOT nunca e emitido
		-- aqui), esperar por resposta deixava a janela sem abrir nunca: pede a
		-- lista e abre na hora, que os 0xC4 preenchem os exp quando chegarem.
		WeaponProficiency.allProficiencyRequested = true

		g_game.sendWeaponProficiencyAction(1)
	end

	-- saldo de dust para a pill da linha Modify
	pcall(function() g_game.requestResource(ResourceForgeDust) end)

	local var_11_3 = false
	local var_11_4 = var_11_0 ~= "Weapons: All"

	if not var_11_4 then
		var_11_3 = true

		sortWeaponProficiency(MarketCategory.WeaponsAll)
	end

	WeaponProficiency.filters.vocButton = var_11_4

	WeaponProficiency.window:recursiveGetChildById("vocButton"):setChecked(var_11_4, true)
	WeaponProficiency:onClearSearch(true)
	WeaponProficiency:onWeaponCategoryChange(var_11_0, nil, var_11_1, var_11_3)

	g_client.setInputLockWidget(WeaponProficiency.window)
	show()
end

function onInspection(arg_12_0, arg_12_1, arg_12_2, arg_12_3)
	if arg_12_0 ~= 2 then
		return
	end

	local var_12_0 = WeaponProficiency.window:recursiveGetChildById("infoWidget")
	local var_12_1 = arg_12_1

	for iter_12_0, iter_12_1 in pairs(arg_12_3) do
		var_12_1 = var_12_1 .. string.format("\n%s: %s", iter_12_1.detail, wrapTextByWords(iter_12_1.description, 52))
	end

	if not WeaponProficiency.allProficiencyRequested then
		WeaponProficiency.allProficiencyRequested = true

		requestOpenWindow()
	end

	var_12_0:setTooltip(var_12_1)
end

-- o 0xC4 daqui e (itemId, exp, perks, categoria): nao existe o "effective level"
-- que o client do RubinOT recebia no meio. Guardar o 3o argumento em
-- effectiveLevel punha uma TABELA onde o resto do modulo espera numero, e o
-- "effectiveLevel > 0" do filtro estourava erro de Lua dentro de callback C++ --
-- ou seja, derrubava o client ao trocar de categoria
-- SU2026 Modify: o 5o argumento (rabo novo do 0xC4, so no nosso protocolo) traz
-- as celulas substituidas: {level, index, srcProficiencyId, srcLevel, srcIndex},
-- tudo 0-based como o resto do protocolo
function onWeaponProficiency(arg_13_0, arg_13_1, arg_13_2, arg_13_3, mods)
	WeaponProficiency.cacheList[arg_13_0] = {
		exp = arg_13_1,
		perks = arg_13_2,
		mods = mods or {}
	}

	sortWeaponProficiency(arg_13_3)
	WeaponProficiency:onUpdateSelectedProficiency(arg_13_0)
	WeaponProficiency:refreshPerkGridIfCurrent(arg_13_0)
end

-- (itemId, exp, temPerkNaoUsado) -- o client do RubinOT ainda recebia o proprio
-- item como 4o argumento; aqui ele sai do g_things pelo id
function onProficiencyNotification(arg_14_0, arg_14_1, arg_14_2)
	local var_14_0 = WeaponProficiency.cacheList[arg_14_0]

	if not var_14_0 then
		WeaponProficiency.cacheList[arg_14_0] = {
			exp = arg_14_1,
			perks = {}
		}
	elseif arg_14_1 > 0 then
		var_14_0.exp = arg_14_1
	end

	local var_14_1 = g_things.getThingType(arg_14_0, ThingCategoryItem)

	if not var_14_1 or var_14_1:getProficiencyId() == 0 then
		return
	end

	local var_14_2 = var_14_1:getMarketData().category

	if not WeaponProficiency.itemList[var_14_2] then
		var_14_2 = getUnknownMarketCategory(var_14_1)
	end

	sortWeaponProficiency(var_14_2)
	modules.game_topbar.onUpdateProficiencyData(WeaponProficiency.cacheList[arg_14_0], arg_14_2, var_14_1)
	-- o 0xC4 (onWeaponProficiency) redesenha o painel de detalhe; o 0x5C so
	-- mexia no cache, entao a janela aberta na propria arma ficava com o numero
	-- velho enquanto a barra da top bar andava
	WeaponProficiency:onUpdateSelectedProficiency(arg_14_0)
end

local function var_0_0()
	local var_15_0 = g_game.getLocalPlayer()

	if not var_15_0 or not g_game.isOnline() then
		return false
	end

	return var_15_0:isInProtectionZone()
end

local function var_0_1(arg_16_0)
	if not arg_16_0 then
		return false
	end

	local var_16_0 = ProficiencyData:getMaxExperience(ProficiencyData:getPerkLaneCount(arg_16_0:getProficiencyId()), arg_16_0)
	local var_16_1 = WeaponProficiency.cacheList[arg_16_0:getId()]

	return var_16_0 <= (var_16_1 and var_16_1.exp or 0)
end

local function var_0_2(arg_17_0, arg_17_1, arg_17_2, arg_17_3, arg_17_4, arg_17_5, arg_17_6, arg_17_7)
	if arg_17_0.blocked or arg_17_0.active or arg_17_0.locked then
		return true
	end

	local var_17_0 = not arg_17_1:isVisible()

	arg_17_1:setVisible(false)
	arg_17_2:setVisible(true)
	arg_17_3:setImageSource("/images/game/proficiency/border-weaponmasterytreeicons-active")
	arg_17_4:setImageSource("")
	arg_17_4:setText(arg_17_5)

	if arg_17_4:getWrappedLinesCount() > 4 then
		arg_17_4:setText(short_text(arg_17_5, 57))
		arg_17_4:setTooltip(arg_17_5)
	end

	if arg_17_7.Type == PERK_SPELL_AUGMENT then
		arg_17_6:setVisible(false)
	end

	arg_17_0.active = true
end

local function var_0_3(arg_18_0, arg_18_1, arg_18_2, arg_18_3, arg_18_4, arg_18_5)
	arg_18_0:setVisible(true)
	arg_18_0:setOpacity(1)
	arg_18_1:setVisible(false)
	arg_18_2:setImageSource("/images/game/proficiency/border-weaponmasterytreeicons-inactive")
	arg_18_3:setImageSource("/images/game/proficiency/icon-lock-grey")
	arg_18_3:setText("")
	arg_18_3:removeTooltip()

	if arg_18_5.Type == PERK_SPELL_AUGMENT then
		arg_18_4:setVisible(true)
		arg_18_4:setOpacity(1)
	end
end

local function var_0_4(arg_19_0, arg_19_1)
	for iter_19_0 = 0, 2 do
		local var_19_0 = arg_19_0:getChildById("bonusIcon" .. iter_19_0)

		if var_19_0 and var_19_0 ~= arg_19_1 and var_19_0.active then
			var_19_0.blocked = false
			var_19_0.active = false

			local var_19_1 = var_19_0:getChildById("icon-grey")
			local var_19_2 = var_19_0:getChildById("highlight")
			local var_19_3 = var_19_0:getChildById("border")
			local var_19_4 = var_19_0:getChildById("iconPerks-grey")
			local var_19_5 = var_19_0:getChildById("iconPerks")

			var_19_1:setVisible(true)
			var_19_1:setOpacity(1)
			var_19_2:setVisible(false)
			var_19_3:setImageSource("/images/game/proficiency/border-weaponmasterytreeicons-inactive")

			if var_19_5:isVisible() then
				var_19_4:setVisible(true)
				var_19_4:setOpacity(1)
			end
		end
	end
end

local function var_0_5(arg_20_0, arg_20_1, arg_20_2, arg_20_3)
	if not arg_20_0 then
		return
	end

	local var_20_0 = arg_20_0:getChildById("bonusSelectProgress")
	local var_20_1 = WeaponProficiency.starProgressPanel:getChildById("starWidget" .. arg_20_2)
	local var_20_2 = var_20_1:getChildById("starProgress")
	local var_20_3 = ProficiencyData:getLevelPercent(arg_20_1, arg_20_2, arg_20_3)
	local var_20_4 = ProficiencyData:getMaxExperienceByLevel(arg_20_2, arg_20_3)

	var_20_0:setPercent(var_20_3)
	var_20_2:setPercent(var_20_3)
	var_20_2:setTooltip(string.format("%s / %s", comma_value(arg_20_1), comma_value(var_20_4)))

	if var_20_3 >= 100 then
		local var_20_5 = var_0_1(arg_20_3) and "gold" or "silver"

		var_20_1:getChildById("star"):setImageSource(string.format("/images/store/icon-star-%s", var_20_5))

		for iter_20_0, iter_20_1 in pairs(arg_20_0.currentPerkPanel:getChildren()) do
			iter_20_1.blocked = false
		end
	end
end

-- No 15.25 a restricao de vocacao e o nivel minimo vem nas flags de TOPO da
-- appearance (thingType), nao no marketData: la dentro `restrictVocation` e uma
-- mascara de bits montada so a partir do `restrict_to_profession` do bloco de
-- mercado, que esta zerado em todas as 632 armas -- por isso os botoes Voc. e
-- Level nao filtravam nada. `getRestrictVocation()` devolve a LISTA de profissoes
-- (1=knight ... 5=monk), que e o formato que o codigo do RubinOT esperava.
function isVocationBlocked(arg_0_0, arg_0_1)
	local var_0_10 = arg_0_0 and arg_0_0.thingType and arg_0_0.thingType:getRestrictVocation()

	if type(var_0_10) ~= "table" or #var_0_10 == 0 or not arg_0_1 or arg_0_1 <= 0 then
		return false
	end

	return not table.contains(var_0_10, arg_0_1)
end

function getItemRequiredLevel(arg_0_2)
	local var_0_11 = arg_0_2 and arg_0_2.thingType and arg_0_2.thingType:getMinimumLevel() or 0

	if var_0_11 > 0 then
		return var_0_11
	end

	return arg_0_2 and arg_0_2.marketData and arg_0_2.marketData.requiredLevel or 0
end

local function var_0_6(arg_21_0)
	local var_21_0 = g_game.getLocalPlayer()

	if not var_21_0 then
		return false
	end

	local var_21_1 = WeaponProficiency.effectiveLevel > 0 and WeaponProficiency.effectiveLevel or var_21_0:getLevel()
	local var_21_2 = translateWheelVocation(var_21_0:getVocation())

	if WeaponProficiency.filters.levelButton and var_21_1 < getItemRequiredLevel(arg_21_0) then
		return false
	end

	if WeaponProficiency.filters.vocButton and isVocationBlocked(arg_21_0, var_21_2) then
		return false
	end

	if WeaponProficiency.filters.oneButton and arg_21_0.thingType:getClothSlot() ~= 6 then
		return false
	end

	if WeaponProficiency.filters.twoButton and arg_21_0.thingType:getClothSlot() ~= 0 then
		return false
	end

	return true
end

local function var_0_7(arg_22_0, arg_22_1, arg_22_2, arg_22_3, arg_22_4, arg_22_5)
	if arg_22_0.Type == PERK_SPELL_AUGMENT then
		arg_22_3:setImageSource(string.format("%s-off", arg_22_1))
		arg_22_3:setImageClip(string.format("%s 64 64", arg_22_2))

		local var_22_0 = ProficiencyData:getAugmentIconClip(arg_22_0)

		arg_22_4:setVisible(true)
		arg_22_5:setVisible(true)
		arg_22_4:setImageClip(string.format("%s 32 32", var_22_0))

		local var_22_1 = tonumber(var_22_0:match("^(%d+)")) or 0

		arg_22_5:setImageClip(string.format("%d 32 32 32", var_22_1))
	else
		local var_22_2 = tonumber(arg_22_2:match("^(%d+)")) or 0

		arg_22_3:setImageSource(arg_22_1)
		arg_22_3:setImageClip(string.format("%d 64 64 64", var_22_2))
	end
end

local function var_0_8(arg_23_0, arg_23_1, arg_23_2)
	return function(arg_24_0, arg_24_1)
		if not arg_23_0.active and not arg_23_0.locked and not arg_23_0.blocked then
			local var_24_0 = arg_24_1 and 0.5 or 1

			arg_23_1:setOpacity(var_24_0)
			arg_23_2:setOpacity(var_24_0)
		end

		g_tooltip.onWidgetHoverChange(arg_24_0, arg_24_1)
	end
end

local function var_0_9(arg_25_0, arg_25_1, arg_25_2, arg_25_3, arg_25_4, arg_25_5, arg_25_6, arg_25_7, arg_25_8, arg_25_9)
	return function()
		if arg_25_0.blocked or arg_25_0.active or arg_25_0.locked then
			return
		end

		var_0_4(arg_25_1, arg_25_0)
		var_0_2(arg_25_0, arg_25_5, arg_25_3, arg_25_4, arg_25_2:recursiveGetChildById("bonusName"), arg_25_7, arg_25_6, arg_25_8)
		WeaponProficiency:checkPerksMatch(arg_25_9)
	end
end

function WeaponProficiency.reset(arg_27_0)
	arg_27_0.cacheList = {}
	arg_27_0.allProficiencyRequested = false
end

function WeaponProficiency.updateMainButtons(arg_28_0, arg_28_1)
	local var_28_0 = var_0_0() and table.size(arg_28_1.perks) > 0
	local var_28_1 = arg_28_0.window:getChildById("reset")
	local var_28_2 = arg_28_0.window:getChildById("apply")
	local var_28_3 = arg_28_0.window:getChildById("ok")
	local var_28_4 = arg_28_0.window:getChildById("close")

	var_28_1:setOn(var_28_0)
	var_28_2:setOn(false)
	var_28_3:setOn(false)

	local var_28_5 = "Reset your perks"

	if not var_0_0() then
		var_28_5 = "You can only reset your perks in a protection zone."
	elseif table.empty(arg_28_1.perks) then
		var_28_5 = "You don't have any perks to reset."
	end

	var_28_1:setTooltip(var_28_5)
	var_28_2:setTooltip("No changes have been made to your perks.")
	var_28_4:setText("Close")
end

function WeaponProficiency.createItemCache(arg_29_0)
	arg_29_0.itemList[MarketCategory.WeaponsAll] = {}

	for iter_29_0, iter_29_1 in pairs(arg_29_0.ItemCategory) do
		arg_29_0.itemList[iter_29_1] = {}
	end

	local var_29_0 = g_things.getProficiencyThings()
	local var_29_1 = arg_29_0.window:recursiveGetChildById("itemList")

	for iter_29_2, iter_29_3 in pairs(var_29_0) do
		local var_29_2 = Item.create(iter_29_3:getId())
		local var_29_3 = iter_29_3:getMarketData()

		if not table.empty(var_29_3) then
			if arg_29_0.itemList[var_29_3.category] == nil then
				var_29_3.category = getUnknownMarketCategory(iter_29_3)
				var_29_3.showAs = iter_29_3:getId()
			end
		end

		-- nem toda arma com proficiencia cai numa das seis categorias: a de
		-- mercado pode ser outra e o tipo de arma pode nao estar no
		-- UnknownCategories (WEAPON_NONE, municao...). Sem esta guarda o
		-- table.insert recebia itemList[nil], e o erro de Lua, por vir de dentro
		-- de um callback C++, derrubava o client inteiro.
		if not table.empty(var_29_3) and arg_29_0.itemList[var_29_3.category] then
			var_29_2:setId(var_29_3.showAs)

			if string.empty(var_29_3.name) then
				var_29_3.name = g_things.getCyclopediaItemName(iter_29_3:getId())
			end

			local var_29_4 = {
				displayItem = var_29_2,
				thingType = iter_29_3,
				marketData = var_29_3
			}

			table.insert(arg_29_0.itemList[var_29_3.category], var_29_4)
			table.insert(arg_29_0.itemList[MarketCategory.WeaponsAll], var_29_4)
		end
	end

	local function var_29_5(arg_30_0, arg_30_1)
		return arg_30_0.marketData.name:lower() < arg_30_1.marketData.name:lower()
	end

	for iter_29_4, iter_29_5 in pairs(arg_29_0.itemList) do
		table.sort(iter_29_5, var_29_5)
	end
end

function WeaponProficiency.onItemListValueChange(arg_31_0, arg_31_1, arg_31_2, arg_31_3)
	if arg_31_2 == arg_31_0.oldScrollValue then
		return
	end

	arg_31_0.oldScrollValue = arg_31_2

	local var_31_0 = arg_31_0.window:recursiveGetChildById("itemList")

	if #arg_31_0.listData > 30 and #arg_31_0.listData <= 35 then
		var_31_0:setVirtualOffset({
			x = 0,
			y = arg_31_3 > 0 and 8 or 0
		})

		return true
	end

	local var_31_1 = 5
	local var_31_2 = var_31_1 * 8
	local var_31_3 = #arg_31_0.listData
	local var_31_4 = arg_31_2 * var_31_1 + 1
	local var_31_5 = var_31_4 + var_31_2 - 1
	local var_31_6 = var_31_4

	arg_31_0.offset = arg_31_0.offset + arg_31_2 % 5 * 2

	if arg_31_0.offset > 64 or arg_31_2 == 0 then
		arg_31_0.offset = 0
	end

	if var_31_3 <= var_31_5 then
		arg_31_0.offset = 7
	end

	var_31_0:setVirtualOffset({
		x = 0,
		y = arg_31_0.offset
	})

	local var_31_7 = arg_31_0.displayItemPanel:getChildById("item"):getItem()

	for iter_31_0, iter_31_1 in pairs(var_31_0:getChildren()) do
		if var_31_3 < var_31_6 then
			iter_31_1:setVisible(false)
		else
			local var_31_8 = arg_31_0.listData[var_31_6]

			if not var_31_8 then
				iter_31_1:setVisible(false)
			else
				iter_31_1:getChildById("item"):setItem(var_31_8.displayItem)
				iter_31_1:setTooltip(var_31_8.marketData.name)

				iter_31_1.cache = var_31_8

				iter_31_1:setVisible(true)

				if iter_31_1:isFocused() then
					var_31_0:focusChild(nil, MouseFocusReason, false, true)
				end

				if var_31_7 and var_31_7:getId() == var_31_8.marketData.showAs then
					var_31_0:focusChild(iter_31_1, MouseFocusReason, false, true)
				end

				local var_31_9 = arg_31_0.cacheList[var_31_8.marketData.showAs] or nil
				local var_31_10 = ProficiencyData:getCurrentLevelByExp(var_31_8.displayItem, var_31_9 and var_31_9.exp or 0)
				local var_31_11 = iter_31_1:getChildById("starsBackground")
				local var_31_12 = var_0_1(var_31_8.displayItem)

				var_31_11:destroyChildren()

				if var_31_10 > 0 then
					for iter_31_2 = 1, var_31_10 do
						local var_31_13 = g_ui.createWidget("MiniStar", var_31_11)

						if var_31_12 then
							var_31_13:setImageSource("/images/game/proficiency/icon-star-tiny-gold")
						end
					end
				end

				var_31_6 = var_31_6 + 1
			end
		end
	end
end

function WeaponProficiency.onWeaponCategoryChange(arg_32_0, arg_32_1, arg_32_2, arg_32_3, arg_32_4, arg_32_5)
	local var_32_0 = WeaponStringToCategory[arg_32_1]

	if not var_32_0 then
		return
	end

	sortWeaponProficiency(var_32_0)
	arg_32_0.optionFilter:setCurrentOption(arg_32_1, true)

	local var_32_1
	local var_32_2 = arg_32_0.window:recursiveGetChildById("itemList")
	local var_32_3 = arg_32_0.displayItemPanel:getChildById("item"):getItem()

	var_32_2.onChildFocusChange = nil
	arg_32_0.listCapacity = (math.floor(var_32_2:getHeight() / arg_32_0.listWidgetHeight) + 2) * 5
	arg_32_0.listMinWidgets = 0
	arg_32_0.oldScrollValue = 0
	arg_32_0.listPool = {}
	arg_32_0.listData = {}

	for iter_32_0, iter_32_1 in pairs(arg_32_0.itemList[var_32_0]) do
		if not var_0_6(iter_32_1) then
			-- block empty
		elseif arg_32_2 and not string.empty(arg_32_2) and not matchText(arg_32_2:lower(), iter_32_1.marketData.name:lower()) then
			-- block empty
		else
			table.insert(arg_32_0.listData, iter_32_1)
		end
	end

	local var_32_4 = 0

	for iter_32_2, iter_32_3 in pairs(arg_32_0.listData) do
		if #arg_32_0.listPool >= arg_32_0.listCapacity then
			break
		end

		local var_32_5 = var_32_2:recursiveGetChildById("widget_" .. var_32_4)

		if not var_32_5 or not var_0_6(iter_32_3) then
			-- block empty
		elseif arg_32_2 and not string.empty(arg_32_2) and not matchText(arg_32_2:lower(), iter_32_3.marketData.name:lower()) then
			-- block empty
		else
			var_32_5:getChildById("item"):setItem(iter_32_3.displayItem)
			var_32_5:setVisible(true)
			var_32_5:setTooltip(iter_32_3.marketData.name)

			var_32_5.cache = iter_32_3

			if not var_32_1 then
				if arg_32_3 and arg_32_3 == iter_32_3.marketData.showAs then
					var_32_1 = var_32_5
				elseif arg_32_5 and not arg_32_4 and var_32_3 and var_32_3:getId() == iter_32_3.marketData.showAs then
					var_32_1 = var_32_5
				end
			end

			local var_32_6 = arg_32_0.cacheList[iter_32_3.marketData.showAs] or nil
			local var_32_7 = ProficiencyData:getCurrentLevelByExp(iter_32_3.displayItem, var_32_6 and var_32_6.exp or 0)
			local var_32_8 = var_32_5:getChildById("starsBackground")

			var_32_8:destroyChildren()

			local var_32_9 = var_0_1(iter_32_3.displayItem)

			if var_32_7 > 0 then
				for iter_32_4 = 1, var_32_7 do
					local var_32_10 = g_ui.createWidget("MiniStar", var_32_8)

					if var_32_9 then
						var_32_10:setImageSource("/images/game/proficiency/icon-star-tiny-gold")
					end
				end
			end

			var_32_4 = var_32_4 + 1

			table.insert(arg_32_0.listPool, var_32_5)
		end
	end

	for iter_32_5 = var_32_4, arg_32_0.listCapacity do
		local var_32_11 = var_32_2:recursiveGetChildById("widget_" .. iter_32_5)

		if var_32_11 then
			var_32_11:setVisible(false)
		end
	end

	arg_32_0.listMaxWidgets = math.ceil(#arg_32_0.listData / 5 - 7)

	local var_32_12 = false

	if #arg_32_0.listData > 30 and #arg_32_0.listData <= 35 then
		arg_32_0.listMaxWidgets = 1
		var_32_12 = true
	end

	arg_32_0.itemListScroll:setValue(0)
	arg_32_0.itemListScroll:setMinimum(arg_32_0.listMinWidgets)
	arg_32_0.itemListScroll:setMaximum(math.max(0, arg_32_0.listMaxWidgets))

	function arg_32_0.itemListScroll.onValueChange(arg_33_0, arg_33_1, arg_33_2)
		arg_32_0:onItemListValueChange(arg_33_0, arg_33_1, arg_33_2)
	end

	arg_32_0.itemListScroll:setVisibleItems(var_32_12 and 9 or math.min(#arg_32_0.listData, 45))
	arg_32_0.itemListScroll:setVirtualChilds(var_32_12 and 10 or #arg_32_0.listData)
	var_32_2:setVirtualOffset({
		x = 0,
		y = 0
	})

	function var_32_2.onChildFocusChange(arg_34_0, arg_34_1)
		WeaponProficiency:onItemListFocusChange(arg_34_1.cache)
	end

	if var_32_1 or arg_32_4 then
		var_32_2:focusChild(var_32_1 or var_32_2:getFirstChild(), MouseFocusReason, true)
	else
		var_32_2:focusChild(nil, MouseFocusReason, false, true)
	end

	if arg_32_3 and not var_32_1 then
		for iter_32_6, iter_32_7 in pairs(arg_32_0.itemList[var_32_0]) do
			if arg_32_3 == iter_32_7.marketData.showAs then
				arg_32_0:onItemListFocusChange(iter_32_7)

				break
			end
		end
	end
end

function WeaponProficiency.onItemListFocusChange(arg_35_0, arg_35_1)
	if not arg_35_1 or not g_game.isOnline() then
		return
	end

	local var_35_0 = arg_35_0.displayItemPanel:getChildById("item")
	local var_35_1 = var_35_0:getItem()

	if arg_35_0.saveWeaponMissing and var_35_1 then
		arg_35_0:onCloseMessage(false, var_35_1, function()
			arg_35_0:onItemListFocusChange(arg_35_1)
		end)

		return
	end

	local var_35_2 = arg_35_1.displayItem
	local var_35_3 = var_35_2:getId()

	-- SU2026 Modify: guarda a entrada corrente para o redesenho pos-0xC4 e limpa
	-- a selecao da linha Modify se a arma mudou
	arg_35_0.currentListEntry = arg_35_1

	if arg_35_0.selectedCell and arg_35_0.selectedCell.itemId ~= var_35_3 then
		arg_35_0.selectedCell = nil
	end

	arg_35_0:updateModifyRow()

	var_35_0:setItem(var_35_2)
	arg_35_0.displayItemPanel:getChildById("itemNameTitle"):setText(arg_35_1.marketData.name)
	arg_35_0.perkPanel:destroyChildren()
	arg_35_0.bonusDetailPanel:destroyChildren()
	arg_35_0.starProgressPanel:destroyChildren()

	local var_35_4 = g_game.getLocalPlayer()
	local var_35_6 = translateWheelVocation(var_35_4:getVocation())
	local var_35_7 = WeaponProficiency.effectiveLevel > 0 and WeaponProficiency.effectiveLevel or var_35_4:getLevel()
	local var_35_8 = isVocationBlocked(arg_35_1, var_35_6) or var_35_7 < getItemRequiredLevel(arg_35_1)

	arg_35_0.vocationWarning:setVisible(var_35_8)

	local var_35_9 = arg_35_0.cacheList[var_35_3] or {
		exp = 0,
		perks = {}
	}

	arg_35_0.cacheList[var_35_3] = var_35_9

	g_game.doThing(false)
	g_game.sendInspectionObject(4, var_35_3, 0)
	g_game.doThing(true)

	if arg_35_0.allProficiencyRequested then
		g_game.doThing(false)
		g_game.sendWeaponProficiencyAction(0, var_35_3)
		g_game.doThing(true)
	end

	local var_35_10 = var_35_2:getProficiencyId()
	local var_35_11 = ProficiencyData:getContentById(var_35_10)

	if not var_35_11 then
		return
	end

	-- SU2026 Modify: aplica as substituicoes do jogador sobre uma COPIA da
	-- arvore (a original do json fica intacta); modifiedCells marca as celulas
	local modifiedCells
	var_35_11, modifiedCells = WeaponProficiency.applyPerkMods(var_35_11, var_35_9.mods)

	arg_35_0:updateExperienceProgress(var_35_9.exp, #var_35_11.Levels, var_35_2)

	for iter_35_0, iter_35_1 in ipairs(var_35_11.Levels) do
		local var_35_12 = g_ui.createWidget("BonusSelectPanel", arg_35_0.perkPanel)
		local var_35_13 = g_ui.createWidget("BonusDetailPanel", arg_35_0.bonusDetailPanel)

		var_35_13:setId("bonusDetail_" .. iter_35_0)

		g_ui.createWidget("StarWidget", arg_35_0.starProgressPanel):setId("starWidget" .. iter_35_0)
		var_35_12:getChildById("bonusSelectProgress"):setPercent(0)

		local var_35_14 = arg_35_0.perkPanelsName[#iter_35_1.Perks] and var_35_12:getChildById(arg_35_0.perkPanelsName[#iter_35_1.Perks])

		if var_35_14 then
			var_35_14:setVisible(true)

			var_35_12.currentPerkPanel = var_35_14
		end

		local var_35_15 = not var_0_0() and var_35_9.perks[iter_35_0 - 1]

		for iter_35_2, iter_35_3 in ipairs(iter_35_1.Perks) do
			local var_35_16 = var_35_14:getChildById(string.format("bonusIcon%s", iter_35_2 - 1))
			local var_35_17 = var_35_16:getChildById("icon")
			local var_35_18 = var_35_16:getChildById("icon-grey")
			local var_35_19 = var_35_16:getChildById("border")
			local var_35_20 = var_35_16:getChildById("highlight")
			local var_35_21 = var_35_16:getChildById("iconPerks")
			local var_35_22 = var_35_16:getChildById("iconPerks-grey")
			local var_35_23, var_35_24 = ProficiencyData:getImageSourceAndClip(iter_35_3)
			local var_35_25, var_35_26 = ProficiencyData:getBonusNameAndTooltip(iter_35_3)

			local isModifiedCell = modifiedCells and modifiedCells[iter_35_0 .. ":" .. iter_35_2] or false

			if isModifiedCell then
				var_35_16:setTooltip(string.format("%s\n\n%s\n\n(Modified perk - right-click to modify again or restore)", var_35_25, var_35_26))
			else
				var_35_16:setTooltip(string.format("%s\n\n%s", var_35_25, var_35_26))
			end

			-- SU2026 Modify: botao direito abre o menu; o badge de dust marca so a
			-- celula JA modificada; clicar em qualquer celula a torna o alvo da
			-- linha "Modify" oficial (abaixo do box da arma)
			local modifyMenu = WeaponProficiency.makePerkContextMenu(var_35_3, iter_35_0 - 1, iter_35_2 - 1, isModifiedCell)

			var_35_16.onMouseRelease = modifyMenu
			var_35_16.cellLevel0 = iter_35_0 - 1
			var_35_16.cellIndex0 = iter_35_2 - 1

			local modifyBadge = var_35_16:getChildById("modifyButton")

			if modifyBadge then
				modifyBadge:setVisible(isModifiedCell and true or false)
				modifyBadge:setTooltip("Modified perk - right-click to modify again or restore")

				modifyBadge.onClick = function(widget)
					modifyMenu(widget, widget:getPosition(), MouseRightButton)
				end
			end

			var_35_16.blocked, var_35_16.locked, var_35_16.active = true, false, false
			var_35_16.perkData = iter_35_3

			var_35_17:setImageSource(var_35_23)
			var_35_17:setImageClip(string.format("%s 64 64", var_35_24))
			var_0_7(iter_35_3, var_35_23, var_35_24, var_35_18, var_35_21, var_35_22)

			if var_35_9.perks[iter_35_0 - 1] == iter_35_2 - 1 then
				var_35_16.blocked = false

				var_0_2(var_35_16, var_35_18, var_35_20, var_35_19, var_35_13:recursiveGetChildById("bonusName"), var_35_26, var_35_22, iter_35_3)
			end

			if var_35_15 then
				var_35_16:getChildById("locked-perk"):setVisible(true)

				var_35_16.locked = true
			end

			var_35_16.onHoverChange = var_0_8(var_35_16, var_35_18, var_35_22)

			local baseClick = var_0_9(var_35_16, var_35_14, var_35_13, var_35_20, var_35_19, var_35_18, var_35_22, var_35_26, iter_35_3, var_35_3)

			var_35_16.onClick = function()
				baseClick()
				WeaponProficiency:setSelectedCell(var_35_3, var_35_16.cellLevel0, var_35_16.cellIndex0)
			end
		end

		var_0_5(var_35_12, var_35_9.exp, iter_35_0, var_35_2)
	end
end

function WeaponProficiency.onUpdateSelectedProficiency(arg_37_0, arg_37_1)
	local var_37_0 = arg_37_0.displayItemPanel:getChildById("item"):getItem()

	if not var_37_0 or var_37_0:getId() ~= arg_37_1 then
		return
	end

	local var_37_1 = arg_37_0.cacheList[arg_37_1] or {
		exp = 0,
		perks = {}
	}
	local var_37_2 = var_37_1.exp

	arg_37_0:updateExperienceProgress(var_37_2, #arg_37_0.perkPanel:getChildren(), var_37_0)
	arg_37_0:updateMainButtons(var_37_1)

	for iter_37_0, iter_37_1 in ipairs(arg_37_0.perkPanel:getChildren()) do
		var_0_5(iter_37_1, var_37_2, iter_37_0, var_37_0)

		local var_37_3 = not var_0_0() and var_37_1.perks[iter_37_0 - 1]

		for iter_37_2, iter_37_3 in pairs(iter_37_1.currentPerkPanel:getChildren()) do
			if var_37_3 then
				iter_37_3:getChildById("locked-perk"):setVisible(true)

				iter_37_3.locked = true
			end

			if var_37_1.perks[iter_37_0 - 1] == iter_37_2 - 1 then
				iter_37_3.blocked = false
				iter_37_3.locked = false

				local var_37_4 = iter_37_3:getChildById("icon-grey")
				local var_37_5 = iter_37_3:getChildById("border")
				local var_37_6 = iter_37_3:getChildById("highlight")
				local var_37_7 = iter_37_3:getChildById("iconPerks-grey")
				local var_37_8 = arg_37_0.bonusDetailPanel:getChildById("bonusDetail_" .. iter_37_0)
				local var_37_9, var_37_10 = ProficiencyData:getBonusNameAndTooltip(iter_37_3.perkData)

				var_0_2(iter_37_3, var_37_4, var_37_6, var_37_5, var_37_8:recursiveGetChildById("bonusName"), var_37_10, var_37_7, iter_37_3.perkData)
			end
		end
	end
end

function WeaponProficiency.updateExperienceProgress(arg_38_0, arg_38_1, arg_38_2, arg_38_3)
	local var_38_0 = arg_38_0.window:recursiveGetChildById("progressDescription")
	local var_38_1 = arg_38_0.window:recursiveGetChildById("nextLevelDescription")
	local var_38_2 = arg_38_0.window:recursiveGetChildById("proficiencyProgress")
	local var_38_3 = ProficiencyData:getCurrentCeilExperience(arg_38_1, arg_38_3)
	local var_38_4 = ProficiencyData:getMaxExperience(arg_38_2, arg_38_3)
	local var_38_5 = var_38_4 <= arg_38_1

	var_38_0:setText(string.format("%s / %s", comma_value(arg_38_1), comma_value(var_38_3)))
	arg_38_0:updateItemAddons(arg_38_1, arg_38_3, var_38_5)

	if var_38_5 then
		var_38_1:setText("Mastery achieved")
	else
		var_38_1:setText(string.format("%s XP for next level", comma_value(var_38_3 - arg_38_1)))
	end

	var_38_2:setPercent(ProficiencyData:getTotalPercent(arg_38_1, arg_38_2, arg_38_3))
	var_38_2:setTooltip(string.format("%s / %s", comma_value(arg_38_1), comma_value(var_38_4)))
end

function WeaponProficiency.updateItemAddons(arg_39_0, arg_39_1, arg_39_2, arg_39_3)
	local var_39_0 = math.min(7, ProficiencyData:getCurrentLevelByExp(arg_39_2, arg_39_1))
	local var_39_1 = arg_39_0.window:recursiveGetChildById("iconMasteryLevel")
	local var_39_2 = arg_39_0.window:recursiveGetChildById("itemMasteryLevel")

	var_39_1:setImageSource("/images/game/proficiency/icon-masterylevel-" .. var_39_0)
	var_39_2:setVisible(var_39_0 > 0)

	if var_39_0 > 0 then
		local var_39_3 = arg_39_3 and "gold" or "silver"

		var_39_2:setImageSource(string.format("/images/game/proficiency/icon-masterylevel-%d-%s", var_39_0, var_39_3))
	end
end

function WeaponProficiency.toggleFilterOption(arg_40_0, arg_40_1)
	local var_40_0 = arg_40_1:getId()
	local var_40_1 = arg_40_0.window:recursiveGetChildById("oneButton")
	local var_40_2 = arg_40_0.window:recursiveGetChildById("twoButton")

	if var_40_0 == "oneButton" then
		if var_40_2:isChecked() then
			var_40_2:setChecked(false, true)

			arg_40_0.filters.twoButton = false
		end
	elseif var_40_0 == "twoButton" and var_40_1:isChecked() then
		var_40_1:setChecked(false, true)

		arg_40_0.filters.oneButton = false
	end

	arg_40_0.filters[var_40_0] = not arg_40_1:isChecked()

	arg_40_1:setChecked(not arg_40_1:isChecked())
	arg_40_0:onWeaponCategoryChange(arg_40_0.optionFilter:getCurrentOption().text)
end

function WeaponProficiency.onSearchTextChange(arg_41_0, arg_41_1)
	local var_41_0 = arg_41_0.optionFilter:getCurrentOption().text

	arg_41_0:onWeaponCategoryChange(var_41_0, arg_41_1)
end

function WeaponProficiency.onClearSearch(arg_42_0)
	local var_42_0 = arg_42_0.window:recursiveGetChildById("searchText")

	if not string.empty(var_42_0:getText()) then
		var_42_0:clearText()
	end
end

function WeaponProficiency.onApplyChanges(arg_43_0, arg_43_1, arg_43_2)
	if arg_43_1 and not arg_43_1:isOn() then
		return
	end

	local var_43_0 = arg_43_0.displayItemPanel:getChildById("item"):getItem()

	if arg_43_2 then
		var_43_0 = arg_43_2
	end

	if not var_43_0 then
		return
	end

	local var_43_1 = {}

	for iter_43_0, iter_43_1 in ipairs(arg_43_0.perkPanel:getChildren()) do
		for iter_43_2, iter_43_3 in pairs(iter_43_1.currentPerkPanel:getChildren()) do
			if not iter_43_3.blocked and iter_43_3.active then
				var_43_1[iter_43_0 - 1] = iter_43_2 - 1
			end
		end
	end

	if table.empty(var_43_1) then
		g_game.sendWeaponProficiencyAction(2, var_43_0:getId())

		arg_43_0.cacheList[var_43_0:getId()].perks = {}
	else
		g_game.sendWeaponProficiencyApply(var_43_0:getId(), var_43_1)
	end

	arg_43_0.window:getChildById("apply"):setOn(false)
	arg_43_0.window:getChildById("ok"):setOn(false)
	arg_43_0.window:getChildById("close"):setText("Close")

	arg_43_0.saveWeaponMissing = false
end

function WeaponProficiency.onResetWeapon(arg_44_0, arg_44_1)
	if not var_0_0() or not arg_44_1:isOn() then
		return
	end

	local var_44_0 = arg_44_0.displayItemPanel:getChildById("item"):getItem()

	if not var_44_0 then
		return
	end

	local var_44_1 = arg_44_0.window:getChildById("apply")
	local var_44_2 = arg_44_0.window:getChildById("ok")
	local var_44_3 = arg_44_0.window:getChildById("close")
	local var_44_4 = arg_44_0.cacheList[var_44_0:getId()] or {}
	local var_44_5 = table.size(var_44_4.perks)

	arg_44_1:setOn(false)
	var_44_1:setOn(var_44_5 > 0)
	var_44_2:setOn(var_44_5 > 0)
	arg_44_1:setTooltip("You don't have any perks to reset.")

	if var_44_5 > 0 then
		local var_44_6 = "Apply changes to your perks"

		var_44_1:setTooltip(var_44_6)
		var_44_2:setTooltip(var_44_6)
		var_44_3:setText("Cancel")

		arg_44_0.saveWeaponMissing = true
	else
		local var_44_7 = "No changes have been made to your perks."

		var_44_1:setTooltip(var_44_7)
		var_44_2:setTooltip(var_44_7)
		var_44_3:setText("Close")
	end

	for iter_44_0, iter_44_1 in ipairs(arg_44_0.perkPanel:getChildren()) do
		local var_44_8 = arg_44_0.bonusDetailPanel:getChildById("bonusDetail_" .. iter_44_0)

		for iter_44_2, iter_44_3 in pairs(iter_44_1.currentPerkPanel:getChildren()) do
			iter_44_3:getChildById("locked-perk"):setVisible(false)

			if iter_44_3.active then
				iter_44_3.blocked = false
				iter_44_3.locked = false
				iter_44_3.active = false

				local var_44_9 = iter_44_3:getChildById("icon-grey")
				local var_44_10 = iter_44_3:getChildById("border")
				local var_44_11 = iter_44_3:getChildById("highlight")
				local var_44_12 = iter_44_3:getChildById("iconPerks-grey")

				var_0_3(var_44_9, var_44_11, var_44_10, var_44_8:recursiveGetChildById("bonusName"), var_44_12, iter_44_3.perkData)
			end
		end
	end
end

function WeaponProficiency.onCloseWindow(arg_45_0, arg_45_1)
	if arg_45_1:getText() == "Close" then
		hide()
		g_client.setInputLockWidget(nil)

		return true
	end

	arg_45_0:onCloseMessage(true)
end

function WeaponProficiency.onCloseMessage(arg_46_0, arg_46_1, arg_46_2, arg_46_3)
	if arg_46_0.warningWindow then
		arg_46_0.warningWindow:destroy()
	end

	arg_46_0.window:hide()
	g_client.setInputLockWidget(nil)

	local function var_46_0()
		if arg_46_0.warningWindow then
			arg_46_0.warningWindow:destroy()

			arg_46_0.warningWindow = nil
		end

		arg_46_0.saveWeaponMissing = false

		if not arg_46_1 then
			arg_46_0.window:show()
			g_client.setInputLockWidget(arg_46_0.window)

			if arg_46_3 then
				arg_46_3()
			end
		else
			modules.game_console.getConsole():focus()
			m_interface.getRootPanel():focus()
		end
	end

	local function var_46_1()
		if arg_46_0.warningWindow then
			arg_46_0.warningWindow:destroy()

			arg_46_0.warningWindow = nil
		end

		arg_46_0:onApplyChanges(nil, arg_46_2)

		if not arg_46_1 then
			if arg_46_3 then
				arg_46_3()
			end

			arg_46_0.window:show()
			g_client.setInputLockWidget(arg_46_0.window)
		else
			modules.game_console.getConsole():focus()
			m_interface.getRootPanel():focus()
		end
	end

	arg_46_0.warningWindow = displayGeneralBox("Save?", "You did not save the changes you have made to your perks.\n\nWould you like to save your perks?", {
		{
			text = tr("Yes"),
			callback = var_46_1
		},
		{
			text = tr("No"),
			callback = var_46_0
		}
	}, yesFunction, noFunction)
end

function WeaponProficiency.checkPerksMatch(arg_49_0, arg_49_1)
	local var_49_0 = arg_49_0.cacheList[arg_49_1].perks
	local var_49_1 = true

	if table.empty(var_49_0) then
		var_49_1 = false
	else
		for iter_49_0, iter_49_1 in ipairs(arg_49_0.perkPanel:getChildren()) do
			local var_49_2 = var_49_0[iter_49_0 - 1]
			local var_49_3

			for iter_49_2, iter_49_3 in pairs(iter_49_1.currentPerkPanel:getChildren()) do
				if iter_49_3.active then
					var_49_3 = iter_49_2 - 1

					break
				end
			end

			if var_49_2 and var_49_3 ~= var_49_2 then
				var_49_1 = false

				break
			elseif not var_49_2 and var_49_3 ~= nil then
				var_49_1 = false

				break
			end
		end
	end

	local var_49_4 = arg_49_0.window:getChildById("apply")
	local var_49_5 = arg_49_0.window:getChildById("ok")
	local var_49_6 = arg_49_0.window:getChildById("close")

	if var_0_0() and not var_49_1 then
		local var_49_7 = arg_49_0.window:getChildById("reset")

		var_49_7:setOn(true)
		var_49_7:setTooltip("Reset your perks")
	end

	local var_49_8 = not var_49_1 and "No changes have been made to your perks." or "Apply changes to your perks"

	var_49_4:setOn(not var_49_1)
	var_49_5:setOn(not var_49_1)
	var_49_4:setTooltip(var_49_8)
	var_49_5:setTooltip(var_49_8)
	var_49_6:setText(not var_49_1 and "Cancel" or "Close")

	arg_49_0.saveWeaponMissing = not var_49_1
end

-- ---------------------------------------------------------------------------
-- SU2026 "Modify": troca de perk por sorteio, paga em dust (250 na 1a celula,
-- 1000 na 2a; a 1a exige nivel 3, a 2a exige mastery — o server valida tudo e
-- responde com cancel message quando falta requisito). O 0xC4 volta com o rabo
-- de modificacoes e o redesenho abaixo aplica a troca sobre a arvore do json.

-- aplica os mods sobre uma copia rasa da arvore; devolve (arvore, celulas 1-based)
function WeaponProficiency.applyPerkMods(content, mods)
	if not mods or #mods == 0 then
		return content, nil
	end

	local copy = {}

	for k, v in pairs(content) do
		copy[k] = v
	end

	copy.Levels = {}

	for i, lvl in ipairs(content.Levels) do
		local lvlCopy = {}

		for k, v in pairs(lvl) do
			lvlCopy[k] = v
		end

		lvlCopy.Perks = {}

		for j, perk in ipairs(lvl.Perks) do
			lvlCopy.Perks[j] = perk
		end

		copy.Levels[i] = lvlCopy
	end

	local marked = {}

	for _, mod in ipairs(mods) do
		local level, index = mod[1] + 1, mod[2] + 1
		local srcContent = ProficiencyData:getContentById(mod[3])
		local srcLevel = srcContent and srcContent.Levels and srcContent.Levels[mod[4] + 1]
		local srcPerk = srcLevel and srcLevel.Perks and srcLevel.Perks[mod[5] + 1]

		if srcPerk and copy.Levels[level] and copy.Levels[level].Perks[index] then
			copy.Levels[level].Perks[index] = srcPerk
			marked[level .. ":" .. index] = true
		end
	end

	return copy, marked
end

-- custo do slot da celula: 1a modificacao distinta = 250, 2a = 1000; refazer
-- uma celula ja modificada repaga o custo do slot dela
local function modifySlotCost(mods, levelIdx0, perkIdx0)
	mods = mods or {}

	for ordinal, mod in ipairs(mods) do
		if mod[1] == levelIdx0 and mod[2] == perkIdx0 then
			return ordinal == 1 and 250 or 1000
		end
	end

	return #mods == 0 and 250 or 1000
end

function WeaponProficiency.makePerkContextMenu(weaponItemId, levelIdx0, perkIdx0, isModified)
	return function(widget, mousePos, mouseButton)
		if mouseButton ~= MouseRightButton then
			return false
		end

		local cache = WeaponProficiency.cacheList[weaponItemId]
		local cost = modifySlotCost(cache and cache.mods, levelIdx0, perkIdx0)
		local menu = g_ui.createWidget("PopupMenu")

		menu:setGameMenu(true)
		menu:addOption(string.format("Modify perk (%d dust)", cost), function()
			g_game.sendWeaponProficiencyModify(weaponItemId, levelIdx0, perkIdx0, false)
		end)

		if isModified then
			menu:addOption("Restore original perk", function()
				g_game.sendWeaponProficiencyModify(weaponItemId, levelIdx0, perkIdx0, true)
			end)
		end

		menu:display(mousePos)

		return true
	end
end

-- o 0xC4 pos-modify redesenha a grade se a janela mostra exatamente esta arma.
-- GUARDA DE LOOP: o proprio rebuild pede o 0xC4 (action 0) de novo — sem comparar
-- a assinatura das modificacoes o redesenho se retro-alimentava e o client caia
-- (erro/estouro dentro de callback C++).
local function modsSignature(mods)
	if not mods or #mods == 0 then
		return ""
	end

	local parts = {}

	for _, mod in ipairs(mods) do
		parts[#parts + 1] = table.concat(mod, ":")
	end

	return table.concat(parts, "|")
end

-- ---------------------------------------------------------------------------
-- linha "Modify" oficial (QML weapon_proficiency_modify / shapingLayout do
-- client da CipSoft): botao largo + pill de custo em dust (vermelha sem saldo).
-- O alvo e a celula clicada por ultimo; Restore fica no botao direito da celula.
function WeaponProficiency.setSelectedCell(arg_60_0, itemId, level0, index0)
	arg_60_0.selectedCell = { itemId = itemId, level = level0, index = index0 }

	arg_60_0:updateModifyRow()
end

function WeaponProficiency.updateModifyRow(arg_61_0)
	local row = arg_61_0.modifyRow

	if not row then
		return
	end

	local button = row:getChildById("modifyPerkButton")
	local hammer = button and button:getChildById("hammerIcon")
	local pill = row:getChildById("modifyCostPill")
	local label = pill and pill:getChildById("modifyCostLabel")
	local cell = arg_61_0.selectedCell

	-- arma em exibicao (o custo aparece mesmo sem perk selecionado, como no oficial)
	local itemWidget = arg_61_0.displayItemPanel and arg_61_0.displayItemPanel:getChildById("item")
	local displayItem = itemWidget and itemWidget:getItem()
	local weaponId = displayItem and displayItem:getId() or (cell and cell.itemId)

	local cache = weaponId and arg_61_0.cacheList[weaponId]
	local mods = cache and cache.mods or {}
	local isModified = false

	if cell then
		for _, mod in ipairs(mods) do
			if mod[1] == cell.level and mod[2] == cell.index then
				isModified = true
				break
			end
		end
	end

	-- custo do proximo slot (ou do slot da celula, se ja modificada)
	local cost = #mods == 0 and 250 or 1000

	if cell and isModified then
		for ordinal, mod in ipairs(mods) do
			if mod[1] == cell.level and mod[2] == cell.index then
				cost = ordinal == 1 and 250 or 1000
			end
		end
	end

	local player = g_game.getLocalPlayer()
	local dust = player and player:getResourceValue(ResourceForgeDust) or 0

	if not cell then
		-- mensagem oficial do botao desabilitado (fonte do client e latin-1:
		-- bullet UTF-8 vira mojibake, entao o marcador e um traco)
		button:setOn(false)
		button:setTooltip("Action not possible:\n- You need to select a perk.")
	else
		button:setOn(true)
		-- string oficial ("Modify or shape the selected perk.")
		button:setTooltip("Modify or shape the selected perk.")
	end

	if hammer then
		hammer:setImageSource(cell and "/images/game/proficiency/icon_manipulation" or "/images/game/proficiency/icon_manipulation_disabled")
	end

	if label then
		label:setText(comma_value and comma_value(cost) or tostring(cost))
		label:setColor(dust >= cost and "#c0c0c0" or "#d33c3c")
	end

	if pill then
		pill:setTooltip(string.format("Dust cost to modify. You have %d dust.", dust))
	end
end

function WeaponProficiency.onModifyPerkClick(arg_62_0, arg_62_1)
	local cell = arg_62_0.selectedCell

	if not cell then
		return
	end

	g_game.sendWeaponProficiencyModify(cell.itemId, cell.level, cell.index, false)
end

function WeaponProficiency.onRestorePerkClick(arg_63_0, arg_63_1)
	local cell = arg_63_0.selectedCell

	if not cell then
		return
	end

	g_game.sendWeaponProficiencyModify(cell.itemId, cell.level, cell.index, true)
end

function WeaponProficiency.refreshPerkGridIfCurrent(arg_53_0, itemId)
	if not arg_53_0.window or not arg_53_0.window:isVisible() then
		return
	end

	local itemWidget = arg_53_0.displayItemPanel and arg_53_0.displayItemPanel:getChildById("item")
	local displayItem = itemWidget and itemWidget:getItem()

	if not displayItem or displayItem:getId() ~= itemId or not arg_53_0.currentListEntry then
		return
	end

	arg_53_0.lastModsSignature = arg_53_0.lastModsSignature or {}

	local cache = arg_53_0.cacheList[itemId]
	local signature = modsSignature(cache and cache.mods)

	if arg_53_0.lastModsSignature[itemId] == signature then
		return
	end

	arg_53_0.lastModsSignature[itemId] = signature
	arg_53_0:onItemListFocusChange(arg_53_0.currentListEntry)
	arg_53_0:updateModifyRow()
end
