if not RouletteProgress then
	RouletteProgress = {}
	RouletteProgress.__index = RouletteProgress
	RouletteProgress.window = nil
	RouletteProgress.rewards = {}
	RouletteProgress.wastedCount = 0
end

function init()
	RouletteProgress.window = g_ui.displayUI("roulette_progress")

	RouletteProgress.window:hide()
	connect(g_game, {
		onRouletteRewardData = RouletteProgress.onRecvData,
		onOpenRouletteRewardData = show
	})
end

function terminate()
	if RouletteProgress.window then
		RouletteProgress.window:destroy()

		RouletteProgress.window = nil
	end

	disconnect(g_game, {
		onRouletteRewardData = RouletteProgress.onRecvData,
		onOpenRouletteRewardData = show
	})
end

function online()
	hide()
end

function offline()
	hide()
end

function show()
	RouletteProgress.window:show(true)
	RouletteProgress.window:raise()
	RouletteProgress.window:focus()
	g_client.setInputLockWidget(RouletteProgress.window)
end

function hide()
	RouletteProgress.window:hide()
	g_client.setInputLockWidget(nil)
end

function RouletteProgress.onRecvData(arg_7_0, arg_7_1)
	RouletteProgress.rewards = arg_7_1
	RouletteProgress.wastedCount = arg_7_0

	RouletteProgress:configureWindow()
end

function RouletteProgress.configureWindow(arg_8_0)
	if not arg_8_0.window:isVisible() then
		return
	end

	local var_8_0 = arg_8_0.window:recursiveGetChildById("rouletteProgress")
	local var_8_1 = arg_8_0.wastedCount % 100

	if var_8_1 == 0 and arg_8_0.wastedCount > 0 then
		var_8_1 = 100
	end

	var_8_0:setPercent(var_8_1)
	var_8_0:setTooltip(string.format("Used roulette coins: %d", var_8_1))

	for iter_8_0, iter_8_1 in pairs(arg_8_0.rewards) do
		local var_8_2 = arg_8_0.window:recursiveGetChildById("rewardItem" .. iter_8_0 - 1)

		if not var_8_2 then
			break
		end

		var_8_2:setItemId(iter_8_1[2])
		var_8_2:setTooltip(string.format("x%d %s", iter_8_1[4], string.capitalize(iter_8_1[3])))

		local var_8_3 = var_8_2:getChildById("coverItem" .. iter_8_0 - 1)
		local var_8_4 = var_8_1 >= iter_8_1[1]

		var_8_3:setImageSource(string.format("/images/ui/%s", var_8_4 and "ditherpattern-check" or "ditherpattern"))
	end
end
