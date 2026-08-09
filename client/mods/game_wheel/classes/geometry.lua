Circle = {}
Circle.__index = Circle

function Circle.new(arg_1_0, arg_1_1, arg_1_2)
	local var_1_0 = setmetatable({}, Circle)

	var_1_0._centerX = arg_1_0
	var_1_0._centerY = arg_1_1
	var_1_0._radius = arg_1_2

	return var_1_0
end

function Circle.inArea(arg_2_0, arg_2_1)
	local var_2_0 = arg_2_1.x - arg_2_0._centerX
	local var_2_1 = arg_2_1.y - arg_2_0._centerY

	return var_2_0 * var_2_0 + var_2_1 * var_2_1 <= arg_2_0._radius * arg_2_0._radius
end

function Circle.divideIntoSlices(arg_3_0, arg_3_1)
	local var_3_0 = {}
	local var_3_1 = 2 * math.pi / arg_3_1

	for iter_3_0 = 0, arg_3_1 - 1 do
		local var_3_2 = iter_3_0 * var_3_1
		local var_3_3 = arg_3_0._centerX + arg_3_0._radius * math.cos(var_3_2)
		local var_3_4 = arg_3_0._centerY + arg_3_0._radius * math.sin(var_3_2)

		table.insert(var_3_0, {
			x = var_3_3,
			y = var_3_4
		})
	end

	return var_3_0
end

function Circle.isPointInSlice(arg_4_0, arg_4_1, arg_4_2, arg_4_3)
	local var_4_0 = 2 * math.pi / arg_4_3
	local var_4_1 = arg_4_2 * var_4_0
	local var_4_2 = var_4_1 + var_4_0
	local var_4_3 = arg_4_1.x - arg_4_0._centerX
	local var_4_4 = arg_4_1.y - arg_4_0._centerY
	local var_4_5 = math.atan2(var_4_4, var_4_3)

	if var_4_5 < 0 then
		var_4_5 = var_4_5 + 2 * math.pi
	end

	local var_4_6 = var_4_3 * var_4_3 + var_4_4 * var_4_4

	return var_4_1 <= var_4_5 and var_4_5 <= var_4_2 and var_4_6 <= arg_4_0._radius * arg_4_0._radius
end
