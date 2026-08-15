wheelWindow = nil
wheelOfDestinyWindow = nil
gemAtelierWindow = nil
fragmentWindow = nil
newPresetWindow = nil
renamePresetWindow = nil
exportCodeWindow = nil
deletePresetWindow = nil
checkSavePresetWindow = nil
selectedNewPresetRadio = nil

local var_0_0 = false

wheelPanel = nil
centerReferencePoint = nil

if not SkillwheelStringsLibrary then
	SkillwheelStringsLibrary = {}
end

function init()
	wheelWindow = g_ui.displayUI("wheel")
	mainPanel = wheelWindow:getChildById("mainPanel")
	wheelOfDestinyWindow = g_ui.loadUI("styles/wheelMenu", mainPanel)

	wheelOfDestinyWindow:hide()

	gemAtelierWindow = g_ui.loadUI("styles/gemMenu", mainPanel)

	gemAtelierWindow:hide()

	fragmentWindow = g_ui.loadUI("styles/fragmentMenu", mainPanel)

	fragmentWindow:hide()

	newPresetWindow = g_ui.displayUI("styles/newPreset")

	newPresetWindow:hide()

	renamePresetWindow = g_ui.displayUI("styles/renamePreset")

	renamePresetWindow:hide()
	loadConfigJson()

	selectedNewPresetRadio = UIRadioGroup.create()

	selectedNewPresetRadio:addWidget(newPresetWindow.contentPanel.useEmpty)
	selectedNewPresetRadio:addWidget(newPresetWindow.contentPanel.copyPreset)
	selectedNewPresetRadio:addWidget(newPresetWindow.contentPanel.import)
	selectedNewPresetRadio:selectWidget(newPresetWindow.contentPanel.import)

	selectedNewPresetRadio.onSelectionChange = WheelOfDestiny.onNewPresetSelectionChange

	local var_1_0 = wheelOfDestinyWindow:recursiveGetChildById("addOne")
	local var_1_1 = wheelOfDestinyWindow:recursiveGetChildById("rmvOne")

	g_mouse.bindAutoPress(var_1_0, function()
		onAddOne()
	end, 500, nil)
	g_mouse.bindAutoPress(var_1_1, function()
		onRmvOne()
	end, 500, nil)
	loadMenu("wheelMenu")
	toggleTabBarButtons("informationButton")
	hide()
	connect(g_game, {
		onGameEnd = onGameEnd,
		onGameStart = WheelOfDestiny.loadWheelPresets,
		onDestinyWheel = WheelOfDestiny.onDestinyWheel,
		onUnlockGem = GemAtelier.onUnlockGem,
		onResourceBalance = onResourceBalance
	})
end

function terminate()
	disconnect(g_game, {
		onGameEnd = onGameEnd,
		onGameStart = WheelOfDestiny.loadWheelPresets,
		onDestinyWheel = WheelOfDestiny.onDestinyWheel,
		onUnlockGem = GemAtelier.onUnlockGem,
		onResourceBalance = onResourceBalance
	})

	if wheelWindow then
		wheelWindow:destroy()

		wheelWindow = nil
	end
end

function toggle()
	if wheelWindow:isVisible() then
		wheelWindow:hide()
		g_client.setInputLockWidget(nil)
	else
		wheelWindow:focus()
		loadMenu("wheelMenu")

		if gemAtelierWindow:isVisible() then
			gemAtelierWindow:hide()
		end

		if fragmentWindow:isVisible() then
			fragmentWindow:hide()
		end

		g_game.sendOpenDestinyWheel(g_game.getLocalPlayer():getId())
		wheelWindow:recursiveGetChildById("tabContent"):setVisible(false)
		WheelOfDestiny.onRemoveClick()
	end
end

function hide()
	g_client.setInputLockWidget(nil)
	wheelWindow:hide()
end

function onGameEnd()
	hide()
	WheelOfDestiny.saveWheelPresets()
	newPresetWindow:hide()
	renamePresetWindow:hide()

	if exportCodeWindow then
		exportCodeWindow:destroy()

		exportCodeWindow = nil
	end

	if exportCodeWindow then
		exportCodeWindow:destroy()

		exportCodeWindow = nil
	end

	if checkSavePresetWindow then
		checkSavePresetWindow:destroy()

		checkSavePresetWindow = nil
	end

	WheelOfDestiny.currentPreset = {}

	g_ui.setInputLockWidget(nil)
end

function show()
	g_game.requestResource(ResourceBank)
	g_game.requestResource(ResourceInventary)
	g_game.requestResource(ResourceWheelPoints)
	g_game.requestResource(ResourceLesserGem)
	g_game.requestResource(ResourceRegularGem)
	g_game.requestResource(ResourceGreaterGem)
	g_game.sendOpenDestinyWheel(g_game.getLocalPlayer():getId())
end

function onWheelClick(arg_9_0)
	WheelOfDestiny.onWheelClick(arg_9_0)
end

function loadMenu(arg_10_0)
	if wheelOfDestinyWindow:isVisible() then
		wheelOfDestinyWindow:hide()
	end

	if gemAtelierWindow:isVisible() then
		gemAtelierWindow:hide()
	end

	if newPresetWindow:isVisible() then
		newPresetWindow:hide()
	end

	if fragmentWindow:isVisible() then
		fragmentWindow:hide()
	end

	wheelMenuButton = wheelWindow.optionsTabBar:getChildById("wheelMenu")
	gemMenuButton = wheelWindow.optionsTabBar:getChildById("gemMenu")
	fragmentMenuButton = wheelWindow.optionsTabBar:getChildById("fragmentMenu")

	if arg_10_0 == "wheelMenu" then
		gemAtelierWindow:hide()
		fragmentWindow:hide()

		wheelPanel = wheelOfDestinyWindow:getChildById("wheelPanel")
		wheelPanel.onMouseMove = WheelOfDestiny.onMouseMove
		centerReferencePoint = wheelOfDestinyWindow:recursiveGetChildById("centerReferencePoint")

		wheelMenuButton:setChecked(true)
		gemMenuButton:setChecked(false)
		fragmentMenuButton:setChecked(false)

		local var_10_0 = wheelWindow.mainPanel.wheelMenu.info.presetTabBar:getChildById("informationButton")
		local var_10_1 = wheelWindow.mainPanel.wheelMenu.info.presetTabBar:getChildById("managePresetsButton")
		local var_10_2 = wheelWindow.mainPanel.wheelMenu.dedicationPerks:getChildById("summaryButton")
		local var_10_3 = wheelWindow.mainPanel.wheelMenu.summary:getChildById("summaryButton")

		function var_10_0.onClick()
			toggleTabBarButtons("informationButton")
		end

		function var_10_1.onClick()
			toggleTabBarButtons("managePresetsButton")
			WheelOfDestiny.configurePresets()
		end

		function var_10_2.onClick()
			toggleSummary()
		end

		function var_10_3.onClick()
			toggleSummary()
		end

		toggleTabBarButtons("informationButton")

		if WheelOfDestiny.lastSelectedGemVessel and WheelOfDestiny.lastSelectedGemVessel:isVisible() then
			local var_10_4 = WheelOfDestiny.lastSelectedGemVessel:getId():gsub("selectVessel", "")

			WheelOfDestiny.onGemVesselClick(tonumber(var_10_4))
		end

		Workshop.createFragments()
		wheelOfDestinyWindow:show(true)
	elseif arg_10_0 == "gemMenu" then
		Workshop.createFragments()
		GemAtelier.resetFields()
		GemAtelier.showGems(true)
		gemAtelierWindow:show(true)
		wheelMenuButton:setChecked(false)
		fragmentMenuButton:setChecked(false)
		gemMenuButton:setChecked(true)
	elseif arg_10_0 == "fragmentMenu" then
		Workshop.createFragments()
		Workshop.showFragmentList(true)
		fragmentWindow:show(true)
		wheelMenuButton:setChecked(false)
		gemMenuButton:setChecked(false)
		fragmentMenuButton:setChecked(true)
	end
end

function toggleSummary()
	var_0_0 = not var_0_0

	local var_15_0 = wheelWindow.mainPanel.wheelMenu:getChildById("summary")
	local var_15_1 = wheelWindow.mainPanel.wheelMenu:getChildById("dedicationPerks")
	local var_15_2 = wheelWindow.mainPanel.wheelMenu:getChildById("convictionPerks")
	local var_15_3 = wheelWindow.mainPanel.wheelMenu:getChildById("vessels")
	local var_15_4 = wheelWindow.mainPanel.wheelMenu:getChildById("revelationPerks")

	var_15_0:setVisible(var_0_0)
	var_15_1:setVisible(not var_0_0)
	var_15_2:setVisible(not var_0_0)
	var_15_3:setVisible(not var_0_0)
	var_15_4:setVisible(not var_0_0)
	WheelOfDestiny.configureSummary()
end

function toggleTabBarButtons(arg_16_0)
	local var_16_0 = wheelWindow.mainPanel.wheelMenu.info.presetTabBar:getChildById("informationButton")
	local var_16_1 = wheelWindow.mainPanel.wheelMenu.info.presetTabBar:getChildById("managePresetsButton")
	local var_16_2 = wheelWindow.mainPanel.wheelMenu.info.tabContent

	if arg_16_0 == "informationButton" then
		var_16_0:setSize(tosize("174 34"))
		var_16_0:setImageSource("/images/game/destiny_wheel/informationSelection")
		var_16_0:setImageClip(torect("0 0 174 34"))
		var_16_1:setSize(tosize("34 34"))
		var_16_1:setImageSource("/images/game/destiny_wheel/small_manage_button")
		var_16_1:setImageClip(torect("0 0 34 34"))
		var_16_2.manage:setVisible(false)
		var_16_2.information:setVisible(true)
	elseif arg_16_0 == "managePresetsButton" then
		var_16_0:setSize(tosize("34 34"))
		var_16_0:setImageSource("/images/game/destiny_wheel/small_information_button")
		var_16_0:setImageClip(torect("0 0 34 34"))
		var_16_1:setSize(tosize("174 34"))
		var_16_1:setImageSource("/images/game/destiny_wheel/manageSelect")
		var_16_1:setImageClip(torect("0 0 174 34"))
		var_16_2.information:setVisible(false)
		var_16_2.manage:setVisible(true)
	end
end

-- Botao de presets da barra inferior (hotCopy). No RubinOT ele veio stub
-- ("toDo Preset"); aqui abre o gerenciador de presets do wheelMenu — o mesmo
-- tab do managePresetsButton, que o wheelclass desabilita fora do templo
-- (changeState ~= 1), entao o clique respeita esse gate.
function onManagePresetsClick()
	local var_mp_0 = wheelWindow.mainPanel.wheelMenu.info.presetTabBar:getChildById("managePresetsButton")

	if not var_mp_0 or not var_mp_0:isEnabled() then
		return
	end

	loadMenu("wheelMenu")
	toggleTabBarButtons("managePresetsButton")
	WheelOfDestiny.configurePresets()
end

function onResourceBalance()
	if not wheelWindow:isVisible() then
		return true
	end

	local var_17_0 = g_game.getLocalPlayer()
	local var_17_1 = var_17_0:getResourceValue(ResourceBank)
	local var_17_2 = var_17_0:getResourceValue(ResourceInventary)
	local var_17_3 = var_17_0:getResourceValue(ResourceLesserFragment)
	local var_17_4 = var_17_0:getResourceValue(ResourceGreaterFragment)
	local var_17_5 = var_17_1 + var_17_2

	wheelWindow.moneyPanel.gold:setText(formatMoney(var_17_5, ","))
	wheelWindow.lesserFragmentPanel.gold:setText(var_17_3)
	wheelWindow.greaterFragmentPanel.gold:setText(var_17_4)
end

function loadConfigJson()
	local var_18_0 = "/json/SkillwheelStringsJsonLibrary.json"

	if g_resources.fileExists(var_18_0) then
		local var_18_1, var_18_2 = pcall(function()
			return json.decode(g_resources.readFileContents(var_18_0))
		end)

		if not var_18_1 then
			return g_logger.error("Error while reading characterdata file. Details: " .. var_18_2)
		end

		SkillwheelStringsLibrary = var_18_2
	end
end
