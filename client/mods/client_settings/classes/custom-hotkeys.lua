CustomHotkeys = {}
CustomHotkeys.__index = CustomHotkeys

local var_0_0
local var_0_1 = {
	UseOnYourself = {
		text = "(use object on yourself)",
		color = "#b0ffb0"
	},
	UseOnTarget = {
		text = "(use object on target)",
		color = "#ffb0b0"
	},
	SelectUseTarget = {
		text = "use object with crosshair",
		color = "#c87d7d"
	},
	Equip = {
		text = "(equip/unequip object)",
		color = "#bfbf00"
	},
	Use = {
		text = "(use object)",
		color = "#b0b0ff"
	},
	SmartCast = {
		text = "(use object on cursor position)",
		color = "#e788fb"
	}
}

function CustomHotkeys.createList(arg_1_0)
	if arg_1_0 == nil then
		arg_1_0 = false
	end

	local var_1_0 = loadedWindows.customHotkeys
	local var_1_1 = var_1_0:recursiveGetChildById("hotkeyList")

	for iter_1_0, iter_1_1 in pairs(var_1_1:getChildren()) do
		if iter_1_1.hotkey and #iter_1_1.hotkey > 0 then
			g_keyboard.unbindKeyPress(iter_1_1.hotkey, nil)
			g_keyboard.unbindKeyDown(iter_1_1.hotkey, nil)
		end

		iter_1_1:destroy()
	end

	local var_1_2 = var_1_0:recursiveGetChildById("chatOnCheckBox"):isChecked() and "chatOn" or "chatOff"

	if arg_1_0 then
		var_1_2 = Options.isChatOnEnabled and "chatOn" or "chatOff"
	end

	local var_1_3 = var_1_0:recursiveGetChildById("profile")
	local var_1_4 = Options.getCustomHotkeys(var_1_2, var_1_3:getCurrentOption().text)

	if not var_1_0:isVisible() then
		var_1_4 = Options.getCustomHotkeys(var_1_2, Options.currentHotkeySetName)
	end

	var_1_1:destroyChildren()

	for iter_1_2, iter_1_3 in pairs(var_1_4) do
		local var_1_5 = g_ui.createWidget("CustomHotkeyFlat", var_1_1)

		var_1_5.isSpell = false
		var_1_5.isItem = iter_1_3.actionsetting.useObject ~= nil
		var_1_5.isText = false
		var_1_5.hotkey = iter_1_3.keysequence
		var_1_5.secondaryHotkey = iter_1_3.secondarySequence or ""

		local var_1_6 = iter_1_3.actionsetting.chatText

		if var_1_6 then
			local var_1_7, var_1_8 = Spells.getSpellDataByParamWords(var_1_6:lower())

			if var_1_7 then
				var_1_5.isSpell = true
			else
				var_1_5.isText = true
			end
		end

		function var_1_5.actionEdit.onClick()
			local var_2_0 = g_ui.createWidget("PopupMenu")

			var_2_0:setGameMenu(true)
			var_2_0:addOption(var_1_5.isSpell and tr("Edit Spell") or tr("Assign Spell"), function()
				CustomHotkeys.assignSpell(var_1_5)
			end)

			if var_1_5.item:getItemId() > 100 then
				var_2_0:addOption(tr("Edit Object"), function()
					CustomHotkeys.assignItem(var_1_5, var_1_5.item:getItemId())
				end)
			else
				var_2_0:addOption(tr("Assign Object"), function()
					CustomHotkeys.assignItemEvent(var_1_5)
				end)
			end

			var_2_0:addOption(var_1_5.isText and tr("Edit Text") or tr("Assign Text"), function()
				CustomHotkeys.assignText(var_1_5)
			end)
			var_2_0:addSeparator()
			var_2_0:addOption(tr("Clear Action"), function()
				clearCustomHotkey(var_1_5)
			end)
			var_2_0:display(mousePos)
		end

		function var_1_5.primaryEdit.onClick()
			CustomHotkeys.onAssignHotkey(var_1_5)
		end

		function var_1_5.secondaryEdit.onClick()
			CustomHotkeys.onAssignHotkey(var_1_5, true)
		end

		if var_1_5.isItem then
			local var_1_9 = var_0_1[iter_1_3.actionsetting.useType]

			var_1_5.item:setItemId(iter_1_3.actionsetting.useObject)
			var_1_5.item:setVisible(true)
			var_1_5.action:setText(var_1_9.text)
			var_1_5.action:setColor(var_1_9.color)

			if #var_1_5.hotkey > 0 then
				g_keyboard.setComboLabel(var_1_5.primary, var_1_5.hotkey)
				var_1_5.primary:setColor(var_1_9.color)
			end

			var_1_5.upgradeTier = iter_1_3.actionsetting.upgradeTier
			var_1_5.smartMode = iter_1_3.actionsetting.useEquipSmartMode
			var_1_5.actionType = iter_1_3.actionsetting.useType
		else
			var_1_5.action:setText(var_1_6)
			var_1_5.action:setMarginLeft(-15)

			var_1_5.words = var_1_6
			var_1_5.sendAutomatic = iter_1_3.actionsetting.sendAutomatically

			if #var_1_5.hotkey > 0 then
				g_keyboard.setComboLabel(var_1_5.primary, var_1_5.hotkey)
			end

			if var_1_5.secondaryHotkey and #var_1_5.secondaryHotkey > 0 then
				g_keyboard.setComboLabel(var_1_5.secondary, var_1_5.secondaryHotkey)
			end
		end

		local var_1_10 = iter_1_2 % 2 == 0 and "#484848" or "#414141"

		var_1_5:setBackgroundColor(var_1_10)

		var_1_5.background = var_1_10

		if #var_1_5.hotkey > 0 then
			g_keyboard.bindKeyPress(var_1_5.hotkey, function()
				onExecuteAction(var_1_5)
			end, gameRootPanel)
			g_keyboard.bindKeyDown(var_1_5.hotkey, function()
				onExecuteAction(var_1_5)
			end, gameRootPanel)
		end

		if var_1_5.secondaryHotkey and #var_1_5.secondaryHotkey > 0 then
			g_keyboard.bindKeyPress(var_1_5.secondaryHotkey, function()
				onExecuteAction(var_1_5)
			end, gameRootPanel)
			g_keyboard.bindKeyDown(var_1_5.secondaryHotkey, function()
				onExecuteAction(var_1_5)
			end, gameRootPanel)
		end
	end

	local var_1_11 = var_1_1:getFirstChild()

	if var_1_11 then
		var_1_11:focus()
	end

	var_1_1.onChildFocusChange = CustomHotkeys.onCustomHotkeyFocus

	var_1_1:orderChildrenByText("primary")
end

function CustomHotkeys.assignSpell(arg_14_0)
	local var_14_0 = UIRadioGroup.create()

	window = g_ui.createWidget("SpellMainWindow", rootWidget)

	window:show(true)
	window:raise()
	window:focus()
	optionsWindow:hide()
	g_client.setInputLockWidget(nil)
	g_client.setInputLockWidget(window)
	window:setText("Assign Spell")

	local var_14_1 = modules.gamelib.SpellInfo.Default
	local var_14_2 = g_game.getLocalPlayer()

	for iter_14_0, iter_14_1 in pairs(var_14_1) do
		if not var_14_2 then
			break
		end

		if not table.contains(iter_14_1.vocations, translateVocation(var_14_2:getVocation())) then
			-- block empty
		else
			local var_14_3 = g_ui.createWidget("SpellPreview", window.contentPanel.spellList)
			local var_14_4 = SpellIcons[iter_14_1.icon][1]

			var_14_0:addWidget(var_14_3)
			var_14_3:setId(iter_14_1.id)
			var_14_3:setText(iter_14_0 .. "\n" .. iter_14_1.words)

			var_14_3.voc = iter_14_1.vocations
			var_14_3.param = iter_14_1.parameter
			var_14_3.source = SpelllistSettings.Default.iconsFolder
			var_14_3.clip = Spells.getImageClipNormal(var_14_4, "Default")

			var_14_3.image:setImageSource(var_14_3.source)
			var_14_3.image:setImageClip(var_14_3.clip)

			if iter_14_1.level then
				var_14_3.levelLabel:setVisible(true)
				var_14_3.levelLabel:setText(string.format("Level: %d", iter_14_1.level))

				if var_14_2:getLevel() < iter_14_1.level then
					var_14_3.image.gray:setVisible(true)
				end
			end

			local var_14_5 = Spells.getPrimaryGroup(iter_14_1)

			if var_14_5 ~= -1 then
				local var_14_6 = 1

				if var_14_5 == 2 then
					var_14_6 = 23 * (var_14_5 - 1)
				elseif var_14_5 == 3 then
					var_14_6 = 23 * (var_14_5 - 1) - 1
				end

				var_14_3.imageGroup:setImageClip(var_14_6 .. " 25 20 20")
				var_14_3.imageGroup:setVisible(true)
			end
		end
	end

	local var_14_7 = window.contentPanel.spellList:getChildren()

	table.sort(var_14_7, function(arg_15_0, arg_15_1)
		return arg_15_0:getText() < arg_15_1:getText()
	end)

	for iter_14_2, iter_14_3 in ipairs(var_14_7) do
		window.contentPanel.spellList:moveChildToIndex(iter_14_3, iter_14_2)
	end

	function var_14_0.onSelectionChange(arg_16_0, arg_16_1)
		if arg_16_1 then
			window.contentPanel.preview:setText(arg_16_1:getText())
			window.contentPanel.preview.image:setImageSource(arg_16_1.source)
			window.contentPanel.preview.image:setImageClip(arg_16_1.clip)
			window.contentPanel.paramLabel:setOn(arg_16_1.param)
			window.contentPanel.paramText:setEnabled(arg_16_1.param)
			window.contentPanel.paramText:clearText()

			if arg_16_1:getText():lower():find("levitate") then
				window.contentPanel.paramText:setText("up|down")
			end

			window.contentPanel.spellList:ensureChildVisible(arg_16_0)
		end
	end

	if window.contentPanel.spellList:getChildren() then
		var_14_0:selectWidget(window.contentPanel.spellList:getChildren()[1])
	end

	local function var_14_8(arg_17_0)
		local var_17_0 = var_14_0:getSelectedWidget()

		if not var_17_0 then
			return
		end

		local var_17_1 = selectedWindow:recursiveGetChildById("chatOnCheckBox"):isChecked()
		local var_17_2 = string.match(var_17_0:getText(), "\n(.*)")
		local var_17_3 = window.contentPanel.paramText:getText()
		local var_17_4 = var_17_2 .. " " .. var_17_3

		if string.find(var_17_4, "utevo res ina") then
			var_17_2 = "utevo res ina"
			var_17_3 = string.gsub(var_17_3, "ina ", "")
		end

		if var_17_3:lower():find("up|down") then
			window.contentPanel.paramText:setText("")
		end

		if not string.empty(var_17_3) then
			var_17_2 = var_17_2 .. " \"" .. var_17_3:gsub("\"", "") .. "\""
		end

		local var_17_5 = arg_14_0 and arg_14_0.action:getText() or ""
		local var_17_6 = arg_14_0 and arg_14_0.hotkey or ""

		if var_0_0 ~= nil then
			if arg_14_0 then
				Options.removeCustomHotkey(arg_14_0, var_17_1)
			end

			Options.createOrUpdateCustomText(var_17_2, var_0_0.action:getText(), true, var_17_6, var_17_1)
			CustomHotkeys.assignSpellButton(var_0_0, var_17_2)
		elseif arg_14_0 ~= nil then
			Options.removeCustomHotkey(arg_14_0, var_17_1)
			Options.createOrUpdateCustomText(var_17_2, arg_14_0.action:getText(), true, var_17_6, var_17_1)
			CustomHotkeys.assignSpellButton(arg_14_0, var_17_2)
		else
			Options.createOrUpdateCustomText(var_17_2, var_17_5, true, var_17_6, var_17_1)

			var_0_0 = CustomHotkeys.assignSpellButton(nil, var_17_2)
		end

		if arg_17_0 then
			var_0_0 = nil

			window:destroy()
			optionsWindow:show(true)
			g_client.setInputLockWidget(optionsWindow)
		end
	end

	local function var_14_9()
		var_0_0 = nil

		window:destroy()
		optionsWindow:show(true)
		g_client.setInputLockWidget(optionsWindow)
	end

	function window.contentPanel.buttonOk.onClick()
		var_14_8(true)
	end

	function window.contentPanel.buttonApply.onClick()
		var_14_8(false)
	end

	window.contentPanel.buttonClose.onClick = var_14_9

	function window.contentPanel.onEnter()
		var_14_8(true)
	end

	window.onEscape = var_14_9
end

function CustomHotkeys.assignSpellButton(arg_22_0, arg_22_1)
	local var_22_0 = loadedWindows.customHotkeys:recursiveGetChildById("hotkeyList")
	local var_22_1 = arg_22_0 ~= nil and arg_22_0 or g_ui.createWidget("CustomHotkeyFlat", var_22_0)

	var_22_1.isSpell = true
	var_22_1.isItem = false
	var_22_1.isText = false

	var_22_1.action:setText(arg_22_1)

	var_22_1.words = arg_22_1

	var_22_1.action:setMarginLeft(-15)
	var_22_1.item:setItemId(0)
	var_22_1.item:setVisible(false)
	var_22_1.action:setColor("#dfdfdf")

	function var_22_1.actionEdit.onClick()
		local var_23_0 = g_ui.createWidget("PopupMenu")

		var_23_0:setGameMenu(true)
		var_23_0:addOption(var_22_1.isSpell and tr("Edit Spell") or tr("Assign Spell"), function()
			CustomHotkeys.assignSpell(var_22_1)
		end)

		if var_22_1.item:getItemId() > 100 then
			var_23_0:addOption(tr("Edit Object"), function()
				CustomHotkeys.assignItem(var_22_1, var_22_1.item:getItemId())
			end)
		else
			var_23_0:addOption(tr("Assign Object"), function()
				CustomHotkeys.assignItemEvent(var_22_1)
			end)
		end

		var_23_0:addOption(var_22_1.isText and tr("Edit Text") or tr("Assign Text"), function()
			CustomHotkeys.assignText(var_22_1)
		end)
		var_23_0:addSeparator()
		var_23_0:addOption(tr("Clear Action"), function()
			clearCustomHotkey(var_22_1)
		end)
		var_23_0:display(g_window.getMousePosition())
	end

	function var_22_1.primaryEdit.onClick()
		CustomHotkeys.onAssignHotkey(var_22_1)
	end

	function var_22_1.secondaryEdit.onClick()
		CustomHotkeys.onAssignHotkey(var_22_1, true)
	end

	local var_22_2 = var_22_0:getChildCount() % 2 == 0 and "#484848" or "#414141"

	var_22_1:setBackgroundColor(var_22_2)

	var_22_1.background = var_22_2

	return var_22_1
end

function CustomHotkeys.assignItemEvent(arg_31_0)
	optionsWindow:hide()
	g_client.setInputLockWidget(nil)
	g_mouse.updateGrabber(mouseGrabberSetting, "target")
	mouseGrabberSetting:grabMouse()
	g_mouse.pushCursor("target")

	function mouseGrabberSetting.onMouseRelease(arg_32_0, arg_32_1, arg_32_2)
		CustomHotkeys.onAssignItem(arg_32_0, arg_32_1, arg_32_2, arg_31_0)
	end
end

function CustomHotkeys.onAssignItem(arg_33_0, arg_33_1, arg_33_2, arg_33_3)
	g_mouse.updateGrabber(mouseGrabberSetting, "target")
	mouseGrabberSetting:ungrabMouse()
	g_mouse.popCursor("target")

	mouseGrabberSetting.onMouseRelease = onChooseItemMouseRelease

	local var_33_0 = m_interface.getRootPanel():recursiveGetChildByPos(arg_33_1, false)

	if not var_33_0 then
		optionsWindow:show(true)
		g_client.setInputLockWidget(optionsWindow)

		return true
	end

	local var_33_1 = 0
	local var_33_2 = 0

	if var_33_0:getClassName() == "UIItem" and not var_33_0:isVirtual() and var_33_0:getItem() then
		var_33_1 = var_33_0:getItem():getId()
		var_33_2 = var_33_0:getItem():getTier()
	elseif var_33_0:getClassName() == "UIGameMap" then
		local var_33_3 = var_33_0:getTile(arg_33_1)

		if var_33_3 then
			var_33_1 = var_33_3:getTopUseThing():getId()
		end
	end

	local var_33_4 = g_things.getThingType(var_33_1)

	if not var_33_4 or not var_33_4:isPickupable() then
		modules.game_textmessage.displayFailureMessage(tr("Invalid object!"))
		optionsWindow:show(true)
		g_client.setInputLockWidget(optionsWindow)

		return true
	end

	CustomHotkeys.assignItem(arg_33_3, var_33_1, var_33_2)
end

function CustomHotkeys.assignItem(arg_34_0, arg_34_1, arg_34_2)
	local var_34_0 = UIRadioGroup.create()
	local var_34_1

	if window then
		window:destroy()
	end

	window = g_ui.createWidget("CustomObjectWindow", rootWidget)

	window:show(true)
	window:raise()
	window:focus()
	window:setText("Assign Object")

	function window.contentPanel.select.onClick()
		window:destroy()
		CustomHotkeys.assignItemEvent(arg_34_0)
	end

	optionsWindow:hide()
	g_client.setInputLockWidget(window)

	local var_34_2 = false

	if arg_34_0 and arg_34_0.item:getItemId() > 0 and arg_34_0.item:getItemId() ~= arg_34_1 then
		local var_34_3 = true
	end

	window.contentPanel.item:setItemId(arg_34_1)

	var_34_1 = var_34_1 or window.contentPanel.item:getItem()

	if window.contentPanel.item:getItem() then
		window.contentPanel.item:getItem():setTier(arg_34_2)
	end

	window.contentPanel.checks.smart:setVisible(false)

	if var_34_1:getClothSlot() > 0 and (var_34_1:hasExpireStop() or modules.game_actionbar.getSmartCast(var_34_1:getId())) then
		window.contentPanel.checks.smart:setVisible(true)

		if arg_34_0 and arg_34_0.smartMode and arg_34_0.smartMode == true then
			window.contentPanel.checks.smart:setChecked(true)
		end
	end

	for iter_34_0, iter_34_1 in ipairs(window.contentPanel.checks:getChildren()) do
		if iter_34_0 == 6 then
			-- block empty
		else
			var_34_0:addWidget(iter_34_1)
			iter_34_1:setEnabled(false)

			if iter_34_0 <= 4 and var_34_1:isMultiUse() then
				iter_34_1:setEnabled(true)

				if not var_34_0:getSelectedWidget() then
					var_34_0:selectWidget(iter_34_1)
				end
			end

			if iter_34_0 == 5 and var_34_1:getClothSlot() > 0 or iter_34_0 == 5 and var_34_1:getClothSlot() == 0 and (var_34_1:getClassification() > 0 or var_34_1:isAmmo() or modules.game_actionbar.getSmartCast(var_34_1:getId())) then
				iter_34_1:setEnabled(true)

				if not var_34_0:getSelectedWidget() then
					var_34_0:selectWidget(iter_34_1)
				end
			end

			if iter_34_0 == 7 and var_34_1:isUsable() and not var_34_1:isMultiUse() then
				iter_34_1:setEnabled(true)

				if not var_34_0:getSelectedWidget() then
					var_34_0:selectWidget(iter_34_1)
				end
			end

			function iter_34_1.onCheckChange(arg_36_0)
				if arg_36_0:getId() == "Equip" and not window.contentPanel.checks.smart:isEnabled() then
					window.contentPanel.checks.smart:setEnabled(true)
				elseif arg_36_0:getId() ~= "Equip" and window.contentPanel.checks.smart:isEnabled() then
					window.contentPanel.checks.smart:setChecked(false)
					window.contentPanel.checks.smart:setEnabled(false)
				end
			end
		end
	end

	if arg_34_0 then
		local var_34_4 = var_34_0:getWidgetById(arg_34_0.actionType)

		if var_34_4 and var_34_4:isEnabled() then
			var_34_0:selectWidget(var_34_4)
		end
	end

	window.contentPanel.buttonOk:setEnabled(var_34_1 and var_34_1:getId() > 100)
	window.contentPanel.buttonApply:setEnabled(var_34_1 and var_34_1:getId() > 100)

	arg_34_2 = arg_34_2 or arg_34_0.upgradeTier or arg_34_2

	window.contentPanel.tier:setVisible(arg_34_2 and arg_34_2 > 0 or false)

	if arg_34_2 and arg_34_2 > 1 then
		window.contentPanel.tier:setImageClip(18 * (arg_34_2 - 1) .. " 0 18 16")
	end

	local function var_34_5(arg_37_0)
		local var_37_0 = var_34_0:getSelectedWidget()

		if not var_37_0 then
			return
		end

		local var_37_1 = var_37_0:getId()
		local var_37_2 = selectedWindow:recursiveGetChildById("chatOnCheckBox"):isChecked()

		if var_34_1:getClassification() == 0 then
			arg_34_2 = nil
		end

		local var_37_3

		if window.contentPanel.checks.smart:isVisible() then
			var_37_3 = window.contentPanel.checks.smart:isChecked()
		end

		if arg_34_0 then
			Options.removeCustomHotkey(arg_34_0, var_37_2)
		end

		if var_0_0 ~= nil then
			Options.createOrUpdateCustomAction(arg_34_1, var_0_0.item:getItemId(), var_37_1, arg_34_2, var_37_3, "", var_37_2)
			CustomHotkeys.assignItemButton(var_0_0, arg_34_1, arg_34_2, var_37_3, var_37_1)
		elseif arg_34_0 and arg_34_0.item then
			Options.createOrUpdateCustomAction(arg_34_1, arg_34_0.item:getItemId(), var_37_1, arg_34_2, var_37_3, "", var_37_2)
			CustomHotkeys.assignItemButton(arg_34_0, arg_34_1, arg_34_2, var_37_3, var_37_1)
		else
			local var_37_4 = arg_34_0 and arg_34_0.item and arg_34_0.item:getItemId() or 0

			Options.createOrUpdateCustomAction(arg_34_1, var_37_4, var_37_1, arg_34_2, var_37_3, "", var_37_2)

			var_0_0 = CustomHotkeys.assignItemButton(nil, arg_34_1, arg_34_2, var_37_3, var_37_1)
		end

		if arg_37_0 then
			var_0_0 = nil

			window:destroy()
			var_34_0:destroy()
			optionsWindow:show(true)
			g_client.setInputLockWidget(optionsWindow)
		end
	end

	local function var_34_6()
		var_0_0 = nil

		window:destroy()
		var_34_0:destroy()
		optionsWindow:show(true)
		g_client.setInputLockWidget(optionsWindow)
	end

	function window.contentPanel.buttonOk.onClick()
		var_34_5(true)
	end

	function window.contentPanel.onEnter()
		var_34_5(true)
	end

	function window.contentPanel.buttonApply.onClick()
		var_34_5(false)
	end

	function window.contentPanel.buttonClose.onClick()
		var_34_6()
	end

	function window.onEscape()
		var_34_6()
	end
end

function CustomHotkeys.assignItemButton(arg_44_0, arg_44_1, arg_44_2, arg_44_3, arg_44_4)
	local var_44_0 = loadedWindows.customHotkeys:recursiveGetChildById("hotkeyList")
	local var_44_1 = arg_44_0 ~= nil and arg_44_0 or g_ui.createWidget("CustomHotkeyFlat", var_44_0)

	var_44_1.isSpell = false
	var_44_1.isItem = true
	var_44_1.isText = false

	local var_44_2 = var_0_1[arg_44_4]

	var_44_1.item:setItemId(arg_44_1)
	var_44_1.item:setVisible(true)
	var_44_1.action:setText(var_44_2.text)
	var_44_1.action:setColor(var_44_2.color)

	var_44_1.upgradeTier = arg_44_2
	var_44_1.smartMode = arg_44_3
	var_44_1.actionType = arg_44_4

	var_44_1.action:setMarginLeft(3)

	function var_44_1.actionEdit.onClick()
		local var_45_0 = g_ui.createWidget("PopupMenu")

		var_45_0:setGameMenu(true)
		var_45_0:addOption(var_44_1.isSpell and tr("Edit Spell") or tr("Assign Spell"), function()
			CustomHotkeys.assignSpell(var_44_1)
		end)

		if var_44_1.item:getItemId() > 100 then
			var_45_0:addOption(tr("Edit Object"), function()
				CustomHotkeys.assignItem(var_44_1, var_44_1.item:getItemId())
			end)
		else
			var_45_0:addOption(tr("Assign Object"), function()
				CustomHotkeys.assignItemEvent(var_44_1)
			end)
		end

		var_45_0:addOption(var_44_1.isText and tr("Edit Text") or tr("Assign Text"), function()
			CustomHotkeys.assignText(var_44_1)
		end)
		var_45_0:addSeparator()
		var_45_0:addOption(tr("Clear Action"), function()
			clearCustomHotkey(var_44_1)
		end)
		var_45_0:display(g_window.getMousePosition())
	end

	function var_44_1.primaryEdit.onClick()
		CustomHotkeys.onAssignHotkey(var_44_1)
	end

	function var_44_1.secondaryEdit.onClick()
		CustomHotkeys.onAssignHotkey(var_44_1, true)
	end

	local var_44_3 = var_44_0:getChildCount() % 2 == 0 and "#484848" or "#414141"

	var_44_1:setBackgroundColor(var_44_3)

	var_44_1.background = var_44_3

	return var_44_1
end

function CustomHotkeys.assignText(arg_53_0)
	optionsWindow:hide()

	window = g_ui.createWidget("CustomTextWindow", rootWidget)

	window:show(true)
	window:raise()
	window:focus()
	g_client.setInputLockWidget(window)
	window:setText("Assign Text")
	window.contentPanel.buttonOk:setEnabled(false)
	window.contentPanel.buttonApply:setEnabled(false)

	function window.contentPanel.text.onTextChange(arg_54_0, arg_54_1)
		window.contentPanel.buttonOk:setEnabled(arg_54_1:len() > 0)
		window.contentPanel.buttonApply:setEnabled(arg_54_1:len() > 0)
	end

	local var_53_0 = arg_53_0 and arg_53_0.action:getText() or ""

	if arg_53_0 and arg_53_0.isItem then
		var_53_0 = ""
	end

	window.contentPanel.checkPanel.tick:setChecked(true)
	window.contentPanel.text:setText(var_53_0)
	window.contentPanel.text:setCursorPos(#var_53_0)

	if #window.contentPanel.text:getText() > 0 then
		window.contentPanel.checkPanel.tick:setChecked(true)
	end

	local function var_53_1(arg_55_0)
		local var_55_0 = window.contentPanel.checkPanel.tick:isChecked()
		local var_55_1 = window.contentPanel.text:getText()
		local var_55_2 = Spells.getSpellFormatedName(var_55_1)
		local var_55_3 = selectedWindow:recursiveGetChildById("chatOnCheckBox"):isChecked()
		local var_55_4 = arg_53_0 and arg_53_0.action:getText() or ""
		local var_55_5 = arg_53_0 and arg_53_0.hotkey or ""

		if var_0_0 ~= nil then
			if arg_53_0 then
				Options.removeCustomHotkey(arg_53_0, var_55_3)
			end

			CustomHotkeys.assignTextButton(var_0_0, var_55_2, var_55_0)
			Options.createOrUpdateCustomText(var_55_2, var_55_4, var_55_0, var_55_5, var_55_3)
		elseif arg_53_0 and #arg_53_0.action:getText() > 0 then
			Options.removeCustomHotkey(arg_53_0, var_55_3)
			CustomHotkeys.assignTextButton(arg_53_0, var_55_2, var_55_0)
			Options.createOrUpdateCustomText(var_55_2, var_55_4, var_55_0, var_55_5, var_55_3)
		else
			Options.createOrUpdateCustomText(var_55_2, var_55_4, var_55_0, var_55_5, var_55_3)

			var_0_0 = CustomHotkeys.assignTextButton(arg_53_0, var_55_2, var_55_0)
		end

		if arg_55_0 then
			var_0_0 = nil

			window:destroy()
			optionsWindow:show(true)
			g_client.setInputLockWidget(optionsWindow)
		end
	end

	local function var_53_2()
		var_0_0 = nil

		window:destroy()
		optionsWindow:show(true)
		g_client.setInputLockWidget(optionsWindow)
	end

	function window.contentPanel.buttonOk.onClick()
		var_53_1(true)
	end

	function window.contentPanel.buttonApply.onClick()
		var_53_1(false)
	end

	function window.contentPanel.buttonClose.onClick()
		var_53_2()
	end

	function window.onEscape()
		var_53_2()
	end

	function window.onEnter()
		var_53_1(true)
	end
end

function CustomHotkeys.assignTextButton(arg_62_0, arg_62_1, arg_62_2)
	local var_62_0 = loadedWindows.customHotkeys:recursiveGetChildById("hotkeyList")
	local var_62_1 = arg_62_0 ~= nil and arg_62_0 or g_ui.createWidget("CustomHotkeyFlat", var_62_0)

	var_62_1.isSpell = false
	var_62_1.isItem = false
	var_62_1.isText = false
	var_62_1.words = arg_62_1

	var_62_1.action:setText(arg_62_1)
	var_62_1.action:setMarginLeft(-15)
	var_62_1.item:setItemId(0)
	var_62_1.item:setVisible(false)
	var_62_1.action:setColor("#dfdfdf")

	if arg_62_1 then
		local var_62_2, var_62_3 = Spells.getSpellDataByParamWords(arg_62_1:lower())

		var_62_1.isSpell = var_62_2
		var_62_1.isText = not var_62_2
	end

	function var_62_1.actionEdit.onClick()
		local var_63_0 = g_ui.createWidget("PopupMenu")

		var_63_0:setGameMenu(true)
		var_63_0:addOption(var_62_1.isSpell and tr("Edit Spell") or tr("Assign Spell"), function()
			CustomHotkeys.assignSpell(var_62_1)
		end)

		if var_62_1.item:getItemId() > 100 then
			var_63_0:addOption(tr("Edit Object"), function()
				CustomHotkeys.assignItem(var_62_1, var_62_1.item:getItemId())
			end)
		else
			var_63_0:addOption(tr("Assign Object"), function()
				CustomHotkeys.assignItemEvent(var_62_1)
			end)
		end

		var_63_0:addOption(var_62_1.isText and tr("Edit Text") or tr("Assign Text"), function()
			CustomHotkeys.assignText(var_62_1)
		end)
		var_63_0:addSeparator()
		var_63_0:addOption(tr("Clear Action"), function()
			clearCustomHotkey(var_62_1)
		end)
		var_63_0:display(g_window.getMousePosition())
	end

	function var_62_1.primaryEdit.onClick()
		CustomHotkeys.onAssignHotkey(var_62_1)
	end

	function var_62_1.secondaryEdit.onClick()
		CustomHotkeys.onAssignHotkey(var_62_1, true)
	end

	local var_62_4 = var_62_0:getChildCount() % 2 == 0 and "#484848" or "#414141"

	var_62_1:setBackgroundColor(var_62_4)

	var_62_1.background = var_62_4

	return var_62_1
end

function CustomHotkeys.onCustomHotkeyFocus(arg_71_0, arg_71_1, arg_71_2, arg_71_3)
	if arg_71_2 then
		arg_71_2:setBackgroundColor(arg_71_2.background)

		local var_71_0 = arg_71_2:recursiveGetChildById("actionEdit")

		if var_71_0 then
			var_71_0:setVisible(false)
		end

		local var_71_1 = arg_71_2:recursiveGetChildById("primaryEdit")

		if var_71_1 then
			var_71_1:setVisible(false)
		end
	end

	if arg_71_1 then
		arg_71_1:recursiveGetChildById("actionEdit"):setVisible(true)
		arg_71_1:recursiveGetChildById("primaryEdit"):setVisible(true)
	end
end

function CustomHotkeys.onAssignHotkey(arg_72_0, arg_72_1)
	if hotkeyAssignWindow then
		hotkeyAssignWindow:destroy()
	end

	optionsWindow:hide()
	g_client.setInputLockWidget(nil)

	local var_72_0 = g_ui.createWidget("ActionAssignWindow", rootWidget)

	var_72_0:setText("Edit Hotkey for: \"" .. arg_72_0.action:getText() .. "\"")
	var_72_0:grabKeyboard()
	g_keyboard.setComboLabel(var_72_0.display, arg_72_1 and arg_72_0.secondaryHotkey or arg_72_0.hotkey)
	g_client.setInputLockWidget(var_72_0)

	function var_72_0.onKeyDown(arg_73_0, arg_73_1, arg_73_2, arg_73_3)
		local var_73_0 = determineKeyComboDesc(arg_73_1, arg_73_2, arg_73_3)
		local var_73_1 = {
			"Shift",
			"Ctrl",
			"Alt"
		}

		if table.contains(var_73_1, var_73_0) then
			g_keyboard.setComboLabel(arg_73_0.display, "")
			arg_73_0.warning:setVisible(false)
			arg_73_0.buttonOk:setEnabled(true)

			return true
		end

		g_keyboard.setComboLabel(arg_73_0.display, var_73_0)
		arg_73_0.warning:setVisible(false)
		arg_73_0.buttonOk:setEnabled(true)

		if KeyBinds:hotkeyIsUsed(var_73_0) or modules.game_actionbar.isHotkeyUsed(var_73_0, false) or modules.game_actionbar.isHotkeyUsed(var_73_0, true) then
			arg_73_0.warning:setVisible(true)
			arg_73_0.warning:setText("This hotkey is already in use and will be overwritten.")
		end

		if table.contains(blockedKeys, var_73_0) then
			arg_73_0.warning:setVisible(true)
			arg_73_0.warning:setText("This hotkey is already in use and cannot be overwritten.")
			arg_73_0.buttonOk:setEnabled(false)
		end

		return true
	end

	local var_72_1 = selectedWindow:recursiveGetChildById("chatOnCheckBox"):isChecked()

	var_72_0.chatMode:setText(var_72_1 and "Mode: \"Chat On\"" or "Mode: \"Chat Off\"")

	function var_72_0.onDestroy(arg_74_0)
		if arg_74_0 == hotkeyAssignWindow then
			hotkeyAssignWindow = nil
		end
	end

	function var_72_0.buttonOk.onClick()
		local var_75_0 = tostring(g_keyboard.parseDisplayCombo(var_72_0.display:getText()))

		if #var_75_0 == 0 then
			CustomHotkeys.checkAndRemoveUsedHotkey(arg_72_1 and arg_72_0.secondaryHotkey or arg_72_0.hotkey, var_72_1)
			g_keyboard.setComboLabel(arg_72_0.primary, "")
			var_72_0:destroy()
			g_client.setInputLockWidget(nil)
			optionsWindow:show(true)
			g_client.setInputLockWidget(optionsWindow)
		end

		if KeyBinds:hotkeyIsUsed(var_75_0) and var_75_0 ~= "" then
			local var_75_1 = KeyBind:getKeyBindByHotkey(var_75_0)

			if var_75_1 then
				g_keyboard.unbindKeyPress(var_75_1.firstKey, nil)
				Options.removeActionHotkey(var_72_1 and "chatOn" or "chatOff", var_75_1.jsonName)
			end
		end

		if var_75_0 ~= "" then
			local var_75_2 = KeyBind:getKeyBindBySecondHotkey(var_75_0)

			if var_75_2 then
				g_keyboard.unbindKeyPress(var_75_2.secondKey, nil)
				Options.removeActionHotkey(var_72_1 and "chatOn" or "chatOff", var_75_2.jsonName)
			end
		end

		if modules.game_actionbar.isHotkeyUsed(var_75_0, false) then
			local var_75_3 = modules.game_actionbar.getUsedHotkeyButton(var_75_0)

			if var_75_3 then
				Options.removeHotkey(var_75_3:getId())
				g_keyboard.unbindKeyPress(var_75_0, nil, m_interface.getRootPanel())
				g_keyboard.unbindKeyDown(var_75_0, nil, m_interface.getRootPanel())
				modules.game_actionbar.updateButton(var_75_3)
			end
		end

		if modules.game_actionbar.isHotkeyUsed(var_75_0, true) then
			ActionHotkey.checkAndRemoveSecondary(var_75_0)
		end

		CustomHotkeys.checkAndRemoveUsedHotkey(var_75_0, var_72_1)
		Options.updateCustomHotkey(arg_72_0, var_75_0, var_72_1, arg_72_1)
		CustomHotkeys.updateWidget(arg_72_0, var_75_0, arg_72_1)
		g_client.setInputLockWidget(nil)
		var_72_0:destroy()
		optionsWindow:show(true)
		g_client.setInputLockWidget(optionsWindow)
	end

	function var_72_0.buttonClear.onClick()
		g_keyboard.unbindKeyPress(text, nil, m_interface.getRootPanel())
		g_keyboard.unbindKeyDown(text, nil, m_interface.getRootPanel())
		Options.updateCustomHotkey(arg_72_0, "", var_72_1, arg_72_1)
		CustomHotkeys.updateWidget(arg_72_0, "", arg_72_1)
		g_client.setInputLockWidget(nil)
		var_72_0:destroy()
		optionsWindow:show(true)
		g_client.setInputLockWidget(optionsWindow)
	end

	hotkeyAssignWindow = var_72_0
end

function CustomHotkeys.updateWidget(arg_77_0, arg_77_1, arg_77_2)
	local var_77_0 = arg_77_2 and arg_77_0.secondaryHotkey or arg_77_0.hotkey

	if var_77_0 and #var_77_0 > 0 then
		g_keyboard.unbindKeyPress(var_77_0, nil, m_interface.getRootPanel())
		g_keyboard.unbindKeyDown(var_77_0, nil, m_interface.getRootPanel())
	end

	if arg_77_2 then
		arg_77_0.secondaryHotkey = arg_77_1

		g_keyboard.setComboLabel(arg_77_0.secondary, arg_77_1)
	else
		arg_77_0.hotkey = arg_77_1

		g_keyboard.setComboLabel(arg_77_0.primary, arg_77_1)
	end

	if arg_77_1 ~= "" then
		g_keyboard.bindKeyPress(arg_77_1, function()
			onExecuteAction(arg_77_0)
		end, m_interface.getRootPanel())
		g_keyboard.bindKeyDown(arg_77_1, function()
			onExecuteAction(arg_77_0)
		end, m_interface.getRootPanel())
	end

	arg_77_0:getParent():orderChildrenByText("primary")
end

function CustomHotkeys.newActionFunc(arg_80_0, arg_80_1, arg_80_2)
	EditActionWidget = arg_80_0

	local var_80_0 = g_ui.createWidget("PopupMenu")

	var_80_0:setGameMenu(true)
	var_80_0:addOption(tr("Assign Spell"), function()
		CustomHotkeys.assignSpell()
	end)
	var_80_0:addOption(tr("Assign Object"), function()
		CustomHotkeys.assignItemEvent()
	end)
	var_80_0:addOption(tr("Assign Text"), function()
		CustomHotkeys.assignText()
	end)
	var_80_0:display(arg_80_1)

	return true
end

function CustomHotkeys.checkAndRemoveUsedHotkey(arg_84_0, arg_84_1, arg_84_2)
	local var_84_0 = loadedWindows.customHotkeys

	if not var_84_0 then
		return
	end

	for iter_84_0, iter_84_1 in pairs(var_84_0:recursiveGetChildById("hotkeyList"):getChildren()) do
		if iter_84_1.hotkey ~= "" and iter_84_1.hotkey == arg_84_0 then
			Options.updateCustomHotkey(iter_84_1, "", arg_84_1)
			CustomHotkeys.updateWidget(iter_84_1, "")
			g_keyboard.unbindKeyPress(arg_84_0, nil)
			g_keyboard.unbindKeyDown(arg_84_0, nil)

			return
		end

		if iter_84_1.secondaryHotkey ~= "" and iter_84_1.secondaryHotkey == arg_84_0 then
			Options.updateCustomHotkey(iter_84_1, "", arg_84_1, arg_84_2)
			CustomHotkeys.updateWidget(iter_84_1, "", arg_84_2)
			g_keyboard.unbindKeyPress(arg_84_0, nil)
			g_keyboard.unbindKeyDown(arg_84_0, nil)

			return
		end
	end
end

function CustomHotkeys.onSearchTextChange(arg_85_0)
	local var_85_0 = window:recursiveGetChildById("spellList")

	for iter_85_0, iter_85_1 in pairs(var_85_0:getChildren()) do
		if iter_85_1:getText():lower():find(arg_85_0:lower()) or arg_85_0 == "" or #arg_85_0 < 3 then
			iter_85_1:setVisible(true)
		else
			iter_85_1:setVisible(false)
		end
	end
end

function CustomHotkeys.onClearSearchText()
	window:recursiveGetChildById("searchText"):setText("")
end
