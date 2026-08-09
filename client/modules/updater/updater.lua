Updater = {}
Updater.maxRetries = 5

local var_0_0
local var_0_1
local var_0_2
local var_0_3 = 0
local var_0_4 = 0

local function var_0_5(arg_1_0, arg_1_1, arg_1_2)
	if arg_1_0 == LogError then
		Updater.error(arg_1_1)
		g_logger.setOnLog(nil)
	end
end

local function var_0_6()
	g_window.setMinimumSize({
		width = 1360,
		height = 768
	})

	local var_2_0 = {
		width = 1024,
		height = 600
	}
	local var_2_1 = g_settings.getSize("window-size", var_2_0)

	g_window.resize(var_2_1)

	local var_2_2 = g_window.getDisplaySize()
	local var_2_3 = {
		x = (var_2_2.width - var_2_1.width) / 2,
		y = (var_2_2.height - var_2_1.height) / 2
	}
	local var_2_4 = g_settings.getPoint("window-pos", var_2_3)

	var_2_4.x = math.max(var_2_4.x, 0)
	var_2_4.y = math.max(var_2_4.y, 0)

	g_window.move(var_2_4)

	if g_settings.getBoolean("window-maximized", false) then
		g_window.maximize()
	end

	g_window.setTitle(g_app.getName())
	g_window.setIcon("/images/clienticon")

	if g_app.isMobile() then
		scheduleEvent(function()
			g_app.scale(5)
		end, 10)
	end
end

local function var_0_7()
	if var_0_1 then
		local var_4_0 = var_0_1

		var_0_1 = nil

		var_4_0()
	end
end

local function var_0_8(arg_5_0, arg_5_1, arg_5_2, arg_5_3, arg_5_4)
	if not var_0_0 then
		return
	end

	local var_5_0 = arg_5_1[arg_5_2]

	if not var_5_0 then
		return arg_5_4()
	end

	local var_5_1 = var_5_0[1]
	local var_5_2 = var_5_0[2]

	var_0_0.progressBg.mainProgress:setPercent(0)

	local var_5_3 = 0
	local var_5_4 = g_clock.millis()

	var_0_3 = HTTP.download(arg_5_0 .. var_5_1, var_5_1, function(arg_6_0, arg_6_1, arg_6_2)
		if not arg_6_2 and arg_6_1 ~= var_5_2 then
			arg_6_2 = "Invalid checksum of: " .. arg_6_0 .. ".\nShould be " .. var_5_2 .. ", is: " .. arg_6_1
		end

		if arg_6_2 then
			if arg_5_3 >= Updater.maxRetries then
				Updater.error("Can't download file: " .. arg_6_0 .. ".\nError: " .. arg_6_2)
			else
				var_0_2 = scheduleEvent(function()
					var_0_8(arg_5_0, arg_5_1, arg_5_2, arg_5_3 + 1, arg_5_4)
				end, 250)
			end

			return
		end

		var_0_8(arg_5_0, arg_5_1, arg_5_2 + 1, 0, arg_5_4)
	end, function(arg_8_0, arg_8_1)
		local var_8_0 = g_clock.millis()
		local var_8_1 = (var_8_0 - var_5_4) / 1000

		if var_8_1 < 1 then
			var_0_0.progressBg.mainProgress:setPercent(arg_8_0)

			return
		end

		local var_8_2 = arg_8_1 / var_8_1

		var_5_4 = var_8_0

		var_0_0.progressBg.mainProgress:setPercent(arg_8_0)
		var_0_0.progressBg.downloadStatus:setText(string.format("%.2fMBs", var_8_2 / 1024))
	end)
end

local function var_0_9(arg_9_0, arg_9_1)
	if not var_0_0 then
		return
	end

	if type(arg_9_0) ~= "table" then
		return Updater.error("Invalid data from updater api (not table)")
	end

	if type(arg_9_0.error) == "string" and arg_9_0.error:len() > 0 then
		return Updater.error(arg_9_0.error)
	end

	if not arg_9_0.files or type(arg_9_0.url) ~= "string" or arg_9_0.url:len() < 4 then
		return Updater.error("Invalid data from updater api: " .. json.encode(arg_9_0, 2))
	end

	if arg_9_0.keepFiles then
		arg_9_1 = true
	end

	local var_9_0 = {}
	local var_9_1 = g_resources.filesChecksums()

	for iter_9_0, iter_9_1 in pairs(var_9_1) do
		if arg_9_1 then
			table.insert(var_9_0, iter_9_0)
		elseif not g_resources.isEncrypted() and string.find(iter_9_0, "data/things") then
			table.insert(var_9_0, iter_9_0)
		elseif g_resources.isEncrypted() and g_resources.isLoadedFromArchive() and string.find(iter_9_0, "data/things") then
			table.insert(var_9_0, iter_9_0)
		end
	end

	local var_9_2 = false
	local var_9_3 = {}
	local var_9_4

	if g_resources.isEncrypted() and not g_resources.isLoadedFromArchive() then
		for iter_9_2, iter_9_3 in pairs(arg_9_0.files) do
			if not var_9_1[iter_9_2] or var_9_1[iter_9_2] ~= iter_9_3 then
				table.insert(var_9_3, {
					iter_9_2,
					iter_9_3
				})
				table.insert(var_9_0, iter_9_2)

				var_9_2 = true
			end
		end

		if type(arg_9_0.binary) == "table" and arg_9_0.binary.file:len() > 1 then
			local var_9_5 = g_resources.selfChecksum()

			if var_9_5:len() > 0 and var_9_5 ~= arg_9_0.binary.checksum then
				var_9_4 = arg_9_0.binary.file

				table.insert(var_9_3, {
					var_9_4,
					arg_9_0.binary.checksum
				})
			end
		end
	else
		for iter_9_4, iter_9_5 in pairs(arg_9_0.files) do
			table.insert(var_9_0, iter_9_4)

			if not var_9_1[iter_9_4] or var_9_1[iter_9_4] ~= iter_9_5 then
				table.insert(var_9_3, {
					iter_9_4,
					iter_9_5
				})

				var_9_2 = true
			end
		end

		if type(arg_9_0.binary) == "table" and arg_9_0.binary.file:len() > 1 then
			local var_9_6 = g_resources.selfChecksum()

			if var_9_6:len() > 0 and var_9_6 ~= arg_9_0.binary.checksum then
				var_9_4 = arg_9_0.binary.file

				table.insert(var_9_3, {
					var_9_4,
					arg_9_0.binary.checksum
				})
			end
		end
	end

	if #var_9_3 == 0 then
		var_0_0.progressBg.mainProgress:setPercent(100)

		var_0_2 = scheduleEvent(Updater.abort, 20)

		return
	end

	local var_9_7 = g_resources.isEncrypted() and not g_resources.isLoadedFromArchive()
	local var_9_8 = false

	if not var_9_7 then
		local var_9_9 = {
			"corelib",
			"updater",
			"otmod"
		}

		for iter_9_6, iter_9_7 in ipairs(var_9_3) do
			for iter_9_8, iter_9_9 in ipairs(var_9_9) do
				if string.find(iter_9_7[1], iter_9_9) then
					var_9_7 = true
				end

				if not string.find(iter_9_7[1], "data/things") then
					var_9_8 = true
				end
			end
		end
	end

	var_0_0.version:setText(tr("Updating %i files", #var_9_3))
	var_0_0.progressBg.mainProgress:setPercent(0)
	var_0_8(arg_9_0.url, var_9_3, 1, 0, function()
		var_0_2 = scheduleEvent(function()
			local var_11_0 = var_9_4 or not var_0_1 and var_9_8 or var_9_7

			if var_9_2 then
				g_resources.updateData(var_9_0, not var_11_0)
			end

			if var_9_4 then
				g_resources.updateExecutable(var_9_4)
			end

			if var_11_0 then
				g_app.restart()
			else
				if var_9_8 then
					g_modules.reloadModules()
				end

				Updater.abort()
			end
		end, 100)
	end)
end

function Updater.init(arg_12_0)
	g_logger.setOnLog(var_0_5)

	var_0_1 = arg_12_0

	var_0_6()
	Updater.check()
end

function Updater.terminate()
	var_0_1 = nil

	Updater.abort()
end

function Updater.abort()
	HTTP.cancel(var_0_3)
	removeEvent(var_0_2)

	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end

	var_0_7()
end

function Updater.check(arg_15_0)
	if var_0_0 then
		return
	end

	var_0_0 = g_ui.displayUI("updater")

	var_0_0:show()
	var_0_0:focus()
	var_0_0:raise()

	local var_15_0

	local function var_15_1(arg_16_0)
		removeEvent(var_0_2)

		if arg_16_0 == 100 then
			return Updater.error(tr("Timeout"))
		end

		if var_15_0 and (arg_16_0 > 60 or not g_app.isMobile() or not ALLOW_CUSTOM_SERVERS or not loadModulesFunc) then
			return var_0_9(var_15_0)
		end

		var_0_2 = scheduleEvent(function()
			var_15_1(arg_16_0 + 1)
		end, 50)
	end

	var_15_1(0)

	var_0_3 = HTTP.postJSON(Services.updater, {
		version = APP_VERSION,
		build = g_app.getVersion(),
		os = g_app.getOs(),
		platform = g_window.getPlatformType(),
		args = arg_15_0 or {}
	}, function(arg_18_0, arg_18_1)
		if arg_18_1 then
			return Updater.error(arg_18_1)
		end

		var_15_0 = arg_18_0
	end)
end

function Updater.error(arg_19_0)
	removeEvent(var_0_2)

	if not var_0_0 then
		return
	end

	displayErrorBox(tr("Updater Error"), arg_19_0).onOk = function()
		Updater.abort()
	end
end

function Updater.changeUrl()
	removeEvent(var_0_2)
	modules.client_textedit.edit(Services.updater, {
		title = "Enter updater url",
		width = 300
	}, function(arg_22_0)
		if var_0_0 and arg_22_0:len() > 4 then
			Services.updater = arg_22_0
		end

		if var_0_0 then
			var_0_0:destroy()

			var_0_0 = nil
		end

		Updater.check()
	end)
end
