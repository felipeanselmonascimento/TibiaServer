ForgeSystem = {}
ForgeSystem.__index = ForgeSystem
ForgeSystem.classPrice = {}
ForgeSystem.transferMap = {}
ForgeSystem.fusionPrices = {}
ForgeSystem.transferPrices = {}
ForgeSystem.baseMultipier = 0
ForgeSystem.slivers = 0
ForgeSystem.totalSlivers = 0
ForgeSystem.dustCost = 0
ForgeSystem.dustPrice = 0
ForgeSystem.maxDust = 0
ForgeSystem.dustFusion = 0
ForgeSystem.convergenceDustFusion = 0
ForgeSystem.dustTransfer = 0
ForgeSystem.convergenceDustTransfer = 0
ForgeSystem.success = 0
ForgeSystem.improveRateSuccess = 0
ForgeSystem.tierLoss = 0
ForgeSystem.inForgeFusion = false
ForgeSystem.fusionPrice = 0
ForgeSystem.exaltedCoreCount = 0
ForgeSystem.fusionTier = 0
ForgeSystem.fusionData = {}
ForgeSystem.fusionConvergenceData = {}
ForgeSystem.transferData = {}
ForgeSystem.transferConvergenceData = {}
ForgeSystem.maxPlayerDust = 100

function ForgeSystem.init(arg_1_0, arg_1_1, arg_1_2, arg_1_3, arg_1_4, arg_1_5, arg_1_6, arg_1_7, arg_1_8, arg_1_9, arg_1_10, arg_1_11, arg_1_12, arg_1_13, arg_1_14, arg_1_15, arg_1_16)
	ForgeSystem.classPrice = arg_1_0
	ForgeSystem.transferMap = arg_1_1
	ForgeSystem.fusionPrices = arg_1_2
	ForgeSystem.transferPrices = arg_1_3
	ForgeSystem.baseMultipier = arg_1_4
	ForgeSystem.slivers = arg_1_5
	ForgeSystem.totalSlivers = arg_1_6
	ForgeSystem.dustCost = arg_1_7
	ForgeSystem.dustPrice = arg_1_8
	ForgeSystem.maxPlayerDust = arg_1_8
	ForgeSystem.maxDust = arg_1_9
	ForgeSystem.dustFusion = arg_1_10
	ForgeSystem.convergenceDustFusion = arg_1_11
	ForgeSystem.dustTransfer = arg_1_12
	ForgeSystem.convergenceDustTransfer = arg_1_13
	ForgeSystem.success = arg_1_14
	ForgeSystem.improveRateSuccess = arg_1_15
	ForgeSystem.tierLoss = arg_1_16
	ForgeSystem.inForgeFusion = false

	fusionMenu.itemsFusion.dustPanel.item:setItemId(37160)
	fusionMenu.converFusion.convergencePanel.dustPanel.item:setItemId(37160)
	fusionMenu.converFusion.convergencePanel.dustCount.dustamount:setText(ForgeSystem.convergenceDustFusion)

	local var_1_0 = g_game.getLocalPlayer()

	fusionMenu.itemsFusion.dustCount.dustamount:setText(ForgeSystem.dustFusion)
	fusionMenu.itemsFusion.improveRateSuccessButton:setText("Improve to " .. ForgeSystem.success + ForgeSystem.improveRateSuccess .. "%")
	transferMenu.itemsFusion.itemPanel.item:setItemId(0)
	transferMenu.itemsFusion.itemPanel.item.questionMark:setVisible(true)
	transferMenu.itemsFusion.itemCount.value:setText("0 / 1")
	transferMenu.itemsFusion.dustCount.dustamount:setText("0")
	transferMenu.itemsFusion.dustCount.dustamount:setColor("#d33c3c")
	transferMenu.itemsFusion.dustPanel.item:setItemId(37160)
	transferMenu.itemsFusion.dustCount.dustamount:setText(ForgeSystem.dustTransfer)
	transferMenu.itemsFusion.dustCount.dustamount:setColor("#d33c3c")
	transferMenu.itemsFusion.exaltedPanel.item:setItemId(37110)
	transferMenu.itemsFusion.exaltedCount.amount:setText("???")
	transferMenu.itemsFusion.exaltedCount.amount:setColor("#d33c3c")
	transferMenu.converFusion.itemPanel.item:setItemId(0)
	transferMenu.converFusion.itemCount.value:setText("0 / 1")
	transferMenu.converFusion.dustCount.dustamount:setText("0")
	transferMenu.converFusion.dustCount.dustamount:setColor("#d33c3c")
	transferMenu.converFusion.dustPanel.item:setItemId(37160)
	transferMenu.converFusion.dustCount.dustamount:setText(ForgeSystem.convergenceDustTransfer)
	transferMenu.converFusion.dustCount.dustamount:setColor("#d33c3c")
	transferMenu.converFusion.exaltedPanel.item:setItemId(37110)
	transferMenu.converFusion.exaltedCount.amount:setText("???")
	transferMenu.converFusion.exaltedCount.amount:setColor("#d33c3c")
	conversionMenu.windowConvertDust.itemPanel.item:setItemId(37160)
	conversionMenu.windowConvertDust.itemCount.amount:setText(ForgeSystem.slivers * ForgeSystem.baseMultipier)
	conversionMenu.windowConvertDust.itemCount.amount:setColor("#d33c3c")
	conversionMenu.windowConvertDust.dustButton.item:setItemId(37109)
	conversionMenu.windowConvertDust.generateSlivers:setText("Generate " .. ForgeSystem.slivers)
	conversionMenu.windowConvertSlivers.itemPanel.item:setItemId(37109)
	conversionMenu.windowConvertSlivers.itemCount.amount:setText(ForgeSystem.totalSlivers)
	conversionMenu.windowConvertSlivers.itemCount.amount:setColor("#d33c3c")
	conversionMenu.windowConvertSlivers.sliverButton.item:setItemId(37110)

	local var_1_1 = 100 - ForgeSystem.dustCost + (ForgeSystem.maxPlayerDust - 100)

	conversionMenu.windowIncreaseDustLimit.itemPanel.item:setItemId(37160)
	conversionMenu.windowIncreaseDustLimit.itemCount.amount:setText(var_1_1)
	conversionMenu.windowIncreaseDustLimit.itemCount.amount:setColor("#d33c3c")
	conversionMenu.windowIncreaseDustLimit.increaseButton.item:setItemId(37160)
	conversionMenu.windowIncreaseDustLimit.increaseButton.itemRight:setItemId(37160)
	conversionMenu.windowIncreaseDustLimit.baseText:setText("Raise limit from")
	conversionMenu.windowIncreaseDustLimit.currentDust:setVisible(true)
	conversionMenu.windowIncreaseDustLimit.img1:setVisible(true)
	conversionMenu.windowIncreaseDustLimit.img2:setVisible(true)
	conversionMenu.windowIncreaseDustLimit.currentDust:setText("100")
	conversionMenu.windowIncreaseDustLimit.nextDust:setVisible(true)
	conversionMenu.windowIncreaseDustLimit.nextDust:setText("to 101")
end

function ForgeSystem.onForgeData(arg_2_0, arg_2_1, arg_2_2, arg_2_3, arg_2_4)
	ForgeSystem.fusionData = arg_2_0
	ForgeSystem.fusionConvergenceData = arg_2_1
	ForgeSystem.transferData = arg_2_2
	ForgeSystem.transferConvergenceData = arg_2_3
	ForgeSystem.maxPlayerDust = arg_2_4
	ForgeSystem.sideButton = false

	local var_2_0 = g_game.getLocalPlayer()

	g_game.doThing(false)
	g_game.requestResource(ResourceBank)
	g_game.requestResource(ResourceInventary)
	g_game.requestResource(ResourceForgeDust)
	g_game.requestResource(ResourceForgeSlivers)
	g_game.requestResource(ResourceForgeExaltedCore)
	g_game.doThing(true)
	forgeWindow.dustPanel.dust:setText(var_2_0:getResourceValue(ResourceForgeDust) .. "/" .. ForgeSystem.maxPlayerDust)
	fusionMenu.itemFusionPanel.mindPanel.convergenceCheckBox:setChecked(false)
	transferMenu.itemTransferPanel.mindPanel.convergenceCheckBox:setChecked(false)

	if not ForgeSystem.inForgeFusion then
		show()
	end
end

function ForgeSystem.updateFusion()
	ForgeSystem.clearFusion()
	ForgeSystem.clearTransfer()

	local var_3_0 = fusionMenu.itemFusionPanel.itemsPanel

	fusionMenu.itemFusionPanel.itemsPanel:destroyChildren()

	if selectedItemFusionRadio then
		selectedItemFusionRadio:destroy()
	end

	selectedItemFusionRadio = UIRadioGroup.create()

	selectedItemFusionRadio:clearSelected()
	connect(selectedItemFusionRadio, {
		onSelectionChange = onSelectionChange
	})

	local var_3_1 = ForgeSystem.fusionData

	if fusionMenu.converFusion:isVisible() then
		var_3_1 = ForgeSystem.fusionConvergenceData
	end

	for iter_3_0, iter_3_1 in pairs(var_3_1) do
		local var_3_2 = g_ui.createWidget("FusionItemBox", var_3_0)
		local var_3_3 = Item.create(iter_3_1[1], 1)

		var_3_3:setTier(iter_3_1[2])
		var_3_2.item:setItem(var_3_3)
		var_3_2.item:setItemCount(iter_3_1[3])

		var_3_2.itemPtr = var_3_3

		selectedItemFusionRadio:addWidget(var_3_2)
	end
end

local function var_0_0(arg_4_0)
	local var_4_0 = arg_4_0.itemPtr
	local var_4_1 = tonumber(arg_4_0.item:getItemCount())
	local var_4_2 = var_4_0:getTier()

	ForgeSystem.fusionItem = var_4_0
	ForgeSystem.fusionItemCount = var_4_1

	fusionMenu.itemFusionPanel.nextItem:setItemId(var_4_0:getId())
	fusionMenu.itemFusionPanel.nextItem.questionMark:setVisible(false)
	fusionMenu.itemFusionPanel.nextItem.tierflags:setVisible(true)
	fusionMenu.itemFusionPanel.nextItem.tierflags:setImageClip(var_4_2 * 18 .. " 0 18 16")
	fusionMenu.converFusion.convergencePanel.fusionButton.item:setItemId(var_4_0:getId())
	fusionMenu.converFusion.convergencePanel.fusionButton.item.questionMark:setVisible(false)

	if var_4_2 > 0 then
		fusionMenu.converFusion.convergencePanel.fusionButton.item.tierflags:setImageClip((var_4_2 - 1) * 9 .. " 0 9 8")
		fusionMenu.converFusion.convergencePanel.fusionButton.item.tierflags:setVisible(true)
	else
		fusionMenu.converFusion.convergencePanel.fusionButton.item.tierflags:setVisible(false)
	end

	fusionMenu.converFusion.convergencePanel.fusionButton.itemTo:setItemId(var_4_0:getId())
	fusionMenu.converFusion.convergencePanel.fusionButton.itemTo.questionMark:setVisible(false)
	fusionMenu.converFusion.convergencePanel.fusionButton.itemTo.tierflags:setVisible(true)
	fusionMenu.converFusion.convergencePanel.fusionButton.itemTo.tierflags:setImageClip(var_4_2 * 9 .. " 0 9 8")

	local var_4_3 = ForgeSystem.fusionConvergenceData
	local var_4_4 = fusionMenu.converFusion.convergencePanel.itemsConvergencePanel

	var_4_4:destroyChildren()

	if selectedItemFusionConvectionRadio then
		selectedItemFusionConvectionRadio:destroy()
	end

	selectedItemFusionConvectionRadio = UIRadioGroup.create()
	ForgeSystem.fusionSelectedItem = 0

	selectedItemFusionConvectionRadio:clearSelected()
	connect(selectedItemFusionConvectionRadio, {
		onSelectionChange = onSelectionForgeConvection
	})

	local var_4_5 = g_game.getLocalPlayer()

	local function var_4_6(arg_5_0, arg_5_1)
		local var_5_0 = getItemCategoryBySlot(arg_5_1[1])
		local var_5_1 = getItemCategoryBySlot(arg_5_0:getId())

		if var_5_0 == -1 and var_5_1 == -1 then
			return false
		end

		if var_5_0 ~= var_5_1 then
			return false
		end

		if arg_5_1[1] == arg_5_0:getId() and arg_5_1[3] == 1 then
			return false
		end

		if arg_5_1[2] ~= var_4_2 then
			return false
		end

		local var_5_2 = arg_5_1[3]
		local var_5_3 = g_ui.createWidget("FusionItemBox", var_4_4)
		local var_5_4 = Item.create(arg_5_1[1], 1)

		var_5_4:setTier(arg_5_1[2])
		var_5_3.item:setItem(var_5_4)
		var_5_3.item:setItemCount(var_5_2)

		var_5_3.itemPtr = var_5_4

		selectedItemFusionConvectionRadio:addWidget(var_5_3)
	end

	for iter_4_0 = 1, #ForgeSystem.fusionConvergenceData do
		local var_4_7 = ForgeSystem.fusionConvergenceData[iter_4_0]

		var_4_6(var_4_0, var_4_7)
	end

	local var_4_8 = var_4_5:getResourceValue(ResourceForgeDust)

	fusionMenu.converFusion.convergencePanel.dustCount.dustamount:setColor(var_4_8 >= ForgeSystem.convergenceDustFusion and "$var-text-cip-color" or "#d33c3c")

	local var_4_9 = var_4_0:getClassification()
	local var_4_10 = ForgeSystem.fusionPrices[var_4_2]
	local var_4_11 = {}

	ForgeSystem.fusionPrice = var_4_10

	setStringColor(var_4_11, formatMoney(var_4_10, ","), var_4_5:getResourceValue(ResourceBank) + var_4_5:getResourceValue(ResourceInventary) >= ForgeSystem.fusionPrice and "$var-text-cip-color" or "#d33c3c")
	setStringColor(var_4_11, " $", "#c0c0c0")
	fusionMenu.converFusion.convergencePanel.moneyPanel.gold:setColoredText(var_4_11)
	ForgeSystem.checkFusionConversionButton()
end

local function var_0_1(arg_6_0)
	local var_6_0 = arg_6_0.itemPtr
	local var_6_1 = tonumber(arg_6_0.item:getItemCountOrSubType())
	local var_6_2 = var_6_0:getTier()

	ForgeSystem.fusionItem = var_6_0
	ForgeSystem.fusionItemCount = var_6_1

	fusionMenu.itemFusionPanel.nextItem:setItemId(var_6_0:getId())
	fusionMenu.itemFusionPanel.nextItem.questionMark:setVisible(false)
	fusionMenu.itemFusionPanel.nextItem.tierflags:setVisible(true)
	fusionMenu.itemFusionPanel.nextItem.tierflags:setImageClip(var_6_2 * 18 .. " 0 18 16")
	fusionMenu.itemsFusion.itemPanel.item:setItemId(var_6_0:getId())
	fusionMenu.itemsFusion.itemPanel.questionMark:setVisible(false)
	fusionMenu.itemsFusion.itemCount.value:setText(var_6_1 .. " / 1")
	fusionMenu.itemsFusion.itemCount.value:setColor(var_6_1 > 1 and "$var-text-cip-color" or "#d33c3c")
	fusionMenu.itemsFusion.fusionButton.item:setItemId(var_6_0:getId())
	fusionMenu.itemsFusion.fusionButton.item.questionMark:setVisible(false)

	if var_6_2 > 0 then
		fusionMenu.itemsFusion.fusionButton.item.tierflags:setImageClip((var_6_2 - 1) * 9 .. " 0 9 8")
		fusionMenu.itemsFusion.fusionButton.item.tierflags:setVisible(true)
	else
		fusionMenu.itemsFusion.fusionButton.item.tierflags:setVisible(false)
	end

	local var_6_3 = g_game.getLocalPlayer()
	local var_6_4 = var_6_3:getResourceValue(ResourceForgeDust)

	fusionMenu.itemsFusion.dustCount.dustamount:setColor(var_6_4 >= ForgeSystem.dustFusion and "$var-text-cip-color" or "#d33c3c")
	fusionMenu.itemsFusion.fusionButton.itemTo:setItemId(var_6_0:getId())
	fusionMenu.itemsFusion.fusionButton.itemTo.questionMark:setVisible(false)
	fusionMenu.itemsFusion.fusionButton.itemTo.tierflags:setImageClip(var_6_2 * 9 .. " 0 9 8")
	fusionMenu.itemsFusion.fusionButton.itemTo.tierflags:setVisible(true)

	local var_6_5 = var_6_0:getClassification()
	local var_6_6 = ForgeSystem.classPrice[var_6_5][2][var_6_2]

	ForgeSystem.fusionPrice = var_6_6

	local var_6_7 = {}

	setStringColor(var_6_7, formatMoney(var_6_6, ","), var_6_3:getResourceValue(ResourceBank) + var_6_3:getResourceValue(ResourceInventary) >= ForgeSystem.fusionPrice and "$var-text-cip-color" or "#d33c3c")
	setStringColor(var_6_7, " $", "#c0c0c0")
	fusionMenu.itemsFusion.moneyPanel.gold:setColoredText(var_6_7)
	ForgeSystem.checkFusionButton()
	ForgeSystem.checkFusionButtons()
	ForgeSystem.checkFusionLabels()
end

function ForgeSystem.checkFusionButton()
	fusionMenu.itemsFusion.fusionButton.locked:setVisible(not ForgeSystem.checkFusionState())
	fusionMenu.itemsFusion.fusionButton:setEnabled(ForgeSystem.checkFusionState())
end

function ForgeSystem.checkFusionConversionButton()
	fusionMenu.converFusion.convergencePanel.fusionButton.locked:setVisible(not ForgeSystem.checkFusionConversionState())
	fusionMenu.converFusion.convergencePanel.fusionButton:setEnabled(ForgeSystem.checkFusionConversionState())
end

function ForgeSystem.checkFusionButtons()
	local var_9_0 = g_game.getLocalPlayer()

	if not var_9_0 then
		return
	end

	local var_9_1 = var_9_0:getResourceValue(ResourceForgeExaltedCore)

	if ForgeSystem.rateSuccessActive then
		var_9_1 = var_9_1 - 1

		fusionMenu.itemsFusion.improveRateSuccessButton:setEnabled(true)
		fusionMenu.itemsFusion.improveRateSuccessPanel.exaltedcoreamount:setColor("$var-text-cip-color")
	end

	if ForgeSystem.tierLossActive then
		var_9_1 = var_9_1 - 1

		fusionMenu.itemsFusion.tierLossButton:setEnabled(true)
		fusionMenu.itemsFusion.tierLossPanel.exaltedcoreamount:setColor("$var-text-cip-color")
	end

	if var_9_1 < 1 then
		if not ForgeSystem.rateSuccessActive then
			fusionMenu.itemsFusion.improveRateSuccessButton:setEnabled(false)
			fusionMenu.itemsFusion.improveRateSuccessPanel.exaltedcoreamount:setColor("#d33c3c")
		end

		if not ForgeSystem.tierLossActive then
			fusionMenu.itemsFusion.tierLossButton:setEnabled(false)
			fusionMenu.itemsFusion.tierLossPanel.exaltedcoreamount:setColor("#d33c3c")
		end
	else
		if not ForgeSystem.rateSuccessActive then
			fusionMenu.itemsFusion.improveRateSuccessButton:setEnabled(true)
			fusionMenu.itemsFusion.improveRateSuccessPanel.exaltedcoreamount:setColor("$var-text-cip-color")
		end

		if not ForgeSystem.tierLossActive then
			fusionMenu.itemsFusion.tierLossButton:setEnabled(true)
			fusionMenu.itemsFusion.tierLossPanel.exaltedcoreamount:setColor("$var-text-cip-color")
		end
	end
end

function ForgeSystem.checkFusionConversionState()
	local var_10_0 = g_game.getLocalPlayer()

	if not var_10_0 then
		return false
	end

	local var_10_1 = var_10_0:getResourceValue(ResourceForgeDust) >= ForgeSystem.convergenceDustFusion
	local var_10_2 = var_10_0:getResourceValue(ResourceBank) + var_10_0:getResourceValue(ResourceInventary) >= ForgeSystem.fusionPrice

	return var_10_1 and var_10_2 and ForgeSystem.fusionSelectedItem ~= 0 and not ForgeSystem.sideButton
end

function ForgeSystem.checkFusionState()
	local var_11_0 = g_game.getLocalPlayer()

	if not var_11_0 then
		return false
	end

	local var_11_1 = ForgeSystem.fusionItemCount >= 2
	local var_11_2 = var_11_0:getResourceValue(ResourceForgeDust) >= ForgeSystem.dustFusion
	local var_11_3 = var_11_0:getResourceValue(ResourceBank) + var_11_0:getResourceValue(ResourceInventary) >= ForgeSystem.fusionPrice

	return var_11_1 and var_11_2 and var_11_3 and not ForgeSystem.sideButton
end

function ForgeSystem.checkFusionLabels()
	fusionMenu.itemsFusion.successLabel:setText(ForgeSystem.rateSuccessActive and ForgeSystem.success + ForgeSystem.improveRateSuccess .. "%" or "50%")
	fusionMenu.itemsFusion.successLabel:setColor(ForgeSystem.rateSuccessActive and "#44ad25" or "#d33c3c")
	fusionMenu.itemsFusion.tierLossLabel:setText(ForgeSystem.tierLossActive and ForgeSystem.tierLoss .. "%" or "100%")
	fusionMenu.itemsFusion.tierLossLabel:setColor(ForgeSystem.tierLossActive and "#44ad25" or "#d33c3c")
end

function ForgeSystem.clearFusion()
	ForgeSystem.fusionItem = nil
	ForgeSystem.fusionItemCount = 0
	ForgeSystem.exaltedCoreCount = 0
	ForgeSystem.fusionSelectedItem = 0
	ForgeSystem.rateSuccessActive = false
	ForgeSystem.tierLossActive = false
	ForgeSystem.fusionTier = 0

	fusionMenu.converFusion.convergencePanel.itemsConvergencePanel:destroyChildren()
	fusionMenu.converFusion.convergencePanel.dustCount.dustamount:setColor("#d33c3c")
	fusionMenu.converFusion.convergencePanel.fusionButton:setEnabled(false)
	fusionMenu.converFusion.convergencePanel.fusionButton.locked:setVisible(true)
	fusionMenu.converFusion.convergencePanel.fusionButton.item:setItemId(0)
	fusionMenu.converFusion.convergencePanel.fusionButton.item.tierflags:setVisible(false)
	fusionMenu.converFusion.convergencePanel.fusionButton.item.questionMark:setVisible(true)
	fusionMenu.converFusion.convergencePanel.fusionButton.itemTo:setItemId(0)
	fusionMenu.converFusion.convergencePanel.fusionButton.itemTo.tierflags:setVisible(false)
	fusionMenu.converFusion.convergencePanel.fusionButton.itemTo.questionMark:setVisible(true)

	local var_13_0 = {}

	setStringColor(var_13_0, "???", "#d33c3c")
	setStringColor(var_13_0, " $", "#c0c0c0")
	fusionMenu.converFusion.convergencePanel.moneyPanel.gold:setColoredText(var_13_0)
	fusionMenu.itemFusionPanel.nextItem:setItemId(0)
	fusionMenu.itemFusionPanel.nextItem.tierflags:setVisible(false)
	fusionMenu.itemFusionPanel.nextItem.questionMark:setVisible(true)
	fusionMenu.itemsFusion.itemPanel.item:setItemId(0)
	fusionMenu.itemsFusion.itemPanel.questionMark:setVisible(true)
	fusionMenu.itemsFusion.itemCount.value:setText("0 / 1")
	fusionMenu.itemsFusion.itemCount.value:setColor("#d33c3c")
	fusionMenu.itemsFusion.fusionButton.item:setItemId(0)
	fusionMenu.itemsFusion.fusionButton.item.tierflags:setVisible(false)
	fusionMenu.itemsFusion.fusionButton.item.questionMark:setVisible(true)
	fusionMenu.itemsFusion.dustCount.dustamount:setColor("#d33c3c")
	fusionMenu.itemsFusion.fusionButton.itemTo:setItemId(0)
	fusionMenu.itemsFusion.fusionButton.itemTo.tierflags:setVisible(false)
	fusionMenu.itemsFusion.fusionButton.itemTo.questionMark:setVisible(true)

	local var_13_1 = {}

	setStringColor(var_13_1, "???", "#d33c3c")
	setStringColor(var_13_1, " $", "#c0c0c0")
	fusionMenu.itemsFusion.moneyPanel.gold:setColoredText(var_13_1)
	fusionMenu.itemsFusion.fusionButton.locked:setVisible(true)
	fusionMenu.itemsFusion.fusionButton:setEnabled(false)
	ForgeSystem.checkFusionButtons()
	ForgeSystem.checkFusionLabels()
	ForgeSystem.checkFusionConversionButton()
end

function ForgeSystem.clearTransfer()
	ForgeSystem.fusionItem = nil
	ForgeSystem.fusionItemCount = 0
	ForgeSystem.fusionSelectedItem = 0
	ForgeSystem.exaltedCoreCount = 0
	ForgeSystem.rateSuccessActive = false
	ForgeSystem.tierLossActive = false
	ForgeSystem.fusionTier = 0

	transferMenu.itemTransferPanel.itemsTransferPanel:destroyChildren()
	transferMenu.itemsFusion.itemPanel.item:setItemId(0)
	transferMenu.itemsFusion.itemPanel.item.questionMark:setVisible(true)
	transferMenu.itemsFusion.itemCount.value:setText("0 / 1")
	transferMenu.itemsFusion.itemCount.value:setColor("#d33c3c")
	transferMenu.itemsFusion.itemPanel.item:setItemId(0)
	transferMenu.itemsFusion.itemPanel.item.tierflags:setVisible(false)
	transferMenu.itemsFusion.dustCount.dustamount:setColor("#d33c3c")
	transferMenu.itemsFusion.exaltedCount.amount:setText("???")
	transferMenu.itemsFusion.exaltedCount.amount:setColor("#d33c3c")
	transferMenu.itemsFusion.transferButton.item:setItemId(0)
	transferMenu.itemsFusion.transferButton.item.questionMark:setVisible(true)
	transferMenu.itemsFusion.transferButton.item.tierflags:setVisible(false)
	transferMenu.itemsFusion.transferButton.itemTo:setItemId(0)
	transferMenu.itemsFusion.transferButton.itemTo.questionMark:setVisible(true)
	transferMenu.itemsFusion.transferButton.itemTo.tierflags:setVisible(false)

	local var_14_0 = {}

	setStringColor(var_14_0, "???", "#d33c3c")
	setStringColor(var_14_0, " $", "#c0c0c0")
	transferMenu.itemsFusion.moneyPanel.gold:setColoredText(var_14_0)
	transferMenu.converFusion.itemPanel.item:setItemId(0)
	transferMenu.converFusion.itemPanel.item.questionMark:setVisible(true)
	transferMenu.converFusion.itemCount.value:setText("0 / 1")
	transferMenu.converFusion.itemCount.value:setColor("#d33c3c")
	transferMenu.converFusion.itemPanel.item:setItemId(0)
	transferMenu.converFusion.itemPanel.item.tierflags:setVisible(false)
	transferMenu.converFusion.dustCount.dustamount:setColor("#d33c3c")
	transferMenu.converFusion.exaltedCount.amount:setText("???")
	transferMenu.converFusion.exaltedCount.amount:setColor("#d33c3c")
	transferMenu.converFusion.transferButton.item:setItemId(0)
	transferMenu.converFusion.transferButton.item.questionMark:setVisible(true)
	transferMenu.converFusion.transferButton.item.tierflags:setVisible(false)
	transferMenu.converFusion.transferButton.itemTo:setItemId(0)
	transferMenu.converFusion.transferButton.itemTo.questionMark:setVisible(true)
	transferMenu.converFusion.transferButton.itemTo.tierflags:setVisible(false)

	local var_14_1 = {}

	setStringColor(var_14_1, "???", "#d33c3c")
	setStringColor(var_14_1, " $", "#c0c0c0")
	transferMenu.converFusion.moneyPanel.gold:setColoredText(var_14_1)
	ForgeSystem.checkTransferConvergenceButton()
end

function onSelectionForgeConvection(arg_15_0, arg_15_1)
	local var_15_0 = arg_15_1.itemPtr

	ForgeSystem.fusionSelectedItem = var_15_0:getId()

	ForgeSystem.checkFusionConversionButton()
end

function onConvergenceFusionChange(arg_16_0, arg_16_1)
	ForgeSystem.clearFusion()
	fusionMenu.itemsFusion:setVisible(not arg_16_1)
	fusionMenu.converFusion:setVisible(arg_16_1)
	ForgeSystem.updateFusion()
end

function ForgeSystem.onForgeFusion(arg_17_0, arg_17_1, arg_17_2, arg_17_3, arg_17_4, arg_17_5, arg_17_6, arg_17_7, arg_17_8, arg_17_9)
	hideForge()
	resultWindow:show(true)
	resultWindow:setText("Fusion Result")
	resultWindow.contentPanel.resultWindow:setVisible(false)
	resultWindow.contentPanel.bonusWindow:setVisible(false)

	local var_17_0 = resultWindow.contentPanel.resultWindow

	ForgeSystem.inForgeFusion = true

	var_17_0:setVisible(true)
	var_17_0.resultLabel:setText("")
	var_17_0.transferItem:setItemId(arg_17_2)
	var_17_0.transferItem:setItemShader("item_print_white")
	var_17_0.transferItem.tierflags:setImageClip((arg_17_3 - 1) * 18 .. " 0 18 16")
	var_17_0.transferItem.tierflags:setVisible(false)
	var_17_0.recvItem:setItemId(arg_17_4)
	var_17_0.recvItem:setItemShader("item_black_white")
	var_17_0.recvItem.tierflags:setImageClip((arg_17_5 - 1) * 18 .. " 0 18 16")
	var_17_0.recvItem.tierflags:setVisible(false)
	var_17_0.finishButton:setEnabled(false)
	var_17_0.finishButton:setText("Close")
	var_17_0.finishButton.locked:setVisible(true)

	if arg_17_6 == 0 then
		function var_17_0.finishButton.onClick()
			modules.game_forge.ForgeSystem.closeFinish()
		end
	else
		function var_17_0.finishButton.onClick()
			modules.game_forge.ForgeSystem.openBonusFinish(arg_17_0, ForgeSystem.fusionPrice, arg_17_6, arg_17_7, arg_17_8, arg_17_9)
		end

		scheduleEvent(function()
			var_17_0.finishButton:setText("Next")
		end, 3550)
	end

	scheduleEvent(function()
		ForgeSystemEventFusionColor(false, arg_17_1, arg_17_2, arg_17_3, arg_17_4, arg_17_5, arg_17_6, arg_17_7, arg_17_8, arg_17_9, 1)
	end, 750)
end

function ForgeSystem.onForgeTransfer(arg_22_0, arg_22_1, arg_22_2, arg_22_3, arg_22_4, arg_22_5)
	hideForge()
	resultWindow:show(true)
	resultWindow:setText("Transfer Result")
	resultWindow.contentPanel.resultWindow:setVisible(false)
	resultWindow.contentPanel.bonusWindow:setVisible(false)

	local var_22_0 = resultWindow.contentPanel.resultWindow

	ForgeSystem.inForgeFusion = true

	var_22_0:setVisible(true)
	var_22_0.resultLabel:setText("")
	var_22_0.transferItem:setItemId(arg_22_2)
	var_22_0.transferItem:setItemShader("item_print_white")
	var_22_0.transferItem.tierflags:setImageClip((arg_22_3 - 1) * 18 .. " 0 18 16")
	var_22_0.transferItem.tierflags:setVisible(true)
	var_22_0.recvItem:setItemId(arg_22_4)
	var_22_0.recvItem:setItemShader("item_black_white")
	var_22_0.recvItem.tierflags:setImageClip((arg_22_5 - 1) * 18 .. " 0 18 16")
	var_22_0.recvItem.tierflags:setVisible(false)
	var_22_0.finishButton:setEnabled(false)
	var_22_0.finishButton:setText("Close")
	var_22_0.finishButton.locked:setVisible(true)

	function var_22_0.finishButton.onClick()
		modules.game_forge.ForgeSystem.closeFinish()
	end

	scheduleEvent(function()
		ForgeSystemEventFusionColor(true, arg_22_1, arg_22_2, arg_22_3, arg_22_4, arg_22_5, 0, 0, 0, 0, 1)
	end, 750)
end

function ForgeSystem.sendForgeFusion(arg_25_0)
	ForgeSystem.inForgeFusion = false

	if not arg_25_0 then
		g_game.sendForgeFusion(false, ForgeSystem.fusionItem:getId(), ForgeSystem.fusionItem:getTier(), ForgeSystem.fusionItem:getId(), ForgeSystem.rateSuccessActive, ForgeSystem.tierLossActive)
	else
		g_game.sendForgeFusion(true, ForgeSystem.fusionItem:getId(), ForgeSystem.fusionItem:getTier(), ForgeSystem.fusionSelectedItem, false, false)
	end
end

function ForgeSystem.updateTransfer()
	ForgeSystem.clearFusion()
	ForgeSystem.clearTransfer()

	local var_26_0 = transferMenu.itemTransferPanel.itemsPanel

	transferMenu.itemTransferPanel.itemsPanel:destroyChildren()

	if selectedItemFusionRadio then
		selectedItemFusionRadio:destroy()
	end

	selectedItemFusionRadio = UIRadioGroup.create()

	selectedItemFusionRadio:clearSelected()
	connect(selectedItemFusionRadio, {
		onSelectionChange = onSelectionChange
	})

	local var_26_1 = ForgeSystem.transferData

	if transferMenu.converFusion:isVisible() then
		var_26_1 = ForgeSystem.transferConvergenceData
	end

	local var_26_2 = {}

	for iter_26_0, iter_26_1 in pairs(var_26_1) do
		if not var_26_2[iter_26_1[1] .. "." .. iter_26_1[2]] then
			local var_26_3 = g_ui.createWidget("FusionItemBox", var_26_0)
			local var_26_4 = Item.create(iter_26_1[1], 1)

			var_26_4:setTier(iter_26_1[2])
			var_26_3.item:setItem(var_26_4)
			var_26_3.item:setItemCount(iter_26_1[3])

			var_26_3.itemPtr = var_26_4
			var_26_3.subItems = iter_26_1[4]

			selectedItemFusionRadio:addWidget(var_26_3)

			var_26_2[iter_26_1[1] .. "." .. iter_26_1[2]] = true
		end
	end
end

local function var_0_2(arg_27_0)
	ForgeSystem.fusionSelectedItem = 0

	local var_27_0 = arg_27_0.itemPtr
	local var_27_1 = tonumber(arg_27_0.item:getItemCount())
	local var_27_2 = var_27_0:getTier()
	local var_27_3 = arg_27_0.subItems

	ForgeSystem.fusionItem = var_27_0
	ForgeSystem.fusionItemCount = var_27_1
	ForgeSystem.fusionTier = var_27_2

	transferMenu.itemTransferPanel.itemsTransferPanel:destroyChildren()

	local var_27_4 = transferMenu.itemTransferPanel.itemsTransferPanel

	selectedItemFusionConvectionRadio = UIRadioGroup.create()
	ForgeSystem.fusionSelectedItem = 0

	selectedItemFusionConvectionRadio:clearSelected()
	connect(selectedItemFusionConvectionRadio, {
		onSelectionChange = onSelectionForgeTransfer
	})

	for iter_27_0, iter_27_1 in pairs(var_27_3) do
		if iter_27_0 == var_27_0:getId() then
			-- block empty
		else
			local var_27_5 = g_ui.createWidget("FusionItemBox", var_27_4)
			local var_27_6 = Item.create(iter_27_0, 1)

			var_27_5.item:setItem(var_27_6)
			var_27_5.item:setItemCount(iter_27_1)

			var_27_5.itemPtr = var_27_6

			selectedItemFusionConvectionRadio:addWidget(var_27_5)
		end
	end

	transferMenu.itemsFusion.itemPanel.item:setItemId(var_27_0:getId())
	transferMenu.itemsFusion.itemPanel.item.questionMark:setVisible(false)
	transferMenu.itemsFusion.itemCount.value:setText(var_27_1 .. " / 1")
	transferMenu.itemsFusion.itemCount.value:setColor("$var-text-cip-color")
	transferMenu.itemsFusion.itemPanel.item:setItemId(var_27_0:getId())

	if var_27_2 > 0 then
		transferMenu.itemsFusion.itemPanel.item.tierflags:setImageClip((var_27_2 - 1) * 18 .. " 0 18 16")
		transferMenu.itemsFusion.itemPanel.item.tierflags:setVisible(true)
	else
		transferMenu.itemsFusion.itemPanel.item.tierflags:setVisible(false)
	end

	local var_27_7 = g_game.getLocalPlayer()
	local var_27_8 = var_27_7:getResourceValue(ResourceForgeDust)

	transferMenu.itemsFusion.dustCount.dustamount:setColor(var_27_8 >= ForgeSystem.dustTransfer and "$var-text-cip-color" or "#d33c3c")
	forgeWindow.dustPanel.dust:setText(var_27_8 .. "/" .. ForgeSystem.maxPlayerDust)

	local var_27_9 = ForgeSystem.transferMap[var_27_2 - 1] or 1

	transferMenu.itemsFusion.exaltedCount.amount:setText(var_27_9)

	local var_27_10 = var_27_7:getResourceValue(ResourceForgeExaltedCore)

	transferMenu.itemsFusion.exaltedCount.amount:setColor(var_27_9 <= var_27_10 and "$var-text-cip-color" or "#d33c3c")

	ForgeSystem.exaltedCoreCount = var_27_9

	transferMenu.itemsFusion.transferButton.item:setItemId(var_27_0:getId())
	transferMenu.itemsFusion.transferButton.item.questionMark:setVisible(false)
	transferMenu.itemsFusion.transferButton.item.tierflags:setVisible(true)
	transferMenu.itemsFusion.transferButton.item.tierflags:setImageClip((var_27_2 - 1) * 9 .. " 0 9 8")

	local var_27_11 = var_27_0:getClassification()
	local var_27_12 = ForgeSystem.classPrice[var_27_11][2][var_27_2 - 1]

	ForgeSystem.fusionPrice = var_27_12

	local var_27_13 = {}

	setStringColor(var_27_13, formatMoney(var_27_12, ","), var_27_7:getResourceValue(ResourceBank) + var_27_7:getResourceValue(ResourceInventary) >= ForgeSystem.fusionPrice and "$var-text-cip-color" or "#d33c3c")
	setStringColor(var_27_13, " $", "#c0c0c0")
	transferMenu.itemsFusion.moneyPanel.gold:setColoredText(var_27_13)
	ForgeSystem.checkTransferButton()
end

local function var_0_3(arg_28_0)
	ForgeSystem.fusionSelectedItem = 0

	local var_28_0 = arg_28_0.itemPtr
	local var_28_1 = tonumber(arg_28_0.item:getItemCount())
	local var_28_2 = var_28_0:getTier()
	local var_28_3 = arg_28_0.subItems

	ForgeSystem.fusionItem = var_28_0
	ForgeSystem.fusionItemCount = var_28_1
	ForgeSystem.fusionTier = var_28_2

	transferMenu.itemTransferPanel.itemsTransferPanel:destroyChildren()

	local var_28_4 = transferMenu.itemTransferPanel.itemsTransferPanel

	selectedItemFusionConvectionRadio = UIRadioGroup.create()
	ForgeSystem.fusionSelectedItem = 0

	selectedItemFusionConvectionRadio:clearSelected()
	connect(selectedItemFusionConvectionRadio, {
		onSelectionChange = onSelectionForgeConversionTransfer
	})

	for iter_28_0, iter_28_1 in pairs(var_28_3) do
		if iter_28_0 == var_28_0:getId() then
			-- block empty
		else
			local var_28_5 = g_ui.createWidget("FusionItemBox", var_28_4)
			local var_28_6 = Item.create(iter_28_0, 1)

			var_28_5.item:setItem(var_28_6)
			var_28_5.item:setItemCount(iter_28_1)

			var_28_5.itemPtr = var_28_6

			selectedItemFusionConvectionRadio:addWidget(var_28_5)
		end
	end

	transferMenu.converFusion.itemPanel.item:setItemId(var_28_0:getId())
	transferMenu.converFusion.itemPanel.item.questionMark:setVisible(false)
	transferMenu.converFusion.itemCount.value:setText(var_28_1 .. " / 1")
	transferMenu.converFusion.itemCount.value:setColor("$var-text-cip-color")
	transferMenu.converFusion.itemPanel.item:setItemId(var_28_0:getId())

	if var_28_2 > 0 then
		transferMenu.converFusion.itemPanel.item.tierflags:setImageClip((var_28_2 - 1) * 18 .. " 0 18 16")
		transferMenu.converFusion.itemPanel.item.tierflags:setVisible(true)
	else
		transferMenu.converFusion.itemPanel.item.tierflags:setVisible(false)
	end

	local var_28_7 = g_game.getLocalPlayer()
	local var_28_8 = var_28_7:getResourceValue(ResourceForgeDust)

	transferMenu.converFusion.dustCount.dustamount:setColor(var_28_8 >= ForgeSystem.convergenceDustTransfer and "$var-text-cip-color" or "#d33c3c")
	forgeWindow.dustPanel.dust:setText(var_28_8 .. "/" .. ForgeSystem.maxPlayerDust)

	local var_28_9 = ForgeSystem.transferMap[var_28_2]

	transferMenu.converFusion.exaltedCount.amount:setText(var_28_9)

	local var_28_10 = var_28_7:getResourceValue(ResourceForgeExaltedCore)

	transferMenu.converFusion.exaltedCount.amount:setColor(var_28_9 <= var_28_10 and "$var-text-cip-color" or "#d33c3c")

	ForgeSystem.exaltedCoreCount = var_28_9

	transferMenu.converFusion.transferButton.item:setItemId(var_28_0:getId())
	transferMenu.converFusion.transferButton.item.questionMark:setVisible(false)
	transferMenu.converFusion.transferButton.item.tierflags:setVisible(true)
	transferMenu.converFusion.transferButton.item.tierflags:setImageClip((var_28_2 - 1) * 9 .. " 0 9 8")

	local var_28_11 = ForgeSystem.transferPrices[var_28_2]

	ForgeSystem.fusionPrice = var_28_11

	local var_28_12 = {}

	setStringColor(var_28_12, formatMoney(var_28_11, ","), var_28_7:getResourceValue(ResourceBank) + var_28_7:getResourceValue(ResourceInventary) >= ForgeSystem.fusionPrice and "$var-text-cip-color" or "#d33c3c")
	setStringColor(var_28_12, " $", "#c0c0c0")
	transferMenu.converFusion.moneyPanel.gold:setColoredText(var_28_12)
	ForgeSystem.checkTransferButton()
end

function ForgeSystem.checkTransferConvergenceButton()
	transferMenu.converFusion.transferButton.locked:setVisible(not ForgeSystem.checkTransferState())
	transferMenu.converFusion.transferButton:setEnabled(ForgeSystem.checkTransferState())
end

function ForgeSystem.checkTransferButton()
	transferMenu.itemsFusion.transferButton.locked:setVisible(not ForgeSystem.checkTransferState())
	transferMenu.itemsFusion.transferButton:setEnabled(ForgeSystem.checkTransferState())
end

function ForgeSystem.checkTransferState()
	local var_31_0 = g_game.getLocalPlayer()

	if not var_31_0 then
		return false
	end

	local var_31_1 = ForgeSystem.fusionSelectedItem ~= 0
	local var_31_2 = false

	if not transferMenu.converFusion:isVisible() then
		var_31_2 = var_31_0:getResourceValue(ResourceForgeDust) >= ForgeSystem.dustTransfer
	else
		var_31_2 = var_31_0:getResourceValue(ResourceForgeDust) >= ForgeSystem.convergenceDustTransfer
	end

	local var_31_3 = var_31_0:getResourceValue(ResourceForgeExaltedCore) >= ForgeSystem.exaltedCoreCount
	local var_31_4 = var_31_0:getResourceValue(ResourceBank) + var_31_0:getResourceValue(ResourceInventary) >= ForgeSystem.fusionPrice

	return var_31_1 and var_31_2 and var_31_4 and var_31_3 and not ForgeSystem.sideButton
end

function ForgeSystem.addSecondTransferItem()
	transferMenu.itemsFusion.transferButton.itemTo:setItemId(ForgeSystem.fusionSelectedItem)
	transferMenu.itemsFusion.transferButton.itemTo.questionMark:setVisible(false)
	transferMenu.itemsFusion.transferButton.itemTo.tierflags:setVisible(true)
	transferMenu.itemsFusion.transferButton.itemTo.tierflags:setImageClip((ForgeSystem.fusionTier - 2) * 9 .. " 0 9 8")
end

function ForgeSystem.addSecondTransferConvergenceItem()
	transferMenu.converFusion.transferButton.itemTo:setItemId(ForgeSystem.fusionSelectedItem)
	transferMenu.converFusion.transferButton.itemTo.questionMark:setVisible(false)
	transferMenu.converFusion.transferButton.itemTo.tierflags:setVisible(true)
	transferMenu.converFusion.transferButton.itemTo.tierflags:setImageClip((ForgeSystem.fusionTier - 1) * 9 .. " 0 9 8")
end

function onSelectionForgeTransfer(arg_34_0, arg_34_1)
	local var_34_0 = arg_34_1.itemPtr
	local var_34_1 = tonumber(arg_34_1.item:getItemCount())
	local var_34_2 = var_34_0:getTier()

	ForgeSystem.fusionSelectedItem = var_34_0:getId()

	ForgeSystem.addSecondTransferItem()
	ForgeSystem.checkTransferButton()
end

function onSelectionForgeConversionTransfer(arg_35_0, arg_35_1)
	local var_35_0 = arg_35_1.itemPtr
	local var_35_1 = tonumber(arg_35_1.item:getItemCount())
	local var_35_2 = var_35_0:getTier()

	ForgeSystem.fusionSelectedItem = var_35_0:getId()

	ForgeSystem.addSecondTransferConvergenceItem()
	ForgeSystem.checkTransferConvergenceButton()
end

function ForgeSystemEventFusionColor(arg_36_0, arg_36_1, arg_36_2, arg_36_3, arg_36_4, arg_36_5, arg_36_6, arg_36_7, arg_36_8, arg_36_9, arg_36_10)
	if not g_game.isOnline() then
		ForgeSystem.inForgeFusion = false

		return
	end

	local var_36_0 = resultWindow.contentPanel.resultWindow

	if arg_36_10 == 1 then
		var_36_0.panel.tick1:setImageSource("/images/arrows/icon-arrow-rightlarge-filled")
		var_36_0.panel.tick2:setImageSource("/images/arrows/icon-arrow-rightlarge")
		var_36_0.panel.tick3:setImageSource("/images/arrows/icon-arrow-rightlarge")
	elseif arg_36_10 == 2 then
		var_36_0.panel.tick1:setImageSource("/images/arrows/icon-arrow-rightlarge-filled")
		var_36_0.panel.tick2:setImageSource("/images/arrows/icon-arrow-rightlarge-filled")
		var_36_0.panel.tick3:setImageSource("/images/arrows/icon-arrow-rightlarge")
	elseif arg_36_10 == 3 then
		var_36_0.panel.tick1:setImageSource("/images/arrows/icon-arrow-rightlarge")
		var_36_0.panel.tick2:setImageSource("/images/arrows/icon-arrow-rightlarge-filled")
		var_36_0.panel.tick3:setImageSource("/images/arrows/icon-arrow-rightlarge-filled")
	elseif arg_36_10 == 4 then
		var_36_0.panel.tick1:setImageSource("/images/arrows/icon-arrow-rightlarge")
		var_36_0.panel.tick2:setImageSource("/images/arrows/icon-arrow-rightlarge")
		var_36_0.panel.tick3:setImageSource("/images/arrows/icon-arrow-rightlarge-filled")
	elseif arg_36_10 == 5 then
		var_36_0.panel.tick1:setImageSource("/images/arrows/icon-arrow-rightlarge-filled")
		var_36_0.panel.tick2:setImageSource("/images/arrows/icon-arrow-rightlarge-filled")
		var_36_0.panel.tick3:setImageSource("/images/arrows/icon-arrow-rightlarge-filled")

		ForgeSystem.inForgeFusion = false

		var_36_0.transferItem:setItemShader("")

		if not arg_36_1 then
			var_36_0.recvItem:setItemShader("item_red")
			scheduleEvent(function()
				var_36_0.recvItem:setItemId(0)
			end, 500)
		else
			var_36_0.transferItem:setItemId(0)
			var_36_0.recvItem:setItemShader("")
			var_36_0.recvItem.tierflags:setVisible(true)
		end

		local var_36_1 = {}

		setStringColor(var_36_1, "Your " .. (arg_36_0 and "transfer" or "fusion") .. " attempt was ", "$var-text-cip-color-grey")

		if not arg_36_1 then
			setStringColor(var_36_1, "failed", "#d33c3c")
		else
			setStringColor(var_36_1, "successful", "$var-text-cip-color-green")
		end

		setStringColor(var_36_1, ".", "$var-text-cip-color-grey")
		var_36_0.resultLabel:setColoredText(var_36_1)
		var_36_0.finishButton:setEnabled(true)
		var_36_0.finishButton.locked:setVisible(false)

		return
	end

	scheduleEvent(function()
		ForgeSystemEventFusionColor(arg_36_0, arg_36_1, arg_36_2, arg_36_3, arg_36_4, arg_36_5, arg_36_6, arg_36_7, arg_36_8, arg_36_9, arg_36_10 + 1)
	end, 750)
end

function ForgeSystem.openBonusFinish(arg_39_0, arg_39_1, arg_39_2, arg_39_3, arg_39_4, arg_39_5)
	resultWindow.contentPanel.resultWindow:setVisible(false)
	resultWindow.contentPanel.bonusWindow:setVisible(true)

	local var_39_0 = resultWindow.contentPanel.bonusWindow

	var_39_0.bonusItem.tierflags:setVisible(false)
	var_39_0.bonusItem:setItemShader("")

	if arg_39_2 == 1 then
		-- dustFusion e' o custo em dust da fusao (dustPrice e' o LIMITE de dust
		-- do jogador -- o texto saia com o numero errado)
		var_39_0.bonusItem:setItemId(37160)
		var_39_0.resultLabel:setText("Near! The used " .. (not arg_39_0 and ForgeSystem.dustFusion or ForgeSystem.convergenceDustFusion) .. " dust was not consumed.")
	elseif arg_39_2 == 2 then
		var_39_0.bonusItem:setItemId(37110)
		var_39_0.resultLabel:setText("Fantastic! The used " .. arg_39_5 .. " where not consumed.")
	elseif arg_39_2 == 3 then
		var_39_0.bonusItem:setItemId(3031)
		var_39_0.resultLabel:setText("Awesome! The used " .. formatMoney(arg_39_1, ",") .. " where not consumed.")
	elseif arg_39_2 == 4 then
		var_39_0.bonusItem:setItemId(arg_39_3)
		var_39_0.bonusItem.tierflags:setImageClip((arg_39_4 - 1) * 18 .. " 0 18 16")
		var_39_0.bonusItem.tierflags:setVisible(true)
		var_39_0.resultLabel:setText("What luck! Your item only lost one tier instead of being\n                                     consumed.")
	elseif arg_39_2 == 5 then
		-- Canary rola bonus 5..8 tambem (o RubinOT parava no 4): 5 = segundo
		-- item sobrevive intacto
		var_39_0.bonusItem:setItemId(arg_39_3)
		if arg_39_4 > 0 then
			var_39_0.bonusItem.tierflags:setImageClip(arg_39_4 * 18 .. " 0 18 16")
			var_39_0.bonusItem.tierflags:setVisible(true)
		end
		var_39_0.resultLabel:setText("What luck! Your second item was not consumed.")
	elseif arg_39_2 == 6 then
		-- 6 = segundo item tambem sobe um tier
		var_39_0.bonusItem:setItemId(arg_39_3)
		var_39_0.bonusItem.tierflags:setImageClip((arg_39_4 + 1) * 18 .. " 0 18 16")
		var_39_0.bonusItem.tierflags:setVisible(true)
		var_39_0.resultLabel:setText("Fantastic! Your second item was upgraded as well.")
	elseif arg_39_2 == 7 then
		-- 7 = o item sobe DOIS tiers
		var_39_0.bonusItem:setItemId(arg_39_3)
		var_39_0.bonusItem.tierflags:setImageClip((arg_39_4 + 2) * 18 .. " 0 18 16")
		var_39_0.bonusItem.tierflags:setVisible(true)
		var_39_0.resultLabel:setText("Awesome! Your item was upgraded by two tiers.")
	elseif arg_39_2 == 8 then
		-- 8 = na falha, o segundo item nao perdeu tier
		var_39_0.bonusItem:setItemId(arg_39_3)
		if arg_39_4 > 0 then
			var_39_0.bonusItem.tierflags:setImageClip(arg_39_4 * 18 .. " 0 18 16")
			var_39_0.bonusItem.tierflags:setVisible(true)
		end
		var_39_0.resultLabel:setText("What luck! Your item did not lose its tier.")
	end
end

function ForgeSystem.closeFinish()
	resultWindow:hide()
	show()
end

function onSelectionChange(arg_41_0, arg_41_1)
	if fusionMenu.itemsFusion:isVisible() then
		var_0_1(arg_41_1)
	elseif fusionMenu.converFusion:isVisible() then
		var_0_0(arg_41_1)
	elseif transferMenu.itemsFusion:isVisible() then
		var_0_2(arg_41_1)
	elseif transferMenu.converFusion:isVisible() then
		var_0_3(arg_41_1)
	end
end

function ForgeSystem.sendForgeTransfer(arg_42_0)
	ForgeSystem.inForgeFusion = false

	if not arg_42_0 then
		g_game.sendForgeTransfer(false, ForgeSystem.fusionItem:getId(), ForgeSystem.fusionItem:getTier(), ForgeSystem.fusionSelectedItem)
	else
		g_game.sendForgeTransfer(true, ForgeSystem.fusionItem:getId(), ForgeSystem.fusionItem:getTier(), ForgeSystem.fusionSelectedItem)
	end

	g_game.doThing(false)
	g_game.requestResource(ResourceBank)
	g_game.requestResource(ResourceInventary)
	g_game.requestResource(ResourceForgeDust)
	g_game.requestResource(ResourceForgeSlivers)
	g_game.requestResource(ResourceForgeExaltedCore)
	g_game.doThing(true)
end

function onConvergenceTransferChange(arg_43_0, arg_43_1)
	ForgeSystem.clearTransfer()

	if arg_43_1 then
		transferMenu.itemsFusion:setVisible(false)
		transferMenu.converFusion:setVisible(true)
	else
		transferMenu.itemsFusion:setVisible(true)
		transferMenu.converFusion:setVisible(false)
	end

	ForgeSystem.updateTransfer()
end

function ForgeSystem.updateConversion()
	local var_44_0 = g_game.getLocalPlayer()

	if not var_44_0 then
		return false
	end

	local var_44_1 = var_44_0:getResourceValue(ResourceForgeDust)
	local var_44_2 = ForgeSystem.slivers * ForgeSystem.baseMultipier

	conversionMenu.windowConvertDust.itemCount.amount:setColor(var_44_2 <= var_44_1 and "$var-text-cip-color" or "#d33c3c")
	conversionMenu.windowConvertDust.dustButton:setEnabled(var_44_2 <= var_44_1)
	conversionMenu.windowConvertDust.dustButton.locked:setVisible(var_44_1 < var_44_2)
	conversionMenu.windowConvertSlivers.itemCount.amount:setText(ForgeSystem.totalSlivers)
	conversionMenu.windowConvertSlivers.itemCount.amount:setColor(var_44_0:getResourceValue(ResourceForgeSlivers) >= ForgeSystem.totalSlivers and "$var-text-cip-color" or "#d33c3c")
	conversionMenu.windowConvertSlivers.sliverButton:setEnabled(var_44_0:getResourceValue(ResourceForgeSlivers) >= ForgeSystem.totalSlivers)
	conversionMenu.windowConvertSlivers.sliverButton.locked:setVisible(var_44_0:getResourceValue(ResourceForgeSlivers) < ForgeSystem.totalSlivers)

	local var_44_3 = 100 - ForgeSystem.dustCost + (ForgeSystem.maxPlayerDust - 100)

	conversionMenu.windowIncreaseDustLimit.itemCount.amount:setText(var_44_3)
	conversionMenu.windowIncreaseDustLimit.itemCount.amount:setColor(var_44_3 <= var_44_1 and "$var-text-cip-color" or "#d33c3c")
	conversionMenu.windowIncreaseDustLimit.currentDust:setText(ForgeSystem.maxPlayerDust)
	conversionMenu.windowIncreaseDustLimit.nextDust:setText("to " .. math.min(ForgeSystem.maxPlayerDust + 1, ForgeSystem.maxDust))

	if ForgeSystem.maxPlayerDust >= ForgeSystem.maxDust then
		conversionMenu.windowIncreaseDustLimit.baseText:setText("Maximum Reached")
		conversionMenu.windowIncreaseDustLimit.currentDust:setVisible(false)
		conversionMenu.windowIncreaseDustLimit.img1:setVisible(false)
		conversionMenu.windowIncreaseDustLimit.img2:setVisible(false)
		conversionMenu.windowIncreaseDustLimit.nextDust:setVisible(false)
	else
		conversionMenu.windowIncreaseDustLimit.baseText:setText("Raise limit from")
		conversionMenu.windowIncreaseDustLimit.currentDust:setVisible(true)
		conversionMenu.windowIncreaseDustLimit.img1:setVisible(true)
		conversionMenu.windowIncreaseDustLimit.img2:setVisible(true)
		conversionMenu.windowIncreaseDustLimit.nextDust:setVisible(true)
	end

	conversionMenu.windowIncreaseDustLimit.increaseButton:setEnabled(var_44_3 <= var_44_1 and ForgeSystem.maxPlayerDust < ForgeSystem.maxDust)
	conversionMenu.windowIncreaseDustLimit.increaseButton.locked:setVisible(not (var_44_3 <= var_44_1) or not (ForgeSystem.maxPlayerDust < ForgeSystem.maxDust))
end

function ForgeSystem.onForgeHistory(arg_45_0)
	historyMenu.historyList:destroyChildren()

	local var_45_0 = {
		"#414141",
		"#484848"
	}

	for iter_45_0, iter_45_1 in ipairs(arg_45_0) do
		local var_45_1 = g_ui.createWidget("HistoryForgePanel", historyMenu.historyList)
		local var_45_2 = var_45_0[(iter_45_0 - 1) % #var_45_0 + 1]

		var_45_1:setHeight(30)

		if iter_45_0 == 1 then
			var_45_1:setMarginTop(16)
		end

		var_45_1:setBackgroundColor(var_45_2)
		var_45_1.date:setText(os.date("%Y-%m-%d, %X", iter_45_1[1]))
		var_45_1.date:setColor("$var-text-cip-color")

		local var_45_3
		local var_45_4
		local var_45_5

		if iter_45_1[2] == 0 then
			var_45_3 = "Fusion"
			var_45_5 = "$var-text-cip-color"
		elseif iter_45_1[2] == 1 then
			var_45_3 = "Transfer"
			var_45_5 = "$var-text-cip-color"
		else
			var_45_3 = "Conversion"
			var_45_5 = "$var-text-cip-color-blue"
		end

		var_45_1.action:setText(var_45_3)
		var_45_1.action:setColor(var_45_5)
		var_45_1.details:setText(iter_45_1[3])
		var_45_1.details:setColor("$var-text-cip-color")
	end
end
