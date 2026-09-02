-- Between the Lines Quest (Summer Update 2025): os addons do outfit Illuminator.
-- Usar a Scallop Shell (loot do Tropical Desolator) da o addon 1; o Sand-Filled Horn
-- (loot do Wrathful Archivist) da o addon 2. Com os dois vem o achievement Illuminator.
-- Storage Addons (49230): bitmask 1 = shell usada, 2 = horn usado.
local BTL = Storage.Quest.U15_10.BetweenTheLines

local SHELL, HORN = 51656, 51657
local OUTFIT_FEMALE, OUTFIT_MALE = 1860, 1861

local accessory = Action()

function accessory.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local itemId = item:getId()
	local addonBit = itemId == SHELL and 1 or 2
	local mask = math.max(player:getStorageValue(BTL.Addons), 0)
	if bit.band(mask, addonBit) ~= 0 then
		player:sendTextMessage(MESSAGE_FAILURE, "Your illuminator robes already carry this accessory.")
		return true
	end
	if player:getStorageValue(BTL.Reward) < 1 then
		player:sendTextMessage(MESSAGE_FAILURE, "A lovely piece - but only an illuminator would know what to do with it.")
		return true
	end
	player:removeItem(itemId, 1)
	player:addOutfitAddon(OUTFIT_FEMALE, addonBit)
	player:addOutfitAddon(OUTFIT_MALE, addonBit)
	mask = mask + addonBit
	player:setStorageValue(BTL.Addons, mask)
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_BLUE)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your illuminator robes look more impressive now.")
	if mask == 3 then
		player:addAchievement("Illuminator")
	end
	return true
end

accessory:id(SHELL, HORN)
accessory:register()
