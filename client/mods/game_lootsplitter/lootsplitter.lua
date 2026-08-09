lootsplitter = nil
advancedOptions = nil
advancedConfig = {}

function init()
	lootsplitter = g_ui.displayUI("lootsplitter")

	lootsplitter:hide()

	advancedOptions = g_ui.loadUI("advanced", g_ui.getRootWidget())

	advancedOptions:hide()
end

function terminate()
	if lootsplitter then
		lootsplitter:destroy()

		lootsplitter = nil
	end
end

function toggle()
	if lootsplitter:isVisible() then
		lootsplitter:hide()
	else
		lootsplitter:show()
	end
end

function show()
	lootsplitter:show()
end

function hide()
	lootsplitter:hide()
end

local function var_0_0(arg_6_0, arg_6_1)
	local var_6_0 = 10^(arg_6_1 or 0)

	return math.floor(arg_6_0 * var_6_0 + 0.5) / var_6_0
end

local function var_0_1(arg_7_0)
	arg_7_0 = var_0_0(arg_7_0, 0)

	local var_7_0 = tostring(arg_7_0)

	repeat
		var_7_0, k = string.gsub(var_7_0, "^(-?%d+)(%d%d%d)", "%1.%2")
	until k == 0

	return var_7_0
end

local function var_0_2(arg_8_0)
	arg_8_0 = string.gsub(arg_8_0, "[^%d,%-]", "")
	arg_8_0 = string.gsub(arg_8_0, ",", "")

	local var_8_0 = tonumber(arg_8_0)

	if var_8_0 == nil then
		error("Error processing numeric value: " .. arg_8_0)
	end

	return var_8_0
end

local function var_0_3(arg_9_0, arg_9_1)
	local var_9_0 = {}
	local var_9_1 = 0
	local var_9_2 = 0
	local var_9_3 = "([%a%s'%-]+%s*%(Leader%)?)%s*Loot:%s*([%d%,]+)%s*Supplies:%s*([%d%,]+)%s*Balance:%s*([%d%,%-]+)%s*Damage:%s*[%d%,]+%s*Healing:%s*[%d%,]+"
	local var_9_4 = "([%a%s'%-]+)%s*Loot:%s*([%d%,]+)%s*Supplies:%s*([%d%,]+)%s*Balance:%s*([%d%,%-]+)%s*Damage:%s*[%d%,]+%s*Healing:%s*[%d%,]+"
	local var_9_5
	local var_9_6, var_9_7, var_9_8, var_9_9 = arg_9_0:match(var_9_3)

	if var_9_6 then
		local var_9_10 = var_9_6:gsub("%s*%b()", ""):match("^%s*(.-)%s*$")
		local var_9_11 = var_0_2(var_9_9)

		var_9_1 = var_9_1 + var_9_11

		local var_9_12 = 0
		local var_9_13 = false

		if arg_9_1 == 2 then
			local var_9_14 = getAdvancedConfig(var_9_10)
			local var_9_15 = var_9_14 and var_9_14.ExtraCost or 0

			var_9_13 = var_9_14 and var_9_14.isRemoved ~= nil and var_9_14.isRemoved or false
			var_9_11 = var_9_11 - var_9_15
			var_9_1 = var_9_1 - var_9_15
		end

		if arg_9_1 == 1 or arg_9_1 == 2 and not var_9_13 then
			var_9_2 = var_9_2 + 1

			table.insert(var_9_0, {
				isLeader = true,
				Name = var_9_10,
				Loot = var_0_2(var_9_7),
				Supplies = var_0_2(var_9_8),
				Balance = var_9_11
			})
		end
	end

	for iter_9_0, iter_9_1, iter_9_2, iter_9_3 in arg_9_0:gsub(var_9_3, ""):gmatch(var_9_4) do
		local var_9_16 = iter_9_0:gsub("%s*%b()", ""):match("^%s*(.-)%s*$")
		local var_9_17 = var_0_2(iter_9_3)

		var_9_1 = var_9_1 + var_9_17

		local var_9_18 = 0
		local var_9_19 = false

		if arg_9_1 == 2 then
			local var_9_20 = getAdvancedConfig(var_9_16)
			local var_9_21 = var_9_20 and var_9_20.ExtraCost or 0

			var_9_19 = var_9_20 and var_9_20.isRemoved ~= nil and var_9_20.isRemoved or false
			var_9_17 = var_9_17 - var_9_21
			var_9_1 = var_9_1 - var_9_21
		end

		if arg_9_1 == 1 or arg_9_1 == 2 and not var_9_19 then
			var_9_2 = var_9_2 + 1

			table.insert(var_9_0, {
				isLeader = false,
				Name = var_9_16,
				Loot = var_0_2(iter_9_1),
				Supplies = var_0_2(iter_9_2),
				Balance = var_9_17
			})
		end
	end

	return var_9_0, var_9_1, var_9_2
end

function processLootMessage(arg_10_0)
	local var_10_0 = arg_10_0:match("Session data:%s*(.-)%s*$")

	if not var_10_0 then
		return
	end

	local var_10_1, var_10_2, var_10_3 = var_0_3(var_10_0, 1)

	advancedOptions.contentPanel:getChildById("playersList"):destroyChildren()

	for iter_10_0, iter_10_1 in ipairs(var_10_1) do
		addPlayerToList(iter_10_1)
	end

	local var_10_4, var_10_5, var_10_6 = var_0_3(var_10_0, 2)

	if var_10_6 == 0 then
		return
	end

	local var_10_7 = var_10_5 / var_10_6
	local var_10_8 = {}
	local var_10_9 = {}
	local var_10_10 = {}

	for iter_10_2, iter_10_3 in ipairs(var_10_4) do
		local var_10_11 = iter_10_3.Balance - var_10_7

		if var_10_11 > 0 then
			table.insert(var_10_10, {
				Name = iter_10_3.Name,
				Amount = var_10_11
			})
		elseif var_10_11 < 0 then
			table.insert(var_10_9, {
				Name = iter_10_3.Name,
				Amount = -var_10_11
			})
		end
	end

	local var_10_12 = ""

	for iter_10_4, iter_10_5 in ipairs(var_10_9) do
		for iter_10_6, iter_10_7 in ipairs(var_10_10) do
			local var_10_13 = math.floor(math.min(iter_10_5.Amount, iter_10_7.Amount))

			if var_10_13 > 0 then
				var_10_12 = var_10_12 .. string.format("- %s should transfer %s to %s\n", iter_10_7.Name, var_10_13, iter_10_5.Name)
				iter_10_5.Amount = iter_10_5.Amount - var_10_13
				iter_10_7.Amount = iter_10_7.Amount - var_10_13

				if iter_10_5.Amount <= 0 then
					break
				end
			end
		end
	end

	local var_10_14 = lootsplitter.contentPanel:getChildById("resultLogContent")
	local var_10_15 = ((string.format("- Loot Splitter -\n") .. "\n- Bank transfers:\n") .. (var_10_12 ~= "" and var_10_12 or "No transfers needed.\n")) .. string.format("\n- Total profit: %s $ (%s $ each)", var_0_1(var_10_5), var_0_1(var_10_7))

	var_10_14:setText(var_10_15)

	lootsplitter.fullResultText = var_10_15
end

function copyResultText()
	if lootsplitter.fullResultText then
		g_window.setClipboardText(lootsplitter.fullResultText)
	end
end

function onGenerateButtonClick()
	local var_12_0 = lootsplitter.contentPanel:getChildById("huntLogContent"):getText()

	processLootMessage(var_12_0)
end

function showAdvancedOptions()
	lootsplitter:hide()
	advancedOptions:show()
end

function getAdvancedConfig(arg_14_0)
	for iter_14_0, iter_14_1 in pairs(advancedConfig) do
		if iter_14_1.Name == arg_14_0 then
			return iter_14_1
		end
	end

	return nil
end

function updateAdvancedConfigs(arg_15_0)
	local var_15_0 = false

	for iter_15_0, iter_15_1 in pairs(advancedConfig) do
		if iter_15_1.Name == arg_15_0.Name then
			iter_15_1.Supplies = arg_15_0.Supplies
			iter_15_1.Balance = arg_15_0.Balance
			iter_15_1.Loot = arg_15_0.Loot
			iter_15_1.ExtraCost = arg_15_0.ExtraCost
			iter_15_1.isRemoved = arg_15_0.isRemoved
			var_15_0 = true
		end
	end

	if not var_15_0 then
		table.insert(advancedConfig, arg_15_0)
	end
end

function addPlayerToList(arg_16_0)
	local var_16_0 = g_ui.createWidget("PlayerOptionInfo", advancedOptions.contentPanel:getChildById("playersList"))

	var_16_0:getChildById("playerNameLabel"):setText(arg_16_0.Name)

	local var_16_1 = getAdvancedConfig(arg_16_0.Name)
	local var_16_2 = var_16_0:getChildById("extraCostText")

	if var_16_2 then
		if var_16_1 and var_16_1.ExtraCost then
			var_16_2:setText(var_16_1.ExtraCost)
		end

		function var_16_2.onTextChange(arg_17_0)
			arg_16_0.ExtraCost = tonumber(arg_17_0:getText()) or 0

			updateAdvancedConfigs(arg_16_0)
		end
	end

	local var_16_3 = var_16_0:getChildById("removePlayer")

	if var_16_3 then
		if var_16_1 then
			var_16_3:setChecked(var_16_1.isRemoved)

			if var_16_3:isChecked() then
				for iter_16_0, iter_16_1 in ipairs(var_16_0:getChildren()) do
					if iter_16_1 ~= var_16_3 then
						iter_16_1:setEnabled(false)
					end
				end
			end
		end

		function var_16_3.onCheckChange(arg_18_0)
			if arg_18_0:isChecked() then
				for iter_18_0, iter_18_1 in ipairs(var_16_0:getChildren()) do
					if iter_18_1 ~= var_16_3 then
						iter_18_1:setEnabled(false)
					end
				end

				arg_16_0.isRemoved = true
			else
				for iter_18_2, iter_18_3 in ipairs(var_16_0:getChildren()) do
					if iter_18_3 ~= var_16_3 then
						iter_18_3:setEnabled(true)
					end
				end

				arg_16_0.isRemoved = false
			end

			updateAdvancedConfigs(arg_16_0)
		end
	end
end

function applyChanges()
	advancedOptions:hide()
	lootsplitter:show()
	onGenerateButtonClick()
end
