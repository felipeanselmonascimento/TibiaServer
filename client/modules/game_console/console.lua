local var_0_0

SayModes = {
	{
		icon = "/images/game/console/whisper",
		messageType = MessageModes.Whisper
	},
	{
		icon = "/images/game/console/say",
		messageType = MessageModes.Say
	},
	{
		icon = "/images/game/console/yell",
		messageType = MessageModes.Yell
	}
}
ChannelEventFormats = {
	[ChannelEvent.Join] = "%s joined the channel.",
	[ChannelEvent.Leave] = "%s left the channel.",
	[ChannelEvent.Invite] = "%s has been invited to the channel.",
	[ChannelEvent.Exclude] = "%s has been removed from the channel."
}

local var_0_1 = true
local var_0_2 = ""
local var_0_3
local var_0_4
local var_0_5

ConsoleTextEdit = nil
ConsoleHelperBar = nil
ConsoleHelperBarConfig = {
	dotPhase = 0,
	playerName = "",
	statement = 0,
	update = function(arg_1_0, arg_1_1, arg_1_2)
		if ConsoleHelperBarConfig.statement == arg_1_1 then
			return
		end

		ConsoleHelperBarConfig.statement = arg_1_1

		if ConsoleHelperBar then
			if arg_1_1 == 0 then
				ConsoleHelperBar:setVisible(false)
				ConsoleHelperBar.replyMessage:setText("")
				ConsoleHelperBarConfig:stopDots()
			else
				ConsoleHelperBar:setVisible(true)
				ConsoleHelperBar.replyMessage:setText("Replying " .. arg_1_2 .. ".")
				ConsoleHelperBarConfig:startDots(arg_1_2)
			end
		end

		if ConsoleTextEdit and arg_1_2 and arg_1_1 ~= 0 then
			local var_1_0 = ConsoleTextEdit:getText()

			ConsoleTextEdit:setText(arg_1_2 .. " - " .. var_1_0)
			ConsoleTextEdit:setCursorPos(#ConsoleTextEdit:getText())
		elseif ConsoleTextEdit and arg_1_1 == 0 then
			local var_1_1 = ConsoleTextEdit:getText():gsub("^%s*[^,]+-%s*", "")

			ConsoleTextEdit:setText(var_1_1)
			ConsoleTextEdit:setCursorPos(#var_1_1)
		end

		ConsoleHelperBarConfig.playerName = arg_1_2
	end,
	startDots = function(arg_2_0, arg_2_1)
		ConsoleHelperBarConfig:stopDots()

		local var_2_0 = {
			".",
			"..",
			"..."
		}

		ConsoleHelperBarConfig.dotPhase = 1
		ConsoleHelperBarConfig.dotEvent = cycleEvent(function()
			if not ConsoleHelperBar or not ConsoleHelperBar.replyMessage then
				ConsoleHelperBarConfig:stopDots()

				return
			end

			ConsoleHelperBarConfig.dotPhase = ConsoleHelperBarConfig.dotPhase % 3 + 1

			ConsoleHelperBar.replyMessage:setText("Replying " .. arg_2_1 .. var_2_0[ConsoleHelperBarConfig.dotPhase])
		end, 500)
	end,
	stopDots = function()
		if ConsoleHelperBarConfig.dotEvent then
			removeEvent(ConsoleHelperBarConfig.dotEvent)

			ConsoleHelperBarConfig.dotEvent = nil
		end

		ConsoleHelperBarConfig.dotPhase = 0
	end,
	reset = function()
		ConsoleHelperBarConfig:update(0, "")
	end
}
g_chat = nil
g_channel = nil
MAX_LINES = 200
MAX_MESSAGE_PER_SECOND = 20
MAX_HISTORY = 500

if not ChannelConfig then
	ChannelConfig = {}
end

local var_0_6 = {}

function init()
	var_0_0 = g_ui.loadUI("console", m_interface.getBottomPanel())

	if g_app:isMobile() then
		var_0_0:setVisible(false)
	end

	ConsoleTextEdit = var_0_0:recursiveGetChildById("consoleTextEdit")

	local var_6_0 = var_0_0:recursiveGetChildById("consoleContentPanel")
	local var_6_1 = var_0_0:recursiveGetChildById("consoleTabBar")

	ConsoleHelperBar = var_0_0:recursiveGetChildById("consoleHelperBar")

	var_6_1:setContentWidget(var_6_0)
	connect(var_0_0:recursiveGetChildById("toggleChat"), {
		onClick = function()
			modules.game_console.toggleChat()
		end
	})
	connect(var_0_0:recursiveGetChildById("sayModeButton"), {
		onClick = function()
			modules.game_console.sayModeChange()
		end
	})
	connect(var_0_0:recursiveGetChildById("exivaOption"), {
		onClick = function()
			modules.game_exiva_options.onRequestExivaOptions()
		end
	})
	connect(var_0_0:recursiveGetChildById("ignoreButton"), {
		onClick = function()
			modules.game_console.Communication:onClickIgnoreButton()
		end
	})
	connect(var_0_0:recursiveGetChildById("channelsButton"), {
		onClick = function()
			g_game.requestChannels()
		end
	})
	connect(var_0_0:recursiveGetChildById("closeChannelButton"), {
		onClick = function()
			modules.game_console.removeCurrentTab()
		end
	})
	connect(var_0_0:recursiveGetChildById("orangeTalkButton"), {
		onClick = function()
			modules.game_console.changeSayModeToOrange()
		end
	})
	ConsoleHelperBarConfig:reset()
	connect(ConsoleHelperBar.cancelReply, {
		onClick = function()
			ConsoleHelperBarConfig:reset()
		end
	})

	g_chat = Chat.new(var_0_0, MAX_LINES)
	g_channel = Channel.new()

	function var_6_1.onIndexChange(arg_15_0, arg_15_1)
		Options.swapChannel(arg_15_0, arg_15_1)
	end

	load()

	function var_0_0.onKeyPress(arg_16_0, arg_16_1, arg_16_2)
		if arg_16_2 ~= KeyboardCtrlModifier or arg_16_1 ~= KeyC then
			return false
		end

		local var_16_0 = g_chat:getBuffer().selectionText

		if not var_16_0 then
			var_16_0 = g_chat:getReadOnlyBuffer().selectionText

			if not var_16_0 then
				return false
			end
		end

		arg_16_0:onCopyText(var_16_0)

		return true
	end

	g_keyboard.bindKeyPress("Shift+Up", function()
		navigateMessageHistory(1)
	end, var_0_0)
	g_keyboard.bindKeyPress("Shift+Down", function()
		navigateMessageHistory(-1)
	end, var_0_0)
	g_keyboard.bindKeyDown("Escape", function()
		toggle()
	end, var_0_0)
	var_6_1:setNavigation(var_0_0:getChildById("prevChannelButton"), var_0_0:getChildById("nextChannelButton"))

	var_0_4 = var_0_0:recursiveGetChildById("toggleChat")

	connect(g_game, {
		onTalk = onTalk,
		onTextMessage = onTextMessage,
		onChannelList = onChannelList,
		onOpenChannel = onOpenChannel,
		onCloseChannel = onCloseChannel,
		onChannelEvent = onChannelEvent,
		onOpenPrivateChannel = onOpenPrivateChannel,
		onOpenOwnPrivateChannel = onOpenOwnPrivateChannel,
		onManageOrangeTalk = onManageOrangeTalk,
		onGameStart = onGameStart,
		onGameEnd = onGameEnd
	})

	if g_game.isOnline() then
		onGameStart()
	end
end

function terminate()
	save()
	ConsoleHelperBarConfig:stopDots()

	ConsoleTextEdit = nil
	ConsoleHelperBar = nil

	disconnect(g_game, {
		onTalk = onTalk,
		onTextMessage = onTextMessage,
		onChannelList = onChannelList,
		onOpenChannel = onOpenChannel,
		onCloseChannel = onCloseChannel,
		onChannelEvent = onChannelEvent,
		onOpenPrivateChannel = onOpenPrivateChannel,
		onOpenOwnPrivateChannel = onOpenOwnPrivateChannel,
		onManageOrangeTalk = onManageOrangeTalk,
		onGameStart = onGameStart,
		onGameEnd = onGameEnd
	})
	g_chat:terminate()
	Communication:saveSettings()
end

function save()
	local var_21_0 = {
		messageHistory = g_chat:getMessageHistory()
	}

	g_settings.setNode("game_console", var_21_0)
end

function getConsole()
	return var_0_0:recursiveGetChildById("consoleTextEdit")
end

-- Celular: o init() esconde o console inteiro (var_0_0) e o botao CHAT da coluna
-- da esquerda so' dava altura ao gameBottomPanel -- abria uma faixa vazia ("chat
-- invisivel"). O botao mostra/esconde por aqui e foca a linha de texto, que no
-- browser e' o que faz o <input> (teclado) aparecer.
function setConsoleVisible(arg_visible)
	if not var_0_0 then
		return
	end

	var_0_0:setVisible(arg_visible)

	-- sem focar a linha por aqui: o iOS rola a pagina para mostrar um <input> focado
	-- (o overlay do teclado) e todo toque passa a cair deslocado; o teclado so' abre
	-- com o toque na propria linha (webinput.js), que e' quando o foco faz sentido
	if arg_visible then
		if ConsoleTextEdit then
			ConsoleTextEdit:setEnabled(true)
		end
	elseif ConsoleTextEdit and ConsoleTextEdit:isFocused() then
		m_interface.getRootPanel():focus()
	end
end

function sendCurrentMessage(arg_23_0)
	if #ConsoleTextEdit:getText() == 0 then
		if arg_23_0 and var_0_1 then
			sendTemporaryMessage()
		end

		return
	end

	if not var_0_3 and #ConsoleTextEdit:getText() == 0 then
		return
	end

	g_chat:sendCurrentMessage()
end

function addText(arg_24_0, arg_24_1, arg_24_2, arg_24_3, arg_24_4, arg_24_5)
	g_chat:addText(arg_24_0, arg_24_1, arg_24_2, arg_24_3, arg_24_4, arg_24_5)
end

function switchMode(arg_25_0)
	if arg_25_0 then
		var_0_0:setImageColor("#ffffff88")
	else
		var_0_0:setImageColor("white")
	end
end

function isChatEnabled()
	return var_0_1
end

function sendMessage(arg_27_0)
	g_chat:sendMessage(arg_27_0)
end

function enableChat(arg_28_0)
	if g_app.isMobile() then
		return
	end

	if var_0_5 then
		return
	end

	if var_0_4:isChecked() then
		return var_0_4:setChecked(false)
	end

	ConsoleTextEdit:enable()
	ConsoleTextEdit:setText(var_0_2)

	var_0_2 = ""

	ConsoleTextEdit:setCursorPos(-1)
	modules.game_walking.disableWSAD()
	var_0_4:setTooltip(tr("Enable/disable chat"))
end

function disableChat()
	if g_app.isMobile() then
		return
	end

	if var_0_5 then
		return
	end

	if not var_0_4:isChecked() then
		return var_0_4:setChecked(true)
	end

	var_0_2 = ConsoleTextEdit:getText()

	ConsoleTextEdit:setText("")
	ConsoleTextEdit:disable()
	modules.game_walking.enableWSAD()
	var_0_4:setTooltip(tr("Enable/disable chat"))
end

function setChatState(arg_30_0)
	var_0_0:recursiveGetChildById("toggleChat"):setText(tr("Chat %s", arg_30_0 and "On" or "Off"))
	ConsoleTextEdit:setEnabled(arg_30_0)

	var_0_3 = arg_30_0

	if arg_30_0 then
		var_0_1 = true

		scheduleEvent(function()
			if modules.game_walking then
				modules.game_walking.disableWSAD()
			end
		end, 50)
	else
		var_0_1 = false

		scheduleEvent(function()
			if modules.game_walking then
				modules.game_walking.enableWSAD()
			end
		end, 50)
	end
end

function toggleChat(arg_33_0)
	if modules.game_interface.isInternalLocked() then
		return
	end

	local var_33_0 = var_0_0.parentPanel:recursiveGetChildById("invisibleClick")

	if var_33_0 then
		var_33_0:destroy()
	end

	local var_33_1 = var_0_0:recursiveGetChildById("toggleChat")

	if var_0_3 or arg_33_0 then
		var_33_1:setText(tr("Chat Off"))
		ConsoleTextEdit:setEnabled(false)

		g_ui.createWidget("ClickConsole", var_0_0.parentPanel).onClick = toggleChat
		var_0_3 = false

		modules.game_actionbar.switchChatMode(false)
		modules.game_walking.enableWSAD()

		var_0_1 = false
	else
		var_33_1:setText(tr("Chat On"))
		ConsoleTextEdit:setEnabled(true)
		ConsoleTextEdit:focus()

		var_0_3 = true

		modules.game_walking.disableWSAD()
		modules.game_actionbar.switchChatMode(true)

		var_0_1 = true
	end

	local var_33_2 = rootWidget:recursiveGetChildById("TNpcModalWindow")

	if var_33_2 and var_33_2:isVisible() then
		local var_33_3 = var_33_2:recursiveGetChildById("toggleChat")

		if var_33_3 then
			var_33_3:setText(var_33_1:getText())
		end
	end
end

function sendTemporaryMessage()
	local var_34_0 = var_0_0:recursiveGetChildById("toggleChat")

	if var_34_0:getText() == "Chat On*" then
		if #ConsoleTextEdit:getText() > 0 then
			modules.game_console.sendCurrentMessage()
		end

		var_0_1 = false

		modules.game_actionbar.switchChatMode(false)
		modules.game_walking.enableWSAD()
		var_34_0:setText(tr("Chat Off"))
		ConsoleTextEdit:setEnabled(false)
	end
end

function onEnterPressed(arg_35_0)
	local var_35_0 = var_0_0:recursiveGetChildById("toggleChat")
	local var_35_1 = var_0_0.parentPanel:recursiveGetChildById("invisibleClick")

	if var_35_1 then
		var_35_1:destroy()
	end

	if not m_interface.getRootPanel():isFocused() and not arg_35_0 then
		return
	end

	if g_ui.getCustomInputWidget() and not arg_35_0 then
		return
	end

	modules.game_walking.stopSmartWalk()

	if not var_0_3 then
		if var_0_1 then
			var_35_0:setText(tr("Chat Off"))
			ConsoleTextEdit:setEnabled(false)

			g_ui.createWidget("ClickConsole", var_0_0.parentPanel).onClick = toggleChat
			var_0_1 = false

			modules.game_actionbar.switchChatMode(false)
			modules.game_walking.enableWSAD()
		else
			var_35_0:setText(tr("Chat On*"))
			ConsoleTextEdit:setEnabled(true)
			ConsoleTextEdit:focus()
			modules.game_walking.disableWSAD()
			modules.game_actionbar.switchChatMode(true)
			scheduleEvent(function()
				var_0_1 = true
			end, 10)
		end
	end
end

function removeCurrentTab()
	g_chat:removeCurrentTab()
end

function changeSayModeToOrange()
	g_game.talk("/orangechat " .. (g_chat:isOrangeTalkEnabled() and "yellow" or "orange"))
end

function clearOrSelectText()
	if string.len(ConsoleTextEdit:getText()) == 0 then
		g_chat:selectAll()
	else
		ConsoleTextEdit:clearText()
	end
end

function hasOwnPrivateTab()
	return g_chat:hasOwnPrivateTab()
end

function sayModeChange(arg_41_0)
	g_chat:sayModeChange(arg_41_0)
end

function load()
	local var_42_0 = g_settings.getNode("game_console")

	if var_42_0 then
		g_chat:setMessageHistory(var_42_0.messageHistory or {})
	end

	Communication:loadSettings()
end

function doCreateChannelWindow()
	local var_43_0 = g_ui.displayUI("channelswindow")

	g_channel:setChannelWindow(var_43_0)
end

function doCreateCommunicationWindow()
	local var_44_0 = g_ui.displayUI("communicationwindow")

	Communication:setWindow(var_44_0)
end

function navigateMessageHistory(arg_45_0)
	g_chat:navigateMessageHistory(arg_45_0)
end

function nextChannel()
	g_chat:selectNextTab()
end

function getTabByName(arg_47_0)
	return g_chat:getTabByName(arg_47_0)
end

function prevChannel()
	g_chat:selectPrevTab()
end

function selectDefault()
	g_chat:selectDefaultChannel()
end

function openHelp()
	g_game.joinChannel(HELP_CHANNEL)
end

function openLootChannel()
	g_channel:onOpenChannel(LOOT_CHANNEL_ID, "Loot")
	g_chat:addChannelConfig("Loot", LOOT_CHANNEL_ID)
end

function openSpellChannel()
	g_channel:onOpenChannel(SPELL_CHANNEL_ID, SPELL_CHANNEL_NAME)
	g_chat:addChannelConfig(SPELL_CHANNEL_NAME, SPELL_CHANNEL_ID)
end

function closeSpellChannel()
	if g_chat:getCurrentTabName() == SPELL_CHANNEL_NAME then
		selectDefault()
	end

	g_chat:removeTabByName(SPELL_CHANNEL_NAME)
end

function openRaidsChannel()
	local var_54_0 = g_channel:onOpenChannel(RAID_CHANNEL_ID, RAID_CHANNEL_NAME)

	if var_54_0 then
		var_54_0:blink(false)
	end

	g_chat:addChannelConfig(RAID_CHANNEL_NAME, RAID_CHANNEL_ID)
end

function closeRaidsChannel()
	if g_chat:getCurrentTabName() == RAID_CHANNEL_NAME then
		selectDefault()
	end

	g_chat:removeTabByName(RAID_CHANNEL_NAME)
end

function openNPCChannel()
	g_chat:addTabMessages("NPCs", true)
	g_chat:addChannelConfig("NPCs", 0)
end

function openServerChannel()
	g_chat:selectServerChannel()
end

function getChatLocked()
	return not var_0_3
end

function lockChat()
	if var_0_5 then
		return
	end

	var_0_5 = true

	var_0_4:disable()

	if not var_0_4:isChecked() then
		var_0_2 = ConsoleTextEdit:getText()

		ConsoleTextEdit:setText("")
		ConsoleTextEdit:disable()
	end
end

function unlockChat()
	if not var_0_5 then
		return
	end

	var_0_5 = false

	var_0_4:enable()

	if not var_0_4:isChecked() then
		ConsoleTextEdit:enable()
		ConsoleTextEdit:setText(var_0_2)

		var_0_2 = ""

		ConsoleTextEdit:setCursorPos(-1)
	end
end

function onGameStart()
	var_0_6 = Options.getOpenChannels()

	g_chat:online()
	ConsoleHelperBarConfig:reset()

	for iter_61_0, iter_61_1 in ipairs(modules.game_sidebars.getChannelOptions()) do
		local var_61_0 = tonumber(iter_61_1.channel) or 0

		if var_61_0 ~= 0 and iter_61_1.name ~= LOCAL_CHAT_NAME and iter_61_1.name ~= SERVER_LOG_NAME and iter_61_1.name ~= SPELL_CHANNEL_NAME and iter_61_1.name ~= RAID_CHANNEL_NAME then
			g_game.joinChannel(var_61_0)

			if var_61_0 == LOOT_CHANNEL_ID then
				openLootChannel()
			end
		end
	end

	local var_61_1 = modules.game_sidebars.getChannelOptions()

	for iter_61_2 = #var_61_1, 1, -1 do
		local var_61_2 = var_61_1[iter_61_2]

		if not tonumber(var_61_2.channel) then
			local var_61_3 = 0
		end

		if var_61_2.name == SPELL_CHANNEL_NAME and m_settings.getOption("showSpellChat") then
			openSpellChannel()
		elseif var_61_2.name == RAID_CHANNEL_NAME and m_settings.getOption("showRaidChat") then
			openRaidsChannel()
		elseif var_61_2.name == LOCAL_CHAT_NAME then
			g_chat:addTabMessages(LOCAL_CHAT_NAME)
			g_chat:addChannelConfig(LOCAL_CHAT_NAME, 0)
		elseif var_61_2.name == SERVER_LOG_NAME then
			g_chat:addTabMessages(SERVER_LOG_NAME)
			g_chat:addChannelConfig(SERVER_LOG_NAME, 0)
		end
	end

	if tab then
		tab:removeBlink()
	end

	if g_chat and g_chat.reorderTabsBySidebarOptions then
		g_chat:reorderTabsBySidebarOptions()
	end

	g_chat:selectDefaultChannel()
end

function onGameEnd()
	for iter_62_0, iter_62_1 in pairs(g_chat:getTabsName()) do
		if not iter_62_1:isLocalChat() and not iter_62_1:isServerLogChat() and not iter_62_1:isRaidChannel() then
			g_chat:removeTabByName(iter_62_0)
		end
	end

	g_chat:offline()

	var_0_2 = ConsoleTextEdit:getText()

	ConsoleTextEdit:setText("")
end

-- name, level, mode, text, channelId, pos, statement, groupId, reply, worldId, global
-- Nosso protocolo (Canary) só manda até statement: groupId/reply/worldId/global são extensões
-- do RubinOT (chat global entre mundos), então entram com padrão aqui — sem isso o Chat.onTalk
-- compara nil com número e engole a mensagem inteira, inclusive o balão sobre o personagem.
function onTalk(arg_63_0, arg_63_1, arg_63_2, arg_63_3, arg_63_4, arg_63_5, arg_63_6, arg_63_7, arg_63_8, arg_63_9, arg_63_10)
	g_chat:onTalk(arg_63_0, arg_63_1, arg_63_2, arg_63_3, arg_63_4, arg_63_5, arg_63_6 or 0, arg_63_7 or GroupTypes.GroupPlayer, arg_63_8 or false, arg_63_9 or g_game.getWorldId(), arg_63_10 or false)
end

function onTextMessage(arg_64_0, arg_64_1)
	g_chat:onTextMessage(arg_64_0, arg_64_1)
end

function onChannelList(arg_65_0)
	g_channel:onChannelList(arg_65_0)
end

function onOpenChannel(arg_66_0, arg_66_1, arg_66_2, arg_66_3)
	g_channel:onOpenChannel(arg_66_0, arg_66_1, arg_66_2, arg_66_3)
end

function onCloseChannel(arg_67_0)
	g_channel:onCloseChannel(arg_67_0)
end

function onOpenPrivateChannel(arg_68_0, arg_68_1, arg_68_2)
	g_channel:onOpenPrivateChannel(arg_68_0, true, arg_68_1, arg_68_2)
end

function onOpenOwnPrivateChannel(arg_69_0, arg_69_1)
	g_channel:onOpenOwnPrivateChannel(arg_69_0, arg_69_1)
end

function onChannelEvent(arg_70_0, arg_70_1, arg_70_2)
	g_channel:onChannelEvent(arg_70_0, arg_70_1, arg_70_2)
end

function updateCurrentTab()
	g_chat:updateCurrent()
end

function toggle()
	if (g_settings.getBoolean("escWasdToggle") or g_settings.getBoolean("enterWasdToggle")) and not var_0_5 then
		if not var_0_4:isChecked() then
			disableChat()
		else
			enableChat()
		end
	end
end

function onPlayerUnload()
	local var_73_0 = {
		{
			channel = 0,
			name = LOCAL_CHAT_NAME
		},
		{
			channel = 0,
			name = SERVER_LOG_NAME
		}
	}
	local var_73_1 = {}

	for iter_73_0, iter_73_1 in ipairs(var_73_0) do
		var_73_1[iter_73_1.name] = true
	end

	local var_73_2 = var_0_0 and var_0_0:recursiveGetChildById("consoleTabBar")

	if var_73_2 then
		local var_73_3 = var_73_2:getChildCount() or 0

		for iter_73_2 = 1, var_73_3 do
			local var_73_4 = var_73_2:getChildByIndex(iter_73_2)

			if var_73_4 then
				local var_73_5 = var_73_4.fullName

				if var_73_5 and not var_73_1[var_73_5] then
					var_73_1[var_73_5] = true

					table.insert(var_73_0, {
						name = var_73_5,
						channel = tonumber(var_73_4.channelId) or 0
					})
				end
			end
		end
	end

	modules.game_sidebars.setChannelOptions(var_73_0)
end

function onPlayerLoad()
	if Options.getReadOnlyChannel() then
		g_chat:setupReadOnly(Options.getReadOnlyChannel())
	end
end

function sendPrivateMessage(arg_75_0, arg_75_1, arg_75_2, arg_75_3)
	local var_75_0 = g_chat:getTabByName(arg_75_0)

	if not var_75_0 then
		return
	end

	g_chat:sendPrivateMessage(var_75_0, arg_75_1, arg_75_2, arg_75_3)
end

function getNavigateMessageHistory(arg_76_0)
	return g_chat:getNavigateMessageHistory(arg_76_0)
end

function onManageOrangeTalk(arg_77_0)
	g_chat:onManageOrangeTalk(arg_77_0)
end
