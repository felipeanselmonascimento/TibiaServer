interfaceSaved = false
gameRootPanel = nil
cleanBackground = nil
gameMapPanel = nil
gameRightPanels = nil
gameLeftPanels = nil
gameBottomPanel = nil
horizontalRightPanel = nil
horizontalLeftPanel = nil
gameBottomActionPanel = nil
gameBottomCooldownPanel = nil
gameLeftActionPanel = nil
gameRightActionPanel = nil
gameLeftActions = nil
gameTopBar = nil
logoutButton = nil
mouseGrabberWidget = nil
countWindow = nil
logoutWindow = nil
exitWindow = nil
bottomSplitter = nil
gameBottomLockPanel = nil
gameRightLockPanel = nil
gameLeftLockPanel = nil
backgroundPanel = nil
countdownPanel = nil
paintWarHUD = nil
scoreboardEntries = nil
paintWarTimeLeft = nil
cakeCatastropheHUD = nil
lastSliceHUD = nil
birthdayCurrencyPanel = nil
musicChannel = nil
mazeTimerEvent = nil
mazeEventPanel = nil
ebbFlowPanel = nil
ebbFlowEvent = nil
limitedZoom = false
ebbFlowPanelClosed = false
arcDistance = 1
arcLifeDistance = 0
focusReason = {}
hookedMenuOptions = {}
lastDirTime = g_clock.millis()

local var_0_0 = KeyBind:getKeyBind("Movement", "Stop All Actions")
local var_0_1 = KeyBind:getKeyBind("Misc.", "Logout")
local var_0_2 = KeyBind:getKeyBind("Misc.", "Clear oldest message from Game Window")
local var_0_3
local var_0_4 = 0

function init()
	g_ui.importStyle("styles/countwindow")
	connect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = onGameEnd,
		onLoginAdvice = onLoginAdvice,
		onCinematicView = onCinematicView,
		onManageMazeTimer = onManageMazeTimer,
		onManageEbbFlowTimer = onManageEbbFlowTimer,
		onOpenUrl = onOpenUrl,
		onUpdateConfettiInterface = onUpdateConfettiInterface,
		onUpdateEventSpells = onUpdateEventSpells,
		onUpdateCakeCatastropheInterface = onUpdateCakeCatastropheInterface,
		onUpdateLastSliceStandingInterface = onUpdateLastSliceStandingInterface,
		onLastSliceAnnouncement = onLastSliceAnnouncement,
		onDisplayCountdown = onDisplayCountdown,
		onResourceBalance = onResourceBalance
	}, true)
	connect(g_app, {
		onRun = load,
		onExit = save
	})
	connect(Creature, {
		onHealthPercentChange = creatureHealthPercentChange
	})

	gameRootPanel = g_ui.displayUI("gameinterface")

	gameRootPanel:hide()
	gameRootPanel:lower()
	gameRootPanel:insertLuaCall("onGeometryChange")

	gameRootPanel.onGeometryChange = updateStretchShrink
	cleanBackground = g_ui.createWidget("CleanBackground", rootWidget)

	cleanBackground:setId("cleanBg")
	cleanBackground:hide()
	cleanBackground:lower()
	rootWidget:moveChildToIndex(cleanBackground, 2)

	mouseGrabberWidget = gameRootPanel:getChildById("mouseGrabber")
	mouseGrabberWidget.onMouseRelease = onMouseGrabberRelease
	mouseGrabberWidget.onTouchRelease = mouseGrabberWidget.onMouseRelease
	bottomSplitter = gameRootPanel:getChildById("bottomSplitter")
	gameMapPanel = gameRootPanel:getChildById("gameMapPanel")
	gameRightPanels = gameRootPanel:getChildById("gameRightPanels")
	gameLeftPanels = gameRootPanel:getChildById("gameLeftPanels")
	gameBottomPanel = gameRootPanel:getChildById("gameBottomPanel")
	gameBottomActionPanel = gameRootPanel:getChildById("gameBottomActionPanel")
	gameBottomCooldownPanel = gameRootPanel:getChildById("gameBottomCooldownPanel")
	gameRightActionPanel = gameRootPanel:getChildById("gameRightActionPanel")
	gameLeftActionPanel = gameRootPanel:getChildById("gameLeftActionPanel")
	gameBottomLockPanel = gameRootPanel:recursiveGetChildById("bottomLock")
	gameRightLockPanel = gameRootPanel:recursiveGetChildById("rightLock")
	gameLeftLockPanel = gameRootPanel:recursiveGetChildById("leftLock")
	gameTopBar = gameRootPanel:getChildById("gameTopBar")
	gameLeftBar = gameRootPanel:getChildById("gameLeftTopBar")
	gameRightBar = gameRootPanel:getChildById("gameRightTopBar")
	gameLeftActions = gameRootPanel:getChildById("gameLeftActions")
	horizontalRightPanel = gameRootPanel:getChildById("horizontalRightPanel")
	horizontalLeftPanel = gameRootPanel:getChildById("horizontalLeftPanel")
	horizontalRightPanel.horizontalPanel = true
	horizontalLeftPanel.horizontalPanel = true

	connect(gameLeftPanel, {
		onVisibilityChange = onLeftPanelVisibilityChange
	})

	logoutButton = modules.client_topmenu.addLeftButton("logoutButton", tr("Exit"), "/images/topbuttons/logout", tryLogout, true)
	mazeEventPanel = gameRootPanel:recursiveGetChildById("mazeEventTimer")
	ebbFlowPanel = gameRootPanel:recursiveGetChildById("ebbFlowTimer")
	paintWarHUD = gameRootPanel:recursiveGetChildById("paintWarHUD")
	scoreboardEntries = gameRootPanel:recursiveGetChildById("scoreboardEntries")
	paintWarTimeLeft = gameRootPanel:recursiveGetChildById("paintWarTimeLeft")
	cakeCatastropheHUD = gameRootPanel:recursiveGetChildById("cakeCatastropheHUD")
	countdownPanel = gameRootPanel:recursiveGetChildById("prestigeCountdownPanel")
	lastSliceHUD = gameRootPanel:recursiveGetChildById("lastSliceHUD")
	birthdayCurrencyPanel = gameRootPanel:recursiveGetChildById("birthdayCurrencyPanel")
	musicChannel = g_sounds and g_sounds.getChannel(SoundChannels.Music)

	local var_1_0 = g_ui.createWidget("GameSidePanel")

	var_1_0:setId("panel1")
	gameRightPanels:addChild(var_1_0)

	gameMapPanel.onClick = toggleInternalFocus
	gameRightPanels.onClick = toggleInternalFocus
	gameLeftPanels.onClick = toggleInternalFocus
	gameBottomPanel.onClick = toggleInternalFocus

	gameMapPanel:insertLuaCall("onGeometryChange")
	-- hover cursor do C++ (MapView::onMouseMove: attack/talk/container/
	-- pointinghand/walk) desligado a pedido do Felipe — so' seta padrao no mapa
	gameMapPanel:setCursorAnimations(false)
	setupLeftActions()
	refreshViewMode()

	var_0_4 = 0

	bindKeys()
	connect(gameMapPanel, {
		onGeometryChange = updateSize,
		onVisibleDimensionChange = updateSize
	})
	connect(g_game, {
		onMapChangeAwareRange = updateSize
	})
	connect(LocalPlayer, {
		onPositionChange = onPositionChange
	})

	if g_game.isOnline() then
		show()
	end
end

function cancelAll()
	if not gameMapPanel:isEnabled() then
		return
	end

	if var_0_4 + 50 > g_clock.millis() then
		return
	end

	var_0_4 = g_clock.millis()
	modules.game_helper.helperConfig.currentLockedTargetId = 0

	g_game.cancelAttackAndFollow()
end

function bindKeys()
	var_0_0:active(gameRootPanel)
	var_0_1:active(gameRootPanel)
	var_0_2:active(gameRootPanel)
	g_keyboard.bindKeyDown("Ctrl+W", function()
		g_map.cleanTexts()
		modules.game_textmessage.clearMessages()
	end, gameRootPanel)
end

function terminate()
	hookedMenuOptions = {}
	markThing = nil

	disconnect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = onGameEnd,
		onLoginAdvice = onLoginAdvice,
		onCinematicView = onCinematicView,
		onManageMazeTimer = onManageMazeTimer,
		onManageEbbFlowTimer = onManageEbbFlowTimer,
		onOpenUrl = onOpenUrl
	})
	disconnect(Creature, {
		onHealthPercentChange = creatureHealthPercentChange
	})
	disconnect(gameMapPanel, {
		onGeometryChange = updateSize
	})
	disconnect(gameMapPanel, {
		onGeometryChange = updateSize,
		onVisibleDimensionChange = updateSize
	})
	disconnect(LocalPlayer, {
		onPositionChange = onPositionChange
	})
	logoutButton:destroy()
	gameRootPanel:destroy()
end

function onMouseRelease(arg_6_0, arg_6_1, arg_6_2)
	if not var_0_3 then
		var_0_3 = g_ui.createWidget("Item", rootWidget)

		var_0_3:setItemId(3031)
		var_0_3:setImageSource("")
		var_0_3:setVirtual(true)
		var_0_3:setPhantom(true)
		var_0_3:setFocusable(false)
	end

	var_0_3:setPosition(g_window.getMousePosition())
end

function onDisplayCountdown()
	if not countdownPanel then
		return
	end

	countdownPanel.prestigeCountdown:setImageSource("/images/game/ranked-queue/countdown", false)
	countdownPanel:setVisible(true)
	scheduleEvent(function()
		countdownPanel:setVisible(false)
		countdownPanel.prestigeCountdown:setImageSource("")
	end, 6000)
end

-- Celular (browser): janelas de desktop (Wheel 1000x645, Store 780x630,
-- Cyclopedia 700x538...) nao cabem nos ~955x440 logicos. Em vez de redesenhar
-- cada uma, enquanto uma janela maior que a tela estiver visivel o client
-- "afasta o zoom": sobe o lado menor logico ate ela caber (fica tudo menor,
-- mas inteiro e com o botao de fechar na tela) e volta a 440 quando ela
-- fecha. Poll de 300 ms nos filhos do root enquanto em jogo.
local MOBILE_GAME_SHORT_SIDE = 440
local MOBILE_FIT_MAX = 720
local mobileFitEvent = nil
local mobileFitCurrent = MOBILE_GAME_SHORT_SIDE
local mobileFitPending = MOBILE_GAME_SHORT_SIDE

local function mobileFitBigWindows()
	if not g_game.isOnline() then
		return
	end

	local root = g_ui.getRootWidget()
	local rootW, rootH = root:getWidth(), root:getHeight()

	if rootW <= 0 or rootH <= 0 then
		return
	end

	local aspect = rootW / rootH
	local need = MOBILE_GAME_SHORT_SIDE

	for _, w in ipairs(root:getChildren()) do
		if w:isVisible() and not w:isPhantom() and w ~= gameRootPanel then
			local ww, wh = w:getWidth(), w:getHeight()
			local fills = ww >= rootW and wh >= rootH

			if not fills and (wh > 200 or ww > 400) then
				need = math.max(need, wh + 8, math.ceil((ww + 8) / aspect))
			end
		end
	end

	need = math.min(need, MOBILE_FIT_MAX)

	-- so' muda depois de DOIS polls iguais (600 ms): janela sumindo/aparecendo
	-- (fade da tela de login ao entrar, por exemplo) nao pode re-zoomar a tela; e
	-- nunca com o dedo no joystick (o toque ja' convertido ficaria fora da UI velha)
	if need ~= mobileFitPending then
		mobileFitPending = need
		return
	end

	if modules.game_joystick and modules.game_joystick.isPressed and modules.game_joystick.isPressed() then
		return
	end

	if need ~= mobileFitCurrent then
		mobileFitCurrent = need
		g_window.setMobileLogicalShortSide(need)

		-- janela centralizada pelo root ANTIGO (Store 780x630 centrada num root de
		-- 439 fica em y=-46) nao se recentra sozinha quando o zoom muda: no quadro
		-- seguinte, o que estiver fora da tela volta para dentro
		scheduleEvent(function()
			local rw, rh = root:getWidth(), root:getHeight()

			for _, w in ipairs(root:getChildren()) do
				if w:isVisible() and not w:isPhantom() and w ~= gameRootPanel and (w:getHeight() > 200 or w:getWidth() > 400) then
					local x, y = w:getX(), w:getY()
					local nx = math.max(0, math.min(x, rw - w:getWidth()))
					local ny = math.max(0, math.min(y, rh - w:getHeight()))

					if nx ~= x or ny ~= y then
						w:setPosition({ x = nx, y = ny })
					end
				end
			end
		end, 50)
	end
end

local function startMobileFit()
	if not g_app.isMobile() or not g_window.setMobileLogicalShortSide or mobileFitEvent then
		return
	end

	mobileFitCurrent = MOBILE_GAME_SHORT_SIDE
	mobileFitPending = MOBILE_GAME_SHORT_SIDE
	mobileFitEvent = cycleEvent(mobileFitBigWindows, 300)
end

local function stopMobileFit()
	if mobileFitEvent then
		removeEvent(mobileFitEvent)

		mobileFitEvent = nil
	end

	if g_app.isMobile() and g_window.setMobileLogicalShortSide and mobileFitCurrent ~= MOBILE_GAME_SHORT_SIDE then
		mobileFitCurrent = MOBILE_GAME_SHORT_SIDE
		g_window.setMobileLogicalShortSide(MOBILE_GAME_SHORT_SIDE)
	end
end

-- Celular: painel direito (inventario/minimapa/botoes, 178 px por painel) como
-- GAVETA — uma aba na borda do mapa abre/fecha; fechado, o painel desliza para
-- fora da tela (margem negativa) e o mapa, ancorado nele, ganha o espaco.
local mobileDrawerHandle = nil
local mobileDrawerOpen = true
function toggleMobileRightDrawer(open)
	if not gameRightPanels then
		return
	end

	if open == nil then
		open = not mobileDrawerOpen
	end

	mobileDrawerOpen = open

	local width = gameRightPanels:getWidth()

	-- o gameRightTopBar e a barra vertical de acoes (gameRightActionPanel) ficam
	-- colados a esquerda do painel e andam com ele. Fechada, a gaveta leva o
	-- painel e o top bar para fora da tela, mas a BARRA DE ACOES FICA colada na
	-- borda direita (pedido do Felipe: soltar magia com o inventario escondido):
	-- a margem negativa cobre so' painel + top bar + a margem da barra.
	-- (-2: a barra tem 2 px de borda/espaco a direita; com +2 ela passava 4 px da borda)
	local rightTopBar = gameRootPanel:getChildById("gameRightTopBar")
	local extra = (rightTopBar and rightTopBar:getWidth() or 0) - 2

	gameRightPanels:setMarginRight(open and 0 or -(width + extra))

	if mobileDrawerHandle then
		mobileDrawerHandle:setText(open and ">" or "<")
		mobileDrawerHandle:raise()
	end

	g_settings.set("mobileRightDrawer", open)
end

local function setupMobileDrawer()
	if not g_app.isMobile() or mobileDrawerHandle then
		return
	end

	mobileDrawerHandle = g_ui.createWidget("UIButton", gameRootPanel)
	mobileDrawerHandle:setId("mobileRightDrawerHandle")
	mobileDrawerHandle:setSize({
		width = 24,
		height = 72
	})
	-- a barra vertical (gameRightActionPanel) fica a esquerda da gaveta e anda com
	-- ela; a aba encosta nela, nao no painel
	mobileDrawerHandle:addAnchor(AnchorRight, "gameRightActionPanel", AnchorLeft)
	mobileDrawerHandle:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
	mobileDrawerHandle:setBackgroundColor("#0a0a12cc")
	mobileDrawerHandle:setBorderWidth(1)
	mobileDrawerHandle:setBorderColor("#f0c75ecc")
	mobileDrawerHandle:setColor("#f0c75e")
	mobileDrawerHandle:setFont("rajdhani-semibold-20")
	mobileDrawerHandle:setFocusable(false)
	mobileDrawerHandle:setPhantom(false)

	function mobileDrawerHandle.onClick()
		toggleMobileRightDrawer()
	end

	toggleMobileRightDrawer(g_settings.getBoolean("mobileRightDrawer", true))
end

local function destroyMobileDrawer()
	if mobileDrawerHandle then
		mobileDrawerHandle:destroy()

		mobileDrawerHandle = nil
	end

	if gameRightPanels then
		gameRightPanels:setMarginRight(0)
	end
end

function onGameStart()
	refreshViewMode()
	show()
	onCinematicView(false)
	startMobileFit()
	setupMobileDrawer()

	if not g_game.isOfficialTibia() then
		g_game.enableFeature(GameForceFirstAutoWalkStep)
	else
		g_game.disableFeature(GameForceFirstAutoWalkStep)
	end

	interfaceSaved = false

	ebbFlowPanel:hide()

	if ebbFlowEvent then
		removeEvent(ebbFlowEvent)

		ebbFlowEvent = nil

		setEbbPanelClosed(false)
		g_effects.cancelFade(ebbFlowPanel)
		g_game.updateAnnounceMargin()

		ebbFlowPanel.timeLeftTimer.fontChanged = false
	end
end

function onGameEnd()
	stopMobileFit()
	destroyMobileDrawer()
	g_game.disableFeature(GameExevoVisHur)
	g_game.disableFeature(GameGroupInMessage)
	hide()
	modules.client_topmenu.getTopMenu():setImageColor("white")
	onPlayerUnload()

	interfaceSaved = true

	removeEvent(mazeTimerEvent)
	mazeEventPanel.timeLeftTimer:setText("00 : 00 . 00")
	mazeEventPanel:hide()
	onHideConfettiClash()
	onHideLastSliceStanding()
	onHideLastSliceStandingTimer()
	cakeCatastropheHUD:hide()
	countdownPanel:hide()
	birthdayCurrencyPanel:hide()
	musicChannel:stop()
end

function show()
	connect(g_app, {
		onClose = tryExit
	})
	modules.client_login.hide()
	gameRootPanel:show()
	gameRootPanel:focus()
	gameMapPanel:followCreature(g_game.getLocalPlayer())
	updateStretchShrink()
	logoutButton:setTooltip(tr("Logout"))
	addEvent(function()
		if not limitedZoom or g_game.isGM() then
			gameMapPanel:setMaxZoomOut(513)
			gameMapPanel:setLimitVisibleRange(false)
		else
			gameMapPanel:setMaxZoomOut(15)
			gameMapPanel:setLimitVisibleRange(true)
		end
	end)
end

function hide()
	disconnect(g_app, {
		onClose = tryExit
	})
	logoutButton:setTooltip(tr("Exit"))

	if logoutWindow then
		logoutWindow:destroy()

		logoutWindow = nil
	end

	if exitWindow then
		exitWindow:destroy()

		exitWindow = nil
	end

	if countWindow then
		countWindow.contentPanel:destroy()

		countWindow = nil
	end

	gameRootPanel:hide()
	gameMapPanel:setShader("")
	modules.client_login.show()
end

function save()
	local var_14_0 = {
		splitterMarginBottom = bottomSplitter:getMarginBottom()
	}

	g_settings.setNode("game_interface", var_14_0)
	onPlayerUnload()
end

function load()
	local var_15_0 = g_settings.getNode("game_interface")

	if var_15_0 and var_15_0.splitterMarginBottom and not g_app.isMobile() then
		bottomSplitter:setMarginBottom(var_15_0.splitterMarginBottom)
	end
end

function onLoginAdvice(arg_16_0)
	displayInfoBox(tr("For Your Information"), arg_16_0)
end

function forceExit()
	g_game.cancelLogin()
	scheduleEvent(exit, 10)

	return true
end

function tryExit()
	if exitWindow then
		return true
	end

	local function var_18_0()
		g_client.setInputLockWidget(nil)
		scheduleEvent(onProcessExit, 10)
	end

	local function var_18_1()
		g_client.setInputLockWidget(nil)
		g_game.safeLogout()
		exitWindow:destroy()

		exitWindow = nil
	end

	local function var_18_2()
		g_client.setInputLockWidget(nil)
		exitWindow:destroy()

		exitWindow = nil
	end

	exitWindow = displayGeneralBox(tr("Exit"), tr("If you shut down the program, your character might stay in the game.\nClick on 'Logout' to ensure that you character leaves the game properly.\nClick on 'Exit' if you want to exit the program without logging out your character."), {
		{
			text = tr("Exit"),
			callback = var_18_0
		},
		{
			text = tr("Logout"),
			callback = var_18_1
		},
		{
			text = tr("Cancel"),
			callback = var_18_2
		}
	}, var_18_1, var_18_2)

	g_client.setInputLockWidget(exitWindow)
	g_keyboard.bindKeyPress("E", var_18_0, exitWindow)
	g_keyboard.bindKeyPress("C", var_18_2, exitWindow)
	g_keyboard.bindKeyPress("L", var_18_1, exitWindow)

	return true
end

function onProcessExit()
	if g_game.isOnline() then
		g_game.invokeOnLogout()
	end

	g_game.doThing(false)
	g_game.invokeOnGameEnd()
	g_game.doThing(true)
	exit()
end

function tryLogout(arg_23_0)
	local var_23_0 = m_interface.getCleanBackground()

	if var_23_0:isVisible() and var_23_0:getOpacity() > 0 then
		return
	end

	if type(arg_23_0) ~= "boolean" then
		arg_23_0 = true
	end

	if logoutWindow then
		return
	end

	local var_23_1
	local var_23_2

	if not g_game.isConnectionOk() then
		var_23_1 = "Your connection is failing, if you logout now your character will be still online, do you want to force logout?"

		function var_23_2()
			g_game.forceLogout()

			if logoutWindow then
				logoutWindow:destroy()

				logoutWindow = nil
			end
		end
	else
		var_23_1 = "Are you sure you want to leave Elysera?"

		function var_23_2()
			g_game.safeLogout()

			if logoutWindow then
				logoutWindow:destroy()

				logoutWindow = nil
			end
		end
	end

	local function var_23_3()
		logoutWindow:destroy()

		logoutWindow = nil
	end

	if arg_23_0 then
		logoutWindow = displayGeneralBox(tr("Warning"), tr(var_23_1), {
			{
				text = tr("Yes"),
				callback = var_23_2
			},
			{
				text = tr("No"),
				callback = var_23_3
			}
		}, var_23_2, var_23_3)

		g_keyboard.bindKeyPress("Y", var_23_2, logoutWindow)
		g_keyboard.bindKeyPress("N", var_23_3, logoutWindow)
	else
		var_23_2()
	end
end

function updateStretchShrink()
	if m_settings.getOption("dontStretchShrink") and not alternativeView then
		gameMapPanel:setVisibleDimension({
			width = 15,
			height = 11
		})
		bottomSplitter:setMarginBottom(bottomSplitter:getMarginBottom() + (gameMapPanel:getHeight() - 352) - 10)
	end
end

function configureWidgetOnPanel(arg_28_0, arg_28_1)
	local var_28_0 = 0

	for iter_28_0, iter_28_1 in pairs(arg_28_1:getChildren()) do
		if iter_28_1:isVisible() and arg_28_0:getId() ~= iter_28_1:getId() then
			var_28_0 = iter_28_1:getHeight() + var_28_0
		end
	end

	local var_28_1 = arg_28_1:getHeight() - var_28_0

	if var_28_1 - arg_28_0:getHeight() >= 0 then
		arg_28_0:setParent(arg_28_1)

		function arg_28_0.onClose()
			local var_29_0 = arg_28_0:getParent()

			if var_29_0 then
				var_29_0:removeChild(arg_28_0)
			end
		end

		return true
	end

	local var_28_2 = arg_28_0:getMinimumHeight()

	if arg_28_0:getId():find("BattleWindow") then
		var_28_2 = 104
	elseif arg_28_0:getId():find("minimapWindow") then
		var_28_2 = 200
	end

	if var_28_1 - var_28_2 >= 0 then
		arg_28_0:setParent(arg_28_1)

		function arg_28_0.onClose()
			local var_30_0 = arg_28_0:getParent()

			if var_30_0 then
				var_30_0:removeChild(arg_28_0)
			end
		end

		return true
	end

	return false
end

function recalculateWidgetOnPanel(arg_31_0, arg_31_1)
	local var_31_0 = 0
	local var_31_1 = {}
	local var_31_2 = {
		"skillWindow",
		"analyserMiniWindow"
	}

	for iter_31_0, iter_31_1 in pairs(arg_31_1:getChildren()) do
		if iter_31_1:isVisible() and arg_31_0:getId() ~= iter_31_1:getId() then
			var_31_0 = iter_31_1:getHeight() + var_31_0

			if iter_31_1:getId():find("container") or table.find(var_31_2, iter_31_1:getId()) then
				var_31_1[#var_31_1 + 1] = iter_31_1
			end
		end
	end

	local var_31_3 = #var_31_1

	if var_31_3 == 0 then
		return false
	end

	local var_31_4 = arg_31_1:getHeight() - var_31_0
	local var_31_5 = {}
	local var_31_6 = 0

	for iter_31_2, iter_31_3 in pairs(var_31_1) do
		local var_31_7 = iter_31_3:getHeight()

		if var_31_7 + var_31_4 >= arg_31_0:getHeight() then
			iter_31_3:close()
			arg_31_0:setParent(arg_31_1)

			function arg_31_0.onClose()
				local var_32_0 = arg_31_0:getParent()

				if var_32_0 then
					var_32_0:removeChild(arg_31_0)
				end
			end

			return true
		end

		if var_31_3 > 1 then
			var_31_5[#var_31_5 + 1] = iter_31_3
			var_31_6 = var_31_6 + var_31_7
		end

		if var_31_6 + var_31_4 >= arg_31_0:getHeight() then
			break
		end
	end

	if var_31_6 > 0 then
		for iter_31_4, iter_31_5 in pairs(var_31_5) do
			iter_31_5:close()
		end

		arg_31_0:setParent(arg_31_1)

		function arg_31_0.onClose()
			local var_33_0 = arg_31_0:getParent()

			if var_33_0 then
				var_33_0:removeChild(arg_31_0)
			end
		end

		return true
	end

	return false
end

function addToPanels(arg_34_0)
	local var_34_0 = getRightPanel()
	local var_34_1 = getLeftPanel()

	function arg_34_0.onRemoveFromContainer(arg_35_0)
		if var_34_1:isOn() then
			if arg_35_0:getParent():getId() == "gameRightPanel" then
				if var_34_1:getEmptySpaceHeight() - arg_35_0:getHeight() >= 0 then
					arg_35_0:setParent(var_34_1)
				end
			elseif arg_35_0:getParent():getId() == "gameLeftPanel" and var_34_0:getEmptySpaceHeight() - arg_35_0:getHeight() >= 0 then
				arg_35_0:setParent(var_34_0)
			end
		end
	end

	local var_34_2 = arg_34_0:getId()

	if string.find(var_34_2, "widget") then
		arg_34_0:setHeight(arg_34_0:getMinimumHeight())
	end

	local var_34_3 = gameRightPanels:getChildCount()
	local var_34_4 = {}

	for iter_34_0 = var_34_3, 1, -1 do
		local var_34_5 = gameRightPanels:getChildByIndex(iter_34_0)

		var_34_4[#var_34_4 + 1] = var_34_5
	end

	local var_34_6 = gameLeftPanels:getChildCount()

	for iter_34_1 = 1, var_34_6 do
		local var_34_7 = gameLeftPanels:getChildByIndex(iter_34_1)

		var_34_4[#var_34_4 + 1] = var_34_7
	end

	for iter_34_2, iter_34_3 in ipairs(var_34_4) do
		if configureWidgetOnPanel(arg_34_0, iter_34_3) then
			return true
		end
	end

	local var_34_8 = {
		"tradeWindow"
	}

	if table.find(var_34_8, arg_34_0:getId()) then
		arg_34_0:setHeight(arg_34_0:getMinimumHeight())

		for iter_34_4, iter_34_5 in ipairs(var_34_4) do
			if recalculateWidgetOnPanel(arg_34_0, iter_34_5) then
				return true
			end
		end
	end

	arg_34_0:close()
	modules.game_textmessage.displayFailureMessage(tr("There is no available space."))

	return false
end

function addToPanelsWithPriority(arg_36_0, arg_36_1)
	arg_36_1 = arg_36_1 or false

	local var_36_0 = {
		"inventoryWindow",
		"mainButtons",
		"tradeWindow"
	}

	local function var_36_1(arg_37_0)
		local var_37_0 = arg_37_0:getId() or ""

		for iter_37_0, iter_37_1 in pairs(var_36_0) do
			if string.find(var_37_0, iter_37_1) then
				return true
			end
		end

		return false
	end

	local var_36_2 = var_36_1(arg_36_0) or arg_36_1
	local var_36_3 = getRightPanel()
	local var_36_4 = getLeftPanel()

	function arg_36_0.onRemoveFromContainer(arg_38_0)
		if var_36_4:isOn() then
			if arg_38_0:getParent():getId() == "gameRightPanel" then
				if var_36_4:getEmptySpaceHeight() - arg_38_0:getHeight() >= 0 then
					arg_38_0:setParent(var_36_4)
				end
			elseif arg_38_0:getParent():getId() == "gameLeftPanel" and var_36_3:getEmptySpaceHeight() - arg_38_0:getHeight() >= 0 then
				arg_38_0:setParent(var_36_3)
			end
		end
	end

	local var_36_5 = arg_36_0:getId()

	if string.find(var_36_5, "widget") then
		arg_36_0:setHeight(arg_36_0:getMinimumHeight())
	end

	local var_36_6 = gameRightPanels:getChildCount()
	local var_36_7 = {}

	for iter_36_0 = var_36_6, 1, -1 do
		local var_36_8 = gameRightPanels:getChildByIndex(iter_36_0)

		var_36_7[#var_36_7 + 1] = {
			side = "right",
			panel = var_36_8,
			name = "right panel " .. var_36_6 - iter_36_0 + 1,
			index = iter_36_0
		}
	end

	local var_36_9 = gameLeftPanels:getChildCount()

	for iter_36_1 = 1, var_36_9 do
		local var_36_10 = gameLeftPanels:getChildByIndex(iter_36_1)

		var_36_7[#var_36_7 + 1] = {
			side = "left",
			panel = var_36_10,
			name = "left panel " .. iter_36_1,
			index = iter_36_1
		}
	end

	local function var_36_11(arg_39_0, arg_39_1)
		local var_39_0 = arg_39_0:getEmptySpaceHeight() or 0

		if arg_39_1 <= var_39_0 then
			return true
		end

		local var_39_1 = arg_39_1 - var_39_0
		local var_39_2 = arg_39_0:getChildren()
		local var_39_3 = {}
		local var_39_4 = {}

		for iter_39_0 = #var_39_2, 1, -1 do
			local var_39_5 = var_39_2[iter_39_0]

			if not var_36_1(var_39_5) then
				local var_39_6 = var_39_5:getHeight()

				table.insert(var_39_4, var_39_5)
				table.insert(var_39_3, var_39_5:getId() or "unknown")

				var_39_1 = var_39_1 - var_39_6

				if var_39_1 <= 0 then
					break
				end
			end
		end

		for iter_39_1, iter_39_2 in ipairs(var_39_4) do
			iter_39_2:close()
		end

		if arg_39_1 <= (arg_39_0:getEmptySpaceHeight() or 0) then
			return true
		else
			return false
		end
	end

	for iter_36_2, iter_36_3 in ipairs(var_36_7) do
		local var_36_12 = iter_36_3.panel

		if var_36_2 then
			local var_36_13 = var_36_12:getEmptySpaceHeight() or 0
			local var_36_14 = arg_36_0:getHeight()

			if var_36_13 < var_36_14 then
				if var_36_11(var_36_12, var_36_14) then
					if configureWidgetOnPanel(arg_36_0, var_36_12) then
						return true
					else
						if type(arg_36_0.moveTo) == "function" then
							arg_36_0:moveTo(var_36_12)
						end

						return true
					end
				end
			elseif configureWidgetOnPanel(arg_36_0, var_36_12) then
				return true
			end
		elseif configureWidgetOnPanel(arg_36_0, var_36_12) then
			return true
		end
	end

	local var_36_15 = {
		"tradeWindow"
	}

	if table.find(var_36_15, arg_36_0:getId()) then
		arg_36_0:setHeight(arg_36_0:getMinimumHeight())

		for iter_36_4, iter_36_5 in ipairs(var_36_7) do
			if recalculateWidgetOnPanel(arg_36_0, iter_36_5.panel) then
				return true
			end
		end
	end

	if var_36_2 then
		if #var_36_7 > 0 and type(arg_36_0.moveTo) == "function" then
			local var_36_16 = var_36_7[1].panel

			arg_36_0:moveTo(var_36_16)

			return true
		end
	else
		arg_36_0:close()
		modules.game_textmessage.displayFailureMessage(tr("There is no available space."))
	end

	return false
end

function removePanel(arg_40_0)
	if arg_40_0 ~= "left" and arg_40_0 ~= "right" then
		return
	end

	if arg_40_0 == "left" then
		setLeftHorizontalWidth()
	else
		setRightHorizontalWidth()
	end

	local var_40_0 = arg_40_0 == "left" and gameLeftPanels or gameRightPanels
	local var_40_1 = arg_40_0 == "left" and gameRightPanels or gameLeftPanels
	local var_40_2
	local var_40_3

	if arg_40_0 == "left" then
		if var_40_0:getChildCount() == 0 then
			return
		end

		var_40_2 = var_40_0:getChildByIndex(-1)

		if var_40_0:getChildCount() >= 2 then
			var_40_3 = var_40_0:getChildByIndex(-2)
		elseif var_40_1:getChildCount() > 0 then
			var_40_3 = var_40_1:getChildByIndex(1)
		end
	else
		if var_40_0:getChildCount() <= 1 then
			return
		end

		var_40_2 = var_40_0:getChildByIndex(1)
		var_40_3 = var_40_0:getChildByIndex(2)
	end

	local var_40_4 = {}
	local var_40_5 = {
		"inventoryWindow",
		"mainButtons"
	}

	local function var_40_6(arg_41_0)
		local var_41_0 = arg_41_0:getId() or ""

		for iter_41_0, iter_41_1 in pairs(var_40_5) do
			if string.find(var_41_0, iter_41_1) then
				return true
			end
		end

		return false
	end

	for iter_40_0, iter_40_1 in pairs(var_40_2:getChildren()) do
		table.insert(var_40_4, iter_40_1)
	end

	local var_40_7 = {}
	local var_40_8 = {}

	for iter_40_2, iter_40_3 in pairs(var_40_4) do
		if var_40_6(iter_40_3) then
			table.insert(var_40_7, iter_40_3)
		else
			table.insert(var_40_8, iter_40_3)
		end
	end

	if var_40_3 then
		var_40_2:moveTo(var_40_3)
	end

	var_40_0:removeChild(var_40_2)

	for iter_40_4, iter_40_5 in pairs(var_40_7) do
		addToPanelsWithPriority(iter_40_5, true)
	end

	for iter_40_6, iter_40_7 in pairs(var_40_8) do
		addToPanelsWithPriority(iter_40_7, false)
	end

	if arg_40_0 == "left" then
		setLeftHorizontalWidth()
		g_settings.set("leftPanels", gameLeftPanels:getChildCount())
	else
		setRightHorizontalWidth()
		g_settings.set("rightPanels", gameRightPanels:getChildCount())
	end

	scheduleEvent(function()
		modules.game_actionbar.updateVisibleWidgets()
	end, 10)
end

function onMouseGrabberRelease(arg_43_0, arg_43_1, arg_43_2)
	if arg_43_2 == MouseTouch then
		return
	end

	if selectedThing == nil then
		return false
	end

	if arg_43_2 == MouseLeftButton then
		local var_43_0 = gameRootPanel:recursiveGetChildByPos(arg_43_1, false)

		if var_43_0 then
			if selectedType == "use" then
				onUseWith(var_43_0, arg_43_1)
			elseif selectedType == "trade" then
				onTradeWith(var_43_0, arg_43_1)
			end
		end
	end

	selectedThing = nil

	g_mouse.updateGrabber(arg_43_0, "target")
	g_mouse.popCursor("target")
	arg_43_0:ungrabMouse()
	gameMapPanel:blockNextMouseRelease(true)

	return true
end

function onUseWith(arg_44_0, arg_44_1)
	if arg_44_0 and arg_44_0:getId() == "ebbFlowTimer" then
		arg_44_0 = m_interface.getMapPanel()
	end

	if arg_44_0:getClassName() == "UIGameMap" then
		local var_44_0 = arg_44_0:getTile(arg_44_1)

		if var_44_0 then
			if selectedThing:isFluidContainer() or selectedThing:isMultiUse() then
				if selectedThing:getId() == 3180 or selectedThing:getId() == 3156 then
					g_game.useWith(selectedThing, var_44_0:getTopUseThing(), selectedSubtype)
				else
					local var_44_1 = var_44_0:getTopMultiUseThingEx(arg_44_0:getPositionOffset(arg_44_1))

					if var_44_0:getCollisionCreatureId() > 0 then
						var_44_1 = g_map.getCreatureById(var_44_0:getCollisionCreatureId())
					end

					g_game.useWith(selectedThing, var_44_1, selectedSubtype)
				end
			else
				g_game.useWith(selectedThing, var_44_0:getTopUseThing(), selectedSubtype)
			end
		end
	elseif arg_44_0:getClassName() == "UIItem" and not arg_44_0:isVirtual() then
		g_game.useWith(selectedThing, arg_44_0:getItem(), selectedSubtype)
	elseif arg_44_0:getClassName() == "UICreatureButton" or arg_44_0:getClassName() == "UIRealCreatureButton" then
		local var_44_2 = arg_44_0:getCreature()

		if var_44_2 then
			g_game.useWith(selectedThing, var_44_2, selectedSubtype)
		end
	end
end

function onTradeWith(arg_45_0, arg_45_1)
	if arg_45_0:getClassName() == "UIGameMap" then
		local var_45_0 = arg_45_0:getTile(arg_45_1)

		if var_45_0 then
			g_game.requestTrade(selectedThing, var_45_0:getTopCreatureEx(arg_45_0:getPositionOffset(arg_45_1)))
		end
	elseif arg_45_0:getClassName() == "UICreatureButton" then
		local var_45_1 = arg_45_0:getCreature()

		if var_45_1 then
			g_game.requestTrade(selectedThing, var_45_1)
		end
	end
end

function startUseWith(arg_46_0, arg_46_1)
	gameMapPanel:blockNextMouseRelease()

	if not arg_46_0 then
		return
	end

	if g_ui.isMouseGrabbed() then
		if selectedThing then
			selectedThing = arg_46_0
			selectedType = "use"
		end

		return
	end

	selectedType = "use"
	selectedThing = arg_46_0
	selectedSubtype = arg_46_1 or 0

	g_mouse.updateGrabber(mouseGrabberWidget, "target")
	mouseGrabberWidget:grabMouse()
	g_mouse.pushCursor("target")

	-- celular: nao ha' cursor de mira; avisa que o proximo toque e' o alvo
	if g_app.isMobile() and modules.game_textmessage then
		modules.game_textmessage.displayStatusMessage(tr("Now tap the target (tile, item or creature)."))
	end
end

function startTradeWith(arg_47_0)
	if not arg_47_0 then
		return
	end

	if g_ui.isMouseGrabbed() then
		if selectedThing then
			selectedThing = arg_47_0
			selectedType = "trade"
		end

		return
	end

	selectedType = "trade"
	selectedThing = arg_47_0

	g_mouse.updateGrabber(mouseGrabberWidget, "target")
	mouseGrabberWidget:grabMouse()
	g_mouse.pushCursor("target")
end

function isMenuHookCategoryEmpty(arg_48_0)
	if arg_48_0 then
		for iter_48_0, iter_48_1 in pairs(arg_48_0) do
			if iter_48_1 then
				return false
			end
		end
	end

	return true
end

function addMenuHook(arg_49_0, arg_49_1, arg_49_2, arg_49_3, arg_49_4)
	if not hookedMenuOptions[arg_49_0] then
		hookedMenuOptions[arg_49_0] = {}
	end

	hookedMenuOptions[arg_49_0][arg_49_1] = {
		callback = arg_49_2,
		condition = arg_49_3,
		shortcut = arg_49_4
	}
end

function removeMenuHook(arg_50_0, arg_50_1)
	if not arg_50_1 then
		hookedMenuOptions[arg_50_0] = {}
	else
		hookedMenuOptions[arg_50_0][arg_50_1] = nil
	end
end

function createThingMenu(arg_51_0, arg_51_1, arg_51_2, arg_51_3, arg_51_4)
	if not g_game.isOnline() then
		return
	end

	local var_51_0 = g_ui.createWidget("PopupMenu")

	var_51_0:setGameMenu(true)

	local var_51_1
	local var_51_2 = not g_app.isMobile() and "(Shift)" or nil

	if arg_51_2 then
		var_51_0:addOption(tr("Look"), function()
			g_game.look(arg_51_2)
		end, var_51_2)
	end

	if arg_51_2 and not arg_51_2:isCreature() and not arg_51_2:isNotMoveable() and arg_51_2:isPickupable() then
		var_51_0:addOption(tr("Inspect"), function()
			g_game.sendInspectionNormalObject(arg_51_2:getPosition())
		end)
		var_51_0:addOption(tr("Cyclopedia"), function()
			modules.game_cyclopedia.CyclopediaItems.onRedirect(arg_51_2:getId())
		end)

		if arg_51_2:getProficiencyId() > 0 then
			var_51_0:addOption(tr("Weapon Proficiency"), function()
				modules.game_proficiency.requestOpenWindow(arg_51_2)
			end)
		end
	end

	local var_51_3

	var_51_3 = not g_app.isMobile() and "(Alt)" or nil

	local var_51_4 = g_game.getLocalPlayer()
	local var_51_5 = var_51_4 and var_51_4:getGroupType() or 1

	if arg_51_3 and not arg_51_3:isStatic() then
		if arg_51_3:isContainer() then
			if arg_51_3:getParentContainer() then
				var_51_0:addOption(tr("Open"), function()
					g_game.open(arg_51_3, arg_51_3:getParentContainer())
				end)
				var_51_0:addOption(tr("Open in new window"), function()
					g_game.openContainer(arg_51_3)
				end)
			else
				var_51_0:addOption(tr("Open in new window"), function()
					g_game.openContainer(arg_51_3)
				end)
			end
		elseif arg_51_3:isMultiUse() then
			var_51_0:addOption(tr("Use with ..."), function()
				startUseWith(arg_51_3)
			end)
		elseif arg_51_4 and arg_51_4:isNpc() then
			var_51_0:addOption(tr("Use"), function()
				g_game.use(arg_51_4)
			end)
		else
			var_51_0:addOption(tr("Use"), function()
				g_game.use(arg_51_3)
			end)
		end

		if arg_51_3:isCorpse() and not arg_51_3:isPlayerCorpse() then
			var_51_0:addOption(tr("Loot Corpse"), function()
				g_game.quickLoot(arg_51_3:getPosition(), arg_51_3:getId(), arg_51_3:getStackPos(), true)
			end)
		elseif arg_51_3:inCorpse() then
			var_51_0:addOption(tr("Loot"), function()
				g_game.quickLoot(arg_51_3:getPosition(), arg_51_3:getId(), arg_51_3:getStackPos(), false)
			end)
		end

		if arg_51_3:isWrapable() then
			var_51_0:addOption(tr("Wrap"), function()
				g_game.wrap(arg_51_3)
			end)
		elseif arg_51_0 and arg_51_0:getTopWrapableThing() then
			var_51_0:addOption(tr("Wrap"), function()
				g_game.wrap(arg_51_0:getTopWrapableThing())
			end)
		end

		if table.contains(carpetIds, arg_51_3:getId()) and Position.distance(arg_51_3:getPosition(), var_51_4:getPosition()) < 2 then
			var_51_0:addOption(string.format("[color='#f5af48']Select Position[/color]"), function()
				g_game.sendRequestMoveCarpet(0, arg_51_3)
			end)
		elseif arg_51_0 and arg_51_0:getTopWrapableThing() then
			local var_51_6 = arg_51_0:getTopWrapableThing()

			if table.contains(carpetIds, var_51_6:getId()) and Position.distance(var_51_6:getPosition(), var_51_4:getPosition()) < 2 then
				var_51_0:addOption(string.format("[color='#f5af48']Select Position[/color]"), function()
					g_game.sendRequestMoveCarpet(0, var_51_6)
				end)
			end
		end

		if arg_51_3:isUnwrapable() then
			var_51_0:addOption(tr("Unwrap"), function()
				g_game.wrap(arg_51_3)
			end)
		end

		if arg_51_3:isRotateable() or arg_51_3:isPodium() then
			var_51_0:addOption(tr("Rotate"), function()
				g_game.rotate(arg_51_3)
			end)
		end

		if arg_51_3:isPodium() then
			var_51_0:addOption(tr("Customise Podium"), function()
				if arg_51_3:getId() == VIGOUR_PODIUM or arg_51_3:getId() == TENACITY_PODIUM then
					modules.game_monster_podium.requestMonsterData(arg_51_3)
				elseif arg_51_3:getId() == RENOWN_PODIUM then
					modules.game_player_podium.requestPodiumOutfitData(arg_51_3)
				end
			end)
		end

		local var_51_7 = {
			REWARD_CHEST,
			63567,
			62034,
			62035,
			62036,
			62037,
			62038,
			62039,
			62040,
			62041,
			63560,
			64781,
			64782,
			65611,
			65612
		}

		if table.contains(var_51_7, arg_51_3:getId()) then
			var_51_0:addOption(tr("Collect all"), function()
				g_game.requestCollectAll(arg_51_3:getPosition(), arg_51_3:getId(), arg_51_3:getStackPos())
			end)
		end

		if g_game.getFeature(GameBrowseField) and arg_51_3 and arg_51_3:getPosition() and arg_51_3:getPosition().x ~= 65535 then
			var_51_0:addOption(tr("Browse Field"), function()
				g_game.browseField(arg_51_3:getPosition())
			end)

			if var_51_5 < GroupTypes.GroupGameMaster then
				var_51_0:addSeparator()
				var_51_0:addOption(tr("Report Coordinate"), function()
					modules.game_bugreport.show(arg_51_3:getPosition(), 0)
				end)
			end
		end
	end

	if arg_51_2 and not arg_51_2:isCreature() and not arg_51_2:isNotMoveable() and arg_51_2:isPickupable() and not arg_51_3:isStatic() then
		var_51_0:addSeparator()

		local var_51_8 = arg_51_2:getParentContainer()

		if var_51_8 and var_51_8:hasParent() then
			var_51_0:addOption(tr("Move up"), function()
				g_game.moveToParentContainer(arg_51_2, arg_51_2:getCount())
			end)
		end

		var_51_0:addOption(tr("Trade with ..."), function()
			startTradeWith(arg_51_2)
		end)

		if arg_51_2:isMarketable() and var_51_4:isInMarket() then
			var_51_0:addOption(tr("Show in Market"), function()
				modules.game_tibia_market.onRedirect(arg_51_2)
			end)
		end
	elseif arg_51_3 and not arg_51_3:isCreature() and not arg_51_3:isNotMoveable() and arg_51_3:isPickupable() and not arg_51_3:isStatic() then
		var_51_0:addSeparator()
		var_51_0:addOption(tr("Trade with ..."), function()
			startTradeWith(arg_51_3)
		end)

		if arg_51_3:isMarketable() and var_51_4:isInMarket() then
			var_51_0:addOption(tr("Show in Market"), function()
				modules.game_tibia_market.onRedirect(arg_51_3)
			end)
		end
	end

	if arg_51_3 and not arg_51_3:isCreature() and arg_51_3:isLootPouch() and arg_51_3:getLootPouchState() ~= 255 then
		var_51_0:addSeparator()

		local var_51_9 = arg_51_3:getLootPouchState() == 1

		var_51_0:addOption(string.format("[img src='/images/store/icon-%s.png' offset='0 4' width='12' height='9'] ", var_51_9 and "no" or "yes") .. tr("%s auto loot", var_51_9 and "Disable" or "Enable"), function()
			g_game.updateLootContainer(6, var_51_9 and 0 or 1, arg_51_3:getPosition())
		end)
	end

	if arg_51_3 and arg_51_3:isContainer() and (arg_51_3:getParentContainer() or arg_51_3:getPosition().x == 65535) then
		var_51_0:addSeparator()
		var_51_0:addOption(tr("Manage Loot containers"), function()
			modules.game_quickloot.showQuickLoot()
		end)
	end

	if arg_51_2 and not arg_51_2:isCreature() and not arg_51_2:isNotMoveable() and arg_51_2:isPickupable() and not arg_51_3:isStatic() then
		if not arg_51_3:isContainer() then
			var_51_0:addSeparator()
		end

		if not modules.game_quickloot.inWhiteList(arg_51_2:getId()) then
			var_51_0:addOption(tr("Add to Loot List"), function()
				modules.game_quickloot.addToQuickLoot(arg_51_2:getId())
			end)
		else
			var_51_0:addOption(tr("Remove from Loot List"), function()
				modules.game_quickloot.removeItemInList(arg_51_2:getId())
			end)
		end

		if not modules.game_npctrade.inWhiteList(arg_51_2:getId()) then
			var_51_0:addOption(tr("Add to Quick Sell BlackList"), function()
				g_game.addToBlacklist(arg_51_2:getId())
			end)
		else
			var_51_0:addOption(tr("Remove from Quick Sell BlackList"), function()
				g_game.removeFromBlacklist(arg_51_2:getId())
			end)
		end
	end

	local var_51_10 = {
		[23375] = true,
		[239] = true,
		[53162] = true,
		[23373] = true,
		[238] = true,
		[23374] = true,
		[285] = true,
		[268] = true,
		[236] = true,
		[266] = true,
		[237] = true,
		[7643] = true,
		[53163] = true,
		[53164] = true,
		[7642] = true
	}

	if arg_51_3 and arg_51_3:getMarketData() and var_51_10[arg_51_3:getId()] and (arg_51_3:getParentContainer() or arg_51_3:getPosition().x == 65535) then
		var_51_0:addSeparator()
		var_51_0:addOption(string.format("[img src='/images/store/icon-%s.png' offset='0 4' width='12' height='9'] ", g_game.isFlaskRemoveEnabled() and "yes" or "no") .. tr("%s flask creation", not g_game.isFlaskRemoveEnabled() and "Disabled" or "Enabled"), function()
			g_game.toggleFlaskInfo()
		end)
	end

	if arg_51_3 and arg_51_3:isContainer() and (arg_51_3:getParentContainer() or arg_51_3:getPosition().x == 65535) and arg_51_3:getId() ~= 28750 and var_51_4:isInStash() then
		var_51_0:addSeparator()
		var_51_0:addOption(tr("Stow container's content"), function()
			if m_settings.getOption("stowContainer") then
				modules.game_stash.stowContainerContent(arg_51_3, nil, false)
			else
				g_game.stowItemContainerStack(SUPPLY_STASH_ACTION_STOW_CONTAINER, arg_51_3:getPosition(), arg_51_3:getId(), arg_51_3:getStackPos())
			end
		end)
	end

	if arg_51_3 and arg_51_3:isStowable() and (arg_51_3:getParentContainer() or arg_51_3:getPosition().x == 65535) and var_51_4:isInStash() and not isGoldCoin(arg_51_3:getId()) and arg_51_3:isMarketable() then
		var_51_0:addSeparator()
		var_51_0:addOption(tr("Stow"), function()
			g_game.stowItem(arg_51_3:getPosition(), arg_51_3:getId(), arg_51_3:getStackPos(), arg_51_3:getCount())
		end)
		var_51_0:addOption(tr("Stow all items of this type"), function()
			g_game.stowItemContainerStack(SUPPLY_STASH_ACTION_STOW_STACK, arg_51_3:getPosition(), arg_51_3:getId(), arg_51_3:getStackPos())
		end)
	end

	if arg_51_4 then
		var_51_0:addSeparator()
		var_51_0:configureCreatureOption(var_51_4, arg_51_4)
	end

	for iter_51_0, iter_51_1 in pairs(hookedMenuOptions) do
		if not isMenuHookCategoryEmpty(iter_51_1) then
			var_51_0:addSeparator()

			for iter_51_2, iter_51_3 in pairs(iter_51_1) do
				if iter_51_3 and iter_51_3.condition(arg_51_1, arg_51_2, arg_51_3, arg_51_4) then
					var_51_0:addOption(iter_51_2, function()
						iter_51_3.callback(arg_51_1, arg_51_2, arg_51_3, arg_51_4)
					end, iter_51_3.shortcut)
				end
			end
		end
	end

	var_51_0:display(arg_51_1)
end

function processClassicControl(arg_90_0, arg_90_1, arg_90_2, arg_90_3, arg_90_4, arg_90_5, arg_90_6, arg_90_7, arg_90_8)
	local var_90_0 = g_keyboard.getModifiers()
	local var_90_1 = m_settings.getOption("lootControl")
	local var_90_2 = var_90_1 == 1 and arg_90_2 == MouseRightButton and not g_keyboard.isShiftPressed() and not g_keyboard.isCtrlPressed() or var_90_1 == 2 and arg_90_2 == MouseRightButton and g_keyboard.isShiftPressed() or var_90_1 == 3 and arg_90_2 == MouseLeftButton and not g_keyboard.isShiftPressed() and not g_keyboard.isCtrlPressed()

	if not arg_90_5 or not var_90_2 or arg_90_6 and not arg_90_6:isPlayer() then
		-- block empty
	elseif arg_90_5:isCorpse() and not arg_90_5:isPlayerCorpse() or arg_90_2 == MouseLeftButton and arg_90_5:inCorpse() then
		g_game.quickLoot(arg_90_5:getPosition(), arg_90_5:getId(), arg_90_5:getStackPos(true), true)

		return
	end

	if arg_90_5 and arg_90_2 == MouseRightButton and g_keyboard.isShiftPressed() then
		if arg_90_5 and arg_90_5:isContainer() then
			g_game.open(arg_90_5)

			return true
		end

		local var_90_3 = g_things.getThingType(arg_90_5:getId())

		if arg_90_6 and not var_90_3:hasAttribute(ThingAttrForceUse) and not arg_90_6:getTile():hasDoor() then
			g_game.follow(arg_90_6)
		elseif arg_90_5 then
			g_game.use(arg_90_5)
		end
	end

	if arg_90_5 and var_90_0 == KeyboardNoModifier and arg_90_2 == MouseRightButton and not g_mouse.isPressed(MouseLeftButton) then
		local var_90_4 = g_things.getThingType(arg_90_5:getId())

		if not arg_90_6 and var_90_4:hasAttribute(ThingAttrForceUse) then
			g_game.use(arg_90_5)

			return true
		end

		local var_90_5 = g_game.getLocalPlayer()
		local var_90_6 = var_90_5 and var_90_5:getGroupType() or 1

		if var_90_6 == nil then
			var_90_6 = 1
		end

		if arg_90_7 and arg_90_7 ~= var_90_5 then
			if arg_90_7:isNpc() then
				g_game.sendNPCTalk(arg_90_7:getId())
			elseif var_90_6 < GroupTypes.GroupGameMaster then
				g_game.attack(arg_90_7)
			else
				g_window.setClipboardText(arg_90_6:getName())
				m_textmessage.displayFailureMessage(tr("You have copied %s's name to clipboard.", arg_90_6:getName()))
			end

			return true
		elseif arg_90_6 and arg_90_6 ~= var_90_5 and arg_90_6:getPosition().z == arg_90_3.z then
			if arg_90_6:isNpc() then
				g_game.sendNPCTalk(arg_90_6:getId())
			elseif var_90_6 < GroupTypes.GroupGameMaster then
				g_game.attack(arg_90_6)
			else
				g_window.setClipboardText(arg_90_6:getName())
				m_textmessage.displayFailureMessage(tr("You have copied %s's name to clipboard.", arg_90_6:getName()))
			end

			return true
		elseif arg_90_5:isContainer() then
			if arg_90_5:getParentContainer() then
				g_game.open(arg_90_5, arg_90_5:getParentContainer())

				return true
			else
				g_game.openContainer(arg_90_5)

				return true
			end
		elseif arg_90_5:isMultiUse() then
			startUseWith(arg_90_5)

			return true
		else
			g_game.use(arg_90_5)

			return true
		end

		return true
	elseif arg_90_4 and var_90_0 == KeyboardShiftModifier and arg_90_2 == MouseLeftButton then
		g_game.look(arg_90_4)

		return true
	elseif arg_90_4 and (g_mouse.isPressed(MouseLeftButton) and arg_90_2 == MouseRightButton or g_mouse.isPressed(MouseRightButton) and arg_90_2 == MouseLeftButton) then
		g_game.look(arg_90_4)

		return true
	elseif arg_90_5 and var_90_0 == KeyboardCtrlModifier and (arg_90_2 == MouseLeftButton or arg_90_2 == MouseRightButton) then
		createThingMenu(arg_90_0, arg_90_1, arg_90_4, arg_90_5, arg_90_6)

		return true
	elseif arg_90_7 and g_keyboard.isAltPressed() and (arg_90_2 == MouseLeftButton or arg_90_2 == MouseRightButton) then
		if arg_90_7:isNpc() then
			g_game.sendNPCTalk(arg_90_7:getId())
		elseif groupType < GroupTypes.GroupGameMaster then
			g_game.attack(arg_90_7)
		else
			g_window.setClipboardText(arg_90_6:getName())
			m_textmessage.displayFailureMessage(tr("You have copied %s's name to clipboard.", arg_90_6:getName()))
		end

		return true
	elseif arg_90_6 and arg_90_3 and arg_90_6:getPosition().z == arg_90_3.z and g_keyboard.isAltPressed() and (arg_90_2 == MouseLeftButton or arg_90_2 == MouseRightButton) then
		if arg_90_6:isNpc() then
			g_game.sendNPCTalk(arg_90_6:getId())
		elseif groupType < GroupTypes.GroupGameMaster then
			g_game.attack(arg_90_6)
		else
			g_window.setClipboardText(arg_90_6:getName())
			m_textmessage.displayFailureMessage(tr("You have copied %s's name to clipboard.", arg_90_6:getName()))
		end

		return true
	end

	if arg_90_3 and var_90_0 == KeyboardNoModifier and (arg_90_2 == MouseLeftButton or arg_90_2 == MouseTouch2 or arg_90_2 == MouseTouch3) then
		local var_90_7 = g_map.getTile(arg_90_3)

		if var_90_7 and not var_90_7:isWalkable(false) then
			modules.game_textmessage.displayFailureMessage(tr("Sorry, not possible."))

			return false
		end

		local var_90_8 = g_game.getLocalPlayer()

		if var_90_8 and not var_90_8:isWalkLocked() then
			var_90_8:autoWalk(arg_90_3)
		end

		return true
	end

	return false
end

function processRegularControl(arg_91_0, arg_91_1, arg_91_2, arg_91_3, arg_91_4, arg_91_5, arg_91_6, arg_91_7, arg_91_8)
	local var_91_0 = g_keyboard.getModifiers()

	if not arg_91_5 or not g_keyboard.isShiftPressed() or arg_91_2 ~= MouseRightButton or arg_91_6 and not arg_91_6:isPlayer() then
		-- block empty
	elseif arg_91_5:isCorpse() and not arg_91_5:isPlayerCorpse() then
		g_game.quickLoot(arg_91_5:getPosition(), arg_91_5:getId(), arg_91_5:getStackPos(true), true)

		return true
	end

	local var_91_1 = g_game.getLocalPlayer()
	local var_91_2 = var_91_1 and var_91_1:getGroupType() or 1

	if var_91_0 == KeyboardNoModifier and arg_91_2 == MouseRightButton then
		createThingMenu(arg_91_0, arg_91_1, arg_91_4, arg_91_5, arg_91_6)

		return true
	elseif arg_91_4 and var_91_0 == KeyboardShiftModifier and arg_91_2 == MouseLeftButton then
		g_game.look(arg_91_4)

		return true
	elseif arg_91_5 and var_91_0 == KeyboardCtrlModifier and (arg_91_2 == MouseLeftButton or arg_91_2 == MouseRightButton) then
		if arg_91_5:isContainer() then
			if arg_91_5:getParentContainer() then
				g_game.open(arg_91_5, arg_91_5:getParentContainer())
			else
				g_game.openContainer(arg_91_5)
			end

			return true
		elseif arg_91_5:isMultiUse() then
			startUseWith(arg_91_5)

			return true
		else
			g_game.use(arg_91_5)

			return true
		end

		return true
	elseif arg_91_7 and g_keyboard.isAltPressed() and arg_91_2 == MouseLeftButton then
		if arg_91_7:isNpc() then
			g_game.sendNPCTalk(arg_91_7:getId())
		elseif var_91_2 < GroupTypes.GroupGameMaster then
			g_game.attack(arg_91_7)
		else
			g_window.setClipboardText(arg_91_6:getName())
			m_textmessage.displayFailureMessage(tr("You have copied %s's name to clipboard.", arg_91_6:getName()))
		end

		return true
	elseif arg_91_6 and arg_91_6:getPosition().z == arg_91_3.z and g_keyboard.isAltPressed() and arg_91_2 == MouseLeftButton then
		if arg_91_6:isNpc() then
			g_game.sendNPCTalk(arg_91_6:getId())
		elseif var_91_2 < GroupTypes.GroupGameMaster then
			g_game.attack(arg_91_6)
		else
			g_window.setClipboardText(arg_91_6:getName())
			m_textmessage.displayFailureMessage(tr("You have copied %s's name to clipboard.", arg_91_6:getName()))
		end

		return true
	end

	if arg_91_3 and var_91_0 == KeyboardNoModifier and arg_91_2 == MouseLeftButton then
		local var_91_3 = g_map.getTile(arg_91_3)

		if var_91_3 and not var_91_3:isWalkable(false) then
			modules.game_textmessage.displayFailureMessage(tr("Sorry, not possible."))

			return false
		end

		local var_91_4 = g_game.getLocalPlayer()

		if var_91_4 and not var_91_4:isWalkLocked() then
			var_91_4:autoWalk(arg_91_3)
		end

		return true
	end

	return false
end

function processSmartControl(arg_92_0, arg_92_1, arg_92_2, arg_92_3, arg_92_4, arg_92_5, arg_92_6, arg_92_7, arg_92_8)
	local var_92_0 = g_keyboard.getModifiers()
	local var_92_1 = g_game.getLocalPlayer()

	if not var_92_1 then
		return false
	end

	if not arg_92_5 or not g_keyboard.isAltPressed() or arg_92_2 ~= MouseLeftButton or arg_92_6 and not arg_92_6:isPlayer() then
		-- block empty
	elseif arg_92_5:isCorpse() and not arg_92_5:isPlayerCorpse() then
		g_game.quickLoot(arg_92_5:getPosition(), arg_92_5:getId(), arg_92_5:getStackPos(true), true)

		return true
	end

	local var_92_2 = var_92_1:getGroupType()

	if var_92_0 == KeyboardNoModifier then
		if arg_92_6 and arg_92_2 == MouseLeftButton then
			if arg_92_6:isNpc() then
				if math.max(math.abs(var_92_1:getPosition().x - arg_92_6:getPosition().x), math.abs(var_92_1:getPosition().y - arg_92_6:getPosition().y)) <= 3 then
					g_game.sendNPCTalk(arg_92_6:getId())
				end
			elseif var_92_2 < GroupTypes.GroupGameMaster then
				g_game.attack(arg_92_6)
			else
				g_window.setClipboardText(arg_92_6:getName())
				m_textmessage.displayFailureMessage(tr("You have copied %s's name to clipboard.", arg_92_6:getName()))
			end

			return true
		elseif arg_92_5 and arg_92_2 == MouseLeftButton then
			if arg_92_5:isContainer() then
				if arg_92_5:getParentContainer() then
					g_game.open(arg_92_5, arg_92_5:getParentContainer())
				else
					g_game.openContainer(arg_92_5)
				end
			elseif arg_92_5:isMultiUse() then
				startUseWith(arg_92_5)
			elseif arg_92_5:isUsable() or arg_92_5:isForceUse() or arg_92_5:isPickupable() then
				g_game.use(arg_92_5)
			elseif (arg_92_5:isGround() or arg_92_5:isGroundBorder() or arg_92_5:isFullGround() or arg_92_5:isIgnoreLook() or arg_92_5:isNotPathable()) and arg_92_3 then
				local var_92_3 = g_game.getLocalPlayer()

				if var_92_3 and not var_92_3:isWalkLocked() then
					var_92_3:autoWalk(arg_92_3)
				end
			elseif arg_92_4 then
				g_game.look(arg_92_4)
			end

			return true
		elseif arg_92_2 == MouseRightButton then
			createThingMenu(arg_92_0, arg_92_1, arg_92_4, arg_92_5, arg_92_6)

			return true
		end
	elseif var_92_0 == KeyboardCtrlModifier and arg_92_5:isContainer() then
		if arg_92_5:getParentContainer() then
			g_game.open(arg_92_5, arg_92_5:getParentContainer())
		else
			g_game.openContainer(arg_92_5)
		end
	end

	if arg_92_4 and g_keyboard.isShiftPressed() and arg_92_2 == MouseLeftButton then
		g_game.look(arg_92_4)

		return true
	end

	return false
end

function processMobileMapClick(arg_93_0, arg_93_1, arg_93_2, arg_93_3, arg_93_4, arg_93_5, arg_93_6, arg_93_7, arg_93_8)
	if arg_93_2 == MouseRightButton then
		createThingMenu(arg_93_0, arg_93_1, arg_93_4, arg_93_5, arg_93_6)

		return true
	end

	local var_93_0 = g_game.getLocalPlayer()

	if not var_93_0 then
		return false
	end

	if g_androidIsUseMode and g_androidIsUseMode() then
		g_androidSetUseMode(false)
	end

	local var_93_1 = arg_93_6 or arg_93_7

	-- coluna USE/ATTACK/FOLLOW/LOOK da esquerda = MODO de um toque: toca o
	-- botao (acende), depois o alvo no mapa; o modo se desliga ao usar. Antes o
	-- modo so' acendia (getLeftAction nao era lido por ninguem) e apenas o
	-- toque duplo no botao fazia algo.
	local mode = getLeftAction()

	if mode ~= "" and mode ~= "chat" then
		local handled = false

		if mode == "attack" then
			if var_93_1 and var_93_1 ~= var_93_0 and not var_93_1:isNpc() then
				if g_game.getAttackingCreature() == var_93_1 then
					g_game.attack(nil)
				else
					g_game.attack(var_93_1)
				end

				handled = true
			end
		elseif mode == "follow" then
			if var_93_1 and var_93_1 ~= var_93_0 then
				if g_game.getFollowingCreature() == var_93_1 then
					g_game.follow(nil)
				else
					g_game.follow(var_93_1)
				end

				handled = true
			end
		elseif mode == "look" then
			if arg_93_4 then
				g_game.look(arg_93_4)

				handled = true
			end
		elseif mode == "use" then
			if arg_93_5 then
				if arg_93_5:isMultiUse() then
					startUseWith(arg_93_5)
				elseif arg_93_5:isContainer() then
					if arg_93_5:getParentContainer() then
						g_game.open(arg_93_5, arg_93_5:getParentContainer())
					else
						g_game.openContainer(arg_93_5)
					end
				else
					g_game.use(arg_93_5)
				end

				handled = true
			end
		end

		if handled then
			resetLeftActions()

			return true
		end
	end

	if var_93_1 and var_93_1 ~= var_93_0 then
		if var_93_1:isPlayer() then
			g_game.follow(var_93_1)

			return true
		elseif var_93_1:isNpc() then
			g_game.sendNPCTalk(var_93_1:getId())

			return true
		elseif var_93_1:isMonster() then
			-- toque direto no monstro ataca (era "look"; LOOK e' o modo da coluna)
			if g_game.getAttackingCreature() == var_93_1 then
				g_game.attack(nil)
			else
				g_game.attack(var_93_1)
			end

			return true
		end
	end

	if arg_93_5 then
		if arg_93_5:isContainer() then
			if arg_93_5:getParentContainer() then
				g_game.open(arg_93_5, arg_93_5:getParentContainer())
			else
				g_game.openContainer(arg_93_5)
			end

			return true
		elseif arg_93_5:isMultiUse() then
			startUseWith(arg_93_5)

			return true
		elseif arg_93_5:isUsable() or arg_93_5:isForceUse() or arg_93_5:isPickupable() then
			g_game.use(arg_93_5)

			return true
		end
	end

	-- toque em chao livre = andar ate la' (o app Android do RubinOT anda pelo keypad
	-- nativo; no browser o toque no mapa e' o controle principal, joystick e' opcao)
	if arg_93_3 and (arg_93_2 == MouseLeftButton or arg_93_2 == MouseTouch2 or arg_93_2 == MouseTouch3) then
		local var_93_2 = g_map.getTile(arg_93_3)

		if var_93_2 and not var_93_2:isWalkable(false) then
			modules.game_textmessage.displayFailureMessage(tr("Sorry, not possible."))

			return false
		end

		if var_93_0 and not var_93_0:isWalkLocked() then
			var_93_0:autoWalk(arg_93_3)
		end

		return true
	end

	return false
end

function processMouseAction(arg_94_0, arg_94_1, arg_94_2, arg_94_3, arg_94_4, arg_94_5, arg_94_6, arg_94_7, arg_94_8)
	if g_app:isMobile() then
		return processMobileMapClick(arg_94_0, arg_94_1, arg_94_2, arg_94_3, arg_94_4, arg_94_5, arg_94_6, arg_94_7, arg_94_8)
	end

	local var_94_0 = m_settings.getOption("classicControl")

	if var_94_0 == 1 then
		return processClassicControl(arg_94_0, arg_94_1, arg_94_2, arg_94_3, arg_94_4, arg_94_5, arg_94_6, arg_94_7, arg_94_8)
	elseif var_94_0 == 2 then
		return processRegularControl(arg_94_0, arg_94_1, arg_94_2, arg_94_3, arg_94_4, arg_94_5, arg_94_6, arg_94_7, arg_94_8)
	elseif var_94_0 == 3 then
		return processSmartControl(arg_94_0, arg_94_1, arg_94_2, arg_94_3, arg_94_4, arg_94_5, arg_94_6, arg_94_7, arg_94_8)
	else
		g_logger.error("[ProcessMouseAction]: gameControl " .. var_94_0 .. " does not exist.")
	end

	return false
end

function moveStackableItem(arg_95_0, arg_95_1)
	if countWindow then
		return
	end

	local var_95_0 = modules.game_containers.useManualSort()
	local var_95_1 = m_settings.getOption("ctrlDragCheckBox")

	if var_95_1 and g_keyboard.isCtrlPressed() or arg_95_0:getCount() == 1 then
		g_game.move(arg_95_0, arg_95_1, arg_95_0:getCount(), var_95_0)

		return
	elseif g_keyboard.isShiftPressed() then
		g_game.move(arg_95_0, arg_95_1, 1, var_95_0)

		return
	elseif not g_keyboard.isCtrlPressed() and not var_95_1 or g_keyboard.isKeyPressed("Enter") then
		g_game.move(arg_95_0, arg_95_1, arg_95_0:getCount(), var_95_0)

		return
	end

	local var_95_2 = arg_95_0:getCount()

	countWindow = g_ui.createWidget("CountWindow", rootWidget)

	local var_95_3 = countWindow.contentPanel:getChildById("item")
	local var_95_4 = countWindow.contentPanel:getChildById("countScrollBar")

	g_client.setInputLockWidget(countWindow)
	var_95_3:setItemId(arg_95_0:getId())
	var_95_3:setItemCount(var_95_2)
	var_95_4:setMaximum(var_95_2)
	var_95_4:setMinimum(1)
	var_95_4:setValue(var_95_2)

	local var_95_5 = countWindow.contentPanel:getChildById("spinBox")

	var_95_5:setMaximum(var_95_2)
	var_95_5:setMinimum(0)
	var_95_5:setValue(0)
	var_95_5:hideButtons()
	var_95_5:focus()

	var_95_5.firstEdit = true

	local function var_95_6(arg_96_0, arg_96_1)
		var_95_5.firstEdit = false

		var_95_4:setValue(arg_96_1)
	end

	var_95_5.onValueChange = var_95_6

	local function var_95_7()
		if var_95_5.firstEdit then
			var_95_5:setValue(var_95_5:getMaximum())

			var_95_5.firstEdit = false
		end
	end

	local var_95_8 = countWindow.contentPanel:getChildById("buttonOk")

	local function var_95_9()
		g_keyboard.unbindKeyDown("Enter", nil, countWindow)
		g_keyboard.unbindKeyDown("Escape", nil, countWindow)
		g_keyboard.unbindKeyDown("Num+Enter", nil, countWindow)
		g_game.move(arg_95_0, arg_95_1, var_95_3:getItemCount())
		g_client.setInputLockWidget(nil)
		countWindow:destroy()

		countWindow = nil
	end

	local var_95_10 = countWindow.contentPanel:getChildById("buttonCancel")

	local function var_95_11()
		g_keyboard.unbindKeyDown("Enter", nil, countWindow)
		g_keyboard.unbindKeyDown("Escape", nil, countWindow)
		g_keyboard.unbindKeyDown("Num+Enter", nil, countWindow)
		g_client.setInputLockWidget(nil)
		countWindow:destroy()

		countWindow = nil
	end

	g_keyboard.bindKeyDown("Enter", var_95_9, countWindow)
	g_keyboard.bindKeyDown("Num+Enter", var_95_9, countWindow)
	g_keyboard.bindKeyDown("Escape", var_95_11, countWindow)
	g_keyboard.bindKeyPress("Up", function()
		var_95_7()
		var_95_5:up()
	end, var_95_5)
	g_keyboard.bindKeyPress("Down", function()
		var_95_7()
		var_95_5:down()
	end, var_95_5)
	g_keyboard.bindKeyPress("Right", function()
		var_95_7()
		var_95_5:up()
	end, var_95_5)
	g_keyboard.bindKeyPress("Left", function()
		var_95_7()
		var_95_5:down()
	end, var_95_5)
	g_keyboard.bindKeyPress("PageUp", function()
		var_95_7()
		var_95_5:setValue(var_95_5:getValue() + 10)
	end, var_95_5)
	g_keyboard.bindKeyPress("PageDown", function()
		var_95_7()
		var_95_5:setValue(var_95_5:getValue() - 10)
	end, var_95_5)
	g_keyboard.bindKeyPress("Enter", function()
		var_95_9()
	end, var_95_5)
	g_keyboard.bindKeyPress("Num+Enter", function()
		var_95_9()
	end, var_95_5)

	function var_95_4.onValueChange(arg_108_0, arg_108_1)
		var_95_3:setItemCount(arg_108_1)

		var_95_5.onValueChange = nil

		var_95_5:setValue(arg_108_1)

		var_95_5.onValueChange = var_95_6
	end

	function var_95_4.onClick()
		local var_109_0 = g_window.getMousePosition()

		var_95_7()

		local var_109_1 = var_95_4:getChildById("sliderButton")

		var_95_4:setSliderClick(var_109_1, var_109_1:getPosition())
		var_95_4:setSliderPos(var_109_1, var_109_1:getPosition(), {
			y = 0,
			x = var_109_0.x - var_109_1:getPosition().x
		})
	end

	onEnter = var_95_9
	onEscape = var_95_11
	var_95_8.onClick = var_95_9
	var_95_10.onClick = var_95_11
end

function getRootPanel()
	return gameRootPanel
end

function getCleanBackground()
	return cleanBackground
end

function getMapPanel()
	return gameMapPanel
end

function getRightPanel()
	if gameRightPanels:getChildCount() == 0 then
		addRightPanel()
	end

	return gameRightPanels:getChildByIndex(-1)
end

function getLeftPanel()
	if gameLeftPanels:getChildCount() >= 1 then
		return gameLeftPanels:getChildByIndex(-1)
	end

	return getRightPanel()
end

function getContainerPanel()
	local var_115_0 = g_settings.getNumber("containerPanel")

	if var_115_0 >= 5 then
		var_115_0 = var_115_0 - 4

		return gameRightPanels:getChildByIndex(math.min(var_115_0, gameRightPanels:getChildCount()))
	end

	if gameLeftPanels:getChildCount() == 0 then
		return getRightPanel()
	end

	return gameLeftPanels:getChildByIndex(math.min(var_115_0, gameLeftPanels:getChildCount()))
end

function addRightPanel()
	setRightHorizontalWidth()

	if gameRightPanels:getChildCount() >= 4 then
		return
	end

	local var_116_0 = g_ui.createWidget("GameSidePanel")

	var_116_0:setId("rightPanel" .. gameRightPanels:getChildCount() + 1)

	var_116_0.onClick = toggleInternalFocus

	gameRightPanels:insertChild(1, var_116_0)
	setRightHorizontalWidth()
	g_settings.set("rightPanels", gameRightPanels:getChildCount())
	scheduleEvent(function()
		modules.game_actionbar.updateVisibleWidgets()
	end, 10)
end

function addLeftPanel()
	setLeftHorizontalWidth()

	if gameLeftPanels:getChildCount() >= 4 then
		return
	end

	local var_118_0 = g_ui.createWidget("GameSidePanel")

	var_118_0:setId("leftPanel" .. gameLeftPanels:getChildCount() + 1)

	var_118_0.onClick = toggleInternalFocus

	gameLeftPanels:addChild(var_118_0)
	setLeftHorizontalWidth()
	g_settings.set("leftPanels", gameLeftPanels:getChildCount() + 1)
	scheduleEvent(function()
		modules.game_actionbar.updateVisibleWidgets()
	end, 10)
end

function removeRightPanel()
	removePanel("right")
end

function removeLeftPanel()
	removePanel("left")
end

function toggleInternalFocus()
	for iter_122_0, iter_122_1 in pairs(focusReason) do
		if iter_122_0 == "bosscooldown" then
			modules.game_analyser.toggleBossCDFocus(false)
		elseif iter_122_0 == "npctrade" then
			modules.game_npctrade.toggleNPCFocus(false)
		elseif iter_122_0 == "searchlocker" then
			modules.game_search_locker.toggleSearchFocus(false)
		end
	end
end

function isInternalLocked()
	if not focusReason or table.empty(focusReason) then
		return false
	end

	return true
end

function focusMap()
	getRootPanel():recursiveFocus(2)
	m_console.getConsole():focus()
end

function toggleFocus(arg_125_0, arg_125_1)
	arg_125_1 = arg_125_1 or ""

	if not arg_125_0 then
		getBottomPanel():focus()

		arg_125_1 = arg_125_1 or ""
		focusReason[arg_125_1] = nil
	else
		focusReason[arg_125_1] = true
	end

	if not arg_125_0 and #focusReason ~= 0 then
		return
	end

	gameRightPanels:setFocusable(arg_125_0)
	gameLeftPanels:setFocusable(arg_125_0)
end

function isPanelFocused()
	return gameRightPanels:isFocused() or gameLeftPanels:isFocused()
end

function getBottomPanel()
	return gameBottomPanel
end

function getBottomActionPanel()
	return gameBottomActionPanel
end

function getBottomCooldownPanel()
	return gameBottomCooldownPanel
end

function getLeftActionPanel()
	return gameLeftActionPanel
end

function getRightActionPanel()
	return gameRightActionPanel
end

function getBottomLockPanel()
	return gameBottomLockPanel
end

function getRightLockPanel()
	return gameRightLockPanel
end

function getLeftLockPanel()
	return gameLeftLockPanel
end

function getTopBar()
	return gameTopBar
end

function getLeftBar()
	return gameLeftBar
end

function getRightBar()
	return gameRightBar
end

function updateTopBar(arg_138_0)
	if arg_138_0 == "bottom" then
		gameTopBar:setParent(gameBottomActionPanel)
		gameMapPanel:addAnchor(AnchorLeft, "gameLeftActionPanel", AnchorRight)
		gameMapPanel:addAnchor(AnchorRight, "gameRightActionPanel", AnchorLeft)
		gameMapPanel:addAnchor(AnchorBottom, "bottomSplitter", AnchorTop)
		gameMapPanel:addAnchor(AnchorTop, "parent", AnchorTop)
		gameLeftActionPanel:addAnchor(AnchorTop, "parent", AnchorTop)
		gameRightActionPanel:addAnchor(AnchorTop, "parent", AnchorTop)
		gameLeftActionPanel:setPaddingTop(54)
		gameRightActionPanel:setPaddingTop(54)
	elseif arg_138_0 == "top" then
		gameTopBar:setParent(gameRootPanel)
		gameTopBar:addAnchor(AnchorTop, "parent", AnchorTop)
		gameTopBar:addAnchor(AnchorLeft, "gameBottomActionPanel", AnchorLeft)
		gameTopBar:addAnchor(AnchorRight, "gameBottomActionPanel", AnchorRight)
		gameRootPanel:moveChildToIndex(gameTopBar, 1)
		gameMapPanel:addAnchor(AnchorLeft, "gameLeftActionPanel", AnchorRight)
		gameMapPanel:addAnchor(AnchorRight, "gameRightActionPanel", AnchorLeft)
		gameMapPanel:addAnchor(AnchorBottom, "bottomSplitter", AnchorTop)
		gameMapPanel:addAnchor(AnchorTop, "gameTopBar", AnchorBottom)
		gameLeftActionPanel:setPaddingTop(1)
		gameRightActionPanel:setPaddingTop(1)
		gameLeftActionPanel:addAnchor(AnchorTop, "gameTopBar", AnchorBottom)
		gameRightActionPanel:addAnchor(AnchorTop, "gameTopBar", AnchorBottom)
	elseif arg_138_0 == "left" or arg_138_0 == "right" then
		gameLeftActionPanel:addAnchor(AnchorTop, "parent", AnchorTop)
		gameRightActionPanel:addAnchor(AnchorTop, "parent", AnchorTop)
		gameLeftActionPanel:setPaddingTop(54)
		gameRightActionPanel:setPaddingTop(54)
		gameMapPanel:addAnchor(AnchorBottom, "bottomSplitter", AnchorTop)
	end

	gameMapPanel:setMarginBottom(0)
end

function refreshViewMode()
	local var_139_0 = g_settings.getBoolean("classicView") and not g_app.isMobile()
	local var_139_1 = g_settings.getNumber("rightPanels") - gameRightPanels:getChildCount()
	local var_139_2 = g_settings.getNumber("leftPanels") - gameLeftPanels:getChildCount()

	while var_139_1 ~= 0 do
		if var_139_1 > 0 then
			addRightPanel()

			var_139_1 = var_139_1 - 1
		else
			removeRightPanel()

			var_139_1 = var_139_1 + 1
		end
	end

	while var_139_2 ~= 0 do
		if var_139_2 > 0 then
			addLeftPanel()

			var_139_2 = var_139_2 - 1
		else
			removeLeftPanel()

			var_139_2 = var_139_2 + 1
		end
	end

	if not g_game.isOnline() then
		return
	end

	if not g_app.isMobile() then
		local var_139_3 = (g_settings.getNumber("rightPanels") + g_settings.getNumber("leftPanels") - 1) * 200 + 200
		local var_139_4 = math.max(var_139_3, 800)

		g_window.setMinimumSize({
			height = 600,
			width = var_139_4
		})

		if var_139_4 > g_window.getWidth() then
			local var_139_5 = g_window.getPosition()
			local var_139_6 = {
				width = var_139_4,
				height = g_window.getHeight()
			}

			g_window.resize(var_139_6)
			g_window.move(var_139_5)
		end
	end

	for iter_139_0 = 1, gameRightPanels:getChildCount() + gameLeftPanels:getChildCount() do
		local var_139_7

		if iter_139_0 > gameRightPanels:getChildCount() then
			var_139_7 = gameLeftPanels:getChildByIndex(iter_139_0 - gameRightPanels:getChildCount())
		else
			var_139_7 = gameRightPanels:getChildByIndex(iter_139_0)
		end

		if var_139_0 then
			var_139_7:setImageColor("white")
		else
			var_139_7:setImageColor("alpha")
		end
	end

	panel = gameRightPanels:getChildByIndex(gameRightPanels:getChildCount())

	if panel then
		panel:setMarginRight(0)
	end

	if var_139_0 then
		gameRightPanels:setMarginTop(0)
		gameLeftPanels:setMarginTop(0)
		gameMapPanel:setMarginLeft(0)
		gameMapPanel:setMarginRight(0)
		gameMapPanel:setMarginTop(0)
	end

	gameMapPanel:setVisibleDimension({
		width = 15,
		height = 11
	})

	if var_139_0 then
		g_game.changeMapAwareRange(19, 15)
		gameMapPanel:addAnchor(AnchorLeft, "gameLeftActionPanel", AnchorRight)
		gameMapPanel:addAnchor(AnchorRight, "gameRightActionPanel", AnchorLeft)
		gameMapPanel:addAnchor(AnchorBottom, "gameBottomActionPanel", AnchorTop)
		gameMapPanel:addAnchor(AnchorBottom, "gameBottomCooldownPanel", AnchorTop)
		gameMapPanel:addAnchor(AnchorTop, "gameTopBar", AnchorBottom)
		gameMapPanel:setKeepAspectRatio(true)
		gameMapPanel:setLimitVisibleRange(false)
		gameMapPanel:setZoom(11)
		gameMapPanel:setOn(false)
		modules.client_topmenu.getTopMenu():setImageColor("white")

		if modules.game_console then
			modules.game_console.switchMode(false)
		end
	else
		g_game.changeMapAwareRange(31, 21)
		gameMapPanel:fill("parent")
		gameMapPanel:setKeepAspectRatio(false)
		gameMapPanel:setLimitVisibleRange(false)
		gameMapPanel:setOn(true)

		if g_app.isMobile() then
			gameMapPanel:setZoom(9)
			g_game.changeMapAwareRange(22, 18)
		else
			gameMapPanel:setZoom(15)
		end

		modules.client_topmenu.getTopMenu():setImageColor("#ffffff66")

		if g_app.isMobile() then
			gameMapPanel:setMarginTop(-32)
			-- o splitter inferior guarda os 200px do console do desktop; no mobile o
			-- console fica oculto (gameBottomPanel com altura 0) e o mapa parava 170px
			-- acima da action bar (faixa preta). Encostar o splitter no rodape.
			bottomSplitter:setMarginBottom(0)
		end

		if modules.game_console then
			modules.game_console.switchMode(true)
		end
	end

	if g_settings.getBoolean("cacheMap") then
		g_game.enableFeature(GameBiggerMapCache)
	end

	updateSize()
end

function limitZoom()
	limitedZoom = true
end

function updateSize()
	if g_app.isMobile() then
		return
	end

	local var_141_0 = g_settings.getBoolean("classicView")
	local var_141_1 = gameMapPanel:getHeight()
	local var_141_2 = gameMapPanel:getWidth()

	if not var_141_0 then
		local var_141_3 = gameRootPanel:getHeight()
		local var_141_4 = gameRootPanel:getWidth()
		local var_141_5 = gameMapPanel:getVisibleDimension()
		local var_141_6 = gameMapPanel:getZoom()
		local var_141_7 = g_map.getAwareRange()
		local var_141_8 = var_141_5.height
		local var_141_9 = var_141_5.width
		local var_141_10 = var_141_3 / var_141_8
		local var_141_11 = var_141_10 * (var_141_7.width + 1)

		if g_game.getFeature(GameChangeMapAwareRange) and g_game.getFeature(GameNewWalking) then
			var_141_11 = var_141_10 * (var_141_7.width - 1)
		end

		gameMapPanel:setMarginTop(-var_141_10)

		if modules.game_stats then
			modules.game_stats.ui:setMarginTop(var_141_10)
		end

		if g_settings.getBoolean("cacheMap") then
			gameMapPanel:setMarginLeft(0)
			gameMapPanel:setMarginRight(0)
		else
			local var_141_12 = math.max(0, math.floor((var_141_4 - var_141_11) / 2))

			gameMapPanel:setMarginLeft(var_141_12)
			gameMapPanel:setMarginRight(var_141_12)
		end
	elseif modules.game_stats then
		modules.game_stats.ui:setMarginTop(0)
	end

	gameMapPanel:setWidth(var_141_2)
	gameMapPanel:setHeight(var_141_1)
	gameMapPanel:setMarginBottom(0)
end

function setupLeftActions()
	if not g_app.isMobile() then
		return
	end

	for iter_142_0, iter_142_1 in ipairs(gameLeftActions:getChildren()) do
		iter_142_1.image:setChecked(false)

		iter_142_1.lastClicked = 0

		function iter_142_1.onClick()
			if iter_142_1.image:isChecked() then
				iter_142_1.image:setChecked(false)

				if iter_142_1.doubleClickAction and iter_142_1.lastClicked + 200 > g_clock.millis() then
					iter_142_1.doubleClickAction()
				end

				return
			end

			resetLeftActions()
			iter_142_1.image:setChecked(true)

			iter_142_1.lastClicked = g_clock.millis()
		end
	end

	if gameLeftActions.use then
		function gameLeftActions.use.doubleClickAction()
			local var_144_0 = g_game.getLocalPlayer()
			local var_144_1 = var_144_0:getDirection()
			local var_144_2 = var_144_0:getPrewalkingPosition(true)

			if var_144_1 == North then
				var_144_2.y = var_144_2.y - 1
			elseif var_144_1 == East then
				var_144_2.x = var_144_2.x + 1
			elseif var_144_1 == South then
				var_144_2.y = var_144_2.y + 1
			elseif var_144_1 == West then
				var_144_2.x = var_144_2.x - 1
			end

			local var_144_3 = g_map.getTile(var_144_2)

			if not var_144_3 then
				return
			end

			local var_144_4 = var_144_3:getTopUseThing()

			if var_144_4 then
				g_game.use(var_144_4)
			end
		end
	end

	if gameLeftActions.attack then
		function gameLeftActions.attack.doubleClickAction()
			local var_145_0 = modules.game_battle.battlePanel
			local var_145_1 = g_game.getAttackingCreature()
			local var_145_2 = var_145_0:getFirstChild()

			if var_145_2 and (not var_145_2.creature or not var_145_2:isOn()) then
				var_145_2 = nil
			end

			if var_145_2 then
				g_game.attack(var_145_2.creature)

				modules.game_helper.helperConfig.currentLockedTargetId = var_145_2.creature:getId()
			else
				modules.game_helper.helperConfig.currentLockedTargetId = 0

				g_game.attack(nil)
			end
		end
	end

	if gameLeftActions.follow then
		function gameLeftActions.follow.doubleClickAction()
			local var_146_0 = modules.game_battle.battlePanel
			local var_146_1 = g_game.getAttackingCreature()
			local var_146_2 = var_146_0:getFirstChild()

			if var_146_2 and (not var_146_2.creature or not var_146_2:isOn()) then
				var_146_2 = nil
			end

			if var_146_2 then
				g_game.follow(var_146_2.creature)
			else
				g_game.follow(nil)
			end
		end
	end

	if gameLeftActions.look then
		function gameLeftActions.look.doubleClickAction()
			local var_147_0 = modules.game_battle.battlePanel
			local var_147_1 = g_game.getAttackingCreature()
			local var_147_2 = var_147_0:getFirstChild()

			if var_147_2 and (not var_147_2.creature or var_147_2:isHidden()) then
				var_147_2 = nil
			end

			if var_147_2 then
				g_game.look(var_147_2.creature)
			end
		end
	end

	-- ATTACK abre o Helper (pedido do Felipe: tocar no bicho ja' ataca, o modo era
	-- inutil). Icone e nome ficam; o toque abre/fecha a janela em vez de virar modo.
	if gameLeftActions.attack then
		function gameLeftActions.attack.onClick()
			gameLeftActions.attack.image:setChecked(false)

			if modules.game_helper and modules.game_helper.toggle then
				modules.game_helper.toggle()
			end
		end
	end

	if not gameLeftActions.chat then
		return
	end

	function gameLeftActions.chat.onClick()
		local opening = gameBottomPanel:getHeight() <= 5

		gameBottomPanel:setHeight(opening and 110 or 0)
		gameLeftActions.chat.image:setChecked(opening)

		-- o console em si fica oculto no celular (game_console.init); sem isto a
		-- faixa abria vazia
		if modules.game_console and modules.game_console.setConsoleVisible then
			modules.game_console.setConsoleVisible(opening)
		end
	end
end

function resetLeftActions()
	for iter_149_0, iter_149_1 in ipairs(gameLeftActions:getChildren()) do
		iter_149_1.image:setChecked(false)

		iter_149_1.lastClicked = 0
	end
end

function getLeftAction()
	for iter_150_0, iter_150_1 in ipairs(gameLeftActions:getChildren()) do
		if iter_150_1.image:isChecked() then
			return iter_150_1:getId()
		end
	end

	return ""
end

function isChatVisible()
	return gameBottomPanel:getHeight() >= 5
end

function creatureHealthPercentChange(arg_152_0, arg_152_1)
	if arg_152_1 > 94 then
		arg_152_0:setInformationColor("#00C000FF")
	elseif arg_152_1 > 59 then
		arg_152_0:setInformationColor("#60c060FF")
	elseif arg_152_1 > 29 then
		arg_152_0:setInformationColor("#c0c000FF")
	elseif arg_152_1 > 9 then
		arg_152_0:setInformationColor("#c03030FF")
	elseif arg_152_1 > 3 then
		arg_152_0:setInformationColor("#c00000FF")
	else
		arg_152_0:setInformationColor("#600000FF")
	end
end

function canUpdateWindowMargin(arg_153_0, arg_153_1)
	return math.max(math.min(arg_153_1, arg_153_0:getParent():getHeight() - 150), 155)
end

function showRightHorizontalPanel(arg_154_0)
	horizontalRightPanel:setHeight(arg_154_0 and 200 or 0)
	setRightHorizontalWidth()

	if not arg_154_0 then
		local var_154_0 = horizontalRightPanel:getChildren()

		for iter_154_0, iter_154_1 in pairs(var_154_0) do
			moveToOtherPanel(iter_154_1)
		end
	end
end

function showLeftHorizontalPanel(arg_155_0)
	if gameLeftPanels:getChildCount() < 1 and arg_155_0 then
		g_settings.set("leftPanels", 1)
		refreshViewMode()
	end

	horizontalLeftPanel:setHeight(arg_155_0 and 200 or 0)

	if not arg_155_0 then
		local var_155_0 = horizontalLeftPanel:getChildren()

		for iter_155_0, iter_155_1 in pairs(var_155_0) do
			moveToOtherPanel(iter_155_1)
		end
	end
end

function moveToOtherPanel(arg_156_0)
	local var_156_0 = g_window.getMousePosition()

	if m_interface.getLeftPanel():isVisible() then
		if m_interface.getRootPanel():getWidth() / 2 < var_156_0.x then
			addEvent(function()
				arg_156_0:setParent(m_interface.getRightPanel())
			end)
		else
			addEvent(function()
				arg_156_0:setParent(m_interface.getLeftPanel())
			end)
		end
	else
		addEvent(function()
			arg_156_0:setParent(m_interface.getRightPanel())
		end)
	end
end

function setLeftHorizontalWidth()
	horizontalLeftPanel:setWidth(gameLeftPanels:getChildCount() * 178)

	if horizontalLeftPanel:getWidth() == 0 then
		local var_160_0 = horizontalLeftPanel:getChildren()

		for iter_160_0, iter_160_1 in pairs(var_160_0) do
			moveToOtherPanel(iter_160_1)
		end
	end
end

function setRightHorizontalWidth()
	horizontalRightPanel:setWidth(gameRightPanels:getChildCount() * 178)

	if horizontalRightPanel:getWidth() == 0 then
		local var_161_0 = horizontalRightPanel:getChildren()

		for iter_161_0, iter_161_1 in pairs(var_161_0) do
			moveToOtherPanel(iter_161_1)
		end
	end
end

function checkHorizontalPanel(arg_162_0)
	local var_162_0 = 0
	local var_162_1 = arg_162_0:getHeight() + 10
	local var_162_2 = {}
	local var_162_3 = arg_162_0:getChildren()

	for iter_162_0, iter_162_1 in pairs(var_162_3) do
		var_162_0 = var_162_0 + iter_162_1:getHeight()

		if var_162_1 < var_162_0 then
			table.insert(var_162_2, iter_162_1)
		end
	end

	for iter_162_2, iter_162_3 in pairs(var_162_2) do
		moveToOtherPanel(iter_162_3)
	end
end

function onLoadHorizontalPanels(arg_163_0, arg_163_1)
	if arg_163_0 and arg_163_0.contentHeight then
		horizontalLeftPanel:setHeight(arg_163_0.contentHeight)
	end

	if arg_163_1 and arg_163_1.contentHeight then
		horizontalRightPanel:setHeight(arg_163_1.contentHeight)
	end
end

function onPlayerLoad(arg_164_0)
	if not arg_164_0.leftSidebarCount then
		for iter_164_0 = 1, gameLeftPanels:getChildCount() do
			removeLeftPanel()
		end

		arg_164_0.leftSidebarCount = 0
	end

	if not arg_164_0.openWidgetsOrderPerSidebar then
		return
	end

	local var_164_0 = arg_164_0.leftSidebarCount
	local var_164_1 = #arg_164_0.openWidgetsOrderPerSidebar - var_164_0
	local var_164_2 = {
		"container",
		"inventoryWindow",
		"mainButtons",
		"healthInfo"
	}

	if var_164_0 <= gameLeftPanels:getChildCount() then
		for iter_164_1 = 1, gameLeftPanels:getChildCount() do
			removeLeftPanel()
		end
	end

	g_settings.set("rightPanels", var_164_1)
	g_settings.set("leftPanels", var_164_0)
	refreshViewMode()
	addEvent(function()
		for iter_165_0 = 1, var_164_1 do
			local var_165_0 = gameRightPanels:getChildByIndex(iter_165_0)

			if var_165_0 then
				for iter_165_1, iter_165_2 in pairs(var_165_0:getChildren()) do
					if iter_165_2:isVisible() and not string.containsTable(iter_165_2:getId(), var_164_2) then
						iter_165_2:close()
					end
				end

				for iter_165_3, iter_165_4 in ipairs(arg_164_0.openWidgetsOrderPerSidebar[iter_165_0]) do
					_moveChildren(var_165_0, iter_165_4, iter_165_3)
				end
			end
		end

		for iter_165_5 = 1, var_164_0 do
			local var_165_1 = gameLeftPanels:getChildByIndex(iter_165_5)

			if var_165_1 then
				for iter_165_6, iter_165_7 in pairs(var_165_1:getChildren()) do
					if iter_165_7:isVisible() and not string.containsTable(iter_165_7:getId(), var_164_2) then
						iter_165_7:close()
					end
				end

				for iter_165_8, iter_165_9 in ipairs(arg_164_0.openWidgetsOrderPerSidebar[iter_165_5 + var_164_1]) do
					_moveChildren(var_165_1, iter_165_9, iter_165_8)
				end
			end
		end

		if arg_164_0.openWidgetsHorizontalRight then
			for iter_165_10, iter_165_11 in pairs(horizontalRightPanel:getChildren()) do
				if iter_165_11:isVisible() and not string.containsTable(iter_165_11:getId(), var_164_2) then
					iter_165_11:close()
				end
			end

			for iter_165_12, iter_165_13 in ipairs(arg_164_0.openWidgetsHorizontalRight) do
				if iter_165_13.type == "container" then
					modules.game_containers.move(iter_165_13.instance, horizontalRightPanel, iter_165_13.height, iter_165_12)
				elseif iter_165_13.type == "analyticsSelector" then
					modules.game_analyser.moveAnalyser(horizontalRightPanel, iter_165_13.height)
				elseif table.contains({
					"bossCooldowns",
					"damageInputAnalyser",
					"lootTracker",
					"huntingSessionAnalyser",
					"impactAnalyser",
					"lootAnalyser",
					"partyHuntAnalyser",
					"wasteAnalyser",
					"xpAnalyser",
					"miscAnalyzer"
				}, iter_165_13.type) then
					modules.game_analyser.moveChildAnalyser(iter_165_13.type, horizontalRightPanel, iter_165_13.height)
				elseif table.contains({
					"bestiaryTracker",
					"bosstiaryTracker",
					"imbuementTracker",
					"battlepassTracker"
				}, iter_165_13.type) then
					modules.game_trackers.moveTracker(iter_165_13.type, horizontalRightPanel, iter_165_13.height, iter_165_12)
				elseif iter_165_13.type == "battleList" then
					modules.game_battle.moveBattle(iter_165_13.instance, horizontalRightPanel, iter_165_13.height, iter_165_13.minimized)
				elseif iter_165_13.type == "prey" then
					modules.game_prey.move(horizontalRightPanel, iter_165_13.height, iter_165_12)
				elseif iter_165_13.type == "questTracker" then
					modules.game_questlog.move(horizontalRightPanel, iter_165_13.height, iter_165_12)
				elseif iter_165_13.type == "skills" then
					modules.game_skills.move(horizontalRightPanel, iter_165_13.height, iter_165_12)
				elseif iter_165_13.type == "unjustifiedPoints" then
					modules.game_unjustifiedpoints.move(horizontalRightPanel, iter_165_13.height, iter_165_12)
				elseif iter_165_13.type == "vip" then
					modules.game_viplist.move(horizontalRightPanel, iter_165_13.height, iter_165_12)
				elseif iter_165_13.type == "miniMap" then
					modules.game_minimap.move(horizontalRightPanel, iter_165_13.height, iter_165_12)
				elseif iter_165_13.type == "healthInfo" then
					modules.game_healthinfo.move(horizontalRightPanel, iter_165_12)
				elseif iter_165_13.type == "inventoryWindow" then
					modules.game_inventory.move(horizontalRightPanel, iter_165_12)
				elseif iter_165_13.type == "mainButtons" then
					modules.game_sidebuttons.move(horizontalRightPanel, iter_165_12)
				elseif iter_165_13.type == "partyList" then
					modules.game_party_list.move(horizontalRightPanel, iter_165_13.height, iter_165_13.minimized)
				elseif iter_165_13.type == "spellList" then
					modules.game_spells.move(horizontalRightPanel, iter_165_13.height)
				elseif iter_165_13.type == "helper" then
					modules.game_helper.move(horizontalRightPanel, iter_165_13.height, iter_165_12)
				end
			end
		end

		if arg_164_0.openWidgetsHorizontalLeft then
			for iter_165_14, iter_165_15 in pairs(horizontalLeftPanel:getChildren()) do
				if iter_165_15:isVisible() and not string.containsTable(iter_165_15:getId(), var_164_2) then
					iter_165_15:close()
				end
			end

			for iter_165_16, iter_165_17 in ipairs(arg_164_0.openWidgetsHorizontalLeft) do
				if iter_165_17.type == "container" then
					modules.game_containers.move(iter_165_17.instance, horizontalLeftPanel, iter_165_17.heigh, iter_165_16)
				elseif iter_165_17.type == "analyticsSelector" then
					modules.game_analyser.moveAnalyser(horizontalLeftPanel, iter_165_17.height)
				elseif table.contains({
					"bossCooldowns",
					"damageInputAnalyser",
					"lootTracker",
					"huntingSessionAnalyser",
					"impactAnalyser",
					"lootAnalyser",
					"partyHuntAnalyser",
					"wasteAnalyser",
					"xpAnalyser"
				}, iter_165_17.type) then
					modules.game_analyser.moveChildAnalyser(iter_165_17.type, horizontalLeftPanel, iter_165_17.height)
				elseif table.contains({
					"bestiaryTracker",
					"bosstiaryTracker",
					"imbuementTracker",
					"battlepassTracker"
				}, iter_165_17.type) then
					modules.game_trackers.moveTracker(iter_165_17.type, horizontalLeftPanel, iter_165_17.height, iter_165_16)
				elseif iter_165_17.type == "battleList" then
					modules.game_battle.moveBattle(iter_165_17.instance, horizontalLeftPanel, iter_165_17.height, iter_165_17.minimized)
				elseif iter_165_17.type == "prey" then
					modules.game_prey.move(horizontalLeftPanel, iter_165_17.height, iter_165_16)
				elseif iter_165_17.type == "questTracker" then
					modules.game_questlog.move(horizontalLeftPanel, iter_165_17.height, iter_165_16)
				elseif iter_165_17.type == "skills" then
					modules.game_skills.move(horizontalLeftPanel, iter_165_17.height, iter_165_16)
				elseif iter_165_17.type == "unjustifiedPoints" then
					modules.game_unjustifiedpoints.move(horizontalLeftPanel, iter_165_17.height, iter_165_16)
				elseif iter_165_17.type == "vip" then
					modules.game_viplist.move(horizontalLeftPanel, iter_165_17.height, iter_165_16)
				elseif iter_165_17.type == "miniMap" then
					modules.game_minimap.move(horizontalLeftPanel, iter_165_17.height, iter_165_16)
				elseif iter_165_17.type == "healthInfo" then
					modules.game_healthinfo.move(horizontalLeftPanel, iter_165_16)
				elseif iter_165_17.type == "inventoryWindow" then
					modules.game_inventory.move(horizontalLeftPanel, iter_165_16)
				elseif iter_165_17.type == "mainButtons" then
					modules.game_sidebuttons.move(horizontalLeftPanel, iter_165_16)
				elseif iter_165_17.type == "partyList" then
					modules.game_party_list.move(horizontalLeftPanel, iter_165_17.height, iter_165_17.minimized)
				elseif iter_165_17.type == "spellList" then
					modules.game_spells.move(horizontalLeftPanel, iter_165_17.height)
				elseif iter_165_17.type == "helper" then
					modules.game_helper.move(horizontalLeftPanel, iter_165_17.height, iter_165_16)
				end
			end
		end
	end)
end

function onPlayerUnload()
	if interfaceSaved then
		return
	end

	g_logger.info("Saving opened widgets...")

	local var_166_0 = {
		leftSidebarCount = gameLeftPanels:getChildCount(),
		openWidgetsOrderPerSidebar = {},
		openWidgetsHorizontalRight = {},
		openWidgetsHorizontalLeft = {}
	}
	local var_166_1 = gameRightPanels:getChildCount()

	for iter_166_0 = 1, var_166_1 do
		var_166_0.openWidgetsOrderPerSidebar[#var_166_0.openWidgetsOrderPerSidebar + 1] = {}

		for iter_166_1, iter_166_2 in pairs(gameRightPanels:getChildByIndex(iter_166_0):getChildren()) do
			if iter_166_2:getType() and (iter_166_2:isOpened() or iter_166_2:getType() == "miniMap") then
				local var_166_2 = {
					type = iter_166_2:getType()
				}

				if iter_166_2.instance then
					var_166_2.instance = iter_166_2.instance
				end

				var_166_2.minimized = iter_166_2.minimized

				if iter_166_2:getType() == "inventoryWindow" or iter_166_2:getType() == "mainButtonsWindow" then
					var_166_2.minimized = iter_166_2.minimized or false
				end

				if iter_166_2.minimized then
					var_166_2.height = iter_166_2.maximizedHeight
				else
					var_166_2.height = iter_166_2:getHeight()
				end

				if iter_166_2:isLocked() then
					var_166_2.locked = iter_166_2:isLocked()
				end

				table.insert(var_166_0.openWidgetsOrderPerSidebar[#var_166_0.openWidgetsOrderPerSidebar], var_166_2)
			end
		end
	end

	for iter_166_3 = 1, var_166_0.leftSidebarCount do
		var_166_0.openWidgetsOrderPerSidebar[#var_166_0.openWidgetsOrderPerSidebar + 1] = {}

		for iter_166_4, iter_166_5 in pairs(gameLeftPanels:getChildByIndex(iter_166_3):getChildren()) do
			if iter_166_5:getType() and (iter_166_5:isOpened() or iter_166_5:getType() == "miniMap") then
				local var_166_3 = {
					type = iter_166_5:getType()
				}

				if iter_166_5.instance then
					var_166_3.instance = iter_166_5.instance
				end

				var_166_3.minimized = iter_166_5.minimized

				if iter_166_5:getType() == "inventoryWindow" or iter_166_5:getType() == "mainButtonsWindow" then
					var_166_3.minimized = iter_166_5.minimized or false
				end

				if iter_166_5.minimized then
					var_166_3.height = iter_166_5.maximizedHeight
				else
					var_166_3.height = iter_166_5:getHeight()
				end

				if iter_166_5:isLocked() then
					var_166_3.locked = iter_166_5:isLocked()
				end

				table.insert(var_166_0.openWidgetsOrderPerSidebar[#var_166_0.openWidgetsOrderPerSidebar], var_166_3)
			end
		end
	end

	for iter_166_6, iter_166_7 in pairs(horizontalRightPanel:getChildren()) do
		if iter_166_7:getType() and iter_166_7.isOpen then
			local var_166_4 = {
				type = iter_166_7:getType()
			}

			if iter_166_7.instance then
				var_166_4.instance = iter_166_7.instance
			end

			var_166_4.minimized = iter_166_7.minimized

			if iter_166_7:getType() == "inventoryWindow" or iter_166_7:getType() == "mainButtonsWindow" then
				var_166_4.minimized = iter_166_7.minimized or false
			end

			if iter_166_7.minimized then
				var_166_4.height = iter_166_7.maximizedHeight
			else
				var_166_4.height = iter_166_7:getHeight()
			end

			if iter_166_7:isLocked() then
				var_166_4.locked = iter_166_7:isLocked()
			end

			table.insert(var_166_0.openWidgetsHorizontalRight, var_166_4)
		end
	end

	for iter_166_8, iter_166_9 in pairs(horizontalLeftPanel:getChildren()) do
		if iter_166_9:getType() and iter_166_9.isOpen then
			local var_166_5 = {
				type = iter_166_9:getType()
			}

			if iter_166_9.instance then
				var_166_5.instance = iter_166_9.instance
			end

			var_166_5.minimized = iter_166_9.minimized

			if iter_166_9:getType() == "inventoryWindow" or iter_166_9:getType() == "mainButtonsWindow" then
				var_166_5.minimized = iter_166_9.minimized or false
			end

			if iter_166_9.minimized then
				var_166_5.height = iter_166_9.maximizedHeight
			else
				var_166_5.height = iter_166_9:getHeight()
			end

			if iter_166_9:isLocked() then
				var_166_5.locked = iter_166_9:isLocked()
			end

			table.insert(var_166_0.openWidgetsHorizontalLeft, var_166_5)
		end
	end

	modules.game_sidebars.resetConfigs()
	modules.game_sidebars.registerHorizontalPanels(horizontalLeftPanel:getHeight(), horizontalRightPanel:getHeight())
	modules.game_sidebars.registerSideBarWidgetsManager(var_166_0)
	modules.game_sidebars.saveConfigJson()
end

local var_0_5 = {
	"miniMap",
	"healthInfo",
	"mainButtons"
}

function _moveChildren(arg_167_0, arg_167_1, arg_167_2)
	if not arg_167_1.height then
		arg_167_1.height = 120
	end

	if not arg_167_1.minimized and not table.contains(var_0_5, arg_167_1.type) then
		arg_167_1.minimized = false
	end

	local var_167_0

	if arg_167_1.type == "container" then
		var_167_0 = modules.game_containers.move(arg_167_1.instance, arg_167_0, arg_167_1.height, arg_167_2, arg_167_1.minimized, arg_167_1.locked)
	elseif arg_167_1.type == "analyticsSelector" then
		var_167_0 = modules.game_analyser.moveAnalyser(arg_167_0, arg_167_1.height, arg_167_1.minimized)

		modules.game_sidebuttons.setButtonVisible("analyticsSelectorWidget", true)
	elseif table.contains({
		"bossCooldowns",
		"damageInputAnalyser",
		"lootTracker",
		"huntingSessionAnalyser",
		"impactAnalyser",
		"lootAnalyser",
		"partyHuntAnalyser",
		"wasteAnalyser",
		"xpAnalyser",
		"miscAnalyzer"
	}, arg_167_1.type) then
		var_167_0 = modules.game_analyser.moveChildAnalyser(arg_167_1.type, arg_167_0, arg_167_1.height, arg_167_1.minimized)
	elseif table.contains({
		"bestiaryTracker",
		"bosstiaryTracker",
		"imbuementTracker",
		"battlepassTracker"
	}, arg_167_1.type) then
		var_167_0 = modules.game_trackers.moveTracker(arg_167_1.type, arg_167_0, arg_167_1.height, arg_167_1.minimized)

		modules.game_sidebuttons.setButtonVisible(arg_167_1.type .. "Widget", true)
	elseif arg_167_1.type == "battleList" then
		var_167_0 = modules.game_battle.moveBattle(arg_167_1.instance, arg_167_0, arg_167_1.height, arg_167_1.minimized)

		modules.game_sidebuttons.setButtonVisible("battleListWidget", true)
	elseif arg_167_1.type == "prey" then
		var_167_0 = modules.game_prey.move(arg_167_0, arg_167_1.height, arg_167_1.minimized)

		modules.game_sidebuttons.setButtonVisible("preyWidget", true)
	elseif arg_167_1.type == "questTracker" then
		var_167_0 = modules.game_questlog.move(arg_167_0, arg_167_1.height, arg_167_2, arg_167_1.minimized)

		modules.game_sidebuttons.setButtonVisible("questTrackerWidget", true)
	elseif arg_167_1.type == "skills" then
		var_167_0 = modules.game_skills.move(arg_167_0, arg_167_1.height, arg_167_2, arg_167_1.minimized)

		modules.game_sidebuttons.setButtonVisible("skillsWidget", true)
	elseif arg_167_1.type == "unjustifiedPoints" then
		var_167_0 = modules.game_unjustifiedpoints.move(arg_167_0, arg_167_1.height, arg_167_2, arg_167_1.minimized)

		modules.game_sidebuttons.setButtonVisible("unjustifiedPoinsWidget", true)
	elseif arg_167_1.type == "vip" then
		var_167_0 = modules.game_viplist.move(arg_167_0, arg_167_1.height, arg_167_1.minimized)

		modules.game_sidebuttons.setButtonVisible("vipWidget", true)
	elseif arg_167_1.type == "miniMap" then
		var_167_0 = modules.game_minimap.move(arg_167_0, arg_167_1.height, arg_167_2)
	elseif arg_167_1.type == "healthInfo" then
		var_167_0 = modules.game_healthinfo.move(arg_167_0, arg_167_2)
	elseif arg_167_1.type == "inventoryWindow" then
		var_167_0 = modules.game_inventory.move(arg_167_0, arg_167_2, arg_167_1.minimized)
	elseif arg_167_1.type == "mainButtons" then
		var_167_0 = modules.game_sidebuttons.move(arg_167_0, arg_167_2, arg_167_1.minimized)
	elseif arg_167_1.type == "partyList" then
		var_167_0 = modules.game_party_list.move(arg_167_0, arg_167_1.height, arg_167_1.minimized)

		modules.game_sidebuttons.setButtonVisible("partyWidget", true)
	elseif arg_167_1.type == "spellList" then
		var_167_0 = modules.game_spells.move(arg_167_0, arg_167_1.height, arg_167_1.minimized)
	elseif arg_167_1.type == "helper" then
		var_167_0 = modules.game_helper.move(arg_167_0, arg_167_1.height, arg_167_2, arg_167_1.minimized, arg_167_1.locked)
	end

	if not var_167_0 then
		return
	end

	if not arg_167_0:hasChild(var_167_0) then
		return
	end

	arg_167_0:moveChildToIndex(var_167_0, math.min(arg_167_2, arg_167_0:getChildCount()))
end

function getSidePanelsCount()
	return gameRightPanels:getChildCount() + gameLeftPanels:getChildCount()
end

function createDarkBackgroundPanel()
	if not backgroundPanel then
		backgroundPanel = g_ui.createWidget("Panel", rootWidget)

		backgroundPanel:setId("blackBackground")
		backgroundPanel:setBackgroundColor("#000000")
		backgroundPanel:setOpacity(0.9)
		backgroundPanel:fill("parent")
	end
end

function removeDarkBackgroundPanel()
	if backgroundPanel then
		backgroundPanel:destroy()
	end
end

function onCinematicView(arg_171_0)
	gameMapPanel:setCinematicView(arg_171_0)

	local var_171_0 = g_app.isMobile() and 9 or 11

	gameMapPanel:setZoom(arg_171_0 and 11.8 or var_171_0)

	if arg_171_0 then
		modules.game_textmessage.clearMessages()
	end
end

function setZoom(arg_172_0)
	gameMapPanel:setZoom(arg_172_0)
end

function onManageMazeTimer(arg_173_0)
	if not arg_173_0 then
		mazeEventPanel:hide()
		removeEvent(mazeTimerEvent)

		mazeTimerEvent = nil

		return
	end

	if mazeTimerEvent then
		removeEvent(mazeTimerEvent)
	end

	mazeEventPanel.timeLeftTimer:setText("00 : 00 . 00")
	mazeEventPanel:show()

	local var_173_0 = g_clock.millis()

	mazeTimerEvent = cycleEvent(function()
		updateMazeTimer(var_173_0)
	end, 100)
end

function updateMazeTimer(arg_175_0)
	local var_175_0 = g_clock.millis() - arg_175_0
	local var_175_1 = math.floor(var_175_0 / 60000)
	local var_175_2 = math.floor(var_175_0 % 60000 / 1000)
	local var_175_3 = math.floor(var_175_0 % 1000 / 10)

	mazeEventPanel.timeLeftTimer:setText(string.format("%02d : %02d . %02d", var_175_1, var_175_2, var_175_3))
end

function doShakeScreen(arg_176_0, arg_176_1, arg_176_2)
	gameMapPanel:shakeScreen(arg_176_0, arg_176_1, arg_176_2)
end

function doTimedShakeScreen(arg_177_0, arg_177_1)
	local var_177_0 = arg_177_0
	local var_177_1 = 1
	local var_177_2 = 100
	local var_177_3 = arg_177_1 / var_177_2

	for iter_177_0 = 0, var_177_3 do
		local var_177_4 = iter_177_0 * var_177_2
		local var_177_5 = var_177_4 / arg_177_1
		local var_177_6 = var_177_0 + (var_177_1 - var_177_0) * var_177_5
		local var_177_7 = math.max(var_177_6, var_177_1)

		scheduleEvent(function()
			m_interface.doShakeScreen(var_177_7, var_177_7, var_177_2)
		end, var_177_4)
	end
end

function scheduleFrostReaperSound()
	if g_sounds == nil then
		return
	end

	local var_179_0 = g_sounds.getChannel(SoundChannels.Earthquake)
	local var_179_1 = g_sounds.getChannel(SoundChannels.Roar)

	if not var_179_0 or not var_179_1 then
		return
	end

	var_179_0:setEnabled(true)
	var_179_1:setEnabled(true)
	var_179_0:enqueue("/data/sounds/earthquake", 1)
	scheduleEvent(function()
		var_179_1:enqueue("/data/sounds/frostreaper_roar", 0)
	end, 6950)
	scheduleEvent(function()
		var_179_0:stop()
		var_179_1:stop(1)
	end, 8000)
	scheduleEvent(function()
		var_179_1:stop(1)
	end, 8300)
end

function onManageEbbFlowTimer(arg_183_0, arg_183_1)
	if not arg_183_0 then
		ebbFlowPanel:hide()
		removeEvent(ebbFlowEvent)

		ebbFlowEvent = nil

		setEbbPanelClosed(false)
		g_effects.cancelFade(ebbFlowPanel)
		g_game.updateAnnounceMargin()

		ebbFlowPanel.timeLeftTimer.fontChanged = false

		return
	end

	if ebbFlowEvent then
		removeEvent(ebbFlowEvent)
	end

	ebbFlowPanel.timeLeftTimer:setFont("textmessageblue-13px_cp1252")
	ebbFlowPanel.timeLeftTimer:setText("00 : 00 . 00")

	ebbFlowEvent = cycleEvent(function()
		arg_183_1 = arg_183_1 - 100

		updateEbbTimer(arg_183_1)
	end, 100)
end

function updateEbbTimer(arg_185_0)
	if arg_185_0 <= 0 then
		ebbFlowPanel.timeLeftTimer:setText("00 : 00 . 00")
		removeEvent(ebbFlowEvent)

		ebbFlowEvent = nil

		setEbbPanelClosed(false)

		ebbFlowPanel.timeLeftTimer.fontChanged = false

		return
	end

	local var_185_0 = math.floor(arg_185_0 / 60000)
	local var_185_1 = math.floor(arg_185_0 % 60000 / 1000)
	local var_185_2 = math.floor(arg_185_0 % 1000 / 10)

	ebbFlowPanel.timeLeftTimer:setText(string.format("%02d : %02d . %02d", var_185_0, var_185_1, var_185_2))

	if var_185_0 == 0 and var_185_1 <= 30 and not ebbFlowPanel.timeLeftTimer.fontChanged then
		ebbFlowPanel.timeLeftTimer:setFont("textmessagered-13px_cp1252")

		ebbFlowPanel.timeLeftTimer.fontChanged = true
	end

	if not ebbFlowPanelClosed and not ebbFlowPanel:isVisible() then
		g_effects.fadeIn(ebbFlowPanel, 1000)
		g_game.updateAnnounceMargin()
	end
end

function setEbbPanelClosed(arg_186_0)
	ebbFlowPanelClosed = arg_186_0
end

function onOpenUrl(arg_187_0)
	g_platform.openUrl(arg_187_0)
end
