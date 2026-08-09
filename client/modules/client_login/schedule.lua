if not EventSchedule then
	EventSchedule = {}
	EventSchedule.__index = EventSchedule
end

EventSchedule.events = {}

local function var_0_0(arg_1_0)
	local var_1_0, var_1_1, var_1_2, var_1_3, var_1_4, var_1_5 = arg_1_0:match("(%d+)-(%d+)-(%d+) (%d+):(%d+):(%d+)")

	return (os.time({
		year = tonumber(var_1_0),
		month = tonumber(var_1_1),
		day = tonumber(var_1_2),
		hour = tonumber(var_1_3),
		min = tonumber(var_1_4),
		sec = tonumber(var_1_5)
	}))
end

function EventSchedule.configureEvent(arg_2_0, arg_2_1)
	local var_2_0 = {}
	local var_2_1 = {}
	local var_2_2 = ""
	local var_2_3 = ""
	local var_2_4 = os.time()

	for iter_2_0, iter_2_1 in ipairs(EventSchedule.events or {}) do
		local var_2_5 = var_0_0(iter_2_1.startdate.date)
		local var_2_6 = var_0_0(iter_2_1.enddate.date)
		local var_2_7 = var_2_5 <= var_2_4 and var_2_4 <= var_2_6

		if iter_2_1.recurring then
			local var_2_8 = os.date("*t", var_2_5).day

			if #iter_2_1.recurringweekdays > 0 then
				var_2_7 = var_2_7 and table.find(iter_2_1.recurringweekdays, weekday) ~= nil
			elseif #iter_2_1.recurringmonthdays > 0 then
				var_2_7 = var_2_7 and table.find(iter_2_1.recurringmonthdays, day) ~= nil
			else
				var_2_7 = var_2_7 and day == var_2_8
			end
		end

		if var_2_7 then
			table.insert(var_2_0, iter_2_1)

			if var_2_2 ~= "" then
				var_2_2 = var_2_2 .. "\n\n"
			end

			var_2_2 = var_2_2 .. iter_2_1.name .. ":\n" .. string.todivide(iter_2_1.description, 10)
		elseif var_2_4 < var_2_5 and var_2_5 <= var_2_4 + 432000 then
			table.insert(var_2_1, iter_2_1)

			if var_2_3 ~= "" then
				var_2_3 = var_2_3 .. "\n\n"
			end

			var_2_3 = var_2_3 .. iter_2_1.name .. ":\n" .. string.todivide(iter_2_1.description, 10)
		end
	end

	arg_2_1.panel1.activeEvent:destroyChildren()

	for iter_2_2, iter_2_3 in pairs(var_2_0) do
		local var_2_9 = g_ui.createWidget("EventsScheduleLabel", arg_2_1.panel1.activeEvent)

		var_2_9:setText(iter_2_3.name)
		var_2_9:setBackgroundColor(iter_2_3.colorlight)
		var_2_9:setTooltip(var_2_2)

		var_2_9.onClick = modules.game_schedule.toggle
	end

	arg_2_1.panel2.upcomingEvent:destroyChildren()

	for iter_2_4, iter_2_5 in pairs(var_2_1) do
		local var_2_10 = g_ui.createWidget("EventsScheduleLabel", arg_2_1.panel2.upcomingEvent)

		var_2_10:setText(iter_2_5.name)
		var_2_10:setBackgroundColor(iter_2_5.colordark)
		var_2_10:setTooltip(var_2_3)

		var_2_10.onClick = modules.game_schedule.toggle
	end
end

function getEventByDay(arg_3_0)
	local var_3_0 = {}
	local var_3_1 = ""

	if not arg_3_0 then
		return var_3_0, var_3_1
	end

	if not EventSchedule.events or table.empty(EventSchedule.events) then
		return {}, ""
	end

	local var_3_2 = os.date("*t", arg_3_0)
	local var_3_3 = var_3_2.day
	local var_3_4 = var_3_2.wday - 1
	local var_3_5 = os.time({
		min = 0,
		hour = 0,
		sec = 0,
		year = var_3_2.year,
		month = var_3_2.month,
		day = var_3_2.day
	})
	local var_3_6 = os.time({
		min = 59,
		hour = 23,
		sec = 59,
		year = var_3_2.year,
		month = var_3_2.month,
		day = var_3_2.day
	})

	for iter_3_0, iter_3_1 in ipairs(EventSchedule.events) do
		local var_3_7 = var_0_0(iter_3_1.startdate.date) or 0
		local var_3_8 = var_0_0(iter_3_1.enddate.date) or 0
		local var_3_9 = var_3_7 <= var_3_6 and var_3_5 <= var_3_8

		if iter_3_1.recurring then
			local var_3_10 = os.date("*t", var_3_7).day

			if #iter_3_1.recurringweekdays > 0 then
				var_3_9 = var_3_9 and table.find(iter_3_1.recurringweekdays, var_3_4) ~= nil
			elseif #iter_3_1.recurringmonthdays > 0 then
				var_3_9 = var_3_9 and table.find(iter_3_1.recurringmonthdays, var_3_3) ~= nil
			else
				var_3_9 = var_3_9 and var_3_3 == var_3_10
			end
		end

		if var_3_9 then
			local var_3_11 = os.date("*t", arg_3_0)
			local var_3_12 = os.date("*t", var_3_7)
			local var_3_13 = os.date("*t", var_3_8)
			local var_3_14 = var_3_11.year == var_3_12.year and var_3_11.yday == var_3_12.yday
			local var_3_15 = var_3_11.year == var_3_13.year and var_3_11.yday == var_3_13.yday
			local var_3_16 = {
				name = iter_3_1.name,
				colorlight = iter_3_1.colorlight,
				colordark = iter_3_1.colordark,
				description = iter_3_1.description,
				isStartDay = var_3_14,
				isEndDay = var_3_15
			}

			table.insert(var_3_0, var_3_16)

			if var_3_1 ~= "" then
				var_3_1 = var_3_1 .. "\n\n"
			end

			local var_3_17 = ""

			if var_3_14 or var_3_15 then
				var_3_17 = "*"
			end

			var_3_1 = var_3_1 .. var_3_17 .. iter_3_1.name .. ":\n" .. string.todivide(iter_3_1.description, 10)
		end
	end

	return var_3_0, var_3_1
end
