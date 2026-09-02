-- Between the Lines Quest (Summer Update 2025): as tres paginas iluminadas.
--
-- As paginas rasgadas estao escondidas nas Crumbling Caverns (z10, area de caca de
-- Cinder Wyrmling/Shell Drake): A numa arvore morta, B num toco, C nuns cogumelos
-- (posicoes da TibiaWiki). Depois do contra-feitico do Wyrdin, A e B voltam para os
-- livros das torres da academia (50977 torre central z5, 50976 torre sul z3) e a C
-- para o livro da biblioteca do castelo (50978) — que puxa o familiar para dentro.
local BTL = Storage.Quest.U15_10.BetweenTheLines

local PAGE_A, PAGE_B, PAGE_C = 50979, 50980, 50981
local BOOK_A, BOOK_B, BOOK_C = 50977, 50976, 50978

-- esconderijos: posicao -> pagina
local HIDEOUTS = {
	{ pos = Position(33364, 31812, 10), page = PAGE_A, text = "Hidden in the dead tree you find an illuminated book page!" },
	{ pos = Position(33382, 31835, 10), page = PAGE_B, text = "Hidden in the tree stump you find an illuminated book page!" },
	{ pos = Position(33432, 31838, 10), page = PAGE_C, text = "Hidden between the mushrooms you find an illuminated book page!" },
}

local hideout = Action()

function hideout.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local stage = player:getStorageValue(BTL.Pages)
	if stage < 1 or stage > 3 then
		player:sendTextMessage(MESSAGE_FAILURE, "You find nothing of interest.")
		return true
	end
	for _, spot in ipairs(HIDEOUTS) do
		if toPosition.x == spot.pos.x and toPosition.y == spot.pos.y and toPosition.z == spot.pos.z then
			-- pagina perdida pode ser recuperada enquanto nao foi devolvida ao livro
			if player:getItemCount(spot.page) >= 1 or player:kv():scoped("quest.btl"):get("page-" .. spot.page) then
				player:sendTextMessage(MESSAGE_FAILURE, "You have already found this page.")
				return true
			end
			if stage >= 2 and spot.page == PAGE_C then
				player:sendTextMessage(MESSAGE_FAILURE, "Wyrdin keeps the third page for his research.")
				return true
			end
			player:addItem(spot.page, 1)
			toPosition:sendMagicEffect(CONST_ME_OPEN_BOOKSPELL)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, spot.text)
			return true
		end
	end
	return false
end

for _, spot in ipairs(HIDEOUTS) do
	hideout:position(spot.pos)
end
hideout:register()

-- ---------------------------------------------------------------------------
-- devolver as paginas aos livros
local returnPage = Action()

function returnPage.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local pageId = item:getId()
	local targetId = target and target.itemid or 0
	local stage = player:getStorageValue(BTL.Pages)

	if pageId == PAGE_C then
		if targetId ~= BOOK_C then
			player:sendTextMessage(MESSAGE_FAILURE, "This page belongs in the book in Daniel Steelsoul's library at the castle.")
			return true
		end
		if stage ~= 4 then
			player:sendTextMessage(MESSAGE_FAILURE, "Wyrdin still has to neutralise the spell on this page.")
			return true
		end
		player:removeItem(PAGE_C, 1)
		player:setStorageValue(BTL.Pages, 5)
		toPosition:sendMagicEffect(CONST_ME_MORTAREA)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "As you place the page back, inky claws burst from the book and drag your familiar spirit into the pages! Report to Wyrdin at once!")
		return true
	end

	-- A e B (so depois do contra-feitico: Pages == 2)
	local expected = pageId == PAGE_A and BOOK_A or BOOK_B
	if targetId ~= BOOK_A and targetId ~= BOOK_B then
		player:sendTextMessage(MESSAGE_FAILURE, "This page belongs in one of the books in the academy towers.")
		return true
	end
	if targetId ~= expected then
		player:sendTextMessage(MESSAGE_FAILURE, "The page does not match this book. Try the other tower.")
		return true
	end
	if stage < 2 then
		player:sendTextMessage(MESSAGE_FAILURE, "Wyrdin has to break the portal spell on the pages first.")
		return true
	end
	player:removeItem(pageId, 1)
	local kv = player:kv():scoped("quest.btl")
	kv:set("page-" .. pageId, true)
	toPosition:sendMagicEffect(CONST_ME_OPEN_BOOKMACHINE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You carefully place the page back into the book.")
	if stage == 2 and kv:get("page-" .. PAGE_A) and kv:get("page-" .. PAGE_B) then
		player:setStorageValue(BTL.Pages, 3)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Both academy pages are back in place. Report to Wyrdin.")
	end
	return true
end

returnPage:id(PAGE_A, PAGE_B, PAGE_C)
returnPage:register()
