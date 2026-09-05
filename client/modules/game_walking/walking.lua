smartWalkDirs = {}
smartWalkDir = nil
wsadWalking = false
nextWalkDir = nil
lastWalkDir = nil
lastFinishedStep = 0
autoWalkEvent = nil
firstStep = true
walkLock = 0
walkEvent = nil
lastWalk = 0
lastTurn = 0
lastTurnDirection = 0
lastTileSpeed = 0
lastStop = 0
lastManualWalk = 0
autoFinishNextServerWalk = 0
turnKeys = {}
autoWalkAttempts = 0
nextAutoWalkAttempt = 0
previousStoppedAutoWalkPos = nil
pendingServerWalk = 0
serverWalkAnimLock = 0
holdStart = 0
holdContinueEvent = nil
activeWalkDir = nil
nextWalkDirTap = false
walkTeleportDelay = 100
walkStairsDelay = 50
walkFirstStepDelay = 50
walkTurnDelay = 10
walkCtrlTurnDelay = 10

local var_0_0 = {
	ctrlCheckBox = {
		"Ctrl"
	},
	shiftCheckBox = {
		"Shift"
	},
	altCheckBox = {
		"Alt",
		"Ctrl+Alt"
	}
}

function init()
	connect(g_game, {
		onTeleport = onTeleport
	})
	connect(LocalPlayer, {
		onWalk = onWalk,
		onWalkFinish = onWalkFinish,
		onCancelWalk = onCancelWalk
	})

	m_interface.getRootPanel().onFocusChange = stopSmartWalk

	m_interface.getRootPanel():insertLuaCall("onFocusChange")
	bindKeys()
end

function terminate()
	disconnect(g_game, {
		onTeleport = onTeleport
	})
	disconnect(LocalPlayer, {
		onWalk = onWalk,
		onWalkFinish = onWalkFinish
	})
	removeEvent(autoWalkEvent)
	stopSmartWalk()
	unbindKeys()
	disableWSAD()

	local var_2_0 = KeyBind:getKeyBind("Movement", "Go North-East")
	local var_2_1 = KeyBind:getKeyBind("Movement", "Go North-West")
	local var_2_2 = KeyBind:getKeyBind("Movement", "Go South-East")
	local var_2_3 = KeyBind:getKeyBind("Movement", "Go South-West")

	var_2_0:deactive()
	var_2_1:deactive()
	var_2_2:deactive()
	var_2_3:deactive()
end

function updateTurnKey(arg_3_0, arg_3_1, arg_3_2)
	local var_3_0 = {
		["Go North"] = North,
		["Go South"] = South,
		["Go East"] = East,
		["Go West"] = West
	}

	for iter_3_0, iter_3_1 in pairs(var_0_0) do
		local var_3_1 = m_settings.getOption(iter_3_0)

		for iter_3_2, iter_3_3 in pairs(iter_3_1) do
			if not var_3_1 or arg_3_2 then
				unbindTurnKey(iter_3_3 .. "+" .. arg_3_1, var_3_0[arg_3_0])
			else
				bindTurnKey(iter_3_3 .. "+" .. arg_3_1, var_3_0[arg_3_0])
			end
		end
	end
end

function configureRotateKeys(arg_4_0, arg_4_1)
	local var_4_0 = var_0_0[arg_4_0]

	for iter_4_0, iter_4_1 in pairs(var_4_0) do
		if arg_4_1 then
			bindTurnKey(iter_4_1 .. "+Up", North)
			bindTurnKey(iter_4_1 .. "+Right", East)
			bindTurnKey(iter_4_1 .. "+Down", South)
			bindTurnKey(iter_4_1 .. "+Left", West)
			bindTurnKey(iter_4_1 .. "+NUp", North)
			bindTurnKey(iter_4_1 .. "+NRight", East)
			bindTurnKey(iter_4_1 .. "+NDown", South)
			bindTurnKey(iter_4_1 .. "+NLeft", West)
		else
			unbindTurnKey(iter_4_1 .. "+Up", North)
			unbindTurnKey(iter_4_1 .. "+Right", East)
			unbindTurnKey(iter_4_1 .. "+Down", South)
			unbindTurnKey(iter_4_1 .. "+Left", West)
			unbindTurnKey(iter_4_1 .. "+NUp", North)
			unbindTurnKey(iter_4_1 .. "+NRight", East)
			unbindTurnKey(iter_4_1 .. "+NDown", South)
			unbindTurnKey(iter_4_1 .. "+NLeft", West)
		end
	end
end

function bindKeys()
	bindWalkKey("Up", North)
	bindWalkKey("Right", East)
	bindWalkKey("Down", South)
	bindWalkKey("Left", West)
	bindWalkKey("NUp", North)
	bindWalkKey("NPgUp", NorthEast)
	bindWalkKey("NRight", East)
	bindWalkKey("NPgDown", SouthEast)
	bindWalkKey("NDown", South)
	bindWalkKey("NEnd", SouthWest)
	bindWalkKey("NLeft", West)
	bindWalkKey("NHome", NorthWest)
end

function unbindKeys()
	unbindWalkKey("Up", North)
	unbindWalkKey("Right", East)
	unbindWalkKey("Down", South)
	unbindWalkKey("Left", West)
	unbindWalkKey("NUp", North)
	unbindWalkKey("NPgUp", NorthEast)
	unbindWalkKey("NRight", East)
	unbindWalkKey("NPgDown", SouthEast)
	unbindWalkKey("NDown", South)
	unbindWalkKey("NEnd", SouthWest)
	unbindWalkKey("NLeft", West)
	unbindWalkKey("NHome", NorthWest)
end

function isEnableWSAD()
	return wsadWalking
end

function enableWSAD()
	if wsadWalking then
		return
	end

	wsadWalking = true

	local var_8_0 = g_game.getLocalPlayer()

	if var_8_0 then
		var_8_0:lockWalk(100)
	end

	g_keyboard.unbindKeyDown("Ctrl+S")

	local var_8_1 = KeyBind:getKeyBind("Movement", "Go East")
	local var_8_2 = KeyBind:getKeyBind("Movement", "Go North")
	local var_8_3 = KeyBind:getKeyBind("Movement", "Go South")
	local var_8_4 = KeyBind:getKeyBind("Movement", "Go West")

	var_8_1:active(m_interface.getRootPanel(), true)
	var_8_2:active(m_interface.getRootPanel(), true)
	var_8_3:active(m_interface.getRootPanel(), true)
	var_8_4:active(m_interface.getRootPanel(), true)

	local var_8_5 = KeyBind:getKeyBind("Movement", "Go North-East")
	local var_8_6 = KeyBind:getKeyBind("Movement", "Go North-West")
	local var_8_7 = KeyBind:getKeyBind("Movement", "Go South-East")
	local var_8_8 = KeyBind:getKeyBind("Movement", "Go South-West")

	var_8_5:active(m_interface.getRootPanel())
	var_8_6:active(m_interface.getRootPanel())
	var_8_7:active(m_interface.getRootPanel())
	var_8_8:active(m_interface.getRootPanel())
end

function disableWSAD()
	if not wsadWalking then
		return
	end

	wsadWalking = false

	g_keyboard.bindKeyDown("Ctrl+S", modules.game_skills.toggle)

	local var_9_0 = KeyBind:getKeyBind("Movement", "Go East")
	local var_9_1 = KeyBind:getKeyBind("Movement", "Go North")
	local var_9_2 = KeyBind:getKeyBind("Movement", "Go South")
	local var_9_3 = KeyBind:getKeyBind("Movement", "Go West")

	var_9_0:deactive()
	var_9_1:deactive()
	var_9_2:deactive()
	var_9_3:deactive()

	local var_9_4 = KeyBind:getKeyBind("Movement", "Go North-East")
	local var_9_5 = KeyBind:getKeyBind("Movement", "Go North-West")
	local var_9_6 = KeyBind:getKeyBind("Movement", "Go South-East")
	local var_9_7 = KeyBind:getKeyBind("Movement", "Go South-West")

	var_9_4:deactive()
	var_9_5:deactive()
	var_9_6:deactive()
	var_9_7:deactive()
end

function bindWalkKey(arg_10_0, arg_10_1)
	if arg_10_1 == NorthEast or arg_10_1 == SouthEast or arg_10_1 == NorthWest or arg_10_1 == SouthWest then
		g_ui.addDiagonalKey(getKeyCode(arg_10_0))
	end

	local var_10_0 = m_interface.getRootPanel()

	g_keyboard.bindKeyDown(arg_10_0, function(arg_11_0, arg_11_1, arg_11_2)
		if modules.game_walking.isBlockWalk() then
			return
		end

		if g_keyboard.getModifiers() == KeyboardNoModifier then
			if m_settings.getOption("smartWalk") then
				changeWalkDir(arg_10_1)
			else
				walk(arg_10_1)
				checkPressedWalkKeys(arg_10_0)
			end
		end
	end, var_10_0, true)
	g_keyboard.bindKeyUp(arg_10_0, function()
		changeWalkDir(arg_10_1, true)
	end, var_10_0, true)
	g_keyboard.bindKeyPress(arg_10_0, function(arg_13_0, arg_13_1, arg_13_2)
		if modules.game_walking.isBlockWalk() then
			return
		end

		checkPressedWalkKeys(arg_10_0)

		if m_settings.getOption("smartWalk") then
			smartWalk(arg_10_1, arg_13_2)
		else
			walk(arg_10_1, arg_13_2)
		end
	end, var_10_0)
end

function unbindWalkKey(arg_14_0)
	if g_ui.isDiagonalKey(getKeyCode(arg_14_0)) then
		g_ui.removeDiagonalKey(getKeyCode(arg_14_0))
	end

	local var_14_0 = m_interface.getRootPanel()

	g_keyboard.unbindKeyDown(arg_14_0, var_14_0)
	g_keyboard.unbindKeyUp(arg_14_0, var_14_0)
	g_keyboard.unbindKeyPress(arg_14_0, var_14_0)
end

function bindTurnKey(arg_15_0, arg_15_1)
	turnKeys[arg_15_0] = arg_15_1

	local var_15_0 = m_interface.getRootPanel()

	g_keyboard.bindKeyDown(arg_15_0, function()
		local var_16_0 = g_game.getLocalPlayer()

		turn(arg_15_1, false)
	end, var_15_0)
	g_keyboard.bindKeyPress(arg_15_0, function()
		turn(arg_15_1, true)
	end, var_15_0)
end

function unbindTurnKey(arg_18_0)
	turnKeys[arg_18_0] = nil

	local var_18_0 = m_interface.getRootPanel()

	g_keyboard.unbindKeyDown(arg_18_0, var_18_0)
	g_keyboard.unbindKeyPress(arg_18_0, var_18_0)
end

function stopSmartWalk()
	smartWalkDirs = {}
	smartWalkDir = nil
end

function changeWalkDir(arg_20_0, arg_20_1)
	-- keyUp da tecla ativa: libera para outra tecla ainda segurada assumir
	if arg_20_1 and arg_20_0 == activeWalkDir then
		activeWalkDir = nil
	end

	while table.removevalue(smartWalkDirs, arg_20_0) do
		-- block empty
	end

	if arg_20_1 then
		if g_settings.getBoolean("dash", false) and g_game.getPing() > 50 and arg_20_0 == lastWalkDir and g_game.getLocalPlayer():getTeleportWalkDelay() < g_clock.millis() then
			g_game.cancelNextWalk()
		end

		if #smartWalkDirs == 0 then
			stopSmartWalk()

			return
		end
	else
		table.insert(smartWalkDirs, 1, arg_20_0)
	end

	smartWalkDir = smartWalkDirs[1]

	if m_settings.getOption("smartWalk") and #smartWalkDirs > 1 then
		for iter_20_0, iter_20_1 in pairs(smartWalkDirs) do
			if smartWalkDir == North and iter_20_1 == West or smartWalkDir == West and iter_20_1 == North then
				smartWalkDir = NorthWest

				break
			elseif smartWalkDir == North and iter_20_1 == East or smartWalkDir == East and iter_20_1 == North then
				smartWalkDir = NorthEast

				break
			elseif smartWalkDir == South and iter_20_1 == West or smartWalkDir == West and iter_20_1 == South then
				smartWalkDir = SouthWest

				break
			elseif smartWalkDir == South and iter_20_1 == East or smartWalkDir == East and iter_20_1 == South then
				smartWalkDir = SouthEast

				break
			end
		end
	end
end

function internalSmartWalk(arg_21_0, arg_21_1)
	if g_keyboard.getModifiers() == KeyboardNoModifier then
		local var_21_0 = smartWalkDir or arg_21_0

		walk(var_21_0, arg_21_1)

		return true
	end
end

function smartWalk(arg_22_0, arg_22_1)
	g_game.setWalkProtection(true)

	walkEvent = scheduleEvent(function()
		internalSmartWalk(arg_22_0, arg_22_1)
		g_game.setWalkProtection(false)
	end, 20)
end

function canChangeFloorDown(arg_24_0)
	arg_24_0.z = arg_24_0.z + 1
	toTile = g_map.getTile(arg_24_0)

	return toTile and toTile:hasElevation(3)
end

function canChangeFloorUp(arg_25_0)
	arg_25_0.z = math.max(0, arg_25_0.z - 1)
	toTile = g_map.getTile(arg_25_0)

	return toTile and toTile:isWalkable()
end

function onWalk(arg_26_0, arg_26_1, arg_26_2)
	-- so o move do PROPRIO passo server-paced libera o pending (isServerWalking):
	-- um confirm atrasado de prewalk anterior chegando no meio liberava o proximo
	-- prewalk cedo demais e o servidor cancelava (ainda dava cancel no D+E)
	if arg_26_0:isServerWalking() then
		pendingServerWalk = 0

		-- e trava walk manual ate o fim da animacao do server walk
		if g_game.getFeature(GameNewWalking) then
			local var_26_0 = 0

			pcall(function()
				var_26_0 = arg_26_0:getStepTicksLeft()
			end)

			if var_26_0 and var_26_0 > 0 then
				serverWalkAnimLock = g_clock.millis() + math.min(var_26_0, 1000)
			end
		end
	end

	if autoFinishNextServerWalk + 200 > g_clock.millis() then
		arg_26_0:finishServerWalking()
	end
end

function onTeleport(arg_27_0, arg_27_1, arg_27_2)
	if not arg_27_1 or not arg_27_2 then
		return
	end

	if math.abs(arg_27_1.x - arg_27_2.x) >= 3 or math.abs(arg_27_1.y - arg_27_2.y) >= 3 or math.abs(arg_27_1.z - arg_27_2.z) >= 2 then
		walkLock = g_clock.millis() + walkTeleportDelay
	else
		walkLock = g_clock.millis() + walkStairsDelay
	end

	nextWalkDir = nil

	if arg_27_1.z ~= arg_27_2.z then
		g_game.doThing(false)
		g_game.cancelAttackAndFollow()
		g_game.doThing(true)
	end
end

function onWalkFinish(arg_28_0)
	lastFinishedStep = g_clock.millis()

	-- New Walking: continuacao de HOLD sem depender do auto-repeat do teclado
	-- (o gate de 250ms do gameRootPanel engolia os repeats no comeco do hold).
	-- Tecla ainda pressionada no fim do passo: se o apertar ja dura >=150ms e'
	-- hold de verdade -> encadeia ja; senao re-checa quando amadurecer -- um TAP
	-- (solta antes disso) fica em exatamente 1 sqm mesmo em char rapido.
	if nextWalkDir == nil and g_game.getFeature(GameNewWalking) and lastWalkDir ~= nil and isWalkKeyPressed() then
		local var_28_0 = g_clock.millis() - holdStart

		if var_28_0 >= 150 then
			nextWalkDir = lastWalkDir
		else
			removeEvent(holdContinueEvent)

			holdContinueEvent = scheduleEvent(function()
				holdContinueEvent = nil

				local var_28_1 = g_game.getLocalPlayer()

				if isWalkKeyPressed() and var_28_1 and not var_28_1:isWalking() then
					walk(lastWalkDir, 0)
				end
			end, 155 - var_28_0)
		end
	end

	if nextWalkDir ~= nil then
		removeEvent(autoWalkEvent)
		g_game.setWalkProtection(true)

		autoWalkEvent = addEvent(function()
			if nextWalkDir ~= nil then
				walk(nextWalkDir, 0)
			end

			g_game.setWalkProtection(false)
		end, false)
	end
end

function onCancelWalk(arg_30_0)
	pendingServerWalk = 0
	serverWalkAnimLock = 0
	nextWalkDirTap = false

	arg_30_0:lockWalk(50)
end

function checkPressedWalkKeys(arg_31_0)
	if m_settings.getOption("smartWalk") then
		return
	end

	local var_31_0 = {
		"Up",
		"Right",
		"Down",
		"Left",
		"NUp",
		"NRight",
		"NDown",
		"NLeft",
		"NPgUp",
		"NPgDown",
		"NEnd",
		"NHome"
	}

	for iter_31_0, iter_31_1 in ipairs(var_31_0) do
		if arg_31_0 ~= iter_31_1 and g_keyboard.isKeyPressed(iter_31_1) then
			g_window.releaseKey(getKeyCode(iter_31_1))
		end
	end

	local var_31_1 = {
		"Go East",
		"Go North",
		"Go South",
		"Go West",
		"Go North-East",
		"Go North-West",
		"Go South-East",
		"Go South-West"
	}

	for iter_31_2, iter_31_3 in ipairs(var_31_1) do
		local var_31_2 = KeyBind:getKeyBind("Movement", iter_31_3)

		if arg_31_0 ~= var_31_2.firstKey and g_keyboard.isKeyPressed(var_31_2.firstKey) then
			g_window.releaseKey(getKeyCode(var_31_2.firstKey))
		elseif arg_31_0 ~= var_31_2.secondKey and g_keyboard.isKeyPressed(var_31_2.secondKey) then
			g_window.releaseKey(getKeyCode(var_31_2.secondKey))
		end
	end
end

-- joystick virtual (game_joystick): enquanto o dedo esta no pad conta como tecla
-- de andar segurada, senao o walk() repetido na mesma direcao vira "tecla solta" (stop)
local virtualWalkPressed = false

function setVirtualWalkPressed(pressed)
	virtualWalkPressed = pressed and true or false
end

function isWalkKeyPressed()
	if virtualWalkPressed then
		return true
	end

	local var_32_0 = {
		"Up",
		"Right",
		"Down",
		"Left",
		"NUp",
		"NRight",
		"NDown",
		"NLeft",
		"NPgUp",
		"NPgDown",
		"NEnd",
		"NHome"
	}

	for iter_32_0, iter_32_1 in ipairs(var_32_0) do
		if g_keyboard.isKeyPressed(iter_32_1) then
			return true
		end
	end

	local var_32_1 = {
		"Go East",
		"Go North",
		"Go South",
		"Go West",
		"Go North-East",
		"Go North-West",
		"Go South-East",
		"Go South-West"
	}

	for iter_32_2, iter_32_3 in ipairs(var_32_1) do
		local var_32_2 = KeyBind:getKeyBind("Movement", iter_32_3)

		if g_keyboard.isKeyPressed(var_32_2.firstKey) or g_keyboard.isKeyPressed(var_32_2.secondKey) then
			return true
		end
	end

	return false
end

function walk(arg_33_0, arg_33_1)
	local function wdbg(tag)
		if _WDBG then
			_WDBG(tag, arg_33_0, arg_33_1)
		end
	end

	if g_ui.getCustomInputWidget() or g_game.isInCinematicView() then
		wdbg("ret:input-widget")

		return
	end

	-- ticks nil = keyDOWN fisico: marca o inicio deste apertar (tap vs hold) e a
	-- tecla ATIVA. Com duas teclas de walk seguradas (ex.: D+E), o engine do RubinOT
	-- solta a anterior via g_window.releaseKey -- que aqui e' stub: sem este gate as
	-- duas alternavam (East/NE misturando prewalk e server walk = nome piscando).
	-- Regra: a ultima pressionada vence; repeats (ticks>0) de outra tecla sao
	-- ignorados ate a ativa soltar (keyUp limpa em changeWalkDir).
	if arg_33_1 == nil then
		holdStart = g_clock.millis()
		activeWalkDir = arg_33_0
	elseif arg_33_1 > 0 then
		if activeWalkDir == nil then
			activeWalkDir = arg_33_0
		elseif arg_33_0 ~= activeWalkDir then
			wdbg("ret:not-active-key")

			return
		end
	end

	local var_33_0 = {
		KeyboardCtrlModifier,
		KeyboardAltModifier,
		KeyboardShiftModifier
	}

	if table.contains(var_33_0, g_keyboard.getModifiers()) then
		wdbg("ret:modifier")

		return
	end

	lastManualWalk = g_clock.millis()

	local var_33_1 = g_game.getLocalPlayer()

	if arg_33_0 == lastWalkDir and not isWalkKeyPressed() then
		-- excecao: um TAP enfileirado durante passo server-paced (Q,Q) chega aqui
		-- com a tecla ja solta -- consome a marca e deixa o passo sair
		if nextWalkDirTap and nextWalkDir == arg_33_0 then
			nextWalkDirTap = false
		else
			if var_33_1 then
				var_33_1:stopAutoWalk()
			end

			-- New Walking (OTCv8): soltar a tecla NAO manda stop (0x69) com passo predito em
			-- voo -- o servidor cancelaria o passo (rubber-band) e o cancelWalk trava o walk
			-- por 250ms, comendo os taps seguintes (o "engasga mudando de direcao rapido").
			-- O passo ja enviado termina sozinho no servidor; stop so quando ha autowalk ou
			-- server walk de verdade a parar. Ver tools/newwalk/PROTOCOL.md.
			if not g_game.getFeature(GameNewWalking) or var_33_1 and (var_33_1:isAutoWalking() or var_33_1:isServerWalking()) then
				g_game.stop()
			end

			nextWalkDir = nil

			wdbg("ret:key-released-stop")

			return
		end
	end

	if not var_33_1 or g_game.isDead() or var_33_1:isDead() then
		wdbg("ret:dead")

		return
	end

	if var_33_1:isWalkLocked() or var_33_1:isRooted() then
		nextWalkDir = nil

		wdbg("ret:walklocked")

		return
	end

	if g_game.isFollowing() then
		g_game.cancelFollow()
	end

	if var_33_1 and var_33_1:isAutoWalking() and lastStop + 100 < g_clock.millis() then
		lastStop = g_clock.millis()

		var_33_1:stopAutoWalk()
		g_game.stop()
	end

	if var_33_1:isWalking() and (var_33_1:isParalyzed() or var_33_1:getPreWalkLockedDelay() >= g_clock.millis()) then
		wdbg("ret:paralyzed-prewalklock")

		return
	end

	local var_33_2 = false
	local var_33_3 = false

	if not g_game.getFeature(GameNewWalking) and var_33_1:getTeleportWalkDelay() < g_clock.millis() then
		var_33_2 = g_settings.getBoolean("dash", false) and g_game.getPing() > 50
	end

	local var_33_4 = var_33_1:getStepTicksLeft()

	-- New Walking (OTCv8): passo SEM prewalk (diagonal) em voo -- o servidor ainda nao
	-- moveu o boneco, e re-enviar o mesmo 0x45 conta como desync no playerNewWalk:
	-- vira cancel + lockWalk(250ms) a cada passo (anda-trava-anda na diagonal, boneco
	-- virando de lado, "pulo" de 2 sqm). Segura os repeats ate o servidor mover ou
	-- cancelar (limpo nos handlers onWalk/onCancelWalk) e so enfileira a direcao.
	if g_game.getFeature(GameNewWalking) then
		if pendingServerWalk > 0 and g_clock.millis() - pendingServerWalk >= 1000 then
			pendingServerWalk = 0
		end

		-- alem do 0x45 em voo, segura tambem DURANTE a animacao do server walk
		-- (senao um prewalk de outra tecla sai de posicao que o servidor rejeita --
		-- era o cancel + nome piscando ao segurar D+E juntos)
		if pendingServerWalk > 0 or serverWalkAnimLock > g_clock.millis() then
			nextWalkDir = arg_33_0

			-- keyDOWN fisico enfileirado aqui e' um TAP: tem que virar passo mesmo
			-- que a tecla ja tenha soltado quando o servidor liberar (Q,Q dava 1
			-- passo so -- o 2o morria no descarte de "mesma direcao sem tecla")
			if arg_33_1 == nil then
				nextWalkDirTap = true
			end

			wdbg("ret:pending-server-walk")

			return
		end

		-- predicao limitada: no maximo 2 tiles a frente da posicao do SERVIDOR
		-- (central position). Com 1 o passo vira confirm-a-confirm e char rapido
		-- anda em rajadas ("2 em 2"); com 2 a fluidez fica e a unica sequela e'
		-- a borda do viewport tocar 1 row alem do mapa conhecido em velocidade
		-- extrema -- que agora e' um void PRETO discreto (fundo do gameMapPanel),
		-- o mesmo artefato padrao do OTCv8/oficial.
		local var_33_12 = g_map.getCentralPosition()
		local var_33_13 = var_33_1:getPosition()

		if var_33_12 and var_33_13 and var_33_12.z == var_33_13.z and math.max(math.abs(var_33_13.x - var_33_12.x), math.abs(var_33_13.y - var_33_12.y)) >= 2 then
			nextWalkDir = arg_33_0

			wdbg("ret:map-ahead")

			return
		end
	end

	if var_33_1 and not var_33_1:canWalk(arg_33_0) then
		if var_33_2 then
			var_33_3 = true
		else
			-- New Walking: o keyPress sintetico (ticks==0) que vem COLADO no keyDown que
			-- acabou de iniciar o passo e' o MESMO apertar -- enfileirar aqui fazia um
			-- tap render 2 sqm em char rapido (o 2o passo saia da fila no onWalkFinish).
			-- A guarda de 50ms preserva o double-tap real (2o keyDown durante o passo).
			if var_33_4 < 500 and (lastWalkDir ~= arg_33_0 or arg_33_1 == 0 and (not g_game.getFeature(GameNewWalking) or g_clock.millis() - lastWalk > 50)) then
				nextWalkDir = arg_33_0
			end

			if var_33_4 < 30 and lastFinishedStep + 400 > g_clock.millis() and nextWalkDir == nil then
				nextWalkDir = arg_33_0
			end

			wdbg("ret:cannot-walk stl=" .. tostring(var_33_4) .. " next=" .. tostring(nextWalkDir))

			return
		end
	end

	if nextWalkDir ~= nil and nextWalkDir ~= lastWalkDir then
		arg_33_0 = nextWalkDir
	end

	local var_33_5 = var_33_1:getPrewalkingPosition(true)

	if not var_33_5 then
		var_33_5 = var_33_1:getPosition()

		if not var_33_5 then
			return
		end
	end

	if arg_33_0 == North then
		var_33_5.y = var_33_5.y - 1
	elseif arg_33_0 == East then
		var_33_5.x = var_33_5.x + 1
	elseif arg_33_0 == South then
		var_33_5.y = var_33_5.y + 1
	elseif arg_33_0 == West then
		var_33_5.x = var_33_5.x - 1
	elseif arg_33_0 == NorthEast then
		var_33_5.x = var_33_5.x + 1
		var_33_5.y = var_33_5.y - 1
	elseif arg_33_0 == SouthEast then
		var_33_5.x = var_33_5.x + 1
		var_33_5.y = var_33_5.y + 1
	elseif arg_33_0 == SouthWest then
		var_33_5.x = var_33_5.x - 1
		var_33_5.y = var_33_5.y + 1
	elseif arg_33_0 == NorthWest then
		var_33_5.x = var_33_5.x - 1
		var_33_5.y = var_33_5.y - 1
	end

	local var_33_6 = g_map.getTile(var_33_5)

	if walkLock >= g_clock.millis() and lastWalkDir == arg_33_0 or var_33_6 and var_33_6:getCollisionCreatureId() > 0 and var_33_1:getGroupType() < 4 then
		nextWalkDir = nil

		wdbg("ret:walklock-or-collision wl=" .. tostring(walkLock))

		return
	end

	if firstStep and lastWalkDir == arg_33_0 and lastWalk + walkFirstStepDelay > g_clock.millis() then
		firstStep = false
		walkLock = lastWalk + walkFirstStepDelay

		wdbg("ret:first-step-delay")

		return
	end

	if var_33_2 and lastWalkDir == arg_33_0 and lastWalk + 50 > g_clock.millis() then
		wdbg("ret:dash-throttle")

		return
	end

	firstStep = not var_33_1:isWalking() and lastFinishedStep + 100 < g_clock.millis() and walkLock + 100 < g_clock.millis()

	if var_33_1:isServerWalking() and not var_33_2 then
		walkLock = walkLock + math.max(walkFirstStepDelay, 100)
	end

	nextWalkDir = nil
	nextWalkDirTap = false

	removeEvent(autoWalkEvent)

	autoWalkEvent = nil

	local var_33_7 = false

	if var_33_6 and var_33_6:isWalkable() and not var_33_6:hasItem(ITEM_WILD_GROWTH) then
		if not var_33_1:isServerWalking() and not var_33_3 then
			local var_33_8 = {
				4,
				5,
				6,
				7
			}

			if not table.contains(var_33_8, arg_33_0) and var_33_1:getPreWalkLockedDelay() < g_clock.millis() and not var_33_1:isParalyzed() then
				var_33_1:preWalk(arg_33_0)

				var_33_7 = true
			end
		end
	else
		local var_33_9 = var_33_1:getTile()

		if var_33_9 and var_33_9:hasElevation(3) and canChangeFloorUp(var_33_5) or canChangeFloorDown(var_33_5) or var_33_6 and var_33_6:isEmpty() and not var_33_6:isBlocking() then
			var_33_1:lockWalk(100)
		elseif var_33_1:isServerWalking() then
			g_game.stop()

			wdbg("ret:blocked-serverwalking")

			return
		elseif not var_33_6 or var_33_6:getTopCreature() and not var_33_6:getTopCreature():isPassable() then
			modules.game_textmessage.displayFailureMessage(tr("Sorry, not possible."))

			if m_settings.getOption("alwaysTurnTowardsMoveDirection") and arg_33_0 ~= var_33_1:getDirection() then
				g_game.turn(arg_33_0)
			end

			if var_33_6 and var_33_6:getTopCreature():isPlayer() then
				g_game.cancelPushAction()
			end

			if not var_33_6 then
				var_33_1:lockWalk(100)
			end

			wdbg("ret:not-possible-creature")

			return
		else
			if g_app.isMobile() and arg_33_0 <= Directions.West then
				turn(arg_33_0, (arg_33_1 or 0) > 0) -- ticks nil no keyDOWN (joystick virtual)
			end

			modules.game_textmessage.displayFailureMessage(tr("Sorry, not possible."))

			if m_settings.getOption("alwaysTurnTowardsMoveDirection") and arg_33_0 ~= var_33_1:getDirection() then
				g_game.turn(arg_33_0)
			end

			wdbg("ret:not-possible-blocked")

			return
		end
	end

	if var_33_1:isServerWalking() and not var_33_2 then
		g_game.stop()
		var_33_1:finishServerWalking()

		autoFinishNextServerWalk = g_clock.millis() + 200
	end

	local var_33_10 = g_clock.millis() - lastWalk
	local var_33_11 = var_33_6 and var_33_6:getGroundSpeed() or 0

	if var_33_10 < 10 and not firstStep and lastTileSpeed == var_33_11 and var_33_10 < var_33_1:getStepDuration() then
		wdbg("ret:rate-throttle")

		return
	end

	wdbg(var_33_7 and "go:pre" or "go:srv")
	g_game.walk(arg_33_0, var_33_7)

	-- sem prewalk = passo server-paced: marca o voo para nao re-enviar (ver acima)
	if g_game.getFeature(GameNewWalking) and not var_33_7 then
		pendingServerWalk = g_clock.millis()
	end

	if not firstStep and lastWalkDir ~= arg_33_0 then
		walkLock = g_clock.millis() + walkTurnDelay
	end

	lastWalkDir = arg_33_0
	lastTileSpeed = var_33_11
	lastWalk = g_clock.millis()

	return true
end

function turn(arg_34_0, arg_34_1)
	if g_game.getLocalPlayer():isAutoWalking() and lastStop + 100 < g_clock.millis() then
		lastStop = g_clock.millis()

		return
	end

	if not arg_34_1 or lastTurn + 100 < g_clock.millis() then
		g_game.turn(arg_34_0)
		changeWalkDir(arg_34_0)

		lastTurn = g_clock.millis()

		if not arg_34_1 then
			lastTurn = g_clock.millis() + 50
		end

		lastTurnDirection = arg_34_0
		nextWalkDir = nil
	end
end

function checkTurn()
	for iter_35_0, iter_35_1 in pairs(turnKeys) do
		if g_keyboard.areKeysPressed(iter_35_0) then
			turn(iter_35_1, false)
		end
	end
end

function isBlockWalk()
	return not rootWidget:getChildById("gameRootPanel"):isFocused() or m_interface.isPanelFocused()
end
