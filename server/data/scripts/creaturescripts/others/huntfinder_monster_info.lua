-- Huntfinder: stats de todos os monstros para o painel do client (o "onMonsterInfo" do RubinOT).
-- O CLIENT pede (extended opcode 110 no onGameStart) e o server responde com a tabela
-- raceId -> {hp, exp, speed, armor, mitigation, elementos} em chunks; o client
-- (mods/game_huntfinder/classes/monsterinfo.lua) junta os chunks e dispara g_game.onMonsterInfo.
-- Modelo pull de proposito: push no onLogin se perde no takeover de sessao fantasma (reconnect
-- nao dispara onLogin), e o pedido chega exatamente quando o client esta pronto. Dados saem do
-- proprio MonsterType — rebalanceou monstro, a janela acompanha no proximo login.
--
-- Nao usa Player.sendExtendedOpcode: o helper recusa quando o client se apresenta com OS de
-- cliente oficial (isUsingOtClient), e o nosso launcher faz exatamente isso.

local OPCODE = 110
local CHUNK_MAX = 7500

-- CombatType_t do server -> indice de elemento do client
-- (client: [0]=physical, 1=fire, 2=earth, 3=energy, 4=ice, 5=holy, 6=death, 7=healing)
local ELEMENT_INDEX = {
	[COMBAT_PHYSICALDAMAGE] = 0,
	[COMBAT_FIREDAMAGE] = 1,
	[COMBAT_EARTHDAMAGE] = 2,
	[COMBAT_ENERGYDAMAGE] = 3,
	[COMBAT_ICEDAMAGE] = 4,
	[COMBAT_HOLYDAMAGE] = 5,
	[COMBAT_DEATHDAMAGE] = 6,
	[COMBAT_HEALING] = 7,
}

local cachedChunks = nil

local function buildChunks()
	local entries = {}
	local seen = {}

	for _, mType in pairs(Game.getMonsterTypes()) do
		local raceId = mType:raceId()

		if raceId and raceId > 0 and not seen[raceId] then
			seen[raceId] = true

			-- elemento ausente = 100% de dano; o valor do elementList e a reducao
			local taken = { 100, 100, 100, 100, 100, 100, 100, 100 }
			for combatType, reduction in pairs(mType:getElementList() or {}) do
				local index = ELEMENT_INDEX[combatType]
				if index then
					taken[index + 1] = 100 - reduction
				end
			end

			entries[#entries + 1] = string.format(
				"%d:%d,%d,%d,%d,%.2f,%s",
				raceId,
				mType:maxHealth(),
				mType:experience(),
				mType:baseSpeed(),
				mType:armor(),
				mType:mitigation(),
				table.concat(taken, ",")
			)
		end
	end

	-- corta em chunks por entrada inteira (o client junta com ";")
	local chunks = {}
	local current = {}
	local currentLen = 0

	for _, entry in ipairs(entries) do
		if currentLen > 0 and currentLen + #entry + 1 > CHUNK_MAX then
			chunks[#chunks + 1] = table.concat(current, ";")
			current = {}
			currentLen = 0
		end

		current[#current + 1] = entry
		currentLen = currentLen + #entry + 1
	end

	if #current > 0 then
		chunks[#chunks + 1] = table.concat(current, ";")
	end

	return chunks
end

local function sendChunks(player)
	if not cachedChunks then
		cachedChunks = buildChunks()
	end

	for i, chunk in ipairs(cachedChunks) do
		local msg = NetworkMessage()
		msg:addByte(0x32) -- GameServerExtendedOpcode
		msg:addByte(OPCODE)
		msg:addString(string.format("%d/%d|%s", i, #cachedChunks, chunk), "huntfinderMonsterInfo - chunk")
		msg:sendToPlayer(player)
		msg:delete()
	end
end

local huntfinderMonsterInfo = CreatureEvent("HuntfinderMonsterInfo")

function huntfinderMonsterInfo.onExtendedOpcode(player, opcode, buffer)
	if opcode == OPCODE then
		sendChunks(player)
	end

	return true
end

huntfinderMonsterInfo:register()

-- o registro fica no objeto Player, entao sobrevive a reconexao/takeover
local huntfinderMonsterInfoLogin = CreatureEvent("HuntfinderMonsterInfoLogin")

function huntfinderMonsterInfoLogin.onLogin(player)
	player:registerEvent("HuntfinderMonsterInfo")
	return true
end

huntfinderMonsterInfoLogin:register()
