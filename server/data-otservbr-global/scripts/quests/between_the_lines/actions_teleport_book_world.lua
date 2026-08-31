-- Between the Lines Quest (Summer Update 2025): o livro da biblioteca do castelo de Edron
-- leva ao Book World (capitulo I) e os livros/portais do Book World devolvem ou atalham.
-- Posicoes conferidas no nosso otservbr.otbm (os itens dos portais ja vieram no cache;
-- o livro 50978 foi plantado em 33185,31794,7). Exige o Magic Bookmark (50975) na
-- primeira entrada; depois da quest os atalhos entre capitulos ficam livres.
local BTL = Storage.Quest.U15_10.BetweenTheLines
local MAGIC_BOOKMARK = 50975

local EDRON_BOOK = Position(33185, 31794, 7)
local EDRON_FRONT = Position(33185, 31795, 7)
local CHAPTER = {
	[1] = Position(32520, 32514, 8),
	[2] = Position(32526, 32513, 9),
	[3] = Position(32552, 32596, 10),
	[4] = Position(32585, 32558, 11),
}

local function enter(player, itemPos, target, msg)
	player:teleportTo(target)
	player:getPosition():sendMagicEffect(CONST_ME_OPEN_BOOKMACHINE)
	itemPos:sendMagicEffect(CONST_ME_OPEN_BOOKSPELL)
	if msg then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, msg)
	end
	return true
end

local teleport = Action()

function teleport.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local itemId = item:getId()
	local itemPos = item:getPosition()
	local finished = player:getStorageValue(BTL.Rescued) >= 1

	if itemId == 50978 and itemPos == EDRON_BOOK then
		if player:getStorageValue(BTL.Bookmark) < 1 or player:getItemCount(MAGIC_BOOKMARK) < 1 then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The pages flutter, but nothing happens. Wyrdin's magic bookmark would surely help here.")
			player:getPosition():sendMagicEffect(CONST_ME_POFF)
			return true
		end
		return enter(player, itemPos, CHAPTER[1], "You are drawn into the pages of the book.")
	elseif itemId == 51528 then -- capitulo I -> Edron
		return enter(player, itemPos, EDRON_FRONT)
	elseif itemId == 51624 or itemId == 51625 or itemId == 51626 then -- atalhos do capitulo I
		if not finished then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have to read the story in order. The shortcuts will open once you have freed your familiar.")
			return true
		end
		local chapter = itemId == 51624 and 2 or itemId == 51625 and 3 or 4
		return enter(player, itemPos, CHAPTER[chapter])
	elseif itemId == 51756 then -- volta ao capitulo I de qualquer capitulo
		return enter(player, itemPos, CHAPTER[1])
	end

	return false
end

teleport:id(50978, 51528, 51624, 51625, 51626, 51756)
teleport:register()
