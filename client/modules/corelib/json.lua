json = {
	_version = "0.1.2"
}

local var_0_0
local var_0_1 = {
	["\b"] = "b",
	["\""] = "\"",
	["\\"] = "\\",
	["\n"] = "n",
	["\t"] = "t",
	["\r"] = "r",
	["\f"] = "f"
}
local var_0_2 = {
	["/"] = "/"
}

for iter_0_0, iter_0_1 in pairs(var_0_1) do
	var_0_2[iter_0_1] = iter_0_0
end

local function var_0_3(arg_1_0)
	return "\\" .. (var_0_1[arg_1_0] or string.format("u%04x", arg_1_0:byte()))
end

local function var_0_4(arg_2_0)
	return "null"
end

local function var_0_5(arg_3_0, arg_3_1, arg_3_2)
	local var_3_0 = {}

	arg_3_1 = arg_3_1 or {}
	arg_3_2 = arg_3_2 or "root"

	if arg_3_1[arg_3_0] then
		error("circular reference at " .. arg_3_2)
	end

	arg_3_1[arg_3_0] = true

	if rawget(arg_3_0, 1) ~= nil or next(arg_3_0) == nil then
		local var_3_1 = 0

		for iter_3_0 in pairs(arg_3_0) do
			if type(iter_3_0) ~= "number" then
				error("invalid table: mixed or invalid key types at " .. arg_3_2 .. " - key: " .. tostring(iter_3_0))
			end

			var_3_1 = var_3_1 + 1
		end

		if var_3_1 ~= #arg_3_0 then
			error("invalid table: sparse array at " .. arg_3_2 .. " - expected length: " .. #arg_3_0 .. ", found keys: " .. var_3_1)
		end

		for iter_3_1, iter_3_2 in ipairs(arg_3_0) do
			table.insert(var_3_0, var_0_0(iter_3_2, arg_3_1, arg_3_2 .. "[" .. iter_3_1 .. "]"))
		end

		arg_3_1[arg_3_0] = nil

		return "[" .. table.concat(var_3_0, ",") .. "]"
	else
		for iter_3_3, iter_3_4 in pairs(arg_3_0) do
			if type(iter_3_3) ~= "string" then
				error("invalid table: mixed or invalid key types at " .. arg_3_2 .. " - key: " .. tostring(iter_3_3))
			end

			table.insert(var_3_0, var_0_0(iter_3_3, arg_3_1, arg_3_2 .. "." .. iter_3_3) .. ":" .. var_0_0(iter_3_4, arg_3_1, arg_3_2 .. "." .. iter_3_3))
		end

		arg_3_1[arg_3_0] = nil

		return "{" .. table.concat(var_3_0, ",") .. "}"
	end
end

local function var_0_6(arg_4_0)
	return "\"" .. arg_4_0:gsub("[%z\x01-\x1F\\\"]", var_0_3) .. "\""
end

local function var_0_7(arg_5_0)
	if arg_5_0 ~= arg_5_0 or arg_5_0 <= -math.huge or arg_5_0 >= math.huge then
		error("unexpected number value '" .. tostring(arg_5_0) .. "'")
	end

	return string.format("%.14g", arg_5_0)
end

local var_0_8 = {
	["nil"] = var_0_4,
	table = var_0_5,
	string = var_0_6,
	number = var_0_7,
	boolean = tostring
}

function var_0_0(arg_6_0, arg_6_1, arg_6_2)
	local var_6_0 = type(arg_6_0)
	local var_6_1 = var_0_8[var_6_0]

	if var_6_1 then
		return var_6_1(arg_6_0, arg_6_1, arg_6_2 or "root")
	end

	error("unexpected type '" .. var_6_0 .. "'")
end

function json.encode(arg_7_0)
	return (var_0_0(arg_7_0))
end

local var_0_9

local function var_0_10(...)
	local var_8_0 = {}

	for iter_8_0 = 1, select("#", ...) do
		var_8_0[select(iter_8_0, ...)] = true
	end

	return var_8_0
end

local var_0_11 = var_0_10(" ", "\t", "\r", "\n")
local var_0_12 = var_0_10(" ", "\t", "\r", "\n", "]", "}", ",")
local var_0_13 = var_0_10("\\", "/", "\"", "b", "f", "n", "r", "t", "u")
local var_0_14 = var_0_10("true", "false", "null")
local var_0_15 = {
	["true"] = true,
	["false"] = false
}

local function var_0_16(arg_9_0, arg_9_1, arg_9_2, arg_9_3)
	for iter_9_0 = arg_9_1, #arg_9_0 do
		if arg_9_2[arg_9_0:sub(iter_9_0, iter_9_0)] ~= arg_9_3 then
			return iter_9_0
		end
	end

	return #arg_9_0 + 1
end

local function var_0_17(arg_10_0, arg_10_1, arg_10_2)
	local var_10_0 = 1
	local var_10_1 = 1

	for iter_10_0 = 1, arg_10_1 - 1 do
		var_10_1 = var_10_1 + 1

		if arg_10_0:sub(iter_10_0, iter_10_0) == "\n" then
			var_10_0 = var_10_0 + 1
			var_10_1 = 1
		end
	end

	error(string.format("%s at line %d col %d", arg_10_2, var_10_0, var_10_1))
end

local function var_0_18(arg_11_0)
	local var_11_0 = math.floor

	if arg_11_0 <= 127 then
		return string.char(arg_11_0)
	elseif arg_11_0 <= 2047 then
		return string.char(var_11_0(arg_11_0 / 64) + 192, arg_11_0 % 64 + 128)
	elseif arg_11_0 <= 65535 then
		return string.char(var_11_0(arg_11_0 / 4096) + 224, var_11_0(arg_11_0 % 4096 / 64) + 128, arg_11_0 % 64 + 128)
	elseif arg_11_0 <= 1114111 then
		return string.char(var_11_0(arg_11_0 / 262144) + 240, var_11_0(arg_11_0 % 262144 / 4096) + 128, var_11_0(arg_11_0 % 4096 / 64) + 128, arg_11_0 % 64 + 128)
	end

	error(string.format("invalid unicode codepoint '%x'", arg_11_0))
end

local function var_0_19(arg_12_0)
	local var_12_0 = tonumber(arg_12_0:sub(1, 4), 16)
	local var_12_1 = tonumber(arg_12_0:sub(7, 10), 16)

	if var_12_1 then
		return var_0_18((var_12_0 - 55296) * 1024 + (var_12_1 - 56320) + 65536)
	else
		return var_0_18(var_12_0)
	end
end

local function var_0_20(arg_13_0, arg_13_1)
	local var_13_0 = ""
	local var_13_1 = arg_13_1 + 1
	local var_13_2 = var_13_1

	while var_13_1 <= #arg_13_0 do
		local var_13_3 = arg_13_0:byte(var_13_1)

		if var_13_3 < 32 then
			var_0_17(arg_13_0, var_13_1, "control character in string")
		elseif var_13_3 == 92 then
			var_13_0 = var_13_0 .. arg_13_0:sub(var_13_2, var_13_1 - 1)
			var_13_1 = var_13_1 + 1

			local var_13_4 = arg_13_0:sub(var_13_1, var_13_1)

			if var_13_4 == "u" then
				local var_13_5 = arg_13_0:match("^[dD][89aAbB]%x%x\\u%x%x%x%x", var_13_1 + 1) or arg_13_0:match("^%x%x%x%x", var_13_1 + 1) or var_0_17(arg_13_0, var_13_1 - 1, "invalid unicode escape in string")

				var_13_0 = var_13_0 .. var_0_19(var_13_5)
				var_13_1 = var_13_1 + #var_13_5
			else
				if not var_0_13[var_13_4] then
					var_0_17(arg_13_0, var_13_1 - 1, "invalid escape char '" .. var_13_4 .. "' in string")
				end

				var_13_0 = var_13_0 .. var_0_2[var_13_4]
			end

			var_13_2 = var_13_1 + 1
		elseif var_13_3 == 34 then
			var_13_0 = var_13_0 .. arg_13_0:sub(var_13_2, var_13_1 - 1)

			return var_13_0, var_13_1 + 1
		end

		var_13_1 = var_13_1 + 1
	end

	var_0_17(arg_13_0, arg_13_1, "expected closing quote for string")
end

local function var_0_21(arg_14_0, arg_14_1)
	local var_14_0 = var_0_16(arg_14_0, arg_14_1, var_0_12)
	local var_14_1 = arg_14_0:sub(arg_14_1, var_14_0 - 1)
	local var_14_2 = tonumber(var_14_1)

	if not var_14_2 then
		var_0_17(arg_14_0, arg_14_1, "invalid number '" .. var_14_1 .. "'")
	end

	return var_14_2, var_14_0
end

local function var_0_22(arg_15_0, arg_15_1)
	local var_15_0 = var_0_16(arg_15_0, arg_15_1, var_0_12)
	local var_15_1 = arg_15_0:sub(arg_15_1, var_15_0 - 1)

	if not var_0_14[var_15_1] then
		var_0_17(arg_15_0, arg_15_1, "invalid literal '" .. var_15_1 .. "'")
	end

	return var_0_15[var_15_1], var_15_0
end

local function var_0_23(arg_16_0, arg_16_1)
	local var_16_0 = {}
	local var_16_1 = 1

	arg_16_1 = arg_16_1 + 1

	while true do
		local var_16_2

		arg_16_1 = var_0_16(arg_16_0, arg_16_1, var_0_11, true)

		if arg_16_0:sub(arg_16_1, arg_16_1) == "]" then
			arg_16_1 = arg_16_1 + 1

			break
		end

		var_16_0[var_16_1], arg_16_1 = var_0_9(arg_16_0, arg_16_1)
		var_16_1 = var_16_1 + 1
		arg_16_1 = var_0_16(arg_16_0, arg_16_1, var_0_11, true)

		local var_16_3 = arg_16_0:sub(arg_16_1, arg_16_1)

		arg_16_1 = arg_16_1 + 1

		if var_16_3 == "]" then
			break
		end

		if var_16_3 ~= "," then
			var_0_17(arg_16_0, arg_16_1, "expected ']' or ','")
		end
	end

	return var_16_0, arg_16_1
end

local function var_0_24(arg_17_0, arg_17_1)
	local var_17_0 = {}

	arg_17_1 = arg_17_1 + 1

	while true do
		local var_17_1
		local var_17_2

		arg_17_1 = var_0_16(arg_17_0, arg_17_1, var_0_11, true)

		if arg_17_0:sub(arg_17_1, arg_17_1) == "}" then
			arg_17_1 = arg_17_1 + 1

			break
		end

		if arg_17_0:sub(arg_17_1, arg_17_1) ~= "\"" then
			var_0_17(arg_17_0, arg_17_1, "expected string for key")
		end

		local var_17_3

		var_17_3, arg_17_1 = var_0_9(arg_17_0, arg_17_1)
		arg_17_1 = var_0_16(arg_17_0, arg_17_1, var_0_11, true)

		if arg_17_0:sub(arg_17_1, arg_17_1) ~= ":" then
			var_0_17(arg_17_0, arg_17_1, "expected ':' after key")
		end

		arg_17_1 = var_0_16(arg_17_0, arg_17_1 + 1, var_0_11, true)
		var_17_0[var_17_3], arg_17_1 = var_0_9(arg_17_0, arg_17_1)
		arg_17_1 = var_0_16(arg_17_0, arg_17_1, var_0_11, true)

		local var_17_4 = arg_17_0:sub(arg_17_1, arg_17_1)

		arg_17_1 = arg_17_1 + 1

		if var_17_4 == "}" then
			break
		end

		if var_17_4 ~= "," then
			var_0_17(arg_17_0, arg_17_1, "expected '}' or ','")
		end
	end

	return var_17_0, arg_17_1
end

local var_0_25 = {
	["\""] = var_0_20,
	["0"] = var_0_21,
	["1"] = var_0_21,
	["2"] = var_0_21,
	["3"] = var_0_21,
	["4"] = var_0_21,
	["5"] = var_0_21,
	["6"] = var_0_21,
	["7"] = var_0_21,
	["8"] = var_0_21,
	["9"] = var_0_21,
	["-"] = var_0_21,
	t = var_0_22,
	f = var_0_22,
	n = var_0_22,
	["["] = var_0_23,
	["{"] = var_0_24
}

function var_0_9(arg_18_0, arg_18_1)
	local var_18_0 = arg_18_0:sub(arg_18_1, arg_18_1)
	local var_18_1 = var_0_25[var_18_0]

	if var_18_1 then
		return var_18_1(arg_18_0, arg_18_1)
	end

	var_0_17(arg_18_0, arg_18_1, "unexpected character '" .. var_18_0 .. "'")
end

function json.decode(arg_19_0)
	if type(arg_19_0) ~= "string" then
		error("expected argument of type string, got " .. type(arg_19_0))
	end

	local var_19_0, var_19_1 = var_0_9(arg_19_0, var_0_16(arg_19_0, 1, var_0_11, true))
	local var_19_2 = var_0_16(arg_19_0, var_19_1, var_0_11, true)

	if var_19_2 <= #arg_19_0 then
		var_0_17(arg_19_0, var_19_2, "trailing garbage")
	end

	return var_19_0
end

local function var_0_26(arg_20_0)
	local var_20_0 = "{ "

	for iter_20_0, iter_20_1 in pairs(arg_20_0) do
		var_20_0 = var_20_0 .. tostring(iter_20_0) .. " = " .. tostring(iter_20_1) .. ", "
	end

	return var_20_0 .. "}"
end

function loadJsonStruct(arg_21_0, arg_21_1)
	if arg_21_1 == nil then
		arg_21_1 = true
	end

	local var_21_0 = {}
	local var_21_1 = g_game.getLocalPlayer()

	if arg_21_1 and not var_21_1 then
		return
	end

	if g_resources.fileExists(arg_21_0) then
		local var_21_2, var_21_3 = pcall(function()
			return json.decode(g_resources.readFileContents(arg_21_0))
		end)

		if not var_21_2 then
			g_logger.error("Error while reading json at : " .. arg_21_0 .. " Details: " .. var_21_3)

			return var_21_0
		end

		var_21_0 = var_21_3
	end

	return var_21_0
end

function saveJsonStruct(arg_23_0, arg_23_1)
	g_logger.debug("Struct being saved: " .. var_0_26(arg_23_1))

	local var_23_0, var_23_1 = pcall(function()
		return json.encode(arg_23_1)
	end)

	if not var_23_0 then
		return g_logger.error("Error while saving json at: " .. arg_23_0 .. " Details: " .. var_23_1)
	end

	if var_23_1:len() > 104857600 then
		return g_logger.error("Something went wrong, file is above 100MB, won't be saved")
	end

	g_resources.writeFileContents(arg_23_0, var_23_1)
end
