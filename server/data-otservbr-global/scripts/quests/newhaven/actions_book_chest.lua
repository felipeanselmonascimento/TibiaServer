-- Bau do Book of Wisdom (Newhaven Quest, missao do livro da Viola).
--
-- O wiki poe o bau em 127.102,126.164,7 e o item pode ser coletado "once every
-- 5 minutes" — sem trava de missao, como no oficial. No nosso mapa o chest
-- (2472) esta em 32614,32419,7, um SQM ao norte da conta do setor.offset (a
-- coordenada do wiki arredonda); e o bau guardado pelo The Corruptor.

local BOOK_ID = 51977
local COOLDOWN = 5 * 60 -- segundos

local bookChest = Action()

function bookChest.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local nextTime = player:getStorageValue(Storage.Quest.U15_12.Newhaven.BookChestTime)
	if nextTime > os.time() then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The chest is empty.")
		return true
	end

	local book = player:addItem(BOOK_ID, 1)
	if not book then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a book of wisdom, but you have no room to take it.")
		return true
	end

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a book of wisdom.")
	player:setStorageValue(Storage.Quest.U15_12.Newhaven.BookChestTime, os.time() + COOLDOWN)
	return true
end

bookChest:position(Position(32614, 32419, 7))
bookChest:register()
