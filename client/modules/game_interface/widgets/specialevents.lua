local var_0_0 = {}
local var_0_1 = {}
local var_0_2 = {
	"1",
	"2"
}
local var_0_3 = {
	"Space"
}
local var_0_4 = 24
local var_0_5 = 12
local var_0_6 = 16
local var_0_7 = {
	{
		from = {
			z = 4,
			y = 33600,
			x = 31719
		},
		to = {
			z = 4,
			y = 33661,
			x = 31788
		}
	},
	{
		from = {
			z = 5,
			y = 33649,
			x = 31750
		},
		to = {
			z = 5,
			y = 33655,
			x = 31757
		}
	}
}

local function var_0_8(arg_1_0, arg_1_1, arg_1_2)
	if not arg_1_0 or arg_1_0.z ~= arg_1_1.z or arg_1_0.z ~= arg_1_2.z then
		return false
	end

	local var_1_0 = arg_1_0.x
	local var_1_1 = arg_1_0.y

	if not (arg_1_1.x <= arg_1_2.x and var_1_0 >= arg_1_1.x and var_1_0 <= arg_1_2.x or var_1_0 >= arg_1_2.x and var_1_0 <= arg_1_1.x) then
		return false
	end

	return arg_1_1.y <= arg_1_2.y and var_1_1 >= arg_1_1.y and var_1_1 <= arg_1_2.y or var_1_1 >= arg_1_2.y and var_1_1 <= arg_1_1.y
end

function onPositionChange(arg_2_0, arg_2_1, arg_2_2)
	if not arg_2_0:isLocalPlayer() then
		return
	end

	local var_2_0 = false
	local var_2_1 = false

	for iter_2_0 = 1, #var_0_7 do
		local var_2_2 = var_0_7[iter_2_0]

		if not var_2_0 and var_0_8(arg_2_1, var_2_2.from, var_2_2.to) then
			var_2_0 = true
		end

		if not var_2_1 and var_0_8(arg_2_2, var_2_2.from, var_2_2.to) then
			var_2_1 = true
		end

		if var_2_0 and var_2_1 then
			return
		end
	end

	if var_2_0 then
		onEnterEventLobby()
	elseif var_2_1 then
		onLeaveEventLobby()
	end
end

function onEnterEventLobby()
	g_effects.fadeIn(birthdayCurrencyPanel, 500)
	musicChannel:setEnabled(true)
	musicChannel:enqueue("/data/sounds/event_lobby", 2)
	g_game.requestResource(ResourceBirthdayTickets)
end

function onLeaveEventLobby()
	g_effects.fadeOut(birthdayCurrencyPanel, 300, nil, true)
	musicChannel:stop(1)
end

function onResourceBalance(arg_5_0, arg_5_1)
	if arg_5_0 == ResourceBirthdayTickets then
		birthdayCurrencyPanel:recursiveGetChildById("birthdayTicketCount"):setText(tostring(arg_5_1))
	end
end

function onHideConfettiClash()
	local var_6_0 = paintWarHUD:recursiveGetChildById("abilityCooldown1")
	local var_6_1 = paintWarHUD:recursiveGetChildById("abilityCooldown2")

	if var_6_0 then
		var_6_0:stop()
	end

	if var_6_1 then
		var_6_1:stop()
	end

	for iter_6_0, iter_6_1 in pairs(var_0_0) do
		removeEvent(iter_6_1)
	end

	g_effects.fadeOut(paintWarHUD, 300, nil, true)

	var_0_0 = {}
	var_0_1 = {}

	scoreboardEntries:destroyChildren()
	musicChannel:stop(1)
	g_keyboard.unbindKeyDown("1", nil, gameRootPanel, true)
	g_keyboard.unbindKeyDown("2", nil, gameRootPanel, true)
end

function onShowConfettiClash()
	if paintWarHUD:isVisible() or countdownPanel:isVisible() then
		return
	end

	g_effects.fadeIn(paintWarHUD, 250)
	g_keyboard.bindKeyDown("1", function()
		onUseEventSpells(0)
	end, gameRootPanel, true)
	g_keyboard.bindKeyDown("2", function()
		onUseEventSpells(1)
	end, gameRootPanel, true)
	musicChannel:setEnabled(true)
	musicChannel:enqueue("/data/sounds/confetti_clash_music", 1)
end

function onUpdateConfettiInterface(arg_10_0, arg_10_1, arg_10_2)
	if arg_10_0 then
		onHideConfettiClash()

		return
	end

	if scoreboardEntries:getChildCount() == 0 then
		for iter_10_0 = 1, #arg_10_2 do
			g_ui.createWidget("PaintWarScoreEntry", scoreboardEntries)
		end
	end

	local var_10_0 = {}

	for iter_10_1, iter_10_2 in ipairs(arg_10_2) do
		local var_10_1 = iter_10_2[2] == "" and string.format("Player %d", iter_10_1) or iter_10_2[2]

		var_10_0[iter_10_1] = {
			score = iter_10_2[1],
			name = var_10_1,
			color = iter_10_2[3]
		}
	end

	table.sort(var_10_0, function(arg_11_0, arg_11_1)
		return arg_11_0.score > arg_11_1.score
	end)
	updatePaintWarScoreboard(var_10_0)
	updatePaintWarTimer(arg_10_1)

	if not paintWarHUD:isVisible() then
		onShowConfettiClash()
	end
end

function onUpdateEventSpells(arg_12_0, arg_12_1)
	local var_12_0 = arg_12_0 == 2 and "lastSliceJumpCooldown" or "abilityCooldown" .. arg_12_0
	local var_12_1 = gameMapPanel:recursiveGetChildById(var_12_0)

	if not var_12_1 or arg_12_1 <= 0 then
		return
	end

	var_12_1:showTime(m_settings.getOption("cooldownSecond"))
	var_12_1:showProgress(m_settings.getOption("graphicalCooldown"))
	var_12_1:setDuration(arg_12_1)
	var_12_1:start()
end

function onUseEventSpells(arg_13_0)
	local var_13_0 = g_game.getLocalPlayer()

	if not var_13_0 then
		return
	end

	local var_13_1 = arg_13_0 == 2 and "lastSliceJumpCooldown" or "abilityCooldown" .. arg_13_0
	local var_13_2 = gameMapPanel:recursiveGetChildById(var_13_1)

	if not var_13_2 or var_13_2:isRunning() then
		return
	end

	g_game.useEventSpell(arg_13_0, var_13_0:getDirection())
end

function onUpdateCakeCatastropheInterface(arg_14_0, arg_14_1)
	if arg_14_0 then
		if cakeCatastropheHUD:isVisible() then
			g_effects.fadeOut(cakeCatastropheHUD, 250, nil, true)
		end

		musicChannel:stop(1)

		return
	end

	if not cakeCatastropheHUD:isVisible() then
		g_effects.fadeIn(cakeCatastropheHUD, 250)
		musicChannel:setEnabled(true)
		musicChannel:enqueue("/data/sounds/cake_catastrophe_music", 1)
		scheduleEvent(function()
			countdownPanel:setVisible(false)
		end, 6000)
	end

	local var_14_0 = cakeCatastropheHUD:recursiveGetChildById("cakeDodgeCount")

	if var_14_0 then
		var_14_0:setText(tostring(arg_14_1))
	end

	local var_14_1 = cakeCatastropheHUD:recursiveGetChildById("cakeProgress")

	if var_14_1 then
		local var_14_2 = math.min(arg_14_1 / 30 * 100, 100)

		var_14_1:setPercent(var_14_2)
	end

	local var_14_3 = {
		[0] = 0,
		10,
		20,
		30
	}

	for iter_14_0 = 0, 3 do
		local var_14_4 = cakeCatastropheHUD:recursiveGetChildById("cakeLabel" .. iter_14_0)

		if var_14_4 then
			if arg_14_1 >= var_14_3[iter_14_0] then
				var_14_4:setColor("#ffffff")
			else
				var_14_4:setColor("#606060")
			end
		end
	end
end

function onUpdateLastSliceStandingInterface(arg_16_0, arg_16_1, arg_16_2, arg_16_3, arg_16_4)
	if arg_16_4 then
		onHideLastSliceStanding()

		return
	end

	if not lastSliceHUD:isVisible() then
		g_effects.fadeIn(lastSliceHUD, 250)
		musicChannel:setEnabled(true)
		musicChannel:enqueue("/data/sounds/last_slice_standing_music", 1)
		g_keyboard.bindKeyDown("Space", function()
			onUseEventSpells(2)
		end, gameRootPanel, true)
	end

	local var_16_0 = lastSliceHUD:recursiveGetChildById("lastSliceTimeLeft")
	local var_16_1 = lastSliceHUD:recursiveGetChildById("lastSlicePlayersCount")
	local var_16_2 = lastSliceHUD:recursiveGetChildById("lastSlicePlayerFloor")
	local var_16_3 = lastSliceHUD:recursiveGetChildById("lastSliceTimer")
	local var_16_4 = math.floor(arg_16_0 / 60)
	local var_16_5 = arg_16_0 % 60

	var_16_0:setText(string.format("%02d : %02d - [%d]", var_16_4, var_16_5, arg_16_1))
	var_16_3:setTooltip(tr("Remaining time until floor %d\ncompletely collapses.", arg_16_1))
	var_16_1:setText(arg_16_3)
	var_16_2:setText(arg_16_2)
end

function onHideLastSliceStanding()
	g_effects.fadeOut(lastSliceHUD, 300, nil, true)
	musicChannel:stop(1)
	g_keyboard.unbindKeyDown("Space", nil, gameRootPanel, true)
end

local var_0_9
local var_0_10 = 0
local var_0_11 = false
local var_0_12 = 1

local function var_0_13(arg_19_0)
	local var_19_0 = math.floor(arg_19_0 / 60)
	local var_19_1 = arg_19_0 % 60

	return string.format("%02d:%02d", var_19_0, var_19_1)
end

local function var_0_14()
	local var_20_0 = gameMapPanel:recursiveGetChildById("lastSliceAnnouncement")
	local var_20_1 = gameMapPanel:recursiveGetChildById("lastSliceAnnouncementChip")

	if var_20_0 then
		local var_20_2 = var_20_0:recursiveGetChildById("lastSliceAnnouncementTimer")

		if var_20_2 then
			var_20_2:setText(var_0_13(var_0_10))
		end
	end

	if var_20_1 then
		local var_20_3 = var_20_1:recursiveGetChildById("lastSliceChipLabel")

		if var_20_3 then
			var_20_3:setText(var_0_13(var_0_10))
		end
	end
end

local function var_0_15()
	local var_21_0 = gameMapPanel:recursiveGetChildById("lastSliceAnnouncement")
	local var_21_1 = gameMapPanel:recursiveGetChildById("lastSliceAnnouncementChip")

	if var_0_9 then
		removeEvent(var_0_9)

		var_0_9 = nil
	end

	if var_21_0 and var_21_0:isVisible() then
		g_effects.fadeOut(var_21_0, 300, nil, true)
	end

	if var_21_1 and var_21_1:isVisible() then
		g_effects.fadeOut(var_21_1, 300, nil, true)
	end

	var_0_11 = false
end

function onHideLastSliceStandingTimer()
	var_0_15()
end

function onLastSliceAnnouncement(arg_23_0, arg_23_1)
	if not arg_23_1 then
		var_0_15()

		return
	end

	local var_23_0 = gameMapPanel:recursiveGetChildById("lastSliceAnnouncement")
	local var_23_1 = gameMapPanel:recursiveGetChildById("lastSliceAnnouncementChip")

	if not var_23_0 or not var_23_1 then
		return
	end

	if var_0_9 then
		removeEvent(var_0_9)

		var_0_9 = nil
	end

	var_0_10 = arg_23_0

	var_0_14()

	if var_0_11 then
		if not var_23_1:isVisible() then
			g_effects.fadeIn(var_23_1, 500)
		end
	elseif not var_23_0:isVisible() then
		g_effects.fadeIn(var_23_0, 500)
	end

	var_0_9 = cycleEvent(function()
		var_0_10 = var_0_10 - 1

		if var_0_10 <= 0 then
			var_0_15()

			return
		end

		var_0_14()
	end, 1000)
end

function onLastSliceJoinClick()
	local var_25_0 = g_game.getLocalPlayer()

	if not var_25_0 then
		return
	end

	if not var_25_0:isInPz() then
		modules.game_textmessage.displayFailureMessage(tr("You must be in a protection zone to join."))

		return
	end

	g_game.requestJoinLastSliceStanding()
end

function onLastSliceLaterClick()
	local var_26_0 = gameMapPanel:recursiveGetChildById("lastSliceAnnouncement")
	local var_26_1 = gameMapPanel:recursiveGetChildById("lastSliceAnnouncementChip")

	if not var_26_0 or not var_26_1 then
		return
	end

	var_0_11 = true

	g_effects.fadeOut(var_26_0, 200, nil, true)
	g_effects.fadeIn(var_26_1, 300)
end

function onLastSliceRestoreClick()
	local var_27_0 = gameMapPanel:recursiveGetChildById("lastSliceAnnouncement")
	local var_27_1 = gameMapPanel:recursiveGetChildById("lastSliceAnnouncementChip")

	if not var_27_0 or not var_27_1 then
		return
	end

	var_0_11 = false

	g_effects.fadeOut(var_27_1, 200, nil, true)
	g_effects.fadeIn(var_27_0, 300)
end

function applyPlayerColor(arg_28_0, arg_28_1)
	arg_28_0:setBorderColorLeft(arg_28_1)

	local var_28_0 = arg_28_0:recursiveGetChildById("rankBg")

	if var_28_0 then
		var_28_0:setImageColor(arg_28_1)
	end
end

function animateToSlot(arg_29_0, arg_29_1)
	if var_0_0[arg_29_0] then
		removeEvent(var_0_0[arg_29_0])

		var_0_0[arg_29_0] = nil
	end

	local var_29_0 = arg_29_0:getMarginTop()
	local var_29_1 = arg_29_1 * var_0_4

	if var_29_0 == var_29_1 then
		return
	end

	local var_29_2 = 0

	var_0_0[arg_29_0] = cycleEvent(function()
		var_29_2 = var_29_2 + 1

		local var_30_0 = var_29_2 / var_0_5
		local var_30_1 = 1 - (1 - var_30_0) * (1 - var_30_0) * (1 - var_30_0)

		arg_29_0:setMarginTop(math.floor(var_29_0 + (var_29_1 - var_29_0) * var_30_1 + 0.5))

		if var_29_2 >= var_0_5 then
			arg_29_0:setMarginTop(var_29_1)

			if var_0_0[arg_29_0] then
				removeEvent(var_0_0[arg_29_0])

				var_0_0[arg_29_0] = nil
			end
		end
	end, var_0_6)
end

function updatePaintWarScoreboard(arg_31_0)
	if not scoreboardEntries then
		return
	end

	local var_31_0 = scoreboardEntries:getChildren()
	local var_31_1 = math.min(#var_31_0, #arg_31_0)
	local var_31_2 = {}

	for iter_31_0, iter_31_1 in pairs(var_0_1) do
		var_31_2[iter_31_1.widget] = true
	end

	for iter_31_2 = 1, var_31_1 do
		local var_31_3 = arg_31_0[iter_31_2]

		if not var_0_1[var_31_3.name] then
			for iter_31_3 = 1, #var_31_0 do
				if not var_31_2[var_31_0[iter_31_3]] then
					local var_31_4 = var_31_0[iter_31_3]

					var_0_1[var_31_3.name] = {
						widget = var_31_4,
						slot = iter_31_2 - 1
					}
					var_31_2[var_31_4] = true

					var_31_4:setMarginTop((iter_31_2 - 1) * var_0_4)
					var_31_4:recursiveGetChildById("playerName"):setText(var_31_3.name)
					var_31_4:recursiveGetChildById("playerName"):setColor(var_31_3.color)
					var_31_4:recursiveGetChildById("scoreLabel"):setColor(var_31_3.color)
					var_31_4:recursiveGetChildById("rankLabel"):setColor(var_31_3.color)
					applyPlayerColor(var_31_4, var_31_3.color)

					break
				end
			end
		end
	end

	for iter_31_4 = 1, var_31_1 do
		local var_31_5 = arg_31_0[iter_31_4]
		local var_31_6 = var_0_1[var_31_5.name]

		if var_31_6 then
			local var_31_7 = var_31_6.widget
			local var_31_8 = iter_31_4 - 1

			if var_31_6.slot ~= var_31_8 then
				animateToSlot(var_31_7, var_31_8)

				var_31_6.slot = var_31_8
			end

			var_31_7:recursiveGetChildById("rankLabel"):setText(iter_31_4 .. ".")
			var_31_7:recursiveGetChildById("scoreLabel"):setText(var_31_5.score .. "/680")
		end
	end
end

function updatePaintWarTimer(arg_32_0)
	if not paintWarTimeLeft then
		return
	end

	local var_32_0 = math.floor(arg_32_0 / 60)
	local var_32_1 = arg_32_0 % 60

	paintWarTimeLeft:setText(string.format("%02d : %02d", var_32_0, var_32_1))
end

function isAnniversaryEventVisible(arg_33_0)
	if paintWarHUD:isVisible() then
		return table.contains(var_0_2, arg_33_0)
	elseif lastSliceHUD:isVisible() then
		return table.contains(var_0_3, arg_33_0)
	end

	return false
end
