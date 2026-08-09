podiumWindow = nil

local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4 = {}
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
local var_0_15 = 0
local var_0_16 = {}
local var_0_17 = {}

function init()
	podiumWindow = g_ui.displayUI("mpodium.otui")

	podiumWindow:hide()

	var_0_1 = podiumWindow:recursiveGetChildById("PreviewGround")
	var_0_0 = podiumWindow:recursiveGetChildById("monsterList")
	var_0_2 = podiumWindow:recursiveGetChildById("searchfiltercreatures")

	connect(g_game, {
		onParseMonsterPodium = onParseMonsterPodium
	})
end

function terminate()
	podiumWindow:hide()

	selectedOption = nil
	searchFilterCharmText = ""

	disconnect(g_game, {
		onParseMonsterPodium = onParseMonsterPodium
	})
end

function hide()
	if not var_0_14 and var_0_11 then
		var_0_11:setOutfitVisible(false)
	end

	if var_0_11 then
		var_0_11:setOutfit({})
	end

	var_0_2:clearText()

	var_0_12 = nil
	var_0_13 = nil
	var_0_15 = 0

	if podiumWindow and podiumWindow:isVisible() then
		podiumWindow:hide()
	end

	g_ui.setInputLockWidget(nil)
end

function requestMonsterData(arg_4_0)
	var_0_10 = arg_4_0:getId()

	g_game.requestPodiumData(arg_4_0)
	var_0_0:destroyChildren()
end

function onParseMonsterPodium(arg_5_0, arg_5_1, arg_5_2, arg_5_3, arg_5_4, arg_5_5, arg_5_6, arg_5_7, arg_5_8, arg_5_9)
	if not podiumWindow:isVisible() then
		podiumWindow:show()
		podiumWindow:focus()
		g_ui.setInputLockWidget(podiumWindow)
	end

	var_0_15 = arg_5_1
	var_0_4 = arg_5_0
	var_0_5 = arg_5_2
	var_0_6 = arg_5_5
	var_0_7 = arg_5_8
	var_0_14 = arg_5_8
	var_0_8 = arg_5_7
	var_0_9 = arg_5_9
	var_0_16 = arg_5_3
	var_0_17 = arg_5_4

	var_0_1.item:setItemId(arg_5_6)

	var_0_11 = var_0_1.item:getItem()

	podiumWindow:recursiveGetChildById("ShowFloor").floor:setChecked(true)
	podiumWindow:recursiveGetChildById("creatureShow"):setChecked(var_0_7)
	podiumWindow:recursiveGetChildById("podium"):setChecked(var_0_8)
	showMonsterPodium()
end

function showMonsterPodium(arg_6_0)
	var_0_11 = var_0_1.item:getItem()

	if not var_0_11 then
		return
	end

	if var_0_4.type ~= 128 then
		var_0_12 = var_0_4
	end

	if var_0_7 and var_0_12 then
		var_0_11:setOutfitVisible(true)
		var_0_11:setOutfit(var_0_12)
	else
		var_0_11:setOutfitVisible(false)
	end

	var_0_11:setPodiumVisible(var_0_8)
	var_0_11:setPodiumDirection(var_0_9)

	local var_6_0 = g_things.getMonsterList()

	if var_0_5 then
		for iter_6_0, iter_6_1 in pairs(var_0_16) do
			local var_6_1 = string.capitalize(iter_6_1)

			if arg_6_0 and not matchText(arg_6_0, var_6_1:lower()) then
				-- block empty
			else
				local var_6_2 = g_ui.createWidget("PodiumCreatureBox", var_0_0)

				var_6_2.checkBox.name:setText(var_6_1)

				if var_6_2.checkBox.name:isTextWraped() then
					var_6_2.checkBox.name:setMarginTop(32)
				end

				var_6_2.checkBox.creature:setRaceID(iter_6_0)
				var_6_2.checkBox.creature:setOutfit({
					type = var_6_0[iter_6_0][2],
					auxType = var_6_0[iter_6_0][3],
					head = var_6_0[iter_6_0][4],
					body = var_6_0[iter_6_0][5],
					legs = var_6_0[iter_6_0][6],
					feet = var_6_0[iter_6_0][7],
					addons = var_6_0[iter_6_0][8]
				})
			end
		end
	else
		for iter_6_2, iter_6_3 in pairs(var_0_17) do
			local var_6_3 = var_6_0[iter_6_3]

			if arg_6_0 and not matchText(arg_6_0, var_6_3[1]:lower()) then
				-- block empty
			else
				local var_6_4 = g_ui.createWidget("PodiumCreatureBox", var_0_0)

				var_6_4.checkBox.name:setText(var_6_3[1])

				if var_6_4.checkBox.name:isTextWraped() then
					var_6_4.checkBox.name:setMarginTop(32)
				end

				var_6_4.checkBox.creature:setRaceID(iter_6_3)
				var_6_4.checkBox.creature:setOutfit({
					type = var_6_3[2],
					auxType = var_6_3[3],
					head = var_6_3[4],
					body = var_6_3[5],
					legs = var_6_3[6],
					feet = var_6_3[7],
					addons = var_6_3[8]
				})
			end
		end
	end
end

function showFloor(arg_7_0)
	if arg_7_0 then
		var_0_1:setImageSource("/images/game/outfit_ground")
	else
		var_0_1:setImageSource("images/ui/panel-background")
	end
end

function showCreatureOutfit(arg_8_0)
	var_0_7 = arg_8_0

	if not var_0_11 then
		return
	end

	if arg_8_0 then
		var_0_11:setOutfitVisible(true)
		var_0_11:setOutfit(var_0_11:getOutfit())
	else
		var_0_11:setOutfitVisible(false)
	end
end

function showPodiumItem(arg_9_0)
	if var_0_11 then
		var_0_11:setPodiumVisible(arg_9_0)
	end
end

function onCheckBox(arg_10_0, arg_10_1)
	local var_10_0 = arg_10_0

	if arg_10_1 then
		var_10_0 = arg_10_0:recursiveGetChildById("creature")

		if var_0_13 then
			var_0_13:setChecked(false)
		end

		var_0_13 = arg_10_0

		arg_10_0:setChecked(true)
	else
		if var_0_13 then
			var_0_13:setChecked(false)
		end

		var_0_13 = arg_10_0:getParent()

		var_0_13:setChecked(true)
	end

	var_0_12 = var_10_0:getOutfit()
	var_0_15 = var_10_0:getRaceID()

	var_0_11:setOutfit(var_10_0:getOutfit())

	if var_0_7 then
		var_0_11:setOutfitVisible(true)
	end
end

function onChangeDirection(arg_11_0)
	if not var_0_11 then
		return
	end

	local var_11_0 = var_0_11:getPodiumDir()

	if arg_11_0 then
		if var_11_0 == 0 then
			var_0_11:setPodiumDirection(3)
		else
			var_0_11:setPodiumDirection(var_11_0 - 1)
		end
	elseif var_11_0 >= 3 then
		var_0_11:setPodiumDirection(0)
	else
		var_0_11:setPodiumDirection(var_11_0 + 1)
	end
end

function onSelectCreature()
	if not var_0_11 then
		return
	end

	if not var_0_15 or var_0_15 == 0 then
		var_0_11:setOutfitVisible(false)
	end

	if not var_0_7 then
		var_0_15 = 0
	end

	g_game.sendMonsterPodiumOutfit(var_0_15, var_0_6, var_0_10, var_0_11:getPodiumDir(), var_0_11:isPodiumVisible(), var_0_7)
	hide()
end

function onSearchChange(arg_13_0)
	var_0_0:destroyChildren()

	if #arg_13_0:getText() == 0 then
		showMonsterPodium()

		return
	end

	showMonsterPodium(arg_13_0:getText())
end
