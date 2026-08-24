-- Burning Heat (passo final): dar o Bunch of Turnips ao carneiro solitario de
-- Targuna. Recompensa: mount Reliable Ram + achievement "A reliable Friend".
-- Portado do crystalserver; nosso storage compacto: 4 = recebeu os turnips da
-- Emiliana (equivale ao TurnipsReward deles), 5 = carneiro alimentado.
local BURNING_HEAT = Storage.Quest.U15_12.Targuna.BurningHeat

-- o carneiro e um ITEM de mapa (nao criatura)
local RAM_ITEM_ID = 53439
local RAM_POSITION = Position(31926, 31896, 7)
local ACHIEVEMENT_NAME = "A reliable Friend"

local BUNCH_OF_TURNIPS_ID = 53073
local RELIABLE_RAM_MOUNT_ID = 250 -- mounts.xml (clientid 1934)

local reliableRam = Action()

function reliableRam.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if not target or not target:isItem() or target:getId() ~= RAM_ITEM_ID then
		return false
	end

	if target:getPosition():getDistance(RAM_POSITION) > 1 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "This isn't the lonely ram of Targuna.")
		return true
	end

	if player:hasMount(RELIABLE_RAM_MOUNT_ID) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have already tamed the Reliable Ram.")
		return true
	end

	-- os turnips so funcionam para quem os ganhou da Emiliana (barra item trocado)
	if player:getStorageValue(BURNING_HEAT) < 4 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The ram doesn't seem to trust you with these turnips.")
		return true
	end

	item:remove(1)
	player:addMount(RELIABLE_RAM_MOUNT_ID)
	player:addAchievement(ACHIEVEMENT_NAME)
	player:setStorageValue(BURNING_HEAT, 5)

	target:getPosition():sendMagicEffect(CONST_ME_HEARTS)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The hungry ram enjoyed your gift and is willing to join and assist you on your journey. Take good care of it!")
	return true
end

reliableRam:id(BUNCH_OF_TURNIPS_ID)
reliableRam:register()
