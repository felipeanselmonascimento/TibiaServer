CharacterList = {}
CharacterList.message = ""
CharacterList.waiting = false
CharacterList.exitLagLoaded = true
CharacterList.scheduleTime = 5
CharacterList.lastTokenError = ConnectionToken.Logout
CharacterList.characterName = ""
CharacterList.screens = {}
CharacterList.selectedScreenValue = {}

local var_0_0 = {
	[29] = true,
	[26] = true,
	[27] = true,
	[28] = true
}
local var_0_1 = os.time({
	hour = 19,
	day = 14,
	month = 5,
	year = 2026,
	min = 0,
	sec = 0
})

local function var_0_2(arg_1_0)
	return var_0_0[arg_1_0] and os.time() < var_0_1
end

function bindWidgetKeys(arg_2_0)
	function arg_2_0.onKeyDown(arg_3_0, arg_3_1, arg_3_2)
		if arg_3_2 == KeyboardNoModifier then
			if (arg_3_1 == KeyEnter or arg_3_1 == KeyNumEnter) and arg_3_0.onEnter then
				signalcall(arg_3_0.onEnter, arg_3_0)

				return true
			elseif arg_3_1 == KeyEscape and arg_3_0.onEscape then
				signalcall(arg_3_0.onEscape, arg_3_0)

				return true
			end
		end

		return false
	end
end

local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7
local var_0_8
local var_0_9
local var_0_10
local var_0_11
local var_0_12
local var_0_13
local var_0_14
local var_0_15
local var_0_16
local var_0_17 = 0
local var_0_18
local var_0_19
local var_0_20
local var_0_21
local var_0_22
local var_0_23
local var_0_24
local var_0_25
local var_0_26 = false
local var_0_27
local var_0_28
local var_0_29
local var_0_30
local var_0_31 = 0
local var_0_32
local var_0_33 = {
	[0] = "OPEN PVP",
	"OPTIONAL PVP",
	"HARDCORE PVP",
	"RETRO OPEN PVP",
	"RETRO HARDCORE PVP"
}
local var_0_34 = {
	{
		id = "level_desc",
		label = "DESCENDING BY LEVEL"
	},
	{
		id = "level_asc",
		label = "ASCENDING BY LEVEL"
	},
	{
		id = "name_asc",
		label = "ASCENDING BY NAME"
	},
	{
		id = "name_desc",
		label = "DESCENDING BY NAME"
	},
	{
		id = "voc_asc",
		label = "ASCENDING BY VOCATION"
	},
	{
		id = "voc_desc",
		label = "DESCENDING BY VOCATION"
	}
}
local var_0_35 = "level_desc"
local var_0_36
local var_0_37 = {
	[0] = "/images/ui/entergame/altar_0",
	"/images/ui/entergame/altar_1",
	"/images/ui/entergame/altar_2",
	"/images/ui/entergame/altar_3"
}
local var_0_38
local var_0_39
local var_0_40
local var_0_41
local var_0_42 = {
	minLeftWidth = 350,
	gapRatio = 0.01,
	topMarginRatio = 0.074,
	rightMarginRatio = 0.038,
	leftMarginRatio = 0.05,
	rightWidthRatio = 0.215,
	leftWidthRatio = 0.275,
	minRightWidth = 280
}
local var_0_43 = {
	gap = 15,
	topMargin = 80,
	rightMargin = 60,
	leftMargin = 80,
	rightWidth = 340,
	leftWidth = 439,
	altarHeight = 620,
	altarWidth = 566
}

-- celular: ENTER/EXIT menores, centrados na barra de 48 px (ver updateLayout)
function applyMobileBottomButtons()
	if not g_app.isMobile() then
		return
	end

	for _, btn in ipairs({ var_0_28, var_0_29 }) do
		if btn then
			btn:setSize({
				width = 110,
				height = 36
			})
			btn:setMarginTop(0)
		end
	end
end

function updateLayout()
	if not var_0_3 then
		return
	end

	local var_4_0 = g_window.getWidth()
	local var_4_1 = g_window.getHeight()
	local var_4_2 = math.max(math.floor(var_4_0 * var_0_42.leftWidthRatio), var_0_42.minLeftWidth)
	local var_4_3 = math.floor(var_4_0 * var_0_42.leftMarginRatio)
	local var_4_4 = math.floor(var_4_0 * var_0_42.rightMarginRatio)
	local var_4_5 = math.floor(var_4_1 * var_0_42.topMarginRatio)
	local var_4_6 = math.floor(var_4_0 * var_0_42.gapRatio)

	var_0_43.leftWidth = var_4_2
	var_0_43.leftMargin = var_4_3
	var_0_43.rightMargin = var_4_4
	var_0_43.topMargin = var_4_5
	var_0_43.gap = var_4_6

	local var_4_7 = var_0_3:getChildById("leftPanel")
	local var_4_8 = var_0_3:getChildById("centerPanel")
	local var_4_9 = var_0_3:getChildById("eventsPanel")
	local var_4_10 = var_0_3:getChildById("countdownChar")

	if var_4_7 then
		var_4_7:setMarginLeft(var_4_3)
		var_4_7:setMarginTop(var_4_5)
	end

	if var_4_8 then
		var_4_8:setMarginTop(var_4_5)
		var_4_8:setMarginLeft(var_4_6)
		var_4_8:setMarginRight(var_4_6)
	end

	local var_4_11 = modules.client_login.isCountdownActive and modules.client_login.isCountdownActive()

	if var_4_10 then
		var_4_10:setMarginRight(var_4_4)
		var_4_10:setMarginTop(93)
	end

	if var_4_9 then
		var_4_9:setMarginRight(var_4_4)
		var_4_9:setMarginTop(var_4_11 and 243 or 93)
	end

	-- celular (browser, paisagem: ~1080x500 logicos na escala do login): tudo
	-- menor e sem as margens de desktop. g_window.getWidth() aqui e' FISICO (ate'
	-- 2x a largura logica), por isso o layout de cima estourava a tela.
	if g_app.isMobile() then
		local root = g_ui.getRootWidget()
		local W, H = root:getWidth(), root:getHeight()

		if var_4_7 then
			var_4_7:setWidth(math.min(360, math.floor(W * 0.36)))
			var_4_7:setMarginLeft(10)
			var_4_7:setMarginTop(8)
			var_4_7:setMarginBottom(56)
		end

		if var_4_9 then
			-- o centerPanel ancora a direita no eventsPanel: encolhe a zero em vez de so' esconder
			var_4_9:setVisible(false)
			var_4_9:setWidth(0)
			var_4_9:setMarginRight(0)
		end

		if var_4_8 then
			var_4_8:setMarginTop(8)
			var_4_8:setMarginLeft(6)
			var_4_8:setMarginRight(6)
			var_4_8:setMarginBottom(52)
		end

		if var_4_10 then
			var_4_10:setMarginRight(10)
			var_4_10:setMarginTop(8)
		end

		if var_0_5 then
			local side = math.max(200, math.min(330, H - 120))

			var_0_5:setImageAutoResize(false) -- senao trocar de altar (setas) volta aos 626 px
			var_0_5:setSize({
				width = side,
				height = math.floor(side * 612 / 626)
			})
			var_0_5:setMarginTop(-10)
			var_0_5:setMarginLeft(-20)

			local creature = var_0_3:recursiveGetChildById("previewCreature")
			local effect = var_0_3:recursiveGetChildById("previewEffect")

			if creature then
				creature:setMarginTop(-30)
				creature:setMarginLeft(-35)
			end

			if effect then
				effect:setMarginTop(-30)
				effect:setMarginLeft(-35)
			end
		end

		applyMobileBottomButtons()

		return
	end

	if var_0_5 then
		var_0_5:setSize({
			width = 626,
			height = 612
		})
	end
end

local var_0_44 = {}
local var_0_45
local var_0_46

local function var_0_47()
	if var_0_46 then
		removeEvent(var_0_46)

		var_0_46 = nil
	end

	if var_0_45 then
		var_0_45:destroy()

		var_0_45 = nil
	end
end

local function var_0_48()
	var_0_47()
	CharacterList.showAgain()
end

local function var_0_49(arg_7_0, arg_7_1, arg_7_2, arg_7_3)
	var_0_47()

	arg_7_3 = arg_7_3 or {}

	local var_7_0 = g_ui.createWidget("PopupError", rootWidget)
	local var_7_1 = var_7_0:recursiveGetChildById("popupTitle")

	if var_7_1 then
		var_7_1:setText(arg_7_0)
	end

	local var_7_2 = var_7_0:recursiveGetChildById("popupText")

	if var_7_2 then
		var_7_2:setRichText(arg_7_1)
	end

	if var_7_2 then
		local var_7_3 = var_7_2:getTextSize().height
		local var_7_4 = math.max(200, 120 + var_7_3 + 30)
		local var_7_5 = var_7_0:recursiveGetChildById("windowBg")

		if var_7_5 then
			var_7_5:setHeight(var_7_4)
		end

		var_7_0:setHeight(var_7_4 + 30)
	end

	local var_7_6 = var_7_0:recursiveGetChildById("popupOkButton")

	if var_7_6 then
		var_7_6:destroy()
	end

	local var_7_7 = #arg_7_2

	if var_7_7 == 1 then
		local var_7_8 = g_ui.createWidget("EntergameButton", var_7_0)

		var_7_8:setId("popupBtn1")
		var_7_8:setText(arg_7_2[1].text)
		var_7_8:setSize({
			width = 147,
			height = 49
		})
		var_7_8:addAnchor(AnchorBottom, "parent", AnchorBottom)
		var_7_8:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
		var_7_8:setMarginBottom(20)

		var_7_8.onClick = arg_7_2[1].callback
	elseif var_7_7 >= 2 then
		local var_7_9 = g_ui.createWidget("Panel", var_7_0)

		var_7_9:addAnchor(AnchorBottom, "parent", AnchorBottom)
		var_7_9:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
		var_7_9:setSize({
			width = 310,
			height = 49
		})

		local var_7_10 = g_ui.createWidget("EntergameButton", var_7_9)

		var_7_10:setId("popupBtn1")
		var_7_10:setText(arg_7_2[1].text)
		var_7_10:setSize({
			width = 147,
			height = 49
		})
		var_7_10:addAnchor(AnchorLeft, "parent", AnchorLeft)
		var_7_10:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		var_7_10:setMarginBottom(20)

		var_7_10.onClick = arg_7_2[1].callback

		local var_7_11 = g_ui.createWidget("EntergameButton", var_7_9)

		var_7_11:setId("popupBtn2")
		var_7_11:setText(arg_7_2[2].text)
		var_7_11:setSize({
			width = 147,
			height = 49
		})
		var_7_11:addAnchor(AnchorRight, "parent", AnchorRight)
		var_7_11:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		var_7_11:setMarginBottom(20)

		var_7_11.onClick = arg_7_2[2].callback
	end

	local var_7_12 = arg_7_3.onEscape or arg_7_2[1] and arg_7_2[1].callback
	local var_7_13 = arg_7_3.onEnter or arg_7_2[1] and arg_7_2[1].callback

	if var_7_12 then
		var_7_0.onEscape = var_7_12
	end

	if var_7_13 then
		var_7_0.onEnter = var_7_13
	end

	bindWidgetKeys(var_7_0)
	var_7_0:raise()
	var_7_0:focus()

	var_0_45 = var_7_0

	return var_7_0
end

local function var_0_50(arg_8_0, arg_8_1)
	if var_0_12 and var_0_12:isVisible() then
		var_0_12:setVisible(false)
	end

	if var_0_14 then
		removeEvent(var_0_14)

		var_0_14 = nil
	end

	if g_game.isOnline() then
		if var_0_13 then
			var_0_13:destroy()

			var_0_13 = nil
		end

		return false
	end

	LoginEvent:reset()

	if not var_0_13 then
		var_0_13 = g_ui.createWidget("PopupWaiting", rootWidget)

		var_0_13:recursiveGetChildById("infoLabel"):setText(CharacterList.message)

		local var_8_0 = var_0_13:recursiveGetChildById("buttonCancel")

		if var_8_0 then
			function var_8_0.onClick()
				CharacterList.cancelWait()
			end
		end

		function var_0_13.onEscape()
			CharacterList.cancelWait()
		end

		function var_0_13.onEnter()
			CharacterList.cancelWait()
		end

		bindWidgetKeys(var_0_13)
		var_0_13:raise()
		var_0_13:focus()
	end

	if var_0_13 then
		local var_8_1 = g_clock.seconds()

		if var_8_1 <= arg_8_1 then
			local var_8_2 = (var_8_1 - arg_8_0) / (arg_8_1 - arg_8_0) * 100
			local var_8_3 = string.format("%.0f", arg_8_1 - var_8_1)
			local var_8_4 = var_0_13:recursiveGetChildById("progressBar")

			var_8_4:setPercent(var_8_2)
			var_0_13:recursiveGetChildById("timeLabel"):setText(tr("Trying to reconnect in %s seconds.", var_8_3))

			var_0_14 = scheduleEvent(function()
				var_0_50(arg_8_0, arg_8_1)
			end, 1000 * var_8_4:getPercentPixels() / 100 * (arg_8_1 - arg_8_0))

			return true
		end
	end
end

local function var_0_51(arg_13_0)
	if not arg_13_0 then
		return nil
	end

	return {
		worldHost = arg_13_0.worldHost,
		worldPort = arg_13_0.worldPort,
		worldName = arg_13_0.gameworldName,
		arenaaccess = arg_13_0.arenaaccess,
		vocation = arg_13_0.vocationName,
		characterName = arg_13_0.characterName
	}
end

local function var_0_52()
	if var_0_14 then
		removeEvent(var_0_14)

		var_0_14 = nil
	end

	local var_14_0 = LoginEvent.charInfo and LoginEvent.charInfo.characterName and LoginEvent.charInfo or nil

	if not var_14_0 and var_0_3 and var_0_4 then
		var_14_0 = var_0_51(var_0_4:getFocusedChild())
	end

	if var_0_13 then
		var_0_13:destroy()

		var_0_13 = nil
	end

	if var_14_0 then
		LoginEvent:setNewEvent(var_14_0)
	else
		LoginEvent:reset()
	end
end

local function var_0_53(arg_15_0, arg_15_1)
	if var_0_14 then
		removeEvent(var_0_14)

		var_0_14 = nil
	end

	if var_0_12 then
		local var_15_0 = g_clock.seconds()

		if var_15_0 <= arg_15_1 then
			local var_15_1 = (var_15_0 - arg_15_0) / (arg_15_1 - arg_15_0) * 100
			local var_15_2 = string.format("%.0f", arg_15_1 - var_15_0)
			local var_15_3 = var_0_12:recursiveGetChildById("progressBar")

			var_15_3:setPercent(var_15_1)
			var_0_12:recursiveGetChildById("timeLabel"):setText(tr("Trying to reconnect in %s seconds.", var_15_2))

			var_0_14 = scheduleEvent(function()
				var_0_53(arg_15_0, arg_15_1)
			end, 1000 * var_15_3:getPercentPixels() / 100 * (arg_15_1 - arg_15_0))

			return true
		end
	end
end

local function var_0_54(arg_17_0, arg_17_1)
	CharacterList.destroyLoadBox()

	if var_0_13 then
		var_0_13:destroy()

		var_0_13 = nil
	end

	if var_0_14 then
		removeEvent(var_0_14)

		var_0_14 = nil
	end

	if var_0_15 then
		removeEvent(var_0_15)

		var_0_15 = nil
	end

	CharacterList.waiting = true
	CharacterList.scheduleTime = arg_17_1
	var_0_13 = g_ui.createWidget("PopupWaiting", rootWidget)

	var_0_13:recursiveGetChildById("infoLabel"):setText(arg_17_0)

	local var_17_0 = var_0_13:recursiveGetChildById("buttonCancel")

	if var_17_0 then
		function var_17_0.onClick()
			CharacterList.cancelWait()
		end
	end

	function var_0_13.onEscape()
		CharacterList.cancelWait()
	end

	function var_0_13.onEnter()
		CharacterList.cancelWait()
	end

	bindWidgetKeys(var_0_13)
	var_0_13:raise()
	var_0_13:focus()

	CharacterList.message = arg_17_0
	var_0_14 = scheduleEvent(function()
		var_0_50(g_clock.seconds(), g_clock.seconds() + arg_17_1)
	end, 0)
	var_0_15 = scheduleEvent(var_0_52, arg_17_1 * 1000)
end

function onGameLoginError(arg_22_0)
	CharacterList.destroyLoadBox()

	if arg_22_0:find("Your client version is too old.\n") then
		local function var_22_0()
			var_0_47()

			local var_23_0 = "%ProgramFiles(x86)%\\Elysera 2.0\\Elysera.exe"
			local var_23_1, var_23_2 = os.execute("start \"\" \"" .. var_23_0 .. "\"")

			if not var_23_1 then
				g_logger.warning("[GameLogin]: " .. tostring(var_23_2))
			end

			g_app.exit()
		end

		local var_22_1 = var_0_48

		local function var_22_2()
			var_0_47()
			g_app.exit()
		end

		var_0_49(tr("Info"), "Your client version is too old.\nRestart Elysera to update your client.", {
			{
				text = tr("Update"),
				callback = var_22_0
			},
			{
				text = tr("Exit"),
				callback = var_22_2
			}
		}, {
			onEscape = var_22_1
		})

		return
	elseif arg_22_0:find("Your account isn't registered yet") then
		local var_22_3 = arg_22_0:match("a href='(.-)'")

		local function var_22_4()
			g_platform.openUrl(string.format("%s&email=%s&session=%s", var_22_3, G.account, G.sessionKey))
		end

		addEvent(var_22_4)
	end

	var_0_47()

	if var_0_16 then
		removeEvent(var_0_16)

		var_0_16 = nil
	end

	var_0_49(tr("Login Error"), arg_22_0, {
		{
			text = tr("Ok"),
			callback = var_0_48
		}
	})
end

function onExitLagStarted()
	CharacterList.exitLagLoaded = true

	if EnterGame.inErroBox() or EnterGame.inLoadingBox() then
		EnterGame.doLogin()
	end
end

function onGameSessionEnd(arg_27_0)
	CharacterList.destroyLoadBox()

	var_0_31 = arg_27_0

	if arg_27_0 == 0 then
		CharacterList.showAgain()

		return
	end

	if arg_27_0 == ConnectionToken.Emac then
		CharacterList.lastTokenError = arg_27_0
		var_0_12 = displayErrorBox(tr("Warning"), "Failed to connect to EMAC Server.\n\nPlease restart your client through the launcher!")

		function var_0_12.onOk()
			var_0_12 = nil
			CharacterList.lastTokenError = ConnectionToken.Logout

			CharacterList.showAgain()
		end

		return
	end

	var_0_49(tr("Login Error"), "You have been disconnected", {
		{
			text = tr("Ok"),
			callback = var_0_48
		}
	})
end

function onGameLoginToken(arg_29_0)
	CharacterList.destroyLoadBox()

	local function var_29_0()
		var_0_47()
		EnterGame.show()
	end

	var_0_49(tr("Two-Factor Authentication"), "A new authentication token is required.\nPlease login again.", {
		{
			text = tr("Ok"),
			callback = var_29_0
		}
	})
end

function onGameConnectionError(arg_31_0, arg_31_1)
	if CharacterList.lastTokenError == ConnectionToken.Emac or var_0_31 == ConnectionToken.Emac then
		return
	end

	CharacterList.destroyLoadBox()

	if arg_31_1 ~= ConnectionToken.ForceClose then
		var_0_47()

		if var_0_12 then
			var_0_12:destroy()

			var_0_12 = nil
		end
	end

	if g_game.isOnline() and arg_31_1 == ConnectionToken.ForceClose or var_0_45 or var_0_12 then
		if g_game.isOnline() then
			scheduleAutoReconnect()
		end

		return
	end

	if arg_31_1 == 10054 then
		var_0_49(tr("CONNECTION LOST"), "The connection to the game server was lost.\n\nError: The remote host closed the connection.\n\nPlease try again later.", {
			{
				text = tr("Ok"),
				callback = var_0_48
			}
		})
		scheduleAutoReconnect()

		return
	end

	if arg_31_1 == 16654 then
		var_0_49(tr("CONNECTION FAILED"), "Cannot connect to the game server.\n\nError: Connection refused.\n\nThe game server is offline. Check www.elysera.online\nfor more information.", {
			{
				text = tr("Ok"),
				callback = var_0_48
			}
		})
		scheduleAutoReconnect()

		return
	end

	if arg_31_1 == 16655 then
		var_0_49(tr("CONNECTION FAILED"), "Couldn't authenticate your account.\n\nPlease try again later.", {
			{
				text = tr("Ok"),
				callback = function()
					var_0_47()
					CharacterList.hide(true)
				end
			}
		})

		return
	end

	if arg_31_1 == ConnectionToken.ForceClose or arg_31_1 == 10061 then
		var_0_12 = g_ui.createWidget("PopupWaiting", rootWidget)

		local function var_31_0()
			if var_0_12 then
				var_0_12:destroy()
			end

			var_0_12 = nil

			CharacterList.showAgain()

			if var_0_16 then
				removeEvent(var_0_16)
			end
		end

		var_0_12.onEscape = var_31_0

		function var_0_12.onEnter()
			var_31_0()

			LoginEvent.loginTries = 0
		end

		bindWidgetKeys(var_0_12)
		var_0_12:raise()
		var_0_12:focus()

		var_0_12:recursiveGetChildById("buttonCancel").onClick = function()
			var_31_0()

			LoginEvent.loginTries = 0
		end

		var_0_12:recursiveGetChildById("infoLabel"):setText("Failed to establish connection to\nthe game server.\nFailed attempts so far: " .. LoginEvent.loginTries)

		var_0_14 = scheduleEvent(function()
			var_0_53(g_clock.seconds(), g_clock.seconds() + 5)
		end, 0)

		scheduleReconnect()

		return
	end

	local var_31_1 = translateNetworkError(arg_31_1, g_game.getProtocolGame() and g_game.getProtocolGame():isConnecting(), arg_31_0)

	var_0_49(tr("Connection Error"), var_31_1, {
		{
			text = tr("Ok"),
			callback = var_0_48
		}
	})

	if g_game.isOnline() then
		scheduleAutoReconnect()
	end
end

function executeReconnect()
	if not var_0_4:getFocusedChild() then
		return
	end

	if g_game.isOnline() then
		return
	end

	if var_0_12 then
		var_0_12:destroy()

		var_0_12 = nil
	end

	var_0_47()
	CharacterList.doLogin()
end

function scheduleReconnect()
	if var_0_17 + 2000 > g_clock.millis() and LoginEvent.loginTries >= 9 then
		return
	end

	if var_0_16 then
		removeEvent(var_0_16)
	end

	var_0_16 = scheduleEvent(executeReconnect, CharacterList.scheduleTime * 1000)
end

function onGameUpdateNeeded(arg_39_0)
	CharacterList.destroyLoadBox()
	var_0_49(tr("Update Needed"), tr("Enter with your account again to update your client."), {
		{
			text = tr("Ok"),
			callback = var_0_48
		}
	})
end

function onGameEnd()
	CharacterList.showAgain()

	-- Elysera: o engine do mehah so' emite onConnectionError quando a queda NAO e' um
	-- EOF limpo (Game::processConnectionError, game.cpp:105) -- server save, kick e
	-- restart do servidor fecham o socket limpo, entao a queda mais comum de todas
	-- chegava aqui sem NENHUM scheduleAutoReconnect e o Auto Reconnect do helper
	-- nunca disparava. O onGameEnd fecha esse buraco; a saida voluntaria
	-- (safeLogout/forceLogout, marcada no rubinot_compat) segue sem reconectar.
	if g_game.isVoluntaryLogout and g_game.isVoluntaryLogout() then
		return
	end

	scheduleAutoReconnect()
end

function onLogout()
	var_0_17 = g_clock.millis()

	local var_41_0 = g_game.getCharacterName()

	if var_41_0 then
		saveAutoReconnect(var_41_0, g_settings.getBoolean("autoReconnect", false))
	end
end

function scheduleAutoReconnect()
	if var_0_16 then
		removeEvent(var_0_16)
	end

	var_0_16 = scheduleEvent(executeAutoReconnect, 2500)
end

function executeAutoReconnect()
	if not var_0_4 then
		return
	end

	local var_43_0 = var_0_4:getFocusedChild()

	if not var_43_0 then
		return
	end

	if getAutoReconnect(var_43_0.characterName) == false or g_game.isOnline() then
		return
	end

	if var_0_12 then
		var_0_12:destroy()

		var_0_12 = nil
	end

	var_0_47()
	CharacterList.doLogin()
end

local var_0_55

function CharacterList.init()
	if USE_NEW_ENERGAME then
		return
	end

	var_0_55 = {
		onLoginError = onGameLoginError,
		onLoginToken = onGameLoginToken,
		onUpdateNeeded = onGameUpdateNeeded,
		onConnectionError = onGameConnectionError,
		onGameStart = CharacterList.destroyLoadBox,
		onLoginWait = var_0_54,
		onGameEnd = onGameEnd,
		onLogout = onLogout,
		onSessionEnd = onGameSessionEnd
	}

	connect(g_game, var_0_55)
	connect(g_exitlag, {
		onExitLagStarted = onExitLagStarted
	})

	if G.characters then
		CharacterList.create(G.characters, G.characterAccount)
	end
end

function CharacterList.terminate()
	if USE_NEW_ENERGAME then
		return
	end

	if var_0_55 then
		disconnect(g_game, var_0_55)
	end

	disconnect(g_exitlag, {
		onExitLagStarted = onExitLagStarted
	})
	stopAllAnimations()
	var_0_32()
	removeEvent(var_0_8)
	removeEvent(var_0_9)
	removeEvent(var_0_10)
	removeEvent(previewEffectDebounce)
	removeEvent(previewCreatureRevealEvent)

	if var_0_28 then
		var_0_28:destroy()

		var_0_28 = nil
	end

	if var_0_29 then
		var_0_29:destroy()

		var_0_29 = nil
	end

	if var_0_30 then
		var_0_30:destroy()

		var_0_30 = nil
	end

	CharacterList.camRecordCheck = nil

	if var_0_3 then
		var_0_4 = nil

		removeEvent(var_0_40)
		removeEvent(var_0_41)

		var_0_5 = nil
		var_0_38 = nil
		var_0_39 = nil
		var_0_6 = nil
		var_0_7 = nil
		var_0_11 = nil
		var_0_36 = nil

		var_0_3:destroy()

		var_0_3 = nil
	end

	LoginEvent:cancelLogin()

	if var_0_13 then
		var_0_13:destroy()

		var_0_13 = nil
	end

	if var_0_14 then
		removeEvent(var_0_14)

		var_0_14 = nil
	end

	if var_0_15 then
		removeEvent(var_0_15)

		var_0_15 = nil
	end

	LoginEvent:reset()

	CharacterList = nil
end

function CharacterList.create(arg_46_0, arg_46_1, arg_46_2)
	CharacterList.lastTokenError = ConnectionToken.Logout
	arg_46_2 = arg_46_2 or "characterlist"

	if var_0_3 then
		var_0_3:destroy()
	end

	if checkFelcaEvent then
		removeEvent(checkFelcaEvent)

		checkFelcaEvent = nil
	end

	var_0_3 = g_ui.displayUI(arg_46_2)
	var_0_4 = var_0_3:recursiveGetChildById("characters")
	var_0_5 = var_0_3:recursiveGetChildById("previewAltar")
	var_0_38 = var_0_3:recursiveGetChildById("prevAltar")
	var_0_39 = var_0_3:recursiveGetChildById("nextAltar")
	var_0_6 = var_0_3:recursiveGetChildById("previewCreature")
	var_0_7 = var_0_3:recursiveGetChildById("previewEffect")
	var_0_11 = var_0_3:recursiveGetChildById("eventsContent")
	var_0_36 = var_0_3:recursiveGetChildById("sortComboBox")

	if var_0_36 then
		for iter_46_0, iter_46_1 in ipairs(var_0_34) do
			var_0_36:addOption(iter_46_1.label)
		end

		var_0_35 = g_settings.get("charListSortMode") or "level_desc"

		for iter_46_2, iter_46_3 in ipairs(var_0_34) do
			if iter_46_3.id == var_0_35 then
				var_0_36:setCurrentOption(iter_46_3.label)

				break
			end
		end

		function var_0_36.onOptionChange(arg_47_0, arg_47_1, arg_47_2)
			for iter_47_0, iter_47_1 in ipairs(var_0_34) do
				if iter_47_1.label == arg_47_1 then
					var_0_35 = iter_47_1.id

					g_settings.set("charListSortMode", iter_47_1.id)
					onReorderCharacterList()

					break
				end
			end
		end
	end

	var_0_3:insertLuaCall("onGeometryChange")

	var_0_3.onGeometryChange = updateLayout

	if var_0_4 then
		g_keyboard.bindKeyPress("Up", function()
			var_0_4:focusPreviousChild(KeyboardFocusReason)
		end, var_0_3)
		g_keyboard.bindKeyPress("Down", function()
			var_0_4:focusNextChild(KeyboardFocusReason)
		end, var_0_3)
		g_keyboard.bindKeyPress("Left", function()
			CharacterList.showPrevAltar()
		end, var_0_3)
		g_keyboard.bindKeyPress("Right", function()
			CharacterList.showNextAltar()
		end, var_0_3)
	end

	function var_0_3.onKeyDown(arg_52_0, arg_52_1, arg_52_2)
		if arg_52_2 == KeyboardNoModifier then
			if arg_52_1 == KeyEnter or arg_52_1 == KeyNumEnter then
				CharacterList.doLogin()

				return true
			elseif arg_52_1 == KeyEscape then
				CharacterList.hide(true)

				return true
			end
		end

		return false
	end

	G.characters = arg_46_0
	G.characterAccount = arg_46_1
	var_0_44 = {}

	for iter_46_4, iter_46_5 in ipairs(arg_46_0) do
		var_0_44[iter_46_5.name] = iter_46_5
	end

	function var_0_4.onChildFocusChange(arg_53_0, arg_53_1, arg_53_2)
		local function var_53_0(arg_54_0, arg_54_1)
			local var_54_0 = arg_54_0 and arg_54_0.characterName and var_0_44[arg_54_0.characterName]

			if var_54_0 and var_0_2(var_54_0.worldId) then
				return "#d4a828"
			end

			return arg_54_1
		end

		if arg_53_2 then
			arg_53_2:setImageSource("/images/ui/entergame/character-button")

			if arg_53_2.name then
				arg_53_2.name:setColor("#b2aca6")
			end

			if arg_53_2.worldName then
				arg_53_2.worldName:setColor(var_53_0(arg_53_2, "#b2aca6"))
			end

			if arg_53_2.level then
				arg_53_2.level:setColor("#808080")
			end

			if arg_53_2.vocation then
				arg_53_2.vocation:setColor("#4e4c48")
			end

			if arg_53_2.pvpType then
				arg_53_2.pvpType:setColor("#d28524")
			end
		end

		if arg_53_1 then
			arg_53_1:setImageSource("/images/ui/entergame/character-button-hover")

			if arg_53_1.worldName then
				arg_53_1.worldName:setColor(var_53_0(arg_53_1, "#d0d0d0"))
			end

			if arg_53_1.level then
				arg_53_1.level:setColor("#f6ede5")
			end

			if arg_53_1.vocation then
				arg_53_1.vocation:setColor("#f6ede5")
			end

			if arg_53_1.pvpType then
				arg_53_1.pvpType:setColor("#f0a040")
			end
		end

		var_0_4:ensureChildVisible(arg_53_1)
		removeEvent(var_0_16)

		var_0_16 = nil

		updatePreview(arg_53_1)
	end

	onReorderCharacterList()
	CharacterList.updateAccountInfo()
	populateEvents()
	CharacterList.selectAltar(CharacterList.getSelectedAltarIndex())
end

function updatePreview(arg_55_0)
	if not arg_55_0 then
		return
	end

	CharacterList.characterName = arg_55_0.characterName

	local var_55_0 = var_0_44[arg_55_0.characterName]

	if not var_55_0 then
		return
	end

	if var_0_5 then
		var_0_5:setVisible(true)
	end

	if var_0_38 then
		var_0_38:setVisible(table.size(CharacterList.screens[CharacterList.characterName]) > 1)
	end

	if var_0_39 then
		var_0_39:setVisible(table.size(CharacterList.screens[CharacterList.characterName]) > 1)
	end

	if var_0_6 then
		var_0_6:setVisible(false)
	end

	triggerPreviewEffect(var_55_0.outfit)
	CharacterList.selectAltar(CharacterList.getSelectedAltarIndex())
end

local function var_0_56(arg_56_0)
	if not var_0_5 then
		return
	end

	if not CharacterList.screens[CharacterList.characterName][arg_56_0] then
		return
	end

	CharacterList.selectedScreenValue[CharacterList.characterName] = CharacterList.screens[CharacterList.characterName][arg_56_0]

	removeEvent(var_0_40)
	removeEvent(var_0_41)
	removeEvent(previewEffectDebounce)
	removeEvent(var_0_9)
	removeEvent(var_0_8)
	removeEvent(var_0_10)
	removeEvent(previewCreatureRevealEvent)

	if var_0_6 then
		var_0_6:setVisible(false)
	end

	if var_0_7 then
		var_0_7:setVisible(false)
		var_0_7:clearEffect()
	end

	g_effects.doShake(var_0_5, 3, 300)

	if var_0_9 then
		removeEvent(var_0_9)

		var_0_9 = nil
	end

	var_0_9 = scheduleEvent(function()
		local var_57_0 = CharacterList.getSelectedAltar()

		var_0_5:setImageSource("/images/ui/entergame/altar_" .. var_57_0)
		g_effects.fadeIn(var_0_5, 200)
	end, 301)

	if var_0_7 then
		if var_0_8 then
			removeEvent(var_0_8)

			var_0_8 = nil
		end

		if var_0_10 then
			removeEvent(var_0_10)

			var_0_10 = nil
		end

		var_0_8 = scheduleEvent(function()
			if var_0_7 then
				var_0_7:setEffectId(244)
				var_0_7:setEffectVisible(true)
				var_0_7:setVisible(true)
			end

			var_0_8 = nil
		end, 301)
		var_0_10 = scheduleEvent(function()
			if var_0_7 then
				var_0_7:setVisible(false)
				var_0_7:clearEffect()
			end

			var_0_10 = nil
		end, 800)
	end

	previewCreatureRevealEvent = scheduleEvent(function()
		previewCreatureRevealEvent = nil

		if var_0_6 then
			var_0_6:setVisible(true)
		end
	end, 299)
end

function CharacterList.showNextAltar()
	if not var_0_5 then
		return
	end

	local var_61_0 = CharacterList.getSelectedAltarIndex() + 1
	local var_61_1 = 0

	repeat
		if var_61_0 > #CharacterList.screens[CharacterList.characterName] then
			var_61_0 = 1
		end

		var_0_56(var_61_0)

		var_61_1 = var_61_1 + 1

		if not CharacterList.screens[CharacterList.characterName] then
			var_61_0 = var_61_0 + 1
		end
	until CharacterList.screens[CharacterList.characterName][var_61_0] ~= nil or var_61_1 > 20
end

function CharacterList.showPrevAltar()
	if not var_0_5 then
		return
	end

	local var_62_0 = CharacterList.getSelectedAltarIndex() - 1
	local var_62_1 = 0

	repeat
		if var_62_0 < 1 then
			var_62_0 = #CharacterList.screens[CharacterList.characterName]
		end

		var_0_56(var_62_0)

		var_62_1 = var_62_1 + 1

		if not CharacterList.screens[CharacterList.characterName] then
			var_62_0 = var_62_0 - 1
		end
	until CharacterList.screens[CharacterList.characterName][var_62_0] ~= nil or var_62_1 > 20
end

function CharacterList.selectAltar(arg_63_0)
	if not var_0_5 then
		return
	end

	var_0_56(arg_63_0)
end

local var_0_57
local var_0_58

function triggerPreviewEffect(arg_64_0)
	if not var_0_7 then
		return
	end

	removeEvent(var_0_57)
	removeEvent(var_0_9)
	removeEvent(var_0_8)
	removeEvent(var_0_10)
	removeEvent(var_0_58)
	var_0_7:setVisible(false)
	var_0_7:clearEffect()

	var_0_57 = scheduleEvent(function()
		var_0_57 = nil

		if not var_0_7 then
			return
		end

		var_0_7:setEffectId(244)
		var_0_7:setEffectVisible(true)
		var_0_7:setVisible(true)

		var_0_58 = scheduleEvent(function()
			var_0_58 = nil

			if var_0_6 and arg_64_0 then
				var_0_6:setOutfit(arg_64_0)
				var_0_6:setVisible(true)
			end
		end, 200)
		var_0_8 = scheduleEvent(function()
			if var_0_7 then
				var_0_7:setVisible(false)
				var_0_7:clearEffect()
			end

			var_0_8 = nil
		end, 800)
	end, 150)
end

function populateEvents()
	if not var_0_11 then
		return
	end

	var_0_11:destroyChildren()

	local var_68_0 = EventSchedule and EventSchedule.events

	if not var_68_0 or table.empty(var_68_0) then
		local var_68_1 = g_ui.createWidget("Label", var_0_11)

		var_68_1:setText(tr("No events"))
		var_68_1:setFont("rajdhani-semibold-18")
		var_68_1:setColor("#909090")
		var_68_1:setTextAlign(AlignLeft)
		var_68_1:setTextAutoResize(true)
		var_68_1:setMarginLeft(10)
		var_68_1:setMarginTop(6)

		return
	end

	local var_68_2 = os.time()
	local var_68_3 = getEventByDay(var_68_2)
	local var_68_4 = {}
	local var_68_5 = {}

	for iter_68_0 = 1, 7 do
		local var_68_6 = var_68_2 + iter_68_0 * 24 * 60 * 60
		local var_68_7 = getEventByDay(var_68_6)

		for iter_68_1, iter_68_2 in ipairs(var_68_7) do
			if not var_68_4[iter_68_2.name] then
				local var_68_8 = false

				for iter_68_3, iter_68_4 in ipairs(var_68_3) do
					if iter_68_4.name == iter_68_2.name then
						var_68_8 = true

						break
					end
				end

				if not var_68_8 then
					var_68_4[iter_68_2.name] = true

					table.insert(var_68_5, iter_68_2)
				end
			end
		end
	end

	if #var_68_3 == 0 and #var_68_5 == 0 then
		local var_68_9 = g_ui.createWidget("Label", var_0_11)

		var_68_9:setText(tr("No active events"))
		var_68_9:setFont("rajdhani-semibold-18")
		var_68_9:setColor("#909090")
		var_68_9:setTextAlign(AlignLeft)
		var_68_9:setTextAutoResize(true)
		var_68_9:setMarginLeft(10)
		var_68_9:setMarginTop(6)

		return
	end

	if #var_68_3 > 0 then
		local var_68_10 = g_ui.createWidget("Label", var_0_11)

		var_68_10:setText(tr("Active Events"))
		var_68_10:setFont("rajdhani-semibold-18")
		var_68_10:setColor("#d4a828")
		var_68_10:setTextAutoResize(true)
		var_68_10:setTextAlign(AlignLeft)
		var_68_10:setMarginLeft(8)
		var_68_10:setMarginTop(6)

		for iter_68_5, iter_68_6 in ipairs(var_68_3) do
			local var_68_11 = g_ui.createWidget("EventHoverLabel", var_0_11)

			var_68_11:setText("  " .. iter_68_6.name)

			local var_68_12 = var_68_11:getChildById("dot")

			if var_68_12 then
				var_68_12:setBackgroundColor(iter_68_6.colorlight)
			end
		end
	end

	if #var_68_5 > 0 then
		local var_68_13 = g_ui.createWidget("Label", var_0_11)

		var_68_13:setText(tr("Upcoming Events"))
		var_68_13:setFont("rajdhani-semibold-18")
		var_68_13:setColor("#909090")
		var_68_13:setTextAutoResize(true)
		var_68_13:setTextAlign(AlignLeft)
		var_68_13:setMarginLeft(8)
		var_68_13:setMarginTop(#var_68_3 > 0 and 6 or 6)

		for iter_68_7, iter_68_8 in ipairs(var_68_5) do
			local var_68_14 = g_ui.createWidget("EventHoverLabel", var_0_11)

			var_68_14:setText("  " .. iter_68_8.name)

			local var_68_15 = var_68_14:getChildById("dot")

			if var_68_15 then
				var_68_15:setBackgroundColor(iter_68_8.colordark)
			end
		end
	end
end

function swapBottomBarToCharList()
	local var_69_0 = getBackground and getBackground()

	if not var_69_0 then
		return
	end

	local var_69_1 = var_69_0:getChildById("bottomBar")

	if not var_69_1 then
		return
	end

	local var_69_2 = var_69_1:getChildById("onlinePlayersPanel")

	if var_69_2 then
		var_69_2:setVisible(false)
	end

	if not var_0_28 then
		var_0_28 = g_ui.createWidget("EntergameButton", var_69_1)

		var_0_28:setId("charListEnterBtn")
		var_0_28:setText(tr("ENTER"))
		var_0_28:setSize({
			width = 147,
			height = 49
		})
		var_0_28:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		var_0_28:addAnchor(AnchorRight, "parent", AnchorHorizontalCenter)
		var_0_28:setMarginTop(-15)
		var_0_28:setMarginRight(8)
		var_0_28:setFocusable(false)

		function var_0_28.onClick()
			modules.client_login.CharacterList.doLogin()
		end
	end

	var_0_28:setVisible(true)
	applyMobileBottomButtons()

	if not var_0_29 then
		var_0_29 = g_ui.createWidget("EntergameButton", var_69_1)

		var_0_29:setId("charListExitBtn")
		var_0_29:setText(tr("EXIT"))
		var_0_29:setSize({
			width = 147,
			height = 49
		})
		var_0_29:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		var_0_29:addAnchor(AnchorLeft, "parent", AnchorHorizontalCenter)
		var_0_29:setMarginTop(-15)
		var_0_29:setMarginLeft(8)
		var_0_29:setFocusable(false)

		function var_0_29.onClick()
			modules.client_login.CharacterList.hide(true)

			if var_0_16 then
				removeEvent(var_0_16)

				var_0_16 = nil
			end
		end
	end

	var_0_29:setVisible(true)

	if not var_0_30 then
		var_0_30 = g_ui.createWidget("CheckBox", var_69_1)

		var_0_30:setId("charListCamRecordCheck")
		var_0_30:setText(tr("Salvar replay (5 min)"))
		var_0_30:addAnchor(AnchorHorizontalCenter, "parent", AnchorHorizontalCenter)
		var_0_30:addAnchor(AnchorBottom, "parent", AnchorBottom)
		var_0_30:setMarginBottom(4)
		var_0_30:setColor("#d0d0d0")

		function var_0_30.onCheckChange(arg_72_0)
			g_settings.set("camRecordCheck", arg_72_0:isChecked())
		end
	end

	local var_69_3 = g_settings.getBoolean("camRecordCheck", true)

	var_0_30:setChecked(false)
	var_0_30:setVisible(false)

	CharacterList.camRecordCheck = var_0_30
end

function restoreBottomBarFromCharList()
	local var_73_0 = getBackground and getBackground()

	if not var_73_0 then
		return
	end

	local var_73_1 = var_73_0:getChildById("bottomBar")

	if not var_73_1 then
		return
	end

	if var_0_28 then
		var_0_28:setVisible(false)
	end

	if var_0_29 then
		var_0_29:setVisible(false)
	end

	if var_0_30 then
		var_0_30:setVisible(false)
	end

	local var_73_2 = var_73_1:getChildById("onlinePlayersPanel")

	if var_73_2 then
		var_73_2:setVisible(true)
	end
end

local function var_0_59()
	if not var_0_3 then
		return
	end

	if not var_0_27 then
		var_0_27 = g_ui.createWidget("Panel", var_0_3)

		var_0_27:setId("charListOverlay")
		var_0_27:setBackgroundColor("#000000")
		var_0_27:fill("parent")
		var_0_27:setPhantom(false)
		var_0_27:lower()
	end

	var_0_27:setOpacity(0)
	var_0_27:show()
end

local function var_0_60()
	if var_0_27 then
		var_0_27:hide()
	end
end

function var_0_32()
	if var_0_27 then
		var_0_27:destroy()

		var_0_27 = nil
	end
end

local function var_0_61(arg_77_0)
	local var_77_0 = arg_77_0 - 1

	return var_77_0 * var_77_0 * var_77_0 + 1
end

local function var_0_62(arg_78_0)
	local var_78_0 = arg_78_0 - 1

	return 1 - var_78_0 * var_78_0 * var_78_0 * var_78_0
end

local function var_0_63(arg_79_0)
	return arg_79_0 * arg_79_0 * arg_79_0
end

local function var_0_64(arg_80_0, arg_80_1)
	local var_80_0 = arg_80_0.widget
	local var_80_1 = arg_80_0.duration
	local var_80_2 = arg_80_0.easing
	local var_80_3 = arg_80_0.marginSetter
	local var_80_4 = arg_80_0.marginStart
	local var_80_5 = arg_80_0.marginEnd
	local var_80_6 = arg_80_0.opacityStart
	local var_80_7 = arg_80_0.opacityEnd
	local var_80_8 = arg_80_0.onDone
	local var_80_9 = 16
	local var_80_10 = 0

	if var_80_3 and var_80_4 then
		var_80_0[var_80_3](var_80_0, var_80_4)
	end

	if var_80_6 ~= nil then
		var_80_0:setOpacity(var_80_6)
	end

	local function var_80_11()
		var_80_10 = var_80_10 + var_80_9

		local var_81_0 = math.min(var_80_10 / var_80_1, 1)
		local var_81_1 = var_80_2(var_81_0)

		if var_80_3 and var_80_4 and var_80_5 then
			local var_81_2 = var_80_4 + (var_80_5 - var_80_4) * var_81_1

			var_80_0[var_80_3](var_80_0, math.floor(var_81_2))
		end

		if var_80_6 ~= nil and var_80_7 ~= nil then
			var_80_0:setOpacity(var_80_6 + (var_80_7 - var_80_6) * var_81_1)
		end

		if var_81_0 >= 1 then
			if var_80_3 and var_80_5 then
				var_80_0[var_80_3](var_80_0, var_80_5)
			end

			if var_80_7 ~= nil then
				var_80_0:setOpacity(var_80_7)
			end

			arg_80_1(nil)

			if var_80_8 then
				var_80_8()
			end

			return
		end

		arg_80_1(scheduleEvent(var_80_11, var_80_9))
	end

	return var_80_11
end

function stopAllAnimations()
	removeEvent(var_0_18)
	removeEvent(var_0_20)
	removeEvent(var_0_21)
	removeEvent(var_0_22)
	removeEvent(var_0_23)
	removeEvent(var_0_19)
	removeEvent(var_0_24)
	removeEvent(var_0_25)

	var_0_18 = nil
	var_0_20 = nil
	var_0_21 = nil
	var_0_22 = nil
	var_0_23 = nil
	var_0_19 = nil
	var_0_24 = nil
	var_0_25 = nil
	var_0_26 = false
end

local function var_0_65()
	local var_83_0
	local var_83_1 = rootWidget and rootWidget:getChildById("background")

	if var_83_1 then
		var_83_0 = var_83_1:getChildById("countdownLogin")
	end

	local var_83_2

	if var_0_3 then
		var_83_2 = var_0_3:getChildById("countdownChar")
	end

	return var_83_0, var_83_2
end

local function var_0_66()
	if not var_0_3 then
		return nil
	end

	local var_84_0 = var_0_3:getChildById("leftPanel")
	local var_84_1 = var_0_3:getChildById("centerPanel")
	local var_84_2 = var_0_3:getChildById("eventsPanel")

	if not var_84_0 or not var_84_1 then
		return nil
	end

	return var_84_0, var_84_1, var_84_2
end

function animateShow()
	local var_85_0, var_85_1, var_85_2 = var_0_66()

	if not var_85_0 then
		return
	end

	stopAllAnimations()

	local var_85_3 = var_0_43.leftMargin

	var_0_64({
		marginStart = -180,
		marginSetter = "setMarginLeft",
		duration = 400,
		opacityEnd = 1,
		opacityStart = 0,
		widget = var_85_0,
		easing = var_0_61,
		marginEnd = var_85_3
	}, function(arg_86_0)
		var_0_18 = arg_86_0
	end)()
	var_85_1:setOpacity(0)

	var_0_21 = scheduleEvent(function()
		var_0_64({
			duration = 500,
			opacityEnd = 1,
			opacityStart = 0,
			widget = var_85_1,
			easing = var_0_62
		}, function(arg_88_0)
			var_0_21 = arg_88_0
		end)()
	end, 200)

	local var_85_4 = var_0_43.rightMargin

	if var_85_2 then
		var_85_2:setOpacity(0)
		var_85_2:setMarginRight(-40)

		var_0_19 = scheduleEvent(function()
			var_0_64({
				marginStart = -40,
				marginSetter = "setMarginRight",
				duration = 400,
				opacityEnd = 1,
				opacityStart = 0,
				widget = var_85_2,
				easing = var_0_61,
				marginEnd = var_85_4
			}, function(arg_90_0)
				var_0_19 = arg_90_0
			end)()
		end, 100)
	end

	if var_0_27 and var_0_27:isVisible() then
		var_0_64({
			duration = 400,
			opacityEnd = 0.9,
			opacityStart = 0,
			widget = var_0_27,
			easing = var_0_61
		}, function(arg_91_0)
			var_0_23 = arg_91_0
		end)()
	end

	if modules.client_login.isCountdownActive and modules.client_login.isCountdownActive() then
		local var_85_5, var_85_6 = var_0_65()

		if var_85_5 and var_85_5:isVisible() then
			var_0_64({
				duration = 250,
				opacityEnd = 0,
				widget = var_85_5,
				easing = var_0_63,
				opacityStart = var_85_5:getOpacity(),
				onDone = function()
					var_85_5:setVisible(false)
					var_85_5:setOpacity(1)
				end
			}, function(arg_93_0)
				var_0_24 = arg_93_0
			end)()
		end

		if var_85_6 then
			var_85_6:setVisible(true)

			var_0_25 = scheduleEvent(function()
				var_0_64({
					marginStart = -40,
					marginSetter = "setMarginRight",
					duration = 400,
					opacityEnd = 1,
					opacityStart = 0,
					widget = var_85_6,
					easing = var_0_61,
					marginEnd = var_0_43.rightMargin
				}, function(arg_95_0)
					var_0_25 = arg_95_0
				end)()
			end, 150)
		end
	end
end

function CharacterList.onCountdownExpired()
	if not var_0_3 then
		return
	end

	if G.characters and onReorderCharacterList then
		onReorderCharacterList()
	end

	local var_96_0 = var_0_3:getChildById("eventsPanel")

	if var_96_0 and var_96_0:isVisible() then
		local var_96_1 = var_96_0:getMarginTop()

		if var_96_1 ~= 93 then
			var_0_64({
				marginSetter = "setMarginTop",
				duration = 450,
				marginEnd = 93,
				widget = var_96_0,
				easing = var_0_61,
				marginStart = var_96_1
			}, function(arg_97_0)
				var_0_19 = arg_97_0
			end)()
		end
	end
end

function animateHide(arg_98_0)
	local var_98_0, var_98_1, var_98_2 = var_0_66()

	if not var_98_0 then
		if arg_98_0 then
			arg_98_0()
		end

		return
	end

	stopAllAnimations()

	var_0_26 = true

	local var_98_3 = var_0_27 and var_0_27:isVisible()
	local var_98_4 = var_98_2 and var_98_2:isVisible()
	local var_98_5 = 2 + (var_98_3 and 1 or 0) + (var_98_4 and 1 or 0)

	local function var_98_6()
		var_98_5 = var_98_5 - 1

		if var_98_5 == 0 then
			var_0_26 = false

			var_0_60()

			if arg_98_0 then
				arg_98_0()
			end
		end
	end

	if var_98_3 then
		var_0_64({
			duration = 250,
			opacityEnd = 0,
			opacityStart = 0.9,
			widget = var_0_27,
			easing = var_0_63,
			onDone = var_98_6
		}, function(arg_100_0)
			var_0_23 = arg_100_0
		end)()
	end

	var_0_64({
		opacityEnd = 0,
		opacityStart = 1,
		marginEnd = -80,
		marginSetter = "setMarginLeft",
		duration = 250,
		widget = var_98_0,
		easing = var_0_63,
		marginStart = var_98_0:getMarginLeft(),
		onDone = var_98_6
	}, function(arg_101_0)
		var_0_18 = arg_101_0
	end)()

	if var_98_4 then
		var_0_64({
			opacityEnd = 0,
			opacityStart = 1,
			marginEnd = -40,
			marginSetter = "setMarginRight",
			duration = 250,
			widget = var_98_2,
			easing = var_0_63,
			marginStart = var_98_2:getMarginRight(),
			onDone = var_98_6
		}, function(arg_102_0)
			var_0_19 = arg_102_0
		end)()
	end

	var_0_64({
		duration = 200,
		opacityEnd = 0,
		opacityStart = 1,
		widget = var_98_1,
		easing = var_0_63,
		onDone = var_98_6
	}, function(arg_103_0)
		var_0_21 = arg_103_0
	end)()

	if modules.client_login.isCountdownActive and modules.client_login.isCountdownActive() then
		local var_98_7, var_98_8 = var_0_65()

		if var_98_8 and var_98_8:isVisible() then
			var_0_64({
				opacityEnd = 0,
				marginEnd = -40,
				marginSetter = "setMarginRight",
				duration = 250,
				widget = var_98_8,
				easing = var_0_63,
				marginStart = var_98_8:getMarginRight(),
				opacityStart = var_98_8:getOpacity(),
				onDone = function()
					var_98_8:setVisible(false)
					var_98_8:setOpacity(1)
					var_98_8:setMarginRight(0)
				end
			}, function(arg_105_0)
				var_0_25 = arg_105_0
			end)()
		end

		if var_98_7 then
			var_98_7:setVisible(true)
			var_98_7:setOpacity(0)

			var_0_24 = scheduleEvent(function()
				var_0_64({
					duration = 400,
					opacityEnd = 1,
					opacityStart = 0,
					widget = var_98_7,
					easing = var_0_61
				}, function(arg_107_0)
					var_0_24 = arg_107_0
				end)()
			end, 100)
		end
	end
end

function CharacterList.updateAccountInfo()
	if not var_0_3 then
		return
	end

	local var_108_0 = ""
	local var_108_1 = G.characterAccount

	if var_108_1.status == AccountStatus.Frozen then
		var_108_0 = tr(" (Frozen)")
	elseif var_108_1.status == AccountStatus.Suspended then
		var_108_0 = tr(" (Suspended)")
	end

	local var_108_2 = var_0_3:recursiveGetChildById("accountStatusLabel")
	local var_108_3 = var_0_3:recursiveGetChildById("accountStatusIcon")

	if not var_108_2 then
		return
	end

	var_108_2:setImageShader("")

	if var_108_1.subStatus == SubscriptionStatus.Free and var_108_1.premDays < 1 then
		var_108_2:setText(tr("FREE ACCOUNT") .. var_108_0)
		var_108_2:setColor("#f04040")

		if var_108_3 then
			var_108_3:setImageSource("/images/game/entergame/nopremium")
		end
	elseif var_108_1.premDays == 0 or var_108_1.premDays == 65535 then
		var_108_2:setText(tr("VIP ACCOUNT") .. var_108_0)
		var_108_2:setColor("#40d040")

		if var_108_3 then
			var_108_3:setImageSource("/images/game/entergame/premium")
		end
	else
		var_108_2:setText(tr("VIP (%s DAYS)", var_108_1.premDays) .. var_108_0)
		var_108_2:setColor("#40d040")

		if var_108_3 then
			var_108_3:setImageSource("/images/game/entergame/premium")
		end
	end

	var_108_2:setOn(var_108_1.premDays > 0 and var_108_1.premDays <= 7)
end

function CharacterList.destroy()
	CharacterList.hide(true)
	stopAllAnimations()
	var_0_32()
	removeEvent(var_0_8)
	removeEvent(var_0_9)
	removeEvent(var_0_57)
	removeEvent(var_0_58)

	if var_0_3 then
		var_0_4 = nil

		removeEvent(var_0_40)
		removeEvent(var_0_41)

		var_0_5 = nil
		var_0_38 = nil
		var_0_39 = nil
		var_0_6 = nil
		var_0_7 = nil
		var_0_11 = nil
		var_0_36 = nil

		var_0_3:destroy()

		var_0_3 = nil
	end
end

function onHTTPReloadResult(arg_110_0, arg_110_1)
	if arg_110_1 or not arg_110_0.worlds or not EnterGame then
		return
	end

	Worlds:loadWorlds(arg_110_0)

	for iter_110_0, iter_110_1 in pairs(arg_110_0.worlds) do
		EnterGame.updateOrInsertWorlds(iter_110_1)
	end

	if arg_110_0.viptime and arg_110_0.viptime > os.time() then
		G.characterAccount.premDays = math.max(0, math.ceil((arg_110_0.viptime - os.time()) / 86400))
		G.characterAccount.subStatus = SubscriptionStatus.Premium
	end

	local var_110_0 = arg_110_0.screens or {}
	local var_110_1 = {}

	for iter_110_2, iter_110_3 in pairs(var_110_0) do
		var_110_1[iter_110_3.name] = var_110_1[iter_110_3.name] or {}
		var_110_1[iter_110_3.name][#var_110_1[iter_110_3.name] + 1] = {
			id = iter_110_3.id
		}
	end

	for iter_110_4, iter_110_5 in pairs(var_110_1) do
		CharacterList.onAccountScreens(iter_110_4, iter_110_5)
	end

	onReorderCharacterList()
	CharacterList.updateAccountInfo()
end

function CharacterList.show(arg_111_0)
	if m_interface.getCleanBackground():isVisible() then
		return
	end

	if not G.characters then
		return
	end

	if LoginEvent:getLoadBox() or var_0_12 or not var_0_3 then
		return
	end

	if arg_111_0 and g_game.isOnline() then
		local var_111_0 = Servers and getServerInfoByName(G.server) or nil

		if var_111_0 then
			local var_111_1 = var_111_0.loginLink
			local var_111_2 = {
				type = "reload",
				stayloggedin = true,
				account = G.account,
				accountname = G.account,
				email = G.account,
				password = G.password,
				gtoken = G.gtoken,
				token = G.authenticatorToken,
				version = APP_VERSION,
				uuid = G.UUID,
				mac = table.concat(g_platform.getMacAddresses(), "::"),
				cpu = g_platform.getCPUName(),
				username = g_platform.getUserName()
			}

			HTTP.postJSON(var_111_1, var_111_2, onHTTPReloadResult)
		end

		var_0_59()
	else
		var_0_32()
	end

	var_0_3:show()
	var_0_3:raise()
	var_0_3:focus()

	if EnterGame then
		EnterGame.hide(false)
	end

	hideLoadAfterPanel()
	toggleLogo(false)
	swapBottomBarToCharList()
	updateLayout()
	animateShow()
	scheduleEvent(function()
		if var_0_3 and var_0_3:isVisible() then
			var_0_3:raise()
			var_0_3:focus()

			if var_0_45 then
				var_0_45:raise()
				var_0_45:focus()
			end

			if var_0_12 then
				var_0_12:raise()
				var_0_12:focus()
			end

			if var_0_13 then
				var_0_13:raise()
				var_0_13:focus()
			end
		end
	end, 50)
end

function CharacterList.hide(arg_113_0)
	arg_113_0 = arg_113_0 or false

	local var_113_0 = {}

	for iter_113_0, iter_113_1 in pairs(CharacterList.screens) do
		for iter_113_2, iter_113_3 in pairs(iter_113_1) do
			if iter_113_3 > 0 then
				var_113_0[iter_113_0] = var_113_0[iter_113_0] or {}
				var_113_0[iter_113_0][iter_113_3] = CharacterList.selectedScreenValue[iter_113_0] == iter_113_3
			end
		end
	end

	g_settings.setNode("screens", var_113_0)

	if var_0_26 then
		return
	end

	if arg_113_0 and EnterGame and not g_game.isOnline() and var_0_3 and var_0_3:isVisible() then
		animateHide(function()
			if var_0_3 then
				var_0_3:hide()
			end

			showLoadAfterPanel()
			restoreBottomBarFromCharList()
			toggleLogo(true)
			EnterGame.show()
			g_game.invokeOnLogout()
		end)

		return
	end

	if g_game.isOnline() and var_0_3 and var_0_3:isVisible() then
		animateHide(function()
			if var_0_3 then
				var_0_3:hide()
			end

			restoreBottomBarFromCharList()
			var_0_60()
		end)

		return
	end

	stopAllAnimations()
	var_0_60()
	restoreBottomBarFromCharList()

	if var_0_3 then
		var_0_3:hide()
	end

	if arg_113_0 and not g_game.isOnline() then
		showLoadAfterPanel()
		toggleLogo(true)
	end
end

function CharacterList.showAgain()
	if CharacterList.lastTokenError ~= ConnectionToken.Logout then
		return
	end

	var_0_32()

	if not G.characters then
		CharacterList.hide(true)
		EnterGame.show()

		return
	end

	CharacterList.lastTokenError = ConnectionToken.Logout
	LoginEvent.loginTries = 0

	if var_0_4 and var_0_4:hasChildren() then
		CharacterList.show()
	end
end

function CharacterList.isVisible()
	return var_0_3 and var_0_3:isVisible() or false
end

function CharacterList.doLogin()
	if not CharacterList.exitLagLoaded then
		CharacterList.hide()
		var_0_49(tr("Waiting"), tr("Connecting to ExitLag servers. Please wait..."), {
			{
				text = tr("Ok"),
				callback = function()
					var_0_47()
					CharacterList.show()
				end
			}
		})

		return
	end

	local var_118_0 = var_0_51(var_0_4:getFocusedChild())

	if var_118_0 then
		CharacterList.hide()
		LoginEvent:setNewEvent(var_118_0)
	else
		var_0_49(tr("Error"), tr("You must select a character to login!"), {
			{
				text = tr("Ok"),
				callback = function()
					var_0_47()
				end
			}
		})
	end
end

function CharacterList.doLoginNeutral(arg_121_0, arg_121_1)
	local var_121_0 = {
		worldHost = arg_121_1.worldIp,
		worldPort = arg_121_1.worldPort,
		worldName = arg_121_1.worldName,
		arenaaccess = arg_121_1.worldId == 255,
		vocation = arg_121_0,
		characterName = arg_121_1.characterName
	}

	CharacterList.hide()
	LoginEvent:setNewEvent(var_121_0)
end

function CharacterList.doLoginExtended(arg_122_0)
	if not arg_122_0 then
		var_0_49(tr("Error"), tr("You must select a character to login!"), {
			{
				text = tr("Ok"),
				callback = function()
					var_0_47()
				end
			}
		})

		return
	end

	CharacterList.hide()
	LoginEvent:setNewEvent(arg_122_0)
end

function CharacterList.destroyLoadBox()
	LoginEvent:destroyLoadBox()

	if g_game.isOnline() then
		if var_0_13 then
			var_0_13:destroy()

			var_0_13 = nil
		end

		if var_0_12 then
			var_0_12:destroy()

			var_0_12 = nil
		end

		var_0_47()

		LoginEvent.loginTries = 0
		CharacterList.waiting = false
		CharacterList.scheduleTime = 5
		var_0_31 = 0
	end
end

function CharacterList.cancelWait()
	if var_0_13 then
		var_0_13:destroy()

		var_0_13 = nil
	end

	if var_0_14 then
		removeEvent(var_0_14)

		var_0_14 = nil
	end

	LoginEvent:reset()

	if var_0_16 then
		removeEvent(var_0_16)

		var_0_16 = nil
	end

	if var_0_15 then
		removeEvent(var_0_15)

		var_0_15 = nil
	end

	if var_0_12 then
		var_0_12:destroy()

		var_0_12 = nil
	end

	var_0_47()

	CharacterList.scheduleTime = 5
	CharacterList.waiting = false

	CharacterList.destroyLoadBox()
	CharacterList.showAgain()
	var_0_3:recursiveFocus(ActiveFocusReason)
end

function isCharacterPinned(arg_126_0)
	return table.contains(Options.pinnedCharacters, arg_126_0)
end

local function var_0_67(arg_127_0)
	table.sort(arg_127_0, function(arg_128_0, arg_128_1)
		local var_128_0 = isCharacterPinned(arg_128_0.name)
		local var_128_1 = isCharacterPinned(arg_128_1.name)

		if var_128_0 and not var_128_1 then
			return true
		end

		if var_128_1 and not var_128_0 then
			return false
		end

		if var_0_35 == "level_desc" then
			return (arg_128_0.level or 0) > (arg_128_1.level or 0)
		elseif var_0_35 == "level_asc" then
			return (arg_128_0.level or 0) < (arg_128_1.level or 0)
		elseif var_0_35 == "name_asc" then
			return (arg_128_0.name or ""):lower() < (arg_128_1.name or ""):lower()
		elseif var_0_35 == "name_desc" then
			return (arg_128_0.name or ""):lower() > (arg_128_1.name or ""):lower()
		elseif var_0_35 == "voc_asc" then
			return (arg_128_0.vocation or ""):lower() < (arg_128_1.vocation or ""):lower()
		elseif var_0_35 == "voc_desc" then
			return (arg_128_0.vocation or ""):lower() > (arg_128_1.vocation or ""):lower()
		end

		return (arg_128_0.level or 0) > (arg_128_1.level or 0)
	end)
end

local function var_0_68(arg_129_0)
	local var_129_0 = arg_129_0:getChildById("pinButton")

	if var_129_0 then
		if isCharacterPinned(arg_129_0.characterName) then
			var_129_0:setImageSource("/images/ui/entergame/pin")
		else
			var_129_0:setImageSource("/images/ui/entergame/pin-off")
		end
	end
end

local function var_0_69(arg_130_0)
	local var_130_0 = arg_130_0.characterName

	if not var_130_0 then
		return
	end

	local var_130_1 = isCharacterPinned(var_130_0)

	Options.managePinnedCharacters(var_130_0, not var_130_1)
	onReorderCharacterList()
end

function onReorderCharacterList()
	if not G.characters then
		return
	end

	local var_131_0 = table.copy(G.characters)
	local var_131_1

	var_0_4:destroyChildren()
	var_0_67(var_131_0)

	local var_131_2 = g_settings.get("last-used-character")
	local var_131_3 = g_settings.get("last-used-world")

	for iter_131_0, iter_131_1 in ipairs(var_131_0) do
		local var_131_4 = g_ui.createWidget("CharacterWidget", var_0_4)

		if var_131_4.name then
			var_131_4.name:setText(iter_131_1.name)
			var_131_4:setId("ui_" .. iter_131_1.name)
		end

		if var_131_4.worldName then
			var_131_4.worldName:setText(string.upper(iter_131_1.worldName or ""))
			var_131_4.worldName:setImageShader("")

			if var_0_2(iter_131_1.worldId) then
				var_131_4.worldName:setColor("#d4a828")
			else
				var_131_4.worldName:setColor("#b2aca6")
			end
		end

		if var_131_4.level then
			var_131_4.level:setText("Level " .. (iter_131_1.level or "?"))
		end

		if var_131_4.vocation then
			var_131_4.vocation:setText(iter_131_1.vocation or "")
		end

		if var_131_4.pvpType then
			local var_131_5 = iter_131_1.pvpType and var_0_33[iter_131_1.pvpType] or ""

			if var_0_2(iter_131_1.worldId) then
				var_131_4.pvpType:setText(var_131_5 ~= "" and "Coming soon (" .. var_131_5 .. ")" or "Coming soon")
			else
				var_131_4.pvpType:setText(var_131_5)
			end
		end

		var_131_4.characterName = iter_131_1.name
		var_131_4.gameworldName = iter_131_1.worldName
		var_131_4.worldHost = iter_131_1.worldIp
		var_131_4.worldPort = iter_131_1.worldPort
		var_131_4.arenaaccess = iter_131_1.arenaaccess
		var_131_4.vocationName = iter_131_1.vocation

		local var_131_6 = var_131_4:getChildById("pinButton")

		if var_131_6 then
			function var_131_6.onClick()
				var_0_69(var_131_4)

				return true
			end
		end

		var_0_68(var_131_4)
		connect(var_131_4, {
			onDoubleClick = function()
				CharacterList.doLogin()

				return true
			end
		})

		if iter_131_0 == 1 or var_131_2 == iter_131_1.name and var_131_3 == iter_131_1.worldName then
			var_131_1 = var_131_4
		end
	end

	if var_131_1 then
		var_0_4:focusChild(var_131_1, KeyboardFocusReason, true)
		addEvent(function()
			var_0_4:ensureChildVisible(var_131_1)
			updatePreview(var_131_1)
		end)
	end
end

function saveAutoReconnect(arg_135_0, arg_135_1)
	local var_135_0 = g_settings.getNode("autoReconnectSettings") or {}

	var_135_0[arg_135_0] = arg_135_1

	g_settings.setNode("autoReconnectSettings", var_135_0)
end

function getAutoReconnect(arg_136_0)
	return (g_settings.getNode("autoReconnectSettings") or {})[arg_136_0] or false
end

function GetCharacterInfoByWorldID(arg_137_0)
	if not G.characters then
		return nil
	end

	for iter_137_0, iter_137_1 in ipairs(G.characters) do
		if iter_137_1.worldId == arg_137_0 then
			local var_137_0 = getWorldInfo(iter_137_1.worldId)

			return {
				worldHost = var_137_0.address,
				worldPort = iter_137_1.worldPort,
				worldName = var_137_0.name,
				arenaaccess = iter_137_1.arenaaccess,
				vocation = iter_137_1.vocation,
				characterName = iter_137_1.name
			}
		end
	end

	return nil
end

function SetLoginOption(arg_138_0)
	local var_138_0 = GetCharacterInfoByWorldID(arg_138_0)

	if not var_138_0 then
		return
	end

	CharacterList.doLoginExtended(var_138_0)
end

function CharacterList.onAccountScreens(arg_139_0, arg_139_1)
	local var_139_0 = {}

	CharacterList.screens[arg_139_0] = {
		0
	}

	local var_139_1 = false

	for iter_139_0, iter_139_1 in pairs(arg_139_1) do
		local var_139_2 = tonumber(iter_139_1.id)

		var_139_0[var_139_2] = true
		CharacterList.screens[arg_139_0][#CharacterList.screens[arg_139_0] + 1] = var_139_2

		if CharacterList.selectedScreenValue[arg_139_0] == var_139_2 then
			var_139_1 = true
		end
	end

	local var_139_3 = {}

	for iter_139_2, iter_139_3 in pairs(CharacterList.screens[arg_139_0] or {}) do
		if iter_139_3 ~= 0 and not var_139_0[iter_139_3] then
			var_139_3[#var_139_3 + 1] = iter_139_3
		end
	end

	for iter_139_4 = #var_139_3, 1, -1 do
		for iter_139_5, iter_139_6 in ipairs(CharacterList.screens[arg_139_0]) do
			if iter_139_6 == var_139_3[iter_139_4] then
				table.remove(CharacterList.screens[arg_139_0], iter_139_5)

				break
			end
		end
	end

	if not var_139_1 then
		CharacterList.selectedScreenValue[arg_139_0] = 0
	end
end

function CharacterList.getSelectedAltar()
	return CharacterList.selectedScreenValue[CharacterList.characterName] or 0
end

function CharacterList.getSelectedAltarIndex()
	for iter_141_0, iter_141_1 in ipairs(CharacterList.screens[CharacterList.characterName] or {}) do
		if iter_141_1 == CharacterList.getSelectedAltar() then
			return iter_141_0
		end
	end

	return 1
end
