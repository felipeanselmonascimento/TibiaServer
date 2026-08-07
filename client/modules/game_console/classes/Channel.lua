Channel = {}
Channel.__index = Channel

function Channel.new()
	local var_1_0 = {
		ignoredChannels = {}
	}

	setmetatable(var_1_0, Channel)

	return var_1_0
end

function Channel.setChannelWindow(arg_2_0, arg_2_1)
	if arg_2_0.window then
		arg_2_0.window:destroy()
	end

	arg_2_0.window = arg_2_1
end

function Channel.doChannelListSubmit(arg_3_0)
	local var_3_0 = arg_3_0.window.contentPanel:getChildById("channelList")
	local var_3_1 = arg_3_0.window.contentPanel:getChildById("openPrivateChannelWith"):getText()

	if var_3_1 ~= "" then
		if var_3_1:lower() ~= g_game.getCharacterName():lower() then
			g_game.openPrivateChannel(var_3_1)
		else
			modules.game_textmessage.displayFailureMessage("You cannot create a private chat channel with yourself.")
		end
	else
		local var_3_2 = var_3_0:getFocusedChild()

		if not var_3_2 then
			return
		end

		Options.addChannel(var_3_2.channelId, false)

		local var_3_3 = var_3_2.channelData and var_3_2.channelData[2] or var_3_2:getText()

		if var_3_3 == "NPCs" then
			g_chat:addTabMessages("NPCs", true)
			g_chat:addChannelConfig("NPCs", var_3_2.channelId)
		elseif var_3_2.channelId == OWNER_CHANNEL_ID then
			g_game.openOwnChannel()
		elseif var_3_2.channelId == LOOT_CHANNEL_ID then
			arg_3_0:onOpenChannel(var_3_2.channelId, var_3_3)
			g_chat:addChannelConfig(var_3_3, var_3_2.channelId)
		else
			g_chat:addChannelConfig(var_3_3, var_3_2.channelId)
			g_game.joinChannel(var_3_2.channelId)
		end
	end

	g_client.setInputLockWidget(nil)
	arg_3_0.window:destroy()
end

function Channel.onChannelListFocusChange(arg_4_0, arg_4_1, arg_4_2, arg_4_3)
	if not arg_4_2 then
		return
	end

	if arg_4_3 then
		local var_4_0 = arg_4_3:getActionId()

		arg_4_3:setBackgroundColor(var_4_0 % 2 == 0 and "#484848" or "#414141")
		arg_4_3:setColor(arg_4_3.channelData and arg_4_3.channelData[3] and "#f7af60" or "$var-text-cip-color")
	end

	arg_4_2:setBackgroundColor("#585858")
	arg_4_2:setColor(arg_4_2.channelData and arg_4_2.channelData[3] and "$var-text-cip-store-sale" or "$var-text-cip-color-highlight")
end

function Channel.onChannelList(arg_5_0, arg_5_1)
	table.insert(arg_5_1, {
		0,
		"NPCs"
	})
	doCreateChannelWindow()
	g_client.setInputLockWidget(arg_5_0.window)

	local var_5_0 = arg_5_0.window.contentPanel:getChildById("channelList")

	arg_5_0.window:insertLuaCall("onEnter")

	function arg_5_0.window.onEnter()
		arg_5_0:doChannelListSubmit()
	end

	arg_5_0.window:insertLuaCall("onDestroy")

	function arg_5_0.window.onDestroy()
		g_client.setInputLockWidget(nil)

		arg_5_0.window = nil

		m_interface.getRootPanel():focus()
	end

	local var_5_1 = 0

	for iter_5_0, iter_5_1 in pairs(arg_5_1) do
		local var_5_2 = iter_5_1[1]
		local var_5_3 = iter_5_1[2]
		local var_5_4 = iter_5_1[3]

		if #var_5_3 > 0 then
			local var_5_5 = g_ui.createWidget("ChannelListLabel", var_5_0)

			var_5_5.channelId = var_5_2

			var_5_5:setHeight(16)

			local var_5_6 = var_5_1 % 2 == 0 and "#484848" or "#414141"

			var_5_5:setText(var_5_3)
			var_5_5:setColor(var_5_4 and "#f7af60" or "$var-text-cip-color")
			var_5_5:setBackgroundColor(var_5_6)
			var_5_5:setActionId(var_5_1)
			var_5_5:setPhantom(false)

			function var_5_5.onDoubleClick()
				arg_5_0:doChannelListSubmit()
			end

			var_5_5.channelData = iter_5_1
		end

		var_5_1 = var_5_1 + 1
	end

	function var_5_0.onChildFocusChange(arg_9_0, arg_9_1, arg_9_2)
		Channel:onChannelListFocusChange(arg_9_0, arg_9_1, arg_9_2)
	end

	var_5_0:focusChild(var_5_0:getFirstChild())
end

function Channel.onOpenChannel(arg_10_0, arg_10_1, arg_10_2, arg_10_3, arg_10_4)
	local var_10_0 = g_chat:getTabByName(arg_10_2)

	if var_10_0 then
		g_chat:getTabBar():forceFocusTab(arg_10_1, arg_10_2)

		return var_10_0
	end

	local var_10_1 = g_chat:addTabMessages(arg_10_2, false)

	var_10_1:setId(arg_10_1)
	var_10_1:setGlobal(arg_10_4)
	var_10_1:getWidget():setCustomState("globalchannel", arg_10_4)
	g_chat:addChannelConfig(arg_10_2, arg_10_1)

	if g_chat and g_chat.reorderTabsBySidebarOptions then
		g_chat:reorderTabsBySidebarOptions()
	end

	if arg_10_1 == HELP_CHANNEL then
		var_10_1:addMessage("", 0, MessageModes.ChannelManagement, tr("Welcome to the Support Channel! Feel free to ask questions concerning client controls, general game play, use of accounts and the official homepage. In-depth questions about the content of the game will not be answered. Experienced players will be glad to help you to the best of theirknowledge. Keep in mind that this is not a chat channel for general conversations. Therefore please limit your statements to relevant questions and answers."), 0)
	end

	if arg_10_3 and #arg_10_3 > 0 then
		local var_10_2 = "Channel participants: "

		for iter_10_0, iter_10_1 in pairs(arg_10_3) do
			var_10_2 = var_10_2 .. iter_10_1

			if iter_10_0 < #arg_10_3 then
				var_10_2 = var_10_2 .. ", "
			else
				var_10_2 = var_10_2 .. "."
			end
		end

		var_10_1:addMessage("", 0, MessageModes.ChannelManagement, var_10_2, 0)
	end

	return var_10_1
end

function Channel.onCloseChannel(arg_11_0, arg_11_1)
	g_chat:removeTabById(arg_11_1)
	Options.removeChannel(arg_11_1)
end

function Channel.onOpenPrivateChannel(arg_12_0, arg_12_1, arg_12_2, arg_12_3, arg_12_4)
	local var_12_0 = g_chat:getTabByName(arg_12_1)

	if var_12_0 then
		g_chat:getTabBar():forceFocusTab(-1, arg_12_1)

		return var_12_0
	end

	if arg_12_2 == nil then
		arg_12_2 = true
	end

	local var_12_1 = g_chat:addTabMessages(arg_12_1, arg_12_2)

	var_12_1:setPrivate(true)
	var_12_1:setWorldId(arg_12_3)
	var_12_1:setGlobal(arg_12_4)
	var_12_1:getWidget():setCustomState("globalchannel", arg_12_4)

	if arg_12_4 then
		var_12_1:addMessage("", 0, MessageModes.ChannelManagement, tr("Attention! You are starting a conversation with a player from another world."), 0)
	end

	return var_12_1
end

function Channel.onOpenOwnPrivateChannel(arg_13_0, arg_13_1, arg_13_2)
	local var_13_0 = g_chat:addTabMessages(arg_13_2, true)

	var_13_0:setId(arg_13_1)
	var_13_0:setOwnerPrivate(true)
end

function Channel.onChannelEvent(arg_14_0, arg_14_1, arg_14_2, arg_14_3)
	local var_14_0 = ChannelEventFormats[arg_14_3]

	if not var_14_0 then
		print(("Unknown channel event type (%d)."):format(arg_14_3))

		return
	end

	local var_14_1 = g_chat:getTabById(arg_14_1)

	if var_14_1 then
		var_14_1:addMessage("", 0, MessageModes.ChannelManagement, var_14_0:format(arg_14_2), 0)
	end
end
