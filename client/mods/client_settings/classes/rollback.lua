if not RollbackConfig then
	RollbackConfig = {
		startRecord = false,
		options = {},
		windows = {}
	}
end

function RollbackConfig.registerWindow(arg_1_0, arg_1_1)
	if not arg_1_0.startRecord then
		return
	end

	arg_1_0.windows[arg_1_1] = true

	local var_1_0 = GameOptions:getOptions()
	local var_1_1 = GameOptions:getLoadedWindow(arg_1_1)

	for iter_1_0, iter_1_1 in pairs(var_1_1:recursiveGetChildren()) do
		local var_1_2 = iter_1_1:getId()

		if var_1_2 and GameOptions:getDataSet(var_1_2) then
			arg_1_0.options[var_1_2] = var_1_0[var_1_2].value
		end
	end
end

function RollbackConfig.apply(arg_2_0)
	for iter_2_0, iter_2_1 in pairs(arg_2_0.options) do
		GameOptions:setOption(iter_2_0, iter_2_1)
	end

	arg_2_0.options = {}
	arg_2_0.windows = {}
end

function RollbackConfig.reset(arg_3_0)
	arg_3_0.options = {}
	arg_3_0.windows = {}
	arg_3_0.startRecord = false
end

function RollbackConfig.startRecording(arg_4_0)
	arg_4_0:reset()

	arg_4_0.startRecord = true
end
