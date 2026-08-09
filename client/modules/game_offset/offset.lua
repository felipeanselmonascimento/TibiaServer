OffsetEditor = OffsetEditor or {}

local var_0_0 = OffsetEditor

var_0_0.window = nil
var_0_0.tabBar = nil
var_0_0.toggleButton = nil
var_0_0.syncEvent = nil
var_0_0.effectEvent = nil
var_0_0.editing = false
var_0_0.dirty = false
var_0_0.clipboard = nil
var_0_0.ui = {}
var_0_0.state = {
	offsetActive = false,
	effectInterval = 200
}
var_0_0.data = {
	OutfitOffset = {},
	EffectOffset = {},
	ItemsOffset = {}
}
var_0_0.outfitIndex = {}
var_0_0.effectIndex = {}
var_0_0.itemIndex = {}
var_0_0.outfitTypes = {}
var_0_0.effectTypes = {}
var_0_0.itemTypes = {}
var_0_0.allOutfitIds = {}
var_0_0.allEffectIds = {}
var_0_0.allItemIds = {}
var_0_0.currentOutfitIdx = 0
var_0_0.currentEffectIdx = 0
var_0_0.currentItemIdx = 0

function var_0_0.toNumber(arg_1_0)
	if arg_1_0 == nil then
		return nil
	end

	return tonumber(arg_1_0)
end

function var_0_0.deepCopy(arg_2_0)
	if type(arg_2_0) ~= "table" then
		return arg_2_0
	end

	local var_2_0 = {}

	for iter_2_0, iter_2_1 in pairs(arg_2_0) do
		var_2_0[iter_2_0] = var_0_0.deepCopy(iter_2_1)
	end

	return var_2_0
end

function var_0_0.isTextEditFocused()
	local var_3_0 = g_ui.getFocusedWidget()

	if not var_3_0 then
		return false
	end

	return var_3_0:getClassName() == "UITextEdit"
end

function var_0_0.markDirty()
	if not var_0_0.dirty then
		var_0_0.dirty = true

		var_0_0.updateDirtyIndicator()
	end
end

function var_0_0.clearDirty()
	var_0_0.dirty = false

	var_0_0.updateDirtyIndicator()
end

function var_0_0.updateDirtyIndicator()
	if not var_0_0.window then
		return
	end

	local var_6_0 = var_0_0.window:recursiveGetChildById("dirtyIndicator")

	if var_6_0 then
		var_6_0:setText(var_0_0.dirty and "* unsaved" or "")
	end
end

function var_0_0.loadFromJson()
	local var_7_0 = loadJsonStruct("/data/json/offsets.json", false)

	if not var_7_0 then
		g_logger.info("[game_offset] No offsets.json found or failed to parse")

		return
	end

	var_0_0.data.OutfitOffset = var_7_0.OutfitOffset or {}
	var_0_0.data.EffectOffset = var_7_0.EffectOffset or {}
	var_0_0.data.ItemsOffset = var_7_0.ItemsOffset or {}

	var_0_0.rebuildIndexes()
	var_0_0.clearDirty()
end

function var_0_0.rebuildIndexes()
	var_0_0.outfitIndex = {}
	var_0_0.outfitTypes = {}

	for iter_8_0, iter_8_1 in ipairs(var_0_0.data.OutfitOffset) do
		if iter_8_1.data and iter_8_1.data.type then
			var_0_0.outfitIndex[iter_8_1.data.type] = iter_8_1.data

			table.insert(var_0_0.outfitTypes, iter_8_1.data.type)
		end
	end

	table.sort(var_0_0.outfitTypes)

	var_0_0.effectIndex = {}
	var_0_0.effectTypes = {}

	for iter_8_2, iter_8_3 in ipairs(var_0_0.data.EffectOffset) do
		if iter_8_3.data and iter_8_3.data.type then
			var_0_0.effectIndex[iter_8_3.data.type] = iter_8_3.data

			table.insert(var_0_0.effectTypes, iter_8_3.data.type)
		end
	end

	table.sort(var_0_0.effectTypes)

	var_0_0.itemIndex = {}
	var_0_0.itemTypes = {}

	for iter_8_4, iter_8_5 in ipairs(var_0_0.data.ItemsOffset) do
		if iter_8_5.data and iter_8_5.data.type then
			var_0_0.itemIndex[iter_8_5.data.type] = iter_8_5.data

			table.insert(var_0_0.itemTypes, iter_8_5.data.type)
		end
	end

	table.sort(var_0_0.itemTypes)
	var_0_0.refreshAllDatIds()

	if var_0_0.currentOutfitIdx < 1 and #var_0_0.allOutfitIds > 0 then
		var_0_0.currentOutfitIdx = 1
	end

	if var_0_0.currentEffectIdx < 1 and #var_0_0.allEffectIds > 0 then
		var_0_0.currentEffectIdx = 1
	end

	if var_0_0.currentItemIdx < 1 and #var_0_0.itemTypes > 0 then
		var_0_0.currentItemIdx = 1
	end
end

function var_0_0.collectDatIds(arg_9_0)
	local var_9_0 = {}
	local var_9_1 = {}
	local var_9_2 = g_things.getThingTypes(arg_9_0)

	if var_9_2 then
		for iter_9_0, iter_9_1 in ipairs(var_9_2) do
			local var_9_3 = iter_9_1:getId()

			if var_9_3 and var_9_3 > 0 and not var_9_1[var_9_3] then
				var_9_1[var_9_3] = true

				table.insert(var_9_0, var_9_3)
			end
		end
	end

	table.sort(var_9_0)

	return var_9_0
end

function var_0_0.refreshAllDatIds()
	var_0_0.allOutfitIds = var_0_0.collectDatIds(ThingCategoryCreature)
	var_0_0.allEffectIds = var_0_0.collectDatIds(ThingCategoryEffect)
end

function var_0_0.jsonPretty(arg_11_0, arg_11_1)
	arg_11_1 = arg_11_1 or ""

	local var_11_0 = arg_11_1 .. "    "

	if type(arg_11_0) ~= "table" then
		if type(arg_11_0) == "string" then
			return "\"" .. arg_11_0:gsub("\"", "\\\"") .. "\""
		end

		if type(arg_11_0) == "boolean" then
			return tostring(arg_11_0)
		end

		if type(arg_11_0) == "number" then
			return string.format("%.14g", arg_11_0)
		end

		return "null"
	end

	if rawget(arg_11_0, 1) ~= nil or next(arg_11_0) == nil then
		if #arg_11_0 == 0 then
			return "[]"
		end

		local var_11_1 = {}

		for iter_11_0, iter_11_1 in ipairs(arg_11_0) do
			table.insert(var_11_1, var_11_0 .. var_0_0.jsonPretty(iter_11_1, var_11_0))
		end

		return "[\n" .. table.concat(var_11_1, ",\n") .. "\n" .. arg_11_1 .. "]"
	end

	local var_11_2 = {}

	for iter_11_2 in pairs(arg_11_0) do
		table.insert(var_11_2, iter_11_2)
	end

	table.sort(var_11_2)

	if #var_11_2 == 0 then
		return "{}"
	end

	local var_11_3 = {}

	for iter_11_3, iter_11_4 in ipairs(var_11_2) do
		table.insert(var_11_3, var_11_0 .. "\"" .. iter_11_4 .. "\": " .. var_0_0.jsonPretty(arg_11_0[iter_11_4], var_11_0))
	end

	return "{\n" .. table.concat(var_11_3, ",\n") .. "\n" .. arg_11_1 .. "}"
end

function var_0_0.saveToJson()
	local var_12_0 = {
		OutfitOffset = {},
		EffectOffset = {},
		ItemsOffset = {}
	}

	for iter_12_0, iter_12_1 in ipairs(var_0_0.outfitTypes) do
		local var_12_1 = var_0_0.outfitIndex[iter_12_1]

		if var_12_1 then
			table.insert(var_12_0.OutfitOffset, {
				data = var_12_1
			})
		end
	end

	for iter_12_2, iter_12_3 in ipairs(var_0_0.effectTypes) do
		local var_12_2 = var_0_0.effectIndex[iter_12_3]

		if var_12_2 then
			table.insert(var_12_0.EffectOffset, {
				data = var_12_2
			})
		end
	end

	for iter_12_4, iter_12_5 in ipairs(var_0_0.itemTypes) do
		local var_12_3 = var_0_0.itemIndex[iter_12_5]

		if var_12_3 then
			table.insert(var_12_0.ItemsOffset, {
				data = var_12_3
			})
		end
	end

	local var_12_4 = var_0_0.jsonPretty(var_12_0)

	g_resources.writeFileContents("/data/json/offsets.json", var_12_4)
	var_0_0.clearDirty()
	g_logger.info("[game_offset] Offsets saved to /data/json/offsets.json")
end

function var_0_0.applyAllOffsets()
	for iter_13_0, iter_13_1 in ipairs(var_0_0.data.OutfitOffset) do
		if iter_13_1.data then
			var_0_0.applyCreatureOffset(iter_13_1.data)
		end
	end

	for iter_13_2, iter_13_3 in ipairs(var_0_0.data.EffectOffset) do
		if iter_13_3.data then
			var_0_0.applyEffectOffset(iter_13_3.data)
		end
	end

	for iter_13_4, iter_13_5 in ipairs(var_0_0.data.ItemsOffset) do
		if iter_13_5.data then
			var_0_0.applyItemOffset(iter_13_5.data)
		end
	end
end

function var_0_0.applyCreatureOffset(arg_14_0)
	if not arg_14_0 or not arg_14_0.type then
		return
	end

	local var_14_0 = g_things.getThingType(arg_14_0.type, ThingCategoryCreature)

	if not var_14_0 then
		return
	end

	if arg_14_0.draw then
		var_14_0:setDrawOffset(topoint(string.format("%d %d", arg_14_0.draw.x, arg_14_0.draw.y)))
	end

	if arg_14_0.animated then
		var_14_0:setAnimatedTextOffset(topoint(string.format("%d %d", arg_14_0.animated.x, arg_14_0.animated.y)))
	end

	if arg_14_0.marktarget ~= nil then
		var_14_0:setCanBeMarked(arg_14_0.marktarget)
	end

	if arg_14_0.circletarget ~= nil then
		var_14_0:setCircleTargetFrame(arg_14_0.circletarget)
	end

	if arg_14_0.collision ~= nil then
		var_14_0:setServerCollisionSquare(arg_14_0.collision)
	end

	if arg_14_0.targetcustom then
		var_14_0:setCustomTargetFrame(arg_14_0.targetcustom)
	end

	if arg_14_0.targetoffset then
		var_14_0:setTargetFrameOffset(topoint(string.format("%d %d", arg_14_0.targetoffset.x, arg_14_0.targetoffset.y)))
	end

	if arg_14_0.targetscale then
		var_14_0:setTargetFrameScale(arg_14_0.targetscale)
	end
end

function var_0_0.applyEffectOffset(arg_15_0)
	if not arg_15_0 or not arg_15_0.type or not arg_15_0.draw then
		return
	end

	local var_15_0 = g_things.getThingType(arg_15_0.type, ThingCategoryEffect)

	if not var_15_0 then
		return
	end

	var_15_0:setDrawOffset(topoint(string.format("%d %d", arg_15_0.draw.x, arg_15_0.draw.y)))
end

function var_0_0.applyItemOffset(arg_16_0)
	if not arg_16_0 or not arg_16_0.type or not arg_16_0.draw then
		return
	end

	local var_16_0 = g_things.getThingType(arg_16_0.type, ThingCategoryItem)

	if not var_16_0 then
		return
	end

	var_16_0:setDrawOffset(topoint(string.format("%d %d", arg_16_0.draw.x, arg_16_0.draw.y)))
end

function var_0_0.isCreatureTab()
	return var_0_0.tabBar and var_0_0.ui.creature and var_0_0.tabBar:getCurrentTabPanel() == var_0_0.ui.creature.tab
end

function var_0_0.isEffectTab()
	return var_0_0.tabBar and var_0_0.ui.effect and var_0_0.tabBar:getCurrentTabPanel() == var_0_0.ui.effect.tab
end

function var_0_0.isItemTab()
	return var_0_0.tabBar and var_0_0.ui.item and var_0_0.tabBar:getCurrentTabPanel() == var_0_0.ui.item.tab
end

function var_0_0.refreshTab()
	if var_0_0.isCreatureTab() then
		var_0_0.refreshCreatureList()
		var_0_0.refreshCreatureFields()
	elseif var_0_0.isEffectTab() then
		var_0_0.refreshEffectList()
		var_0_0.refreshEffectFields()
	elseif var_0_0.isItemTab() then
		var_0_0.refreshItemList()
		var_0_0.refreshItemFields()
	end
end

function var_0_0.windowActive()
	return var_0_0.window and var_0_0.window:isVisible() and var_0_0.state.offsetActive
end

function var_0_0.updateFocusIndicator()
	if not var_0_0.ui.focusLabel then
		return
	end

	if var_0_0.state.offsetActive then
		var_0_0.ui.focusLabel:setText("Offset: ON")
		var_0_0.ui.focusLabel:setColor("#88ff88")
	else
		var_0_0.ui.focusLabel:setText("Offset: OFF")
		var_0_0.ui.focusLabel:setColor("#ff8888")
	end
end

function var_0_0.setOffsetActive(arg_23_0)
	var_0_0.state.offsetActive = arg_23_0 and true or false

	var_0_0.updateFocusIndicator()
end

function var_0_0.toggleOffsetActive()
	if not var_0_0.window or not var_0_0.window:isVisible() then
		return
	end

	var_0_0.setOffsetActive(not var_0_0.state.offsetActive)
end

function var_0_0.updateToggleButton()
	if var_0_0.toggleButton then
		var_0_0.toggleButton:setOn(var_0_0.window and var_0_0.window:isVisible())
	end
end

function var_0_0.adjustCurrentOffset(arg_26_0, arg_26_1)
	if var_0_0.isCreatureTab() then
		var_0_0.adjustCreatureDrawOffset(arg_26_0, arg_26_1)
	elseif var_0_0.isEffectTab() then
		var_0_0.adjustEffectDrawOffset(arg_26_0, arg_26_1)
	elseif var_0_0.isItemTab() then
		var_0_0.adjustItemDrawOffset(arg_26_0, arg_26_1)
	end
end

function var_0_0.shiftCurrentId(arg_27_0)
	if var_0_0.isCreatureTab() then
		var_0_0.shiftCreatureId(arg_27_0)
	elseif var_0_0.isEffectTab() then
		var_0_0.shiftEffectId(arg_27_0)
	elseif var_0_0.isItemTab() then
		var_0_0.shiftItemId(arg_27_0)
	end
end

function var_0_0.bindKeys()
	g_keyboard.bindKeyPress("Left", function()
		if not var_0_0.windowActive() or var_0_0.isTextEditFocused() then
			return
		end

		var_0_0.adjustCurrentOffset("x", -1)
	end)
	g_keyboard.bindKeyPress("Right", function()
		if not var_0_0.windowActive() or var_0_0.isTextEditFocused() then
			return
		end

		var_0_0.adjustCurrentOffset("x", 1)
	end)
	g_keyboard.bindKeyPress("Up", function()
		if not var_0_0.windowActive() or var_0_0.isTextEditFocused() then
			return
		end

		var_0_0.adjustCurrentOffset("y", -1)
	end)
	g_keyboard.bindKeyPress("Down", function()
		if not var_0_0.windowActive() or var_0_0.isTextEditFocused() then
			return
		end

		var_0_0.adjustCurrentOffset("y", 1)
	end)
	g_keyboard.bindKeyPress("Shift+Up", function()
		if not var_0_0.windowActive() then
			return
		end

		var_0_0.shiftCurrentId(1)
	end)
	g_keyboard.bindKeyPress("Shift+Down", function()
		if not var_0_0.windowActive() then
			return
		end

		var_0_0.shiftCurrentId(-1)
	end)
	g_keyboard.bindKeyDown("Ctrl+Shift+O", function()
		var_0_0.toggle()
	end)
	g_keyboard.bindKeyDown("Shift+Enter", function()
		var_0_0.toggleOffsetActive()
	end)
	g_keyboard.bindKeyDown("Ctrl+Enter", function()
		if not var_0_0.window or not var_0_0.window:isVisible() then
			return
		end

		var_0_0.saveToJson()
	end)
end

function var_0_0.unbindKeys()
	g_keyboard.unbindKeyPress("Left")
	g_keyboard.unbindKeyPress("Right")
	g_keyboard.unbindKeyPress("Up")
	g_keyboard.unbindKeyPress("Down")
	g_keyboard.unbindKeyPress("Shift+Up")
	g_keyboard.unbindKeyPress("Shift+Down")
	g_keyboard.unbindKeyDown("Ctrl+Shift+O")
	g_keyboard.unbindKeyDown("Shift+Enter")
	g_keyboard.unbindKeyDown("Ctrl+Enter")
end

function var_0_0.stopSync()
	removeEvent(var_0_0.syncEvent)

	var_0_0.syncEvent = nil
end

function var_0_0.runSync()
	var_0_0.stopSync()

	if not var_0_0.window or not var_0_0.window:isVisible() then
		return
	end

	local function var_40_0()
		if not var_0_0.window or not var_0_0.window:isVisible() then
			var_0_0.syncEvent = nil

			return
		end

		if var_0_0.isCreatureTab() then
			var_0_0.applyCreaturePreview()
		end

		var_0_0.syncEvent = scheduleEvent(var_40_0, 200)
	end

	var_40_0()
end

function var_0_0.stopEffectLoop()
	removeEvent(var_0_0.effectEvent)

	var_0_0.effectEvent = nil
end

function var_0_0.showEffect()
	if not var_0_0.window or not var_0_0.window:isVisible() or not var_0_0.isEffectTab() then
		return
	end

	local var_43_0 = var_0_0.getCurrentEffectType()

	if not var_43_0 then
		return
	end

	local var_43_1 = g_game.getLocalPlayer()

	if not var_43_1 then
		return
	end

	local var_43_2 = var_43_1:getPosition()

	if not var_43_2 then
		return
	end

	local var_43_3 = Effect.create()

	var_43_3:setId(var_43_0)
	g_map.addThing(var_43_3, var_43_2)
end

function var_0_0.runEffectLoop()
	var_0_0.stopEffectLoop()

	if not var_0_0.window or not var_0_0.window:isVisible() or not var_0_0.isEffectTab() then
		return
	end

	local function var_44_0()
		if not var_0_0.window or not var_0_0.window:isVisible() or not var_0_0.isEffectTab() then
			var_0_0.effectEvent = nil

			return
		end

		var_0_0.showEffect()

		var_0_0.effectEvent = scheduleEvent(var_44_0, var_0_0.state.effectInterval)
	end

	var_44_0()
end

function var_0_0.populateList(arg_46_0, arg_46_1, arg_46_2, arg_46_3, arg_46_4, arg_46_5)
	arg_46_0:destroyChildren()

	local var_46_0

	for iter_46_0, iter_46_1 in ipairs(arg_46_1) do
		local var_46_1 = tostring(iter_46_1)

		if not arg_46_4 or arg_46_4 == "" or var_46_1:find(arg_46_4, 1, true) then
			local var_46_2 = g_ui.createWidget("OffsetListLabel", arg_46_0)

			var_46_2.typeIndex = iter_46_0

			if arg_46_5 and arg_46_5[iter_46_1] then
				var_46_2:setText(var_46_1 .. " *")
				var_46_2:setColor("#e8c44a")
			else
				var_46_2:setText(var_46_1)
			end

			if iter_46_0 == arg_46_2 then
				var_46_0 = var_46_2
			end
		end
	end

	function arg_46_0.onChildFocusChange(arg_47_0, arg_47_1, arg_47_2)
		if arg_47_1 and arg_47_1.typeIndex then
			arg_46_3(arg_47_1.typeIndex)
		end
	end

	if var_46_0 then
		var_46_0:focus()
	end
end

function var_0_0.onGameStart()
	var_0_0.loadFromJson()
	var_0_0.applyAllOffsets()

	if var_0_0.window and var_0_0.window:isVisible() then
		var_0_0.refreshTab()
	end
end

function var_0_0.onDatLoaded()
	var_0_0.loadFromJson()
	var_0_0.applyAllOffsets()
end

function var_0_0.doInit()
	var_0_0.loadFromJson()

	if not DEVELOPERMODE then
		connect(g_game, {
			onGameStart = var_0_0.onGameStart
		})
		connect(g_things, {
			onLoadDat = var_0_0.onDatLoaded
		})

		return
	end

	g_ui.importStyle("offset_creature")
	g_ui.importStyle("offset_effect")

	var_0_0.window = g_ui.displayUI("offset")

	var_0_0.window:hide()

	local function var_50_0(arg_51_0)
		return var_0_0.window:recursiveGetChildById(arg_51_0)
	end

	var_0_0.tabBar = var_50_0("tabBar")
	var_0_0.ui.focusLabel = var_50_0("focusState")

	local var_50_1 = var_50_0("tabContent")

	var_0_0.initCreatureTab()
	var_0_0.initEffectTab()
	var_0_0.initItemTab()
	var_0_0.tabBar:setContentWidget(var_50_1)
	var_0_0.tabBar:addTab("Outfit", var_0_0.ui.creature.tab)
	var_0_0.tabBar:addTab("Effect", var_0_0.ui.effect.tab)
	var_0_0.tabBar:addTab("Item", var_0_0.ui.item.tab)

	function var_0_0.tabBar.onTabChange()
		scheduleEvent(function()
			if not var_0_0.window or not var_0_0.window:isVisible() then
				return
			end

			var_0_0.refreshTab()
			var_0_0.runEffectLoop()
		end, 1)
	end

	if modules.client_topmenu then
		var_0_0.toggleButton = modules.client_topmenu.addRightGameToggleButton("offsetButton", tr("Offset Editor") .. " (Ctrl+Shift+O)", "/images/topbuttons/debug", toggle, false, 99)
	end

	var_0_0.bindKeys()
	connect(g_game, {
		onGameStart = var_0_0.onGameStart,
		onGameEnd = hide
	})
	connect(g_things, {
		onLoadDat = var_0_0.onDatLoaded
	})
	var_0_0.setOffsetActive(false)
end

function var_0_0.doTerminate()
	disconnect(g_game, {
		onGameStart = var_0_0.onGameStart,
		onGameEnd = hide
	})
	disconnect(g_things, {
		onLoadDat = var_0_0.onDatLoaded
	})

	if not DEVELOPERMODE then
		return
	end

	var_0_0.unbindKeys()
	var_0_0.stopSync()
	var_0_0.stopEffectLoop()

	if var_0_0.toggleButton then
		var_0_0.toggleButton:destroy()

		var_0_0.toggleButton = nil
	end

	if var_0_0.window then
		var_0_0.window:destroy()

		var_0_0.window = nil
	end

	var_0_0.ui = {}
end

function var_0_0.doShow()
	if not var_0_0.window then
		return
	end

	var_0_0.loadFromJson()
	var_0_0.refreshTab()
	var_0_0.window:show()
	var_0_0.window:raise()
	var_0_0.window:focus()
	var_0_0.setOffsetActive(false)
	var_0_0.updateToggleButton()
	var_0_0.runSync()
	var_0_0.runEffectLoop()
end

function var_0_0.doHide()
	if not var_0_0.window then
		return
	end

	var_0_0.window:hide()
	var_0_0.stopSync()
	var_0_0.stopEffectLoop()
	var_0_0.setOffsetActive(false)
	var_0_0.updateToggleButton()
end

function var_0_0.toggle()
	if not var_0_0.window then
		return
	end

	if var_0_0.window:isVisible() then
		var_0_0.doHide()
	else
		var_0_0.doShow()
	end
end

function init()
	var_0_0.doInit()
end

function terminate()
	var_0_0.doTerminate()
end

function show()
	var_0_0.doShow()
end

function hide()
	var_0_0.doHide()
end

function toggle()
	var_0_0.toggle()
end

function save()
	var_0_0.saveToJson()
end
