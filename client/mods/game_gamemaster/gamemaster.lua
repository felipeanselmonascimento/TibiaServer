local var_0_0 = 7
local var_0_1 = {
	time = -1,
	broadcast = true,
	reason = "Regra 2B",
	create = function(arg_1_0)
		if arg_1_0.window then
			return
		end

		arg_1_0.window = g_ui.createWidget("BanWindow", g_ui.getRootWidget())

		arg_1_0.window:hide()

		arg_1_0.reasonradiogroup = UIRadioGroup.create()
		arg_1_0.reasonradiogroup.onSelectionChange = banReasonSelectionChange

		arg_1_0.reasonradiogroup:addWidget(arg_1_0.window:recursiveGetChildById("reason_1"))
		arg_1_0.reasonradiogroup:addWidget(arg_1_0.window:recursiveGetChildById("reason_2"))
		arg_1_0.reasonradiogroup:addWidget(arg_1_0.window:recursiveGetChildById("reason_3"))
		arg_1_0.reasonradiogroup:addWidget(arg_1_0.window:recursiveGetChildById("reason_4"))
		arg_1_0.reasonradiogroup:addWidget(arg_1_0.window:recursiveGetChildById("reason_5"))
		arg_1_0.reasonradiogroup:selectWidget(arg_1_0.window:recursiveGetChildById("reason_1"))

		arg_1_0.timeradiogroup = UIRadioGroup.create()

		arg_1_0.timeradiogroup:addWidget(arg_1_0.window:recursiveGetChildById("lifetimeCheckbox"))
		arg_1_0.timeradiogroup:addWidget(arg_1_0.window:recursiveGetChildById("settimeHidden"))
		arg_1_0.timeradiogroup:selectWidget(arg_1_0.window:recursiveGetChildById("lifetimeCheckbox"))

		arg_1_0.timeradiogroup.onSelectionChange = banTimeSelectionChange
		arg_1_0.broadcastgroup = UIRadioGroup.create()

		arg_1_0.broadcastgroup:addWidget(arg_1_0.window:recursiveGetChildById("yes"))
		arg_1_0.broadcastgroup:addWidget(arg_1_0.window:recursiveGetChildById("no"))
		arg_1_0.broadcastgroup:selectWidget(arg_1_0.window:recursiveGetChildById("yes"))

		function arg_1_0.broadcastgroup.onSelectionChange(arg_2_0, arg_2_1, arg_2_2)
			arg_1_0.broadcast = arg_2_1 and arg_2_1:getId() == "yes"
		end

		arg_1_0.timeDayTextEdit = arg_1_0.window:recursiveGetChildById("timeDay")
		arg_1_0.customReasonTextEdit = arg_1_0.window:recursiveGetChildById("customReason")
		arg_1_0.okbutton = arg_1_0.window:recursiveGetChildById("banbutton")
		arg_1_0.closebutton = arg_1_0.window:recursiveGetChildById("cancel")

		function arg_1_0.closebutton.onClick()
			arg_1_0:hide()
		end

		function arg_1_0.okbutton.onClick()
			if not arg_1_0.targetPlayer then
				return
			end

			g_game.doThing(false)
			g_game.sendBanPlayer(arg_1_0.targetPlayer, arg_1_0.reason, arg_1_0.time, arg_1_0.broadcast)
			g_game.doThing(true)
			arg_1_0:hide()
		end
	end,
	destroy = function(arg_5_0)
		if arg_5_0.overlay then
			arg_5_0.overlay:destroy()

			arg_5_0.overlay = nil
		end

		if arg_5_0.window then
			arg_5_0.timeDayTextEdit = nil
			arg_5_0.customReasonTextEdit = nil
			arg_5_0.okbutton = nil
			arg_5_0.closebutton = nil

			if arg_5_0.reasonradiogroup then
				arg_5_0.reasonradiogroup:destroy()

				arg_5_0.reasonradiogroup = nil
			end

			if arg_5_0.timeradiogroup then
				arg_5_0.timeradiogroup:destroy()

				arg_5_0.timeradiogroup = nil
			end

			if arg_5_0.broadcastgroup then
				arg_5_0.broadcastgroup:destroy()

				arg_5_0.broadcastgroup = nil
			end

			arg_5_0.window:destroy()

			arg_5_0.window = nil
		end
	end,
	hide = function(arg_6_0)
		g_client.setInputLockWidget(nil)

		if arg_6_0.overlay then
			g_effects.fadeOut(arg_6_0.overlay, 200, 0, false)
			scheduleEvent(function()
				if arg_6_0.overlay then
					arg_6_0.overlay:destroy()

					arg_6_0.overlay = nil
				end
			end, 200)
		end

		if arg_6_0.window then
			g_effects.fadeOut(arg_6_0.window, 200, 0, true)
		end
	end,
	show = function(arg_8_0)
		if arg_8_0.window then
			if not arg_8_0.overlay then
				arg_8_0.overlay = g_ui.createWidget("ROverlay", g_ui.getRootWidget())
			end

			arg_8_0.overlay:setOpacity(0)
			arg_8_0.overlay:show()
			arg_8_0.overlay:raise()
			g_effects.fadeIn(arg_8_0.overlay, 200)
			arg_8_0.window:setOpacity(0)
			arg_8_0.window:show()
			arg_8_0.window:raise()
			arg_8_0.window:focus()
			g_effects.fadeIn(arg_8_0.window, 200)
			g_client.setInputLockWidget(arg_8_0.window)
			arg_8_0.reasonradiogroup:selectWidget(arg_8_0.window:recursiveGetChildById("reason_1"))
			arg_8_0.timeradiogroup:selectWidget(arg_8_0.window:recursiveGetChildById("lifetimeCheckbox"))
			arg_8_0.broadcastgroup:selectWidget(arg_8_0.window:recursiveGetChildById("yes"))
			arg_8_0.timeDayTextEdit:setText("")
			arg_8_0.customReasonTextEdit:setText("")
			arg_8_0.okbutton:setEnabled(false)

			arg_8_0.targetPlayer = nil

			checkBanButton()
		end
	end
}
local var_0_2 = {
	broadcast = true,
	reason = "Regra 2B",
	create = function(arg_9_0)
		if arg_9_0.window then
			return
		end

		arg_9_0.window = g_ui.createWidget("WarningWindow", g_ui.getRootWidget())

		arg_9_0.window:hide()

		arg_9_0.reasonradiogroup = UIRadioGroup.create()
		arg_9_0.reasonradiogroup.onSelectionChange = warningReasonSelectionChange

		arg_9_0.reasonradiogroup:addWidget(arg_9_0.window:recursiveGetChildById("reason_1"))
		arg_9_0.reasonradiogroup:addWidget(arg_9_0.window:recursiveGetChildById("reason_2"))
		arg_9_0.reasonradiogroup:addWidget(arg_9_0.window:recursiveGetChildById("reason_3"))
		arg_9_0.reasonradiogroup:addWidget(arg_9_0.window:recursiveGetChildById("reason_4"))
		arg_9_0.reasonradiogroup:addWidget(arg_9_0.window:recursiveGetChildById("reason_5"))
		arg_9_0.reasonradiogroup:selectWidget(arg_9_0.window:recursiveGetChildById("reason_1"))

		arg_9_0.broadcastgroup = UIRadioGroup.create()

		arg_9_0.broadcastgroup:addWidget(arg_9_0.window:recursiveGetChildById("yes"))
		arg_9_0.broadcastgroup:addWidget(arg_9_0.window:recursiveGetChildById("no"))
		arg_9_0.broadcastgroup:selectWidget(arg_9_0.window:recursiveGetChildById("yes"))

		function arg_9_0.broadcastgroup.onSelectionChange(arg_10_0, arg_10_1, arg_10_2)
			arg_9_0.broadcast = arg_10_1 and arg_10_1:getId() == "yes"
		end

		arg_9_0.customReasonTextEdit = arg_9_0.window:recursiveGetChildById("customReason")
		arg_9_0.customReasonTextEdit.onTextChange = checkCustomWarningReason
		arg_9_0.okbutton = arg_9_0.window:recursiveGetChildById("banbutton")
		arg_9_0.closebutton = arg_9_0.window:recursiveGetChildById("cancel")

		function arg_9_0.closebutton.onClick()
			arg_9_0:hide()
		end

		function arg_9_0.okbutton.onClick()
			if not arg_9_0.targetPlayer then
				return
			end

			g_game.doThing(false)
			g_game.talk("/internalwarning " .. arg_9_0.targetPlayer .. "," .. arg_9_0.reason .. "," .. (arg_9_0.broadcast and "1" or "0"))
			g_game.doThing(true)
			arg_9_0:hide()
		end
	end,
	destroy = function(arg_13_0)
		if arg_13_0.overlay then
			arg_13_0.overlay:destroy()

			arg_13_0.overlay = nil
		end

		if arg_13_0.window then
			arg_13_0.customReasonTextEdit = nil
			arg_13_0.okbutton = nil
			arg_13_0.closebutton = nil

			if arg_13_0.reasonradiogroup then
				arg_13_0.reasonradiogroup:destroy()

				arg_13_0.reasonradiogroup = nil
			end

			if arg_13_0.broadcastgroup then
				arg_13_0.broadcastgroup:destroy()

				arg_13_0.broadcastgroup = nil
			end

			arg_13_0.window:destroy()

			arg_13_0.window = nil
		end
	end,
	hide = function(arg_14_0)
		g_client.setInputLockWidget(nil)

		if arg_14_0.overlay then
			g_effects.fadeOut(arg_14_0.overlay, 200, 0, false)
			scheduleEvent(function()
				if arg_14_0.overlay then
					arg_14_0.overlay:destroy()

					arg_14_0.overlay = nil
				end
			end, 200)
		end

		if arg_14_0.window then
			g_effects.fadeOut(arg_14_0.window, 200, 0, true)
		end
	end,
	show = function(arg_16_0)
		if arg_16_0.window then
			if not arg_16_0.overlay then
				arg_16_0.overlay = g_ui.createWidget("ROverlay", g_ui.getRootWidget())
			end

			arg_16_0.overlay:setOpacity(0)
			arg_16_0.overlay:show()
			arg_16_0.overlay:raise()
			g_effects.fadeIn(arg_16_0.overlay, 200)
			arg_16_0.window:show()
			arg_16_0.window:raise()
			arg_16_0.window:focus()
			g_client.setInputLockWidget(arg_16_0.window)
			arg_16_0.reasonradiogroup:selectWidget(arg_16_0.window:recursiveGetChildById("reason_1"))
			arg_16_0.broadcastgroup:selectWidget(arg_16_0.window:recursiveGetChildById("yes"))
			arg_16_0.customReasonTextEdit:setText("")
			arg_16_0.okbutton:setEnabled(false)

			arg_16_0.targetPlayer = nil

			checkWarningButton()
		end
	end
}

if not GameMasterOptions then
	GameMasterOptions = {}
end

function hide()
	var_0_1:hide()
	var_0_2:hide()
end

function init()
	connect(g_game, {
		onGameStart = onStartGame,
		onGameEnd = onGameEnd,
		onViewFloor = onViewFloor,
		onGotoPlayer = onGotoPlayer,
		onOpenBanWindow = onOpenBanWindow,
		onOpenWarningWindow = onOpenWarningWindow
	})
	connect(LocalPlayer, {
		onPositionChange = onPlayerPositionChange
	})
	var_0_1:create()
	var_0_2:create()
end

function terminate()
	disconnect(g_game, {
		onGameStart = onStartGame,
		onGameEnd = onGameEnd,
		onViewFloor = onViewFloor,
		onGotoPlayer = onGotoPlayer,
		onOpenBanWindow = onOpenBanWindow,
		onOpenWarningWindow = onOpenWarningWindow
	})
	disconnect(LocalPlayer, {
		onPositionChange = onPlayerPositionChange
	})
	var_0_1:destroy()
	var_0_2:destroy()
end

function onGameEnd()
	if var_0_1.window and var_0_1.window:isVisible() then
		var_0_1:hide()
	end

	if var_0_2.window and var_0_2.window:isVisible() then
		var_0_2:hide()
	end
end

function onStartGame()
	if var_0_1.window and var_0_1.window:isVisible() then
		var_0_1:hide()
	end

	if var_0_2.window and var_0_2.window:isVisible() then
		var_0_2:hide()
	end

	var_0_0 = 7

	local var_21_0 = g_game.getLocalPlayer()

	if var_21_0 and var_21_0:getPosition() then
		var_0_0 = var_21_0:getPosition().z
	end

	if GameMasterOptions.targetName then
		local var_21_1 = GameMasterOptions.targetName
		local var_21_2 = GameMasterOptions.type

		scheduleEvent(function()
			ExecuteGoto(var_21_1, var_21_2)
		end, 1000)

		GameMasterOptions.targetName = nil
		GameMasterOptions.type = nil
	end

	GameMasterOptions = {}
end

function onPlayerPositionChange(arg_23_0, arg_23_1, arg_23_2)
	var_0_0 = arg_23_0:getPosition().z

	m_interface.getMapPanel():unlockVisibleFloor()
end

function onViewFloor(arg_24_0)
	if not arg_24_0 then
		var_0_0 = var_0_0 + 1

		m_interface.getMapPanel():lockVisibleFloor(var_0_0)
	else
		var_0_0 = var_0_0 - 1

		m_interface.getMapPanel():lockVisibleFloor(var_0_0)
	end
end

function onGotoPlayer(arg_25_0, arg_25_1, arg_25_2)
	GameMasterOptions.targetName = arg_25_0
	GameMasterOptions.type = arg_25_2

	modules.client_login.SetLoginOption(arg_25_1)
end

function ExecuteGoto(arg_26_0, arg_26_1)
	g_game.doThing(false)

	if arg_26_1 == 0 then
		g_game.talk("/goto " .. arg_26_0)
	elseif arg_26_1 == 1 then
		g_game.talk("/spy " .. arg_26_0)
	end

	g_game.doThing(true)
end

function banReasonSelectionChange(arg_27_0, arg_27_1, arg_27_2)
	if var_0_1.customReasonTextEdit then
		var_0_1.customReasonTextEdit:setEnabled(arg_27_1 and arg_27_1:getId() == "reason_5")
	end

	if arg_27_1 and arg_27_1:getId() ~= "reason_5" then
		var_0_1.reason = arg_27_1:getText()
	else
		var_0_1.reason = var_0_1.customReasonTextEdit:getText()
	end

	checkBanButton()
end

function banTimeSelectionChange(arg_28_0, arg_28_1, arg_28_2)
	if var_0_1.timeDayTextEdit then
		var_0_1.timeDayTextEdit:setEnabled(arg_28_1 and arg_28_1:getId() == "settimeHidden")
	end

	if arg_28_1 and arg_28_1:getId() ~= "settimeHidden" then
		var_0_1.time = -1

		var_0_1.timeDayTextEdit:setText("")
	else
		local var_28_0 = tonumber(var_0_1.timeDayTextEdit:getText())

		if var_28_0 then
			var_0_1.time = var_28_0
		else
			var_0_1.time = 0
		end
	end

	checkBanButton()
end

function checkCustomReason()
	if var_0_1.customReasonTextEdit and var_0_1.customReasonTextEdit:getText() ~= "" then
		var_0_1.reason = var_0_1.customReasonTextEdit:getText()
	end

	checkBanButton()
end

function checkCustomWarningReason()
	if var_0_2.customReasonTextEdit then
		var_0_2.reason = var_0_2.customReasonTextEdit:getText()
	end

	checkWarningButton()
end

function checkTimeDay()
	if var_0_1.timeDayTextEdit and var_0_1.timeDayTextEdit:getText() ~= "" then
		local var_31_0 = tonumber(var_0_1.timeDayTextEdit:getText())

		if var_31_0 then
			var_0_1.time = var_31_0
		end
	end

	checkBanButton()
end

function checkBanButton()
	if not var_0_1.okbutton then
		return
	end

	local var_32_0 = false

	if var_0_1.reason ~= "" and var_0_1.time ~= 0 then
		var_32_0 = true
	end

	var_0_1.okbutton:setEnabled(var_32_0)
end

function onOpenBanWindow(arg_33_0)
	if not arg_33_0 then
		return
	end

	if var_0_1.window then
		var_0_1:show()

		var_0_1.targetPlayer = arg_33_0
	end
end

function onOpenWarningWindow(arg_34_0)
	if not arg_34_0 then
		return
	end

	if var_0_2.window then
		var_0_2:show()

		var_0_2.targetPlayer = arg_34_0
	end
end

function checkWarningButton()
	if not var_0_2.okbutton then
		return
	end

	local var_35_0 = false

	if var_0_2.reason ~= "" then
		var_35_0 = true
	end

	var_0_2.okbutton:setEnabled(var_35_0)
end

function warningReasonSelectionChange(arg_36_0, arg_36_1, arg_36_2)
	if var_0_2.customReasonTextEdit then
		var_0_2.customReasonTextEdit:setEnabled(arg_36_1 and arg_36_1:getId() == "reason_5")
	end

	if arg_36_1 and arg_36_1:getId() ~= "reason_5" then
		var_0_2.reason = arg_36_1:getText()
	else
		var_0_2.reason = var_0_2.customReasonTextEdit:getText()
	end

	checkWarningButton()
end
