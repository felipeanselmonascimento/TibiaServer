local creatureName = {
	[1] = "ice golem",
	[2] = "ice witch",
	[3] = "crystal spider",
	[4] = "frost dragon",
}

local function summonMonster(name, position)
	Game.createMonster(name, position)
	position:sendMagicEffect(CONST_ME_TELEPORT)
end

local iceYakchal = Action()
function iceYakchal.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	-- The Order of the Stag (15.20): a frozen starlight tambem abre o caminho para a
	-- sala selada sob a catedral de Bounac (o registro de Action por item id e UNICO
	-- no servidor, entao o ramo mora aqui, como o da star herb na Tainted Soul).
	if
		toPosition.z == 4
		and toPosition.x >= 32399
		and toPosition.x <= 32406
		and toPosition.y >= 32464
		and toPosition.y <= 32472
		and player:getStorageValue(Storage.Quest.U15_20.TheOrderOfTheStag.Writ) >= 1
	then
		toPosition:sendMagicEffect(CONST_ME_ICEATTACK)
		player:say("The frozen starlight reveals a way down into the sealed chamber!", TALKTYPE_MONSTER_SAY)
		player:teleportTo(Position(32402, 32468, 5))
		Position(32402, 32468, 5):sendMagicEffect(CONST_ME_TELEPORT)
		return true
	end
	local sarcophagus = Position(32205, 31002, 14)
	if toPosition.x == sarcophagus.x and toPosition.y == sarcophagus.y and toPosition.z == sarcophagus.z and target.itemid == 7362 and item.itemid == 3249 then
		if Game.getStorageValue(GlobalStorage.Yakchal) < os.time() then
			Game.setStorageValue(GlobalStorage.Yakchal, os.time() + 24 * 60 * 60)
			if math.random(2) == 2 then
				player:say("You have awoken the icewitch Yakchal from her slumber! She seems not amused...", TALKTYPE_MONSTER_SAY)
			else
				player:say("The frozen starlight shattered, but you have awoken the icewitch Yakchal from her slumber! She seems not amused...", TALKTYPE_MONSTER_SAY)
				item:remove(1)
			end
			Game.createMonster("Yakchal", toPosition)
			toPosition:sendMagicEffect(CONST_ME_TELEPORT)
			local creature, pos
			for i = 1, 4 do
				creature = creatureName[i]
				for k = 1, 70 do
					pos = Position(math.random(32193, 32215), math.random(30985, 31014), 14)
					if math.random(i + 1) == 1 then
						addEvent(summonMonster, (i - 1) * 10 * 1000, creature, pos)
					end
				end
			end
		else
			player:say("Yakchal has already been awakened today. You should try again tomorrow.", TALKTYPE_MONSTER_SAY)
		end
	end
	return true
end

iceYakchal:id(3249)
iceYakchal:register()
