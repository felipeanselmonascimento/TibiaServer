DEFAULT_CHANNEL_ID = 0
LOOT_CHANNEL_ID = 65520
OWNER_CHANNEL_ID = 65535
GUILD_CHANNEL_ID = 10000
TabMessages = {}

function TabMessages.new(arg_1_0, arg_1_1)
	local var_1_0 = {
		activeLabels = 0,
		worldId = 0,
		global = false,
		readOnlyFixed = false,
		muted = false,
		privateChannel = false,
		ownerPrivateChannel = false,
		id = 0,
		lastMessageTime = 0,
		messagesPerSecond = 0,
		name = arg_1_0,
		messages = {},
		tabBar = arg_1_1
	}

	setmetatable(var_1_0, {
		__index = TabMessages
	})
	var_1_0:setup()

	return var_1_0
end

function TabMessages.setup(arg_2_0)
	arg_2_0.displayName = arg_2_0.name

	if #arg_2_0.displayName > 11 then
		arg_2_0.displayName = arg_2_0.displayName:sub(1, 9) .. "..."
	end

	arg_2_0.widget = arg_2_0.tabBar:addTab(arg_2_0.displayName, nil, function(arg_3_0, arg_3_1, arg_3_2)
		arg_2_0:processChannelTabMenu(arg_3_0, arg_3_1, arg_3_2)
	end)
	arg_2_0.widget.fullName = arg_2_0.name

	if arg_2_0.name ~= arg_2_0.displayName then
		arg_2_0.widget:setTooltip(arg_2_0.name)
	elseif arg_2_0.name == SPELL_CHANNEL_NAME then
		arg_2_0.widget:setTooltip("Displays only the spells cast by players during gameplay.\nThis tab can be enabled or disabled in the Options menu.")
	elseif arg_2_0.name == RAID_CHANNEL_NAME then
		arg_2_0.widget:setTooltip("Displays only the raid messages during gameplay.\nThis tab can be enabled or disabled in the Options menu.")
	end

	for iter_2_0 = 1, MAX_LINES do
		table.insert(arg_2_0.messages, Message.new())
	end

	arg_2_0.tabBar:updateNavigation()
end

function TabMessages.setGlobal(arg_4_0, arg_4_1)
	arg_4_0.global = arg_4_1

	if arg_4_1 and arg_4_0.name:find("Global") then
		arg_4_0.displayName = string.gsub(arg_4_0.name, "Global", "")

		arg_4_0.widget:setText(arg_4_0.displayName)
	end
end

function TabMessages.getDisplayName(arg_5_0)
	return arg_5_0.displayName
end

function TabMessages.getTooltip(arg_6_0)
	return arg_6_0.widget:getTooltip()
end

function TabMessages.setWorldId(arg_7_0, arg_7_1)
	arg_7_0.worldId = arg_7_1
end

function TabMessages.getWorldId(arg_8_0)
	return arg_8_0.worldId
end

function TabMessages.isGlobal(arg_9_0)
	return arg_9_0.global
end

function TabMessages.setReadOnlyFixed(arg_10_0, arg_10_1)
	arg_10_0.readOnlyFixed = arg_10_1

	if arg_10_1 then
		arg_10_0:updateLabels()
	end
end

function TabMessages.isFixed(arg_11_0)
	return arg_11_0.readOnlyFixed
end

function TabMessages.setCurrent(arg_12_0, arg_12_1)
	arg_12_0.current = arg_12_1
end

function TabMessages.isCurrent(arg_13_0)
	return arg_13_0.current
end

function TabMessages.setMuted(arg_14_0, arg_14_1)
	arg_14_0.muted = arg_14_1
end

function TabMessages.isMuted(arg_15_0)
	return arg_15_0.muted
end

function TabMessages.destroy(arg_16_0)
	arg_16_0:stopSlowMode()
	arg_16_0.tabBar:removeTab(arg_16_0.widget)
end

function TabMessages.select(arg_17_0)
	ConsoleHelperBarConfig:reset()
	arg_17_0.tabBar:selectTab(arg_17_0.widget)
end

function TabMessages.getActiveLabels(arg_18_0)
	return arg_18_0.activeLabels
end

function TabMessages.blink(arg_19_0, arg_19_1)
	arg_19_0.tabBar:blinkTab(arg_19_0.widget, arg_19_1)
end

function TabMessages.removeBlink(arg_20_0)
	arg_20_0.tabBar:removeBlinkTab(arg_20_0.widget)
end

function TabMessages.clearMessages(arg_21_0)
	for iter_21_0, iter_21_1 in ipairs(arg_21_0.messages) do
		iter_21_1:clear()
	end

	arg_21_0.activeLabels = 0

	arg_21_0:updateLabels()
end

function TabMessages.offline(arg_22_0)
	arg_22_0:stopSlowMode()
	arg_22_0:clearMessages()

	if not arg_22_0:isLocalChat() and not arg_22_0:isServerLogChat() and not arg_22_0:isSpellChannel() and not arg_22_0:isRaidChannel() then
		g_chat:removeTabByName(arg_22_0:getName())
	end
end

function TabMessages.setId(arg_23_0, arg_23_1)
	arg_23_0.id = arg_23_1
	arg_23_0.widget.channelId = arg_23_1
end

function TabMessages.getId(arg_24_0)
	return arg_24_0.id
end

function TabMessages.getName(arg_25_0)
	return arg_25_0.name
end

function TabMessages.isLocalChat(arg_26_0)
	return arg_26_0.name == LOCAL_CHAT_NAME
end

function TabMessages.isServerLogChat(arg_27_0)
	return arg_27_0.name == SERVER_LOG_NAME
end

function TabMessages.isLootChannel(arg_28_0)
	return arg_28_0.id == LOOT_CHANNEL_ID
end

function TabMessages.isSpellChannel(arg_29_0)
	return arg_29_0.id == SPELL_CHANNEL_ID
end

function TabMessages.isRaidChannel(arg_30_0)
	return arg_30_0.id == RAID_CHANNEL_ID
end

function TabMessages.isNpcChat(arg_31_0)
	return arg_31_0.name == NPC_NAME_CHAT
end

function TabMessages.getMessagesPerSecond(arg_32_0)
	return arg_32_0.messagesPerSecond
end

function TabMessages.getLastMessageTime(arg_33_0)
	return arg_33_0.lastMessageTime
end

function TabMessages.isInSlowMode(arg_34_0)
	return arg_34_0.event ~= nil
end

function TabMessages.isOwnerPrivate(arg_35_0)
	return arg_35_0.ownerPrivateChannel
end

function TabMessages.isPrivate(arg_36_0)
	return arg_36_0.privateChannel
end

function TabMessages.isGuildChannel(arg_37_0)
	return arg_37_0.id == GUILD_CHANNEL_ID
end

function TabMessages.setPrivate(arg_38_0, arg_38_1)
	arg_38_0.privateChannel = arg_38_1

	if arg_38_1 then
		for iter_38_0, iter_38_1 in ipairs(ChannelConfig) do
			if iter_38_1.channel == arg_38_0.id then
				table.remove(ChannelConfig, iter_38_0)

				break
			end
		end
	end
end

function TabMessages.setOwnerPrivate(arg_39_0, arg_39_1)
	arg_39_0.ownerPrivateChannel = arg_39_1

	g_chat:setOwnPrivateChat(arg_39_1)

	if arg_39_1 then
		for iter_39_0, iter_39_1 in ipairs(ChannelConfig) do
			if iter_39_1.channel == arg_39_0.id then
				table.remove(ChannelConfig, iter_39_0)

				break
			end
		end
	end
end

function TabMessages.addMessage(arg_40_0, arg_40_1, arg_40_2, arg_40_3, arg_40_4, arg_40_5, arg_40_6, arg_40_7, arg_40_8, arg_40_9)
	if arg_40_0:isMuted() then
		return
	end

	local var_40_0 = MessageTypes[arg_40_3]

	if var_40_0 and var_40_0.consoleOption and not m_settings.getOption(var_40_0.consoleOption) then
		return
	end

	if arg_40_0.lastMessageTime - g_clock.millis() < 1000 then
		arg_40_0.messagesPerSecond = arg_40_0.messagesPerSecond + 1
	else
		arg_40_0.messagesPerSecond = 0
	end

	arg_40_0.lastMessageTime = g_clock.millis()

	local var_40_1 = arg_40_0.messages[1]

	table.remove(arg_40_0.messages, 1)
	table.insert(arg_40_0.messages, var_40_1)

	arg_40_0.activeLabels = math.min(MAX_LINES, arg_40_0.activeLabels + 1)

	local var_40_2 = arg_40_0.messages[MAX_LINES]

	if var_40_0 and var_40_0.colored then
		arg_40_4 = arg_40_4:tocolored()
	end

	var_40_2:setup(arg_40_1, arg_40_2, arg_40_3, arg_40_4, arg_40_5, arg_40_6, arg_40_7, arg_40_8, arg_40_9)

	if arg_40_0:isCurrent() or arg_40_0:isFixed() then
		if arg_40_0:getMessagesPerSecond() < MAX_MESSAGE_PER_SECOND then
			arg_40_0:stopSlowMode()
			arg_40_0:updateLastLabel()
		else
			arg_40_0:startSlowMode()
		end
	end
end

function TabMessages.addPrivateMessage(arg_41_0, arg_41_1, arg_41_2, arg_41_3, arg_41_4, arg_41_5, arg_41_6, arg_41_7, arg_41_8, arg_41_9, arg_41_10, arg_41_11)
	local var_41_0 = arg_41_0.messages[1]

	table.remove(arg_41_0.messages, 1)
	table.insert(arg_41_0.messages, var_41_0)

	arg_41_0.activeLabels = math.min(MAX_LINES, arg_41_0.activeLabels + 1)

	arg_41_0.messages[MAX_LINES]:setup(arg_41_3, arg_41_7, arg_41_2, arg_41_1, arg_41_8, arg_41_9, arg_41_10, arg_41_11)

	if arg_41_0:getName() == g_chat:getCurrentTab():getName() then
		if arg_41_0:getMessagesPerSecond() < MAX_MESSAGE_PER_SECOND then
			arg_41_0:stopSlowMode()
			arg_41_0:updateLastLabel()
		else
			arg_41_0:startSlowMode()
		end
	end
end

function TabMessages.clear(arg_42_0)
	arg_42_0.activeLabels = 0

	arg_42_0:updateLabels()
end

function TabMessages.updateLastLabel(arg_43_0)
	if arg_43_0:isFixed() then
		arg_43_0:internalUpdateLastLabel(g_chat:getReadOnlyLabels(), g_chat:getReadOnlyBuffer())
	end

	if arg_43_0:isCurrent() then
		arg_43_0:internalUpdateLastLabel(g_chat:getLabels(), g_chat:getBuffer())
	end
end

function TabMessages.internalUpdateLastLabel(arg_44_0, arg_44_1, arg_44_2)
	local var_44_0 = arg_44_1[1]

	table.remove(arg_44_1, 1)
	table.insert(arg_44_1, var_44_0)

	local var_44_1 = arg_44_0.messages[MAX_LINES]

	if var_44_1 then
		var_44_1:updateLabel(var_44_0, arg_44_0)
		var_44_0:show()

		var_44_0.message = var_44_1

		arg_44_2:moveChildToIndex(var_44_0, MAX_LINES)
	end
end

function TabMessages.updateLabels(arg_45_0)
	if not g_chat then
		return
	end

	if arg_45_0:isFixed() then
		arg_45_0:internalUpdateLabels(g_chat:getReadOnlyLabels())
	end

	if arg_45_0:isCurrent() then
		arg_45_0:internalUpdateLabels(g_chat:getLabels())
	end
end

function TabMessages.internalUpdateLabels(arg_46_0, arg_46_1)
	for iter_46_0 = 1, #arg_46_0.messages do
		local var_46_0 = MAX_LINES - iter_46_0 + 1
		local var_46_1 = arg_46_0.messages[var_46_0]
		local var_46_2 = arg_46_1[var_46_0]

		var_46_2.index = var_46_0

		if iter_46_0 <= arg_46_0.activeLabels then
			var_46_2.message = var_46_1

			var_46_2:show()
			var_46_1:updateLabel(var_46_2, arg_46_0)
		else
			var_46_2.message = nil

			var_46_2:hide()
		end
	end

	table.sort(arg_46_1, function(arg_47_0, arg_47_1)
		return arg_47_0.index < arg_47_1.index
	end)
	g_chat:reorderChildren()
end

function TabMessages.startSlowMode(arg_48_0)
	if arg_48_0:isInSlowMode() or not g_game.isOnline() then
		return
	end

	if arg_48_0.name == NPC_NAME_CHAT then
		arg_48_0:updateLabels()

		return
	end

	arg_48_0:stopSlowMode()

	arg_48_0.event = cycleEvent(function()
		if arg_48_0:getMessagesPerSecond() < MAX_MESSAGE_PER_SECOND or g_clock.millis() - arg_48_0:getLastMessageTime() >= 1000 then
			arg_48_0:stopSlowMode()

			return
		end

		arg_48_0:updateLabels()
	end, 300)
end

function TabMessages.stopSlowMode(arg_50_0)
	if not arg_50_0:isInSlowMode() then
		return
	end

	if arg_50_0.event then
		arg_50_0:updateLabels()
		removeEvent(arg_50_0.event)

		arg_50_0.event = nil
		arg_50_0.messagesPerSecond = 0
	end
end

function TabMessages.processChannelTabMenu(arg_51_0, arg_51_1, arg_51_2, arg_51_3)
	local var_51_0 = g_ui.createWidget("PopupMenu")

	var_51_0:setGameMenu(true)
	arg_51_0:select()

	local var_51_1 = g_game.getWorldName()
	local var_51_2 = g_game.getCharacterName()
	local var_51_3 = {
		3,
		17
	}
	local var_51_4 = g_game.getLocalPlayer() and g_game.getLocalPlayer():getGroupType() or 1

	if var_51_4 >= GroupTypes.GroupTutor and var_51_4 <= GroupTypes.GroupSeniorTutor and table.contains(var_51_3, arg_51_0.id) then
		var_51_0:addOption(arg_51_0.mode == MessageModes.ChannelHighlight and tr("Next message in yellow") or tr("Next message in orange"), function()
			g_game.talk("/orangechat " .. (arg_51_0.mode == MessageModes.ChannelHighlight and "yellow" or "orange"))
		end)
	end

	if arg_51_0:isOwnerPrivate() and not arg_51_0:isGuildChannel() then
		var_51_0:addOption(tr("Invite player"), function()
			if not arg_51_0.inviteNameWindow then
				arg_51_0.inviteNameWindow = g_ui.createWidget("InviteNameWindow", rootWidget)
			end

			arg_51_0.inviteNameWindow:show()
			g_client.setInputLockWidget(arg_51_0.inviteNameWindow)

			local var_53_0 = arg_51_0.inviteNameWindow.contentPanel.characterName
			local var_53_1 = arg_51_0.inviteNameWindow.contentPanel.cancel

			function var_53_1.onClick()
				var_53_0:setText("", false)
				arg_51_0.inviteNameWindow:hide()
				g_client.setInputLockWidget(nil)
			end

			local var_53_2 = arg_51_0.inviteNameWindow.contentPanel.ok

			function var_53_2.onClick()
				local var_55_0 = var_53_0:getText()

				g_game.inviteToOwnChannel(var_55_0)
				var_53_0:setText("", false)
				arg_51_0.inviteNameWindow:hide()
				g_client.setInputLockWidget(nil)
			end

			function arg_51_0.inviteNameWindow.onEnter()
				var_53_2.onClick()
			end

			function arg_51_0.inviteNameWindow.onEscape()
				var_53_1.onClick()
			end
		end)
		var_51_0:addOption(tr("Exclude player"), function()
			if not arg_51_0.excludeNameWindow then
				arg_51_0.excludeNameWindow = g_ui.createWidget("ExcludeNameWindow", rootWidget)
			end

			arg_51_0.excludeNameWindow:show()
			g_client.setInputLockWidget(arg_51_0.excludeNameWindow)

			local var_58_0 = arg_51_0.excludeNameWindow.contentPanel.characterName
			local var_58_1 = arg_51_0.excludeNameWindow.contentPanel.cancel

			function var_58_1.onClick()
				var_58_0:setText("", false)
				arg_51_0.excludeNameWindow:hide()
				g_client.setInputLockWidget(nil)
			end

			local var_58_2 = arg_51_0.excludeNameWindow.contentPanel.ok

			function var_58_2.onClick()
				local var_60_0 = var_58_0:getText()

				g_game.excludeFromOwnChannel(var_60_0)
				var_58_0:setText("", false)
				arg_51_0.excludeNameWindow:hide()
				g_client.setInputLockWidget(nil)
			end

			function arg_51_0.excludeNameWindow.onEnter()
				var_58_2.onClick()
			end

			function arg_51_0.excludeNameWindow.onEscape()
				var_58_1.onClick()
			end
		end)
		var_51_0:addSeparator()
	end

	if arg_51_0:isGuildChannel() then
		var_51_0:addOption(tr("Invite player"), function()
			return
		end)
		var_51_0:addOption(tr("Exclude player"), function()
			return
		end)
		var_51_0:addSeparator()
		var_51_0:addOption(tr("Edit guild message"), function()
			return
		end)
		var_51_0:addOption(tr("Hide enter and leave messages"), function()
			return
		end)
		var_51_0:addSeparator()
	end

	if not arg_51_0:isLocalChat() and not arg_51_0:isServerLogChat() and not arg_51_0:isSpellChannel() and not arg_51_0:isRaidChannel() then
		var_51_0:addOption(tr("Close"), function()
			if arg_51_0:isFixed() then
				g_chat:closeReadOnly(arg_51_0:getName())
				Options.setReadOnlyChannel(nil)
			end

			g_chat:selectPrevTab()
			g_chat:removeTabByName(arg_51_0:getName())

			if arg_51_0.id > 0 and arg_51_0.id < RAID_CHANNEL_ID then
				g_game.leaveChannel(arg_51_0.id)
			end
		end)
		var_51_0:addOption(tr("%s", g_chat:isServerTab(arg_51_0) and "Hide Server Messages" or "Show Server Messages"), function()
			if g_chat:isServerTab(arg_51_0) then
				g_chat:removeTabActiveServerLog(arg_51_0)
			else
				g_chat:addTabActiveServerLog(arg_51_0)
			end
		end)
		var_51_0:addSeparator()
	end

	if not arg_51_0:isFixed() then
		var_51_0:addOption(tr("Show in Ready-Only Tab"), function()
			g_chat:setupReadOnly(arg_51_0:getName())
		end)
	else
		var_51_0:addOption(tr("Close Ready-Only Tab"), function()
			g_chat:closeReadOnly(arg_51_0:getName())
			Options.setReadOnlyChannel(nil)
		end)
	end

	var_51_0:addSeparator()

	if not arg_51_0:isServerLogChat() and not arg_51_0:isSpellChannel() and not arg_51_0:isRaidChannel() then
		var_51_0:addOption(tr("%s", arg_51_0:isMuted() and "Unmute" or "Mute"), function()
			arg_51_0:setMuted(not arg_51_0:isMuted())
		end)
		var_51_0:addSeparator()
	end

	if g_chat and g_chat:getCurrentTab() and g_chat:getCurrentTab():getName() == arg_51_0:getName() then
		var_51_0:addOption(tr("Clear Messages"), function()
			arg_51_0:clearMessages()
		end)
		var_51_0:addOption(tr("Save Messages"), function()
			local var_73_0 = {}

			for iter_73_0, iter_73_1 in pairs(g_chat:getBuffer():getChildren()) do
				if iter_73_1:getText() ~= "" and iter_73_1:isVisible() then
					table.insert(var_73_0, iter_73_1:getText())
				end
			end

			local var_73_1 = var_51_1 .. " - " .. var_51_2 .. " - " .. arg_51_0:getName() .. ".txt"
			local var_73_2 = var_73_1

			table.insert(var_73_0, 1, os.date("\nChannel saved at %a %b %d %H:%M:%S %Y"))

			if g_resources.fileExists(var_73_2) then
				table.insert(var_73_0, 1, protectedcall(g_resources.readFileContents, var_73_2) or "")
			end

			g_resources.writeFileContents(var_73_2, table.concat(var_73_0, "\n"))
			modules.game_textmessage.displayStatusMessage(tr("Channel appended to %s", var_73_1))
		end)
	end

	var_51_0:display(arg_51_2)
end

function TabMessages.getWidget(arg_74_0)
	return arg_74_0.widget
end
