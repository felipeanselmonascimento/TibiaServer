function init()
	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})

	if not Options.loadData("/settings/clientoptions.json") then
		Options.createDefaultSettings()
	end

	if not Options.array then
		g_logger.error("Failed to load clientoptions.json")

		return true
	end

	Options.profiles = Options.array.profiles

	if Options.profiles and not Options.array.hotkeyOptions.hotkeySets.Monk then
		Options.array.hotkeyOptions.hotkeySets.Monk = Options.getDefaultProfile("Monk")

		table.insert(Options.profiles, "Monk")
	end

	Options.pinnedCharacters = Options.array.pinnedCharacters
	Options.hotkeySets = Options.array.hotkeyOptions.hotkeySets
	Options.currentHotkeySetName = Options.array.hotkeyOptions.currentHotkeySetName
	Options.currentHotkeySet = Options.array.hotkeyOptions.hotkeySets[Options.currentHotkeySetName]

	if not Options.profiles then
		Options.profiles = {}

		for iter_1_0, iter_1_1 in pairs(Options.hotkeySets) do
			table.insert(Options.profiles, iter_1_0)
		end
	end

	if not Options.currentHotkeySet then
		Options.array.hotkeyOptions.currentHotkeySetName = Options.profiles[1]
		Options.currentHotkeySetName = Options.profiles[1]
		Options.currentHotkeySet = Options.array.hotkeyOptions.hotkeySets[Options.profiles[1]]
	end

	Options.actionBarOptions = Options.currentHotkeySet.actionBarOptions
	Options.actionBarMappings = Options.actionBarOptions.mappings
	Options.clientOptions = Options.array.options

	-- migracao: clientoptions.json salvo antes da chave existir (nil = default true;
	-- sem isso o auto-insert de magia nova fica desligado e o checkbox dessincroniza)
	if Options.clientOptions.actionNewSpells == nil then
		Options.clientOptions.actionNewSpells = true
	end

	for iter_1_2 = 1, 3 do
		local var_1_0 = Options.clientOptions["actionBarShowBottom" .. iter_1_2]
		local var_1_1 = Options.clientOptions.actionBarBottomLocked

		Options.actionBar[#Options.actionBar + 1] = {
			isVisible = var_1_0,
			isLocked = var_1_1
		}
	end

	for iter_1_3 = 1, 3 do
		local var_1_2 = Options.clientOptions["actionBarShowLeft" .. iter_1_3]
		local var_1_3 = Options.clientOptions.actionBarLeftLocked

		Options.actionBar[#Options.actionBar + 1] = {
			isVisible = var_1_2,
			isLocked = var_1_3
		}
	end

	for iter_1_4 = 1, 3 do
		local var_1_4 = Options.clientOptions["actionBarShowRight" .. iter_1_4]
		local var_1_5 = Options.clientOptions.actionBarRightLocked

		Options.actionBar[#Options.actionBar + 1] = {
			isVisible = var_1_4,
			isLocked = var_1_5
		}
	end

	Options.chatOptions = Options.array.chatOptions
	Options.isChatOnEnabled = Options.chatOptions.chatModeOn

	if not table.find(Options.array.controlButtonsOptions.disabledButtons, "helperDialog") and not table.find(Options.array.controlButtonsOptions.enabledButtons, "helperDialog") then
		table.insert(Options.array.controlButtonsOptions.enabledButtons, "helperDialog")
	end

	Options.validateAssignedHotkeys()
end

function terminate()
	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})
end

function online()
	local var_3_0 = g_game.getLocalPlayer()

	if not g_resources.directoryExists("/characterdata/" .. var_3_0:getId() .. "/") then
		g_resources.makeDir("/characterdata/" .. var_3_0:getId() .. "/")
	end
end

function offline()
	Options.saveData()
end

function Options.createDefaultSettings()
	if not g_resources.directoryExists("/settings/") then
		g_resources.makeDir("/settings/")
	end

	Options.loadData("/data/json/default-options.json")
end

function Options.getDefaultProfile(arg_6_0)
	local var_6_0 = "/data/json/default-options.json"

	if g_resources.fileExists(var_6_0) then
		local var_6_1, var_6_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_6_0))
		end)

		if not var_6_1 then
			return false
		end

		return var_6_2.hotkeyOptions.hotkeySets[arg_6_0]
	end
end

function Options.loadData(arg_8_0)
	if g_resources.fileExists(arg_8_0) then
		local var_8_0, var_8_1 = pcall(function()
			return json.decode(g_resources.readFileContents(arg_8_0))
		end)

		if not var_8_0 then
			return false
		end

		Options.array = var_8_1

		return true
	end

	return false
end

function Options.saveData()
	Options.validateOpenChannels()

	local var_10_0 = "/settings/clientoptions.json"
	local var_10_1, var_10_2 = pcall(function()
		return json.encode(Options.array)
	end)

	if not var_10_1 then
		return onError("Error while saving general options settings. Data won't be saved. Details: " .. var_10_2)
	end

	if var_10_2:len() > 104857600 then
		return onError("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(var_10_0, var_10_2)
end

function Options.getDummyProfile()
	local var_12_0 = "/data/json/default-options.json"

	if g_resources.fileExists(var_12_0) then
		local var_12_1, var_12_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_12_0))
		end)

		if not var_12_1 then
			return false
		end

		return var_12_2.DummyProfile
	end
end

function Options.getDefaultSideButtons()
	local var_14_0 = "/data/json/default-options.json"

	if g_resources.fileExists(var_14_0) then
		local var_14_1, var_14_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_14_0))
		end)

		if not var_14_1 then
			return false
		end

		return var_14_2.controlButtonsOptions
	end
end

local var_0_0 = {
	["Num+7"] = "N7",
	["Shift+Return"] = "Shift+Enter",
	["Num+6"] = "N6",
	["Ctrl+Return"] = "Ctrl+Enter",
	["Num+5"] = "N5",
	["Num+4"] = "N4",
	["Num+3"] = "N3",
	["Num+2"] = "N2",
	["Num+1"] = "N1",
	PgDown = "PageDown",
	PgUp = "PageUp",
	["Alt+PgDown"] = "Alt+PageDown",
	Del = "Delete",
	["Alt+PgUp"] = "Alt+PageUp",
	Ins = "Insert",
	["Alt+Return"] = "Alt+Enter",
	Return = "Enter",
	["Num+0"] = "N0",
	["Num+9"] = "N9",
	["Num+8"] = "N8"
}

function Options.validateAssignedHotkeys()
	for iter_16_0, iter_16_1 in pairs(Options.array.hotkeyOptions.hotkeySets) do
		for iter_16_2, iter_16_3 in pairs(iter_16_1) do
			local var_16_0 = ""
			local var_16_1 = false

			for iter_16_4, iter_16_5 in pairs(iter_16_3) do
				if iter_16_5.actionsetting and iter_16_5.actionsetting.action then
					local var_16_2 = iter_16_5.actionsetting.action

					if var_16_0 == iter_16_5.actionsetting.action then
						iter_16_5.secondary = true
					end

					if var_16_2 == "ChatModeTemporaryOn" then
						iter_16_5.actionsetting.action = "ChatModeTemporaryOnEnter"
					end

					var_16_0 = var_16_2
				end

				if var_0_0[iter_16_5.keysequence] then
					iter_16_5.keysequence = var_0_0[iter_16_5.keysequence]
				end

				if iter_16_5.actionsetting and iter_16_5.actionsetting.action and iter_16_5.actionsetting.action == "MinimapShow" then
					var_16_1 = true
				end

				if iter_16_4 == #iter_16_3 and not var_16_1 then
					iter_16_3[#iter_16_3 + 1] = {
						keysequence = "Alt+M",
						actionsetting = {
							action = "MinimapShow"
						}
					}
				end
			end
		end
	end
end
