function onGameStart()
	addEvent(function()
		return
	end)
end

function onGameEnd()
	local var_3_0 = g_game.getLocalPlayer()

	if var_3_0 then
		var_3_0:clearAttachedEffects()
	end
end

function init()
	connect(LocalPlayer, {})
	connect(Creature, {
		onSetEffects = onSetEffects
	})
	connect(AttachedEffect, {
		onAttach = onAttach,
		onDetach = onDetach
	})
	connect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = onGameEnd
	})

	if g_game.isOnline() then
		onGameStart()
	end
end

function terminate()
	if g_game.isOnline() then
		onGameEnd()
	end

	disconnect(LocalPlayer, {})
	disconnect(Creature, {
		onOutfitChange = onOutfitChange,
		onSetEffects = onSetEffects
	})
	disconnect(AttachedEffect, {
		onAttach = onAttach,
		onDetach = onDetach
	})
	disconnect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = onGameEnd
	})
end

function onAttach(arg_6_0, arg_6_1)
	local var_6_0, var_6_1 = AttachedEffectManager.getDataThing(arg_6_1)
	local var_6_2 = AttachedEffectManager.getConfig(arg_6_0:getId(), var_6_0, var_6_1)

	if arg_6_1:isCreature() then
		arg_6_1:setDisableWalkAnimation(var_6_2.disableWalkAnimation or false)
	end

	if var_6_2.onAttach then
		var_6_2.onAttach(arg_6_0, arg_6_1, var_6_2.__onAttach)
	end
end

function onDetach(arg_7_0, arg_7_1)
	local var_7_0, var_7_1 = AttachedEffectManager.getDataThing(arg_7_1)
	local var_7_2 = AttachedEffectManager.getConfig(arg_7_0:getId(), var_7_0, var_7_1)

	if arg_7_1:isCreature() and var_7_2.disableWalkAnimation then
		arg_7_1:setDisableWalkAnimation(false)
	end

	if var_7_2.onDetach then
		var_7_2.onDetach(arg_7_0, arg_7_1, var_7_2.__onDetach)
	end
end

function onOutfitChange(arg_8_0, arg_8_1, arg_8_2)
	for iter_8_0, iter_8_1 in pairs(arg_8_0:getAttachedEffects()) do
		AttachedEffectManager.executeThingConfig(iter_8_1, ThingCategoryCreature, arg_8_1.type)
	end
end

function onSetEffects(arg_9_0, arg_9_1)
	if #arg_9_1 == 0 then
		arg_9_0:clearAttachedEffects()
		onOutfitChange(arg_9_0, arg_9_0:getOutfit())

		return
	end

	arg_9_0:clearAttachedEffects()

	for iter_9_0, iter_9_1 in pairs(arg_9_1) do
		arg_9_0:attachEffect(AttachedEffectManager.create(iter_9_1))
	end
end
