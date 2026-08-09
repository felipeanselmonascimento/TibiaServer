function init()
	if not AUTO_RELOAD_MODULE then
		return
	end

	for iter_1_0, iter_1_1 in ipairs(g_modules.getModules()) do
		local var_1_0 = live_module_reload(iter_1_1)
	end

	local var_1_1 = "/data/game.otml"
	local var_1_2 = g_resources.getFileTime(var_1_1)

	cycleEvent(function()
		local var_2_0 = g_resources.getFileTime(var_1_1)

		if var_2_0 > var_1_2 then
			pcolored("Reloading Game OTML")
			g_things.loadOtml(var_1_1)

			var_1_2 = var_2_0
		end
	end, 1000)
end

function live_module_reload(arg_3_0)
	if not arg_3_0:isReloadble() or not arg_3_0:canReload() then
		return
	end

	local var_3_0 = arg_3_0:getName()
	local var_3_1 = {}
	local var_3_2 = false

	for iter_3_0, iter_3_1 in pairs(g_resources.listDirectoryFiles("/" .. var_3_0, true, false, true)) do
		local var_3_3 = g_resources.getFileTime(iter_3_1)

		if var_3_3 > 0 then
			var_3_1[iter_3_1] = var_3_3
			var_3_2 = true
		end
	end

	if not var_3_2 then
		pcolored("ERROR: unable to find any file for module(" .. var_3_0 .. ")", "red")

		return
	end

	return cycleEvent(function()
		for iter_4_0, iter_4_1 in pairs(var_3_1) do
			local var_4_0 = g_resources.getFileTime(iter_4_0)

			if iter_4_1 < var_4_0 then
				pcolored("Reloading " .. var_3_0, "green")
				modules.client_terminal.flushLines()
				arg_3_0:reload()

				var_3_1[iter_4_0] = var_4_0

				if var_3_0 == "client_terminal" then
					modules.client_terminal.show()
				end

				break
			end
		end
	end, 1000)
end
