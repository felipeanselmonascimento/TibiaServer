healthInfoWindow = nil
healthBar = nil
manaBar = nil
experienceBar = nil
soulLabel = nil
capLabel = nil
healthTooltip = "Your character health is %d out of %d."
manaTooltip = "Your character mana is %d out of %d."
experienceTooltip = "You have %d%% to advance to level %d."
overlay = nil
topHealthBar = nil
topManaBar = nil
useManaShield = nil

local var_0_0

function init()
	connect(LocalPlayer, {
		onHealthChange = onHealthChange,
		onManaChange = onManaChange,
		onLevelChange = onLevelChange,
		onStatesChange = onStatesChange,
		onTaintsChange = onTaintsChange,
		onSoulChange = onSoulChange,
		onVocationChange = onVocationChange,
		onFreeCapacityChange = onFreeCapacityChange
	})
	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})

	healthInfoWindow = g_ui.loadUI("healthinfo", m_interface.getRightPanel())

	healthInfoWindow:disableResize()

	useManaShield = false
	healthBar = healthInfoWindow:recursiveGetChildById("healthBar")
	manaBar = healthInfoWindow:recursiveGetChildById("manaBar")
	experienceBar = healthInfoWindow:recursiveGetChildById("experienceBar")
	soulLabel = healthInfoWindow:recursiveGetChildById("soulLabel")
	capLabel = healthInfoWindow:recursiveGetChildById("capLabel")
	overlay = g_ui.createWidget("HealthOverlay", m_interface.getMapPanel())

	overlay:insertLuaCall("onGeometryChange")
	overlay:show()

	topHealthBar = overlay:getChildById("topHealthBar")
	topManaBar = overlay:getChildById("topManaBar")

	connect(overlay, {
		onGeometryChange = onOverlayGeometryChange
	})

	for iter_1_0, iter_1_1 in pairs(Icons) do
		g_textures.preload(iter_1_1.path)
	end

	if g_game.isOnline() then
		local var_1_0 = g_game.getLocalPlayer()

		onHealthChange(var_1_0, var_1_0:getHealth(), var_1_0:getMaxHealth())
		onManaChange(var_1_0, var_1_0:getMana(), var_1_0:getMaxMana())
		onLevelChange(var_1_0, var_1_0:getLevel(), var_1_0:getLevelPercent())
		onStatesChange(var_1_0, var_1_0:getStates(), 0)
		onTauntsChange(var_1_0, var_1_0:getTaints(), 0)
		onSoulChange(var_1_0, var_1_0:getSoul())
		onFreeCapacityChange(var_1_0, var_1_0:getFreeCapacity())
	end

	healthInfoWindow:setup()
	healthInfoWindow:open()
	hideLabels()
	hideExperience()
	healthInfoWindow:setHeight(32)

	if g_app.isMobile() then
		healthInfoWindow:close()

		if healthInfoButton then
			healthInfoButton:setOn(false)
		end
	end
end

function terminate()
	disconnect(LocalPlayer, {
		onHealthChange = onHealthChange,
		onManaChange = onManaChange,
		onManaShieldChange = onManaShieldChange,
		onLevelChange = onLevelChange,
		onStatesChange = onStatesChange,
		onTaintsChange = onTaintsChange,
		onSoulChange = onSoulChange,
		onFreeCapacityChange = onFreeCapacityChange
	})
	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})
	disconnect(overlay, {
		onGeometryChange = onOverlayGeometryChange
	})
	healthInfoWindow:destroy()

	if healthInfoButton then
		healthInfoButton:destroy()
	end

	overlay:destroy()
end

function onStartGame()
	if g_game.isOnline() then
		local var_3_0 = g_game.getLocalPlayer()

		onHealthChange(var_3_0, var_3_0:getHealth(), var_3_0:getMaxHealth())
		onManaChange(var_3_0, var_3_0:getMana(), var_3_0:getMaxMana())
		onLevelChange(var_3_0, var_3_0:getLevel(), var_3_0:getLevelPercent())
		onStatesChange(var_3_0, var_3_0:getStates(), 0)
		onTaintsChange(var_3_0, var_3_0:getTaints(), 0)
		onSoulChange(var_3_0, var_3_0:getSoul())
		onFreeCapacityChange(var_3_0, var_3_0:getFreeCapacity())
	end
end

function online()
	scheduleEvent(onStartGame, 100)
end

function offline()
	healthInfoWindow:hide()
end

function toggle()
	if not healthInfoButton then
		return
	end

	if healthInfoButton:isOn() then
		healthInfoWindow:close()
		healthInfoButton:setOn(false)
	else
		healthInfoWindow:open()
		healthInfoButton:setOn(true)
	end
end

function toggleIcon(arg_7_0)
	local var_7_0 = g_game.getLocalPlayer()

	if not var_7_0 then
		return
	end

	local var_7_1 = healthInfoWindow:recursiveGetChildById("conditionPanel")
	local var_7_2 = var_7_1:getChildById(Icons[arg_7_0].id)

	if var_7_2 then
		var_7_2:destroy()

		if arg_7_0 == PlayerStates.Paralyze then
			var_7_0:setPreWalkLockedDelay(g_clock.millis() + 2000)
		end
	else
		loadIcon(arg_7_0):setParent(var_7_1)
	end
end

function loadIcon(arg_8_0)
	local var_8_0 = g_ui.createWidget("ConditionWidget", content)

	var_8_0:setId(Icons[arg_8_0].id)
	var_8_0:setImageSource(Icons[arg_8_0].path)
	var_8_0:setTooltip(Icons[arg_8_0].tooltip)

	return var_8_0
end

function onMiniWindowClose()
	if healthInfoButton then
		healthInfoButton:setOn(false)
	end
end

function onHealthChange(arg_10_0, arg_10_1, arg_10_2)
	if not g_game.isOnline() then
		return
	end

	if arg_10_2 < arg_10_1 then
		arg_10_2 = arg_10_1
	end

	if healthInfoWindow and healthInfoWindow:recursiveGetChildById("healthLabel") then
		healthInfoWindow:recursiveGetChildById("healthLabel"):setText(arg_10_1)
	end

	healthBar:setTooltip(tr(healthTooltip, arg_10_1, arg_10_2))
	healthBar:setValue(arg_10_1, 0, arg_10_2)
	topHealthBar:setText(comma_value(arg_10_1) .. " / " .. comma_value(arg_10_2))
	topHealthBar:setTooltip(tr(healthTooltip, arg_10_1, arg_10_2))
	topHealthBar:setValue(arg_10_1, 0, arg_10_2)
end

function onManaChange(arg_11_0, arg_11_1, arg_11_2)
	if not g_game.isOnline() then
		return
	end

	if arg_11_2 < arg_11_1 then
		arg_11_2 = arg_11_1
	end

	healthInfoWindow:recursiveGetChildById("manaLabel"):setText(arg_11_1)
	manaBar:setTooltip(tr(manaTooltip, arg_11_1, arg_11_2))
	manaBar:setValue(arg_11_1, 0, arg_11_2)
	topManaBar:setText(comma_value(arg_11_1) .. " / " .. comma_value(arg_11_2))
	topManaBar:setTooltip(tr(manaTooltip, arg_11_1, arg_11_2))
	topManaBar:setValue(arg_11_1, 0, arg_11_2)
end

function onLevelChange(arg_12_0, arg_12_1, arg_12_2)
	experienceBar:setText(arg_12_2 .. "%")
	experienceBar:setTooltip(tr(experienceTooltip, arg_12_2, arg_12_1 + 1))
	experienceBar:setPercent(arg_12_2)
end

function onSoulChange(arg_13_0, arg_13_1)
	soulLabel:setText(tr("Soul") .. ": " .. arg_13_1)
end

function onFreeCapacityChange(arg_14_0, arg_14_1)
	capLabel:setText(tr("Cap") .. ": " .. arg_14_1)
end

function onStatesChange(arg_15_0, arg_15_1, arg_15_2)
	if arg_15_1 == arg_15_2 then
		return
	end

	local var_15_0 = bit32.bxor(arg_15_1, arg_15_2)

	for iter_15_0 = 1, 32 do
		local var_15_1 = math.pow(2, iter_15_0 - 1)

		if var_15_0 < var_15_1 then
			break
		end

		local var_15_2 = bit32.band(var_15_0, var_15_1)

		if var_15_2 ~= 0 then
			toggleIcon(var_15_2)
		end
	end
end

function onTaintsChange(arg_16_0, arg_16_1, arg_16_2)
	local var_16_0 = healthInfoWindow:recursiveGetChildById("conditionPanel")

	if not var_16_0 then
		return
	end

	local var_16_1 = var_16_0:getChildById("condition_taints")

	if var_16_1 then
		var_16_1:destroy()

		local var_16_2
	end

	if arg_16_1 ~= 0 then
		local var_16_3 = g_ui.createWidget("ConditionWidget", var_16_0)

		var_16_3:setId("condition_taints")
		var_16_3:setImageSource("/images/game/states/" .. arg_16_1 + 30)
		var_16_3:setTooltipFont("Verdana Bold-11px-wheel")
		var_16_3:setTooltip(TaintsDescriptions[arg_16_1])
		var_16_3:setParent(var_16_0)
	end
end

function hideLabels()
	local var_17_0 = healthInfoWindow:recursiveGetChildById("conditionPanel")
	local var_17_1 = math.max(capLabel:getMarginRect().height, soulLabel:getMarginRect().height) + var_17_0:getMarginRect().height - 3

	capLabel:setOn(false)
	soulLabel:setOn(false)
	var_17_0:setVisible(false)
	healthInfoWindow:setHeight(math.max(healthInfoWindow.minimizedHeight, healthInfoWindow:getHeight() - var_17_1))
end

function hideExperience()
	local var_18_0 = experienceBar:getMarginRect().height

	experienceBar:setOn(false)
	healthInfoWindow:setHeight(math.max(healthInfoWindow.minimizedHeight, healthInfoWindow:getHeight() - var_18_0))
end

function setHealthTooltip(arg_19_0)
	healthTooltip = arg_19_0

	local var_19_0 = g_game.getLocalPlayer()

	if var_19_0 then
		healthBar:setTooltip(tr(healthTooltip, var_19_0:getHealth(), var_19_0:getMaxHealth()))
	end
end

function setManaTooltip(arg_20_0)
	manaTooltip = arg_20_0

	local var_20_0 = g_game.getLocalPlayer()

	if var_20_0 then
		manaBar:setTooltip(tr(manaTooltip, var_20_0:getMana(), var_20_0:getMaxMana()))
	end
end

function setExperienceTooltip(arg_21_0)
	experienceTooltip = arg_21_0

	local var_21_0 = g_game.getLocalPlayer()

	if var_21_0 then
		experienceBar:setTooltip(tr(experienceTooltip, var_21_0:getLevelPercent(), var_21_0:getLevel() + 1))
	end
end

function onOverlayGeometryChange()
	if g_app.isMobile() then
		topHealthBar:setMarginTop(35)
		topManaBar:setMarginTop(35)

		local var_22_0 = overlay:getWidth() / 3 + 10

		topHealthBar:setMarginLeft(var_22_0)
		topManaBar:setMarginRight(var_22_0)

		return
	end

	local var_22_1 = g_settings.getBoolean("classicView")
	local var_22_2 = 40

	if var_22_1 then
		topHealthBar:setMarginTop(15)
		topManaBar:setMarginTop(15)
	else
		topHealthBar:setMarginTop(45 - overlay:getParent():getMarginTop())
		topManaBar:setMarginTop(45 - overlay:getParent():getMarginTop())

		var_22_2 = 200
	end

	local var_22_3 = overlay:getHeight()
	local var_22_4 = overlay:getWidth()

	topHealthBar:setMarginLeft(math.max(var_22_2, (var_22_4 - var_22_3 + 50) / 2 + 2))
	topManaBar:setMarginRight(math.max(var_22_2, (var_22_4 - var_22_3 + 50) / 2 + 2))
end

function getHealthInfoWindow()
	return healthInfoWindow
end

function move(arg_24_0, arg_24_1)
	if not m_settings.getOption("statusBars") then
		healthInfoWindow:hide()

		return
	end

	addEvent(function()
		if not healthInfoWindow:isVisible() then
			healthInfoWindow:show()
		end

		healthInfoWindow:setParent(arg_24_0)
	end)

	return healthInfoWindow
end
