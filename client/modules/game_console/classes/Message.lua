Message = {}

function Message.new()
	local var_1_0 = {
		reply = false,
		global = false,
		worldId = 0,
		statement = 0,
		mode = 0,
		level = 0,
		text = "",
		timestamp = 0,
		name = ""
	}

	setmetatable(var_1_0, {
		__index = Message
	})

	return var_1_0
end

function Message.setup(arg_2_0, arg_2_1, arg_2_2, arg_2_3, arg_2_4, arg_2_5, arg_2_6, arg_2_7, arg_2_8, arg_2_9)
	arg_2_0.timestamp = os.time()
	arg_2_0.text = arg_2_4
	arg_2_0.level = arg_2_2
	arg_2_0.mode = arg_2_3
	arg_2_0.statement = arg_2_5
	arg_2_0.name = arg_2_1
	arg_2_0.groupId = arg_2_6 or 1
	arg_2_0.worldId = arg_2_8 or 1
	arg_2_0.reply = arg_2_7 or false
	arg_2_0.global = arg_2_9 or false
	arg_2_0.shader = arg_2_0.groupId >= 4 and "text_light_red" or ""
end

function Message.copy(arg_3_0, arg_3_1)
	arg_3_0.timestamp = arg_3_1.timestamp
	arg_3_0.text = arg_3_1.text
	arg_3_0.level = arg_3_1.level
	arg_3_0.mode = arg_3_1.mode
	arg_3_0.statement = arg_3_1.statement
	arg_3_0.name = arg_3_1.name
	arg_3_0.groupId = arg_3_1.groupId or 1
	arg_3_0.reply = arg_3_1.reply
	arg_3_0.shader = arg_3_1.shader
	arg_3_0.worldId = arg_3_1.worldId
	arg_3_0.global = arg_3_1.global
end

function Message.clear(arg_4_0)
	arg_4_0.timestamp = 0
	arg_4_0.text = ""
	arg_4_0.level = 0
	arg_4_0.mode = 0
	arg_4_0.statement = 0
	arg_4_0.worldId = 0
	arg_4_0.global = false
	arg_4_0.name = ""
	arg_4_0.tab = nil
	arg_4_0.reply = false
	arg_4_0.shader = ""

	if arg_4_0.label and arg_4_0.label:getChildCount() > 0 then
		arg_4_0.label:destroyChildren()
	end

	arg_4_0.label = nil
end

function Message.getText(arg_5_0)
	return arg_5_0.text
end

function Message.format(arg_6_0)
	local var_6_0 = ""

	if m_settings.getOption("showTimestampsInConsole") then
		local var_6_1 = "%H:%M"

		if m_settings.getOption("showSecondTimestampsInConsole") then
			var_6_1 = var_6_1 .. ":%S"
		end

		var_6_0 = var_6_0 .. os.date(var_6_1, arg_6_0.timestamp)
	end

	if arg_6_0.name ~= "" then
		var_6_0 = var_6_0 .. " " .. arg_6_0.name

		if arg_6_0.level > 0 and m_settings.getOption("showLevelsInConsole") and not arg_6_0.global then
			var_6_0 = var_6_0 .. " [" .. arg_6_0.level .. "]"
		elseif arg_6_0.level > 0 and m_settings.getOption("showLevelsInConsole") and arg_6_0.global then
			local var_6_2 = modules.client_login.getWorldInfo(arg_6_0.worldId) and modules.client_login.getWorldInfo(arg_6_0.worldId).name or "unknown"

			var_6_0 = var_6_0 .. " [" .. var_6_2 .. "]"
		end

		var_6_0 = var_6_0 .. ":"
	end

	return var_6_0 .. " " .. arg_6_0.text
end

function Message.formatcolor(arg_7_0)
	local var_7_0 = "white"
	local var_7_1 = MessageTypes[arg_7_0.mode]

	if var_7_1 then
		var_7_0 = var_7_1.color
	end

	local var_7_2 = {}

	if m_settings.getOption("showTimestampsInConsole") then
		local var_7_3 = "%H:%M"

		if m_settings.getOption("showSecondTimestampsInConsole") then
			var_7_3 = var_7_3 .. ":%S"
		end

		local var_7_4 = var_7_3 .. " "

		setStringColor(var_7_2, os.date(var_7_4, arg_7_0.timestamp), var_7_0)
	end

	if arg_7_0.name ~= "" then
		local var_7_5 = "" .. " " .. arg_7_0.name

		if arg_7_0.level > 0 and m_settings.getOption("showLevelsInConsole") and not arg_7_0.global then
			var_7_2 = var_7_2 .. " [" .. arg_7_0.level .. "]"
		elseif arg_7_0.level > 0 and m_settings.getOption("showLevelsInConsole") and arg_7_0.global then
			local var_7_6 = modules.client_login.getWorldInfo(arg_7_0.worldId) and modules.client_login.getWorldInfo(arg_7_0.worldId):getName() or "Inter Server"

			var_7_2 = var_7_2 .. " [" .. var_7_6 .. "]"
		end

		local var_7_7 = var_7_5 .. ":"

		setStringColor(var_7_2, var_7_7, var_7_0)
	end

	for iter_7_0 = 1, #arg_7_0.text do
		table.insert(var_7_2, arg_7_0.text[iter_7_0])
	end

	return var_7_2
end

function Message.updateLabel(arg_8_0, arg_8_1, arg_8_2)
	arg_8_1.message = arg_8_0
	arg_8_0.label = arg_8_1
	arg_8_0.tab = arg_8_2

	local var_8_0 = MessageTypes[arg_8_0.mode]

	if type(arg_8_0.text) == "table" then
		arg_8_1:setColoredText(arg_8_0:formatcolor())
	else
		local var_8_1 = MessageTypes[arg_8_0.mode]

		if var_8_1 then
			local var_8_2 = var_8_1.color

			if arg_8_0.mode == MessageModes.RaidHalloween or string.starts(arg_8_0.text, "[color=") and arg_8_0.groupId == 0 then
				var_8_2 = TextColors.orangeMob

				local var_8_3 = string.match(arg_8_0.text, "^%[color=\"(.-)\"%]")

				if var_8_3 then
					var_8_2 = var_8_3
				end
			end

			arg_8_1:setColor(var_8_2)
		end

		if arg_8_0.groupId > 1 or arg_8_0.mode ~= MessageModes.Look and arg_8_0.mode ~= MessageModes.Game and arg_8_0.mode ~= MessageModes.RaidHalloween then
			arg_8_1:setText(arg_8_0:format())
		else
			arg_8_1:setRichText(arg_8_0:format())
		end

		arg_8_0:colorUpdate()
	end

	if arg_8_1:getChildCount() > 0 then
		arg_8_1:destroyChildren()
	end

	arg_8_1.keywords = {}

	arg_8_1:removeEventListener(EVENT_TEXT_CLICK)
	arg_8_1:removeEventListener(EVENT_TEXT_HOVER)

	if var_8_0.npcChat and arg_8_0.level == 0 then
		arg_8_0:highlightNPCChatText(arg_8_1)
	end

	arg_8_1:show()
end

function Message.handleMouseRelease(arg_9_0, arg_9_1, arg_9_2, arg_9_3)
	if arg_9_1.speaktype and arg_9_1.speaktype.npcChat then
		if arg_9_3 == MouseLeftButton then
			local var_9_0 = arg_9_1:getTextPos(arg_9_2)

			if var_9_0 and arg_9_1.highlightInfo[var_9_0] then
				g_chat:sendMessage(arg_9_1.highlightInfo[var_9_0], arg_9_0.tab)
			end
		elseif arg_9_3 == MouseRightButton then
			arg_9_0:processMessageMenu(arg_9_2, arg_9_3)
		end
	elseif arg_9_3 == MouseRightButton then
		arg_9_0:processMessageMenu(arg_9_2, arg_9_3, arg_9_1)
	end
end

function Message.processMessageMenu(arg_10_0, arg_10_1, arg_10_2, arg_10_3)
	local var_10_0 = arg_10_0.level > 0
	local var_10_1 = arg_10_0.tab
	local var_10_2 = arg_10_3 and arg_10_3:getText() or ""
	local var_10_3 = {
		3,
		4,
		5,
		7,
		16,
		17
	}
	local var_10_4 = {
		3,
		17
	}
	local var_10_5 = g_game.getLocalPlayer() and g_game.getLocalPlayer():getGroupType() or 1

	if arg_10_2 == MouseRightButton then
		local var_10_6 = g_ui.createWidget("PopupMenu")

		var_10_6:setGameMenu(true)

		if var_10_2 then
			if arg_10_0.name and #arg_10_0.name > 0 and arg_10_0.name ~= g_game.getCharacterName() and var_10_0 then
				if var_10_5 >= GroupTypes.GroupCommunity then
					var_10_6:addOption(tr("Spy") .. " " .. arg_10_0.name, function()
						g_game.talk("/spy " .. arg_10_0.name)
					end)
					var_10_6:addSeparator()
				end

				var_10_6:addOption(tr("Message to " .. arg_10_0.name), function()
					g_game.openPrivateChannel(arg_10_0.name)
				end)

				if not g_game.getLocalPlayer():hasVip(arg_10_0.name) and (not arg_10_0.global or arg_10_0.worldId == g_game.getWorldId()) then
					var_10_6:addOption(tr("Add " .. arg_10_0.name .. " to VIP list"), function()
						g_game.addVip(arg_10_0.name)
					end)
				end

				if modules.game_console.hasOwnPrivateTab() and (not arg_10_0.global or arg_10_0.worldId == g_game.getWorldId()) then
					var_10_6:addSeparator()
					var_10_6:addOption(tr("Invite to private chat"), function()
						g_game.inviteToOwnChannel(arg_10_0.name)
					end)
					var_10_6:addOption(tr("Exclude from private chat"), function()
						g_game.excludeFromOwnChannel(arg_10_0.name)
					end)
				end

				if Communication:isIgnored(arg_10_0.name) then
					var_10_6:addOption(tr("Unignore") .. " " .. arg_10_0.name, function()
						Communication:removeIgnoredPlayer(arg_10_0.name)
					end)
				else
					var_10_6:addOption(tr("Ignore") .. " " .. arg_10_0.name, function()
						Communication:addIgnoredPlayer(arg_10_0.name)
					end)
				end

				var_10_6:addSeparator()
			end

			if arg_10_0.name == g_game.getCharacterName() and arg_10_0.groupId >= GroupTypes.GroupTutor and arg_10_0.groupId <= GroupTypes.GroupSeniorTutor and table.contains(var_10_4, var_10_1.id) then
				var_10_6:addOption(arg_10_0.mode == MessageModes.ChannelHighlight and tr("Next message in yellow") or tr("Next message in orange"), function()
					g_game.talk("/orangechat " .. (arg_10_0.mode == MessageModes.ChannelHighlight and "yellow" or "orange"))
				end)
			end

			local var_10_7 = arg_10_3.readOnly and g_chat:getReadOnlyBuffer() or g_chat:getBuffer()

			var_10_6:addOption(tr("Select all"), function()
				g_chat:selectAll(var_10_7)
			end)

			local var_10_8 = var_10_7.selectionText

			if var_10_8 and #var_10_8 > 0 then
				var_10_6:addOption(tr("Copy"), function()
					var_10_1.widget:onCopyText(var_10_8)
				end)
			end

			var_10_6:addOption(tr("Copy message"), function()
				var_10_1.widget:onCopyText(arg_10_3:getText())
			end)

			if var_10_0 and arg_10_0.name ~= g_game.getCharacterName() then
				var_10_6:addSeparator()

				if table.contains(var_10_3, var_10_1.id) and g_game.getLocalPlayer():getGroupType() >= 2 then
					var_10_6:addOption(string.format("[img src='images/game/console/mute.png' offset='0 2' width='12' height='12'] Mute %s", arg_10_0.name), function()
						arg_10_0:onMuteWindow(arg_10_0.name, arg_10_0.statement)
					end)
				end

				var_10_6:addOption(tr("Report Statement"), function()
					modules.game_report.doReportStatement(arg_10_0.statement, arg_10_0.name, arg_10_3:getText(), arg_10_0.worldId)
				end)
				var_10_6:addOption(tr("Report Name"), function()
					modules.game_report.doReportName(arg_10_0.name, arg_10_0.worldId)
				end)
			elseif arg_10_0.name ~= g_game.getCharacterName() and (not arg_10_0.global or arg_10_0.worldId == g_game.getWorldId()) then
				var_10_6:addSeparator()
				var_10_6:addOption(tr("Report Message"), function()
					modules.game_bugreport.show(nil, 1)
				end)
			end

			if arg_10_0.reply and arg_10_0.tab:getId() == HELP_CHANNEL then
				var_10_6:addSeparator()
				var_10_6:addOption(STARGOLD_WIDGET .. tr("Thanks for Help"), function()
					arg_10_0.reply = false

					arg_10_0:colorUpdate()
					g_game.thanksForHelping(arg_10_0.statement)
				end)
			end

			local var_10_9 = g_game.getLocalPlayer()

			if var_10_9 and var_10_9:getGroupType() > 1 and arg_10_0.tab:getId() == HELP_CHANNEL and var_10_0 and arg_10_0.name ~= g_game.getCharacterName() then
				var_10_6:addSeparator()
				var_10_6:addOption(BALANCE_WIDGET .. tr("Reply"), function()
					if arg_10_0.tab:isFixed() then
						local var_27_0 = g_chat:getTabByName(arg_10_0.tab:getName())

						if var_27_0 then
							var_27_0:select()
						end
					end

					ConsoleHelperBarConfig:update(arg_10_0.statement, arg_10_0.name)
					onEnterPressed(true)
				end)
			end

			if var_10_9 and var_10_9:getGroupType() >= 4 and var_10_0 and arg_10_0.name ~= g_game.getCharacterName() then
				var_10_6:addSeparator()
				var_10_6:addOption(tr("Go to player"), function()
					g_game.doThing(true)
					g_game.talk("/go " .. arg_10_0.name)
					g_game.doThing(false)
				end)
			end

			if arg_10_0.name and #arg_10_0.name > 0 then
				var_10_6:addSeparator()
				var_10_6:addOption(tr("Copy name"), function()
					var_10_1.widget:onCopyText(arg_10_0.name)
				end)
			end
		end

		var_10_6:display({
			x = arg_10_1.x,
			y = arg_10_1.y - var_10_6:getHeight() + 20
		})
	end
end

function onColorModeChange(arg_30_0, arg_30_1, arg_30_2)
	local var_30_0 = {}
	local var_30_1, var_30_2 = arg_30_1:getText():match("^(%d+)%.%s*(.+)$")

	setStringColor(var_30_0, tostring(var_30_1) .. ". ", "#dfdfdf")
	setStringColor(var_30_0, var_30_2, "#ff9854")

	arg_30_1.originalText = arg_30_1:getText()

	arg_30_1:setColoredText(var_30_0)

	if arg_30_2 then
		local var_30_3 = {}

		setStringColor(var_30_3, arg_30_2.originalText, "#dfdfdf")
		arg_30_2:setColoredText(var_30_3)
	end
end

function Message.onMuteWindow(arg_31_0, arg_31_1, arg_31_2)
	if not g_game.getLocalPlayer() then
		return
	end

	local var_31_0 = g_ui.createWidget("MuteWindow", g_ui.getRootWidget())

	g_client.setInputLockWidget(var_31_0)
	var_31_0:show(true)
	var_31_0:raise()
	var_31_0:focus()

	local var_31_1 = UIRadioGroup.create()

	for iter_31_0 = 1, 15 do
		local var_31_2 = var_31_0:recursiveGetChildById("reason_" .. iter_31_0)

		if var_31_2 then
			var_31_1:addWidget(var_31_2)
		end
	end

	var_31_1.onSelectionChange = onColorModeChange

	var_31_1:selectWidget(var_31_0:recursiveGetChildById("reason_" .. 1))

	function var_31_0.onEscape()
		g_ui.setInputLockWidget(nil)
		var_31_0:destroy()
	end

	var_31_0:recursiveGetChildById("cancel").onClick = function()
		g_ui.setInputLockWidget(nil)
		var_31_0:destroy()
	end
	var_31_0:recursiveGetChildById("mute").onClick = function()
		local var_34_0 = var_31_1:getSelectedWidgetIndex() - 1 or 0

		var_31_0:destroy()
		g_ui.setInputLockWidget(nil)
		g_game.mutePlayer(arg_31_1, var_34_0, arg_31_2)
		scheduleEvent(function()
			modules.game_console.getConsole():focus()
			m_interface.getRootPanel():focus()
		end, 100)
	end

	function var_31_0.onDestroy()
		var_31_1:destroy()
		g_ui.setInputLockWidget(nil)
		disconnect(g_game, {})
	end

	connect(g_game, {
		onGameEnd = function()
			if var_31_0 then
				var_31_0:destroy()
			end
		end
	})
	g_ui.setInputLockWidget(var_31_0)
end

function Message.handleDragMove(arg_38_0, arg_38_1, arg_38_2)
	local var_38_0 = arg_38_1:getParent()
	local var_38_1 = var_38_0:getChildIndex(arg_38_1)
	local var_38_2 = arg_38_0:findChildByPos(arg_38_1, var_38_0, arg_38_2, var_38_1)

	if not var_38_2 then
		return false
	end

	local var_38_3 = var_38_0:getChildIndex(var_38_2)
	local var_38_4 = arg_38_1.readOnly and g_chat:getReadOnlyBuffer() or g_chat:getBuffer()

	g_chat:clearSelection(var_38_4)
	arg_38_0:updateSelection(arg_38_1, arg_38_2, var_38_2, var_38_1, var_38_3)
end

function Message.findChildByPos(arg_39_0, arg_39_1, arg_39_2, arg_39_3, arg_39_4)
	if arg_39_3.y < arg_39_1:getY() then
		for iter_39_0 = arg_39_4 - 1, 1, -1 do
			local var_39_0 = arg_39_2:getChildByIndex(iter_39_0)

			if var_39_0:getY() + var_39_0:getHeight() > arg_39_2:getPaddingRect().y then
				if arg_39_3.y >= var_39_0:getY() and arg_39_3.y <= var_39_0:getY() + var_39_0:getHeight() or iter_39_0 == 1 then
					return var_39_0
				end
			else
				return arg_39_2:getChildByIndex(iter_39_0 + 1)
			end
		end
	elseif arg_39_3.y > arg_39_1:getY() + arg_39_1:getHeight() then
		for iter_39_1 = arg_39_4 + 1, arg_39_2:getChildCount() do
			local var_39_1 = arg_39_2:getChildByIndex(iter_39_1)

			if var_39_1:getY() < arg_39_2:getPaddingRect().y + arg_39_2:getPaddingRect().height then
				if arg_39_3.y >= var_39_1:getY() and arg_39_3.y <= var_39_1:getY() + var_39_1:getHeight() or iter_39_1 == arg_39_2:getChildCount() then
					return var_39_1
				end
			else
				return arg_39_2:getChildByIndex(iter_39_1 - 1)
			end
		end
	end

	return arg_39_1
end

function Message.updateSelection(arg_40_0, arg_40_1, arg_40_2, arg_40_3, arg_40_4, arg_40_5)
	local var_40_0 = arg_40_1:getTextPos(arg_40_1:getLastClickPosition())
	local var_40_1 = arg_40_1:getTextPos(arg_40_2)

	arg_40_1:setSelection(var_40_0, var_40_1)

	local var_40_2 = arg_40_1.readOnly and g_chat:getReadOnlyBuffer() or g_chat:getBuffer()

	var_40_2.selection = {
		first = math.min(arg_40_4, arg_40_5),
		last = math.max(arg_40_4, arg_40_5)
	}

	if arg_40_3 ~= arg_40_1 then
		for iter_40_0 = var_40_2.selection.first + 1, var_40_2.selection.last - 1 do
			local var_40_3 = arg_40_1:getParent():getChildByIndex(iter_40_0)

			if var_40_3 then
				var_40_3:selectAll()
			end
		end

		local var_40_4 = arg_40_3:getTextPos(arg_40_2)

		if arg_40_4 < arg_40_5 then
			arg_40_3:setSelection(0, var_40_4)
		else
			arg_40_3:setSelection(string.len(arg_40_3:getText()), var_40_4)
		end
	end
end

function Message.handleDragLeave(arg_41_0, arg_41_1)
	local var_41_0 = {}
	local var_41_1 = arg_41_1.readOnly and g_chat:getReadOnlyBuffer() or g_chat:getBuffer()

	if var_41_1 == nil or var_41_1.selection == nil or var_41_1.selection.last == nil then
		return
	end

	for iter_41_0 = var_41_1.selection.first, var_41_1.selection.last do
		local var_41_2 = arg_41_1:getParent():getChildByIndex(iter_41_0)

		if var_41_2 then
			table.insert(var_41_0, var_41_2:getSelection())
		end
	end

	var_41_1.selectionText = table.concat(var_41_0, "\n")
end

function Message.selectWordFromPos(arg_42_0, arg_42_1, arg_42_2)
	local var_42_0 = arg_42_1:getText()
	local var_42_1 = arg_42_1:getTextPos(arg_42_1:getLastClickPosition())
	local var_42_2 = 0
	local var_42_3 = string.len(var_42_0)
	local var_42_4 = string.len(var_42_0)

	if string.len(var_42_0) > 0 then
		local var_42_5 = false

		for iter_42_0 = 0, var_42_4 do
			if iter_42_0 < var_42_1 and iter_42_0 < var_42_4 then
				local var_42_6 = var_42_0:byte(iter_42_0)

				if var_42_6 == string.byte(" ") or var_42_6 == string.byte("\t") or var_42_6 == string.byte("\n") then
					var_42_2 = iter_42_0
					var_42_5 = true
				end
			end
		end

		for iter_42_1 = var_42_1, var_42_4 do
			local var_42_7 = var_42_0:byte(iter_42_1)

			if iter_42_1 < var_42_4 and var_42_7 == string.byte(" ") or var_42_7 == string.byte("\t") or var_42_7 == string.byte("\n") then
				var_42_3 = iter_42_1 - 1

				break
			end
		end

		if not var_42_5 then
			return
		end

		arg_42_1:setSelection(var_42_2, var_42_3)

		local var_42_8 = {}

		table.insert(var_42_8, arg_42_1:getSelection())

		arg_42_2.selectionText = table.concat(var_42_8, "\n")
	end
end

function Message.highlightNPCChatText(arg_43_0, arg_43_1)
	local var_43_0 = arg_43_0:format()
	local var_43_1 = g_chat:getNewHighlightedText(var_43_0, TextColors.lightblue, TextColors.darkblue, arg_43_1)

	arg_43_1:setColoredText(var_43_1)

	local var_43_2
	local var_43_3 = 1

	for iter_43_0 = 1, #var_43_0 do
		local var_43_4 = var_43_0:sub(iter_43_0, iter_43_0)

		if var_43_4 == "{" then
			var_43_2 = var_43_3
		elseif var_43_4 == "}" and var_43_2 then
			table.insert(arg_43_1.keywords, {
				var_43_2,
				var_43_3
			})

			var_43_2 = nil
		else
			var_43_3 = var_43_3 + 1
		end
	end

	if not arg_43_1:hasEventListener(EVENT_TEXT_CLICK) and not arg_43_1:hasEventListener(EVENT_TEXT_HOVER) then
		arg_43_1:setEventListener(EVENT_TEXT_CLICK)
		arg_43_1:setEventListener(EVENT_TEXT_HOVER)

		arg_43_1.onTextClick = onConsoleTextClicked
		arg_43_1.onTextHoverChange = onTextHoverChange
	end
end

function Message.debug(arg_44_0)
	print("----DEBUG----")
	print(arg_44_0.timestamp)
	print(arg_44_0.text)
	print(arg_44_0.level)
	print(arg_44_0.mode)
	print(arg_44_0.statement)
	print(arg_44_0.name)
	print(arg_44_0.reply and "true" or "false")
	print("----DEBUG END----")
end

function Message.colorUpdate(arg_45_0)
	if os.time() > arg_45_0.timestamp + 300 then
		arg_45_0.reply = false
	end

	local var_45_0 = arg_45_0.reply and arg_45_0.tab and arg_45_0.tab:getId() == HELP_CHANNEL

	arg_45_0.shader = arg_45_0.groupId >= 4 and not var_45_0 and "text_light_red" or ""

	arg_45_0.label:setImageShader(arg_45_0.shader)

	if var_45_0 then
		arg_45_0.label:setColor("#26C4F5")
	end
end

function onConsoleTextClicked(arg_46_0, arg_46_1, arg_46_2)
	for iter_46_0, iter_46_1 in pairs(arg_46_0.keywords) do
		local var_46_0 = iter_46_1[1] - 1
		local var_46_1 = iter_46_1[2] - 1

		if var_46_0 <= arg_46_2 and arg_46_2 < var_46_1 then
			local var_46_2 = g_chat:getTabByName(NPC_NAME_CHAT)

			if var_46_2 then
				g_chat:sendMessage(arg_46_1:sub(var_46_0 + 1, var_46_1), var_46_2)
			end
		end
	end
end

function onTextHoverChange(arg_47_0, arg_47_1, arg_47_2)
	local var_47_0 = false

	for iter_47_0, iter_47_1 in pairs(arg_47_0.keywords) do
		local var_47_1 = iter_47_1[1] - 1
		local var_47_2 = iter_47_1[2] - 1

		if var_47_1 <= arg_47_1 and arg_47_1 < var_47_2 then
			var_47_0 = true
		end
	end

	if var_47_0 and arg_47_2 then
		g_mouse.pushCursor("pointer")
	else
		g_mouse.popCursor("pointer")
	end
end
