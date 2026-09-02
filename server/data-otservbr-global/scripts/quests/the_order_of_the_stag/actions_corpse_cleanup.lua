-- The Order of the Stag (15.20): a limpeza do patio da Stag Bastion (missao do
-- Eldoran). Os tres corpos de cavaleiro perto das pilhas em chamas (z5, decorados
-- pelo proprio mapa) sao "usados" um a um — bitmask em CorpseMask; com os tres
-- (== 7), o news do Eldoran fecha a missao.

local STAG = Storage.Quest.U15_20.TheOrderOfTheStag

local CORPSES = {
	{ pos = Position(33858, 32118, 5), bit = 1 },
	{ pos = Position(33869, 32114, 5), bit = 2 },
	{ pos = Position(33869, 32135, 5), bit = 4 },
}

local cleanup = Action()
function cleanup.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(STAG.Cleanup) ~= 1 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "A fallen knight of the Stag. May they rest in peace.")
		return true
	end
	local itemPos = item:getPosition()
	for _, corpse in ipairs(CORPSES) do
		if itemPos == corpse.pos then
			local mask = math.max(player:getStorageValue(STAG.CorpseMask), 0)
			if bit.band(mask, corpse.bit) ~= 0 then
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have already committed this knight to the flames.")
				return true
			end
			player:setStorageValue(STAG.CorpseMask, bit.bor(mask, corpse.bit))
			corpse.pos:sendMagicEffect(CONST_ME_HITBYFIRE)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You commit the fallen knight to the flames.")
			if bit.bor(mask, corpse.bit) == 7 then
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "All three knights now rest. Report back to Eldoran the Ambitious.")
			end
			return true
		end
	end
	return true
end
for _, corpse in ipairs(CORPSES) do
	cleanup:position(corpse.pos)
end
cleanup:register()
