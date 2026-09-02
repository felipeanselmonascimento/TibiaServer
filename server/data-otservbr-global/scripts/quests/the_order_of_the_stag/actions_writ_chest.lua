-- The Order of the Stag (15.20): o bau congelado sob a catedral de Bounac.
-- O bau e criado no boot (a sala veio do mapa oficial, sem itens de quest).
-- Abrir com Writ == 1 rende o writ da familia Etzel; a sala e selada por dentro,
-- entao a magia que abriu o caminho devolve o jogador ao andar de cima.

local STAG = Storage.Quest.U15_20.TheOrderOfTheStag
local CHEST_POS = Position(32403, 32468, 5)
local CHEST_AID = 58202
local CATHEDRAL_UP = Position(32402, 32468, 4)

local chest = Action()
function chest.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local writ = player:getStorageValue(STAG.Writ)
	if writ == 1 then
		local writItem = player:addItem(3507, 1) -- pergaminho: o writ dos Etzel
		if writItem then
			writItem:setAttribute(ITEM_ATTRIBUTE_NAME, "writ of the Etzel family")
			writItem:setAttribute(ITEM_ATTRIBUTE_DESCRIPTION, "A frost-covered writ, sealed with the stag crest of the Etzels. Kesar the Younger wants it back.")
		end
		player:setStorageValue(STAG.Writ, 2)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You retrieve a frost-covered writ from the chest. The magic that let you in begins to pull you back up...")
		CHEST_POS:sendMagicEffect(CONST_ME_ICEATTACK)
		local playerId = player:getId()
		addEvent(function()
			local p = Player(playerId)
			if p then
				p:teleportTo(CATHEDRAL_UP)
				CATHEDRAL_UP:sendMagicEffect(CONST_ME_TELEPORT)
			end
		end, 3000)
	elseif writ >= 2 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The chest is empty. The magic pulls you back up...")
		local playerId = player:getId()
		addEvent(function()
			local p = Player(playerId)
			if p then
				p:teleportTo(CATHEDRAL_UP)
				CATHEDRAL_UP:sendMagicEffect(CONST_ME_TELEPORT)
			end
		end, 1000)
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The chest is frozen shut.")
	end
	return true
end
chest:aid(CHEST_AID)
chest:register()

-- planta o bau congelado no boot
local startup = GlobalEvent("stag.writChestStartup")
function startup.onStartup()
	local tile = Tile(CHEST_POS)
	if tile then
		local existing = tile:getItemById(2472)
		if not existing then
			local item = Game.createItem(2472, 1, CHEST_POS)
			if item then
				item:setActionId(CHEST_AID)
			end
		else
			existing:setActionId(CHEST_AID)
		end
	end
	return true
end
startup:register()
