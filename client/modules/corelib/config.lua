local function var_0_0(arg_1_0)
	if type(arg_1_0) == "table" then
		if arg_1_0.x and arg_1_0.width then
			return recttostring(arg_1_0)
		elseif arg_1_0.x then
			return pointtostring(arg_1_0)
		elseif arg_1_0.width then
			return sizetostring(arg_1_0)
		elseif arg_1_0.r then
			return colortostring(arg_1_0)
		else
			return arg_1_0
		end
	elseif arg_1_0 == nil then
		return ""
	else
		return tostring(arg_1_0)
	end
end

function Config.set(arg_2_0, arg_2_1, arg_2_2)
	arg_2_0:setValue(arg_2_1, var_0_0(arg_2_2))
end

function Config.setDefault(arg_3_0, arg_3_1, arg_3_2)
	if arg_3_0:exists(arg_3_1) then
		return false
	end

	arg_3_0:set(arg_3_1, arg_3_2)

	return true
end

function Config.get(arg_4_0, arg_4_1, arg_4_2)
	if not arg_4_0:exists(arg_4_1) and arg_4_2 ~= nil then
		arg_4_0:set(arg_4_1, arg_4_2)
	end

	return arg_4_0:getValue(arg_4_1)
end

function Config.getString(arg_5_0, arg_5_1, arg_5_2)
	return arg_5_0:get(arg_5_1, arg_5_2)
end

function Config.getInteger(arg_6_0, arg_6_1, arg_6_2)
	return tonumber(arg_6_0:get(arg_6_1, arg_6_2)) or 0
end

function Config.getNumber(arg_7_0, arg_7_1, arg_7_2)
	return tonumber(arg_7_0:get(arg_7_1, arg_7_2)) or 0
end

function Config.getBoolean(arg_8_0, arg_8_1, arg_8_2)
	return toboolean(arg_8_0:get(arg_8_1, arg_8_2))
end

function Config.getPoint(arg_9_0, arg_9_1, arg_9_2)
	return topoint(arg_9_0:get(arg_9_1, arg_9_2))
end

function Config.getRect(arg_10_0, arg_10_1, arg_10_2)
	return torect(arg_10_0:get(arg_10_1, arg_10_2))
end

function Config.getSize(arg_11_0, arg_11_1, arg_11_2)
	return tosize(arg_11_0:get(arg_11_1, arg_11_2))
end

function Config.getColor(arg_12_0, arg_12_1, arg_12_2)
	return tocolor(arg_12_0:get(arg_12_1, arg_12_2))
end
