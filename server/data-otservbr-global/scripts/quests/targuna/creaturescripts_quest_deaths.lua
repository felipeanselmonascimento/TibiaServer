-- Mortes que movem as missoes da Targuna Quest. Portado do crystalserver
-- (creaturescripts_lizard_commander/pirates/herald_of_fire), adaptado ao NOSSO
-- esquema de storage (estados compactos em uma chave por missao — ver
-- storages.lua). Os monster.events ja vem nomeados nos arquivos de monstro.

-- An Ancient Enemy: Lizard Commander morto -> estado 2 (reportar a Lizzie)
local lizardCommanderKill = CreatureEvent("TargunaLizardCommanderDeath")

function lizardCommanderKill.onDeath(creature, _corpse, _lastHitKiller, mostDamageKiller)
	onDeathForParty(creature, mostDamageKiller, function(_creature, player)
		if player:getStorageValue(Storage.Quest.U15_12.Targuna.AncientEnemy) == 1 then
			player:setStorageValue(Storage.Quest.U15_12.Targuna.AncientEnemy, 2)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have defeated the Lizard Commander! Report back to Lizzie on Targuna.")
		end
	end)
	return true
end

lizardCommanderKill:register()

-- A Long Lost Treasure: contador de piratas (qualquer um dos 5 tipos conta)
local PIRATES_REQUIRED = 20

local pirateKill = CreatureEvent("TargunaPirateDeath")

function pirateKill.onDeath(creature, _corpse, _lastHitKiller, mostDamageKiller)
	onDeathForParty(creature, mostDamageKiller, function(_creature, player)
		if player:getStorageValue(Storage.Quest.U15_12.Targuna.LongLostTreasure) ~= 1 then
			return
		end

		local count = math.max(player:getStorageValue(Storage.Quest.U15_12.Targuna.LongLostPirates), 0)
		if count >= PIRATES_REQUIRED then
			return
		end

		count = count + 1
		player:setStorageValue(Storage.Quest.U15_12.Targuna.LongLostPirates, count)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Pirate slain. (%d/%d)", count, PIRATES_REQUIRED))
	end)
	return true
end

pirateKill:register()

-- Burning Heat: Herald of Fire
-- Portal de fuga que so aparece com o boss morto (coords oficiais, z15 -> z13)
local ENERGY_PORTAL_ID = 25051
local ESCAPE_PORTAL_POSITION = Position(32496, 32661, 15)
local ESCAPE_PORTAL_DESTINATION = Position(32418, 32686, 13)

-- Imunidade: em cima de fire field o Herald nao toma dano
local FIRE_FIELD_IDS = { 2118, 2119, 2120 }

local function isOnFireField(creature)
	local tile = Tile(creature:getPosition())
	if not tile then
		return false
	end
	for _, id in ipairs(FIRE_FIELD_IDS) do
		if tile:getItemById(id) then
			return true
		end
	end
	return false
end

local heraldImmunity = CreatureEvent("TargunaHeraldImmunity")

function heraldImmunity.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType)
	if creature and primaryDamage < 0 and isOnFireField(creature) then
		creature:getPosition():sendMagicEffect(CONST_ME_BLOCKHIT)
		return 0, primaryType, 0, secondaryType
	end
	return primaryDamage, primaryType, secondaryDamage, secondaryType
end

heraldImmunity:register()

local heraldKill = CreatureEvent("TargunaHeraldDeath")

function heraldKill.onDeath(creature, _corpse, _lastHitKiller, mostDamageKiller)
	onDeathForParty(creature, mostDamageKiller, function(_creature, player)
		local estado = player:getStorageValue(Storage.Quest.U15_12.Targuna.BurningHeat)
		if estado >= 1 and estado < 3 then
			player:setStorageValue(Storage.Quest.U15_12.Targuna.BurningHeat, 3)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have defeated the Herald of Fire! Use the portal to the south and report back to Emiliana.")
		end
	end)

	-- revela o portal de saida (pula se ja existe)
	local portalTile = Tile(ESCAPE_PORTAL_POSITION)
	if not (portalTile and portalTile:getItemById(ENERGY_PORTAL_ID)) then
		local portal = Game.createItem(ENERGY_PORTAL_ID, 1, ESCAPE_PORTAL_POSITION)
		if portal and portal:isTeleport() then
			portal:setDestination(ESCAPE_PORTAL_DESTINATION)
		end
		ESCAPE_PORTAL_POSITION:sendMagicEffect(CONST_ME_TELEPORT)
	end
	return true
end

heraldKill:register()
