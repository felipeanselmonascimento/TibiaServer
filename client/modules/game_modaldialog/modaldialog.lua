modalDialog = nil
lastDialogChoices = 0
lastDialogChoice = 0
lastDialogAnswer = 0

function init()
	g_ui.importStyle("modaldialog")
	connect(g_game, {
		onModalDialog = onModalDialog,
		onGameEnd = destroyDialog
	})

	local var_1_0 = rootWidget:recursiveGetChildById("modalDialog")

	if var_1_0 then
		modalDialog = var_1_0
	end
end

function terminate()
	disconnect(g_game, {
		onModalDialog = onModalDialog,
		onGameEnd = destroyDialog
	})
end

function destroyDialog()
	if modalDialog then
		modalDialog:destroy()

		modalDialog = nil
	end

	g_client.setInputLockWidget(nil)
end

function onModalDialog(arg_4_0, arg_4_1, arg_4_2, arg_4_3, arg_4_4, arg_4_5, arg_4_6, arg_4_7)
	if modalDialog then
		return
	end

	modalDialog = g_ui.createWidget("ModalDialog", rootWidget)

	g_client.setInputLockWidget(modalDialog)

	local var_4_0 = modalDialog:recursiveGetChildById("messageLabel")
	local var_4_1 = modalDialog:recursiveGetChildById("choiceList")
	local var_4_2 = modalDialog:recursiveGetChildById("choiceScrollBar")
	local var_4_3 = modalDialog:recursiveGetChildById("buttonsPanel")

	var_4_0:setRichText(arg_4_2)
	var_4_1:focus()

	local var_4_4

	for iter_4_0 = 1, #arg_4_6 do
		local var_4_5 = arg_4_6[iter_4_0][1]
		local var_4_6 = arg_4_6[iter_4_0][2]
		local var_4_7 = g_ui.createWidget("ChoiceListLabel", var_4_1)

		var_4_7.choiceId = var_4_5

		var_4_7:setText(short_text(var_4_6, 28))

		if #var_4_6 > 28 then
			var_4_7:setTooltip(var_4_6)
		end

		var_4_7:setPhantom(false)
		var_4_7:setBackgroundColor(iter_4_0 % 2 == 0 and "#414141" or "#484848")
		var_4_7:setActionId(iter_4_0)

		var_4_4 = var_4_4 or var_4_7:getHeight()
	end

	if #arg_4_6 > 0 then
		if g_clock.millis() < lastDialogAnswer + 1000 and lastDialogChoices == #arg_4_6 then
			var_4_1:focusChild(var_4_1:getChildByIndex(lastDialogChoice))
		else
			var_4_1:focusChild(var_4_1:getFirstChild())
		end
	end

	local function var_4_8(arg_5_0)
		local var_5_0 = var_4_1:getFocusedChild()
		local var_5_1 = 255

		if var_5_0 then
			var_5_1 = var_5_0.choiceId
			lastDialogChoice = var_4_1:getChildIndex(var_5_0)
			lastDialogAnswer = g_clock.millis()
		end

		g_game.answerModalDialog(arg_4_0, arg_5_0, var_5_1)
		destroyDialog()
	end

	local var_4_9 = 0

	for iter_4_1 = 1, #arg_4_3 do
		local var_4_10 = arg_4_3[iter_4_1][1]
		local var_4_11 = arg_4_3[iter_4_1][2]
		local var_4_12 = g_ui.createWidget("ModalButton", var_4_3)

		var_4_12:setText(var_4_11)

		function var_4_12.onClick()
			var_4_8(var_4_10)
		end

		var_4_9 = var_4_9 + var_4_12:getWidth() + var_4_12:getMarginLeft() + var_4_12:getMarginRight()
	end

	local var_4_13 = 0

	if #arg_4_6 > 0 then
		var_4_1:setVisible(true)
		var_4_2:setVisible(true)

		var_4_13 = math.min(modalDialog.maximumChoices, math.max(modalDialog.minimumChoices, #arg_4_6)) * var_4_4
		var_4_13 = var_4_13 + var_4_1:getPaddingTop() + var_4_1:getPaddingBottom()
	end

	local var_4_14 = modalDialog:getPaddingLeft() + modalDialog:getPaddingRight()
	local var_4_15 = var_4_9 + var_4_14
	local var_4_16 = arg_4_2:gsub("{[^}]*}", ""):len()
	local var_4_17 = modalDialog.minimumWidth + 45
	local var_4_18 = var_4_16 > 150 and 550 or 350
	local var_4_19 = math.floor(var_4_16 * 7) + var_4_14 + 40
	local var_4_20 = math.max(var_4_17, math.min(var_4_18, math.max(var_4_15, var_4_19)))

	modalDialog:setWidth(var_4_20)
	var_4_0:setTextWrap(true)
	var_4_0:setWidth(modalDialog:getWidth() - var_4_14 - 26)
	var_4_0:setTextAlign(#arg_4_6 == 0 and AlignCenter or AlignLeft)

	local var_4_21 = 90
	local var_4_22 = var_4_0:getHeight()

	modalDialog:setHeight(var_4_21 + var_4_22 + var_4_13)

	function var_4_1.onDoubleClick()
		var_4_8(arg_4_4)
	end

	function modalDialog.onEnter()
		var_4_8(arg_4_4)
	end

	function modalDialog.onEscape()
		var_4_8(arg_4_5)
	end

	lastDialogChoices = #arg_4_6
end
