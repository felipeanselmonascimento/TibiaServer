local var_0_0 = {}
local var_0_1 = {}
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7
local var_0_8 = false
local var_0_9
local var_0_10 = {}
local var_0_11 = {
	cooldown = 0,
	max = 0
}
local var_0_12 = {}
local var_0_13 = {}
local var_0_14 = {}
local var_0_15 = {}
local var_0_16 = {}
local var_0_17 = {}
local var_0_18 = {}
local var_0_19 = {}
local var_0_20
local var_0_21
local var_0_22 = {}
local var_0_23 = false
local var_0_24

function getGrabberWidget()
	return var_0_4
end

function getRootPanel()
	return var_0_5
end

function getButtonCache(arg_3_0)
	if not arg_3_0 then
		return {
			equipmentPresetIcon = "",
			itemId = 0,
			buttonIndex = 0,
			isDragging = false,
			nextDownKey = 0,
			lastClick = 0,
			upgradeTier = 0,
			actionType = 0,
			spellCastType = 0,
			sendAutomatic = false,
			param = "",
			spellID = 0,
			isPassive = false,
			isRuneSpell = false,
			isSpell = false,
			cooldownTime = 0,
			equipmentPreset = {},
			multiActions = {}
		}
	end

	if not arg_3_0.cache then
		arg_3_0.cache = {
			equipmentPresetIcon = "",
			itemId = 0,
			buttonIndex = 0,
			isDragging = false,
			nextDownKey = 0,
			lastClick = 0,
			upgradeTier = 0,
			actionType = 0,
			spellCastType = 0,
			sendAutomatic = false,
			param = "",
			spellID = 0,
			isPassive = false,
			isRuneSpell = false,
			isSpell = false,
			cooldownTime = 0,
			equipmentPreset = {},
			multiActions = {}
		}
	end

	return arg_3_0.cache
end

function getSmartCast(arg_4_0)
	if smartList[arg_4_0] then
		return smartList[arg_4_0]
	end

	for iter_4_0, iter_4_1 in pairs(smartList) do
		if arg_4_0 == iter_4_1 then
			return iter_4_0
		end
	end
end

function getInactiveSmartCast(arg_5_0)
	for iter_5_0, iter_5_1 in pairs(smartList) do
		if arg_5_0 == iter_5_1 then
			return iter_5_0
		end
	end
end

function getActiveSmartCast(arg_6_0)
	return smartList[arg_6_0]
end

local var_0_25 = {
	Use = 6,
	Equip = 5,
	SelectUseTarget = 4,
	SmartCast = 3,
	UseOnTarget = 2,
	UseOnYourself = 1,
	equipmentPreset = 9,
	passiveAbility = 8,
	chatText = 7
}
local var_0_26 = {
	"Use %s on Yourself",
	"Use %s on Attack Target",
	"Smart press %s",
	"Use %s with Crosshair",
	"%s %s",
	"Use %s"
}

function init()
	connect(LocalPlayer, {
		onManaChange = onManaChangeThrottled,
		onSoulChange = onUpdateActionBarStatus,
		onLevelChange = onUpdateLevel,
		onSpellsChange = onSpellsChange,
		onInstanceChange = onUpdateActionBarStatus
	})
	connect(g_game, {
		onGameEnd = offline,
		onItemInfo = onHotkeyItems,
		onGameStart = online,
		onPassiveData = onPassiveData,
		onSpellCooldown = onSpellCooldown,
		onMultiUseCooldown = onMultiUseCooldown,
		onSpellModification = onSpellModification,
		onReleaseActionKeys = onReleaseActionKeys,
		onSpellGroupCooldown = onSpellGroupCooldown,
		updateInventoryItems = updateInventoryItems,
		onEquipmentPresetCooldown = onEquipmentPresetCooldown,
		onReleaseDraggingActionBar = onReleaseDraggingActionBar
	})

	if g_game.isOnline() then
		online()
	end

	onCreateActionBars()

	var_0_5 = m_interface.getRootPanel()
	var_0_4 = g_ui.createWidget("UIWidget")

	var_0_4:setVisible(false)
	var_0_4:setFocusable(false)

	var_0_4.onMouseRelease = onDropActionButton
	var_0_9 = rootWidget:recursiveGetChildById("TNpcModalWindow")
end

function terminate()
	if var_0_24 then
		removeEvent(var_0_24)

		var_0_24 = nil
	end

	var_0_23 = false

	disconnect(LocalPlayer, {
		onManaChange = onManaChangeThrottled,
		onSoulChange = onUpdateActionBarStatus,
		onLevelChange = onUpdateLevel,
		onSpellsChange = onSpellsChange,
		onInstanceChange = onUpdateActionBarStatus
	})
	disconnect(g_game, {
		onGameEnd = offline,
		onItemInfo = onHotkeyItems,
		onGameStart = online,
		onPassiveData = onPassiveData,
		onSpellCooldown = onSpellCooldown,
		onMultiUseCooldown = onMultiUseCooldown,
		onSpellModification = onSpellModification,
		onReleaseActionKeys = onReleaseActionKeys,
		onSpellGroupCooldown = onSpellGroupCooldown,
		updateInventoryItems = updateInventoryItems,
		onEquipmentPresetCooldown = onEquipmentPresetCooldown,
		onReleaseDraggingActionBar = onReleaseDraggingActionBar
	})

	var_0_0 = {}

	if var_0_9 then
		var_0_9 = nil
	end
end

local var_0_27

local function var_0_28()
	if not var_0_6 then
		var_0_6 = g_game.getLocalPlayer()
	end

	if not var_0_6 then
		return
	end

	for iter_9_0, iter_9_1 in pairs(var_0_1) do
		for iter_9_2, iter_9_3 in pairs(iter_9_1.tabBar:getChildren()) do
			local var_9_0 = iter_9_3.cache

			if var_9_0 and var_9_0.isSpell and var_9_0.spellData then
				local var_9_1 = iter_9_3:recursiveGetChildById("activeSpell")

				if var_9_1 then
					var_9_1:setVisible(var_0_6:isInstanceActive(var_9_0.spellData.id))
				end
			end
		end
	end
end

function online()
	var_0_9 = rootWidget:recursiveGetChildById("TNpcModalWindow")
	var_0_21 = nil
	var_0_20 = nil
	var_0_17 = {}
	var_0_22 = {}
	var_0_6 = g_game.getLocalPlayer()
	var_0_10 = {}
	var_0_16 = {}
	var_0_23 = false

	if var_0_24 then
		removeEvent(var_0_24)

		var_0_24 = nil
	end

	modules.game_console.setChatState(Options.isChatOnEnabled)

	for iter_10_0 = 1, #var_0_0 do
		setupActionBar(iter_10_0)
	end

	scheduleEvent(function()
		updateActionBar()
		onUpdateActionBarStatus()
		updateActionPassive()
		updateVisibleWidgets()

		var_0_8 = true
	end, 300)

	if var_0_27 then
		removeEvent(var_0_27)
	end

	var_0_27 = cycleEvent(var_0_28, 500)
end

function offline()
	if var_0_27 then
		removeEvent(var_0_27)

		var_0_27 = nil
	end

	for iter_12_0, iter_12_1 in pairs(var_0_1) do
		unbindActionBarEvent(iter_12_1)
	end

	var_0_10 = {}
	var_0_22 = {}

	if var_0_2 then
		var_0_2:destroy()

		var_0_2 = nil
	end

	offLineEvents()
end

function onCreateActionBars()
	local var_13_0 = m_interface.gameMapPanel

	if not var_13_0 then
		return true
	end

	if #var_0_0 == 0 then
		createActionBars()
	end

	local var_13_1 = {
		41,
		80,
		119
	}
	local var_13_2 = 2

	for iter_13_0 = 1, #var_0_0 do
		local var_13_3 = var_0_0[iter_13_0]
		local var_13_4 = Options.actionBar[iter_13_0].isVisible

		-- celular: barras 2 e 3 (as outras de baixo) nunca aparecem
		if g_app.isMobile() and (iter_13_0 == 2 or iter_13_0 == 3) then
			var_13_4 = false
		end

		var_13_3:setOn(var_13_4)
		setupActionBar(iter_13_0)

		if not var_13_4 then
			-- block empty
		else
			table.insert(var_0_1, var_13_3)

			local var_13_5 = true

			for iter_13_1 = 1, iter_13_0 - 1 do
				if not g_settings.getBoolean("actionbar" .. iter_13_1, false) then
					var_13_5 = false

					break
				end
			end

			if var_13_5 then
				var_13_2 = var_13_1[iter_13_0]
			end
		end
	end

	resizeLockButtons()
	var_13_0:setMarginBottom(var_13_2)
end

function createActionBars()
	local var_14_0 = m_interface.getBottomActionPanel()
	local var_14_1 = m_interface.getLeftActionPanel()
	local var_14_2 = m_interface.getRightActionPanel()

	for iter_14_0 = 1, 9 do
		local var_14_3
		local var_14_4
		local var_14_5
		local var_14_6
		local var_14_7

		if iter_14_0 == 1 and g_app.isMobile() then
			-- celular: a barra 1 (a mesma configuracao/hotkeys da barra de baixo do
			-- desktop) desenha VERTICAL no painel colado a gaveta direita; embaixo
			-- nao fica barra nenhuma (gameBottomActionPanel oculto no $mobile)
			var_14_3 = var_14_2
			var_14_4 = 1
			var_14_5 = "sideactionbar"
			var_14_7 = true
		elseif iter_14_0 <= 3 then
			var_14_3 = var_14_0
			-- (no celular a barra 1 nao esta' neste painel: as outras descem um indice)
			var_14_4 = g_app.isMobile() and iter_14_0 - 1 or iter_14_0
			var_14_5 = "actionbar"
			var_14_7 = false
		elseif iter_14_0 <= 6 then
			var_14_3 = var_14_1
			var_14_4 = iter_14_0 - 3
			var_14_5 = "sideactionbar"
			var_14_7 = true
		else
			var_14_3 = var_14_2
			var_14_4 = iter_14_0 - 6
			var_14_5 = "sideactionbar"
			var_14_7 = true
		end

		var_0_0[iter_14_0] = g_ui.loadUI(var_14_5, var_14_3)

		var_0_0[iter_14_0]:setId("actionbar." .. iter_14_0)

		var_0_0[iter_14_0].n = iter_14_0
		var_0_0[iter_14_0].isVertical = var_14_7

		var_14_3:moveChildToIndex(var_0_0[iter_14_0], var_14_4)
	end
end

function resizeLockButtons()
	local var_15_0 = m_interface.getRightLockPanel()
	local var_15_1 = getActiveRightBars()

	var_15_0:setVisible(true)
	var_15_0:setIcon(Options.clientOptions.actionBarRightLocked and "/images/game/actionbar/locked" or "/images/game/actionbar/unlocked")

	if var_15_1 >= 1 and var_15_1 <= 3 then
		var_15_0:setWidth(35 + (var_15_1 - 1) * 36 - 1)
		var_15_0:getParent():setWidth(36 + (var_15_1 - 1) * 36 + 1)
	else
		var_15_0:setWidth(0)
		var_15_0:getParent():setWidth(0)
		var_15_0:setVisible(false)
	end

	local var_15_2 = m_interface.getBottomLockPanel()
	local var_15_3 = getActiveBottomBars()

	var_15_2:setVisible(true)
	var_15_2:setIcon(Options.clientOptions.actionBarBottomLocked and "/images/game/actionbar/locked" or "/images/game/actionbar/unlocked")

	if var_15_3 >= 1 and var_15_3 <= 3 then
		var_15_2:setHeight(34 + (var_15_3 - 1) * 36)
	else
		var_15_2:setHeight(0)
		var_15_2:setVisible(false)
	end

	local var_15_4 = m_interface.getLeftLockPanel()
	local var_15_5 = getActiveLeftBars()

	var_15_4:setVisible(true)
	var_15_4:setIcon(Options.clientOptions.actionBarLeftLocked and "/images/game/actionbar/locked" or "/images/game/actionbar/unlocked")

	if var_15_5 >= 1 and var_15_5 <= 3 then
		var_15_4:setWidth(35 + (var_15_5 - 1) * 36 - 1)
		var_15_4:getParent():setWidth(36 + (var_15_5 - 1) * 36 + 1)
	else
		var_15_4:setWidth(0)
		var_15_4:getParent():setWidth(0)
		var_15_4:setVisible(false)
	end
end

function setupActionBar(arg_16_0)
	local var_16_0 = var_0_0[arg_16_0]
	local var_16_1 = var_16_0:isVisible()
	local var_16_2 = Options.actionBar[arg_16_0].isLocked

	var_16_0.tabBar.onMouseWheel = nil
	var_16_0.locked = var_16_2

	local var_16_3 = {}

	for iter_16_0 = 1, 50 do
		local var_16_4 = arg_16_0 < 4 and "ActionButton" or "SideActionButton"
		local var_16_5 = var_16_0.tabBar:getChildById(arg_16_0 .. "." .. iter_16_0)

		if not var_16_5 then
			var_16_5 = g_ui.createWidget(var_16_4, var_16_0.tabBar)

			var_16_5:setId(arg_16_0 .. "." .. iter_16_0)
		end

		resetButtonCache(var_16_5)

		if g_game.isOnline() then
			updateButton(var_16_5)
		end

		if var_16_5.cooldown then
			var_16_5.cooldown:stop()
		end

		if var_16_5.item and var_16_5.item:getItemId() > 100 then
			table.insert(var_16_3, var_16_5.item:getItem())
		end
	end

	scheduleEvent(function()
		g_game.doThing(false)
		g_game.requestHotkeyItems(var_16_3)
		g_game.doThing(true)
	end, 100)
end

function resetButtonCache(arg_18_0)
	if arg_18_0.cache and arg_18_0.cache.itemId > 0 then
		local var_18_0 = var_0_17[arg_18_0.cache.itemId]

		if var_18_0 then
			for iter_18_0, iter_18_1 in pairs(var_18_0) do
				if arg_18_0 == iter_18_1 then
					table.remove(var_18_0, iter_18_0)
				end
			end
		end
	end

	if arg_18_0.item then
		arg_18_0.item:setItemId(0)
		arg_18_0.item:setOn(false)
		arg_18_0.item:setChecked(false)
		arg_18_0.item:setDraggable(false)

		if arg_18_0.item.gray then
			arg_18_0.item.gray:setVisible(false)
		end

		if arg_18_0.item.text then
			arg_18_0.item.text.gray:setVisible(false)
			arg_18_0.item.text:setImageSource("")
			arg_18_0.item.text:setText("")
		end
	end

	if arg_18_0.hotkeyLabel then
		arg_18_0.hotkeyLabel:setText("")
	end

	if arg_18_0.parameterText then
		arg_18_0.parameterText:setText("")
	end

	if arg_18_0.cooldown then
		arg_18_0.cooldown:setPercent(100)
		arg_18_0.cooldown:setText("")
	end

	if arg_18_0.cache and arg_18_0.cache.removeCooldownEvent then
		removeEvent(arg_18_0.cache.removeCooldownEvent)
	end

	arg_18_0.cache = {
		equipmentPresetIcon = "",
		itemId = 0,
		buttonIndex = 0,
		isDragging = false,
		nextDownKey = 0,
		lastClick = 0,
		upgradeTier = 0,
		actionType = 0,
		spellCastType = 0,
		sendAutomatic = false,
		param = "",
		spellID = 0,
		isPassive = false,
		isRuneSpell = false,
		isSpell = false,
		cooldownTime = 0,
		equipmentPreset = {},
		multiActions = {
			{},
			{},
			{}
		}
	}
end

function onDropActionButton(arg_19_0, arg_19_1, arg_19_2)
	if not g_ui.isMouseGrabbed() then
		return
	end

	g_mouse.updateGrabber(arg_19_0, "target")
	g_mouse.popCursor("target")
	arg_19_0:ungrabMouse()
end

function onMultiUseCooldown(arg_20_0)
	updateActionBar(arg_20_0)
end

function onSpellCooldown(arg_21_0, arg_21_1)
	if not m_settings.getOption("graphicalCooldown") and not m_settings.getOption("cooldownSecond") then
		return
	end

	local var_21_0 = Spells.isRuneSpell(arg_21_0)

	var_0_14[arg_21_0] = {
		exhaustion = arg_21_1,
		startTime = g_clock.millis()
	}

	local var_21_1 = {}

	for iter_21_0, iter_21_1 in pairs(var_0_1) do
		for iter_21_2, iter_21_3 in pairs(iter_21_1.tabBar:getChildren()) do
			local var_21_2 = getButtonCache(iter_21_3)

			if not table.empty(var_21_2.multiActions) then
				for iter_21_4, iter_21_5 in pairs(var_21_2.multiActions) do
					if iter_21_5.chatText then
						local var_21_3, var_21_4 = Spells.getSpellDataByParamWords(iter_21_5.chatText:lower())

						if var_21_3 and var_21_3.id == arg_21_0 then
							table.insert(var_21_1, iter_21_3)

							local var_21_5 = iter_21_3:getId()

							if not var_0_19[var_21_5] then
								var_0_19[var_21_5] = {}
							end

							local var_21_6 = "spell_" .. arg_21_0

							if var_0_19[var_21_5][var_21_6] then
								removeEvent(var_0_19[var_21_5][var_21_6])
							end

							local var_21_7 = scheduleEvent(function()
								updateMultiButtonState(iter_21_3)

								if var_0_19[var_21_5] and var_0_19[var_21_5][var_21_6] then
									var_0_19[var_21_5][var_21_6] = nil
								end
							end, arg_21_1 + 100)

							var_0_19[var_21_5][var_21_6] = var_21_7

							break
						end
					elseif iter_21_5.useObject then
						local var_21_8 = Spells.getRuneSpellByItem(iter_21_5.useObject)

						if var_21_8 and var_21_8.id == arg_21_0 then
							table.insert(var_21_1, iter_21_3)

							local var_21_9 = iter_21_3:getId()

							if not var_0_19[var_21_9] then
								var_0_19[var_21_9] = {}
							end

							local var_21_10 = "rune_" .. arg_21_0

							if var_0_19[var_21_9][var_21_10] then
								removeEvent(var_0_19[var_21_9][var_21_10])
							end

							local var_21_11 = scheduleEvent(function()
								updateMultiButtonState(iter_21_3)

								if var_0_19[var_21_9] and var_0_19[var_21_9][var_21_10] then
									var_0_19[var_21_9][var_21_10] = nil
								end
							end, arg_21_1 + 100)

							var_0_19[var_21_9][var_21_10] = var_21_11

							break
						end
					end
				end
			end

			if not var_21_2.isSpell and not var_21_2.isRuneSpell then
				-- block empty
			elseif var_21_2.isRuneSpell and not var_21_0 then
				-- block empty
			elseif not var_21_2.isRuneSpell and var_21_2.spellID ~= arg_21_0 then
				-- block empty
			elseif var_21_2.cooldownEvent ~= nil and arg_21_1 < iter_21_3.cooldown:getTimeElapsed() then
				-- block empty
			else
				updateCooldown(iter_21_3, arg_21_1)

				if var_21_2.removeCooldownEvent then
					removeEvent(iter_21_3.cache.removeCooldownEvent)
				end

				iter_21_3.cache.removeCooldownEvent = scheduleEvent(function()
					modules.game_actionbar.removeCooldown(iter_21_3)
				end, arg_21_1)
			end
		end
	end

	scheduleEvent(function()
		for iter_25_0, iter_25_1 in pairs(var_21_1) do
			updateMultiButtonState(iter_25_1, true)
		end
	end, 50)
end

function onSpellGroupCooldown(arg_26_0, arg_26_1)
	if not m_settings.getOption("graphicalCooldown") and not m_settings.getOption("cooldownSecond") then
		return
	end

	var_0_15[arg_26_0] = {
		exhaustion = arg_26_1,
		startTime = g_clock.millis()
	}

	local var_26_0 = {}

	for iter_26_0, iter_26_1 in pairs(var_0_1) do
		for iter_26_2, iter_26_3 in pairs(iter_26_1.tabBar:getChildren()) do
			local var_26_1 = getButtonCache(iter_26_3)

			if not table.empty(var_26_1.multiActions) then
				for iter_26_4, iter_26_5 in pairs(var_26_1.multiActions) do
					if iter_26_5.chatText then
						local var_26_2, var_26_3 = Spells.getSpellDataByParamWords(iter_26_5.chatText:lower())

						if var_26_2 and Spells.getCooldownByGroup(var_26_2, arg_26_0) then
							table.insert(var_26_0, iter_26_3)

							break
						end
					elseif iter_26_5.useObject then
						local var_26_4 = Spells.getRuneSpellByItem(iter_26_5.useObject)

						if var_26_4 and Spells.getCooldownByGroup(var_26_4, arg_26_0) then
							table.insert(var_26_0, iter_26_3)

							break
						end
					end
				end
			end

			if var_26_1.isRuneSpell or not var_26_1.spellData then
				-- block empty
			else
				local var_26_5 = var_26_1.spellData.group

				if (type(var_26_5) == "number" and var_26_5 == arg_26_0 or type(var_26_5) == "table" and var_26_5[arg_26_0] ~= nil) and arg_26_1 > iter_26_3.cooldown:getDuration() - iter_26_3.cooldown:getTimeElapsed() then
					updateCooldown(iter_26_3, arg_26_1)
					removeEvent(iter_26_3.cache.removeCooldownEvent)

					iter_26_3.cache.removeCooldownEvent = scheduleEvent(function()
						modules.game_actionbar.removeCooldown(iter_26_3)
					end, arg_26_1)
				end
			end
		end
	end

	scheduleEvent(function()
		for iter_28_0, iter_28_1 in pairs(var_26_0) do
			updateMultiButtonState(iter_28_1, true)
		end
	end, 50)
end

function onEquipmentPresetCooldown(arg_29_0)
	for iter_29_0, iter_29_1 in pairs(var_0_1) do
		for iter_29_2, iter_29_3 in pairs(iter_29_1.tabBar:getChildren()) do
			local var_29_0 = getButtonCache(iter_29_3)

			if string.empty(var_29_0.equipmentPresetIcon) then
				-- block empty
			else
				updateCooldown(iter_29_3, arg_29_0)
				removeEvent(iter_29_3.cache.removeCooldownEvent)

				iter_29_3.cache.removeCooldownEvent = scheduleEvent(function()
					modules.game_actionbar.removeCooldown(iter_29_3)
				end, arg_29_0)
			end
		end
	end
end

function onPassiveData(arg_31_0, arg_31_1, arg_31_2)
	var_0_11 = {
		cooldown = arg_31_0,
		max = arg_31_1
	}

	updateActionPassive()
end

function onSpellsChange(arg_32_0, arg_32_1)
	var_0_13 = {}

	for iter_32_0, iter_32_1 in pairs(arg_32_1) do
		local var_32_0 = Spells.getSpellByClientId(iter_32_1)

		if var_32_0 then
			var_0_13[tostring(iter_32_1)] = var_32_0
		end
	end
end

function onSpellModification(arg_33_0)
	var_0_12 = {}

	for iter_33_0, iter_33_1 in pairs(arg_33_0) do
		var_0_12[tostring(iter_33_1[1])] = {
			type = iter_33_1[2],
			value = iter_33_1[3]
		}
	end

	onUpdateActionBarStatus()
end

function getActiveBottomBars()
	if #var_0_0 == 0 then
		return 0
	end

	local var_34_0 = 0

	for iter_34_0 = 1, 3 do
		if Options.actionBar[iter_34_0].isVisible then
			var_34_0 = var_34_0 + 1
		end
	end

	return var_34_0
end

function getActiveRightBars()
	if #var_0_0 == 0 then
		return 0
	end

	local var_35_0 = 0

	for iter_35_0 = 7, 9 do
		if Options.actionBar[iter_35_0].isVisible then
			var_35_0 = var_35_0 + 1
		end
	end

	return var_35_0
end

function getActiveLeftBars()
	if #var_0_0 == 0 then
		return 0
	end

	local var_36_0 = 0

	for iter_36_0 = 4, 6 do
		if Options.actionBar[iter_36_0].isVisible then
			var_36_0 = var_36_0 + 1
		end
	end

	return var_36_0
end

function onHotkeyItems(arg_37_0)
	for iter_37_0, iter_37_1 in pairs(arg_37_0) do
		table.insert(var_0_10, iter_37_1)
	end

	for iter_37_2, iter_37_3 in pairs(var_0_1) do
		for iter_37_4, iter_37_5 in pairs(iter_37_3.tabBar:getChildren()) do
			if iter_37_5.item:getItemId() < 100 then
				-- block empty
			else
				setupButtonTooltip(iter_37_5, false)
			end
		end
	end
end

function updateInventoryItems(arg_38_0)
	if not arg_38_0 then
		return
	end

	local var_38_0 = {}

	for iter_38_0, iter_38_1 in pairs(arg_38_0) do
		local var_38_1 = var_0_22[iter_38_0]

		if not var_38_1 then
			var_38_0[iter_38_0] = true
		else
			for iter_38_2, iter_38_3 in pairs(iter_38_1) do
				if var_38_1[iter_38_2] ~= iter_38_3 then
					var_38_0[iter_38_0] = true

					break
				end
			end

			if not var_38_0[iter_38_0] then
				for iter_38_4, iter_38_5 in pairs(var_38_1) do
					if not iter_38_1[iter_38_4] then
						var_38_0[iter_38_0] = true

						break
					end
				end
			end
		end
	end

	for iter_38_6, iter_38_7 in pairs(var_0_22) do
		if not arg_38_0[iter_38_6] then
			var_38_0[iter_38_6] = true
		end
	end

	local var_38_2 = 0

	for iter_38_8, iter_38_9 in pairs(var_38_0) do
		local var_38_3 = var_0_17[iter_38_8]

		if var_38_3 then
			for iter_38_10, iter_38_11 in pairs(var_38_3) do
				updateButtonState(iter_38_11)

				var_38_2 = var_38_2 + 1
			end
		end

		local var_38_4 = getSmartCast(iter_38_8)

		if var_38_4 and var_38_4 ~= iter_38_8 then
			local var_38_5 = var_0_17[var_38_4]

			if var_38_5 then
				for iter_38_12, iter_38_13 in pairs(var_38_5) do
					updateButtonState(iter_38_13)

					var_38_2 = var_38_2 + 1
				end
			end
		end
	end

	var_0_22 = {}

	for iter_38_14, iter_38_15 in pairs(arg_38_0) do
		var_0_22[iter_38_14] = {}

		for iter_38_16, iter_38_17 in pairs(iter_38_15) do
			var_0_22[iter_38_14][iter_38_16] = iter_38_17
		end
	end

	local var_38_6 = 0

	for iter_38_18, iter_38_19 in pairs(var_0_17) do
		var_38_6 = var_38_6 + #iter_38_19
	end

	for iter_38_20, iter_38_21 in pairs(var_0_18) do
		updateMultiButtonState(iter_38_21)
	end
end

function setupButtonTooltip(arg_39_0, arg_39_1, arg_39_2)
	if not g_game.isOnline() then
		return true
	end

	local var_39_0 = getButtonCache(arg_39_0)

	if arg_39_1 and arg_39_2 then
		if arg_39_0.item then
			arg_39_0.item:setTooltip("Action:  None")

			return true
		end
	elseif arg_39_1 then
		local var_39_1 = "Action Button " .. arg_39_0:getId()
		local var_39_2 = var_39_0.hotkey and var_39_0.hotkey or "None"
		local var_39_3 = (var_39_1 .. "\n\nAction:  None") .. "\nHotkeys:  " .. var_39_2

		if arg_39_0.item then
			arg_39_0.item:setTooltip(var_39_3)
		end

		return true
	end

	local var_39_4 = ""
	local var_39_5 = var_39_0.spellData

	local function var_39_6(arg_40_0)
		local var_40_0 = var_0_12[tostring(arg_40_0.id)]

		if not var_40_0 or var_40_0.type ~= 1 then
			return arg_40_0.exhaustion
		end

		return arg_40_0.exhaustion + var_40_0.value
	end

	local function var_39_7(arg_41_0)
		local var_41_0 = var_0_12[tostring(arg_41_0.id)]

		if not var_41_0 or var_41_0.type ~= 0 then
			return arg_41_0.mana
		end

		return arg_41_0.mana + var_41_0.value
	end

	if var_39_0.actionType == 7 then
		if not var_39_0.isSpell then
			var_39_4 = "Say: \"" .. string.escapeRichText(string.lineBreaks(var_39_0.param, 44, 36)) .. "\"\n"
			var_39_4 = var_39_4 .. "Auto sent:  " .. (var_39_0.sendAutomatic and "Yes" or "No")
		else
			var_39_4 = "Cast " .. Spells.getSpellNameByWords(var_39_5.words) .. "\n"
			var_39_4 = var_39_4 .. "   Formula:  " .. var_39_0.param .. "\n"
			var_39_4 = var_39_4 .. " Cooldown:  " .. numtostr(var_39_6(var_39_5) / 1000) .. "s\n"
			var_39_4 = var_39_4 .. "         Mana:  " .. var_39_7(var_39_5)
		end
	elseif var_39_0.actionType == 8 then
		var_39_4 = "Gift of Life"
	elseif var_39_0.actionType == 9 then
		var_39_4 = "Equip Preset"
	else
		var_39_4 = var_0_26[var_39_0.actionType]

		if var_39_4 == nil then
			var_39_4 = "Use %s"
		end

		if var_39_0.actionType == var_0_25.Equip then
			local var_39_8 = getItemNameById(arg_39_0.item:getItem():getId()) .. (var_39_0.upgradeTier and var_39_0.upgradeTier > 0 and " (Tier " .. var_39_0.upgradeTier .. ")" or "")

			var_39_4 = tr(var_39_4, arg_39_0.item:isChecked() and "Unequip" or "Equip", var_39_8)
		elseif arg_39_0.item:getItem() then
			var_39_4 = tr(var_39_4, getItemNameById(arg_39_0.item:getItem():getId()))
		end

		local var_39_9 = getSmartCast(arg_39_0.cache.itemId)
		local var_39_10 = var_0_6:getInventoryCount(arg_39_0.cache.itemId, arg_39_0.cache.upgradeTier) + var_0_6:getInventoryCount(var_39_9, arg_39_0.cache.upgradeTier)

		var_39_4 = var_39_4 .. "\n    Amount:  " .. var_39_10
	end

	local var_39_11 = var_39_0.hotkey and var_39_0.hotkey or "None"
	local var_39_12 = arg_39_2 and "" or "Action Button " .. arg_39_0:getId()

	if arg_39_2 then
		var_39_12 = var_39_12 .. "       Action:  " .. var_39_4
	elseif var_39_0.actionType == 8 then
		var_39_12 = var_39_12 .. "\n\n Passive Ability:  " .. var_39_4
		var_39_12 = var_39_12 .. "\n            Hotkeys:  " .. var_39_11
	else
		var_39_12 = var_39_12 .. "\n\n       Action:  " .. var_39_4
		var_39_12 = var_39_12 .. "\n   Hotkeys:  " .. var_39_11
	end

	arg_39_0.item:setTooltip(var_39_12, true, function()
		if arg_39_0.spellHighlight then
			arg_39_0.spellHighlight:setVisible(false)
		end
	end)
end

function updateButton(arg_43_0)
	if not var_0_6 then
		var_0_6 = g_game.getLocalPlayer()
	end

	local var_43_0
	local var_43_1, var_43_2 = string.match(arg_43_0:getId(), "(%d+)%.(%d+)")

	if not arg_43_0.item then
		local var_43_3, var_43_4 = arg_43_0:getId():match("([^.]+)%.([^.]+)")
		local var_43_5 = var_0_0[tonumber(var_43_3)]
		local var_43_6 = tonumber(var_43_3) < 4 and "ActionButton" or "SideActionButton"
		local var_43_7 = g_ui.createWidget(var_43_6, var_43_5.tabBar)

		var_43_5.tabBar:moveChildToIndex(var_43_7, tonumber(var_43_4))
		var_43_7:setId(var_43_3 .. "." .. var_43_4)
		updateButton(var_43_7)

		return
	end

	for iter_43_0, iter_43_1 in pairs(Options.actionBarMappings) do
		if iter_43_1.actionBar == tonumber(var_43_1) and iter_43_1.actionButton == tonumber(var_43_2) then
			var_43_0 = iter_43_1

			break
		end
	end

	resetButtonCache(arg_43_0)
	arg_43_0.item.text:setTextOffset("0 0")

	if arg_43_0.spellHighlight then
		arg_43_0.spellHighlight:setVisible(false)
	end

	arg_43_0.cache = getButtonCache(arg_43_0)

	if arg_43_0.item.getItemId and not arg_43_0.cache.actionType then
		arg_43_0.item:setItemId(0, true)
		arg_43_0.item:setOn(false)
	end

	local var_43_8 = var_43_0 and var_43_0.actionsetting.multiActions or {
		{},
		{},
		{}
	} or nil

	setupHotkeyButton(arg_43_0, var_43_8 and not table.empty(var_43_8))

	if arg_43_0.cache.hotkey then
		arg_43_0.item.text:setTextOffset("0 8")
		g_keyboard.useSymbolFont(arg_43_0.hotkeyLabel, "verdanab-ttf-8")
		arg_43_0.hotkeyLabel:setText(translateDisplayHotkey(arg_43_0.cache.hotkey))
	end

	if not var_43_0 or not var_43_0.actionsetting then
		setupButtonTooltip(arg_43_0, true)
		arg_43_0.item:setDraggable(false)
		configureButtonMouseRelease(arg_43_0)

		return true
	end

	local var_43_9 = var_43_0.actionsetting.useObject
	local var_43_10 = var_43_0.actionsetting.chatText
	local var_43_11 = var_43_0.actionsetting.passiveAbility
	local var_43_12 = var_43_0.actionsetting.equipmentPreset
	local var_43_13 = var_43_0.actionsetting.equipmentPresetIcon or ""

	if var_43_9 then
		arg_43_0.item:setItemId(var_43_9, true)
		arg_43_0.item:setOn(true)

		local var_43_14 = var_0_17[var_43_9]

		if var_43_14 then
			table.insert(var_43_14, arg_43_0)
		else
			var_0_17[var_43_9] = {}

			table.insert(var_0_17[var_43_9], arg_43_0)
		end

		local var_43_15 = Spells.getRuneSpellByItem(var_43_9)

		if var_43_15 then
			arg_43_0.cache.isRuneSpell = true
			arg_43_0.cache.spellData = var_43_15

			if var_43_15.vocations and not table.contains(var_43_15.vocations, translateVocation(var_0_6:getVocation())) then
				arg_43_0.item.gray:setVisible(true)
			end
		end

		arg_43_0.cache.itemId = arg_43_0.item:getItemId()
		arg_43_0.cache.smartMode = var_43_0.actionsetting.useEquipSmartMode
		arg_43_0.cache.upgradeTier = var_43_0.actionsetting.upgradeTier
		arg_43_0.cache.actionType = var_0_25[var_43_0.actionsetting.useType]

		updateButtonState(arg_43_0)
	end

	if var_43_10 then
		local var_43_16, var_43_17 = Spells.getSpellDataByParamWords(var_43_10:lower())

		if var_43_16 then
			local var_43_18 = SpellIcons[var_43_16.icon][1]
			local var_43_19 = SpelllistSettings.Default.iconsFolder
			local var_43_20 = Spells.getImageClipNormal(var_43_18, "Default")

			arg_43_0.item.text:setImageSource(var_43_19)
			arg_43_0.item.text:setImageClip(var_43_20)

			arg_43_0.cache.isSpell = true
			arg_43_0.cache.spellID = var_43_16.id
			arg_43_0.cache.spellData = var_43_16
			arg_43_0.cache.primaryGroup = var_43_16.group and Spells.getGroupIds(var_43_16)[1] or nil

			if var_43_17 then
				local var_43_21 = var_43_17:gsub("\"", "")

				arg_43_0.parameterText:setText(short_text("\"" .. var_43_21, 4))

				arg_43_0.cache.castParam = var_43_21
			end

			if not playerCanUseSpell(var_43_16) then
				arg_43_0.item.text.gray:setVisible(true)
			end

			checkRemainSpellCooldown(arg_43_0, var_43_16.id)
		else
			arg_43_0.item.text:setText(short_text(var_43_10, 15))
		end

		arg_43_0.item:setOn(true)

		arg_43_0.cache.param = var_43_10
		arg_43_0.cache.sendAutomatic = var_43_0.actionsetting.sendAutomatically
		arg_43_0.cache.spellCastType = var_43_0.actionsetting.spellCastType or 0
		arg_43_0.cache.actionType = var_0_25.chatText
	end

	if var_43_11 then
		local var_43_22 = PassiveAbilities[var_43_11]

		arg_43_0.item.text:setImageSource(var_43_22.icon)
		arg_43_0.item.text:setImageClip("0 0 32 32")

		arg_43_0.cache.actionType = var_0_25.passiveAbility
		arg_43_0.cache.isPassive = true

		updateActionPassive(arg_43_0)
	end

	if var_43_12 and not table.empty(var_43_12) then
		arg_43_0.item:setOn(true)

		arg_43_0.cache.equipmentPreset = var_43_12
		arg_43_0.cache.equipmentPresetIcon = var_43_13
		arg_43_0.cache.actionType = var_0_25.equipmentPreset

		if not string.empty(var_43_13) then
			arg_43_0.item.text:setImageSource("/images/game/actionbar/equip-preset/" .. var_43_13)
			arg_43_0.item.text:setImageClip("0 0 30 30")
		end
	end

	if var_43_8 and not table.empty(var_43_8) then
		arg_43_0.cache.multiActions = var_43_8

		arg_43_0.multiIcon:setVisible(true)
		updateMultiButtonState(arg_43_0)

		var_0_18[#var_0_18 + 1] = arg_43_0
	end

	arg_43_0.item:setDraggable(true)
	setupButtonTooltip(arg_43_0, false)

	local var_43_23 = arg_43_0:getParent()

	if var_43_23 then
		arg_43_0.cache.buttonIndex = var_43_23:getChildIndex(arg_43_0)
		arg_43_0.cache.buttonParent = var_43_23
	end

	function arg_43_0.item.onDragEnter(arg_44_0, arg_44_1)
		if Options.actionBar[tonumber(var_43_1)].isLocked then
			return false
		end

		if arg_43_0.multiPanel then
			arg_43_0.multiPanel:removeLuaCall("onScreenPositionChange")
			arg_43_0.multiPanel:destroy()

			arg_43_0.multiPanel = nil
		end

		arg_43_0.cooldown:setBorderWidth(1)

		arg_43_0.cache.isDragging = true
		var_0_20 = arg_43_0
		var_0_21 = arg_44_0

		onDragItem(arg_44_0, arg_44_1)

		-- o engine so registra o drag (e dispara onDragLeave no soltar) se onDragEnter devolver true
		return true
	end

	function arg_43_0.item.onDragMove(widget, mousePos)
		if not arg_43_0.cache.isDragging then
			return false
		end

		onDragItem(widget, mousePos)

		return true
	end

	function arg_43_0.item.onDragLeave(arg_45_0, arg_45_1, arg_45_2)
		if not arg_43_0.cache.isDragging then
			return false
		end

		var_0_8 = false
		arg_43_0.cache.isDragging = false

		onDragItemLeave(arg_45_0, arg_45_2, arg_43_0)

		var_0_8 = true
		var_0_20 = nil
		var_0_21 = nil
	end

	function arg_43_0.item.onClick()
		onExecuteAction(arg_43_0)
	end

	function arg_43_0.item.text.onClick()
		onExecuteAction(arg_43_0)
	end

	configureButtonMouseRelease(arg_43_0)
end

function checkRemainSpellCooldown(arg_48_0, arg_48_1)
	if not m_settings.getOption("graphicalCooldown") and not m_settings.getOption("cooldownSecond") then
		return
	end

	local var_48_0 = var_0_14[arg_48_1]

	if not var_48_0 then
		return
	end

	if var_48_0.startTime + var_48_0.exhaustion < g_clock.millis() then
		return
	end

	arg_48_0.cache = getButtonCache(arg_48_0)

	local var_48_1 = var_48_0.startTime + var_48_0.exhaustion - g_clock.millis()

	updateCooldown(arg_48_0, var_48_1)
	removeEvent(arg_48_0.cache.removeCooldownEvent)

	arg_48_0.cache.removeCooldownEvent = scheduleEvent(function()
		modules.game_actionbar.removeCooldown(arg_48_0)
	end, var_48_1)
end

function configureButtonMouseRelease(arg_50_0)
	function arg_50_0.onMouseRelease(arg_51_0, arg_51_1, arg_51_2)
		arg_51_0.cache = getButtonCache(arg_51_0)

		if arg_51_2 == MouseRightButton then
			local var_51_0 = g_ui.createWidget("PopupMenu")

			var_51_0:setGameMenu(true)
			var_51_0:addOption(arg_51_0.cache.isSpell and tr("Edit Spell") or tr("Assign Spell"), function()
				assignSpell(arg_51_0)
			end)

			if arg_51_0.item and arg_51_0.item:getItemId() > 100 then
				var_51_0:addOption(tr("Edit Object"), function()
					assignItem(arg_51_0, arg_51_0.item:getItemId())
				end)
			else
				var_51_0:addOption(tr("Assign Object"), function()
					assignItemEvent(arg_51_0)
				end)
			end

			local var_51_1 = ""

			if arg_51_0.item then
				var_51_1 = arg_51_0.item.text:getText()
			end

			local var_51_2 = not table.empty(arg_51_0.cache.multiActions) or arg_51_0.multiIcon:isVisible()
			local var_51_3 = arg_51_0.cache.equipmentPreset and not table.empty(arg_51_0.cache.equipmentPreset)

			var_51_0:addOption(var_51_1:len() > 0 and tr("Edit Text") or tr("Assign Text"), function()
				assignText(arg_51_0)
			end)
			var_51_0:addOption(arg_51_0.cache.isPassive and tr("Edit Passive Ability") or tr("Assign Passive Ability"), function()
				assignPassive(arg_51_0)
			end)
			var_51_0:addOption(var_51_2 and tr("Edit Multi-Action") or tr("Assign Multi-Action"), function()
				assignMultiAction(arg_51_0)
			end)
			var_51_0:addOption(arg_51_0.cache.hotkey and tr("Edit Hotkey") or tr("Assign Hotkey"), function()
				assignHotkey(arg_51_0)
			end)
			var_51_0:addOption(var_51_3 and tr("Edit Equipments") or tr("Assign Equipments"), function()
				assignEquipment(arg_51_0)
			end)

			if arg_51_0.cache.actionType > 0 or arg_51_0.multiIcon:isVisible() then
				var_51_0:addSeparator()
				var_51_0:addOption(tr("Clear Action"), function()
					if arg_51_0.multiPanel then
						arg_51_0.multiPanel:removeLuaCall("onScreenPositionChange")
						arg_51_0.multiPanel:destroy()

						arg_51_0.multiPanel = nil
					end

					clearButton(arg_51_0, true)
				end)
			end

			var_51_0:display(arg_51_1)
		end
	end
end

function onDragItem(arg_61_0, arg_61_1)
	arg_61_0:setPhantom(true)
	arg_61_0:setParent(var_0_5)
	arg_61_0:setX(arg_61_1.x)
	arg_61_0:setY(arg_61_1.y)
	arg_61_0:setBorderColor("white")

	if var_0_7 then
		var_0_7:setBorderWidth(0)
		var_0_7:setBorderColor("alpha")
	end

	local var_61_0 = var_0_5:recursiveGetChildByPos(arg_61_1, false)

	if var_61_0 and var_61_0:getParent():getParent():getId() == "multiActionPanel" then
		var_0_7 = var_61_0

		var_0_7:setBorderWidth(1)
		var_0_7:setBorderColor("white")

		return true
	end

	if not var_61_0 or not var_61_0:backwardsGetWidgetById("tabBar") then
		return true
	end

	var_0_7 = var_61_0

	var_0_7:setBorderWidth(1)
	var_0_7:setBorderColor("white")
end

function registerMultiActionCooldownEvents(arg_62_0)
	if not arg_62_0 or not arg_62_0.cache or table.empty(arg_62_0.cache.multiActions) then
		return
	end

	local var_62_0 = arg_62_0:getId()

	if var_0_19[var_62_0] then
		for iter_62_0, iter_62_1 in pairs(var_0_19[var_62_0]) do
			removeEvent(iter_62_1)
		end

		var_0_19[var_62_0] = nil
	end

	for iter_62_2, iter_62_3 in pairs(arg_62_0.cache.multiActions) do
		if iter_62_3.chatText then
			local var_62_1, var_62_2 = Spells.getSpellDataByParamWords(iter_62_3.chatText:lower())

			if var_62_1 then
				local var_62_3 = var_0_14[var_62_1.id]

				if var_62_3 then
					local var_62_4 = var_62_3.startTime + var_62_3.exhaustion - g_clock.millis()

					if var_62_4 > 0 then
						if not var_0_19[var_62_0] then
							var_0_19[var_62_0] = {}
						end

						local var_62_5 = "spell_" .. var_62_1.id
						local var_62_6 = scheduleEvent(function()
							updateMultiButtonState(arg_62_0)

							if var_0_19[var_62_0] and var_0_19[var_62_0][var_62_5] then
								var_0_19[var_62_0][var_62_5] = nil
							end
						end, var_62_4 + 100)

						var_0_19[var_62_0][var_62_5] = var_62_6
					end
				end
			end
		end
	end
end

function onDragItemLeave(arg_64_0, arg_64_1, arg_64_2)
	if var_0_7 then
		var_0_7:setBorderWidth(0)
		var_0_7:setBorderColor("alpha")
	end

	local var_64_0 = var_0_5:recursiveGetChildByPos(arg_64_1, false)

	if var_64_0 and var_64_0:getParent() then
		local var_64_1 = var_64_0:getParent():getId()
		local var_64_2 = tonumber(string.match(var_64_1 or "", "actionButton(%d)"))

		if var_64_2 and var_64_2 >= 1 and var_64_2 <= 3 then
			local var_64_3 = var_64_0:getParent():getParent()

			if var_64_3 and var_64_3.button then
				local var_64_4 = var_64_3.button
				local var_64_5, var_64_6 = string.match(var_64_4:getId(), "(.*)%.(.*)")

				arg_64_2.cache = getButtonCache(arg_64_2)

				if arg_64_2.cache.actionType == var_0_25.chatText then
					Options.createOrUpdateMultiText(tonumber(var_64_5), tonumber(var_64_6), var_64_2, arg_64_2.cache.param, arg_64_2.cache.sendAutomatic, arg_64_2.cache.spellCastType)
				elseif arg_64_2.cache.itemId ~= 0 then
					Options.createOrUpdateMultiAction(tonumber(var_64_5), tonumber(var_64_6), var_64_2, getActionName(arg_64_2.cache.actionType), arg_64_2.cache.itemId, arg_64_2.cache.upgradeTier, arg_64_2.cache.smartMode)
				end

				local var_64_7, var_64_8 = string.match(arg_64_2:getId(), "(.*)%.(.*)")

				Options.removeAction(tonumber(var_64_7), tonumber(var_64_8))
				updateMultiButtonState(var_64_4)
				assignMultiAction(var_64_4)
				resetDragWidget(arg_64_0, arg_64_2)
				arg_64_0:setBorderColor("alpha")

				return true
			end
		end
	end

	if not var_64_0 or not var_64_0:backwardsGetWidgetById("tabBar") then
		resetDragWidget(arg_64_0, arg_64_2)

		return true
	end

	local var_64_9 = getButtonById(var_64_0:getParent():getId())

	if not var_64_9 then
		resetDragWidget(arg_64_0, arg_64_2)

		return true
	end

	local var_64_10 = var_64_9.cache

	arg_64_2.cache = getButtonCache(arg_64_2)

	local var_64_11 = arg_64_2.cache.itemId
	local var_64_12, var_64_13 = string.match(var_64_9:getId(), "(.*)%.(.*)")
	local var_64_14, var_64_15 = string.match(arg_64_2:getId(), "(.*)%.(.*)")
	local var_64_16 = var_0_17[var_64_11]

	if var_64_16 then
		for iter_64_0, iter_64_1 in pairs(var_64_16) do
			if arg_64_2 == iter_64_1 then
				table.remove(var_64_16, iter_64_0)
			end
		end
	end

	local var_64_17 = var_0_17[var_64_10.itemId]

	if var_64_17 then
		for iter_64_2, iter_64_3 in pairs(var_64_17) do
			if arg_64_2 == iter_64_3 then
				table.remove(var_64_17, iter_64_2)
			end
		end
	end

	local var_64_18 = buttonIsEmpty(var_64_9)
	local var_64_19 = not table.empty(arg_64_2.cache.multiActions)
	local var_64_20 = not table.empty(var_64_10.multiActions)

	if var_64_19 then
		table.removevalue(var_0_18, arg_64_2)

		local var_64_21 = arg_64_2:getId()

		if var_0_19[var_64_21] then
			for iter_64_4, iter_64_5 in pairs(var_0_19[var_64_21]) do
				removeEvent(iter_64_5)
			end

			var_0_19[var_64_21] = nil
		end
	end

	if arg_64_2.cache.actionType == var_0_25.chatText then
		Options.createOrUpdateText(tonumber(var_64_12), tonumber(var_64_13), arg_64_2.cache.param, arg_64_2.cache.sendAutomatic, arg_64_2.cache.spellCastType)
	elseif var_64_11 ~= 0 then
		Options.createOrUpdateAction(tonumber(var_64_12), tonumber(var_64_13), getActionName(arg_64_2.cache.actionType), var_64_11, arg_64_2.cache.upgradeTier, arg_64_2.cache.smartMode)
	elseif arg_64_2.cache.isPassive then
		Options.createOrUpdatePassive(tonumber(var_64_12), tonumber(var_64_13), 1)
	elseif not table.empty(arg_64_2.cache.equipmentPreset) then
		Options.createOrUpdatePreset(tonumber(var_64_12), tonumber(var_64_13), arg_64_2.cache.equipmentPreset, arg_64_2.cache.equipmentPresetIcon)
	end

	if var_64_19 then
		for iter_64_6 = 1, 3 do
			local var_64_22 = arg_64_2.cache.multiActions[iter_64_6]

			if not table.empty(var_64_22) then
				if var_64_22.chatText then
					Options.createOrUpdateMultiText(tonumber(var_64_12), tonumber(var_64_13), iter_64_6, var_64_22.chatText, var_64_22.sendAutomatically, var_64_22.spellCastType)
				elseif var_64_22.useObject then
					Options.createOrUpdateMultiAction(tonumber(var_64_12), tonumber(var_64_13), iter_64_6, var_64_22.useType, var_64_22.useObject, var_64_22.upgradeTier, var_64_22.useEquipSmartMode)
				end
			end
		end
	end

	if var_64_20 then
		table.removevalue(var_0_18, var_64_9)

		local var_64_23 = var_64_9:getId()

		if var_0_19[var_64_23] then
			for iter_64_7, iter_64_8 in pairs(var_0_19[var_64_23]) do
				removeEvent(iter_64_8)
			end

			var_0_19[var_64_23] = nil
		end
	end

	updateButton(var_64_9)

	if var_64_19 then
		registerMultiActionCooldownEvents(var_64_9)
	end

	if var_64_18 then
		Options.removeAction(tonumber(var_64_14), tonumber(var_64_15))
		removeCooldown(var_64_9)
		resetDragWidget(arg_64_0, arg_64_2)
	else
		if var_64_10.actionType == var_0_25.chatText then
			Options.createOrUpdateText(tonumber(var_64_14), tonumber(var_64_15), var_64_10.param, var_64_10.sendAutomatic, var_64_10.spellCastType)
		elseif var_64_10.itemId ~= 0 then
			Options.createOrUpdateAction(tonumber(var_64_14), tonumber(var_64_15), getActionName(var_64_10.actionType), var_64_10.itemId, var_64_10.upgradeTier, var_64_10.smartMode)
		elseif var_64_10.isPassive then
			Options.createOrUpdatePassive(tonumber(var_64_14), tonumber(var_64_15), 1)
		elseif not table.empty(var_64_10.equipmentPreset) then
			Options.createOrUpdatePreset(tonumber(var_64_14), tonumber(var_64_15), var_64_10.equipmentPreset, var_64_10.equipmentPresetIcon)
		end

		if var_64_20 then
			for iter_64_9 = 1, 3 do
				local var_64_24 = var_64_10.multiActions[iter_64_9]

				if not table.empty(var_64_24) then
					if var_64_24.chatText then
						Options.createOrUpdateMultiText(tonumber(var_64_14), tonumber(var_64_15), iter_64_9, var_64_24.chatText, var_64_24.sendAutomatically, var_64_24.spellCastType)
					elseif var_64_24.useObject then
						Options.createOrUpdateMultiAction(tonumber(var_64_14), tonumber(var_64_15), iter_64_9, var_64_24.useType, var_64_24.useObject, var_64_24.upgradeTier, var_64_24.useEquipSmartMode)
					end
				end
			end
		end

		removeCooldown(var_64_9)

		if var_64_20 then
			var_64_9.multiIcon:setVisible(not table.empty(arg_64_2.cache.multiActions))
			registerMultiActionCooldownEvents(arg_64_2)
		end

		resetDragWidget(arg_64_0, arg_64_2)
	end

	arg_64_0:setBorderColor("alpha")
end

function onDragMultiActionItemLeave(arg_65_0, arg_65_1, arg_65_2)
	if var_0_7 then
		var_0_7:setBorderWidth(0)
		var_0_7:setBorderColor("alpha")

		var_0_7 = nil
	end

	local var_65_0 = var_0_5:recursiveGetChildByPos(arg_65_1, false)
	local var_65_1 = arg_65_2.parentButton
	local var_65_2 = arg_65_2.multiButtonIndex

	if var_65_0 and var_65_0:getParent() then
		local var_65_3 = var_65_0:getParent():getId()
		local var_65_4 = tonumber(string.match(var_65_3 or "", "actionButton(%d)"))

		if var_65_4 and var_65_4 >= 1 and var_65_4 <= 3 then
			local var_65_5 = var_65_0:getParent():getParent()

			if var_65_5 and var_65_5.button and var_65_5.button == var_65_1 then
				local var_65_6, var_65_7 = string.match(var_65_1:getId(), "(.*)%.(.*)")
				local var_65_8 = var_65_1.cache.multiActions[var_65_2]
				local var_65_9 = var_65_1.cache.multiActions[var_65_4]

				if var_0_7 then
					var_0_7:setBorderWidth(0)
					var_0_7:setBorderColor("alpha")

					var_0_7 = nil
				end

				if arg_65_0 and not arg_65_0:isDestroyed() then
					arg_65_0:destroy()
				end

				var_65_1.cache.multiActions[var_65_2] = var_65_9
				var_65_1.cache.multiActions[var_65_4] = var_65_8

				Options.removeMultiAction(tonumber(var_65_6), tonumber(var_65_7), var_65_2)
				Options.removeMultiAction(tonumber(var_65_6), tonumber(var_65_7), var_65_4)

				if not table.empty(var_65_9) then
					if var_65_9.chatText then
						Options.createOrUpdateMultiText(tonumber(var_65_6), tonumber(var_65_7), var_65_2, var_65_9.chatText, var_65_9.sendAutomatically, var_65_9.spellCastType)
					elseif var_65_9.useObject then
						local var_65_10 = var_65_9.useType or getActionName(var_65_9.UseTypes)

						Options.createOrUpdateMultiAction(tonumber(var_65_6), tonumber(var_65_7), var_65_2, var_65_10, var_65_9.useObject, var_65_9.upgradeTier, var_65_9.useEquipSmartMode)
					end
				end

				if not table.empty(var_65_8) then
					if var_65_8.chatText then
						Options.createOrUpdateMultiText(tonumber(var_65_6), tonumber(var_65_7), var_65_4, var_65_8.chatText, var_65_8.sendAutomatically, var_65_8.spellCastType)
					elseif var_65_8.useObject then
						local var_65_11 = var_65_8.useType or getActionName(var_65_8.UseTypes)

						Options.createOrUpdateMultiAction(tonumber(var_65_6), tonumber(var_65_7), var_65_4, var_65_11, var_65_8.useObject, var_65_8.upgradeTier, var_65_8.useEquipSmartMode)
					end
				end

				updateMultiButtonState(var_65_1)

				local var_65_12 = var_0_3:recursiveGetChildById("actionButton" .. var_65_2)
				local var_65_13 = var_0_3:recursiveGetChildById("actionButton" .. var_65_4)

				if var_65_12 and var_65_12.item then
					var_65_12.item:destroy()

					var_65_12.item = nil
				end

				if var_65_13 and var_65_13.item then
					var_65_13.item:destroy()

					var_65_13.item = nil
				end

				assignMultiAction(var_65_1)

				return true
			end

			if var_65_5 and var_65_5.button then
				local var_65_14 = var_65_5.button
				local var_65_15, var_65_16 = string.match(var_65_14:getId(), "(.*)%.(.*)")
				local var_65_17, var_65_18 = string.match(var_65_1:getId(), "(.*)%.(.*)")
				local var_65_19 = var_65_1.cache.multiActions[var_65_2]

				if not table.empty(var_65_19) then
					if var_65_19.chatText then
						Options.createOrUpdateMultiText(tonumber(var_65_15), tonumber(var_65_16), var_65_4, var_65_19.chatText, var_65_19.sendAutomatically, var_65_19.spellCastType)
					elseif var_65_19.useObject then
						local var_65_20 = var_65_19.useType or getActionName(var_65_19.UseTypes)

						Options.createOrUpdateMultiAction(tonumber(var_65_15), tonumber(var_65_16), var_65_4, var_65_20, var_65_19.useObject, var_65_19.upgradeTier, var_65_19.useEquipSmartMode)
					end
				end

				Options.removeMultiAction(tonumber(var_65_17), tonumber(var_65_18), var_65_2)

				var_65_1.cache.multiActions[var_65_2] = {}

				updateMultiButtonState(var_65_14)
				updateMultiButtonState(var_65_1)
				assignMultiAction(var_65_14)
				assignMultiAction(var_65_1)
				arg_65_0:destroy()

				return true
			end
		end
	end

	if not var_65_0 or not var_65_0:backwardsGetWidgetById("tabBar") then
		arg_65_0:setPhantom(false)
		arg_65_0:setParent(arg_65_2)
		arg_65_0:fill("parent")
		arg_65_2.cooldown:setBorderWidth(0)

		return true
	end

	local var_65_21 = getButtonById(var_65_0:getParent():getId())

	if not var_65_21 then
		arg_65_0:setPhantom(false)
		arg_65_0:setParent(arg_65_2)
		arg_65_0:fill("parent")
		arg_65_2.cooldown:setBorderWidth(0)

		return true
	end

	local var_65_22, var_65_23 = string.match(var_65_1:getId(), "(.*)%.(.*)")
	local var_65_24, var_65_25 = string.match(var_65_21:getId(), "(.*)%.(.*)")
	local var_65_26 = var_65_1.cache.multiActions[var_65_2]

	if var_65_21.cache.multiActions and not table.empty(var_65_21.cache.multiActions) then
		arg_65_0:setPhantom(false)
		arg_65_0:setParent(arg_65_2)
		arg_65_0:fill("parent")
		arg_65_2.cooldown:setBorderWidth(0)

		return true
	end

	arg_65_2.cooldown:setBorderWidth(0)
	arg_65_2.cooldown:setBorderColor("alpha")

	local var_65_27 = false

	if var_65_21.cache.itemId and var_65_21.cache.itemId > 100 then
		var_65_27 = true

		local var_65_28 = getActionName(var_65_21.cache.actionType)

		if var_65_28 then
			Options.createOrUpdateMultiAction(tonumber(var_65_22), tonumber(var_65_23), var_65_2, var_65_28, var_65_21.cache.itemId, var_65_21.cache.upgradeTier, var_65_21.cache.smartMode)

			var_65_1.cache.multiActions[var_65_2] = {
				useObject = var_65_21.cache.itemId,
				useType = var_65_28,
				upgradeTier = var_65_21.cache.upgradeTier or 0,
				useEquipSmartMode = var_65_21.cache.smartMode
			}
		end
	elseif var_65_21.cache.param and not string.empty(var_65_21.cache.param) then
		var_65_27 = true

		Options.createOrUpdateMultiText(tonumber(var_65_22), tonumber(var_65_23), var_65_2, var_65_21.cache.param, var_65_21.cache.sendAutomatic, var_65_21.cache.spellCastType)

		var_65_1.cache.multiActions[var_65_2] = {
			chatText = var_65_21.cache.param,
			sendAutomatically = var_65_21.cache.sendAutomatic,
			spellCastType = var_65_21.cache.spellCastType
		}
	end

	if not table.empty(var_65_26) then
		if var_65_26.chatText then
			Options.createOrUpdateText(tonumber(var_65_24), tonumber(var_65_25), var_65_26.chatText, var_65_26.sendAutomatically, var_65_26.spellCastType)
		elseif var_65_26.useObject then
			local var_65_29 = var_65_26.useType or getActionName(var_65_26.UseTypes)

			if var_65_29 then
				Options.createOrUpdateAction(tonumber(var_65_24), tonumber(var_65_25), var_65_29, var_65_26.useObject, var_65_26.upgradeTier, var_65_26.useEquipSmartMode)
			end
		end
	end

	if not var_65_27 then
		Options.removeMultiAction(tonumber(var_65_22), tonumber(var_65_23), var_65_2)

		var_65_1.cache.multiActions[var_65_2] = {}

		local var_65_30 = true

		for iter_65_0, iter_65_1 in pairs(var_65_1.cache.multiActions) do
			if not table.empty(iter_65_1) then
				var_65_30 = false

				break
			end
		end

		if var_65_30 then
			var_65_1.cache.itemId = 0
			var_65_1.cache.param = ""
			var_65_1.cache.actionType = nil
		end
	end

	arg_65_2.item = nil

	arg_65_0:destroy()
	updateButton(var_65_21)
	updateMultiButtonState(var_65_1)
	assignMultiAction(var_65_1)
end

function resetDragWidget(arg_66_0, arg_66_1)
	arg_66_1.cache = getButtonCache(arg_66_1)

	local var_66_0 = var_0_17[arg_66_1.cache.itemId]

	if var_66_0 then
		for iter_66_0, iter_66_1 in pairs(var_66_0) do
			if arg_66_1 == iter_66_1 then
				table.remove(var_66_0, iter_66_0)
			end
		end
	end

	arg_66_0:destroy()

	local var_66_1, var_66_2 = string.match(arg_66_1:getId(), "(.*)%.(.*)")
	local var_66_3 = tonumber(var_66_1) > 3 and "SideActionButton" or "ActionButton"

	arg_66_1:destroy()

	local var_66_4 = var_0_0[tonumber(var_66_1)].tabBar
	local var_66_5 = g_ui.createWidget(var_66_3, var_66_4)

	if var_66_4 then
		var_66_4:moveChildToIndex(var_66_5, var_66_2)
	end

	var_66_5:setId(var_66_1 .. "." .. var_66_2)
	updateButton(var_66_5)
end

function buttonIsEmpty(arg_67_0)
	if not arg_67_0.item then
		return true
	end

	return arg_67_0.item:getItemId() == 0 and string.empty(arg_67_0.item.text:getText()) and string.empty(arg_67_0.item.text:getImageSource())
end

function getActionName(arg_68_0)
	for iter_68_0, iter_68_1 in pairs(var_0_25) do
		if iter_68_1 == arg_68_0 then
			return iter_68_0
		end
	end
end

function removeCooldown(arg_69_0)
	if not arg_69_0 or not arg_69_0.cache then
		return true
	end

	arg_69_0.cache.removeCooldownEvent = nil

	if arg_69_0.cooldown then
		arg_69_0.cooldown:stop()
		arg_69_0.cooldown:setPercent(100)
		arg_69_0.cooldown:setText("")
	end
end

function updateCooldown(arg_70_0, arg_70_1)
	arg_70_0.cooldown:showTime(m_settings.getOption("cooldownSecond"))
	arg_70_0.cooldown:showProgress(m_settings.getOption("graphicalCooldown"))
	arg_70_0.cooldown:setDuration(arg_70_1)
	arg_70_0.cooldown:start()
end

function updateActionPassive(arg_71_0)
	if not m_settings.getOption("graphicalCooldown") and not m_settings.getOption("cooldownSecond") then
		return
	end

	if not arg_71_0 then
		for iter_71_0, iter_71_1 in pairs(var_0_1) do
			for iter_71_2, iter_71_3 in pairs(iter_71_1.tabBar:getChildren()) do
				if iter_71_3.cache.isPassive then
					iter_71_3.item.text.gray:setVisible(var_0_11.max == 0)
				end

				if not iter_71_3.cache.isPassive or iter_71_3.cache.cooldownEvent ~= nil then
					-- block empty
				else
					updateCooldown(iter_71_3, var_0_11.cooldown * 1000)

					iter_71_3.cache.removeCooldownEvent = scheduleEvent(function()
						modules.game_actionbar.removeCooldown(iter_71_3)
					end, var_0_11.cooldown * 1000)
				end
			end
		end

		return true
	elseif arg_71_0.cache.isPassive then
		arg_71_0.item.text.gray:setVisible(var_0_11.max == 0)
	end

	if var_0_11.max > 0 then
		removeEvent(arg_71_0.cache.removeCooldownEvent)
		updateCooldown(arg_71_0, var_0_11.cooldown * 1000)

		arg_71_0.cache.removeCooldownEvent = scheduleEvent(function()
			modules.game_actionbar.removeCooldown(arg_71_0)
		end, var_0_11.cooldown * 1000)
	end
end

function onUpdateLevel(arg_74_0, arg_74_1, arg_74_2, arg_74_3, arg_74_4)
	if arg_74_1 ~= arg_74_3 then
		onUpdateActionBarStatus()
	end
end

function onManaChangeThrottled()
	if var_0_23 then
		return
	end

	var_0_23 = true

	if var_0_24 then
		removeEvent(var_0_24)
	end

	var_0_24 = scheduleEvent(function()
		var_0_23 = false
		var_0_24 = nil

		onUpdateActionBarStatus()
	end, 100)
end

function onUpdateActionBarStatus()
	if #var_0_1 == 0 then
		return true
	end

	for iter_77_0, iter_77_1 in pairs(var_0_1) do
		for iter_77_2, iter_77_3 in pairs(iter_77_1.tabBar:getChildren()) do
			updateButtonState(iter_77_3)
		end
	end

	for iter_77_4, iter_77_5 in pairs(var_0_18) do
		updateMultiButtonState(iter_77_5)
	end
end

function updateActionBar(arg_78_0)
	for iter_78_0, iter_78_1 in pairs(var_0_1) do
		for iter_78_2, iter_78_3 in pairs(iter_78_1.tabBar:getChildren()) do
			updateButtonState(iter_78_3)

			if arg_78_0 and iter_78_3.item and iter_78_3.cache.itemId then
				local var_78_0 = iter_78_3.item:getItem()

				if var_78_0 and var_78_0:isMultiUse() then
					local var_78_1 = {
						10,
						12,
						14
					}

					if table.contains(var_78_1, var_78_0:getMarketData().category) then
						updateCooldown(iter_78_3, arg_78_0)
					end
				end
			end
		end
	end
end

function startSpellCastWith(arg_79_0)
	if string.empty(arg_79_0.cache.param) then
		return
	end

	if g_ui.isMouseGrabbed() then
		return
	end

	g_mouse.updateGrabber(var_0_4, "target")
	var_0_4:grabMouse()
	g_mouse.pushCursor("target")

	function var_0_4.onMouseRelease(arg_80_0, arg_80_1, arg_80_2)
		return onSpellCastWithRelease(arg_80_0, arg_80_1, arg_80_2, arg_79_0)
	end
end

function resolveCastPosition(arg_81_0)
	local var_81_0 = var_0_5:recursiveGetChildByPos(arg_81_0, false)

	if not var_81_0 then
		return nil
	end

	if var_81_0:getId() == "ebbFlowTimer" then
		var_81_0 = m_interface.getMapPanel()
	end

	if var_81_0:getClassName() == "UIGameMap" then
		local var_81_1 = var_81_0:getTile(arg_81_0)

		if var_81_1 then
			return var_81_1:getPosition()
		end
	elseif var_81_0:getClassName() == "UICreatureButton" or var_81_0:getClassName() == "UIRealCreatureButton" then
		local var_81_2 = var_81_0:getCreature()

		if var_81_2 then
			return var_81_2:getPosition()
		end
	end

	return nil
end

function castSpellAtScreenPos(arg_82_0, arg_82_1)
	if string.empty(arg_82_0.cache.param) then
		return
	end

	local var_82_0 = resolveCastPosition(arg_82_1)

	if not var_82_0 then
		modules.game_textmessage.displayFailureMessage(tr("You can only perfom this action in game window."))

		return
	end

	var_0_16[tostring(arg_82_0.cache.primaryGroup)] = true

	g_game.talkOnPosition(arg_82_0.cache.param, var_82_0)
end

function onSpellCastWithRelease(arg_83_0, arg_83_1, arg_83_2, arg_83_3)
	g_mouse.updateGrabber(var_0_4, "target")
	var_0_4:ungrabMouse()
	g_mouse.popCursor("target")

	var_0_4.onMouseRelease = onDropActionButton

	if arg_83_2 == MouseTouch then
		return true
	end

	if arg_83_2 ~= MouseLeftButton then
		return true
	end

	local var_83_0 = resolveCastPosition(arg_83_1)

	if not var_83_0 then
		modules.game_textmessage.displayFailureMessage(tr("You can only perfom this action in game window."))

		return true
	end

	local var_83_1 = m_interface.gameMapPanel

	if var_83_1 then
		var_83_1:scheduleBlockMouseRelease(300)
	end

	var_0_16[tostring(arg_83_3.cache.primaryGroup)] = true

	g_game.talkOnPosition(arg_83_3.cache.param, var_83_0)

	return true
end

function castSpellAtTarget(arg_84_0)
	if string.empty(arg_84_0.cache.param) then
		return
	end

	local var_84_0 = g_game.getAttackingCreature() or g_game.getFollowingCreature()
	local var_84_1 = var_84_0 and var_84_0:getPosition() or g_game.getLocalPlayer():getPosition()

	var_0_16[tostring(arg_84_0.cache.primaryGroup)] = true

	g_game.talkOnPosition(arg_84_0.cache.param, var_84_1)
end

function onExecuteAction(arg_85_0, arg_85_1, arg_85_2)
	if arg_85_2 and arg_85_2:getId() == "TNpcModalWindow" and arg_85_0.cache and (arg_85_0.cache.param == "" or arg_85_0.cache.spellID ~= 0 or arg_85_0.cache.itemId ~= 0 or not arg_85_0.cache.param:starts("hi")) then
		return true
	end

	if var_0_3 then
		if var_0_3.button then
			var_0_3.button:removeLuaCall("onScreenPositionChange")
		end

		arg_85_0.multiPanel = nil

		var_0_3:destroy()

		var_0_3 = nil
	end

	if getButtonCache(arg_85_0).lastClick > g_clock.millis() then
		return true
	end

	if m_interface.gameRightPanels:isFocusable() or m_interface.gameLeftPanels:isFocusable() then
		return true
	end

	if not arg_85_1 then
		arg_85_0.cache.nextDownKey = g_clock.millis() + 500
	end

	if arg_85_1 and arg_85_0.cache.nextDownKey > g_clock.millis() then
		return true
	end

	local var_85_0 = arg_85_1 and 600 or 150

	arg_85_0.cache.lastClick = g_clock.millis() + var_85_0

	local var_85_1 = arg_85_0.cache.actionType

	if var_85_1 == 0 then
		return true
	end

	if var_85_1 ~= var_0_25.Equip and var_85_1 ~= var_0_25.equipmentPreset and (var_85_1 ~= var_0_25.chatText or arg_85_0.cache.isSpell) and modules.game_helper and modules.game_helper.markManualAction then
		modules.game_helper.markManualAction()
	end

	if var_85_1 == var_0_25.Equip and arg_85_0.item then
		local var_85_2 = getSmartCast(arg_85_0.cache.itemId)

		if not var_85_2 or not arg_85_0.cache.smartMode then
			if var_85_2 and var_0_6:getInventoryCount(arg_85_0.cache.itemId, arg_85_0.cache.upgradeTier) == 0 then
				return
			end

			g_game.equipItemId(arg_85_0.cache.itemId, arg_85_0.cache.upgradeTier)
		else
			local var_85_3 = getActiveSmartCast(arg_85_0.cache.itemId) or arg_85_0.cache.itemId

			g_game.equipItemId(var_85_3, arg_85_0.cache.upgradeTier)
		end
	end

	if var_85_1 == var_0_25.equipmentPreset and arg_85_0.item then
		local var_85_4 = {}

		for iter_85_0, iter_85_1 in pairs(arg_85_0.cache.equipmentPreset) do
			local var_85_5 = tonumber(string.match(iter_85_0, "%d+"))

			table.insert(var_85_4, {
				slot = var_85_5,
				itemId = iter_85_1.itemId,
				tier = iter_85_1.tier,
				identifier = iter_85_1.identifier,
				smartMode = iter_85_1.smartMode
			})
		end

		g_game.sendEquipmentPreset(var_85_4)
	end

	if var_85_1 == var_0_25.Use and arg_85_0.item then
		if arg_85_0.item:getItem():isContainer() then
			g_game.use(arg_85_0.item:getItem())
		else
			g_game.useInventoryItem(arg_85_0.item:getItemId())
		end
	end

	if var_85_1 == var_0_25.UseOnYourself and arg_85_0.item then
		g_game.useInventoryItemWith(arg_85_0.item:getItemId(), var_0_6, arg_85_0.item:getItemSubType() or -1)
	end

	if var_85_1 == var_0_25.SmartCast and arg_85_0.item then
		local var_85_6 = g_window.getMousePosition()
		local var_85_7 = var_0_5:recursiveGetChildByPos(var_85_6, false)

		if not var_85_7 then
			modules.game_textmessage.displayFailureMessage(tr("You can only perfom this action in game window."))

			return
		end

		if var_85_7 and var_85_7:getId() == "ebbFlowTimer" then
			var_85_7 = m_interface.getMapPanel()
		end

		local var_85_8

		if var_85_7:getClassName() == "UIGameMap" then
			local var_85_9 = var_85_7:getTile(var_85_6)

			if var_85_9 then
				var_85_8 = var_85_9:getTopUseThing()

				if var_85_9:getCollisionCreatureId() > 0 then
					var_85_8 = g_map.getCreatureById(var_85_9:getCollisionCreatureId())
				end
			end
		elseif var_85_7:getClassName() == "UICreatureButton" or var_85_7:getClassName() == "UIRealCreatureButton" then
			local var_85_10 = var_85_7:getCreature()

			if var_85_10 then
				var_85_8 = var_85_10
			end
		end

		if not var_85_8 then
			modules.game_textmessage.displayFailureMessage(tr("You can only perfom this action in game window."))

			return
		end

		m_interface.gameMapPanel:scheduleBlockMouseRelease(300)
		g_game.useWith(arg_85_0.item:getItem(), var_85_8, arg_85_0.item:getItemSubType() or -1)
	end

	if arg_85_0.item and not g_ui.getCustomInputWidget() then
		if var_85_1 == var_0_25.SelectUseTarget then
			m_interface.startUseWith(arg_85_0.item:getItem(), arg_85_0.item:getItemSubType() or -1)
		end

		if var_85_1 == var_0_25.UseOnTarget then
			local var_85_11 = g_game.getAttackingCreature()

			if not var_85_11 then
				m_interface.startUseWith(arg_85_0.item:getItem(), arg_85_0.item:getItemSubType() or -1)
			else
				g_game.useWith(arg_85_0.item:getItem(), var_85_11, arg_85_0.item:getItemSubType() or -1)
			end
		end
	end

	if var_85_1 == var_0_25.chatText and arg_85_0.cache.sendAutomatic then
		if arg_85_0.cache.isSpell then
			if arg_85_0.cache.spellCastType == 1 then
				startSpellCastWith(arg_85_0)
			elseif arg_85_0.cache.spellCastType == 2 then
				castSpellAtScreenPos(arg_85_0, g_window.getMousePosition())
			elseif arg_85_0.cache.spellCastType == 3 then
				castSpellAtTarget(arg_85_0)
			else
				var_0_16[tostring(arg_85_0.cache.primaryGroup)] = true

				g_game.talk(arg_85_0.cache.param)
			end
		else
			if arg_85_0.cache.param:starts("hi") and not insertMessage(arg_85_0.cache.param) then
				g_game.talk(arg_85_0.cache.param)
			end

			modules.game_console.sendMessage(arg_85_0.cache.param)
		end

		modules.game_console.getConsole():setText("")
	elseif var_85_1 == var_0_25.chatText then
		modules.game_console.getConsole():setText(arg_85_0.cache.param)
		modules.game_console.getConsole():setCursorPos(#arg_85_0.cache.param)
	end
end

function onCheckKeyUp(arg_86_0)
	if getButtonCache(arg_86_0).isSpell then
		var_0_16[tostring(arg_86_0.cache.primaryGroup)] = nil
	end
end

function assignItemEvent(arg_87_0, arg_87_1)
	g_mouse.updateGrabber(var_0_4, "target")
	var_0_4:grabMouse()
	g_mouse.pushCursor("target")

	function var_0_4.onMouseRelease(arg_88_0, arg_88_1, arg_88_2)
		onAssignItem(arg_88_0, arg_88_1, arg_88_2, arg_87_0, arg_87_1)
	end
end

function onAssignItem(arg_89_0, arg_89_1, arg_89_2, arg_89_3, arg_89_4)
	g_mouse.updateGrabber(var_0_4, "target")
	var_0_4:ungrabMouse()
	g_mouse.popCursor("target")

	var_0_4.onMouseRelease = onDropActionButton

	local var_89_0 = var_0_5:recursiveGetChildByPos(arg_89_1, false)

	if not var_89_0 then
		return true
	end

	local var_89_1 = 0
	local var_89_2 = 0

	if var_89_0:getClassName() == "UIItem" and not var_89_0:isVirtual() and var_89_0:getItem() then
		var_89_1 = var_89_0:getItem():getId()
		var_89_2 = var_89_0:getItem():getTier()
	elseif var_89_0:getClassName() == "UIGameMap" then
		local var_89_3 = var_89_0:getTile(arg_89_1)

		if var_89_3 then
			var_89_1 = var_89_3:getTopUseThing():getId()
		end
	end

	local var_89_4 = g_things.getThingType(var_89_1)

	if not var_89_4 or not var_89_4:isPickupable() then
		modules.game_textmessage.displayFailureMessage(tr("Invalid object!"))

		return true
	end

	if arg_89_4 then
		assignMultiItem(arg_89_3, arg_89_4, var_89_1, var_89_2)
	else
		assignItem(arg_89_3, var_89_1, var_89_2)
	end
end

function getCastTypeFromPanel(arg_90_0, arg_90_1)
	if not arg_90_0 or not arg_90_0:isVisible() then
		return 0
	end

	local var_90_0 = arg_90_1 and arg_90_1:getSelectedWidget()

	if not var_90_0 then
		return 0
	end

	local var_90_1 = var_90_0:getId()

	if var_90_1 == "castCursor" then
		return 2
	elseif var_90_1 == "castTarget" then
		return 3
	end

	return 1
end

function selectCastTypeInPanel(arg_91_0, arg_91_1, arg_91_2)
	if not arg_91_0 or not arg_91_1 then
		return
	end

	if arg_91_2 == 2 then
		arg_91_1:selectWidget(arg_91_0.castCursor)
	elseif arg_91_2 == 3 then
		arg_91_1:selectWidget(arg_91_0.castTarget)
	else
		arg_91_1:selectWidget(arg_91_0.castCrosshair)
	end
end

function assignSpell(arg_92_0)
	local var_92_0 = UIRadioGroup.create()

	var_0_2 = g_ui.loadUI("spell", g_ui.getRootWidget())

	var_0_2:show()
	g_client.setInputLockWidget(var_0_2)
	var_0_2:raise()
	scheduleEvent(function()
		var_0_2:focus()
	end, 50)
	var_0_2:setText("Assign Spell to Action Button " .. arg_92_0:getId())

	local var_92_1 = var_0_2.contentPanel.castModePanel
	local var_92_2 = UIRadioGroup.create()

	var_92_2:addWidget(var_92_1.castCrosshair)
	var_92_2:addWidget(var_92_1.castCursor)
	var_92_2:addWidget(var_92_1.castTarget)
	var_92_2:selectWidget(var_92_1.castCrosshair)

	local function var_92_3(arg_94_0)
		local var_94_0 = not arg_94_0 and false

		if arg_94_0 then
			var_94_0 = arg_94_0.castOnPosition or false
		end

		var_92_1:setVisible(var_94_0)
		var_92_1:setHeight(var_94_0 and 54 or 0)
		var_0_2:setHeight(var_94_0 and 663 or 609)
	end

	var_92_3(arg_92_0.cache.spellData)

	local var_92_4 = modules.gamelib.SpellInfo.Default

	for iter_92_0, iter_92_1 in pairs(var_92_4) do
		if not table.contains(iter_92_1.vocations, translateVocation(var_0_6:getVocation())) then
			-- block empty
		else
			local var_92_5 = g_ui.createWidget("SpellPreview", var_0_2.contentPanel.spellList)
			local var_92_6 = SpellIcons[iter_92_1.icon][1]
			local var_92_7 = SpelllistSettings.Default.iconsFolder
			local var_92_8 = Spells.getImageClipNormal(var_92_6, "Default")

			var_92_0:addWidget(var_92_5)
			var_92_5:setId(iter_92_1.id)
			var_92_5:setText(iter_92_0 .. "\n" .. iter_92_1.words)

			var_92_5.voc = iter_92_1.vocations
			var_92_5.param = iter_92_1.parameter
			var_92_5.source = var_92_7
			var_92_5.clip = var_92_8
			var_92_5.spellData = iter_92_1

			var_92_5.image:setImageSource(var_92_5.source)
			var_92_5.image:setImageClip(var_92_5.clip)

			if iter_92_1.level then
				var_92_5.levelLabel:setVisible(true)
				var_92_5.levelLabel:setText(string.format("Level: %d", iter_92_1.level))

				if var_0_6:getLevel() < iter_92_1.level then
					var_92_5.image.gray:setVisible(true)
				end
			end

			local var_92_9 = Spells.getPrimaryGroup(iter_92_1)

			if var_92_9 ~= -1 then
				local var_92_10 = 1

				if var_92_9 == 2 then
					var_92_10 = 23 * (var_92_9 - 1)
				elseif var_92_9 == 3 then
					var_92_10 = 23 * (var_92_9 - 1) - 1
				end

				var_92_5.imageGroup:setImageClip(var_92_10 .. " 25 20 20")
				var_92_5.imageGroup:setVisible(true)
			end
		end
	end

	local var_92_11 = var_0_2.contentPanel.spellList:getChildren()

	table.sort(var_92_11, function(arg_95_0, arg_95_1)
		return arg_95_0:getText() < arg_95_1:getText()
	end)

	for iter_92_2, iter_92_3 in ipairs(var_92_11) do
		var_0_2.contentPanel.spellList:moveChildToIndex(iter_92_3, iter_92_2)
	end

	if arg_92_0.cache.spellData and not arg_92_0.cache.isRuneSpell then
		local var_92_12 = Spells.getSpellNameByWords(arg_92_0.cache.spellData.words)
		local var_92_13 = SpellIcons[arg_92_0.cache.spellData.icon][1]
		local var_92_14 = SpelllistSettings.Default.iconsFolder
		local var_92_15 = Spells.getImageClipNormal(var_92_13, "Default")

		var_0_2.contentPanel.preview:setText(var_92_12 .. "\n" .. arg_92_0.cache.spellData.words)
		var_0_2.contentPanel.preview.image:setImageSource(var_92_14)
		var_0_2.contentPanel.preview.image:setImageClip(var_92_15)
		var_0_2.contentPanel.paramLabel:setOn(arg_92_0.cache.spellData.parameter)
		var_0_2.contentPanel.paramText:setEnabled(arg_92_0.cache.spellData.parameter)

		if arg_92_0.cache.spellData.parameter then
			var_0_2.contentPanel.paramText:setText(arg_92_0.cache.castParam)

			if arg_92_0.cache.castParam then
				var_0_2.contentPanel.paramText:setCursorPos(#arg_92_0.cache.castParam)
			end
		end

		for iter_92_4, iter_92_5 in pairs(var_0_2.contentPanel.spellList:getChildren()) do
			if iter_92_5:getId() == tostring(arg_92_0.cache.spellData.id) then
				var_92_0:selectWidget(var_0_2.contentPanel.spellList:getChildren()[iter_92_4])
				var_0_2.contentPanel.spellList:ensureChildVisible(var_0_2.contentPanel.spellList:getChildren()[iter_92_4])

				break
			end
		end

		var_92_3(arg_92_0.cache.spellData)
		selectCastTypeInPanel(var_92_1, var_92_2, arg_92_0.cache.spellCastType)
	end

	function var_92_0.onSelectionChange(arg_96_0, arg_96_1)
		if arg_96_1 and var_0_2.contentPanel then
			var_0_2.contentPanel.preview:setText(arg_96_1:getText())
			var_0_2.contentPanel.preview.image:setImageSource(arg_96_1.source)
			var_0_2.contentPanel.preview.image:setImageClip(arg_96_1.clip)
			var_0_2.contentPanel.paramLabel:setOn(arg_96_1.param)
			var_0_2.contentPanel.paramText:setEnabled(arg_96_1.param)
			var_0_2.contentPanel.paramText:clearText()

			if arg_96_1:getText():lower():find("levitate") then
				var_0_2.contentPanel.paramText:setText("up|down")
			end

			var_0_2.contentPanel.spellList:ensureChildVisible(arg_96_0)
			var_92_3(arg_96_1.spellData)
		end
	end

	if var_0_2.contentPanel.spellList:getChildren() and not arg_92_0.cache.spellData then
		var_92_0:selectWidget(var_0_2.contentPanel.spellList:getChildren()[1])
	end

	local function var_92_16()
		g_client.setInputLockWidget(nil)
		var_0_2:destroy()
	end

	local function var_92_17(arg_98_0)
		local var_98_0 = var_92_0:getSelectedWidget()

		if not var_98_0 then
			var_92_16()

			return
		end

		local var_98_1, var_98_2 = string.match(arg_92_0:getId(), "(.*)%.(.*)")
		local var_98_3 = string.match(var_98_0:getText(), "\n(.*)")
		local var_98_4 = var_0_2.contentPanel.paramText:getText()
		local var_98_5 = var_98_3 .. " " .. var_98_4

		if string.find(var_98_5, "utevo res ina") then
			var_98_3 = "utevo res ina"
			var_98_4 = string.gsub(var_98_4, "ina ", "")
		end

		if var_98_4:lower():find("up|down") then
			var_0_2.contentPanel.paramText:setText("")
		end

		if not string.empty(var_98_4) then
			var_98_3 = var_98_3 .. " \"" .. var_98_4:gsub("\"", "") .. "\""
		end

		Options.createOrUpdateText(tonumber(var_98_1), tonumber(var_98_2), var_98_3, true, getCastTypeFromPanel(var_92_1, var_92_2))
		updateButton(arg_92_0)

		if arg_98_0 then
			g_client.setInputLockWidget(nil)
			var_0_2:destroy()
		end
	end

	function var_0_2.contentPanel.buttonOk.onClick()
		var_92_17(true)
	end

	function var_0_2.contentPanel.buttonApply.onClick()
		var_92_17(false)
	end

	var_0_2.contentPanel.buttonClose.onClick = var_92_16

	function var_0_2.onEnter()
		var_92_17(true)
	end

	var_0_2.onEscape = var_92_16

	if arg_92_0:getParent():getParent().locked then
		var_92_16()
	end
end

function assignMultiActionSpell(arg_102_0, arg_102_1)
	local var_102_0 = UIRadioGroup.create()

	var_0_2 = g_ui.loadUI("spell", g_ui.getRootWidget())

	var_0_2:show()
	g_client.setInputLockWidget(var_0_2)
	var_0_2:raise()
	scheduleEvent(function()
		var_0_2:focus()
	end, 50)
	var_0_2:setText("Assign Spell to Action Button " .. arg_102_0:getId())

	local var_102_1 = var_0_2.contentPanel.castModePanel
	local var_102_2 = UIRadioGroup.create()

	var_102_2:addWidget(var_102_1.castCrosshair)
	var_102_2:addWidget(var_102_1.castCursor)
	var_102_2:addWidget(var_102_1.castTarget)
	var_102_2:selectWidget(var_102_1.castCrosshair)

	local function var_102_3(arg_104_0)
		local var_104_0 = not arg_104_0 and false

		if arg_104_0 then
			var_104_0 = arg_104_0.castOnPosition or false
		end

		var_102_1:setVisible(var_104_0)
		var_102_1:setHeight(var_104_0 and 54 or 0)
		var_0_2:setHeight(var_104_0 and 663 or 609)
	end

	var_102_3(nil)

	local var_102_4 = modules.gamelib.SpellInfo.Default

	for iter_102_0, iter_102_1 in pairs(var_102_4) do
		if not table.contains(iter_102_1.vocations, translateVocation(var_0_6:getVocation())) then
			-- block empty
		else
			local var_102_5 = g_ui.createWidget("SpellPreview", var_0_2.contentPanel.spellList)
			local var_102_6 = SpellIcons[iter_102_1.icon][1]
			local var_102_7 = SpelllistSettings.Default.iconsFolder
			local var_102_8 = Spells.getImageClipNormal(var_102_6, "Default")

			var_102_0:addWidget(var_102_5)
			var_102_5:setId(iter_102_1.id)
			var_102_5:setText(iter_102_0 .. "\n" .. iter_102_1.words)

			var_102_5.voc = iter_102_1.vocations
			var_102_5.param = iter_102_1.parameter
			var_102_5.source = var_102_7
			var_102_5.clip = var_102_8
			var_102_5.spellData = iter_102_1

			var_102_5.image:setImageSource(var_102_5.source)
			var_102_5.image:setImageClip(var_102_5.clip)

			if iter_102_1.level then
				var_102_5.levelLabel:setVisible(true)
				var_102_5.levelLabel:setText(string.format("Level: %d", iter_102_1.level))

				if var_0_6:getLevel() < iter_102_1.level then
					var_102_5.image.gray:setVisible(true)
				end
			end

			local var_102_9 = Spells.getPrimaryGroup(iter_102_1)

			if var_102_9 ~= -1 then
				local var_102_10 = 1

				if var_102_9 == 2 then
					var_102_10 = 23 * (var_102_9 - 1)
				elseif var_102_9 == 3 then
					var_102_10 = 23 * (var_102_9 - 1) - 1
				end

				var_102_5.imageGroup:setImageClip(var_102_10 .. " 25 20 20")
				var_102_5.imageGroup:setVisible(true)
			end
		end
	end

	local var_102_11 = var_0_2.contentPanel.spellList:getChildren()

	table.sort(var_102_11, function(arg_105_0, arg_105_1)
		return arg_105_0:getText() < arg_105_1:getText()
	end)

	for iter_102_2, iter_102_3 in ipairs(var_102_11) do
		var_0_2.contentPanel.spellList:moveChildToIndex(iter_102_3, iter_102_2)
	end

	local var_102_12 = arg_102_0.cache.multiActions[arg_102_1]

	if not table.empty(var_102_12) and var_102_12.chatText then
		local var_102_13, var_102_14 = Spells.getSpellDataByParamWords(var_102_12.chatText:lower())

		if var_102_13 then
			local var_102_15 = SpellIcons[var_102_13.icon][1]
			local var_102_16 = SpelllistSettings.Default.iconsFolder
			local var_102_17 = Spells.getImageClipNormal(var_102_15, "Default")
			local var_102_18 = Spells.getSpellNameByWords(var_102_13.words)

			var_0_2.contentPanel.preview:setText(var_102_18 .. "\n" .. var_102_13.words:lower())
			var_0_2.contentPanel.preview.image:setImageSource(var_102_16)
			var_0_2.contentPanel.preview.image:setImageClip(var_102_17)
			var_0_2.contentPanel.paramLabel:setOn(var_102_13.parameter)
			var_0_2.contentPanel.paramText:setEnabled(var_102_13.parameter)

			if var_102_14 then
				local var_102_19 = var_102_14:gsub("\"", "")

				if not string.empty(var_102_19) then
					var_0_2.contentPanel.paramText:setText(var_102_19)
					var_0_2.contentPanel.paramText:setCursorPos(#var_102_19)
				end
			end

			for iter_102_4, iter_102_5 in pairs(var_0_2.contentPanel.spellList:getChildren()) do
				if iter_102_5:getId() == tostring(var_102_13.id) then
					var_102_0:selectWidget(var_0_2.contentPanel.spellList:getChildren()[iter_102_4])
					var_0_2.contentPanel.spellList:ensureChildVisible(var_0_2.contentPanel.spellList:getChildren()[iter_102_4])

					break
				end
			end

			var_102_3(var_102_13)
			selectCastTypeInPanel(var_102_1, var_102_2, var_102_12.spellCastType)
		end
	end

	function var_102_0.onSelectionChange(arg_106_0, arg_106_1)
		if arg_106_1 and var_0_2.contentPanel then
			var_0_2.contentPanel.preview:setText(arg_106_1:getText())
			var_0_2.contentPanel.preview.image:setImageSource(arg_106_1.source)
			var_0_2.contentPanel.preview.image:setImageClip(arg_106_1.clip)
			var_0_2.contentPanel.paramLabel:setOn(arg_106_1.param)
			var_0_2.contentPanel.paramText:setEnabled(arg_106_1.param)
			var_0_2.contentPanel.paramText:clearText()

			if arg_106_1:getText():lower():find("levitate") then
				var_0_2.contentPanel.paramText:setText("up|down")
			end

			var_0_2.contentPanel.spellList:ensureChildVisible(arg_106_0)
			var_102_3(arg_106_1.spellData)
		end
	end

	if var_0_2.contentPanel.spellList:getChildren() and not arg_102_0.cache.spellData then
		var_102_0:selectWidget(var_0_2.contentPanel.spellList:getChildren()[1])
	end

	local function var_102_20()
		g_client.setInputLockWidget(nil)
		var_0_2:destroy()
	end

	local function var_102_21(arg_108_0)
		local var_108_0 = var_102_0:getSelectedWidget()

		if not var_108_0 then
			var_102_20()

			return
		end

		local var_108_1, var_108_2 = string.match(arg_102_0:getId(), "(.*)%.(.*)")
		local var_108_3 = string.match(var_108_0:getText(), "\n(.*)")
		local var_108_4 = var_0_2.contentPanel.paramText:getText()
		local var_108_5 = var_108_3 .. " " .. var_108_4

		if string.find(var_108_5, "utevo res ina") then
			var_108_3 = "utevo res ina"
			var_108_4 = string.gsub(var_108_4, "ina ", "")
		end

		if var_108_4:lower():find("up|down") then
			var_0_2.contentPanel.paramText:setText("")
		end

		if not string.empty(var_108_4) then
			var_108_3 = var_108_3 .. " \"" .. var_108_4:gsub("\"", "") .. "\""
		end

		Options.createOrUpdateMultiText(tonumber(var_108_1), tonumber(var_108_2), arg_102_1, var_108_3, true, getCastTypeFromPanel(var_102_1, var_102_2))
		updateMultiButtonState(arg_102_0)
		assignMultiAction(arg_102_0)

		if arg_108_0 then
			g_client.setInputLockWidget(nil)
			var_0_2:destroy()
		end
	end

	function var_0_2.contentPanel.buttonOk.onClick()
		var_102_21(true)
	end

	function var_0_2.contentPanel.buttonApply.onClick()
		var_102_21(false)
	end

	var_0_2.contentPanel.buttonClose.onClick = var_102_20

	function var_0_2.onEnter()
		var_102_21(true)
	end

	var_0_2.onEscape = var_102_20

	if arg_102_0:getParent():getParent().locked then
		var_102_20()
	end
end

function assignText(arg_112_0)
	var_0_2 = g_ui.loadUI("text", g_ui.getRootWidget())

	var_0_2:show()
	g_client.setInputLockWidget(var_0_2)
	var_0_2:raise()
	scheduleEvent(function()
		var_0_2:focus()
	end, 50)
	var_0_2:setText("Assign Text to Action Button " .. arg_112_0:getId())

	function var_0_2.contentPanel.text.onTextChange(arg_114_0, arg_114_1)
		var_0_2.contentPanel.buttonOk:setEnabled(arg_114_1:len() > 0)
		var_0_2.contentPanel.buttonApply:setEnabled(arg_114_1:len() > 0)
	end

	var_0_2.contentPanel.checkPanel.tick:setChecked(true)
	var_0_2.contentPanel.text:setText(arg_112_0.cache.param)
	var_0_2.contentPanel.text:setCursorPos(#arg_112_0.cache.param)

	if #var_0_2.contentPanel.text:getText() > 0 then
		var_0_2.contentPanel.checkPanel.tick:setChecked(arg_112_0.cache.sendAutomatic)
	end

	local function var_112_0(arg_115_0)
		local var_115_0 = var_0_2.contentPanel.checkPanel.tick:isChecked()
		local var_115_1 = var_0_2.contentPanel.text:getText()
		local var_115_2 = Spells.getSpellFormatedName(var_115_1)
		local var_115_3, var_115_4 = string.match(arg_112_0:getId(), "(.*)%.(.*)")

		Options.createOrUpdateText(tonumber(var_115_3), tonumber(var_115_4), var_115_2, var_115_0)
		updateButton(arg_112_0)

		if arg_115_0 then
			scheduleEvent(function()
				g_client.setInputLockWidget(nil)
			end, 25)
			var_0_2:destroy()
		end
	end

	local function var_112_1()
		g_client.setInputLockWidget(nil)
		var_0_2:destroy()
	end

	function var_0_2.contentPanel.buttonOk.onClick()
		var_112_0(true)
	end

	function var_0_2.contentPanel.buttonApply.onClick()
		var_112_0(false)
	end

	var_0_2.contentPanel.buttonClose.onClick = var_112_1
	var_0_2.onEscape = var_112_1

	function var_0_2.onEnter()
		var_112_0(true)
	end

	var_0_2:insertLuaCall("onEnter")
	var_0_2:insertLuaCall("onEscape")

	if arg_112_0:getParent():getParent().locked then
		var_112_1()
	end
end

function assignMultiText(arg_121_0, arg_121_1)
	var_0_2 = g_ui.loadUI("text", g_ui.getRootWidget())

	var_0_2:show()
	g_client.setInputLockWidget(var_0_2)
	var_0_2:raise()
	scheduleEvent(function()
		var_0_2:focus()
	end, 50)
	var_0_2:setText("Assign Text to Action Button " .. arg_121_0:getId())

	function var_0_2.contentPanel.text.onTextChange(arg_123_0, arg_123_1)
		var_0_2.contentPanel.buttonOk:setEnabled(arg_123_1:len() > 0)
		var_0_2.contentPanel.buttonApply:setEnabled(arg_123_1:len() > 0)
	end

	local var_121_0 = arg_121_0.cache.multiActions[arg_121_1]

	var_0_2.contentPanel.checkPanel.tick:setChecked(true)

	if not table.empty(var_121_0) and var_121_0.chatText then
		var_0_2.contentPanel.text:setText(var_121_0.chatText)
		var_0_2.contentPanel.text:setCursorPos(#var_121_0.chatText)

		if #var_0_2.contentPanel.text:getText() > 0 then
			var_0_2.contentPanel.checkPanel.tick:setChecked(var_121_0.sendAutomatically)
		end
	end

	local function var_121_1(arg_124_0)
		local var_124_0 = var_0_2.contentPanel.checkPanel.tick:isChecked()
		local var_124_1 = var_0_2.contentPanel.text:getText()
		local var_124_2 = Spells.getSpellFormatedName(var_124_1)
		local var_124_3, var_124_4 = string.match(arg_121_0:getId(), "(.*)%.(.*)")

		Options.createOrUpdateMultiText(tonumber(var_124_3), tonumber(var_124_4), arg_121_1, var_124_2, var_124_0)
		updateMultiButtonState(arg_121_0)
		assignMultiAction(arg_121_0)

		if arg_124_0 then
			scheduleEvent(function()
				g_client.setInputLockWidget(nil)
			end, 25)
			var_0_2:destroy()
		end
	end

	local function var_121_2()
		g_client.setInputLockWidget(nil)
		var_0_2:destroy()
	end

	function var_0_2.contentPanel.buttonOk.onClick()
		var_121_1(true)
	end

	function var_0_2.contentPanel.buttonApply.onClick()
		var_121_1(false)
	end

	var_0_2.contentPanel.buttonClose.onClick = var_121_2
	var_0_2.onEscape = var_121_2

	function var_0_2.onEnter()
		var_121_1(true)
	end

	var_0_2:insertLuaCall("onEnter")
	var_0_2:insertLuaCall("onEscape")

	if arg_121_0:getParent():getParent().locked then
		var_121_2()
	end
end

function assignMultiItem(arg_130_0, arg_130_1, arg_130_2, arg_130_3, arg_130_4)
	if not var_0_8 then
		return true
	end

	local var_130_0 = arg_130_0:getParent():getParent()

	if arg_130_4 and var_130_0.locked or var_130_0.locked then
		updateButton(arg_130_0)

		return
	end

	local var_130_1 = UIRadioGroup.create()

	if var_0_2 then
		var_0_2:destroy()
	end

	var_0_2 = g_ui.loadUI("object", g_ui.getRootWidget())

	var_0_2:show()
	g_client.setInputLockWidget(var_0_2)
	var_0_2:raise()
	scheduleEvent(function()
		var_0_2:focus()
	end, 50)
	var_0_2:setText("Assign Object to Action Button " .. arg_130_0:getId())
	var_0_2:setId("assignItemWindow")

	function var_0_2.contentPanel.select.onClick()
		var_0_2:destroy()
		assignItemEvent(arg_130_0, arg_130_1)
	end

	local var_130_2 = arg_130_0.cache.multiActions[arg_130_1]
	local var_130_3 = table.empty(var_130_2)
	local var_130_4 = false

	if not var_130_3 and var_130_2.useObject and var_130_2.useObject ~= arg_130_2 then
		var_130_4 = true
	end

	var_0_2.contentPanel.item:setItemId(arg_130_2)

	local var_130_5 = var_0_2.contentPanel.item:getItem()

	if var_0_2.contentPanel.item:getItem() then
		var_0_2.contentPanel.item:getItem():setTier(arg_130_3)
	end

	var_0_2.contentPanel.checks.smart:setVisible(false)

	if var_130_5:getClothSlot() > 0 and (var_130_5:hasExpireStop() or getSmartCast(var_130_5:getId())) then
		var_0_2.contentPanel.checks.smart:setVisible(true)

		if var_130_2.useEquipSmartMode then
			var_0_2.contentPanel.checks.smart:setChecked(true)
		end
	end

	local var_130_6 = var_130_3 and "Use" or var_130_2.useType
	local var_130_7 = var_0_25[var_130_6] or 0

	for iter_130_0, iter_130_1 in ipairs(var_0_2.contentPanel.checks:getChildren()) do
		if iter_130_0 == 6 then
			-- block empty
		else
			var_130_1:addWidget(iter_130_1)
			iter_130_1:setEnabled(false)

			if iter_130_0 <= 4 and var_130_5:isMultiUse() then
				iter_130_1:setEnabled(true)

				if not var_130_1:getSelectedWidget() and not (var_130_5:getClothSlot() > 0) and (var_130_5:getClothSlot() ~= 0 or not (var_130_5:getClassification() > 0)) and (var_130_4 or var_130_7 == 0 or var_130_7 == iter_130_0 or var_130_7 and var_130_7 == 6) then
					var_130_1:selectWidget(iter_130_1)
				end
			end

			if iter_130_0 == 5 and canEquipItem(var_130_5) then
				iter_130_1:setEnabled(true)

				if not var_130_1:getSelectedWidget() and (var_130_4 or var_130_7 == 0 or var_130_7 == iter_130_0 or var_130_7 and var_130_7 == 6) then
					var_130_1:selectWidget(iter_130_1)
				end
			end

			if iter_130_0 == 7 and var_130_5:isUsable() and not var_130_5:isMultiUse() then
				iter_130_1:setEnabled(true)

				if not var_130_1:getSelectedWidget() and (var_130_4 or var_130_7 == 0 or var_130_7 == iter_130_0 - 1 or var_130_7 and var_130_7 == 6) then
					var_130_1:selectWidget(iter_130_1)
				end
			end

			function iter_130_1.onCheckChange(arg_133_0)
				if arg_133_0:getId() == "Equip" and not var_0_2.contentPanel.checks.smart:isEnabled() then
					var_0_2.contentPanel.checks.smart:setEnabled(true)
				elseif arg_133_0:getId() ~= "Equip" and var_0_2.contentPanel.checks.smart:isEnabled() then
					var_0_2.contentPanel.checks.smart:setChecked(false)
					var_0_2.contentPanel.checks.smart:setEnabled(false)
				end
			end
		end
	end

	var_0_2.contentPanel.buttonOk:setEnabled(var_130_5 and var_130_5:getId() > 100)
	var_0_2.contentPanel.buttonApply:setEnabled(var_130_5 and var_130_5:getId() > 100)

	arg_130_3 = arg_130_3 or arg_130_0.cache.upgradeTier or arg_130_3

	var_0_2.contentPanel.tier:setVisible(arg_130_3 and arg_130_3 > 0 or false)

	if arg_130_3 and arg_130_3 > 1 then
		var_0_2.contentPanel.tier:setImageClip(18 * (arg_130_3 - 1) .. " 0 18 16")
	end

	if not var_130_1:getSelectedWidget() then
		var_130_1:selectWidget(var_0_2.contentPanel.checks:getFirstChild())
	end

	local function var_130_8(arg_134_0)
		local var_134_0 = var_130_1:getSelectedWidget():getId()
		local var_134_1, var_134_2 = string.match(arg_130_0:getId(), "(.*)%.(.*)")
		local var_134_3 = getButtonCache(arg_130_0)
		local var_134_4 = var_0_17[var_134_3.itemId]

		if var_134_4 then
			for iter_134_0, iter_134_1 in pairs(var_134_4) do
				if arg_130_0 == iter_134_1 then
					table.remove(var_134_4, iter_134_0)
				end
			end
		end

		if var_130_5:getClassification() == 0 then
			arg_130_3 = nil
		end

		local var_134_5

		if var_0_2.contentPanel.checks.smart:isVisible() then
			var_134_5 = var_0_2.contentPanel.checks.smart:isChecked()
		end

		Options.createOrUpdateMultiAction(tonumber(var_134_1), tonumber(var_134_2), arg_130_1, var_134_0, arg_130_2, arg_130_3, var_134_5)
		updateMultiButtonState(arg_130_0)
		assignMultiAction(arg_130_0)

		if arg_134_0 then
			scheduleEvent(function()
				g_client.setInputLockWidget(nil)
			end, 25)
			var_0_2:destroy()
			var_130_1:destroy()
		end
	end

	local function var_130_9()
		g_client.setInputLockWidget(nil)
		updateButton(arg_130_0)
		var_0_2:destroy()
		var_130_1:destroy()
	end

	function var_0_2.contentPanel.buttonOk.onClick()
		var_130_8(true)
	end

	function var_0_2.onEnter()
		var_130_8(true)
	end

	function var_0_2.contentPanel.buttonApply.onClick()
		var_130_8(false)
	end

	var_0_2.contentPanel.buttonClose.onClick = var_130_9
	var_0_2.onEscape = var_130_9

	var_0_2:insertLuaCall("onEnter")

	if arg_130_0:getParent():getParent().locked then
		g_client.setInputLockWidget(nil)
		var_130_9()
	end
end

function assignItem(arg_140_0, arg_140_1, arg_140_2, arg_140_3)
	if not var_0_8 then
		return true
	end

	if not arg_140_0.item then
		updateButton(arg_140_0)

		return
	end

	local var_140_0 = arg_140_0:getParent():getParent()

	if arg_140_3 and var_140_0.locked or var_140_0.locked then
		updateButton(arg_140_0)

		return
	end

	local var_140_1 = UIRadioGroup.create()

	if var_0_2 then
		var_0_2:destroy()
	end

	var_0_2 = g_ui.loadUI("object", g_ui.getRootWidget())

	var_0_2:show()
	g_client.setInputLockWidget(var_0_2)
	var_0_2:raise()
	scheduleEvent(function()
		var_0_2:focus()
	end, 50)
	var_0_2:setText("Assign Object to Action Button " .. arg_140_0:getId())
	var_0_2:setId("assignItemWindow")

	function var_0_2.contentPanel.select.onClick()
		var_0_2:destroy()
		assignItemEvent(arg_140_0)
	end

	local var_140_2 = false

	if arg_140_0.item:getItemId() > 0 and arg_140_0.item:getItemId() ~= arg_140_1 then
		var_140_2 = true
	end

	var_0_2.contentPanel.item:setItemId(arg_140_1)

	local var_140_3 = var_0_2.contentPanel.item:getItem()

	if var_0_2.contentPanel.item:getItem() then
		var_0_2.contentPanel.item:getItem():setTier(arg_140_2)
	end

	var_0_2.contentPanel.checks.smart:setVisible(false)

	if var_140_3:getClothSlot() > 0 and (var_140_3:hasExpireStop() or getSmartCast(var_140_3:getId())) then
		var_0_2.contentPanel.checks.smart:setVisible(true)

		if arg_140_0.cache.smartMode and arg_140_0.cache.smartMode == true then
			var_0_2.contentPanel.checks.smart:setChecked(true)
		end
	end

	for iter_140_0, iter_140_1 in ipairs(var_0_2.contentPanel.checks:getChildren()) do
		if iter_140_0 == 6 then
			-- block empty
		else
			var_140_1:addWidget(iter_140_1)
			iter_140_1:setEnabled(false)

			if iter_140_0 <= 4 and var_140_3:isMultiUse() then
				iter_140_1:setEnabled(true)

				if not var_140_1:getSelectedWidget() and not (var_140_3:getClothSlot() > 0) and (var_140_3:getClothSlot() ~= 0 or not (var_140_3:getClassification() > 0)) and (var_140_2 or arg_140_0.cache.actionType == 0 or arg_140_0.cache.actionType == iter_140_0 or arg_140_0.cache.actionType and arg_140_0.cache.actionType == 6) then
					var_140_1:selectWidget(iter_140_1)
				end
			end

			if iter_140_0 == 5 and canEquipItem(var_140_3) then
				iter_140_1:setEnabled(true)

				local var_140_4 = var_140_1:getSelectedWidget()

				if not var_140_4 or var_140_4 and not var_140_4:isEnabled() then
					var_140_1:selectWidget(iter_140_1)
				end
			end

			if iter_140_0 == 7 and (var_140_3:isUsable() or var_140_3:getId() == 63314) and not var_140_3:isMultiUse() then
				iter_140_1:setEnabled(true)

				local var_140_5 = var_140_1:getSelectedWidget()

				if not var_140_5 or var_140_5 and not var_140_5:isEnabled() then
					var_140_1:selectWidget(iter_140_1)
				end
			end

			function iter_140_1.onCheckChange(arg_143_0)
				if arg_143_0:getId() == "Equip" and not var_0_2.contentPanel.checks.smart:isEnabled() then
					var_0_2.contentPanel.checks.smart:setEnabled(true)
				elseif arg_143_0:getId() ~= "Equip" and var_0_2.contentPanel.checks.smart:isEnabled() then
					var_0_2.contentPanel.checks.smart:setChecked(false)
					var_0_2.contentPanel.checks.smart:setEnabled(false)
				end
			end
		end
	end

	var_0_2.contentPanel.buttonOk:setEnabled(var_140_3 and var_140_3:getId() > 100)
	var_0_2.contentPanel.buttonApply:setEnabled(var_140_3 and var_140_3:getId() > 100)

	arg_140_2 = arg_140_2 or arg_140_0.cache.upgradeTier or arg_140_2

	var_0_2.contentPanel.tier:setVisible(arg_140_2 and arg_140_2 > 0 or false)

	if arg_140_2 and arg_140_2 > 1 then
		var_0_2.contentPanel.tier:setImageClip(18 * (arg_140_2 - 1) .. " 0 18 16")
	end

	if not var_140_1:getSelectedWidget() then
		var_140_1:selectWidget(var_0_2.contentPanel.checks:getFirstChild())
	end

	local function var_140_6(arg_144_0)
		local var_144_0 = var_140_1:getSelectedWidget():getId()
		local var_144_1, var_144_2 = string.match(arg_140_0:getId(), "(.*)%.(.*)")
		local var_144_3 = getButtonCache(arg_140_0)
		local var_144_4 = var_0_17[var_144_3.itemId]

		if var_144_4 then
			for iter_144_0, iter_144_1 in pairs(var_144_4) do
				if arg_140_0 == iter_144_1 then
					table.remove(var_144_4, iter_144_0)
				end
			end
		end

		if var_140_3:getClassification() == 0 then
			arg_140_2 = nil
		end

		local var_144_5

		if var_0_2.contentPanel.checks.smart:isVisible() then
			var_144_5 = var_0_2.contentPanel.checks.smart:isChecked()
		end

		Options.createOrUpdateAction(tonumber(var_144_1), tonumber(var_144_2), var_144_0, arg_140_1, arg_140_2, var_144_5)
		updateButton(arg_140_0)

		if arg_144_0 then
			scheduleEvent(function()
				g_client.setInputLockWidget(nil)
			end, 25)
			var_0_2:destroy()
			var_140_1:destroy()
		end
	end

	local function var_140_7()
		g_client.setInputLockWidget(nil)
		updateButton(arg_140_0)
		var_0_2:destroy()
		var_140_1:destroy()
	end

	function var_0_2.contentPanel.buttonOk.onClick()
		var_140_6(true)
	end

	function var_0_2.onEnter()
		var_140_6(true)
	end

	function var_0_2.contentPanel.buttonApply.onClick()
		var_140_6(false)
	end

	var_0_2.contentPanel.buttonClose.onClick = var_140_7
	var_0_2.onEscape = var_140_7

	var_0_2:insertLuaCall("onEnter")

	if arg_140_0:getParent():getParent().locked then
		g_client.setInputLockWidget(nil)
		var_140_7()
	end
end

function assignHotkey(arg_150_0)
	var_0_2 = g_ui.loadUI("hotkey", g_ui.getRootWidget())

	var_0_2:show()
	g_client.setInputLockWidget(var_0_2)
	var_0_2:raise()
	var_0_2:focus()

	local var_150_0 = arg_150_0:getParent():getParent().n
	local var_150_1
	local var_150_2 = (var_150_0 < 4 and "Bottom" or var_150_0 < 7 and "Left" or "Right") .. " Action Bar: Action Button " .. arg_150_0:getId()

	var_0_2:setText("Edit Hotkey for \"" .. var_150_2)
	var_0_2.desc:setText(var_0_2.desc:getText() .. var_150_2 .. "\"")
	g_keyboard.setComboLabel(var_0_2.display, arg_150_0.cache.hotkey or "")

	local var_150_3 = Options.isChatOnEnabled

	if var_150_3 then
		var_0_2.chatMode:setText("Mode: \"Chat On\"")
	else
		var_0_2.chatMode:setText("Mode: \"Chat Off\"")
	end

	var_0_2:grabKeyboard()

	function var_0_2.onKeyDown(arg_151_0, arg_151_1, arg_151_2, arg_151_3)
		manageKeyPress(arg_151_0, arg_151_1, arg_151_2, arg_151_3)
	end

	local function var_150_4()
		local var_152_0 = arg_150_0.cache.hotkey or ""

		if var_152_0 ~= "" then
			local var_152_1 = getUsedHotkeyButton(var_152_0)

			if var_152_1 then
				Options.removeHotkey(var_152_1:getId())
				g_keyboard.unbindKeyPress(var_152_0, nil, var_0_5)
				g_keyboard.unbindKeyDown(var_152_0, nil, var_0_5)
				g_keyboard.unbindKeyPress(var_152_0, nil, var_0_9)
				g_keyboard.unbindKeyDown(var_152_0, nil, var_0_9)
				updateButton(var_152_1)
			end
		end

		local var_152_2 = var_0_2.display.combo

		if var_152_2 == nil or #var_152_2 == 0 then
			if arg_150_0.cache.hotkey ~= "" then
				local var_152_3 = arg_150_0.cache.hotkey

				Options.removeHotkey(arg_150_0:getId())
				g_keyboard.unbindKeyPress(var_152_3, nil, var_0_5)
				g_keyboard.unbindKeyDown(var_152_3, nil, var_0_5)
				g_keyboard.unbindKeyPress(var_152_3, nil, var_0_9)
				g_keyboard.unbindKeyDown(var_152_3, nil, var_0_9)
				updateButton(arg_150_0)
			end

			g_client.setInputLockWidget(nil)
			var_0_2:destroy()

			return true
		end

		Options.clearHotkey(var_152_2)

		local var_152_4 = getUsedHotkeyButton(var_152_2)

		if var_152_4 then
			Options.removeHotkey(var_152_4:getId())
			g_keyboard.unbindKeyPress(var_152_2, nil, var_0_5)
			g_keyboard.unbindKeyDown(var_152_2, nil, var_0_5)
			g_keyboard.unbindKeyPress(var_152_2, nil, var_0_9)
			g_keyboard.unbindKeyDown(var_152_2, nil, var_0_9)
			updateButton(var_152_4)
		end

		if KeyBinds:hotkeyIsUsed(var_152_2) and var_152_2 ~= "" then
			local var_152_5 = KeyBind:getKeyBindByHotkey(var_152_2)

			Options.removeActionHotkey(var_150_3 and "chatOn" or "chatOff", var_152_5.jsonName)

			if var_152_5 then
				var_152_5:setFirstKey("")
				g_keyboard.unbindKeyDown(var_152_2, nil, var_0_5)
				g_keyboard.unbindKeyPress(var_152_2, nil, var_0_5)
				g_keyboard.unbindKeyDown(var_152_2, nil, var_0_9)
				g_keyboard.unbindKeyPress(var_152_2, nil, var_0_9)
			end
		end

		if m_settings.hotkeyIsUsed(var_152_2) then
			m_settings.removeCustomHotkey(var_152_2)
		end

		g_keyboard.bindKeyPress(var_152_2, function()
			onExecuteAction(arg_150_0, true, var_0_5)
		end, var_0_5)
		g_keyboard.bindKeyDown(var_152_2, function()
			onExecuteAction(arg_150_0, false, var_0_5)
		end, var_0_5)
		g_keyboard.bindKeyPress(var_152_2, function()
			onExecuteAction(arg_150_0, true, var_0_9)
		end, var_0_9)
		g_keyboard.bindKeyDown(var_152_2, function()
			onExecuteAction(arg_150_0, false, var_0_9)
		end, var_0_9)

		arg_150_0.cache.hotkey = var_152_2

		Options.updateActionBarHotkey("TriggerActionButton_" .. arg_150_0:getId(), var_152_2)
		updateButton(arg_150_0)
		scheduleEvent(function()
			g_client.setInputLockWidget(nil)
		end, 25)
		var_0_2:destroy()
	end

	local function var_150_5()
		local var_158_0 = g_keyboard.parseDisplayCombo(var_0_2.display:getText())

		Options.removeHotkey(arg_150_0:getId())

		if var_158_0 ~= "" then
			g_keyboard.unbindKeyPress(var_158_0, nil, var_0_5)
			g_keyboard.unbindKeyDown(var_158_0, nil, var_0_5)
			g_keyboard.unbindKeyPress(var_158_0, nil, var_0_9)
			g_keyboard.unbindKeyDown(var_158_0, nil, var_0_9)
		end

		g_client.setInputLockWidget(nil)
		updateButton(arg_150_0)
		g_keyboard.setComboLabel(var_0_2.display, "")
		var_0_2:destroy()
	end

	local function var_150_6()
		g_client.setInputLockWidget(nil)
		var_0_2:destroy()
	end

	var_0_2.buttonOk.onClick = var_150_4
	var_0_2.buttonClear.onClick = var_150_5
	var_0_2.buttonClose.onClick = var_150_6

	if arg_150_0:getParent():getParent().locked then
		g_client.setInputLockWidget(nil)
		var_150_6()
	end
end

function assignPassive(arg_160_0)
	local var_160_0 = UIRadioGroup.create()

	var_0_2 = g_ui.loadUI("passive", g_ui.getRootWidget())

	var_0_2:show()
	g_client.setInputLockWidget(var_0_2)
	var_0_2:raise()
	scheduleEvent(function()
		var_0_2:focus()
	end, 50)
	var_0_2:setText("Assign Passive to Action Button " .. arg_160_0:getId())

	for iter_160_0, iter_160_1 in pairs(PassiveAbilities) do
		local var_160_1 = g_ui.createWidget("PassivePreview", var_0_2.contentPanel.passiveList)

		var_160_0:addWidget(var_160_1)
		var_160_1:setId(iter_160_0)
		var_160_1:setText(iter_160_1.name)
		var_160_1.image:setImageSource(iter_160_1.icon)

		var_160_1.source = iter_160_1.icon
	end

	function var_160_0.onSelectionChange(arg_162_0, arg_162_1)
		if arg_162_1 then
			var_0_2.contentPanel.preview:setText(arg_162_1:getText())
			var_0_2.contentPanel.preview.image:setImageSource(arg_162_1.source)
			var_0_2.contentPanel.passiveList:ensureChildVisible(arg_162_0)
		end
	end

	if var_0_2.contentPanel.passiveList:getChildren() then
		var_160_0:selectWidget(var_0_2.contentPanel.passiveList:getChildren()[1])
		var_0_2.contentPanel.preview:setColor("$var-text-cip-color")
	end

	local function var_160_2(arg_163_0)
		local var_163_0 = var_160_0:getSelectedWidget()

		if not var_163_0 then
			return
		end

		local var_163_1, var_163_2 = string.match(arg_160_0:getId(), "(.*)%.(.*)")

		Options.createOrUpdatePassive(tonumber(var_163_1), tonumber(var_163_2), tonumber(var_163_0:getId()))
		updateButton(arg_160_0)

		if arg_163_0 then
			g_client.setInputLockWidget(nil)
			var_0_2:destroy()
		end
	end

	local function var_160_3()
		g_client.setInputLockWidget(nil)
		var_0_2:destroy()
	end

	function var_0_2.contentPanel.buttonOk.onClick()
		var_160_2(true)
	end

	function var_0_2.contentPanel.buttonApply.onClick()
		var_160_2(false)
	end

	var_0_2.contentPanel.buttonClose.onClick = var_160_3

	function var_0_2.onEnter()
		var_160_2(true)
	end

	var_0_2.onEscape = var_160_3

	var_0_2:insertLuaCall("onEnter")

	if arg_160_0:getParent():getParent().locked then
		g_client.setInputLockWidget(nil)
		var_160_3()
	end
end

function assignMultiAction(arg_168_0, arg_168_1)
	if not var_0_3 or var_0_3.button ~= arg_168_0 then
		if var_0_3 then
			if var_0_3.button then
				var_0_3.button:removeLuaCall("onScreenPositionChange")
			end

			var_0_3:destroy()
		end

		var_0_3 = g_ui.createWidget(getMultiActionLayout(arg_168_0:getParent():getParent().n), var_0_5)
		arg_168_0.multiPanel = var_0_3
		var_0_3.button = arg_168_0

		arg_168_0:insertLuaCall("onScreenPositionChange")

		function arg_168_0.onScreenPositionChange()
			if not var_0_3 then
				arg_168_0:removeLuaCall("onScreenPositionChange")

				arg_168_0.onVisibilityChange = nil

				return
			end

			var_0_3:setPosition(getMultiActionPosition(arg_168_0))
		end

		function arg_168_0.onVisibilityChange()
			if not var_0_3 then
				arg_168_0.onVisibilityChange = nil

				return
			end

			if not arg_168_0:isVisible() then
				var_0_3:destroy()

				var_0_3 = nil
				arg_168_0.multiPanel = nil

				arg_168_0:removeLuaCall("onScreenPositionChange")
			end
		end

		var_0_3:setPosition(getMultiActionPosition(arg_168_0))
	end

	local var_168_0, var_168_1 = string.match(arg_168_0:getId(), "(.*)%.(.*)")

	if not arg_168_1 and table.empty(arg_168_0.cache.multiActions) then
		if not string.empty(arg_168_0.cache.param) then
			arg_168_0.cache.multiActions = {
				{
					chatText = arg_168_0.cache.param,
					sendAutomatically = arg_168_0.cache.sendAutomatic,
					spellCastType = arg_168_0.cache.spellCastType
				},
				{},
				{}
			}

			Options.createOrUpdateMultiText(tonumber(var_168_0), tonumber(var_168_1), 1, arg_168_0.cache.param, arg_168_0.cache.sendAutomatic, arg_168_0.cache.spellCastType)
		elseif arg_168_0.cache.itemId and arg_168_0.cache.itemId > 100 then
			arg_168_0.cache.multiActions = {
				{
					useObject = arg_168_0.cache.itemId,
					useEquipSmartMode = arg_168_0.cache.smartMode,
					upgradeTier = arg_168_0.cache.upgradeTier,
					UseTypes = arg_168_0.cache.actionType
				},
				{},
				{}
			}

			Options.createOrUpdateMultiAction(tonumber(var_168_0), tonumber(var_168_1), 1, arg_168_0.cache.actionType, arg_168_0.cache.itemId, arg_168_0.cache.upgradeTier, arg_168_0.cache.smartMode)
		else
			arg_168_0.cache.multiActions = {
				{},
				{},
				{}
			}
		end

		arg_168_0.multiIcon:setVisible(true)
	end

	local function var_168_2(arg_171_0)
		if not arg_171_0 then
			return
		end

		if not arg_171_0.item or arg_171_0.item:isDestroyed() or not arg_171_0.item.text or not arg_171_0.item.text.gray then
			recreateMultiButtonItem(arg_171_0)
		end

		arg_171_0.item:mergeStyle({
			["$!on"] = {
				["image-clip"] = "0 0 34 34",
				["image-color"] = "#dfdfdf",
				["image-border"] = 0,
				["image-source"] = "/images/game/actionbar/actionbarslot"
			}
		})
		arg_171_0.item:setItemId(0)
		arg_171_0.item:setOn(false)
		arg_171_0.item.text.gray:setVisible(false)
		arg_171_0.item.text:setImageSource("")
		arg_171_0.item.text:setText("")
		arg_171_0.item:setDraggable(true)

		if arg_171_0.parameterText then
			arg_171_0.parameterText:setText("")
		end

		arg_171_0.cache = {}

		setupButtonTooltip(arg_171_0, true, true)
	end

	for iter_168_0, iter_168_1 in pairs(arg_168_0.cache.multiActions) do
		local var_168_3 = var_0_3:recursiveGetChildById("actionButton" .. iter_168_0)

		function var_168_3.onMouseRelease(arg_172_0, arg_172_1, arg_172_2)
			local var_172_0 = arg_168_0.cache.multiActions[iter_168_0]

			onMultiActionButtonMouseRelease(arg_172_0, arg_172_1, arg_172_2, arg_168_0, var_172_0)
		end

		var_168_2(var_168_3)
		getButtonCache(var_168_3)
		var_168_3.item:setDraggable(true)

		var_168_3.multiButtonIndex = iter_168_0
		var_168_3.parentButton = arg_168_0

		function var_168_3.item.onDragEnter(arg_173_0, arg_173_1)
			local var_173_0 = arg_168_0.cache.multiActions[iter_168_0]

			if not var_173_0 or table.empty(var_173_0) then
				return false
			end

			var_168_3.cooldown:setBorderWidth(1)

			var_168_3.cache.isDragging = true
			var_0_20 = var_168_3
			var_0_21 = arg_173_0

			onDragItem(arg_173_0, arg_173_1)

			-- idem ao onDragEnter do botao principal: sem true o engine nao registra o drag
			return true
		end

		function var_168_3.item.onDragMove(widget, mousePos)
			if not var_168_3.cache or not var_168_3.cache.isDragging then
				return false
			end

			onDragItem(widget, mousePos)

			return true
		end

		function var_168_3.item.onDragLeave(arg_174_0, arg_174_1, arg_174_2)
			if not var_168_3.cache or not var_168_3.cache.isDragging then
				return false
			end

			var_168_3.cache.isDragging = false

			onDragMultiActionItemLeave(arg_174_0, arg_174_2, var_168_3)

			var_0_20 = nil
			var_0_21 = nil
		end

		if not table.empty(iter_168_1) then
			var_168_3.item:mergeStyle({
				["$!on"] = {
					["image-clip"] = "0 0 22 23",
					["image-color"] = "#dfdfdf",
					["image-border"] = 3,
					["image-source"] = "/images/ui/button"
				}
			})

			if iter_168_1.useObject and var_0_6 then
				var_168_3.item:setItemId(iter_168_1.useObject, true)
				var_168_3.item:setOn(false)

				local var_168_4 = getSmartCast(iter_168_1.useObject)
				local var_168_5 = var_0_6:hasEquippedItemId(iter_168_1.useObject, iter_168_1.upgradeTier)
				local var_168_6 = var_168_4 and var_0_6:hasEquippedItemId(var_168_4, iter_168_1.upgradeTier)
				local var_168_7 = var_0_6:getInventoryCount(iter_168_1.useObject, iter_168_1.upgradeTier) + var_0_6:getInventoryCount(var_168_4, iter_168_1.upgradeTier)

				var_168_3.item:setItemCount(var_168_7)
				var_168_3.item.text.gray:setVisible(var_168_7 == 0)

				if var_168_3.cache.actionType == var_0_25.Equip and (not var_168_4 or var_168_3.cache.smartMode) then
					var_168_3.item:setChecked(var_168_7 ~= 0 and (var_168_5 or var_168_6))
				end
			elseif iter_168_1.chatText then
				local var_168_8, var_168_9 = Spells.getSpellDataByParamWords(iter_168_1.chatText:lower())

				if var_168_8 then
					local var_168_10 = SpellIcons[var_168_8.icon][1]
					local var_168_11 = SpelllistSettings.Default.iconsFolder
					local var_168_12 = Spells.getImageClipNormal(var_168_10, "Default")

					var_168_3.item.text:setImageSource(var_168_11)
					var_168_3.item.text:setImageClip(var_168_12)

					var_168_3.cache.isSpell = true
					var_168_3.cache.spellID = var_168_8.id
					var_168_3.cache.spellData = var_168_8
					var_168_3.cache.primaryGroup = var_168_8.group and Spells.getGroupIds(var_168_8)[1] or nil

					if var_168_9 then
						local var_168_13 = var_168_9:gsub("\"", "")

						var_168_3.parameterText:setText(short_text("\"" .. var_168_13, 4))

						var_168_3.cache.castParam = var_168_13
					end

					if not playerCanUseSpell(var_168_8) then
						var_168_3.item.text.gray:setVisible(true)
					end

					checkRemainSpellCooldown(var_168_3, var_168_8.id)
				else
					var_168_3.item.text:setText(short_text(iter_168_1.chatText, 15))
				end

				var_168_3.item:setOn(false)

				var_168_3.cache.param = iter_168_1.chatText
				var_168_3.cache.sendAutomatic = iter_168_1.sendAutomatically
				var_168_3.cache.spellCastType = iter_168_1.spellCastType or 0
				var_168_3.cache.actionType = var_0_25.chatText
			end

			setupButtonTooltip(var_168_3, false, true)
		end
	end
end

function getMultiActionLayout(arg_175_0)
	local var_175_0 = arg_175_0 >= 1 and arg_175_0 <= 3
	local var_175_1 = arg_175_0 >= 4 and arg_175_0 <= 6
	local var_175_2 = arg_175_0 >= 7 and arg_175_0 <= 9

	if var_175_0 then
		return "BottomMultiAction"
	elseif var_175_1 then
		return "LeftMultiAction"
	elseif var_175_2 then
		return "RightMultiAction"
	end

	return "BottomMultiAction"
end

function getMultiActionPosition(arg_176_0)
	local var_176_0 = arg_176_0:getParent():getParent().n
	local var_176_1 = arg_176_0:getPosition()
	local var_176_2 = var_176_0 >= 1 and var_176_0 <= 3
	local var_176_3 = var_176_0 >= 4 and var_176_0 <= 6
	local var_176_4 = var_176_0 >= 7 and var_176_0 <= 9

	if var_176_2 then
		var_176_1 = topoint(string.format("%s %s", arg_176_0:getX() - 29, arg_176_0:getY() - 116))
	elseif var_176_3 then
		var_176_1 = topoint(string.format("%s %s", arg_176_0:getX() + 34, arg_176_0:getY() - 29))
	elseif var_176_4 then
		var_176_1 = topoint(string.format("%s %s", arg_176_0:getX() - 116, arg_176_0:getY() - 29))
	end

	return var_176_1
end

function onMultiActionButtonMouseRelease(arg_177_0, arg_177_1, arg_177_2, arg_177_3, arg_177_4)
	if arg_177_2 ~= MouseRightButton then
		return
	end

	local var_177_0 = tonumber(string.match(arg_177_0:getId(), "actionButton(.*)"))
	local var_177_1 = g_ui.createWidget("PopupMenu")

	var_177_1:setGameMenu(true)
	var_177_1:addOption(arg_177_0.cache.isSpell and tr("Edit Spell") or tr("Assign Spell"), function()
		assignMultiActionSpell(arg_177_3, var_177_0)
	end)

	if arg_177_0.item and arg_177_0.item:getItemId() > 100 then
		var_177_1:addOption(tr("Edit Object"), function()
			assignMultiItem(arg_177_3, var_177_0, arg_177_0.item:getItemId())
		end)
	else
		var_177_1:addOption(tr("Assign Object"), function()
			assignItemEvent(arg_177_3, var_177_0)
		end)
	end

	var_177_1:addOption(arg_177_0.item.text:getText():len() > 0 and tr("Edit Text") or tr("Assign Text"), function()
		assignMultiText(arg_177_3, var_177_0)
	end)

	if not table.empty(arg_177_4) then
		var_177_1:addSeparator()
		var_177_1:addOption(tr("Clear Action"), function()
			if arg_177_3.cache.multiActions and arg_177_3.cache.multiActions[var_177_0] then
				arg_177_3.cache.multiActions[var_177_0] = {}
				arg_177_4 = {}

				assignMultiAction(arg_177_3, true)

				if table.empty(arg_177_3.cache.multiActions) then
					clearButton(arg_177_3, false)
					arg_177_3.multiIcon:setVisible(true)
				else
					updateButton(arg_177_3)
				end
			end
		end)
	end

	var_177_1:display(arg_177_1)
end

function manageKeyPress(arg_183_0, arg_183_1, arg_183_2, arg_183_3)
	local var_183_0 = determineKeyComboDesc(arg_183_1, arg_183_2, arg_183_3)
	local var_183_1 = {
		"Shift",
		"Ctrl",
		"Alt"
	}

	if table.contains(var_183_1, var_183_0) then
		g_keyboard.setComboLabel(arg_183_0.display, "")
		arg_183_0.warning:setVisible(false)
		arg_183_0.buttonOk:setEnabled(true)

		return true
	end

	local var_183_2 = var_183_0 == "HalfQuote" and "'" or var_183_0

	g_keyboard.setComboLabel(arg_183_0.display, var_183_2)

	arg_183_0.display.combo = var_183_0

	arg_183_0.warning:setVisible(false)
	arg_183_0.buttonOk:setEnabled(true)

	if isHotkeyUsed(var_183_0) then
		arg_183_0.warning:setVisible(true)
		arg_183_0.warning:setText("This hotkey is already in use and will be overwritten.")
	end

	if table.contains(blockedKeys, var_183_0) then
		arg_183_0.warning:setVisible(true)
		arg_183_0.warning:setText("This hotkey is already in use and cannot be overwritten.")
		arg_183_0.buttonOk:setEnabled(false)
	end

	return true
end

function clearButton(arg_184_0, arg_184_1)
	local var_184_0 = arg_184_0.cache.hotkey

	if arg_184_0.cache.cooldownEvent then
		removeEvent(arg_184_0.cache.cooldownEvent)
	end

	removeCooldown(arg_184_0)
	resetButtonCache(arg_184_0)

	if var_184_0 then
		arg_184_0.cache.hotkey = var_184_0

		g_keyboard.useSymbolFont(arg_184_0.hotkeyLabel, "verdanab-ttf-8")
		arg_184_0.hotkeyLabel:setText(translateDisplayHotkey(arg_184_0.cache.hotkey))
	end

	if arg_184_0.multiIcon then
		arg_184_0.multiIcon:setVisible(false)
	end

	if arg_184_0.spellHighlight then
		arg_184_0.spellHighlight:setVisible(false)
	end

	table.removevalue(var_0_18, arg_184_0)
	setupButtonTooltip(arg_184_0, true)

	if arg_184_1 then
		local var_184_1, var_184_2 = string.match(arg_184_0:getId(), "(.*)%.(.*)")

		Options.removeAction(tonumber(var_184_1), tonumber(var_184_2))
	end
end

function playerCanUseSpell(arg_185_0)
	if not g_game.isOnline() then
		return
	end

	if not arg_185_0 then
		return false
	end

	if arg_185_0.special and not var_0_12[tostring(arg_185_0.id)] then
		return false
	end

	if arg_185_0.needLearn and not var_0_13[tostring(arg_185_0.id)] then
		return false
	end

	if arg_185_0.mana and var_0_6:getMana() < arg_185_0.mana then
		return false
	end

	if arg_185_0.level and var_0_6:getLevel() < arg_185_0.level then
		return false
	end

	if arg_185_0.soul and var_0_6:getSoul() < arg_185_0.soul then
		return false
	end

	if arg_185_0.vocations and not table.contains(arg_185_0.vocations, translateVocation(var_0_6:getVocation())) then
		return false
	end

	return true
end

function getItemNameById(arg_186_0)
	for iter_186_0, iter_186_1 in pairs(var_0_10) do
		if iter_186_1[1]:getId() == arg_186_0 then
			return iter_186_1[2]
		end
	end

	return "this object"
end

function setupHotkeyButton(arg_187_0, arg_187_1)
	if not Options.currentHotkeySet then
		return
	end

	local var_187_0 = Options.isChatOnEnabled and Options.currentHotkeySet.chatOn or Options.currentHotkeySet.chatOff

	for iter_187_0, iter_187_1 in pairs(var_187_0) do
		if iter_187_1.actionsetting and iter_187_1.actionsetting.action == "TriggerActionButton_" .. arg_187_0:getId() then
			local var_187_1 = iter_187_1.keysequence

			if var_187_1 and not string.empty(var_187_1) then
				if not iter_187_1.secondary then
					arg_187_0.cache.hotkey = var_187_1
				end

				g_keyboard.unbindKeyPress(var_187_1, nil, var_0_5)
				g_keyboard.unbindKeyDown(var_187_1, nil, var_0_5)
				g_keyboard.unbindKeyUp(var_187_1, nil, var_0_5)
				g_keyboard.unbindKeyPress(var_187_1, nil, var_0_9)
				g_keyboard.unbindKeyDown(var_187_1, nil, var_0_9)
				g_keyboard.unbindKeyUp(var_187_1, nil, var_0_9)

				if not arg_187_1 then
					g_keyboard.bindKeyPress(var_187_1, function()
						onExecuteAction(arg_187_0, true, var_0_5)
					end, var_0_5)
					g_keyboard.bindKeyPress(var_187_1, function()
						onExecuteAction(arg_187_0, true, var_0_9)
					end, var_0_9)
				end

				g_keyboard.bindKeyDown(var_187_1, function()
					onExecuteAction(arg_187_0, false, var_0_5)
				end, var_0_5)
				g_keyboard.bindKeyUp(var_187_1, function()
					onCheckKeyUp(arg_187_0)
				end, var_0_5)
				g_keyboard.bindKeyDown(var_187_1, function()
					onExecuteAction(arg_187_0, false, var_0_9)
				end, var_0_9)
				g_keyboard.bindKeyUp(var_187_1, function()
					onCheckKeyUp(arg_187_0)
				end, var_0_9)
			end
		end
	end
end

function isHotkeyUsed(arg_194_0, arg_194_1)
	arg_194_1 = arg_194_1 or false

	if not arg_194_0 or not Options.currentHotkeySet then
		return false
	end

	local var_194_0 = Options.isChatOnEnabled and Options.currentHotkeySet.chatOn or Options.currentHotkeySet.chatOff

	for iter_194_0, iter_194_1 in pairs(var_194_0) do
		if iter_194_1.actionsetting and iter_194_1.keysequence then
			if arg_194_1 and iter_194_1.secondary and iter_194_1.keysequence:lower() == arg_194_0:lower() then
				return true
			end

			if not arg_194_1 and not iter_194_1.secondary and iter_194_1.keysequence:lower() == arg_194_0:lower() then
				return true
			end
		end
	end

	return false
end

function isHotkeyUsedByChat(arg_195_0, arg_195_1)
	if not arg_195_0 or not Options.currentHotkeySet then
		return false
	end

	local var_195_0 = Options.currentHotkeySet[arg_195_1]

	for iter_195_0, iter_195_1 in pairs(var_195_0) do
		if iter_195_1.actionsetting and iter_195_1.keysequence and iter_195_1.keysequence:lower() == arg_195_0:lower() then
			return true
		end
	end

	return false
end

function getUsedHotkeyButton(arg_196_0)
	for iter_196_0, iter_196_1 in pairs(var_0_1) do
		for iter_196_2, iter_196_3 in pairs(iter_196_1.tabBar:getChildren()) do
			local var_196_0 = iter_196_3.cache.hotkey

			if var_196_0 and var_196_0:lower() == arg_196_0:lower() then
				return iter_196_3
			end
		end
	end

	return nil
end

function switchChatMode(arg_197_0)
	Options.setChatMode(arg_197_0)
	KeyBinds:setupAndReset(Options.currentHotkeySetName, arg_197_0 and "chatOn" or "chatOff")

	for iter_197_0, iter_197_1 in pairs(var_0_1) do
		for iter_197_2, iter_197_3 in pairs(iter_197_1.tabBar:getChildren()) do
			if iter_197_3.cache.hotkey ~= "" then
				g_keyboard.unbindKeyPress(iter_197_3.cache.hotkey, nil, var_0_5)
				g_keyboard.unbindKeyDown(iter_197_3.cache.hotkey, nil, var_0_5)
				g_keyboard.unbindKeyPress(iter_197_3.cache.hotkey, nil, var_0_9)
				g_keyboard.unbindKeyDown(iter_197_3.cache.hotkey, nil, var_0_9)

				iter_197_3.cache.hotkey = nil

				iter_197_3.hotkeyLabel:setText("")
			end
		end
	end

	for iter_197_4, iter_197_5 in pairs(var_0_1) do
		for iter_197_6, iter_197_7 in pairs(iter_197_5.tabBar:getChildren()) do
			setupHotkeyButton(iter_197_7)

			if iter_197_7.cache.hotkey then
				g_keyboard.useSymbolFont(iter_197_7.hotkeyLabel, "verdanab-ttf-8")
				iter_197_7.hotkeyLabel:setText(translateDisplayHotkey(iter_197_7.cache.hotkey))
			end
		end
	end

	m_settings.CustomHotkeys.createList(true)
end

function updateVisibleWidgets()
	for iter_198_0, iter_198_1 in pairs(var_0_0) do
		if iter_198_1:isVisible() then
			local var_198_0 = iter_198_1.tabBar
			local var_198_1 = var_198_0:getChildren()
			local var_198_2 = iter_198_1.isVertical and var_198_0:getHeight() or var_198_0:getWidth()
			local var_198_3 = math.max(1, math.floor(var_198_2 / 36))
			local var_198_4 = iter_198_1.firstVisibleIndex or 1

			for iter_198_2, iter_198_3 in ipairs(var_198_1) do
				if var_198_4 <= iter_198_2 and iter_198_2 < var_198_4 + var_198_3 then
					iter_198_3:setVisible(true)

					iter_198_1.lastVisibleIndex = iter_198_2
				else
					iter_198_3:setVisible(false)
				end
			end
		end
	end
end

local function var_0_29(arg_199_0)
	for iter_199_0, iter_199_1 in ipairs(arg_199_0.tabBar:getChildren()) do
		if iter_199_1:isVisible() then
			return iter_199_1
		end
	end

	return nil
end

local function var_0_30(arg_200_0, arg_200_1)
	for iter_200_0, iter_200_1 in ipairs(arg_200_0.tabBar:getChildren()) do
		if arg_200_1 <= iter_200_0 and not iter_200_1:isVisible() then
			return iter_200_1
		end
	end

	return nil
end

local function var_0_31(arg_201_0)
	local var_201_0

	for iter_201_0, iter_201_1 in ipairs(arg_201_0.tabBar:getChildren()) do
		if iter_201_1:isVisible() then
			return var_201_0
		end

		var_201_0 = iter_201_1
	end

	return nil
end

local function var_0_32(arg_202_0)
	for iter_202_0, iter_202_1 in ipairs(arg_202_0.tabBar:getReverseChildren()) do
		if iter_202_1:isVisible() then
			return iter_202_1
		end
	end

	return nil
end

function moveActionButtons(arg_203_0)
	local var_203_0 = arg_203_0:getId()
	local var_203_1 = arg_203_0:getParent():getParent()
	local var_203_2 = var_203_1.actionScroll
	local var_203_3 = var_203_1.tabBar
	local var_203_4 = {
		var_203_1.prevPanel.prev,
		var_203_1.prevPanel.first,
		var_203_1.nextPanel.next,
		var_203_1.nextPanel.last
	}
	local var_203_5 = var_203_3:getChildren()
	local var_203_6 = var_203_3.getReverseChildren and var_203_3:getReverseChildren() or {}
	local var_203_7 = var_203_1.isVertical and var_203_3:getHeight() or var_203_3:getWidth()
	local var_203_8 = math.max(1, math.floor(var_203_7 / 36))

	if var_203_0 == "next" then
		local var_203_9 = var_0_29(var_203_1)

		if not var_203_9 then
			return
		end

		local var_203_10 = var_203_3:getChildIndex(var_203_9)
		local var_203_11 = var_0_30(var_203_1, var_203_10)

		if not var_203_11 then
			return
		end

		var_203_9:setVisible(false)
		var_203_11:setVisible(true)
		var_203_2:increment(36)

		var_203_1.firstVisibleIndex = var_203_3:getChildIndex(var_203_9) + 1
		var_203_1.lastVisibleIndex = var_203_3:getChildIndex(var_203_11)
	elseif var_203_0 == "prev" then
		local var_203_12 = var_0_31(var_203_1)
		local var_203_13 = var_0_32(var_203_1)

		if not var_203_12 then
			return
		end

		var_203_12:setVisible(true)
		var_203_13:setVisible(false)
		var_203_2:decrement(36)

		var_203_1.firstVisibleIndex = var_203_3:getChildIndex(var_203_12)
		var_203_1.lastVisibleIndex = var_203_3:getChildIndex(var_203_13) - 1
	elseif var_203_0 == "first" then
		for iter_203_0, iter_203_1 in ipairs(var_203_5) do
			iter_203_1:setVisible(iter_203_0 <= var_203_8)
		end

		var_203_1.firstVisibleIndex = 1
		var_203_1.lastVisibleIndex = var_203_3:getChildIndex(var_0_32(var_203_1))

		var_203_2:setValue(var_203_2:getMinimum())
	elseif var_203_0 == "last" then
		for iter_203_2, iter_203_3 in ipairs(var_203_6) do
			iter_203_3:setVisible(iter_203_2 <= var_203_8)
		end

		var_203_1.firstVisibleIndex = var_203_3:getChildIndex(var_0_29(var_203_1))
		var_203_1.lastVisibleIndex = #var_203_5

		var_203_2:setValue(var_203_2:getMaximum())
	end

	local var_203_14 = var_203_1.firstVisibleIndex ~= 1
	local var_203_15 = var_203_1.lastVisibleIndex ~= #var_203_5

	var_203_4[1]:setOn(var_203_14)
	var_203_4[2]:setOn(var_203_14)
	var_203_4[3]:setOn(var_203_15)
	var_203_4[4]:setOn(var_203_15)
end

function changeLockStatus(arg_204_0, arg_204_1)
	local var_204_0 = ({
		Bottom = {
			startPos = 1,
			option = "actionBarBottomLocked",
			endPos = 3
		},
		Left = {
			startPos = 4,
			option = "actionBarLeftLocked",
			endPos = 6
		},
		Right = {
			startPos = 7,
			option = "actionBarRightLocked",
			endPos = 9
		}
	})[arg_204_1]

	if not var_204_0 then
		return true
	end

	Options.clientOptions[var_204_0.option] = not Options.clientOptions[var_204_0.option]

	for iter_204_0 = var_204_0.startPos, var_204_0.endPos do
		var_0_0[iter_204_0].locked = not Options.actionBar[iter_204_0].isLocked
		Options.actionBar[iter_204_0].isLocked = not Options.actionBar[iter_204_0].isLocked
	end

	if Options.clientOptions[var_204_0.option] then
		arg_204_0:setIcon("/images/game/actionbar/locked")
	else
		arg_204_0:setIcon("/images/game/actionbar/unlocked")
	end
end

function unbindActionBarEvent(arg_205_0)
	for iter_205_0, iter_205_1 in pairs(arg_205_0.tabBar:getChildren()) do
		if iter_205_1.cache and iter_205_1.cache.hotkey then
			g_keyboard.unbindKeyPress(iter_205_1.cache.hotkey, nil, var_0_5)
			g_keyboard.unbindKeyDown(iter_205_1.cache.hotkey, nil, var_0_5)
			g_keyboard.unbindKeyPress(iter_205_1.cache.hotkey, nil, var_0_9)
			g_keyboard.unbindKeyDown(iter_205_1.cache.hotkey, nil, var_0_9)
		end

		if iter_205_1.cache.cooldownEvent then
			removeEvent(iter_205_1.cache.cooldownEvent)
		end

		resetButtonCache(iter_205_1)
	end
end

function configureActionBar(arg_206_0, arg_206_1)
	if not g_game.isOnline() then
		return
	end

	local var_206_0 = string.find(arg_206_0, "Bottom") ~= nil
	local var_206_1 = string.find(arg_206_0, "Left") ~= nil
	local var_206_2 = string.find(arg_206_0, "Right") ~= nil
	local var_206_3 = tonumber(string.sub(arg_206_0, -1))

	if var_206_0 then
		local var_206_4 = var_0_0[var_206_3]

		if not var_206_4 then
			return true
		end

		var_206_4:setVisible(arg_206_1)
		var_206_4:setOn(arg_206_1)

		Options.actionBar[var_206_3].isVisible = arg_206_1
		Options.clientOptions["actionBarShowBottom" .. var_206_3] = arg_206_1
		Options.actionBar[var_206_3].created = true

		resizeLockButtons()
		unbindActionBarEvent(var_206_4)

		var_0_8 = false

		setupActionBar(var_206_3)

		var_0_8 = true

		if arg_206_1 then
			table.insert(var_0_1, var_206_4)
		else
			for iter_206_0, iter_206_1 in pairs(var_0_0) do
				if iter_206_1:getId() == var_206_4:getId() then
					table.remove(var_0_1, iter_206_0)
				end
			end
		end

		scheduleEvent(function()
			modules.game_actionbar.updateVisibleWidgets()
		end, 10)

		return
	end

	if var_206_1 then
		local var_206_5 = var_0_0[var_206_3 + 3]

		if not var_206_5 then
			return true
		end

		var_206_5:setVisible(arg_206_1)
		var_206_5:setOn(arg_206_1)

		Options.actionBar[var_206_3 + 3].isVisible = arg_206_1
		Options.clientOptions["actionBarShowLeft" .. var_206_3] = arg_206_1

		resizeLockButtons()
		unbindActionBarEvent(var_206_5)

		var_0_8 = false

		setupActionBar(var_206_3 + 3)

		var_0_8 = true

		if arg_206_1 then
			table.insert(var_0_1, var_206_5)
		else
			for iter_206_2, iter_206_3 in pairs(var_0_0) do
				if iter_206_3:getId() == var_206_5:getId() then
					table.remove(var_0_1, iter_206_2)
				end
			end
		end

		scheduleEvent(function()
			modules.game_actionbar.updateVisibleWidgets()
		end, 10)

		return
	end

	if var_206_2 then
		local var_206_6 = var_0_0[var_206_3 + 6]

		if not var_206_6 then
			return true
		end

		var_206_6:setVisible(arg_206_1)
		var_206_6:setOn(arg_206_1)

		Options.actionBar[var_206_3 + 6].isVisible = arg_206_1
		Options.clientOptions["actionBarShowRight" .. var_206_3] = arg_206_1

		resizeLockButtons()
		unbindActionBarEvent(var_206_6)

		var_0_8 = false

		setupActionBar(var_206_3 + 6)

		var_0_8 = true

		if arg_206_1 then
			table.insert(var_0_1, var_206_6)
		else
			for iter_206_4, iter_206_5 in pairs(var_0_0) do
				if iter_206_5:getId() == var_206_6:getId() then
					table.remove(var_0_1, iter_206_4)
				end
			end
		end

		scheduleEvent(function()
			modules.game_actionbar.updateVisibleWidgets()
		end, 10)

		return
	end
end

function resetActionBar()
	if not var_0_6 then
		var_0_6 = g_game.getLocalPlayer()
	end

	if var_0_20 and var_0_21 then
		resetDragWidget(var_0_21, var_0_20)

		var_0_21 = nil
		var_0_20 = nil
	end

	var_0_8 = false

	for iter_210_0, iter_210_1 in pairs(var_0_1) do
		for iter_210_2, iter_210_3 in pairs(iter_210_1.tabBar:getChildren()) do
			if iter_210_3.cache.hotkey then
				g_keyboard.unbindKeyPress(iter_210_3.cache.hotkey, nil, var_0_5)
				g_keyboard.unbindKeyDown(iter_210_3.cache.hotkey, nil, var_0_5)
				g_keyboard.unbindKeyPress(iter_210_3.cache.hotkey, nil, var_0_9)
				g_keyboard.unbindKeyDown(iter_210_3.cache.hotkey, nil, var_0_9)

				iter_210_3.cache.hotkey = nil

				iter_210_3.hotkeyLabel:setText("")
			end

			clearButton(iter_210_3, false)
			resetButtonCache(iter_210_3)
			updateButton(iter_210_3)
		end
	end

	var_0_8 = true
end

function resetSlots(arg_211_0)
	for iter_211_0, iter_211_1 in pairs(var_0_1) do
		if iter_211_1:getId() == "actionbar." .. arg_211_0 then
			for iter_211_2, iter_211_3 in pairs(iter_211_1.tabBar:getChildren()) do
				if iter_211_3.cache.hotkey then
					g_keyboard.unbindKeyPress(iter_211_3.cache.hotkey, nil, var_0_5)
					g_keyboard.unbindKeyDown(iter_211_3.cache.hotkey, nil, var_0_5)
					g_keyboard.unbindKeyPress(iter_211_3.cache.hotkey, nil, var_0_9)
					g_keyboard.unbindKeyDown(iter_211_3.cache.hotkey, nil, var_0_9)

					iter_211_3.cache.hotkey = nil

					iter_211_3.hotkeyLabel:setText("")
					Options.removeHotkey(iter_211_3:getId())
				end

				clearButton(iter_211_3, false)
				resetButtonCache(iter_211_3)
			end

			break
		end
	end
end

function getButtonById(arg_212_0)
	for iter_212_0, iter_212_1 in pairs(var_0_0) do
		for iter_212_2, iter_212_3 in pairs(iter_212_1.tabBar:getChildren()) do
			if iter_212_3:getId() == arg_212_0 then
				return iter_212_3
			end
		end
	end

	return nil
end

function getButtonBySpellId(arg_213_0)
	if not arg_213_0 then
		return nil
	end

	for iter_213_0, iter_213_1 in pairs(var_0_0) do
		for iter_213_2, iter_213_3 in pairs(iter_213_1.tabBar:getChildren()) do
			local var_213_0 = getButtonCache(iter_213_3)

			if var_213_0.spellID and var_213_0.spellID == arg_213_0 then
				return iter_213_3
			end

			if not table.empty(var_213_0.multiActions) then
				for iter_213_4, iter_213_5 in pairs(var_213_0.multiActions) do
					if iter_213_5.chatText then
						local var_213_1, var_213_2 = Spells.getSpellDataByParamWords(iter_213_5.chatText:lower())

						if var_213_1 and var_213_1.id == arg_213_0 then
							return iter_213_3
						end
					end
				end
			end
		end
	end

	return nil
end

function hasButtonWithSpellId(arg_214_0)
	return getButtonBySpellId(arg_214_0) ~= nil
end

function onDragSpellLeave(arg_215_0, arg_215_1, arg_215_2)
	if not arg_215_2 then
		return true
	end

	local var_215_0 = arg_215_2:getParent():getId()
	local var_215_1 = tonumber(string.match(var_215_0 or "", "actionButton(%d)"))

	if var_215_1 and var_215_1 >= 1 and var_215_1 <= 3 then
		local var_215_2 = arg_215_2:getParent():getParent()

		if var_215_2 and var_215_2.button then
			local var_215_3 = var_215_2.button
			local var_215_4, var_215_5 = string.match(var_215_3:getId(), "(.*)%.(.*)")

			Options.createOrUpdateMultiText(tonumber(var_215_4), tonumber(var_215_5), var_215_1, arg_215_1, true)
			updateMultiButtonState(var_215_3)
			assignMultiAction(var_215_3)

			return true
		end
	end

	local var_215_6 = getButtonById(arg_215_2:getParent():getId())

	if not var_215_6 then
		return true
	end

	if var_215_6:getParent():getParent().locked then
		return true
	end

	local var_215_7, var_215_8 = string.match(var_215_6:getId(), "(.*)%.(.*)")

	Options.createOrUpdateText(tonumber(var_215_7), tonumber(var_215_8), arg_215_1, true)
	updateButton(var_215_6)
end

function updateVisibleOptions(arg_216_0, arg_216_1)
	for iter_216_0, iter_216_1 in pairs(var_0_1) do
		local var_216_0 = iter_216_1.tabBar:getChildren()

		for iter_216_2, iter_216_3 in pairs(var_216_0) do
			if not iter_216_3:isVisible() then
				-- block empty
			else
				if arg_216_0 == "hotkey" then
					iter_216_3.hotkeyLabel:setVisible(arg_216_1)
				elseif arg_216_0 == "amount" then
					iter_216_3.item:setShowCount(arg_216_1)
				elseif arg_216_0 == "parameter" then
					iter_216_3.parameterText:setVisible(arg_216_1)
				end

				if arg_216_0 == "tooltip" then
					if not arg_216_1 then
						iter_216_3.item:setTooltip("")
					else
						setupButtonTooltip(iter_216_3, false)
					end
				end
			end
		end
	end
end

function toggleCooldownOption()
	for iter_217_0, iter_217_1 in pairs(var_0_1) do
		for iter_217_2, iter_217_3 in pairs(iter_217_1.tabBar:getChildren()) do
			local var_217_0 = getButtonCache(iter_217_3)

			if not var_217_0.isSpell and not var_217_0.isRuneSpell then
				-- block empty
			else
				iter_217_3.cooldown:showTime(m_settings.getOption("cooldownSecond"))
				iter_217_3.cooldown:showProgress(m_settings.getOption("graphicalCooldown"))
			end
		end
	end
end

function onReleaseActionKeys()
	var_0_16 = {}
end

function onReleaseDraggingActionBar()
	if not var_0_20 or not var_0_21 then
		return true
	end

	getButtonCache(var_0_20).isDragging = false

	onDragItemLeave(var_0_21, g_window.getMousePosition(), var_0_20)

	var_0_8 = true
	var_0_20 = nil
	var_0_21 = nil
end

function isHotkeyGroupPressed(arg_220_0)
	return var_0_16[tostring(arg_220_0)] ~= nil
end

function canEquipItem(arg_221_0)
	if arg_221_0:getClothSlot() == 0 and (arg_221_0:getClassification() > 0 or arg_221_0:isAmmo() or getSmartCast(arg_221_0:getId())) then
		return true
	end

	if arg_221_0:getClothSlot() > 0 or arg_221_0:getClothSlot() == 0 and arg_221_0:hasWearout() then
		return true
	end

	return false
end

function onSearchTextChange(arg_222_0)
	local var_222_0 = var_0_2:recursiveGetChildById("spellList")

	for iter_222_0, iter_222_1 in pairs(var_222_0:getChildren()) do
		if iter_222_1:getText():lower():find(arg_222_0:lower()) or arg_222_0 == "" or #arg_222_0 < 3 then
			iter_222_1:setVisible(true)
		else
			iter_222_1:setVisible(false)
		end
	end
end

function onClearSearchText()
	var_0_2:recursiveGetChildById("searchText"):setText("")
end

function removeHotkey(arg_224_0)
	local var_224_0 = getUsedHotkeyButton(arg_224_0)

	if not var_224_0 then
		return
	end

	Options.removeHotkey(var_224_0:getId())
	g_keyboard.unbindKeyPress(arg_224_0, nil, m_interface.getRootPanel())
	updateButton(var_224_0)
end

function updateButtonState(arg_225_0)
	if not arg_225_0 then
		return
	end

	if not var_0_6 then
		var_0_6 = g_game.getLocalPlayer()
	end

	if not var_0_6 then
		return
	end

	if not arg_225_0.item then
		return
	end

	arg_225_0:recursiveGetChildById("activeSpell"):setVisible(false)

	if arg_225_0.cache.isSpell then
		setupButtonTooltip(arg_225_0, false)
		arg_225_0.item.text.gray:setVisible(not playerCanUseSpell(arg_225_0.cache.spellData))

		local var_225_0 = arg_225_0.cache.spellData.id
		local var_225_1 = var_0_6:isInstanceActive(var_225_0)

		arg_225_0:recursiveGetChildById("activeSpell"):setVisible(var_225_1)
	elseif arg_225_0.cache.itemId ~= 0 then
		local var_225_2 = getSmartCast(arg_225_0.cache.itemId)
		local var_225_3 = var_0_6:hasEquippedItemId(arg_225_0.cache.itemId, arg_225_0.cache.upgradeTier)
		local var_225_4 = var_225_2 and var_0_6:hasEquippedItemId(var_225_2, arg_225_0.cache.upgradeTier)
		local var_225_5 = var_0_6:getInventoryCount(arg_225_0.cache.itemId, arg_225_0.cache.upgradeTier) + var_0_6:getInventoryCount(var_225_2, arg_225_0.cache.upgradeTier)

		if arg_225_0.cache.actionType == var_0_25.Equip and (not var_225_2 or arg_225_0.cache.smartMode) then
			arg_225_0.item:setChecked(var_225_5 ~= 0 and (var_225_3 or var_225_4))
		end

		arg_225_0.item.gray:setVisible(var_225_5 == 0)
		arg_225_0.item:setItemCount(var_225_5)
		setupButtonTooltip(arg_225_0, false)

		if arg_225_0.cache.smartMode then
			local var_225_6 = getActiveSmartCast(arg_225_0.cache.itemId) or arg_225_0.cache.itemId
			local var_225_7 = getInactiveSmartCast(arg_225_0.cache.itemId) or arg_225_0.cache.itemId

			if var_0_6:hasEquippedItemId(var_225_6, arg_225_0.cache.upgradeTier) then
				arg_225_0.item:setItemId(var_225_6, true)

				arg_225_0.cache.itemId = var_225_6
			else
				arg_225_0.item:setItemId(var_225_7, true)

				arg_225_0.cache.itemId = var_225_7
			end
		end
	end
end

local function var_0_33(arg_226_0)
	local var_226_0 = var_0_14[arg_226_0]

	if var_226_0 and var_226_0.startTime + var_226_0.exhaustion > g_clock.millis() then
		return true
	end

	return false
end

local function var_0_34(arg_227_0)
	if not arg_227_0 or not arg_227_0.group then
		return 0
	end

	local var_227_0 = Spells.getGroupIds(arg_227_0)

	if not var_227_0 then
		return 0
	end

	local var_227_1 = 0

	for iter_227_0, iter_227_1 in pairs(var_227_0) do
		local var_227_2 = var_0_15[iter_227_1]

		if var_227_2 then
			local var_227_3 = var_227_2.startTime + var_227_2.exhaustion - g_clock.millis()

			if var_227_3 > 0 and var_227_1 < var_227_3 then
				var_227_1 = var_227_3
			end
		end
	end

	return var_227_1
end

local function var_0_35(arg_228_0)
	return var_0_34(arg_228_0) > 0
end

local function var_0_36(arg_229_0, arg_229_1, arg_229_2)
	if table.empty(arg_229_0) then
		return nil
	end

	local var_229_0
	local var_229_1
	local var_229_2 = math.huge
	local var_229_3
	local var_229_4 = true
	local var_229_5
	local var_229_6 = 0

	for iter_229_0, iter_229_1 in ipairs(arg_229_0) do
		if not iter_229_1 or table.empty(iter_229_1) then
			-- block empty
		elseif iter_229_1.chatText then
			local var_229_7 = Spells.getSpellDataByParamWords(iter_229_1.chatText:lower())

			if var_229_7 then
				var_229_6 = var_229_6 + 1

				if not var_229_5 then
					var_229_5 = var_229_7
				elseif var_229_5.id ~= var_229_7.id then
					var_229_4 = false
				end

				local var_229_8 = playerCanUseSpell(var_229_7)

				if not var_229_8 and var_229_4 and var_229_6 == 1 then
					if not var_229_3 then
						var_229_3 = iter_229_1
					end
				elseif not var_229_8 then
					-- block empty
				else
					var_229_3 = var_229_3 or iter_229_1

					local var_229_9 = var_0_33(var_229_7.id)
					local var_229_10 = var_0_35(var_229_7)

					if not (var_229_9 or var_229_10) then
						if not var_229_0 then
							var_229_0 = iter_229_1
						end
					else
						local var_229_11 = 0
						local var_229_12 = var_0_14[var_229_7.id]

						if var_229_12 then
							local var_229_13 = var_229_12.startTime + var_229_12.exhaustion - g_clock.millis()

							if var_229_13 > 0 then
								var_229_11 = var_229_13
							end
						end

						local var_229_14 = var_0_34(var_229_7)
						local var_229_15 = math.max(var_229_11, var_229_14)

						if var_229_15 > 0 and var_229_15 < var_229_2 then
							var_229_2 = var_229_15
							var_229_1 = iter_229_1
						end
					end
				end
			else
				var_229_3 = var_229_3 or iter_229_1

				if not var_229_0 then
					var_229_0 = iter_229_1
				end
			end
		elseif iter_229_1.useObject then
			local var_229_16 = iter_229_1.useObject
			local var_229_17 = iter_229_1.upgradeTier or 0
			local var_229_18 = getSmartCast(var_229_16)
			local var_229_19 = var_0_6:getInventoryCount(var_229_16, var_229_17) + var_0_6:getInventoryCount(var_229_18, var_229_17)

			var_229_3 = var_229_3 or iter_229_1

			local var_229_20 = Spells.getRuneSpellByItem(var_229_16)

			if var_229_20 then
				local var_229_21 = var_0_33(var_229_20.id)
				local var_229_22 = var_0_35(var_229_20)

				if not (var_229_21 or var_229_22) and var_229_19 > 0 then
					if not var_229_0 then
						var_229_0 = iter_229_1
					end
				elseif var_229_19 > 0 then
					local var_229_23 = 0
					local var_229_24 = var_0_14[var_229_20.id]

					if var_229_24 then
						local var_229_25 = var_229_24.startTime + var_229_24.exhaustion - g_clock.millis()

						if var_229_25 > 0 then
							var_229_23 = var_229_25
						end
					end

					local var_229_26 = var_0_34(var_229_20)
					local var_229_27 = math.max(var_229_23, var_229_26)

					if var_229_27 > 0 and var_229_27 < var_229_2 then
						var_229_2 = var_229_27
						var_229_1 = iter_229_1
					end
				end
			elseif var_229_19 > 0 then
				var_229_0 = var_229_0 or iter_229_1
			end
		end
	end

	if var_229_0 then
		return var_229_0
	elseif var_229_1 then
		return var_229_1
	else
		return var_229_3
	end
end

function updateMultiButtonState(arg_230_0, arg_230_1)
	if not arg_230_0 or not arg_230_0.item or not var_0_6 or not arg_230_0.cache then
		return
	end

	if table.empty(arg_230_0.cache.multiActions) then
		updateButton(arg_230_0)
	end

	local var_230_0

	if arg_230_1 and arg_230_0.cache.isSpell and arg_230_0.cache.spellID then
		var_230_0 = arg_230_0.cache.spellID
	elseif arg_230_0.cache.isSpell and arg_230_0.cache.spellID and var_0_33(arg_230_0.cache.spellID) then
		var_230_0 = arg_230_0.cache.spellID
	end

	local var_230_1 = var_0_36(arg_230_0.cache.multiActions, var_230_0, arg_230_1) or arg_230_0.cache.multiActions[1]

	if var_230_1.chatText and arg_230_0.cache.param == var_230_1.chatText and arg_230_0.cache.sendAutomatic == var_230_1.sendAutomatically and (arg_230_0.cache.spellCastType or 0) == (var_230_1.spellCastType or 0) and arg_230_0.cache.actionType == var_0_25.chatText then
		return
	end

	local function var_230_2(arg_231_0)
		arg_231_0.cache.isSpell = false
		arg_231_0.cache.spellID = 0
		arg_231_0.cache.spellData = nil
		arg_231_0.cache.primaryGroup = nil

		arg_231_0.item.text:setImageSource("")
		arg_231_0.item.text:clearText()
	end

	removeCooldown(arg_230_0)

	if var_230_1.useObject then
		var_230_2(arg_230_0)
		arg_230_0.item:setItemId(var_230_1.useObject, true)
		arg_230_0.item:setOn(true)

		arg_230_0.cache.itemId = var_230_1.useObject
		arg_230_0.cache.upgradeTier = var_230_1.upgradeTier or 0
		arg_230_0.cache.smartMode = var_230_1.useEquipSmartMode or false
		arg_230_0.cache.actionType = var_0_25[var_230_1.useType] or var_0_25.Use

		setupButtonTooltip(arg_230_0, false)

		local var_230_3 = getSmartCast(arg_230_0.cache.itemId)
		local var_230_4 = var_0_6:hasEquippedItemId(arg_230_0.cache.itemId, arg_230_0.cache.upgradeTier)
		local var_230_5 = var_230_3 and var_0_6:hasEquippedItemId(var_230_3, arg_230_0.cache.upgradeTier)
		local var_230_6 = var_0_6:getInventoryCount(arg_230_0.cache.itemId, arg_230_0.cache.upgradeTier) + var_0_6:getInventoryCount(var_230_3, arg_230_0.cache.upgradeTier)

		arg_230_0.item:setItemCount(var_230_6)
		arg_230_0.item.text.gray:setVisible(var_230_6 == 0)

		if arg_230_0.cache.actionType == var_0_25.Equip and (not var_230_3 or arg_230_0.cache.smartMode) then
			arg_230_0.item:setChecked(var_230_6 ~= 0 and (var_230_4 or var_230_5))
		end
	elseif var_230_1.chatText then
		local var_230_7, var_230_8 = Spells.getSpellDataByParamWords(var_230_1.chatText:lower())

		if var_230_7 then
			local var_230_9 = SpellIcons[var_230_7.icon][1]
			local var_230_10 = SpelllistSettings.Default.iconsFolder
			local var_230_11 = Spells.getImageClipNormal(var_230_9, "Default")

			arg_230_0.item.text:clearText()
			arg_230_0.item.text:setImageSource(var_230_10)
			arg_230_0.item.text:setImageClip(var_230_11)

			arg_230_0.cache.isSpell = true
			arg_230_0.cache.spellID = var_230_7.id
			arg_230_0.cache.spellData = var_230_7
			arg_230_0.cache.primaryGroup = var_230_7.group and Spells.getGroupIds(var_230_7)[1] or nil

			if var_230_8 then
				local var_230_12 = var_230_8:gsub("\"", "")

				arg_230_0.parameterText:setText(short_text("\"" .. var_230_12, 4))

				arg_230_0.cache.castParam = var_230_12
			else
				arg_230_0.parameterText:setText("")

				arg_230_0.cache.castParam = nil
			end

			if not playerCanUseSpell(var_230_7) then
				arg_230_0.item.text.gray:setVisible(true)
			else
				arg_230_0.item.text.gray:setVisible(false)
			end

			checkRemainSpellCooldown(arg_230_0, var_230_7.id)

			if not var_0_33(var_230_7.id) then
				local var_230_13 = var_0_34(var_230_7)

				if var_230_13 > 0 then
					updateCooldown(arg_230_0, var_230_13)

					if arg_230_0.cache.removeCooldownEvent then
						removeEvent(arg_230_0.cache.removeCooldownEvent)
					end

					arg_230_0.cache.removeCooldownEvent = scheduleEvent(function()
						modules.game_actionbar.removeCooldown(arg_230_0)
					end, var_230_13)
				end
			end
		else
			var_230_2(arg_230_0)
			arg_230_0.item.text:setText(short_text(var_230_1.chatText, 15))
		end

		arg_230_0.item:setOn(true)

		arg_230_0.cache.param = var_230_1.chatText
		arg_230_0.cache.sendAutomatic = var_230_1.sendAutomatically
		arg_230_0.cache.spellCastType = var_230_1.spellCastType or 0
		arg_230_0.cache.actionType = var_0_25.chatText

		arg_230_0.multiIcon:setVisible(true)
	end
end

function recreateMultiButtonItem(arg_233_0)
	if not arg_233_0 then
		return
	end

	if not arg_233_0.item then
		arg_233_0.item = g_ui.createWidget("UIItem", arg_233_0)

		arg_233_0.item:setId("item")
		arg_233_0.item:addAnchor(AnchorLeft, "parent", AnchorLeft)
		arg_233_0.item:addAnchor(AnchorRight, "parent", AnchorRight)
		arg_233_0.item:addAnchor(AnchorTop, "parent", AnchorTop)
		arg_233_0.item:addAnchor(AnchorBottom, "parent", AnchorBottom)
		arg_233_0.item:setPadding(1)
		arg_233_0.item:setVirtual(true)
		arg_233_0.item:setDraggable(true)
		arg_233_0.item:setFont("verdana-8px-rounded")
	end

	if not arg_233_0.item.text then
		arg_233_0.item.text = g_ui.createWidget("Label", arg_233_0.item)

		arg_233_0.item.text:setId("text")
		arg_233_0.item.text:setSize({
			height = 27,
			width = 30
		})
		arg_233_0.item.text:addAnchor(AnchorLeft, "parent", AnchorLeft)
		arg_233_0.item.text:addAnchor(AnchorRight, "parent", AnchorRight)
		arg_233_0.item.text:addAnchor(AnchorTop, "parent", AnchorTop)
		arg_233_0.item.text:addAnchor(AnchorBottom, "parent", AnchorBottom)
		arg_233_0.item.text:setTextWrap(true)
		arg_233_0.item.text:setTextAlign(AlignCenter)
		arg_233_0.item.text:setMargin(0)
		arg_233_0.item.text:setFont("verdana-7px-rounded")
		arg_233_0.item.text:setPhantom(true)
	end

	if not arg_233_0.item.text.gray then
		arg_233_0.item.text.gray = g_ui.createWidget("Panel", arg_233_0.item.text)

		arg_233_0.item.text.gray:setId("gray")
		arg_233_0.item.text.gray:addAnchor(AnchorLeft, "parent", AnchorLeft)
		arg_233_0.item.text.gray:addAnchor(AnchorRight, "parent", AnchorRight)
		arg_233_0.item.text.gray:addAnchor(AnchorTop, "parent", AnchorTop)
		arg_233_0.item.text.gray:addAnchor(AnchorBottom, "parent", AnchorBottom)
		arg_233_0.item.text.gray:setImageSource("/images/ui/ditherpattern")
		arg_233_0.item.text.gray:setVisible(false)
	end

	if not arg_233_0.item:recursiveGetChildById("gray") then
		local var_233_0 = g_ui.createWidget("Panel", arg_233_0.item)

		var_233_0:setId("gray")
		var_233_0:addAnchor(AnchorLeft, "parent", AnchorLeft)
		var_233_0:addAnchor(AnchorRight, "parent", AnchorRight)
		var_233_0:addAnchor(AnchorTop, "parent", AnchorTop)
		var_233_0:addAnchor(AnchorBottom, "parent", AnchorBottom)
		var_233_0:setImageSource("/images/ui/ditherpattern")
		var_233_0:setVisible(false)
	end
end

function closeCurrentMultiActionPanel()
	if var_0_20 and var_0_21 then
		if var_0_20.multiButtonIndex and var_0_20.parentButton then
			if not var_0_21:isDestroyed() then
				var_0_21:setPhantom(false)
				var_0_21:setParent(var_0_20)
				var_0_21:fill("parent")
			end

			if var_0_20.cooldown then
				var_0_20.cooldown:setBorderWidth(0)
			end

			var_0_20.cache.isDragging = false
		end

		var_0_21:destroy()

		var_0_20 = nil
		var_0_21 = nil
	end

	if var_0_3 then
		local var_234_0 = var_0_3.button

		if var_234_0 then
			var_234_0:removeLuaCall("onScreenPositionChange")

			var_234_0.multiPanel = nil
		end

		var_0_3:destroy()

		var_0_3 = nil
	end
end

function getSpellIconRect(arg_235_0)
	local var_235_0 = Spells.getSpellByClientId(arg_235_0)
	local var_235_1 = SpellIcons[var_235_0.icon][1]

	return Spells.getImageClipNormal(var_235_1, "Default")
end

function getSpellName(arg_236_0)
	local var_236_0 = Spells.getSpellByClientId(arg_236_0)

	if var_236_0 then
		return var_236_0.name
	end

	return ""
end

function getEmptySlots(arg_237_0)
	local var_237_0 = {}
	local var_237_1 = {}
	local var_237_2 = {}

	for iter_237_0, iter_237_1 in pairs(arg_237_0) do
		if not hasButtonWithSpellId(iter_237_1) then
			table.insert(var_237_0, iter_237_1)
		end
	end

	if #var_237_0 == 0 then
		return var_237_2
	end

	local var_237_3 = {
		1,
		2,
		3,
		4,
		5,
		6,
		7,
		8,
		9
	}

	for iter_237_2, iter_237_3 in ipairs(var_237_3) do
		local var_237_4 = var_0_0[iter_237_3]

		if not var_237_4 or not var_237_4:isVisible() or var_237_4.locked then
			-- block empty
		else
			for iter_237_4, iter_237_5 in pairs(var_237_4.tabBar:getChildren()) do
				if #var_237_1 >= #var_237_0 then
					break
				end

				local var_237_5 = getButtonCache(iter_237_5)

				if iter_237_5:isVisible() and var_237_5.itemId == 0 and (string.empty(var_237_5.param) or var_237_5.actionType ~= var_0_25.chatText) and table.empty(var_237_5.multiActions) then
					table.insert(var_237_1, iter_237_5)
				end
			end
		end
	end

	local var_237_6 = math.min(#var_237_0, #var_237_1)

	for iter_237_6 = 1, var_237_6 do
		var_237_2[var_237_0[iter_237_6]] = var_237_1[iter_237_6]
	end

	return var_237_2
end

function addSpellToActionBar(arg_238_0, arg_238_1)
	if not arg_238_0 then
		return false
	end

	local var_238_0, var_238_1 = string.match(arg_238_1, "(.*)%.(.*)")
	local var_238_2 = tonumber(var_238_0)
	local var_238_3 = tonumber(var_238_1)
	local var_238_4 = Spells.getSpellByClientId(arg_238_0)

	if not var_238_4 or not var_238_4.words then
		return false
	end

	if not var_238_2 or not var_238_3 then
		return
	end

	if var_238_2 < 1 or var_238_2 > 9 or var_238_3 < 1 or var_238_3 > 50 then
		return false
	end

	Options.createOrUpdateText(var_238_2, var_238_3, var_238_4.words, true)

	local var_238_5 = getButtonById(var_238_2 .. "." .. var_238_3)

	if var_238_5 then
		updateButton(var_238_5)

		if var_238_5.spellHighlight then
			var_238_5.spellHighlight:setVisible(true)
		end

		return true
	end

	return false
end
