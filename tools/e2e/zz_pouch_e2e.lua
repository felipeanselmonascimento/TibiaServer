-- TEMPORARIO (probe E2E da Loot Pouch / gold pouch 23721): semeia o cenario e
-- responde o estado do servidor por mensagem de texto.
--
-- So responde a chars de conta de teste (nome termina em numero: "Knight 1").
-- Instalado/removido pelo run_pouch_probe.ps1 -- nao deixar no datapack.
--
-- Comandos (say):
--   !pouchtest reset [coins]  remove a pouch, zera/repoe coins, garante premium
--   !pouchtest state          dump do estado (uma linha "E2EPOUCH state ...")
--   !pouchtest seed           coloca 100 gold + 5 platinum + 1 rope na mochila
--   !pouchtest corpse         cria uma bag no chao com 77 gold + 1 rope
--   !pouchtest clean          remove pouch, itens semeados, bag do chao e coins
--   !pouchtest autoloot [0|1|2]  le/grava o KV features/autoloot (o mesmo do
--                             !autoloot e do menu de contexto da pouch)
--   !pouchtest fill [n]       poe n itens distintos na pouch (prova que ela passa
--                             dos 32 slots de UMA pagina)
--   !pouchtest killfar [n]    igual ao kill, mas com o rat a n SQMs (padrao 12) e
--                             SEM caminho a pe -- prova que a pouch colhe longe
--   !pouchtest kill           cria um rat colado no jogador e o mata COM O
--                             JOGADOR como causador (senao nao ha dono do loot
--                             e a auto loot nem e consultada), com 1 gold e 1
--                             rope de loot garantidos
--
-- O canal de resposta e' MESSAGE_EVENT_ADVANCE com prefixo "E2EPOUCH " -- o
-- probe do client le pelo onTextMessage. Formato key=value (SEM chaves: "{}"
-- no texto vira marcador de item colorido no protocolo 1200+).

local GOLD_POUCH = 23721
local BAG = 1987
local ROPE = 3003
local COIN_IDS = { 3031, 3035, 3043 } -- gold, platinum, crystal
local SEED = { [3031] = 100, [3035] = 5, [ROPE] = 1 }
local CORPSE_GOLD = 77

local pouchE2E = TalkAction("!pouchtest")

local function reply(player, text)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "E2EPOUCH " .. text)
end

local function dumpContainer(container)
	if not container then
		return "-"
	end

	local parts = {}
	for index = 0, container:getSize() - 1 do
		local item = container:getItem(index)
		if item then
			parts[#parts + 1] = string.format("%d:%d", item:getId(), item:getCount() or 1)
		end
	end

	return #parts > 0 and table.concat(parts, ",") or "-"
end

local function asContainer(item)
	if not item then
		return nil
	end
	-- itens container ja voltam como userdata Container; getContainer cobre o resto
	if item.getSize then
		return item
	end
	return item.getContainer and item:getContainer() or nil
end

local function findPouch(player)
	return player:getItemById(GOLD_POUCH, true)
end

local function removePouches(player)
	local removed = 0
	for _ = 1, 10 do
		local pouch = findPouch(player)
		if not pouch then
			break
		end
		pouch:remove()
		removed = removed + 1
	end
	return removed
end

local function groundBag(player)
	local tile = Tile(player:getPosition())
	if not tile then
		return nil
	end
	for _, item in ipairs(tile:getItems() or {}) do
		if item:getId() == BAG then
			return item
		end
	end
	return nil
end

-- corpos de monstro no chao do jogador: o teste de auto loot compara "loot ficou
-- no corpo" contra "loot foi para a pouch", entao precisa enxergar o corpo.
-- LOOT DETERMINISTICO no rat: `Monster:setLoot` NAO existe -- quem tem loot e o
-- MonsterType (addLoot com um objeto Loot). A mudanca e' em memoria e o runner
-- reinicia o servidor no fim, entao nao vaza para o datapack.
-- ultimo `killfar`: o gate em C++ olha a posicao DO CORPO, entao e' isso que
-- precisa constar do dump de estado (mensagem solta se perde: o `say` do
-- queryState zera a caixa de mensagens do probe antes da leitura)
local ULTIMO_CORPO_ALCANCAVEL = "-"
local ULTIMO_KILLFAR = "-"

local function patchRatLoot()
	local monsterType = MonsterType("Rat")

	if monsterType and not LOOT_PATCHED then
		for _, id in ipairs({ 3031, ROPE }) do
			local loot = Loot()
			loot:setId(id)
			loot:setMinCount(1)
			loot:setMaxCount(1)
			loot:setChance(100000)   -- 100%
			monsterType:addLoot(loot)
		end

		LOOT_PATCHED = true
	end
end

local function corpsesAt(player)
	-- OS 9 TILES, nao so o do jogador: o `Game.createMonster(..., force)` pode
	-- por o rat num tile vizinho, e ai o corpo cai la -- o teste dava corpos=0
	-- de vez em quando so por isso.
	local origem = player:getPosition()
	local found = {}

	for dx = -1, 1 do
		for dy = -1, 1 do
			local tile = Tile(Position(origem.x + dx, origem.y + dy, origem.z))

			for _, item in ipairs(tile and tile:getItems() or {}) do
				local container = item.getSize and item or (item.getContainer and item:getContainer())
				if container and item:getId() ~= BAG then
					found[#found + 1] = container
				end
			end
		end
	end

	return found
end

local function countCorpses(player)
	return #corpsesAt(player)
end

local function sendState(player, tag)
	local pouch = findPouch(player)
	local pouchContainer = asContainer(pouch)
	local inbox = asContainer(player:getStoreInbox())
	local backpack = asContainer(player:getSlotItem(CONST_SLOT_BACKPACK))
	local bag = asContainer(groundBag(player))

	-- ATENCAO: a loja NAO gasta so o pool "normal". Oferta com coinType
	-- Transferable cai em removeTransferableAndTibiaCoins, que tira dos
	-- transferable PRIMEIRO -- medir so getTibiaCoins da a impressao de que a
	-- compra saiu de graca. O que conta e o total.
	local coins = player:getTibiaCoins() or 0
	local transferable = player:getTransferableCoins() or 0

	reply(player, string.format(
		"state tag=%s coins=%d tcoins=%d total=%d premium=%d pouch=%d pouchsize=%d pouchcap=%d pouchitems=%s inbox=%s bp=%s bag=%s lootpouch=%d autoloot=%d corpses=%d corpoalcancavel=%s killfar=%s",
		tag or "-",
		coins,
		transferable,
		coins + transferable,
		player:getPremiumDays() or 0,
		pouch and 1 or 0,
		pouchContainer and pouchContainer:getSize() or -1,
		pouchContainer and pouchContainer:getCapacity() or -1,
		dumpContainer(pouchContainer),
		dumpContainer(inbox),
		dumpContainer(backpack),
		bag and dumpContainer(bag) or "-",
		player:getLootPouch() and 1 or 0,
		player:getFeature(Features.AutoLoot) or 0,
		countCorpses(player),
		ULTIMO_CORPO_ALCANCAVEL,
		ULTIMO_KILLFAR
	))
end

local function removeSeeded(player)
	local removed = 0
	for id in pairs(SEED) do
		local count = player:getItemCount(id)
		if count > 0 and player:removeItem(id, count) then
			removed = removed + count
		end
	end
	for _, id in ipairs(COIN_IDS) do
		local count = player:getItemCount(id)
		if count > 0 and player:removeItem(id, count) then
			removed = removed + count
		end
	end
	return removed
end

local function removeGroundBag(player)
	local bag = groundBag(player)
	if bag then
		bag:remove()
		return 1
	end
	return 0
end

function pouchE2E.onSay(player, words, param)
	-- guarda: so chars de conta de teste
	if not player:getName():match("%d$") then
		return true
	end

	local args = {}
	for word in (param or ""):gmatch("%S+") do
		args[#args + 1] = word:lower()
	end

	local command = args[1] or "state"

	if command == "reset" then
		local coins = tonumber(args[2]) or 1000
		local removedPouch = removePouches(player)
		removeSeeded(player)
		removeGroundBag(player)

		local current = player:getTibiaCoins() or 0
		if current > 0 then
			player:removeTibiaCoins(current)
		end
		if coins > 0 then
			player:addTibiaCoins(coins)
		end

		-- guarda o saldo transferivel: a loja gasta ele PRIMEIRO
		-- (removeTransferableAndTibiaCoins) e o probe compra 2x por rodada --
		-- sem devolver no clean, cada execucao drenava a conta de teste
		player:kv():set("e2e-pouch-tcoins", player:getTransferableCoins() or 0)

		local premiumAdded = 0
		if (player:getPremiumDays() or 0) <= 0 then
			player:addPremiumDays(1)
			premiumAdded = 1
		end

		reply(player, string.format("reset pouchremoved=%d premiumadded=%d", removedPouch, premiumAdded))
		sendState(player, "reset")
	elseif command == "seed" then
		local added = {}
		for id, count in pairs(SEED) do
			added[#added + 1] = string.format("%d:%d", id, player:addItem(id, count) and count or 0)
		end
		reply(player, "seed added=" .. table.concat(added, ","))
		sendState(player, "seed")
	elseif command == "fill" then
		-- Prova que a pouch NAO e uma bag de 32: o `size() >= capacity()` do
		-- container.cpp e' pulado quando `hasPagination()`, entao ela cresce e
		-- pagina; o teto de verdade e o lootPouchMaxLimit (2000 itens no total).
		local wanted = tonumber(args[2]) or 40
		local pouch = asContainer(findPouch(player))

		if not pouch then
			reply(player, "fill error=sem pouch")
			return true
		end

		-- ISOLAR A VARIAVEL: item dentro da pouch continua pesando na CAPACIDADE
		-- do personagem. Sem levantar a cap, o teste parava em 16 ropes e parecia
		-- que o limite era do container -- que e' justamente o que se quer medir.
		local capBefore = player:getCapacity()
		player:setCapacity(1000000)

		local added = 0
		for _ = 1, wanted do
			-- `container:addItem(itemId, ...)` recebe o ID, nao um item criado
			-- (Game.createItem devolve userdata e o addItem o rejeita em silencio).
			-- Rope nao empilha, entao cada uma ocupa um slot proprio.
			if pouch:addItem(ROPE, 1) then
				added = added + 1
			end
		end

		local peak = pouch:getSize()

		-- DESFAZ a medicao: as ropes ficariam pesando na capacidade do char e as
		-- fases seguintes (quick loot / auto loot) nao conseguiriam mais recolher
		-- nada. O numero que interessa e o `peak`, medido com elas dentro.
		for index = pouch:getSize() - 1, 0, -1 do
			local item = pouch:getItem(index)
			if item and item:getId() == ROPE then
				item:remove()
			end
		end

		player:setCapacity(capBefore)

		reply(player, string.format("fill added=%d size=%d capacity=%d sobrou=%d",
			added, peak, pouch:getCapacity(), pouch:getSize()))
		sendState(player, "fill")
	elseif command == "autoloot" then
		local wanted = tonumber(args[2])

		if wanted then
			player:setFeature(Features.AutoLoot, wanted)

			-- mesmo push que a talkaction !autoloot de verdade faz: sem ele o
			-- menu de contexto fica com o estado velho ate' o relog
			if LootPouchPushState then
				LootPouchPushState(player)
			end
		end

		reply(player, string.format("autoloot value=%d",
			player:getFeature(Features.AutoLoot) or 0))
		sendState(player, "autoloot")
	elseif command == "kill" then
		-- limpa corpo de rodada anterior para a contagem nao mentir
		for _, corpse in ipairs(corpsesAt(player)) do
			corpse:remove()
		end

		local monster = Game.createMonster("Rat", player:getPosition(), false, true)

		if not monster then
			reply(player, "kill error=nao criou o rat")
			return true
		end

		-- LOOT DETERMINISTICO: o rat solta cheese/gold no dado, e um E2E nao pode
		-- depender disso. `Monster:setLoot` NAO existe -- quem tem loot e o
		-- MonsterType (addLoot com um objeto Loot). A mudanca e em memoria e o
		-- runner reinicia o servidor no fim, entao nao vaza para o datapack.
		patchRatLoot()

		monster:setMaxHealth(50)
		monster:addHealth(50)

		-- COM O JOGADOR COMO CAUSADOR: `monster:remove()` nao larga loot e
		-- `addHealth(-n)` sem atacante deixa o corpo sem dono -- nos dois casos o
		-- Creature::onDeath nem chega no checkAutoLoot. O combat:execute com o
		-- player de caster resolve os dois.
		--
		-- Formula no formato dos spells de ataque do datapack: (mina, minb, maxa,
		-- maxb) NEGATIVOS. Positivo vira CURA, e o bicho fica vivo -- foi o que
		-- deixou corpses=0 na primeira versao deste teste.
		local combat = Combat()
		combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
		combat:setParameter(COMBAT_PARAM_BLOCKARMOR, 1)
		combat:setFormula(COMBAT_FORMULA_DAMAGE, -9999, -9999, -9999, -9999)

		local monsterId = monster:getId()
		local executed = combat:execute(player, Variant(monsterId))
		local survivor = Monster(monsterId)

		reply(player, string.format("kill done=1 executed=%s alive=%s hp=%d",
			tostring(executed), survivor and "1" or "0",
			survivor and survivor:getHealth() or -1))
		-- o loot cai no onDeath e a auto loot roda num addEvent do dispatcher:
		-- o estado tem que ser lido DEPOIS, nao no mesmo tick
		addEvent(function(playerId)
			local target = Player(playerId)
			if target then
				sendState(target, "kill")
			end
		end, 700, player:getId())
	elseif command == "killfar" then
		-- CORPO INALCANCAVEL, encenado como acontece de verdade numa cacada: o
		-- alvo morre no meio do bando e o jogador nao tem por onde chegar nele.
		--
		-- Tentou-se antes achar um tile "visivel e sem caminho" (agua, abismo,
		-- outro andar): nao existe nenhum num raio de 45 do templo de Thais, e o
		-- `force=true` ainda REALOCAVA o rat para um tile valido -- o corpo caia
		-- perto, alcancavel, e o teste passava medindo o caminho ANTIGO. Cercar
		-- e deterministico: o gate do C++ pede caminho ate 1 SQM do corpo
		-- (maxTargetDist=1) e criatura bloqueia tile.
		local dist = tonumber(args[2]) or 5
		local origem = player:getPosition()
		local alvoPos = Position(origem.x + dist, origem.y, origem.z)

		for _, corpse in ipairs(corpsesAt(player)) do
			corpse:remove()
		end

		patchRatLoot()

		local monster = Game.createMonster("Rat", alvoPos, false, true)

		if not monster then
			reply(player, "killfar error=nao criou o alvo")
			return true
		end

		alvoPos = monster:getPosition()

		-- cerca: os 8 vizinhos do alvo
		local cerca = {}
		for dx = -1, 1 do
			for dy = -1, 1 do
				if dx ~= 0 or dy ~= 0 then
					local m = Game.createMonster("Rat", Position(alvoPos.x + dx, alvoPos.y + dy, alvoPos.z), false, true)
					if m then
						cerca[#cerca + 1] = m:getId()
					end
				end
			end
		end

		local semCaminho = player:getPathTo(alvoPos, 0, 1, true, true, 0) and 0 or 1

		monster:setMaxHealth(50)
		monster:addHealth(50)

		local monsterId = monster:getId()
		local combat = Combat()
		combat:setParameter(COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
		combat:setParameter(COMBAT_PARAM_BLOCKARMOR, 1)
		combat:setFormula(COMBAT_FORMULA_DAMAGE, -9999, -9999, -9999, -9999)
		combat:execute(player, Variant(monsterId))

		-- O C++ mede o caminho DEPOIS da morte (o tile do alvo fica livre). E' esse
		-- o numero que decide o modo `remote`, nao o de antes.
		local semCaminhoDepois = player:getPathTo(alvoPos, 0, 1, true, true, 0) and 0 or 1
		local survivor = Monster(monsterId)

		ULTIMO_KILLFAR = string.format("d%d_cerca%d_antes%d_depois%d_vivo%s",
			dist, #cerca, semCaminho, semCaminhoDepois, survivor and "1" or "0")

		addEvent(function(playerId, ids, corpoX, corpoY, corpoZ)
			local target = Player(playerId)

			ULTIMO_CORPO_ALCANCAVEL = target and target:getPathTo(Position(corpoX, corpoY, corpoZ), 0, 1, true, true, 0)
				and 1 or 0

			-- tira a cerca DEPOIS de medir, senao o mapa fica com 8 rats soltos
			for _, id in ipairs(ids) do
				local m = Monster(id)
				if m then
					m:remove()
				end
			end

			if target then
				sendState(target, "killfar")
			end
		end, 900, player:getId(), cerca, alvoPos.x, alvoPos.y, alvoPos.z)
	elseif command == "corpse" then
		removeGroundBag(player)

		local bag = Game.createItem(BAG, 1, player:getPosition())
		local container = asContainer(bag)
		if not container then
			reply(player, "corpse error=nao criou a bag")
			return true
		end

		container:addItem(3031, CORPSE_GOLD)
		container:addItem(ROPE, 1)
		reply(player, string.format("corpse id=%d gold=%d", BAG, CORPSE_GOLD))
		sendState(player, "corpse")
	elseif command == "clean" then
		local removedPouch = removePouches(player)
		local removedItems = removeSeeded(player)
		local removedBag = removeGroundBag(player)
		local current = player:getTibiaCoins() or 0
		if current > 0 then
			player:removeTibiaCoins(current)
		end

		-- devolve o transferivel gasto nas compras do teste
		local before = tonumber(player:kv():get("e2e-pouch-tcoins") or 0) or 0
		local now = player:getTransferableCoins() or 0
		local refunded = 0
		if before > now then
			refunded = before - now
			player:addTransferableCoins(refunded)
		end

		reply(player, string.format("clean pouch=%d items=%d bag=%d refund=%d", removedPouch, removedItems, removedBag, refunded))
		sendState(player, "clean")
	else
		sendState(player, args[2] or "state")
	end

	return true
end

-- ARMADILHA: sem separator(" ") o Canary so aceita a talkaction SEM parametro
-- (o default e '"' e TalkActions::checkWord rejeita qualquer param diferente
-- dele) -- os comandos com argumento sumiam em silencio
pouchE2E:separator(" ")
pouchE2E:groupType("normal")
pouchE2E:register()
