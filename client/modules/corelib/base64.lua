base64 = {}

local var_0_0 = _G.bit32 and _G.bit32.extract

if not var_0_0 then
	if _G.bit then
		local var_0_1 = _G.bit.lshift
		local var_0_2 = _G.bit.rshift
		local var_0_3 = _G.bit.band

		function var_0_0(arg_1_0, arg_1_1, arg_1_2)
			return var_0_3(var_0_2(arg_1_0, arg_1_1), var_0_1(1, arg_1_2) - 1)
		end
	elseif _G._VERSION >= "Lua 5.3" then
		var_0_0 = load("return function( v, from, width )\n\t\t\treturn ( v >> from ) & ((1 << width) - 1)\n\t\tend")()
	else
		function var_0_0(arg_2_0, arg_2_1, arg_2_2)
			local var_2_0 = 0
			local var_2_1 = 2^arg_2_1

			for iter_2_0 = 0, arg_2_2 - 1 do
				local var_2_2 = var_2_1 + var_2_1

				if var_2_1 <= arg_2_0 % var_2_2 then
					var_2_0 = var_2_0 + 2^iter_2_0
				end

				var_2_1 = var_2_2
			end

			return var_2_0
		end
	end
end

function base64.makeencoder(arg_3_0, arg_3_1, arg_3_2)
	local var_3_0 = {}

	for iter_3_0, iter_3_1 in pairs({
		[0] = "A",
		"B",
		"C",
		"D",
		"E",
		"F",
		"G",
		"H",
		"I",
		"J",
		"K",
		"L",
		"M",
		"N",
		"O",
		"P",
		"Q",
		"R",
		"S",
		"T",
		"U",
		"V",
		"W",
		"X",
		"Y",
		"Z",
		"a",
		"b",
		"c",
		"d",
		"e",
		"f",
		"g",
		"h",
		"i",
		"j",
		"k",
		"l",
		"m",
		"n",
		"o",
		"p",
		"q",
		"r",
		"s",
		"t",
		"u",
		"v",
		"w",
		"x",
		"y",
		"z",
		"0",
		"1",
		"2",
		"3",
		"4",
		"5",
		"6",
		"7",
		"8",
		"9",
		arg_3_0 or "+",
		arg_3_1 or "/",
		arg_3_2 or "="
	}) do
		var_3_0[iter_3_0] = iter_3_1:byte()
	end

	return var_3_0
end

function base64.makedecoder(arg_4_0, arg_4_1, arg_4_2)
	local var_4_0 = {}

	for iter_4_0, iter_4_1 in pairs(base64.makeencoder(arg_4_0, arg_4_1, arg_4_2)) do
		var_4_0[iter_4_1] = iter_4_0
	end

	return var_4_0
end

local var_0_4 = base64.makeencoder()
local var_0_5 = base64.makedecoder()
local var_0_6 = base64.makedecoder("-", "_", "")
local var_0_7 = string.char
local var_0_8 = table.concat

function base64.encode(arg_5_0, arg_5_1, arg_5_2)
	arg_5_1 = arg_5_1 or var_0_4

	local var_5_0 = {}
	local var_5_1 = 1
	local var_5_2 = #arg_5_0
	local var_5_3 = var_5_2 % 3
	local var_5_4 = {}

	for iter_5_0 = 1, var_5_2 - var_5_3, 3 do
		local var_5_5, var_5_6, var_5_7 = arg_5_0:byte(iter_5_0, iter_5_0 + 2)
		local var_5_8 = var_5_5 * 65536 + var_5_6 * 256 + var_5_7
		local var_5_9

		if arg_5_2 then
			var_5_9 = var_5_4[var_5_8]

			if not var_5_9 then
				var_5_9 = var_0_7(arg_5_1[var_0_0(var_5_8, 18, 6)], arg_5_1[var_0_0(var_5_8, 12, 6)], arg_5_1[var_0_0(var_5_8, 6, 6)], arg_5_1[var_0_0(var_5_8, 0, 6)])
				var_5_4[var_5_8] = var_5_9
			end
		else
			var_5_9 = var_0_7(arg_5_1[var_0_0(var_5_8, 18, 6)], arg_5_1[var_0_0(var_5_8, 12, 6)], arg_5_1[var_0_0(var_5_8, 6, 6)], arg_5_1[var_0_0(var_5_8, 0, 6)])
		end

		var_5_0[var_5_1] = var_5_9
		var_5_1 = var_5_1 + 1
	end

	if var_5_3 == 2 then
		local var_5_10, var_5_11 = arg_5_0:byte(var_5_2 - 1, var_5_2)
		local var_5_12 = var_5_10 * 65536 + var_5_11 * 256

		var_5_0[var_5_1] = var_0_7(arg_5_1[var_0_0(var_5_12, 18, 6)], arg_5_1[var_0_0(var_5_12, 12, 6)], arg_5_1[var_0_0(var_5_12, 6, 6)], arg_5_1[64])
	elseif var_5_3 == 1 then
		local var_5_13 = arg_5_0:byte(var_5_2) * 65536

		var_5_0[var_5_1] = var_0_7(arg_5_1[var_0_0(var_5_13, 18, 6)], arg_5_1[var_0_0(var_5_13, 12, 6)], arg_5_1[64], arg_5_1[64])
	end

	return var_0_8(var_5_0)
end

function base64.sitedecode(arg_6_0, arg_6_1)
	return base64.decode(arg_6_0, var_0_6, arg_6_1)
end

function base64.decode(arg_7_0, arg_7_1, arg_7_2)
	arg_7_1 = arg_7_1 or var_0_5

	local var_7_0 = "[^%w%+%/%=]"

	if arg_7_1 then
		local var_7_1
		local var_7_2

		for iter_7_0, iter_7_1 in pairs(arg_7_1) do
			if iter_7_1 == 62 then
				var_7_1 = iter_7_0
			elseif iter_7_1 == 63 then
				var_7_2 = iter_7_0
			end
		end

		var_7_0 = ("[^%%w%%%s%%%s%%=]"):format(var_0_7(var_7_1), var_0_7(var_7_2))
	end

	arg_7_0 = arg_7_0:gsub(var_7_0, "")

	local var_7_3 = arg_7_2 and {}
	local var_7_4 = {}
	local var_7_5 = 1
	local var_7_6 = #arg_7_0
	local var_7_7 = arg_7_0:sub(-2) == "==" and 2 or arg_7_0:sub(-1) == "=" and 1 or 0

	for iter_7_2 = 1, var_7_7 > 0 and var_7_6 - 4 or var_7_6, 4 do
		local var_7_8, var_7_9, var_7_10, var_7_11 = arg_7_0:byte(iter_7_2, iter_7_2 + 3)
		local var_7_12

		if arg_7_2 then
			local var_7_13 = var_7_8 * 16777216 + var_7_9 * 65536 + var_7_10 * 256 + var_7_11

			var_7_12 = var_7_3[var_7_13]

			if not var_7_12 then
				local var_7_14 = arg_7_1[var_7_8] * 262144 + arg_7_1[var_7_9] * 4096 + arg_7_1[var_7_10] * 64 + arg_7_1[var_7_11]

				var_7_12 = var_0_7(var_0_0(var_7_14, 16, 8), var_0_0(var_7_14, 8, 8), var_0_0(var_7_14, 0, 8))
				var_7_3[var_7_13] = var_7_12
			end
		else
			local var_7_15 = arg_7_1[var_7_8] * 262144 + arg_7_1[var_7_9] * 4096 + arg_7_1[var_7_10] * 64 + arg_7_1[var_7_11]

			var_7_12 = var_0_7(var_0_0(var_7_15, 16, 8), var_0_0(var_7_15, 8, 8), var_0_0(var_7_15, 0, 8))
		end

		var_7_4[var_7_5] = var_7_12
		var_7_5 = var_7_5 + 1
	end

	if var_7_7 == 1 then
		local var_7_16, var_7_17, var_7_18 = arg_7_0:byte(var_7_6 - 3, var_7_6 - 1)
		local var_7_19 = arg_7_1[var_7_16] * 262144 + arg_7_1[var_7_17] * 4096 + arg_7_1[var_7_18] * 64

		var_7_4[var_7_5] = var_0_7(var_0_0(var_7_19, 16, 8), var_0_0(var_7_19, 8, 8))
	elseif var_7_7 == 2 then
		local var_7_20, var_7_21 = arg_7_0:byte(var_7_6 - 3, var_7_6 - 2)
		local var_7_22 = arg_7_1[var_7_20] * 262144 + arg_7_1[var_7_21] * 4096

		var_7_4[var_7_5] = var_0_7(var_0_0(var_7_22, 16, 8))
	end

	return var_0_8(var_7_4)
end

function base64.isValidBase64(arg_8_0)
	local var_8_0, var_8_1 = pcall(base64.decode, arg_8_0)

	return var_8_0 and var_8_1 ~= nil and #var_8_1 > 0
end
