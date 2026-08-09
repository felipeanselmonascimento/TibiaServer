if not g_clipRecorder or not g_clipRecorder.setOutputDir then
	function init()
		return
	end

	function terminate()
		return
	end

	return
end

local var_0_0 = false
local var_0_1 = false
local var_0_2 = {
	["4k"] = "4K UHD (3840x2160)",
	qhd = "2K QHD (2560x1440)",
	["8k"] = "8K UHD (7680x4320)",
	fullhd = "Full HD (1920x1080)",
	hd = "HD (1280x720)",
	native = "Native"
}
local var_0_3 = {}

for iter_0_0, iter_0_1 in pairs(var_0_2) do
	var_0_3[iter_0_1] = iter_0_0
end

local var_0_4 = {
	h264_nvenc = "NVIDIA NVENC",
	hevc_d3d12va = "Direct3D 12 HEVC/H265",
	h264_d3d12va = "Direct3D 12 VA",
	h264_dxva2 = "DXVA2 H264",
	mpeg4_omx = "OpenMAX MPEG4",
	h264_omx = "OpenMAX H264",
	libsvtav1 = "SVT-AV1 (CPU)",
	hevc_vulkan = "Vulkan HEVC/H265",
	librav1e = "RAV1E AV1 (CPU)",
	h264_vulkan = "Vulkan H264",
	["libaom-av1"] = "AOM AV1 (CPU)",
	vp9_v4l2m2m = "V4L2 VP9 (Linux)",
	libopenh264 = "OpenH264 (CPU)",
	vp8_v4l2m2m = "V4L2 VP8 (Linux)",
	libx265 = "x265 (CPU)",
	hevc_v4l2m2m = "V4L2 M2M HEVC (Linux)",
	libx264rgb = "x264 RGB (CPU)",
	h264_v4l2m2m = "V4L2 M2M (Linux)",
	libx264 = "x264 (CPU)",
	av1_vaapi = "VAAPI AV1 (Linux)",
	hevc_mf = "Media Foundation (HEVC/H265)",
	hevc_vaapi = "VAAPI HEVC (Linux)",
	h264_mf = "Media Foundation",
	h264_vaapi = "VAAPI (Linux)",
	av1_qsv = "Intel Quick Sync (AV1)",
	prores_videotoolbox = "Apple VideoToolbox (ProRes)",
	hevc_qsv = "Intel Quick Sync (HEVC/H265)",
	hevc_videotoolbox = "Apple VideoToolbox (HEVC/H265)",
	h264_qsv = "Intel Quick Sync",
	h264_videotoolbox = "Apple VideoToolbox",
	av1_amf = "AMD AMF (AV1)",
	hevc_amf = "AMD AMF (HEVC/H265)",
	h264_amf = "AMD AMF",
	av1_nvenc = "NVIDIA NVENC (AV1)",
	hevc_nvenc = "NVIDIA NVENC (HEVC/H265)"
}
local var_0_5 = {}

for iter_0_2, iter_0_3 in pairs(var_0_4) do
	var_0_5[iter_0_3] = iter_0_2
end

local var_0_6 = {
	{
		crf = 18,
		name = "Best"
	},
	{
		crf = 20,
		name = "High"
	},
	{
		crf = 23,
		name = "Good"
	},
	{
		crf = 26,
		name = "Medium"
	},
	{
		crf = 28,
		name = "Low"
	},
	{
		crf = 32,
		name = "Very Low"
	}
}
local var_0_7 = {}
local var_0_8 = {}

for iter_0_4, iter_0_5 in ipairs(var_0_6) do
	var_0_7[iter_0_5.crf] = iter_0_5.name
	var_0_8[iter_0_5.name] = iter_0_5.crf
end

local var_0_9 = {
	clipOutputFolder = "clips",
	clipBufferMinutes = 3,
	clipAutoRecord = false,
	clipFormat = "mp4",
	clipEncoder = "auto",
	clipQuality = 23,
	clipFps = 30
}

function init()
	for iter_3_0, iter_3_1 in pairs(var_0_9) do
		g_settings.setDefault(iter_3_0, iter_3_1)
	end

	g_clipRecorder.setOutputDir("clips")
	applySettings()
	scheduleEvent(function()
		setupSettingsPanel()

		if g_settings.getBoolean("clipAutoRecord", false) and not g_clipRecorder.isRecording() and g_game.isOnline() then
			g_clipRecorder.startRecording()
			pinfo("[ClipRecorder] Auto-recording started")
		elseif g_clipRecorder.isRecording() and not g_game.isOnline() then
			g_clipRecorder.stopRecordingAsync()
			pinfo("[ClipRecorder] Auto-recording stopped")
		end
	end, 500)
end

function terminate()
	if g_clipRecorder.isRecording() then
		g_clipRecorder.stopRecordingAsync()
	end
end

function applySettings()
	g_clipRecorder.setFps(g_settings.getInteger("clipFps", 30))
	g_clipRecorder.setQuality(g_settings.getInteger("clipQuality", 23))

	local var_6_0 = g_settings.getString("clipFormat")

	if var_6_0 and var_6_0 ~= "" then
		g_clipRecorder.setOutputFormat(var_6_0)
	end

	local var_6_1 = g_settings.getInteger("clipBufferMinutes", 3)

	g_clipRecorder.setBufferDuration(var_6_1 * 60)

	local var_6_2 = g_settings.getString("clipEncoder")

	if not var_6_2 or var_6_2 == "auto" or var_6_2 == "" then
		var_6_2 = g_clipRecorder.detectBestEncoder()

		g_settings.set("clipEncoder", var_6_2)
	end

	g_clipRecorder.setEncoder(var_6_2)

	local var_6_3 = g_settings.getString("clipOutputFolder")

	if var_6_3 and var_6_3 ~= "" then
		g_clipRecorder.setOutputDir(var_6_3)
	else
		g_clipRecorder.setOutputDir("clips")
	end
end

function setAutoRecord(arg_7_0)
	g_settings.set("clipAutoRecord", arg_7_0)

	if arg_7_0 then
		if not g_clipRecorder.isRecording() then
			g_clipRecorder.startRecording()
			pinfo("[ClipRecorder] Recording enabled")
		end
	elseif g_clipRecorder.isRecording() then
		g_clipRecorder.stopRecordingAsync()
		pinfo("[ClipRecorder] Recording disabled")
	end
end

function getSaveClipHotkey()
	local var_8_0 = KeyBinds.Hotkeys["Recorder Viewer"] and KeyBinds.Hotkeys["Recorder Viewer"]["Save Clip"]

	if var_8_0 and var_8_0.firstKey and var_8_0.firstKey ~= "" then
		return var_8_0.firstKey
	end

	return ""
end

function openSetKeyWindow()
	local var_9_0 = g_ui.createWidget("ActionAssignWindow", rootWidget)

	var_9_0:setText(tr("Save Clip"))
	var_9_0:grabKeyboard()

	local var_9_1 = Options.isChatOnEnabled
	local var_9_2 = KeyBind:getKeyBind("Recorder Viewer", "Save Clip")
	local var_9_3 = ""

	if var_9_2 then
		var_9_3 = var_9_2:getFirstKey() or ""
	end

	var_9_0.display:setText(var_9_3)
	var_9_0.chatMode:setText(var_9_1 and "Mode: \"Chat On\"" or "Mode: \"Chat Off\"")
	var_9_0.desc:setText(tr("Click \"Ok\" to assign the hotkey. Click \"Clear\" to remove the hotkey."))
	var_9_0:setHeight(190)
	g_client.setInputLockWidget(var_9_0)

	function var_9_0.onKeyDown(arg_10_0, arg_10_1, arg_10_2, arg_10_3)
		local var_10_0 = determineKeyComboDesc(arg_10_1, arg_10_2, arg_10_3)
		local var_10_1 = {
			"Shift",
			"Ctrl",
			"Alt"
		}

		if table.contains(var_10_1, var_10_0) then
			var_9_0.display:setText("")
			var_9_0.warning:setVisible(false)
			var_9_0.buttonOk:setEnabled(true)

			return true
		end

		var_9_0.display:setText(var_10_0)
		var_9_0.warning:setVisible(false)
		var_9_0.buttonOk:setEnabled(true)

		if KeyBinds:hotkeyIsUsed(var_10_0) or modules.game_actionbar.isHotkeyUsed(var_10_0, false) or modules.game_actionbar.isHotkeyUsed(var_10_0, true) then
			var_9_0.warning:setVisible(true)
			var_9_0.warning:setText(tr("This hotkey is already in use and will be overwritten."))
		end

		if table.contains(blockedKeys, var_10_0) then
			var_9_0.warning:setVisible(true)
			var_9_0.warning:setText(tr("This hotkey is already in use and cannot be overwritten."))
			var_9_0.buttonOk:setEnabled(false)
		end

		return true
	end

	function var_9_0.buttonOk.onClick()
		local var_11_0 = tostring(var_9_0.display:getText())

		if #var_11_0 == 0 then
			if var_9_2 then
				Options.removeActionHotkey(var_9_1 and "chatOn" or "chatOff", var_9_2.jsonName, false)
				KeyBinds:setupAndReset(Options.currentHotkeySetName, var_9_1 and "chatOn" or "chatOff")
			end

			g_client.setInputLockWidget(nil)
			var_9_0:destroy()

			return true
		end

		if KeyBinds:hotkeyIsUsed(var_11_0) and var_11_0 ~= "" then
			local var_11_1 = KeyBind:getKeyBindByHotkey(var_11_0)

			if var_11_1 then
				g_keyboard.unbindKeyDown(var_11_0, nil)
				Options.removeActionHotkey(var_9_1 and "chatOn" or "chatOff", var_11_1.jsonName)
			end
		end

		if modules.game_actionbar.isHotkeyUsedByChat(var_11_0, var_9_1 and "chatOn" or "chatOff") then
			local var_11_2 = modules.game_actionbar.getUsedHotkeyButton(var_11_0)

			if var_11_2 then
				Options.removeHotkey(var_11_2:getId())
				g_keyboard.unbindKeyPress(var_11_0, nil, m_interface.getRootPanel())
				g_keyboard.unbindKeyDown(var_11_0, nil, m_interface.getRootPanel())

				var_11_2.cache.hotkey = nil

				modules.game_actionbar.updateButton(var_11_2)
			end
		end

		m_settings.CustomHotkeys.checkAndRemoveUsedHotkey(var_11_0, var_9_1)

		if var_9_2 then
			Options.updateGeneralHotkey(var_9_1 and "chatOn" or "chatOff", var_9_2.jsonName, var_11_0)
			KeyBinds:setupAndReset(Options.currentHotkeySetName, var_9_1 and "chatOn" or "chatOff")
			var_9_2:setFirstKey(var_11_0)

			var_9_2.firstKey = var_11_0
		end

		var_9_0:destroy()
		g_client.setInputLockWidget(nil)
	end

	function var_9_0.buttonClear.onClick()
		if var_9_2 then
			Options.removeActionHotkey(var_9_1 and "chatOn" or "chatOff", var_9_2.jsonName, false)
			KeyBinds:setupAndReset(Options.currentHotkeySetName, var_9_1 and "chatOn" or "chatOff")
		end

		var_9_0:destroy()
		g_client.setInputLockWidget(nil)
	end

	function var_9_0.buttonClose.onClick()
		var_9_0:destroy()
		g_client.setInputLockWidget(nil)
	end
end

function setupSettingsPanel()
	local var_14_0 = modules.client_settings and modules.client_settings.loadedWindows and modules.client_settings.loadedWindows.clipRecorder

	if not var_14_0 then
		return
	end

	var_0_1 = true

	local var_14_1 = var_14_0:recursiveGetChildById("clipSettingsEncoderCombo")

	if var_14_1 then
		var_14_1:clearOptions()

		local var_14_2 = g_clipRecorder.getAvailableEncoders()

		for iter_14_0, iter_14_1 in ipairs(var_14_2) do
			var_14_1:addOption(var_0_4[iter_14_1] or iter_14_1)
		end

		local var_14_3 = g_clipRecorder.getEncoder()

		var_14_1:setCurrentOption(var_0_4[var_14_3] or var_14_3)
	end

	local var_14_4 = var_14_0:recursiveGetChildById("clipSettingsFpsCombo")

	if var_14_4 then
		var_14_4:clearOptions()

		for iter_14_2, iter_14_3 in ipairs({
			"15",
			"20",
			"24",
			"30",
			"60",
			"80"
		}) do
			var_14_4:addOption(iter_14_3 .. " FPS")
		end

		var_14_4:setCurrentOption(tostring(g_settings.getInteger("clipFps", 30)) .. " FPS")
	end

	local var_14_5 = var_14_0:recursiveGetChildById("clipSettingsQualityCombo")

	if var_14_5 then
		for iter_14_4, iter_14_5 in ipairs(var_0_6) do
			var_14_5:addOption(iter_14_5.name)
		end

		local var_14_6 = g_settings.getInteger("clipQuality", 23)

		var_14_5:setCurrentOption(var_0_7[var_14_6] or "Good")
	end

	local var_14_7 = var_14_0:recursiveGetChildById("clipSettingsFormatCombo")

	if var_14_7 then
		var_14_7:addOption("MP4")
		var_14_7:addOption("MKV")
		var_14_7:addOption("AVI")

		local var_14_8 = g_settings.getString("clipFormat")

		if var_14_8 and var_14_8 ~= "" then
			var_14_7:setCurrentOption(var_14_8:upper())
		else
			var_14_7:setCurrentOption("MP4")
		end
	end

	local var_14_9 = var_14_0:recursiveGetChildById("clipSettingsBufferCombo")

	if var_14_9 then
		for iter_14_6 = 0, 10 do
			if iter_14_6 == 0 then
				var_14_9:addOption(tr("Disabled"))
			else
				var_14_9:addOption(tostring(iter_14_6) .. " " .. tr("min"))
			end
		end

		local var_14_10 = g_settings.getInteger("clipBufferMinutes", 3)

		if var_14_10 == 0 then
			var_14_9:setCurrentOption(tr("Disabled"))
		else
			var_14_9:setCurrentOption(tostring(var_14_10) .. " " .. tr("min"))
		end
	end

	local var_14_11 = var_14_0:recursiveGetChildById("clipSettingsBrowseButton")

	if var_14_11 then
		local var_14_12 = g_settings.getString("clipOutputFolder")

		if not var_14_12 or var_14_12 == "" then
			var_14_12 = g_clipRecorder.getOutputDir()
		end

		var_14_11:setText(abbreviatePath(var_14_12))
	end

	var_0_1 = false
end

function abbreviatePath(arg_15_0)
	if not arg_15_0 or arg_15_0 == "" then
		return arg_15_0
	end

	if #arg_15_0 <= 28 then
		return arg_15_0
	end

	local var_15_0 = arg_15_0:match("[^\\/]+$") or arg_15_0
	local var_15_1 = arg_15_0:match("^[A-Za-z]:[/\\]") or arg_15_0:match("^[/\\]") or ""

	if var_15_1 ~= "" then
		return var_15_1 .. "...\\" .. var_15_0
	end

	return "...\\" .. var_15_0
end

function resetClipSettings()
	local var_16_0 = modules.client_settings and modules.client_settings.loadedWindows and modules.client_settings.loadedWindows.clipRecorder

	for iter_16_0, iter_16_1 in pairs(var_0_9) do
		g_settings.set(iter_16_0, iter_16_1)
	end

	applySettings()

	if g_clipRecorder.isRecording() then
		g_clipRecorder.stopRecordingAsync()
	end

	if modules.client_settings then
		modules.client_settings.setOption("clipAutoRecord", false)
	end

	if var_16_0 then
		local var_16_1 = var_16_0:recursiveGetChildById("clipSettingsEncoderCombo")

		if var_16_1 then
			var_16_1:clearOptions()
		end

		local var_16_2 = var_16_0:recursiveGetChildById("clipSettingsFpsCombo")

		if var_16_2 then
			var_16_2:clearOptions()
		end

		local var_16_3 = var_16_0:recursiveGetChildById("clipSettingsQualityCombo")

		if var_16_3 then
			var_16_3:clearOptions()
		end

		local var_16_4 = var_16_0:recursiveGetChildById("clipSettingsFormatCombo")

		if var_16_4 then
			var_16_4:clearOptions()
		end

		local var_16_5 = var_16_0:recursiveGetChildById("clipSettingsBufferCombo")

		if var_16_5 then
			var_16_5:clearOptions()
		end

		setupSettingsPanel()
	end

	pinfo("[ClipRecorder] Settings reset to defaults")
end

function onSelectFolderClick()
	g_clipRecorder.selectOutputFolder()
end

function g_clipRecorder.onFolderSelected(arg_18_0)
	if not arg_18_0 or arg_18_0 == "" then
		return
	end

	g_settings.set("clipOutputFolder", arg_18_0)
	g_clipRecorder.setOutputDir(arg_18_0)

	local var_18_0 = modules.client_settings and modules.client_settings.loadedWindows and modules.client_settings.loadedWindows.clipRecorder

	if var_18_0 then
		local var_18_1 = var_18_0:recursiveGetChildById("clipSettingsBrowseButton")

		if var_18_1 then
			var_18_1:setText(abbreviatePath(arg_18_0))
		end
	end
end

function g_clipRecorder.onSaveClip(arg_19_0, arg_19_1)
	var_0_0 = false

	if arg_19_0 and arg_19_0 ~= "" then
		pinfo("[ClipRecorder] Clip saved: " .. arg_19_0)
		g_window.showNotification(tr("Clip Recorder"), tr("Open folder"), function()
			g_clipRecorder.openOutputFolder()
		end)
	else
		local var_19_0 = arg_19_1 and arg_19_1 ~= "" and arg_19_1 or g_clipRecorder.getLastError()

		pwarning("[ClipRecorder] Failed: " .. var_19_0)
		displayErrorBox(tr("Clip Recorder"), tr("Failed to save clip:") .. "\n" .. var_19_0)
	end
end

function g_clipRecorder.onStopRecording()
	return
end

function g_clipRecorder.onDiskSpaceError(arg_22_0)
	pwarning("[ClipRecorder] Disk space error: " .. (arg_22_0 or ""))
	displayErrorBox(tr("Clip Recorder"), tr("Recording could not start:") .. "\n" .. (arg_22_0 or tr("Insufficient disk space")))
end

function saveClipAction()
	if var_0_0 then
		pwarning("[ClipRecorder] Already saving, please wait...")

		return
	end

	if not g_clipRecorder.isRecording() then
		pwarning("[ClipRecorder] Not recording.")

		return
	end

	var_0_0 = true

	pinfo("[ClipRecorder] Saving clip...")
	g_clipRecorder.saveClipAsync()
end

function onOpenFolderClick()
	g_clipRecorder.openOutputFolder()
end

function onDetectEncoderClick()
	local var_25_0 = g_clipRecorder.detectBestEncoder()

	g_settings.set("clipEncoder", var_25_0)
	g_clipRecorder.setEncoder(var_25_0)

	local var_25_1 = modules.client_settings and modules.client_settings.loadedWindows and modules.client_settings.loadedWindows.clipRecorder

	if var_25_1 then
		var_0_1 = true

		local var_25_2 = var_25_1:recursiveGetChildById("clipSettingsEncoderCombo")

		if var_25_2 then
			var_25_2:setCurrentOption(var_0_4[var_25_0] or var_25_0)
		end

		var_0_1 = false
	end

	pinfo("[ClipRecorder] Detected encoder: " .. var_25_0)
end

function onSettingsEncoderChange(arg_26_0)
	if var_0_1 then
		return
	end

	local var_26_0 = var_0_5[arg_26_0] or arg_26_0

	g_clipRecorder.setEncoder(var_26_0)
	g_settings.set("clipEncoder", var_26_0)
end

function onSettingsFpsChange(arg_27_0)
	if var_0_1 then
		return
	end

	local var_27_0 = tonumber(arg_27_0:match("^(%d+)")) or 30

	g_settings.set("clipFps", var_27_0)
	g_clipRecorder.setFps(var_27_0)
end

function onSettingsQualityChange(arg_28_0)
	if var_0_1 then
		return
	end

	local var_28_0 = var_0_8[arg_28_0] or 23

	g_settings.set("clipQuality", var_28_0)
	g_clipRecorder.setQuality(var_28_0)
end

function onSettingsFormatChange(arg_29_0)
	if var_0_1 then
		return
	end

	local var_29_0 = arg_29_0:lower()

	g_settings.set("clipFormat", var_29_0)
	g_clipRecorder.setOutputFormat(var_29_0)
end

function onSettingsBufferChange(arg_30_0)
	if var_0_1 then
		return
	end

	local var_30_0
	local var_30_1 = arg_30_0 == tr("Disabled") and 0 or tonumber(arg_30_0:match("^(%d+)")) or 1

	g_settings.set("clipBufferMinutes", var_30_1)
	g_clipRecorder.setBufferDuration(var_30_1 * 60)
end

function onSettingsResolutionPresetChange(arg_31_0)
	if var_0_1 then
		return
	end

	local var_31_0 = var_0_3[arg_31_0] or "native"

	g_settings.set("clipResolutionPreset", var_31_0)
	g_clipRecorder.setResolutionPreset(var_31_0)
end
