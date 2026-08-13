messagesPanel = nil
StatusLabel = nil

function init()
	for iter_1_0, iter_1_1 in pairs(MessageTypes) do
		registerMessageMode(iter_1_0, displayMessage)
	end

	connect(g_game, "onGameEnd", clearMessages)
	connect(g_game, "onServerError", displayServerError)

	messagesPanel = g_ui.loadUI("textmessage", m_interface.getRootPanel())
	StatusLabel = m_interface.getRootPanel():recursiveGetChildById("statusLabel")
end

function terminate()
	for iter_2_0, iter_2_1 in pairs(MessageTypes) do
		unregisterMessageMode(iter_2_0, displayMessage)
	end

	disconnect(g_game, "onGameEnd", clearMessages)
	disconnect(g_game, "onServerError", displayServerError)
	clearMessages()
	messagesPanel:destroy()
end

function displayMessage(arg_3_0, arg_3_1)
	if not g_game.isOnline() then
		return
	end

	local var_3_0 = MessageTypes[arg_3_0]

	if not var_3_0 or g_game.isInCinematicView() then
		return
	end

	if var_3_0 == SpeakTypesSettings.none then
		return
	end

	if arg_3_0 == MessageModes.Loot and not m_settings.getOption("showLootMessagesInConsole") then
		return
	end

	if arg_3_0 == MessageModes.HotkeyUse and not m_settings.getOption("showHotkeyMessagesInConsole") then
		return
	end

	if var_3_0.screenTarget and m_settings.getOption("showMessages") then
		local var_3_1 = messagesPanel:recursiveGetChildById(var_3_0.screenTarget)

		if var_3_0.screenTarget == "statusLabel" then
			var_3_1 = StatusLabel
		end

		if arg_3_0 == MessageModes.Look or arg_3_0 == MessageModes.Game then
			local var_3_2, var_3_3 = string.find(arg_3_1, "%[color=")
			local var_3_4 = string.format("[color=%s]%s[/color]", var_3_0.color, var_3_2 == 1 and var_3_3 == 7 and " " .. arg_3_1 or arg_3_1)

			var_3_1:setRichText(var_3_4)
		elseif arg_3_0 == MessageModes.Raid or arg_3_0 == MessageModes.RaidHalloween then
			local var_3_5 = arg_3_1

			if string.starts(arg_3_1, "[color=") then
				_, var_3_5 = string.match(arg_3_1, "^%[color=\"(.-)\"%](.*)%[/color%]$")
			end

			var_3_1:setText(var_3_5)
			var_3_1:setColor(var_3_0.color)
		elseif not var_3_0.colored then
			var_3_1:setColor(var_3_0.color)
			var_3_1:setText(arg_3_1)
		else
			local var_3_6 = arg_3_1:tocolored()

			var_3_1:setColoredText(var_3_6)
		end

		var_3_1:setVisible(true)
		removeEvent(var_3_1.hideEvent)

		var_3_1.hideEvent = scheduleEvent(function()
			var_3_1:setVisible(false)
		end, var_3_0.visibleTime or 5000)
	end
end

function displayPrivateMessage(arg_5_0)
	displayMessage(254, arg_5_0)
end

function displayStatusMessage(arg_6_0)
	displayMessage(MessageModes.Status, arg_6_0)
end

function displayFailureMessage(arg_7_0)
	displayMessage(MessageModes.Failure, arg_7_0)
end

-- 0xED (GameServerSendError): recusa do servidor com texto proprio -- reward
-- wall, store, prey. Ninguem escutava o onServerError, entao toda recusa
-- desse tipo sumia em silencio (ex.: coletar a reward wall pelo icone sem
-- instant reward access nao dizia nada, parecia que o Ok nao funcionava).
function displayServerError(arg_7_1, arg_7_2)
	if arg_7_2 and arg_7_2 ~= "" then
		displayFailureMessage(arg_7_2)
	end
end

function displayGameMessage(arg_8_0)
	displayMessage(MessageModes.Game, arg_8_0)
end

function displayBroadcastMessage(arg_9_0)
	displayMessage(MessageModes.Warning, arg_9_0)
end

function clearMessages()
	for iter_10_0, iter_10_1 in pairs(messagesPanel:recursiveGetChildren()) do
		if iter_10_1:getId():match("Label") then
			iter_10_1:hide()
			removeEvent(iter_10_1.hideEvent)
		end
	end
end

function LocalPlayer.onAutoWalkFail(arg_11_0, arg_11_1)
	modules.game_textmessage.displayFailureMessage(tr("There is no way."))
end

function getStatusLabel()
	return StatusLabel
end
