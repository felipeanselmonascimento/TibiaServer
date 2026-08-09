local var_0_0
local var_0_1 = {
	currentPage = 1,
	currentTotalPages = 1
}

local function var_0_2(arg_1_0)
	if not arg_1_0 or arg_1_0 == "" then
		return ""
	end

	local var_1_0, var_1_1, var_1_2, var_1_3, var_1_4, var_1_5 = arg_1_0:match("(%d+)[-/](%d+)[-/](%d+)[%s%-]+(%d+):(%d+):(%d+)")

	if not var_1_0 then
		var_1_0, var_1_1, var_1_2, var_1_3, var_1_4 = arg_1_0:match("(%d+)[-/](%d+)[-/](%d+)[%s%-]+(%d+):(%d+)")
		var_1_5 = "00"
	end

	if not var_1_0 then
		return arg_1_0
	end

	return string.format("%02d.%02d.%04d - %02d:%02d:%02d", var_1_2, var_1_1, var_1_0, var_1_3, var_1_4, var_1_5)
end

function init()
	var_0_0 = g_ui.displayUI("birthday_history")

	var_0_0:hide()
	connect(g_game, {
		onGameEnd = hide,
		onBirthdayHistory = onBirthdayHistory
	})
end

function terminate()
	disconnect(g_game, {
		onGameEnd = hide,
		onBirthdayHistory = onBirthdayHistory
	})

	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end
end

function show()
	if not var_0_0 then
		return
	end

	var_0_0:show(true)
	var_0_0:raise()
	var_0_0:focus()
	g_ui.setInputLockWidget(var_0_0)
end

function hide()
	if not var_0_0 then
		return
	end

	g_ui.setInputLockWidget(nil)
	var_0_0:hide()
end

function toggle()
	if not var_0_0 then
		return
	end

	if var_0_0:isVisible() then
		hide()
	else
		var_0_1.currentPage = 1

		g_game.requestBirthdayHistory(var_0_1.currentPage)
	end
end

function managePages(arg_7_0)
	if not var_0_0 then
		return
	end

	if arg_7_0 == var_0_0:recursiveGetChildById("nextButton") then
		if var_0_1.currentPage < var_0_1.currentTotalPages then
			var_0_1.currentPage = var_0_1.currentPage + 1

			g_game.requestBirthdayHistory(var_0_1.currentPage)
		end
	elseif arg_7_0 == var_0_0:recursiveGetChildById("prevButton") then
		if var_0_1.currentPage > 1 then
			var_0_1.currentPage = var_0_1.currentPage - 1

			g_game.requestBirthdayHistory(var_0_1.currentPage)
		end
	elseif arg_7_0 == var_0_0:recursiveGetChildById("first") then
		if var_0_1.currentPage ~= 1 then
			var_0_1.currentPage = 1

			g_game.requestBirthdayHistory(var_0_1.currentPage)
		end
	elseif arg_7_0 == var_0_0:recursiveGetChildById("last") and var_0_1.currentPage ~= var_0_1.currentTotalPages then
		var_0_1.currentPage = var_0_1.currentTotalPages

		g_game.requestBirthdayHistory(var_0_1.currentPage)
	end
end

function onBirthdayHistory(arg_8_0, arg_8_1, arg_8_2)
	if not var_0_0 then
		return
	end

	var_0_1.currentPage = arg_8_0 or 1
	var_0_1.currentTotalPages = math.max(arg_8_1 or 1, 1)

	local var_8_0 = var_0_0:recursiveGetChildById("historyList")

	if not var_8_0 then
		return
	end

	var_8_0:destroyChildren()

	for iter_8_0, iter_8_1 in pairs(arg_8_2) do
		local var_8_1 = g_ui.createWidget("BirthdayHistoryWidget", var_8_0)

		var_8_1:recursiveGetChildById("date"):setText(var_0_2(iter_8_1.date))
		var_8_1:recursiveGetChildById("description"):setText(iter_8_1.description or "")

		local var_8_2 = var_8_1:recursiveGetChildById("amount")
		local var_8_3 = iter_8_1.amount or 0

		if var_8_3 > 0 then
			var_8_2:setText("+" .. var_8_3)
			var_8_2:setColor("#44ad25")
		else
			var_8_2:setText(tostring(var_8_3))
			var_8_2:setColor("#d33c3c")
		end

		var_8_1:setBackgroundColor(iter_8_0 % 2 == 0 and "#414141" or "#484848")
	end

	local var_8_4 = var_0_0:recursiveGetChildById("page")

	if var_8_4 then
		var_8_4:setText(string.format("%d / %d", var_0_1.currentPage, var_0_1.currentTotalPages))
	end

	if not var_0_0:isVisible() then
		show()
	end
end
