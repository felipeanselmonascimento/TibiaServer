Position = {}

function Position.equals(arg_1_0, arg_1_1)
	return arg_1_0.x == arg_1_1.x and arg_1_0.y == arg_1_1.y and arg_1_0.z == arg_1_1.z
end

function Position.greaterThan(arg_2_0, arg_2_1, arg_2_2)
	if arg_2_2 then
		return arg_2_0.x >= arg_2_1.x or arg_2_0.y >= arg_2_1.y or arg_2_0.z >= arg_2_1.z
	else
		return arg_2_0.x > arg_2_1.x or arg_2_0.y > arg_2_1.y or arg_2_0.z > arg_2_1.z
	end
end

function Position.lessThan(arg_3_0, arg_3_1, arg_3_2)
	if arg_3_2 then
		return arg_3_0.x <= arg_3_1.x or arg_3_0.y <= arg_3_1.y or arg_3_0.z <= arg_3_1.z
	else
		return arg_3_0.x < arg_3_1.x or arg_3_0.y < arg_3_1.y or arg_3_0.z < arg_3_1.z
	end
end

function Position.isInRange(arg_4_0, arg_4_1, arg_4_2, arg_4_3)
	return arg_4_2 >= math.abs(arg_4_0.x - arg_4_1.x) and arg_4_3 >= math.abs(arg_4_0.y - arg_4_1.y) and arg_4_0.z == arg_4_1.z
end

function Position.isValid(arg_5_0)
	return arg_5_0.x ~= 65535 or arg_5_0.y ~= 65535 or arg_5_0.z ~= 255
end

function Position.distance(arg_6_0, arg_6_1)
	return math.sqrt(math.pow(arg_6_1.x - arg_6_0.x, 2) + math.pow(arg_6_1.y - arg_6_0.y, 2))
end

function Position.manhattanDistance(arg_7_0, arg_7_1)
	return math.abs(arg_7_1.x - arg_7_0.x) + math.abs(arg_7_1.y - arg_7_0.y)
end
