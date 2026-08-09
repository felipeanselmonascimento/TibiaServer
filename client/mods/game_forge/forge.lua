forgeWindow = nil
fusionMenu = nil
transferMenu = nil
conversionMenu = nil
historyMenu = nil
resultWindow = nil
selectedItemFusionRadio = nil
selectedConvergenceFusionRadio = nil
selectedItemFusionConvectionRadio = nil

function init()
	forgeWindow = g_ui.displayUI("forge")
	mainPanel = forgeWindow:getChildById("contentPanel")
	fusionMenu = g_ui.loadUI("styles/fusion", mainPanel)

	fusionMenu:hide()

	transferMenu = g_ui.loadUI("styles/transfer", mainPanel)

	transferMenu:hide()

	conversionMenu = g_ui.loadUI("styles/conversion", mainPanel)

	conversionMenu:hide()

	historyMenu = g_ui.loadUI("styles/history", mainPanel)

	historyMenu:hide()

	resultWindow = g_ui.displayUI("styles/result")

	resultWindow:hide()
	loadMenu("fusionMenu")
	hideForge()
	connect(g_game, {
		onForgeInit = ForgeSystem.init,
		onForgeData = ForgeSystem.onForgeData,
		onForgeFusion = ForgeSystem.onForgeFusion,
		onForgeTransfer = ForgeSystem.onForgeTransfer,
		onForgeHistory = ForgeSystem.onForgeHistory,
		onResourceBalance = onResourceBalance,
		onGameEnd = offlineForge
	})
end

function terminate()
	if forgeWindow then
		forgeWindow:destroy()

		forgeWindow = nil
	end

	if resultWindow then
		resultWindow:destroy()

		resultWindow = nil
	end

	disconnect(g_game, {
		onForgeInit = ForgeSystem.init,
		onForgeData = ForgeSystem.onForgeData,
		onForgeFusion = ForgeSystem.onForgeFusion,
		onForgeTransfer = ForgeSystem.onForgeTransfer,
		onForgeHistory = ForgeSystem.onForgeHistory,
		onResourceBalance = onResourceBalance,
		onGameEnd = offlineForge
	})
end

function toggle()
	ForgeSystem.fusionData = {}
	ForgeSystem.fusionConvergenceData = {}
	ForgeSystem.transferData = {}
	ForgeSystem.transferConvergenceData = {}

	if forgeWindow:isVisible() then
		forgeWindow:hide()
		g_client.setInputLockWidget(nil)
	else
		forgeWindow:show(true)
		g_client.setInputLockWidget(forgeWindow)

		ForgeSystem.sideButton = true

		loadMenu("conversionMenu")
		forgeWindow:raise()
		forgeWindow:focus()
	end
end

function hideForge()
	forgeWindow:hide()
	g_client.setInputLockWidget(nil)
end

function show()
	if not forgeWindow:isVisible() then
		forgeWindow:show(true)
		forgeWindow:raise()
		forgeWindow:focus()
		loadMenu("fusionMenu")
	end

	g_client.setInputLockWidget(forgeWindow)

	local var_5_0 = g_game.getLocalPlayer()

	if not var_5_0 then
		return
	end

	forgeWindow.sliversPanel.slivers:setText(var_5_0:getResourceValue(ResourceForgeSlivers))
	forgeWindow.exaltedcorePanel.exaltedcore:setText(var_5_0:getResourceValue(ResourceForgeExaltedCore))
	forgeWindow.dustPanel.dust:setText(var_5_0:getResourceValue(ResourceForgeDust) .. "/" .. ForgeSystem.maxPlayerDust)
	forgeWindow.moneyPanel.gold:setText(formatMoney(var_5_0:getResourceValue(ResourceBank) + var_5_0:getResourceValue(ResourceInventary), ","))
end

function loadMenu(arg_6_0)
	if fusionMenu:isVisible() then
		fusionMenu:hide()
	end

	if transferMenu:isVisible() then
		transferMenu:hide()
	end

	if conversionMenu:isVisible() then
		conversionMenu:hide()
	end

	if historyMenu:isVisible() then
		historyMenu:hide()
	end

	g_game.doThing(false)
	g_game.requestResource(ResourceBank)
	g_game.requestResource(ResourceInventary)
	g_game.requestResource(ResourceForgeDust)
	g_game.requestResource(ResourceForgeSlivers)
	g_game.requestResource(ResourceForgeExaltedCore)
	g_game.doThing(false)

	local var_6_0 = forgeWindow.panelButtons:getChildById("fusionButton")
	local var_6_1 = forgeWindow.panelButtons:getChildById("transferButton")
	local var_6_2 = forgeWindow.panelButtons:getChildById("conversionButton")
	local var_6_3 = forgeWindow.panelButtons:getChildById("historyButton")

	var_6_1:setChecked(false)
	var_6_2:setChecked(false)
	var_6_3:setChecked(false)
	var_6_0:setChecked(false)

	if arg_6_0 == "fusionMenu" then
		fusionMenu:show(true)
		ForgeSystem.updateFusion()
		var_6_0:setChecked(true)
	elseif arg_6_0 == "transferMenu" then
		transferMenu:show(true)
		ForgeSystem.updateTransfer()
		var_6_1:setChecked(true)
	elseif arg_6_0 == "conversionMenu" then
		conversionMenu:show(true)
		ForgeSystem.updateConversion()
		var_6_2:setChecked(true)
	elseif arg_6_0 == "historyMenu" then
		historyMenu:show(true)
		var_6_3:setChecked(true)
		g_game.requestForgeHistory()
	end

	local var_6_4 = g_game.getLocalPlayer()

	if not var_6_4 then
		return
	end

	forgeWindow.sliversPanel.slivers:setText(var_6_4:getResourceValue(ResourceForgeSlivers))
	forgeWindow.exaltedcorePanel.exaltedcore:setText(var_6_4:getResourceValue(ResourceForgeExaltedCore))
	forgeWindow.dustPanel.dust:setText(var_6_4:getResourceValue(ResourceForgeDust) .. "/" .. ForgeSystem.maxPlayerDust)
	forgeWindow.moneyPanel.gold:setText(formatMoney(var_6_4:getResourceValue(ResourceBank) + var_6_4:getResourceValue(ResourceInventary), ","))
end

function offlineForge()
	forgeWindow:hide()
	resultWindow:hide()
	g_client.setInputLockWidget(nil)
	ForgeSystem.clearFusion()
	ForgeSystem.clearTransfer()

	ForgeSystem.fusionData = {}
	ForgeSystem.fusionConvergenceData = {}
	ForgeSystem.transferData = {}
	ForgeSystem.transferConvergenceData = {}
end

function onResourceBalance(arg_8_0, arg_8_1)
	local var_8_0 = g_game.getLocalPlayer()

	if not var_8_0 then
		return
	end

	if table.contains({
		ResourceBank,
		ResourceInventary,
		ResourceForgeDust,
		ResourceForgeSlivers,
		ResourceForgeExaltedCore
	}, arg_8_0) then
		forgeWindow.sliversPanel.slivers:setText(var_8_0:getResourceValue(ResourceForgeSlivers))
		forgeWindow.exaltedcorePanel.exaltedcore:setText(var_8_0:getResourceValue(ResourceForgeExaltedCore))
		forgeWindow.dustPanel.dust:setText(var_8_0:getResourceValue(ResourceForgeDust) .. "/" .. ForgeSystem.maxPlayerDust)
		forgeWindow.moneyPanel.gold:setText(formatMoney(var_8_0:getResourceValue(ResourceBank) + var_8_0:getResourceValue(ResourceInventary), ","))
		ForgeSystem.checkFusionButton()
		ForgeSystem.updateConversion()
	end
end
