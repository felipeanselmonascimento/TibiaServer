local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4 = 0
local var_0_5 = 0
local var_0_6

function init()
	var_0_0 = g_ui.displayUI("feedback")

	var_0_0:hide()

	var_0_1 = var_0_0:getChildById("text")
	var_0_2 = var_0_0:getChildById("okButton")
	var_0_3 = var_0_0:getChildById("cancelButton")
	var_0_2.onClick = send
	var_0_3.onClick = hide
	var_0_0.onEscape = hide
end

function terminate()
	var_0_0:destroy()
	removeEvent(var_0_6)
end

function show()
	if not Services or not Services.feedback or Services.feedback:len() < 4 then
		return
	end

	var_0_0:show()
	var_0_0:raise()
	var_0_0:focus()
	var_0_1:setMaxLength(8192)
	var_0_1:setText("")
	var_0_1:setEditable(true)
	var_0_1:setCursorVisible(true)
	var_0_0:focusChild(var_0_1, KeyboardFocusReason)

	var_0_5 = 0
end

function hide()
	var_0_0:hide()
	var_0_1:setEditable(false)
	var_0_1:setCursorVisible(false)
end

function send()
	local var_5_0 = var_0_1:getText()

	if var_5_0:len() > 1 then
		local var_5_1 = g_game.getLocalPlayer()
		local var_5_2

		if var_5_1 ~= nil then
			var_5_2 = {
				name = var_5_1:getName(),
				position = var_5_1:getPosition()
			}
		end

		local var_5_3 = {
			report_delay = sendInterval,
			os = g_app.getOs(),
			graphics_vendor = g_graphics.getVendor(),
			graphics_renderer = g_graphics.getRenderer(),
			graphics_version = g_graphics.getVersion(),
			fps = g_app.getFps(),
			maxFps = g_app.getMaxFps(),
			atlas = g_atlas.getStats(),
			classic = tostring(g_settings.getBoolean("classicView")),
			fullscreen = tostring(g_window.isFullscreen()),
			vsync = tostring(g_settings.getBoolean("vsync")),
			window_width = g_window.getWidth(),
			window_height = g_window.getHeight(),
			player_name = g_game.getCharacterName(),
			world_name = g_game.getWorldName(),
			otserv_host = G.host,
			otserv_protocol = g_game.getProtocolVersion(),
			otserv_client = g_game.getClientVersion(),
			build_version = g_app.getVersion(),
			build_revision = g_app.getBuildRevision(),
			build_commit = g_app.getBuildCommit(),
			build_date = g_app.getBuildDate(),
			display_width = g_window.getDisplayWidth(),
			display_height = g_window.getDisplayHeight(),
			cpu = g_platform.getCPUName(),
			mem = g_platform.getTotalSystemMemory(),
			os_name = g_platform.getOSName()
		}
		local var_5_4 = json.encode({
			text = var_5_0,
			version = g_app.getVersion(),
			host = g_settings.get("host"),
			player = var_5_2,
			details = var_5_3
		})

		var_0_4 = HTTP.post(Services.feedback, var_5_4, function(arg_6_0, arg_6_1)
			if arg_6_1 then
				var_0_5 = var_0_5 + 1

				if var_0_5 < 3 then
					var_0_6 = scheduleEvent(send, 1000)
				end
			end
		end)
	end

	hide()
end
