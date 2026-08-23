-- TEMPORARIO (probe E2E do Quick Sell / "Sell All"): semeia o cenario e
-- responde o estado do servidor por mensagem de texto.
--
-- So responde a chars de conta de teste (nome termina em numero: "Knight 4").
-- Instalado/removido pelo run_quicksell_probe.ps1 -- nao deixar no datapack.
-- Depende do NPC "E2E Trader" (zz_e2e_trader.lua) no datapack.
--
-- Comandos (say):
--   !qstest setup        zera dinheiro/itens, spawna o E2E Trader colado no
--                        jogador e poe na mochila: 5 axe, 2 brass shield,
--                        1 club, 1 plate armor (cap vai a 5000 oz antes --
--                        o char de teste nao carrega nem os axes; restaurada
--                        no clean via storage)
--   !qstest trade        abre a loja do Trader direto (npc:openShopWindow),
--                        fallback caso a rota hi/trade falhe
--   !qstest state <tag>  dump do estado (uma linha "E2EQS state ...")
--   !qstest clean        remove itens semeados, dinheiro e o NPC
--
-- O canal de resposta e' MESSAGE_EVENT_ADVANCE com prefixo "E2EQS " -- o probe
-- do client le pelo onTextMessage. Formato key=value (sem chaves: "{}" no
-- texto vira marcador de item colorido no protocolo 1200+).

local NPC_NAME = "E2E Trader"
local STORAGE_ORIGINAL_CAP = 19770401 -- backup da cap original do char de teste
local ITEMS = {
	{ id = 3274, count = 5, key = "axes" }, -- axe, o Trader paga 7
	{ id = 3411, count = 2, key = "shields" }, -- brass shield, paga 25
	{ id = 3270, count = 1, key = "clubs" }, -- club, paga 1 (vai para a blacklist no teste)
	{ id = 3357, count = 1, key = "plates" }, -- plate armor, paga 10 << media oficial (dispara o aviso)
}

local qsE2E = TalkAction("!qstest")

local function reply(player, text)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "E2EQS " .. text)
end

local function findTrader(player)
	local spectators = Game.getSpectators(player:getPosition(), false, false, 7, 7, 7, 7)
	for _, spectator in ipairs(spectators) do
		if spectator:isNpc() and spectator:getName() == NPC_NAME then
			return spectator
		end
	end
	return nil
end

local function removeTrader(player)
	local removed = 0
	for _ = 1, 5 do
		local npc = findTrader(player)
		if not npc then
			break
		end
		npc:remove()
		removed = removed + 1
	end
	return removed
end

local function removeSeededItems(player)
	for _, entry in ipairs(ITEMS) do
		for _ = 1, 50 do
			local item = player:getItemById(entry.id, true)
			if not item then
				break
			end
			item:remove()
		end
	end
end

local function zeroMoney(player)
	local money = player:getMoney()
	if money > 0 then
		player:removeMoney(money)
	end
	player:setBankBalance(0)
end

local function spawnTrader(player)
	local base = player:getPosition()
	for _, offset in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 } }) do
		local pos = Position(base.x + offset[1], base.y + offset[2], base.z)
		local npc = Game.createNpc(NPC_NAME, pos)
		if npc then
			npc:setMasterPos(pos)
			return npc
		end
	end
	return nil
end

local function stateLine(player, tag)
	local parts = { "state", "tag=" .. (tag or "-") }
	for _, entry in ipairs(ITEMS) do
		parts[#parts + 1] = string.format("%s=%d", entry.key, player:getItemCount(entry.id))
	end
	parts[#parts + 1] = "money=" .. player:getMoney()
	parts[#parts + 1] = "bank=" .. player:getBankBalance()
	parts[#parts + 1] = "npc=" .. (findTrader(player) and 1 or 0)
	return table.concat(parts, " ")
end

qsE2E.onSay = function(player, words, param)
	local name = player:getName()
	if not name:match("%d+$") then
		return true
	end

	local args = param:split(" ")
	local command = (args[1] or ""):lower()

	if command == "setup" then
		removeSeededItems(player)
		zeroMoney(player)
		removeTrader(player)

		-- o char de teste tem cap de noob (nem os 5 axes cabem: addItem com
		-- canDropOnMap derruba o excesso no chao em silencio)
		if player:getStorageValue(STORAGE_ORIGINAL_CAP) <= 0 then
			player:setStorageValue(STORAGE_ORIGINAL_CAP, player:getCapacity())
		end
		player:setCapacity(500000) -- 5000 oz

		local npc = spawnTrader(player)
		for _, entry in ipairs(ITEMS) do
			for _ = 1, entry.count do
				player:addItem(entry.id, 1)
			end
		end

		reply(player, "setup ok=" .. (npc and 1 or 0))
		reply(player, stateLine(player, "setup"))
	elseif command == "trade" then
		local npc = findTrader(player)
		if npc then
			npc:openShopWindow(player)
			reply(player, "trade ok=1")
		else
			reply(player, "trade ok=0")
		end
	elseif command == "state" then
		reply(player, stateLine(player, args[2]))
	elseif command == "clean" then
		removeSeededItems(player)
		zeroMoney(player)

		local originalCap = player:getStorageValue(STORAGE_ORIGINAL_CAP)
		if originalCap > 0 then
			player:setCapacity(originalCap)
			player:setStorageValue(STORAGE_ORIGINAL_CAP, -1)
		end

		local removed = removeTrader(player)
		reply(player, "clean npcremoved=" .. removed)
		reply(player, stateLine(player, "clean"))
	else
		reply(player, "err comando desconhecido")
	end

	return true
end

qsE2E:separator(" ")
qsE2E:groupType("normal")
qsE2E:register()
