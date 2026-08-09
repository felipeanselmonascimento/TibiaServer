if not BossCooldown then
	BossCooldown = {
		sort = 0,
		search = "",
		lastTick = 0,
		launchTime = 0,
		cooldown = {},
		widgets = {}
	}
	BossCooldown.__index = BossCooldown
end

local var_0_0 = {}

local function var_0_1(arg_1_0)
	if arg_1_0 <= 0 then
		return "No Cooldown", "$var-text-cip-color", "nocd"
	elseif arg_1_0 <= 60 then
		return arg_1_0 .. "s", "$var-text-cip-color-orange", "second"
	else
		local var_1_0 = math.max(1, arg_1_0)
		local var_1_1 = math.floor(var_1_0 / 86400)
		local var_1_2 = math.floor(var_1_0 % 86400 / 3600)
		local var_1_3 = math.floor(var_1_0 % 3600 / 60)
		local var_1_4

		if var_1_1 > 0 then
			var_1_4 = string.format("%dd %02dh %02dmin", var_1_1, var_1_2, var_1_3)
		else
			var_1_4 = string.format("%02dh %02dmin", var_1_2, var_1_3)
		end

		return var_1_4, "$var-text-cip-color-orange", "timed"
	end
end

function BossCooldown.create()
	BossCooldown.launchTime = 0
	BossCooldown.sort = 0
	BossCooldown.lastTick = 0
	BossCooldown.search = ""
	BossCooldown.cooldown = {}
	BossCooldown.widgets = {}
	BossCooldown.window = openedWindows.bossButton

	local var_2_0 = openedWindows.bossButton:recursiveGetChildById("clickablePanel")

	if var_2_0 then
		var_2_0.onMouseWheel = scrollUIPanel
	end
end

function BossCooldown.reset(arg_3_0)
	BossCooldown.launchTime = g_clock.millis()
	BossCooldown.sort = 0
	BossCooldown.lastTick = 0
	BossCooldown.search = ""
	BossCooldown.cooldown = {}
	BossCooldown.widgets = {}

	BossCooldown:updateWindow()
end

function BossCooldown.checkTicks(arg_4_0)
	if arg_4_0.lastTick - os.time() > 0 then
		return
	end

	arg_4_0.lastTick = os.time() + 1

	local var_4_0 = arg_4_0.window.contentsPanel.bosses:getLayout()
	local var_4_1 = false

	for iter_4_0, iter_4_1 in ipairs(arg_4_0.widgets) do
		var_4_0:enableUpdates()

		if arg_4_0.search == "" or string.find(iter_4_1.name:lower(), arg_4_0.search:lower()) then
			iter_4_1:setVisible(true)
		else
			iter_4_1:setVisible(false)
		end

		var_4_0:disableUpdates()

		iter_4_1.tick = iter_4_1.tick - 1
		iter_4_1.cooldown = os.time() + iter_4_1.tick

		if iter_4_1.cooldown < os.time() then
			iter_4_1.cooldown = os.time() + 31536000
		end

		local var_4_2, var_4_3, var_4_4 = var_0_1(iter_4_1.tick)

		iter_4_1.bossNCooldown:setText(var_4_2)
		iter_4_1.bossNCooldown:setColor(var_4_3)

		if iter_4_1.type ~= var_4_4 then
			var_4_1 = true

			if var_4_4 == "nocd" then
				iter_4_1.cooldown = os.time() + 31536000
			end
		end

		iter_4_1.type = var_4_4
	end

	var_4_0:enableUpdates()

	if var_4_1 then
		if arg_4_0.sort == 0 then
			table.sort(arg_4_0.widgets, function(arg_5_0, arg_5_1)
				return arg_5_0.cooldown < arg_5_1.cooldown
			end)
		else
			table.sort(arg_4_0.widgets, function(arg_6_0, arg_6_1)
				return arg_6_0.name < arg_6_1.name
			end)
		end

		arg_4_0.window.contentsPanel.bosses:reorderChildren(arg_4_0.widgets)
	end
end

function BossCooldown.updateWindow(arg_7_0)
	local var_7_0 = BossCooldown.window.contentsPanel

	BossCooldown.widgets = {}

	var_7_0.bosses:destroyChildren()

	if BossCooldown.sort == 0 then
		table.sort(BossCooldown.cooldown, function(arg_8_0, arg_8_1)
			local var_8_0 = arg_8_0.cooldown

			if var_8_0 < os.time() then
				var_8_0 = os.time() + 31536000
			end

			local var_8_1 = arg_8_1.cooldown

			if var_8_1 < os.time() then
				var_8_1 = os.time() + 31536000
			end

			return var_8_0 < var_8_1
		end)
	else
		table.sort(BossCooldown.cooldown, function(arg_9_0, arg_9_1)
			return arg_9_0.name < arg_9_1.name
		end)
	end

	var_7_0.searchText:setText("", false)

	local var_7_1 = 1

	for iter_7_0, iter_7_1 in ipairs(BossCooldown.cooldown) do
		local var_7_2 = g_ui.createWidget("BossInfo", var_7_0.bosses)

		var_7_2.creature:setOutfit(iter_7_1.outfit)
		var_7_2.bossName:setText(short_text(string.capitalize(iter_7_1.name), 13))
		var_7_2:setTooltip(string.capitalize(iter_7_1.name))

		function var_7_2.onClick()
			modules.game_cyclopedia.Bosstiary.onSideButtonRedirect(iter_7_1.name)
		end

		local var_7_3 = math.max(0, iter_7_1.cooldown - os.time())
		local var_7_4, var_7_5, var_7_6 = var_0_1(var_7_3)

		var_7_2.bossNCooldown:setText(var_7_4)
		var_7_2.bossNCooldown:setColor(var_7_5)

		var_7_2.type = var_7_6

		modules.game_trackers.BossTracker.checkTrackerCooldown(iter_7_1.name, iter_7_1.cooldown)

		var_7_2.tick = var_7_3
		var_7_2.name = iter_7_1.name
		var_7_2.bossId = iter_7_1.bossId
		var_7_1 = var_7_1 + 1
		BossCooldown.widgets[#BossCooldown.widgets + 1] = var_7_2
	end

	var_7_0.bosses:setHeight(40 + 35 * var_7_1)
end

function BossCooldown.setupCooldown(arg_11_0, arg_11_1)
	BossCooldown.cooldown = {}

	for iter_11_0, iter_11_1 in pairs(arg_11_1) do
		BossCooldown.cooldown[#BossCooldown.cooldown + 1] = {
			bossId = iter_11_1[1],
			cooldown = iter_11_1[2],
			name = iter_11_1[3],
			outfit = iter_11_1[4]
		}
	end

	BossCooldown.widgets = {}

	BossCooldown:updateWindow()
end

function checkBossSearch(arg_12_0)
	if #arg_12_0 <= 1 then
		BossCooldown.search = ""
	else
		BossCooldown.search = arg_12_0
	end
end

function clearSearch()
	BossCooldown.search = ""

	BossCooldown.window.contentsPanel.searchText:setText("", false)
end

function onBossExtra(arg_14_0)
	if cancelNextRelease then
		cancelNextRelease = false

		return false
	end

	if not g_game.getLocalPlayer() then
		return false
	end

	local var_14_0 = g_ui.createWidget("PopupMenu")

	var_14_0:setGameMenu(true)
	var_14_0:addCheckBoxOption(tr("sort by cooldown"), function()
		BossCooldown.sort = 0

		BossCooldown:updateWindow()
	end, "", BossCooldown.sort == 0)
	var_14_0:addCheckBoxOption(tr("sort by name"), function()
		BossCooldown.sort = 1

		BossCooldown:updateWindow()
	end, "", BossCooldown.sort == 1)
	var_14_0:display(arg_14_0)

	return true
end

function toggleBossCDFocus(arg_17_0)
	local var_17_0 = BossCooldown.window:recursiveGetChildById("clickablePanel")

	if var_17_0 and arg_17_0 then
		var_17_0:setPhantom(true)
	elseif var_17_0 then
		var_17_0:setPhantom(false)

		function var_17_0.onClick()
			m_interface.toggleInternalFocus()
			toggleBossCDFocus(not arg_17_0)
		end
	end

	m_interface.toggleFocus(arg_17_0, "bosscooldown")

	if arg_17_0 then
		BossCooldown.window:setBorderWidth(2)
		BossCooldown.window:setBorderColor("white")
		BossCooldown.window.contentsPanel.searchText:recursiveFocus(ActiveFocusReason)
	else
		BossCooldown.window:setBorderWidth(0)
	end
end

function updateBossFocus()
	scheduleEvent(function()
		BossCooldown.window:recursiveGetChildById("miniwindowScrollBar"):setValue(1)
	end, 1)
end

function BossCooldown.hasCooldown(arg_21_0, arg_21_1)
	for iter_21_0, iter_21_1 in ipairs(BossCooldown.cooldown) do
		if iter_21_1.bossId == arg_21_1 then
			return iter_21_1.name, iter_21_1.cooldown
		end
	end

	return "", -1
end

function BossCooldown.getCooldown(arg_22_0, arg_22_1)
	for iter_22_0, iter_22_1 in pairs(BossCooldown.widgets) do
		if iter_22_1.bossId and iter_22_1.bossId == arg_22_1 and iter_22_1.cooldown and iter_22_1.cooldown > os.time() then
			return iter_22_1.bossNCooldown:getText()
		end
	end

	return ""
end
