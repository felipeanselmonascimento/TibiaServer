if not TempOptions then
	TempOptions = {
		options = {}
	}
	TempOptions.__index = TempOptions
end

function TempOptions.setOption(arg_1_0, arg_1_1, arg_1_2)
	local var_1_0 = GameOptions:getDataSet(arg_1_1)

	if var_1_0.tempApply and not var_1_0.tempApply(arg_1_2) then
		g_logger.info("Failed to apply tmp option: " .. arg_1_1)

		return
	end

	arg_1_0.options[arg_1_1] = arg_1_2
end

function TempOptions.getOption(arg_2_0, arg_2_1)
	return arg_2_0.options[arg_2_1]
end

function TempOptions.resetOption(arg_3_0, arg_3_1)
	arg_3_0.options[arg_3_1] = nil
end

function TempOptions.resetAllOptions(arg_4_0)
	arg_4_0.options = {}
end

function TempOptions.applyOptions(arg_5_0)
	for iter_5_0, iter_5_1 in pairs(arg_5_0.options) do
		GameOptions:setOption(iter_5_0, iter_5_1)
	end

	arg_5_0:resetAllOptions()
end
