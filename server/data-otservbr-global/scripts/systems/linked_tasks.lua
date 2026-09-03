--[[
Linked Tasks (port RubinOT) — sistema de tasks encadeadas da Adventurer Isle.

Fluxo real deles (fotos do Felipe em jogo, 2026-09-02):
- Adventurer's Stone (templo) -> ilha -> museu no 2o andar da guild (z5) -> portal
  -> salao da ilha-hub (z7, regiao deles importada do cache OTDH em 11840..12287
  x 11840..12543) com 5 ANEIS elementais: verde=sala 1 ... azul=sala 5. O anel da
  sala N so deixa passar quem completou a sala N-1.
- Cada room e uma ilha/torre flutuante tematica (z2..z6) com um pedestal por task e
  a PEDRA COM O PERGAMINHO ao lado (itens 55332..55351, ja no mapa). Clicar na pedra
  DESTRAVADA inicia a task; clicar de novo com os kills completos entrega a
  recompensa. A caca e nos spawns normais do mundo. Task concluida repete a vontade.
- Terminar a ultima task da sala destrava a sala seguinte E o bau final da sala
  (ja no mapa; 1 item aleatorio + garantidos; uma vez por personagem).
- Dinheiro cai no banco; item vai pelo inbox; EXP multiplica pela rate do server.
- So uma task ativa por personagem. !task check / !task clear / !task bonus.
- Kill credita TODO jogador presente no damage map (como o bestiario).

Catalogo (94 tasks, pools, lojas, posicoes): lib/core/linked_tasks_data.lua,
GERADO por tools/linked_tasks/gen_data_lua.py (carregado no load.lua antes do
quest log — o 057_linked_tasks.lua le LinkedTasks.*). GM/E2E: /ltask (god).
]]

local S = LinkedTasks.Storage
local Rooms = LinkedTasks.Rooms

local function log(fmt, ...)
	logger.info("[LinkedTasks] " .. string.format(fmt, ...))
end

-- ---------------------------------------------------------------- estado
local function doneMask(player, room)
	return math.max(player:getStorageValue(S.roomDoneMask + room), 0)
end

local function isDone(player, room, task)
	return bit.band(doneMask(player, room), bit.lshift(1, task - 1)) ~= 0
end

local function setDone(player, room, task)
	player:setStorageValue(S.roomDoneMask + room, bit.bor(doneMask(player, room), bit.lshift(1, task - 1)))
end

local function roomComplete(player, room)
	return doneMask(player, room) == bit.lshift(1, #Rooms[room].tasks) - 1
end

local function unlockedIndex(player, room)
	local v = player:getStorageValue(S.roomUnlocked + room)
	if v >= 1 then
		return v
	end
	if room == 1 then
		return 1 -- sala 1 nasce com a task 1 destravada
	end
	-- sala N abre com a N-1 completa, mesmo sem o storage explicito (caminho GM)
	return roomComplete(player, room - 1) and 1 or 0
end

local function activeTask(player)
	local room = player:getStorageValue(S.activeRoom)
	local task = player:getStorageValue(S.activeTask)
	if room < 1 or task < 1 or not Rooms[room] or not Rooms[room].tasks[task] then
		return nil
	end
	return room, task
end

local function clearActive(player)
	player:setStorageValue(S.activeRoom, -1)
	player:setStorageValue(S.activeTask, -1)
	player:setStorageValue(S.kills, -1)
	player:setStorageValue(S.repeatMode, -1)
end

-- ---------------------------------------------------------------- recompensas
local VOC_EXERCISE = {
	["sorcerer"] = 28557, -- exercise wand
	["master sorcerer"] = 28557,
	["druid"] = 28556, -- exercise rod
	["elder druid"] = 28556,
	["paladin"] = 28555, -- exercise bow
	["royal paladin"] = 28555,
	["knight"] = 28552, -- exercise sword
	["elite knight"] = 28552,
}

local function sendToInbox(player, itemId, amount)
	local inbox = player:getInbox()
	if not inbox then
		return false
	end
	local it = ItemType(itemId)
	if it and it:isStackable() then
		return inbox:addItem(itemId, amount, INDEX_WHEREEVER, FLAG_NOLIMIT) and true or false
	end
	local ok = true
	for _ = 1, amount do
		if not inbox:addItem(itemId, 1, INDEX_WHEREEVER, FLAG_NOLIMIT) then
			ok = false
		end
	end
	return ok
end

local function itemName(itemId)
	local it = ItemType(itemId)
	return it and it:getName() or ("item " .. itemId)
end

local function deliverReward(player, reward, parts)
	if reward.exp then
		local amount = math.floor(reward.exp * player:getFinalBaseRateExperience())
		player:addExperience(amount, true)
		parts[#parts + 1] = string.format("%d experience", amount)
	elseif reward.gold then
		player:setBankBalance(player:getBankBalance() + reward.gold)
		parts[#parts + 1] = string.format("%d gold (bank)", reward.gold)
	elseif reward.item then
		sendToInbox(player, reward.item, reward.count or 1)
		parts[#parts + 1] = string.format("%dx %s", reward.count or 1, itemName(reward.item))
	elseif reward.choice and #reward.choice > 0 then
		local id = reward.choice[math.random(#reward.choice)]
		sendToInbox(player, id, 1)
		parts[#parts + 1] = string.format("1x %s", itemName(id))
	elseif reward.exercise then
		local weaponId = VOC_EXERCISE[player:getVocation():getName():lower()] or 28552
		for _ = 1, reward.count or 1 do
			local inbox = player:getInbox()
			if inbox then
				inbox:addItem(weaponId, reward.exercise, INDEX_WHEREEVER, FLAG_NOLIMIT)
			end
		end
		parts[#parts + 1] = string.format("%dx %s (%d charges)", reward.count or 1, itemName(weaponId), reward.exercise)
	elseif reward.preycards then
		player:addPreyCards(reward.preycards)
		parts[#parts + 1] = string.format("%d Prey Cards", reward.preycards)
	elseif reward.coin then
		local room = player:getStorageValue(S.activeRoom)
		local coinId = Rooms[room] and Rooms[room].coinId
		if coinId then
			sendToInbox(player, coinId, reward.coin)
			parts[#parts + 1] = string.format("%dx %s", reward.coin, itemName(coinId))
		end
	end
end

-- ---------------------------------------------------------------- scrolls
-- posicao -> { room, task }
local scrollAt = {}
for r, roomData in pairs(Rooms) do
	for t, p in ipairs(roomData.scrolls) do
		if roomData.tasks[t] then
			scrollAt[string.format("%d:%d:%d", p.x, p.y, p.z)] = { room = r, task = t }
		end
	end
end

local function scrollKey(position)
	return string.format("%d:%d:%d", position.x, position.y, position.z)
end

local function creaturesLine(task)
	return table.concat(task.creatures, ", ")
end

local function startTask(player, room, task)
	local data = Rooms[room].tasks[task]
	player:setStorageValue(S.started, 1)
	player:setStorageValue(S.activeRoom, room)
	player:setStorageValue(S.activeTask, task)
	player:setStorageValue(S.kills, 0)
	player:setStorageValue(S.repeatMode, isDone(player, room, task) and 1 or -1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
		"Linked Task started: %s%s. Kill %d of: %s. Progress shows in your quest tracker (!task check).",
		data.name, isDone(player, room, task) and " (repetition)" or "", data.kills, creaturesLine(data)))
	player:getPosition():sendMagicEffect(CONST_ME_MAGIC_GREEN)
end

local function completeTask(player, room, task)
	local data = Rooms[room].tasks[task]
	local repeated = player:getStorageValue(S.repeatMode) == 1
	local rewards = repeated and data.repeatRewards or data.firstRewards
	local parts = {}
	for _, reward in ipairs(rewards) do
		deliverReward(player, reward, parts)
	end
	if not repeated then
		setDone(player, room, task)
		local unlocked = unlockedIndex(player, room)
		if task == unlocked and data ~= Rooms[room].tasks[#Rooms[room].tasks] then
			player:setStorageValue(S.roomUnlocked + room, task + 1)
		end
		if roomComplete(player, room) then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
				"You finished ALL tasks of %s! The reward chest of the room is now open for you.", Rooms[room].name))
			if Rooms[room + 1] and unlockedIndex(player, room + 1) < 1 then
				player:setStorageValue(S.roomUnlocked + (room + 1), 1)
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("%s is now unlocked!", Rooms[room + 1].name))
			end
		end
	end
	clearActive(player)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
		"Linked Task complete: %s%s. Rewards: %s. %s",
		data.name, repeated and " (repetition)" or "", table.concat(parts, ", "),
		"Money goes to your bank; items to your inbox."))
	player:getPosition():sendMagicEffect(CONST_ME_FIREWORK_YELLOW)
	log("%s completou %s/%s (%s)", player:getName(), Rooms[room].name, data.name, repeated and "repeat" or "first")
end

local scrollAction = Action()

function scrollAction.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local stonePos = item:getPosition()
	local entry = scrollAt[scrollKey(stonePos)]
	if not entry then
		return false
	end
	local room, task = entry.room, entry.task
	local data = Rooms[room].tasks[task]
	-- animacao do RubinOT: todo clique na pedra desenrola o pergaminho nela
	-- (efeito oficial 194, treasure map — mesma arte/id que o deles)
	stonePos:sendMagicEffect(CONST_ME_TREASURE_MAP)

	local aRoom, aTask = activeTask(player)
	if aRoom == room and aTask == task then
		local kills = math.max(player:getStorageValue(S.kills), 0)
		if kills >= data.kills then
			completeTask(player, room, task)
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
				"Linked Task %s: %d/%d kills (%s).", data.name, kills, data.kills, creaturesLine(data)))
		end
		return true
	end
	if aRoom then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
			"You already have an active task: %s. Finish it or use !task clear first.",
			Rooms[aRoom].tasks[aTask].name))
		return true
	end

	if unlockedIndex(player, room) < 1 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
			"%s is still locked. Finish all tasks of the previous room first.", Rooms[room].name))
		return true
	end
	if task > unlockedIndex(player, room) and not isDone(player, room, task) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
			"This task is not unlocked yet. Your current task in this room: %s.",
			Rooms[room].tasks[unlockedIndex(player, room)].name))
		return true
	end
	startTask(player, room, task)
	return true
end

for key in pairs(scrollAt) do
	local x, y, z = key:match("^(%d+):(%d+):(%d+)$")
	scrollAction:position(Position(tonumber(x), tonumber(y), tonumber(z)))
end
scrollAction:register()

-- ---------------------------------------------------------------- bau final
local chestAction = Action()

function chestAction.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local room
	for r, roomData in pairs(Rooms) do
		local p = roomData.chestPos
		local ip = item:getPosition()
		if ip.x == p.x and ip.y == p.y and ip.z == p.z then
			room = r
			break
		end
	end
	if not room then
		return false
	end
	if not roomComplete(player, room) then
		local done = 0
		local mask = doneMask(player, room)
		while mask > 0 do
			done = done + bit.band(mask, 1)
			mask = bit.rshift(mask, 1)
		end
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
			"The chest is sealed. Finish all tasks of %s first (%d/%d done).",
			Rooms[room].name, done, #Rooms[room].tasks))
		return true
	end
	if player:getStorageValue(S.chestClaimed + room) == 1 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You already claimed this room's reward chest.")
		return true
	end
	local parts = {}
	for _, id in ipairs(Rooms[room].chestGuaranteed) do
		sendToInbox(player, id, 1)
		parts[#parts + 1] = "1x " .. itemName(id)
	end
	local pool = Rooms[room].chestRandom
	if #pool > 0 then
		local id = pool[math.random(#pool)]
		sendToInbox(player, id, 1)
		parts[#parts + 1] = "1x " .. itemName(id)
	end
	player:setStorageValue(S.chestClaimed + room, 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
		"You open the reward chest of %s and receive: %s (sent to your inbox).",
		Rooms[room].name, table.concat(parts, ", ")))
	player:getPosition():sendMagicEffect(CONST_ME_FIREWORK_BLUE)
	log("%s abriu o bau da sala %d: %s", player:getName(), room, table.concat(parts, ", "))
	return true
end

for _, roomData in pairs(Rooms) do
	chestAction:position(Position(roomData.chestPos.x, roomData.chestPos.y, roomData.chestPos.z))
end
chestAction:register()

-- ---------------------------------------------------------------- kill credit
local killCredit = EventCallback("LinkedTasksKillCredit")

function killCredit.monsterOnDropLoot(monster, corpse)
	if not monster or monster:getMaster() then
		return
	end
	local name = monster:getName():lower()
	local damageMap = monster:getDamageMap() or {}
	for cid in pairs(damageMap) do
		local player = Player(cid)
		if player then
			local room, task = activeTask(player)
			if room then
				local data = Rooms[room].tasks[task]
				local kills = math.max(player:getStorageValue(S.kills), 0)
				if kills < data.kills then
					local counts = false
					for _, creature in ipairs(data.creatures) do
						if creature:lower() == name then
							counts = true
							break
						end
					end
					if counts then
						kills = kills + 1
						player:setStorageValue(S.kills, kills)
						if kills >= data.kills then
							player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
								"Linked Task %s complete (%d/%d)! Click the scroll again to claim your reward.",
								data.name, kills, data.kills))
						else
							player:sendTextMessage(MESSAGE_STATUS, string.format(
								"Linked Task %s: %d/%d.", data.name, kills, data.kills))
						end
					end
				end
			end
		end
	end
end

killCredit:register()

-- ---------------------------------------------------------------- portais e aneis
local function teleport(player, to)
	local dest = Position(to.x, to.y, to.z)
	player:teleportTo(dest)
	dest:sendMagicEffect(CONST_ME_TELEPORT)
end

local function makePortal(from, to, check)
	local move = MoveEvent()
	function move.onStepIn(creature, item, position, fromPosition)
		local player = creature:getPlayer()
		if not player then
			return true
		end
		if check and not check(player) then
			return true
		end
		teleport(player, to)
		return true
	end
	move:type("stepin")
	move:position(Position(from.x, from.y, from.z))
	move:register()
end

-- museu da guild -> salao da ilha-hub, e volta. O portal e' o glow 29980 no
-- carpete (pisavel); o clique tambem funciona.
makePortal(LinkedTasks.Portal.entry.from, LinkedTasks.Portal.entry.to)
makePortal(LinkedTasks.Portal.exit.from, LinkedTasks.Portal.exit.to)

local museumPortal = Action()
function museumPortal.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	teleport(player, LinkedTasks.Portal.entry.to)
	return true
end
museumPortal:position(Position(LinkedTasks.Portal.entry.from.x, LinkedTasks.Portal.entry.from.y, LinkedTasks.Portal.entry.from.z))
museumPortal:register()

-- aneis elementais: o anel da sala N exige a sala N-1 completa (mensagem do RubinOT)
for r, roomData in pairs(Rooms) do
	makePortal(roomData.ring, roomData.arrival, function(player)
		if r > 1 and unlockedIndex(player, r) < 1 then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
				"You have not finished %s yet.", Rooms[r - 1].name))
			teleport(player, LinkedTasks.HubArrival)
			return false
		end
		return true
	end)
	-- pad de saida da sala -> salao do hub
	makePortal(roomData.exitPad, LinkedTasks.HubArrival)
end

-- ---------------------------------------------------------------- displays dos pedestais
-- Como no RubinOT: ao lado de cada pedra fica um pedestal com a criatura da task
-- exposta em cima (nome verde = NPC com o outfit do monstro; parado, sem loja/fala).
-- O pedestal e' achado em runtime: tile com o bloco tipico da room a ate' 3 SQMs da
-- pedra (nearest ainda nao usado). Blocos levantados do proprio .otbm:
--   rooms 1/4 = cubo de marmore 15487; room 2 = blocos 5733..5736 sobre 2187;
--   room 3 = plataforma suspensa no fosso (42993/42994); room 5 = bloco 15486
--   (o 15487 da room 5 e' a base da propria pedra-com-pergaminho).
local DISPLAY_BLOCKS = {
	[1] = { 15487 },
	[2] = { 5733, 5734, 5735, 5736 },
	[3] = { 42993 },
	[4] = { 15487 },
	[5] = { 15486 },
}

local displayTypes = {}

local function displayNpcType(creatureName)
	if displayTypes[creatureName] then
		return displayTypes[creatureName]
	end
	local mType = MonsterType(creatureName)
	if not mType then
		log("display sem MonsterType: %s", creatureName)
		return nil
	end
	local npcType = Game.createNpcType(creatureName)
	npcType:register({
		name = creatureName,
		description = creatureName:lower(),
		health = 100,
		maxHealth = 100,
		walkInterval = 0,
		walkRadius = 0,
		outfit = mType:getOutfit(),
		flags = { floorchange = false },
		speechBubble = SPEECHBUBBLE_NONE, -- so exposicao: sem balao de conversa
	})
	displayTypes[creatureName] = npcType
	return npcType
end

local function findPedestal(scroll, room, used)
	local blocks = DISPLAY_BLOCKS[room]
	for radius = 1, 3 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local pos = Position(scroll.x + dx, scroll.y + dy, scroll.z)
					local key = scrollKey(pos)
					if not used[key] then
						local tile = Tile(pos)
						if tile then
							for _, id in ipairs(blocks) do
								if tile:getItemById(id) then
									used[key] = true
									return pos
								end
							end
						end
					end
				end
			end
		end
	end
end

local function spawnDisplays()
	local placed, missing = 0, 0
	for r, roomData in pairs(Rooms) do
		local used = {}
		for t, scroll in ipairs(roomData.scrolls) do
			local data = roomData.tasks[t]
			if data then
				local pos = findPedestal(scroll, r, used)
				if not pos then
					missing = missing + 1
					log("sala %d task %d (%s): pedestal nao achado perto de %d,%d,%d",
						r, t, data.name, scroll.x, scroll.y, scroll.z)
				elseif displayNpcType(data.creatures[1]) then
					local npc = Game.createNpc(data.creatures[1], pos, false, true)
					if npc then
						placed = placed + 1
					else
						missing = missing + 1
						log("sala %d task %d: createNpc falhou em %d,%d,%d", r, t, pos.x, pos.y, pos.z)
					end
				else
					missing = missing + 1
				end
			end
		end
	end
	log("displays dos pedestais: %d no lugar, %d faltando", placed, missing)
end

-- ---------------------------------------------------------------- startup: portais visiveis
local startup = GlobalEvent("LinkedTasksStartup")

local function ensureItem(pos, itemId)
	local position = Position(pos.x, pos.y, pos.z)
	local tile = Tile(position)
	if not tile then
		log("tile ausente em %d,%d,%d (mapa sem o merge da regiao?)", pos.x, pos.y, pos.z)
		return
	end
	if tile:getItemById(itemId) then
		return
	end
	Game.createItem(itemId, 1, position)
end

function startup.onStartup()
	-- as pedras/baus/aneis e o portal do museu (glow teal 55364) ja vem no mapa
	-- importado; criamos so os forcefields de volta
	ensureItem(LinkedTasks.Portal.exit.from, LinkedTasks.PortalItemId)
	for _, roomData in pairs(Rooms) do
		ensureItem(roomData.exitPad, LinkedTasks.PortalItemId)
	end
	log("portais de volta no lugar (hub, museu e 5 rooms)")
	spawnDisplays()
	return true
end

startup:register()

-- ---------------------------------------------------------------- !task
local taskTalk = TalkAction("!task")

function taskTalk.onSay(player, words, param)
	param = param:trimSpace():lower()
	local room, task = activeTask(player)
	if param == "clear" then
		if room then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
				"Linked Task %s cancelled; all progress was reset.", Rooms[room].tasks[task].name))
			clearActive(player)
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have no active Linked Task.")
		end
	elseif param == "bonus" then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have no active task bonus.")
	else -- check (padrao)
		if room then
			local data = Rooms[room].tasks[task]
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(
				"Linked Task %s (%s): %d/%d kills. Creatures: %s.",
				data.name, Rooms[room].name, math.max(player:getStorageValue(S.kills), 0), data.kills,
				creaturesLine(data)))
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have no active Linked Task. Click an unlocked scroll on Adventurer Isle to start one.")
		end
	end
	return true
end

taskTalk:separator(" ")
taskTalk:groupType("normal")
taskTalk:register()

-- ---------------------------------------------------------------- GM / E2E
-- /ltask status | start <sala>,<task> | kills <n> | unlockroom <sala> | claimchest <sala> | tp
local gmTalk = TalkAction("/ltask")

function gmTalk.onSay(player, words, param)
	local cmd, rest = param:match("^%s*(%a+)%s*(.*)$")
	cmd = cmd or "status"
	if cmd == "start" then
		local r, t = rest:match("^(%d+)%s*,%s*(%d+)$")
		r, t = tonumber(r), tonumber(t)
		if not (r and t and Rooms[r] and Rooms[r].tasks[t]) then
			player:sendCancelMessage("/ltask start <sala 1-5>,<task>")
			return true
		end
		clearActive(player)
		player:setStorageValue(S.roomUnlocked + r, math.max(unlockedIndex(player, r), t))
		startTask(player, r, t)
	elseif cmd == "kills" then
		local n = tonumber(rest)
		local r = activeTask(player)
		if not r or not n then
			player:sendCancelMessage("sem task ativa ou uso: /ltask kills <n>")
			return true
		end
		player:setStorageValue(S.kills, n)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "kills = " .. n)
	elseif cmd == "unlockroom" then
		local r = tonumber(rest)
		if not (r and Rooms[r]) then
			player:sendCancelMessage("/ltask unlockroom <1-5>")
			return true
		end
		player:setStorageValue(S.roomUnlocked + r, 1)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "sala " .. r .. " destravada")
	elseif cmd == "completeroom" then
		local r = tonumber(rest)
		if not (r and Rooms[r]) then
			player:sendCancelMessage("/ltask completeroom <1-5>")
			return true
		end
		player:setStorageValue(S.roomDoneMask + r, bit.lshift(1, #Rooms[r].tasks) - 1)
		player:setStorageValue(S.started, 1)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "sala " .. r .. " concluida (mask cheia)")
	elseif cmd == "tppos" then
		local x, y, z = rest:match("^(%d+)%s*,%s*(%d+)%s*,%s*(%d+)$")
		if not x then
			player:sendCancelMessage("/ltask tppos x,y,z")
			return true
		end
		local dest = Position(tonumber(x), tonumber(y), tonumber(z))
		player:teleportTo(dest)
		dest:sendMagicEffect(CONST_ME_TELEPORT)
	elseif cmd == "tp" then
		local dest
		local roomN = rest:match("^room(%d)$")
		if roomN and Rooms[tonumber(roomN)] then
			local p = Rooms[tonumber(roomN)].arrival
			dest = Position(p.x, p.y, p.z)
		elseif rest == "isle" then
			dest = Position(32206, 32313, 5) -- museu da guild, ao lado do portal
		else
			dest = Position(LinkedTasks.HubArrival.x, LinkedTasks.HubArrival.y, LinkedTasks.HubArrival.z)
		end
		player:teleportTo(dest)
		dest:sendMagicEffect(CONST_ME_TELEPORT)
	else
		local r, t = activeTask(player)
		local lines = {}
		if r then
			lines[#lines + 1] = string.format("ativa: sala %d task %d kills %d", r, t,
				math.max(player:getStorageValue(S.kills), 0))
		else
			lines[#lines + 1] = "sem task ativa"
		end
		for ri = 1, 5 do
			lines[#lines + 1] = string.format("sala %d: unlocked=%d mask=%d chest=%s", ri,
				unlockedIndex(player, ri), doneMask(player, ri),
				player:getStorageValue(S.chestClaimed + ri) == 1 and "sim" or "nao")
		end
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, table.concat(lines, "\n"))
	end
	return true
end

gmTalk:separator(" ")
gmTalk:groupType("god")
gmTalk:register()
