deathWindow = nil
RequestOpenStore = false

local var_0_0 = {
	regular = {
		text = "Alas! Brave adventurer, you have met a sad fate.\nBut do not despair, for the gods will bring you back\ninto this world in exchange for a small sacrifice\n\nSimply click on Ok to resume your journeys!",
		width = 0,
		height = 140
	},
	unfair = {
		text = "Alas! Brave adventurer, you have met a sad fate.\nBut do not despair, for the gods will bring you back\ninto this world in exchange for a small sacrifice\n\nThis death penalty has been reduced by %i%%\nbecause it was an unfair fight.\n\nSimply click on Ok to resume your journeys!",
		width = 0,
		height = 185
	},
	blessed = {
		text = "Alas! Brave adventurer, you have met a sad fate.\nBut do not despair, for the gods will bring you back into this world\n\nThis death penalty has been reduced by 100%\nbecause you are blessed with the Adventurer's Blessing\n\nSimply click on Ok to resume your journeys!",
		width = 90,
		height = 170
	}
}

function init()
	g_ui.importStyle("deathwindow")
	connect(g_game, {
		onDeath = display,
		onGameEnd = reset,
		onEnterGame = onEnterGame
	})
end

function terminate()
	disconnect(g_game, {
		onDeath = display,
		onGameEnd = reset,
		onEnterGame = onEnterGame
	})
	reset()
end

function onEnterGame()
	if not RequestOpenStore then
		return
	end

	RequestOpenStore = false

	-- Abre o store fora do sinal (um erro aqui calaria os handlers de
	-- onEnterGame dos modulos seguintes) e so depois do jogo montado.
	-- Mesma receita do botao de store da sidebar.
	scheduleEvent(function()
		if not g_game.isOnline() then
			return
		end

		g_game.openStore()
		modules.game_store.Store:openHome()
	end, 250)
end

function reset()
	if deathWindow then
		g_client.setInputLockWidget(nil)
		deathWindow:destroy()

		deathWindow = nil
	end
end

function display(arg_5_0, arg_5_1)
	displayDeadMessage()
	openWindow(arg_5_0, arg_5_1)
end

function displayDeadMessage()
	if m_interface.getRootPanel():recursiveGetChildById("middleCenterLabel"):isVisible() then
		return
	end

	modules.game_textmessage.displayGameMessage(tr("You are dead."))
end

function openWindow(arg_7_0, arg_7_1)
	if g_app:isMobile() then
		return
	end

	if deathWindow then
		deathWindow:destroy()

		return
	end

	deathWindow = g_ui.createWidget("DeathWindow", rootWidget)

	deathWindow:focus()
	g_client.setInputLockWidget(deathWindow)

	local var_7_0 = modules.game_helper

	if var_7_0.isMagicShooterActive() then
		var_7_0.toggleMagicShooter()
	end

	if var_7_0.isAutoTargetActive() then
		var_7_0.toggleAutoTarget()
	end

	local var_7_1 = {}
	local var_7_2 = deathWindow:getChildById("labelText")

	if arg_7_0 == DeathType.Regular then
		if arg_7_1 == 100 then
			setStringColor(var_7_1, "Alas! Brave adventurer, you have met a sad fate.\nBut do not despair, for the gods will bring you back\ninto the world in exchange for a small sacrifice\n\nSimply click on ", "#c0c0c0")
			setStringColor(var_7_1, "Ok ", "#ffffff")
			setStringColor(var_7_1, "to resume your journeys in game\nor on ", "#c0c0c0")
			setStringColor(var_7_1, "Cancel ", "#ffffff")
			setStringColor(var_7_1, "to get to your character list!\n\nClick on ", "#c0c0c0")
			setStringColor(var_7_1, "Store ", "#ffffff")
			setStringColor(var_7_1, "to resume your journeys and to shop\nblessings to ease the pain if you are unfortunate\nenough to lose another fight!", "#c0c0c0")
			var_7_2:setColoredText(var_7_1)
			deathWindow:setHeight(deathWindow.baseHeight + 15)
			deathWindow:setWidth(deathWindow.baseWidth)
		else
			setStringColor(var_7_1, "Alas! Brave adventurer, you have met a sad fate.\nBut do not despair, for the gods will bring you back\ninto the world in exchange for a small sacrifice\n\n", "#c0c0c0")
			setStringColor(var_7_1, "This death penalty has been reduced by " .. tostring(arg_7_1) .. "%\nbecause it was a unfair fight.\n\nSimply click on ", "#c0c0c0")
			setStringColor(var_7_1, "Ok ", "#ffffff")
			setStringColor(var_7_1, "to resume your journeys in game\nor on ", "#c0c0c0")
			setStringColor(var_7_1, "Cancel ", "#ffffff")
			setStringColor(var_7_1, "to get to your character list!\n\nClick on ", "#c0c0c0")
			setStringColor(var_7_1, "Store ", "#ffffff")
			setStringColor(var_7_1, "to resume your journeys and to shop\nblessings to ease the pain if you are unfortunate\nenough to lose another fight!", "#c0c0c0")
			var_7_2:setColoredText(var_7_1)
			deathWindow:setHeight(deathWindow.baseHeight + 46)
			deathWindow:setWidth(deathWindow.baseWidth)
		end
	end

	local var_7_3 = deathWindow:getChildById("buttonOk")
	local var_7_4 = deathWindow:getChildById("buttonCancel")
	local var_7_5 = deathWindow:getChildById("buttonStore")

	-- O client do RubinOT retomava com g_game.processPendingGame()/setDead()
	-- (C++ do engine deles). Aqui essas funcoes caem no auto-stub do
	-- rubinot_compat (no-op silencioso) e o jogador ficava morto no chao para
	-- sempre. O Canary ja' suporta a retomada em sessao: com o player morto, um
	-- 0x0F (enter game) do client chama player->spawn() e reenvia o pacote de
	-- login inteiro — inclusive 0x0A+0x0F, entao o onEnterGame dispara no client
	-- (parsePacketDead / sendAddCreature do server). Mandamos o byte cru;
	-- Protocol:send cuida de sequencia/checksum/XTEA (mesma infra do
	-- protocollogin em Lua).
	local function var_7_9()
		local var_8_0 = g_game.getProtocolGame()

		if not var_8_0 then
			return
		end

		local var_8_1 = OutputMessage.create()

		var_8_1:addU8(15) -- ClientEnterGame (0x0F)
		var_8_0:send(var_8_1)
	end

	local function var_7_6()
		g_client.setInputLockWidget(nil)

		if g_game.isOnline() then
			RequestOpenStore = true

			var_7_9()
		end

		deathWindow:destroy()

		deathWindow = nil
	end

	local function var_7_7()
		g_client.setInputLockWidget(nil)

		if g_game.isOnline() then
			var_7_9()
		end

		var_7_3:getParent():destroy()

		deathWindow = nil
	end

	local function var_7_8()
		g_client.setInputLockWidget(nil)

		if g_game.isOnline() then
			g_game.safeLogout()
		end

		var_7_4:getParent():destroy()

		deathWindow = nil
	end

	deathWindow.onEnter = var_7_7
	deathWindow.onEscape = var_7_8
	var_7_3.onClick = var_7_7
	var_7_4.onClick = var_7_8
	var_7_5.onClick = var_7_6
end
