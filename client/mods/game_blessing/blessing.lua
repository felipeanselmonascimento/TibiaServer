blessingWindow = nil
historyWindow = nil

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
		onUpdateBlessDialog = onUpdateBlessDialog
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
		onGameEnd = offline,
		onUpdateBlessDialog = onUpdateBlessDialog
	})
	blessingWindow:destroy()
	historyWindow:destroy()
end

function show()
	g_game.requestBless()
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
	historyWindow:hide()
	g_client.setInputLockWidget(nil)
end

-- a engine entrega o 0x9B como uma tabela s√≥ (BlessDialogData):
-- { totalBless, blesses = { {blessBitwise, playerBlessCount, store}... }, premium,
--   promotion, pvpMinXpLoss, pvpMaxXpLoss, pveExpLoss, equipPvpLoss, equipPveLoss,
--   skull, aol, logs = { {timestamp, colorMessage, historyMessage}... } }
function onUpdateBlessDialog(arg_8_0)
	blessingWindow:show(true)
	blessingWindow:focus()
	g_client.setInputLockWidget(blessingWindow)
	blessingWindow.miniWindowBlessing.blessings:destroyChildren()

	for iter_8_0, iter_8_1 in ipairs(arg_8_0.blesses) do
		local var_8_0 = g_ui.createWidget("BlessingWidget", blessingWindow.miniWindowBlessing.blessings)
		local var_8_1 = var_0_0[tostring(iter_8_1.blessBitwise)]

		if var_8_1 then
			var_8_0.containerImage.image:setImageSource(var_8_1)
		end

		var_8_0.containerCount:setText(string.format("%d (%d)", iter_8_1.playerBlessCount, iter_8_1.store))

		if iter_8_1.playerBlessCount < 1 then
			var_8_0.containerCount:setVisible(false)
			var_8_0.storeButton:setVisible(true)
		end
	end

	-- o client do RubinOT mostra o byte de promocao (30) direto, sem olhar o
	-- isPromoted — la ate char sem promotion ve "reduced by 30%"; espelhado aqui
	blessingWindow.miniWindowPromotion.label:setRichText("\nYour character is promoted and your account has Premium\nstatus. As a result, your XP loss is reduced by [color=\"#f75f5f\"]" .. arg_8_0.promotion .. "%[/color]")

	local var_8_3 = "- Depending on the fair fight rules, you will lose between [color=#f75f5f]" .. arg_8_0.pvpMinXpLoss .. "%[/color] and [color=#f75f5f]" .. arg_8_0.pvpMaxXpLoss .. "%[/color] less XP and skill points upon your next PvP death.\n- You will lose " .. "[color=#f75f5f]" .. arg_8_0.pvpMinXpLoss .. "%[/color] less XP and skill points upon you next PvP death.\n- You will lose [color=#f75f5f]" .. arg_8_0.pveExpLoss .. "%[/color] less XP and skill points upon you next PvE death.\n- There is a " .. "[color=#f75f5f]" .. arg_8_0.equipPvpLoss .. "%[/color] chance that you will lose your equipped container on your next\n  death.\n- There is a [color=#f75f5f]" .. arg_8_0.equipPveLoss .. "%[/color] chance that you will lose items upon your next death."

	blessingWindow.miniWindowInfo.label:setRichText(var_8_3)

	local var_8_4 = historyWindow.miniWindowBlessing.historyList

	var_8_4:destroyChildren()

	for iter_8_2, iter_8_3 in ipairs(arg_8_0.logs) do
		local var_8_5 = g_ui.createWidget("BlessingHistoryEntry", var_8_4)

		var_8_5.date:setText(os.date("%d.%m.%Y", iter_8_3.timestamp))
		var_8_5.event:setText(iter_8_3.historyMessage)
	end
end
