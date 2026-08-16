local var_0_0 = {}
local var_0_1 = {}

local function var_0_2(arg_1_0, arg_1_1)
	local var_1_0 = 0
	local var_1_1 = 0
	local var_1_2 = false

	if arg_1_1 then
		if arg_1_1.speed then
			arg_1_0:setSpeed(arg_1_1.speed)
		end

		if arg_1_1.offset then
			var_1_0 = arg_1_1.offset[1] or 0
			var_1_1 = arg_1_1.offset[2] or 0
			var_1_2 = arg_1_1.offset[3] or false
		end

		if arg_1_1.shader then
			arg_1_0:setShader(arg_1_1.shader)
		end

		if var_1_0 ~= 0 or var_1_1 ~= 0 then
			arg_1_0:setOffset(var_1_0, var_1_1)
		end

		if var_1_2 then
			arg_1_0:setOnTop(var_1_2)
		end

		if arg_1_1.dirOffset then
			for iter_1_0, iter_1_1 in pairs(arg_1_1.dirOffset) do
				local var_1_3 = iter_1_1[1] or var_1_0
				local var_1_4 = iter_1_1[2] or var_1_1
				local var_1_5 = iter_1_1[3] or var_1_2

				if type(var_1_0) == "boolean" then
					arg_1_0:setOnTopByDir(iter_1_0, var_1_3)
				else
					arg_1_0:setDirOffset(iter_1_0, var_1_3, var_1_4, var_1_5)
				end
			end
		end
	end
end

AttachedEffectManager = {
	get = function(arg_2_0)
		return var_0_0[arg_2_0]
	end,
	register = function(arg_3_0, arg_3_1, arg_3_2, arg_3_3, arg_3_4)
		if var_0_0[arg_3_0] ~= nil then
			g_logger.error("A static effect has already been registered with id(" .. arg_3_0 .. ")")

			return
		end

		var_0_0[arg_3_0] = {
			id = arg_3_0,
			name = arg_3_1,
			thingId = arg_3_2,
			thingCategory = arg_3_3,
			config = arg_3_4
		}
	end,
	create = function(arg_4_0)
		local var_4_0 = var_0_0[arg_4_0]

		if var_4_0 == nil then
			-- registrado direto no C++ (g_attachedEffects) — caso das AURAS, que o
			-- add_aura.py registra com registerByThing + setOffset/setOnTop. Sem este
			-- fallback o onSetEffects (lista reenviada pelo servidor quando a creature
			-- reaparece) apagava a aura: limpava tudo e nao conseguia recriar.
			local var_4_2 = g_attachedEffects.getById(arg_4_0)

			if var_4_2 == nil then
				g_logger.error("Invalid Static Effect ID(" .. arg_4_0 .. ")")
			end

			return var_4_2
		end

		local var_4_1 = AttachedEffect.create(var_4_0.id, var_4_0.thingId, var_4_0.thingCategory)

		var_0_2(var_4_1, var_4_0.config)

		return var_4_1
	end,
	registerThingConfig = function(arg_5_0, arg_5_1)
		if var_0_1[arg_5_0] == nil then
			var_0_1[arg_5_0] = {}
		end

		if var_0_1[arg_5_0][arg_5_1] == nil then
			var_0_1[arg_5_0][arg_5_1] = {}
		end

		local var_5_0 = var_0_1[arg_5_0][arg_5_1]

		return {
			set = function(arg_6_0, arg_6_1, arg_6_2)
				local var_6_0 = AttachedEffectManager.get(arg_6_1)

				if var_6_0 == nil then
					g_logger.error("Invalid Static Effect ID(" .. arg_6_1 .. ")")

					return
				end

				local var_6_1 = table.recursivecopy(var_6_0.config)

				table.merge(var_6_1, arg_6_2)

				var_5_0[arg_6_1] = var_6_1

				local var_6_2 = var_6_0.config

				if arg_6_2.onAttach then
					var_6_1.__onAttach = var_6_0.config.onAttach
				end

				if arg_6_2.onDetach then
					var_6_1.__onDetach = var_6_0.config.onDetach
				end
			end
		}
	end,
	getConfig = function(arg_7_0, arg_7_1, arg_7_2)
		local var_7_0 = var_0_1[arg_7_1]

		if var_7_0 then
			local var_7_1 = var_7_0[arg_7_2]

			if var_7_1 then
				local var_7_2 = var_7_1[arg_7_0]

				if var_7_2 then
					return var_7_2
				end
			end
		end

		-- efeito registrado so no C++ (auras): nao ha config Lua, devolve vazio em
		-- vez de indexar nil (matava o onAttach/onDetach do attachedeffects.lua)
		return var_0_0[arg_7_0] and var_0_0[arg_7_0].config or {}
	end,
	executeThingConfig = function(arg_8_0, arg_8_1, arg_8_2)
		var_0_2(arg_8_0, AttachedEffectManager.getConfig(arg_8_0:getId(), arg_8_1, arg_8_2))
	end,
	getDataThing = function(arg_9_0)
		if arg_9_0:isCreature() then
			return ThingCategoryCreature, arg_9_0:getOutfit().type
		end

		if arg_9_0:isItem() then
			return ThingCategoryItem, arg_9_0:getId()
		end

		return ThingInvalidCategory, 0
	end
}
