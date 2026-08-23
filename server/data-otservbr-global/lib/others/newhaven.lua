-- Newhaven: a ilha de iniciante do update 15.12, que substituiu a Dawnport.
--
-- Port do datapack do crystalserver (github.com/zimbadev/crystalserver), que e o
-- unico fork 15.25 com a ilha implementada — o otservbr 3.6.1 nem o mapa tem. As
-- coordenadas sao as oficiais e batem com a ilha transplantada aqui.
--
-- O kit inicial NAO e o do send_first_items.lua (aquele e do fluxo antigo, que
-- nascia direto no continente ja com vocacao). Aqui o personagem nasce sem
-- vocacao e so recebe equipamento depois de escolher uma, no altar da ilha.

Newhaven = Newhaven or {}

Newhaven.templePosition = Position(32544, 32515, 7)
-- O SQM ao SUL do buraco (o item 51921 em 32533,32513, por onde o naufrago sai).
-- Nascer em cima do buraco nao serve: e' o tile que o movements_init bloqueia.
Newhaven.beachPosition = Position(32533, 32514, 7)
Newhaven.vocationPosition = Position(32544, 32515, 7) -- pos-escolha de vocacao
Newhaven.minLevelToLeave = 8

-- A tocha do kit comeca APAGADA: o naufrago acende quando precisar. A arte
-- moderna (34016/34017) nao tem versao escura — conferido no appearances, as duas
-- tem brightness 7 — entao a apagada e' a classica 2920, e o actionId abaixo marca
-- que aquela tocha e' do kit, para acender devolver a arte moderna em vez da 2921
-- (que tem duration e queima ate sumir). Quem alterna e' o decay_to.lua.
local TOCHA_APAGADA = 2920
local TOCHA_AID = 34017

Newhaven.starterItems = {
	[VOCATION.BASE_ID.SORCERER] = {
		items = {
			{ 3355, 1, CONST_SLOT_HEAD }, -- leather helmet
			{ 3561, 1, CONST_SLOT_ARMOR }, -- jacket
			{ 3559, 1, CONST_SLOT_LEGS }, -- leather legs
			{ 3552, 1, CONST_SLOT_FEET }, -- leather boots
			{ TOCHA_APAGADA, 1, CONST_SLOT_AMMO }, -- tocha (apagada; acende no uso)
			{ 21400, 1, CONST_SLOT_RIGHT }, -- spellbook of the novice
			{ 21348, 1, CONST_SLOT_LEFT }, -- the scorcher
		},
		container = {
			{ 268, 10 }, -- mana potion
			{ 266, 2 }, -- health potion
			{ 3031, 50 }, -- gold coins
			{ 3578, 1 }, -- fish
			{ 21351, 1 }, -- light stone shower rune
			{ 3003, 1 }, -- rope (estilo RubinOT: o naufrago ja sai equipado p/ explorar)
			{ 3457, 1 }, -- shovel
		},
	},
	[VOCATION.BASE_ID.DRUID] = {
		items = {
			{ 3355, 1, CONST_SLOT_HEAD },
			{ 3561, 1, CONST_SLOT_ARMOR },
			{ 3559, 1, CONST_SLOT_LEGS },
			{ 3552, 1, CONST_SLOT_FEET },
			{ TOCHA_APAGADA, 1, CONST_SLOT_AMMO },
			{ 21400, 1, CONST_SLOT_RIGHT }, -- spellbook of the novice
			{ 21350, 1, CONST_SLOT_LEFT }, -- the chiller
		},
		container = {
			{ 268, 10 },
			{ 266, 2 },
			{ 3031, 50 },
			{ 3578, 1 },
			{ 21351, 1 },
			{ 3003, 1 }, -- rope
			{ 3457, 1 }, -- shovel
		},
	},
	[VOCATION.BASE_ID.PALADIN] = {
		items = {
			{ 3355, 1, CONST_SLOT_HEAD },
			{ 3561, 1, CONST_SLOT_ARMOR },
			{ 3559, 1, CONST_SLOT_LEGS },
			{ 3552, 1, CONST_SLOT_FEET },
			{ TOCHA_APAGADA, 1, CONST_SLOT_AMMO },
			{ 3350, 1, CONST_SLOT_LEFT }, -- bow
			{ 35562, 1, CONST_SLOT_RIGHT }, -- quiver (recebe as flechas abaixo)
		},
		container = {
			{ 268, 7 },
			{ 266, 5 },
			{ 3031, 50 },
			{ 3578, 1 },
			{ 3003, 1 }, -- rope
			{ 3457, 1 }, -- shovel
		},
	},
	[VOCATION.BASE_ID.KNIGHT] = {
		items = {
			{ 3355, 1, CONST_SLOT_HEAD },
			{ 3561, 1, CONST_SLOT_ARMOR },
			{ 3559, 1, CONST_SLOT_LEGS },
			{ 3552, 1, CONST_SLOT_FEET },
			{ TOCHA_APAGADA, 1, CONST_SLOT_AMMO },
			{ 3272, 1, CONST_SLOT_LEFT }, -- rapier
			{ 3412, 1, CONST_SLOT_RIGHT }, -- wooden shield
		},
		container = {
			{ 268, 2 },
			{ 266, 10 },
			{ 3031, 50 },
			{ 3578, 1 },
			{ 3003, 1 }, -- rope
			{ 3457, 1 }, -- shovel
		},
	},
	[VOCATION.BASE_ID.MONK] = {
		items = {
			{ 3355, 1, CONST_SLOT_HEAD },
			{ 3561, 1, CONST_SLOT_ARMOR },
			{ 3559, 1, CONST_SLOT_LEGS },
			{ 3552, 1, CONST_SLOT_FEET },
			{ TOCHA_APAGADA, 1, CONST_SLOT_AMMO },
			{ 50166, 1, CONST_SLOT_LEFT }, -- simple jo staff
		},
		container = {
			{ 268, 5 },
			{ 266, 7 },
			{ 3031, 50 },
			{ 3578, 1 },
			{ 3003, 1 }, -- rope
			{ 3457, 1 }, -- shovel
		},
	},
}

-- Outfit por vocacao. Escolher a classe no altar troca a roupa do personagem —
-- sem isso o naufrago sai de Knight vestido de Hunter, que e' o look do sample.
-- Os pares sao {macho, femea} dos looktypes classicos; o Monk usa o outfit
-- proprio dele (1824/1825), do update 15.20.
--
-- Summoner (133/141) esta marcado como premium="yes" no outfits.xml: o jogador
-- FICA com ele (o servidor manda o look), mas uma conta free nao consegue
-- reescolhe-lo na janela de outfit. Se isso incomodar, troque o Druid para
-- Mage (130/138), que e' livre.
Newhaven.vocationOutfit = {
	[VOCATION.BASE_ID.SORCERER] = { 130, 138 }, -- Mage
	[VOCATION.BASE_ID.DRUID] = { 133, 141 }, -- Summoner
	[VOCATION.BASE_ID.PALADIN] = { 129, 137 }, -- Hunter
	[VOCATION.BASE_ID.KNIGHT] = { 131, 139 }, -- Knight
	[VOCATION.BASE_ID.MONK] = { 1824, 1825 }, -- Monk
}

-- Veste o outfit da vocacao, preservando as cores que o jogador ja tinha.
function Newhaven.applyVocationLook(player)
	if not player then
		return false
	end
	local par = Newhaven.vocationOutfit[player:getVocation():getBaseId()]
	if not par then
		return false
	end

	-- getSex(): 1 macho, 0 femea
	local look = player:getSex() == 1 and par[1] or par[2]
	-- addOutfit primeiro: sem possuir o outfit, ele volta ao anterior no
	-- proximo relog (o servidor valida o look contra a lista do jogador).
	player:addOutfit(look)

	local outfit = player:getOutfit()
	outfit.lookType = look
	player:setOutfit(outfit)
	return true
end

local QUIVER_ID = 35562
local ARROW_ID = 3447

-- Entrega o equipamento da vocacao. Idempotente pela storage: o fluxo chama isto
-- de tres lugares (login, altar de vocacao e o addEvent que espera a escolha),
-- entao sem a trava o jogador ganharia tres kits.
function Newhaven.giveStarterItems(player)
	if not player or player:getStorageValue(Storage.Quest.U15_12.Newhaven.StarterItems) > 0 then
		return false
	end

	local starter = Newhaven.starterItems[player:getVocation():getBaseId()]
	if not starter then
		return false
	end

	local quiver
	for _, entry in ipairs(starter.items) do
		local created = player:addItem(entry[1], entry[2], true, 1, entry[3])
		if created and entry[1] == QUIVER_ID then
			quiver = created
		end
		if created and entry[1] == TOCHA_APAGADA then
			-- sem a marca, acender daria a tocha classica que queima ate acabar
			created:setActionId(TOCHA_AID)
		end
	end

	if quiver then
		quiver:addItem(ARROW_ID, 100)
		quiver:addItem(ARROW_ID, 100)
	end

	local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
	if not backpack then
		backpack = player:addItem(2854, 1, true, 1, CONST_SLOT_BACKPACK)
	end
	if backpack then
		for _, entry in ipairs(starter.container) do
			backpack:addItem(entry[1], entry[2])
		end
	end

	player:setStorageValue(Storage.Quest.U15_12.Newhaven.StarterItems, 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You received your starter equipment.")
	return true
end

-- Morador da ilha: quem RESIDE nela. E pelo town, nao pela vocacao — vocacao
-- NONE tambem e a de personagem de Rookgaard e de conta de teste antiga, e essas
-- nao podem ser arrastadas para a praia nem perder o kit do fluxo velho.
-- Quem embarca com a Anna troca de town e deixa de ser morador na mesma hora.
-- GM fica de fora: personagem com acesso resolve a propria vida.
function Newhaven.isIslander(player)
	if not player or player:getGroup():getAccess() then
		return false
	end
	local town = player:getTown()
	if town and town:getId() == TOWNS_LIST.NEWHAVEN then
		return true
	end
	-- Sem vocacao e ja marcado como morador: e alguem que a ilha pegou antes do
	-- town ser trocado na mao (comando de GM, migracao). Continua sendo dela.
	return player:getVocation():getBaseId() == VOCATION.BASE_ID.NONE
		and player:getStorageValue(Storage.Quest.U15_12.Newhaven.Citizen) == 1
end
