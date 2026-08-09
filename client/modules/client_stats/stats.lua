local var_0_0
local var_0_1
local var_0_2 = {}
local var_0_3 = {}
local var_0_4 = {}
local var_0_5 = "overview"
local var_0_6 = {}
local var_0_7 = {}
local var_0_8
local var_0_9
local var_0_10 = 0
local var_0_11 = 0
local var_0_12 = 60
local var_0_13 = {}
local var_0_14 = {}
local var_0_15 = 0
local var_0_16 = {}

local function var_0_17(arg_1_0)
	if arg_1_0 >= 1000000 then
		return string.format("%.1fM", arg_1_0 / 1000000)
	end

	if arg_1_0 >= 1000 then
		return string.format("%.1fK", arg_1_0 / 1000)
	end

	return tostring(math.floor(arg_1_0))
end

local function var_0_18(arg_2_0)
	if arg_2_0 >= 1048576 then
		return string.format("%.1f MB", arg_2_0 / 1048576)
	end

	if arg_2_0 >= 1024 then
		return string.format("%.1f KB", arg_2_0 / 1024)
	end

	return tostring(arg_2_0) .. " B"
end

local function var_0_19(arg_3_0)
	if arg_3_0 >= 55 then
		return "#44ad25"
	end

	if arg_3_0 >= 30 then
		return "#ffda34"
	end

	if arg_3_0 >= 15 then
		return "#ff9854"
	end

	return "#f75f5f"
end

local function var_0_20(arg_4_0)
	if arg_4_0 < 80 then
		return "#44ad25"
	end

	if arg_4_0 < 150 then
		return "#ffda34"
	end

	return "#f75f5f"
end

local function var_0_21(arg_5_0, arg_5_1, arg_5_2, arg_5_3, arg_5_4, arg_5_5)
	local var_5_0 = var_0_7[arg_5_0]

	if not var_5_0 then
		return
	end

	if var_5_0.title and arg_5_1 then
		var_5_0.title:setText(arg_5_1)
	end

	if var_5_0.value then
		if arg_5_2 then
			var_5_0.value:setText(tostring(arg_5_2))
		end

		if arg_5_4 then
			var_5_0.value:setColor(arg_5_4)
		end
	end

	if var_5_0.unit and arg_5_3 then
		var_5_0.unit:setText(arg_5_3)
	end

	if var_5_0.graph and arg_5_5 then
		var_5_0.graph:addValue(arg_5_5, true)
	end
end

local function var_0_22(arg_6_0)
	local var_6_0 = {}
	local var_6_1 = 0
	local var_6_2 = 0
	local var_6_3 = true

	for iter_6_0 in arg_6_0:gmatch("[^\n]+") do
		if var_6_3 then
			local var_6_4 = {}

			for iter_6_1 in iter_6_0:gmatch("[^|]+") do
				var_6_4[#var_6_4 + 1] = iter_6_1
			end

			var_6_1 = tonumber(var_6_4[5]) or 1
			var_6_2 = tonumber(var_6_4[6]) or 1
			var_6_3 = false
		else
			local var_6_5 = {}

			for iter_6_2 in iter_6_0:gmatch("[^|]+") do
				var_6_5[#var_6_5 + 1] = iter_6_2
			end

			if #var_6_5 >= 3 then
				local var_6_6 = var_6_5[1] or ""
				local var_6_7 = tonumber(var_6_5[2]) or 0
				local var_6_8 = tonumber(var_6_5[3]) or 0
				local var_6_9 = var_6_8 / 1000
				local var_6_10 = var_6_1 > 0 and var_6_8 / var_6_1 * 100 or 0
				local var_6_11 = var_6_2 > 0 and var_6_8 / var_6_2 * 100 or 0

				table.insert(var_6_0, {
					name = var_6_6,
					calls = var_6_7,
					timeMs = var_6_9,
					timePct = var_6_10,
					cpuPct = var_6_11
				})
			end
		end
	end

	return var_6_0
end

local function var_0_23(arg_7_0)
	local var_7_0 = {}
	local var_7_1 = true

	for iter_7_0 in arg_7_0:gmatch("[^\n]+") do
		if var_7_1 then
			var_7_1 = false
		else
			local var_7_2 = {}

			for iter_7_1 in iter_7_0:gmatch("[^|]+") do
				var_7_2[#var_7_2 + 1] = iter_7_1
			end

			if #var_7_2 >= 2 then
				local var_7_3 = var_7_2[1] or ""
				local var_7_4 = tonumber(var_7_2[2]) or 0
				local var_7_5 = var_7_2[3] or ""

				table.insert(var_7_0, {
					name = var_7_3,
					timeMs = var_7_4 / 1000,
					extra = var_7_5
				})
			end
		end
	end

	return var_7_0
end

local function var_0_24(arg_8_0)
	if not var_0_16[arg_8_0] then
		var_0_16[arg_8_0] = {}
	end
end

local function var_0_25(arg_9_0, arg_9_1, arg_9_2)
	if not arg_9_0 then
		return
	end

	var_0_24(arg_9_1)

	local var_9_0 = var_0_16[arg_9_1]

	for iter_9_0, iter_9_1 in ipairs(arg_9_2) do
		local var_9_1 = var_9_0[iter_9_0]

		if not var_9_1 then
			var_9_1 = g_ui.createWidget("StatsRow", arg_9_0)
			var_9_0[iter_9_0] = var_9_1
		end

		var_9_1:setVisible(true)

		local var_9_2 = var_9_1:getChildById("c1")
		local var_9_3 = var_9_1:getChildById("c2")
		local var_9_4 = var_9_1:getChildById("c3")
		local var_9_5 = var_9_1:getChildById("c4")
		local var_9_6 = var_9_1:getChildById("c5")

		if var_9_2 then
			var_9_2:setText(iter_9_1.name)
		end

		if var_9_3 then
			var_9_3:setText(tostring(iter_9_1.calls))
		end

		if var_9_4 then
			var_9_4:setText(string.format("%.1f", iter_9_1.timeMs))
		end

		if var_9_5 then
			var_9_5:setText(string.format("%.1f", iter_9_1.timePct))
		end

		if var_9_6 then
			var_9_6:setText(string.format("%.1f", iter_9_1.cpuPct))
		end

		if var_9_4 then
			if iter_9_1.timeMs > 100 then
				var_9_4:setColor("#f75f5f")
			elseif iter_9_1.timeMs > 30 then
				var_9_4:setColor("#ff9854")
			elseif iter_9_1.timeMs > 10 then
				var_9_4:setColor("#ffda34")
			else
				var_9_4:setColor("#e0e0e0")
			end
		end

		if var_9_6 then
			if iter_9_1.cpuPct > 5 then
				var_9_6:setColor("#f75f5f")
			elseif iter_9_1.cpuPct > 2 then
				var_9_6:setColor("#ff9854")
			elseif iter_9_1.cpuPct > 0.5 then
				var_9_6:setColor("#ffda34")
			else
				var_9_6:setColor("#585858")
			end
		end

		if iter_9_0 % 2 == 0 then
			var_9_1:setBackgroundColor("#ffffff05")
		else
			var_9_1:setBackgroundColor("#00000000")
		end
	end

	for iter_9_2 = #arg_9_2 + 1, #var_9_0 do
		if var_9_0[iter_9_2] then
			var_9_0[iter_9_2]:setVisible(false)
		end
	end

	arg_9_0:setHeight(math.max(10, #arg_9_2 * 15))
end

local function var_0_26(arg_10_0, arg_10_1, arg_10_2)
	if not arg_10_0 then
		return
	end

	var_0_24(arg_10_1)

	local var_10_0 = var_0_16[arg_10_1]

	for iter_10_0, iter_10_1 in ipairs(arg_10_2) do
		local var_10_1 = var_10_0[iter_10_0]

		if not var_10_1 then
			var_10_1 = g_ui.createWidget("SlowRow", arg_10_0)
			var_10_0[iter_10_0] = var_10_1
		end

		var_10_1:setVisible(true)

		local var_10_2 = var_10_1:getChildById("c1")
		local var_10_3 = var_10_1:getChildById("c2")
		local var_10_4 = var_10_1:getChildById("c3")

		if var_10_2 then
			var_10_2:setText(iter_10_1.name)
		end

		if var_10_3 then
			var_10_3:setText(string.format("%.1f", iter_10_1.timeMs))

			if iter_10_1.timeMs > 50 then
				var_10_3:setColor("#f75f5f")
			elseif iter_10_1.timeMs > 20 then
				var_10_3:setColor("#ff9854")
			else
				var_10_3:setColor("#ffda34")
			end
		end

		if var_10_4 then
			var_10_4:setText(iter_10_1.extra)
		end

		if iter_10_0 % 2 == 0 then
			var_10_1:setBackgroundColor("#ffffff06")
		else
			var_10_1:setBackgroundColor("#00000000")
		end
	end

	for iter_10_2 = #arg_10_2 + 1, #var_10_0 do
		if var_10_0[iter_10_2] then
			var_10_0[iter_10_2]:setVisible(false)
		end
	end

	arg_10_0:setHeight(math.max(10, #arg_10_2 * 15))
end

function switchTab(arg_11_0)
	for iter_11_0, iter_11_1 in pairs(var_0_2) do
		local var_11_0 = iter_11_0 == arg_11_0

		iter_11_1:setVisible(var_11_0)

		if var_0_3[iter_11_0] then
			var_0_3[iter_11_0]:setVisible(var_11_0)
		end
	end

	for iter_11_2, iter_11_3 in pairs(var_0_4) do
		iter_11_3:setChecked(iter_11_2 == arg_11_0)
	end

	var_0_5 = arg_11_0
end

function init()
	if not DEVELOPERMODE then
		return
	end

	var_0_1 = modules.client_topmenu.addLeftButton("statsButton", "Performance Monitor", "/images/topbuttons/debug", toggle)

	var_0_1:setOn(false)

	var_0_0 = g_ui.displayUI("stats")

	var_0_0:hide()
	g_keyboard.bindKeyDown(g_keyboard.unreservedCombo("Ctrl+Alt+D"), toggle)

	local var_12_0 = var_0_0:recursiveGetChildById("contentArea")
	local var_12_1 = {
		{
			panel = "panelOverview",
			scroll = "scrollOverview",
			name = "overview",
			btn = "tabOverview"
		},
		{
			panel = "panelMain",
			scroll = "scrollMain",
			name = "main",
			btn = "tabMain"
		},
		{
			panel = "panelRender",
			scroll = "scrollRender",
			name = "render",
			btn = "tabRender"
		},
		{
			panel = "panelDispatcher",
			scroll = "scrollDispatcher",
			name = "dispatcher",
			btn = "tabDispatcher"
		},
		{
			panel = "panelLua",
			scroll = "scrollLua",
			name = "lua",
			btn = "tabLua"
		},
		{
			panel = "panelSlow",
			scroll = "scrollSlow",
			name = "slow",
			btn = "tabSlow"
		},
		{
			panel = "panelWidgets",
			scroll = "scrollWidgets",
			name = "widgets",
			btn = "tabWidgets"
		}
	}

	for iter_12_0, iter_12_1 in ipairs(var_12_1) do
		var_0_2[iter_12_1.name] = var_12_0:getChildById(iter_12_1.panel)
		var_0_3[iter_12_1.name] = var_12_0:getChildById(iter_12_1.scroll)
		var_0_4[iter_12_1.name] = var_0_0:recursiveGetChildById(iter_12_1.btn)
	end

	local var_12_2 = {
		"proxies",
		"widgetsInfo"
	}

	for iter_12_2, iter_12_3 in ipairs(var_12_2) do
		var_0_6[iter_12_3] = var_0_0:recursiveGetChildById(iter_12_3)
	end

	var_0_6.mainDataPanel = var_0_0:recursiveGetChildById("mainDataPanel")
	var_0_6.renderDataPanel = var_0_0:recursiveGetChildById("renderDataPanel")
	var_0_6.dispatcherDataPanel = var_0_0:recursiveGetChildById("dispatcherDataPanel")
	var_0_6.luaDataPanel = var_0_0:recursiveGetChildById("luaDataPanel")
	var_0_6.luaCbDataPanel = var_0_0:recursiveGetChildById("luaCbDataPanel")
	var_0_6.slowMainPanel = var_0_0:recursiveGetChildById("slowMainPanel")
	var_0_6.slowRenderPanel = var_0_0:recursiveGetChildById("slowRenderPanel")
	var_0_6.slowPacketsPanel = var_0_0:recursiveGetChildById("slowPacketsPanel")
	var_0_6.adaptiveInfo = var_0_0:recursiveGetChildById("adaptiveInfo")

	local var_12_3 = var_0_0:recursiveGetChildById("cardsArea")
	local var_12_4 = {
		"cardFps",
		"cardPing",
		"cardPackets",
		"cardLuaMem",
		"cardAdaptive",
		"cardAtlas"
	}

	for iter_12_4, iter_12_5 in ipairs(var_12_4) do
		local var_12_5 = var_12_3:getChildById(iter_12_5)

		if var_12_5 then
			var_0_7[iter_12_5] = {
				title = var_12_5:getChildById("cardTitle"),
				value = var_12_5:getChildById("cardValue"),
				unit = var_12_5:getChildById("cardUnit"),
				graph = var_12_5:getChildById("cardGraph")
			}

			local var_12_6 = {
				cardPackets = "#585858",
				cardPing = "#ffda34",
				cardFps = "#3fbbca",
				cardAtlas = "#585858",
				cardAdaptive = "#44ad25",
				cardLuaMem = "#ff9854"
			}

			if var_0_7[iter_12_5].graph then
				var_0_7[iter_12_5].graph:setColor(var_12_6[iter_12_5] or "#585858")
			end
		end
	end

	var_0_21("cardFps", "Frame Rate", "--", "FPS")
	var_0_21("cardPing", "Latency", "--", "ms")
	var_0_21("cardPackets", "Packets", "--", "")
	var_0_21("cardLuaMem", "Lua Memory", "--", "")
	var_0_21("cardAdaptive", "Adaptive", "--", "")
	var_0_21("cardAtlas", "Atlas", "--", "")

	var_0_11 = os.time()

	g_stats.resetSleepTime()

	var_0_15 = g_clock.micros()
	var_0_8 = scheduleEvent(update, 2000)
	var_0_9 = scheduleEvent(monitor, 1000)
end

function terminate()
	if not DEVELOPERMODE then
		return
	end

	var_0_0:destroy()
	var_0_1:destroy()
	g_keyboard.unbindKeyDown(g_keyboard.unreservedCombo("Ctrl+Alt+D"))
	removeEvent(var_0_8)
	removeEvent(var_0_9)
end

function onClose()
	var_0_1:setOn(false)
end

function toggle()
	if var_0_1:isOn() then
		var_0_0:hide()
		var_0_1:setOn(false)
	else
		var_0_0:show()
		var_0_0:raise()
		var_0_0:focus()
		var_0_1:setOn(true)
	end
end

function monitor()
	if #var_0_13 > 1000 then
		var_0_13 = {}
	end

	if #var_0_14 > 1000 then
		var_0_14 = {}
	end

	local var_16_0 = g_app.getFps()
	local var_16_1 = g_game.getPing()

	table.insert(var_0_13, var_16_0)
	table.insert(var_0_14, var_16_1)

	if var_0_0 and var_0_0:isVisible() then
		var_0_21("cardFps", nil, tostring(var_16_0), "FPS", var_0_19(var_16_0), var_16_0)
		var_0_21("cardPing", nil, tostring(var_16_1), "ms", var_0_20(var_16_1), var_16_1)

		local var_16_2 = gcinfo()
		local var_16_3 = var_16_2 > 60000 and "#f75f5f" or var_16_2 > 40000 and "#ffda34" or "#c0c0c0"

		var_0_21("cardLuaMem", nil, var_0_18(var_16_2 * 1024), "", var_16_3, math.floor(var_16_2 / 100))

		local var_16_4 = var_0_0:recursiveGetChildById("fpsLabel")

		if var_16_4 then
			var_16_4:setText(tostring(var_16_0) .. " FPS")
			var_16_4:setColor(var_0_19(var_16_0))
		end
	end

	var_0_9 = scheduleEvent(monitor, 1000)
end

function sendStats()
	var_0_11 = os.time()

	local var_17_0 = g_game.getLocalPlayer()
	local var_17_1 = var_17_0 and {
		name = var_17_0:getName(),
		position = var_17_0:getPosition()
	} or nil
	local var_17_2 = {
		uid = G.UUID,
		stats = {},
		slow = {},
		render = g_adaptiveRenderer.getDebugInfo(),
		player = var_17_1,
		fps = var_0_13,
		ping = var_0_14,
		sleepTime = math.round(g_stats.getSleepTime() / math.max(1, g_clock.micros() - var_0_15), 2),
		proxy = {},
		details = {
			report_delay = var_0_12,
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
			mem_usage = g_platform.getMemoryUsage(),
			lua_mem_usage = gcinfo(),
			os_name = g_platform.getOSName(),
			platform = g_window.getPlatformType(),
			uptime = g_clock.seconds(),
			layout = g_resources.getLayout(),
			packets = g_game.getRecivedPacketsCount(),
			packets_size = g_game.getRecivedPacketsSize()
		}
	}

	if g_proxy then
		var_17_2.proxy = g_proxy.getProxiesDebugInfo()
	end

	var_0_15 = g_clock.micros()

	g_stats.resetSleepTime()

	for iter_17_0 = 1, g_stats.types() do
		table.insert(var_17_2.stats, g_stats.get(iter_17_0 - 1, 10, false))
		table.insert(var_17_2.slow, g_stats.getSlow(iter_17_0 - 1, 50, 10, false))
		g_stats.clear(iter_17_0 - 1)
		g_stats.clearSlow(iter_17_0 - 1)
	end

	var_17_2.widgets = g_stats.getWidgetsInfo(10, false)
	var_0_13 = {}
	var_0_14 = {}

	scheduleEvent(function()
		local var_18_0 = json.encode(var_17_2, 1)

		if Services.stats ~= nil and Services.stats:len() > 3 then
			HTTP.post(Services.stats, var_18_0)
		end
	end, 1)
end

function update()
	if var_0_11 + var_0_12 < os.time() then
		sendStats()
	end

	if not var_0_0 or not var_0_0:isVisible() then
		var_0_8 = scheduleEvent(update, 2000)

		return
	end

	var_0_8 = scheduleEvent(update, 500)
	var_0_10 = (var_0_10 + 1) % 8

	if var_0_10 == 0 then
		local var_19_0 = g_game.getRecivedPacketsCount()
		local var_19_1 = g_game.getRecivedPacketsSize()

		var_0_21("cardPackets", nil, var_0_17(var_19_0) .. " / " .. var_0_18(var_19_1), "", nil, math.floor(var_19_0 / 100))
		var_0_21("cardAdaptive", nil, "Level " .. g_adaptiveRenderer.getLevel(), "")
		var_0_21("cardAtlas", nil, g_atlas.getStats(), "")
	elseif var_0_10 == 1 and var_0_5 == "overview" then
		if g_proxy then
			local var_19_2 = g_proxy.getProxiesDebugInfo()
			local var_19_3 = {}

			for iter_19_0, iter_19_1 in pairs(var_19_2) do
				local var_19_4 = {}

				var_19_4.a, var_19_4.port, var_19_4.p, var_19_4.rp, var_19_4.hp, var_19_4.ic, var_19_4.ib, var_19_4.oc, var_19_4.ob, var_19_4.conns, var_19_4.sess, var_19_4.rr = (iter_19_0 .. " - " .. iter_19_1):match("([%w%.%-]+):(%d+)%s%-%sP:%s*(%d+)%s+RP:%s*(%d+)%s+HP:%s*(%d+)%s+In:%s*(%d+)%s+%((%d+)%)%s+Out:%s*(%d+)%s+%((%d+)%)%s+Conns:%s*(%d+)%s+Sess:%s*(%d+)%s+R:%s*([%d%.]+)")

				local var_19_5 = "#909090"

				if var_19_4.sess and tonumber(var_19_4.sess) >= 1 then
					var_19_5 = "#44ad25"
				elseif var_19_4.p and (tonumber(var_19_4.ic) == 0 or tonumber(var_19_4.p) == 0) then
					var_19_5 = "#f75f5f"
				end

				var_19_3[#var_19_3 + 1] = string.format("[color=\"%s\"]%s[/color] P:%s RP:%s HP:%s In:%s(%s) Out:%s(%s) C:%s S:%s R:%s", var_19_5, iter_19_0, var_19_4.p or "?", var_19_4.rp or "?", var_19_4.hp or "?", var_19_4.ic or "?", var_19_4.ib or "?", var_19_4.oc or "?", var_19_4.ob or "?", var_19_4.conns or "?", var_19_4.sess or "?", var_19_4.rr or "?")
			end

			if var_0_6.proxies then
				var_0_6.proxies:setRichText(table.concat(var_19_3, "\n"))
			end
		end
	elseif var_0_10 == 2 and var_0_5 == "main" then
		local var_19_6 = g_stats.get(STATS_MAIN, 30, false)
		local var_19_7 = var_0_22(var_19_6)

		var_0_25(var_0_6.mainDataPanel, "main", var_19_7)
	elseif var_0_10 == 3 and var_0_5 == "render" then
		if var_0_6.adaptiveInfo then
			var_0_6.adaptiveInfo:setText("Adaptive: L" .. g_adaptiveRenderer.getLevel() .. " | " .. g_adaptiveRenderer.getDebugInfo())
		end

		local var_19_8 = g_stats.get(STATS_RENDER, 30, false)
		local var_19_9 = var_0_22(var_19_8)

		var_0_25(var_0_6.renderDataPanel, "render", var_19_9)
	elseif var_0_10 == 4 and var_0_5 == "dispatcher" then
		local var_19_10 = g_stats.get(STATS_DISPATCHER, 30, false)
		local var_19_11 = var_0_22(var_19_10)

		var_0_25(var_0_6.dispatcherDataPanel, "dispatcher", var_19_11)
	elseif var_0_10 == 5 and var_0_5 == "lua" then
		local var_19_12 = g_stats.get(STATS_LUA, 30, false)

		var_0_25(var_0_6.luaDataPanel, "lua", var_0_22(var_19_12))

		local var_19_13 = g_stats.get(STATS_LUACALLBACK, 30, false)

		var_0_25(var_0_6.luaCbDataPanel, "luaCb", var_0_22(var_19_13))
	elseif var_0_10 == 6 and var_0_5 == "slow" then
		local var_19_14 = g_stats.getSlow(STATS_DISPATCHER, 20, 10, false) .. "\n" .. g_stats.getSlow(STATS_MAIN, 20, 20, false)

		var_0_26(var_0_6.slowMainPanel, "slowMain", var_0_23(var_19_14))
		var_0_26(var_0_6.slowRenderPanel, "slowRender", var_0_23(g_stats.getSlow(STATS_RENDER, 20, 10, false)))
		var_0_26(var_0_6.slowPacketsPanel, "slowPackets", var_0_23(g_stats.getSlow(STATS_PACKETS, 20, 10, false)))
	elseif var_0_10 == 7 and var_0_5 == "widgets" and var_0_6.widgetsInfo then
		var_0_6.widgetsInfo:setText(g_stats.getWidgetsInfo(15, true))
	end
end
