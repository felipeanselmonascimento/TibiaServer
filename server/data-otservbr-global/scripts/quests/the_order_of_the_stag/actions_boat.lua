-- The Order of the Stag (15.20): travessia Bounac <-> Isle of Ada.
-- A "rope inside a small fishing boat" ao sul do castelo de Bounac leva ao
-- acampamento da expedicao na costa sul da ilha; o barquinho do pier faz a volta.
-- Gate: Kesar precisa ter liberado a viagem (Writ >= 3).

local STAG = Storage.Quest.U15_20.TheOrderOfTheStag

local BOUNAC_BOAT = { Position(32394, 32513, 7), Position(32395, 32513, 7) }
local ADA_BOAT = { Position(33875, 32251, 7), Position(33876, 32251, 7), Position(33877, 32251, 7) }
local ADA_LANDING = Position(33875, 32249, 7)
local BOUNAC_LANDING = Position(32396, 32511, 7)

local toAda = Action()
function toAda.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(STAG.Writ) < 3 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "This fishing boat belongs to someone. Kesar the Younger could arrange a crossing to the Isle of Ada.")
		return true
	end
	player:teleportTo(ADA_LANDING)
	ADA_LANDING:sendMagicEffect(CONST_ME_TELEPORT)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "After a rough crossing, the little boat drops you at the expedition camp on the Isle of Ada.")
	return true
end
for _, pos in ipairs(BOUNAC_BOAT) do
	toAda:position(pos)
end
toAda:register()

local toBounac = Action()
function toBounac.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(STAG.Writ) < 3 then
		return false
	end
	player:teleportTo(BOUNAC_LANDING)
	BOUNAC_LANDING:sendMagicEffect(CONST_ME_TELEPORT)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The little boat carries you back to the shore south of Bounac.")
	return true
end
for _, pos in ipairs(ADA_BOAT) do
	toBounac:position(pos)
end
toBounac:register()
