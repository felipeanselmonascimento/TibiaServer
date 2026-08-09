Test = {
	activeTest = 0,
	screenShot = 1,
	tests = {}
}

function Test.Test(arg_1_0, arg_1_1)
	local var_1_0 = #Test.tests + 1

	Test.tests[var_1_0] = {
		start = 0,
		delay = 0,
		name = arg_1_0,
		actions = {}
	}

	local function var_1_1(arg_2_0)
		table.insert(Test.tests[var_1_0].actions, {
			type = "test",
			value = arg_2_0
		})
	end

	local function var_1_2(arg_3_0)
		Test.tests[var_1_0].delay = Test.tests[var_1_0].delay + arg_3_0

		table.insert(Test.tests[var_1_0].actions, {
			type = "wait",
			value = Test.tests[var_1_0].delay
		})
	end

	local function var_1_3()
		table.insert(Test.tests[var_1_0].actions, {
			type = "screenshot"
		})
	end

	local function var_1_4(arg_5_0)
		g_logger.fatal("Test " .. arg_1_0 .. " failed: " .. arg_5_0)
	end

	arg_1_1(var_1_1, var_1_2, var_1_3, var_1_4)
end

function Test.run()
	if Test.activeTest > #Test.tests then
		g_logger.info("[TEST] Finished tests. Exiting...")

		return g_app.exit()
	end

	local var_6_0 = Test.tests[Test.activeTest]

	if not var_6_0 or #var_6_0.actions == 0 then
		Test.activeTest = Test.activeTest + 1

		local var_6_1 = Test.tests[Test.activeTest]

		if var_6_1 then
			var_6_1.start = g_clock.millis()

			g_logger.info("[TEST] Starting test: " .. var_6_1.name)
		end

		return scheduleEvent(Test.run, 500)
	end

	local var_6_2 = var_6_0.actions[1]

	if var_6_2.type == "test" then
		table.remove(var_6_0.actions, 1)
		var_6_2.value()
	elseif var_6_2.type == "screenshot" then
		table.remove(var_6_0.actions, 1)
		g_app.doScreenshot(Test.screenShot .. ".png")

		Test.screenShot = Test.screenShot + 1
	elseif var_6_2.type == "wait" and var_6_2.value + var_6_0.start < g_clock.millis() then
		table.remove(var_6_0.actions, 1)
	end

	scheduleEvent(Test.run, 100)
end
