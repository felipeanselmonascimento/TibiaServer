Communication = {
	ignoreOthersWorlds = false,
	allowVIPs = false,
	yelling = false,
	privateMessages = false,
	useWhiteList = true,
	useIgnoreList = true,
	ignoredPlayers = {},
	whitelistedPlayers = {}
}
Communication.__index = Communication

function Communication.setWindow(arg_1_0, arg_1_1)
	arg_1_0.window = arg_1_1
end

function Communication.loadSettings(arg_2_0)
	arg_2_0.whitelistedPlayers = {}
	arg_2_0.ignoredPlayers = {}

	local var_2_0 = g_settings.getNode("IgnorePlayers")

	if var_2_0 then
		for iter_2_0, iter_2_1 in pairs(var_2_0) do
			table.insert(arg_2_0.ignoredPlayers, iter_2_1)
		end
	end

	local var_2_1 = g_settings.getNode("WhitelistedPlayers")

	if var_2_1 then
		for iter_2_2, iter_2_3 in pairs(var_2_1) do
			table.insert(arg_2_0.whitelistedPlayers, iter_2_3)
		end
	end

	arg_2_0.useIgnoreList = g_settings.getBoolean("UseIgnoreList")
	arg_2_0.useWhiteList = g_settings.getBoolean("UseWhiteList")
	arg_2_0.privateMessages = g_settings.getBoolean("IgnorePrivateMessages")
	arg_2_0.yelling = g_settings.getBoolean("IgnoreYelling")
	arg_2_0.allowVIPs = g_settings.getBoolean("AllowVIPs")
	arg_2_0.ignoreOthersWorlds = g_settings.getBoolean("IgnoreOthersWorlds")
end

function Communication.saveSettings(arg_3_0)
	local var_3_0 = {}
	local var_3_1 = arg_3_0:getIgnoredPlayers()

	for iter_3_0 = 1, #var_3_1 do
		table.insert(var_3_0, var_3_1[iter_3_0])
	end

	local var_3_2 = {}
	local var_3_3 = arg_3_0:getWhitelistedPlayers()

	for iter_3_1 = 1, #var_3_3 do
		table.insert(var_3_2, var_3_3[iter_3_1])
	end

	g_settings.set("UseIgnoreList", arg_3_0.useIgnoreList)
	g_settings.set("UseWhiteList", arg_3_0.useWhiteList)
	g_settings.set("IgnorePrivateMessages", arg_3_0.privateMessages)
	g_settings.set("IgnoreYelling", arg_3_0.yelling)
	g_settings.setNode("IgnorePlayers", var_3_0)
	g_settings.setNode("WhitelistedPlayers", var_3_2)
	g_settings.set("IgnoreOthersWorlds", arg_3_0.ignoreOthersWorlds)
end

function Communication.getIgnoredPlayers(arg_4_0)
	return arg_4_0.ignoredPlayers
end

function Communication.getWhitelistedPlayers(arg_5_0)
	return arg_5_0.whitelistedPlayers
end

function Communication.isUsingIgnoreList(arg_6_0)
	return arg_6_0.useIgnoreList
end

function Communication.isUsingWhiteList(arg_7_0)
	return arg_7_0.useWhiteList
end

function Communication.isIgnored(arg_8_0, arg_8_1)
	return table.find(arg_8_0.ignoredPlayers, arg_8_1, true)
end

function Communication.addIgnoredPlayer(arg_9_0, arg_9_1)
	if arg_9_0:isIgnored(arg_9_1) then
		return
	end

	table.insert(arg_9_0.ignoredPlayers, arg_9_1)

	arg_9_0.useIgnoreList = true

	local var_9_0 = modules.game_console.getTabByName("Server Log") and "Server Log"
	local var_9_1 = tr("You are now ignoring player %s.", arg_9_1)

	modules.game_console.addText(var_9_1, MessageModes.ChannelManagement, var_9_0)
end

function Communication.removeIgnoredPlayer(arg_10_0, arg_10_1)
	table.removevalue(arg_10_0.ignoredPlayers, arg_10_1)

	local var_10_0 = modules.game_console.getTabByName("Server Log") and "Server Log"
	local var_10_1 = tr("You are no longer ignoring player %s.", arg_10_1)

	modules.game_console.addText(var_10_1, MessageModes.ChannelManagement, var_10_0)
end

function Communication.isWhitelisted(arg_11_0, arg_11_1)
	return table.find(arg_11_0.whitelistedPlayers, arg_11_1, true)
end

function Communication.addWhitelistedPlayer(arg_12_0, arg_12_1)
	if arg_12_0:isWhitelisted(arg_12_1) then
		return
	end

	table.insert(arg_12_0.whitelistedPlayers, arg_12_1)
end

function Communication.removeWhitelistedPlayer(arg_13_0, arg_13_1)
	table.removevalue(arg_13_0.whitelistedPlayers, arg_13_1)
end

function Communication.isIgnoringPrivate(arg_14_0)
	return arg_14_0.privateMessages
end

function Communication.isIgnoringYelling(arg_15_0)
	return arg_15_0.yelling
end

function Communication.isAllowingVIPs(arg_16_0)
	return arg_16_0.allowVIPs
end

function Communication.isIgnoringOthersWorlds(arg_17_0)
	return arg_17_0.ignoreOthersWorlds
end

function Communication.onClickIgnoreButton(arg_18_0)
	if arg_18_0.window then
		arg_18_0.window:destroy()

		arg_18_0.window = nil
	end

	doCreateCommunicationWindow()
	g_client.setInputLockWidget(arg_18_0.window)

	local var_18_0 = arg_18_0.window:getChildById("ignoreList")
	local var_18_1 = arg_18_0.window:getChildById("whiteList")

	arg_18_0.window:insertLuaCall("onDestroy")

	function arg_18_0.window.onDestroy()
		g_client.setInputLockWidget(nil)

		arg_18_0.window = nil
	end

	local var_18_2 = arg_18_0.window:recursiveGetChildById("checkboxUseIgnoreList")

	var_18_2:setChecked(arg_18_0.useIgnoreList)

	local var_18_3 = arg_18_0.window:recursiveGetChildById("checkboxUseWhiteList")

	var_18_3:setChecked(arg_18_0.useWhiteList)

	local var_18_4 = arg_18_0.window:getChildById("buttonIgnoreRemove")

	var_18_4:disable()

	function var_18_0.onChildFocusChange()
		var_18_4:enable()
	end

	function var_18_4.onClick()
		local var_21_0 = var_18_0:getFocusedChild()

		if var_21_0 then
			var_18_0:removeChild(var_21_0)
			var_21_0:destroy()
		end

		var_18_4:disable()
	end

	local var_18_5 = arg_18_0.window:getChildById("buttonWhitelistRemove")

	var_18_5:disable()

	function var_18_1.onChildFocusChange()
		var_18_5:enable()
	end

	function var_18_5.onClick()
		local var_23_0 = var_18_1:getFocusedChild()

		if var_23_0 then
			var_18_1:removeChild(var_23_0)
			var_23_0:destroy()
		end

		var_18_5:disable()
	end

	local var_18_6 = {}
	local var_18_7 = arg_18_0.window:getChildById("ignoreNameEdit")
	local var_18_8 = arg_18_0.window:getChildById("buttonIgnoreAdd")

	local function var_18_9()
		local var_24_0 = var_18_7:getText()

		if var_24_0 == "" then
			return
		end

		if table.find(arg_18_0:getIgnoredPlayers(), var_24_0) then
			return
		end

		if table.find(var_18_6, var_24_0) then
			return
		end

		g_ui.createWidget("IgnoreListLabel", var_18_0):setText(var_24_0)
		table.insert(var_18_6, var_24_0)
		var_18_7:setText("")
	end

	var_18_8.onClick = var_18_9

	local var_18_10 = {}
	local var_18_11 = arg_18_0.window:getChildById("whitelistNameEdit")
	local var_18_12 = arg_18_0.window:getChildById("buttonWhitelistAdd")

	local function var_18_13()
		local var_25_0 = var_18_11:getText()

		if var_25_0 == "" then
			return
		end

		if table.find(arg_18_0:getWhitelistedPlayers(), var_25_0) then
			return
		end

		if table.find(var_18_10, var_25_0) then
			return
		end

		g_ui.createWidget("WhiteListLabel", var_18_1):setText(var_25_0)
		table.insert(var_18_10, var_25_0)
		var_18_11:setText("")
	end

	var_18_12.onClick = var_18_13

	arg_18_0.window:insertLuaCall("onEnter")

	function arg_18_0.window.onEnter()
		if var_18_11:isFocused() then
			var_18_13()
		elseif var_18_7:isFocused() then
			var_18_9()
		end
	end

	local var_18_14 = arg_18_0.window:recursiveGetChildById("checkboxIgnorePrivateMessages")

	var_18_14:setChecked(arg_18_0.privateMessages)

	local var_18_15 = arg_18_0.window:recursiveGetChildById("checkboxIgnoreYelling")

	var_18_15:setChecked(arg_18_0.yelling)

	local var_18_16 = arg_18_0.window:recursiveGetChildById("checkboxAllowVIPs")

	var_18_16:setChecked(arg_18_0.allowVIPs)

	local var_18_17 = arg_18_0.window:recursiveGetChildById("checkboxIgnoreOthersWorlds")

	var_18_17:setChecked(arg_18_0.ignoreOthersWorlds)

	arg_18_0.window:recursiveGetChildById("buttonSave").onClick = function()
		arg_18_0.ignoredPlayers = {}

		for iter_27_0 = 1, var_18_0:getChildCount() do
			arg_18_0:addIgnoredPlayer(var_18_0:getChildByIndex(iter_27_0):getText())
		end

		arg_18_0.whitelistedPlayers = {}

		for iter_27_1 = 1, var_18_1:getChildCount() do
			arg_18_0:addWhitelistedPlayer(var_18_1:getChildByIndex(iter_27_1):getText())
		end

		arg_18_0.useIgnoreList = var_18_2:isChecked()
		arg_18_0.useWhiteList = var_18_3:isChecked()
		arg_18_0.yelling = var_18_15:isChecked()
		arg_18_0.privateMessages = var_18_14:isChecked()
		arg_18_0.allowVIPs = var_18_16:isChecked()
		arg_18_0.ignoreOthersWorlds = var_18_17:isChecked()

		arg_18_0.window:destroy()
	end
	arg_18_0.window:recursiveGetChildById("buttonCancel").onClick = function()
		g_client.setInputLockWidget(nil)
		arg_18_0.window:destroy()
	end

	local var_18_18 = arg_18_0:getIgnoredPlayers()

	for iter_18_0 = 1, #var_18_18 do
		g_ui.createWidget("IgnoreListLabel", var_18_0):setText(var_18_18[iter_18_0])
	end

	local var_18_19 = arg_18_0:getWhitelistedPlayers()

	for iter_18_1 = 1, #var_18_19 do
		g_ui.createWidget("WhiteListLabel", var_18_1):setText(var_18_19[iter_18_1])
	end
end
