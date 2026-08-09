function __genOrderedIndex(arg_1_0)
	local var_1_0 = {}

	for iter_1_0 in pairs(arg_1_0) do
		table.insert(var_1_0, iter_1_0)
	end

	table.sort(var_1_0)

	return var_1_0
end

function orderedNext(arg_2_0, arg_2_1)
	local var_2_0

	if arg_2_1 == nil then
		arg_2_0.__orderedIndex = __genOrderedIndex(arg_2_0)
		var_2_0 = arg_2_0.__orderedIndex[1]
	else
		for iter_2_0 = 1, table.getn(arg_2_0.__orderedIndex) do
			if arg_2_0.__orderedIndex[iter_2_0] == arg_2_1 then
				var_2_0 = arg_2_0.__orderedIndex[iter_2_0 + 1]
			end
		end
	end

	if var_2_0 then
		return var_2_0, arg_2_0[var_2_0]
	end

	arg_2_0.__orderedIndex = nil
end

function orderedPairs(arg_3_0)
	return orderedNext, arg_3_0, nil
end
