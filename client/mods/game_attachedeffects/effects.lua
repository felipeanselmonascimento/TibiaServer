AttachedEffectManager.register(1, "Spoke Lighting", 12, ThingCategoryEffect, {
	speed = 0.5,
	onAttach = function(arg_1_0, arg_1_1)
		print("onAttach: ", arg_1_0:getId(), arg_1_1:getName())
	end,
	onDetach = function(arg_2_0, arg_2_1)
		print("onDetach: ", arg_2_0:getId(), arg_2_1:getName())
	end
})
AttachedEffectManager.register(2, "Bat Wings", 307, ThingCategoryCreature, {
	disableWalkAnimation = true,
	speed = 5,
	shader = "Outfit - Ghost",
	dirOffset = {
		[North] = {
			0,
			-10,
			true
		},
		[East] = {
			5,
			-5
		},
		[South] = {
			-5,
			0
		},
		[West] = {
			-10,
			-5,
			true
		}
	}
})
AttachedEffectManager.register(3, "Angel Light", 50, ThingCategoryEffect, {
	shader = "Map - Party"
})
AttachedEffectManager.register(4, "Brino - Effect", 2558, ThingCategoryCreature, {
	dirOffset = {
		[North] = {
			0,
			0,
			true
		},
		[East] = {
			0,
			0,
			true
		},
		[South] = {
			0,
			0,
			true
		},
		[West] = {
			0,
			0,
			true
		}
	}
})
AttachedEffectManager.register(5, "Brino - Effect", 2559, ThingCategoryCreature, {
	dirOffset = {
		[North] = {
			0,
			0,
			false
		},
		[East] = {
			0,
			0,
			false
		},
		[South] = {
			0,
			0,
			false
		},
		[West] = {
			0,
			0,
			false
		}
	}
})
AttachedEffectManager.register(6, "Morzakal Aura", 2765, ThingCategoryCreature, {
	dirOffset = {
		[North] = {
			0,
			0,
			true
		},
		[East] = {
			0,
			0,
			true
		},
		[South] = {
			0,
			0,
			true
		},
		[West] = {
			0,
			0,
			true
		}
	}
})
AttachedEffectManager.register(7, "Morzakal Aura", 2766, ThingCategoryCreature, {
	dirOffset = {
		[North] = {
			0,
			0,
			false
		},
		[East] = {
			0,
			0,
			false
		},
		[South] = {
			0,
			0,
			false
		},
		[West] = {
			0,
			0,
			false
		}
	}
})
AttachedEffectManager.register(8, "Velradon Aura", 2767, ThingCategoryCreature, {
	dirOffset = {
		[North] = {
			0,
			0,
			true
		},
		[East] = {
			0,
			0,
			true
		},
		[South] = {
			0,
			0,
			true
		},
		[West] = {
			0,
			0,
			true
		}
	}
})
AttachedEffectManager.register(9, "Velradon Aura", 2768, ThingCategoryCreature, {
	dirOffset = {
		[North] = {
			0,
			0,
			false
		},
		[East] = {
			0,
			0,
			false
		},
		[South] = {
			0,
			0,
			false
		},
		[West] = {
			0,
			0,
			false
		}
	}
})
