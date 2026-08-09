ui = nil
updateEvent = nil

local var_0_0 = KeyBind:getKeyBind("UI", "Show/hide FPS / Lag indicator")
local var_0_1 = false
local var_0_2
local var_0_3
local var_0_4 = false
local var_0_5 = false
local var_0_6
local var_0_7
local var_0_8 = 500
local var_0_9 = 5000
local var_0_10
local var_0_11
local var_0_12
local var_0_13

local function var_0_14(arg_1_0)
	local var_1_0 = math.max(0, math.floor((arg_1_0 or 0) / 1000))
	local var_1_1 = math.floor(var_1_0 / 3600)
	local var_1_2 = math.floor(var_1_0 % 3600 / 60)
	local var_1_3 = var_1_0 % 60

	return string.format("%02d:%02d:%02d", var_1_1, var_1_2, var_1_3)
end

local function var_0_15(arg_2_0)
	var_0_5 = false
	var_0_7 = nil

	if var_0_3 then
		removeEvent(var_0_3)

		var_0_3 = nil
	end

	if arg_2_0 ~= false and var_0_6 then
		g_game.setCamViewerSpeed(var_0_6)
	end

	var_0_6 = nil
end

local function var_0_16()
	var_0_2 = nil

	if not g_game.isRecord() or not var_0_7 then
		var_0_15(true)

		return
	end

	g_game.seekRecord(math.floor(var_0_7))

	local var_3_0 = var_0_6

	var_0_5 = false
	var_0_7 = nil
	var_0_6 = nil

	if var_3_0 and var_3_0 > 0 then
		local var_3_1 = math.max(0, math.floor(g_settings.getNumber("recordSeekFreezeMs", var_0_8)))

		if var_3_1 > 0 then
			var_0_3 = scheduleEvent(function()
				var_0_3 = nil

				if g_game.isRecord() then
					g_game.setCamViewerSpeed(var_3_0)
				end
			end, var_3_1)
		else
			g_game.setCamViewerSpeed(var_3_0)
		end
	end
end

function init()
	ui = g_ui.loadUI("stats", m_interface.getMapPanel())
	var_0_8 = math.max(0, math.floor(g_settings.getNumber("recordSeekFreezeMs", 500)))
	var_0_9 = math.max(100, math.floor(g_settings.getNumber("recordSeekScrollStepMs", 5000)))
	var_0_10 = ui:recursiveGetChildById("recordSeekPanel")
	var_0_11 = ui:recursiveGetChildById("recordSeekBar")
	var_0_12 = ui:recursiveGetChildById("recordSeekCurrent")
	var_0_13 = ui:recursiveGetChildById("recordSeekTotal")

	var_0_0:active(gameRootPanel)

	if g_settings.getBoolean("showStatsPanel", false) then
		ui:setVisible(true)
	end

	if not m_settings.getOption("showPing") then
		ui.fps:hide()
	end

	if not m_settings.getOption("showFps") then
		ui.ping:hide()
	end

	var_0_11:setMinimum(0)
	var_0_11:setMaximum(0)
	var_0_11:setStep(100)

	function var_0_11.onValueChange(arg_6_0, arg_6_1, arg_6_2)
		if var_0_4 or not g_game.isRecord() then
			return
		end

		var_0_7 = arg_6_1

		if not var_0_5 then
			var_0_5 = true

			if var_0_3 then
				removeEvent(var_0_3)

				var_0_3 = nil
			end

			local var_6_0 = g_game.getCamViewerSpeed()

			if var_6_0 > 0 then
				var_0_6 = var_6_0

				g_game.setCamViewerSpeed(0)
			else
				var_0_6 = nil
			end
		end

		if var_0_2 then
			removeEvent(var_0_2)

			var_0_2 = nil
		end

		var_0_2 = scheduleEvent(var_0_16, 140)
	end

	local function var_5_0(arg_7_0, arg_7_1, arg_7_2)
		if not g_game.isRecord() then
			return false
		end

		local var_7_0 = var_0_9

		if g_keyboard.isShiftPressed() then
			var_7_0 = var_7_0 * 2
		elseif g_keyboard.isCtrlPressed() then
			var_7_0 = math.max(100, math.floor(var_7_0 / 2))
		end

		local var_7_1 = var_0_7 or g_game.getRecordCurrentFrame()

		if arg_7_2 == MouseWheelUp then
			var_7_1 = var_7_1 + var_7_0
		else
			var_7_1 = var_7_1 - var_7_0
		end

		local var_7_2 = math.max(0, g_game.getRecordDuration())
		local var_7_3 = math.max(0, math.min(var_7_1, var_7_2))

		var_0_4 = true

		var_0_11:setValue(var_7_3)

		var_0_4 = false
		var_0_7 = var_7_3

		if not var_0_5 then
			var_0_5 = true

			local var_7_4 = g_game.getCamViewerSpeed()

			if var_7_4 > 0 then
				var_0_6 = var_7_4

				g_game.setCamViewerSpeed(0)
			else
				var_0_6 = nil
			end
		end

		if var_0_2 then
			removeEvent(var_0_2)

			var_0_2 = nil
		end

		var_0_2 = scheduleEvent(var_0_16, 90)

		return true
	end

	var_0_10.onMouseWheel = var_5_0
	var_0_11.onMouseWheel = var_5_0
	updateEvent = scheduleEvent(update, 200)

	g_keyboard.bindKeyDown("Ctrl+Alt+P", function()
		local var_8_0 = g_game.getLocalPlayer()

		if not var_8_0 or var_8_0:getGroupType() < 4 then
			return
		end

		toggleProxies()
	end)
	connect(g_game, {
		onGameStart = function()
			var_0_1 = false
		end
	})
end

function terminate()
	var_0_0:deactive()
	g_keyboard.unbindKeyDown("Ctrl+Alt+P")
	removeEvent(updateEvent)

	if var_0_2 then
		removeEvent(var_0_2)

		var_0_2 = nil
	end

	if var_0_3 then
		removeEvent(var_0_3)

		var_0_3 = nil
	end

	disconnect(g_game, {
		onGameStart = function()
			var_0_1 = false
		end
	})
end

function getProxiesInfo()
	local var_12_0 = g_proxy.getProxiesDebugInfo()
	local var_12_1 = {}

	for iter_12_0, iter_12_1 in pairs(var_12_0) do
		local var_12_2 = {}

		var_12_2.address, var_12_2.port, var_12_2.p, var_12_2.rp, var_12_2.hp, var_12_2.in_count, var_12_2.in_bytes, var_12_2.out_count, var_12_2.out_bytes, var_12_2.conns, var_12_2.sess, var_12_2.r = (iter_12_0 .. " - " .. iter_12_1):match("([%w%.%-]+):(%d+)%s%-%sP:%s*(%d+)%s+RP:%s*(%d+)%s+HP:%s*(%d+)%s+In:%s*(%d+)%s+%((%d+)%)%s+Out:%s*(%d+)%s+%((%d+)%)%s+Conns:%s*(%d+)%s+Sess:%s*(%d+)%s+R:%s*([%d%.]+)")
		var_12_1[#var_12_1 + 1] = var_12_2
	end

	table.sort(var_12_1, function(arg_13_0, arg_13_1)
		return (arg_13_0.sess or math.huge) > (arg_13_1.sess or math.huge)
	end)

	return var_12_1
end

function update()
	updateEvent = scheduleEvent(update, 500)

	if ui:isHidden() then
		if g_game.isRecord() then
			ui:setVisible(true)
			g_settings.set("showStatsPanel", true)
		else
			return
		end
	end

	text = g_app.getFps() .. " fps"

	ui.fps:setText(text)

	local var_14_0 = math.round(g_game.getPing() * 0.7)

	if g_proxy and g_proxy.getPing() > 0 then
		var_14_0 = g_proxy.getPing()
	end

	ui.worldName:setText(g_game.getWorldName())

	local var_14_1 = "Ping: "

	if var_14_0 < 0 then
		var_14_1 = "??"

		ui.imagePing:setImageSource("/images/latency/latency-medium")
	elseif var_14_0 >= 500 then
		var_14_1 = "High lag (" .. var_14_0 .. " ms)"

		ui.imagePing:setImageSource("/images/latency/latency-high")
	elseif var_14_0 >= 250 then
		var_14_1 = "Medium lag (" .. var_14_0 .. " ms)"

		ui.imagePing:setImageSource("/images/latency/latency-medium")
	else
		var_14_1 = "Low lag (" .. var_14_0 .. " ms)"

		ui.imagePing:setImageSource("/images/latency/latency-low")
	end

	local var_14_2 = g_game.getLocalPlayer()

	if var_14_2 and var_14_2:getGroupType() >= 4 and var_14_2:getGroupType() <= 6 then
		local var_14_3 = g_map.getSpectators(var_14_2:getPosition(), false)
		local var_14_4 = 0
		local var_14_5 = 0
		local var_14_6 = 0

		for iter_14_0, iter_14_1 in pairs(var_14_3) do
			if iter_14_1:isPlayer() and iter_14_1 ~= var_14_2 then
				var_14_4 = var_14_4 + 1
			elseif iter_14_1:isMonster() and iter_14_1 ~= var_14_2 then
				var_14_5 = var_14_5 + 1
			elseif iter_14_1:isNpc() and iter_14_1 ~= var_14_2 then
				var_14_6 = var_14_6 + 1
			end
		end

		var_14_1 = tr("%s\nPlayers: %s", var_14_1, var_14_4)
		var_14_1 = tr("%s\nMonsters: %s", var_14_1, var_14_5)
		var_14_1 = tr("%s\nNPcs: %s", var_14_1, var_14_6)

		local var_14_7 = g_stats.getGpuUploadMBPerSec()

		var_14_1 = tr("%s\nGPU: %.1f MB/s", var_14_1, var_14_7)

		if var_0_1 then
			var_14_1 = tr("%s\nProxies:", var_14_1)

			local var_14_8 = getProxiesInfo()

			for iter_14_2, iter_14_3 in pairs(var_14_8) do
				if tonumber(iter_14_3.sess) >= 1 then
					var_14_1 = tr("%s\n%s- P:%s", var_14_1, iter_14_3.address, iter_14_3.p)
				end
			end
		end
	end

	if g_game.isRecord() then
		var_0_10:show()

		if g_game.getCamViewerSpeed() == 0 then
			var_14_1 = tr("%s\nRecord Speed: Paused", var_14_1)
		else
			var_14_1 = tr("%s\nRecord Speed: %s%%", var_14_1, 100 + (100 - 100 * g_game.getCamViewerSpeed()))
		end

		local var_14_9 = math.max(0, g_game.getRecordDuration())
		local var_14_10 = math.max(0, g_game.getRecordCurrentFrame())

		var_0_4 = true

		var_0_11:setMaximum(math.max(1, var_14_9))

		if not var_0_5 then
			var_0_11:setValue(math.min(var_14_10, var_14_9))
		end

		var_0_4 = false

		var_0_12:setText(var_0_14(var_14_10))
		var_0_13:setText(var_0_14(var_14_9))

		var_14_1 = tr("%s\n%s/%s", var_14_1, var_0_14(var_14_10), var_0_14(var_14_9))
	else
		if var_0_2 then
			removeEvent(var_0_2)

			var_0_2 = nil
		end

		var_0_15(true)

		var_0_4 = true

		var_0_11:setMaximum(0)
		var_0_11:setValue(0)

		var_0_4 = false

		var_0_12:setText("00:00:00")
		var_0_13:setText("00:00:00")
		var_0_10:hide()
	end

	ui.ping:setText(var_14_1)
end

function show()
	local var_15_0 = ui:isHidden()

	ui:setVisible(var_15_0)
	g_settings.set("showStatsPanel", var_15_0)
end

function hide()
	ui:setVisible(false)
end

function toggleProxies()
	var_0_1 = not var_0_1

	if var_0_1 then
		openProxiesWindow()
	else
		closeProxiesWindow()
	end
end
