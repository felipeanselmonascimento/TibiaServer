Bit = {}

function Bit.bit(arg_1_0)
	return 2^arg_1_0
end

function Bit.hasBit(arg_2_0, arg_2_1)
	return arg_2_1 <= arg_2_0 % (arg_2_1 + arg_2_1)
end

function Bit.setbit(arg_3_0, arg_3_1)
	return Bit.hasBit(arg_3_0, arg_3_1) and arg_3_0 or arg_3_0 + arg_3_1
end

function Bit.clearbit(arg_4_0, arg_4_1)
	return Bit.hasBit(arg_4_0, arg_4_1) and arg_4_0 - arg_4_1 or arg_4_0
end
