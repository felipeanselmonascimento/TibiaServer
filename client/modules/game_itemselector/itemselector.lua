local var_0_0

function init()
	g_ui.importStyle("itemselector")
	connect(g_game, {
		onGameEnd = destroyWindow
	})
end

function terminate()
	disconnect(g_game, {
		onGameEnd = destroyWindow
	})
	destroyWindow()
end

function destroyWindow()
	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end
end

function show(arg_4_0)
	if not arg_4_0 then
		return
	end

	if var_0_0 then
		destroyWindow()
	end

	local var_4_0 = g_ui.createWidget("ItemSelectorWindow", rootWidget)

	local function var_4_1()
		var_4_0:destroy()

		if var_4_0 == var_0_0 then
			var_0_0 = nil
		end
	end

	local function var_4_2()
		arg_4_0:setItem(Item.create(var_4_0.item:getItemId(), var_4_0.item:getItemCount()))
		var_4_1()
	end

	local function var_4_3()
		var_4_0.item:setItemId(0)
		var_4_0.item:setItemCount(0)
		var_4_2()
	end

	var_4_0.clearButton.onClick = var_4_3
	var_4_0.okButton.onClick = var_4_2
	var_4_0.cancelButton.onClick = var_4_1
	var_4_0.onEnter = var_4_2
	var_4_0.onEscape = var_4_1

	var_4_0.item:setItem(Item.create(arg_4_0:getItemId(), arg_4_0:getItemCount()))
	var_4_0.itemId:setValue(arg_4_0:getItemId())

	if arg_4_0:getItemCount() > 1 then
		var_4_0.itemCount:setValue(arg_4_0:getItemCount())
	end

	function var_4_0.itemId.onValueChange(arg_8_0, arg_8_1)
		var_4_0.item:setItemId(arg_8_1)
	end

	function var_4_0.itemCount.onValueChange(arg_9_0, arg_9_1)
		var_4_0.item:setItemCount(arg_9_1)
	end

	var_0_0 = var_4_0

	var_0_0:raise()
	var_0_0:focus()
end

function hide()
	destroyWindow()
end
