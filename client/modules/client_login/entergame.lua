EnterGame = {}

local var_0_0
local var_0_1
local var_0_2
local var_0_3
local var_0_4
local var_0_5
local var_0_6
local var_0_7
local var_0_8
local var_0_9
local var_0_10
local var_0_11
local var_0_12
local var_0_13
local var_0_14
local var_0_15
local var_0_16
local var_0_17 = false
local var_0_18 = ""
local var_0_19
local var_0_20 = 0
local var_0_21 = false

checkFelcaEvent = nil

local var_0_22 = KeyBind:getKeyBind("Misc.", "Change Character")

local function var_0_23(arg_1_0, arg_1_1, arg_1_2, arg_1_3)
	local var_1_0 = 0
	local var_1_1 = 16

	local function var_1_2()
		if not arg_1_0 then
			return
		end

		var_1_0 = var_1_0 + var_1_1

		local var_2_0 = math.min(var_1_0 / arg_1_1, 1)

		arg_1_0:setOpacity(var_2_0)

		if var_2_0 < 1 then
			arg_1_2(scheduleEvent(var_1_2, var_1_1))
		else
			arg_1_2(nil)

			if arg_1_3 then
				arg_1_3()
			end
		end
	end

	var_1_2()
end

local function var_0_24(arg_3_0, arg_3_1, arg_3_2)
	if arg_3_2 then
		return EnterGame.onError(arg_3_1)
	end

	return EnterGame.onLoginError(arg_3_1)
end

local function var_0_25(arg_4_0, arg_4_1)
	G.sessionKey = arg_4_1
end

function getServerInfoByName(arg_5_0)
	if Servers then
		for iter_5_0, iter_5_1 in pairs(Servers) do
			if arg_5_0 == iter_5_1.name then
				return iter_5_1
			end
		end
	end

	return nil
end

local function var_0_26(arg_6_0, arg_6_1, arg_6_2, arg_6_3)
	if var_0_13:isChecked() then
		g_settings.set("account", g_crypt.encrypt(G.account))

		if not (G.gtoken and G.gtoken ~= "" or G.dtoken and G.dtoken ~= "") then
			g_settings.set("password", g_crypt.encrypt(G.password))
		end

		saveCurrentAccount()
	else
		g_settings.remove("account")
		g_settings.remove("password")
	end

	for iter_6_0, iter_6_1 in pairs(arg_6_1) do
		if iter_6_1.previewState and iter_6_1.previewState ~= PreviewState.Default then
			iter_6_1.worldName = iter_6_1.worldName .. ", Preview"
		end
	end

	EnterGame.hideLoadingIndicator()

	if var_0_2 then
		var_0_2:destroy()

		var_0_2 = nil
	end

	CharacterList.create(arg_6_1, arg_6_2, arg_6_3)
	CharacterList.show()
	g_settings.save()
end

local function var_0_27(arg_7_0, arg_7_1)
	return EnterGame.onError(tr("Your client needs updating, try redownloading it."))
end

local function var_0_28(arg_8_0, arg_8_1)
	for iter_8_0, iter_8_1 in ipairs(arg_8_1) do
		g_proxy.addProxy(iter_8_1.host, iter_8_1.port, iter_8_1.priority)
	end
end

local function var_0_29(arg_9_0)
	for iter_9_0, iter_9_1 in pairs(arg_9_0) do
		if iter_9_1 == "1" or iter_9_1 == "true" or iter_9_1 == true then
			g_game.enableFeature(iter_9_0)
		else
			g_game.disableFeature(iter_9_0)
		end
	end
end

local var_0_30 = {}

function getWorldInfo(arg_10_0)
	return var_0_30[arg_10_0]
end

function getCurrentWorld()
	return getWorldInfo(g_game.getWorldId())
end

function EnterGame.setCurrentWorldId(arg_12_0)
	g_game.setWorldId(arg_12_0)
end

function EnterGame.updateOrInsertWorlds(arg_13_0)
	if not arg_13_0 then
		return
	end

	var_0_30[arg_13_0.id] = {
		name = arg_13_0.name,
		port = arg_13_0.externalportunprotected or arg_13_0.externalportprotected or arg_13_0.externaladdress,
		address = arg_13_0.externaladdressunprotected or arg_13_0.externaladdressprotected or arg_13_0.externalport,
		pvptype = arg_13_0.pvptype
	}

	for iter_13_0, iter_13_1 in pairs(G.characters or {}) do
		if iter_13_1.worldId == arg_13_0.id then
			iter_13_1.worldName = arg_13_0.name
			iter_13_1.worldIp = var_0_30[arg_13_0.id].address
			iter_13_1.worldPort = var_0_30[arg_13_0.id].port
			iter_13_1.pvpType = arg_13_0.pvptype
		end
	end
end

local function var_0_31(arg_14_0, arg_14_1)
	if arg_14_0.registercpf then
		local var_14_0 = getSelectedServerInfo()

		if var_14_0 then
			g_platform.openUrl(string.format("%s/webservices/session-login?email=%s&session=%s", var_14_0.googleLogin, string.urlencode(G.account), string.urlencode(arg_14_0.sessionkey)))
			EnterGame.showErrorIndicator(tr("Confirme sua idade para continuar\n\nVocê fará uma verificação rápida de idade por meio do nosso\n\t\t\tsite em parceria com o Gov.\n\nQuando terminar, vamos redirecioná-lo para sua conta."), function()
				EnterGame.show()

				if checkFelcaEvent then
					removeEvent(checkFelcaEvent)

					checkFelcaEvent = nil
				end
			end)

			local var_14_1 = var_14_0.loginLink
			local var_14_2 = {
				type = "check_felca",
				email = G.account
			}

			checkFelcaEvent = addEvent(function()
				HTTP.postJSON(var_14_1, var_14_2, function(arg_17_0, arg_17_1)
					onCheckCPFResult(arg_17_0, arg_17_1, var_14_1, var_14_2)
				end)
			end)

			return
		end
	end

	local var_14_3 = {}
	local var_14_4 = {
		status = 0,
		premDays = 0,
		subStatus = 0
	}

	if table.empty(arg_14_1.characters) then
		return EnterGame.onError("No characters found on this account.")
	end

	if arg_14_0.status ~= "active" then
		var_14_4.status = 1
	end

	if arg_14_0.ispremium then
		var_14_4.subStatus = 1
	end

	if arg_14_0.premiumuntil > g_clock.seconds() then
		var_14_4.subStatus = math.floor((arg_14_0.premiumuntil - g_clock.seconds()) / 86400)
	end

	if arg_14_0.viptime and arg_14_0.viptime > os.time() then
		var_14_4.premDays = math.max(0, math.ceil((arg_14_0.viptime - os.time()) / 86400))
		var_14_4.subStatus = SubscriptionStatus.Premium
	elseif arg_14_0.premiumuntil and arg_14_0.premiumuntil > os.time() then
		-- COMPAT Elysera: o login server do RubinOT manda 'viptime'; o nosso
		-- (fork do opentibiabr) manda ispremium/premiumuntil (epoch = agora +
		-- premdays*86400). Sem este ramo o else abaixo forcava FREE ACCOUNT
		-- na tela de selecao mesmo com premium no banco.
		var_14_4.premDays = math.max(0, math.ceil((arg_14_0.premiumuntil - os.time()) / 86400))
		var_14_4.subStatus = SubscriptionStatus.Premium
	else
		var_14_4.subStatus = SubscriptionStatus.Free
	end

	-- COMPAT Elysera: o login server deles devolve 'version' na sessao; o nosso
	-- (Canary/OTBR) nao -- sem o fallback o protocolo e' montado com versao nil e
	-- o game server recusa a autenticacao
	G.clientVersion = arg_14_0.version or GameInfo.version

	var_0_25(nil, arg_14_0.sessionkey)
	Worlds:loadWorlds(arg_14_1)

	for iter_14_0, iter_14_1 in pairs(arg_14_1.worlds) do
		var_0_30[iter_14_1.id] = {
			name = iter_14_1.name,
			port = iter_14_1.externalportunprotected or iter_14_1.externalportprotected or iter_14_1.externaladdress,
			address = iter_14_1.externaladdressunprotected or iter_14_1.externaladdressprotected or iter_14_1.externalport,
			pvptype = iter_14_1.pvptype
		}
	end

	for iter_14_2, iter_14_3 in pairs(arg_14_1.characters) do
		local var_14_5 = var_0_30[iter_14_3.worldid]

		if var_14_5 then
			table.insert(var_14_3, {
				name = iter_14_3.name,
				worldName = var_14_5.name,
				worldIp = var_14_5.address,
				worldPort = var_14_5.port,
				pvpType = var_14_5.pvptype,
				mainCharacter = iter_14_3.ismaincharacter,
				dailyRewardState = iter_14_3.dailyrewardstate,
				level = iter_14_3.level,
				vocation = iter_14_3.vocation,
				worldId = iter_14_3.worldid,
				arenaaccess = iter_14_3.arenaaccess,
				outfit = {
					type = iter_14_3.outfitid,
					head = iter_14_3.headcolor,
					body = iter_14_3.torsocolor,
					legs = iter_14_3.legscolor,
					feet = iter_14_3.detailcolor,
					addons = iter_14_3.addonsflags
				},
				screens = iter_14_3.screens
			})
			CharacterList.onAccountScreens(iter_14_3.name, iter_14_3.screens or {})
		end
	end

	if g_proxy then
		Proxies:loadProxyConfig(arg_14_1)
	end

	g_game.setCustomProtocolVersion(0)
	g_game.chooseRsa(G.host)
	g_game.setCustomOs(-1)

	if not g_game.getFeature(GameExtendedOpcode) then
		g_game.setCustomOs(5)
	end

	var_0_26(nil, var_14_3, var_14_4, nil)
end

local function var_0_32(arg_18_0, arg_18_1)
	if var_0_20 == 0 then
		return
	end

	EnterGame.hideErrorIndicator()

	var_0_20 = var_0_20 - 1

	if arg_18_1 and var_0_20 > 0 then
		return
	end

	if arg_18_1 then
		return EnterGame.onError(arg_18_1)
	end

	var_0_20 = 0

	if arg_18_0.errorCode == 6 then
		EnterGame.hideLoadingIndicator()

		if var_0_2 then
			var_0_2:destroy()

			var_0_2 = nil
		end

		var_0_2 = g_ui.createWidget("PopupTwoFactor", rootWidget)
		var_0_2:recursiveGetChildById("cancelButton").onClick = function()
			EnterGame.cancelTwoFactor()
		end
		var_0_2:recursiveGetChildById("okButton").onClick = function()
			EnterGame.submitTwoFactor()
		end

		local var_18_0 = var_0_2:recursiveGetChildById("tokenEnter")

		function var_0_2.onFocusChange(arg_21_0, arg_21_1)
			if not arg_21_1 and var_0_2 and var_18_0 then
				scheduleEvent(function()
					if var_0_2 and var_18_0 then
						var_18_0:focus()
					end
				end, 1)
			end
		end

		scheduleEvent(function()
			if var_0_2 and var_18_0 then
				var_18_0:focus()
			end
		end, 100)

		return
	end

	if arg_18_0.error and arg_18_0.error:len() > 0 then
		return EnterGame.onLoginError(arg_18_0.error)
	elseif arg_18_0.errorMessage and arg_18_0.errorCode == 10 then
		local var_18_1 = arg_18_0.errorMessage

		EnterGame.hideWebviewWindow()

		local var_18_2 = EnterGame.showWebviewWindow(var_18_1, function()
			if loadBox then
				loadBox:destroy()

				loadBox = nil
			end

			if var_0_14 then
				removeEvent(var_0_14)

				var_0_14 = nil
			end

			EnterGame.show()
		end)
		local var_18_3 = var_18_1:match("account=(%d+)")
		local var_18_4 = getSelectedServerInfo()

		if var_18_4 then
			local var_18_5 = var_18_4.loginLink
			local var_18_6 = {
				type = "check_captcha",
				account = var_18_3
			}

			var_0_14 = addEvent(function()
				HTTP.postJSON(var_18_5, var_18_6, function(arg_26_0, arg_26_1)
					onCaptchaResult(arg_26_0, arg_26_1, var_18_5, var_18_6)
				end)
			end)
		end

		return var_18_2
	elseif arg_18_0.errorMessage and arg_18_0.errorMessage:len() > 0 then
		return EnterGame.onLoginError(arg_18_0.errorMessage)
	end

	-- Camada 3 da protecao: login OK -> o server entregou a chave do asset-tier.
	-- Monta assets.epk (mods game_* de valor) e carrega os mods adiados no boot,
	-- ANTES de entrar no jogo (eles engancham no onGameStart). Idempotente.
	if mountAssetTier and arg_18_0.assetkey and arg_18_0.assetkey ~= '' then
		mountAssetTier(arg_18_0.assetkey)
	end

	if type(arg_18_0.session) == "table" and type(arg_18_0.playdata) == "table" then
		return var_0_31(arg_18_0.session, arg_18_0.playdata)
	end

	local var_18_7 = arg_18_0.characters
	local var_18_8 = arg_18_0.account
	local var_18_9 = arg_18_0.session
	local var_18_10 = arg_18_0.version
	local var_18_11 = arg_18_0.customProtocol
	local var_18_12 = arg_18_0.features
	local var_18_13 = arg_18_0.settings
	local var_18_14 = arg_18_0.rsa
	local var_18_15 = arg_18_0.proxies
	local var_18_16 = tonumber(var_18_11)

	g_game.setCustomProtocolVersion(var_18_16 and var_18_16 > 0 and var_18_16 or 0)

	if var_18_13 then
		for iter_18_0, iter_18_1 in pairs(var_18_13) do
			m_settings.setOption(iter_18_0, iter_18_1, true)
		end
	end

	G.clientVersion = var_18_10

	g_game.setClientVersion(var_18_10)
	g_game.setStringVersion(GameInfo.strVersion)
	g_game.setProtocolVersion(g_game.getClientProtocolVersion(var_18_10))
	g_game.setCustomOs(-1)

	if var_18_14 then
		g_game.setRsa(var_18_14)
	end

	if var_18_12 then
		var_0_29(var_18_12)
	end

	if var_18_9 and var_18_9:len() > 0 then
		var_0_25(nil, var_18_9)
	end

	if g_proxy then
		g_proxy.clear()

		for iter_18_2, iter_18_3 in ipairs(var_18_15 or {}) do
			g_proxy.addProxy(iter_18_3.host, tonumber(iter_18_3.port), tonumber(iter_18_3.priority))
		end
	end

	var_0_26(nil, var_18_7, var_18_8, nil)
end

function EnterGame.init()
	if USE_NEW_ENERGAME then
		return
	end

	var_0_1 = g_ui.displayUI("entergame")
	var_0_0 = var_0_1:getChildById("enterGame")

	var_0_22:active(gameRootPanel)

	var_0_13 = var_0_0:getChildById("rememberMeBox")
	var_0_15 = var_0_0:getChildById("savedAccountsDropdown")
	var_0_16 = var_0_15:getChildById("savedAccountsList")

	local var_27_0 = g_settings.getNode("screens") or {}

	for iter_27_0, iter_27_1 in pairs(var_27_0) do
		CharacterList.screens[iter_27_0] = {
			0
		}

		for iter_27_2, iter_27_3 in pairs(iter_27_1) do
			local var_27_1 = tonumber(iter_27_2)

			if var_27_1 ~= 0 then
				CharacterList.screens[iter_27_0][#CharacterList.screens[iter_27_0] + 1] = var_27_1

				if iter_27_3 then
					CharacterList.selectedScreenValue[iter_27_0] = var_27_1
				end
			end
		end
	end

	local var_27_2 = g_crypt.decrypt(g_settings.get("account"))
	local var_27_3 = g_crypt.decrypt(g_settings.get("password"))

	if var_27_2 and var_27_2 ~= "" then
		local var_27_4 = getSavedAccounts()
		local var_27_5 = false

		for iter_27_4, iter_27_5 in ipairs(var_27_4) do
			if iter_27_5.email == var_27_2 then
				if var_27_3 and var_27_3 ~= "" then
					var_27_4[iter_27_4].password = g_crypt.encrypt(var_27_3)
				end

				var_27_5 = true

				break
			end
		end

		if not var_27_5 then
			local var_27_6 = {
				email = var_27_2
			}

			if var_27_3 and var_27_3 ~= "" then
				var_27_6.password = g_crypt.encrypt(var_27_3)
			end

			table.insert(var_27_4, var_27_6)
		end

		setSavedAccounts(var_27_4)
	end

	local var_27_7 = var_27_2 or ""
	local var_27_8 = var_27_3 or ""

	var_0_0:getChildById("accountPasswordTextEdit"):setText(var_27_8)

	local var_27_9 = var_0_0:getChildById("accountNameTextEdit")

	var_27_9:setText(var_27_7)
	var_27_9:setCursorPos(#var_27_7)

	emailVisible = not g_settings.getBoolean("emailHidden", false)

	var_27_9:setTextHidden(not emailVisible)

	local var_27_10 = var_0_0:getChildById("toggleEmailVisibility")

	if var_27_10 then
		var_27_10:setOn(emailVisible)
	end

	var_0_13:setChecked(#var_27_7 > 0 and #var_27_8 > 0)

	function var_0_13.onCheckChange(arg_28_0)
		if not arg_28_0:isChecked() then
			local var_28_0 = var_0_0:getChildById("accountNameTextEdit"):getText()

			if var_28_0 ~= "" then
				removeSavedAccount(var_28_0)
			end
		end
	end

	local var_27_11 = var_0_13:getChildById("rememberMeLabel")

	if var_27_11 then
		function var_0_13.onHoverChange(arg_29_0, arg_29_1)
			var_27_11:setColor(arg_29_1 and "#ffffff" or "#b0b0b0")
		end
	end

	local var_27_12 = var_0_0:getChildById("accountNameTextEdit")
	local var_27_13 = var_0_0:getChildById("accountPasswordTextEdit")

	function var_27_12.onKeyPress(arg_30_0, arg_30_1, arg_30_2)
		if arg_30_1 == KeyTab then
			var_27_13:focus()
			var_27_13:setCursorPos(#var_27_13:getText())

			return true
		end
	end

	function var_27_13.onKeyPress(arg_31_0, arg_31_1, arg_31_2)
		if arg_31_1 == KeyTab then
			var_27_12:focus()
			var_27_12:setCursorPos(#var_27_12:getText())

			return true
		end
	end

	if g_game.isOnline() then
		return EnterGame.hide(false)
	end

	scheduleEvent(function()
		EnterGame.show()
	end, 10)
	connect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = onGameEnd
	})
end

function onGameStart(...)
	EnterGame.hideErrorIndicator()

	-- celular (browser): de volta a escala do jogo (ver EnterGame.show)
	if g_app.isMobile() and g_window.setMobileLogicalShortSide then
		g_window.setMobileLogicalShortSide(440)
	end

	if g_game.isOnline() then
		g_keyboard.bindKeyDown("Alt+F4", function()
			m_interface.tryExit()
		end, gameRootPanel)

		return EnterGame.hide(false)
	end
end

function onGameEnd(...)
	g_keyboard.unbindKeyDown("Alt+F4", nil, gameRootPanel)
end

function EnterGame.terminate()
	if not var_0_0 then
		return
	end

	removeEvent(var_0_4)
	var_0_22:deactive(gameRootPanel)

	var_0_15 = nil
	var_0_16 = nil
	var_0_17 = false

	var_0_1:destroy()

	var_0_1 = nil
	var_0_0 = nil

	EnterGame.hideLoadingIndicator()
	EnterGame.hideErrorIndicator()

	if var_0_2 then
		var_0_2:destroy()

		var_0_2 = nil
	end

	if var_0_3 then
		var_0_3:cancelLogin()

		var_0_3 = nil
	end

	EnterGame = nil

	local var_36_0 = {}

	for iter_36_0, iter_36_1 in pairs(CharacterList.screens) do
		for iter_36_2, iter_36_3 in pairs(iter_36_1) do
			if iter_36_3 > 0 then
				var_36_0[iter_36_0] = var_36_0[iter_36_0] or {}
				var_36_0[iter_36_0][iter_36_3] = CharacterList.selectedScreenValue[iter_36_0] == iter_36_3
			end
		end
	end

	g_settings.setNode("screens", var_36_0)
	g_settings.save()
	disconnect(g_game, {
		onGameStart = onGameStart,
		onGameEnd = onGameEnd
	})
end

-- Celular (browser) em PAISAGEM: so' ha' ~500 px logicos de altura, entao o logo
-- (500x500, art ~180 px) encolhe e vai para o topo e a janela de login cola nele;
-- os $mobile do entergame.otui compactam o formulario para acabar acima da barra
-- de icones (48 px). Em retrato/desktop vale o layout normal (margem 120, logo
-- centrado -125). Chamado no show() e ao girar o aparelho (onGeometryChange).
function EnterGame.applyMobileLayout()
	if not var_0_0 or not g_app.isMobile() then
		return
	end

	local root = g_ui.getRootWidget()
	local logo = root:recursiveGetChildById("logo")
	local landscape = root:getHeight() < 640

	-- retrato: a barra de 10 icones ja' ocupa a largura toda; o contador de
	-- players online ficaria por cima deles
	local online = root:recursiveGetChildById("onlinePlayersPanel")
	if online then
		online:setVisible(root:getWidth() >= 700)
	end

	if landscape then
		if logo then
			logo:setImageAutoResize(false)
			logo:setSize({ width = 250, height = 250 })
			logo:setMarginTop(-163)
		end

		var_0_0:setMarginTop(75)
	else
		if logo then
			logo:setImageAutoResize(true)
			logo:setSize({ width = 500, height = 500 })
			logo:setMarginTop(-125)
		end

		var_0_0:setMarginTop(120)
	end
end

local mobileLayoutHooked = false

function EnterGame.show()
	G.characters = nil

	if g_app.isMobile() and not mobileLayoutHooked then
		mobileLayoutHooked = true
		-- connect(): o campo ja e' uma tabela de handlers (corelib), nao se sobrescreve
		connect(g_ui.getRootWidget(), {
			onGeometryChange = function()
				if var_0_0 and var_0_0:isVisible() then
					EnterGame.applyMobileLayout()
				end
			end
		})
	end

	-- client web: a tela de carregamento da pagina some quando o login aparece
	if g_platform.webCall then
		g_platform.webCall("loginReady")
	end
	-- celular (browser): login/lista de personagens com escala menor que a do
	-- jogo (lado menor logico 500 em vez de 440); onGameStart volta para 440
	if g_app.isMobile() and g_window.setMobileLogicalShortSide then
		g_window.setMobileLogicalShortSide(500)
	end

	if var_0_14 then
		removeEvent(var_0_14)

		var_0_14 = false
	end

	if checkFelcaEvent then
		removeEvent(checkFelcaEvent)

		checkFelcaEvent = nil
	end

	if not var_0_0 then
		return
	end

	removeEvent(var_0_4)

	var_0_4 = nil

	EnterGame.hideLoadingIndicator()
	EnterGame.hideErrorIndicator()

	if not modules.game_patch_notes.hasSeenPatchNote() then
		startChangelogBlink()
	end

	var_0_0:setMarginTop(120)
	var_0_0:setMarginLeft(0)
	EnterGame.applyMobileLayout()
	var_0_0:setOpacity(1)
	var_0_1:show()
	var_0_0:show()
	var_0_0:raise()
	var_0_0:focus()
	var_0_0:getChildById("accountNameTextEdit"):recursiveFocus(ActiveFocusReason)

	passwordVisible = false

	local var_37_0 = var_0_0:getChildById("accountPasswordTextEdit")

	if var_37_0 then
		var_37_0:setTextHidden(true)

		local var_37_1 = var_0_0:getChildById("togglePasswordVisibility")

		if var_37_1 then
			var_37_1:setOpacity(0.4)
		end
	end
end

function EnterGame.slideOutLeft(arg_38_0)
	if not var_0_0 or not var_0_1 then
		if arg_38_0 then
			arg_38_0()
		end

		return
	end

	removeEvent(var_0_4)

	local var_38_0 = var_0_0:getMarginLeft()
	local var_38_1 = -(var_0_1:getWidth() + 320)
	local var_38_2 = 250
	local var_38_3 = 16
	local var_38_4 = 0

	local function var_38_5()
		var_38_4 = var_38_4 + var_38_3

		local var_39_0 = math.min(var_38_4 / var_38_2, 1)
		local var_39_1 = var_39_0 * var_39_0 * var_39_0
		local var_39_2 = var_38_0 + (var_38_1 - var_38_0) * var_39_1

		var_0_0:setMarginLeft(math.floor(var_39_2))
		var_0_0:setOpacity(1 - var_39_1)

		if var_39_0 >= 1 then
			var_0_4 = nil

			var_0_0:hide()
			var_0_0:setOpacity(1)

			if var_0_1 then
				var_0_1:hide()
			end

			if arg_38_0 then
				arg_38_0()
			end

			return
		end

		var_0_4 = scheduleEvent(var_38_5, var_38_3)
	end

	var_38_5()
end

function EnterGame.hideWebviewWindow()
	EnterGame.hideLoadingIndicator()

	var_0_21 = true

	if var_0_19 then
		removeEvent(var_0_19)

		var_0_19 = nil
	end

	var_0_18 = ""
end

function EnterGame.showWebviewWindow(arg_41_0, arg_41_1)
	EnterGame.hideLoadingIndicator()

	var_0_8 = arg_41_1
	var_0_5 = g_ui.createWidget("WebviewLoading", rootWidget)

	if not var_0_5 then
		return
	end

	local var_41_0 = var_0_5:recursiveGetChildById("popupText")

	var_41_0:insertLuaCall("onLoadFailed")
	var_41_0:insertLuaCall("onUnsupported")

	local var_41_1 = false

	local function var_41_2()
		if var_41_1 then
			return
		end

		var_41_1 = true

		print("Webview unavailable or failed to load, opening default browser.")
		g_platform.openUrl(arg_41_0)
	end

	connect(var_41_0, {
		onLoadFailed = var_41_2,
		onUnsupported = var_41_2
	})
	var_41_0:setBackend("edge")
	var_41_0:setUrl(arg_41_0)
	var_0_5:setOpacity(0)
	removeEvent(var_0_7)
	var_0_23(var_0_5, 300, function(arg_43_0)
		var_0_7 = arg_43_0
	end)

	local function var_41_3()
		local var_44_0 = var_0_8

		EnterGame.hideLoadingIndicator()

		if var_44_0 then
			var_44_0()
		end
	end

	var_0_5.onEscape = var_41_3
	var_0_5.onEnter = var_41_3

	bindWidgetKeys(var_0_5)

	local var_41_4 = var_0_5:recursiveGetChildById("webviewCancelButton")

	if var_41_4 then
		var_41_4.onClick = var_41_3
	end

	var_0_5:raise()
	var_0_5:focus()

	return var_0_5
end

function EnterGame.showLoadingIndicator(arg_45_0, arg_45_1)
	EnterGame.hideLoadingIndicator()

	var_0_8 = arg_45_1
	var_0_5 = g_ui.createWidget("PopupLoading", rootWidget)

	if not var_0_5 then
		return
	end

	local var_45_0 = var_0_5:recursiveGetChildById("popupText")
	local var_45_1 = var_0_5:recursiveGetChildById("popupDots")
	local var_45_2 = arg_45_0 or tr("Connecting to login server")

	if var_45_0 then
		var_45_0:setText(var_45_2)
	end

	if var_45_1 then
		var_45_1:setText(".")
	end

	var_0_5:setOpacity(0)
	removeEvent(var_0_7)
	var_0_23(var_0_5, 300, function(arg_46_0)
		var_0_7 = arg_46_0
	end)
	removeEvent(var_0_6)

	local var_45_3 = 0

	local function var_45_4()
		if not var_0_5 then
			return
		end

		var_45_3 = var_45_3 % 3 + 1

		if var_45_1 then
			var_45_1:setText(string.rep(".", var_45_3))
		end

		var_0_6 = scheduleEvent(var_45_4, 500)
	end

	var_0_6 = scheduleEvent(var_45_4, 500)

	local function var_45_5()
		local var_48_0 = var_0_8

		EnterGame.hideLoadingIndicator()

		if var_48_0 then
			var_48_0()
		end
	end

	var_0_5.onEscape = var_45_5
	var_0_5.onEnter = var_45_5

	bindWidgetKeys(var_0_5)

	local var_45_6 = var_0_5:recursiveGetChildById("popupCancelButton")

	if var_45_6 then
		var_45_6.onClick = var_45_5
	end

	var_0_5:raise()
	var_0_5:focus()
end

function EnterGame.hideLoadingIndicator()
	removeEvent(var_0_6)

	var_0_6 = nil

	removeEvent(var_0_7)

	var_0_7 = nil
	var_0_8 = nil

	if var_0_5 then
		var_0_5:destroy()

		var_0_5 = nil
	end
end

function EnterGame.showErrorIndicator(arg_50_0, arg_50_1)
	EnterGame.hideErrorIndicator()

	var_0_12 = arg_50_1
	var_0_9 = g_ui.createWidget("PopupError", rootWidget)

	if not var_0_9 then
		return
	end

	local var_50_0 = var_0_9:recursiveGetChildById("popupTitle")

	if var_50_0 then
		var_50_0:setText(tr("ERROR"))
	end

	local var_50_1 = var_0_9:recursiveGetChildById("popupText")

	if var_50_1 then
		var_50_1:setText(arg_50_0)
	end

	if var_50_1 then
		local var_50_2 = var_50_1:getTextSize().height
		local var_50_3 = math.max(200, 120 + var_50_2 + 30)
		local var_50_4 = var_0_9:recursiveGetChildById("windowBg")

		if var_50_4 then
			var_50_4:setHeight(var_50_3)
		end

		var_0_9:setHeight(var_50_3 + 30)
	end

	var_0_9:setOpacity(0)
	var_0_9:setMarginLeft(0)
	removeEvent(var_0_10)
	removeEvent(var_0_11)
	var_0_23(var_0_9, 250, function(arg_51_0)
		var_0_10 = arg_51_0
	end, function()
		local var_52_0 = {
			12,
			-10,
			8,
			-6,
			4,
			-3,
			2,
			-1,
			0
		}
		local var_52_1 = 0

		local function var_52_2()
			if not var_0_9 then
				return
			end

			var_52_1 = var_52_1 + 1

			if var_52_1 > #var_52_0 then
				var_0_9:setMarginLeft(0)

				var_0_11 = nil

				return
			end

			var_0_9:setMarginLeft(var_52_0[var_52_1])

			var_0_11 = scheduleEvent(var_52_2, 35)
		end

		var_52_2()
	end)

	local function var_50_5()
		local var_54_0 = var_0_12

		EnterGame.hideErrorIndicator()

		if var_54_0 then
			var_54_0()
		end
	end

	var_0_9.onEscape = var_50_5
	var_0_9.onEnter = var_50_5

	bindWidgetKeys(var_0_9)

	local var_50_6 = var_0_9:recursiveGetChildById("popupOkButton")

	if var_50_6 then
		var_50_6.onClick = var_50_5
	end

	var_0_9:raise()
	var_0_9:focus()
end

function EnterGame.hideErrorIndicator()
	removeEvent(var_0_10)

	var_0_10 = nil

	removeEvent(var_0_11)

	var_0_11 = nil
	var_0_12 = nil

	if var_0_9 then
		var_0_9:destroy()

		var_0_9 = nil
	end
end

function EnterGame.hide(arg_56_0)
	if not var_0_0 then
		return
	end

	removeEvent(var_0_4)
	hideSavedAccountsDropdown()

	if not var_0_13:isChecked() then
		var_0_0:getChildById("accountPasswordTextEdit"):clearText()
		g_settings.remove("password")
	end

	if arg_56_0 ~= false and var_0_0:isVisible() then
		EnterGame.slideOutLeft()

		return
	end

	var_0_0:hide()

	if var_0_1 then
		var_0_1:hide()
	end
end

function EnterGame.openWindow()
	if g_game.isOnline() then
		CharacterList.show(true)
	elseif not g_game.isLogging() and not CharacterList.isVisible() then
		EnterGame.show()
	end
end

function EnterGame.clearAccountFields()
	if not var_0_13:isChecked() then
		var_0_0:getChildById("accountNameTextEdit"):clearText()
		var_0_0:getChildById("accountPasswordTextEdit"):clearText()
		g_settings.remove("account")
		g_settings.remove("password")
	end

	var_0_0:getChildById("accountNameTextEdit"):focus()
end

function EnterGame.doLogin(arg_59_0, arg_59_1, arg_59_2, arg_59_3, arg_59_4, arg_59_5)
	var_0_21 = false

	if g_game.isOnline() then
		EnterGame.showErrorIndicator(tr("Cannot login while already in game."), function()
			EnterGame.show()
		end)

		return
	end

	if not CharacterList.exitLagLoaded and not g_game.isOnline() then
		EnterGame.hide(true)
		EnterGame.showLoadingIndicator(tr("Connecting to ExitLag servers. Please wait..."), function()
			if not g_game.isOnline() and not CharacterList.isVisible() then
				EnterGame.show()
				var_0_0:focus()
			end
		end)

		return
	end

	G.account = arg_59_0 or var_0_0:getChildById("accountNameTextEdit"):getText()
	G.password = arg_59_1 or var_0_0:getChildById("accountPasswordTextEdit"):getText()
	G.authenticatorToken = arg_59_2 or ""
	G.gtoken = arg_59_4 or ""
	G.dtoken = arg_59_5 or ""
	G.stayLogged = true

	local var_59_0 = getSelectedServerInfo()

	G.server = var_59_0 and var_59_0.name or ""
	G.host = var_59_0 and var_59_0.loginLink or ""

	if G.password == "" then
		return
	end

	if var_0_13:isChecked() and G.gtoken == "" and G.dtoken == "" then
		g_settings.set("password", g_crypt.encrypt(G.password))
	end

	g_settings.set("host", G.host)
	g_settings.set("server", G.server)
	g_settings.set("client-version", G.clientVersion)
	g_settings.save()

	local var_59_1 = G.host:split(":")

	if G.host:lower():find("http") ~= nil then
		if #var_59_1 >= 4 then
			G.host = var_59_1[1] .. ":" .. var_59_1[2] .. ":" .. var_59_1[3]
			G.clientVersion = tonumber(var_59_1[4])
		elseif #var_59_1 >= 3 and tostring(tonumber(var_59_1[3])) == var_59_1[3] then
			G.host = var_59_1[1] .. ":" .. var_59_1[2]
			G.clientVersion = tonumber(var_59_1[3])
		end

		return EnterGame.doLoginHttp()
	end

	local var_59_2 = var_59_1[1]
	local var_59_3 = 7171

	if #var_59_1 >= 2 then
		var_59_3 = tonumber(var_59_1[2])
	end

	if #var_59_1 >= 3 then
		G.clientVersion = tonumber(var_59_1[3])
	end

	if type(var_59_2) ~= "string" or var_59_2:len() <= 3 or not var_59_3 or not G.clientVersion then
		return EnterGame.onError("Invalid server, it should be in format IP:PORT or it should be http url to login script")
	end

	var_0_3 = ProtocolLogin.create()
	var_0_3.onLoginError = var_0_24
	var_0_3.onSessionKey = var_0_25
	var_0_3.onCharacterList = var_0_26
	var_0_3.onUpdateNeeded = var_0_27
	var_0_3.onProxyList = var_0_28

	EnterGame.hide()
	EnterGame.showLoadingIndicator(tr("Connecting to login server"), function()
		var_0_21 = true

		var_0_3:cancelLogin()
		EnterGame.show()
	end)

	if G.clientVersion == 1000 then
		G.clientVersion = 1100
	end

	g_game.setClientVersion(G.clientVersion)
	g_game.setStringVersion(GameInfo.strVersion)
	g_game.setProtocolVersion(g_game.getClientProtocolVersion(G.clientVersion))
	g_game.setCustomProtocolVersion(0)
	g_game.setCustomOs(-1)
	g_game.chooseRsa(G.host)

	if #var_59_1 <= 3 and not g_game.getFeature(GameExtendedOpcode) then
		g_game.setCustomOs(2)
	end

	for iter_59_0 = 4, #var_59_1 do
		g_game.enableFeature(tonumber(var_59_1[iter_59_0]))
	end

	if g_proxy then
		g_proxy.clear()
	end

	if modules.game_things.isLoaded() then
		g_logger.info("Connecting to: " .. var_59_2 .. ":" .. var_59_3)
		var_0_3:login(var_59_2, var_59_3, G.account, G.password, G.authenticatorToken, G.stayLogged)
	else
		EnterGame.hideLoadingIndicator()
		EnterGame.show()
	end
end

function EnterGame.doLoginHttp()
	if G.host == nil or G.host:len() < 10 then
		return EnterGame.onError("Invalid server url: " .. G.host)
	end

	EnterGame.showLoadingIndicator(tr("Connecting to login server"), function()
		var_0_21 = true

		EnterGame.show()
	end)

	local var_63_0 = {
		type = "login",
		stayloggedin = true,
		account = G.account,
		accountname = G.account,
		email = G.account,
		password = G.password,
		gtoken = G.gtoken,
		dtoken = G.dtoken,
		token = G.authenticatorToken,
		version = APP_VERSION,
		uuid = G.UUID,
		mac = table.concat(g_platform.getMacAddresses(), "::"),
		cpu = g_platform.getCPUName(),
		username = g_platform.getUserName()
	}
	local var_63_1 = getSelectedServerInfo()

	if var_63_1 then
		var_0_20 = 1

		HTTP.postJSON(var_63_1.loginLink, var_63_0, var_0_32)
	end

	EnterGame.hide()
end

function EnterGame.onError(arg_65_0)
	if var_0_21 then
		var_0_21 = false

		return
	end

	EnterGame.hideWebviewWindow()
	EnterGame.hideLoadingIndicator()
	g_logger.warning("[EnterGame]: " .. tostring(arg_65_0))
	EnterGame.showErrorIndicator(arg_65_0, function()
		EnterGame.show()
	end)
end

function EnterGame.onLoginError(arg_67_0)
	if var_0_21 then
		var_0_21 = false

		return
	end

	EnterGame.hideLoadingIndicator()

	local var_67_0 = arg_67_0:lower()

	g_logger.warning("[EnterGame]: " .. tostring(arg_67_0))

	if var_67_0:find("invalid") or var_67_0:find("not correct") or var_67_0:find("or password") then
		EnterGame.clearAccountFields()
	end

	EnterGame.showErrorIndicator(arg_67_0, function()
		EnterGame.show()
	end)
end

function EnterGame.cancelTwoFactor()
	if not var_0_2 then
		return
	end

	var_0_2:destroy()

	var_0_2 = nil

	if not g_game.isOnline() then
		EnterGame.show()
	end
end

function EnterGame.submitTwoFactor()
	if not var_0_2 then
		return
	end

	local var_70_0 = var_0_2:recursiveGetChildById("tokenEnter"):getText()

	var_0_2:destroy()

	var_0_2 = nil

	EnterGame.doLogin(G.account, G.password, var_70_0, G.host, G.gtoken, G.dtoken)
end

function getSavedAccounts()
	local var_71_0 = g_settings.get("savedAccounts", "")

	if type(var_71_0) ~= "string" or var_71_0 == "" then
		return {}
	end

	local var_71_1, var_71_2 = pcall(json.decode, var_71_0)

	if var_71_1 and type(var_71_2) == "table" then
		if var_71_2.list and type(var_71_2.list) == "table" then
			return var_71_2.list
		end

		if #var_71_2 > 0 then
			return var_71_2
		end
	end

	return {}
end

function setSavedAccounts(arg_72_0)
	g_settings.set("savedAccounts", json.encode({
		list = arg_72_0
	}))
	g_settings.save()
end

function saveCurrentAccount()
	local var_73_0 = G.account or ""

	if var_73_0 == "" then
		return
	end

	local var_73_1 = G.password or ""
	local var_73_2 = G.gtoken and G.gtoken ~= "" or G.dtoken and G.dtoken ~= ""
	local var_73_3 = getSavedAccounts()
	local var_73_4 = false

	for iter_73_0, iter_73_1 in ipairs(var_73_3) do
		if iter_73_1.email == var_73_0 then
			if not var_73_2 and var_73_1 ~= "" then
				var_73_3[iter_73_0].password = g_crypt.encrypt(var_73_1)
			end

			var_73_4 = true

			break
		end
	end

	if not var_73_4 then
		local var_73_5 = {
			email = var_73_0
		}

		if not var_73_2 and var_73_1 ~= "" then
			var_73_5.password = g_crypt.encrypt(var_73_1)
		end

		table.insert(var_73_3, var_73_5)
	end

	setSavedAccounts(var_73_3)
end

function removeSavedAccount(arg_74_0)
	local var_74_0 = getSavedAccounts()

	for iter_74_0, iter_74_1 in ipairs(var_74_0) do
		if iter_74_1.email == arg_74_0 then
			table.remove(var_74_0, iter_74_0)

			break
		end
	end

	setSavedAccounts(var_74_0)
end

function maskEmail(arg_75_0)
	local var_75_0 = arg_75_0:find("@")

	if not var_75_0 or var_75_0 <= 2 then
		return arg_75_0
	end

	local var_75_1 = arg_75_0:sub(1, var_75_0 - 1)
	local var_75_2 = arg_75_0:sub(var_75_0)

	if #var_75_1 <= 3 then
		return var_75_1:sub(1, 1) .. string.rep("*", #var_75_1 - 1) .. var_75_2
	end

	return var_75_1:sub(1, 2) .. string.rep("*", #var_75_1 - 2) .. var_75_2
end

function populateSavedAccountsDropdown()
	if not var_0_15 or not var_0_16 then
		return
	end

	local var_76_0 = var_0_16:getChildren()

	for iter_76_0, iter_76_1 in ipairs(var_76_0) do
		iter_76_1:destroy()
	end

	local var_76_1 = getSavedAccounts()

	if #var_76_1 == 0 then
		var_0_15:setHeight(0)

		return
	end

	local var_76_2 = 36
	local var_76_3 = 4
	local var_76_4 = 12
	local var_76_5 = math.min(#var_76_1, var_76_3) * var_76_2 + var_76_4

	for iter_76_2, iter_76_3 in ipairs(var_76_1) do
		local var_76_6 = g_ui.createWidget("UIWidget", var_0_16)

		var_76_6:setHeight(var_76_2)
		var_76_6:setPhantom(false)
		var_76_6:setFocusable(false)
		var_76_6:setBackgroundColor("#00000000")

		local var_76_7 = maskEmail(iter_76_3.email)
		local var_76_8 = g_ui.createWidget("Label", var_76_6)

		var_76_8:setId("emailLabel")
		var_76_8:setText(var_76_7)
		var_76_8:setFont("pVerdana Bold-11px")
		var_76_8:setColor("#b0b0b0")
		var_76_8:addAnchor(AnchorTop, "parent", AnchorTop)
		var_76_8:addAnchor(AnchorLeft, "parent", AnchorLeft)
		var_76_8:addAnchor(AnchorRight, "parent", AnchorRight)
		var_76_8:setMarginTop(8)
		var_76_8:setMarginLeft(10)
		var_76_8:setMarginRight(30)
		var_76_8:setPhantom(true)
		var_76_8:setTextAlign(AlignLeft)
		var_76_8:setTextAutoResize(true)

		local var_76_9 = g_ui.createWidget("UIButton", var_76_6)

		var_76_9:setId("deleteBtn")
		var_76_9:setSize({
			width = 12,
			height = 9
		})
		var_76_9:addAnchor(AnchorRight, "parent", AnchorRight)
		var_76_9:addAnchor(AnchorVerticalCenter, "parent", AnchorVerticalCenter)
		var_76_9:setMarginRight(8)
		var_76_9:setImageSource("/images/store/icon-no")
		var_76_9:setTooltip(tr("Delete"))
		var_76_9:setImageAutoResize(true)
		var_76_9:setOpacity(0.4)
		var_76_9:setCursor("pointer")

		local var_76_10 = iter_76_3.email

		function var_76_9.onClick()
			removeSavedAccount(var_76_10)
			populateSavedAccountsDropdown()

			if #getSavedAccounts() == 0 then
				hideSavedAccountsDropdown()
			end
		end

		function var_76_6.onHoverChange(arg_78_0, arg_78_1)
			if arg_78_1 then
				arg_78_0:setBackgroundColor("#ffffff11")
				arg_78_0:getChildById("emailLabel"):setColor("#f6ede5")
			else
				arg_78_0:setBackgroundColor("#00000000")
				arg_78_0:getChildById("emailLabel"):setColor("#b0b0b0")
			end
		end

		local var_76_11 = iter_76_3.email
		local var_76_12 = iter_76_3.password

		function var_76_6.onClick()
			selectSavedAccount(var_76_11, var_76_12)
		end
	end

	var_0_15:setHeight(var_76_5)
end

function selectSavedAccount(arg_80_0, arg_80_1)
	if not var_0_0 then
		return
	end

	local var_80_0 = var_0_0:getChildById("accountNameTextEdit")
	local var_80_1 = var_0_0:getChildById("accountPasswordTextEdit")

	var_80_0:setText(arg_80_0)
	var_80_0:setCursorPos(#arg_80_0)

	if arg_80_1 and arg_80_1 ~= "" then
		var_80_1:setText(g_crypt.decrypt(arg_80_1))
	else
		var_80_1:clearText()
	end

	var_0_13:setChecked(true)
	hideSavedAccountsDropdown()
	var_80_0:focus()
end

function toggleSavedAccountsDropdown()
	if var_0_17 then
		hideSavedAccountsDropdown()
	else
		showSavedAccountsDropdown()
	end
end

function showSavedAccountsDropdown()
	if not var_0_15 then
		return
	end

	if #getSavedAccounts() == 0 then
		return
	end

	populateSavedAccountsDropdown()
	var_0_15:setVisible(true)
	var_0_15:raise()

	var_0_17 = true

	local var_82_0 = var_0_0:getChildById("accountNameTextEdit"):getChildById("hidden")

	if var_82_0 then
		var_82_0:setRotation(180)
	end
end

function hideSavedAccountsDropdown()
	if not var_0_15 then
		return
	end

	var_0_15:setVisible(false)

	var_0_17 = false

	if var_0_0 then
		local var_83_0 = var_0_0:getChildById("accountNameTextEdit"):getChildById("hidden")

		if var_83_0 then
			var_83_0:setRotation(0)
		end
	end
end

local function var_0_33(arg_84_0)
	return arg_84_0 == "" or string.len(arg_84_0) > 3 and string.find(arg_84_0, "@")
end

function onTextChange()
	var_0_0.emailStatus:setVisible(not var_0_33(var_0_0.accountNameTextEdit:getText()))

	if var_0_17 then
		hideSavedAccountsDropdown()
	end
end

local var_0_34 = false

function togglePasswordVisibility()
	if not var_0_0 then
		return
	end

	local var_86_0 = var_0_0:getChildById("accountPasswordTextEdit")

	if not var_86_0 then
		return
	end

	var_0_34 = not var_0_34

	var_86_0:setTextHidden(not var_0_34)

	local var_86_1 = var_0_0:getChildById("togglePasswordVisibility")

	if var_86_1 then
		var_86_1:setOn(var_0_34)
	end
end

local var_0_35 = true

function toggleEmailVisibility()
	if not var_0_0 then
		return
	end

	local var_87_0 = var_0_0:getChildById("accountNameTextEdit")

	if not var_87_0 then
		return
	end

	var_0_35 = not var_0_35

	var_87_0:setTextHidden(not var_0_35)
	g_settings.set("emailHidden", not var_0_35)

	local var_87_1 = var_0_0:getChildById("toggleEmailVisibility")

	if var_87_1 then
		var_87_1:setOn(var_0_35)
	end
end

local var_0_36 = {}

for iter_0_0, iter_0_1 in ipairs({
	{
		48,
		57
	},
	{
		65,
		90
	},
	{
		97,
		122
	}
}) do
	for iter_0_2 = iter_0_1[1], iter_0_1[2] do
		var_0_36[#var_0_36 + 1] = string.char(iter_0_2)
	end
end

local function var_0_37(arg_88_0)
	if not arg_88_0 or arg_88_0 <= 0 then
		return ""
	end

	math.randomseed(os.clock()^5)

	local var_88_0 = {}

	for iter_88_0 = 1, arg_88_0 do
		var_88_0[iter_88_0] = var_0_36[math.random(1, #var_0_36)]
	end

	return table.concat(var_88_0)
end

local function var_0_38(arg_89_0, arg_89_1, arg_89_2)
	if not arg_89_0 or arg_89_0 == "" then
		return arg_89_0
	end

	local var_89_0 = arg_89_0:find("?", 1, true) and "&" or "?"

	return string.format("%s%s%s=%s", arg_89_0, var_89_0, arg_89_1, arg_89_2)
end

local function var_0_39(arg_90_0, arg_90_1)
	if var_0_19 then
		removeEvent(var_0_19)

		var_0_19 = nil
	end

	if arg_90_1 then
		return EnterGame.onError("Google login failed: " .. arg_90_1)
	end

	if arg_90_0.pending then
		g_logger.info("Google login pending, checking again...")

		var_0_19 = scheduleEvent(function()
			local var_91_0 = getSelectedServerInfo()

			if var_91_0 then
				HTTP.getJSON(var_91_0.googleLogin .. "/webservices/gauth/check?session=" .. var_0_18, var_0_39)
			end
		end, 1000)

		return
	end

	EnterGame.hideLoadingIndicator()

	if arg_90_0.success and arg_90_0.account then
		G.account = arg_90_0.account.email
		G.password = arg_90_0.account.ptoken or ""
		G.gtoken = arg_90_0.account.gtoken or ""
		G.dtoken = arg_90_0.account.dtoken or ""
		G.authenticatorToken = ""

		if var_0_13:isChecked() then
			g_settings.set("account", g_crypt.encrypt(G.account))
		end

		g_settings.set("gtoken", g_crypt.encrypt(G.gtoken))
		EnterGame.doLoginHttp()
	else
		EnterGame.onError(arg_90_0.error or "Google authentication failed")
	end
end

function EnterGame.onGoogleClick()
	if g_game.isOnline() then
		EnterGame.showErrorIndicator(tr("Cannot login while already in game."), function()
			EnterGame.show()
		end)

		return
	end

	if not CharacterList.exitLagLoaded then
		EnterGame.hide(true)
		EnterGame.showLoadingIndicator(tr("Connecting to ExitLag servers. Please wait..."), function()
			if not g_game.isOnline() and not CharacterList.isVisible() then
				EnterGame.show()
				var_0_0:focus()
			end
		end)

		return
	end

	G.stayLogged = true

	local var_92_0 = getSelectedServerInfo()

	G.server = var_92_0 and var_92_0.name or ""
	G.host = var_92_0 and var_92_0.loginLink or ""
	var_0_18 = "google_" .. g_crypt.md5Encode(G.UUID .. var_0_37(64))

	EnterGame.hide()

	local var_92_1 = var_92_0.googleLogin .. "/webservices/gauth/login?state=" .. var_0_18
	local var_92_2 = var_0_38(var_92_1, "prompt", "select_account")

	EnterGame.showLoadingIndicator(tr("Awaiting authorization in browser"), function()
		print("Google login cancelled by user.")

		var_0_21 = true

		if var_0_19 then
			removeEvent(var_0_19)

			var_0_19 = nil
		end

		var_0_18 = ""

		EnterGame.show()
	end)
	g_platform.openUrl(var_92_2)

	var_0_19 = scheduleEvent(function()
		HTTP.getJSON(var_92_0.googleLogin .. "/webservices/gauth/check?session=" .. var_0_18, var_0_39)
	end, 1000)
end

function onCaptchaResult(arg_97_0, arg_97_1, arg_97_2, arg_97_3)
	if not var_0_14 then
		return
	end

	if arg_97_1 then
		g_logger.warning("[Captcha]: " .. tostring(arg_97_1))

		var_0_14 = scheduleEvent(function()
			HTTP.postJSON(arg_97_2, arg_97_3, function(arg_99_0, arg_99_1)
				onCaptchaResult(arg_99_0, arg_99_1, arg_97_2, arg_97_3)
			end)
		end, 5000)

		return
	end

	if arg_97_0 and arg_97_0.message and arg_97_0.message == "success" then
		if loadBox then
			loadBox:destroy()

			loadBox = nil
		end

		EnterGame.doLoginHttp()
	else
		g_logger.info("Captcha not solved yet, checking again...")

		var_0_14 = scheduleEvent(function()
			HTTP.postJSON(arg_97_2, arg_97_3, function(arg_101_0, arg_101_1)
				onCaptchaResult(arg_101_0, arg_101_1, arg_97_2, arg_97_3)
			end)
		end, 5000)
	end
end

local function var_0_40(arg_102_0, arg_102_1)
	if var_0_19 then
		removeEvent(var_0_19)

		var_0_19 = nil
	end

	if arg_102_1 then
		return EnterGame.onError("Unable to sign in with Discord: " .. arg_102_1)
	end

	if arg_102_0.pending then
		var_0_19 = scheduleEvent(function()
			local var_103_0 = getSelectedServerInfo()

			if var_103_0 then
				HTTP.getJSON(var_103_0.googleLogin .. "/webservices/gauth/check?session=" .. var_0_18, var_0_40)
			end
		end, 1000)

		return
	end

	EnterGame.hideLoadingIndicator()

	if arg_102_0.success and arg_102_0.account then
		G.account = arg_102_0.account.email
		G.password = arg_102_0.account.ptoken or ""
		G.gtoken = arg_102_0.account.gtoken or ""
		G.dtoken = arg_102_0.account.dtoken or ""
		G.authenticatorToken = ""

		if var_0_13:isChecked() then
			g_settings.set("account", g_crypt.encrypt(G.account))
		end

		g_settings.set("dtoken", g_crypt.encrypt(G.dtoken))
		EnterGame.doLoginHttp()
	else
		EnterGame.onError(arg_102_0.error or "Discord authentication failed.")
	end
end

function EnterGame.onDiscordClick()
	if g_game.isOnline() then
		local var_104_0 = displayErrorBox(tr("Login Error"), tr("Cannot log in. You are already playing."))

		connect(var_104_0, {
			onOk = EnterGame.show
		})

		return
	end

	if not CharacterList.exitLagLoaded then
		EnterGame.hide(true)
		EnterGame.showLoadingIndicator(tr("Connecting to ExitLag servers. Please wait..."), function()
			if not g_game.isOnline() and not CharacterList.isVisible() then
				EnterGame.show()
				var_0_0:focus()
			end
		end)

		return
	end

	G.stayLogged = true

	local var_104_1 = getSelectedServerInfo()

	G.host = var_104_1 and var_104_1.loginLink or ""
	G.server = var_104_1 and var_104_1.name or ""
	var_0_18 = "discord_" .. g_crypt.md5Encode(G.UUID .. var_0_37(64))

	EnterGame.hide()

	local var_104_2 = var_104_1.googleLogin .. "/webservices/gauth/login?state=" .. var_0_18

	EnterGame.showLoadingIndicator(tr("Awaiting authorization in browser"), function()
		var_0_21 = true

		if var_0_19 then
			removeEvent(var_0_19)

			var_0_19 = nil
		end

		var_0_18 = ""

		EnterGame.show()
	end)
	g_platform.openUrl(var_104_2)

	var_0_19 = scheduleEvent(function()
		HTTP.getJSON(var_104_1.googleLogin .. "/webservices/gauth/check?session=" .. var_0_18, var_0_40)
	end, 1000)
end

function EnterGame.inErroBox()
	return var_0_9 ~= nil
end

function EnterGame.inLoadingBox()
	return var_0_5 ~= nil
end

function onCheckCPFResult(arg_110_0, arg_110_1, arg_110_2, arg_110_3)
	if not checkFelcaEvent then
		return
	end

	if arg_110_1 then
		checkFelcaEvent = scheduleEvent(function()
			HTTP.postJSON(arg_110_2, arg_110_3, function(arg_112_0, arg_112_1)
				onCheckCPFResult(arg_112_0, arg_112_1, arg_110_2, arg_110_3)
			end)
		end, 5000)

		return
	end

	EnterGame.hideLoadingIndicator()

	if arg_110_0 and arg_110_0.verified and arg_110_0.verified == true then
		if loadBox then
			loadBox:destroy()

			loadBox = nil
		end

		EnterGame.doLoginHttp()
		EnterGame.hideErrorIndicator()
	else
		checkFelcaEvent = scheduleEvent(function()
			HTTP.postJSON(arg_110_2, arg_110_3, function(arg_114_0, arg_114_1)
				onCheckCPFResult(arg_114_0, arg_114_1, arg_110_2, arg_110_3)
			end)
		end, 5000)
	end
end
