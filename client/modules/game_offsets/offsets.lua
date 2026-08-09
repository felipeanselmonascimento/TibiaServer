local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7
local var_0_8 = {}
local var_0_9
local var_0_10
local var_0_11
local var_0_12
local var_0_13
local var_0_14 = {}

function init()
	scheduleEvent(loadOffsetsData, 200)

	if not DEVELOPERMODE then
		return
	end

	var_0_0 = g_ui.displayUI("creature_offsets")
	var_0_2 = var_0_0:recursiveGetChildById("offsetX")
	var_0_3 = var_0_0:recursiveGetChildById("offsetY")
	var_0_1 = var_0_0:recursiveGetChildById("outfitId")

	var_0_0:hide()
	connect(LocalPlayer, {
		onPositionChange = onPositionChange
	})
	g_keyboard.bindKeyDown("Ctrl+Alt+O", function()
		if not g_game.getLocalPlayer() then
			return
		end

		showOffset()
	end)
	connect(g_things, {
		onLoadDat = loadAll
	})
end

function loadAll()
	loadOffsets()
end

function loadOffsets()
	for iter_4_0, iter_4_1 in pairs(Offsets) do
		var_0_8[iter_4_1.id] = iter_4_1

		if g_things.getThingType(iter_4_1.id, ThingCategoryCreature) then
			-- block empty
		end
	end
end

function loadEffectsOffsets()
	for iter_5_0, iter_5_1 in pairs(OutfitEffects) do
		for iter_5_2, iter_5_3 in pairs(iter_5_1) do
			for iter_5_4, iter_5_5 in pairs(iter_5_3) do
				g_things.setOutfitEffectOffset(iter_5_0, iter_5_2, iter_5_4, iter_5_5)
			end
		end
	end
end

function terminate()
	if var_0_0 then
		var_0_0:destroy()

		var_0_0 = nil
	end

	g_keyboard.unbindKeyDown("Ctrl+Alt+O")
	disconnect(g_things, {
		onLoadDat = loadAll
	})
	disconnect(LocalPlayer, {
		onPositionChange = onPositionChange,
		onOutfitChange = onOutfitChange
	})
	removeEffect()
end

function removeEffect()
	if var_0_13 then
		g_map.removeThing(var_0_13)
		var_0_13:setLoop(false)
	end
end

function showOffset()
	local var_8_0 = var_0_0:recursiveGetChildById("creaturesOffset")

	var_8_0:destroyChildren()

	for iter_8_0, iter_8_1 in pairs(var_0_14.OutfitOffset) do
		local var_8_1 = iter_8_1.data

		if var_8_1 then
			local var_8_2 = g_ui.createWidget("ListLabel", var_8_0)
			local var_8_3 = iter_8_0 % 2 == 0 and "#414141" or "#484848"

			var_8_2:setText(string.format("Look: %s", var_8_1.type))
			var_8_2:setBackgroundColor(var_8_3)
			var_8_2:setId(var_8_1.type)

			var_8_2.data = var_8_1
		end
	end

	function var_8_0.onChildFocusChange(arg_9_0, arg_9_1, arg_9_2)
		onSelectOutfit(arg_9_0, arg_9_1, arg_9_2)
	end

	var_0_0:show()
end

function hideOffset()
	if not DEVELOPERMODE then
		return
	end

	var_0_0:hide()
	removeEffect()
end

function onSelectOutfit(arg_11_0, arg_11_1, arg_11_2)
	local var_11_0 = g_game.getLocalPlayer()

	if not var_11_0 or not arg_11_1 then
		return
	end

	if arg_11_2 then
		local var_11_1 = arg_11_0:getChildIndex(arg_11_2)

		arg_11_2:setBackgroundColor(var_11_1 % 2 == 0 and "#414141" or "#484848")
	end

	if not arg_11_1.data then
		return
	end

	var_11_0:setOutfit({
		type = arg_11_1.data.type
	})
	var_0_2:setText(arg_11_1.data.draw.x)
	var_0_3:setText(arg_11_1.data.draw.y)
	var_0_1:setText(arg_11_1.data.type)

	local var_11_2 = tonumber(arg_11_1.data.type)
	local var_11_3 = g_things.getThingType(var_11_2, ThingCategoryCreature)

	if not var_11_3 or var_11_2 == 0 then
		return
	end

	var_11_3:setDrawOffset(topoint(string.format("%d %d", arg_11_1.data.draw.x, arg_11_1.data.draw.y)))
end

function onOutfitChange(arg_12_0, arg_12_1, arg_12_2)
	if not var_0_1 then
		return
	end

	if var_0_4:getCurrentTab() == var_0_12 then
		local var_12_0 = var_0_10:recursiveGetChildById("outfitId")

		onEffectOutfitIdChange(var_12_0, arg_12_1.type)
	else
		onOutfitIdChange(var_0_1, arg_12_1.type)
	end
end

function onOutfitIdChange(arg_13_0, arg_13_1)
	if not var_0_2 or not var_0_3 then
		return
	end

	if not tonumber(arg_13_1) then
		return
	end

	g_game.getLocalPlayer():setOutfit({
		type = arg_13_1
	})
end

function onOffsetChange(arg_14_0, arg_14_1, arg_14_2)
	if not var_0_1 then
		return
	end

	arg_14_1 = tonumber(arg_14_1) or tonumber(var_0_2:getText()) or 0
	arg_14_2 = tonumber(arg_14_2) or tonumber(var_0_3:getText()) or 0

	local var_14_0 = tonumber(var_0_1:getText())
	local var_14_1 = g_things.getThingType(var_14_0, ThingCategoryCreature)

	if not var_14_1 or var_14_0 == 0 then
		return
	end

	var_14_1:setDrawOffset(topoint(string.format("%d %d", arg_14_1, arg_14_2)))
end

function onInformationOffsetChange(arg_15_0, arg_15_1, arg_15_2)
	if not var_0_6 or not var_0_7 then
		return
	end

	arg_15_1 = tonumber(arg_15_1) or 0
	arg_15_2 = tonumber(arg_15_2) or 0

	local var_15_0 = tonumber(var_0_1:getText())
	local var_15_1 = g_things.getThingType(var_15_0, ThingCategoryCreature)
	local var_15_2 = var_15_1:getDrawInformationOffset()

	var_15_2.x = arg_15_1 and arg_15_1 or var_15_2.x
	var_15_2.y = arg_15_2 and arg_15_2 or var_15_2.y

	var_15_1:setDrawInformationOffset(var_15_2)

	if not var_0_8[var_15_0] then
		var_0_8[var_15_0] = {
			id = var_15_0,
			drawOffset = {
				x = 0,
				y = 0
			},
			drawInformationOffset = var_15_2
		}
	else
		var_0_8[var_15_0].drawInformationOffset = var_15_2
	end
end

function onDirectionChange(arg_16_0, arg_16_1)
	local var_16_0 = g_game.getLocalPlayer()

	if not var_16_0 then
		return
	end

	var_16_0:setDirection(tonumber(arg_16_1) or 0)
	updateOffsets()
end

function updateOffsets()
	local var_17_0 = g_game.getLocalPlayer()

	if not var_17_0 then
		return
	end

	if not var_0_10 then
		return
	end

	if var_0_4:getCurrentTab() ~= var_0_12 then
		return
	end

	local var_17_1 = var_0_10:recursiveGetChildById("offsetX")
	local var_17_2 = var_0_10:recursiveGetChildById("offsetY")
	local var_17_3 = tonumber(var_0_10:recursiveGetChildById("effectId"):getText())
	local var_17_4 = g_things.getOutfitsEffectsOffsets()
	local var_17_5 = var_17_0:getDirection()
	local var_17_6 = var_17_0:getOutfit().type
	local var_17_7 = var_17_4[var_17_6] and var_17_4[var_17_6][var_17_5] and var_17_4[var_17_6][var_17_5][var_17_3] or {
		x = 0,
		y = 0
	}

	var_17_1:setText(var_17_7.x, true)
	var_17_2:setText(var_17_7.y, true)
end

function onEffectOutfitIdChange(arg_18_0, arg_18_1)
	local var_18_0 = g_game.getLocalPlayer()

	if not var_18_0 then
		return
	end

	arg_18_1 = tonumber(arg_18_1)

	if not arg_18_1 then
		return
	end

	if not var_0_10 then
		return
	end

	if var_0_4:getCurrentTab() ~= var_0_12 then
		return
	end

	var_18_0:setOutfit({
		type = arg_18_1
	})
	updateOffsets()
end

function onEffectIdChange(arg_19_0, arg_19_1)
	local var_19_0 = g_game.getLocalPlayer()

	if not var_19_0 then
		return
	end

	if not var_0_10 then
		return
	end

	local var_19_1 = tonumber(arg_19_1)

	if not var_19_1 then
		return
	end

	if not var_0_13 then
		var_0_13 = Effect.create()
	end

	var_0_13:setId(var_19_1)
	var_0_13:setCreatureId(var_19_0:getId())
	updateOffsets()
	playEffect()
end

function onEffectOffsetChange(arg_20_0, arg_20_1, arg_20_2)
	if not var_0_10 then
		return
	end

	local var_20_0 = g_game.getLocalPlayer()

	if not var_20_0 then
		return
	end

	if not var_0_13 then
		return
	end

	arg_20_1 = tonumber(arg_20_1) or tonumber(var_0_10:recursiveGetChildById("offsetX"):getText()) or 0
	arg_20_2 = tonumber(arg_20_2) or tonumber(var_0_10:recursiveGetChildById("offsetY"):getText()) or 0

	if arg_20_1 == 0 and arg_20_2 == 0 then
		removeEffect()

		return
	end

	local var_20_1 = var_0_13:getId()
	local var_20_2 = var_20_0:getOutfit().type
	local var_20_3 = var_20_0:getDirection()
	local var_20_4 = {
		x = arg_20_1,
		y = arg_20_2
	}

	g_things.setOutfitEffectOffset(var_20_2, var_20_3, var_20_1, var_20_4)
end

function playEffect()
	if not var_0_13 then
		return
	end

	local var_21_0 = g_game.getLocalPlayer()

	if not var_21_0 then
		return
	end

	local var_21_1 = var_21_0:getPosition()

	g_map.removeThing(var_0_13)
	var_0_13:setLoop(true)
	g_map.addThing(var_0_13, var_21_1, 255)
end

function saveOffsets()
	local var_22_0 = "\t{\n\t\tid = %d,\n\t\tdrawOffset = { x = %d, y = %d },\n\t\tdrawInformationOffset = { x = %d, y = %d }\n\t},\n"
	local var_22_1, var_22_2 = io.open("modules/game_offsets/variables.lua", "w")

	if not var_22_1 then
		print("Error opening file", var_22_2)

		return
	end

	var_22_1:write("Offsets = {\n")

	for iter_22_0, iter_22_1 in pairs(var_0_8) do
		var_22_1:write(var_22_0:format(iter_22_1.id, iter_22_1.drawOffset.x, iter_22_1.drawOffset.y, iter_22_1.drawInformationOffset.x, iter_22_1.drawInformationOffset.y))
	end

	var_22_1:write("}\n")
	var_22_1:close()
	print("Offsets saved")
	modules.game_offsets.hideOffset()
end

function onPositionChange(arg_23_0, arg_23_1, arg_23_2)
	removeEffect()
end

function saveEffectsOffsets()
	local var_24_0 = g_things.getOutfitsEffectsOffsets()
	local var_24_1 = g_resources.getRealDir() .. "/game_offsets/effects_offsets.lua"
	local var_24_2, var_24_3 = io.open(var_24_1, "w")

	if not var_24_2 then
		print("Error opening file", var_24_3)

		return
	end

	local var_24_4 = {
		"OutfitEffects = {\n"
	}

	for iter_24_0, iter_24_1 in pairs(var_24_0) do
		table.insert(var_24_4, string.format("\t[%d] = {\n", iter_24_0))

		for iter_24_2, iter_24_3 in pairs(iter_24_1) do
			table.insert(var_24_4, string.format("\t\t[%d] = {\n", iter_24_2))

			for iter_24_4, iter_24_5 in pairs(iter_24_3) do
				table.insert(var_24_4, string.format("\t\t\t[%d] = { x = %d, y = %d },\n", iter_24_4, iter_24_5.x, iter_24_5.y))
			end

			table.insert(var_24_4, "\t\t},\n")
		end

		table.insert(var_24_4, "\t},\n")
	end

	table.insert(var_24_4, "}\n")
	var_24_2:write(table.concat(var_24_4))
	var_24_2:close()
	print("Effects offsets saved")
end

function loadOffsetsData()
	var_0_14 = loadJsonStruct("/data/json/offsets.json", false)

	if not var_0_14 or not var_0_14.OutfitOffset then
		return
	end

	for iter_25_0, iter_25_1 in ipairs(var_0_14.OutfitOffset) do
		local var_25_0 = iter_25_1.data

		if var_25_0 then
			local var_25_1 = g_things.getThingType(var_25_0.type, ThingCategoryCreature)

			if var_25_1 then
				if var_25_0.draw then
					var_25_1:setDrawOffset(topoint(string.format("%s %s", var_25_0.draw.x, var_25_0.draw.y)))
				end

				if var_25_0.animated then
					var_25_1:setAnimatedTextOffset(topoint(string.format("%s %s", var_25_0.animated.x, var_25_0.animated.y)))
				end

				if var_25_0.marktarget ~= nil then
					var_25_1:setCanBeMarked(var_25_0.marktarget)
				end

				if var_25_0.circletarget ~= nil then
					var_25_1:setCircleTargetFrame(var_25_0.circletarget)
				end

				if var_25_0.collision ~= nil then
					var_25_1:setServerCollisionSquare(var_25_0.collision)
				end

				if var_25_0.targetcustom then
					var_25_1:setCustomTargetFrame(var_25_0.targetcustom)
				end

				if var_25_0.targetoffset then
					local var_25_2 = var_25_0.targetoffset

					var_25_1:setTargetFrameOffset(topoint(string.format("%s %s", var_25_2.x, var_25_2.y)))
				end

				if var_25_0.targetscale then
					var_25_1:setTargetFrameScale(var_25_0.targetscale)
				end

				if var_25_0.drawfade ~= nil then
					var_25_1:setDrawFading(var_25_0.drawfade)
				end
			end
		end
	end

	if var_0_14.EffectOffset then
		for iter_25_2, iter_25_3 in ipairs(var_0_14.EffectOffset) do
			local var_25_3 = iter_25_3.data

			if var_25_3 then
				local var_25_4 = g_things.getThingType(var_25_3.type, ThingCategoryEffect)

				if var_25_4 and var_25_3.draw then
					var_25_4:setDrawOffset(topoint(string.format("%s %s", var_25_3.draw.x, var_25_3.draw.y)))
				end
			end
		end
	end

	if var_0_14.ItemsOffset then
		for iter_25_4, iter_25_5 in ipairs(var_0_14.ItemsOffset) do
			local var_25_5 = iter_25_5.data

			if var_25_5 then
				local var_25_6 = g_things.getThingType(var_25_5.type, ThingCategoryItem)

				if var_25_6 and var_25_5.draw then
					var_25_6:setDrawOffset(topoint(string.format("%s %s", var_25_5.draw.x, var_25_5.draw.y)))
				end
			end
		end
	end
end
