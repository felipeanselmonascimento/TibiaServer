-- Loot Pouch (item 23721) no modelo do RubinOT: a bolsa que a auto loot enche.
--
-- No cliente deles a pouch nao e uma "bolsa de moedas" — e o interruptor da auto
-- loot. Clique direito nela e o menu oferece "Enable/Disable auto loot"
-- (gameinterface.lua ~1328, portado aqui), que manda `updateLootContainer(6, 0|1,
-- pos)`. Os tres pontos de apoio no cliente deles sao `Item:isLootPouch()`,
-- `Item:getLootPouchState()` (0 desligada, 1 ligada, 255 = nao mostrar a opcao) e
-- o proprio `g_game.updateLootContainer`.
--
-- ## Por que extended opcode e nao a acao 6 do 0x90
--
-- A acao 6 do pacote 0x90 JA EXISTE no Canary: e `playerOpenManagedContainer`
-- (abrir o container de obtain). O RubinOT reaproveitou o numero porque o server
-- deles e outro; aqui, tomar o 6 quebraria um recurso oficial que funciona. Como
-- todo o resto do port custom deste projeto (opcodes 110-115), a ponte vai por
-- extended opcode — e de quebra nao precisa de C++ novo, entao roda na imagem
-- stock do VPS.
--
-- ## O motor ja existe, so estava desligado
--
-- `Player::checkAutoLoot(isBoss)` (player.cpp) le o KV `features/autoloot` — o
-- mesmo que a talkaction `!autoloot` grava — e o `Creature::onDeath`
-- (creature.cpp ~808) chama `playerQuickLootCorpse` quando ele devolve true e o
-- corpo esta alcancavel. Ou seja: o loot ja cai sozinho nos containers geridos do
-- quick loot, respeitando a white/blacklist. O que faltava era
--   1. `autoLoot = true` no config (vinha false, entao checkAutoLoot cortava tudo);
--   2. `toggleGoldPouchAllowAnything = true`, senao a pouch so aceita as tres
--      moedas e a auto loot nao teria onde por o resto;
--   3. este arquivo, para a pouch acender/apagar o mesmo interruptor.
--
-- Estado e o do `!autoloot`, entao os dois caminhos ficam sempre em sincronia:
-- 0 = desligada, 1 = ligada (sem boss), 2 = ligada inclusive boss. O menu da
-- pouch manda 0/1; quem quiser incluir boss usa `!autoloot all` e o menu passa a
-- mostrar "Disable" (qualquer valor > 0 conta como ligada).

local OPCODE = 116
local POUCH_ID = 23721

local STATE_UNAVAILABLE = 255

local function pouchState(player)
	-- 255: sem pouch, ou a auto loot desligada no servidor / barrada pelo VIP.
	-- O cliente esconde a opcao do menu de contexto nesse caso, que e o mesmo
	-- que o RubinOT faz (getLootPouchState() ~= 255 e a guarda deles).
	if not configManager.getBoolean(configKeys.AUTOLOOT) then
		return STATE_UNAVAILABLE
	end

	if configManager.getBoolean(configKeys.VIP_SYSTEM_ENABLED)
		and configManager.getBoolean(configKeys.VIP_AUTOLOOT_VIP_ONLY)
		and not player:isVip() then
		return STATE_UNAVAILABLE
	end

	if not player:getLootPouch() then
		return STATE_UNAVAILABLE
	end

	local value = player:getFeature(Features.AutoLoot)

	return (value and value > 0) and 1 or 0
end

local function sendState(player)
	local msg = NetworkMessage()
	msg:addByte(0x32) -- GameServerExtendedOpcode
	msg:addByte(OPCODE)
	-- Nao usa Player.sendExtendedOpcode: o helper recusa quando o client se
	-- apresenta com OS de cliente oficial (isUsingOtClient), e o nosso launcher
	-- faz exatamente isso. Mesmo motivo do market_avg_prices.
	msg:addString(string.format("state:%d", pouchState(player)), "lootPouch - state")
	msg:sendToPlayer(player)
	msg:delete()
end

-- O KV tem mais de um dono: a talkaction `!autoloot` mexe no MESMO interruptor.
-- Sem um push dali, o menu de contexto continuava mostrando o estado velho ate' o
-- relog. Global de proposito: e' o unico jeito de um revscript chamar o outro.
function LootPouchPushState(player)
	if player then
		sendState(player)
	end
end

local lootPouch = CreatureEvent("LootPouch")

function lootPouch.onExtendedOpcode(player, opcode, buffer)
	if opcode ~= OPCODE then
		return true
	end

	local wanted = buffer:match("^set:(%d)$")

	if wanted then
		if pouchState(player) == STATE_UNAVAILABLE then
			-- o cliente nao deveria nem ter mostrado a opcao; responder o estado
			-- real recoloca os dois lados em sincronia sem mensagem de erro
			sendState(player)
			return true
		end

		wanted = tonumber(wanted)

		-- `!autoloot all` (2) nao pode ser rebaixado para 1 por um clique que
		-- pediu "ligar": so mexe quando o valor pedido muda o ligado/desligado
		local current = player:getFeature(Features.AutoLoot) or 0

		if wanted == 0 then
			player:setFeature(Features.AutoLoot, 0)
		elseif current == 0 then
			player:setFeature(Features.AutoLoot, 1)
		end

		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, wanted == 0
			and "Auto loot is now disabled."
			or "Auto loot is now enabled. Loot goes into your loot pouch.")
	end

	sendState(player)
	return true
end

lootPouch:register()

-- O registro fica no objeto Player, entao sobrevive a reconexao/takeover.
local lootPouchLogin = CreatureEvent("LootPouchLogin")

function lootPouchLogin.onLogin(player)
	player:registerEvent("LootPouch")
	return true
end

lootPouchLogin:register()

-- NAO registrar MoveEvent de equip/deequip nesta bolsa. Foi tentado (para
-- empurrar o estado quando ela entra/sai) e o servidor passou a responder
-- "Sorry, not possible." ao ABRIR a pouch: item com moveevent de equip vira
-- equipamento aos olhos do playerUseItem, e o clique deixa de abrir o container.
--
-- Nao faz falta: quem precisa de push e' (a) o login, (b) o proprio toggle e o
-- !autoloot, e (c) a compra na loja (libs/gamestore/purchases.lua). Perder a
-- pouch nao precisa de aviso -- sem o item nao ha menu de contexto para mostrar
-- opcao nenhuma, e o proximo login ja traz o estado certo.
