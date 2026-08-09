function table.dump(arg_1_0, arg_1_1)
	arg_1_1 = arg_1_1 or 0

	if type(arg_1_1) ~= "number" then
		print(arg_1_1)

		arg_1_1 = 0
	end

	for iter_1_0, iter_1_1 in pairs(arg_1_0) do
		str = (" "):rep(arg_1_1 * 2) .. iter_1_0 .. ": "

		if type(iter_1_1) ~= "table" then
			print(str .. tostring(iter_1_1))
		else
			print(str)
			table.dump(iter_1_1, arg_1_1 + 1)
		end
	end
end

function table.reserve(arg_2_0, arg_2_1)
	local var_2_0 = {}

	for iter_2_0 = 1, arg_2_0 do
		var_2_0[iter_2_0] = arg_2_1
	end

	return var_2_0
end

function table.clear(arg_3_0)
	for iter_3_0, iter_3_1 in pairs(arg_3_0) do
		arg_3_0[iter_3_0] = nil
	end
end

function table.copy(arg_4_0)
	local var_4_0 = {}

	for iter_4_0, iter_4_1 in pairs(arg_4_0) do
		var_4_0[iter_4_0] = iter_4_1
	end

	return var_4_0
end

function table.recursivecopy(arg_5_0)
	local var_5_0 = {}

	for iter_5_0, iter_5_1 in pairs(arg_5_0) do
		if type(iter_5_1) == "table" then
			var_5_0[iter_5_0] = table.recursivecopy(iter_5_1)
		else
			var_5_0[iter_5_0] = iter_5_1
		end
	end

	return var_5_0
end

function table.selectivecopy(arg_6_0, arg_6_1)
	local var_6_0 = {}

	for iter_6_0, iter_6_1 in ipairs(arg_6_1) do
		var_6_0[iter_6_1] = arg_6_0[iter_6_1]
	end

	return var_6_0
end

function table.merge(arg_7_0, arg_7_1)
	for iter_7_0, iter_7_1 in pairs(arg_7_1) do
		arg_7_0[iter_7_0] = iter_7_1
	end
end

function table.find(arg_8_0, arg_8_1, arg_8_2)
	for iter_8_0, iter_8_1 in pairs(arg_8_0) do
		if arg_8_2 and type(arg_8_1) == "string" and type(iter_8_1) == "string" and iter_8_1:lower() == arg_8_1:lower() then
			return iter_8_0
		end

		if iter_8_1 == arg_8_1 then
			return iter_8_0
		end
	end
end

function table.findbykey(arg_9_0, arg_9_1, arg_9_2)
	for iter_9_0, iter_9_1 in pairs(arg_9_0) do
		if arg_9_2 and type(arg_9_1) == "string" and type(iter_9_0) == "string" and iter_9_0:lower() == arg_9_1:lower() then
			return iter_9_1
		end

		if iter_9_0 == arg_9_1 then
			return iter_9_1
		end
	end
end

function table.contains(arg_10_0, arg_10_1, arg_10_2)
	return table.find(arg_10_0, arg_10_1, arg_10_2) ~= nil
end

function table.containkeys(arg_11_0, arg_11_1)
	for iter_11_0, iter_11_1 in ipairs(arg_11_1) do
		if table.find(arg_11_0, iter_11_1) ~= nil then
			return true
		end
	end

	return false
end

function table.isIn(arg_12_0, arg_12_1)
	for iter_12_0, iter_12_1 in pairs(arg_12_0) do
		if iter_12_1 == arg_12_1 then
			return true
		end
	end

	return false
end

function table.findkey(arg_13_0, arg_13_1)
	if arg_13_0 and type(arg_13_0) == "table" then
		for iter_13_0, iter_13_1 in pairs(arg_13_0) do
			if iter_13_0 == arg_13_1 then
				return iter_13_0
			end
		end
	end
end

function table.haskey(arg_14_0, arg_14_1)
	return table.findkey(arg_14_0, arg_14_1) ~= nil
end

function table.removevalue(arg_15_0, arg_15_1)
	for iter_15_0, iter_15_1 in pairs(arg_15_0) do
		if iter_15_1 == arg_15_1 then
			table.remove(arg_15_0, iter_15_0)

			return true
		end
	end

	return false
end

function table.popvalue(arg_16_0, arg_16_1)
	local var_16_0

	for iter_16_0, iter_16_1 in pairs(arg_16_0) do
		if iter_16_1 == arg_16_1 or not arg_16_1 then
			var_16_0 = iter_16_0
		end
	end

	if var_16_0 then
		table.remove(arg_16_0, var_16_0)

		return true
	end

	return false
end

function table.compare(arg_17_0, arg_17_1)
	if #arg_17_0 ~= #arg_17_1 then
		return false
	end

	for iter_17_0, iter_17_1 in pairs(arg_17_0) do
		if iter_17_1 ~= arg_17_1[iter_17_0] then
			return false
		end
	end

	return true
end

function table.empty(arg_18_0)
	if type(arg_18_0) ~= "table" then
		return true
	end

	for iter_18_0, iter_18_1 in pairs(arg_18_0) do
		if type(iter_18_1) == "table" then
			if not table.empty(iter_18_1) then
				return false
			end
		else
			return false
		end
	end

	return true
end

function table.permute(arg_19_0, arg_19_1, arg_19_2)
	arg_19_1 = arg_19_1 or #arg_19_0

	for iter_19_0 = 1, arg_19_2 or arg_19_1 do
		local var_19_0 = math.random(iter_19_0, arg_19_1)

		arg_19_0[iter_19_0], arg_19_0[var_19_0] = arg_19_0[var_19_0], arg_19_0[iter_19_0]
	end

	return arg_19_0
end

function table.findbyfield(arg_20_0, arg_20_1, arg_20_2)
	for iter_20_0, iter_20_1 in pairs(arg_20_0) do
		if iter_20_1[arg_20_1] == arg_20_2 then
			return iter_20_1
		end
	end

	return nil
end

function table.size(arg_21_0)
	local var_21_0 = 0

	for iter_21_0, iter_21_1 in pairs(arg_21_0) do
		var_21_0 = var_21_0 + 1
	end

	return var_21_0
end

function table.tostring(arg_22_0)
	local var_22_0 = #arg_22_0
	local var_22_1 = ""

	for iter_22_0, iter_22_1 in pairs(arg_22_0) do
		iter_22_1 = tostring(iter_22_1)

		if iter_22_0 == var_22_0 and iter_22_0 ~= 1 then
			var_22_1 = var_22_1 .. " and " .. iter_22_1
		elseif var_22_0 > 1 and iter_22_0 ~= 1 then
			var_22_1 = var_22_1 .. ", " .. iter_22_1
		else
			var_22_1 = var_22_1 .. " " .. iter_22_1
		end
	end

	return var_22_1
end

function table.collect(arg_23_0, arg_23_1)
	local var_23_0 = {}

	for iter_23_0, iter_23_1 in pairs(arg_23_0) do
		local var_23_1, var_23_2 = arg_23_1(iter_23_0, iter_23_1)

		if var_23_1 and var_23_2 then
			var_23_0[var_23_1] = var_23_2
		elseif var_23_1 ~= nil then
			table.insert(var_23_0, var_23_1)
		end
	end

	return var_23_0
end

function table.equals(arg_24_0, arg_24_1)
	if type(arg_24_0) == "table" and type(arg_24_1) == "table" then
		for iter_24_0, iter_24_1 in pairs(arg_24_0) do
			if iter_24_1 ~= arg_24_1[iter_24_0] then
				return false
			end
		end
	end

	return true
end

function table.equal(arg_25_0, arg_25_1, arg_25_2)
	local var_25_0 = type(arg_25_0)
	local var_25_1 = type(arg_25_1)

	if var_25_0 ~= var_25_1 then
		return false
	end

	if var_25_0 ~= "table" and var_25_1 ~= "table" then
		return arg_25_0 == arg_25_1
	end

	local var_25_2 = getmetatable(arg_25_0)

	if not arg_25_2 and var_25_2 and var_25_2.__eq then
		return arg_25_0 == arg_25_1
	end

	for iter_25_0, iter_25_1 in pairs(arg_25_0) do
		local var_25_3 = arg_25_1[iter_25_0]

		if var_25_3 == nil or not table.equal(iter_25_1, var_25_3) then
			return false
		end
	end

	for iter_25_2, iter_25_3 in pairs(arg_25_1) do
		local var_25_4 = arg_25_0[iter_25_2]

		if var_25_4 == nil or not table.equal(var_25_4, iter_25_3) then
			return false
		end
	end

	return true
end

function table.isList(arg_26_0)
	local var_26_0 = #arg_26_0

	return table.size(arg_26_0) == var_26_0 and var_26_0 > 0
end

function table.isStringList(arg_27_0)
	if not table.isList(arg_27_0) then
		return false
	end

	for iter_27_0, iter_27_1 in ipairs(arg_27_0) do
		if type(iter_27_1) ~= "string" then
			return false
		end
	end

	return true
end

function table.isStringPairList(arg_28_0)
	if not table.isList(arg_28_0) then
		return false
	end

	for iter_28_0, iter_28_1 in ipairs(arg_28_0) do
		if type(iter_28_1) ~= "table" or #iter_28_1 ~= 2 or type(iter_28_1[1]) ~= "string" or type(iter_28_1[2]) ~= "string" then
			return false
		end
	end

	return true
end

function table.encodeStringPairList(arg_29_0)
	local var_29_0 = ""

	for iter_29_0, iter_29_1 in ipairs(arg_29_0) do
		if iter_29_1[2]:find("\n") then
			var_29_0 = var_29_0 .. iter_29_1[1] .. ":[[\n" .. iter_29_1[2] .. "\n]]\n"
		else
			var_29_0 = var_29_0 .. iter_29_1[1] .. ":" .. iter_29_1[2] .. "\n"
		end
	end

	return var_29_0
end

function table.decodeStringPairList(arg_30_0)
	local var_30_0 = {}
	local var_30_1 = regexMatch(arg_30_0, "(?:^|\\n)([^:^\n]{1,20}):?(.*)(?:$|\\n)")
	local var_30_2 = ""
	local var_30_3 = ""
	local var_30_4 = false

	for iter_30_0, iter_30_1 in ipairs(var_30_1) do
		if var_30_4 then
			local var_30_5 = iter_30_1[1]:find("%]%]")

			if var_30_5 then
				if var_30_5 > 1 then
					table.insert(var_30_0, {
						var_30_3,
						var_30_2 .. "\n" .. iter_30_1[1]:sub(1, var_30_5 - 1)
					})
				else
					table.insert(var_30_0, {
						var_30_3,
						var_30_2
					})
				end

				var_30_4 = false
				var_30_2 = ""
				var_30_3 = ""
			elseif var_30_2:len() == 0 then
				var_30_2 = iter_30_1[1]
			else
				var_30_2 = var_30_2 .. "\n" .. iter_30_1[1]
			end
		else
			local var_30_6 = iter_30_1[3]:find("%[%[")

			if var_30_6 == 1 then
				var_30_2 = iter_30_1[3]:sub(var_30_6 + 2)
				var_30_4 = true
				var_30_3 = iter_30_1[2]
			elseif iter_30_1[2]:len() > 0 and iter_30_1[3]:len() > 0 then
				table.insert(var_30_0, {
					iter_30_1[2],
					iter_30_1[3]
				})
			end
		end
	end

	return var_30_0
end

function table.exists(arg_31_0)
	return arg_31_0 ~= nil
end

function table.getindex(arg_32_0, arg_32_1)
	for iter_32_0 = 1, #arg_32_0 do
		if arg_32_0[iter_32_0] == arg_32_1 then
			return iter_32_0
		end
	end

	return nil
end

function table.uniqueInsert(arg_33_0, arg_33_1)
	for iter_33_0, iter_33_1 in ipairs(arg_33_0) do
		if iter_33_1 == arg_33_1 then
			return false
		end
	end

	table.insert(arg_33_0, arg_33_1)

	return true
end

function orderedNumber(arg_34_0, arg_34_1, arg_34_2)
	arg_34_2 = arg_34_2 or {}

	if arg_34_1 then
		arg_34_2[0] = true
	end

	local var_34_0 = {}

	for iter_34_0, iter_34_1 in pairs(arg_34_0) do
		if not arg_34_2[iter_34_1] and type(iter_34_1) == "number" then
			var_34_0[#var_34_0 + 1] = iter_34_0
			arg_34_2[iter_34_1] = true
		end
	end

	table.sort(var_34_0, function(arg_35_0, arg_35_1)
		return arg_34_0[arg_35_0] < arg_34_0[arg_35_1]
	end)

	local var_34_1 = 0

	return function()
		var_34_1 = var_34_1 + 1

		local var_36_0 = var_34_0[var_34_1]

		if not var_36_0 then
			return nil
		end

		return var_36_0, arg_34_0[var_36_0]
	end
end
