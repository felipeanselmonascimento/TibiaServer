HuntFinder = {
	teamSize = "Solo",
	sortType = 1,
	vocation = "Knight",
	level = 1
}

function HuntFinder.init()
	HuntFinder.widget = g_ui.displayUI("styles/huntfinder")

	HuntFinder.widget:hide()

	HuntFinder.searchInputBox = HuntFinder.widget:recursiveGetChildById("searchInputBox")
	HuntFinder.teamSizeBox = HuntFinder.widget:recursiveGetChildById("teamSizeBox")
	HuntFinder.filterBox = HuntFinder.widget:recursiveGetChildById("filterBox")
	HuntFinder.listPanel = HuntFinder.widget:recursiveGetChildById("listPanel")
	HuntFinder.huntInfoPanel = HuntFinder.widget:recursiveGetChildById("huntInfoPanel")
	HuntFinder.backButton = HuntFinder.widget:recursiveGetChildById("backButton")
	HuntFinder.vocationFilter = HuntFinder.widget:recursiveGetChildById("vocationBox")
	HuntFinder.searchText = HuntFinder.widget:recursiveGetChildById("searchText")
	HuntFinder.searchIcon = HuntFinder.widget:recursiveGetChildById("searchIcon")

	if HuntFinder.searchText then
		function HuntFinder.searchText.onTextChange(arg_2_0, arg_2_1)
			HuntFinder.searchQuery = arg_2_1:len() > 0 and arg_2_1:lower() or nil

			if HuntFinder.searchIcon then
				HuntFinder.searchIcon:setEnabled(arg_2_1:len() > 0)
			end

			HuntFinder:showListPanel()
			ListPanel:displayHunts()
		end
	end

	HuntConfig:loadJson()
	-- os stats dos monstros chegam do server em chunks de extended opcode
	ProtocolGame.registerExtendedOpcode(MonsterInfoReceiver.OPCODE, MonsterInfoReceiver.onOpcode)
	connect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = offline,
		onMonsterInfo = onMonsterInfo
	})
end

function HuntFinder.terminate()
	ProtocolGame.unregisterExtendedOpcode(MonsterInfoReceiver.OPCODE)
	disconnect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = offline,
		onMonsterInfo = onMonsterInfo
	})
	ListPanel:clear()
	MapFinder:clear()
	HuntInfo:clear()

	if HuntFinder.widget then
		HuntFinder.widget:destroy()

		HuntFinder.widget = nil
	end

	HuntFinder.searchInputBox = nil
	HuntFinder.teamSizeBox = nil
	HuntFinder.filterBox = nil
	HuntFinder.listPanel = nil
	HuntFinder.huntInfoPanel = nil
	HuntFinder.vocationFilter = nil
end

function HuntFinder.setVocation(arg_4_0, arg_4_1)
	HuntFinder.vocation = arg_4_1

	HuntFinder:showListPanel()
	ListPanel:displayHunts()
end

function HuntFinder.setTeamSize(arg_5_0, arg_5_1)
	-- "All" e do huntfinder v2 deles: nao filtra por tamanho de time
	if arg_5_1 ~= "All" and arg_5_1 ~= "Solo" and arg_5_1 ~= "Duo" and arg_5_1 ~= "Party x4" then
		arg_5_1 = "Solo"
	end

	HuntFinder.teamSize = arg_5_1

	if HuntFinder.teamSizeBox then
		HuntFinder.teamSizeBox:setCurrentOption(arg_5_1)
	end

	HuntFinder:showListPanel()
	ListPanel:displayHunts()
end

function HuntFinder.setSortType(arg_6_0, arg_6_1)
	HuntFinder.sortType = arg_6_1

	HuntFinder:showListPanel()
	ListPanel:displayHunts()
end

function HuntFinder.onLevelEdit(arg_7_0, arg_7_1)
	local var_7_0 = tonumber(arg_7_1)

	if not var_7_0 then
		return
	end

	HuntFinder.level = var_7_0

	HuntFinder:showListPanel()
	ListPanel:displayHunts()
end

function HuntFinder.showListPanel(arg_8_0)
	if not HuntFinder.widget then
		return
	end

	if HuntFinder.listPanel:isVisible() then
		return
	end

	HuntFinder.listPanel:setVisible(true)
	HuntFinder.huntInfoPanel:setVisible(false)
	HuntFinder.backButton:setVisible(false)
	HuntFinder.widget:setWidth(747)
end

function HuntFinder.showHuntInfo(arg_9_0, arg_9_1)
	if not HuntFinder.widget then
		return
	end

	if HuntFinder.huntInfoPanel:isVisible() then
		return
	end

	HuntFinder.listPanel:setVisible(false)
	HuntFinder.huntInfoPanel:setVisible(true)
	HuntFinder.backButton:setVisible(true)
	HuntFinder.widget:setWidth(920)
	HuntInfo:displayHunt(arg_9_1)
end

function onGameStart()
	ListPanel.init()
	HuntInfo.init()
	MapFinder.init()
	MonsterInfoReceiver:request()
end

function offline()
	MonsterInfoReceiver:reset()
	hide()
end

function show()
	HuntFinder.widget:show(true)
	HuntFinder.widget:raise()
	HuntFinder.widget:focus()
	HuntFinder:showListPanel()
	ListPanel:displayHunts()
	g_ui.setInputLockWidget(HuntFinder.widget)
	HuntFinder.searchText:setText("")

	HuntFinder.searchQuery = nil

	if HuntFinder.searchIcon then
		HuntFinder.searchIcon:setEnabled(false)
	end

	local var_12_0 = g_game.getLocalPlayer()

	if not var_12_0 then
		return
	end

	HuntFinder.searchInputBox:setValue(HuntConfig:getPlayerFloorLevel(var_12_0:getLevel()))
	HuntFinder.vocationFilter:setCurrentOption(translateVocationName(var_12_0:getVocation()))
end

function hide()
	HuntFinder.widget:hide()
	g_ui.setInputLockWidget(nil)
end

function onMonsterInfo(arg_14_0)
	HuntInfo:setMonsters(arg_14_0)

	-- se o pacote chegar com o painel de detalhe ja aberto, reaplica a selecao para
	-- preencher os stats (senao fica "?" ate o jogador clicar noutro monstro)
	if HuntInfo.widget and HuntFinder.huntInfoPanel and HuntFinder.huntInfoPanel:isVisible() and HuntInfo.radioSelected then
		local var_14_0 = HuntInfo.radioSelected:getSelectedWidget()

		if var_14_0 then
			onSelectionChange(nil, var_14_0)
		end
	end
end
