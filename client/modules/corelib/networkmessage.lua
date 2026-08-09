local var_0_0 = {}
local var_0_1 = {
	stakpos = 0,
	z = 0,
	y = 0,
	x = 0
}

function var_0_0.create(arg_1_0)
	local var_1_0 = var_0_1

	var_1_0.x = arg_1_0.x
	var_1_0.y = arg_1_0.y
	var_1_0.z = arg_1_0.z

	return setmetatable(var_1_0, {
		__index = var_0_0
	})
end

function printPosBuff(arg_2_0)
	return string.format("Position(%d, %d, %d)", arg_2_0.x, arg_2_0.y, arg_2_0.z)
end

function NetPosition(arg_3_0)
	return var_0_0.create(arg_3_0)
end

local var_0_2 = 34590
local var_0_3 = 1000
local var_0_4 = 8
local var_0_5 = 2
local var_0_6 = 4
local var_0_7 = 8
local var_0_8 = var_0_2 - var_0_5 - var_0_6 - var_0_7 - 10

NetworkMessage = {}

local var_0_9 = {
	overrun = false,
	length = 0,
	position = 1,
	buffer = {}
}

function NetworkMessage.create(arg_4_0)
	local var_4_0 = var_0_9

	var_4_0.buffer = arg_4_0
	var_4_0.length = #arg_4_0

	return setmetatable(var_4_0, {
		__index = NetworkMessage
	})
end

function NetworkMessage.reset(arg_5_0)
	arg_5_0.position = var_0_9.position
	arg_5_0.length = var_0_9.length
	arg_5_0.buffer = var_0_9.buffer
	arg_5_0.overrun = var_0_9.overrun
end

function NetworkMessage.getByte(arg_6_0)
	if not arg_6_0:canRead(1) then
		return 0
	end

	local var_6_0 = arg_6_0.position

	arg_6_0.position = arg_6_0.position + 1

	return arg_6_0.buffer[var_6_0]
end

function NetworkMessage.skipBytes(arg_7_0, arg_7_1)
	arg_7_0.position = arg_7_0.position + arg_7_1
end

function NetworkMessage.getBufferPosition(arg_8_0)
	return arg_8_0.position
end

function NetworkMessage.getU16(arg_9_0)
	if not arg_9_0:canRead(2) then
		return 0
	end

	local var_9_0 = arg_9_0.position

	arg_9_0.position = arg_9_0.position + 2

	local var_9_1 = 0

	for iter_9_0 = var_9_0, arg_9_0.position - 1 do
		var_9_1 = arg_9_0.buffer[iter_9_0] + var_9_1
	end

	return var_9_1
end

function NetworkMessage.readBytes(arg_10_0, arg_10_1)
	if not arg_10_0:canRead(arg_10_1 - 1) then
		return 0
	end

	local var_10_0 = arg_10_0.position

	arg_10_0.position = arg_10_0.position + arg_10_1

	local var_10_1 = 0
	local var_10_2 = 0

	for iter_10_0 = var_10_0, arg_10_0.position - 1 do
		var_10_2 = var_10_2 + 1
		var_10_1 = var_10_1 + arg_10_0.buffer[iter_10_0] * 256^(var_10_2 - 1)
	end

	return var_10_1
end

function NetworkMessage.getString(arg_11_0)
	local var_11_0 = arg_11_0:getU16()

	if var_11_0 == 0 or not arg_11_0:canRead(var_11_0 - 1) then
		print(var_11_0)

		return false
	end

	local var_11_1 = ""

	for iter_11_0 = 0, var_11_0 - 1 do
		var_11_1 = string.format("%s%s", var_11_1, string.char(arg_11_0.buffer[arg_11_0.position + iter_11_0]))
	end

	arg_11_0.position = arg_11_0.position + var_11_0

	return var_11_1
end

function NetworkMessage.addString(arg_12_0, arg_12_1)
	if not arg_12_0:addBytes(#arg_12_1, 2, false) then
		return false
	end

	local var_12_0 = arg_12_1:len()

	for iter_12_0 = 1, var_12_0 do
		local var_12_1 = string.sub(arg_12_1, iter_12_0, iter_12_0):byte()

		arg_12_0.position = arg_12_0.position + 1
		arg_12_0.buffer[arg_12_0.position] = var_12_1
	end

	arg_12_0.length = arg_12_0.length + #arg_12_1

	return true
end

function NetworkMessage.addBytes(arg_13_0, arg_13_1, arg_13_2, arg_13_3)
	if arg_13_3 then
		arg_13_1 = arg_13_1 * 2
	end

	if arg_13_1 >= 256^arg_13_2 then
		return false
	end

	for iter_13_0 = arg_13_2, 1, -1 do
		local var_13_0 = 256^(iter_13_0 - 1)

		arg_13_0.position = arg_13_0.position + 1
		arg_13_0.buffer[arg_13_0.position] = math.floor(arg_13_1 / var_13_0)
		arg_13_1 = arg_13_1 % var_13_0
	end

	arg_13_0.length = arg_13_0.length + arg_13_2

	return true
end

function NetworkMessage.getRanges(arg_14_0, arg_14_1, arg_14_2)
	local var_14_0 = 0
	local var_14_1 = 256^arg_14_1 - 1

	if arg_14_2 then
		var_14_1 = math.floor(var_14_1 / 2)
		var_14_0 = -var_14_1 - 1
	end

	return -var_14_0, var_14_1
end

function NetworkMessage.canRead(arg_15_0, arg_15_1)
	if arg_15_0.position + arg_15_1 > arg_15_0.length + 8 or arg_15_1 >= var_0_2 - arg_15_0.position then
		arg_15_0.overrun = true

		return false
	end

	return true
end

function NetworkMessage.getU8(arg_16_0)
	return arg_16_0:readBytes(1, false)
end

function NetworkMessage.getU16(arg_17_0)
	return arg_17_0:readBytes(2, false)
end

function NetworkMessage.getU32(arg_18_0)
	return arg_18_0:readBytes(4, false)
end

function NetworkMessage.getU64(arg_19_0)
	return arg_19_0:readBytes(8, false)
end

function NetworkMessage.getI8(arg_20_0)
	return arg_20_0:readBytes(1, true)
end

function NetworkMessage.getI16(arg_21_0)
	return arg_21_0:readBytes(2, true)
end

function NetworkMessage.getI32(arg_22_0)
	return arg_22_0:readBytes(4, true)
end

function NetworkMessage.getI64(arg_23_0)
	return arg_23_0:readBytes(8, true)
end

function NetworkMessage.addPosition(arg_24_0, arg_24_1)
	arg_24_0:addU16(arg_24_1.x)
	arg_24_0:addU16(arg_24_1.y)
	arg_24_0:addU8(arg_24_1.z)
end

function NetworkMessage.getPosition(arg_25_0)
	local var_25_0 = {
		x = arg_25_0:getU16(),
		y = arg_25_0:getU16(),
		z = arg_25_0:getU8()
	}

	return NetPosition(var_25_0)
end

function NetworkMessage.addU8(arg_26_0, arg_26_1)
	return arg_26_0:addBytes(arg_26_1, 1, false)
end

function NetworkMessage.addU16(arg_27_0, arg_27_1)
	return arg_27_0:addBytes(arg_27_1, 2, false)
end

function NetworkMessage.addU32(arg_28_0, arg_28_1)
	return arg_28_0:addBytes(arg_28_1, 4, false)
end

function NetworkMessage.addU64(arg_29_0, arg_29_1)
	return arg_29_0:addBytes(arg_29_1, 8, false)
end

function NetworkMessage.addI8(arg_30_0, arg_30_1)
	return arg_30_0:addBytes(arg_30_1, 1, true)
end

function NetworkMessage.addI16(arg_31_0, arg_31_1)
	return arg_31_0:addBytes(arg_31_1, 2, true)
end

function NetworkMessage.addI32(arg_32_0, arg_32_1)
	return arg_32_0:addBytes(arg_32_1, 4, true)
end

function NetworkMessage.addI64(arg_33_0, arg_33_1)
	return arg_33_0:addBytes(arg_33_1, 8, true)
end
