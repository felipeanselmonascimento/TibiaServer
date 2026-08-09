local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5 = {
	optionalPvpCheck = 1,
	openPvpCheck = 0,
	retroHardcorePvpCheck = 4,
	retroOpenPvpCheck = 3,
	hardcorePvpCheck = 2
}

function init()
	var_0_0 = g_ui.displayUI("highscores")

	var_0_0:hide()
	connect(g_game, {
		onGameEnd = offline,
		onHighscores = onHighscores
	})
	initInterface()
end

function terminate()
	disconnect(g_game, {
		onGameEnd = offline,
		onHighscores = onHighscores
	})

	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end
end

function hide()
	var_0_0:hide()
	g_client.setInputLockWidget(nil)
	modules.game_sidebuttons.setButtonVisible("highscoresDialog", false)
end

function show()
	var_0_0:show(true)
	var_0_0:focus()
	g_client.setInputLockWidget(var_0_0)
	modules.game_sidebuttons.setButtonVisible("highscoresDialog", true)
	g_game.highscore(0, 0, 4294967295, g_game.getWorldName(), 1, 20)
end

function offline()
	if modules.game_sidebuttons.isButtonVisible("highscoresDialog") then
		modules.game_sidebuttons.setButtonVisible("highscoresDialog", false)
	end

	hide()
end

function initInterface()
	var_0_4 = var_0_0.highscoreList
	var_0_1 = var_0_0.filters.gameworldbox
	var_0_2 = var_0_0.filters.vocationbox
	var_0_3 = var_0_0.filters.categorybox
end

local function var_0_6(arg_7_0)
	return math.floor(arg_7_0 / 60 / 60)
end

local function var_0_7(arg_8_0)
	return math.floor(arg_8_0 / 60)
end

local function var_0_8(arg_9_0)
	return arg_9_0 % 60
end

local function var_0_9(arg_10_0)
	local var_10_0 = var_0_6(arg_10_0)
	local var_10_1 = var_0_7(arg_10_0)
	local var_10_2 = var_0_8(arg_10_0)

	if var_10_1 > 59 then
		var_10_1 = var_10_1 - var_10_0 * 60
	end

	local var_10_3 = ""

	if var_10_0 > 0 then
		var_10_3 = var_10_3 .. " hours "
	end

	if var_10_1 > 0 then
		var_10_3 = var_10_3 .. var_10_1 .. " minutes"
	elseif var_10_2 > 0 then
		var_10_3 = var_10_2 .. " seconds"
	end

	return var_10_3
end

local function var_0_10(arg_11_0, arg_11_1)
	for iter_11_0, iter_11_1 in pairs(arg_11_0) do
		if iter_11_1 == arg_11_1 then
			return iter_11_0
		end
	end

	return 1
end

function onHighscores(arg_12_0, arg_12_1, arg_12_2, arg_12_3, arg_12_4, arg_12_5, arg_12_6, arg_12_7, arg_12_8, arg_12_9)
	var_0_1:clearOptions()
	var_0_1:addOption("All Game Worlds")

	for iter_12_0, iter_12_1 in pairs(arg_12_0) do
		var_0_1:addOption(iter_12_1)
	end

	var_0_1:setCurrentOption(arg_12_1, false)
	var_0_2:clearOptions()

	for iter_12_2, iter_12_3 in pairs(arg_12_2) do
		var_0_2:addOption(iter_12_3)
	end

	var_0_2:setCurrentOption(arg_12_2[arg_12_3], false)
	var_0_3:clearOptions()

	local var_12_0 = table.copy(arg_12_4)

	table.sort(var_12_0)

	for iter_12_4, iter_12_5 in pairs(var_12_0) do
		var_0_3:addOption(iter_12_5)
	end

	var_0_3:setCurrentOption(arg_12_4[arg_12_5], false)
	var_0_4:destroyChildren()

	for iter_12_6, iter_12_7 in pairs(arg_12_8) do
		local var_12_1 = g_ui.createWidget("ListHighscore", var_0_4)

		var_12_1.rank:setText(iter_12_7[1])
		var_12_1.rank:setColor("#c0c0c0")
		var_12_1.name:setText(iter_12_7[2])
		var_12_1.name:setColor("#c0c0c0")
		var_12_1.vocation:setText(g_game.getVocationName(iter_12_7[3]))
		var_12_1.vocation:setColor("#c0c0c0")
		var_12_1.gameworld:setText(short_text(iter_12_7[4], 8))
		var_12_1.gameworld:setColor("#c0c0c0")
		var_12_1.level:setText(iter_12_7[5])
		var_12_1.level:setColor("#c0c0c0")
		var_12_1:setBackgroundColor(iter_12_6 % 2 == 0 and "#484848" or "#414141")
		var_12_1.points:setText(comma_value(iter_12_7[7]))
		var_12_1.points:setColor("#c0c0c0")

		if iter_12_7[6] then
			var_12_1.rank:setColor("#60f860")
			var_12_1.name:setColor("#60f860")
			var_12_1.vocation:setColor("#60f860")
			var_12_1.gameworld:setColor("#60f860")
			var_12_1.points:setColor("#60f860")
		end
	end

	local var_12_2 = 20 - #var_0_4:getChildren()

	if var_12_2 > 0 then
		for iter_12_8 = 1, var_12_2 do
			g_ui.createWidget("ListHighscore", var_0_4):setBackgroundColor(iter_12_8 % 2 == 0 and "#484848" or "#414141")
		end
	end

	var_0_0.page:setText(string.format("%d / %d", arg_12_6, arg_12_7))
	var_0_0.page:setColor("#c0c0c0")
	var_0_0.lastUpdate:setText("Last Update: " .. var_0_9(os.time() - arg_12_9) .. " ago")
	var_0_0.lastUpdate:setColor("#909090")

	local var_12_3 = arg_12_1

	if var_12_3 == "All Game Worlds" then
		var_12_3 = ""
	end

	local var_12_4 = ""

	for iter_12_9, iter_12_10 in pairs(var_0_5) do
		local var_12_5 = var_0_0:recursiveGetChildById(iter_12_9)

		if var_12_5 and var_12_5:isChecked() then
			if var_12_4 ~= "" then
				var_12_4 = var_12_4 .. ","
			end

			var_12_4 = var_12_4 .. iter_12_10
		end
	end

	function var_0_0.showOwnRank.onClick()
		g_game.highscore(1, var_0_10(arg_12_4, var_0_3:getCurrentOption().text), var_0_10(arg_12_2, var_0_2:getCurrentOption().text), var_12_3, 1, 20, var_12_4)
	end

	function var_0_0.first.onClick()
		g_game.highscore(0, arg_12_5, arg_12_3, var_12_3, 1, 20, var_12_4)
	end

	function var_0_0.prevButton.onClick()
		g_game.highscore(0, arg_12_5, arg_12_3, var_12_3, math.max(1, arg_12_6 - 1), 20, var_12_4)
	end

	function var_0_0.nextButton.onClick()
		g_game.highscore(0, arg_12_5, arg_12_3, var_12_3, math.min(arg_12_7, arg_12_6 + 1), 20, var_12_4)
	end

	function var_0_0.last.onClick()
		g_game.highscore(0, arg_12_5, arg_12_3, var_12_3, arg_12_7, 20, var_12_4)
	end

	function var_0_0.filters.submit.onClick()
		local var_18_0 = var_0_1:getCurrentOption().text

		if var_18_0 == "All Game Worlds" then
			var_18_0 = ""
		end

		g_game.highscore(0, var_0_10(arg_12_4, var_0_3:getCurrentOption().text), var_0_10(arg_12_2, var_0_2:getCurrentOption().text), var_18_0, 1, 20, var_12_4)
	end
end
