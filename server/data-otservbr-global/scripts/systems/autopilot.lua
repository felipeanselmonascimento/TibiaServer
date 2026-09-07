-- Autopilot (Elysera): o SERVIDOR caca com o personagem.
--
-- O jogador escolhe uma hunt (lib/core/autopilot_hunts.lua, gerado) e o servidor faz o
-- ciclo inteiro: repoe supplies na loja da hunt, anda ate' os waypoints, escolhe alvo,
-- persegue, usa potion/spells do preset do Helper, loota os corpos e volta para vender
-- quando as potions acabam ou a cap enche. Tudo passa pelos mesmos caminhos que um
-- client usaria (Player:walkTo / setTarget / castSpellWords / useItemOnCreature — binds
-- em player_functions.cpp), entao cooldown, mana, PZ e cap valem igual.
--
-- Comandos: !autopilot start [hunt] | stop | status | list
-- Opcode estendido 118 (webclient): C->S "start|<hunt>", "stop", "preset|<...>"
--                                     S->C "state|<fase>|<texto>|<alvo>|<kills>|<potions>|<ouro>|<hunt>"
--                                          "hunts|<key>	<nome>	<lvmin>	<lvmax>	<cidade>	<descricao>	<monstro,...>;..."

local OPCODE = 118
local TICK_MS = 400
local FLEE_HP_PERCENT = 25
local POTION_INTERVAL = 1000
local CAST_INTERVAL = 700
local LOOT_RADIUS = 6
local SEE_X, SEE_Y = 7, 5
local STUCK_MS = 3500
local MIN_FREE_CAP = 60

Autopilot = Autopilot or {}
local sessions = {} -- [playerId] = estado

-- ---------------------------------------------------------------- util
local function chebyshev(a, b)
	return math.max(math.abs(a.x - b.x), math.abs(a.y - b.y))
end

local function send(player, text)
	local msg = NetworkMessage()
	msg:addByte(0x32)
	msg:addByte(OPCODE)
	msg:addString(text, "autopilot")
	msg:sendToPlayer(player)
	msg:delete()
end

local function pct(cur, max)
	if not max or max <= 0 then
		return 100
	end
	return cur * 100 / max
end

local function hpPercent(player)
	return pct(player:getHealth(), player:getMaxHealth())
end

local function manaPercent(player)
	return pct(player:getMana(), player:getMaxMana())
end

-- sem os.mtime no Canary: o proprio tick (400 ms) e' o relogio da sessao, em ms (st.t)
local function clockMs(st)
	return st.t or 0
end

-- estado para a UI: fase + texto + alvo + contadores
local function report(st, player, text)
	st.text = text or st.text or ""
	local target = player:getTarget()
	send(player, string.format("state|%s|%s|%s|%d|%d|%d|%s", st.phase, st.text, target and target:getName() or "", st.kills, player:getItemCount(st.potionId), st.gold, st.hunt or ""))
end

local function say(st, player, text)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[Autopilot] " .. text)
	report(st, player, text)
end

-- ---------------------------------------------------------------- preset do Helper
-- "preset|heal:<words>@<pct>;...|pot:<id>@<pct>;...|shoot:<words>@<creatures>@<manapct>;..."
local function parsePreset(buffer)
	local preset = { heal = {}, potions = {}, shoot = {} }
	for section in string.gmatch(buffer, "|([^|]+)") do
		local kind, body = string.match(section, "^(%a+):(.*)$")
		if kind == "heal" then
			for words, p in string.gmatch(body, "([^;@]+)@(%d+)") do
				table.insert(preset.heal, { words = words, percent = tonumber(p) })
			end
		elseif kind == "pot" then
			for id, p in string.gmatch(body, "(%d+)@(%d+)") do
				table.insert(preset.potions, { id = tonumber(id), percent = tonumber(p) })
			end
		elseif kind == "shoot" then
			for words, c, p in string.gmatch(body, "([^;@]+)@(%d+)@(%d+)") do
				table.insert(preset.shoot, { words = words, creatures = tonumber(c), percent = tonumber(p) })
			end
		end
	end
	table.sort(preset.heal, function(a, b)
		return a.percent < b.percent
	end)
	return preset
end

-- ---------------------------------------------------------------- mundo
local function monstersNear(player, hunt, rx, ry, st)
	local pos = player:getPosition()
	local out = {}
	local t = st and clockMs(st) or 0
	for _, c in ipairs(Game.getSpectators(pos, false, false, rx, rx, ry, ry)) do
		if c:isMonster() and hunt.monsters[c:getName()] and c:getHealth() > 0 and not c:getMaster() then
			local banned = st and st.banned[c:getId()]
			if not banned or banned < t then
				table.insert(out, c)
			end
		end
	end
	table.sort(out, function(a, b)
		return chebyshev(pos, a:getPosition()) < chebyshev(pos, b:getPosition())
	end)
	return out
end

local function monstersWithin(player, hunt, r)
	local n = 0
	local pos = player:getPosition()
	for _, c in ipairs(monstersNear(player, hunt, r, r, nil)) do
		if chebyshev(pos, c:getPosition()) <= r then
			n = n + 1
		end
	end
	return n
end

local function corpseKey(item)
	local p = item:getPosition()
	return string.format("%d:%d:%d:%d", p.x, p.y, p.z, item:getId())
end

-- corpos com loot num raio (no mesmo andar), ignorando os ja' saqueados
local function corpsesNear(st, player, r)
	local pos = player:getPosition()
	local out = {}
	for dy = -r, r do
		for dx = -r, r do
			local tile = Tile(Position(pos.x + dx, pos.y + dy, pos.z))
			if tile then
				local items = tile:getItems()
				if items then
					for _, item in ipairs(items) do
						if item:isContainer() and item:getType():isCorpse() and not st.looted[corpseKey(item)] then
							table.insert(out, item)
						end
					end
				end
			end
		end
	end
	table.sort(out, function(a, b)
		return chebyshev(pos, a:getPosition()) < chebyshev(pos, b:getPosition())
	end)
	return out
end

local function backpack(player)
	local bp = player:getSlotItem(CONST_SLOT_BACKPACK)
	if bp and bp:isContainer() then
		return Container(bp:getUniqueId())
	end
	return nil
end

local function lootCorpse(st, player, corpse)
	local bp = backpack(player)
	local container = Container(corpse:getUniqueId())
	local took, gold = 0, 0
	if container then
		for _, item in ipairs(container:getItems()) do
			local id = item:getId()
			local count = item:getCount()
			if id == 3031 or id == 3035 or id == 3043 then -- gold, platinum, crystal
				local worth = count * (id == 3031 and 1 or id == 3035 and 100 or 10000)
				if item:remove() then
					player:addMoney(worth)
					gold = gold + worth
				end
			elseif bp then
				local lootId = id
				if item:moveTo(bp) then
					took = took + 1
					st.lootIds[lootId] = true -- so' o que veio de corpo pode ser vendido
				end
			end
		end
	end
	st.looted[corpseKey(corpse)] = clockMs(st)
	st.gold = st.gold + gold
	return took, gold
end

-- ---------------------------------------------------------------- andar
local function walkTo(st, player, pos, maxDist)
	local here = player:getPosition()
	if chebyshev(here, pos) <= (maxDist or 0) and here.z == pos.z then
		return true
	end
	local key = string.format("%d:%d:%d", pos.x, pos.y, pos.z)
	local t = clockMs(st)
	-- re-emite o caminho a cada 1,5 s ou quando o alvo mudou (o autowalk do servidor consome a fila)
	if st.walkKey ~= key or t - (st.walkAt or 0) > 1500 then
		st.walkKey = key
		st.walkAt = t
		if not player:walkTo(pos, 0, maxDist or 0, 300) then
			st.walkFails = (st.walkFails or 0) + 1
			return false
		end
	end
	-- travado: posicao nao muda ha' STUCK_MS
	if st.lastPos and st.lastPos.x == here.x and st.lastPos.y == here.y and st.lastPos.z == here.z then
		if t - (st.lastMoveAt or t) > STUCK_MS then
			return nil -- sinal de "preso"
		end
	else
		st.lastPos = here
		st.lastMoveAt = t
	end
	return false
end

-- ---------------------------------------------------------------- combate
local function fight(st, player, hunt)
	local t = clockMs(st)
	local hp = hpPercent(player)
	local preset = st.preset

	-- potion de vida: preset do Helper ou a padrao da hunt
	local potions = preset and #preset.potions > 0 and preset.potions or { { id = st.potionId, percent = hunt.hpPotionPercent } }
	for _, p in ipairs(potions) do
		if hp <= p.percent and player:getItemCount(p.id) > 0 and t - (st.lastPotionAt or 0) >= POTION_INTERVAL then
			player:useItemOnCreature(p.id, player)
			st.lastPotionAt = t
			st.potionsUsed = st.potionsUsed + 1
			break
		end
	end
	-- cura por spell (menor % primeiro)
	if preset then
		for _, s in ipairs(preset.heal) do
			if hp <= s.percent and t - (st.lastHealAt or 0) >= CAST_INTERVAL then
				player:castSpellWords(s.words)
				st.lastHealAt = t
				break
			end
		end
	end

	-- alvo
	local target = player:getTarget()
	if target and (target:getHealth() <= 0 or not hunt.monsters[target:getName()] or chebyshev(player:getPosition(), target:getPosition()) > SEE_X) then
		target = nil
	end
	-- alvo parado: vida dele nao muda ha' 8 s (atras de cerca, andar errado, inalcancavel) -> bane 30 s
	if target then
		local hpNow = target:getHealth()
		if st.targetId ~= target:getId() then
			st.targetId, st.targetHp, st.targetHpAt = target:getId(), hpNow, t
		elseif hpNow ~= st.targetHp then
			st.targetHp, st.targetHpAt = hpNow, t
		elseif t - (st.targetHpAt or t) > 8000 then
			st.banned[target:getId()] = t + 30000
			player:setTarget(nil)
			report(st, player, "largando " .. target:getName() .. " (inalcancavel)")
			target = nil
			st.targetId = nil
		end
	end
	if not target then
		local here = player:getPosition()
		for _, c in ipairs(monstersNear(player, hunt, SEE_X, SEE_Y, st)) do
			local cpos = c:getPosition()
			if chebyshev(here, cpos) <= 1 or player:getPathTo(cpos, 0, 1, true, true, 14) then
				target = c
				break
			end
		end
		if target then
			player:setTarget(target)
			player:setFightModes(FIGHTMODE_BALANCED, true, true)
			st.walkKey = nil -- o chase do servidor assume o passo
			st.targetId, st.targetHp, st.targetHpAt = target:getId(), target:getHealth(), t
			report(st, player, "atacando " .. target:getName())
		end
	end
	if not target then
		return false
	end

	-- shooter do preset: spells de area por bichos a 1 SQM
	if preset and t - (st.lastCastAt or 0) >= CAST_INTERVAL then
		local near = monstersWithin(player, hunt, 1)
		local mp = manaPercent(player)
		for _, s in ipairs(preset.shoot) do
			if near >= s.creatures and mp >= s.percent then
				player:castSpellWords(s.words)
				st.lastCastAt = t
				break
			end
		end
	end
	return true
end

-- ---------------------------------------------------------------- loja
local function shopping(st, player, hunt)
	local shop = hunt.shop
	local sold, earned = 0, 0
	local bp = backpack(player)
	if bp then
		for _, item in ipairs(bp:getItems(true)) do
			local price = shop.buys[item:getId()]
			if price and st.lootIds[item:getId()] then
				local count = item:getCount()
				if item:remove() then
					player:addMoney(price * count)
					sold = sold + count
					earned = earned + price * count
				end
			end
		end
	end
	local bought = {}
	for _, sup in ipairs(hunt.supplies) do
		local have = player:getItemCount(sup.id)
		local need = sup.want - have
		local price = shop.sells[sup.id]
		if need > 0 and price then
			local afford = math.min(need, math.floor(player:getMoney() / price))
			if afford > 0 and player:removeMoney(afford * price, 0, false) then
				player:addItem(sup.id, afford)
				table.insert(bought, string.format("%dx %s", afford, sup.name))
			end
		end
	end
	st.gold = st.gold + earned
	local parts = {}
	if sold > 0 then
		table.insert(parts, string.format("vendeu %d itens por %d gp", sold, earned))
	end
	if #bought > 0 then
		table.insert(parts, "comprou " .. table.concat(bought, ", "))
	end
	say(st, player, #parts > 0 and (shop.npc .. ": " .. table.concat(parts, "; ")) or (shop.npc .. ": nada para negociar"))
end

local function needsShop(player, hunt)
	for _, sup in ipairs(hunt.supplies) do
		if player:getItemCount(sup.id) < sup.min and hunt.shop.sells[sup.id] and player:getMoney() >= hunt.shop.sells[sup.id] then
			return "sem " .. sup.name
		end
	end
	if player:getFreeCapacity() < MIN_FREE_CAP then
		return "mochila cheia"
	end
	return nil
end

-- ---------------------------------------------------------------- maquina de estados
local function setPhase(st, player, phase, text)
	if st.phase ~= phase then
		st.phase = phase
		st.walkKey = nil
		st.phaseAt = clockMs(st)
		say(st, player, text)
	end
end

local function tick(playerId)
	local st = sessions[playerId]
	if not st then
		return
	end
	local player = Player(playerId)
	if not player or player:getHealth() <= 0 then
		sessions[playerId] = nil
		return
	end
	local hunt = AutopilotHunts[st.hunt]
	st.t = (st.t or 0) + TICK_MS
	local ok, err = pcall(function()
		local hp = hpPercent(player)
		local here = player:getPosition()

		-- fugir: vida baixa e sem potion
		if st.phase ~= "flee" and hp <= FLEE_HP_PERCENT and player:getItemCount(st.potionId) == 0 then
			player:setTarget(nil)
			setPhase(st, player, "flee", "vida baixa e sem potion: voltando ao templo")
		end

		if st.phase == "flee" then
			if walkTo(st, player, hunt.temple, 1) then
				setPhase(st, player, "shop", "no templo; indo repor na loja")
			elseif hp > 70 then
				setPhase(st, player, "hunt", "recuperou; voltando a cacar")
			end
			return
		end

		if st.phase == "shop" then
			local r = walkTo(st, player, hunt.shop.position, 2)
			if r == true then
				shopping(st, player, hunt)
				st.wp = 1
				setPhase(st, player, "travel", "indo para a hunt")
			elseif r == nil then
				st.walkKey = nil
			end
			return
		end

		if st.phase == "travel" or st.phase == "hunt" or st.phase == "loot" then
			-- corpo colado: saqueia ja', mesmo no meio da luta (senao os corpos acumulam)
			for _, corpse in ipairs(corpsesNear(st, player, 1)) do
				local took, gold = lootCorpse(st, player, corpse)
				report(st, player, string.format("lootou %d itens e %d gp", took, gold))
			end
			-- combate tem prioridade em qualquer fase
			if fight(st, player, hunt) then
				if st.phase ~= "hunt" then
					setPhase(st, player, "hunt", "cacando")
				end
				return
			end
			-- corpos para saquear
			local corpses = corpsesNear(st, player, LOOT_RADIUS)
			if corpses[1] then
				local corpse = corpses[1]
				if chebyshev(here, corpse:getPosition()) <= 1 then
					local took, gold = lootCorpse(st, player, corpse)
					report(st, player, string.format("lootou %d itens e %d gp", took, gold))
				else
					if st.phase ~= "loot" then
						setPhase(st, player, "loot", "indo saquear o corpo")
					end
					if walkTo(st, player, corpse:getPosition(), 1) == nil then
						st.looted[corpseKey(corpse)] = clockMs(st) -- inalcancavel
						st.walkKey = nil
					end
				end
				return
			end
			-- precisa repor?
			local why = needsShop(player, hunt)
			if why then
				setPhase(st, player, "shop", why .. ": indo para a loja")
				return
			end
			-- proximo waypoint
			if st.phase ~= "travel" then
				setPhase(st, player, "travel", "procurando bichos")
			end
			local wp = hunt.waypoints[st.wp]
			local r = walkTo(st, player, wp, 2)
			if r == true or r == nil then
				st.wp = st.wp % #hunt.waypoints + 1
				st.walkKey = nil
			end
		end
	end)
	if not ok then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[Autopilot] erro: " .. tostring(err))
		logger.error("[autopilot] {}: {}", player:getName(), tostring(err))
	end
	addEvent(tick, TICK_MS, playerId)
end

-- ---------------------------------------------------------------- API
function Autopilot.start(player, huntKey)
	huntKey = huntKey or "newhaven"
	local hunt = AutopilotHunts[huntKey]
	if not hunt then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[Autopilot] hunt desconhecida: " .. tostring(huntKey))
		return false
	end
	local level = player:getLevel()
	if level < hunt.minLevel or level > hunt.maxLevel then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("[Autopilot] %s e' para level %d a %d.", hunt.name, hunt.minLevel, hunt.maxLevel))
		return false
	end
	local id = player:getId()
	local old = sessions[id]
	local st = {
		hunt = huntKey,
		phase = "start",
		wp = 1,
		kills = 0,
		gold = 0,
		potionsUsed = 0,
		looted = {},
		banned = {},
		lootIds = old and old.lootIds or {},
		potionId = hunt.supplies[1] and hunt.supplies[1].id or 266,
		preset = old and old.preset or Autopilot.presets and Autopilot.presets[id] or nil,
		startedAt = os.time(),
		t = 0,
	}
	sessions[id] = st
	setPhase(st, player, needsShop(player, hunt) and "shop" or "travel", "ligado: " .. hunt.name)
	if not old then
		addEvent(tick, TICK_MS, id)
	end
	return true
end

function Autopilot.stop(player, why)
	local id = player:getId()
	local st = sessions[id]
	if not st then
		return false
	end
	sessions[id] = nil
	player:setTarget(nil)
	st.phase = "stopped"
	say(st, player, "desligado" .. (why and (": " .. why) or ""))
	return true
end

function Autopilot.status(player)
	local st = sessions[player:getId()]
	if not st then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[Autopilot] desligado. Use !autopilot start newhaven")
		send(player, "state|stopped||||0|0|0")
		return
	end
	local mins = math.floor((os.time() - st.startedAt) / 60)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("[Autopilot] %s: fase %s, %d kills, %d gp, %d potions usadas, %d min", AutopilotHunts[st.hunt].name, st.phase, st.kills, st.gold, st.potionsUsed, mins))
	report(st, player)
end

function Autopilot.setPreset(player, buffer)
	Autopilot.presets = Autopilot.presets or {}
	local preset = parsePreset(buffer)
	Autopilot.presets[player:getId()] = preset
	local st = sessions[player:getId()]
	if st then
		st.preset = preset
	end
end

function Autopilot.isRunning(player)
	return sessions[player:getId()] ~= nil
end

local function huntList()
	local parts = {}
	for key, h in pairs(AutopilotHunts) do
		table.insert(parts, string.format("%s=%s (lv %d-%d)", key, h.name, h.minLevel, h.maxLevel))
	end
	table.sort(parts)
	return table.concat(parts, ";")
end

-- catalogo para a janela Hunts do webclient: um registro por hunt, campos separados por TAB
-- (key, nome, level min, level max, cidade, descricao, monstros separados por virgula)
local function huntCatalog()
	local keys = {}
	for key in pairs(AutopilotHunts) do
		table.insert(keys, key)
	end
	table.sort(keys, function(a, b)
		local ha, hb = AutopilotHunts[a], AutopilotHunts[b]
		if ha.minLevel ~= hb.minLevel then return ha.minLevel < hb.minLevel end
		return a < b
	end)
	local parts = {}
	for _, key in ipairs(keys) do
		local h = AutopilotHunts[key]
		local monsters = {}
		for name in pairs(h.monsters or {}) do
			table.insert(monsters, name)
		end
		table.sort(monsters)
		local clean = function(s) return (tostring(s or ""):gsub("[\t;|]", " ")) end
		table.insert(parts, table.concat({
			key, clean(h.name), tostring(h.minLevel), tostring(h.maxLevel), clean(h.town), clean(h.description), clean(table.concat(monsters, ",")),
		}, "\t"))
	end
	return table.concat(parts, ";")
end

-- ---------------------------------------------------------------- talkaction
local talk = TalkAction("!autopilot")
function talk.onSay(player, words, param)
	local cmd, arg = string.match(param or "", "^%s*(%a*)%s*(.-)%s*$")
	if cmd == "start" then
		Autopilot.start(player, arg ~= "" and arg or nil)
	elseif cmd == "stop" then
		if not Autopilot.stop(player) then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[Autopilot] ja' estava desligado.")
		end
	elseif cmd == "list" then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[Autopilot] hunts: " .. huntList())
	else
		Autopilot.status(player)
	end
	return false
end
talk:separator(" ")
talk:groupType("normal")
talk:register()

-- ---------------------------------------------------------------- opcode do webclient
local opcode = CreatureEvent("AutopilotOpcode")
function opcode.onExtendedOpcode(player, op, buffer)
	if op ~= OPCODE then
		return true
	end
	local cmd, rest = string.match(buffer or "", "^(%a+)|?(.*)$")
	if cmd == "start" then
		Autopilot.start(player, rest ~= "" and rest or nil)
	elseif cmd == "stop" then
		Autopilot.stop(player)
	elseif cmd == "status" then
		Autopilot.status(player)
	elseif cmd == "hunts" then
		send(player, "hunts|" .. huntCatalog())
	elseif cmd == "preset" then
		Autopilot.setPreset(player, "|" .. rest)
	end
	return true
end
opcode:register()

-- morte e logout desligam (o Player some; o tick se encerra sozinho ao nao achar o jogador)
local death = CreatureEvent("AutopilotDeath")
function death.onDeath(player)
	if sessions[player:getId()] then
		sessions[player:getId()] = nil
	end
	return true
end
death:register()

local kill = CreatureEvent("AutopilotKill")
function kill.onKill(player, target)
	local st = sessions[player:getId()]
	if st and target and target:isMonster() then
		st.kills = st.kills + 1
		report(st, player, "matou " .. target:getName())
	end
	return true
end
kill:register()

local logout = CreatureEvent("AutopilotLogout")
function logout.onLogout(player)
	sessions[player:getId()] = nil
	return true
end
logout:register()

local login = CreatureEvent("AutopilotLogin")
function login.onLogin(player)
	player:registerEvent("AutopilotOpcode")
	player:registerEvent("AutopilotDeath")
	player:registerEvent("AutopilotKill")
	player:registerEvent("AutopilotLogout")
	return true
end
login:register()
