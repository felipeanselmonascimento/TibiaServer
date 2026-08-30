if not ListPanel then
	ListPanel = {
		vocation = "All",
		listMaxWidgets = 0,
		listMinWidgets = 0,
		listCapacity = 0,
		listWidgetHeight = 183,
		listPool = {},
		listData = {}
	}
	ListPanel.__index = ListPanel
end

local var_0_0 = ListPanel

function ListPanel.init()
	var_0_0.widget = HuntFinder.widget:recursiveGetChildById("listPanel")
	var_0_0.huntWidget = var_0_0.widget:getChildById("hunts")
	var_0_0.huntScrollBar = var_0_0.widget:getChildById("huntListScrollBar")
	var_0_0.searchInputBox = HuntFinder.widget:recursiveGetChildById("searchInputBox")

	var_0_0.searchInputBox:updatePossibleValues(HuntConfig:getHuntsLevelList())
end

function ListPanel.clear(arg_2_0)
	if arg_2_0.widget then
		arg_2_0.widget:destroyChildren()

		arg_2_0.widget = nil
	end

	arg_2_0.huntWidget = nil
	arg_2_0.huntScrollBar = nil
	arg_2_0.searchInputBox = nil
end

function ListPanel.canDrawHunt(arg_3_0, arg_3_1)
	local var_3_0 = arg_3_1:getVocations()

	if HuntFinder.vocation ~= "All" and (not var_3_0 or not table.contains(var_3_0, HuntFinder.vocation, true)) then
		return false
	end

	local var_3_1 = HuntFinder.searchQuery

	if var_3_1 then
		local var_3_2 = var_3_1:lower()
		local var_3_3 = arg_3_1:getName()
		local var_3_4 = arg_3_1:getMonsters()

		if var_3_3 and var_3_3:lower():find(var_3_2, 1, true) then
			return true
		end

		if var_3_4 then
			for iter_3_0, iter_3_1 in ipairs(var_3_4) do
				if iter_3_1.Name and iter_3_1.Name:lower():find(var_3_2, 1, true) then
					return true
				end
			end
		end

		return false
	end

	local var_3_5 = arg_3_1:getLevel()

	if not var_3_5 then
		return false
	end

	local var_3_6 = arg_3_1:getType()

	if HuntFinder.teamSize ~= "All"
		and (not var_3_6 or not table.contains(var_3_6, HuntFinder.teamSize, true)) then
		return false
	end

	return var_3_5 >= (HuntFinder.level or 1)
end

function ListPanel.displayHunts(arg_4_0)
	if not arg_4_0.widget or not arg_4_0.huntWidget then
		return
	end

	local var_4_0 = HuntConfig:getHuntByVocation(HuntFinder.vocation, arg_4_0)

	if not var_4_0 or #var_4_0 == 0 then
		return
	end

	local var_4_1 = {}
	local var_4_2 = HuntInfo.trackedHunt

	if var_4_2 then
		table.insert(var_4_1, var_4_2)
	end

	for iter_4_0, iter_4_1 in ipairs(var_4_0) do
		if iter_4_1 ~= var_4_2 then
			table.insert(var_4_1, iter_4_1)
		end
	end

	arg_4_0.listCapacity = math.floor(arg_4_0.huntWidget:getHeight() / arg_4_0.listWidgetHeight) * 3
	arg_4_0.listMinWidgets = 0
	arg_4_0.listPool = {}
	arg_4_0.listData = var_4_1

	local var_4_3 = 0
	local var_4_4 = 1

	for iter_4_2, iter_4_3 in ipairs(var_4_1) do
		if #arg_4_0.listPool >= arg_4_0.listCapacity then
			break
		end

		local var_4_5 = arg_4_0.huntWidget:recursiveGetChildById("widget" .. var_4_4)

		if not var_4_5 then
			-- block empty
		else
			arg_4_0:buildWidget(var_4_5, iter_4_3)
			var_4_5:setVisible(true)

			var_4_4 = var_4_4 + 1

			table.insert(arg_4_0.listPool, var_4_5)

			var_4_3 = var_4_3 + 1
		end
	end

	for iter_4_4 = var_4_3 + 1, arg_4_0.listCapacity do
		local var_4_6 = arg_4_0.huntWidget:recursiveGetChildById("widget" .. iter_4_4)

		if var_4_6 then
			var_4_6:setVisible(false)
		end
	end

	arg_4_0.listMaxWidgets = math.ceil(#arg_4_0.listData / 3 - 2)

	arg_4_0.huntScrollBar:setValue(0)
	arg_4_0.huntScrollBar:setMinimum(arg_4_0.listMinWidgets)
	arg_4_0.huntScrollBar:setMaximum(math.max(0, arg_4_0.listMaxWidgets))

	function arg_4_0.huntScrollBar.onValueChange(arg_5_0, arg_5_1, arg_5_2)
		arg_4_0:onHuntListValueChange(arg_5_0, arg_5_1, arg_5_2)
	end

	arg_4_0.huntScrollBar:setVisibleItems(math.min(#arg_4_0.listData, 6))
	arg_4_0.huntScrollBar:setVirtualChilds(#arg_4_0.listData)
end

function ListPanel.onHuntListValueChange(arg_6_0, arg_6_1, arg_6_2, arg_6_3)
	local var_6_0 = 3
	local var_6_1 = var_6_0 * 2
	local var_6_2 = arg_6_2 * var_6_0 + 1
	local var_6_3 = var_6_2 + var_6_1 - 1
	local var_6_4 = var_6_2

	for iter_6_0, iter_6_1 in pairs(arg_6_0.huntWidget:getChildren()) do
		if var_6_3 < var_6_4 then
			iter_6_1:setVisible(false)
		else
			local var_6_5 = arg_6_0.listData[var_6_4]

			if not var_6_5 then
				iter_6_1:setVisible(false)
			else
				arg_6_0:buildWidget(iter_6_1, var_6_5)

				var_6_4 = var_6_4 + 1
			end
		end
	end
end

function ListPanel.buildWidget(arg_7_0, arg_7_1, arg_7_2)
	local var_7_0 = arg_7_1:recursiveGetChildById("huntNameLabel")
	local var_7_1 = arg_7_1:recursiveGetChildById("huntWidgetLocation")
	local var_7_2 = arg_7_1:recursiveGetChildById("huntWidgetLevel")
	local var_7_3 = arg_7_1:recursiveGetChildById("huntWidgetLootHour")
	local var_7_4 = arg_7_1:recursiveGetChildById("huntWidgetXpHour")
	local var_7_5 = arg_7_1:recursiveGetChildById("highlightHunt")
	local var_7_6 = arg_7_1:recursiveGetChildById("trackingHunt")

	var_7_5:setImageShader("text_staff")

	function arg_7_1.onClick()
		HuntFinder:showHuntInfo(arg_7_2)
	end

	arg_7_1:setVisible(true)
	var_7_0:setText(arg_7_2:getName() or "Unknown")
	var_7_1:setText(arg_7_2:getLocation() or "Unknown")
	var_7_2:setText(tostring(arg_7_2:getLevel()) .. "+" or "0+")
	var_7_3:setText(arg_7_2:getLootHour() or "N/A")
	var_7_4:setText(arg_7_2:getXPHour() or "N/A")

	if var_7_5 then
		var_7_5:setVisible(HuntInfo.trackedHunt == arg_7_2)
		var_7_6:setVisible(HuntInfo.trackedHunt == arg_7_2)
	end

	local var_7_7 = arg_7_2:getMonsters()
	local var_7_8 = var_7_7 and #var_7_7 or 0
	local var_7_9 = math.min(var_7_8, 3)

	for iter_7_0 = 0, 2 do
		local var_7_10 = arg_7_1:recursiveGetChildById("creatureOutfit" .. iter_7_0)

		if not var_7_10 then
			-- block empty
		else
			local var_7_11 = arg_7_1:recursiveGetChildById("tooltipLabel" .. iter_7_0)

			if not var_7_11 then
				-- block empty
			else
				local var_7_12 = var_7_7[iter_7_0 + 1]

				if not var_7_12 or not var_7_12.Name then
					var_7_10:setVisible(false)
					var_7_11:removeTooltip("")
					var_7_11:setVisible(false)
				else
					var_7_10:setVisible(true)
					var_7_10:setTooltip(var_7_12.Name)
					var_7_11:setTooltip(var_7_12.Name)
					var_7_11:setVisible(true)

					function var_7_11.onClick()
						HuntFinder:showHuntInfo(arg_7_2)
					end

					local var_7_13 = g_things.getMonsterByName(var_7_12.Name)

					if var_7_13 and var_7_13.id > 0 then
						var_7_10:setOutfit({
							type = var_7_13.type,
							auxType = var_7_13.auxType,
							head = var_7_13.head,
							body = var_7_13.body,
							legs = var_7_13.legs,
							feet = var_7_13.feet,
							addons = var_7_13.addons
						})
					else
						var_7_10:setOutfit({
							auxType = 13
						})
					end
				end
			end
		end
	end
end
