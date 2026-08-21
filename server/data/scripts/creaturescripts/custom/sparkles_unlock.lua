-- Destrava os Sparkles que ja cairam na Store Inbox com o carimbo de item de loja.
--
-- Ate 2026-08-21 a aba "Sparks" (rubinot_special_sparks.lua) entregava os 16 sparkles
-- sem `movable = true`; o Player:addItemStoreInbox carimba ITEM_ATTRIBUTE_STORE e o
-- dono quando o offer nao e movable, e dai o Game::checkMoveItemToCylinder so deixa o
-- item sair da Store Inbox para depot ou para o chao de uma casa PROPRIA -- arrastar
-- para a mochila devolvia "This item cannot be moved there". Sparkle e enfeite solto
-- (flag `take` no appearances, sem `unmove`), entao tem que andar como qualquer item.
--
-- O offer ja foi corrigido; isto aqui e so para o que foi comprado ANTES, que guarda o
-- carimbo no banco. Pode sair do repo quando nao houver mais sparkle carimbado por ai.

local SPARKLE_IDS = {
	[54273] = true, [54274] = true, [54275] = true, [54276] = true,
	[54277] = true, [54278] = true, [54279] = true, [54280] = true,
	[54281] = true, [54282] = true, [54283] = true, [54284] = true,
	[54285] = true, [55004] = true, [55005] = true, [55006] = true,
}

local sparklesUnlock = CreatureEvent("SparklesUnlock")

function sparklesUnlock.onLogin(player)
	local inbox = player:getStoreInbox()
	if not inbox then
		return true
	end

	for _, item in ipairs(inbox:getItems(true)) do
		if SPARKLE_IDS[item:getId()] then
			item:removeAttribute(ITEM_ATTRIBUTE_STORE)
			item:removeAttribute(ITEM_ATTRIBUTE_OWNER)
		end
	end

	return true
end

sparklesUnlock:register()
