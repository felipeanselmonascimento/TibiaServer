ProtocolLogin = extends(Protocol, "ProtocolLogin")
LoginServerError = 10
LoginServerTokenSuccess = 12
LoginServerTokenError = 13
LoginServerUpdate = 17
LoginServerMotd = 20
LoginServerUpdateNeeded = 30
LoginServerSessionKey = 40
LoginServerCharacterList = 100
LoginServerExtendedCharacterList = 101
LoginServerProxyList = 110
LoginServerRetry = 10
LoginServerErrorNew = 11

function ProtocolLogin.login(arg_1_0, arg_1_1, arg_1_2, arg_1_3, arg_1_4, arg_1_5, arg_1_6)
	if string.len(arg_1_1) == 0 or arg_1_2 == nil or arg_1_2 == 0 then
		signalcall(arg_1_0.onLoginError, arg_1_0, tr("You must enter a valid server address and port."))

		return
	end

	arg_1_0.accountName = arg_1_3
	arg_1_0.accountPassword = arg_1_4
	arg_1_0.authenticatorToken = arg_1_5
	arg_1_0.stayLogged = arg_1_6
	arg_1_0.connectCallback = arg_1_0.sendLoginPacket

	arg_1_0:connect(arg_1_1, arg_1_2)
end

function ProtocolLogin.cancelLogin(arg_2_0)
	arg_2_0:disconnect()
end

function ProtocolLogin.sendLoginPacket(arg_3_0)
	local var_3_0 = OutputMessage.create()

	var_3_0:addU8(ClientOpcodes.ClientEnterAccount)
	var_3_0:addU16(g_game.getOs())

	if g_game.getCustomProtocolVersion() > 0 then
		var_3_0:addU16(g_game.getCustomProtocolVersion())
	else
		var_3_0:addU16(g_game.getProtocolVersion())
	end

	if g_game.getFeature(GameClientVersion) then
		var_3_0:addU32(g_game.getClientVersion())
	end

	if g_game.getFeature(GameContentRevision) then
		var_3_0:addU16(g_things.getContentRevision())
		var_3_0:addU16(0)
	else
		var_3_0:addU32(g_things.getDatSignature())
	end

	var_3_0:addU32(g_sprites.getSprSignature())
	var_3_0:addU32(PIC_SIGNATURE)

	if g_game.getFeature(GamePreviewState) then
		var_3_0:addU8(0)
	end

	local var_3_1 = var_3_0:getMessageSize()

	if g_game.getFeature(GameLoginPacketEncryption) then
		var_3_0:addU8(0)
		arg_3_0:generateXteaKey()

		local var_3_2 = arg_3_0:getXteaKey()

		var_3_0:addU32(var_3_2[1])
		var_3_0:addU32(var_3_2[2])
		var_3_0:addU32(var_3_2[3])
		var_3_0:addU32(var_3_2[4])
	end

	if g_game.getFeature(GameAccountNames) then
		var_3_0:addString(arg_3_0.accountName)
	else
		var_3_0:addU32(tonumber(arg_3_0.accountName))
	end

	var_3_0:addString(arg_3_0.accountPassword)

	local var_3_3 = g_crypt.rsaGetSize() - (var_3_0:getMessageSize() - var_3_1)

	assert(var_3_3 >= 0)

	for iter_3_0 = 1, var_3_3 do
		var_3_0:addU8(math.random(0, 255))
	end

	if g_game.getFeature(GameLoginPacketEncryption) then
		var_3_0:encryptRsa()
	end

	if g_game.getFeature(GameOGLInformation) then
		var_3_0:addU8(1)
		var_3_0:addU8(1)

		if g_game.getProtocolVersion() >= 1072 then
			var_3_0:addString(string.format("%s %s", g_graphics.getVendor(), g_graphics.getRenderer()))
		else
			var_3_0:addString(g_graphics.getRenderer())
		end

		var_3_0:addString(g_graphics.getVersion())
	end

	if g_game.getFeature(GameAuthenticator) then
		local var_3_4 = var_3_0:getMessageSize()

		var_3_0:addU8(0)
		var_3_0:addString(arg_3_0.authenticatorToken)

		if g_game.getFeature(GameSessionKey) then
			var_3_0:addU8(booleantonumber(arg_3_0.stayLogged))
		end

		local var_3_5 = g_crypt.rsaGetSize() - (var_3_0:getMessageSize() - var_3_4)

		assert(var_3_5 >= 0)

		for iter_3_1 = 1, var_3_5 do
			var_3_0:addU8(math.random(0, 255))
		end

		var_3_0:encryptRsa()
	end

	if g_game.getFeature(GamePacketSizeU32) then
		arg_3_0:enableBigPackets()
	end

	if g_game.getFeature(GameProtocolChecksum) then
		arg_3_0:enableChecksum()
	end

	arg_3_0:send(var_3_0)

	if g_game.getFeature(GameLoginPacketEncryption) then
		arg_3_0:enableXteaEncryption()
	end

	arg_3_0:recv()
end

function ProtocolLogin.onConnect(arg_4_0)
	arg_4_0.gotConnection = true

	arg_4_0:connectCallback()

	arg_4_0.connectCallback = nil
end

function ProtocolLogin.onRecv(arg_5_0, arg_5_1)
	while not arg_5_1:eof() do
		local var_5_0 = arg_5_1:getU8()

		if var_5_0 == LoginServerErrorNew then
			arg_5_0:parseError(arg_5_1)
		elseif var_5_0 == LoginServerError then
			arg_5_0:parseError(arg_5_1)
		elseif var_5_0 == LoginServerMotd then
			arg_5_0:parseMotd(arg_5_1)
		elseif var_5_0 == LoginServerUpdateNeeded then
			signalcall(arg_5_0.onLoginError, arg_5_0, tr("Client needs update."))
		elseif var_5_0 == LoginServerTokenSuccess then
			local var_5_1 = arg_5_1:getU8()
		elseif var_5_0 == LoginServerTokenError then
			local var_5_2 = arg_5_1:getU8()

			signalcall(arg_5_0.onLoginError, arg_5_0, tr("Invalid authentification token."))
		elseif var_5_0 == LoginServerCharacterList then
			arg_5_0:parseCharacterList(arg_5_1)
		elseif var_5_0 == LoginServerExtendedCharacterList then
			arg_5_0:parseExtendedCharacterList(arg_5_1)
		elseif var_5_0 == LoginServerUpdate then
			local var_5_3 = arg_5_1:getString()

			signalcall(arg_5_0.onUpdateNeeded, arg_5_0, var_5_3)
		elseif var_5_0 == LoginServerSessionKey then
			arg_5_0:parseSessionKey(arg_5_1)
		elseif var_5_0 == LoginServerProxyList then
			local var_5_4 = {}
			local var_5_5 = arg_5_1:getU8()

			for iter_5_0 = 1, var_5_5 do
				local var_5_6 = arg_5_1:getString()
				local var_5_7 = arg_5_1:getU16()
				local var_5_8 = arg_5_1:getU16()

				table.insert(var_5_4, {
					host = var_5_6,
					port = var_5_7,
					priority = var_5_8
				})
			end

			signalcall(arg_5_0.onProxyList, arg_5_0, var_5_4)
		else
			arg_5_0:parseOpcode(var_5_0, arg_5_1)
		end
	end

	arg_5_0:disconnect()
end

function ProtocolLogin.parseError(arg_6_0, arg_6_1)
	local var_6_0 = arg_6_1:getString()

	signalcall(arg_6_0.onLoginError, arg_6_0, var_6_0)
end

function ProtocolLogin.parseMotd(arg_7_0, arg_7_1)
	local var_7_0 = arg_7_1:getString()

	signalcall(arg_7_0.onMotd, arg_7_0, var_7_0)
end

function ProtocolLogin.parseSessionKey(arg_8_0, arg_8_1)
	local var_8_0 = arg_8_1:getString()

	signalcall(arg_8_0.onSessionKey, arg_8_0, var_8_0)
end

function ProtocolLogin.parseCharacterList(arg_9_0, arg_9_1)
	local var_9_0 = {}

	if g_game.getProtocolVersion() > 1010 then
		local var_9_1 = {}
		local var_9_2 = arg_9_1:getU8()

		for iter_9_0 = 1, var_9_2 do
			local var_9_3 = {}
			local var_9_4 = arg_9_1:getU8()

			var_9_3.worldName = arg_9_1:getString()
			var_9_3.worldIp = arg_9_1:getString()
			var_9_3.worldPort = arg_9_1:getU16()
			var_9_3.previewState = arg_9_1:getU8()
			var_9_1[var_9_4] = var_9_3
		end

		local var_9_5 = arg_9_1:getU8()

		for iter_9_1 = 1, var_9_5 do
			local var_9_6 = {}
			local var_9_7 = arg_9_1:getU8()

			var_9_6.name = arg_9_1:getString()
			var_9_6.worldName = var_9_1[var_9_7].worldName
			var_9_6.worldIp = var_9_1[var_9_7].worldIp
			var_9_6.worldPort = var_9_1[var_9_7].worldPort
			var_9_6.previewState = var_9_1[var_9_7].previewState
			var_9_0[iter_9_1] = var_9_6
		end
	else
		local var_9_8 = arg_9_1:getU8()

		for iter_9_2 = 1, var_9_8 do
			local var_9_9 = {
				name = arg_9_1:getString(),
				worldName = arg_9_1:getString(),
				worldIp = iptostring(arg_9_1:getU32()),
				worldPort = arg_9_1:getU16()
			}

			if g_game.getFeature(GamePreviewState) then
				var_9_9.previewState = arg_9_1:getU8()
			end

			var_9_0[iter_9_2] = var_9_9
		end
	end

	local var_9_10 = {}

	if g_game.getProtocolVersion() > 1077 then
		var_9_10.status = arg_9_1:getU8()
		var_9_10.subStatus = arg_9_1:getU8()
		var_9_10.premDays = arg_9_1:getU32()

		if var_9_10.premDays ~= 0 and var_9_10.premDays ~= 65535 then
			var_9_10.premDays = math.floor((var_9_10.premDays - os.time()) / 86400)
		end
	else
		var_9_10.status = AccountStatus.Ok
		var_9_10.premDays = arg_9_1:getU16()
		var_9_10.subStatus = var_9_10.premDays > 0 and SubscriptionStatus.Premium or SubscriptionStatus.Free
	end

	signalcall(arg_9_0.onCharacterList, arg_9_0, var_9_0, var_9_10)
end

function ProtocolLogin.parseExtendedCharacterList(arg_10_0, arg_10_1)
	local var_10_0 = arg_10_1:getTable()
	local var_10_1 = arg_10_1:getTable()
	local var_10_2 = arg_10_1:getString()

	signalcall(arg_10_0.onCharacterList, arg_10_0, var_10_0, var_10_1, var_10_2)
end

function ProtocolLogin.parseOpcode(arg_11_0, arg_11_1, arg_11_2)
	signalcall(arg_11_0.onOpcode, arg_11_0, arg_11_1, arg_11_2)
end

function ProtocolLogin.onError(arg_12_0, arg_12_1, arg_12_2)
	local var_12_0 = translateNetworkError(arg_12_2, arg_12_0:isConnecting(), arg_12_1)

	signalcall(arg_12_0.onLoginError, arg_12_0, var_12_0)
end
