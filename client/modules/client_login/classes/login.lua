if not LoginEvent then
	LoginEvent = {
		internalTries = 1,
		loginTries = 0,
		charInfo = {}
	}
	LoginEvent.__index = LoginEvent
end

local var_0_0 = LoginEvent

function LoginEvent.getLoadBox(arg_1_0)
	return arg_1_0.loadBox
end

function LoginEvent.setCharInfo(arg_2_0, arg_2_1)
	arg_2_0.charInfo = arg_2_1
end

function LoginEvent.reset(arg_3_0)
	if arg_3_0.event then
		removeEvent(arg_3_0.event)

		arg_3_0.event = nil
	end

	arg_3_0.charInfo = {}
	arg_3_0.internalTries = 1

	if arg_3_0.loadBox then
		arg_3_0:destroyLoadBox()
	end
end

function LoginEvent.tryLogin(arg_4_0)
	local var_4_0 = getAutoReconnect(arg_4_0.charInfo.characterName)

	local function var_4_1(arg_5_0, arg_5_1)
		if type(arg_5_0) ~= "string" or arg_5_0 == "" then
			g_logger.error(string.format("Invalid %s: %s", arg_5_1, tostring(arg_5_0)))
			onGameConnectionError("", 16655)

			return false
		end

		return true
	end

	if not var_4_1(arg_4_0.charInfo.characterName, "character name") or not var_4_1(arg_4_0.charInfo.worldName, "world name") or not var_4_1(arg_4_0.charInfo.worldHost, "world host") then
		return
	end

	if not arg_4_0.charInfo.worldPort or not tonumber(arg_4_0.charInfo.worldPort) or tonumber(arg_4_0.charInfo.worldPort) <= 0 then
		g_logger.error(string.format("Invalid world port: %s", tostring(arg_4_0.charInfo.worldPort)))
		onGameConnectionError("", 16655)

		return
	end

	if not var_4_1(G.account, "account name") or not var_4_1(G.password, "password") then
		return
	end

	if arg_4_0.internalTries > 100 then
		onGameConnectionError("", 16654)

		return
	end

	arg_4_0.loginTries = arg_4_0.loginTries + 1

	if var_4_0 == false and arg_4_0.loginTries > 10 and not CharacterList.waiting then
		onGameConnectionError("", 16654)

		return
	end

	if g_game.isOnline() then
		if arg_4_0.internalTries == 1 then
			g_game.doThing(false)
			g_game.safeLogout()
			g_game.doThing(true)
		end

		arg_4_0.event = scheduleEvent(function()
			arg_4_0.internalTries = arg_4_0.internalTries + 1

			if arg_4_0.internalTries >= 10 then
				arg_4_0.internalTries = 0
				arg_4_0.loginTries = 0

				return
			end

			arg_4_0:tryLogin()
		end, 100)

		return
	end

	CharacterList.hide()

	local var_4_2

	if CharacterList.camRecordCheck and CharacterList.camRecordCheck:isChecked() then
		var_4_2 = string.format("%s_%s_%s.rec", arg_4_0.charInfo.characterName, arg_4_0.charInfo.worldName, os.date("%Y%m%d%H%M%S"))
	end

	local var_4_3 = Worlds:getWorldByName(arg_4_0.charInfo.worldName)

	if not var_4_3 then
		onGameConnectionError("", 16655)

		return
	end

	EnterGame.setCurrentWorldId(var_4_3:getId())

	local var_4_4

	if arg_4_0.charInfo.arenaaccess then
		var_4_3 = Worlds:getWorldByName("Neutral")

		Proxies:changePort(var_4_3)

		var_4_4 = g_game.loginWorld(G.account, G.password, var_4_3.name, var_4_3.externaladdressunprotected, tonumber(arg_4_0.charInfo.worldPort), arg_4_0.charInfo.characterName, G.authenticatorToken, G.sessionKey, var_4_2)
	else
		Proxies:changePort(var_4_3)

		var_4_4 = g_game.loginWorld(G.account, G.password, arg_4_0.charInfo.worldName, arg_4_0.charInfo.worldHost, tonumber(arg_4_0.charInfo.worldPort), arg_4_0.charInfo.characterName, G.authenticatorToken, G.sessionKey, var_4_2)
	end

	if not var_4_4 then
		onGameConnectionError("", 16655)

		return
	end

	if not var_4_2 then
		g_logger.info("\n----------------------------------------------------------------------------")
		g_logger.info(os.date("\n> Session started at %b %d %Y %X"))
		g_logger.info(string.format("\n> Login to the World: %s - (%s:%d)\n> Character Name: %s", arg_4_0.charInfo.worldName, arg_4_0.charInfo.worldHost, arg_4_0.charInfo.worldPort, arg_4_0.charInfo.characterName))
		g_logger.info("\n> Starting Log ...\n")
		g_logger.info("-----------------------------------LOG--------------------------------------\n")
	end

	arg_4_0.loadBox = g_ui.createWidget("PopupLoading", rootWidget)

	if m_interface.getCleanBackground():isVisible() then
		arg_4_0.loadBox:hide()
	end

	local var_4_5 = arg_4_0.loadBox:recursiveGetChildById("popupText")

	if var_4_5 then
		var_4_5:setText(tr("Connecting to game server"))
	end

	removeEvent(arg_4_0.loadBoxDotsEvent)

	local var_4_6 = arg_4_0.loadBox:recursiveGetChildById("popupDots")
	local var_4_7 = 0

	local function var_4_8()
		if not arg_4_0.loadBox then
			return
		end

		var_4_7 = var_4_7 % 3 + 1

		if var_4_6 then
			var_4_6:setText(string.rep(".", var_4_7))
		end

		arg_4_0.loadBoxDotsEvent = scheduleEvent(var_4_8, 500)
	end

	arg_4_0.loadBoxDotsEvent = scheduleEvent(var_4_8, 500)

	local function var_4_9()
		arg_4_0:destroyLoadBox()
		g_game.cancelLogin()
		CharacterList.show()
	end

	local var_4_10 = arg_4_0.loadBox:recursiveGetChildById("popupCancelButton")

	if var_4_10 then
		var_4_10.onClick = var_4_9
	end

	arg_4_0.loadBox.onEscape = var_4_9
	arg_4_0.loadBox.onEnter = var_4_9

	bindWidgetKeys(arg_4_0.loadBox)
	arg_4_0.loadBox:raise()
	arg_4_0.loadBox:focus()
	g_settings.set("last-used-character", arg_4_0.charInfo.characterName)
	g_settings.set("last-used-world", arg_4_0.charInfo.worldName)
	g_settings.set("last-vocation", arg_4_0.charInfo.vocation)
end

function LoginEvent.setNewEvent(arg_9_0, arg_9_1)
	arg_9_0:reset()

	arg_9_0.charInfo = arg_9_1

	arg_9_0:tryLogin()
end

function LoginEvent.cancelLogin(arg_10_0)
	if arg_10_0.event then
		removeEvent(arg_10_0.event)

		arg_10_0.event = nil
	end

	if arg_10_0.loadBox then
		arg_10_0:destroyLoadBox()
	end

	g_game.doThing(false)
	g_game.cancelLogin()
	g_game.doThing(true)
end

function LoginEvent.destroyLoadBox(arg_11_0)
	removeEvent(arg_11_0.loadBoxDotsEvent)

	arg_11_0.loadBoxDotsEvent = nil

	if arg_11_0.loadBox then
		arg_11_0.loadBox:destroy()

		arg_11_0.loadBox = nil
	end
end
