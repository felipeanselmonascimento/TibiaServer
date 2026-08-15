local var_0_0 = {
	"Items",
	"Bestiary",
	"Charm",
	"Map",
	"Houses",
	"Character",
	"Bosstiary",
	"Boss Slots",
	"Magical Archive"
}
local var_0_1 = {
	Items = {
		aimTargetBox = false,
		assignSpellButton = false,
		selected = true,
		enabled = true,
		text = "Items",
		icon = "iteminfo",
		minorCharmStatus = false,
		charmStatus = false,
		coinsStatus = false
	},
	Bestiary = {
		aimTargetBox = false,
		assignSpellButton = false,
		charmStatus = true,
		enabled = true,
		text = "Bestiary",
		minorCharmStatus = true,
		icon = "monsterinfo",
		coinsStatus = true
	},
	Charm = {
		aimTargetBox = false,
		assignSpellButton = false,
		charmStatus = true,
		enabled = true,
		text = "Charm",
		minorCharmStatus = true,
		icon = "monsterbonusinfo",
		coinsStatus = true
	},
	Map = {
		aimTargetBox = false,
		assignSpellButton = false,
		charmStatus = false,
		enabled = true,
		text = "Map",
		minorCharmStatus = false,
		icon = "map",
		coinsStatus = true
	},
	Houses = {
		aimTargetBox = false,
		assignSpellButton = false,
		charmStatus = false,
		enabled = true,
		text = "Houses",
		minorCharmStatus = false,
		icon = "houses",
		coinsStatus = true
	},
	Character = {
		aimTargetBox = false,
		assignSpellButton = false,
		charmStatus = true,
		enabled = true,
		text = "Character",
		minorCharmStatus = true,
		icon = "characterinfo",
		coinsStatus = true
	},
	Bosstiary = {
		aimTargetBox = false,
		assignSpellButton = false,
		charmStatus = false,
		enabled = true,
		text = "Bosstiary",
		minorCharmStatus = false,
		icon = "bosstiary",
		coinsStatus = false
	},
	["Boss Slots"] = {
		aimTargetBox = false,
		assignSpellButton = false,
		charmStatus = false,
		enabled = true,
		text = "Boss Slots",
		minorCharmStatus = false,
		icon = "bossslots",
		coinsStatus = true
	},
	["Magical Archive"] = {
		aimTargetBox = false,
		assignSpellButton = true,
		charmStatus = false,
		enabled = true,
		text = "Magical Archive",
		minorCharmStatus = false,
		icon = "magicalarchive",
		coinsStatus = false
	}
}

children_visible = true
display_children_visible = true
markShowallMark = true
areaorsub_children_visible = true
buttonspack = {}
Cyclopedia = {}
cyclopediaWindow = nil
cyclopediaOptionsPanel = nil
BestiaryGroups = nil
VisibleCyclopediaPanel = nil
backWidget = nil
backMonster = nil
MinimapViewCheckBox = nil

local var_0_2
local var_0_3
local var_0_4 = 0
local var_0_5 = KeyBind:getKeyBind("Dialogs", "Open Cyclopedia - Bestiary")
local var_0_6 = KeyBind:getKeyBind("Windows", "Show/hide bestiary tracker")

function init()
	cyclopediaWindow = g_ui.displayUI("cyclopedia.otui")

	g_ui.importStyle("styles/items")
	g_ui.importStyle("styles/bestiary")
	g_ui.importStyle("styles/charm")
	g_ui.importStyle("styles/map")
	g_ui.importStyle("styles/house")
	g_ui.importStyle("styles/character")
	g_ui.importStyle("styles/bosstiary")
	g_ui.importStyle("styles/bossslot")
	g_ui.importStyle("styles/magicalarchive")
	var_0_5:active(consolePanel)
	var_0_6:active(consolePanel)

	cyclopediaOptionsPanel = cyclopediaWindow.optionsTabBar
	backWidget = nil
	backMonster = nil
	var_0_3 = g_ui.createWidget("BestiaryTracker", m_interface.getRightPanel())

	var_0_3:setup()
	var_0_3:setContentMaximumHeight(100)
	var_0_3:setContentMinimumHeight(47)
	var_0_3:hide()
	cyclopediaWindow:hide()
	connect(g_game, {
		onResourceBalance = Charm.onResourceBalance,
		onInspection = CyclopediaItems.onInspection,
		onCyclopediaItemRedirect = CyclopediaItems.onCyclopediaItemRedirect,
		onMonsterTrackerData = Bestiary.bestiaryTracker,
		onCharmData = Charm.onCharmData,
		updateBestiaryMonsterData = Bestiary.updateBestiaryMonsterData,
		updateBestiaryGroup = Bestiary.updateBestiaryGroup,
		updateBestiaryOverview = Bestiary.updateBestiaryOverview,
		onBosstiaryBaseData = Bosstiary.onBosstiaryBaseData,
		onBosstiaryWindowData = Bosstiary.onBosstiaryWindowData,
		onBosstiarySlotsData = BosstiarySlot.onBosstiarySlotsData,
		onCyclopediaInspect = Character.onCyclopediaInspect,
		onCyclopediaBaseInformation = Character.onCyclopediaBaseInformation,
		onCyclopediaRecentDeath = Character.showRecentDeaths,
		onCyclopediaPvpDeath = Character.showPvPDeaths,
		onRecvHousesData = House.onRecvHousesData,
		onRecvHouseMessage = House.onRecvHouseMessage,
		onCyclopediaItemSummary = Character.onCyclopediaItemSummary,
		onCyclopediaAppearances = Character.onCyclopediaAppearances,
		onCyclopediaOffence = Character.onCyclopediaOffence,
		onCyclopediaDefence = Character.onCyclopediaDefence,
		onCyclopediaMisc = Character.onCyclopediaMisc,
		onCyclopediaAchievements = Character.onCyclopediaAchievements,
		onCyclopediaTitles = Titles.parseData,
		onGameStart = Cyclopedia.startGame,
		onGameEnd = Cyclopedia.endGame
	})
	connect(LocalPlayer, {
		onPositionChange = MapCyclopedia.updatePlayerPosition
	})

	for iter_1_0, iter_1_1 in ipairs(var_0_0) do
		local var_1_0 = var_0_1[iter_1_1]
		local var_1_1 = g_ui.createWidget("CyclopediaOptions", cyclopediaOptionsPanel)

		var_1_1:setId(iter_1_0)

		local var_1_2 = {
			width = var_1_1.icon:getImageWidth(),
			height = var_1_1.icon:getImageHeight()
		}
		local var_1_3 = {
			width = var_1_1.image:getImageWidth(),
			height = var_1_1.image:getImageHeight()
		}

		var_1_1:setEnabled(var_1_0.enabled)
		var_1_1.icon:setSize(var_1_2)
		var_1_1.image:setSize(var_1_3)
		var_1_1.icon:setImageSource("images/icons/icon-cyclopedia-" .. var_1_0.icon)
		var_1_1.image:setImageSource("images/icons/icon-cyclopedia-" .. var_1_0.icon)
		var_1_1.category:setText(var_1_0.text)

		if var_1_0.selected then
			onOptionChange(var_1_1)
		end
	end

	-- opcode 113 (doacao de mapa) registrado uma vez -- registerExtendedOpcode
	-- estoura se chamado duas vezes, entao NAO fica no startGame.
	MapDonate.register()
end

function terminate()
	MapDonate.unregister()

	cyclopediaWindow:hide()

	var_0_2 = nil
	searchFilterCharmText = ""

	for iter_2_0, iter_2_1 in pairs(cyclopediaOptionsPanel:getChildren()) do
		iter_2_1:destroy()

		iter_2_1 = nil
	end

	g_keyboard.unbindKeyPress("Tab", toggleNextWindow, cyclopediaWindow)
	g_keyboard.unbindKeyPress("Shift+Tab", togglePreviousWindow, cyclopediaWindow)
	var_0_5:deactive(consolePanel)
	var_0_6:deactive(consolePanel)

	npcValueCheckBox = nil
	marketValueCheckBox = nil
	backWidget = nil
	backMonster = nil
	MonsterList = {}
	listMonsters = {}
	listMonsterShow = {}
	marketItems = {}
	MinimapViewCheckBox = nil
	cyclopediaOptionsPanel = nil

	if VisibleCyclopediaPanel then
		for iter_2_2, iter_2_3 in pairs(VisibleCyclopediaPanel:getChildren()) do
			iter_2_3:destroy()

			iter_2_3 = nil
		end
	end

	VisibleCyclopediaPanel = nil
	BestiaryGroups = nil

	local var_2_0 = var_0_3:getChildById("contentsPanel")

	if var_2_0 then
		var_2_0:destroyChildren()
	end

	if var_0_3 then
		var_0_3:destroy()
	end

	var_0_3 = nil

	disconnect(g_game, {
		onResourceBalance = Charm.onResourceBalance,
		onInspection = onInspection,
		onCharmData = Charm.onCharmData,
		onMonsterTrackerData = Bestiary.bestiaryTracker,
		updateBestiaryGroup = Bestiary.updateBestiaryGroup,
		updateBestiaryOverview = Bestiary.updateBestiaryOverview,
		onBosstiaryBaseData = Bosstiary.onBosstiaryBaseData,
		onBosstiaryWindowData = Bosstiary.onBosstiaryWindowData,
		onBosstiarySlotsData = BosstiarySlot.onBosstiarySlotsData,
		onCyclopediaInspect = Character.onCyclopediaInspect,
		onCyclopediaBaseInformation = Character.onCyclopediaBaseInformation,
		onCyclopediaRecentDeath = Character.showRecentDeaths,
		onCyclopediaPvpDeath = Character.showPvPDeaths,
		onRecvHousesData = House.onRecvHousesData,
		onRecvHouseMessage = House.onRecvHouseMessage,
		onCyclopediaItemSummary = Character.onCyclopediaItemSummary,
		onCyclopediaAppearances = Character.onCyclopediaAppearances,
		onCyclopediaOffence = Character.onCyclopediaOffence,
		onCyclopediaDefence = Character.onCyclopediaDefence,
		onCyclopediaMisc = Character.onCyclopediaMisc,
		onCyclopediaAchievements = Character.onCyclopediaAchievements,
		onCyclopediaTitles = Titles.parseData,
		onGameStart = Cyclopedia.startGame,
		onGameEnd = Cyclopedia.endGame
	})
	disconnect(LocalPlayer, {
		onPositionChange = MapCyclopedia.updatePlayerPosition
	})
end

function Cyclopedia.run()
	cyclopediaWindow:setOn(true)
	cyclopediaWindow:open()
end

function Cyclopedia.open(arg_4_0)
	if cyclopediaWindow:isHidden() then
		cyclopediaWindow:show(true)
		cyclopediaWindow:raise()
		cyclopediaWindow:focus()
	end

	g_client.setInputLockWidget(cyclopediaWindow)

	searchFilterCharmText = ""

	if VisibleCyclopediaPanel then
		for iter_4_0, iter_4_1 in pairs(VisibleCyclopediaPanel:getChildren()) do
			iter_4_1:destroy()

			iter_4_1 = nil
		end
	end

	for iter_4_2, iter_4_3 in pairs(cyclopediaOptionsPanel:getChildren()) do
		if iter_4_3.category:getText() == "Items" then
			onOptionChange(iter_4_3)

			break
		end
	end

	g_keyboard.bindKeyPress("Tab", toggleNextWindow, cyclopediaWindow)
	g_keyboard.bindKeyPress("Shift+Tab", togglePreviousWindow, cyclopediaWindow)
end

function toggle()
	if cyclopediaWindow:isVisible() then
		local var_5_0 = VisibleCyclopediaPanel:recursiveGetChildById("minimap")

		if var_5_0 then
			var_5_0:onHide()
		end

		Cyclopedia.endGame()
		g_keyboard.unbindKeyPress("Tab", toggleNextWindow, cyclopediaWindow)
		g_keyboard.unbindKeyPress("Shift+Tab", togglePreviousWindow, cyclopediaWindow)
	else
		Cyclopedia:open()
	end
end

function toggleRedirect(arg_6_0, arg_6_1)
	if arg_6_0 == "Bestiary" then
		Cyclopedia:open()

		for iter_6_0, iter_6_1 in pairs(cyclopediaOptionsPanel:getChildren()) do
			if iter_6_1.category:getText() == arg_6_0 then
				onOptionChange(iter_6_1)

				break
			end
		end

		g_game.bestiaryMonsterData(arg_6_1)
	elseif arg_6_0 == "Bosstiary" then
		local var_6_0 = g_things.getMonsterList()[arg_6_1]

		if var_6_0 then
			Bosstiary.onSideButtonRedirect(var_6_0[1])
		end
	elseif arg_6_0 == "Character" then
		Cyclopedia:open()

		for iter_6_2, iter_6_3 in pairs(cyclopediaOptionsPanel:getChildren()) do
			if iter_6_3.category:getText() == arg_6_0 then
				onOptionChange(iter_6_3)

				break
			end
		end
	elseif arg_6_0 == "Charm" then
		Cyclopedia:open()

		for iter_6_4, iter_6_5 in pairs(cyclopediaOptionsPanel:getChildren()) do
			if iter_6_5.category:getText() == arg_6_0 then
				onOptionChange(iter_6_5)

				break
			end
		end
	elseif arg_6_0 == "Items" then
		Cyclopedia:open()

		for iter_6_6, iter_6_7 in pairs(cyclopediaOptionsPanel:getChildren()) do
			if iter_6_7.category:getText() == arg_6_0 then
				onOptionChange(iter_6_7)

				break
			end
		end
	elseif arg_6_0 == "Map" then
		Cyclopedia:open()
		onOptionChange(cyclopediaOptionsPanel:recursiveGetChildById("4"))
	end
end

function toggleTracker()
	if var_0_3:isVisible() then
		var_0_3:hide()
	else
		var_0_3:show()
	end
end

function onOptionChange(arg_8_0)
	RegisterBackButton(onOptionChange, arg_8_0)

	local var_8_0 = var_0_1[arg_8_0.category:getText()]

	cyclopediaWindow.refreshButton:setVisible(false)

	if not var_0_2 or var_0_2 ~= arg_8_0:getId() then
		arg_8_0:setWidth(200)
		arg_8_0.category:setVisible(true)
		arg_8_0:setImageSource("/images/ui/2pixel-up-frame-borderimage-upside-down")
		arg_8_0:setImageClip("1 1 98 98")
		arg_8_0.icon:setVisible(false)
		arg_8_0.image:setVisible(true)
		cyclopediaWindow.coinsStatus:setVisible(var_8_0.coinsStatus)
		cyclopediaWindow.charmStatus:setVisible(var_8_0.charmStatus)
		cyclopediaWindow.minorCharmStatus:setVisible(var_8_0.minorCharmStatus)
		cyclopediaWindow.assignSpellButton:setVisible(var_8_0.assignSpellButton)
		cyclopediaWindow.aimTargetBox:setVisible(var_8_0.aimTargetBox)

		if arg_8_0.category:getText() == "Houses" then
			cyclopediaWindow.coinsStatus.imageGold:setImageSource("/game_cyclopedia/images/ui/bank")
			cyclopediaWindow.coinsStatus.imageGold:setMarginTop(3)
		else
			cyclopediaWindow.coinsStatus.imageGold:setImageSource("/game_cyclopedia/images/ui/gold")
			cyclopediaWindow.coinsStatus.imageGold:setMarginTop(5)
		end
	end

	if VisibleCyclopediaPanel then
		if VisibleCyclopediaPanel:getId() == "CharacterDataPanel" and arg_8_0.category:getText() == "Character" then
			return
		end

		cyclopediaWindow.bestiarytrackerButton:setVisible(false)
		VisibleCyclopediaPanel:destroyChildren()
	end

	var_0_2 = arg_8_0:getId()

	for iter_8_0, iter_8_1 in pairs(cyclopediaOptionsPanel:getChildren()) do
		if var_0_2 ~= iter_8_1:getId() then
			iter_8_1:setWidth(34)
			iter_8_1.category:setVisible(false)
			iter_8_1:setImageSource("images/ui/buttons")
			iter_8_1:setImageClip("0 0 43 20")
			iter_8_1.icon:setVisible(true)
			iter_8_1.image:setVisible(false)
		end
	end

	if arg_8_0.category:getText() == "Boss Slots" then
		VisibleCyclopediaPanel = g_ui.createWidget("BossslotGroupPanel", cyclopediaWindow.optionsBossslotPanel)

		VisibleCyclopediaPanel:setId("BossslotGroupPanel")
		BosstiarySlot.requestData()
	elseif arg_8_0.category:getText() == "Bosstiary" then
		VisibleCyclopediaPanel = g_ui.createWidget("BosstiaryGroupPanel", cyclopediaWindow.optionsPanel)

		VisibleCyclopediaPanel:setId("BosstiaryGroupPanel")
		Bosstiary.reset()
		Bosstiary.requestData()
	elseif arg_8_0.category:getText() == "Character" then
		VisibleCyclopediaPanel = g_ui.createWidget("CharacterDataPanel", cyclopediaWindow.optionsCharacterPanel)

		VisibleCyclopediaPanel:setId("CharacterDataPanel")
		g_game.requestResource(ResourceBank)
		g_game.requestResource(ResourceInventary)
		g_game.requestResource(ResourceCharmBalance)
		g_game.requestResource(ResourceEchoeBalance)
		g_game.requestResource(ResourceMaxCharmBalance)
		g_game.requestResource(ResourceMaxEchoeBalance)
		g_game.requestCyclopediaData(0)
		g_game.requestCyclopediaData(2)
		g_game.requestCyclopediaData(9)
		scheduleEvent(function()
			Character.initMainWindow()
		end, 200)
	elseif arg_8_0.category:getText() == "Houses" then
		VisibleCyclopediaPanel = g_ui.createWidget("HouseGroupPanel", cyclopediaWindow.optionsBosstiaryPanel)

		VisibleCyclopediaPanel:setId("HouseGroupPanel")
		House.resetWindow()
		g_game.requestResource(ResourceBank)
		modules.game_cyclopedia.House.refresh()
		cyclopediaWindow.refreshButton:setVisible(true)
		g_game.sendHouseAction(0, "")
	elseif arg_8_0.category:getText() == "Map" then
		MapCyclopedia.setup()
		addButtonsToElementsMarks()
	elseif arg_8_0.category:getText() == "Bestiary" then
		VisibleCyclopediaPanel = g_ui.createWidget("BestiaryGroupPanel", cyclopediaWindow.optionsPanel)

		VisibleCyclopediaPanel:setId("bestiaryGroupPanel")
		Bestiary.reset()
		g_game.openCyclopedia()
		Charm:requestData()

		backWidget = arg_8_0

		cyclopediaWindow.bestiarytrackerButton:setVisible(true)
		cyclopediaWindow.optionsPanel:focus()
		VisibleCyclopediaPanel:focus()
	elseif arg_8_0.category:getText() == "Charm" then
		VisibleCyclopediaPanel = g_ui.createWidget("CharmDataPanel", cyclopediaWindow.optionsPanel)

		VisibleCyclopediaPanel:setId("charmDataPanel")
		Charm:requestData()
	elseif arg_8_0.category:getText() == "Items" then
		VisibleCyclopediaPanel = g_ui.createWidget("ItemDataPanel", cyclopediaWindow.optionsPanel)

		cyclopediaWindow.bestiarytrackerButton:setVisible(false)
		VisibleCyclopediaPanel:setId("itemDataPanel")
		CyclopediaItems.showCategories()
		cyclopediaWindow.optionsPanel:focus()
	elseif arg_8_0.category:getText() == "Magical Archive" then
		VisibleCyclopediaPanel = g_ui.createWidget("MagicalArchiveDataPanel", cyclopediaWindow.optionsPanel)

		cyclopediaWindow.bestiarytrackerButton:setVisible(false)
		VisibleCyclopediaPanel:setId("MagicalArchiveDataPanel")
		MagicalArchive.showSpellList()
		cyclopediaWindow.optionsPanel:focus()
	else
		VisibleCyclopediaPanel = nil
	end
end

function Cyclopedia.startGame()
	RealMap.load()
	CyclopediaItems.loadItems()
	CyclopediaItems.loadJson()
	MagicalArchive.loadJson()

	-- doacao de mapa: pede o snapshot de totais/preco (o opcode 113 ja' foi
	-- registrado no init do modulo). Pull no onGameStart (mesmo motivo do
	-- huntfinder: chega quando o client esta pronto e sobrevive a takeover de
	-- sessao fantasma, que nao dispara onLogin).
	MapDonate.request()
end

function Cyclopedia.endGame()
	g_client.setInputLockWidget(nil)
	m_interface.getRootPanel():focus()
	cyclopediaWindow:hide()

	searchFilterCharmText = ""

	if VisibleCyclopediaPanel then
		VisibleCyclopediaPanel:destroy()
	end

	House.closeWindows()

	if MapCyclopedia.askWindow then
		MapCyclopedia.askWindow:destroy()

		MapCyclopedia.askWindow = nil
	end

	VisibleCyclopediaPanel = nil

	Bosstiary.reset()
	Charm:reset()
	CyclopediaItems.terminate()
	MagicalArchive.saveJson()
end

function toggleDisplayChildren()
	local var_12_0 = g_ui.getRootWidget():recursiveGetChildById("display")

	if not var_12_0 then
		return
	end

	local var_12_1 = g_ui.getRootWidget():recursiveGetChildById("miniButtonDisplay")

	for iter_12_0, iter_12_1 in pairs(var_12_0:getChildren()) do
		if iter_12_1:isVisible() then
			display_children_visible = true
		else
			display_children_visible = false
		end
	end

	if display_children_visible then
		for iter_12_2, iter_12_3 in pairs(var_12_0:getChildren()) do
			iter_12_3:setVisible(false)
		end

		var_12_1:setImageClip("99 1 12 12")
		var_12_0:setHeight(19)
	else
		for iter_12_4, iter_12_5 in pairs(var_12_0:getChildren()) do
			iter_12_5:setVisible(true)
		end

		var_12_1:setImageClip("99 29 12 12")
		var_12_0:setHeight(253)
	end
end

function toggleNavigationChildren()
	local var_13_0 = g_ui.getRootWidget():recursiveGetChildById("navigation")

	if not var_13_0 then
		return
	end

	local var_13_1 = g_ui.getRootWidget():recursiveGetChildById("miniButton")

	for iter_13_0, iter_13_1 in pairs(var_13_0:getChildren()) do
		if iter_13_1:isVisible() then
			children_visible = true
		else
			children_visible = false
		end
	end

	if children_visible then
		for iter_13_2, iter_13_3 in pairs(var_13_0:getChildren()) do
			if iter_13_3:getId() ~= "miniButton" then
				iter_13_3:setVisible(false)
			end
		end

		var_13_1:setImageClip("99 1 12 12")
		var_13_0:setHeight(19)
	else
		for iter_13_4, iter_13_5 in pairs(var_13_0:getChildren()) do
			iter_13_5:setVisible(true)
		end

		var_13_1:setImageClip("99 29 12 12")
		var_13_0:setHeight(97)
	end
end

function toggleAreaOrSubChildren()
	local var_14_0 = g_ui.getRootWidget():recursiveGetChildById("areaorsub")

	if not var_14_0 then
		return
	end

	local var_14_1 = g_ui.getRootWidget():recursiveGetChildById("miniButtonArea")

	for iter_14_0, iter_14_1 in pairs(var_14_0:getChildren()) do
		if iter_14_1:isVisible() then
			areaorsub_children_visible = true
		else
			areaorsub_children_visible = false
		end
	end

	if areaorsub_children_visible then
		for iter_14_2, iter_14_3 in pairs(var_14_0:getChildren()) do
			iter_14_3:setVisible(false)
		end

		var_14_1:setImageClip("99 1 12 12")
		var_14_0:setHeight(19)
	else
		for iter_14_4, iter_14_5 in pairs(var_14_0:getChildren()) do
			iter_14_5:setVisible(true)
		end

		var_14_1:setImageClip("99 29 12 12")
		var_14_0:setHeight(201)
	end
end

function addButtonsToElementsMarks()
	local var_15_0 = g_ui.getRootWidget():recursiveGetChildById("elementsMarks")

	if not var_15_0 then
		return
	end

	for iter_15_0 = 1, 23 do
		local var_15_1 = g_ui.createWidget("markButton", var_15_0)

		var_15_1:setId("marksButton" .. iter_15_0)
		var_15_1:setIcon("/images/game/minimap/icon/" .. iter_15_0)

		function var_15_1.onClick()
			modules.game_cyclopedia.MapCyclopedia.onChangeButtonMarks(var_15_1, iter_15_0)
		end
	end
end

function toggleDisplayShowAll()
	local var_17_0 = g_ui.getRootWidget():recursiveGetChildById("markShowall")

	if not var_17_0 then
		return
	end

	if markShowallMark then
		for iter_17_0 = 1, 23 do
			local var_17_1 = g_ui.getRootWidget():recursiveGetChildById("marksButton" .. iter_17_0)

			if var_17_1 then
				var_17_1:setImageClip("0 20 43 20")
				MapCyclopedia.onChangeButtonMarks(var_17_1, iter_17_0)
			end
		end

		var_17_0:setChecked(true)

		markShowallMark = false
	else
		for iter_17_1 = 1, 23 do
			local var_17_2 = g_ui.getRootWidget():recursiveGetChildById("marksButton" .. iter_17_1)

			if var_17_2 then
				var_17_2:setImageClip("0 0 43 20")
				MapCyclopedia.onChangeButtonMarks(var_17_2, iter_17_1)
			end
		end

		var_17_0:setChecked(false)

		markShowallMark = true
	end
end

function toggleNextWindow()
	local var_18_0 = g_clock.millis()

	if var_18_0 - var_0_4 < 200 then
		return
	end

	var_0_4 = var_18_0

	local var_18_1 = {
		"Items",
		"Bestiary",
		"Charm",
		"Map",
		"Houses",
		"Character",
		"Bosstiary",
		"Boss Slots",
		"Magical Archive"
	}
	local var_18_2 = tonumber(var_0_2) == #var_18_1 and 1 or var_0_2 + 1

	if var_18_2 == 4 then
		var_18_2 = 5
	end

	onOptionChange(cyclopediaOptionsPanel:recursiveGetChildById(var_18_2))
end

function togglePreviousWindow()
	local var_19_0 = g_clock.millis()

	if var_19_0 - var_0_4 < 200 then
		return
	end

	var_0_4 = var_19_0

	local var_19_1 = {
		"Items",
		"Bestiary",
		"Charm",
		"Map",
		"Houses",
		"Character",
		"Bosstiary",
		"Boss Slots",
		"Magical Archive"
	}
	local var_19_2 = tonumber(var_0_2) == 1 and #var_19_1 or var_0_2 - 1

	if var_19_2 == 4 then
		var_19_2 = 3
	end

	onOptionChange(cyclopediaOptionsPanel:recursiveGetChildById(var_19_2))
end

function onRedirectToStore()
	g_client.setInputLockWidget(nil)
	cyclopediaWindow:hide()
	g_game.openStore()
end
