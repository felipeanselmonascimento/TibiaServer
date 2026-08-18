InventorySlotStyles = {
	[InventorySlotHead] = "HeadSlot",
	[InventorySlotNeck] = "NeckSlot",
	[InventorySlotBack] = "BackSlot",
	[InventorySlotBody] = "BodySlot",
	[InventorySlotRight] = "RightSlot",
	[InventorySlotLeft] = "LeftSlot",
	[InventorySlotLeg] = "LegSlot",
	[InventorySlotFeet] = "FeetSlot",
	[InventorySlotFinger] = "FingerSlot",
	[InventorySlotAmmo] = "AmmoSlot"
}
inventoryWindow = nil
inventoryPanel = nil
inventoryButton = nil
purseButton = nil
combatControlsWindow = nil
chaseModeButton = nil
safeFightButton = nil
chaseModeRadioGroup = nil
chaseModeStandBox = nil
chaseModeChaseBox = nil
buttonPvp = nil
pvpModesPanel = nil
soulLabel = nil
capLabel = nil
conditionPanel = nil
slotValue = {}
pvpModeCheckBox = nil
doveModeWidget = nil
whiteModeWidget = nil
yellowModeWidget = nil
redModeWidget = nil

function init()
	connect(LocalPlayer, {
		onInventoryChange = onInventoryChange,
		onBlessingsChange = onBlessingsChange
	})

	inventoryWindow = g_ui.loadUI("inventory", m_interface.getRightPanel())

	inventoryWindow:disableResize()

	inventoryPanel = inventoryWindow:getChildById("contentsPanel")

	inventoryWindow:setHeight(167)

	purseButton = inventoryWindow:recursiveGetChildById("purseButton")

	function purseButton.onClick()
		local var_2_0 = g_game.getLocalPlayer()

		if not var_2_0 then
			return
		end

		local var_2_1 = var_2_0:getInventoryItem(InventorySlotPurse)

		if var_2_1 then
			g_game.use(var_2_1)
		end
	end

	chaseModeStandBox = inventoryWindow:recursiveGetChildById("chaseModeBoxStand")
	chaseModeChaseBox = inventoryWindow:recursiveGetChildById("chaseModeBoxChase")
	chaseModeButton = inventoryWindow:recursiveGetChildById("chaseModeBox")
	safeFightButton = inventoryWindow:recursiveGetChildById("safeFightBox")
	buttonPvp = inventoryWindow:recursiveGetChildById("openPvpButton")
	pvpModesPanel = inventoryWindow:recursiveGetChildById("pvpModesPanel")
	doveModeWidget = inventoryWindow:recursiveGetChildById("doveMode")
	doveModeWidget.pvpMode = PVPWhiteDove
	whiteModeWidget = inventoryWindow:recursiveGetChildById("whiteMode")
	whiteModeWidget.pvpMode = PVPWhiteHand
	yellowModeWidget = inventoryWindow:recursiveGetChildById("yellowMode")
	yellowModeWidget.pvpMode = PVPYellowHand
	redModeWidget = inventoryWindow:recursiveGetChildById("redMode")
	redModeWidget.pvpMode = PVPRedFist
	pvpModeCheckBox = UIRadioGroup.create()

	pvpModeCheckBox:addWidget(doveModeWidget)
	pvpModeCheckBox:addWidget(whiteModeWidget)
	pvpModeCheckBox:addWidget(yellowModeWidget)
	pvpModeCheckBox:addWidget(redModeWidget)

	pvpModeCheckBox.onSelectionChange = onSelectionChangePvp

	pvpModeCheckBox:selectWidget(doveModeWidget)

	whiteDoveBox = inventoryWindow:recursiveGetChildById("doveMode")
	whiteHandBox = inventoryWindow:recursiveGetChildById("whiteMode")
	yellowHandBox = inventoryWindow:recursiveGetChildById("yellowMode")
	redFistBox = inventoryWindow:recursiveGetChildById("redMode")
	chaseModeRadioGroup = UIRadioGroup.create()

	chaseModeRadioGroup:addWidget(chaseModeStandBox)
	chaseModeRadioGroup:addWidget(chaseModeChaseBox)
	connect(chaseModeRadioGroup, {
		onSelectionChange = onSetChaseMode
	})
	connect(safeFightButton, {
		onCheckChange = onSetSafeFight
	})

	if buttonPvp then
		connect(buttonPvp, {
			onClick = onOpenPvpButtonClick
		})
	end

	connect(g_game, {
		onGameStart = online,
		onChaseModeChange = update,
		onSafeFightChange = update,
		onPVPModeChange = update,
		onWalk = check,
		onAutoWalk = check
	})

	if g_game.isOnline() then
		online()
	end

	soulLabel = inventoryWindow:recursiveGetChildById("soulLabel")
	capLabel = inventoryWindow:recursiveGetChildById("capLabel")
	conditionPanel = inventoryWindow:recursiveGetChildById("conditionPanel")

	m_settings.ConditionsHUD:startInventoryPanel(conditionPanel)
	connect(LocalPlayer, {
		onSoulChange = onSoulChange,
		onTotalCapacityChange = onTotalCapacityChange,
		onBaseCapacityChange = onBaseCapacityChange,
		onFreeCapacityChange = onFreeCapacityChange
	})
	refresh()
	inventoryWindow:setup()
	inventoryWindow:open()
end

function terminate()
	disconnect(LocalPlayer, {
		onInventoryChange = onInventoryChange,
		onBlessingsChange = onBlessingsChange
	})

	if g_game.isOnline() then
		offline()
	end

	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline,
		onChaseModeChange = update,
		onSafeFightChange = update,
		onPVPModeChange = update,
		onWalk = check,
		onAutoWalk = check
	})
	disconnect(LocalPlayer, {
		onSoulChange = onSoulChange,
		onTotalCapacityChange = onTotalCapacityChange,
		onBaseCapacityChange = onBaseCapacityChange,
		onFreeCapacityChange = onFreeCapacityChange
	})
	inventoryWindow:destroy()

	if inventoryButton then
		inventoryButton:destroy()
	end
end

function getInventoryPanel()
	return inventoryPanel
end

function toggleAdventurerStyle(arg_5_0)
	for iter_5_0 = InventorySlotFirst, InventorySlotLast do
		local var_5_0 = inventoryPanel:getChildById("slot" .. iter_5_0)

		if var_5_0 then
			var_5_0:setOn(arg_5_0)
		end
	end
end

function refresh()
	local var_6_0 = g_game.getLocalPlayer()

	for iter_6_0 = InventorySlotFirst, InventorySlotPurse do
		if g_game.isOnline() then
			onInventoryChange(var_6_0, iter_6_0, var_6_0:getInventoryItem(iter_6_0))
		else
			onInventoryChange(var_6_0, iter_6_0, nil)
		end

		toggleAdventurerStyle(var_6_0 and Bit.hasBit(var_6_0:getBlessings(), Blessings.Adventurer) or false)
	end

	if var_6_0 then
		onSoulChange(var_6_0, var_6_0:getSoul())
		onFreeCapacityChange(var_6_0, var_6_0:getFreeCapacity())
		onBaseCapacityChange(var_6_0, var_6_0:getFreeCapacity())
		onTotalCapacityChange(var_6_0, var_6_0:getFreeCapacity())
	end

	purseButton:setVisible(not inventoryWindow.minimized)
end

function toggle()
	if not inventoryButton then
		return
	end

	if inventoryButton:isOn() then
		inventoryWindow:close()
		inventoryButton:setOn(false)
	else
		inventoryWindow:open()
		inventoryButton:setOn(true)
	end
end

function onMiniWindowClose()
	if not inventoryButton then
		return
	end

	inventoryButton:setOn(false)
end

function getLeftSlotItem()
	local var_9_0 = inventoryPanel:getChildById("slot6")

	if not var_9_0 then
		return nil
	end

	return var_9_0:getItem()
end

function configureMirror()
	local var_10_0 = inventoryPanel:getChildById("slot6"):getItem()
	local var_10_1 = inventoryPanel:getChildById("slot5")

	var_10_1:setFlipDirection(Flip.None)
	var_10_1.slot5Dual:setVisible(false)
	var_10_1:setPhantom(false)

	if not var_10_0 and var_10_1.clone then
		var_10_1:setStyle(InventorySlotStyles[5])
		var_10_1:setItem(nil)

		var_10_1.clone = false

		return
	elseif not var_10_0 then
		return
	end

	if not var_10_1.clone and var_10_1:getItem() then
		return
	end

	if var_10_0:isDualWielding() ~= 1 then
		var_10_1:setStyle(InventorySlotStyles[5])
		var_10_1:setItem(nil)

		var_10_1.clone = false

		return
	end

	var_10_1:setItemId(var_10_0:getId())
	var_10_1:setStyle("NoneInventoryItem")
	var_10_1:setFlipDirection(Flip.Horizontal)
	var_10_1.slot5Dual:setVisible(true)
	var_10_1:setPhantom(true)

	var_10_1.clone = true
end

function copyLeftHandToMirror()
	if not inventoryPanel:getChildById("slot6"):getItem() then
		return
	end

	if inventoryPanel:getChildById("slot5").clone then
		return
	end

	addEvent(function()
		configureMirror()
	end, 100)
end

function onInventoryChange(arg_13_0, arg_13_1, arg_13_2, arg_13_3)
	if arg_13_1 > InventorySlotPurse then
		return
	end

	if arg_13_1 == InventorySlotPurse then
		return
	end

	local var_13_0 = inventoryPanel:getChildById("slot" .. arg_13_1)

	var_13_0:setItemShader("")

	if arg_13_2 then
		var_13_0:setStyle("InventoryItem")
		var_13_0:setItem(arg_13_2)

		if arg_13_1 == 6 then
			addEvent(function()
				configureMirror()
			end, 100)
		elseif arg_13_1 == 5 then
			var_13_0.clone = false
		end

		updateFlags(arg_13_2, var_13_0)
	else
		if arg_13_1 == 6 then
			addEvent(function()
				configureMirror()
			end, 100)
		elseif arg_13_1 == 5 then
			copyLeftHandToMirror()
		end

		var_13_0:setStyle(InventorySlotStyles[arg_13_1])
		var_13_0.quicklootflags:setVisible(false)
		var_13_0:setItem(nil)
	end

	slotValue[arg_13_1] = arg_13_2
end

function SlotValue()
	return slotValue
end

function onBlessingsChange(arg_17_0, arg_17_1, arg_17_2, arg_17_3)
	local var_17_0 = Bit.hasBit(arg_17_1, Blessings.Adventurer)

	if var_17_0 ~= Bit.hasBit(arg_17_2, Blessings.Adventurer) then
		toggleAdventurerStyle(var_17_0)
	end

	local var_17_1 = "You are protected by the following blessings:"

	if Bit.hasBit(arg_17_1, bit.lshift(1, 1)) then
		var_17_1 = var_17_1 .. "\nTwist of Fate"
	end

	if Bit.hasBit(arg_17_1, bit.lshift(1, 2)) then
		var_17_1 = var_17_1 .. "\nWisdom of Solitude"
	end

	if Bit.hasBit(arg_17_1, bit.lshift(1, 3)) then
		var_17_1 = var_17_1 .. "\nSpark of the Phoenix"
	end

	if Bit.hasBit(arg_17_1, bit.lshift(1, 4)) then
		var_17_1 = var_17_1 .. "\nFire of the Suns"
	end

	if Bit.hasBit(arg_17_1, bit.lshift(1, 5)) then
		var_17_1 = var_17_1 .. "\nSpiritual Shielding"
	end

	if Bit.hasBit(arg_17_1, bit.lshift(1, 6)) then
		var_17_1 = var_17_1 .. "\nEmbrace of Tibia"
	end

	if Bit.hasBit(arg_17_1, bit.lshift(1, 7)) then
		var_17_1 = var_17_1 .. "\nHeart of the Mountain"
	end

	if Bit.hasBit(arg_17_1, bit.lshift(1, 8)) then
		var_17_1 = var_17_1 .. "\nBlood of the Mountain"
	end

	blessedButton = inventoryWindow:recursiveGetChildById("blessedButton")

	blessedButton:setTooltip(var_17_1)

	-- 4o arg do sinal (blessVisualState do 0x9C); getBlessingStatus nao existe na nossa engine
	local var_17_2 = arg_17_3 or 1

	if var_17_2 == 1 then
		blessedButton:setImageSource("/images/game/blessings/button-blessings-grey-idle")
	elseif var_17_2 == 2 then
		blessedButton:setImageSource("/images/game/blessings/button-blessings-gold-idle")
	elseif var_17_2 == 3 then
		blessedButton:setImageSource("/images/game/blessings/button-blessings-green-idle")
	end
end

function update()
	if g_game.getChaseMode() == ChaseOpponent then
		chaseModeRadioGroup:selectWidget(chaseModeChaseBox)
	else
		chaseModeRadioGroup:selectWidget(chaseModeStandBox)
	end

	local var_18_0 = g_game.isSafeFight()

	safeFightButton:setChecked(not var_18_0)

	if safeFightButton:isChecked() then
		safeFightButton:setTooltip(tr("Secure Mode Off: You are able to attack someone by targeting,\nregardless of your expert mode. You risk white, red and black\nskulls as well as a protection zone block."))
	else
		safeFightButton:setTooltip(tr("Secure Mode On: You are able to attack only those players\nyour expert mode allows. You risk skulls and protection zone\nblocks depending on your active expert mode."))
	end

	if buttonPvp then
		local var_18_1 = g_game.getCanChangePvpFrameOption()

		if not var_18_1 then
			pvpModesPanel:setVisible(false)
			buttonPvp:setChecked(false)
		end

		buttonPvp:setEnabled(var_18_1)
	end

	if g_game.getFeature(GamePVPMode) then
		local var_18_2 = g_game.getPVPMode()
		local var_18_3 = getPVPBoxByMode(var_18_2)
	end
end

function check()
	if m_settings.getOption("autoChaseOverride") and g_game.isAttacking() and g_game.getChaseMode() == ChaseOpponent then
		g_game.doThing(false)
		g_game.setChaseMode(DontChase)
		g_game.doThing(true)
	end
end

function online()
	if g_game.getLocalPlayer() then
		local var_20_0 = g_game.getCharacterName()
		local var_20_1 = g_settings.getNode("LastCombatControls")

		if g_game.getCanChangePvpFrameOption() then
			buttonPvp:setOn(true)
		else
			buttonPvp:setOn(false)
		end

		if not table.empty(var_20_1) and var_20_1[var_20_0] then
			local var_20_2 = var_20_1[var_20_0].chaseMode

			g_game.doThing(false)
			g_game.setChaseMode(var_20_2)
			g_game.doThing(true)
			g_game.doThing(false)
			g_game.setSafeFight(true)
			g_game.doThing(true)
			g_game.doThing(false)
			g_game.setPVPMode(0)
			g_game.doThing(true)
		end
	end

	update()
	refresh()
end

function offline()
	local var_21_0 = g_settings.getNode("LastCombatControls") or {}

	if g_game.getLocalPlayer() then
		var_21_0[g_game.getCharacterName()] = {
			chaseMode = g_game.getChaseMode()
		}

		g_settings.setNode("LastCombatControls", var_21_0)
	end
end

function onSetChaseMode(arg_22_0, arg_22_1)
	if arg_22_1 == nil then
		return
	end

	local var_22_0 = arg_22_1:getId()
	local var_22_1

	if var_22_0 == "chaseModeBoxChase" then
		var_22_1 = ChaseOpponent
	else
		var_22_1 = DontChase
	end

	g_game.doThing(false)
	g_game.setChaseMode(var_22_1)
	g_game.doThing(true)
end

function syncMinSafeFightClip()
	if inventoryWindow and inventoryWindow.minimized and safeFightButton then
		safeFightButton:setImageClip(safeFightButton:isChecked() and "0 20 20 20" or "0 0 20 20")
	end
end

function onSetSafeFight(arg_24_0, arg_24_1)
	g_game.doThing(false)
	g_game.setSafeFight(not arg_24_1)
	g_game.doThing(true)
	syncMinSafeFightClip()
end

function onSetPVPMode(arg_25_0, arg_25_1)
	if arg_25_1 == nil then
		return
	end

	local var_25_0 = arg_25_1:getId()
	local var_25_1 = PVPWhiteDove

	if var_25_0 == "whiteDoveBox" then
		var_25_1 = PVPWhiteDove
	elseif var_25_0 == "whiteHandBox" then
		var_25_1 = PVPWhiteHand
	elseif var_25_0 == "yellowHandBox" then
		var_25_1 = PVPYellowHand
	elseif var_25_0 == "redFistBox" then
		var_25_1 = PVPRedFist
	end

	g_game.setPVPMode(var_25_1)
end

function getPVPBoxByMode(arg_26_0)
	local var_26_0

	if arg_26_0 == PVPWhiteDove then
		var_26_0 = whiteDoveBox
	elseif arg_26_0 == PVPWhiteHand then
		var_26_0 = whiteHandBox
	elseif arg_26_0 == PVPYellowHand then
		var_26_0 = yellowHandBox
	elseif arg_26_0 == PVPRedFist then
		var_26_0 = redFistBox
	end

	return var_26_0
end

function onSoulChange(arg_27_0, arg_27_1)
	if not arg_27_1 then
		return
	end

	soulLabel:setText(tr("") .. arg_27_1)
end

function onFreeCapacityChange(arg_28_0, arg_28_1)
	if not arg_28_1 then
		return
	end

	arg_28_1 = math.floor(arg_28_1)

	capLabel.label:setText(tr("") .. (arg_28_1 > 100000 and tokformat(arg_28_1) or arg_28_1))

	if arg_28_1 == 0 then
		capLabel.label:setColor("$var-text-cip-store-red")
	-- verde = cap com bonus (total > base). total/base 0 = "ainda nao veio no 0xA1",
	-- nao e' bonus (o 0xA0 de protocolo novo nem traz total cap)
	elseif arg_28_0 and arg_28_0:getTotalCapacity() > 0 and arg_28_0:getBaseCapacity() > 0
		and arg_28_0:getTotalCapacity() ~= arg_28_0:getBaseCapacity() then
		capLabel.label:setColor("#44ad25")
	else
		capLabel.label:setColor("$var-text-cip-color")
	end
end

function onTotalCapacityChange(arg_29_0, arg_29_1)
	onFreeCapacityChange(arg_29_0, arg_29_0:getFreeCapacity())
end

function onBaseCapacityChange(arg_30_0, arg_30_1)
	onFreeCapacityChange(arg_30_0, arg_30_0:getFreeCapacity())
end

local function var_0_0(arg_31_0, arg_31_1)
	if not arg_31_0 then
		return
	end

	if arg_31_1.visible ~= nil then
		arg_31_0:setVisible(arg_31_1.visible)
	end

	if arg_31_1.style then
		arg_31_0:setStyle(arg_31_1.style)
	end

	if arg_31_1.size then
		arg_31_0:setSize(tosize(arg_31_1.size))
	end

	if arg_31_1.width then
		arg_31_0:setWidth(arg_31_1.width)
	end

	if arg_31_1.image then
		arg_31_0:setImageSource(arg_31_1.image)
	end

	if arg_31_1.clip then
		arg_31_0:setImageClip(arg_31_1.clip)
	end

	if arg_31_1.anchors then
		arg_31_0:breakAnchors()

		for iter_31_0, iter_31_1 in ipairs(arg_31_1.anchors) do
			arg_31_0:addAnchor(iter_31_1[1], iter_31_1[2], iter_31_1[3])
		end
	end

	local var_31_0 = arg_31_1.margins

	if var_31_0 then
		arg_31_0:setMarginTop(var_31_0.top or 0)
		arg_31_0:setMarginLeft(var_31_0.left or 0)
		arg_31_0:setMarginRight(var_31_0.right or 0)
		arg_31_0:setMarginBottom(var_31_0.bottom or 0)
	end
end

function onInventoryMinimize(arg_32_0)
	minimizeButton = inventoryWindow:recursiveGetChildById("minButton")

	minimizeButton:setOn(arg_32_0)

	capLabel = inventoryWindow:recursiveGetChildById("capLabel")
	conditionPanel = inventoryWindow:recursiveGetChildById("conditionPanel")
	stopButton = inventoryWindow:recursiveGetChildById("stopButton")
	blessedButton = inventoryWindow:recursiveGetChildById("blessedButton")
	openPvpButton = inventoryWindow:recursiveGetChildById("openPvpButton")
	pvpModesPanel = inventoryWindow:recursiveGetChildById("pvpModesPanel")

	if inventoryWindow.stopOriginalWidth == nil then
		inventoryWindow.stopOriginalWidth = stopButton:getWidth()
	end

	for iter_32_0 = 1, 10 do
		local var_32_0 = inventoryWindow:recursiveGetChildById("slot" .. iter_32_0)

		if arg_32_0 then
			var_32_0:hide()
		else
			var_32_0:show()
		end
	end

	inventoryWindow.minimized = arg_32_0

	inventoryWindow:setHeight(arg_32_0 and 65 or 167)

	local var_32_1

	if arg_32_0 then
		var_32_1 = {
			{
				capLabel,
				{
					margins = {
						top = -120,
						left = -60
					}
				}
			},
			{
				soulLabel,
				{
					margins = {
						top = -99,
						left = 14
					}
				}
			},
			{
				purseButton,
				{
					visible = false
				}
			},
			{
				blessedButton,
				{
					anchors = {
						{
							AnchorBottom,
							"parent",
							AnchorBottom
						},
						{
							AnchorLeft,
							"parent",
							AnchorLeft
						}
					},
					margins = {
						bottom = 5,
						left = 9
					}
				}
			},
			{
				openPvpButton,
				{
					style = "MinPvpBox",
					anchors = {
						{
							AnchorLeft,
							"parent",
							AnchorLeft
						},
						{
							AnchorBottom,
							"parent",
							AnchorBottom
						}
					},
					margins = {
						left = 4,
						bottom = 15
					}
				}
			},
			{
				chaseModeStandBox,
				{
					anchors = {
						{
							AnchorTop,
							"parent",
							AnchorTop
						},
						{
							AnchorLeft,
							"capLabel",
							AnchorRight
						}
					},
					margins = {
						top = 5,
						left = 3
					}
				}
			},
			{
				chaseModeChaseBox,
				{
					anchors = {
						{
							AnchorTop,
							"chaseModeBoxStand",
							AnchorTop
						},
						{
							AnchorLeft,
							"chaseModeBoxStand",
							AnchorRight
						}
					},
					margins = {
						left = 3
					}
				}
			},
			{
				safeFightButton,
				{
					style = "MinSafeFightBox",
					visible = true,
					anchors = {
						{
							AnchorTop,
							"chaseModeBoxChase",
							AnchorTop
						},
						{
							AnchorLeft,
							"chaseModeBoxChase",
							AnchorRight
						}
					},
					margins = {
						left = 3
					}
				}
			},
			{
				stopButton,
				{
					width = 42,
					anchors = {
						{
							AnchorBottom,
							"parent",
							AnchorBottom
						},
						{
							AnchorRight,
							"parent",
							AnchorRight
						}
					},
					margins = {
						right = 15,
						bottom = 1
					}
				}
			},
			{
				conditionPanel,
				{
					anchors = {
						{
							AnchorBottom,
							"parent",
							AnchorBottom
						},
						{
							AnchorLeft,
							"parent",
							AnchorLeft
						},
						{
							AnchorRight,
							"stopButton",
							AnchorLeft
						}
					},
					margins = {
						left = 18,
						bottom = 1,
						right = 10
					}
				}
			},
			{
				pvpModesPanel,
				{
					size = "89 20",
					anchors = {
						{
							AnchorTop,
							"chaseModeBoxStand",
							AnchorBottom
						},
						{
							AnchorLeft,
							"chaseModeBoxStand",
							AnchorLeft
						}
					},
					margins = {
						top = 2
					}
				}
			},
			{
				doveModeWidget,
				{
					margins = {},
					anchors = {
						{
							AnchorTop,
							"parent",
							AnchorTop
						},
						{
							AnchorLeft,
							"parent",
							AnchorLeft
						}
					}
				}
			},
			{
				whiteModeWidget,
				{
					margins = {
						left = 3
					},
					anchors = {
						{
							AnchorTop,
							"doveMode",
							AnchorTop
						},
						{
							AnchorLeft,
							"doveMode",
							AnchorRight
						}
					}
				}
			},
			{
				yellowModeWidget,
				{
					margins = {
						left = 3
					},
					anchors = {
						{
							AnchorTop,
							"whiteMode",
							AnchorTop
						},
						{
							AnchorLeft,
							"whiteMode",
							AnchorRight
						}
					}
				}
			},
			{
				redModeWidget,
				{
					margins = {
						left = 3
					},
					anchors = {
						{
							AnchorTop,
							"yellowMode",
							AnchorTop
						},
						{
							AnchorLeft,
							"yellowMode",
							AnchorRight
						}
					}
				}
			}
		}
	else
		var_32_1 = {
			{
				capLabel,
				{
					margins = {
						top = 4
					}
				}
			},
			{
				soulLabel,
				{
					margins = {
						top = 4
					}
				}
			},
			{
				purseButton,
				{
					visible = true,
					anchors = {
						{
							AnchorLeft,
							"slot3",
							AnchorLeft
						},
						{
							AnchorBottom,
							"slot3",
							AnchorTop
						}
					},
					margins = {
						bottom = 3
					}
				}
			},
			{
				blessedButton,
				{
					anchors = {
						{
							AnchorTop,
							"minButton",
							AnchorTop
						},
						{
							AnchorLeft,
							"minButton",
							AnchorRight
						}
					},
					margins = {
						left = 4
					}
				}
			},
			{
				openPvpButton,
				{
					style = "PvpModeBox",
					anchors = {
						{
							AnchorLeft,
							"chaseModeBoxChase",
							AnchorLeft
						},
						{
							AnchorTop,
							"chaseModeBoxChase",
							AnchorBottom
						}
					},
					margins = {
						top = 4
					}
				}
			},
			{
				chaseModeStandBox,
				{
					anchors = {
						{
							AnchorLeft,
							"slot3",
							AnchorRight
						},
						{
							AnchorTop,
							"slot3",
							AnchorTop
						}
					},
					margins = {
						left = 8,
						top = -14
					}
				}
			},
			{
				chaseModeChaseBox,
				{
					anchors = {
						{
							AnchorLeft,
							"chaseModeBoxStand",
							AnchorLeft
						},
						{
							AnchorTop,
							"chaseModeBoxStand",
							AnchorBottom
						}
					},
					margins = {
						top = 4
					}
				}
			},
			{
				safeFightButton,
				{
					style = "SafeFightBox",
					visible = true,
					anchors = {
						{
							AnchorLeft,
							"openPvpButton",
							AnchorLeft
						},
						{
							AnchorTop,
							"openPvpButton",
							AnchorBottom
						}
					},
					margins = {
						top = 6
					}
				}
			},
			{
				conditionPanel,
				{
					anchors = {
						{
							AnchorTop,
							"slot8",
							AnchorBottom
						},
						{
							AnchorLeft,
							"slot6",
							AnchorLeft
						},
						{
							AnchorRight,
							"slot5",
							AnchorRight
						}
					},
					margins = {
						top = 3
					}
				}
			},
			{
				pvpModesPanel,
				{
					size = "42 43",
					anchors = {
						{
							AnchorLeft,
							"safeFightBox",
							AnchorLeft
						},
						{
							AnchorTop,
							"safeFightBox",
							AnchorBottom
						}
					},
					margins = {
						top = 7
					}
				}
			},
			{
				doveModeWidget,
				{
					margins = {},
					anchors = {
						{
							AnchorTop,
							"parent",
							AnchorTop
						},
						{
							AnchorLeft,
							"parent",
							AnchorLeft
						}
					}
				}
			},
			{
				whiteModeWidget,
				{
					margins = {
						left = 3
					},
					anchors = {
						{
							AnchorTop,
							"doveMode",
							AnchorTop
						},
						{
							AnchorLeft,
							"doveMode",
							AnchorRight
						}
					}
				}
			},
			{
				yellowModeWidget,
				{
					margins = {},
					anchors = {
						{
							AnchorBottom,
							"parent",
							AnchorBottom
						},
						{
							AnchorLeft,
							"parent",
							AnchorLeft
						}
					}
				}
			},
			{
				redModeWidget,
				{
					margins = {
						left = 3
					},
					anchors = {
						{
							AnchorTop,
							"yellowMode",
							AnchorTop
						},
						{
							AnchorLeft,
							"yellowMode",
							AnchorRight
						}
					}
				}
			},
			{
				stopButton,
				{
					width = inventoryWindow.stopOriginalWidth or 46,
					anchors = {
						{
							AnchorTop,
							"openPvpButton",
							AnchorBottom
						},
						{
							AnchorLeft,
							"openPvpButton",
							AnchorLeft
						}
					},
					margins = {
						top = 82
					}
				}
			}
		}
	end

	for iter_32_1, iter_32_2 in ipairs(var_32_1) do
		var_0_0(iter_32_2[1], iter_32_2[2])
	end

	syncMinSafeFightClip()
end

function openBlessedWindow()
	g_game.requestBless()
end

function move(arg_34_0, arg_34_1, arg_34_2)
	addEvent(function()
		inventoryWindow:setParent(arg_34_0)
		inventoryWindow:open()

		if arg_34_2 then
			onInventoryMinimize(arg_34_2)
		end
	end)

	return inventoryWindow
end

function onOpenPvpButtonClick(arg_36_0)
	if not g_game.getCanChangePvpFrameOption() then
		return
	end

	pvpModesPanel:setVisible(not pvpModesPanel:isVisible())
	buttonPvp:setChecked(pvpModesPanel:isVisible())
end

function onSelectionChangePvp(arg_37_0, arg_37_1)
	g_game.setPVPMode(arg_37_1.pvpMode)
end

function getConditionPanel()
	return conditionPanel
end

function onLeftSlotChange(arg_39_0)
	if not g_game.isOnline() then
		return
	end

	modules.game_topbar.onUpdateProficiencyWidget(arg_39_0 == 0)
end
