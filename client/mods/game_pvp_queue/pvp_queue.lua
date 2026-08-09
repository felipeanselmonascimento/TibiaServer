PrestigeBattle = {
	timeUntilNextQueue = 0,
	minLevel = 0,
	ticketPrice = 0,
	punishmentLeft = 0,
	queueServerStatus = 0,
	matchFoundTimer = 30,
	dailyMatchCount = 0,
	currentMatchCount = 0,
	queueMaxWaitingTime = 0,
	queuePlayerCount = 0,
	queueWaitingTime = 0,
	canWatchliveMatch = true,
	liveMatchesMap = {},
	playerHistoryEntries = {}
}

function init()
	PrestigeBattle.window = g_ui.displayUI("pvp_queue")
	PrestigeBattle.castWindow = g_ui.createWidget("CastWindow", g_ui.getRootWidget())
	PrestigeBattle.pvpQueueWindow = g_ui.createWidget("BanMapWindow", g_ui.getRootWidget())
	PrestigeBattle.matchFoundWindow = g_ui.createWidget("MatchFound", g_ui.getRootWidget())
	PrestigeBattle.scorePanel = m_interface.getRootPanel():recursiveGetChildById("prestigeGameInfoHUD")
	PrestigeBattle.castInterface = m_interface.getRootPanel():recursiveGetChildById("castInterfacePanel")
	PrestigeBattle.countdownPanel = m_interface.getRootPanel():recursiveGetChildById("prestigeCountdownPanel")
	PrestigeBattle.minimizedPanel = m_interface.getRootPanel():recursiveGetChildById("searchingQueueMinWindow")
	PrestigeBattle.backButton = PrestigeBattle.window:recursiveGetChildById("backButton")
	PrestigeBattle.prestigeWiki = PrestigeBattle.window:recursiveGetChildById("prestigeWiki")
	PrestigeBattle.rankedPanel = PrestigeBattle.window:recursiveGetChildById("rankedPanel")
	PrestigeBattle.playerHistory = PrestigeBattle.window:recursiveGetChildById("playerHistory")
	PrestigeBattle.highScoresPanel = PrestigeBattle.window:recursiveGetChildById("highScoresPanel")
	PrestigeBattle.minimizeButton = PrestigeBattle.window:recursiveGetChildById("minimizeButton")

	PrestigeBattle:loadMenu("rankedMenu")
	PrestigeBattle.window:hide()
	PrestigeBattle.pvpQueueWindow:hide()
	PrestigeBattle.matchFoundWindow:hide()
	PrestigeBattle.castWindow:hide()
	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onRecvPrestigeArenaBasicData = onRecvBasicData,
		onRecvPrestigeArenaStatus = onRecvStatus,
		onRecvWinnerMap = onRecvWinnerMap,
		onRecvRoundDuration = onRecvRoundDuration,
		onRecvPrestigeArenaLeaderboardData = onRecvPrestigeArenaLeaderboardData,
		onRecvLiveMatches = onRecvLiveMatches,
		onBeginWatchLiveMatch = onBeginWatchLiveMatch,
		onFinishWatchLiveMatch = onFinishWatchBroadcast,
		onRecvMatchHistory = onRecvMatchHistory,
		onRecvPrestigeInspect = onRecvPrestigeInspect,
		onRecvWorldDestination = onRecvWorldDestination
	})
end

function terminate()
	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onRecvPrestigeArenaBasicData = onRecvBasicData,
		onRecvPrestigeArenaStatus = onRecvStatus,
		onRecvWinnerMap = onRecvWinnerMap,
		onRecvRoundDuration = onRecvRoundDuration,
		onRecvPrestigeArenaLeaderboardData = onRecvPrestigeArenaLeaderboardData,
		onRecvLiveMatches = onRecvLiveMatches,
		onBeginWatchLiveMatch = onBeginWatchLiveMatch,
		onFinishWatchLiveMatch = onFinishWatchBroadcast,
		onRecvMatchHistory = onRecvMatchHistory,
		onRecvPrestigeInspect = onRecvPrestigeInspect,
		onRecvWorldDestination = onRecvWorldDestination
	})
end

function online()
	hide()
	g_minimap.clearPrestigeOpponent()

	PrestigeBattle.player = g_game.getLocalPlayer()

	if PrestigeBattle.currentStatus and PrestigeBattle.currentStatus >= 5 and PrestigeBattle.currentStatus ~= 10 then
		local var_3_0 = m_interface.getRootPanel()
		local var_3_1 = m_interface.getCleanBackground()

		if var_3_1:isVisible() then
			g_effects.fadeIn(var_3_0, 1300)
			g_effects.fadeOut(var_3_1, 1300, 0, true)
			scheduleEvent(function()
				modules.client_topmenu.getTopMenu():setVisible(false)
			end, 1000)
		end

		PrestigeBattle.currentStatus = nil
	end
end

function offline()
	hide()
	removeEvent(PrestigeBattle.matchFoundCycleEvent)
	removeEvent(PrestigeBattle.matchFoundProgressEvent)
	removeEvent(PrestigeBattle.queueCycleEvent)
	TypingAnimation:stop("prestigeBattle")

	PrestigeBattle.matchFoundCycleEvent = nil
	PrestigeBattle.matchFoundProgressEvent = nil
	PrestigeBattle.queueCycleEvent = nil
	PrestigeBattle.player = nil
	PrestigeBattle.punishmentLeft = 0
	PrestigeBattle.playerHistoryEntries = {}

	MapPhase:offline()

	if PrestigeBattle.matchFoundWindow:isVisible() then
		PrestigeBattle.matchFoundWindow:hide()
	end

	PrestigeBattle.castInterface:setVisible(false)
	PrestigeBattle.scorePanel:setVisible(false)

	if PrestigeBattle.confirmLeaveQueue then
		PrestigeBattle.confirmLeaveQueue:destroy()

		PrestigeBattle.confirmLeaveQueue = nil
	end

	PrestigeBattle.minimizedPanel:hide()
	PrestigeBattle.countdownPanel:setVisible(false)

	if PrestigeBattle.prestigeInspectWindow then
		PrestigeBattle.prestigeInspectWindow:destroy()

		PrestigeBattle.prestigeInspectWindow = nil
	end

	if PrestigeBattle.closedEvent then
		removeEvent(PrestigeBattle.closedEvent)

		PrestigeBattle.closedEvent = nil
	end

	local var_5_0 = PrestigeBattle.rankedPanel:recursiveGetChildById("searchTimer")
	local var_5_1 = PrestigeBattle.rankedPanel:recursiveGetChildById("searchBattleButton")

	var_5_0:setDuration(0)
	var_5_0:setText("")
	var_5_0:stop()
	var_5_1:setText("Search Battle")
	g_client.setInputLockWidget(nil)
end

function show()
	PrestigeBattle.window:show(true)
	PrestigeBattle.window:raise()
	PrestigeBattle.window:focus()
	self:onResourceBalance()

	if PrestigeBattle.prestigeInspectWindow then
		PrestigeBattle.prestigeInspectWindow:destroy()

		PrestigeBattle.prestigeInspectWindow = nil
	end

	g_client.setInputLockWidget(PrestigeBattle.window)
end

function hide()
	PrestigeBattle.window:hide()

	if PrestigeBattle.castWindow:isVisible() then
		PrestigeBattle.castWindow:hide()
	end

	g_client.setInputLockWidget(nil)
end

function onRecvBasicData(arg_8_0, arg_8_1, arg_8_2, arg_8_3, arg_8_4, arg_8_5, arg_8_6, arg_8_7, arg_8_8)
	PrestigeBattle.playerBasicData = arg_8_0
	PrestigeBattle.queueServerStatus = arg_8_1
	PrestigeBattle.punishmentLeft = arg_8_2
	PrestigeBattle.ticketPrice = arg_8_3
	PrestigeBattle.minLevel = arg_8_5
	PrestigeBattle.timeUntilNextQueue = arg_8_6
	PrestigeBattle.currentMatchCount = arg_8_7
	PrestigeBattle.dailyMatchCount = arg_8_8

	PrestigeBattle.window:show(true)
	PrestigeBattle:onOpenWindow()
	PrestigeBattle.scorePanel:setVisible(false)
	PrestigeBattle.window:recursiveGetChildById("checkBoxEmblem"):setChecked(arg_8_4, true)
end

function onRecvStatus(arg_9_0, arg_9_1, arg_9_2, arg_9_3, arg_9_4, arg_9_5, arg_9_6)
	PrestigeBattle.currentStatus = arg_9_0

	if arg_9_0 == 0 then
		if PrestigeBattle.minimizedPanel:isVisible() and PrestigeBattle.queueCycleEvent then
			removeEvent(PrestigeBattle.queueCycleEvent)

			PrestigeBattle.queueCycleEvent = nil

			PrestigeBattle.minimizedPanel:setVisible(false)

			return
		end

		PrestigeBattle.countdownPanel:setVisible(false)
		PrestigeBattle.scorePanel:setVisible(false)
		PrestigeBattle.castInterface:setVisible(false)

		PrestigeBattle.currentMatchCount = arg_9_5
		PrestigeBattle.dailyMatchCount = arg_9_6

		MapPhase:offline()
		g_minimap.clearPrestigeOpponent()

		PrestigeBattle.punishmentLeft = arg_9_3

		PrestigeBattle:onUpdateMatchCount()
		PrestigeBattle:resetMatchFoundVariables()
		PrestigeBattle:onLeaveQueue()

		if not m_interface.getCleanBackground():isVisible() then
			PrestigeBattle.window:show(true)
		end

		PrestigeBattle:checkPunishmentTime()
	elseif arg_9_0 == 1 then
		if PrestigeBattle.matchFoundWindow:isVisible() then
			PrestigeBattle:resetMatchFoundVariables()
			PrestigeBattle:onLeaveQueue()
			PrestigeBattle.window:show(true)
		end

		if arg_9_4 then
			PrestigeBattle.queueMaxWaitingTime = arg_9_4
		end

		PrestigeBattle:onEnterQueue()
	elseif arg_9_0 == 2 then
		PrestigeBattle:onMatchFound()
	elseif arg_9_0 == 3 then
		PrestigeBattle:resetMatchFoundVariables()
		MapPhase:displayMaps(arg_9_1, arg_9_2)
	elseif arg_9_0 == 7 then
		PrestigeBattle:updateInterfaceHUD(0)
	elseif arg_9_0 == 8 then
		PrestigeBattle.scorePanel:setVisible(false)
		PrestigeBattle:resetMatchFoundVariables()
		PrestigeBattle:onLeaveQueue()
		MapPhase:offline()
	elseif arg_9_0 == 11 then
		MapPhase:offline()
		PrestigeBattle.window:hide()
	end
end

function onRecvRoundDuration(arg_10_0, arg_10_1, arg_10_2, arg_10_3)
	PrestigeBattle.currentStatus = arg_10_0

	if not PrestigeBattle.scorePanel:isVisible() then
		PrestigeBattle.scorePanel:setVisible(true)
		MapPhase:reset()
	end

	PrestigeBattle.countdownPanel:setVisible(false)

	if arg_10_0 == 5 then
		PrestigeBattle.countdownPanel.prestigeCountdown:setImageSource("/images/game/ranked-queue/countdown", false)
		PrestigeBattle.countdownPanel:setVisible(true)

		local var_10_0 = m_interface.getRootPanel()
		local var_10_1 = m_interface.getCleanBackground()

		if var_10_1:isVisible() then
			g_effects.fadeIn(var_10_0, 1000)
			g_effects.fadeOut(var_10_1, 1000, 0, true)
		end
	end

	if arg_10_0 == 6 or arg_10_0 == 7 then
		PrestigeBattle.countdownPanel:setVisible(false)
		PrestigeBattle.countdownPanel.prestigeCountdown:setImageSource("")
	end

	if PrestigeBattle.window:isVisible() then
		hide()
	end

	PrestigeBattle:updateInterfaceHUD(arg_10_1, arg_10_2, arg_10_3)
end

function onRecvWinnerMap(arg_11_0)
	MapPhase:displayWinnerMap(arg_11_0)
end

function onRecvLiveMatches(arg_12_0, arg_12_1)
	if PrestigeBattle.scorePanel:isVisible() then
		PrestigeBattle.scorePanel:setVisible(false)
	end

	if PrestigeBattle.castInterface:isVisible() then
		PrestigeBattle.castInterface:setVisible(false)
	end

	PrestigeBattle.canWatchliveMatch = arg_12_1
	PrestigeBattle.liveMatchesMap = arg_12_0

	PrestigeBattle.countdownPanel:setVisible(false)
	PrestigeBattle:configureLiveMatchFilters()
	PrestigeBattle:displayLiveMatches()
	modules.game_console.g_chat:reopenChannels()
end

function onBeginWatchLiveMatch()
	PrestigeBattle.castInterface:setVisible(true)

	local var_13_0 = m_interface.getRootPanel()
	local var_13_1 = m_interface.getCleanBackground()

	if var_13_1:isVisible() then
		g_effects.fadeOut(var_13_1, 800)
		g_effects.fadeIn(var_13_0, 800)
	end

	modules.client_login.show()
	hide()
end

function onFinishWatchBroadcast()
	PrestigeBattle.castInterface:setVisible(false)
	finishWatchBroadcast()
end

function onRecvMatchHistory(arg_15_0)
	PrestigeBattle.playerHistoryEntries = arg_15_0

	PrestigeBattle:displayPlayerHistory()
end

function onRecvPrestigeArenaLeaderboardData(arg_16_0, arg_16_1, arg_16_2, arg_16_3, arg_16_4, arg_16_5, arg_16_6, arg_16_7, arg_16_8)
	PvpLeaderboard:init(arg_16_0, arg_16_1, arg_16_2, arg_16_3, arg_16_4, arg_16_5, arg_16_6, arg_16_7, arg_16_8)
end

function onRecvPrestigeInspect(arg_17_0)
	local var_17_0 = PrestigeBattle.window:isVisible()

	PrestigeBattle:showPrestigeInspect(arg_17_0, var_17_0)
end

function onRecvWorldDestination(arg_18_0)
	MapPhase:offline()
	PrestigeBattle.window:hide()

	if arg_18_0.instanceId == 0 then
		local var_18_0 = not string.empty(arg_18_0.characterVocation)

		executeChangeWorld(g_game.getVocationNameBase(PrestigeBattle.player:getVocation()), arg_18_0, var_18_0)
	else
		PrestigeBattle.castWindow:hide()
		executeWatchLiveMatch(arg_18_0)
	end
end

function PrestigeBattle.requestOpenWindow(arg_19_0)
	PrestigeBattle:loadMenu("rankedMenu")
	g_game.sendRequestPrestigeArenaData()
end

function PrestigeBattle.updateInterfaceHUD(arg_20_0, arg_20_1, arg_20_2, arg_20_3)
	local var_20_0 = arg_20_0.scorePanel:recursiveGetChildById("timeLeftTimer")
	local var_20_1 = arg_20_0.scorePanel:recursiveGetChildById("teamBlueScore")
	local var_20_2 = arg_20_0.scorePanel:recursiveGetChildById("teamRedScore")

	var_20_0:setText(getTimeInShortWords(arg_20_1 / 1000))

	if arg_20_2 then
		var_20_1:setText(arg_20_2)
	end

	if arg_20_3 then
		var_20_2:setText(arg_20_3)
	end
end

function PrestigeBattle.loadMenu(arg_21_0, arg_21_1)
	for iter_21_0, iter_21_1 in pairs({
		"rankedMenu",
		"highscoreMenu",
		"castMenu"
	}) do
		local var_21_0 = arg_21_0.window:recursiveGetChildById(iter_21_1)

		if var_21_0 then
			var_21_0:setChecked(false)
		end
	end

	g_game.doThing(false)
	g_game.requestResource(ResourceBank)
	g_game.requestResource(ResourceInventary)
	g_game.doThing(false)
	g_client.setInputLockWidget(arg_21_0.window)

	local var_21_1 = arg_21_0.window:recursiveGetChildById(arg_21_1)

	if var_21_1 then
		var_21_1:setChecked(true)
	end

	arg_21_0.castWindow:recursiveGetChildById("watchButton"):setVisible(false)

	if arg_21_1 == "rankedMenu" then
		arg_21_0.playerHistory:hide()
		arg_21_0.highScoresPanel:hide()
		arg_21_0.backButton:setVisible(false)
		arg_21_0.prestigeWiki:setVisible(true)
		arg_21_0.rankedPanel:show(true)
	elseif arg_21_1 == "highscoreMenu" then
		arg_21_0.rankedPanel:hide()
		arg_21_0.playerHistory:hide()
		arg_21_0.backButton:setVisible(false)
		arg_21_0.prestigeWiki:setVisible(true)
		arg_21_0.highScoresPanel:show(true)
		g_game.sendPrestigeArenaLeaderboard(65535, 1, false, 0, 4294967295)
	elseif arg_21_1 == "playerHistory" then
		arg_21_0.rankedPanel:hide()
		arg_21_0.highScoresPanel:hide()
		arg_21_0.prestigeWiki:setVisible(false)
		arg_21_0.backButton:setVisible(true)
		arg_21_0.playerHistory:show(true)
		g_game.sendRequestPrestigeArenaHistory()
		arg_21_0.playerHistory:recursiveGetChildById("playerHistoryContent"):destroyChildren()
	end

	if arg_21_0.queueCycleEvent ~= nil then
		arg_21_0.minimizeButton:setVisible(true)
		arg_21_0.prestigeWiki:setVisible(false)
	else
		arg_21_0.minimizeButton:setVisible(false)
	end
end

function PrestigeBattle.checkPunishmentTime(arg_22_0)
	local var_22_0 = arg_22_0.rankedPanel:recursiveGetChildById("searchTimer")
	local var_22_1 = arg_22_0.rankedPanel:recursiveGetChildById("searchBattleButton")
	local var_22_2 = arg_22_0.rankedPanel:recursiveGetChildById("availablePlayersLabel")

	if arg_22_0.punishmentLeft > 0 then
		function var_22_0.onTimeEnd()
			var_22_1:setText("Search Battle")
			var_22_1:setOn(arg_22_0.queueServerStatus == QueueOpen)
			var_22_2:setText("")
			var_22_2:setColor("$var-text-cip-color")

			arg_22_0.punishmentLeft = 0
		end

		var_22_1:clearText()
		var_22_1:setOn(false)
		var_22_0:setDuration(arg_22_0.punishmentLeft * 1000)
		var_22_2:setText("You are currently restricted from joining the prestige queue.")
		var_22_2:setColor("$var-text-cip-store-red")
		var_22_0:start()
	else
		var_22_1:setText("Search Battle")
		var_22_1:setOn(true)
		var_22_2:setText("")
		var_22_2:setColor("$var-text-cip-color")
	end
end

function PrestigeBattle.onOpenWindow(arg_24_0)
	if not arg_24_0.window:isVisible() then
		return
	end

	local var_24_0 = arg_24_0.minimizedPanel:isVisible()

	arg_24_0.window:recursiveGetChildById("searchText"):clearText()
	g_client.setInputLockWidget(arg_24_0.window)
	arg_24_0:onResourceBalance()

	if var_24_0 and arg_24_0.queueCycleEvent then
		removeEvent(arg_24_0.queueCycleEvent)
		arg_24_0.rankedPanel:recursiveGetChildById("queuePanel"):setVisible(false)
		arg_24_0.rankedPanel:recursiveGetChildById("searchingQueue"):setVisible(true)
		arg_24_0.window:recursiveGetChildById("availableSearchText"):setText(getTimeInShortWords(arg_24_0.queueWaitingTime))

		arg_24_0.queueCycleEvent = cycleEvent(function()
			g_game.doThing(false)
			arg_24_0:processQueueEvent()
			g_game.doThing(true)
		end, 1000)
	else
		arg_24_0.minimizeButton:setVisible(false)
		arg_24_0.prestigeWiki:setVisible(true)
		arg_24_0.rankedPanel:recursiveGetChildById("queuePanel"):setVisible(true)
		arg_24_0.rankedPanel:recursiveGetChildById("searchingQueue"):setVisible(false)
	end

	arg_24_0:checkPunishmentTime()
	arg_24_0.minimizedPanel:setVisible(false)

	local var_24_1 = arg_24_0.window:recursiveGetChildById("characterName")
	local var_24_2 = arg_24_0.window:recursiveGetChildById("outfit")
	local var_24_3 = arg_24_0.window:recursiveGetChildById("currentlyPrestigeText")
	local var_24_4 = arg_24_0.window:recursiveGetChildById("prestigeProgress")
	local var_24_5 = arg_24_0.window:recursiveGetChildById("actualWinStreak")
	local var_24_6 = arg_24_0.window:recursiveGetChildById("divisionRankLabel")

	var_24_1:setText(arg_24_0.player:getName())
	var_24_2:setOutfit(arg_24_0.playerBasicData.currentOutfit)
	var_24_3:setText(arg_24_0.playerBasicData.prestigePoints)
	var_24_6:setText(PrestigeRankData[arg_24_0.playerBasicData.division].name)
	var_24_5:setText(arg_24_0.playerBasicData.winStreak)
	var_24_4:setPercent(GetPrestigePercent(arg_24_0.playerBasicData.division, arg_24_0.playerBasicData.prestigePoints))

	local var_24_7 = arg_24_0.window:recursiveGetChildById("seasonBestMap")
	local var_24_8 = arg_24_0.window:recursiveGetChildById("seasonBestStreak")
	local var_24_9 = arg_24_0.window:recursiveGetChildById("seasonBestDivision")
	local var_24_10 = arg_24_0.window:recursiveGetChildById("seasonBestPrestige")

	var_24_7:setText(MapData[arg_24_0.playerBasicData.bestMapId].name)
	var_24_8:setText(string.format("%d Wins", arg_24_0.playerBasicData.bestStreak))
	var_24_9:setText(PrestigeRankData[arg_24_0.playerBasicData.bestDivision].name)
	var_24_10:setText(arg_24_0.playerBasicData.bestPrestigePoints)

	local var_24_11 = arg_24_0.window:recursiveGetChildById("bestMap")
	local var_24_12 = arg_24_0.window:recursiveGetChildById("bestStreak")
	local var_24_13 = arg_24_0.window:recursiveGetChildById("bestDivision")
	local var_24_14 = arg_24_0.window:recursiveGetChildById("bestPrestige")

	var_24_11:setText(MapData[arg_24_0.playerBasicData.bestMapId].name)
	var_24_12:setText(string.format("%d Wins", arg_24_0.playerBasicData.bestStreak))
	var_24_13:setText(PrestigeRankData[arg_24_0.playerBasicData.bestDivision].name)
	var_24_14:setText(arg_24_0.playerBasicData.bestPrestigePoints)

	local var_24_15 = arg_24_0.rankedPanel:recursiveGetChildById("announceText")
	local var_24_16 = PrestigeRankData[arg_24_0.playerBasicData.division].name
	local var_24_17 = arg_24_0.rankedPanel:recursiveGetChildById("searchBattleButton")

	var_24_17:setOn(arg_24_0.queueServerStatus == QueueOpen and arg_24_0.punishmentLeft == 0)

	if arg_24_0.queueServerStatus == QueueOpen or arg_24_0.queueServerStatus == QueueNoMoney then
		local var_24_18 = string.format(QueueStatusTexts[arg_24_0.queueServerStatus], var_24_16, formatMoney(arg_24_0.ticketPrice, "."))

		TypingAnimation:start("prestigeBattle", var_24_15, var_24_18, 20)
		var_24_17:setTooltip(string.format(QueueStatusTooltips[arg_24_0.queueServerStatus], formatMoney(arg_24_0.ticketPrice, ".")))
	elseif arg_24_0.queueServerStatus == QueueClose then
		local var_24_19 = string.format(QueueStatusTexts[arg_24_0.queueServerStatus], formatTimeBySecondsExtended(math.max(0, arg_24_0.timeUntilNextQueue - 4)))

		TypingAnimation:start("prestigeBattle", var_24_15, var_24_19, 20)
		var_24_17:setTooltip(QueueStatusTooltips[arg_24_0.queueServerStatus])
		removeEvent(arg_24_0.closedEvent)

		arg_24_0.closedEvent = cycleEvent(function()
			arg_24_0:processClosedEvent(var_24_15)
		end, 1000)
	elseif arg_24_0.queueServerStatus == QueueLowLevel then
		local var_24_20 = string.format(QueueStatusTexts[arg_24_0.queueServerStatus], arg_24_0.minLevel)

		TypingAnimation:start("prestigeBattle", var_24_15, var_24_20, 20)
		var_24_17:setTooltip(string.format(QueueStatusTooltips[arg_24_0.queueServerStatus], arg_24_0.minLevel))
	else
		TypingAnimation:start("prestigeBattle", var_24_15, QueueStatusTexts[arg_24_0.queueServerStatus], 20)
		var_24_17:setTooltip(QueueStatusTooltips[arg_24_0.queueServerStatus])
	end

	local var_24_21 = arg_24_0.rankedPanel:recursiveGetChildById("playerRank")
	local var_24_22 = arg_24_0.rankedPanel:recursiveGetChildById("currentDivisionLabel")
	local var_24_23 = PrestigeRankData[arg_24_0.playerBasicData.division].shader or "text_staff"

	var_24_22:setImageShader(var_24_23)

	local var_24_24 = "/images/game/ranked-queue/ranks/"

	var_24_21:setImageSource(var_24_24 .. PrestigeRankData[arg_24_0.playerBasicData.division].img)
	var_24_22:setText(PrestigeRankData[arg_24_0.playerBasicData.division].name)

	local var_24_25 = arg_24_0.rankedPanel:recursiveGetChildById("background0")

	if var_24_25 then
		local var_24_26 = "/images/game/ranked-queue/backgrounds/" .. PrestigeRankData[arg_24_0.playerBasicData.division].bg0

		var_24_25:setImageSource(var_24_26)
	end

	local var_24_27 = arg_24_0.rankedPanel:recursiveGetChildById("bannerBg")

	if var_24_27 then
		local var_24_28 = "/images/game/ranked-queue/banners/" .. PrestigeRankData[arg_24_0.playerBasicData.division].banner

		var_24_27:setImageSource(var_24_28)
	end

	arg_24_0:onUpdateMatchCount()
end

function PrestigeBattle.onUpdateMatchCount(arg_27_0)
	arg_27_0.window:recursiveGetChildById("matches"):setText(string.format("%d / %d", arg_27_0.currentMatchCount, arg_27_0.dailyMatchCount))
end

function PrestigeBattle.processClosedEvent(arg_28_0, arg_28_1)
	arg_28_0.timeUntilNextQueue = math.max(0, arg_28_0.timeUntilNextQueue - 1)

	if TypingAnimation:hasEvent("prestigeBattle") then
		return true
	end

	local var_28_0 = string.format(QueueStatusTexts[arg_28_0.queueServerStatus], formatTimeBySecondsExtended(arg_28_0.timeUntilNextQueue))

	arg_28_1:setRichText(var_28_0)

	if arg_28_0.timeUntilNextQueue <= 0 or not arg_28_1:isVisible() then
		removeEvent(arg_28_0.closedEvent)

		arg_28_0.closedEvent = nil
	end
end

function PrestigeBattle.resetMatchFoundVariables(arg_29_0)
	arg_29_0.matchFoundWindow:setVisible(false)
	removeEvent(arg_29_0.matchFoundCycleEvent)
	removeEvent(arg_29_0.matchFoundProgressEvent)

	arg_29_0.matchFoundCycleEvent = nil
	arg_29_0.matchFoundProgressEvent = nil

	g_client.setInputLockWidget(arg_29_0.window)

	if arg_29_0.window:isVisible() and arg_29_0.playerBasicData then
		scheduleEvent(function()
			arg_29_0:restartQueueStatusAnimation()
		end, 10)
	end
end

function PrestigeBattle.onEnterQueue(arg_31_0)
	if arg_31_0.queueServerStatus ~= 0 or arg_31_0.queueCycleEvent ~= nil then
		return
	end

	TypingAnimation:stop("prestigeBattle")

	local var_31_0 = arg_31_0.rankedPanel:recursiveGetChildById("queuePanel")
	local var_31_1 = arg_31_0.rankedPanel:recursiveGetChildById("searchingQueue")

	arg_31_0:onResourceBalance()
	var_31_0:setVisible(false)
	var_31_1:setVisible(true)
	arg_31_0.minimizeButton:setVisible(true)
	arg_31_0.prestigeWiki:setVisible(false)
	arg_31_0.window:recursiveGetChildById("availableSearchText"):setText("00:00")

	arg_31_0.queueWaitingTime = 0
	arg_31_0.queuePlayerCount = 0
	arg_31_0.queueCycleEvent = cycleEvent(function()
		arg_31_0:processQueueEvent()
	end, 1000)

	local var_31_2 = var_31_1:recursiveGetChildById("playerRank")
	local var_31_3 = var_31_1:recursiveGetChildById("currentDivisionLabel")
	local var_31_4 = "/images/game/ranked-queue/ranks/"
	local var_31_5 = PrestigeRankData[arg_31_0.playerBasicData.division].shader or "text_staff"

	var_31_3:setImageShader(var_31_5)
	var_31_2:setImageSource(var_31_4 .. PrestigeRankData[arg_31_0.playerBasicData.division].img)
	var_31_3:setText(PrestigeRankData[arg_31_0.playerBasicData.division].name)

	local var_31_6 = var_31_1:recursiveGetChildById("background1")

	if var_31_6 then
		local var_31_7 = "/images/game/ranked-queue/backgrounds/" .. PrestigeRankData[arg_31_0.playerBasicData.division].bg1

		var_31_6:setImageSource(var_31_7)
	end

	local var_31_8 = arg_31_0.rankedPanel:recursiveGetChildById("bannerBg1")

	if var_31_8 then
		local var_31_9 = "/images/game/ranked-queue/banners/" .. PrestigeRankData[arg_31_0.playerBasicData.division].banner

		var_31_8:setImageSource(var_31_9)
	end

	local var_31_10 = var_31_1:recursiveGetChildById("announceText")

	TypingAnimation:start("prestigeBattle", var_31_10, DefaultQueueText, 20)
end

function PrestigeBattle.manageOnLeaveQueue(arg_33_0, arg_33_1)
	if arg_33_0.queueCycleEvent == nil then
		arg_33_0:onCloseWindow()

		return
	end

	local var_33_0 = arg_33_0.minimizedPanel:isVisible()

	arg_33_0.window:hide()

	arg_33_0.confirmLeaveQueue = g_ui.createWidget("ConfirmLeaveQueueWindow", g_ui.getRootWidget())

	arg_33_0.confirmLeaveQueue:show(true)
	arg_33_0.confirmLeaveQueue:raise()
	arg_33_0.confirmLeaveQueue:focus()
	arg_33_0.confirmLeaveQueue:recursiveGetChildById("confirmLabel"):setText(string.format("Are you sure you want to leave the queue?\nThe spent %s Gold Coins will not be refunded.", formatMoney(arg_33_0.ticketPrice, ".")))

	local var_33_1 = arg_33_0.confirmLeaveQueue:recursiveGetChildById("yesButton")
	local var_33_2 = arg_33_0.confirmLeaveQueue:recursiveGetChildById("noButton")

	g_client.setInputLockWidget(arg_33_0.confirmLeaveQueue)

	local function var_33_3()
		if arg_33_1 then
			g_game.sendClosePrestigeBattle()
			arg_33_0:onCloseWindow()
		else
			g_game.sendManagePrestigeArenaQueue(true)

			if var_33_0 then
				g_client.setInputLockWidget(nil)
			else
				g_client.setInputLockWidget(arg_33_0.window)
			end

			arg_33_0.minimizeButton:setVisible(false)
			arg_33_0.prestigeWiki:setVisible(true)
		end

		arg_33_0.confirmLeaveQueue:destroy()

		arg_33_0.confirmLeaveQueue = nil
	end

	local function var_33_4()
		if not var_33_0 then
			arg_33_0.window:show(true)
			arg_33_0.minimizeButton:setVisible(true)
			arg_33_0.prestigeWiki:setVisible(false)
			g_client.setInputLockWidget(arg_33_0.window)
		else
			g_client.setInputLockWidget(nil)
		end

		arg_33_0.confirmLeaveQueue:destroy()

		arg_33_0.confirmLeaveQueue = nil
	end

	var_33_1.onClick = var_33_3
	var_33_2.onClick = var_33_4
	arg_33_0.confirmLeaveQueue.onEscape = var_33_4
	arg_33_0.confirmLeaveQueue.onEnter = var_33_3
end

function PrestigeBattle.onLeaveQueue(arg_36_0)
	if g_game.isOnline() then
		arg_36_0.rankedPanel:recursiveGetChildById("queuePanel"):setVisible(true)
		arg_36_0.rankedPanel:recursiveGetChildById("searchingQueue"):setVisible(false)
		arg_36_0.window:recursiveGetChildById("availableSearchText"):setText("00:00")
		arg_36_0.minimizeButton:setVisible(false)
		arg_36_0.minimizedPanel:setVisible(false)
		arg_36_0.prestigeWiki:setVisible(true)
		scheduleEvent(function()
			arg_36_0:restartQueueStatusAnimation()
		end, 10)
	end

	removeEvent(arg_36_0.queueCycleEvent)

	arg_36_0.queueCycleEvent = nil
	arg_36_0.queueWaitingTime = 0
	arg_36_0.queuePlayerCount = 0
end

function PrestigeBattle.processQueueEvent(arg_38_0, arg_38_1)
	if arg_38_0.queueServerStatus ~= 0 or not g_game.isOnline() then
		g_game.sendManagePrestigeArenaQueue(true)

		return
	end

	arg_38_0.queueWaitingTime = arg_38_0.queueWaitingTime + 1

	local var_38_0

	if arg_38_1 then
		var_38_0 = arg_38_0.minimizedPanel:recursiveGetChildById("availableSearchText")
	else
		var_38_0 = arg_38_0.window:recursiveGetChildById("availableSearchText")
	end

	var_38_0:setText(getTimeInShortWords(arg_38_0.queueWaitingTime))

	if arg_38_0.queueWaitingTime == arg_38_0.queueMaxWaitingTime / 1000 then
		if not arg_38_1 then
			local var_38_1 = arg_38_0.rankedPanel:recursiveGetChildById("searchingQueue"):recursiveGetChildById("announceText")
			local var_38_2 = "Since the queue has timed out, your matchmaking status has been updated.\nYou can now be matched with opponents up to [color=#ff9854]two divisions above or below your division[/color]."

			TypingAnimation:start("prestigeBattle", var_38_1, var_38_2, 20)
		else
			arg_38_0:showQueueLimitNotification()
		end
	end
end

function PrestigeBattle.showQueueLimitNotification(arg_39_0)
	if arg_39_0.queueLimitPopup then
		arg_39_0.queueLimitPopup:destroy()
	end

	arg_39_0.queueLimitPopup = g_ui.createWidget("InfoWarningWindow", g_ui.getRootWidget())

	arg_39_0.queueLimitPopup:show(true)
	arg_39_0.queueLimitPopup:raise()
	arg_39_0.queueLimitPopup:focus()

	local var_39_0 = arg_39_0.queueLimitPopup:recursiveGetChildById("messageLabel")

	if var_39_0 then
		var_39_0:setRichText("Since the queue has timed out, your matchmaking status has been updated.\nYou can now be matched with opponents up to [color=#ff9854]two divisions above or below your division[/color].")
	end

	local var_39_1 = arg_39_0.queueLimitPopup:recursiveGetChildById("okButton")

	if var_39_1 then
		function var_39_1.onClick()
			arg_39_0.queueLimitPopup:destroy()

			arg_39_0.queueLimitPopup = nil
		end
	end

	function arg_39_0.queueLimitPopup.onEnter()
		arg_39_0.queueLimitPopup:destroy()

		arg_39_0.queueLimitPopup = nil
	end

	function arg_39_0.queueLimitPopup.onEscape()
		arg_39_0.queueLimitPopup:destroy()

		arg_39_0.queueLimitPopup = nil
	end

	g_window.flash()
	g_window.show()
end

function PrestigeBattle.onMatchFound(arg_43_0)
	removeEvent(arg_43_0.queueCycleEvent)

	arg_43_0.queueCycleEvent = nil

	TypingAnimation:stop("prestigeBattle")

	if arg_43_0.confirmLeaveQueue then
		arg_43_0.confirmLeaveQueue:destroy()

		arg_43_0.confirmLeaveQueue = nil

		g_client.setInputLockWidget(arg_43_0.window)
	end

	if arg_43_0.queueLimitPopup then
		arg_43_0.queueLimitPopup:destroy()

		arg_43_0.queueLimitPopup = nil
	end

	arg_43_0.highScoresPanel:recursiveGetChildById("rankBox"):destroyCurrentMenu()
	arg_43_0.highScoresPanel:recursiveGetChildById("vocationBox"):destroyCurrentMenu()
	arg_43_0.highScoresPanel:recursiveGetChildById("worldBox"):destroyCurrentMenu()
	arg_43_0.minimizeButton:setVisible(false)
	arg_43_0.minimizedPanel:setVisible(false)
	arg_43_0.prestigeWiki:setVisible(true)
	g_client.setInputLockWidget(arg_43_0.matchFoundWindow)
	arg_43_0.window:hide()
	arg_43_0.matchFoundWindow:show(true)

	arg_43_0.matchFoundTimer = 30
	arg_43_0.matchFoundProgress = 30

	local var_43_0 = arg_43_0.matchFoundWindow:recursiveGetChildById("acceptMatchTimerText")
	local var_43_1 = arg_43_0.matchFoundWindow:recursiveGetChildById("hourglassIcon")
	local var_43_2 = arg_43_0.matchFoundWindow:recursiveGetChildById("acceptMatchTimerProgress")
	local var_43_3 = arg_43_0.matchFoundWindow:recursiveGetChildById("acceptButton")
	local var_43_4 = arg_43_0.matchFoundWindow:recursiveGetChildById("cancelButton")

	var_43_3:setText("Accept")
	var_43_3:setEnabled(true)
	var_43_4:setEnabled(true)
	var_43_0:setText("30 second(s) left")
	var_43_0:setColor("$var-text-cip-color")
	var_43_1:setImageSource("/images/game/battlepass/battlepass-hourglass")
	var_43_2:setPercent(100)

	arg_43_0.matchFoundCycleEvent = cycleEvent(function()
		arg_43_0:processMatchAcceptEvent(var_43_0, var_43_1)
	end, 1000)
	arg_43_0.matchFoundProgressEvent = cycleEvent(function()
		arg_43_0:updateMatchAcceptProgress(var_43_2)
	end, 100)

	g_window.flash()
	g_window.show()
end

function PrestigeBattle.processMatchAcceptEvent(arg_46_0, arg_46_1, arg_46_2)
	if not arg_46_0.matchFoundWindow:isVisible() or arg_46_0.matchFoundTimer == 0 then
		return
	end

	arg_46_0.matchFoundTimer = math.max(0, arg_46_0.matchFoundTimer - 1)

	local var_46_0 = "/images/game/battlepass/"
	local var_46_1 = arg_46_0.matchFoundTimer > 10 and "$var-text-cip-color" or "$var-text-cip-store-red"
	local var_46_2 = arg_46_0.matchFoundTimer > 10 and var_46_0 .. "battlepass-hourglass" or var_46_0 .. "battlepass-hourglass-red"

	arg_46_1:setText(string.format("%d second(s) left", arg_46_0.matchFoundTimer))
	arg_46_1:setColor(var_46_1)
	arg_46_2:setImageSource(var_46_2)
end

function PrestigeBattle.updateMatchAcceptProgress(arg_47_0, arg_47_1)
	if not arg_47_0.matchFoundWindow:isVisible() then
		return
	end

	arg_47_0.matchFoundProgress = math.max(0, arg_47_0.matchFoundProgress - 0.1)

	local var_47_0 = arg_47_0.matchFoundProgress / 30 * 100

	arg_47_1:setPercent(var_47_0)
end

function PrestigeBattle.onCloseWindow(arg_48_0)
	g_game.sendClosePrestigeBattle()
	arg_48_0:onLeaveQueue()
	g_client.setInputLockWidget(nil)
	hide()
end

function PrestigeBattle.onMinimizeWindow(arg_49_0)
	arg_49_0.window:hide()
	arg_49_0.minimizedPanel:setVisible(true)
	g_ui.setInputLockWidget(nil)
	removeEvent(arg_49_0.queueCycleEvent)
	arg_49_0.minimizedPanel:recursiveGetChildById("availableSearchText"):setText(getTimeInShortWords(arg_49_0.queueWaitingTime))

	arg_49_0.queueCycleEvent = cycleEvent(function()
		arg_49_0:processQueueEvent(true)
	end, 1000)

	local var_49_0 = arg_49_0.minimizedPanel:recursiveGetChildById("playerRank")
	local var_49_1 = arg_49_0.minimizedPanel:recursiveGetChildById("currentDivisionLabel")
	local var_49_2 = "/images/game/ranked-queue/ranks/"
	local var_49_3 = PrestigeRankData[arg_49_0.playerBasicData.division].shader or "text_staff"

	var_49_1:setImageShader(var_49_3)
	var_49_0:setImageSource(var_49_2 .. PrestigeRankData[arg_49_0.playerBasicData.division].img)
	var_49_1:setText(PrestigeRankData[arg_49_0.playerBasicData.division].name)

	local var_49_4 = arg_49_0.minimizedPanel:recursiveGetChildById("bannerBg1")
	local var_49_5 = "/images/game/ranked-queue/banners/" .. PrestigeRankData[arg_49_0.playerBasicData.division].banner

	var_49_4:setImageSource(var_49_5)
end

function PrestigeBattle.closeMatchAcceptWindow(arg_51_0, arg_51_1)
	local var_51_0 = arg_51_0.matchFoundWindow:recursiveGetChildById("acceptButton")
	local var_51_1 = arg_51_0.matchFoundWindow:recursiveGetChildById("cancelButton")

	if arg_51_1 then
		var_51_0:setText("Accepted")
		var_51_0:setEnabled(false)
		var_51_1:setEnabled(false)
	else
		var_51_0:setEnabled(false)
		var_51_1:setEnabled(false)
	end

	g_game.sendAwnserMatchFound(arg_51_1 and 1 or 2)
end

function PrestigeBattle.configureLiveMatchFilters(arg_52_0)
	local var_52_0 = arg_52_0.castWindow:recursiveGetChildById("rankBox")

	var_52_0:clearOptions()
	var_52_0:addOption("All Ranks", nil, true)

	for iter_52_0, iter_52_1 in ipairs(PrestigeRankData) do
		var_52_0:addOption(iter_52_1.name, nil, true)
	end

	local var_52_1 = {
		"Druid",
		"Sorcerer",
		"Paladin",
		"Knight",
		"Monk"
	}
	local var_52_2 = arg_52_0.castWindow:recursiveGetChildById("vocBox")

	var_52_2:clearOptions()
	var_52_2:addOption("All Vocations", nil, true)

	for iter_52_2 = 1, #var_52_1 do
		var_52_2:addOption(var_52_1[iter_52_2], nil, true)
	end

	local var_52_3 = arg_52_0.castWindow:recursiveGetChildById("sortBox")

	var_52_3:clearOptions()
	var_52_3:addOption("Map", nil, true)
	var_52_3:addOption("Division", nil, true)
end

function PrestigeBattle.checkFilters(arg_53_0, arg_53_1)
	local var_53_0 = arg_53_0.castWindow:recursiveGetChildById("rankBox")
	local var_53_1 = arg_53_0.castWindow:recursiveGetChildById("vocBox")
	local var_53_2 = var_53_0:getCurrentOption().text
	local var_53_3 = var_53_1:getCurrentOption().text
	local var_53_4 = false
	local var_53_5 = false

	if var_53_2 == "All Ranks" then
		var_53_4 = true
	else
		local var_53_6 = PrestigeRankData[arg_53_1.player1Division].name
		local var_53_7 = PrestigeRankData[arg_53_1.player2Division].name

		if var_53_6 == var_53_2 or var_53_7 == var_53_2 then
			var_53_4 = true
		end
	end

	if var_53_3 == "All Vocations" then
		var_53_5 = true
	else
		local var_53_8 = g_game.getVocationNameBase(arg_53_1.player1Vocation)
		local var_53_9 = g_game.getVocationNameBase(arg_53_1.player2Vocation)

		if var_53_8 == var_53_3 or var_53_9 == var_53_3 then
			var_53_5 = true
		end
	end

	if not var_53_4 or not var_53_5 then
		return false
	end

	return true
end

function PrestigeBattle.displayLiveMatches(arg_54_0)
	if not arg_54_0.castWindow:isVisible() then
		arg_54_0.castWindow:show(true)
		arg_54_0.castWindow:focus()
	end

	g_ui.setInputLockWidget(arg_54_0.castWindow)

	local var_54_0 = arg_54_0.castWindow:recursiveGetChildById("castList")

	var_54_0:destroyChildren()

	local var_54_1 = arg_54_0.castWindow:recursiveGetChildById("watchButton")

	var_54_1:setVisible(false)
	arg_54_0.castWindow:recursiveGetChildById("count"):setText("Live Matches: " .. table.size(arg_54_0.liveMatchesMap))

	local var_54_2 = arg_54_0.castWindow:recursiveGetChildById("sortBox"):getCurrentOption().text
	local var_54_3 = {}

	for iter_54_0, iter_54_1 in pairs(arg_54_0.liveMatchesMap) do
		table.insert(var_54_3, iter_54_1)
	end

	if var_54_2 == "Map" then
		table.sort(var_54_3, function(arg_55_0, arg_55_1)
			return MapData[arg_55_0.mapId].name < MapData[arg_55_1.mapId].name
		end)
	elseif var_54_2 == "Division" then
		table.sort(var_54_3, function(arg_56_0, arg_56_1)
			return math.max(arg_56_0.player1Division, arg_56_0.player2Division) > math.max(arg_56_1.player1Division, arg_56_1.player2Division)
		end)
	end

	for iter_54_2, iter_54_3 in ipairs(var_54_3) do
		local var_54_4 = arg_54_0:checkFilters(iter_54_3)

		if not var_54_4 then
			-- block empty
		else
			var_54_4 = g_ui
			var_54_4 = var_54_4.createWidget
			var_54_4 = var_54_4("CastWidget", var_54_0)

			var_54_4:recursiveGetChildById("playerOutfit1"):setOutfit(iter_54_3.player1Outfit)
			var_54_4:recursiveGetChildById("playerOutfit2"):setOutfit(iter_54_3.player2Outfit)
			var_54_4:recursiveGetChildById("mapNameLabel"):setText(MapData[iter_54_3.mapId].name)

			local var_54_5 = "/images/game/ranked-queue/cast/cast-bg-" .. MapData[iter_54_3.mapId].img

			var_54_4:setImageSource(var_54_5)
			var_54_4:recursiveGetChildById("playerRank1"):setImageSource("/images/game/ranked-queue/rank-icons/" .. PrestigeRankData[iter_54_3.player1Division].img)
			var_54_4:recursiveGetChildById("playerRank1"):setTooltip(PrestigeRankData[iter_54_3.player1Division].name)
			var_54_4:recursiveGetChildById("playerRank2"):setImageSource("/images/game/ranked-queue/rank-icons/" .. PrestigeRankData[iter_54_3.player2Division].img)
			var_54_4:recursiveGetChildById("playerRank2"):setTooltip(PrestigeRankData[iter_54_3.player2Division].name)

			local var_54_6 = "Name: %s\nWorld: %s\nLevel: %s\nVocation: %s\nDivision: %s\nPrestige Points: %s"
			local var_54_7 = string.format(var_54_6, iter_54_3.player1Name, iter_54_3.player1World, iter_54_3.player1Level, g_game.getVocationName(iter_54_3.player1Vocation), PrestigeRankData[iter_54_3.player1Division].name, iter_54_3.player1PrestigePoints)

			var_54_4:recursiveGetChildById("tooltipLabel1"):setTooltip(var_54_7)

			local var_54_8 = string.format(var_54_6, iter_54_3.player2Name, iter_54_3.player2World, iter_54_3.player2Level, g_game.getVocationName(iter_54_3.player2Vocation), PrestigeRankData[iter_54_3.player2Division].name, iter_54_3.player2PrestigePoints)

			var_54_4:recursiveGetChildById("tooltipLabel2"):setTooltip(var_54_8)

			var_54_4.liveCache = iter_54_3

			function var_54_4.onDoubleClick()
				if arg_54_0.canWatchliveMatch then
					arg_54_0.window:hide()
					g_game.sendWatchPrestigeArenaLiveMatch(var_54_4.liveCache.instanceId, true)
				end
			end
		end
	end

	var_54_0:focusChild(nil)

	function var_54_0.onChildFocusChange(arg_58_0, arg_58_1)
		if arg_58_1 then
			if arg_54_0.canWatchliveMatch then
				var_54_1:setVisible(true)
			end

			function var_54_1.onClick()
				arg_54_0.window:hide()
				g_game.sendWatchPrestigeArenaLiveMatch(arg_58_1.liveCache.instanceId, true)
			end
		else
			var_54_1:setVisible(false)
		end
	end

	arg_54_0.castWindow:recursiveGetChildById("noCastsLabel"):setVisible(var_54_0:getChildCount() == 0)
end

function PrestigeBattle.displayPlayerHistory(arg_60_0)
	local var_60_0 = arg_60_0.playerHistory:recursiveGetChildById("playerHistoryContent")

	var_60_0:destroyChildren()

	for iter_60_0, iter_60_1 in pairs(arg_60_0.playerHistoryEntries) do
		local var_60_1 = g_ui.createWidget("PlayerHistoryWidget", var_60_0)

		var_60_1:setBackgroundColor(iter_60_0 % 2 == 0 and "$var-textlist-even" or "$var-textlist-odd")

		local var_60_2 = "$var-text-cip-color"

		if iter_60_1.state == 1 then
			var_60_2 = "$var-text-cip-store-red"
		elseif iter_60_1.state == 2 then
			var_60_2 = "$var-text-cip-color-green"
		end

		local var_60_3 = var_60_1:recursiveGetChildById("date")

		var_60_3:setText(os.date("%d/%m/%Y", iter_60_1.timestamp))
		var_60_3:setTooltip(os.date("%d/%m/%Y - %H:%M", iter_60_1.timestamp))
		var_60_1:recursiveGetChildById("adversaryName"):setText(string.format("%s", iter_60_1.adversaryName))

		local var_60_4 = var_60_1:recursiveGetChildById("winnerOrLooserColor")

		var_60_4:setBackgroundColor(var_60_2)

		if iter_60_1.state == 0 then
			var_60_4:setTooltip(tr("Draw"))
		elseif iter_60_1.state == 1 then
			var_60_4:setTooltip(tr("Defeat"))
		else
			var_60_4:setTooltip(tr("Victory"))
		end

		var_60_1:recursiveGetChildById("adversaryPrestige"):setText(string.format("%s", iter_60_1.adversaryPrestige))
		var_60_1:recursiveGetChildById("level"):setText(string.format("%d", iter_60_1.adversaryLevel))

		local var_60_5 = var_60_1:recursiveGetChildById("voc")
		local var_60_6 = g_game.getVocationName(iter_60_1.adversaryVocation)

		var_60_5:setText(var_60_6)
		var_60_1:recursiveGetChildById("map"):setText(MapData[iter_60_1.mapId].name)

		local var_60_7 = var_60_1:recursiveGetChildById("result")

		if iter_60_1.prestigePoints > 0 then
			local var_60_8 = iter_60_1.prestigePoints

			if iter_60_1.state == 1 then
				var_60_8 = "-" .. iter_60_1.prestigePoints
			else
				var_60_8 = "+" .. iter_60_1.prestigePoints
			end

			var_60_7:setText(var_60_8)
			var_60_7:setColor(var_60_2)
		else
			var_60_7:setText(iter_60_1.prestigePoints)
		end
	end
end

function PrestigeBattle.sendPrestigeInspect(arg_61_0)
	local var_61_0 = arg_61_0.window:recursiveGetChildById("searchText")

	if not var_61_0 or #var_61_0:getText() == 0 then
		return
	end

	g_game.sendRequestPrestigeInspect(var_61_0:getText())
end

function PrestigeBattle.showPrestigeInspect(arg_62_0, arg_62_1, arg_62_2)
	if arg_62_0.prestigeInspectWindow then
		arg_62_0.prestigeInspectWindow:destroy()
	end

	if arg_62_2 then
		arg_62_0.window:recursiveGetChildById("searchText"):clearText()
		arg_62_0.window:hide()
	end

	arg_62_0.prestigeInspectWindow = g_ui.createWidget("PrestigePlayerInspect", m_interface.getRootPanel())

	arg_62_0.prestigeInspectWindow:show(true)

	arg_62_0.prestigeInspectWindow.fromPrestigeWindow = arg_62_2 or false

	g_client.setInputLockWidget(arg_62_0.prestigeInspectWindow)

	local var_62_0 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("close")

	if var_62_0 then
		function var_62_0.onClick()
			if arg_62_0.prestigeInspectWindow.fromPrestigeWindow then
				arg_62_0.window:show(true)
				g_client.setInputLockWidget(arg_62_0.window)
			else
				g_client.setInputLockWidget(nil)
			end

			arg_62_0.prestigeInspectWindow:destroy()

			arg_62_0.prestigeInspectWindow = nil
		end
	end

	function arg_62_0.prestigeInspectWindow.onEscape()
		if arg_62_0.prestigeInspectWindow.fromPrestigeWindow then
			arg_62_0.window:show(true)
			g_client.setInputLockWidget(arg_62_0.window)
		else
			g_client.setInputLockWidget(nil)
		end

		arg_62_0.prestigeInspectWindow:destroy()

		arg_62_0.prestigeInspectWindow = nil
	end

	local var_62_1 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("characterName")
	local var_62_2 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("worldName")
	local var_62_3 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("outfit")
	local var_62_4 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("currentlyPrestigeText")
	local var_62_5 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("prestigeProgress")
	local var_62_6 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("actualWinStreak")
	local var_62_7 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("divisionRankLabel")

	var_62_1:setText(arg_62_1.playerName)
	var_62_2:setText(arg_62_1.worldName)
	var_62_3:setOutfit(arg_62_1.outfit)
	var_62_4:setText(arg_62_1.record.prestigePoints)
	var_62_7:setText(PrestigeRankData[arg_62_1.record.division].name)
	var_62_6:setText(arg_62_1.record.winStreak)
	var_62_5:setPercent(GetPrestigePercent(arg_62_1.record.division, arg_62_1.record.prestigePoints))

	local var_62_8 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("seasonBestMap")
	local var_62_9 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("seasonBestStreak")
	local var_62_10 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("seasonBestDivision")
	local var_62_11 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("seasonBestPrestige")

	var_62_8:setText(MapData[arg_62_1.record.bestMapId].name)
	var_62_9:setText(string.format("%d Wins", arg_62_1.record.bestStreak))
	var_62_10:setText(PrestigeRankData[arg_62_1.record.bestDivision].name)
	var_62_11:setText(arg_62_1.record.bestPrestigePoints)

	local var_62_12 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("bestMap")
	local var_62_13 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("bestStreak")
	local var_62_14 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("bestDivision")
	local var_62_15 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("bestPrestige")

	var_62_12:setText(MapData[arg_62_1.record.bestMapId].name)
	var_62_13:setText(string.format("%d Wins", arg_62_1.record.bestStreak))
	var_62_14:setText(PrestigeRankData[arg_62_1.record.bestDivision].name)
	var_62_15:setText(arg_62_1.record.bestPrestigePoints)

	local var_62_16 = arg_62_0.prestigeInspectWindow:recursiveGetChildById("playerRank")
	local var_62_17 = "/images/game/ranked-queue/ranks/"

	var_62_16:setImageSource(var_62_17 .. PrestigeRankData[arg_62_1.record.division].img)
end

function PrestigeBattle.onResourceBalance(arg_65_0)
	if not arg_65_0.window or not arg_65_0.window:isVisible() then
		return
	end

	g_game.doThing(false)
	g_game.requestResource(ResourceBank)
	g_game.requestResource(ResourceInventary)
	g_game.doThing(true)

	local var_65_0 = {}
	local var_65_1 = g_game.getLocalPlayer()

	if not var_65_1 then
		return
	end

	local var_65_2 = var_65_1:getResourceValue(ResourceBank)
	local var_65_3 = var_65_1:getResourceValue(ResourceInventary)
	local var_65_4 = arg_65_0.window:recursiveGetChildById("goldCoins")

	setStringColor(var_65_0, "Cash: " .. comma_value(var_65_3), "#3f3f3f")
	setStringColor(var_65_0, " $", "#f7e6fe")
	setStringColor(var_65_0, "\nBank: " .. comma_value(var_65_2), "#3f3f3f")
	setStringColor(var_65_0, " $", "#f7e6fe")
	var_65_4:setText(comma_value(var_65_2 + var_65_3))
	var_65_4:setTooltip(var_65_0)
end

function PrestigeBattle.restartQueueStatusAnimation(arg_66_0)
	if not arg_66_0.window:isVisible() or not arg_66_0.playerBasicData then
		return
	end

	local var_66_0 = arg_66_0.rankedPanel:recursiveGetChildById("announceText")

	if not var_66_0 then
		return
	end

	TypingAnimation:stop("prestigeBattle")

	local var_66_1 = PrestigeRankData[arg_66_0.playerBasicData.division].name
	local var_66_2 = ""

	if arg_66_0.queueServerStatus == QueueOpen or arg_66_0.queueServerStatus == QueueNoMoney then
		var_66_2 = string.format(QueueStatusTexts[arg_66_0.queueServerStatus], var_66_1, formatMoney(arg_66_0.ticketPrice, "."))
	elseif arg_66_0.queueServerStatus == QueueClose then
		var_66_2 = string.format(QueueStatusTexts[arg_66_0.queueServerStatus], formatTimeBySecondsExtended(math.max(0, arg_66_0.timeUntilNextQueue - 4)))
	elseif arg_66_0.queueServerStatus == QueueLowLevel then
		var_66_2 = string.format(QueueStatusTexts[arg_66_0.queueServerStatus], arg_66_0.minLevel)
	else
		var_66_2 = QueueStatusTexts[arg_66_0.queueServerStatus] or DefaultQueueText
	end

	TypingAnimation:start("prestigeBattle", var_66_0, var_66_2, 20)
end
