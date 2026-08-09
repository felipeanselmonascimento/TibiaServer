worldTransfer = nil
worldTransferStep1 = nil
worldTransferStep2 = nil
worldTransferVar = {}
worldTransferVar.transactionId = 0
worldTransferVar.productType = 0
worldTransferVar.worlds = {}
worldTransferVar.hasRedSkull = false
worldTransferVar.hasBlackSkull = false
worldTransferVar.hasGuild = false
worldTransferVar.hasHouse = false
worldTransferVar.hasMarketCoin = false

function init()
	worldTransfer = g_ui.displayUI("worldTransfer")

	hide()

	worldTransferStep1 = worldTransfer:recursiveGetChildById("stepOne")
	worldTransferStep2 = worldTransfer:recursiveGetChildById("stepTwo")

	connect(g_game, {
		onGameEnd = onGameEnd
	})
end

function terminate()
	if worldTransfer then
		worldTransfer:destroy()

		worldTransfer = nil
	end

	disconnect(g_game, {
		onGameEnd = onGameEnd
	})
end

function toggle()
	if worldTransfer:isVisible() then
		hide()
	else
		show()
	end
end

function onGameEnd()
	hide()
end

function hide()
	worldTransfer:hide()
	g_client.setInputLockWidget(nil)
end

function closeTranfer()
	hide()
	g_client.setInputLockWidget(nil)
	modules.game_store.showStoreWindow()
end

function show()
	worldTransfer:show()
	g_client.setInputLockWidget(worldTransfer)
end

function configure(arg_8_0, arg_8_1, arg_8_2)
	show()
	worldTransfer:setSize(tosize("450 340"))
	worldTransferStep1:setVisible(true)
	worldTransferStep2:setVisible(false)
	worldTransfer:setText(tr("Set Up a Character World Transfer - Step 1 of 2"))

	worldTransferVar.transactionId = arg_8_0
	worldTransferVar.productType = arg_8_1
	worldTransferVar.data = arg_8_2

	local var_8_0 = g_game.getLocalPlayer()
	local var_8_1 = {
		[0] = "Open PvP",
		"Optional PvP",
		"Open PvP",
		"Retro-PvP"
	}

	worldTransferStep1:recursiveGetChildById("characterName"):setText(var_8_0 and var_8_0:getName() or "")
	worldTransferStep1:recursiveGetChildById("checkRed"):setImageSource("/images/store/icon-" .. (worldTransferVar.data.hasRedSkull and "no" or "yes"))
	worldTransferStep1:recursiveGetChildById("checkBlack"):setImageSource("/images/store/icon-" .. (worldTransferVar.data.hasBlackSkull and "no" or "yes"))
	worldTransferStep1:recursiveGetChildById("checkGuildLeader"):setImageSource("/images/store/icon-" .. (worldTransferVar.data.hasGuild and "no" or "yes"))
	worldTransferStep1:recursiveGetChildById("checkHouse"):setImageSource("/images/store/icon-" .. (worldTransferVar.data.hasHouse and "no" or "yes"))
	worldTransferStep1:recursiveGetChildById("checkTC"):setImageSource("/images/store/icon-" .. (worldTransferVar.data.hasMarketCoin and "no" or "yes"))
	worldTransferStep1:recursiveGetChildById("destinationLabel"):setText(string.format("%s (%s)", worldTransferVar.data.worldName, var_8_1[worldTransferVar.data.pvpType]))
	worldTransferStep1:recursiveGetChildById("cooldownLabel"):setRichText(string.format("This transfer has a [color=#ffffff]%s days[/color] of cooldown period.", worldTransferVar.data.transferCooldown))

	local var_8_2 = worldTransferStep1:recursiveGetChildById("priceLabel")
	local var_8_3 = "[img src='images/store/icon-rubinotcointransferable' offset='0 2' width='12' height='12']"

	if worldTransferVar.data.coinPrice == 0 then
		var_8_2:setRichText("This transfer is [color=#ffffff]Free[/color] of charge.")
	else
		var_8_2:setRichText(string.format("This transfer will debit [color=#ffffff]%s[/color] %s  of your balance.", formatMoney(worldTransferVar.data.coinPrice, "."), var_8_3))
	end

	local var_8_4 = worldTransferStep1:recursiveGetChildById("goldPriceLabel")
	local var_8_5 = "[img src='images/store/icon-goldcoin.png' offset='0 4' width='9' height='9']"

	var_8_4:setRichText(string.format("This transfer will debit [color=#ffffff]%s[/color] %s  of your bank balance.", formatMoney(worldTransferVar.data.goldPrice, "."), var_8_5))
	var_8_4:setVisible(worldTransferVar.data.goldPrice > 0)

	local var_8_6 = not worldTransferVar.data.hasRedSkull and not worldTransferVar.data.hasBlackSkull and not worldTransferVar.data.hasGuild and not worldTransferVar.data.hasHouse and not worldTransferVar.data.hasMarketCoin

	worldTransferStep1:recursiveGetChildById("buttonNext"):setEnabled(var_8_6)

	worldTransferStep1:recursiveGetChildById("buttonNext").onClick = function()
		setupWorldTransferTwo()
	end
end

function setupWorldTransferTwo()
	worldTransferStep1:setVisible(false)
	worldTransferStep2:setVisible(true)
	worldTransfer:setSize(tosize("450 430"))
	worldTransfer:setText(tr("Set Up a Character World Transfer - Step 2 of 2"))

	local var_10_0 = g_game.getLocalPlayer()

	worldTransferStep2:recursiveGetChildById("characterName"):setText(var_10_0 and var_10_0:getName() or "")
	worldTransferStep2:recursiveGetChildById("worldName"):setText(worldTransferVar.data.worldName)

	worldTransferStep2:recursiveGetChildById("backNext").onClick = function()
		configure(worldTransferVar.transactionId, worldTransferVar.productType, worldTransferVar.data)
	end
	worldTransferStep2:recursiveGetChildById("buttonNext").onClick = function()
		g_game.buyStoreOffer(worldTransferVar.transactionId, worldTransferVar.productType, worldTransferVar.data.worldName)
		closeTranfer()
	end
end

function setUpdateTerms(arg_13_0)
	worldTransferStep2:recursiveGetChildById("buttonNext"):setEnabled(arg_13_0)
end

function openWiki()
	g_platform.openUrl("https://wiki.rubinot.com/pt-BR/world-transfer")
end
