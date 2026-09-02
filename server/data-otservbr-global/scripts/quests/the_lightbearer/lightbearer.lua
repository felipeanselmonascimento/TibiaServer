-- The Lightbearer (evento de novembro, 8.54) — sistema inteiro num arquivo so
-- (config no topo; a ordem de carga dos revscripts nao garante lib antes de uso).
--
-- Mecanica (TibiaWiki, The Lightbearer/Spoiler): 10 Lightbringer's Basins (9043)
-- espalhadas pelo mundo tem que ficar acesas por 96 h. A Magical Torch (9042, o
-- Lucius do templo entrega) usada numa bacia zera o timer dela para 180 min e
-- credita a bacia ao jogador (bitmask, uma vez por edicao); cada uso tem chance
-- de "raid" — levas das criaturas da bacia por ~5 min, em dificuldade crescente.
-- Se QUALQUER bacia apagar, o evento falha. Sucesso libera as recompensas nas
-- estatuas de Fafnar do templo por 15 dias (1+ bacia = trofeu de prata; as 10 =
-- ouro + True Lightbearer).
--
-- Estado global em kv.scoped("lightbearer"): active, edition, endtime, basin<i>,
-- result ("success"/"failed"), rewarduntil, autoyear. Por jogador: storages
-- U8_5.TheLightbearer (BasinsMask/BasinsEdition/RewardEdition).
--
-- GM: /lightbearer start [horas] | stop | fail | status. Auto-start em 11/11
-- (uma vez por ano) e duracao padrao de 96 h.
--
-- Simplificacoes anotadas: buff mundial (+10% shared xp, leech) e as raids de
-- Spirit of Light/Essence of Darkness nas cidades NAO entram; lado ruim do
-- templo ganha 2 Eclipse Knights de sabor quando o evento falha; Moon Backpack
-- (uma vez por char, para sempre) fora do escopo.

local STORAGE = Storage.Quest.U8_5.TheLightbearer
local TORCH = 9042
local BASIN_ITEM = 9043
local BASIN_AID_BASE = 58210 -- 58211..58220
local STATUE_AID = 58230
local BASIN_MINUTES = 180
local DEFAULT_HOURS = 96
local RAID_CHANCE = 40 -- % por uso de tocha
local ALL_MASK = 1023 -- 10 bacias

local BASINS = {
	{ name = "Formorgar Glacier", pos = Position(32080, 31122, 1), creatures = { "Winter Wolf", "Ice Golem", "Crystal Spider", "Bane of Light" } },
	{ name = "Plains of Havoc", pos = Position(32829, 32355, 7), creatures = { "Cyclops", "Orc Leader", "Giant Spider", "Midnight Warrior" } },
	{ name = "Forbidden Lands", pos = Position(33016, 32554, 7), creatures = { "Stone Golem", "Massive Earth Elemental", "Behemoth", "Midnight Spawn" } },
	{ name = "Dwacatra", pos = Position(32599, 31899, 14), creatures = { "Dwarf Soldier", "Dwarf Guard", "Minotaur Mage", "Bride of Night" } },
	{ name = "Ramoa", pos = Position(31895, 32584, 7), creatures = { "Bonebeast", "Demon Skeleton", "Giant Spider", "Shadow Hound" } },
	{ name = "Hero Cave", pos = Position(33231, 31639, 13), creatures = { "Dark Magician", "Priestess", "Hero", "Herald of Gloom" } },
	{ name = "Drefia", pos = Position(33015, 32385, 11), creatures = { "Necromancer", "Blood Priest", "Ghoul", "Acolyte of Darkness" } },
	{ name = "Hellgate", pos = Position(32751, 31643, 14), creatures = { "Elder Bonelord", "Demon Skeleton", "Rotworm", "Nightslayer" } },
	{ name = "Tarpit Tomb", pos = Position(33193, 32691, 11), creatures = { "Ghoul", "Carniphila", "Honour Guard", "Doomsday Cultist" } },
	{ name = "Magician Quarter", pos = Position(32824, 31032, 8), creatures = { "Gozzler", "Plaguesmith", "Hellspawn", "Duskbringer" } },
}

local STATUES = { Position(31969, 32040, 6), Position(31975, 32040, 6) }
local BAD_SIDE_SPAWNS = { Position(31948, 32062, 7), Position(31955, 32068, 7) }

Lightbearer = {}

local function store()
	return kv.scoped("lightbearer")
end

function Lightbearer.isActive()
	return (store():get("active") or 0) == 1
end

function Lightbearer.edition()
	return store():get("edition") or 0
end

local function basinKey(i)
	return "basin" .. i
end

local function plantBasins()
	for i, basin in ipairs(BASINS) do
		local tile = Tile(basin.pos)
		if tile then
			local item = tile:getItemById(BASIN_ITEM)
			if not item then
				item = Game.createItem(BASIN_ITEM, 1, basin.pos)
			end
			if item then
				item:setActionId(BASIN_AID_BASE + i)
			end
		end
	end
end

local function plantStatues()
	for _, pos in ipairs(STATUES) do
		local tile = Tile(pos)
		if tile then
			local statue = tile:getItemById(31161)
			if not statue then
				statue = Game.createItem(31161, 1, pos)
			end
			if statue then
				statue:setActionId(STATUE_AID)
			end
		end
	end
end

function Lightbearer.start(hours)
	local s = store()
	local now = os.time()
	s:set("edition", (s:get("edition") or 0) + 1)
	s:set("active", 1)
	s:set("result", "")
	s:set("endtime", now + (hours or DEFAULT_HOURS) * 3600)
	for i = 1, #BASINS do
		s:set(basinKey(i), now + BASIN_MINUTES * 60)
	end
	plantBasins()
	Game.broadcastMessage("The veil between the worlds grows thin! Lucius calls for Lightbearers: seek him in the Magician Quarter of Yalahar and keep the ten sacred basins burning!", MESSAGE_EVENT_ADVANCE)
end

local function finish(success)
	local s = store()
	s:set("active", 0)
	if success then
		s:set("result", "success")
		s:set("rewarduntil", os.time() + 15 * 24 * 3600)
		Game.broadcastMessage("The Lightbearers have prevailed! The basins burned through the darkest nights. Seek the Statues of Fafnar in the Temple of Light for your reward!", MESSAGE_EVENT_ADVANCE)
	else
		s:set("result", "failed")
		Game.broadcastMessage("Strong demonic creatures have passed the border to our world and invade the Temple of Light! Run, as long as you still can - or fight them, if you dare!", MESSAGE_EVENT_ADVANCE)
		-- sabor no lado ruim do templo
		for _, pos in ipairs(BAD_SIDE_SPAWNS) do
			local monster = Game.createMonster("Eclipse Knight", pos, true, true)
			if monster then
				pos:sendMagicEffect(CONST_ME_TELEPORT)
			end
		end
	end
end

Lightbearer.finish = finish

-- ------------------------------------------------------------------ a tocha
local function raid(basin)
	-- levas por ~5 min, dificuldade crescente: 2x fraca, 2x media, 1x forte + a
	-- criatura unica da bacia por ultimo
	local waves = {
		{ delay = 3 * 1000, list = { basin.creatures[1], basin.creatures[1] } },
		{ delay = 90 * 1000, list = { basin.creatures[2], basin.creatures[2] } },
		{ delay = 180 * 1000, list = { basin.creatures[3], basin.creatures[4] } },
	}
	for _, wave in ipairs(waves) do
		addEvent(function()
			for _, name in ipairs(wave.list) do
				local pos = Position(basin.pos.x + math.random(-3, 3), basin.pos.y + math.random(-3, 3), basin.pos.z)
				local monster = Game.createMonster(name, pos, true, true)
				if monster then
					pos:sendMagicEffect(CONST_ME_TELEPORT)
				end
			end
		end, wave.delay)
	end
end

local torch = Action()
function torch.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local aid = target and target.actionid or 0
	local index = aid - BASIN_AID_BASE
	if index < 1 or index > #BASINS then
		return false
	end
	if not Lightbearer.isActive() then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The basin rests cold. The veil is at rest for now.")
		return true
	end
	local basin = BASINS[index]
	local s = store()
	s:set(basinKey(index), os.time() + BASIN_MINUTES * 60)
	-- credito por jogador (uma vez por edicao)
	local edition = Lightbearer.edition()
	if player:getStorageValue(STORAGE.BasinsEdition) ~= edition then
		player:setStorageValue(STORAGE.BasinsEdition, edition)
		player:setStorageValue(STORAGE.BasinsMask, 0)
	end
	local mask = math.max(player:getStorageValue(STORAGE.BasinsMask), 0)
	local bit_i = 2 ^ (index - 1)
	if bit.band(mask, bit_i) == 0 then
		player:setStorageValue(STORAGE.BasinsMask, bit.bor(mask, bit_i))
		local total = 0
		local newMask = bit.bor(mask, bit_i)
		for i = 0, 9 do
			if bit.band(newMask, 2 ^ i) ~= 0 then
				total = total + 1
			end
		end
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("You have lit the %s basin (%d/10 this year).", basin.name, total))
	end
	toPosition:sendMagicEffect(CONST_ME_FIREATTACK)
	if math.random(100) <= RAID_CHANCE then
		Game.broadcastMessage(string.format("%s keeps the basin burning for another three hours, but creatures of darkness are coming to take over the light!", player:getName()), MESSAGE_EVENT_ADVANCE)
		raid(basin)
	else
		Game.broadcastMessage(string.format("%s keeps the basin burning for another three hours.", player:getName()), MESSAGE_EVENT_ADVANCE)
	end
	return true
end
torch:id(TORCH)
torch:register()

-- --------------------------------------------------------------- as estatuas
local BROCADE_BASE = {
	{ 6299, 1 }, -- death ring
	{ 3098, 1 }, -- ring of healing
	{ 3049, 1 }, -- stealth ring
	{ 3053, 1 }, -- time ring
	{ 6526, 50 }, -- christmas tokens
	{ 9058, 2 }, -- gold ingots
	{ 282, 1 }, -- giant shimmering pearl
	{ 9057, 30 }, -- small topazes
}

local function fillContainer(player, containerId, contents)
	local backpack = player:addItem(containerId, 1)
	if not backpack then
		return
	end
	for _, entry in ipairs(contents) do
		backpack:addItem(entry[1], entry[2])
	end
end

local statue = Action()
function statue.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local s = store()
	if s:get("result") ~= "success" or os.time() > (s:get("rewarduntil") or 0) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The statue of Fafnar stands silent.")
		return true
	end
	local edition = Lightbearer.edition()
	if player:getStorageValue(STORAGE.BasinsEdition) ~= edition or math.max(player:getStorageValue(STORAGE.BasinsMask), 0) == 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The statue only honours those who kept the basins burning.")
		return true
	end
	if player:getStorageValue(STORAGE.RewardEdition) == edition then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Fafnar has already rewarded you this year.")
		return true
	end
	player:setStorageValue(STORAGE.RewardEdition, edition)
	local mask = player:getStorageValue(STORAGE.BasinsMask)
	player:addAchievement("Keeper of the Flame")
	player:addAchievement("I Did My Part")
	player:addItem(9615, 20) -- midnight shards
	fillContainer(player, 8860, BROCADE_BASE) -- brocade backpack
	if mask == ALL_MASK then
		player:addAchievement("True Lightbearer")
		player:addItem(9626, 1) -- golden fafnar trophy
		local extra = { { 9615, 10 } }
		if math.random(100) == 1 then
			extra[#extra + 1] = { 49176, 1 } -- celestial torch (raro)
		end
		fillContainer(player, 8860, extra)
		fillContainer(player, 9605, { -- crown backpack
			{ 3048, 1 }, -- might ring
			{ 3098, 2 }, -- rings of healing
			{ 6499, 50 }, -- demonic essences
			{ 9058, 4 }, -- gold ingots
			{ 3036, 1 }, -- violet gem
			{ 3028, 40 }, -- small diamonds
		})
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Fafnar honours a TRUE Lightbearer! You receive the golden trophy and the treasures of the light.")
	else
		player:addItem(9627, 1) -- silver fafnar trophy
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Fafnar honours your help against the darkness. You receive the silver trophy.")
	end
	player:getPosition():sendMagicEffect(CONST_ME_HOLYAREA)
	return true
end
statue:aid(STATUE_AID)
statue:register()

-- ------------------------------------------------------------------- o tick
local tick = GlobalEvent("lightbearer.tick")
function tick.onThink(interval)
	local s = store()
	-- auto-start: 11 de novembro, uma vez por ano
	local year = tonumber(os.date("%Y"))
	if not Lightbearer.isActive() and os.date("%m-%d") == "11-11" and (s:get("autoyear") or 0) ~= year then
		s:set("autoyear", year)
		Lightbearer.start(DEFAULT_HOURS)
		return true
	end
	if not Lightbearer.isActive() then
		return true
	end
	local now = os.time()
	for i, basin in ipairs(BASINS) do
		local untilTs = s:get(basinKey(i)) or 0
		if now > untilTs then
			Game.broadcastMessage(string.format("The basin at %s has gone out...", basin.name), MESSAGE_EVENT_ADVANCE)
			finish(false)
			return true
		end
	end
	if now >= (s:get("endtime") or 0) then
		finish(true)
	end
	return true
end
tick:interval(60 * 1000)
tick:register()

-- boot: estatuas sempre; bacias so com o evento ativo
local startup = GlobalEvent("lightbearer.startup")
function startup.onStartup()
	plantStatues()
	if Lightbearer.isActive() then
		plantBasins()
	end
	return true
end
startup:register()

-- ------------------------------------------------------------------ comando
local cmd = TalkAction("/lightbearer")
function cmd.onSay(player, words, param)
	local s = store()
	local args = param:split(" ")
	local sub = args[1] or ""
	if sub == "start" then
		Lightbearer.start(tonumber(args[2]) or DEFAULT_HOURS)
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, string.format("Lightbearer edition %d started.", Lightbearer.edition()))
	elseif sub == "stop" then
		s:set("active", 0)
		s:set("result", "")
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Lightbearer stopped (no result).")
	elseif sub == "win" then
		finish(true)
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Lightbearer finished as SUCCESS.")
	elseif sub == "fail" then
		finish(false)
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Lightbearer finished as FAILED.")
	elseif sub == "e2e-golden" then
		-- gancho do E2E: credita as 10 bacias e libera nova recompensa
		player:setStorageValue(STORAGE.BasinsEdition, Lightbearer.edition())
		player:setStorageValue(STORAGE.BasinsMask, ALL_MASK)
		player:setStorageValue(STORAGE.RewardEdition, -1)
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, "Lightbearer: all 10 basins credited.")
	else
		local lines = { string.format("Lightbearer: active=%d edition=%d result=%s", s:get("active") or 0, Lightbearer.edition(), tostring(s:get("result") or "")) }
		if Lightbearer.isActive() then
			local now = os.time()
			for i, basin in ipairs(BASINS) do
				lines[#lines + 1] = string.format("%d. %s: %d min", i, basin.name, math.max(0, math.floor(((s:get(basinKey(i)) or 0) - now) / 60)))
			end
			lines[#lines + 1] = string.format("ends in %d min", math.max(0, math.floor(((s:get("endtime") or 0) - now) / 60)))
		end
		player:sendTextMessage(MESSAGE_ADMINISTRATOR, table.concat(lines, "\n"))
	end
	return true
end
cmd:separator(" ")
cmd:groupType("god")
cmd:register()
