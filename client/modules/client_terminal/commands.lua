function pcolored(arg_1_0, arg_1_1)
	arg_1_1 = arg_1_1 or "white"

	modules.client_terminal.addLine(tostring(arg_1_0), arg_1_1)
end

function draw_debug_boxes()
	g_ui.setDebugBoxesDrawing(not g_ui.isDrawingDebugBoxes())
end

function hide_map()
	m_interface.getMapPanel():hide()
end

function show_map()
	m_interface.getMapPanel():show()
end

local var_0_0 = false

local function var_0_1(arg_5_0)
	if arg_5_0 < 300 then
		color = "green"
	elseif arg_5_0 < 600 then
		color = "yellow"
	else
		color = "red"
	end

	pcolored(g_game.getWorldName() .. " => " .. arg_5_0 .. " ms", color)
end

function ping()
	if var_0_0 then
		pcolored("Ping stopped.")
		g_game.setPingDelay(1000)
		disconnect(g_game, "onPingBack", var_0_1)
	else
		if not g_game.getFeature(GameClientPing) and not g_game.getFeature(GameExtendedClientPing) then
			pcolored("this server does not support ping", "red")

			return
		elseif not g_game.isOnline() then
			pcolored("ping command is only allowed when online", "red")

			return
		end

		pcolored("Starting ping...")
		g_game.setPingDelay(0)
		connect(g_game, "onPingBack", var_0_1)
	end

	var_0_0 = not var_0_0
end

function clear()
	modules.client_terminal.clear()
end

function ls(arg_8_0)
	arg_8_0 = arg_8_0 or "/"

	local var_8_0 = g_resources.listDirectoryFiles(arg_8_0)

	for iter_8_0, iter_8_1 in pairs(var_8_0) do
		if g_resources.directoryExists(arg_8_0 .. iter_8_1) then
			pcolored(arg_8_0 .. iter_8_1, "blue")
		else
			pcolored(arg_8_0 .. iter_8_1)
		end
	end
end

function about_version()
	pcolored(g_app.getName() .. " " .. g_app.getVersion() .. "\n" .. g_app.getAuthor())
end

function about_graphics()
	pcolored("Vendor " .. g_graphics.getVendor())
	pcolored("Renderer" .. g_graphics.getRenderer())
	pcolored("Version" .. g_graphics.getVersion())
end

function about_modules()
	for iter_11_0, iter_11_1 in pairs(g_modules.getModules()) do
		local var_11_0

		if iter_11_1:isLoaded() then
			pcolored(iter_11_1:getName() .. " => loaded", "green")
		else
			pcolored(iter_11_1:getName() .. " => not loaded", "red")
		end
	end
end
