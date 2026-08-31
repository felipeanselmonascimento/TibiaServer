--[[
Echo Raids (Summer Update 2026) — port pelo que os dois TibiaWiki, os teasers da
CipSoft (news 8834/8819) e os changelogs 15.30..15.32 documentam:

- Em cada zona (subarea oficial do map.dat na superficie, ou celula de 256x256 SQM com
  os andares fundidos — tabela gerada por tools/gen_echo_zones.py) vive UM "eco": o
  objeto 61289 (oficial 54133) parado no lugar de um spawn common/uncommon com bestiario.
- Pisar no eco ou dar use nele gatilha a raid: 8 criaturas normais, ou 4 influenced
  (stack 1..5), ou — 10% (20% com o bestiario da criatura completo) — 4 criaturas
  empoderadas + 1 Echo Warden. Sempre a especie do eco. Tudo some em 10 minutos.
- Depois do gatilho a zona fica 20..30 min sem eco. Matar qualquer criatura tem uma
  chance pequena de nascer um eco em cima do corpo (adicionado no test server).
- Echo Warden: 3x HP, nome com brilho vermelho (icone de criatura 8). Os 4 companheiros
  sao os "empoderados" (icone 9, brilho roxo, chance de Dodge). Alem disso o Warden tem uma
  AURA: qualquer monstro a ate 5 SQM fica mais forte em silencio (= influenced stack 1:
  HP x1,5, dano x1,35 — sem mudar nome nem icone) enquanto ficar perto. Loot garantido: 1 Basic
  Imbuement Scroll + 1 Proficiency Catalyst. Primeira morte por especie da Charm
  Points por dificuldade (1/2/5/10/15/30) a TODO participante, com banner e o
  indicador no bestiario (extended opcode 119 -> mod game_echo_raids do client).
- Achievements 586 Echo Initiate (1 raid), 587 Echo Hunter (50), 588 Echo Walker
  (500), 589 Echo Conqueror (100 Wardens, repetidos contam).

Client: os icones 8/9 e o glow do nome saem do onIconsChange (gamelib/creature.lua)
e do Creature::drawInformation; o banner "Echo Warden Killed" vai pelo opcode 118.
]]

EchoRaids = EchoRaids or {}

local CONFIG = {
	echoItemId = 61289,
	thinkInterval = 30 * 1000, -- ms
	placePerThink = 40, -- ecos novos por ciclo (o boot nao coloca 210 de uma vez)
	cooldownMin = 20 * 60, -- s entre o gatilho e o eco seguinte na zona
	cooldownMax = 30 * 60,
	lifetime = 10 * 60, -- s ate as criaturas da raid sumirem
	corpseChance = 100, -- 1 em N mortes de criatura elegivel poe um eco no corpo
	wardenChance = 10, -- % (dobra com o bestiario completo)
	regularCount = 8,
	influencedCount = 4,
	wardenEscort = 4,
	spawnRadius = 3,
	wardenHealthMultiplier = 3,
	-- Aura do Warden: todo monstro a ate empowerRadius SQM dele fica mais forte
	-- (= influenced stack 1 do Canary: HP x1,5, dano x1,35, defesa x1,1 — numeros
	-- que o Felipe pediu), SEM mudar nome/icone. Perde ao sair do raio ou quando o
	-- Warden morre. Os 4 empoderados (nome roxo + esquiva) seguem o Warden ate a morte.
	empowerRadius = 5,
	empowerTick = 2000, -- ms
	empowerHealthFactor = 1.5, -- o que o stack 1 faz com o HP (para manter a fracao de vida ao entrar/sair)
	empoweredDodgeChance = 50, -- % de anular um golpe enquanto o Warden vive (valor do Felipe; o oficial nao publica)
	charmByStars = { [0] = 1, [1] = 2, [2] = 5, [3] = 10, [4] = 15, [5] = 30 },
	scrollFirst = 61421, -- basic imbuement scrolls 61421..61444
	scrollLast = 61444,
	catalysts = { -- lesser comum, regular as vezes, greater muito raro
		{ id = 54266, weight = 75 },
		{ id = 51588, weight = 22 },
		{ id = 51589, weight = 3 },
	},
	achievements = { initiate = 586, hunter = 587, walker = 588, conqueror = 589 },
	bannerOpcode = 118, -- game_infobanner
	bestiaryOpcode = 119, -- game_echo_raids (indicador no bestiario)
}

-- CreatureIconModifications_t: o Canary 3.6.1 para em ReducedHealthExclamation (7);
-- 8 e 9 sao nossos, o client desenha o brilho do nome a partir deles (a atlas
-- modifications.png tambem tem arte nesses slots, mas o oficial nao poe icone).
local ICON_WARDEN = 8
local ICON_EMPOWERED = 9
local ICON_CATEGORY = CreatureIconCategory_Modifications or 1
local STORAGE_BESTIARY_KILLS = 61305000 -- STORAGEVALUE_BESTIARYKILLCOUNT (utils/const.hpp)
local KV_SCOPE = "echo-raids"

EchoRaids.zones = EchoRaids.zones or {} -- key -> { echo = {x,y,z} | nil, nextAt = s, monster = nome }
EchoRaids.raids = EchoRaids.raids or {} -- raidId -> { zoneKey, warden = cid, escorts = {cid}, all = {cid} }
EchoRaids.byMonster = EchoRaids.byMonster or {} -- cid -> raidId
EchoRaids.wardenIds = EchoRaids.wardenIds or {} -- cid do Warden -> true (enquanto vivo)
EchoRaids.empowered = EchoRaids.empowered or {} -- cid buffado pela aura -> cid do Warden
EchoRaids.escortIds = EchoRaids.escortIds or {} -- cid dos 4 empoderados de verdade (nome roxo + esquiva)
local nextRaidId = 1

local function log(fmt, ...)
	logger.info("[EchoRaids] " .. string.format(fmt, ...))
end

-- ---------------------------------------------------------------- zonas
local function zoneKeyFor(position)
	if position.z == 7 then
		for key, zone in pairs(EchoRaidZones) do
			if zone.rects then
				for _, r in ipairs(zone.rects) do
					if position.x >= r[1] and position.x < r[1] + r[3] and position.y >= r[2] and position.y < r[2] + r[4] then
						return key
					end
				end
			end
		end
	end
	local key = string.format("cell-%d-%d", math.floor(position.x / ECHO_RAID_CELL_SIZE), math.floor(position.y / ECHO_RAID_CELL_SIZE))
	return EchoRaidZones[key] and key or nil
end

local function isEligibleType(mType)
	if not mType or mType:raceId() == 0 then
		return false
	end
	if mType:isRewardBoss() or mType:Bestiaryclass() == "" then
		return false
	end
	-- occurrence: 0 common, 1 uncommon, 2 rare, 3 very rare
	return mType:BestiaryOccurrence() <= 1
end

-- candidatos elegiveis da zona, resolvidos uma vez (MonsterType nao muda em runtime)
local eligibleCache = {}
local function eligibleMonsters(zoneKey)
	local cached = eligibleCache[zoneKey]
	if cached then
		return cached
	end
	local list = {}
	for name, positions in pairs(EchoRaidZones[zoneKey].monsters) do
		if isEligibleType(MonsterType(name)) then
			list[#list + 1] = { name = name, positions = positions }
		end
	end
	eligibleCache[zoneKey] = list
	return list
end

local function echoTileOk(position)
	local tile = Tile(position)
	if not tile or not tile:getGround() then
		return false
	end
	if tile:hasFlag(TILESTATE_PROTECTIONZONE) or tile:hasFlag(TILESTATE_HOUSE) or tile:hasFlag(TILESTATE_FLOORCHANGE) then
		return false
	end
	if tile:hasProperty(CONST_PROP_BLOCKSOLID) or tile:hasProperty(CONST_PROP_IMMOVABLEBLOCKSOLID) or tile:hasProperty(CONST_PROP_BLOCKPATH) then
		return false
	end
	if tile:getItemById(CONFIG.echoItemId) then
		return false
	end
	return true
end

local function placeEchoAt(zoneKey, monsterName, position)
	local item = Game.createItem(CONFIG.echoItemId, 1, position)
	if not item then
		return false
	end
	item:setCustomAttribute("echoZone", zoneKey)
	item:setCustomAttribute("echoMonster", monsterName)
	local zone = EchoRaids.zones[zoneKey]
	zone.echo = { x = position.x, y = position.y, z = position.z }
	zone.monster = monsterName
	return true
end

local function placeEcho(zoneKey)
	local candidates = eligibleMonsters(zoneKey)
	if #candidates == 0 then
		return false
	end
	for _ = 1, 12 do
		local pick = candidates[math.random(#candidates)]
		local p = pick.positions[math.random(#pick.positions)]
		local position = Position(p[1], p[2], p[3])
		if echoTileOk(position) then
			return placeEchoAt(zoneKey, pick.name, position)
		end
	end
	return false
end

local function scheduleZone(zoneKey, delay)
	local zone = EchoRaids.zones[zoneKey]
	zone.echo = nil
	zone.monster = nil
	zone.nextAt = os.time() + delay
end

-- ---------------------------------------------------------------- jogador
local function playerKv(player)
	return player:kv():scoped(KV_SCOPE)
end

local function bumpCounter(player, key, milestones)
	local kv = playerKv(player)
	local n = (kv:get(key) or 0) + 1
	kv:set(key, n)
	for count, achievementId in pairs(milestones) do
		if n == count then
			player:addAchievement(achievementId)
		end
	end
	return n
end

local function sendExtended(player, opcode, buffer)
	local msg = NetworkMessage()
	msg:addByte(0x32)
	msg:addByte(opcode)
	msg:addString(buffer, "EchoRaids - extended opcode")
	msg:sendToPlayer(player)
	msg:delete()
end

-- "warden-races" = "raceId:pontos,raceId:pontos,..." (o client mostra os pontos no
-- tooltip do indicador, texto oficial monsters_leader_killed_tooltip; entradas
-- antigas sem ":pontos" continuam validas, so' sem o numero)
local function wardenRaces(player)
	local raw = playerKv(player):get("warden-races")
	local set = {}
	if type(raw) == "string" and raw ~= "" then
		for entry in raw:gmatch("[^,]+") do
			local id = entry:match("^(%d+)")
			if id then
				set[tonumber(id)] = tonumber(entry:match(":(%d+)$")) or true
			end
		end
	end
	return set, raw or ""
end

function EchoRaids.sendBestiaryState(player)
	local _, raw = wardenRaces(player)
	sendExtended(player, CONFIG.bestiaryOpcode, "list|" .. raw)
end

local function hasCompletedBestiary(player, mType)
	local kills = player:getStorageValue(STORAGE_BESTIARY_KILLS + mType:raceId())
	return kills >= mType:BestiarytoKill()
end

-- ---------------------------------------------------------------- raid
local function spawnSpots(center, count)
	local spots, tries = {}, 0
	while #spots < count and tries < count * 12 do
		tries = tries + 1
		local position = Position(
			center.x + math.random(-CONFIG.spawnRadius, CONFIG.spawnRadius),
			center.y + math.random(-CONFIG.spawnRadius, CONFIG.spawnRadius),
			center.z
		)
		local tile = Tile(position)
		if tile and tile:isWalkable(true, false, true, true) then
			spots[#spots + 1] = position
		end
	end
	while #spots < count do
		spots[#spots + 1] = center -- createMonster(extended) acha SQM livre em volta
	end
	return spots
end

local function despawnLater(monsterId)
	addEvent(function(cid)
		local monster = Monster(cid)
		if monster then
			monster:getPosition():sendMagicEffect(CONST_ME_POFF)
			monster:remove()
		end
	end, CONFIG.lifetime * 1000, monsterId)
end

local function spawnRaidMonster(raid, name, position)
	local monster = Game.createMonster(name, position, true, false)
	if not monster then
		return nil
	end
	monster:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	raid.all[#raid.all + 1] = monster:getId()
	EchoRaids.byMonster[monster:getId()] = raid.id
	monster:registerEvent("EchoRaidMonsterDeath")
	despawnLater(monster:getId())
	return monster
end

local function makeInfluenced(monster)
	monster:setMonsterForgeClassification(FORGE_INFLUENCED_MONSTER)
	monster:configureForgeSystem(math.random(1, 5))
end

-- ---------------------------------------------------------------- aura do Warden
local function empower(monster, wardenId)
	local cid = monster:getId()
	if EchoRaids.empowered[cid] or EchoRaids.wardenIds[cid] then
		return
	end
	-- influenced/fiendish de verdade e summons ficam de fora
	if monster:getForgeStack() > 0 or monster:getMaster() then
		return
	end
	local hp = monster:getHealth()
	monster:setForgeStack(1) -- HP x1,5 / dano x1,35 / defesa x1,1 (o bind tambem cura e poe a poeira)
	monster:removeIcon("forge")
	monster:setHealth(math.max(1, math.ceil(hp * CONFIG.empowerHealthFactor))) -- mantem a fracao de vida
	-- so os 4 empoderados da raid ganham o nome roxo e a esquiva; o resto da aura
	-- fica mais forte em silencio (pedido do Felipe: nada de inventar cor)
	if EchoRaids.escortIds[cid] then
		monster:setIcon("echo", ICON_CATEGORY, ICON_EMPOWERED, 0)
		monster:registerEvent("EchoEmpoweredHealth")
	end
	EchoRaids.empowered[cid] = wardenId
end

local function unempower(cid)
	if not EchoRaids.empowered[cid] then
		return
	end
	EchoRaids.empowered[cid] = nil
	local monster = Monster(cid)
	if not monster then
		return
	end
	local hp = monster:getHealth()
	monster:clearFiendishStatus() -- stack 0 e HP maximo de volta ao base (o C++ cura cheio; corrigido na linha seguinte)
	monster:setHealth(math.max(1, math.ceil(hp / CONFIG.empowerHealthFactor)))
	if EchoRaids.escortIds[cid] then
		monster:removeIcon("echo")
		monster:unregisterEvent("EchoEmpoweredHealth")
	end
end

local function releaseWarden(wardenId)
	EchoRaids.wardenIds[wardenId] = nil
	for cid, wid in pairs(EchoRaids.empowered) do
		if wid == wardenId then
			unempower(cid)
			EchoRaids.escortIds[cid] = nil
		end
	end
end

local function wardenAura(wardenId)
	local warden = Monster(wardenId)
	if not warden or not EchoRaids.wardenIds[wardenId] then
		releaseWarden(wardenId)
		return
	end
	local center = warden:getPosition()
	local r = CONFIG.empowerRadius
	for _, spectator in ipairs(Game.getSpectators(center, false, false, r, r, r, r)) do
		local monster = spectator:getMonster()
		if monster and monster:getId() ~= wardenId then
			empower(monster, wardenId)
		end
	end
	for cid, wid in pairs(EchoRaids.empowered) do
		if wid == wardenId then
			local monster = Monster(cid)
			if not monster then
				EchoRaids.empowered[cid] = nil
			elseif not EchoRaids.escortIds[cid] then -- os 4 empoderados seguem o Warden ate ele morrer
				local p = monster:getPosition()
				if p.z ~= center.z or math.max(math.abs(p.x - center.x), math.abs(p.y - center.y)) > r + 1 then
					unempower(cid)
				end
			end
		end
	end
	addEvent(wardenAura, CONFIG.empowerTick, wardenId)
end

local function makeWarden(monster)
	local hp = monster:getMaxHealth() * CONFIG.wardenHealthMultiplier
	monster:setMaxHealth(hp)
	monster:setHealth(hp)
	monster:setIcon("echo", ICON_CATEGORY, ICON_WARDEN, 0)
	monster:registerEvent("EchoWardenDeath")
	EchoRaids.wardenIds[monster:getId()] = true
	addEvent(wardenAura, 500, monster:getId())
end

local function startRaid(player, zoneKey, monsterName, center)
	local mType = MonsterType(monsterName)
	local raid = { id = nextRaidId, zoneKey = zoneKey, monster = monsterName, all = {}, escorts = {} }
	nextRaidId = nextRaidId + 1
	EchoRaids.raids[raid.id] = raid

	local wardenChance = CONFIG.wardenChance
	if mType and hasCompletedBestiary(player, mType) then
		wardenChance = wardenChance * 2
	end

	local forced = EchoRaids.forcedKind
	EchoRaids.forcedKind = nil

	local kind
	if forced == "warden" or (not forced and math.random(100) <= wardenChance) then
		kind = "warden"
		local spots = spawnSpots(center, CONFIG.wardenEscort + 1)
		local warden = spawnRaidMonster(raid, monsterName, spots[1])
		if warden then
			makeWarden(warden)
			raid.warden = warden:getId()
		end
		for i = 2, #spots do
			-- os companheiros nascem dentro da aura: o 1o tick (0,5 s) ja empodera
			local escort = spawnRaidMonster(raid, monsterName, spots[i])
			if escort then
				raid.escorts[#raid.escorts + 1] = escort:getId()
				EchoRaids.escortIds[escort:getId()] = true
			end
		end
	elseif forced == "influenced" or (forced ~= "regular" and math.random(2) == 1) then
		kind = "influenced"
		for _, spot in ipairs(spawnSpots(center, CONFIG.influencedCount)) do
			local monster = spawnRaidMonster(raid, monsterName, spot)
			if monster then
				makeInfluenced(monster)
			end
		end
	else
		kind = "regular"
		for _, spot in ipairs(spawnSpots(center, CONFIG.regularCount)) do
			spawnRaidMonster(raid, monsterName, spot)
		end
	end
	log("%s gatilhou eco de %s em %s (%s, %d criaturas)", player:getName(), monsterName, zoneKey, kind, #raid.all)
	return raid
end

function EchoRaids.trigger(player, item)
	if not player or not item or item:getId() ~= CONFIG.echoItemId then
		return false
	end
	local zoneKey = item:getCustomAttribute("echoZone")
	local monsterName = item:getCustomAttribute("echoMonster")
	local center = item:getPosition()
	item:remove()
	center:sendMagicEffect(CONST_ME_MAGIC_RED)

	if not zoneKey or not EchoRaids.zones[zoneKey] then
		-- eco orfao (zona renomeada por regeneracao da tabela): some sem raid
		return true
	end
	scheduleZone(zoneKey, math.random(CONFIG.cooldownMin, CONFIG.cooldownMax))
	if not monsterName or not MonsterType(monsterName) then
		return true
	end

	bumpCounter(player, "triggered", {
		[1] = CONFIG.achievements.initiate,
		[50] = CONFIG.achievements.hunter,
		[500] = CONFIG.achievements.walker,
	})
	startRaid(player, zoneKey, monsterName, center)
	return true
end

-- ---------------------------------------------------------------- warden morto
local function pickCatalyst()
	local total = 0
	for _, c in ipairs(CONFIG.catalysts) do
		total = total + c.weight
	end
	local roll = math.random(total)
	for _, c in ipairs(CONFIG.catalysts) do
		roll = roll - c.weight
		if roll <= 0 then
			return c.id
		end
	end
	return CONFIG.catalysts[1].id
end

local function rewardParticipant(player, mType)
	local kv = playerKv(player)
	bumpCounter(player, "wardens", { [100] = CONFIG.achievements.conqueror })

	local raceId = mType:raceId()
	local races, raw = wardenRaces(player)
	if races[raceId] then
		return
	end
	local points = CONFIG.charmByStars[mType:BestiaryStars()] or 1
	local entry = raceId .. ":" .. points
	kv:set("warden-races", raw == "" and entry or (raw .. "," .. entry))

	player:addCharmPoints(points)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
		"You received %d Charm Point%s for defeating an Echo Warden of this creature type for the first time.",
		points, points == 1 and "" or "s"))
	sendExtended(player, CONFIG.bannerOpcode, "echowarden|" .. points)
	sendExtended(player, CONFIG.bestiaryOpcode, "add|" .. raceId .. ":" .. points)
end

local function onWardenDeath(creature, corpse)
	local mType = creature:getType()
	if corpse and corpse:isContainer() then
		local scrollId, catalystId = math.random(CONFIG.scrollFirst, CONFIG.scrollLast), pickCatalyst()
		local scroll = corpse:addItem(scrollId, 1)
		local catalyst = corpse:addItem(catalystId, 1)
		local p = creature:getPosition()
		log("Echo Warden de %s morto em %d,%d,%d: loot %d (%s) + %d (%s)", creature:getName(), p.x, p.y, p.z,
			scrollId, scroll and "ok" or "FALHOU", catalystId, catalyst and "ok" or "FALHOU")
	else
		log("Echo Warden de %s morto SEM corpo container (loot garantido perdido)", creature:getName())
	end

	local damageMap = creature:getDamageMap() or {}
	for cid in pairs(damageMap) do
		local player = Player(cid)
		if player and mType then
			rewardParticipant(player, mType)
		end
	end

	-- sem lider, quem estava na aura perde o empoderamento
	releaseWarden(creature:getId())
	local raidId = EchoRaids.byMonster[creature:getId()]
	local raid = raidId and EchoRaids.raids[raidId]
	if raid then
		raid.warden = nil
	end
end

-- ---------------------------------------------------------------- eventos
local wardenDeath = CreatureEvent("EchoWardenDeath")
function wardenDeath.onDeath(creature, corpse, killer, mostDamageKiller, unjustified, mostDamageUnjustified)
	onWardenDeath(creature, corpse)
	return true
end
wardenDeath:register()

local raidMonsterDeath = CreatureEvent("EchoRaidMonsterDeath")
function raidMonsterDeath.onDeath(creature)
	local cid = creature:getId()
	local raidId = EchoRaids.byMonster[cid]
	EchoRaids.byMonster[cid] = nil
	EchoRaids.empowered[cid] = nil
	EchoRaids.escortIds[cid] = nil
	local raid = raidId and EchoRaids.raids[raidId]
	if raid then
		local alive = false
		for _, id in ipairs(raid.all) do
			if id ~= cid and Monster(id) then
				alive = true
				break
			end
		end
		if not alive then
			EchoRaids.raids[raidId] = nil
		end
	end
	return true
end
raidMonsterDeath:register()

local empoweredHealth = CreatureEvent("EchoEmpoweredHealth")
function empoweredHealth.onHealthChange(creature, attacker, primaryDamage, primaryType, secondaryDamage, secondaryType, origin)
	-- o dano chega NEGATIVO (valor cru do CombatDamage; so cura e' positiva) — checar
	-- `> 0` aqui nunca dispara (foi o bug do 1o teste do Felipe)
	local isDamage = primaryType ~= COMBAT_HEALING and (primaryDamage < 0 or secondaryDamage < 0)
	if attacker and isDamage and math.random(100) <= CONFIG.empoweredDodgeChance then
		creature:getPosition():sendMagicEffect(CONST_ME_DODGE)
		return 0, primaryType, 0, secondaryType
	end
	return primaryDamage, primaryType, secondaryDamage, secondaryType
end
empoweredHealth:register()

-- gatilho por pisar
local echoStep = MoveEvent()
function echoStep.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	EchoRaids.trigger(player, item)
	return true
end
echoStep:type("stepin")
echoStep:id(CONFIG.echoItemId)
echoStep:register()

-- gatilho por use (15.31: para eco em cima de spit nettle e afins)
local echoUse = Action()
function echoUse.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return EchoRaids.trigger(player, item)
end
echoUse:id(CONFIG.echoItemId)
echoUse:register()

-- eco em cima do corpo (chance pequena, criatura elegivel, zona sem eco e fora do cooldown)
local corpseEcho = EventCallback("EchoRaidCorpseEcho")
function corpseEcho.monsterOnDropLoot(monster, corpse)
	if not monster or not corpse or math.random(CONFIG.corpseChance) ~= 1 then
		return
	end
	if monster:getMaster() or EchoRaids.byMonster[monster:getId()] then
		return
	end
	local mType = monster:getType()
	if not isEligibleType(mType) then
		return
	end
	local position = corpse:getPosition()
	local zoneKey = zoneKeyFor(position)
	local zone = zoneKey and EchoRaids.zones[zoneKey]
	if not zone or zone.echo or os.time() < zone.nextAt then
		return
	end
	if not echoTileOk(position) then
		return
	end
	if placeEchoAt(zoneKey, mType:name(), position) then
		position:sendMagicEffect(CONST_ME_MAGIC_RED)
	end
end
corpseEcho:register()

-- ---------------------------------------------------------------- ciclo
local function ensureEcho(zoneKey)
	local zone = EchoRaids.zones[zoneKey]
	if zone.echo then
		local tile = Tile(Position(zone.echo.x, zone.echo.y, zone.echo.z))
		if tile and tile:getItemById(CONFIG.echoItemId) then
			return false
		end
		zone.echo = nil -- sumiu sem passar pelo trigger (limpeza de tile, reload)
	end
	if os.time() < zone.nextAt then
		return false
	end
	if not placeEcho(zoneKey) then
		zone.nextAt = os.time() + 60 -- tenta de novo daqui a pouco
		return false
	end
	return true
end

local think = GlobalEvent("EchoRaidsThink")
function think.onThink(interval)
	local placed = 0
	for zoneKey in pairs(EchoRaids.zones) do
		if ensureEcho(zoneKey) then
			placed = placed + 1
			if placed >= CONFIG.placePerThink then
				break
			end
		end
	end
	return true
end
think:interval(CONFIG.thinkInterval)
think:register()

local startup = GlobalEvent("EchoRaidsStartup")
function startup.onStartup()
	local n = 0
	for key in pairs(EchoRaidZones) do
		if not EchoRaids.zones[key] then
			EchoRaids.zones[key] = { nextAt = 0 }
		end
		n = n + 1
	end
	log("%d zonas carregadas; os ecos entram %d por ciclo de %ds", n, CONFIG.placePerThink, CONFIG.thinkInterval / 1000)
	return true
end
startup:register()

local login = CreatureEvent("EchoRaidsLogin")
function login.onLogin(player)
	EchoRaids.sendBestiaryState(player)
	return true
end
login:register()

-- ---------------------------------------------------------------- GM / E2E
-- /echo <monstro>            -> poe um eco desse monstro no SQM ao norte
-- /echo <monstro>, warden    -> a raid desse eco sai forcada (warden|influenced|regular)
-- /echo status               -> quantas zonas tem eco no momento
EchoRaids.forcedKind = nil
local echoTalk = TalkAction("/echo")
function echoTalk.onSay(player, words, param)
	local name, kind = param:match("^%s*([^,]-)%s*,%s*(%a+)%s*$")
	name = name or param:trimSpace()
	log("/echo por %s: '%s'", player:getName(), param)
	if name == "status" then
		local withEcho, total = 0, 0
		for _, zone in pairs(EchoRaids.zones) do
			total = total + 1
			if zone.echo then
				withEcho = withEcho + 1
			end
		end
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Echo Raids: %d/%d zonas com eco.", withEcho, total))
		return true
	end
	if not MonsterType(name) then
		player:sendCancelMessage("Monstro desconhecido: " .. name)
		return true
	end
	-- primeiro SQM vizinho em que da para pisar (N, E, S, W)
	local position
	for _, direction in ipairs({ DIRECTION_NORTH, DIRECTION_EAST, DIRECTION_SOUTH, DIRECTION_WEST }) do
		local candidate = player:getPosition()
		candidate:getNextPosition(direction)
		local tile = Tile(candidate)
		if tile and tile:isWalkable(false, true, true, true) and not tile:hasFlag(TILESTATE_PROTECTIONZONE) then
			position = candidate
			break
		end
	end
	if not position then
		player:sendCancelMessage("Nenhum SQM vizinho livre para o eco.")
		return true
	end
	local zoneKey = zoneKeyFor(position) or next(EchoRaidZones)
	if not EchoRaids.zones[zoneKey] then
		EchoRaids.zones[zoneKey] = { nextAt = 0 }
	end
	EchoRaids.forcedKind = kind
	if placeEchoAt(zoneKey, name, position) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Eco de %s colocado em %d,%d,%d (zona %s%s).", name, position.x, position.y, position.z, zoneKey, kind and (", raid " .. kind) or ""))
	else
		player:sendCancelMessage("Nao deu para criar o eco aqui.")
	end
	return true
end
echoTalk:separator(" ")
echoTalk:groupType("god")
echoTalk:register()
