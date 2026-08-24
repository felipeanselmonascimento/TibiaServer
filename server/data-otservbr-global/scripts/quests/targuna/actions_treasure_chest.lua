-- A Long Lost Treasure: o bau final (caverna do tesouro em Targuna, z8 —
-- alcancada cavando com pa no X que o Sterling marca). Portado do
-- crystalserver; nosso storage compacto: 3 = X marcado, 4 = bau aberto.
local LONG_LOST = Storage.Quest.U15_12.Targuna.LongLostTreasure

local CHEST_POSITION = Position(31944, 31924, 8)

local ADVENTURER_BACKPACK_ID = 53074
local ROPE_ID = 3003

local treasureChest = Action()

function treasureChest.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local estado = player:getStorageValue(LONG_LOST)
	if estado >= 4 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The chest is empty.")
		return true
	end

	if estado < 3 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "It's locked tight. Sterling must mark the spot on your map before you can claim this treasure.")
		return true
	end

	local backpack = player:addItem(ADVENTURER_BACKPACK_ID, 1)
	if not backpack then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have no room to carry the treasure.")
		return true
	end
	backpack:addItem(ROPE_ID, 1)

	player:setStorageValue(LONG_LOST, 4)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found an adventurer backpack.")
	fromPosition:sendMagicEffect(CONST_ME_GIFT_WRAPS)
	return true
end

treasureChest:position(CHEST_POSITION)
treasureChest:register()
