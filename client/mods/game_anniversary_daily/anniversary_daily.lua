local var_0_0 = {
	"Request a special birthday mission from NPC Nocturnia Incarnate and complete whatever task they assign you to celebrate the occasion.",
	"Face the boss Necrolune in a duo battle to complete the mission and prove your courage against this fearsome entity of the cursed moon.",
	"Complete the maze manually or use a Maze Ticket to finish the mission.",
	"Take part in at least two different minigames on the Birthday Island to complete this mission.",
	"This is the final challenge! Join forces to defeat Nocturnia and claim your ultimate reward for conquering the event greatest lunar trial. Defeating the boss at any difficulty will count toward your mission progress."
}
local var_0_1 = {
	25,
	75,
	125,
	150
}

local function var_0_2(arg_1_0)
	return arg_1_0 < 8 and 0 or arg_1_0 <= 200 and 10 or arg_1_0 <= 500 and 20 or arg_1_0 <= 800 and 30 or arg_1_0 <= 1400 and 40 or arg_1_0 <= 2000 and 50 or 60
end

local var_0_3
local var_0_4
local var_0_5

function init()
	var_0_3 = g_ui.displayUI("anniversary_daily")
	var_0_4 = g_ui.createWidget("CWarningPanel", g_ui.getRootWidget())

	var_0_3:hide()
	var_0_4:hide()
	connect(g_game, {
		onGameEnd = onGameEnd,
		onReceivePumpkinEventData = onReceivePumpkinEventData
	})
end

function terminate()
	if not var_0_3 then
		return
	end

	var_0_3:destroy()
	disconnect(g_game, {
		onGameEnd = onGameEnd,
		onReceivePumpkinEventData = onReceivePumpkinEventData
	})
end

function show()
	if not var_0_3 or var_0_3:isVisible() then
		return
	end

	var_0_3:show(true)
	var_0_3:raise()
	var_0_3:focus()
	g_client.setInputLockWidget(var_0_3)
end

function hide()
	if not var_0_3 then
		return
	end

	var_0_3:hide()
	g_client.setInputLockWidget(nil)

	var_0_5 = nil
end

function onGameEnd()
	hide()

	if var_0_4 then
		var_0_4:hide()
	end
end

function onReceivePumpkinEventData(arg_7_0, arg_7_1, arg_7_2)
	local var_7_0 = g_game.getLocalPlayer()

	if not var_7_0 or not var_0_3 then
		return
	end

	local var_7_1 = var_0_3:recursiveGetChildById("cardsContent")
	local var_7_2 = var_0_3:recursiveGetChildById("pointsLabel")
	local var_7_3 = var_0_3:recursiveGetChildById("tooltip")

	var_0_5 = nil

	var_7_3:setText("Select a mission to see its description. Missions ready to be collected are highlighted - click on them to claim your cake points.")

	local var_7_4 = {
		1,
		1,
		2,
		2,
		3
	}

	for iter_7_0, iter_7_1 in pairs(arg_7_1) do
		local var_7_5 = iter_7_1[1]
		local var_7_6 = iter_7_1[2]
		local var_7_7 = iter_7_1[3]
		local var_7_8 = iter_7_1[5]
		local var_7_9 = var_7_1:recursiveGetChildById("anniversaryCard" .. iter_7_0)
		local var_7_10 = var_7_9:recursiveGetChildById("imgRepresent")
		local var_7_11 = var_7_9:recursiveGetChildById("checkIcon")

		var_7_9:setOn(false)

		if var_7_6 then
			var_7_9:setImageSource("/images/game/anniversary-daily/" .. var_7_4[iter_7_0] .. "-colected")
			var_7_10:setImageShader("image_black_white")
			var_7_11:setVisible(true)
			var_7_9:setTooltip("Mission already completed and reward collected.")
		elseif var_7_7 then
			var_7_9:setImageSource("/images/game/anniversary-daily/" .. var_7_4[iter_7_0] .. "-wait")
			var_7_10:setImageShader("")
			var_7_11:setVisible(false)
			var_7_9:setTooltip("Click to claim your cake points for this mission!")
		elseif var_7_5 then
			var_7_9:setImageSource("/images/game/anniversary-daily/" .. var_7_4[iter_7_0])
			var_7_10:setImageShader("")
			var_7_11:setVisible(false)
			var_7_9:setTooltip("Click to see mission details.")
		end

		function var_7_9.onClick()
			if var_7_7 then
				g_game.requestDailyPumpkinData(1, var_7_8)
			elseif var_7_5 then
				if var_0_5 then
					var_0_5:setOn(false)
				end

				var_7_9:setOn(true)

				var_0_5 = var_7_9

				local var_8_0 = var_0_0[iter_7_0]

				if iter_7_0 == 3 then
					var_8_0 = string.format(var_8_0, math.floor(var_7_0:getLevel() / 13))
				elseif iter_7_0 == 4 then
					var_8_0 = string.format(var_8_0, var_0_2(var_7_0:getLevel()))
				end

				var_7_3:setText(var_8_0)
			elseif var_7_6 then
				var_7_3:setText("This mission has already been completed and its reward was collected.")
			end
		end
	end

	local var_7_12 = var_0_3:recursiveGetChildById("bgAnim0")
	local var_7_13 = var_0_3:recursiveGetChildById("lineAnim0")
	local var_7_14 = var_0_3:recursiveGetChildById("modBgAnim1")
	local var_7_15 = var_0_3:recursiveGetChildById("lineAnim1")
	local var_7_16 = var_0_3:recursiveGetChildById("modBgAnim2")
	local var_7_17 = var_0_3:recursiveGetChildById("lineAnim2")
	local var_7_18 = var_0_3:recursiveGetChildById("modBgAnim3")

	for iter_7_2, iter_7_3 in pairs(arg_7_2) do
		local var_7_19 = var_0_3:recursiveGetChildById("itemReward" .. iter_7_2 - 1)

		function var_7_19.onClick()
			if not iter_7_3 then
				g_game.requestDailyPumpkinData(2, iter_7_2)
			end
		end

		local var_7_20 = var_0_1[iter_7_2] or 0

		if iter_7_3 then
			var_7_19:setImageShader("image_black_white")
			var_7_19:setTooltip("Reward already collected.")
		elseif var_7_20 <= arg_7_0 then
			var_7_19:setImageShader("")
			var_7_19:setTooltip(string.format("Click to claim this reward\n(%d cake points).", var_7_20))
		else
			var_7_19:setImageShader("")
			var_7_19:setTooltip(string.format("Requires %d cake points", var_7_20))
		end

		if iter_7_2 == 1 then
			var_7_13:setVisible(iter_7_3)
		elseif iter_7_2 == 2 then
			var_7_15:setVisible(iter_7_3)
		elseif iter_7_2 == 3 then
			var_7_17:setVisible(iter_7_3)
		end
	end

	if arg_7_0 >= 25 then
		var_7_12:setVisible(true)
	end

	if arg_7_0 >= 75 then
		var_7_14:setVisible(true)
	end

	if arg_7_0 >= 125 then
		var_7_16:setVisible(true)
	end

	if arg_7_0 >= 150 then
		var_7_18:setVisible(true)
	end

	var_7_2:setText(tostring(arg_7_0))
	show()
end

function closeWarningPanel()
	if var_0_4 then
		var_0_4:hide()
		g_client.setInputLockWidget(nil)
	end
end

function showAnniversaryDailyPanel()
	local var_11_0 = g_game.getLocalPlayer()

	if not var_11_0 or not var_0_4 then
		return
	end

	if var_11_0:getLevel() >= 300 then
		g_game.requestDailyPumpkinData()
	else
		var_0_4:show()
		var_0_4:focus()
		g_client.setInputLockWidget(var_0_4)
	end
end
