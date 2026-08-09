local var_0_0 = 256
local var_0_1 = 65536
local var_0_2 = 4294967296
local var_0_3 = 1.8446744073709552e+19

function math.round(arg_1_0, arg_1_1)
	local var_1_0 = 10^(arg_1_1 or 0)

	if arg_1_0 >= 0 then
		return math.floor(arg_1_0 * var_1_0 + 0.5) / var_1_0
	else
		return math.ceil(arg_1_0 * var_1_0 - 0.5) / var_1_0
	end
end

function math.isu8(arg_2_0)
	return math.isinteger(arg_2_0) and arg_2_0 >= 0 and arg_2_0 < var_0_0
end

function math.isu16(arg_3_0)
	return math.isinteger(arg_3_0) and arg_3_0 >= var_0_0 and arg_3_0 < var_0_1
end

function math.isu32(arg_4_0)
	return math.isinteger(arg_4_0) and arg_4_0 >= var_0_1 and arg_4_0 < var_0_2
end

function math.isu64(arg_5_0)
	return math.isinteger(arg_5_0) and arg_5_0 >= var_0_2 and arg_5_0 < var_0_3
end

function math.isinteger(arg_6_0)
	return type(arg_6_0) == "number" and arg_6_0 == math.floor(arg_6_0)
end

function roundToTwoDecimalPlaces(arg_7_0)
	return math.floor(arg_7_0 * 100 + 0.5) / 100
end
