local var_0_0 = KeyBind:getKeyBind("Movement", "Mount/dismount")

function init()
	connect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})

	if g_game.isOnline() then
		online()
	end
end

function terminate()
	disconnect(g_game, {
		onGameStart = online,
		onGameEnd = offline
	})
	offline()
end

function online()
	if g_game.getFeature(GamePlayerMounts) then
		var_0_0:active()
	end
end

function offline()
	if g_game.getFeature(GamePlayerMounts) then
		var_0_0:deactive()
	end
end

function toggleMount()
	local var_5_0 = g_game.getLocalPlayer()

	if var_5_0 then
		var_5_0:toggleMount()
	end
end

function mount()
	local var_6_0 = g_game.getLocalPlayer()

	if var_6_0 then
		var_6_0:mount()
	end
end

function dismount()
	local var_7_0 = g_game.getLocalPlayer()

	if var_7_0 then
		var_7_0:dismount()
	end
end
