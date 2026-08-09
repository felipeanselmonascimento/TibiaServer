ImbuementTracker = {}
ImbuementTracker.__index = ImbuementTracker

local var_0_0
local var_0_1 = {}
local var_0_2 = {}
local var_0_3 = {
	LAST_BETWEEN = 2,
	LESS_THAN_ONE = 1,
	NO_ACTIVE = 4,
	MORE_THAN_THREE = 3
}

local function var_0_4(arg_1_0)
	local var_1_0 = math.floor(arg_1_0 / 3600)
	local var_1_1 = math.floor(arg_1_0 % 3600 / 60)
	local var_1_2 = arg_1_0 % 60
	local var_1_3 = string.format("%02d", var_1_1)
	local var_1_4 = string.format("%02d", var_1_2)
	local var_1_5

	if var_1_0 >= 10 then
		var_1_5 = var_1_0 .. "h"
	elseif var_1_0 >= 1 then
		var_1_5 = var_1_0 .. "h" .. var_1_3
	elseif var_1_1 >= 10 then
		var_1_5 = var_1_3 .. "m"
	elseif var_1_1 >= 1 then
		var_1_5 = var_1_1 .. "m" .. var_1_4
	else
		var_1_5 = var_1_4 .. "s"
	end

	return var_1_5, var_1_0, var_1_1, var_1_2
end

local function var_0_5(arg_2_0)
	if arg_2_0 < 1 then
		return "#d33c3c"
	elseif arg_2_0 < 3 then
		return "#f8db38"
	end

	return "#bfbfbf"
end

local function var_0_6(arg_3_0, arg_3_1, arg_3_2)
	arg_3_0:setVisible(true)
	arg_3_1:setVisible(true)

	if arg_3_2.imbuementId ~= 0 then
		local var_3_0, var_3_1, var_3_2, var_3_3 = var_0_4(arg_3_2.time)

		arg_3_0:setImageSource("/images/game/imbuing/imbuement-icons-64")
		arg_3_0:setImageClip(getFramePosition(arg_3_2.imbuementId, 64, 64, 21) .. " 64 64")
		arg_3_0:setText(var_3_0)
		arg_3_0:setColor(var_0_5(var_3_1))

		if var_3_1 < 1 and var_3_2 < 1 then
			arg_3_0:setTooltip(tr("%s\n\nTime remaining: %s seconds", arg_3_2.description, var_3_3))
		elseif var_3_1 < 1 then
			arg_3_0:setTooltip(tr("%s\n\nTime remaining: %sm %sseconds", arg_3_2.description, var_3_2, var_3_3))
		else
			arg_3_0:setTooltip(tr("%s\n\nTime remaining: %sh %smin", arg_3_2.description, var_3_1, var_3_2))
		end
	else
		arg_3_0:setImageSource("/images/game/trackers/imbue-slot")
		arg_3_0:setImageClip("0 0 32 32")
		arg_3_0:setText("")
		arg_3_0:setColor("#bfbfbf")
		arg_3_0:setTooltip(tr("Empty slot"))
	end
end

local function var_0_7(arg_4_0)
	local var_4_0 = {}

	for iter_4_0, iter_4_1 in pairs(arg_4_0) do
		local var_4_1 = true
		local var_4_2 = 0

		for iter_4_2, iter_4_3 in pairs(iter_4_1.slots) do
			if iter_4_3.imbuementId == 0 then
				var_4_2 = var_4_2 + 1
			else
				var_4_1 = true

				local var_4_3 = math.floor(iter_4_3.time / 3600)

				if iter_4_3.imbuementId ~= 0 then
					if not var_0_1[var_0_3.LESS_THAN_ONE] and var_4_3 < 1 and var_4_2 < iter_4_2 then
						var_4_1 = false
					end

					if not var_0_1[var_0_3.LAST_BETWEEN] and var_4_3 >= 1 and var_4_3 <= 3 and var_4_2 < iter_4_2 then
						var_4_1 = false
					end

					if not var_0_1[var_0_3.MORE_THAN_THREE] and var_4_3 > 3 and var_4_2 < iter_4_2 then
						var_4_1 = false
					end
				end
			end
		end

		if not var_0_1[var_0_3.NO_ACTIVE] and var_4_2 == #iter_4_1.slots then
			var_4_1 = false
		end

		if var_4_1 then
			table.insert(var_4_0, iter_4_1)
		end
	end

	return var_4_0
end

function ImbuementTracker.onReceiveData(arg_5_0)
	var_0_0 = arg_5_0

	ImbuementTracker.showTrackerData()
end

function ImbuementTracker.showTrackerData()
	if not var_0_0 or not g_game.isOnline() then
		return
	end

	local var_6_0 = var_0_7(var_0_0)
	local var_6_1 = imbuementTrackerWindow.contentsPanel

	for iter_6_0, iter_6_1 in pairs(var_6_1:getChildren()) do
		local var_6_2 = tonumber(iter_6_1:getId():match("itemSlot_(%d+)"))
		local var_6_3 = table.findbyfield(var_6_0, "slotPosition", var_6_2) or nil

		iter_6_1:setVisible(var_6_3 ~= nil)

		if not var_6_3 then
			-- block empty
		else
			iter_6_1.itemSlot:setItem(var_6_3.item)

			local var_6_4 = {
				z = 0,
				x = 65535,
				y = var_6_3.slotPosition
			}
			local var_6_5 = iter_6_1.itemSlot:getItem()

			var_6_5:setPosition(var_6_4)
			var_6_5:setStaticThing(true)

			if var_6_5:isContainer() then
				updateFlags(var_6_5, iter_6_1.itemSlot)
			end

			for iter_6_2 = 1, 3 do
				local var_6_6 = iter_6_1:recursiveGetChildById("panel" .. iter_6_2)
				local var_6_7 = iter_6_1:recursiveGetChildById("imbueContainer" .. iter_6_2)

				if var_6_3.slots[iter_6_2] then
					var_0_6(var_6_7, var_6_6, var_6_3.slots[iter_6_2])
				end

				var_6_6:setVisible(var_6_3.slots[iter_6_2] ~= nil)
				var_6_7:setVisible(var_6_3.slots[iter_6_2] ~= nil)
			end
		end
	end
end

function ImbuementTracker.initSortFields()
	var_0_1[var_0_3.LESS_THAN_ONE] = var_0_2.showAlmostGone
	var_0_1[var_0_3.LAST_BETWEEN] = var_0_2.showUsed
	var_0_1[var_0_3.MORE_THAN_THREE] = var_0_2.showAlmostNew
	var_0_1[var_0_3.NO_ACTIVE] = var_0_2.showEmptySlots

	imbuementTrackerWindow:setContentMaximumHeight(225)
end

function ImbuementTracker.onSortButton()
	local var_8_0 = g_ui.createWidget("PopupMenu")

	var_8_0:setGameMenu(true)
	var_8_0:addCheckBoxOption(tr("Show imbuements that last less than 1h"), function()
		ImbuementTracker.sortFilterCheck(var_0_3.LESS_THAN_ONE)
	end, "", var_0_1[var_0_3.LESS_THAN_ONE])
	var_8_0:addCheckBoxOption(tr("Show imbuements that last between 1h and 3h"), function()
		ImbuementTracker.sortFilterCheck(var_0_3.LAST_BETWEEN)
	end, "", var_0_1[var_0_3.LAST_BETWEEN])
	var_8_0:addCheckBoxOption(tr("Show imbuements that last more than 3h"), function()
		ImbuementTracker.sortFilterCheck(var_0_3.MORE_THAN_THREE)
	end, "", var_0_1[var_0_3.MORE_THAN_THREE])
	var_8_0:addCheckBoxOption(tr("Show items with no active imbuement"), function()
		ImbuementTracker.sortFilterCheck(var_0_3.NO_ACTIVE)
	end, "", var_0_1[var_0_3.NO_ACTIVE])
	var_8_0:display(g_window.getMousePosition())
end

function ImbuementTracker.sortFilterCheck(arg_13_0)
	var_0_1[arg_13_0] = not var_0_1[arg_13_0]

	if arg_13_0 == var_0_3.LESS_THAN_ONE then
		var_0_2.showAlmostGone = var_0_1[arg_13_0]
	elseif arg_13_0 == var_0_3.LAST_BETWEEN then
		var_0_2.showUsed = var_0_1[arg_13_0]
	elseif arg_13_0 == var_0_3.MORE_THAN_THREE then
		var_0_2.showAlmostNew = var_0_1[arg_13_0]
	else
		var_0_2.showEmptySlots = var_0_1[arg_13_0]
	end

	ImbuementTracker.showTrackerData()
end

function ImbuementTracker.online()
	var_0_2 = modules.game_sidebars.getImbuementTrackerConfig()

	if table.empty(var_0_2) then
		var_0_2 = {
			showEmptySlots = true,
			contentMaximized = true,
			contentHeight = 0,
			showAlmostGone = true,
			showAlmostNew = true,
			showUsed = true
		}
	end
end

function ImbuementTracker.offline()
	modules.game_sidebars.registerImbuementTrackerConfig(var_0_2)
end
