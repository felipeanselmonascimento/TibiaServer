WheelNode = {}
WheelNode._index = WheelNode

function WheelNode.new(arg_1_0)
	local var_1_0 = {
		connecteds = {},
		connections = {}
	}

	setmetatable(var_1_0, WheelNode)

	return var_1_0
end

WheelNodes = {}

for iter_0_0 = 1, 36 do
	WheelNodes[iter_0_0] = WheelNode:new()
end

WheelNodes[15].connections = {
	14,
	9
}
WheelNodes[9].connections = {
	14,
	10,
	3,
	8
}
WheelNodes[14].connections = {
	9,
	20,
	13,
	8
}
WheelNodes[13].connections = {
	8,
	14,
	19,
	7
}
WheelNodes[8].connections = {
	14,
	9,
	13,
	3,
	7,
	2
}
WheelNodes[3].connections = {
	8,
	9,
	4,
	2
}
WheelNodes[2].connections = {
	3,
	8,
	7,
	1
}
WheelNodes[7].connections = {
	8,
	13,
	2,
	1
}
WheelNodes[1].connections = {}
WheelNodes[15].connecteds = {}
WheelNodes[9].connecteds = {
	14,
	15,
	10,
	3,
	8
}
WheelNodes[14].connecteds = {
	9,
	15,
	20,
	13,
	8
}
WheelNodes[13].connecteds = {
	8,
	14,
	19,
	7
}
WheelNodes[8].connecteds = {
	14,
	9,
	13,
	3,
	7,
	2
}
WheelNodes[3].connecteds = {
	8,
	9,
	4,
	2
}
WheelNodes[2].connecteds = {
	3,
	8,
	7,
	1
}
WheelNodes[7].connecteds = {
	8,
	13,
	2,
	1
}
WheelNodes[1].connecteds = {
	2,
	7
}
WheelNodes[16].connections = {
	17,
	10
}
WheelNodes[17].connections = {
	10,
	23,
	18,
	11
}
WheelNodes[10].connections = {
	9,
	17,
	4,
	11
}
WheelNodes[4].connections = {
	3,
	10,
	11,
	5
}
WheelNodes[11].connections = {
	10,
	17,
	4,
	18,
	5,
	12
}
WheelNodes[18].connections = {
	17,
	11,
	24,
	12
}
WheelNodes[12].connections = {
	11,
	18,
	5,
	6
}
WheelNodes[5].connections = {
	4,
	11,
	12,
	6
}
WheelNodes[6].connections = {}
WheelNodes[16].connecteds = {}
WheelNodes[17].connecteds = {
	10,
	16,
	23,
	18,
	11
}
WheelNodes[10].connecteds = {
	9,
	16,
	17,
	4,
	11
}
WheelNodes[4].connecteds = {
	3,
	10,
	11,
	5
}
WheelNodes[11].connecteds = {
	10,
	17,
	4,
	18,
	5,
	12
}
WheelNodes[18].connecteds = {
	17,
	11,
	24,
	12
}
WheelNodes[12].connecteds = {
	11,
	18,
	5,
	6
}
WheelNodes[5].connecteds = {
	4,
	11,
	12,
	6
}
WheelNodes[6].connecteds = {
	12,
	5
}
WheelNodes[22].connections = {
	23,
	28
}
WheelNodes[23].connections = {
	28,
	17,
	24,
	29
}
WheelNodes[28].connections = {
	23,
	27,
	29,
	34
}
WheelNodes[24].connections = {
	23,
	18,
	29,
	30
}
WheelNodes[29].connections = {
	23,
	28,
	24,
	34,
	30,
	35
}
WheelNodes[34].connections = {
	28,
	33,
	29,
	35
}
WheelNodes[30].connections = {
	24,
	29,
	35,
	36
}
WheelNodes[35].connections = {
	29,
	34,
	30,
	36
}
WheelNodes[36].connections = {}
WheelNodes[22].connecteds = {}
WheelNodes[23].connecteds = {
	22,
	28,
	17,
	24,
	29
}
WheelNodes[28].connecteds = {
	22,
	23,
	27,
	29,
	34
}
WheelNodes[24].connecteds = {
	23,
	18,
	29,
	30
}
WheelNodes[29].connecteds = {
	23,
	28,
	24,
	34,
	30,
	35
}
WheelNodes[34].connecteds = {
	28,
	33,
	29,
	35
}
WheelNodes[30].connecteds = {
	24,
	29,
	35,
	36
}
WheelNodes[35].connecteds = {
	29,
	34,
	30,
	36
}
WheelNodes[36].connecteds = {
	30,
	35
}
WheelNodes[21].connections = {
	20,
	27
}
WheelNodes[20].connections = {
	14,
	27,
	19,
	26
}
WheelNodes[27].connections = {
	28,
	20,
	26,
	33
}
WheelNodes[19].connections = {
	13,
	20,
	26,
	25
}
WheelNodes[26].connections = {
	27,
	20,
	19,
	25,
	32,
	33
}
WheelNodes[33].connections = {
	27,
	34,
	26,
	32
}
WheelNodes[25].connections = {
	19,
	26,
	32,
	31
}
WheelNodes[32].connections = {
	26,
	25,
	33,
	31
}
WheelNodes[31].connections = {}
WheelNodes[21].connecteds = {}
WheelNodes[20].connecteds = {
	21,
	14,
	27,
	19,
	26
}
WheelNodes[27].connecteds = {
	21,
	28,
	20,
	26,
	33
}
WheelNodes[19].connecteds = {
	13,
	20,
	26,
	25
}
WheelNodes[26].connecteds = {
	27,
	20,
	19,
	25,
	32,
	33
}
WheelNodes[33].connecteds = {
	27,
	34,
	26,
	32
}
WheelNodes[25].connecteds = {
	19,
	26,
	32,
	31
}
WheelNodes[32].connecteds = {
	26,
	25,
	33,
	31
}
WheelNodes[31].connecteds = {
	25,
	32
}

function canReachRootNodeFromNode(arg_2_0, arg_2_1)
	local var_2_0 = {
		arg_2_0
	}
	local var_2_1 = {}
	local var_2_2 = {
		[21] = true,
		[15] = true,
		[16] = true,
		[22] = true
	}

	while #var_2_0 > 0 do
		local var_2_3 = var_2_0[1]

		table.remove(var_2_0, 1)

		local var_2_4 = WheelNodes[var_2_3]

		if var_2_2[var_2_3] then
			return true
		end

		for iter_2_0, iter_2_1 in ipairs(var_2_4.connecteds) do
			if not var_2_1[iter_2_1] and WheelOfDestiny.isLitFull(iter_2_1) and iter_2_1 ~= arg_2_1 then
				table.insert(var_2_0, iter_2_1)
			end
		end

		var_2_1[var_2_3] = true
	end

	return false
end
