teams = nil
finalResult = nil

local var_0_0 = 0
local var_0_1 = 0
local var_0_2 = 0
local var_0_3 = 0
local var_0_4 = {}
local var_0_5
local var_0_6

function init()
	teams = g_ui.displayUI("styles/teams")
	finalResult = g_ui.displayUI("styles/info")

	hide()
	finalResult:hide()

	hordeHP = teams.horde:recursiveGetChildById("hordeHp")
	hordeTowerHP = teams.horde:recursiveGetChildById("towerHp")
	hordeHPLabel = teams.horde:recursiveGetChildById("crystalHealthLabel")
	ahordeTowerHPLabel = teams.horde:recursiveGetChildById("towerHealthLabel")
	allianceHP = teams.alliance:recursiveGetChildById("allianceHp")
	allianceTowerHP = teams.alliance:recursiveGetChildById("towerHp")
	allianceHPLabel = teams.alliance:recursiveGetChildById("crystalHealthLabel")
	allianceTowerHPLabel = teams.alliance:recursiveGetChildById("towerHealthLabel")

	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onCastleData = onCastleData,
		onCastleWinner = onCastleWinner,
		onCastleKills = onCastleKills
	})
end

function online()
	var_0_4 = {}
end

function offline()
	removeEvent(var_0_5)

	var_0_5 = nil

	hide()
end

function terminate()
	if teams then
		teams:destroy()

		teams = nil
	end

	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onCastleData = onCastleData,
		onCastleWinner = onCastleWinner,
		onCastleKills = onCastleKills
	})
end

function toggle()
	if teams:isVisible() then
		teams:hide()
	else
		teams:show(true)
	end
end

function hide()
	teams:hide()
end

function show()
	teams:show(true)
end

function onCastleData(arg_8_0, arg_8_1, arg_8_2, arg_8_3, arg_8_4, arg_8_5)
	if not teams:isVisible() then
		teams:show(true)
	end

	if var_0_5 then
		removeEvent(var_0_5)
	end

	var_0_5 = scheduleEvent(function()
		hide()
	end, 60000)

	if arg_8_0 == 1 then
		var_0_0 = arg_8_3

		updateAllianceData(arg_8_4, arg_8_5)
	else
		var_0_1 = arg_8_3

		updateHordeData(arg_8_4, arg_8_5)
	end
end

local function var_0_7(arg_10_0, arg_10_1)
	if arg_10_0.kills == arg_10_1.kills then
		return arg_10_0.deaths < arg_10_1.deaths
	else
		return arg_10_0.kills > arg_10_1.kills
	end
end

function onCastleWinner(arg_11_0, arg_11_1)
	if var_0_5 then
		removeEvent(var_0_5)
	end

	var_0_4 = {}
	var_0_5 = scheduleEvent(function()
		hide()
	end, 3000)

	finalResult:show(true)
	finalResult.contentPanel.winnerName:setText(arg_11_0)

	function finalResult.onClick()
		g_window.setClipboardText(arg_11_0)
		modules.game_textmessage.displayStatusMessage(tr("You copied the winning player's name!"))
	end

	finalResult.contentPanel.trophy:setItemId(49659)
	finalResult.contentPanel.allianceCount:setText(var_0_0)
	finalResult.contentPanel.allianceCount:setColor("#20a0ff")
	finalResult.contentPanel.hordeCount:setText(var_0_1)
	finalResult.contentPanel.hordeCount:setColor("#d33c3c")
	finalResult.contentPanel.winnerOutfit:setOutfit(arg_11_1)
end

function updateHordeData(arg_14_0, arg_14_1)
	local var_14_0 = arg_14_1[1]
	local var_14_1 = arg_14_1[2]

	hordeHP:setPercent(arg_14_0)
	hordeHPLabel:setText(arg_14_0 .. "%")
	hordeTowerHP:setPercent((var_14_0 + var_14_1) / 2)
	ahordeTowerHPLabel:setText((var_14_0 + var_14_1) / 2 .. "%")
end

function updateAllianceData(arg_15_0, arg_15_1)
	local var_15_0 = arg_15_1[1]
	local var_15_1 = arg_15_1[2]

	allianceHP:setPercent(arg_15_0)
	allianceHPLabel:setText(arg_15_0 .. "%")
	allianceTowerHP:setPercent((var_15_0 + var_15_1) / 2)
	allianceTowerHPLabel:setText((var_15_0 + var_15_1) / 2 .. "%")
end

function onCastleKills(arg_16_0, arg_16_1)
	if var_0_6 then
		var_0_6:cancel()
	end

	local var_16_0 = arg_16_0 == 2 and "Horde" or "Alliance"
	local var_16_1 = var_16_0 == "Horde" and "#d33c3c" or "#20a0ff"

	for iter_16_0, iter_16_1 in pairs(arg_16_1) do
		table.insert(var_0_4, {
			name = iter_16_1[1],
			team = var_16_0,
			kills = iter_16_1[2],
			deaths = iter_16_1[3],
			color = var_16_1
		})
	end

	var_0_6 = scheduleEvent(function()
		createPlayerStats()
	end, 500)
end

function createPlayerStats()
	table.sort(var_0_4, var_0_7)
	finalResult.contentPanel.killsRank:destroyChildren()

	for iter_18_0, iter_18_1 in ipairs(var_0_4) do
		local var_18_0 = g_ui.createWidget("PlayerWidget", finalResult.contentPanel.killsRank)

		var_18_0:setBackgroundColor(iter_18_0 % 2 == 0 and "#414141" or "#484848")

		if iter_18_0 == 1 then
			var_18_0:setMarginTop(16)

			local var_18_1 = g_ui.createWidget("UILabel", var_18_0)

			var_18_1:setText("MVP")
			var_18_1:setColor("$var-text-cip-color-yellow")
			var_18_1:setFont("$var-cip-font")
			var_18_1:setTextAutoResize(true)
			var_18_1:addAnchor(AnchorRight, "name", AnchorRight)
			var_18_1:addAnchor(AnchorVerticalCenter, "name", AnchorVerticalCenter)
			var_18_1:setMarginRight(9)
		end

		var_18_0.rank:setText(tostring(iter_18_0))
		var_18_0.name:setText(iter_18_1.name)
		var_18_0.name:setColor(iter_18_1.color)
		var_18_0.kills:setText(tostring(iter_18_1.kills))
		var_18_0.deaths:setText(tostring(iter_18_1.deaths))
	end
end
