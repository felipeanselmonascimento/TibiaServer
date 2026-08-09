function string.split(arg_1_0, arg_1_1)
	local var_1_0 = 1
	local var_1_1 = {}

	while true do
		local var_1_2 = string.find(arg_1_0, arg_1_1, var_1_0, true)

		if not var_1_2 then
			break
		end

		table.insert(var_1_1, string.sub(arg_1_0, var_1_0, var_1_2 - 1))

		var_1_0 = var_1_2 + string.len(arg_1_1)
	end

	table.insert(var_1_1, string.sub(arg_1_0, var_1_0))
	table.removevalue(var_1_1, "")

	return var_1_1
end

function string.starts(arg_2_0, arg_2_1)
	return string.sub(arg_2_0, 1, #arg_2_1) == arg_2_1
end

function string.ends(arg_3_0, arg_3_1)
	return arg_3_1 == "" or string.sub(arg_3_0, -string.len(arg_3_1)) == arg_3_1
end

function string.trim(arg_4_0)
	return string.match(arg_4_0, "^%s*(.*%S)") or ""
end

function string.explode(arg_5_0, arg_5_1, arg_5_2)
	if type(arg_5_1) ~= "string" or tostring(arg_5_0):len() == 0 or arg_5_1:len() == 0 then
		return {}
	end

	local var_5_0 = 0
	local var_5_1 = 1
	local var_5_2 = ""
	local var_5_3 = {}

	for iter_5_0, iter_5_1 in function()
		return string.find(arg_5_0, arg_5_1, var_5_1)
	end do
		local var_5_4 = arg_5_0:sub(var_5_1, iter_5_0 - 1):trim()

		table.insert(var_5_3, var_5_4)

		var_5_1 = iter_5_1 + 1
		var_5_0 = var_5_0 + 1

		if arg_5_2 ~= nil and var_5_0 == arg_5_2 then
			break
		end
	end

	local var_5_5 = arg_5_0:sub(var_5_1):trim()

	table.insert(var_5_3, var_5_5)

	return var_5_3
end

function string.contains(arg_7_0, arg_7_1, arg_7_2, arg_7_3, arg_7_4)
	if not arg_7_2 then
		arg_7_0 = arg_7_0:lower()
		arg_7_1 = arg_7_1:lower()
	end

	return string.find(arg_7_0, arg_7_1, arg_7_3 and arg_7_3 or 1, arg_7_4 == nil and true or false)
end

function setStringColor(arg_8_0, arg_8_1, arg_8_2)
	table.insert(arg_8_0, arg_8_1)
	table.insert(arg_8_0, tovar(arg_8_2))
end

function setStringFont(arg_9_0, arg_9_1, arg_9_2, arg_9_3)
	table.insert(arg_9_0, arg_9_1)
	table.insert(arg_9_0, arg_9_2)
	table.insert(arg_9_0, arg_9_3)
end

function string.parseHTML(arg_10_0)
	local var_10_0 = {}
	local var_10_1 = 1

	if not arg_10_0:find("<") or not arg_10_0:find(">") then
		return {
			{
				"",
				arg_10_0
			}
		}
	end

	while var_10_1 <= #arg_10_0 do
		local var_10_2, var_10_3 = arg_10_0:find("<(.-)>", var_10_1)

		if var_10_2 then
			local var_10_4 = arg_10_0:sub(var_10_2 + 1, var_10_3 - 1)
			local var_10_5 = "</" .. var_10_4:match("^(%a+)") .. ">"
			local var_10_6, var_10_7 = arg_10_0:find(var_10_5, var_10_3)

			if var_10_6 then
				local var_10_8 = arg_10_0:sub(var_10_1, var_10_2 - 1)

				if #var_10_8 > 0 then
					table.insert(var_10_0, {
						"",
						var_10_8
					})
				end

				local var_10_9
				local var_10_10
				local var_10_11
				local var_10_12

				if var_10_4 == "b" then
					var_10_9 = "bold"
				elseif var_10_4 == "i" then
					var_10_9 = "italic"
				elseif var_10_4 == "li" then
					var_10_9 = "list"
				elseif var_10_4:match("^font") then
					var_10_9 = "font"
					var_10_10 = var_10_4:match("color=\"(.-)\"")
					var_10_11 = var_10_4:match("type=\"(.-)\"")
					var_10_12 = var_10_4:match("style=\"(.-)\"")
				end

				local var_10_13 = arg_10_0:sub(var_10_3 + 1, var_10_6 - 1)
				local var_10_14 = {
					var_10_9,
					var_10_13
				}

				if var_10_10 then
					var_10_14[1] = "color"
					var_10_14[3] = var_10_10
				elseif var_10_11 then
					var_10_14[1] = "fontType"
					var_10_14[3] = var_10_11
				elseif var_10_12 then
					var_10_14[1] = "fontStyle"
					var_10_14[3] = var_10_12
				end

				table.insert(var_10_0, var_10_14)

				var_10_1 = var_10_7 + 1
			else
				break
			end
		else
			break
		end
	end

	local var_10_15 = arg_10_0:sub(var_10_1)

	if #var_10_15 > 0 then
		table.insert(var_10_0, {
			"",
			var_10_15
		})
	end

	return var_10_0
end

function string.tocolored(arg_11_0, arg_11_1)
	local var_11_0 = {}
	local var_11_1 = "()({.-|.-})()"
	local var_11_2 = 1

	arg_11_1 = arg_11_1 or "#F0F0F0"

	local function var_11_3(arg_12_0, arg_12_1)
		if arg_12_0 ~= "" then
			table.insert(var_11_0, arg_12_0)
			table.insert(var_11_0, arg_12_1)
		end
	end

	for iter_11_0, iter_11_1, iter_11_2 in arg_11_0:gmatch(var_11_1) do
		var_11_3(arg_11_0:sub(var_11_2, iter_11_0 - 1), arg_11_1)

		local var_11_4 = iter_11_1:match("{(.-)|")
		local var_11_5 = iter_11_1:match("|(.-)}")

		var_11_3(var_11_5, getItemColor(tonumber(var_11_4)))

		var_11_2 = iter_11_2
	end

	var_11_3(arg_11_0:sub(var_11_2), arg_11_1)

	return var_11_0
end

function string.empty(arg_13_0)
	return #arg_13_0 == 0
end

function string.todivide(arg_14_0, arg_14_1)
	local var_14_0 = {}

	for iter_14_0 in arg_14_0:gmatch("%S+") do
		table.insert(var_14_0, iter_14_0)
	end

	local var_14_1 = ""
	local var_14_2 = 0

	for iter_14_1, iter_14_2 in ipairs(var_14_0) do
		var_14_1 = var_14_1 .. iter_14_2
		var_14_2 = var_14_2 + 1

		if var_14_2 == arg_14_1 then
			var_14_1 = var_14_1 .. "\n"
			var_14_2 = 0
		elseif iter_14_1 ~= #var_14_0 then
			var_14_1 = var_14_1 .. " "
		end
	end

	return var_14_1
end

function string.capitalize(arg_15_0)
	return string.gsub(arg_15_0, "(%w)([%w]*)", function(arg_16_0, arg_16_1)
		return string.upper(arg_16_0) .. string.lower(arg_16_1)
	end)
end

function string.lineBreaks(arg_17_0, arg_17_1, arg_17_2)
	arg_17_2 = arg_17_2 or 0

	local var_17_0 = ""
	local var_17_1 = 1
	local var_17_2 = string.rep(" ", arg_17_2)

	while var_17_1 <= #arg_17_0 do
		if var_17_1 + arg_17_1 - 1 <= #arg_17_0 then
			var_17_0 = var_17_0 .. arg_17_0:sub(var_17_1, var_17_1 + arg_17_1 - 1) .. "\n" .. var_17_2
		else
			var_17_0 = var_17_0 .. arg_17_0:sub(var_17_1)
		end

		var_17_1 = var_17_1 + arg_17_1
	end

	return var_17_0
end

function string.containsTable(arg_18_0, arg_18_1)
	for iter_18_0, iter_18_1 in ipairs(arg_18_1) do
		if string.find(arg_18_0, iter_18_1) then
			return true
		end
	end

	return false
end

function string.searchEscape(arg_19_0)
	arg_19_0 = string.gsub(arg_19_0, "\\", "\\\\")
	arg_19_0 = string.gsub(arg_19_0, "\"", "\\\"")
	arg_19_0 = string.gsub(arg_19_0, "'", "\\'")
	arg_19_0 = string.gsub(arg_19_0, "\n", "\\n")
	arg_19_0 = string.gsub(arg_19_0, "\t", "\\t")
	arg_19_0 = string.gsub(arg_19_0, "\r", "\\r")
	arg_19_0 = string.gsub(arg_19_0, "%[", "\\[")
	arg_19_0 = string.gsub(arg_19_0, "%]", "\\]")

	return arg_19_0
end

function string.escape(arg_20_0)
	local var_20_0 = {
		["%"] = "%%",
		["+"] = "%+",
		[")"] = "%)",
		["-"] = "%-",
		["("] = "%(",
		["?"] = "%?",
		["$"] = "%$",
		["^"] = "%^",
		["*"] = "%*",
		["]"] = "%]",
		["["] = "%[",
		["."] = "%."
	}

	return (arg_20_0:gsub(".", var_20_0))
end

function string.escapeRichText(arg_21_0)
	arg_21_0 = string.gsub(arg_21_0, "\\", "\\\\")
	arg_21_0 = string.gsub(arg_21_0, "%[", "\\[")
	arg_21_0 = string.gsub(arg_21_0, "%]", "\\]")

	return arg_21_0
end

function string.tohex(arg_22_0)
	return (arg_22_0:gsub(".", function(arg_23_0)
		return string.format("%02X", string.byte(arg_23_0))
	end))
end

function string.utf8_to_latin1(arg_24_0)
	local var_24_0 = ""
	local var_24_1 = 1

	while var_24_1 <= #arg_24_0 do
		local var_24_2 = arg_24_0:byte(var_24_1)

		if var_24_2 >= 32 and var_24_2 < 128 or var_24_2 == 13 or var_24_2 == 10 or var_24_2 == 9 then
			var_24_0 = var_24_0 .. string.char(var_24_2)
			var_24_1 = var_24_1 + 1
		elseif var_24_2 == 194 or var_24_2 == 195 then
			local var_24_3 = arg_24_0:byte(var_24_1 + 1)

			if var_24_3 then
				if var_24_2 == 194 then
					if var_24_3 > 161 and var_24_3 < 187 then
						var_24_0 = var_24_0 .. string.char(var_24_3)
					end
				elseif var_24_2 == 195 then
					var_24_0 = var_24_0 .. string.char(64 + var_24_3)
				end
			end

			var_24_1 = var_24_1 + 2
		elseif var_24_2 >= 196 and var_24_2 <= 223 then
			var_24_1 = var_24_1 + 2
		elseif var_24_2 >= 224 and var_24_2 <= 237 then
			var_24_1 = var_24_1 + 3
		elseif var_24_2 >= 240 and var_24_2 <= 244 then
			var_24_1 = var_24_1 + 4
		else
			var_24_1 = var_24_1 + 1
		end
	end

	return var_24_0
end

function string.pack_custom(arg_25_0, ...)
	local var_25_0 = {
		...
	}
	local var_25_1 = {}
	local var_25_2 = 1
	local var_25_3 = 1

	while var_25_3 <= #arg_25_0 do
		local var_25_4 = arg_25_0:sub(var_25_3, var_25_3)
		local var_25_5 = arg_25_0:sub(var_25_3 + 1, var_25_3 + 1)
		local var_25_6 = var_25_4

		if var_25_5:match("%d") then
			var_25_6 = var_25_4 .. var_25_5
			var_25_3 = var_25_3 + 1
		end

		local var_25_7 = var_25_0[var_25_2] or 0

		if var_25_6 == "I1" then
			if var_25_7 < 0 or var_25_7 > 255 then
				error("Value out of range for I1: " .. tostring(var_25_7))
			end

			table.insert(var_25_1, string.char(var_25_7))
		elseif var_25_6 == "I2" then
			if var_25_7 < 0 or var_25_7 > 65535 then
				error("Value out of range for I2: " .. tostring(var_25_7))
			end

			table.insert(var_25_1, string.char(var_25_7 % 256, math.floor(var_25_7 / 256)))
		elseif var_25_6 == "I4" then
			if var_25_7 < 0 or var_25_7 > 4294967295 then
				error("Value out of range for I4: " .. tostring(var_25_7))
			end

			table.insert(var_25_1, string.char(var_25_7 % 256, math.floor(var_25_7 / 256) % 256, math.floor(var_25_7 / 65536) % 256, math.floor(var_25_7 / 16777216)))
		else
			error("Invalid format specifier: " .. var_25_6)
		end

		var_25_2 = var_25_2 + 1
		var_25_3 = var_25_3 + 1
	end

	return table.concat(var_25_1)
end

function string.unpack_custom(arg_26_0, arg_26_1)
	local var_26_0 = {}
	local var_26_1 = 1
	local var_26_2 = 1

	while var_26_2 <= #arg_26_0 do
		local var_26_3 = arg_26_0:sub(var_26_2, var_26_2)
		local var_26_4 = arg_26_0:sub(var_26_2 + 1, var_26_2 + 1)
		local var_26_5 = var_26_3

		if var_26_4:match("%d") then
			var_26_5 = var_26_3 .. var_26_4
			var_26_2 = var_26_2 + 1
		end

		if var_26_5 == "I1" then
			var_26_0[#var_26_0 + 1] = string.byte(arg_26_1, var_26_1)
			var_26_1 = var_26_1 + 1
		elseif var_26_5 == "I2" then
			local var_26_6, var_26_7 = string.byte(arg_26_1, var_26_1, var_26_1 + 1)

			var_26_0[#var_26_0 + 1] = var_26_6 + var_26_7 * 256
			var_26_1 = var_26_1 + 2
		elseif var_26_5 == "I4" then
			local var_26_8, var_26_9, var_26_10, var_26_11 = string.byte(arg_26_1, var_26_1, var_26_1 + 3)

			var_26_0[#var_26_0 + 1] = var_26_8 + var_26_9 * 256 + var_26_10 * 65536 + var_26_11 * 16777216
			var_26_1 = var_26_1 + 4
		else
			error("Invalid format specifier: " .. var_26_5)
		end

		var_26_2 = var_26_2 + 1
	end

	return unpack(var_26_0)
end

function string.urlencode(arg_27_0)
	if arg_27_0 then
		arg_27_0 = string.gsub(arg_27_0, "\n", "\r\n")
		arg_27_0 = string.gsub(arg_27_0, "([^%w ])", function(arg_28_0)
			return string.format("%%%02X", string.byte(arg_28_0))
		end)
		arg_27_0 = string.gsub(arg_27_0, " ", "+")
	end

	return arg_27_0
end

BALANCE_WIDGET = "[img src='/images/icons/icon-balance.png' offset='0 4' width='11' height='11'] "
STARGOLD_WIDGET = "[img src='/images/store/icon-star-gold.png' offset='0 3' width='9' height='10'] "
