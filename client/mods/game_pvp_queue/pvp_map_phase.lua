MapPhase = {
	blinkWinnerIndex = 0,
	blinkIndex = 0,
	banMapTimer = 30,
	canBanMap = false,
	winnerMap = 0,
	winnerMapIndex = 0,
	banMapProgress = 30,
	blinkStepIndex = 1,
	CONFIG = {
		WINNER_BORDER_WIDTH = 2,
		BORDER_WIDTH = 2,
		TIMER_WARNING_THRESHOLD = 10,
		BLINK_STEP_INCREMENT = 20,
		INITIAL_BLINK_DELAY = 200,
		BLINK_CYCLES = 6,
		TIMER_UPDATE_INTERVAL = 1000,
		PROGRESS_UPDATE_INTERVAL = 100,
		MAP_DISPLAY_END = 0,
		MAP_FADE_IN_DURATION = 500,
		MAP_FADE_DELAY = 500,
		CLEANUP_DELAY = 1100,
		FADE_OUT_DURATION = 1000,
		FADE_IN_DURATION = 300,
		TIMER_DURATION = 30,
		WINNER_BLINK_INTERVAL = 200,
		WINNER_BLINK_DURATION = 2000
	},
	COLORS = {
		BORDER_HIGHLIGHT = "#FFFFFF",
		TEXT_PLAYER_TURN = "#0ce211",
		TIMER_WARNING = "$var-text-cip-store-red",
		TEXT_OPPONENT_TURN = "#f72828",
		TIMER_NORMAL = "$var-text-cip-color",
		BORDER_WINNER = "#00d924"
	},
	TEXTS = {
		WINNER_MAP_PREFIX = "Winner Map: ",
		SELECTING_MAP = "Selecting Map...",
		TIMER_FORMAT = "%d second(s) left",
		OPPONENT_TURN = " Your opponent is banning a map.",
		PLAYER_TURN = " It's your turn to ban a map.",
		DEFAULT_ANNOUNCE = "Here, you will select a map to ban for the upcoming battle...\nYour opponent will also ban a map, so be ready to adapt to their choice\nand adjust your strategy accordingly."
	},
	PATHS = {
		MAP_IMAGES = "/images/game/ranked-queue/map-images/",
		BATTLEPASS_IMAGES = "/images/game/battlepass/"
	},
	prestigeMaps = {},
	availableMaps = {},
	blinkSteps = {}
}

function MapPhase.init(arg_1_0)
	arg_1_0.banMapTimer = arg_1_0.CONFIG.TIMER_DURATION
	arg_1_0.banMapProgress = arg_1_0.CONFIG.TIMER_DURATION
end

function MapPhase.displayMaps(arg_2_0, arg_2_1, arg_2_2)
	MapPhase:init()

	if not arg_2_0.mapWindow then
		arg_2_0.mapWindow = g_ui.createWidget("BanMapWindow", g_ui.getRootWidget())
		arg_2_0.timerLabel = arg_2_0.mapWindow:recursiveGetChildById("banMapTimerText")
		arg_2_0.timerProgress = arg_2_0.mapWindow:recursiveGetChildById("banMapTimerProgress")
		arg_2_0.announceText = arg_2_0.mapWindow:recursiveGetChildById("announceText")
		arg_2_0.hourglassIcon = arg_2_0.mapWindow:recursiveGetChildById("hourglassIcon")
	end

	g_client.setInputLockWidget(arg_2_0.mapWindow)

	arg_2_0.canBanMap = arg_2_2
	arg_2_0.prestigeMaps = arg_2_1

	PrestigeBattle.matchFoundWindow:hide()

	local var_2_0 = arg_2_0.mapWindow:recursiveGetChildById("mapsGrid")
	local var_2_1 = #var_2_0:getChildren() == 0

	if var_2_1 then
		g_effects.fadeIn(arg_2_0.mapWindow, arg_2_0.CONFIG.FADE_IN_DURATION)
	end

	local var_2_2 = 0
	local var_2_3 = 0

	for iter_2_0, iter_2_1 in pairs(arg_2_1) do
		local var_2_4 = var_2_1 and arg_2_0.CONFIG.MAP_FADE_DELAY * iter_2_0 or 0

		if var_2_2 <= var_2_4 then
			var_2_2 = var_2_4
		end

		if iter_2_1.banned then
			var_2_3 = var_2_3 + 1
		end

		scheduleEvent(function()
			local var_3_0 = var_2_0:getChildById("map_" .. iter_2_1.id) or g_ui.createWidget("MapBackground", var_2_0, "map_" .. iter_2_1.id)
			local var_3_1 = MapData[iter_2_1.id].img

			if iter_2_1.banned then
				var_3_1 = var_3_1 .. "-banned"
			end

			var_3_0.mapImage:setImageSource(arg_2_0.PATHS.MAP_IMAGES .. var_3_1)
			var_3_0.mapName:setText(MapData[iter_2_1.id].name)

			var_3_0.mapData = iter_2_1

			function var_3_0.onClick()
				arg_2_0:onBanMap(var_3_0)
			end

			if var_2_1 then
				g_effects.fadeIn(var_3_0, arg_2_0.CONFIG.MAP_FADE_IN_DURATION)
			end
		end, var_2_4)
	end

	removeEvent(arg_2_0.banMapCycleEvent)
	removeEvent(arg_2_0.banMapProgressEvent)

	if var_2_3 >= 2 then
		arg_2_0.canBanMap = false

		arg_2_0.timerLabel:setText(arg_2_0.TEXTS.SELECTING_MAP)
		arg_2_0.timerLabel:setColor(arg_2_0.COLORS.TIMER_NORMAL)
		arg_2_0.announceText:setText(arg_2_0.TEXTS.DEFAULT_ANNOUNCE)
		arg_2_0.timerProgress:setPercent(0)
		arg_2_0.hourglassIcon:setVisible(false)
		scheduleEvent(function()
			arg_2_0:updateAvailableMaps()
		end, var_2_2 + arg_2_0.CONFIG.MAP_FADE_IN_DURATION)

		return
	end

	arg_2_0.CONFIG.MAP_DISPLAY_END = g_clock.millis() + (var_2_2 + arg_2_0.CONFIG.MAP_FADE_IN_DURATION)

	scheduleEvent(function()
		arg_2_0.banMapTimer = arg_2_0.CONFIG.TIMER_DURATION
		arg_2_0.banMapProgress = arg_2_0.CONFIG.TIMER_DURATION

		arg_2_0.timerLabel:setText(string.format(arg_2_0.TEXTS.TIMER_FORMAT, arg_2_0.CONFIG.TIMER_DURATION))
		arg_2_0.timerProgress:setPercent(100)

		arg_2_0.banMapCycleEvent = cycleEvent(function()
			arg_2_0:processBanMapEvent()
		end, arg_2_0.CONFIG.TIMER_UPDATE_INTERVAL)
		arg_2_0.banMapProgressEvent = cycleEvent(function()
			arg_2_0:updateBanMapProgress()
		end, arg_2_0.CONFIG.PROGRESS_UPDATE_INTERVAL)

		arg_2_0:updateAnnounceText()
		arg_2_0:updateAvailableMaps()
	end, var_2_2 + arg_2_0.CONFIG.MAP_FADE_IN_DURATION)
end

function MapPhase.updateAnnounceText(arg_9_0)
	local var_9_0 = arg_9_0.TEXTS.DEFAULT_ANNOUNCE
	local var_9_1 = ""
	local var_9_2 = ""

	if arg_9_0.canBanMap then
		var_9_1 = arg_9_0.TEXTS.PLAYER_TURN
		var_9_2 = arg_9_0.COLORS.TEXT_PLAYER_TURN
	else
		var_9_1 = arg_9_0.TEXTS.OPPONENT_TURN
		var_9_2 = arg_9_0.COLORS.TEXT_OPPONENT_TURN
	end

	arg_9_0.announceText:setRichText(var_9_0 .. "[color=" .. var_9_2 .. "]" .. var_9_1 .. "[/color]")
end

function MapPhase.updateAvailableMaps(arg_10_0)
	arg_10_0.availableMaps = {}

	local var_10_0 = arg_10_0.mapWindow:recursiveGetChildById("mapsGrid")

	for iter_10_0, iter_10_1 in pairs(var_10_0:getChildren()) do
		if not iter_10_1.mapData.banned then
			table.insert(arg_10_0.availableMaps, iter_10_1)
		end
	end
end

function MapPhase.onBanMap(arg_11_0, arg_11_1)
	if g_clock.millis() < arg_11_0.CONFIG.MAP_DISPLAY_END then
		return
	end

	if arg_11_1.mapData.banned or not arg_11_0.canBanMap then
		return
	end

	g_game.sendBanPrestigeArenaMap(arg_11_1.mapData.id)
end

function MapPhase.displayWinnerMap(arg_12_0, arg_12_1)
	removeEvent(arg_12_0.banMapCycleEvent)
	removeEvent(arg_12_0.banMapProgressEvent)

	arg_12_0.banMapCycleEvent = nil
	arg_12_0.banMapProgressEvent = nil

	arg_12_0.timerLabel:setText(arg_12_0.TEXTS.SELECTING_MAP)
	arg_12_0.timerLabel:setColor(arg_12_0.COLORS.TIMER_NORMAL)
	arg_12_0.timerProgress:setPercent(0)
	arg_12_0.hourglassIcon:setVisible(false)

	arg_12_0.winnerMapIndex = 0

	for iter_12_0, iter_12_1 in pairs(arg_12_0.availableMaps) do
		if iter_12_1.mapData.id == arg_12_1 then
			arg_12_0.winnerMapIndex = iter_12_0

			break
		end
	end

	arg_12_0.winnerMap = arg_12_1

	arg_12_0:getRandomMap()
end

function MapPhase.getRandomMap(arg_13_0)
	local var_13_0 = #arg_13_0.availableMaps

	arg_13_0.blinkIndex = 0
	arg_13_0.blinkLastWidget = nil
	arg_13_0.blinkWinnerIndex = arg_13_0.winnerMapIndex

	local var_13_1 = arg_13_0.CONFIG.BLINK_CYCLES * var_13_0 + (arg_13_0.winnerMapIndex - 1 + var_13_0) % var_13_0 + 1

	arg_13_0.blinkSteps = {}
	arg_13_0.blinkStepIndex = 1

	local var_13_2 = arg_13_0.CONFIG.INITIAL_BLINK_DELAY

	for iter_13_0 = 1, var_13_1 do
		table.insert(arg_13_0.blinkSteps, var_13_2)

		var_13_2 = var_13_2 + arg_13_0.CONFIG.BLINK_STEP_INCREMENT
	end

	arg_13_0:runBlinkStep()
end

function MapPhase.runBlinkStep(arg_14_0)
	local var_14_0 = arg_14_0.availableMaps
	local var_14_1 = #var_14_0

	if arg_14_0.blinkLastWidget then
		arg_14_0.blinkLastWidget:setBorderWidth(0)
	end

	arg_14_0.blinkIndex = arg_14_0.blinkIndex + 1

	if var_14_1 < arg_14_0.blinkIndex then
		arg_14_0.blinkIndex = 1
	end

	local var_14_2 = var_14_0[arg_14_0.blinkIndex]

	var_14_2:setBorderColor(arg_14_0.COLORS.BORDER_HIGHLIGHT)
	var_14_2:setBorderWidth(arg_14_0.CONFIG.BORDER_WIDTH)

	arg_14_0.blinkLastWidget = var_14_2

	if arg_14_0.blinkStepIndex < #arg_14_0.blinkSteps then
		local var_14_3 = arg_14_0.blinkSteps[arg_14_0.blinkStepIndex]

		arg_14_0.blinkStepIndex = arg_14_0.blinkStepIndex + 1

		scheduleEvent(function()
			arg_14_0:runBlinkStep()
		end, var_14_3)
	else
		scheduleEvent(function()
			arg_14_0:displayWinner()
		end, 500)
	end
end

function MapPhase.displayWinner(arg_17_0)
	local var_17_0 = arg_17_0.mapWindow:recursiveGetChildById("mapsGrid")

	for iter_17_0, iter_17_1 in pairs(var_17_0:getChildren()) do
		if iter_17_1.mapData.id == arg_17_0.winnerMap then
			iter_17_1:getParent():moveChildToIndex(iter_17_1, 3)
			iter_17_1:setBorderColor(arg_17_0.COLORS.BORDER_WINNER)
			g_effects.startBorderBlink(iter_17_1, arg_17_0.CONFIG.WINNER_BLINK_DURATION, arg_17_0.CONFIG.WINNER_BLINK_INTERVAL, arg_17_0.CONFIG.WINNER_BORDER_WIDTH)
			arg_17_0.timerLabel:setText(arg_17_0.TEXTS.WINNER_MAP_PREFIX .. MapData[arg_17_0.winnerMap].name)
			iter_17_1.mapImage:setImageSource(arg_17_0.PATHS.MAP_IMAGES .. MapData[arg_17_0.winnerMap].img)

			break
		end
	end

	local var_17_1 = arg_17_0.mapWindow:recursiveGetChildById("mapsGrid")

	for iter_17_2, iter_17_3 in pairs(var_17_1:getChildren()) do
		if iter_17_3.mapData.id ~= arg_17_0.winnerMap then
			local var_17_2 = MapData[iter_17_3.mapData.id].img .. "-banned"

			iter_17_3.mapImage:setImageSource(arg_17_0.PATHS.MAP_IMAGES .. var_17_2)
			iter_17_3:setBorderWidth(0)
		end
	end
end

function MapPhase.processBanMapEvent(arg_18_0)
	if not arg_18_0.mapWindow:isVisible() or arg_18_0.banMapTimer == 0 then
		return
	end

	arg_18_0.banMapTimer = math.max(0, arg_18_0.banMapTimer - 1)

	local var_18_0 = arg_18_0.banMapTimer > arg_18_0.CONFIG.TIMER_WARNING_THRESHOLD and arg_18_0.COLORS.TIMER_NORMAL or arg_18_0.COLORS.TIMER_WARNING

	arg_18_0.timerLabel:setText(string.format(arg_18_0.TEXTS.TIMER_FORMAT, arg_18_0.banMapTimer))
	arg_18_0.timerLabel:setColor(var_18_0)
end

function MapPhase.updateBanMapProgress(arg_19_0)
	if not arg_19_0.mapWindow:isVisible() then
		return
	end

	arg_19_0.banMapProgress = math.max(0, arg_19_0.banMapProgress - 0.1)

	local var_19_0 = arg_19_0.banMapProgress / arg_19_0.CONFIG.TIMER_DURATION * 100

	arg_19_0.timerProgress:setPercent(var_19_0)
end

function MapPhase.offline(arg_20_0)
	if arg_20_0.mapWindow then
		arg_20_0.mapWindow:destroy()
	end

	removeEvent(arg_20_0.banMapCycleEvent)
	removeEvent(arg_20_0.banMapProgressEvent)

	arg_20_0.mapWindow = nil
	arg_20_0.timerLabel = nil
	arg_20_0.timerProgress = nil
	arg_20_0.announceText = nil
	arg_20_0.hourglassIcon = nil
	arg_20_0.prestigeMaps = {}
	arg_20_0.availableMaps = {}
	arg_20_0.winnerMapIndex = 0
	arg_20_0.winnerMap = 0
	arg_20_0.canBanMap = false
	arg_20_0.banMapCycleEvent = nil
	arg_20_0.banMapProgressEvent = nil
	arg_20_0.blinkIndex = 0
	arg_20_0.blinkLastWidget = nil
	arg_20_0.blinkWinnerIndex = 0
	arg_20_0.blinkSteps = {}
	arg_20_0.blinkStepIndex = 1
	arg_20_0.banMapTimer = arg_20_0.CONFIG.TIMER_DURATION
	arg_20_0.banMapProgress = arg_20_0.CONFIG.TIMER_DURATION

	g_client.setInputLockWidget(nil)
end

function MapPhase.reset(arg_21_0)
	if arg_21_0.mapWindow then
		g_effects.fadeOut(arg_21_0.mapWindow, arg_21_0.CONFIG.FADE_OUT_DURATION)
	end

	removeEvent(arg_21_0.banMapCycleEvent)
	removeEvent(arg_21_0.banMapProgressEvent)
	scheduleEvent(function()
		if arg_21_0.mapWindow then
			arg_21_0.mapWindow:destroy()
		end

		arg_21_0.mapWindow = nil
		arg_21_0.timerLabel = nil
		arg_21_0.timerProgress = nil
		arg_21_0.announceText = nil
		arg_21_0.hourglassIcon = nil
		arg_21_0.prestigeMaps = {}
		arg_21_0.availableMaps = {}
		arg_21_0.winnerMapIndex = 0
		arg_21_0.winnerMap = 0
		arg_21_0.canBanMap = false
		arg_21_0.banMapCycleEvent = nil
		arg_21_0.banMapProgressEvent = nil
		arg_21_0.blinkIndex = 0
		arg_21_0.blinkLastWidget = nil
		arg_21_0.blinkWinnerIndex = 0
		arg_21_0.blinkSteps = {}
		arg_21_0.blinkStepIndex = 1
		arg_21_0.banMapTimer = arg_21_0.CONFIG.TIMER_DURATION
		arg_21_0.banMapProgress = arg_21_0.CONFIG.TIMER_DURATION

		g_client.setInputLockWidget(nil)
	end, arg_21_0.CONFIG.CLEANUP_DELAY)
end
