Trackers = {}
Trackers.__index = Trackers
bossTrackerWindow = nil
bestiaryTrackerWindow = nil
imbuementTrackerWindow = nil
battlepassTrackerWindow = nil

local var_0_0

function init()
	connect(g_game, {
		onMonsterTrackerData = Trackers.onMonsterTrackerData,
		onImbuementTracker = ImbuementTracker.onReceiveData,
		onGameStart = online,
		onGameEnd = offline
	})

	bossTrackerWindow = g_ui.loadUI("styles/boss_tracker", m_interface.getRightPanel())

	bossTrackerWindow:getChildById("miniwindowScrollBar"):mergeStyle({
		["$!on"] = {}
	})
	bossTrackerWindow:getRedirectButton():setTooltip("Open the entry of a boss in the Bossitary to add it to this list")
	bossTrackerWindow:getExtraButton():setTooltip("Show sort options")
	bossTrackerWindow:setup()
	bossTrackerWindow:close()

	bestiaryTrackerWindow = g_ui.loadUI("styles/bestiary_tracker", m_interface.getRightPanel())

	bestiaryTrackerWindow:getChildById("miniwindowScrollBar"):mergeStyle({
		["$!on"] = {}
	})
	bestiaryTrackerWindow:getRedirectButton():setTooltip("Open the entry of a boss in the Bestiary to add it to this list")
	bestiaryTrackerWindow:getExtraButton():setTooltip("Show sort options")
	bestiaryTrackerWindow:setup()
	bestiaryTrackerWindow:close()

	imbuementTrackerWindow = g_ui.loadUI("styles/imbui_tracker", m_interface.getRightPanel())

	imbuementTrackerWindow:getChildById("miniwindowScrollBar"):mergeStyle({
		["$!on"] = {}
	})
	imbuementTrackerWindow:getExtraButton():setTooltip("Click here to configure the Imbuement Tracker.")
	imbuementTrackerWindow:setup()
	imbuementTrackerWindow:close()

	battlepassTrackerWindow = g_ui.loadUI("styles/battlepass_tracker", m_interface.getRightPanel())

	local var_1_0 = battlepassTrackerWindow:getChildById("miniwindowScrollBar")

	if var_1_0 then
		var_1_0:mergeStyle({
			["$!on"] = {}
		})
	end

	local var_1_1 = battlepassTrackerWindow:getExtraButton()

	if var_1_1 then
		var_1_1:setTooltip("Show sort and filter options")
	end

	battlepassTrackerWindow:setup()
	battlepassTrackerWindow:close()
	BattlePassTracker.init()
end

function terminate()
	disconnect(g_game, {
		onMonsterTrackerData = Trackers.onMonsterTrackerData,
		onImbuementTracker = ImbuementTracker.onReceiveData,
		onGameStart = online,
		onGameEnd = offline
	})
end

function online()
	ImbuementTracker.online()
end

function offline()
	ImbuementTracker.offline()
	BossTracker.resetWindow()
	BattlePassTracker.resetWindow()

	if var_0_0 then
		removeEvent(var_0_0)

		var_0_0 = nil
	end
end

function Trackers.onMonsterTrackerData(arg_5_0, arg_5_1)
	if arg_5_0 == 0 then
		BestiaryTrackerList = arg_5_1

		BestiaryTracker.showTrackerData()
	else
		BossTrackerList = arg_5_1

		BossTracker.showTrackerData()
	end
end

function toggleBossTracker()
	if bossTrackerWindow:isVisible() then
		bossTrackerWindow:close()
	else
		bossTrackerWindow:open()

		if m_interface.addToPanels(bossTrackerWindow) then
			bossTrackerWindow:getParent():moveChildToIndex(bossTrackerWindow, #bossTrackerWindow:getParent():getChildren())
			BossTracker.initSortFields()
			BossTracker.showTrackerData()
		end
	end
end

function toggleBestiaryTracker()
	if bestiaryTrackerWindow:isVisible() then
		bestiaryTrackerWindow:close()
		modules.game_sidebuttons.setButtonVisible("bestiaryTrackerWidget", false)
	else
		bestiaryTrackerWindow:open()

		if m_interface.addToPanels(bestiaryTrackerWindow) then
			bestiaryTrackerWindow:getParent():moveChildToIndex(bestiaryTrackerWindow, #bestiaryTrackerWindow:getParent():getChildren())
			BestiaryTracker.initSortFields()
			BestiaryTracker.showTrackerData()
			modules.game_sidebuttons.setButtonVisible("bestiaryTrackerWidget", true)
		end
	end
end

function toggleImbuementTracker()
	if imbuementTrackerWindow:isVisible() then
		imbuementTrackerWindow:close()
		modules.game_sidebuttons.setButtonVisible("imbuementTrackerWidget", false)
		g_game.requestImbuementTracker(false)
	else
		imbuementTrackerWindow:open()

		if m_interface.addToPanels(imbuementTrackerWindow) then
			imbuementTrackerWindow:getParent():moveChildToIndex(imbuementTrackerWindow, #imbuementTrackerWindow:getParent():getChildren())
			ImbuementTracker.initSortFields()
			g_game.requestImbuementTracker(true)

			var_0_0 = scheduleEvent(showTracker, 50)
		end
	end
end

function toggleBattlePassTracker()
	if not battlepassTrackerWindow then
		return
	end

	if isBattlePassRunning and not isBattlePassRunning() then
		if battlepassTrackerWindow:isVisible() then
			battlepassTrackerWindow:close()
		end

		return
	end

	if battlepassTrackerWindow:isVisible() then
		battlepassTrackerWindow:close()
	else
		battlepassTrackerWindow:open()

		if m_interface.addToPanels(battlepassTrackerWindow) then
			battlepassTrackerWindow:getParent():moveChildToIndex(battlepassTrackerWindow, #battlepassTrackerWindow:getParent():getChildren())
		end
	end
end

function showTracker()
	ImbuementTracker.showTrackerData()
	modules.game_sidebuttons.setButtonVisible("imbuementTrackerWidget", true)
end

function moveTracker(arg_11_0, arg_11_1, arg_11_2, arg_11_3)
	local var_11_0 = ({
		bestiaryTracker = bestiaryTrackerWindow,
		bosstiaryTracker = bossTrackerWindow,
		imbuementTracker = imbuementTrackerWindow,
		battlepassTracker = battlepassTrackerWindow
	})[arg_11_0]

	if not var_11_0 then
		return nil
	end

	var_11_0:setParent(arg_11_1)
	var_11_0:open()

	if arg_11_3 then
		var_11_0:setHeight(arg_11_2)
		var_11_0:minimize()
	else
		var_11_0:maximize()
		var_11_0:setHeight(arg_11_2)
	end

	if arg_11_0 == "imbuementTracker" then
		ImbuementTracker.initSortFields()
		g_game.doThing(false)
		g_game.requestImbuementTracker(true)
		g_game.doThing(true)

		if not arg_11_3 then
			var_0_0 = scheduleEvent(showTracker, 50)
		end
	end

	return var_11_0
end

function onPlayerUnload()
	BestiaryTracker.onLogout()
	BossTracker.onLogout()

	if BattlePassTracker and BattlePassTracker.onLogout then
		BattlePassTracker.onLogout()
	end
end

function onPlayerLoad(arg_13_0, arg_13_1, arg_13_2)
	if arg_13_0 then
		BestiaryTracker.onLogin(arg_13_0)
	end

	if arg_13_1 then
		BossTracker.onLogin(arg_13_1)
	end

	if arg_13_2 and BattlePassTracker and BattlePassTracker.onLogin then
		BattlePassTracker.onLogin(arg_13_2)
	end
end

function reopenImbuementPanel()
	if imbuementTrackerWindow:isVisible() then
		g_game.doThing(false)
		g_game.requestImbuementTracker(true)
		g_game.doThing(true)
	end
end
