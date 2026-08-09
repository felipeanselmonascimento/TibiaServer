local var_0_0
local var_0_1
local var_0_2

local function var_0_3(arg_1_0, arg_1_1, arg_1_2, arg_1_3, arg_1_4, arg_1_5, arg_1_6, arg_1_7)
	local var_1_0
	local var_1_1 = arg_1_5 and "TopToggleButton" or "TopButton"

	if var_0_0.reverseButtons then
		arg_1_6 = not arg_1_6
	end

	local var_1_2 = arg_1_4:getChildById(arg_1_0)

	if not var_1_2 then
		var_1_2 = g_ui.createWidget(var_1_1)

		if arg_1_6 then
			arg_1_4:insertChild(1, var_1_2)
		else
			arg_1_4:addChild(var_1_2)
		end
	end

	var_1_2:setId(arg_1_0)
	var_1_2:setTooltip(arg_1_1)
	var_1_2:setIcon(resolvepath(arg_1_2, 3))

	function var_1_2.onMouseRelease(arg_2_0, arg_2_1, arg_2_2)
		if arg_2_0:containsPoint(arg_2_1) and arg_2_2 ~= MouseMidButton and arg_2_2 ~= MouseTouch then
			arg_1_3()

			return true
		end
	end

	var_1_2.onTouchRelease = var_1_2.onMouseRelease

	if not var_1_2.index and type(arg_1_7) == "number" then
		var_1_2.index = arg_1_7
	end

	return var_1_2
end

function init()
	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onPingBack = updatePing
	})

	var_0_0 = g_ui.createWidget("TopMenu", g_ui.getRootWidget())

	var_0_0:hide()

	if g_game.isOnline() then
		scheduleEvent(online, 10)
	end

	updateFps()
	updateStatus()
end

function terminate()
	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onPingBack = updatePing
	})
	removeEvent(var_0_1)
	removeEvent(var_0_2)
	var_0_0:destroy()
end

function online()
	m_interface.getRootPanel():addAnchor(AnchorTop, "parent", AnchorTop)
	showGameButtons()
end

function offline()
	hideGameButtons()
end

function updateFps()
	if not var_0_0.fpsLabel then
		return
	end

	var_0_1 = scheduleEvent(updateFps, 500)
	text = "FPS: " .. g_app.getFps()

	var_0_0.fpsLabel:setText(text)
end

function updatePing(arg_8_0)
	if not var_0_0.pingLabel then
		return
	end

	if g_proxy and g_proxy.getPing() > 0 then
		arg_8_0 = g_proxy.getPing()
	end

	local var_8_0 = "Ping: "
	local var_8_1
	local var_8_2

	if arg_8_0 < 0 then
		var_8_0 = var_8_0 .. "??"
		var_8_2 = "yellow"
	else
		var_8_0 = var_8_0 .. arg_8_0 .. " ms"
		var_8_2 = arg_8_0 >= 500 and "red" or arg_8_0 >= 250 and "yellow" or "green"
	end

	var_0_0.pingLabel:setColor(var_8_2)
	var_0_0.pingLabel:setText(var_8_0)
end

function setPingVisible(arg_9_0)
	if not var_0_0.pingLabel then
		return
	end

	var_0_0.pingLabel:setVisible(arg_9_0)
end

function setFpsVisible(arg_10_0)
	if not var_0_0.fpsLabel then
		return
	end

	var_0_0.fpsLabel:setVisible(arg_10_0)
end

function addLeftButton(arg_11_0, arg_11_1, arg_11_2, arg_11_3, arg_11_4, arg_11_5)
	return var_0_3(arg_11_0, arg_11_1, arg_11_2, arg_11_3, var_0_0.leftButtonsPanel, false, arg_11_4, arg_11_5)
end

function addLeftToggleButton(arg_12_0, arg_12_1, arg_12_2, arg_12_3, arg_12_4, arg_12_5)
	return var_0_3(arg_12_0, arg_12_1, arg_12_2, arg_12_3, var_0_0.leftButtonsPanel, true, arg_12_4, arg_12_5)
end

function addRightButton(arg_13_0, arg_13_1, arg_13_2, arg_13_3, arg_13_4, arg_13_5)
	return var_0_3(arg_13_0, arg_13_1, arg_13_2, arg_13_3, var_0_0.rightButtonsPanel, false, arg_13_4, arg_13_5)
end

function addRightToggleButton(arg_14_0, arg_14_1, arg_14_2, arg_14_3, arg_14_4, arg_14_5)
	return var_0_3(arg_14_0, arg_14_1, arg_14_2, arg_14_3, var_0_0.rightButtonsPanel, true, arg_14_4, arg_14_5)
end

function addLeftGameButton(arg_15_0, arg_15_1, arg_15_2, arg_15_3, arg_15_4, arg_15_5)
	local var_15_0 = var_0_3(arg_15_0, arg_15_1, arg_15_2, arg_15_3, var_0_0.leftGameButtonsPanel, false, arg_15_4, arg_15_5)

	if modules.game_buttons then
		modules.game_buttons.takeButton(var_15_0)
	end

	return var_15_0
end

function addLeftGameToggleButton(arg_16_0, arg_16_1, arg_16_2, arg_16_3, arg_16_4, arg_16_5)
	local var_16_0 = var_0_3(arg_16_0, arg_16_1, arg_16_2, arg_16_3, var_0_0.leftGameButtonsPanel, true, arg_16_4, arg_16_5)

	if modules.game_buttons then
		modules.game_buttons.takeButton(var_16_0)
	end

	return var_16_0
end

function addRightGameButton(arg_17_0, arg_17_1, arg_17_2, arg_17_3, arg_17_4, arg_17_5)
	local var_17_0 = var_0_3(arg_17_0, arg_17_1, arg_17_2, arg_17_3, var_0_0.rightGameButtonsPanel, false, arg_17_4, arg_17_5)

	if modules.game_buttons then
		modules.game_buttons.takeButton(var_17_0)
	end

	return var_17_0
end

function addRightGameToggleButton(arg_18_0, arg_18_1, arg_18_2, arg_18_3, arg_18_4, arg_18_5)
	local var_18_0 = var_0_3(arg_18_0, arg_18_1, arg_18_2, arg_18_3, var_0_0.rightGameButtonsPanel, true, arg_18_4, arg_18_5)

	if modules.game_buttons then
		modules.game_buttons.takeButton(var_18_0)
	end

	return var_18_0
end

function showGameButtons()
	var_0_0.leftGameButtonsPanel:show()
	var_0_0.rightGameButtonsPanel:show()

	if modules.game_buttons then
		modules.game_buttons.takeButtons(var_0_0.leftGameButtonsPanel:getChildren())
		modules.game_buttons.takeButtons(var_0_0.rightGameButtonsPanel:getChildren())
	end
end

function hideGameButtons()
	var_0_0.leftGameButtonsPanel:hide()
	var_0_0.rightGameButtonsPanel:hide()
end

function getButton(arg_21_0)
	return var_0_0:recursiveGetChildById(arg_21_0)
end

function getTopMenu()
	return var_0_0
end

function toggle()
	return
end

function hide()
	return
end

function show()
	return
end

function updateStatus()
	removeEvent(var_0_2)

	if not Services or not Services.status or #Services.status < 1 then
		return
	end

	if not var_0_0.onlineLabel then
		return
	end

	if g_game.isOnline() then
		return
	end

	local var_26_0 = 0
	local var_26_1 = ""
	local var_26_2 = ""
	local var_26_3 = ""
	local var_26_4 = 1

	for iter_26_0 = 1, #Services.status do
		local var_26_5 = Services.status[iter_26_0]

		HTTP.postJSON(var_26_5, {
			type = "cacheinfo"
		}, function(arg_27_0, arg_27_1)
			if arg_27_1 then
				g_logger.warning("HTTP error for " .. var_26_5 .. ": " .. arg_27_1)

				var_0_2 = scheduleEvent(updateStatus, 60000)

				return
			end

			local var_27_0 = var_0_0:recursiveGetChildById("onlineLabel")

			if var_27_0 then
				if arg_27_0 and arg_27_0.online then
					var_26_1 = arg_27_0.online
				elseif arg_27_0 and arg_27_0.playersonline then
					var_26_0 = var_26_0 + arg_27_0.playersonline
				end
			end

			if arg_27_0 and arg_27_0.discord_online and var_0_0.discordLabel then
				var_26_3 = arg_27_0.discord_online
			end

			if arg_27_0 and arg_27_0.discord_link and var_0_0.discordLabel and var_0_0.discord then
				var_26_2 = arg_27_0.discord_link
			end

			if var_26_4 == #Services.status then
				if var_26_2 ~= "" then
					local function var_27_1()
						g_platform.openUrl(var_26_2)
					end

					var_0_0.discordLabel.onClick = var_27_1
					var_0_0.discord.onClick = var_27_1
				end

				if var_26_3 ~= "" then
					var_0_0.discordLabel:setText(var_26_3)
				end

				var_27_0:setText(var_26_1)
				var_27_0:setText(var_26_0 .. " players online")
				var_27_0:setFont("$var-cip-font")
				var_27_0:setColor("$var-text-cip-color")
			end

			var_26_4 = var_26_4 + 1
		end)
	end
end

function getRightGameToggleButtons()
	local var_29_0 = {}
	local var_29_1 = var_0_0:getChildById("rightGameButtonsPanel")

	for iter_29_0, iter_29_1 in pairs(var_29_1:getChildren()) do
		if iter_29_1:getClassName() == "UIButton" then
			table.insert(var_29_0, iter_29_1)
		end
	end

	return var_29_0
end
