local var_0_0
local var_0_1
local var_0_2

function init()
	var_0_0 = g_ui.displayUI("r_exchange_card")

	var_0_0:hide()
	connect(g_game, {
		onGameEnd = hide,
		onExchangeCosmetic = onExchangeCosmetic
	})
end

function terminate()
	disconnect(g_game, {
		onGameEnd = hide,
		onExchangeCosmetic = onExchangeCosmetic
	})
end

function show()
	if not var_0_0 then
		return
	end

	var_0_0:show(true)
	var_0_0:raise()
	var_0_0:focus()
	g_ui.setInputLockWidget(var_0_0)
end

function hide()
	if not var_0_0 then
		return
	end

	var_0_0:hide()
	g_ui.setInputLockWidget(nil)
end

function onExchangeCosmetic(arg_5_0)
	if not var_0_0 then
		return
	end

	local var_5_0 = var_0_0:recursiveGetChildById("outfitPanel")
	local var_5_1 = var_0_0:recursiveGetChildById("mountPanel")
	local var_5_2 = var_0_0:recursiveGetChildById("outfitPanelScrollBar")
	local var_5_3 = var_0_0:recursiveGetChildById("mountPanelScrollBar")

	var_5_0:destroyChildren()
	var_5_1:destroyChildren()

	var_0_2 = nil

	local var_5_4 = false
	local var_5_5 = false

	for iter_5_0, iter_5_1 in ipairs(arg_5_0) do
		local var_5_6 = iter_5_1.isMount
		local var_5_7 = var_5_6 and var_5_1 or var_5_0
		local var_5_8 = g_ui.createWidget("OutfitInfoSlot", var_5_7)
		local var_5_9 = var_5_8:recursiveGetChildById("rewardOutfit")

		if var_5_6 then
			var_5_9:setOutfitId(iter_5_1.looktype)

			if iter_5_1.looktype >= 2716 and iter_5_1.looktype <= 2717 then
				var_5_9:setScale(0.9)
			end

			var_5_5 = true
		else
			local var_5_10 = g_game.getLocalPlayer():getOutfit()

			var_5_10.type = iter_5_1.looktype
			var_5_10.addons = 3
			var_5_10.mount = 0
			var_5_10.auraId = 0
			var_5_10.auxType = 0

			var_5_9:setOutfit(var_5_10)

			var_5_4 = true
		end

		var_5_9:setTooltip(iter_5_1.name)

		var_5_8.lookType = iter_5_1.looktype
		var_5_8.isMount = var_5_6

		function var_5_8.onClick(arg_6_0)
			if var_0_2 and var_0_2 ~= arg_6_0 then
				local var_6_0 = var_0_2:getChildById("selected")
				local var_6_1 = var_0_2:getChildById("selectedBorder")

				if var_6_0 then
					var_6_0:setVisible(false)
				end

				if var_6_1 then
					var_6_1:setVisible(false)
				end
			end

			var_0_2 = arg_6_0

			local var_6_2 = arg_6_0:getChildById("selected")
			local var_6_3 = arg_6_0:getChildById("selectedBorder")

			if var_6_2 then
				var_6_2:setVisible(true)
			end

			if var_6_3 then
				var_6_3:setVisible(true)
			end
		end
	end

	var_5_0:setVisible(var_5_4)
	var_5_2:setVisible(var_5_4)
	var_5_1:setVisible(var_5_5)
	var_5_3:setVisible(var_5_5)

	local var_5_11 = var_0_0:recursiveGetChildById("infoLabel")

	if var_5_5 and not var_5_4 then
		var_5_1:removeAnchor(AnchorTop)
		var_5_1:addAnchor(AnchorTop, var_5_11:getId(), AnchorBottom)
		var_5_1:setMarginTop(10)
	else
		var_5_1:removeAnchor(AnchorTop)
		var_5_1:addAnchor(AnchorTop, var_5_0:getId(), AnchorBottom)
		var_5_1:setMarginTop(5)
	end

	updateWindowSize(var_5_4, var_5_5)
	show()
end

function updateWindowSize(arg_7_0, arg_7_1)
	if not var_0_0 then
		return
	end

	if arg_7_0 and arg_7_1 then
		var_0_0:setHeight(311)
	else
		var_0_0:setHeight(208)
	end
end

function getSelectedCosmetic()
	return var_0_2
end

function onSubmitExchange()
	local var_9_0 = getSelectedCosmetic()

	if var_9_0 then
		g_game.sendExchangeCosmetic(var_9_0.lookType, var_9_0.isMount)
		hide()
	end
end

function doWarnCollect()
	if var_0_1 then
		var_0_1:destroy()
	end

	if var_0_0 then
		var_0_0:hide()
	end

	local function var_10_0()
		if var_0_1 then
			var_0_1:destroy()

			var_0_1 = nil
		end

		show()
	end

	local function var_10_1()
		if var_0_1 then
			var_0_1:destroy()

			var_0_1 = nil
		end

		scheduleEvent(function()
			modules.game_console.getConsole():focus()
			m_interface.getRootPanel():focus()
		end, 100)
		onSubmitExchange()
	end

	local var_10_2 = getSelectedCosmetic()

	if not var_10_2 then
		return
	end

	local var_10_3 = "Are you sure you want to collect this outfit and its addons?"
	local var_10_4 = "Are you sure you want to collect this mount?"

	var_0_1 = displayGeneralBox("Warning", (var_10_2.isMount and var_10_4 or var_10_3) .. "\nThey will be absorbed by the card, and this action is irreversible.", {
		{
			text = tr("Yes"),
			callback = var_10_1
		},
		{
			text = tr("No"),
			callback = var_10_0
		}
	}, yesFunction, noFunction)
end
