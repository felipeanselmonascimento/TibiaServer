local var_0_0 = {}

function g_game.onTextMessage(arg_1_0, arg_1_1)
	if arg_1_0 == 40 then
		local var_1_0 = g_game.getLocalPlayer()

		if var_1_0 and var_1_0:isInMarket() and g_ui.getCustomInputWidget() == modules.game_tibia_market.marketWindow then
			scheduleEvent(function()
				modules.game_tibia_market.marketWindow:hide()
			end, 50)
			displayInfoBox(tr("Market Message"), arg_1_1, function()
				modules.game_tibia_market.marketWindow:show()
			end)
		end

		return
	end

	local var_1_1 = ""

	if arg_1_0 == 0 then
		var_1_1 = " (MessageModes.None)"
	end

	local var_1_2 = var_0_0[arg_1_0]

	if not var_1_2 or #var_1_2 == 0 then
		perror(string.format("Unhandled onTextMessage message mode %i: %s |%s", arg_1_0, arg_1_1, var_1_1))

		return
	end

	for iter_1_0, iter_1_1 in pairs(var_1_2) do
		iter_1_1(arg_1_0, arg_1_1)
	end
end

function registerMessageMode(arg_4_0, arg_4_1)
	if not var_0_0[arg_4_0] then
		var_0_0[arg_4_0] = {}
	end

	table.insert(var_0_0[arg_4_0], arg_4_1)

	return true
end

function unregisterMessageMode(arg_5_0, arg_5_1)
	if not var_0_0[arg_5_0] then
		return false
	end

	return table.removevalue(var_0_0[arg_5_0], arg_5_1)
end
