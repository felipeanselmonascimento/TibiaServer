schedule = {}
scheduleWindow = nil

local var_0_0
local var_0_1
local var_0_2 = 0

function getFirstDay(arg_1_0)
	return os.date("*t", arg_1_0).wday
end

function dayExistsInMonth(arg_2_0, arg_2_1, arg_2_2)
	local var_2_0 = os.time({
		year = arg_2_2,
		month = arg_2_1,
		day = arg_2_0
	})
	local var_2_1 = os.date("*t", var_2_0)

	return var_2_1.year == arg_2_2 and var_2_1.month == arg_2_1 and var_2_1.day == arg_2_0
end

local function var_0_3(arg_3_0)
	arg_3_0.day:setColor("#ffffff")
	arg_3_0:setBorderColor("#d4a828")
	arg_3_0:setBorderWidth(1)
end

function makeCalendar(arg_4_0)
	local var_4_0 = os.date("*t", arg_4_0)
	local var_4_1 = os.date("*t")
	local var_4_2 = getFirstDay(os.time({
		day = 1,
		year = var_4_0.year,
		month = var_4_0.month
	})) - 1

	if var_4_2 <= 1 then
		var_4_2 = var_4_2 + 7
	end

	local var_4_3 = scheduleWindow:getChildById("dayGrid")

	var_4_3:destroyChildren()

	local var_4_4 = os.date("%B %Y", arg_4_0):upper()

	scheduleWindow:getChildById("monthLabel"):setText(var_4_4)

	local var_4_5 = os.date("%Y-%m-%d, %H:%M BRT")

	scheduleWindow:getChildById("hourLabel"):setText(var_4_5)

	local var_4_6 = 1
	local var_4_7 = 1
	local var_4_8 = var_4_0.month
	local var_4_9 = var_4_0.year

	for iter_4_0 = 1, 42 do
		local var_4_10 = g_ui.createWidget("DayButton", var_4_3)

		if var_4_8 == var_4_0.month and dayExistsInMonth(var_4_6, var_4_8, var_4_9) then
			var_4_10:setImageSource("/images/ui/calendar/event")

			if iter_4_0 == var_4_2 then
				var_4_10.day:setText(var_4_6)

				var_4_10.time = os.time({
					sec = 0,
					hour = 13,
					min = 0,
					year = var_4_0.year,
					month = var_4_8,
					day = var_4_6
				})

				if var_4_6 == var_4_1.day and var_4_0.month == var_4_1.month and var_4_0.year == var_4_1.year then
					var_0_3(var_4_10)
				end

				var_4_6 = var_4_6 + 1

				configureWidget(var_4_10)
			elseif var_4_6 ~= 1 and dayExistsInMonth(var_4_6, var_4_8, var_4_9) then
				var_4_10.time = os.time({
					sec = 0,
					hour = 13,
					min = 0,
					year = var_4_0.year,
					month = var_4_8,
					day = var_4_6
				})

				var_4_10.day:setText(var_4_6)

				if var_4_6 == var_4_1.day and var_4_0.month == var_4_1.month and var_4_0.year == var_4_1.year then
					var_0_3(var_4_10)
				end

				configureWidget(var_4_10)

				var_4_6 = var_4_6 + 1
			else
				local var_4_11 = os.time({
					day = 1,
					sec = 0,
					hour = 13,
					min = 0,
					year = var_4_0.year,
					month = var_4_8
				}) - (var_4_2 - iter_4_0) * 86400

				var_4_10.day:setText(os.date("%d", var_4_11))
				var_4_10:setImageSource("/images/ui/calendar/void")
				var_4_10.day:setColor("#606060")
				var_4_10:setEnabled(false)
			end
		else
			if not dayExistsInMonth(var_4_6, var_4_8, var_4_9) then
				var_4_6 = var_4_6 - 1
				var_4_8 = var_4_8 + 1

				if var_4_8 > 12 then
					var_4_8 = 1
					var_4_9 = var_4_9 + 1
				end
			end

			local var_4_12 = os.time({
				sec = 0,
				hour = 13,
				min = 0,
				year = var_4_0.year,
				month = var_4_0.month,
				day = var_4_6
			}) + var_4_7 * 86400

			var_4_10.day:setText(os.date("%d", var_4_12))

			var_4_7 = var_4_7 + 1

			var_4_10:setImageSource("/images/ui/calendar/void")
			var_4_10.day:setColor("#606060")
			var_4_10:setEnabled(false)
		end
	end
end

local function var_0_4(arg_5_0, arg_5_1)
	arg_5_1 = arg_5_1 or 0
	arg_5_0 = arg_5_0 or 250

	local var_5_0 = 0.7

	var_0_0:setOpacity(math.min(arg_5_1 / arg_5_0, 1) * var_5_0)
	var_0_0:setVisible(true)
	removeEvent(var_0_0.fadeEvent)

	if arg_5_1 < arg_5_0 then
		var_0_0.fadeEvent = scheduleEvent(function()
			var_0_4(arg_5_0, arg_5_1 + 30)
		end, 30)
	else
		var_0_0.fadeEvent = nil
	end
end

local function var_0_5(arg_7_0, arg_7_1)
	arg_7_1 = arg_7_1 or 0
	arg_7_0 = arg_7_0 or 200

	local var_7_0 = var_0_0:getOpacity()

	removeEvent(var_0_0.fadeEvent)

	local var_7_1 = var_7_0 * math.max((arg_7_0 - arg_7_1) / arg_7_0, 0)

	var_0_0:setOpacity(var_7_1)

	if arg_7_1 < arg_7_0 then
		var_0_0.fadeEvent = scheduleEvent(function()
			var_0_5(arg_7_0, arg_7_1 + 30)
		end, 30)
	else
		var_0_0.fadeEvent = nil

		var_0_0:hide()
		var_0_0:setOpacity(0)
	end
end

function init()
	var_0_0 = g_ui.createWidget("Panel", rootWidget)

	var_0_0:setId("scheduleOverlay")
	var_0_0:setBackgroundColor("#000000")
	var_0_0:setOpacity(0)
	var_0_0:fill("parent")
	var_0_0:hide()

	scheduleWindow = g_ui.displayUI("schedule")

	scheduleWindow:hide()
	g_keyboard.bindKeyDown("Escape", terminate, scheduleWindow)
	makeCalendar(os.time())
	connect(g_game, {
		onGameStart = offline
	})
end

function createHoverPanel()
	if var_0_1 then
		var_0_1:destroy()
	end

	var_0_1 = g_ui.createWidget("Panel", rootWidget)

	var_0_1:setId("calendarHoverPanel")
	var_0_1:setImageSource("/images/ui/entergame/ntextedit")
	var_0_1:setImageBorder(6)
	var_0_1:setWidth(180)
	var_0_1:setVisible(false)
	var_0_1:setPhantom(true)

	local var_10_0 = UIVerticalLayout.create(var_0_1)

	var_0_1:setLayout(var_10_0)

	local var_10_1 = 8
	local var_10_2 = modules.client_login.EventSchedule
	local var_10_3 = var_10_2 and var_10_2.events

	if not var_10_3 or table.empty(var_10_3) then
		local var_10_4 = g_ui.createWidget("Label", var_0_1)

		var_10_4:setText("No events")
		var_10_4:setFont("rajdhani-semibold-18")
		var_10_4:setColor("#909090")
		var_10_4:setTextAlign(AlignLeft)
		var_10_4:setTextAutoResize(true)
		var_10_4:setMarginLeft(10)
		var_10_4:setMarginTop(6)

		var_10_1 = var_10_1 + 28

		var_0_1:setHeight(var_10_1)

		return
	end

	local var_10_5 = os.time()
	local var_10_6 = modules.client_login.getEventByDay(var_10_5)
	local var_10_7 = {}
	local var_10_8 = {}

	for iter_10_0 = 1, 5 do
		local var_10_9 = var_10_5 + iter_10_0 * 24 * 60 * 60
		local var_10_10 = modules.client_login.getEventByDay(var_10_9)

		for iter_10_1, iter_10_2 in ipairs(var_10_10) do
			if not var_10_7[iter_10_2.name] then
				local var_10_11 = false

				for iter_10_3, iter_10_4 in ipairs(var_10_6) do
					if iter_10_4.name == iter_10_2.name then
						var_10_11 = true

						break
					end
				end

				if not var_10_11 then
					var_10_7[iter_10_2.name] = true

					table.insert(var_10_8, iter_10_2)
				end
			end
		end
	end

	if #var_10_6 == 0 and #var_10_8 == 0 then
		local var_10_12 = g_ui.createWidget("Label", var_0_1)

		var_10_12:setText("No active events")
		var_10_12:setFont("rajdhani-semibold-18")
		var_10_12:setColor("#909090")
		var_10_12:setTextAlign(AlignLeft)
		var_10_12:setTextAutoResize(true)
		var_10_12:setMarginLeft(10)
		var_10_12:setMarginTop(6)

		var_10_1 = var_10_1 + 24

		var_0_1:setHeight(var_10_1)

		return
	end

	if #var_10_6 > 0 then
		local var_10_13 = g_ui.createWidget("EventHoverTitle", var_0_1)

		var_10_13:setText("Active Events")
		var_10_13:setColor("#d4a828")
		var_10_13:setMarginTop(6)

		var_10_1 = var_10_1 + 28

		for iter_10_5, iter_10_6 in ipairs(var_10_6) do
			local var_10_14 = g_ui.createWidget("EventHoverLabel", var_0_1)

			var_10_14:setText("  " .. iter_10_6.name)

			local var_10_15 = var_10_14:getChildById("dot")

			if var_10_15 then
				var_10_15:setBackgroundColor(iter_10_6.colorlight)
			end

			var_10_1 = var_10_1 + 22
		end
	end

	if #var_10_8 > 0 then
		local var_10_16 = g_ui.createWidget("EventHoverTitle", var_0_1)

		var_10_16:setText("Upcoming Events")
		var_10_16:setColor("#909090")

		if #var_10_6 > 0 then
			var_10_16:setMarginTop(6)

			var_10_1 = var_10_1 + 6
		else
			var_10_16:setMarginTop(6)
		end

		var_10_1 = var_10_1 + 28

		for iter_10_7, iter_10_8 in ipairs(var_10_8) do
			local var_10_17 = g_ui.createWidget("EventHoverLabel", var_0_1)

			var_10_17:setText("  " .. iter_10_8.name)

			local var_10_18 = var_10_17:getChildById("dot")

			if var_10_18 then
				var_10_18:setBackgroundColor(iter_10_8.colordark)
			end

			var_10_1 = var_10_1 + 22
		end
	end

	local var_10_19 = var_10_1 + 8

	var_0_1:setHeight(var_10_19)
end

function showHoverPanel(arg_11_0)
	if not var_0_1 then
		return
	end

	if not arg_11_0 then
		return
	end

	local var_11_0 = arg_11_0:getPosition()
	local var_11_1 = arg_11_0:getSize()
	local var_11_2 = var_0_1:getHeight()

	var_0_1:setX(var_11_0.x + var_11_1.width / 2 - var_0_1:getWidth() / 2)
	var_0_1:setY(var_11_0.y - var_11_2 - 13)
	var_0_1:show()
	var_0_1:raise()
end

function hideHoverPanel()
	if var_0_1 then
		var_0_1:hide()
	end
end

function refreshHoverPanel()
	createHoverPanel()
end

function nextMonth()
	local var_14_0 = os.date("*t")

	var_0_2 = var_0_2 + 1

	local var_14_1 = var_14_0.month + var_0_2
	local var_14_2 = var_14_0.year

	if var_14_1 > 12 then
		var_14_1 = 1
		var_14_2 = var_14_2 + 1
	end

	local var_14_3 = os.time({
		day = 1,
		year = var_14_2,
		month = var_14_1
	})

	makeCalendar(var_14_3)
end

function backMonth()
	if var_0_2 <= 0 then
		return
	end

	local var_15_0 = os.date("*t")

	var_0_2 = var_0_2 - 1

	local var_15_1 = var_15_0.month + var_0_2
	local var_15_2 = var_15_0.year

	if var_15_1 < 1 then
		local var_15_3 = 12
		local var_15_4 = var_15_2 - 1
	end

	local var_15_5 = os.time({
		day = var_15_0.day,
		year = var_15_0.year,
		month = var_15_0.month + var_0_2
	})

	makeCalendar(var_15_5)
end

local function var_0_6()
	g_effects.fadeOut(scheduleWindow, 200, 0, true)
	var_0_5(200)
	g_client.setInputLockWidget(nil)

	if not modules.client_login.CharacterList.isVisible() then
		modules.client_login.toggleLogo(true)
	end
end

local function var_0_7()
	var_0_0:raise()
	var_0_4(250)
	scheduleWindow:setOpacity(0)
	scheduleWindow:show()
	scheduleWindow:raise()
	scheduleWindow:focus()
	g_effects.fadeIn(scheduleWindow, 250)
	g_client.setInputLockWidget(scheduleWindow)
	modules.client_login.toggleLogo(false)
end

function terminate()
	var_0_6()
end

function offline()
	var_0_6()
end

function toggle()
	if scheduleWindow:isVisible() then
		var_0_6()
	else
		var_0_2 = 0

		makeCalendar(os.time())
		var_0_7()

		local var_20_0 = scheduleWindow:getChildById("dayGrid")

		for iter_20_0, iter_20_1 in pairs(var_20_0:getChildren()) do
			configureWidget(iter_20_1)
		end
	end
end

function configureWidget(arg_21_0)
	local var_21_0, var_21_1 = modules.client_login.getEventByDay(arg_21_0.time)

	if var_21_1 ~= "" then
		arg_21_0:setTooltip(var_21_1)

		arg_21_0.tooltipSide = "left"
		arg_21_0.tooltipDelayed = true
	end

	local var_21_2 = arg_21_0:recursiveGetChildById("event")

	var_21_2:destroyChildren()

	local var_21_3 = 3
	local var_21_4 = #var_21_0
	local var_21_5 = var_21_4 <= var_21_3 and var_21_4 or var_21_3 - 1

	for iter_21_0 = 1, var_21_5 do
		local var_21_6 = var_21_0[iter_21_0]
		local var_21_7 = g_ui.createWidget("EventsScheduleLabel", var_21_2)

		var_21_7:setText(var_21_6.name)

		local var_21_8 = var_21_6.colorlight
		local var_21_9 = tonumber(var_21_8:sub(2, 3), 16)
		local var_21_10 = tonumber(var_21_8:sub(4, 5), 16)
		local var_21_11 = tonumber(var_21_8:sub(6, 7), 16)
		local var_21_12 = math.min(255, math.floor(var_21_9 * 1.15))
		local var_21_13 = math.min(255, math.floor(var_21_10 * 1.15))
		local var_21_14 = math.min(255, math.floor(var_21_11 * 1.15))
		local var_21_15 = math.floor(var_21_9 * 0.65)
		local var_21_16 = math.floor(var_21_10 * 0.65)
		local var_21_17 = math.floor(var_21_11 * 0.65)

		var_21_7:setBackgroundGradientStart(string.format("#%02x%02x%02x", var_21_12, var_21_13, var_21_14))
		var_21_7:setBackgroundGradientEnd(string.format("#%02x%02x%02x", var_21_15, var_21_16, var_21_17))

		if var_21_6.isStartDay or var_21_6.isEndDay then
			var_21_7:setText("*" .. var_21_6.name)
		end

		var_21_7:setTooltip(var_21_1)

		var_21_7.tooltipSide = "left"
		var_21_7.tooltipDelayed = true
	end

	if var_21_3 < var_21_4 then
		local var_21_18 = g_ui.createWidget("EventsScheduleLabel", var_21_2)

		var_21_18:setText("+" .. var_21_4 - var_21_5 .. " more")
		var_21_18:setBackgroundGradientStart("#555555")
		var_21_18:setBackgroundGradientEnd("#333333")
		var_21_18:setTooltip(var_21_1)

		var_21_18.tooltipSide = "left"
		var_21_18.tooltipDelayed = true
	end
end
