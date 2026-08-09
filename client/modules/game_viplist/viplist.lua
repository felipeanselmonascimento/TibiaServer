vipWindow = nil
addVipWindow = nil
addGroupWindow = nil
editVipWindow = nil
stateChange = false
vipGroups = {}
maxVipGroups = nil
editableGroupCount = nil
vipCache = {}

local var_0_0 = {
	contentMaximized = true,
	contentHeight = 0,
	showGrouped = false,
	hideOfflineVips = false,
	vipSortOrder = {}
}
local var_0_1 = {
	[VipState.Online] = "Online",
	[VipState.Offline] = "Offline",
	[VipState.Pending] = "Pending",
	[VipState.Training] = "Exercise Dummy Training",
	[VipState.Prestige] = "Prestige Arena"
}
local var_0_2 = KeyBind:getKeyBind("Windows", "Show/hide VIP list")

function init()
	connect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = clear,
		onAddVip = onAddVip,
		onVipStateChange = onVipStateChange,
		onReceiveVipGroups = onReceiveVipGroups
	})
	var_0_2:active()

	vipWindow = g_ui.loadUI("viplist", m_interface.getRightPanel())

	vipWindow:hide()
	vipWindow:getChildById("miniwindowScrollBar"):mergeStyle({
		["$!on"] = {}
	})

	if g_game.isOnline() then
		onGameStart()
	end

	vipWindow:setup()
end

function terminate()
	var_0_2:deactive()
	disconnect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = clear,
		onAddVip = onAddVip,
		onVipStateChange = onVipStateChange,
		onReceiveVipGroups = onReceiveVipGroups
	})

	if addVipWindow then
		addVipWindow:destroy()

		addVipWindow = nil
	end

	if addGroupWindow then
		addGroupWindow:destroy()

		addGroupWindow = nil
	end

	if stateChange then
		stateChange = false
	end

	if editVipWindow then
		editVipWindow:destroy()

		editVipWindow = nil
	end

	vipCache = {}

	vipWindow:destroy()

	vipWindow = nil
end

function onGameStart()
	refresh()
end

function refresh()
	if not g_game.isOnline() then
		return
	end

	clear()

	stateChange = false

	for iter_4_0, iter_4_1 in pairs(g_game.getVips()) do
		if var_0_0.showGrouped then
			local var_4_0, var_4_1, var_4_2, var_4_3, var_4_4, var_4_5, var_4_6 = unpack(iter_4_1)

			vipCache[tostring(iter_4_0)] = {
				playerId = iter_4_0,
				playerName = var_4_0,
				vipState = var_4_1,
				vipDesc = var_4_2,
				icon = var_4_3,
				hasNotify = var_4_4,
				partyPending = var_4_5,
				vipGroups = var_4_6
			}
		else
			onAddVip(iter_4_0, unpack(iter_4_1))
		end
	end

	if var_0_0.showGrouped then
		showGroups()
	end

	vipWindow:setContentMinimumHeight(43)
end

function clear()
	vipWindow:getChildById("contentsPanel"):destroyChildren()

	if not g_game.isOnline() then
		vipCache = {}
		vipGroups = {}

		modules.game_sidebars.registerVipListConfig(var_0_0)
		modules.game_sidebars.saveConfigJson(true)
	end
end

function toggle()
	if vipWindow:isVisible() then
		vipWindow:close()
		modules.game_sidebuttons.setButtonVisible("vipWidget", false)
	elseif m_interface.addToPanels(vipWindow) then
		modules.game_sidebuttons.setButtonVisible("vipWidget", true)
		vipWindow:getParent():moveChildToIndex(vipWindow, #vipWindow:getParent():getChildren())
		vipWindow:open()
	else
		modules.game_sidebuttons.setButtonVisible("vipWidget", false)
	end
end

function close()
	vipWindow:close()
end

function onMiniWindowClose()
	modules.game_sidebuttons.setButtonVisible("vipWidget", false)
end

function onReceiveVipGroups(arg_9_0, arg_9_1, arg_9_2)
	vipGroups = arg_9_0
	maxVipGroups = arg_9_1
	editableGroupCount = arg_9_2

	refresh()
end

function createAddWindow()
	if not addVipWindow then
		addVipWindow = g_ui.displayUI("addvip")

		g_client.setInputLockWidget(addVipWindow)
	end
end

function createAddGroupWindow()
	if maxVipGroups < 1 then
		displayInfoBox(tr("Maximum of User-Created Groups Reached"), "You have already reached the maximum of groups you can create yourself.")

		return
	end

	if not addGroupWindow then
		addGroupWindow = g_ui.displayUI("addgroup")

		addGroupWindow:setText(tr(addGroupWindow:getText(), maxVipGroups))
		g_client.setInputLockWidget(addGroupWindow)
	end
end

function createEditGroupWindow(arg_12_0, arg_12_1)
	if addGroupWindow then
		return
	end

	if not addGroupWindow then
		addGroupWindow = g_ui.displayUI("addgroup")

		addGroupWindow:setText("Edit VIP group")
		addGroupWindow.header:setText("Please enter a group name:")
		addGroupWindow.name:setText(arg_12_0)

		function addGroupWindow.onEnter()
			editGroup(arg_12_1)
		end

		function addGroupWindow.okButton.onClick()
			editGroup(arg_12_1)
		end

		g_client.setInputLockWidget(addGroupWindow)
	end
end

function createEditWindow(arg_15_0)
	if editVipWindow then
		return
	end

	editVipWindow = g_ui.displayUI("editvip")

	editVipWindow:setHeight(344 + editableGroupCount * 15)
	g_client.setInputLockWidget(editVipWindow)

	local var_15_0 = arg_15_0:getText()
	local var_15_1 = arg_15_0:getId():sub(4)

	editVipWindow.groups:destroyChildren()
	table.sort(vipGroups, function(arg_16_0, arg_16_1)
		return arg_16_0[1] > arg_16_1[1]
	end)

	for iter_15_0, iter_15_1 in ipairs(vipGroups) do
		local var_15_2 = g_ui.createWidget("VipGroupBox", editVipWindow.groups)

		var_15_2:setText(iter_15_1[2])

		var_15_2.id = iter_15_1[1]

		if g_game.playerInGroup(var_15_1, iter_15_1[1]) then
			var_15_2:setChecked(true, true)
		end
	end

	local var_15_3 = editVipWindow:getChildById("buttonOK")
	local var_15_4 = editVipWindow:getChildById("buttonCancel")

	editVipWindow:getChildById("nameLabel"):setText(var_15_0)

	local var_15_5 = editVipWindow:getChildById("descriptionText")

	var_15_5:appendText(arg_15_0.comment)

	local var_15_6 = editVipWindow:recursiveGetChildById("checkBoxNotify")

	var_15_6:setChecked(arg_15_0.notifyLogin)

	local var_15_7 = UIRadioGroup.create()

	for iter_15_2 = VipIconFirst, VipIconLast do
		var_15_7:addWidget(editVipWindow:recursiveGetChildById("icon" .. iter_15_2))
	end

	var_15_7:selectWidget(editVipWindow:recursiveGetChildById("icon" .. (arg_15_0.iconId and arg_15_0.iconId or 0)))

	local function var_15_8()
		g_client.setInputLockWidget(nil)
		editVipWindow:destroy()
		var_15_7:destroy()

		editVipWindow = nil
	end

	local function var_15_9()
		local var_18_0 = arg_15_0:getText()
		local var_18_1 = arg_15_0.vipState
		local var_18_2 = var_15_5:getText()
		local var_18_3 = tonumber(var_15_7:getSelectedWidget():getId():sub(5))
		local var_18_4 = var_15_6:isChecked()
		local var_18_5 = arg_15_0.partyPending
		local var_18_6 = {}

		for iter_18_0, iter_18_1 in pairs(editVipWindow.groups:getChildren()) do
			if iter_18_1:isChecked() then
				table.insert(var_18_6, iter_18_1.id)
			end
		end

		g_game.editVip(var_15_1, var_18_2, var_18_3, var_18_4, var_18_6)
		arg_15_0:destroy()

		stateChange = false

		onAddVip(var_15_1, var_18_0, var_18_1, var_18_2, var_18_3, var_18_4, var_18_5, var_18_6, nil)
		g_client.setInputLockWidget(nil)
		editVipWindow:destroy()
		var_15_7:destroy()

		editVipWindow = nil
	end

	var_15_4.onClick = var_15_8
	var_15_3.onClick = var_15_9
	editVipWindow.onEscape = var_15_8
	editVipWindow.onEnter = var_15_9
end

function destroyAddWindow()
	g_client.setInputLockWidget(nil)
	addVipWindow:destroy()

	addVipWindow = nil
end

function addVip()
	g_game.addVip(addVipWindow:getChildById("name"):getText():trim())
	destroyAddWindow()
end

function addGroup()
	g_client.setInputLockWidget(nil)
	g_game.sendVipGroup(1, 0, addGroupWindow:getChildById("name"):getText())
	addGroupWindow:destroy()

	addGroupWindow = nil
end

function editGroup(arg_22_0)
	g_client.setInputLockWidget(nil)
	g_game.sendVipGroup(2, arg_22_0, addGroupWindow:getChildById("name"):getText())
	addGroupWindow:destroy()

	addGroupWindow = nil
end

function removeVip(arg_23_0)
	if not arg_23_0 then
		return
	end

	local var_23_0
	local var_23_1 = vipWindow:getChildById("contentsPanel")

	if type(arg_23_0) == "string" then
		local var_23_2 = var_23_1:getChildren()

		for iter_23_0 = 1, #var_23_2 do
			if var_23_2[iter_23_0]:getText():lower() == arg_23_0:lower() then
				var_23_0 = var_23_2[iter_23_0]

				break
			end
		end

		if not var_23_0 then
			return
		end
	else
		var_23_0 = arg_23_0
	end

	if var_23_0 then
		local var_23_3 = var_23_0:getId():sub(4)

		g_game.removeVip(var_23_3)

		if var_0_0.showGrouped then
			local var_23_4 = var_23_0:getParent()

			if var_23_4 then
				var_23_4:removeChild(var_23_0)
			end
		else
			var_23_1:removeChild(var_23_0)
		end

		vipCache[tostring(var_23_3)] = nil

		refresh()
	end
end

function hideOffline(arg_24_0)
	var_0_0.hideOfflineVips = arg_24_0

	refresh()
end

function getSortedBy()
	if not var_0_0.vipSortOrder then
		return ""
	end

	return var_0_0.vipSortOrder[1]
end

function sortBy(arg_26_0)
	for iter_26_0, iter_26_1 in ipairs(var_0_0.vipSortOrder) do
		if iter_26_1 == arg_26_0 then
			table.remove(var_0_0.vipSortOrder, iter_26_0)

			break
		end
	end

	table.insert(var_0_0.vipSortOrder, 1, arg_26_0)
	refresh()
end

function canRefreshVipGroups(arg_27_0, arg_27_1, arg_27_2, arg_27_3, arg_27_4, arg_27_5, arg_27_6, arg_27_7)
	local var_27_0 = tostring(arg_27_0)
	local var_27_1 = vipCache[var_27_0]

	if not var_27_1 or #var_27_1.vipGroups ~= #arg_27_7 then
		return true
	end

	if var_27_1.playerName ~= arg_27_1 or var_27_1.vipState ~= arg_27_2 or var_27_1.vipDesc ~= arg_27_3 or var_27_1.icon ~= arg_27_4 or var_27_1.hasNotify ~= arg_27_5 or var_27_1.partyPending ~= arg_27_6 then
		return true
	end

	for iter_27_0 = 1, #arg_27_7 do
		if var_27_1.vipGroups[iter_27_0] ~= arg_27_7[iter_27_0] then
			return true
		end
	end

	return false
end

function onAddGroupedVip(arg_28_0, arg_28_1, arg_28_2, arg_28_3, arg_28_4, arg_28_5, arg_28_6, arg_28_7)
	local var_28_0 = canRefreshVipGroups(arg_28_0, arg_28_1, arg_28_2, arg_28_3, arg_28_4, arg_28_5, arg_28_6, arg_28_7)

	vipCache[tostring(arg_28_0)] = {
		playerId = arg_28_0,
		playerName = arg_28_1,
		vipState = arg_28_2,
		vipDesc = arg_28_3,
		icon = arg_28_4,
		hasNotify = arg_28_5,
		partyPending = arg_28_6,
		vipGroups = arg_28_7
	}

	if var_28_0 then
		refresh()
	end
end

function insertVipSorted(arg_29_0, arg_29_1)
	local var_29_0 = getSortedBy()
	local var_29_1 = arg_29_1.realName:lower()
	local var_29_2 = arg_29_1.vipState
	local var_29_3 = arg_29_0:getChildCount()

	for iter_29_0 = 1, var_29_3 do
		local var_29_4 = arg_29_0:getChildByIndex(iter_29_0)

		if var_29_2 == VipState.Online and var_29_4.vipState ~= VipState.Online and var_29_0 == "byState" or arg_29_1.iconId > var_29_4.iconId and var_29_0 == "byType" then
			arg_29_0:insertChild(iter_29_0, arg_29_1)

			return
		end

		if (var_29_2 ~= VipState.Online and var_29_4.vipState ~= VipState.Online or var_29_2 == VipState.Online and var_29_4.vipState == VipState.Online) and var_29_0 == "byState" or arg_29_1.iconId == var_29_4.iconId and var_29_0 == "byType" or var_29_0 == "byName" then
			local var_29_5 = var_29_4:getText():lower()
			local var_29_6 = math.min(var_29_5:len(), var_29_1:len())

			for iter_29_1 = 1, var_29_6 do
				if var_29_1:byte(iter_29_1) < var_29_5:byte(iter_29_1) then
					arg_29_0:insertChild(iter_29_0, arg_29_1)

					return
				elseif var_29_1:byte(iter_29_1) > var_29_5:byte(iter_29_1) then
					break
				elseif iter_29_1 == var_29_1:len() then
					arg_29_0:insertChild(iter_29_0, arg_29_1)

					return
				end
			end
		end
	end

	arg_29_0:insertChild(var_29_3 + 1, arg_29_1)
end

function onAddVip(arg_30_0, arg_30_1, arg_30_2, arg_30_3, arg_30_4, arg_30_5, arg_30_6, arg_30_7, arg_30_8)
	if not arg_30_1 or arg_30_1:len() == 0 then
		return
	end

	if var_0_0.showGrouped then
		onAddGroupedVip(arg_30_0, arg_30_1, arg_30_2, arg_30_3, arg_30_4, arg_30_5, arg_30_6, arg_30_7)

		return
	end

	vipCache[tostring(arg_30_0)] = {
		playerId = arg_30_0,
		playerName = arg_30_1,
		vipState = arg_30_2,
		vipDesc = arg_30_3,
		icon = arg_30_4,
		hasNotify = arg_30_5,
		partyPending = arg_30_6,
		vipGroups = arg_30_7
	}

	local var_30_0 = vipWindow:getChildById("contentsPanel")
	local var_30_1 = var_30_0:getChildCount()

	if arg_30_8 then
		for iter_30_0 = 1, var_30_1 do
			local var_30_2 = var_30_0:getChildByIndex(iter_30_0)

			if var_30_2.realName == arg_30_1 then
				setVipState(var_30_2, arg_30_2, step)

				var_30_2.partyPending = arg_30_6
				var_30_2.vipState = arg_30_2

				var_30_2:setTooltip(tr("Name: %s\nStatus: %s", arg_30_1, var_0_1[arg_30_2]))

				if arg_30_2 == VipState.Online then
					var_30_2:setVisible(true)
				elseif arg_30_2 == VipState.Offline and var_0_0.hideOfflineVips then
					var_30_2:setVisible(false)
				end

				local var_30_3 = getSortedBy()

				if var_30_3 and var_30_3 ~= "" then
					var_30_0:removeChild(var_30_2)
					insertVipSorted(var_30_0, var_30_2)
				end

				return
			end
		end
	end

	for iter_30_1 = 1, var_30_1 do
		local var_30_4 = var_30_0:getChildByIndex(iter_30_1)

		if var_30_4.realName == arg_30_1 then
			var_30_4.partyPending = arg_30_6

			return
		end
	end

	for iter_30_2 = 1, var_30_1 do
		local var_30_5 = var_30_0:getChildByIndex(iter_30_2)
		local var_30_6 = string.match(var_30_5:getId(), "%d+")

		if tonumber(var_30_6) == arg_30_0 and arg_30_1 ~= var_30_5.realName then
			var_30_5:setText(short_text(arg_30_1, 17))

			var_30_5.realName = arg_30_1
			var_30_5.partyPending = arg_30_6

			var_30_5:setTooltip(tr("Name: %s\nStatus: %s", arg_30_1, var_0_1[arg_30_2]))
			setVipState(var_30_5, arg_30_2, step)

			return
		end
	end

	local var_30_7 = g_ui.createWidget("VipListLabel")

	var_30_7.onMousePress = onVipListLabelMousePress

	var_30_7:setId("vip" .. arg_30_0)
	var_30_7:setText(short_text(arg_30_1, 17))

	var_30_7.realName = arg_30_1

	var_30_7:setTooltip(tr("Name: %s\nStatus: %s", arg_30_1, var_0_1[arg_30_2]))
	var_30_7:setImageClip(torect(arg_30_4 * 12 .. " 0 12 12"))

	var_30_7.iconId = arg_30_4
	var_30_7.notifyLogin = arg_30_5

	g_mouse.bindPress(var_30_7, function(arg_31_0, arg_31_1)
		if g_keyboard.isShiftPressed() then
			g_game.talk(tr("exiva \"%s\"", arg_30_1))
		end
	end)
	setVipState(var_30_7, arg_30_2, step)

	var_30_7.vipState = arg_30_2
	var_30_7.comment = arg_30_3
	var_30_7.partyPending = arg_30_6

	var_30_7:setPhantom(false)
	connect(var_30_7, {
		onDoubleClick = function()
			if g_keyboard.isShiftPressed() then
				return true
			end

			g_game.openPrivateChannel(var_30_7.realName)

			return true
		end
	})

	if arg_30_2 == VipState.Offline and var_0_0.hideOfflineVips then
		var_30_7:setVisible(false)
	end

	insertVipSorted(var_30_0, var_30_7)
end

function onVipStateChange(arg_33_0, arg_33_1, arg_33_2)
	local var_33_0 = vipCache[tostring(arg_33_0)]
	local var_33_1 = var_33_0.playerName
	local var_33_2 = var_33_0.vipDesc
	local var_33_3 = var_33_0.icon
	local var_33_4 = var_33_0.hasNotify
	local var_33_5 = var_33_0.partyPending

	onAddVip(arg_33_0, var_33_1, arg_33_1, var_33_2, var_33_3, var_33_4, var_33_5, arg_33_2, true)

	if var_33_4 then
		if arg_33_1 == VipState.Online or arg_33_1 == VipState.Offline then
			modules.game_textmessage.displayFailureMessage(tr("%s has logged %s.", var_33_1, arg_33_1 == VipState.Online and "in" or "out"))
		elseif arg_33_1 == VipState.Training then
			modules.game_textmessage.displayFailureMessage(tr("%s has started training.", var_33_1))
		end
	end

	local function var_33_6(arg_34_0)
		if arg_34_0 then
			setVipState(arg_34_0, arg_33_1)
			arg_34_0:setTooltip(tr("Name: %s\nStatus: %s", var_33_1, var_0_1[arg_33_1]))
		end
	end

	local var_33_7 = vipWindow:getChildById("contentsPanel")

	if var_0_0.showGrouped then
		for iter_33_0, iter_33_1 in pairs(arg_33_2) do
			local var_33_8 = var_33_7:recursiveGetChildById("group-" .. iter_33_1)

			if var_33_8 then
				for iter_33_2, iter_33_3 in pairs(var_33_8.panel:getChildren()) do
					if iter_33_3:getId() == string.format("vip%s", arg_33_0) then
						var_33_6(iter_33_3)
					end
				end
			end
		end
	else
		local var_33_9 = var_33_7:recursiveGetChildById(string.format("vip%s", arg_33_0))

		var_33_6(var_33_9)
	end
end

function setVipState(arg_35_0, arg_35_1, arg_35_2)
	local var_35_0 = arg_35_2 or 0

	if arg_35_1 == VipState.Online then
		if stateChange and var_35_0 < 1 then
			arg_35_0:setColor("#ffffff")

			blinkEvent = scheduleEvent(function()
				setVipState(arg_35_0, arg_35_1, var_35_0 + 1)
			end, 1000)
		else
			arg_35_0:setColor("#5ff75f")

			blinkEvent = nil
		end
	end

	if arg_35_1 == VipState.Pending then
		arg_35_0:setColor("#ffca38")
	elseif arg_35_1 == VipState.Offline then
		blinkEvent = nil

		arg_35_0:setColor("#f75f5f")
	elseif arg_35_1 == VipState.Training then
		arg_35_0:setColor("#9966CC")
	elseif arg_35_1 == VipState.Prestige then
		arg_35_0:setColor("#00ffff")
	end
end

function onVipListMousePress(arg_37_0, arg_37_1, arg_37_2)
	if arg_37_2 ~= MouseRightButton then
		return
	end

	local var_37_0 = vipWindow:getChildById("contentsPanel")
	local var_37_1 = g_ui.createWidget("PopupMenu")

	var_37_1:setGameMenu(true)
	var_37_1:addOption(tr("Add new VIP"), function()
		createAddWindow()
	end)
	var_37_1:addSeparator()
	var_37_1:addOption(tr("Add new group"), function()
		createAddGroupWindow()
	end)
	var_37_1:addSeparator()
	var_37_1:addOption(tr("Sort by name"), function()
		sortBy("byName")
	end)
	var_37_1:addOption(tr("Sort by type"), function()
		sortBy("byType")
	end)
	var_37_1:addOption(tr("Sort by status"), function()
		sortBy("byState")
	end)

	if not var_0_0.hideOfflineVips then
		var_37_1:addOption(tr("Hide offline VIPs"), function()
			hideOffline(true)
		end)
	else
		var_37_1:addOption(tr("Show offline VIPs"), function()
			hideOffline(false)
		end)
	end

	if not var_0_0.showGrouped then
		var_37_1:addOption(tr("Show groups"), function()
			var_0_0.showGrouped = true

			showGroups()
		end)
	else
		var_37_1:addOption(tr("Hide groups"), function()
			var_0_0.showGrouped = false

			refresh()
		end)
	end

	var_37_1:display(arg_37_1)

	return true
end

function onVipListLabelMousePress(arg_47_0, arg_47_1, arg_47_2)
	if arg_47_2 ~= MouseRightButton then
		return
	end

	local var_47_0 = string.find(arg_47_0:getId(), "group")
	local var_47_1 = string.find(arg_47_0:getId(), "vip")
	local var_47_2 = vipWindow:getChildById("contentsPanel")
	local var_47_3 = g_ui.createWidget("PopupMenu")
	local var_47_4 = g_game.getLocalPlayer()

	var_47_3:setGameMenu(true)

	if not var_47_0 then
		if var_47_1 and (arg_47_0.vipState == VipState.Online or arg_47_0.vipState == VipState.Training) then
			var_47_3:addOption(tr("Exiva %s", arg_47_0:getText()), function()
				g_game.talk(tr("exiva \"%s\"", arg_47_0.realName))
			end)
		end

		var_47_3:addOption(tr("Edit %s", arg_47_0:getText()), function()
			if arg_47_0 then
				createEditWindow(arg_47_0)
			end
		end)
		var_47_3:addOption(tr("Remove %s", arg_47_0:getText()), function()
			if arg_47_0 then
				removeVip(arg_47_0)
			end
		end)

		if var_47_1 and (arg_47_0.vipState == VipState.Online or arg_47_0.vipState == VipState.Training) then
			var_47_3:addOption(tr("Message to %s", arg_47_0:getText()), function()
				g_game.openPrivateChannel(arg_47_0.realName)
			end)

			if (not var_47_4:isPartyMember() or not not var_47_4:isPartyLeader()) and var_47_4:getName() ~= arg_47_0.realName then
				if var_47_4:isPartyLeader() and var_47_4:isInSameParty(arg_47_0.realName) then
					var_47_3:addOption(tr("Pass Leadership to %s", arg_47_0.realName), function()
						g_game.partyPassLeadership(var_47_4:getPartyCreatureId(arg_47_0.realName))
					end)
				elseif arg_47_0.partyPending then
					var_47_3:addOption(tr("Join %s party", arg_47_0.realName), function()
						g_game.partyJoin(0, arg_47_0.realName)
					end)
				else
					var_47_3:addOption(tr("Invite %s to party", arg_47_0.realName), function()
						g_game.partyInvite(0, arg_47_0.realName)
					end)
				end
			end
		end
	end

	var_47_3:addOption(tr("Add new VIP"), function()
		createAddWindow()
	end)
	var_47_3:addSeparator()

	if var_47_0 and arg_47_0.ediatable then
		local var_47_5 = arg_47_0:getTooltip() and arg_47_0:getTooltip() or arg_47_0.group:getText()

		var_47_3:addOption(tr("Edit group %s", var_47_5), function()
			createEditGroupWindow(var_47_5, arg_47_0.groupId)
		end)
		var_47_3:addOption(tr("Remove group %s", var_47_5), function()
			g_game.sendVipGroup(3, arg_47_0.groupId, "")
		end)
	end

	var_47_3:addOption(tr("Add new group"), function()
		createAddGroupWindow()
	end)
	var_47_3:addSeparator()
	var_47_3:addOption(tr("Sort by name"), function()
		sortBy("byName")
	end)
	var_47_3:addOption(tr("Sort by type"), function()
		sortBy("byType")
	end)
	var_47_3:addOption(tr("Sort by status"), function()
		sortBy("byState")
	end)

	if not var_0_0.hideOfflineVips then
		var_47_3:addOption(tr("Hide offline VIPs"), function()
			hideOffline(true)
		end)
	else
		var_47_3:addOption(tr("Show offline VIPs"), function()
			hideOffline(false)
		end)
	end

	if not var_0_0.showGrouped then
		var_47_3:addOption(tr("Show groups"), function()
			var_0_0.showGrouped = true

			showGroups()
		end)
	else
		var_47_3:addOption(tr("Hide groups"), function()
			var_0_0.showGrouped = false

			refresh()
		end)
	end

	if not var_47_0 then
		var_47_3:addSeparator()
		var_47_3:addOption(tr("Report Name"), function()
			modules.game_report.doReportName(arg_47_0.realName)
		end)
		var_47_3:addSeparator()
		var_47_3:addOption(tr("Copy Name"), function()
			g_window.setClipboardText(arg_47_0.realName)
		end)
	end

	var_47_3:display(arg_47_1)

	return true
end

function move(arg_68_0, arg_68_1, arg_68_2)
	vipWindow:setParent(arg_68_0)
	vipWindow:open()

	if arg_68_2 then
		vipWindow:setHeight(arg_68_1)
		vipWindow:minimize()
	else
		vipWindow:maximize()
		vipWindow:setHeight(arg_68_1)
	end

	return vipWindow
end

function showGroups()
	local var_69_0 = vipWindow:getChildById("contentsPanel")

	var_69_0:destroyChildren()
	table.sort(vipGroups, function(arg_70_0, arg_70_1)
		return arg_70_0[2] < arg_70_1[2]
	end)

	for iter_69_0, iter_69_1 in pairs(vipGroups) do
		local var_69_1 = getPlayersByGroup(iter_69_1[1])

		if #var_69_1 == 0 then
			-- block empty
		else
			local var_69_2 = g_ui.createWidget("VipGroupList", var_69_0)

			var_69_2.group:setText(short_text(iter_69_1[2], 18))

			if #iter_69_1[2] >= 18 then
				var_69_2:setTooltip(iter_69_1[2])
			end

			var_69_2:setId("group-" .. iter_69_1[1])

			var_69_2.onMousePress = onVipListLabelMousePress
			var_69_2.groupId = iter_69_1[1]
			var_69_2.ediatable = iter_69_1[3]

			local var_69_3 = 0

			for iter_69_2, iter_69_3 in pairs(var_69_1) do
				local var_69_4 = g_ui.createWidget("VipListLabel", var_69_2.panel)

				var_69_4.onMousePress = onVipListLabelMousePress

				var_69_4:setId("vip" .. iter_69_3.playerId)
				var_69_4:setText(short_text(iter_69_3.playerName, 17))
				var_69_4:setTooltip(tr("Name: %s\nStatus: %s", iter_69_3.playerName, var_0_1[iter_69_3.vipState]))
				var_69_4:setImageClip(torect(iter_69_3.icon * 12 .. " 0 12 12"))

				var_69_4.iconId = iter_69_3.icon
				var_69_4.notifyLogin = iter_69_3.hasNotify
				var_69_4.vipState = iter_69_3.vipState
				var_69_4.realName = iter_69_3.playerName
				var_69_4.comment = iter_69_3.vipDesc
				var_69_4.partyPending = iter_69_3.partyPending

				g_mouse.bindPress(var_69_4, function(arg_71_0, arg_71_1)
					if g_keyboard.isShiftPressed() then
						g_game.talk(tr("exiva \"%s\"", iter_69_3.playerName))
					end
				end)
				setVipState(var_69_4, iter_69_3.vipState, step)
				var_69_4:setPhantom(false)
				connect(var_69_4, {
					onDoubleClick = function()
						g_game.openPrivateChannel(var_69_4.realName)

						return true
					end
				})

				if iter_69_3.vipState == VipState.Offline and var_0_0.hideOfflineVips then
					var_69_4:setVisible(false)
				else
					var_69_3 = var_69_3 + 1

					var_69_2:setSize("156 " .. var_69_2:getHeight() + 16)
				end

				local var_69_5 = iter_69_3.playerName:lower()
				local var_69_6 = var_69_2.panel:getChildCount()
				local var_69_7 = getSortedBy()

				for iter_69_4 = 1, var_69_6 do
					local var_69_8 = var_69_2.panel:getChildByIndex(iter_69_4)
					local var_69_9 = iter_69_3.vipState == VipState.Online and var_69_8.vipState ~= VipState.Online and var_69_7 == "byState"
					local var_69_10 = false

					if var_69_7 == "byState" and not var_69_9 and iter_69_3.vipState == VipState.Online == (var_69_8.vipState == VipState.Online) and var_69_5 < var_69_8:getText():lower() then
						var_69_10 = true
					end

					local var_69_11 = var_69_4.iconId > var_69_8.iconId and var_69_7 == "byType"
					local var_69_12 = false

					if var_69_7 == "byName" and var_69_5 < var_69_8:getText():lower() then
						var_69_12 = true
					end

					if var_69_9 or var_69_10 or var_69_11 or var_69_12 then
						var_69_2.panel:moveChildToIndex(var_69_4, iter_69_4)

						break
					end
				end
			end

			if var_69_3 == 0 then
				var_69_2:hide()
			end
		end
	end

	local var_69_13 = getPlayersNoGroup()
	local var_69_14 = g_ui.createWidget("VipGroupList", var_69_0)

	var_69_14.onMousePress = onVipListLabelMousePress

	var_69_14:setId("group")

	local var_69_15 = 0

	for iter_69_5, iter_69_6 in pairs(var_69_13) do
		local var_69_16 = g_ui.createWidget("VipListLabel", var_69_14.panel)

		var_69_16.onMousePress = onVipListLabelMousePress

		var_69_16:setId("vip" .. iter_69_6.playerId)
		var_69_16:setText(short_text(iter_69_6.playerName, 17))
		var_69_16:setTooltip(tr("Name: %s\nStatus: %s", iter_69_6.playerName, var_0_1[iter_69_6.vipState]))
		var_69_16:setImageClip(torect(iter_69_6.icon * 12 .. " 0 12 12"))

		var_69_16.iconId = iter_69_6.icon
		var_69_16.notifyLogin = iter_69_6.hasNotify
		var_69_16.vipState = iter_69_6.vipState
		var_69_16.realName = iter_69_6.playerName
		var_69_16.comment = iter_69_6.vipDesc
		var_69_16.partyPending = iter_69_6.partyPending

		g_mouse.bindPress(var_69_16, function(arg_73_0, arg_73_1)
			if g_keyboard.isShiftPressed() then
				g_game.talk(tr("exiva \"%s\"", iter_69_6.playerName))
			end
		end)
		setVipState(var_69_16, iter_69_6.vipState, step)
		var_69_16:setPhantom(false)
		connect(var_69_16, {
			onDoubleClick = function()
				g_game.openPrivateChannel(var_69_16.realName)

				return true
			end
		})

		if iter_69_6.vipState == VipState.Offline and var_0_0.hideOfflineVips then
			var_69_16:setVisible(false)
		else
			var_69_15 = var_69_15 + 1

			var_69_14:setSize("156 " .. var_69_14:getHeight() + 15)
		end

		local var_69_17 = iter_69_6.playerName:lower()
		local var_69_18 = var_69_14.panel:getChildCount()
		local var_69_19 = getSortedBy()

		for iter_69_7 = 1, var_69_18 do
			local var_69_20 = var_69_14.panel:getChildByIndex(iter_69_7)
			local var_69_21 = iter_69_6.vipState == VipState.Online and var_69_20.vipState ~= VipState.Online and var_69_19 == "byState"
			local var_69_22 = false

			if var_69_19 == "byState" and not var_69_21 and iter_69_6.vipState == VipState.Online == (var_69_20.vipState == VipState.Online) and var_69_17 < var_69_20:getText():lower() then
				var_69_22 = true
			end

			local var_69_23 = var_69_16.iconId > var_69_20.iconId and var_69_19 == "byType"
			local var_69_24 = false

			if var_69_19 == "byName" and var_69_17 < var_69_20:getText():lower() then
				var_69_24 = true
			end

			if var_69_21 or var_69_22 or var_69_23 or var_69_24 then
				var_69_14.panel:moveChildToIndex(var_69_16, iter_69_7)

				break
			end
		end
	end

	if var_69_15 == 0 then
		var_69_14:hide()
	end
end

function getPlayersByGroup(arg_75_0)
	local var_75_0 = {}

	for iter_75_0, iter_75_1 in pairs(vipCache) do
		if iter_75_1.vipGroups and table.contains(iter_75_1.vipGroups, arg_75_0) then
			table.insert(var_75_0, iter_75_1)
		end
	end

	return var_75_0
end

function getPlayersNoGroup()
	local var_76_0 = {}

	for iter_76_0, iter_76_1 in pairs(vipCache) do
		if not iter_76_1.vipGroups or #iter_76_1.vipGroups == 0 then
			table.insert(var_76_0, iter_76_1)
		end
	end

	return var_76_0
end

function onPlayerLoad(arg_77_0)
	if arg_77_0.contentHeight == nil then
		var_0_0 = {
			contentMaximized = 0,
			contentHeight = 0,
			showGrouped = false,
			hideOfflineVips = false,
			vipSortOrder = {}
		}
	else
		var_0_0 = arg_77_0
	end
end
