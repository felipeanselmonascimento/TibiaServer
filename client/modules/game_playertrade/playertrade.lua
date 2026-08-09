tradeWindow = nil

function init()
	g_ui.importStyle("tradewindow")
	connect(g_game, {
		onOwnTrade = onGameOwnTrade,
		onCounterTrade = onGameCounterTrade,
		onCloseTrade = onGameCloseTrade,
		onGameEnd = onGameCloseTrade
	})
end

function terminate()
	disconnect(g_game, {
		onOwnTrade = onGameOwnTrade,
		onCounterTrade = onGameCounterTrade,
		onCloseTrade = onGameCloseTrade,
		onGameEnd = onGameCloseTrade
	})

	if tradeWindow then
		tradeWindow:destroy()
	end
end

function createTrade()
	tradeWindow = g_ui.createWidget("TradeWindow", m_interface.getRightPanel())

	function tradeWindow.onClose()
		g_game.rejectTrade()
		tradeWindow:hide()
	end

	tradeWindow:setup()
	m_interface.addToPanelsWithPriority(tradeWindow, true)
end

function fillTrade(arg_5_0, arg_5_1, arg_5_2)
	if not tradeWindow then
		createTrade()
	end

	local var_5_0
	local var_5_1

	if arg_5_2 then
		var_5_0 = tradeWindow:recursiveGetChildById("counterTradeContainer")
		var_5_1 = tradeWindow:recursiveGetChildById("counterTradeLabel")

		tradeWindow:recursiveGetChildById("acceptButton"):show()
		tradeWindow:recursiveGetChildById("waitForCounter"):hide()
		tradeWindow:recursiveGetChildById("rejectButton"):setText("Reject")
	else
		var_5_0 = tradeWindow:recursiveGetChildById("ownTradeContainer")
		var_5_1 = tradeWindow:recursiveGetChildById("ownTradeLabel")
	end

	var_5_1:setText(short_text(string.capitalize(arg_5_0), 12))
	var_5_1:setTooltip(arg_5_0)
	tradeWindow:setContentMinimumHeight(76)

	for iter_5_0, iter_5_1 in ipairs(arg_5_1) do
		local var_5_2 = g_ui.createWidget("Item", var_5_0)

		var_5_2:setItem(iter_5_1)
		var_5_2:setVirtual(true)
		var_5_2:setMargin(0)

		function var_5_2.onClick()
			g_game.inspectTrade(arg_5_2, iter_5_0 - 1)
		end
	end
end

function onGameOwnTrade(arg_7_0, arg_7_1)
	fillTrade(arg_7_0, arg_7_1, false)
end

function onGameCounterTrade(arg_8_0, arg_8_1)
	fillTrade(arg_8_0, arg_8_1, true)
end

function onGameCloseTrade()
	if tradeWindow then
		tradeWindow:destroy()

		tradeWindow = nil
	end
end
