local var_0_0 = {}
local var_0_1 = {}
local var_0_2 = {}
local var_0_3 = {}
local var_0_4 = 65000

function ProtocolGame.onOpcode(arg_1_0, arg_1_1, arg_1_2)
	for iter_1_0, iter_1_1 in pairs(var_0_0) do
		if iter_1_0 == arg_1_1 then
			iter_1_1(arg_1_0, arg_1_2)

			return true
		end
	end

	return false
end

function ProtocolGame.onExtendedOpcode(arg_2_0, arg_2_1, arg_2_2)
	local var_2_0 = var_0_1[arg_2_1]

	if var_2_0 then
		var_2_0(arg_2_0, arg_2_1, arg_2_2)
	end

	local var_2_1 = var_0_2[arg_2_1]

	if var_2_1 then
		local var_2_2 = arg_2_2:sub(1, 1)
		local var_2_3 = arg_2_2:sub(2)

		if var_2_2 ~= "E" and var_2_2 ~= "P" then
			var_0_3[arg_2_1] = ""
		end

		if var_2_2 ~= "S" and var_2_2 ~= "P" and var_2_2 ~= "E" then
			var_0_3[arg_2_1] = arg_2_2
		else
			var_0_3[arg_2_1] = var_0_3[arg_2_1] .. var_2_3
		end

		if var_2_2 ~= "S" and var_2_2 ~= "P" then
			local var_2_4, var_2_5 = pcall(function()
				return json.decode(var_0_3[arg_2_1])
			end)

			var_0_3[arg_2_1] = nil

			if not var_2_4 then
				error("Invalid data in extended JSON opcode (" .. var_2_4 .. "): " .. var_2_5)

				return
			end

			var_2_1(arg_2_0, arg_2_1, var_2_5)
		end
	end
end

function ProtocolGame.registerOpcode(arg_4_0, arg_4_1)
	if var_0_0[arg_4_0] then
		error("opcode " .. arg_4_0 .. " already registered will be overriden")
	end

	var_0_0[arg_4_0] = arg_4_1
end

function ProtocolGame.unregisterOpcode(arg_5_0)
	var_0_0[arg_5_0] = nil
end

function ProtocolGame.registerExtendedOpcode(arg_6_0, arg_6_1)
	if not arg_6_1 or type(arg_6_1) ~= "function" then
		error("Invalid callback.")
	end

	if arg_6_0 < 0 or arg_6_0 > 255 then
		error("Invalid opcode. Range: 0-255")
	end

	if var_0_1[arg_6_0] then
		error("Opcode is already taken.")
	end

	var_0_1[arg_6_0] = arg_6_1
end

function ProtocolGame.unregisterExtendedOpcode(arg_7_0)
	if arg_7_0 < 0 or arg_7_0 > 255 then
		error("Invalid opcode. Range: 0-255")
	end

	if not var_0_1[arg_7_0] then
		error("Opcode is not registered.")
	end

	var_0_1[arg_7_0] = nil
end

function ProtocolGame.registerExtendedJSONOpcode(arg_8_0, arg_8_1)
	if not arg_8_1 or type(arg_8_1) ~= "function" then
		error("Invalid callback.")
	end

	if arg_8_0 < 0 or arg_8_0 > 255 then
		error("Invalid opcode. Range: 0-255")
	end

	if var_0_2[arg_8_0] then
		error("Opcode is already taken.")
	end

	var_0_2[arg_8_0] = arg_8_1
end

function ProtocolGame.unregisterExtendedJSONOpcode(arg_9_0)
	if arg_9_0 < 0 or arg_9_0 > 255 then
		error("Invalid opcode. Range: 0-255")
	end

	if not var_0_2[arg_9_0] then
		error("Opcode is not registered.")
	end

	var_0_2[arg_9_0] = nil
end

function ProtocolGame.sendExtendedJSONOpcode(arg_10_0, arg_10_1, arg_10_2)
	if arg_10_1 < 0 or arg_10_1 > 255 then
		error("Invalid opcode. Range: 0-255")
	end

	if type(arg_10_2) ~= "table" then
		error("Invalid data type, should be table")
	end

	local var_10_0 = json.encode(arg_10_2)
	local var_10_1 = {}

	for iter_10_0 = 1, #var_10_0, var_0_4 do
		var_10_1[#var_10_1 + 1] = var_10_0:sub(iter_10_0, iter_10_0 + var_0_4 - 1)
	end

	if #var_10_1 == 1 then
		arg_10_0:sendExtendedOpcode(arg_10_1, var_10_1[1])

		return
	end

	arg_10_0:sendExtendedOpcode(arg_10_1, "S" .. var_10_1[1])

	for iter_10_1 = 2, #var_10_1 - 1 do
		arg_10_0:sendExtendedOpcode(arg_10_1, "P" .. var_10_1[iter_10_1])
	end

	arg_10_0:sendExtendedOpcode(arg_10_1, "E" .. var_10_1[#var_10_1])
end
