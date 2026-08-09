local var_0_0 = {
	currentPage = 1,
	currentType = 0,
	currentWorld = -1,
	currentVocationId = 255,
	currentTotalPages = 1,
	highscores = {}
}

local function var_0_1(arg_1_0)
	local var_1_0 = math.floor(arg_1_0 / 60000)
	local var_1_1 = math.floor(arg_1_0 % 60000 / 1000)
	local var_1_2 = math.floor(arg_1_0 % 1000)

	return string.format("%02d:%02d", var_1_0, var_1_1), string.format(".%03d", var_1_2)
end

local var_0_2 = false

local function var_0_3()
	if var_0_2 then
		return
	end

	local var_2_0 = mazeHighscore:recursiveGetChildById("worldBox")

	var_2_0:clearOptions()
	var_2_0:addOption(tr("All"), 255)

	local var_2_1 = modules.client_login.Worlds

	if var_2_1 then
		local var_2_2 = {}

		for iter_2_0, iter_2_1 in pairs(var_2_1.list) do
			if iter_2_1:getName() ~= "Neutral" then
				table.insert(var_2_2, iter_2_1)
			end
		end

		table.sort(var_2_2, function(arg_3_0, arg_3_1)
			return arg_3_0:getName() < arg_3_1:getName()
		end)

		for iter_2_2, iter_2_3 in ipairs(var_2_2) do
			var_2_0:addOption(iter_2_3:getName(), iter_2_3:getId())
		end
	end

	var_2_0:setCurrentOption("All", true)

	var_0_2 = true
end

function init()
	mazeHighscore = g_ui.displayUI("maze_highscore")

	mazeHighscore:hide()
	connect(g_game, {
		onGameEnd = hide,
		onMazeHighscores = onMazeHighscores
	})
end

function terminate()
	return
end

function show()
	mazeHighscore:show(true)
	mazeHighscore:raise()
	mazeHighscore:focus()
	g_ui.setInputLockWidget(mazeHighscore)
end

function hide()
	g_ui.setInputLockWidget(nil)
	mazeHighscore:hide()
end

function onMazeHighscores(arg_8_0, arg_8_1, arg_8_2, arg_8_3, arg_8_4)
	var_0_0.currentType = arg_8_1
	var_0_0.currentPage = arg_8_2
	var_0_0.currentTotalPages = arg_8_3
	var_0_0.highscores = arg_8_4

	local var_8_0 = mazeHighscore:recursiveGetChildById("rankList")

	var_8_0:destroyChildren()
	mazeHighscore:recursiveGetChildById("page"):setText(string.format("%d / %d", var_0_0.currentPage, var_0_0.currentTotalPages))

	for iter_8_0, iter_8_1 in ipairs(var_0_0.highscores) do
		local var_8_1 = g_ui.createWidget("MazeRankWidget", var_8_0)

		var_8_1:recursiveGetChildById("rankPosition"):setText(tostring(iter_8_1.rank))

		local var_8_2, var_8_3 = var_0_1(iter_8_1.time)

		var_8_1:recursiveGetChildById("time"):setText(var_8_2)
		var_8_1:recursiveGetChildById("milliseconds"):setText(var_8_3)
		var_8_1:recursiveGetChildById("name"):setText(iter_8_1.name)
		var_8_1:recursiveGetChildById("level"):setText(tostring(iter_8_1.level))
		var_8_1:recursiveGetChildById("vocation"):setText(tostring(iter_8_1.vocation))
		var_8_1:recursiveGetChildById("world"):setText(tostring(iter_8_1.worldName))
		var_8_1:setBackgroundColor(iter_8_0 % 2 == 0 and "#414141" or "#484848")
	end

	if not mazeHighscore:isVisible() then
		var_0_3()
		mazeHighscore:recursiveGetChildById("worldBox"):setCurrentOption("All")
		mazeHighscore:recursiveGetChildById("typeBox"):setCurrentOption("Today", true)
		mazeHighscore:recursiveGetChildById("vocationBox"):setCurrentOption("All")
		show()
	end
end

function updateWorldBox(arg_9_0)
	var_0_0.currentWorld = arg_9_0:getCurrentOption().data
end

function updateTypeBox(arg_10_0)
	var_0_0.currentType = arg_10_0:getCurrentOption().data
end

function updateVocationBox(arg_11_0)
	var_0_0.currentVocationId = arg_11_0:getCurrentOption().data
end

function showOwnRank()
	var_0_0.showOwnRank = true

	onSubmit()

	var_0_0.showOwnRank = false
end

function onSubmit()
	g_game.requestMazeHighscores(var_0_0.currentWorld, var_0_0.currentType, var_0_0.currentPage, var_0_0.currentVocationId, var_0_0.showOwnRank)
end

function managePages(arg_14_0)
	if arg_14_0 == mazeHighscore:recursiveGetChildById("nextButton") then
		if var_0_0.currentPage < var_0_0.currentTotalPages then
			var_0_0.currentPage = var_0_0.currentPage + 1

			onSubmit()
		end
	elseif arg_14_0 == mazeHighscore:recursiveGetChildById("prevButton") then
		if var_0_0.currentPage > 1 then
			var_0_0.currentPage = var_0_0.currentPage - 1

			onSubmit()
		end
	elseif arg_14_0 == mazeHighscore:recursiveGetChildById("first") then
		if var_0_0.currentPage ~= 1 then
			var_0_0.currentPage = 1

			onSubmit()
		end
	elseif arg_14_0 == mazeHighscore:recursiveGetChildById("last") and var_0_0.currentPage ~= var_0_0.currentTotalPages then
		var_0_0.currentPage = var_0_0.currentTotalPages

		onSubmit()
	end
end
