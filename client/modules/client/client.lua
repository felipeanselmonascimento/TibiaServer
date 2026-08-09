local var_0_0 = "/data/sounds/login_screen"
local var_0_1

function setMusic(arg_1_0)
	var_0_0 = arg_1_0

	if not g_game.isOnline() and var_0_1 ~= nil and g_settings.getBoolean("loginScreenMusic", true) then
		var_0_1:stop()
		var_0_1:enqueue(var_0_0, 3)
	end
end

function reloadScripts()
	if g_game.getFeature(GameNoDebug) then
		return
	end

	if not DEVELOPERMODE then
		return
	end

	if not g_app.isDevMode() then
		return
	end

	g_textures.clearCache()
	g_modules.reloadModules()

	local var_2_0 = "/" .. g_app.getCompactName() .. "rc.lua"

	if g_resources.fileExists(var_2_0) then
		dofile(var_2_0)
	end

	local var_2_1 = tr("All modules and scripts were reloaded.")

	modules.game_textmessage.displayGameMessage(var_2_1)
	print(var_2_1)
end

function startup()
	if g_sounds ~= nil then
		var_0_1 = g_sounds.getChannel(SoundChannels.Music)

		local var_3_0 = tonumber(g_settings.get("musicVolumeScrollBar")) or 10

		var_0_1:setGain(var_3_0 / 100)
	end

	G.UUID = g_settings.getString("report-uuid")

	if not G.UUID or #G.UUID ~= 36 then
		G.UUID = g_crypt.genUUID()

		g_settings.set("report-uuid", G.UUID)
	end

	var_0_1:setEnabled(true)

	if g_settings.getBoolean("loginScreenMusic", true) then
		var_0_1:enqueue(var_0_0, 3)
	end

	connect(g_game, {
		onGameStart = function()
			if var_0_1 ~= nil then
				var_0_1:stop(1)
			end
		end
	})
	connect(g_game, {
		onGameEnd = function()
			if g_sounds ~= nil then
				g_sounds.stopAll()

				if g_settings.getBoolean("loginScreenMusic", true) then
					var_0_1:enqueue(var_0_0, 3)
				end
			end
		end
	})
end

function init()
	connect(g_app, {
		onRun = startup,
		onExit = exit,
		onFileDrop = onFileDrop
	})
	connect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = onGameEnd
	})

	if g_sounds ~= nil then
		-- block empty
	end

	if g_app.isMobile() then
		g_window.setMinimumSize({
			height = 360,
			width = 640
		})
	else
		g_window.setMinimumSize({
			height = 768,
			width = 1360
		})
	end

	if not Updater then
		local var_6_0

		if g_app.isMobile() then
			var_6_0 = {
				height = 440,
				width = 956
			}

			if g_window.setFullscreen then
				g_window.setFullscreen(false)
			end

			if g_window.setBorderless then
				g_window.setBorderless(false)
			end

			if g_window.isMaximized() then
				g_window.restore()
			end
		else
			var_6_0 = g_settings.getSize("window-size", {
				height = 600,
				width = 1024
			})
		end

		g_window.resize(var_6_0)

		local var_6_1 = g_window.getDisplaySize()
		local var_6_2 = {
			x = (var_6_1.width - var_6_0.width) / 2,
			y = (var_6_1.height - var_6_0.height) / 2
		}
		local var_6_3 = g_app.isMobile() and var_6_2 or g_settings.getPoint("window-pos", var_6_2)

		var_6_3.x = math.max(var_6_3.x, 0)
		var_6_3.y = math.max(var_6_3.y, 0)

		g_window.move(var_6_3)

		if not g_app.isMobile() and g_settings.getBoolean("window-maximized", false) then
			g_window.maximize()
		end
	end

	g_window.setTitle(g_app.getName())
	g_window.setIcon("/images/clienticon")

	if not g_crypt.setMachineUUID(g_settings.get("uuid")) then
		g_settings.set("uuid", g_crypt.getMachineUUID())
		g_settings.save()
	end
end

function terminate()
	disconnect(g_app, {
		onRun = startup,
		onExit = exit,
		onFileDrop = onFileDrop
	})
	disconnect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = onGameEnd
	})
	g_settings.set("window-size", g_window.getUnmaximizedSize())
	g_settings.set("window-pos", g_window.getUnmaximizedPos())
	g_settings.set("window-maximized", g_window.isMaximized())
end

function onFileDrop(arg_8_0)
	return
end

function exit()
	KeyBinds:offline()
	g_logger.info("Exiting application..")
end

function onGameStart()
	if LoadedPlayer:isLoaded() then
		local var_10_0 = (function(arg_11_0)
			return arg_11_0:match("%d+") or false
		end)(LoadedPlayer:getName())

		if var_10_0 then
			g_window.setTitle(g_app.getName() .. " - CAM" .. var_10_0)
		else
			g_window.setTitle(g_app.getName() .. " - " .. LoadedPlayer:getName())
		end
	end
end

function onGameEnd()
	g_window.setTitle(g_app.getName())
end
