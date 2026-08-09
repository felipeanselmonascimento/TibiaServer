function InputMessage.getData(arg_1_0)
	local var_1_0 = arg_1_0:getU8()

	if var_1_0 == NetworkMessageTypes.Boolean then
		return numbertoboolean(arg_1_0:getU8())
	elseif var_1_0 == NetworkMessageTypes.U8 then
		return arg_1_0:getU8()
	elseif var_1_0 == NetworkMessageTypes.U16 then
		return arg_1_0:getU16()
	elseif var_1_0 == NetworkMessageTypes.U32 then
		return arg_1_0:getU32()
	elseif var_1_0 == NetworkMessageTypes.U64 then
		return arg_1_0:getU64()
	elseif var_1_0 == NetworkMessageTypes.NumberString then
		return tonumber(arg_1_0:getString())
	elseif var_1_0 == NetworkMessageTypes.String then
		return arg_1_0:getString()
	elseif var_1_0 == NetworkMessageTypes.Table then
		return arg_1_0:getTable()
	else
		perror("Unknown data type " .. var_1_0)
	end

	return nil
end

function InputMessage.getTable(arg_2_0)
	local var_2_0 = {}
	local var_2_1 = arg_2_0:getU16()

	for iter_2_0 = 1, var_2_1 do
		var_2_0[arg_2_0:getData()] = arg_2_0:getData()
	end

	return var_2_0
end

function InputMessage.getColor(arg_3_0)
	return {
		r = arg_3_0:getU8(),
		g = arg_3_0:getU8(),
		b = arg_3_0:getU8(),
		a = arg_3_0:getU8()
	}
end

function InputMessage.getPosition(arg_4_0)
	return {
		x = arg_4_0:getU16(),
		y = arg_4_0:getU16(),
		z = arg_4_0:getU8()
	}
end
