local var_0_0 = AttachedEffectManager.registerThingConfig(ThingCategoryCreature, 618)

var_0_0:set(1, {
	speed = 10,
	onAttach = function(arg_1_0, arg_1_1, arg_1_2)
		arg_1_2(arg_1_0, arg_1_1)
		print("onAttach in Config: ", arg_1_0:getId(), arg_1_1:getName())
	end
})
var_0_0:set(2, {
	speed = 1,
	dirOffset = {
		[North] = {
			0,
			-5,
			true
		},
		[East] = {
			10,
			-5
		},
		[South] = {
			0,
			10
		},
		[West] = {
			-10,
			0,
			true
		}
	},
	onAttach = function(arg_2_0, arg_2_1, arg_2_2)
		print("onAttach in Config: ", arg_2_0:getId(), arg_2_1:getName())
	end,
	onDetach = function(arg_3_0, arg_3_1, arg_3_2)
		print("onDetach in Config: ", arg_3_0:getId(), arg_3_1:getName())
	end
})
