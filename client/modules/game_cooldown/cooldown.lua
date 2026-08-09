local var_0_0 = {
	finish = 2,
	update = 1
}

spellBar = nil
cooldownWindow = nil
cooldownButton = nil
contentsPanel = nil
cooldownPanel = nil
cooldown = {}
cooldowns = {}
groupCooldown = {}

function init()
	local var_1_0 = m_interface.getBottomCooldownPanel()

	spellBar = g_ui.loadUI("cooldown", var_1_0)

	var_1_0:moveChildToIndex(spellBar, 1)
	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onSpellGroupCooldown = onSpellGroupCooldown,
		onSpellCooldown = onSpellCooldown
	})

	local var_1_1 = g_resources.listDirectoryFiles(SpelllistSettings.Default.iconsFolder)

	for iter_1_0, iter_1_1 in pairs(var_1_1) do
		if g_resources.isFileType(iter_1_1, "png") then
			g_textures.preload(SpelllistSettings.Default.iconsFolder .. iter_1_1)
		end
	end

	local var_1_2 = g_resources.listDirectoryFiles(SpelllistSettings.Default.smallIconsFolder)

	for iter_1_2, iter_1_3 in pairs(var_1_2) do
		if g_resources.isFileType(iter_1_3, "png") then
			g_textures.preload(SpelllistSettings.Default.smallIconsFolder .. iter_1_3)
		end
	end

	cooldownPanel = spellBar.cooldownPanel

	if g_game.isOnline() then
		online()
	end
end

function terminate()
	if spellBar then
		spellBar:destroy()
	end

	spellBar = nil

	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onSpellGroupCooldown = onSpellGroupCooldown,
		onSpellCooldown = onSpellCooldown
	})

	for iter_2_0, iter_2_1 in pairs(cooldowns) do
		removeCooldown(iter_2_0)
	end

	cooldowns = {}
	cooldownPanel = nil
end

function loadIcon(arg_3_0)
	local var_3_0, var_3_1, var_3_2 = Spells.getSpellByIcon(arg_3_0)

	if not var_3_2 then
		return
	end

	if not var_3_1 then
		return
	end

	local var_3_3 = cooldownPanel:getChildById(arg_3_0)

	if not var_3_3 then
		var_3_3 = g_ui.createWidget("BarSpellIcon")

		var_3_3:setId(arg_3_0)
	end

	local var_3_4 = SpellIcons[var_3_0.icon][1]
	local var_3_5 = SpelllistSettings.Default.smallIconsFolder

	var_3_3:setImageSource(var_3_5)
	var_3_3:setImageClip(Spells.getImageClipSmall(var_3_4, "Default"))
	var_3_3:setTooltip(var_3_2 .. " (" .. numtostr(var_3_0.exhaustion / 1000) .. " sec. cooldown)")

	return var_3_3
end

function offline()
	cooldownPanel:destroyChildren()
end

function removeCooldown(arg_5_0)
	removeEvent(arg_5_0.event)

	if arg_5_0.icon then
		arg_5_0.icon:destroy()

		arg_5_0.icon = nil
	end

	cooldowns[arg_5_0] = nil
	arg_5_0 = nil
end

function turnOffCooldown(arg_6_0)
	removeEvent(arg_6_0.event)

	if arg_6_0.icon then
		arg_6_0.icon:setOn(false)

		arg_6_0.icon = nil
	end

	cooldowns[arg_6_0] = nil
	arg_6_0 = nil
end

function initCooldown(arg_7_0, arg_7_1, arg_7_2)
	arg_7_0:setPercent(100)

	arg_7_0.callback = {}
	arg_7_0.callback[var_0_0.update] = arg_7_1
	arg_7_0.callback[var_0_0.finish] = arg_7_2

	arg_7_1()
end

function updateCooldown(arg_8_0, arg_8_1)
	arg_8_0:setPercent(arg_8_0:getPercent() - 10000 / arg_8_1)

	if arg_8_0:getPercent() > 0 then
		removeEvent(arg_8_0.event)

		arg_8_0.event = scheduleEvent(function()
			if not arg_8_0.callback then
				return
			end

			arg_8_0.callback[var_0_0.update]()
		end, 100)
	else
		arg_8_0.callback[var_0_0.finish]()
	end
end

function isGroupCooldownIconActive(arg_10_0)
	return groupCooldown[arg_10_0]
end

function isCooldownIconActive(arg_11_0)
	return cooldown[arg_11_0]
end

function onSpellCooldown(arg_12_0, arg_12_1)
	local var_12_0 = loadIcon(arg_12_0)

	if not var_12_0 then
		return
	end

	var_12_0:setParent(cooldownPanel)

	local var_12_1 = var_12_0:getChildById(arg_12_0)

	if not var_12_1 then
		var_12_1 = g_ui.createWidget("BarSpellProgressRect", var_12_0)

		var_12_1:setId(arg_12_0)

		var_12_1.icon = var_12_0

		var_12_1:addAnchor(AnchorBottom, "parent", AnchorBottom)
		var_12_1:addAnchor(AnchorLeft, "parent", AnchorLeft)
		var_12_1:setMarginBottom(-1)
		var_12_1:setMarginLeft(1)
	else
		var_12_1:setPercent(0)
	end

	local var_12_2, var_12_3, var_12_4 = Spells.getSpellByIcon(arg_12_0)

	var_12_1:setTooltip(var_12_4)

	local function var_12_5()
		updateCooldown(var_12_1, arg_12_1)
	end

	local function var_12_6()
		removeCooldown(var_12_1)

		cooldown[arg_12_0] = false
	end

	initCooldown(var_12_1, var_12_5, var_12_6)

	cooldown[arg_12_0] = true
	cooldowns[var_12_1] = true
end

function onSpellGroupCooldown(arg_15_0, arg_15_1)
	if not SpellGroups[arg_15_0] then
		return
	end

	local var_15_0 = spellBar:getChildById("groupIcon" .. SpellGroups[arg_15_0])
	local var_15_1 = spellBar:getChildById("progressRect" .. SpellGroups[arg_15_0])

	if var_15_0 then
		var_15_0:setOn(true)
		removeEvent(var_15_0.event)
	end

	if var_15_1 then
		var_15_1.icon = var_15_0

		removeEvent(var_15_1.event)

		local function var_15_2()
			updateCooldown(var_15_1, arg_15_1)
		end

		local function var_15_3()
			turnOffCooldown(var_15_1)

			groupCooldown[arg_15_0] = false
		end

		initCooldown(var_15_1, var_15_2, var_15_3)

		groupCooldown[arg_15_0] = true
	end
end

function toggleVisible(arg_18_0)
	spellBar:setVisible(arg_18_0)
end
