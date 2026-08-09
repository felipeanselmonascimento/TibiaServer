local var_0_0 = {
	currentWorld = -1,
	highscoreType = 0,
	currentVocationId = 255,
	currentTotalPages = 1,
	currentPage = 1,
	currentType = 0,
	highscores = {}
}
local var_0_1 = false

local function var_0_2()
	if var_0_1 then
		return
	end

	local var_1_0 = cakeHighscore:recursiveGetChildById("worldBox")

	var_1_0:clearOptions()
	var_1_0:addOption(tr("All"), 255)

	local var_1_1 = modules.client_login.Worlds

	if var_1_1 then
		local var_1_2 = {}

		for iter_1_0, iter_1_1 in pairs(var_1_1.list) do
			if iter_1_1:getName() ~= "Neutral" then
				table.insert(var_1_2, iter_1_1)
			end
		end

		table.sort(var_1_2, function(arg_2_0, arg_2_1)
			return arg_2_0:getName() < arg_2_1:getName()
		end)

		for iter_1_2, iter_1_3 in ipairs(var_1_2) do
			var_1_0:addOption(iter_1_3:getName(), iter_1_3:getId())
		end
	end

	var_1_0:setCurrentOption("All", true)

	var_0_1 = true
end

function init()
	cakeHighscore = g_ui.displayUI("cake_highscore")

	cakeHighscore:hide()
	connect(g_game, {
		onGameEnd = hide,
		onCakeHighscores = onCakeHighscores
	})
end

function terminate()
	return
end

function show()
	cakeHighscore:show(true)
	cakeHighscore:raise()
	cakeHighscore:focus()
	g_ui.setInputLockWidget(cakeHighscore)
end

function hide()
	g_ui.setInputLockWidget(nil)
	cakeHighscore:hide()
end

function onCakeHighscores(arg_7_0, arg_7_1, arg_7_2, arg_7_3, arg_7_4)
	var_0_0.highscoreType = 0
	var_0_0.currentType = arg_7_1
	var_0_0.currentPage = arg_7_2
	var_0_0.currentTotalPages = arg_7_3
	var_0_0.highscores = arg_7_4

	local var_7_0 = cakeHighscore:recursiveGetChildById("rankList")

	var_7_0:destroyChildren()
	cakeHighscore:recursiveGetChildById("page"):setText(string.format("%d / %d", var_0_0.currentPage, var_0_0.currentTotalPages))

	for iter_7_0, iter_7_1 in ipairs(var_0_0.highscores) do
		local var_7_1 = g_ui.createWidget("CakeRankWidget", var_7_0)

		var_7_1:recursiveGetChildById("rankPosition"):setText(tostring(iter_7_1.rank))
		var_7_1:recursiveGetChildById("dodges"):setText(tostring(iter_7_1.dodges))
		var_7_1:recursiveGetChildById("name"):setText(iter_7_1.name)
		var_7_1:recursiveGetChildById("level"):setText(tostring(iter_7_1.level))
		var_7_1:recursiveGetChildById("vocation"):setText(tostring(iter_7_1.vocation))
		var_7_1:recursiveGetChildById("world"):setText(tostring(iter_7_1.worldName))
		var_7_1:setBackgroundColor(iter_7_0 % 2 == 0 and "#414141" or "#484848")
	end

	if not cakeHighscore:isVisible() then
		var_0_2()
		cakeHighscore:recursiveGetChildById("worldBox"):setCurrentOption("All")
		cakeHighscore:recursiveGetChildById("typeBox"):setCurrentOption("Today", true)
		cakeHighscore:recursiveGetChildById("vocationBox"):setCurrentOption("All")
		show()
	end
end

function updateWorldBox(arg_8_0)
	var_0_0.currentWorld = arg_8_0:getCurrentOption().data
end

function updateTypeBox(arg_9_0)
	var_0_0.currentType = arg_9_0:getCurrentOption().data
end

function updateVocationBox(arg_10_0)
	var_0_0.currentVocationId = arg_10_0:getCurrentOption().data
end

function showOwnRank()
	var_0_0.showOwnRank = true

	onSubmit()

	var_0_0.showOwnRank = false
end

function onSubmit()
	g_game.requestCakeHighscores(var_0_0.highscoreType, var_0_0.currentWorld, var_0_0.currentType, var_0_0.currentPage, var_0_0.currentVocationId, var_0_0.showOwnRank)
end

function managePages(arg_13_0)
	if arg_13_0 == cakeHighscore:recursiveGetChildById("nextButton") then
		if var_0_0.currentPage < var_0_0.currentTotalPages then
			var_0_0.currentPage = var_0_0.currentPage + 1

			onSubmit()
		end
	elseif arg_13_0 == cakeHighscore:recursiveGetChildById("prevButton") then
		if var_0_0.currentPage > 1 then
			var_0_0.currentPage = var_0_0.currentPage - 1

			onSubmit()
		end
	elseif arg_13_0 == cakeHighscore:recursiveGetChildById("first") then
		if var_0_0.currentPage ~= 1 then
			var_0_0.currentPage = 1

			onSubmit()
		end
	elseif arg_13_0 == cakeHighscore:recursiveGetChildById("last") and var_0_0.currentPage ~= var_0_0.currentTotalPages then
		var_0_0.currentPage = var_0_0.currentTotalPages

		onSubmit()
	end
end
