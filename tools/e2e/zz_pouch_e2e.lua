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
		"state tag=%s coins=%d tcoins=%d total=%d premium=%d pouch=%d pouchsize=%d pouchcap=%d pouchitems=%s inbox=%s bp=%s bag=%s lootpouch=%d",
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
		player:getLootPouch() and 1 or 0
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
