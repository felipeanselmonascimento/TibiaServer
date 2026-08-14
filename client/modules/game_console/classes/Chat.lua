Chat = {}

function Chat.new(arg_1_0, arg_1_1)
	local var_1_0 = {
		orangeTalkEnabled = false,
		loadeddefaultchannel = false,
		ownPrivateTab = false,
		currentMessageIndex = 0,
		currentTab = "",
		textEdit = ConsoleTextEdit,
		contentPanel = arg_1_0:recursiveGetChildById("consoleContentPanel"),
		tabBar = arg_1_0:recursiveGetChildById("consoleTabBar"),
		buffer = arg_1_0:recursiveGetChildById("consoleBuffer"),
		sayButton = arg_1_0:recursiveGetChildById("sayModeButton"),
		closeChannelButton = arg_1_0:recursiveGetChildById("closeChannelButton"),
		readOnly = arg_1_0:recursiveGetChildById("readOnly"),
		readOnlyPanel = arg_1_0:recursiveGetChildById("consoleReadyOnlyPanel"),
		readOnlyBuffer = arg_1_0:recursiveGetChildById("consoleReadyOnlyBuffer"),
		orangeTalkButton = arg_1_0:recursiveGetChildById("orangeTalkButton"),
		nextChannelButton = arg_1_0:getChildById("nextChannelButton"),
		readOnlyLabels = {},
		tabs = {},
		tabsById = {},
		tabsByName = {},
		tabsServerLog = {},
		labels = {},
		maxMessages = arg_1_1,
		messageHistory = {},
		t_consoleTextEdit = rootWidget:recursiveGetChildById("t_consoleTextEdit"),
		customColorChat = {
			3,
			17
		}
	}

	setmetatable(var_1_0, {
		__index = Chat
	})
	var_1_0:setup()

	return var_1_0
end

function Chat.terminate(arg_2_0)
	for iter_2_0, iter_2_1 in ipairs(arg_2_0.tabs) do
		iter_2_1:stopSlowMode()
	end

	arg_2_0.t_consoleTextEdit = nil
	arg_2_0.textEdit = nil
	arg_2_0.contentPanel = nil
	arg_2_0.tabBar = nil
	arg_2_0.buffer = nil
	arg_2_0.sayButton = nil
	arg_2_0.closeChannelButton = nil
	arg_2_0.readOnly = nil
	arg_2_0.readOnlyPanel = nil
	arg_2_0.readOnlyBuffer = nil
	arg_2_0.orangeTalkEnabled = false
	arg_2_0.nextChannelButton = false
end

function Chat.setOwnPrivateChat(arg_3_0, arg_3_1)
	arg_3_0.ownPrivateTab = arg_3_1
end

function Chat.isOrangeTalkEnabled(arg_4_0)
	return arg_4_0.orangeTalkEnabled
end

function Chat.hasOwnPrivateTab(arg_5_0, arg_5_1)
	return arg_5_0.ownPrivateTab
end

function Chat.onTabChange(arg_6_0, arg_6_1)
	arg_6_0:clearSelection()
	ConsoleHelperBarConfig:reset()

	local var_6_0 = arg_6_0:getTabByName(arg_6_0.currentTab)

	if var_6_0 then
		var_6_0:stopSlowMode()
		var_6_0:setCurrent(false)
	end

	local var_6_1 = arg_6_0:getTabByName(arg_6_1.fullName)

	if var_6_1 then
		arg_6_0.currentTab = var_6_1:getName()

		var_6_1:setCurrent(true)

		if var_6_1:isServerLogChat() or var_6_1:isLocalChat() or var_6_1:isSpellChannel() or var_6_1:isRaidChannel() then
			arg_6_0.closeChannelButton:hide()
		else
			arg_6_0.closeChannelButton:show()
		end

		if var_6_1:isLocalChat() then
			arg_6_0.textEdit:setColor("#dfdfdf")
		else
			arg_6_0.textEdit:setColor("#9f9ffe")
		end

		var_6_1:updateLabels()
		arg_6_0:onSelectTab()
	end

	local var_6_2 = g_game.getLocalPlayer() and g_game.getLocalPlayer():getGroupType() or 0

	if var_6_2 >= GroupTypes.GroupTutor and var_6_2 <= GroupTypes.GroupSeniorTutor and var_6_1 and table.contains(arg_6_0.customColorChat, var_6_1:getId()) then
		arg_6_0.orangeTalkButton:setVisible(true)
		arg_6_0.nextChannelButton:addAnchor(AnchorRight, arg_6_0.orangeTalkButton:getId(), AnchorLeft)
	else
		arg_6_0.nextChannelButton:addAnchor(AnchorRight, arg_6_0.closeChannelButton:isVisible() and arg_6_0.closeChannelButton:getId() or "channelsButton", AnchorLeft)
		arg_6_0.orangeTalkButton:setVisible(false)
	end
end

function Chat.setupLabel(arg_7_0, arg_7_1, arg_7_2)
	function arg_7_1.onMouseRelease(arg_8_0, arg_8_1, arg_8_2)
		if arg_7_1.message then
			arg_7_1.message:handleMouseRelease(arg_8_0, arg_8_1, arg_8_2)
		end
	end

	function arg_7_1.onMousePress(arg_9_0, arg_9_1, arg_9_2)
		if arg_9_2 == MouseLeftButton then
			arg_7_0:clearSelection(arg_7_2)
		end
	end

	function arg_7_1.onDragEnter(arg_10_0, arg_10_1)
		arg_7_0:clearSelection(arg_7_2)

		return true
	end

	function arg_7_1.onDragLeave(arg_11_0, arg_11_1, arg_11_2)
		if arg_7_1.message then
			arg_7_1.message:handleDragLeave(arg_11_0)
		end

		return true
	end

	function arg_7_1.onDragMove(arg_12_0, arg_12_1, arg_12_2)
		if arg_7_1.message then
			arg_7_1.message:handleDragMove(arg_12_0, arg_12_1)
		end

		return true
	end

	function arg_7_1.onDoubleClick(arg_13_0, arg_13_1)
		if arg_7_1.message then
			arg_7_1.message:selectWordFromPos(arg_13_0, arg_7_2)
		end

		return true
	end
end

function Chat.setup(arg_14_0)
	for iter_14_0 = 1, arg_14_0.maxMessages do
		local var_14_0 = g_ui.createWidget("ConsoleLabel", arg_14_0.buffer)

		var_14_0:hide()
		var_14_0:setId("Label_" .. iter_14_0)

		var_14_0.readOnly = false

		arg_14_0:setupLabel(var_14_0, arg_14_0.buffer)
		table.insert(arg_14_0.labels, var_14_0)

		local var_14_1 = g_ui.createWidget("ConsoleLabel", arg_14_0.readOnlyBuffer)

		var_14_1:hide()
		var_14_1:setId("ReadOnlyLabel_" .. iter_14_0)

		var_14_1.readOnly = true

		arg_14_0:setupLabel(var_14_1, arg_14_0.readOnlyBuffer)
		table.insert(arg_14_0.readOnlyLabels, var_14_1)
	end

	function arg_14_0.tabBar.onTabChange(arg_15_0, arg_15_1)
		arg_14_0:onTabChange(arg_15_1)
	end

	function arg_14_0.readOnly.onMouseRelease(arg_16_0, arg_16_1, arg_16_2)
		if arg_16_2 ~= MouseRightButton then
			return
		end

		if not arg_14_0.readOnlyTabMessage or not arg_14_0.readOnlyTabMessage:isFixed() then
			arg_14_0:displayReadOnlyOptions()

			return
		end

		arg_14_0:setupReadOnlyButton()
	end

	function arg_14_0.readOnly.onHoverChange(arg_17_0, arg_17_1)
		if arg_17_1 and g_ui.getDraggingWidget() then
			arg_17_0:setBorderColor("white")
			arg_17_0:setBorderWidth(2)
		else
			arg_17_0:setBorderColor("alpha")
			arg_17_0:setBorderWidth(0)
		end
	end

	function arg_14_0.tabBar.onTabDrop(arg_18_0, arg_18_1, arg_18_2, arg_18_3)
		arg_14_0:setupReadOnly(arg_18_1.fullName)
	end

	arg_14_0:addTabMessages(SERVER_LOG_NAME)

	local var_14_2 = arg_14_0:addTabMessages(LOCAL_CHAT_NAME)

	arg_14_0.currentTab = LOCAL_CHAT_NAME

	var_14_2:setCurrent(true)
	arg_14_0:addChannelConfig(LOCAL_CHAT_NAME, 0)
	arg_14_0:addChannelConfig(SERVER_LOG_NAME, 0)
end

function Chat.isReadOnlyActive(arg_19_0)
	return arg_19_0.contentPanel:isOn()
end

function Chat.showReadOnly(arg_20_0)
	arg_20_0.contentPanel:setOn(true)
	arg_20_0.readOnlyPanel:show()
end

function Chat.hideReadOnly(arg_21_0)
	arg_21_0.contentPanel:setOn(false)
	arg_21_0.readOnlyPanel:hide()
end

function Chat.online(arg_22_0)
	for iter_22_0, iter_22_1 in ipairs(arg_22_0.tabs) do
		iter_22_1:clearMessages()
	end

	local var_22_0 = arg_22_0:getTabByName(LOCAL_CHAT_NAME)

	if var_22_0 then
		var_22_0:select()
	end
end

function Chat.getTabs(arg_23_0)
	return arg_23_0.tabs
end

function Chat.getTabsName(arg_24_0)
	return arg_24_0.tabsByName
end

function Chat.offline(arg_25_0)
	for iter_25_0, iter_25_1 in ipairs(arg_25_0.tabs) do
		iter_25_1:offline()
		iter_25_1:clearMessages()
	end

	arg_25_0:closeReadOnly()

	arg_25_0.loadeddefaultchannel = false

	arg_25_0:onManageOrangeTalk(false)
	modules.game_console.save()
end

function Chat.getReadOnlyLabels(arg_26_0)
	return arg_26_0.readOnlyLabels
end

function Chat.getReadOnlyBuffer(arg_27_0)
	return arg_27_0.readOnlyBuffer
end

function Chat.getReadOnlyTabMessages(arg_28_0)
	return arg_28_0.readOnlyTabMessage
end

function Chat.getLabels(arg_29_0)
	return arg_29_0.labels
end

function Chat.getMessageHistory(arg_30_0)
	return arg_30_0.messageHistory
end

function Chat.getCurrentMessageIndex(arg_31_0)
	return arg_31_0.currentMessageIndex
end

function Chat.setMessageHistory(arg_32_0, arg_32_1)
	for iter_32_0, iter_32_1 in pairs(arg_32_1) do
		arg_32_0.messageHistory[tonumber(iter_32_0)] = iter_32_1
	end
end

function Chat.getCurrentTab(arg_33_0)
	return arg_33_0.tabsByName[arg_33_0.currentTab]
end

function Chat.getCurrentTabName(arg_34_0)
	return arg_34_0.currentTab
end

function Chat.getBuffer(arg_35_0)
	return arg_35_0.buffer
end

function Chat.reorderChildren(arg_36_0)
	arg_36_0.buffer:reorderChildren(arg_36_0.labels)
end

function Chat.addTabMessages(arg_37_0, arg_37_1, arg_37_2)
	local var_37_0 = arg_37_0:getTabByName(arg_37_1)

	if var_37_0 then
		arg_37_2 = true
	else
		var_37_0 = TabMessages.new(arg_37_1, arg_37_0.tabBar)

		table.insert(arg_37_0.tabs, var_37_0)

		arg_37_0.tabsByName[arg_37_1] = var_37_0
	end

	if arg_37_1 == NPC_NAME_CHAT then
		-- COMPAT: no original, com `showNpcDialogInNewWindow` ligada (o default
		-- deles) a aba NAO era selecionada, porque a conversa iria para a janela
		-- separada de dialogo de NPC -- que e' C++ do cliente deles e nao foi
		-- portada. Aqui a aba e' o unico lugar onde a conversa aparece, entao ela
		-- e' sempre selecionada; o foco no campo de texto continua igual.
		arg_37_2 = true

		if m_settings.getOption("showNpcDialogInNewWindow") then
			if not modules.game_stash.isStashVisible() then
				scheduleEvent(function()
					if arg_37_0.t_consoleTextEdit then
						arg_37_0.t_consoleTextEdit:recursiveFocus(ActiveFocusReason)
					end
				end, 10)
			end
		end
	end

	if arg_37_2 or arg_37_1 == LOCAL_CHAT_NAME then
		var_37_0:select()
	end

	return var_37_0
end

function Chat.getTabById(arg_39_0, arg_39_1)
	for iter_39_0, iter_39_1 in ipairs(arg_39_0.tabs) do
		if iter_39_1:getId() == arg_39_1 then
			return iter_39_1
		end
	end
end

function Chat.getTabByName(arg_40_0, arg_40_1)
	return arg_40_0.tabsByName[arg_40_1]
end

function Chat.addChannelConfig(arg_41_0, arg_41_1, arg_41_2)
	local var_41_0 = false

	for iter_41_0, iter_41_1 in ipairs(ChannelConfig) do
		if iter_41_1.name == arg_41_1 then
			var_41_0 = true

			break
		end
	end

	if not var_41_0 then
		ChannelConfig[#ChannelConfig + 1] = {
			name = arg_41_1,
			channel = arg_41_2
		}
	end
end

function Chat.removeTabById(arg_42_0, arg_42_1)
	local var_42_0 = arg_42_0:getTabById(arg_42_1)
	local var_42_1 = var_42_0 and var_42_0:isOwnerPrivate()

	if var_42_0 then
		arg_42_0.tabsServerLog[var_42_0:getName()] = nil
		arg_42_0.tabsByName[var_42_0:getName()] = nil

		var_42_0:destroy()
	end

	arg_42_0.tabsById[arg_42_1] = nil

	for iter_42_0, iter_42_1 in ipairs(ChannelConfig) do
		if iter_42_1.channel == arg_42_1 then
			table.remove(ChannelConfig, iter_42_0)

			break
		end
	end

	for iter_42_2, iter_42_3 in ipairs(arg_42_0.tabs) do
		if iter_42_3:getId() == arg_42_1 then
			table.remove(arg_42_0.tabs, iter_42_2)
			Options.removeChannel(iter_42_3:getId())

			break
		end
	end

	if var_42_1 then
		arg_42_0.ownPrivateTab = false
	end
end

function Chat.reopenChannels(arg_43_0)
	g_game.doThing(false)

	for iter_43_0, iter_43_1 in ipairs(arg_43_0.tabs) do
		if not (iter_43_1 and iter_43_1:isOwnerPrivate()) and iter_43_1:getName() ~= LOCAL_CHAT_NAME and iter_43_1:getName() ~= SERVER_LOG_NAME and iter_43_1:getName() ~= SPELL_CHANNEL_NAME and arg_43_0.currentTab ~= RAID_CHANNEL_NAME and iter_43_1:getId() > 0 and iter_43_1:getId() < RAID_CHANNEL_ID then
			g_game.joinChannel(iter_43_1:getId())
		end
	end

	g_game.doThing(true)
end

function Chat.removeTabByName(arg_44_0, arg_44_1)
	local var_44_0 = arg_44_0:getTabByName(arg_44_1)
	local var_44_1 = var_44_0 and var_44_0:isOwnerPrivate()

	if var_44_0 then
		var_44_0:destroy()
	end

	arg_44_0.tabsByName[arg_44_1] = nil
	arg_44_0.tabsServerLog[arg_44_1] = nil

	for iter_44_0, iter_44_1 in ipairs(ChannelConfig) do
		if iter_44_1.name == arg_44_1 then
			table.remove(ChannelConfig, iter_44_0)

			break
		end
	end

	for iter_44_2, iter_44_3 in ipairs(arg_44_0.tabs) do
		if iter_44_3:getName() == arg_44_1 then
			table.remove(arg_44_0.tabs, iter_44_2)

			if g_game.isOnline() then
				Options.removeChannel(iter_44_3:getId())
			end

			break
		end
	end

	if var_44_1 then
		arg_44_0.ownPrivateTab = false
	end
end

function Chat.removeCurrentTab(arg_45_0)
	local var_45_0 = arg_45_0.currentTab

	if arg_45_0.currentTab ~= LOCAL_CHAT_NAME and arg_45_0.currentTab ~= SERVER_LOG_NAME and arg_45_0.currentTab ~= SPELL_CHANNEL_NAME and arg_45_0.currentTab ~= RAID_CHANNEL_NAME then
		local var_45_1 = arg_45_0:getTabByName(var_45_0)

		if var_45_1 and var_45_1:getId() > 0 and var_45_1:getId() < RAID_CHANNEL_ID then
			g_game.leaveChannel(var_45_1:getId())
		end

		arg_45_0:selectPrevTab()
		arg_45_0:removeTabByName(var_45_0)
	end
end

function Chat.addTabActiveServerLog(arg_46_0, arg_46_1)
	arg_46_0.tabsServerLog[arg_46_1:getName()] = arg_46_1
end

function Chat.removeTabActiveServerLog(arg_47_0, arg_47_1)
	arg_47_0.tabsServerLog[arg_47_1:getName()] = nil
end

function Chat.getTabActiveServerLog(arg_48_0)
	return arg_48_0.tabsServerLog
end

function Chat.isServerTab(arg_49_0, arg_49_1)
	return arg_49_0.tabsServerLog[arg_49_1:getName()] and true or false
end

function Chat.selectDefaultChannel(arg_50_0)
	local var_50_0 = arg_50_0:getTabByName(LOCAL_CHAT_NAME)

	if var_50_0 then
		var_50_0:select()

		arg_50_0.loadeddefaultchannel = true
	end
end

function Chat.selectServerChannel(arg_51_0)
	local var_51_0 = arg_51_0:getTabByName(SERVER_LOG_NAME)

	if var_51_0 then
		var_51_0:select()
	end
end

function Chat.selectNextTab(arg_52_0)
	ConsoleHelperBarConfig:reset()
	arg_52_0.tabBar:selectNextTab()
end

function Chat.selectPrevTab(arg_53_0)
	ConsoleHelperBarConfig:reset()
	arg_53_0.tabBar:selectPrevTab()
end

function Chat.getChannelTabByMode(arg_54_0, arg_54_1, arg_54_2, arg_54_3, arg_54_4)
	if arg_54_1 <= 3 then
		return arg_54_0:getTabByName(LOCAL_CHAT_NAME), LOCAL_CHAT_NAME
	end

	if arg_54_1 == MessageModes.PrivateFrom then
		local var_54_0 = arg_54_0:getTabByName(arg_54_2)

		if var_54_0 then
			return var_54_0, arg_54_2
		end

		if m_settings.getOption("openPrivateMessageInNewTab") then
			return g_channel:onOpenPrivateChannel(arg_54_2, false, arg_54_3, arg_54_4), arg_54_2
		end

		if not m_settings.getOption("showPrivateMessagesInConsole") then
			return nil, nil
		end

		return arg_54_0:getTabByName(LOCAL_CHAT_NAME), LOCAL_CHAT_NAME
	end

	local var_54_1 = MessageTypes[arg_54_1]

	if not var_54_1 then
		return nil
	end

	if var_54_1.npcChat then
		return arg_54_0:addTabMessages(NPC_NAME_CHAT, true), NPC_NAME_CHAT
	end

	if var_54_1.consoleTab then
		local var_54_2 = var_54_1.consoleTab

		if var_54_2 == "Loot" then
			local var_54_3 = arg_54_0:getTabByName(var_54_2)

			if var_54_3 then
				return var_54_3, var_54_2
			end

			var_54_2 = SERVER_LOG_NAME
		elseif var_54_2 == LOCAL_CHAT_NAME and arg_54_1 == MessageModes.Spell and m_settings.getOption("showSpellChat") then
			var_54_2 = SPELL_CHANNEL_NAME
		elseif (arg_54_1 == MessageModes.Raid or arg_54_1 == MessageModes.RaidHalloween) and m_settings.getOption("showRaidChat") then
			var_54_2 = RAID_CHANNEL_NAME
		end

		return arg_54_0:getTabByName(var_54_2), var_54_2
	end

	return nil, nil
end

function Chat.getChannelTabById(arg_55_0, arg_55_1)
	local var_55_0 = arg_55_0:getTabById(arg_55_1)

	if var_55_0 then
		return var_55_0, var_55_0:getName()
	end

	return nil, nil
end

function Chat.sayModeChange(arg_56_0, arg_56_1)
	local var_56_0 = arg_56_0.sayButton

	if arg_56_1 == nil then
		arg_56_1 = var_56_0.sayMode + 1
	end

	if arg_56_1 > #SayModes then
		arg_56_1 = 1
	end

	var_56_0:setIcon(SayModes[arg_56_1].icon)

	var_56_0.sayMode = arg_56_1
end

function Chat.ignoreMessage(arg_57_0, arg_57_1, arg_57_2, arg_57_3)
	if arg_57_3 >= GroupTypes.GroupGameMaster then
		return true
	end

	local var_57_0 = arg_57_1 == MessageModes.NpcFromStartBlock or arg_57_1 == MessageModes.NpcFrom
	local var_57_1 = g_game.getLocalPlayer()

	if arg_57_2 ~= g_game.getCharacterName() and Communication:isUsingIgnoreList() and not Communication:isUsingWhiteList() or Communication:isUsingWhiteList() and not Communication:isWhitelisted(arg_57_2) and (not Communication:isAllowingVIPs() or not var_57_1:hasVip(arg_57_2)) then
		local var_57_2 = MessageTypes[arg_57_1]

		if arg_57_1 == MessageModes.Yell and Communication:isIgnoringYelling() then
			return false
		elseif var_57_2 and var_57_2.private and Communication:isIgnoringPrivate() and not var_57_0 then
			return false
		elseif Communication:isIgnored(arg_57_2) and not var_57_0 and arg_57_3 < GroupTypes.GroupGameMaster then
			return false
		end
	end

	if arg_57_1 == MessageModes.Potion and not m_settings.getOption("potionSoundEffect") then
		return false
	end

	return true
end

function Chat.getDisplayTab(arg_58_0, arg_58_1, arg_58_2, arg_58_3, arg_58_4, arg_58_5)
	local var_58_0, var_58_1 = arg_58_0:getChannelTabByMode(arg_58_1, arg_58_3, arg_58_4, arg_58_5)

	if var_58_0 then
		return var_58_0, var_58_1
	end

	if arg_58_1 == MessageModes.PrivateFrom then
		return nil, nil
	end

	local var_58_2, var_58_3 = arg_58_0:getChannelTabById(arg_58_2)
	local var_58_4 = var_58_3

	return var_58_2, var_58_4
end

function Chat.addMessage(arg_59_0, arg_59_1, arg_59_2, arg_59_3, arg_59_4, arg_59_5, arg_59_6, arg_59_7, arg_59_8, arg_59_9, arg_59_10, arg_59_11)
	arg_59_1:addMessage(arg_59_3, arg_59_4, arg_59_5, arg_59_6, arg_59_7, arg_59_8, arg_59_9, arg_59_10, arg_59_11)

	if arg_59_2 ~= arg_59_0.currentTab and not arg_59_1:isFixed() and not arg_59_1:isSpellChannel() then
		arg_59_1:blink(false)
	end

	if m_settings.getOption("showPrivateMessagesOnScreen") and arg_59_5 == MessageModes.PrivateFrom then
		modules.game_textmessage.displayPrivateMessage(arg_59_3 .. ":\n" .. arg_59_6)
	end
end

function Chat.onTalk(arg_60_0, arg_60_1, arg_60_2, arg_60_3, arg_60_4, arg_60_5, arg_60_6, arg_60_7, arg_60_8, arg_60_9, arg_60_10, arg_60_11)
	if arg_60_3 == MessageModes.GamemasterBroadcast then
		modules.game_textmessage.displayBroadcastMessage(arg_60_1 .. ": " .. arg_60_4)

		return
	end

	if arg_60_8 <= GroupTypes.GroupSeniorTutor and Communication:isIgnoringOthersWorlds() and arg_60_10 ~= g_game.getWorldId() then
		return
	end

	if not arg_60_0:ignoreMessage(arg_60_3, arg_60_1, arg_60_8) then
		return
	end

	arg_60_0:sendMapText(arg_60_3, arg_60_6, arg_60_1, arg_60_4)

	local var_60_0 = MessageTypes[arg_60_3]

	if not var_60_0 or var_60_0.hideInConsole then
		return
	end

	if arg_60_3 == MessageModes.Spell and m_settings.getOption("showSpellChat") then
		arg_60_5 = SPELL_CHANNEL_ID
	end

	local var_60_1 = arg_60_3

	if (arg_60_3 == MessageModes.Raid or arg_60_3 == MessageModes.RaidHalloween) and m_settings.getOption("showRaidChat") then
		var_60_1 = MessageModes.Game
	end

	local var_60_2, var_60_3 = arg_60_0:getDisplayTab(var_60_1, arg_60_5, arg_60_1, arg_60_10, arg_60_11)

	if not var_60_2 then
		return
	end

	arg_60_0:addMessage(var_60_2, var_60_3, arg_60_1, arg_60_2, var_60_1, arg_60_4, arg_60_7, arg_60_8, arg_60_9, arg_60_10, arg_60_11)

	if var_60_3 == SERVER_LOG_NAME then
		for iter_60_0, iter_60_1 in pairs(arg_60_0.tabsServerLog) do
			arg_60_0:addMessage(iter_60_1, iter_60_1:getName(), arg_60_1, arg_60_2, var_60_1, arg_60_4, arg_60_7, arg_60_8, arg_60_9, arg_60_10, arg_60_11)
		end
	end

	if (arg_60_3 == MessageModes.Raid or arg_60_3 == MessageModes.RaidHalloween) and m_settings.getOption("showRaidChat") then
		local var_60_4, var_60_5 = arg_60_0:getDisplayTab(arg_60_3, RAID_CHANNEL_ID, arg_60_1, arg_60_10, arg_60_11)

		if not var_60_4 then
			return
		end

		arg_60_0:addMessage(var_60_4, var_60_5, arg_60_1, arg_60_2, arg_60_3, arg_60_4, arg_60_7, arg_60_8, arg_60_9, arg_60_10, arg_60_11)

		if var_60_5 == SERVER_LOG_NAME then
			for iter_60_2, iter_60_3 in pairs(arg_60_0.tabsServerLog) do
				arg_60_0:addMessage(iter_60_3, iter_60_3:getName(), arg_60_1, arg_60_2, arg_60_3, arg_60_4, arg_60_7, arg_60_8, arg_60_9, arg_60_10, arg_60_11)
			end
		end
	end
end

function Chat.onTextMessage(arg_61_0, arg_61_1, arg_61_2)
	local var_61_0 = MessageTypes[arg_61_1]

	if not var_61_0 or var_61_0.hideInConsole or not var_61_0.consoleTab or arg_61_1 == MessageModes.Market then
		return
	end

	local var_61_1 = 0

	if arg_61_1 == MessageModes.Spell and m_settings.getOption("showSpellChat") then
		var_61_1 = SPELL_CHANNEL_ID
	end

	local var_61_2 = arg_61_1

	if (arg_61_1 == MessageModes.Raid or arg_61_1 == MessageModes.RaidHalloween) and m_settings.getOption("showRaidChat") then
		var_61_2 = MessageModes.Game
	end

	local var_61_3, var_61_4 = arg_61_0:getDisplayTab(var_61_2, var_61_1, "", 0, false)

	if not var_61_3 then
		return
	end

	if arg_61_1 == MessageModes.PrivateFrom or arg_61_1 == MessageModes.GamemasterPrivateFrom then
		var_61_3:setGlobal(false)
		var_61_3:setWorldId(g_game.getWorldId())
	end

	arg_61_0:addMessage(var_61_3, var_61_4, "", 0, var_61_2, arg_61_2, 0)

	if var_61_4 == SERVER_LOG_NAME then
		for iter_61_0, iter_61_1 in pairs(arg_61_0.tabsServerLog) do
			arg_61_0:addMessage(iter_61_1, iter_61_1:getName(), "", 0, var_61_2, arg_61_2, 0)
		end
	end

	if (arg_61_1 == MessageModes.Raid or arg_61_1 == MessageModes.RaidHalloween) and m_settings.getOption("showRaidChat") then
		local var_61_5, var_61_6 = arg_61_0:getDisplayTab(arg_61_1, RAID_CHANNEL_ID, "", 0, false)

		if not var_61_5 then
			return
		end

		if arg_61_1 == MessageModes.PrivateFrom or arg_61_1 == MessageModes.GamemasterPrivateFrom then
			var_61_5:setGlobal(false)
			var_61_5:setWorldId(g_game.getWorldId())
		end

		arg_61_0:addMessage(var_61_5, var_61_6, "", 0, arg_61_1, arg_61_2, 0)

		if var_61_6 == SERVER_LOG_NAME then
			for iter_61_2, iter_61_3 in pairs(arg_61_0.tabsServerLog) do
				arg_61_0:addMessage(iter_61_3, iter_61_3:getName(), "", 0, arg_61_1, arg_61_2, 0)
			end
		end
	end
end

function Chat.splitHighlightedWords(arg_62_0, arg_62_1)
	local var_62_0 = {}
	local var_62_1 = ""
	local var_62_2 = false

	local function var_62_3(arg_63_0, arg_63_1)
		for iter_63_0 in arg_63_0:gmatch("%S+") do
			local var_63_0 = iter_63_0:gsub("[,%.%?%!]", "")

			if var_63_0 ~= "" then
				table.insert(var_62_0, {
					var_63_0,
					arg_63_1
				})
			end
		end
	end

	local var_62_4 = 1

	while var_62_4 <= #arg_62_1 do
		local var_62_5 = arg_62_1:sub(var_62_4, var_62_4)

		if var_62_5 == "{" then
			var_62_2 = true
			var_62_1 = ""
		elseif var_62_5 == "}" then
			var_62_2 = false

			if arg_62_1:sub(var_62_4 + 1, var_62_4 + 1):match("[%w]") then
				var_62_3(var_62_1, true)

				var_62_4 = var_62_4 + 1
			else
				var_62_3(var_62_1, true)
			end

			var_62_1 = ""
		elseif var_62_5 == " " and not var_62_2 then
			if var_62_1 ~= "" then
				var_62_3(var_62_1, false)

				var_62_1 = ""
			end
		else
			var_62_1 = var_62_1 .. var_62_5
		end

		var_62_4 = var_62_4 + 1
	end

	if var_62_1 ~= "" then
		var_62_3(var_62_1, false)
	end

	return var_62_0
end

function Chat.getNewHighlightedText(arg_64_0, arg_64_1, arg_64_2, arg_64_3, arg_64_4)
	local var_64_0 = {}

	if not arg_64_4.worlds then
		arg_64_4.worlds = {}
	end

	for iter_64_0, iter_64_1 in ipairs(arg_64_1:split("{")) do
		if iter_64_0 == 1 then
			table.insert(var_64_0, iter_64_1)
			table.insert(var_64_0, arg_64_2)
		else
			for iter_64_2, iter_64_3 in ipairs(iter_64_1:split("}")) do
				if iter_64_2 == 1 then
					table.insert(var_64_0, iter_64_3)
					table.insert(var_64_0, arg_64_3)

					arg_64_4.worlds[#arg_64_4.worlds + 1] = iter_64_3
				else
					table.insert(var_64_0, iter_64_3)
					table.insert(var_64_0, arg_64_2)
				end
			end
		end
	end

	return var_64_0
end

function Chat.sendMapText(arg_65_0, arg_65_1, arg_65_2, arg_65_3, arg_65_4)
	if g_game.isInCinematicView() then
		return
	end

	if (arg_65_1 == MessageModes.Say or arg_65_1 == MessageModes.Whisper or arg_65_1 == MessageModes.Yell or arg_65_1 == MessageModes.Spell or arg_65_1 == MessageModes.MonsterSay or arg_65_1 == MessageModes.MonsterYell or arg_65_1 == MessageModes.NpcFrom or arg_65_1 == MessageModes.BarkLow or arg_65_1 == MessageModes.BarkLoud or arg_65_1 == MessageModes.Potion or arg_65_1 == MessageModes.NpcFromStartBlock) and arg_65_2 then
		local var_65_0 = StaticText.create()
		local var_65_1 = arg_65_4

		if arg_65_1 == MessageModes.NpcFromStartBlock or arg_65_1 == MessageModes.NpcFrom then
			local var_65_2 = arg_65_0:getNewHighlightedText(var_65_1, TextColors.lightblue, TextColors.darkblue, var_65_0)

			if #var_65_2 > 2 then
				var_65_0:addColoredMessage(arg_65_3, arg_65_1, var_65_2)
			else
				var_65_0:addMessage(arg_65_3, arg_65_1, var_65_1)
			end

			var_65_0:setColor(TextColors.lightblue)
		else
			if arg_65_1 == MessageModes.Spell then
				if arg_65_3 ~= g_game.getLocalPlayerName() and not m_settings.getOption("spellsOthers") then
					return
				end

				if arg_65_3 == g_game.getLocalPlayerName() and not m_settings.getOption("showSpells") then
					return
				end
			end

			var_65_0:addMessage(arg_65_3, arg_65_1, var_65_1)
		end

		-- COMPAT: no engine deles o `addThing` reconhece StaticText e desvia sozinho;
		-- o nosso `Map::addThing` nao tem esse ramo, entao o texto ia parar na pilha
		-- do TILE e nunca entrava em `m_staticTexts` -- que e' de onde o
		-- `MapView::drawForeground` desenha. Resultado: fala sem balao sobre a cabeca.
		g_map.addStaticText(var_65_0, arg_65_2)
	end
end

function Chat.sendCurrentMessage(arg_66_0)
	local var_66_0 = arg_66_0.textEdit:getText()

	arg_66_0.textEdit:clearText()
	arg_66_0:sendMessage(var_66_0)
	sendTemporaryMessage()
end

function Chat.setTextEditText(arg_67_0, arg_67_1)
	arg_67_0.textEdit:setText(arg_67_1)
	arg_67_0.textEdit:setCursorPos(-1)
end

local var_0_0 = {
	["^%#[y|Y] (.*)"] = {
		channel = 0,
		messageMode = MessageModes.Yell
	},
	["^%#[w|W] (.*)"] = {
		channel = 0,
		messageMode = MessageModes.Whisper
	},
	["^%#[s|S] (.*)"] = {
		channel = 0,
		messageMode = MessageModes.Say
	},
	["^%#[c|C] (.*)"] = {
		messageMode = MessageModes.GamemasterChannel
	},
	["^%#[b|B] (.*)"] = {
		channel = 0,
		messageMode = MessageModes.GamemasterBroadcast
	}
}

function Chat.getCommandMessage(arg_68_0, arg_68_1)
	for iter_68_0, iter_68_1 in pairs(var_0_0) do
		local var_68_0 = arg_68_1:match(iter_68_0)

		if var_68_0 then
			return var_68_0, iter_68_1
		end
	end

	return arg_68_1, nil
end

function Chat.addMessageHistory(arg_69_0, arg_69_1)
	arg_69_0.currentMessageIndex = 0

	if #arg_69_0.messageHistory == 0 or arg_69_0.messageHistory[#arg_69_0.messageHistory] ~= arg_69_1 then
		table.insert(arg_69_0.messageHistory, arg_69_1)

		if #arg_69_0.messageHistory > MAX_HISTORY then
			table.remove(arg_69_0.messageHistory, 1)
		end
	end
end

function Chat.sendInDefaultChannel(arg_70_0, arg_70_1, arg_70_2, arg_70_3, arg_70_4, arg_70_5)
	local var_70_0

	if arg_70_1:isLocalChat() or arg_70_1:isLootChannel() or arg_70_1:isSpellChannel() or arg_70_1:isRaidChannel() then
		local var_70_1 = SayModes[arg_70_0.sayButton.sayMode].messageType

		var_70_0 = arg_70_3 and arg_70_3.messageMode or var_70_1

		if arg_70_4 ~= 2 then
			arg_70_0:sayModeChange(2)
		end
	else
		var_70_0 = arg_70_3 and arg_70_3.messageMode or MessageModes.Channel
	end

	if arg_70_2 == LOOT_CHANNEL_ID or arg_70_2 == SPELL_CHANNEL_ID or arg_70_2 == RAID_CHANNEL_ID then
		arg_70_2 = DEFAULT_CHANNEL_ID
	end

	g_game.sendTalkChannel(var_70_0, arg_70_2, arg_70_5, ConsoleHelperBarConfig.statement)
	ConsoleHelperBarConfig:reset()
end

function Chat.sendPrivateMessage(arg_71_0, arg_71_1, arg_71_2, arg_71_3, arg_71_4)
	local var_71_0 = arg_71_1:getName()
	local var_71_1

	if arg_71_2 and not arg_71_1:isNpcChat() then
		var_71_1 = arg_71_1:isGlobal() and MessageModes.PrivateInterTo or MessageModes.PrivateTo
		var_71_0 = arg_71_3
	elseif arg_71_1:isNpcChat() then
		var_71_1 = MessageModes.NpcTo
	else
		var_71_1 = arg_71_1:isGlobal() and MessageModes.PrivateInterTo or MessageModes.PrivateTo
	end

	if var_71_1 ~= nil then
		g_game.talkPrivate(var_71_1, var_71_0, arg_71_4, arg_71_1:getWorldId())
	end

	if arg_71_1:isGlobal() and var_71_1 == MessageModes.PrivateInterTo then
		var_71_1 = MessageModes.PrivateTo
	end

	local var_71_2 = g_game.getLocalPlayer()

	if var_71_2 then
		arg_71_1:addMessage(g_game.getCharacterName(), var_71_2:getLevel(), var_71_1, arg_71_4, 0, 0, false, arg_71_1:isGlobal() and g_game.getWorldId() or 0, arg_71_1:isGlobal())
	end
end

function Chat.sendMessage(arg_72_0, arg_72_1, arg_72_2)
	local var_72_0 = arg_72_2 or arg_72_0:getCurrentTab()

	if not var_72_0 then
		return
	end

	if var_72_0:getName() == SERVER_LOG_NAME then
		var_72_0 = arg_72_0:getTabByName(LOCAL_CHAT_NAME)
	end

	if string.sub(arg_72_1, 1, 3) == "#s " then
		arg_72_1 = string.sub(arg_72_1, 4)
		var_72_0 = arg_72_0:getTabByName(LOCAL_CHAT_NAME)
	end

	local var_72_1 = var_72_0:getId()
	local var_72_2 = MessageModes.Say
	local var_72_3
	local var_72_4 = arg_72_1
	local var_72_5

	arg_72_1, var_72_5 = arg_72_0:getCommandMessage(arg_72_1)

	if var_72_5 then
		if var_72_5.channel then
			var_72_1 = var_72_5.channel
		end

		if var_72_5.messageMode then
			var_72_2 = var_72_5.messageMode
		end
	end

	local var_72_6 = false
	local var_72_7, var_72_8, var_72_9, var_72_10, var_72_11, var_72_12 = arg_72_1:find("([%*%@])(.+)([%*%@])(.*)")

	if var_72_7 ~= nil and var_72_7 == 1 and var_72_9 == var_72_11 then
		if var_72_9 == "*" then
			arg_72_0:setTextEditText("*" .. var_72_10 .. "* ")
		end

		arg_72_1 = var_72_12:trim()
		var_72_6 = true
	end

	if var_72_0:isNpcChat() or var_72_0:isPrivate() then
		var_72_6 = true

		if var_72_0:isPrivate() then
			var_72_10 = var_72_0:getName()
		end
	end

	arg_72_1 = arg_72_1:gsub("^(%s*)(.*)", "%2")

	if #arg_72_1 == 0 then
		return
	end

	arg_72_0:addMessageHistory(var_72_4)

	if (var_72_1 or var_72_0:isLocalChat()) and not var_72_6 then
		return arg_72_0:sendInDefaultChannel(var_72_0, var_72_1, var_72_5, var_72_2, arg_72_1)
	end

	return arg_72_0:sendPrivateMessage(var_72_0, var_72_6, var_72_10, arg_72_1)
end

function Chat.addText(arg_73_0, arg_73_1, arg_73_2, arg_73_3, arg_73_4, arg_73_5, arg_73_6)
	arg_73_4 = arg_73_4 or ""
	arg_73_5 = arg_73_5 or 0
	arg_73_6 = arg_73_6 or 0

	local var_73_0 = arg_73_0:getTabByName(arg_73_3)

	if not var_73_0 then
		return
	end

	var_73_0:addMessage(arg_73_4, arg_73_5, arg_73_2, arg_73_1, arg_73_6)
end

function Chat.navigateMessageHistory(arg_74_0, arg_74_1)
	if not isChatEnabled() then
		return
	end

	local var_74_0 = #arg_74_0.messageHistory

	if var_74_0 > 0 then
		arg_74_0.currentMessageIndex = math.min(math.max(arg_74_0.currentMessageIndex + arg_74_1, 0), var_74_0)

		if arg_74_0.currentMessageIndex > 0 then
			local var_74_1 = arg_74_0.messageHistory[var_74_0 - arg_74_0.currentMessageIndex + 1]

			arg_74_0:setTextEditText(var_74_1)
		else
			arg_74_0.textEdit:clearText()
		end
	end

	local var_74_2 = g_game.getLocalPlayer()

	if var_74_2 then
		var_74_2:lockWalk(200)
	end
end

function Chat.getNavigateMessageHistory(arg_75_0, arg_75_1)
	local var_75_0 = ""
	local var_75_1 = #arg_75_0.messageHistory

	if var_75_1 > 0 then
		arg_75_0.currentMessageIndex = math.min(math.max(arg_75_0.currentMessageIndex + arg_75_1, 0), var_75_1)

		if arg_75_0.currentMessageIndex > 0 then
			var_75_0 = arg_75_0.messageHistory[var_75_1 - arg_75_0.currentMessageIndex + 1]
		else
			var_75_0 = ""
		end
	end

	local var_75_2 = g_game.getLocalPlayer()

	if var_75_2 then
		var_75_2:lockWalk(200)
	end

	return var_75_0
end

function Chat.selectAll(arg_76_0, arg_76_1)
	arg_76_1 = arg_76_1 or arg_76_0.buffer

	arg_76_0:clearSelection(arg_76_1)

	if arg_76_1:getChildCount() > 0 then
		local var_76_0 = {}

		for iter_76_0, iter_76_1 in pairs(arg_76_1:getChildren()) do
			if iter_76_1:getText() ~= "" and iter_76_1:isVisible() then
				iter_76_1:selectAll()
				table.insert(var_76_0, iter_76_1:getSelection())
			end
		end

		arg_76_1.selectionText = table.concat(var_76_0, "\n")
		arg_76_1.selection = {
			first = arg_76_1:getChildIndex(arg_76_1:getFirstChild()),
			last = arg_76_1:getChildIndex(arg_76_1:getLastChild())
		}
	end
end

function Chat.clearSelection(arg_77_0, arg_77_1)
	arg_77_1 = arg_77_1 or arg_77_0.buffer

	for iter_77_0, iter_77_1 in pairs(arg_77_1:getChildren()) do
		iter_77_1:clearSelection()
	end

	arg_77_1.selectionText = nil
	arg_77_1.selection = nil
end

function Chat.updateCurrent(arg_78_0)
	local var_78_0 = arg_78_0:getCurrentTab()

	if var_78_0 then
		var_78_0:updateLabels()
	end
end

function Chat.displayReadOnlyOptions(arg_79_0)
	local var_79_0 = g_ui.createWidget("PopupMenu")

	var_79_0:setGameMenu(true)

	for iter_79_0, iter_79_1 in pairs(arg_79_0.tabsByName) do
		var_79_0:addOption("Show " .. iter_79_0, function()
			arg_79_0:setupReadOnly(iter_79_0)
		end)
	end

	var_79_0:display(g_window.getMousePosition())
end

function Chat.setupReadOnly(arg_81_0, arg_81_1)
	local var_81_0 = arg_81_0:getTabByName(arg_81_1)

	if arg_81_0.readOnly and var_81_0 then
		arg_81_0.readOnly:setText(var_81_0:getDisplayName())
		arg_81_0.readOnly:setTooltip(var_81_0:getTooltip())
		arg_81_0.readOnly:setFont("verdana-11px-rounded")
		arg_81_0.readOnly:setImageSource(not var_81_0:isGlobal() and "/images/ui/chat_channel_selected" or "/images/ui/chat_channel_selected_blue")
		arg_81_0.readOnly:setSize("96 16")
		arg_81_0.readOnly:setImageClip("0 0 96 16")
		arg_81_0.readOnly:setOn(false)

		arg_81_0.readOnly.tab = var_81_0
	end

	if arg_81_0.readOnlyTabMessage then
		arg_81_0.readOnlyTabMessage:setReadOnlyFixed(false)
	end

	local var_81_1 = arg_81_0.tabsByName[arg_81_1]

	if not var_81_1 then
		return
	end

	arg_81_0.readOnlyTabMessage = var_81_1

	var_81_1:setReadOnlyFixed(true)
	arg_81_0:showReadOnly()
	Options.setReadOnlyChannel(arg_81_1)
end

function Chat.closeReadOnly(arg_82_0, arg_82_1)
	if arg_82_0.readOnlyTabMessage then
		arg_82_0.readOnlyTabMessage:setReadOnlyFixed(false)
	end

	arg_82_0.readOnly:setText("")
	arg_82_0.readOnly:setImageSource("/images/ui/console")
	arg_82_0.readOnly:setImageClip("64 0 96 16")
	arg_82_0.readOnly:setSize("96 16")
	arg_82_0.readOnly:setOn(true)
	arg_82_0.readOnly:setImageBorder(0)
	arg_82_0.readOnly:removeTooltip()
	arg_82_0:hideReadOnly()
end

function Chat.setupReadOnlyButton(arg_83_0)
	if arg_83_0.readOnlyTabMessage then
		arg_83_0.readOnlyTabMessage:processChannelTabMenu(_, g_window.getMousePosition(), _)
	end
end

function Chat.getTabBar(arg_84_0)
	return arg_84_0.tabBar
end

function Chat.reorderTabsByChannelOptions(arg_85_0, arg_85_1)
	if not arg_85_1 or not arg_85_0.tabBar then
		return
	end

	local var_85_0 = {}

	for iter_85_0, iter_85_1 in ipairs(arg_85_1) do
		local var_85_1
		local var_85_2 = tonumber(iter_85_1.channel) or 0

		if var_85_2 ~= 0 then
			var_85_1 = arg_85_0:getTabById(var_85_2)
		end

		if not var_85_1 and iter_85_1.name then
			var_85_1 = arg_85_0:getTabByName(iter_85_1.name)
		end

		if var_85_1 then
			table.insert(var_85_0, var_85_1:getWidget())
		end
	end

	if arg_85_0.tabBar.reorderTabs then
		arg_85_0.tabBar:reorderTabs(var_85_0)
	end
end

function Chat.reorderTabsBySidebarOptions(arg_86_0)
	if not modules or not modules.game_sidebars or not modules.game_sidebars.getChannelOptions then
		return
	end

	local var_86_0 = modules.game_sidebars.getChannelOptions()

	arg_86_0:reorderTabsByChannelOptions(var_86_0)
end

function Chat.onSelectTab(arg_87_0)
	if not arg_87_0.buffer or arg_87_0.buffer:getChildCount() == 0 then
		return
	end

	arg_87_0.buffer:ensureChildVisible(arg_87_0.buffer:getLastChild())
end

function Chat.onManageOrangeTalk(arg_88_0, arg_88_1)
	arg_88_0.orangeTalkEnabled = arg_88_1

	arg_88_0.orangeTalkButton:setOn(arg_88_1)
	arg_88_0.orangeTalkButton:setTooltip(arg_88_1 and tr("Disable Orange Talk") or tr("Enable Orange Talk"))
end
