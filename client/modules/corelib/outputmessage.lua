function OutputMessage.addData(arg_1_0, arg_1_1)
	if type(arg_1_1) == "boolean" then
		arg_1_0:addU8(NetworkMessageTypes.Boolean)
		arg_1_0:addU8(booleantonumber(arg_1_1))
	elseif type(arg_1_1) == "number" then
		if math.isu8(arg_1_1) then
			arg_1_0:addU8(NetworkMessageTypes.U8)
			arg_1_0:addU8(arg_1_1)
		elseif math.isu16(arg_1_1) then
			arg_1_0:addU8(NetworkMessageTypes.U16)
			arg_1_0:addU16(arg_1_1)
		elseif math.isu32(arg_1_1) then
			arg_1_0:addU8(NetworkMessageTypes.U32)
			arg_1_0:addU32(arg_1_1)
		elseif math.isu64(arg_1_1) then
			arg_1_0:addU8(NetworkMessageTypes.U64)
			arg_1_0:addU64(arg_1_1)
		else
			arg_1_0:addU8(NetworkMessageTypes.NumberString)
			arg_1_0:addString(tostring(arg_1_1))
		end
	elseif type(arg_1_1) == "string" then
		arg_1_0:addU8(NetworkMessageTypes.String)
		arg_1_0:addString(arg_1_1)
	elseif type(arg_1_1) == "table" then
		arg_1_0:addU8(NetworkMessageTypes.Table)
		arg_1_0:addTable(arg_1_1)
	else
		perror("Invalid data type " .. type(arg_1_1))
	end
end

function OutputMessage.addTable(arg_2_0, arg_2_1)
	local var_2_0 = 0
	local var_2_1 = arg_2_0:getWritePos()

	arg_2_0:addU16(var_2_0)

	local var_2_2 = arg_2_0:getWritePos() - var_2_1

	for iter_2_0, iter_2_1 in pairs(arg_2_1) do
		arg_2_0:addData(iter_2_0)
		arg_2_0:addData(iter_2_1)

		var_2_0 = var_2_0 + 1
	end

	local var_2_3 = arg_2_0:getWritePos()

	arg_2_0:setWritePos(var_2_1)
	arg_2_0:addU16(var_2_0)
	arg_2_0:setMessageSize(arg_2_0:getMessageSize() - var_2_2)
	arg_2_0:setWritePos(var_2_3)
end

function OutputMessage.addColor(arg_3_0, arg_3_1)
	arg_3_0:addU8(arg_3_1.r)
	arg_3_0:addU8(arg_3_1.g)
	arg_3_0:addU8(arg_3_1.b)
	arg_3_0:addU8(arg_3_1.a)
end

function OutputMessage.addPosition(arg_4_0, arg_4_1)
	arg_4_0:addU16(arg_4_1.x)
	arg_4_0:addU16(arg_4_1.y)
	arg_4_0:addU8(arg_4_1.z)
end
