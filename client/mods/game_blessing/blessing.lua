blessingWindow = nil

local var_0_0 = {
	["16"] = "/images/game/blessings/blessings-icons_3",
	["32"] = "/images/game/blessings/blessings-icons_5",
	["8"] = "/images/game/blessings/blessings-icons_6",
	["64"] = "/images/game/blessings/blessings-icons_2",
	["4"] = "/images/game/blessings/blessings-icons_4",
	["128"] = "/images/game/blessings/blessings-icons_7",
	["2"] = "/images/game/blessings/blessings-icons_9",
	["256"] = "/images/game/blessings/blessings-icons_8"
}

function init()
	blessingWindow = g_ui.displayUI("blessing")
	historyWindow = g_ui.displayUI("history")

	blessingWindow:hide()
	historyWindow:hide()
	connect(g_game, {
		onGameEnd = offline,
		onBlessingDialog = onBlessingDialog
	})
end

function history()
	if blessingWindow:isVisible() then
		g_client.setInputLockWidget(nil)
		blessingWindow:hide()
		historyWindow:show()
		g_client.setInputLockWidget(historyWindow)
	else
		g_client.setInputLockWidget(nil)
		historyWindow:hide()
		blessingWindow:show()
		g_client.setInputLockWidget(blessingWindow)
	end
end

function terminate()
	disconnect(g_game, {
		onGameEnd = offline
	})
	blessingWindow:destroy()
end

function show()
	g_game.requestBlessings()
end

function closeBlessing()
	blessingWindow:hide()
	g_client.setInputLockWidget(nil)
end

function closeBlessHistory()
	historyWindow:hide()
	g_client.setInputLockWidget(nil)
end

function offline()
	blessingWindow:hide()
	g_client.setInputLockWidget(nil)
end

function onBlessingDialog(arg_8_0, arg_8_1, arg_8_2, arg_8_3, arg_8_4, arg_8_5, arg_8_6, arg_8_7, arg_8_8, arg_8_9, arg_8_10)
	blessingWindow:show(true)
	blessingWindow:focus()
	g_client.setInputLockWidget(blessingWindow)
	blessingWindow.miniWindowBlessing.blessings:destroyChildren()

	for iter_8_0, iter_8_1 in pairs(arg_8_0) do
		local var_8_0 = g_ui.createWidget("BlessingWidget", blessingWindow.miniWindowBlessing.blessings)

		var_8_0.containerImage.image:setImageSource(var_0_0[tostring(iter_8_1[1])])
		var_8_0.containerCount:setText(string.format("%d (0)", iter_8_1[2]))

		if iter_8_1[2] < 1 then
			var_8_0.containerCount:setVisible(false)
			var_8_0.storeButton:setVisible(true)
		end
	end

	blessingWindow.miniWindowPromotion.label:setRichText("\nYour character is promoted and your account has Premium\nstatus. As a result, your XP loss is reduced by [color=\"#f75f5f\"]" .. arg_8_2 .. "%[/color]")

	local var_8_1 = "- Depending on the fair fight rules, you will lose between [color=#f75f5f]" .. arg_8_3 .. "%[/color] and [color=#f75f5f]" .. arg_8_4 .. "%[/color] less XP and skill points upon your next PvP death.\n- You will lose " .. "[color=#f75f5f]" .. arg_8_3 .. "%[/color] less XP and skill points upon you next PvP death.\n- You will lose [color=#f75f5f]" .. arg_8_5 .. "%[/color] less XP and skill points upon you next PvE death.\n- There is a " .. "[color=#f75f5f]" .. arg_8_6 .. "%[/color] chance that you will lose your equipped container on your next\n  death.\n- There is a [color=#f75f5f]" .. arg_8_6 .. "%[/color] chance that you will lose items upon your next death."

	blessingWindow.miniWindowInfo.label:setRichText(var_8_1)
end
