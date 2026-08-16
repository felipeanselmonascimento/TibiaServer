local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7 = true
local var_0_8 = os.time({
	month = 5,
	year = 2026,
	min = 0,
	sec = 0,
	hour = 19,
	day = 14
})
local var_0_9 = "Grimoria"
local var_0_10
local var_0_11
local var_0_12
local var_0_13
local var_0_14
local var_0_15
local var_0_16
local var_0_17
local var_0_18
local var_0_19
local var_0_20
local var_0_21 = "/images/ui/entergame/flag-default"
local var_0_22 = {
	DEV = "/images/ui/entergame/flag-dev",
	BRA = "/images/ui/entergame/flag-bra",
	EUR = "/images/ui/entergame/flag-eur"
}

local function var_0_23(arg_1_0)
	if Servers then
		for iter_1_0, iter_1_1 in pairs(Servers) do
			if arg_1_0 == iter_1_1.name then
				return iter_1_1
			end
		end
	end

	return nil
end

local function var_0_24(arg_2_0, arg_2_1)
	if arg_2_0 == KeyF4 and arg_2_1 == KeyboardAltModifier and not g_game.isOnline() then
		g_app.exit()
	end

	if arg_2_0 == KeyF and arg_2_1 == KeyboardCtrlModifier and not g_game.isOnline() then
		local var_2_0 = not g_window.isFullscreen()

		g_window.setBorderless(false)
		g_window.setFullscreen(var_2_0)
	end
end

function init()
	g_ui.importStyle("popups")
	g_ui.importStyle("webview")

	var_0_0 = g_ui.displayUI("background")

	var_0_0:lower()
	var_0_0:setImageShader("bg_fog")
	connect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = show
	})
	connect(g_app, {
		onRun = onRun
	})
	connect(g_ui, {
		onKeyDown = var_0_24
	})
	updateCountdown()
	startLogoAnimation()
	initBottomBar()
end

function onRun()
	G.clientVersion = GameInfo.version

	g_game.setClientVersion(G.clientVersion)
	g_game.setStringVersion(GameInfo.strVersion)
	g_game.setProtocolVersion(g_game.getClientProtocolVersion(G.clientVersion))
	requestScheduleJson()
	updateOnlineCount()

	if g_settings.getBoolean("resetconfig") ~= true then
		g_settings.set("resetconfig", true)
		m_settings.repairButton(true)
	end
end

function startLogoAnimation()
	local var_5_0 = var_0_0:getChildById("logo")

	if not var_5_0 then
		return
	end

	var_0_3 = scheduleEvent(function()
		var_5_0:setImageSource("/images/ui/entergame/logo-anim")
		var_5_0:setVisible(true)

		var_0_4 = scheduleEvent(function()
			var_5_0:setImageSource("/images/ui/entergame/logo")
		end, 3800)
	end, 3500)
end

-- links dos botoes sociais da barra inferior; vazio = clique nao faz nada
-- (os do RubinOT foram removidos; preencher quando o Elysera tiver os canais)
local var_0_25 = {
	discord = "",
	wiki = "",
	youtube = "",
	instagram = ""
}

function applyMuteState(arg_8_0)
	if not var_0_11 then
		return
	end

	if arg_8_0 ~= nil then
		var_0_12 = arg_8_0
	else
		var_0_12 = g_settings.getBoolean("loginScreenMusic", true)
	end

	if var_0_12 then
		var_0_11:setImageSource("/images/ui/entergame/menu-buttons/sound")
		var_0_11:setTooltip(tr("Sound"))
	else
		var_0_11:setImageSource("/images/ui/entergame/menu-buttons/muted")
		var_0_11:setTooltip(tr("Muted"))
	end
end

function syncMasterVolume(arg_9_0)
	if not var_0_13 then
		return
	end

	local var_9_0 = var_0_13:getChildById("volumeScrollBar")
	local var_9_1 = var_0_13:getChildById("volumeValue")

	if var_9_0 then
		var_9_0._syncing = true

		var_9_0:setValue(arg_9_0)

		var_9_0._syncing = nil
	end

	if var_9_1 then
		if arg_9_0 == 0 then
			var_9_1:setText(tr("off"))
		else
			var_9_1:setText(tr("%d%%", arg_9_0))
		end
	end
end

function initBottomBar()
	local var_10_0 = var_0_0:getChildById("bottomBar")

	if not var_10_0 then
		return
	end

	local function var_10_1(arg_11_0, arg_11_1)
		local var_11_0 = var_10_0:getChildById(arg_11_0)

		if var_11_0 then
			var_11_0.onClick = arg_11_1
		end
	end

	var_10_1("configBtn", function()
		modules.client_settings.toggle()
	end)

	var_0_16 = var_10_0:getChildById("changelogBtn")

	if var_0_16 then
		function var_0_16.onClick()
			stopChangelogBlink()
			modules.game_patch_notes.show()
		end
	end

	var_10_1("calendarBtn", function()
		modules.game_schedule.toggle()
	end)

	local var_10_2 = var_10_0:getChildById("calendarBtn")

	if var_10_2 then
		function var_10_2.onHoverChange(arg_15_0, arg_15_1)
			if arg_15_1 then
				modules.game_schedule.showHoverPanel(arg_15_0)
			else
				modules.game_schedule.hideHoverPanel()
			end
		end
	end

	var_0_11 = var_10_0:getChildById("muteBtn")

	if var_0_11 then
		function var_0_11.onClick()
			var_0_12 = not var_0_12

			modules.client_settings.setOption("loginScreenMusic", var_0_12)
		end

		function var_0_11.onHoverChange(arg_17_0, arg_17_1)
			if arg_17_1 then
				removeEvent(var_0_14)

				var_0_14 = nil

				if not var_0_13 then
					showSoundPopup()
				end
			else
				scheduleSoundPopupClose()
			end
		end
	end

	var_10_1("exitBtn", function()
		g_app.exit()
	end)
	var_10_1("discordBtn", function()
		if var_0_25.discord ~= "" then
			g_platform.openUrl(var_0_25.discord)
		end
	end)
	var_10_1("youtubeBtn", function()
		if var_0_25.youtube ~= "" then
			g_platform.openUrl(var_0_25.youtube)
		end
	end)
	var_10_1("instagramBtn", function()
		if var_0_25.instagram ~= "" then
			g_platform.openUrl(var_0_25.instagram)
		end
	end)
	var_10_1("wikiBtn", function()
		if var_0_25.wiki ~= "" then
			g_platform.openUrl(var_0_25.wiki)
		end
	end)

	var_0_17 = var_10_0:getChildById("serverBtn")

	if var_0_17 then
		function var_0_17.onHoverChange(arg_23_0, arg_23_1)
			if arg_23_1 then
				removeEvent(var_0_19)

				var_0_19 = nil

				if not var_0_18 then
					showServerPopup()
				end
			else
				scheduleServerPopupClose()
			end
		end
	end

	local var_10_3 = g_settings.get("server")
	local var_10_4 = var_0_23(var_10_3)

	if not var_10_4 and Servers and Servers[1] then
		var_10_4 = Servers[1]
	end

	if var_10_4 then
		var_0_20 = var_10_4.name
	end

	var_0_12 = g_settings.getBoolean("loginScreenMusic", true)

	applyMuteState()
end

function updateOnlineCount()
	removeEvent(var_0_6)

	if not var_0_0 then
		return
	end

	local var_24_0 = var_0_0:getChildById("bottomBar")

	if not var_24_0 then
		return
	end

	local var_24_1 = var_24_0:recursiveGetChildById("onlinePlayersCount")

	if not var_24_1 then
		return
	end

	if g_game.isOnline() then
		return
	end

	local var_24_2 = getSelectedServerInfo()

	if not var_24_2 then
		return
	end

	local var_24_3 = var_24_2.clientServicesLink

	if not var_24_3 then
		return
	end

	HTTP.postJSON(var_24_3, {
		type = "cacheinfo"
	}, function(arg_25_0, arg_25_1)
		if arg_25_1 or not arg_25_0 then
			return
		end

		if not var_24_1 then
			return
		end

		local var_25_0 = arg_25_0.playersonline or 0

		var_24_1:setText(var_25_0)
	end)

	var_0_6 = scheduleEvent(updateOnlineCount, 60000)
end

function updateServerButton()
	return
end

local function var_0_26(arg_27_0)
	if not arg_27_0 then
		return false
	end

	local var_27_0 = g_window.getMousePosition()

	return arg_27_0:containsPoint(var_27_0)
end

function scheduleServerPopupClose()
	removeEvent(var_0_19)

	var_0_19 = scheduleEvent(function()
		var_0_19 = nil

		if var_0_26(var_0_18) or var_0_26(var_0_17) then
			return
		end

		closeServerPopup()
	end, 200)
end

function showServerPopup()
	if var_0_18 then
		return
	end

	if not Servers or not var_0_17 then
		return
	end

	if CharacterList and CharacterList.isVisible() then
		return
	end

	local var_30_0 = 0

	for iter_30_0 in pairs(Servers) do
		var_30_0 = var_30_0 + 1
	end

	if var_30_0 == 0 then
		return
	end

	local var_30_1 = 36
	local var_30_2 = 8
	local var_30_3 = 10
	local var_30_4 = 8
	local var_30_5 = 32
	local var_30_6 = 8
	local var_30_7 = 10
	local var_30_8 = 20

	var_0_18 = g_ui.createWidget("Panel", rootWidget)

	var_0_18:setId("serverPopup")
	var_0_18:setImageSource("/images/ui/entergame/ntextedit")
	var_0_18:setImageBorder(6)
	var_0_18:setPadding(var_30_2)
	var_0_18:setPhantom(false)
	var_0_18:setFocusable(true)

	local var_30_9 = UIVerticalLayout.create(var_0_18)

	var_30_9:setFitChildren(true)
	var_0_18:setLayout(var_30_9)

	function var_0_18.onHoverChange(arg_31_0, arg_31_1)
		if arg_31_1 then
			removeEvent(var_0_19)

			var_0_19 = nil
		else
			scheduleServerPopupClose()
		end
	end

	local var_30_10 = 0

	for iter_30_1, iter_30_2 in pairs(Servers) do
		local var_30_11 = iter_30_2.name
		local var_30_12 = var_30_11 == var_0_20
		local var_30_13 = g_ui.createWidget("Panel", var_0_18)

		var_30_13:setHeight(var_30_1)
		var_30_13:setPhantom(false)
		var_30_13:setBackgroundColor({
			g = 0,
			r = 0,
			b = 0,
			a = 0
		})

		local var_30_14 = g_ui.createWidget("UIWidget", var_30_13)

		var_30_14:setId("check")
		var_30_14:setSize({
			height = 8,
			width = var_30_3
		})
		var_30_14:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		var_30_14:addAnchor(AnchorLeft, "parent", AnchorLeft)
		var_30_14:setMarginLeft(var_30_4)
		var_30_14:setPhantom(true)
		var_30_14:setImageSource("/images/store/icon-yes")
		var_30_14:setImageAutoResize(true)
		var_30_14:setVisible(var_30_12)

		local var_30_15 = g_ui.createWidget("UIWidget", var_30_13)

		var_30_15:setId("flag")
		var_30_15:setSize({
			height = 22,
			width = var_30_5
		})
		var_30_15:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		var_30_15:addAnchor(AnchorLeft, "check", AnchorRight)
		var_30_15:setMarginLeft(var_30_6)
		var_30_15:setPhantom(true)

		local var_30_16 = var_0_22[var_30_11] or var_0_21

		var_30_15:setImageSource(var_30_16)
		var_30_15:setImageAutoResize(true)

		local var_30_17 = g_ui.createWidget("Label", var_30_13)

		var_30_17:setId("name")
		var_30_17:setText(var_30_11)
		var_30_17:setFont("rajdhani-semibold-18")
		var_30_17:setColor("#b0b0b0")
		var_30_17:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		var_30_17:addAnchor(AnchorLeft, "flag", AnchorRight)
		var_30_17:setMarginLeft(var_30_7)
		var_30_17:setTextAutoResize(true)
		var_30_17:setPhantom(true)

		if var_30_12 then
			var_30_17:setColor("#d4a828")
		end

		local var_30_18 = var_30_17:getTextSize().width

		if var_30_10 < var_30_18 then
			var_30_10 = var_30_18
		end

		function var_30_13.onClick()
			onServerSelected(var_30_11)
		end

		function var_30_13.onHoverChange(arg_33_0, arg_33_1)
			if arg_33_1 then
				arg_33_0:setBackgroundColor("#ffffff11")

				if not var_30_12 then
					arg_33_0:getChildById("name"):setColor("#f6ede5")
				end
			else
				arg_33_0:setBackgroundColor("#00000000")

				if var_30_12 then
					arg_33_0:getChildById("name"):setColor("#d4a828")
				else
					arg_33_0:getChildById("name"):setColor("#b0b0b0")
				end
			end
		end
	end

	local var_30_19 = var_30_2 * 2 + var_30_4 + var_30_3 + var_30_6 + var_30_5 + var_30_7 + var_30_10 + var_30_8
	local var_30_20 = var_30_0 * var_30_1 + var_30_2 * 2

	var_0_18:setSize({
		width = var_30_19,
		height = var_30_20
	})

	local var_30_21 = var_0_17:getX()
	local var_30_22 = var_0_17:getY()

	var_0_18:setPosition({
		x = var_30_21,
		y = var_30_22 - var_30_20 - 13
	})
	var_0_18:raise()
end

function closeServerPopup()
	removeEvent(var_0_19)

	var_0_19 = nil

	if var_0_18 then
		var_0_18:destroy()

		var_0_18 = nil
	end
end

function scheduleSoundPopupClose()
	removeEvent(var_0_14)

	var_0_14 = scheduleEvent(function()
		var_0_14 = nil

		if var_0_26(var_0_13) or var_0_26(var_0_11) then
			return
		end

		closeSoundPopup()
	end, 200)
end

function showSoundPopup()
	if var_0_13 then
		return
	end

	if not var_0_11 or not g_sounds then
		return
	end

	var_0_13 = g_ui.createWidget("Panel", rootWidget)

	var_0_13:setId("soundPopup")
	var_0_13:setImageSource("/images/ui/entergame/ntextedit")
	var_0_13:setImageBorder(6)
	var_0_13:setPadding(10)
	var_0_13:setPhantom(false)
	var_0_13:setFocusable(true)
	var_0_13:setSize({
		height = 60,
		width = 220
	})

	function var_0_13.onHoverChange(arg_38_0, arg_38_1)
		if arg_38_1 then
			removeEvent(var_0_14)

			var_0_14 = nil
		else
			scheduleSoundPopupClose()
		end
	end

	local var_37_0 = g_ui.createWidget("Label", var_0_13)

	var_37_0:setId("volumeTitle")
	var_37_0:setFont("rajdhani-semibold-18")
	var_37_0:setColor("#b0b0b0")
	var_37_0:addAnchor(AnchorTop, "parent", AnchorTop)
	var_37_0:addAnchor(AnchorLeft, "parent", AnchorLeft)
	var_37_0:setTextAutoResize(true)
	var_37_0:setPhantom(true)
	var_37_0:setText(tr("Master Volume:"))

	local var_37_1 = g_ui.createWidget("Label", var_0_13)

	var_37_1:setId("volumeValue")
	var_37_1:setFont("rajdhani-semibold-18")
	var_37_1:setColor("#b0b0b0")
	var_37_1:addAnchor(AnchorTop, "parent", AnchorTop)
	var_37_1:addAnchor(AnchorRight, "parent", AnchorRight)
	var_37_1:setTextAutoResize(true)
	var_37_1:setPhantom(true)

	local var_37_2 = g_ui.createWidget("GradientHorizontalScrollBar", var_0_13)

	var_37_2:setId("volumeScrollBar")
	var_37_2:addAnchor(AnchorTop, "volumeTitle", AnchorBottom)
	var_37_2:addAnchor(AnchorLeft, "parent", AnchorLeft)
	var_37_2:addAnchor(AnchorRight, "parent", AnchorRight)
	var_37_2:setMarginTop(4)
	var_37_2:setMinimum(0)
	var_37_2:setMaximum(100)
	var_37_2:setStep(10)

	var_37_2.fixedSliderSize = 30

	local var_37_3 = tonumber(g_settings.get("masterVolumeScrollBar", 10)) or 10

	var_37_2:setValue(var_37_3)

	if var_37_3 == 0 then
		var_37_1:setText(tr("off"))
	else
		var_37_1:setText(tr("%d%%", var_37_3))
	end

	function var_37_2.onValueChange(arg_39_0, arg_39_1)
		if arg_39_0._syncing then
			return
		end

		modules.client_settings.setOption("masterVolumeScrollBar", arg_39_1)
	end

	local var_37_4 = var_0_11:getX()
	local var_37_5 = var_0_11:getY()
	local var_37_6 = var_0_11:getWidth()
	local var_37_7 = var_0_13:getWidth()

	var_0_13:setPosition({
		x = var_37_4 + var_37_6 / 2 - var_37_7 / 2,
		y = var_37_5 - var_0_13:getHeight() - 13
	})
	var_0_13:raise()
end

function closeSoundPopup()
	removeEvent(var_0_14)

	var_0_14 = nil

	if var_0_13 then
		var_0_13:destroy()

		var_0_13 = nil
	end
end

function onServerSelected(arg_41_0)
	var_0_20 = arg_41_0

	g_settings.set("server", arg_41_0)
	updateServerButton(arg_41_0)
	closeServerPopup()

	local var_41_0 = var_0_23(arg_41_0)

	if var_41_0 then
		requestScheduleJson(var_41_0)
		updateOnlineCount()
	end
end

function getServerFlag(arg_42_0)
	return var_0_22[arg_42_0] or var_0_21
end

function getSelectedServerName()
	return var_0_20
end

function getSelectedServerInfo()
	if var_0_20 then
		return var_0_23(var_0_20)
	end

	if Servers and Servers[1] then
		return Servers[1]
	end

	return nil
end

function toggleBottomBar()
	return
end

local function var_0_27(arg_46_0, arg_46_1, arg_46_2, arg_46_3)
	if not arg_46_0 then
		return
	end

	local var_46_0 = 16
	local var_46_1 = 0
	local var_46_2 = arg_46_1 and 0 or arg_46_0:getOpacity()

	if arg_46_1 then
		arg_46_0:setVisible(true)
		arg_46_0:setOpacity(0)
	end

	local function var_46_3()
		var_46_1 = var_46_1 + var_46_0

		local var_47_0 = math.min(var_46_1 / arg_46_2, 1)

		if arg_46_1 then
			local var_47_1 = var_47_0 - 1

			arg_46_0:setOpacity(var_47_1 * var_47_1 * var_47_1 + 1)
		else
			local var_47_2 = var_47_0 * var_47_0 * var_47_0

			arg_46_0:setOpacity(var_46_2 * (1 - var_47_2))
		end

		if var_47_0 >= 1 then
			if not arg_46_1 then
				arg_46_0:setVisible(false)
				arg_46_0:setOpacity(1)
			end

			if arg_46_3 then
				arg_46_3()
			end
		else
			scheduleEvent(var_46_3, var_46_0)
		end
	end

	var_46_3()
end

function startChangelogBlink()
	stopChangelogBlink()

	if not var_0_16 then
		return
	end

	local var_48_0 = true

	local function var_48_1()
		if not var_0_16 then
			return
		end

		var_48_0 = not var_48_0

		var_0_16:setOpacity(var_48_0 and 1 or 0.2)

		var_0_15 = scheduleEvent(var_48_1, 500)
	end

	var_0_16:setOpacity(1)

	var_0_15 = scheduleEvent(var_48_1, 500)
end

function stopChangelogBlink()
	removeEvent(var_0_15)

	var_0_15 = nil

	if var_0_16 then
		var_0_16:setOpacity(0.6)
	end
end

function hideLoadAfterPanel()
	if not var_0_0 then
		return
	end

	local var_51_0 = var_0_0:getChildById("loadAfter")

	if var_51_0 and var_51_0:isVisible() then
		var_0_27(var_51_0, false, 250)
	end
end

function showLoadAfterPanel()
	if not var_0_0 then
		return
	end

	local var_52_0 = var_0_0:getChildById("loadAfter")

	if var_52_0 and not var_52_0:isVisible() then
		var_0_27(var_52_0, true, 400)
	end
end

function hideBottomBar()
	if not var_0_0 then
		return
	end

	local var_53_0 = var_0_0:getChildById("bottomBar")

	if var_53_0 and var_53_0:isVisible() then
		var_0_27(var_53_0, false, 250)
	end
end

function showBottomBar()
	if not var_0_0 then
		return
	end

	local var_54_0 = var_0_0:getChildById("bottomBar")

	if var_54_0 and not var_54_0:isVisible() then
		var_0_27(var_54_0, true, 400)
	end
end

function terminate()
	disconnect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = show
	})
	disconnect(g_app, {
		onRun = onRun
	})
	disconnect(g_ui, {
		onKeyDown = var_0_24
	})
	removeEvent(var_0_1)
	removeEvent(var_0_2)
	removeEvent(scheduleUpdateEvent)
	removeEvent(var_0_3)
	removeEvent(var_0_4)
	removeEvent(var_0_5)
	removeEvent(var_0_6)
	removeEvent(var_0_19)
	removeEvent(var_0_14)
	removeEvent(var_0_15)
	removeEvent(var_0_10)

	var_0_10 = nil

	closeServerPopup()
	closeSoundPopup()

	var_0_17 = nil
	var_0_11 = nil
	var_0_16 = nil
	countdownPanels = nil

	var_0_0:destroy()

	Background = nil
end

function onGameStart()
	hide()
end

function hide()
	var_0_0:hide()
end

function show()
	if not m_interface.getCleanBackground():isVisible() then
		var_0_0:show()
	end
end

function getBackground()
	return var_0_0
end

function showIcon()
	toggleLogo(true)
end

function hideIcon()
	toggleLogo(false)
end

function toggleLogo(arg_62_0)
	removeEvent(var_0_3)
	removeEvent(var_0_4)
	removeEvent(var_0_5)

	var_0_5 = nil

	if arg_62_0 then
		var_0_0.logo:setImageSource("/images/ui/entergame/logo")
		var_0_0.logo:setOpacity(1)
		var_0_0.logo:setVisible(true)
	else
		local var_62_0 = var_0_0.logo

		if not var_62_0 or not var_62_0:isVisible() then
			return
		end

		local var_62_1 = 0
		local var_62_2 = 250
		local var_62_3 = 16
		local var_62_4 = var_62_0:getOpacity()

		local function var_62_5()
			var_62_1 = var_62_1 + var_62_3

			local var_63_0 = math.min(var_62_1 / var_62_2, 1)

			var_62_0:setOpacity(var_62_4 * (1 - var_63_0 * var_63_0 * var_63_0))

			if var_63_0 >= 1 then
				var_62_0:setVisible(false)
				var_62_0:setOpacity(1)

				var_0_5 = nil
			else
				var_0_5 = scheduleEvent(var_62_5, var_62_3)
			end
		end

		var_62_5()
	end
end

function requestHintsJson()
	removeEvent(var_0_1)

	local var_64_0 = getSelectedServerInfo()

	if not var_64_0 then
		return
	end

	if not var_0_0.loadAfter.randomHints.hintsPanel then
		return
	end

	if g_game.isOnline() then
		return
	end

	local var_64_1 = var_64_0.hintsJson

	if not var_64_1 then
		return
	end

	HTTP.postJSON(var_64_1, {}, function(arg_65_0, arg_65_1)
		if arg_65_1 then
			g_logger.warning("HTTP error for " .. var_64_1 .. ": " .. arg_65_1)

			var_0_1 = scheduleEvent(requestHintsJson, 60000)

			return
		end

		math.randomseed(os.time())

		local var_65_0 = arg_65_0[math.random(1, #arg_65_0)]

		var_0_2 = requestImgHintsJson(var_65_0)
	end)
end

function requestImgHintsJson(arg_66_0)
	removeEvent(var_0_2)

	local var_66_0 = var_0_0.loadAfter.randomHints.hintsPanel

	if not var_66_0 then
		return
	end

	if g_game.isOnline() then
		return
	end

	var_66_0:setHTML(arg_66_0.richText)

	local var_66_1 = var_0_0.loadAfter.randomHints.title

	if var_66_1 then
		var_66_1:setText(arg_66_0.title)
	end
end

function updateCalendarTooltip()
	if not var_0_0 then
		return
	end

	local var_67_0 = var_0_0:getChildById("bottomBar")

	if not var_67_0 then
		return
	end

	local var_67_1 = var_67_0:getChildById("calendarBtn")

	if not var_67_1 then
		return
	end

	local var_67_2 = EventSchedule.events

	if not var_67_2 or table.empty(var_67_2) then
		var_67_1:setTooltip("Event Schedule")

		return
	end

	local var_67_3 = os.time()
	local var_67_4 = getEventByDay(var_67_3)
	local var_67_5 = {}
	local var_67_6 = {}

	for iter_67_0 = 1, 5 do
		local var_67_7 = var_67_3 + iter_67_0 * 24 * 60 * 60
		local var_67_8 = getEventByDay(var_67_7)

		for iter_67_1, iter_67_2 in ipairs(var_67_8) do
			if not var_67_5[iter_67_2.name] then
				local var_67_9 = false

				for iter_67_3, iter_67_4 in ipairs(var_67_4) do
					if iter_67_4.name == iter_67_2.name then
						var_67_9 = true

						break
					end
				end

				if not var_67_9 then
					var_67_5[iter_67_2.name] = true

					table.insert(var_67_6, iter_67_2)
				end
			end
		end
	end

	local var_67_10 = "Event Schedule"

	if #var_67_4 > 0 then
		var_67_10 = var_67_10 .. "\n\nActive Events"

		for iter_67_5, iter_67_6 in ipairs(var_67_4) do
			var_67_10 = var_67_10 .. "\n  • " .. iter_67_6.name
		end
	end

	if #var_67_6 > 0 then
		var_67_10 = var_67_10 .. "\n\nUpcoming Events"

		for iter_67_7, iter_67_8 in ipairs(var_67_6) do
			var_67_10 = var_67_10 .. "\n  • " .. iter_67_8.name
		end
	end

	var_67_1:setTooltip(var_67_10)
end

function requestScheduleJson(arg_68_0)
	removeEvent(scheduleUpdateEvent)

	local var_68_0 = arg_68_0 or getSelectedServerInfo()

	if not var_68_0 then
		return
	end

	local var_68_1 = var_68_0.clientServicesLink

	if not var_68_1 then
		return
	end

	if g_game.isOnline() then
		return
	end

	HTTP.postJSON(var_68_1, {
		type = "eventschedule"
	}, function(arg_69_0, arg_69_1)
		if arg_69_1 then
			g_logger.warning("HTTP error for " .. var_68_1 .. ": " .. arg_69_1)

			scheduleUpdateEvent = scheduleEvent(requestScheduleJson, 60000)

			return
		end

		if not arg_69_0 then
			return
		end

		EventSchedule.events = arg_69_0.eventlist

		updateCalendarTooltip()
		modules.game_schedule.refreshHoverPanel()
	end)
end

local var_0_28

local function var_0_29()
	local var_70_0 = {}

	if var_0_0 then
		local var_70_1 = var_0_0:getChildById("countdownLogin")

		if var_70_1 then
			table.insert(var_70_0, var_70_1)
		end
	end

	if rootWidget then
		local var_70_2 = rootWidget:recursiveGetChildById("charactersWindow")

		if var_70_2 then
			local var_70_3 = var_70_2:getChildById("countdownChar")

			if var_70_3 then
				table.insert(var_70_0, var_70_3)
			end
		end
	end

	return var_70_0
end

local function var_0_30(arg_71_0)
	if arg_71_0._countdownStyled then
		return
	end

	arg_71_0._countdownStyled = true

	for iter_71_0 = 1, 3 do
		local var_71_0 = arg_71_0:recursiveGetChildById("separator" .. iter_71_0)

		if var_71_0 then
			var_71_0:setImageShader("text_green")
		end
	end

	local var_71_1 = arg_71_0:recursiveGetChildById("infoCountLabel")

	if var_71_1 then
		var_71_1:setImageShader("text_green")
	end

	local var_71_2 = arg_71_0:recursiveGetChildById("worldName")

	if var_71_2 then
		var_71_2:setText(var_0_9)
		var_71_2:setColor("#d4a828")
	end

	for iter_71_1 = 1, 8 do
		local var_71_3 = arg_71_0:recursiveGetChildById("digit" .. iter_71_1)

		if var_71_3 then
			var_71_3:setImageShader("text_green")
		end
	end
end

local function var_0_31(arg_72_0, arg_72_1)
	for iter_72_0 = 1, 8 do
		local var_72_0 = arg_72_0:recursiveGetChildById("digit" .. iter_72_0)

		if var_72_0 then
			var_72_0:setImageSource("/images/ui/numbers/number-" .. arg_72_1:sub(iter_72_0, iter_72_0))
		end
	end
end

function updateCountdown()
	removeEvent(var_0_10)

	var_0_10 = nil
	var_0_28 = var_0_29()

	if #var_0_28 == 0 then
		var_0_10 = scheduleEvent(updateCountdown, 1000)

		return
	end

	if not var_0_7 then
		for iter_73_0, iter_73_1 in ipairs(var_0_28) do
			iter_73_1:setVisible(false)
		end

		return
	end

	local var_73_0 = var_0_8 - os.time()

	if var_73_0 <= 0 then
		var_0_7 = false

		for iter_73_2, iter_73_3 in ipairs(var_0_28) do
			if iter_73_3:isVisible() then
				var_0_27(iter_73_3, false, 600)
			end
		end

		scheduleEvent(function()
			local var_74_0 = modules.client_login.CharacterList

			if var_74_0 and var_74_0.onCountdownExpired then
				var_74_0.onCountdownExpired()
			end
		end, 650)

		return
	end

	local var_73_1 = math.floor(var_73_0 / 86400)
	local var_73_2 = math.floor(var_73_0 % 86400 / 3600)
	local var_73_3 = math.floor(var_73_0 % 3600 / 60)
	local var_73_4 = var_73_0 % 60
	local var_73_5 = string.format("%02d%02d%02d%02d", var_73_1, var_73_2, var_73_3, var_73_4)
	local var_73_6 = var_0_0 and var_0_0:getChildById("countdownLogin")
	local var_73_7
	local var_73_8 = rootWidget and rootWidget:recursiveGetChildById("charactersWindow")

	if var_73_8 then
		var_73_7 = var_73_8:getChildById("countdownChar")
	end

	if var_73_6 then
		var_0_30(var_73_6)
		var_0_31(var_73_6, var_73_5)

		if not var_73_6:isVisible() and (not var_73_8 or not var_73_8:isVisible()) then
			var_73_6:setVisible(true)
		end
	end

	if var_73_7 then
		var_0_30(var_73_7)
		var_0_31(var_73_7, var_73_5)
	end

	var_0_10 = scheduleEvent(updateCountdown, 1000)
end

function isCountdownActive()
	return var_0_7 and var_0_8 - os.time() > 0
end
