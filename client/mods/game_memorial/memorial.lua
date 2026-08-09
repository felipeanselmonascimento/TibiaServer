memorialWindow = nil
goldenInfo = nil
royalInfo = nil
contentTextList = nil
goldenButton = nil
royalButton = nil

function init()
	memorialWindow = g_ui.displayUI("memorial")

	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onOutfitMemorial = onOutfitMemorial
	})

	contentTextList = memorialWindow:recursiveGetChildById("contentTextList")
	goldenButton = memorialWindow:recursiveGetChildById("goldenOutfitButton")
	royalButton = memorialWindow:recursiveGetChildById("royalCostumeButton")

	memorialWindow:hide()
end

function terminate()
	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onOutfitMemorial = onOutfitMemorial
	})
	memorialWindow:destroy()
end

function closeMemorial()
	memorialWindow:hide()
	g_client.setInputLockWidget(nil)
end

function online()
	closeMemorial()
end

function offline()
	memorialWindow:hide()
	g_client.setInputLockWidget(nil)
end

function onOutfitMemorial(arg_6_0, arg_6_1)
	goldenInfo = arg_6_0
	royalInfo = arg_6_1

	memorialWindow:show(true)
	memorialWindow:raise()
	memorialWindow:focus()
	g_client.setInputLockWidget(memorialWindow)
	selectGoldenPanel()
end

function selectGoldenPanel()
	local var_7_0 = "          "
	local var_7_1 = "The Golden Outfit has not been acquired by anyone yet."
	local var_7_2 = ""

	if #goldenInfo.baseOutfit > 0 or #goldenInfo.firstAddon > 0 or #goldenInfo.secondAddon > 0 then
		var_7_1 = "The following characters have spent a fortune on a Golden Outfit:"
	end

	contentTextList:destroyChildren()

	local var_7_3 = g_ui.createWidget("MEListLabel", contentTextList)

	var_7_3:setText(var_7_1)
	var_7_3:setMarginTop(4)

	if #goldenInfo.secondAddon > 0 then
		local var_7_4 = tr("Full Outfit for %s gold:", formatMoney(goldenInfo.secondPrice, "."))
		local var_7_5 = g_ui.createWidget("MEListLabel", contentTextList)

		var_7_5:setText(var_7_4)
		var_7_5:setMarginTop(11)

		for iter_7_0, iter_7_1 in pairs(goldenInfo.secondAddon) do
			local var_7_6 = tr("%s- %s", var_7_0, iter_7_1.name)
			local var_7_7 = g_ui.createWidget("MEListLabel", contentTextList)

			var_7_7:setText(var_7_6)
			var_7_7:setMarginTop(-2)
		end
	end

	if #goldenInfo.firstAddon > 0 then
		local var_7_8 = tr("With One Addon for %s gold:", formatMoney(goldenInfo.firstPrice, "."))
		local var_7_9 = g_ui.createWidget("MEListLabel", contentTextList)

		var_7_9:setText(var_7_8)
		var_7_9:setMarginTop(11)

		for iter_7_2, iter_7_3 in pairs(goldenInfo.firstAddon) do
			local var_7_10 = tr("%s- %s", var_7_0, iter_7_3.name)
			local var_7_11 = g_ui.createWidget("MEListLabel", contentTextList)

			var_7_11:setText(var_7_10)
			var_7_11:setMarginTop(-2)
		end
	end

	if #goldenInfo.baseOutfit > 0 then
		local var_7_12 = tr("Basic Outfit for %s gold:", formatMoney(goldenInfo.basePrice, "."))
		local var_7_13 = g_ui.createWidget("MEListLabel", contentTextList)

		var_7_13:setText(var_7_12)
		var_7_13:setMarginTop(11)

		for iter_7_4, iter_7_5 in pairs(goldenInfo.baseOutfit) do
			local var_7_14 = tr("%s- %s", var_7_0, iter_7_5.name)
			local var_7_15 = g_ui.createWidget("MEListLabel", contentTextList)

			var_7_15:setText(var_7_14)
			var_7_15:setMarginTop(-2)
		end
	end

	goldenButton:setChecked(true)
	royalButton:setChecked(false)
end

function selectRoyalPanel()
	local var_8_0 = "          "
	local var_8_1 = "The Royal Costume has not been acquired by anyone yet"
	local var_8_2 = ""

	if #royalInfo.baseOutfit > 0 or #royalInfo.firstAddon > 0 or #royalInfo.secondAddon > 0 then
		var_8_1 = "The following characters have spent a fortune on a Royal Costume:"
	end

	contentTextList:destroyChildren()

	local var_8_3 = g_ui.createWidget("MEListLabel", contentTextList)

	var_8_3:setText(var_8_1)
	var_8_3:setMarginTop(4)

	if #royalInfo.secondAddon > 0 then
		local var_8_4 = tr("Full Outfit for %s Silver Tokens and %s Gold Tokens:", formatMoney(royalInfo.secondSilver, "."), formatMoney(royalInfo.secondGold, "."))
		local var_8_5 = g_ui.createWidget("MEListLabel", contentTextList)

		var_8_5:setText(var_8_4)
		var_8_5:setMarginTop(11)

		for iter_8_0, iter_8_1 in pairs(royalInfo.secondAddon) do
			local var_8_6 = tr("%s- %s", var_8_0, iter_8_1.name)
			local var_8_7 = g_ui.createWidget("MEListLabel", contentTextList)

			var_8_7:setText(var_8_6)
			var_8_7:setMarginTop(-2)
		end
	end

	if #royalInfo.firstAddon > 0 then
		local var_8_8 = tr("With One Addon for %s Silver Tokens and %s Gold Tokens:", formatMoney(royalInfo.firstSilver, "."), formatMoney(royalInfo.firstGold, "."))
		local var_8_9 = g_ui.createWidget("MEListLabel", contentTextList)

		var_8_9:setText(var_8_8)
		var_8_9:setMarginTop(11)

		for iter_8_2, iter_8_3 in pairs(royalInfo.firstAddon) do
			local var_8_10 = tr("%s- %s", var_8_0, iter_8_3.name)
			local var_8_11 = g_ui.createWidget("MEListLabel", contentTextList)

			var_8_11:setText(var_8_10)
			var_8_11:setMarginTop(-2)
		end
	end

	if #royalInfo.baseOutfit > 0 then
		local var_8_12 = tr("Basic Outfit for %s Silver Tokens and %s Gold Tokens:", formatMoney(royalInfo.baseSilver, "."), formatMoney(royalInfo.baseGold, "."))
		local var_8_13 = g_ui.createWidget("MEListLabel", contentTextList)

		var_8_13:setText(var_8_12)
		var_8_13:setMarginTop(11)

		for iter_8_4, iter_8_5 in pairs(royalInfo.baseOutfit) do
			local var_8_14 = tr("%s- %s", var_8_0, iter_8_5.name)
			local var_8_15 = g_ui.createWidget("MEListLabel", contentTextList)

			var_8_15:setText(var_8_14)
			var_8_15:setMarginTop(-2)
		end
	end

	royalButton:setChecked(true)
	goldenButton:setChecked(false)
end
