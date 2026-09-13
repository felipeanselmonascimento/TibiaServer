-- Autopilot (Elysera): o SERVIDOR da' a INSTANCIA e o RESPAWN; o resto e' do client.
--
-- O jogador escolhe uma hunt (lib/core/autopilot_hunts.lua, gerado) e o servidor monta uma
-- copia privada da area (autopilot_instances.lua), teleporta o personagem para dentro e
-- mantem os monstros nascendo nela exatamente como no mapa real (cada ponto do XML com o
-- proprio spawntime). Andar, escolher alvo, lutar, curar, kitar, repor — tudo isso e' do
-- Helper/cavebot no webclient (decisao do Felipe, 2026-09-08: "so' instancia e respawn").
-- O loot cai na Loot Pouch pela auto loot do Canary.
--
-- Comandos: !autopilot start [hunt] | stop | status | list | instances
-- Opcode estendido 118 (webclient): C->S "start|<hunt>", "stop", "status", "hunts"
--                                     S->C "state|<fase>|<texto>|<alvo>|<kills>|<ouro>|<hunt>"
--                                          "hunts|<i>/<n>|<key>\t<nome>\t<lvmin>\t<lvmax>\t<cidade>\t<descricao>\t<monstro,...>;..." (paginado)
-- Fases: loading (copia sendo montada) -> hunt (dentro da copia) -> stopped.

local OPCODE = 118
local TICK_MS = 400
local POUCH_ID = 23721 -- Loot Pouch: o loot do que ele mata cai nela sozinho (auto loot do Canary)
local SEE_X, SEE_Y = 7, 5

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

-- posicao do catalogo (mundo real) -> onde ela esta' para esta sessao (instancia ou o proprio mundo)
local function P(st, pos)
	if st.slot then
		return AutopilotInstances.toSlot(st.slot, pos)
	end
	return pos
end

-- teleporte que confere se chegou (tile ocupado/bloqueado falha em silencio): tenta os vizinhos
local function teleport(player, pos)
	for _, d in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 } }) do
		local try = Position(pos.x + d[1], pos.y + d[2], pos.z)
		player:teleportTo(try, false)
		local here = player:getPosition()
		if here.x == try.x and here.y == try.y and here.z == try.z then
			here:sendMagicEffect(CONST_ME_TELEPORT)
			return true
		end
	end
	return false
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
	if st.money0 then
		st.gold = math.max(0, player:getMoney() - st.money0)
	end
	local target = player:getTarget()
	send(player, string.format("state|%s|%s|%s|%d|%d|%s", st.phase, st.text, target and target:getName() or "", st.kills, st.gold, st.hunt or ""))
end

local function say(st, player, text)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[Autopilot] " .. text)
	report(st, player, text)
end

local function backpack(player)
	local bp = player:getSlotItem(CONST_SLOT_BACKPACK)
	if bp and bp:isContainer() then
		return Container(bp:getUniqueId())
	end
	return nil
end

-- ---------------------------------------------------------------- loot pouch
-- O autopilot NAO abre corpo: o loot cai na Loot Pouch pela auto loot do servidor
-- (Creature::onDeath -> checkAutoLoot -> playerQuickLootCorpse; a pouch e' o container
-- padrao e colhe de longe). Aqui so' se garante que o jogador TEM a pouch (de graca)
-- e que a auto loot esta' ligada durante a hunt.
local function ensureLootPouch(player, enable)
	if not player:getLootPouch() then
		-- a pouch mora na PURSE (store inbox), como uma compra da loja; a mochila e' o plano B
		-- (addItem levanta erro de Lua quando nao cabe, nao devolve nil: pcall)
		local created
		local inbox = player:getStoreInbox()
		if inbox then
			local ok, item = pcall(function() return inbox:addItem(POUCH_ID, 1) end)
			created = ok and item or nil
		end
		if not created then
			local bp = backpack(player)
			if bp and bp:getEmptySlots() > 0 then
				local ok, item = pcall(function() return bp:addItem(POUCH_ID, 1) end)
				created = ok and item or nil
			end
		end
		if created then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You received a Loot Pouch: the loot of what you kill goes into it.")
			if GiftsRefresh then
				GiftsRefresh(player) -- tira o presente "pouch" da caixinha
			end
		end
	end
	if enable and (player:getFeature(Features.AutoLoot) or 0) == 0 then
		player:setFeature(Features.AutoLoot, 1)
		if LootPouchPushState then
			LootPouchPushState(player)
		end
	end
end
Autopilot = Autopilot or {}
Autopilot.ensureLootPouch = ensureLootPouch

-- ---------------------------------------------------------------- spawner da instancia
-- Identico ao mapa real: cada monstro de cada ponto do XML (hunt.spawns, gerado) nasce na copia
-- na posicao dele e, quando morre, renasce depois do PROPRIO spawntime — sem depender de onde o
-- jogador esta'. Mesma regra do Canary: nao nasce enquanto um jogador enxerga o ponto (renasce
-- assim que ele se afasta), para nao brotar na frente de ninguem.
local function playerSees(pos)
	for _, c in ipairs(Game.getSpectators(pos, false, true, SEE_X, SEE_X, SEE_Y, SEE_Y)) do
		if c:isPlayer() then
			return true
		end
	end
	return false
end

-- monta a lista de slots (um por monstro do XML) na entrada da instancia
local function initSpawns(st, hunt)
	st.spawnSlots = {}
	for _, sp in ipairs(hunt.spawns or {}) do
		for _, m in ipairs(sp.monsters or {}) do
			table.insert(st.spawnSlots, {
				name = m[1],
				pos = P(st, Position(sp.x + m[2], sp.y + m[3], sp.z)),
				spawntime = (m[4] or 60) * 1000,
				cid = nil,
				respawnAt = 0, -- 0 = nasce ja' (populacao inicial, como no boot do mapa)
			})
		end
	end
end

local function spawnSlot(st, slot, force)
	if not force and playerSees(slot.pos) then
		return false
	end
	local m = Game.createMonster(slot.name, slot.pos, true, force or false)
	if not m then
		return false
	end
	slot.cid = m:getId()
	slot.respawnAt = nil
	return true
end

local function spawnStep(st, player, hunt)
	if not st.spawnSlots then
		initSpawns(st, hunt)
		-- populacao inicial: tudo de uma vez, mesmo a vista (o jogador acabou de ser teleportado)
		for _, slot in ipairs(st.spawnSlots) do
			spawnSlot(st, slot, true)
		end
		return
	end
	local t = clockMs(st)
	for _, slot in ipairs(st.spawnSlots) do
		if slot.cid then
			local c = Creature(slot.cid)
			if not c or c:getHealth() <= 0 then
				slot.cid = nil
				slot.respawnAt = t + slot.spawntime
			end
		elseif slot.respawnAt and t >= slot.respawnAt then
			spawnSlot(st, slot, false)
		end
	end
end

-- Um waypoint e' uma Position ou, quando ele so' vale num andar, a tabela
--   { pos = Position(...), back = Position(...) }
-- `back` e' o tile da ESCADA que leva ate' o andar do node. Se o cavebot mirar esse node e o
-- personagem nao estiver no andar dele (nao pisou na escada, foi empurrado de volta), ele vai
-- para `back` em vez de reordenar o circuito — sem isso a rota pula andares inteiros, porque o
-- proximo node do andar em que ele ficou pode estar do outro lado da volta.
local function wpPos(wp)
	return wp.pos or wp
end

-- entra (ou volta) na copia: teleporta para o waypoint da vez
-- a rota (nodes do catalogo) vai para o client em coordenadas da copia: quem anda e' o cavebot do Helper
-- formato de cada node: "x,y,z" e, com ancora de andar, "x,y,z:bX.Y.Z"
local function sendRoute(st, player, hunt)
	local parts = {}
	for _, wp in ipairs(hunt.waypoints or {}) do
		local p = P(st, wpPos(wp))
		local node = string.format("%d,%d,%d", p.x, p.y, p.z)
		if wp.back then
			local b = P(st, wp.back)
			node = node .. string.format(":b%d.%d.%d", b.x, b.y, b.z)
		end
		table.insert(parts, node)
	end
	send(player, "route|" .. table.concat(parts, ";"))
end

local function enterInstance(st, player, hunt)
	local entry = hunt.entry or (hunt.waypoints and hunt.waypoints[1] and wpPos(hunt.waypoints[1]))
	if not entry then
		return false
	end
	if not teleport(player, P(st, entry)) then
		return false
	end
	sendRoute(st, player, hunt)
	return true
end

-- ---------------------------------------------------------------- maquina de estados
local function setPhase(st, player, phase, text)
	if st.phase ~= phase then
		st.phase = phase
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
		-- a copia ainda esta' sendo montada: so' espera (o onReady muda a fase)
		if st.phase == "loading" then
			return
		end
		if st.slot then
			spawnStep(st, player, hunt)
		end
		-- o que o personagem faz la' dentro e' do client; aqui so' o texto de estado acompanha o alvo
		local target = player:getTarget()
		local text = target and target:getHealth() > 0 and ("atacando " .. target:getName()) or "na hunt"
		if st.text ~= text then
			report(st, player, text)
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
	-- minLevel/maxLevel da hunt sao SUGESTAO (aparecem na janela Hunts), nao trava: qualquer level entra
	local id = player:getId()
	local old = sessions[id]
	local st = {
		hunt = huntKey,
		phase = "start",
		kills = 0,
		gold = 0,
		money0 = player:getMoney(),
		startedAt = os.time(),
		t = 0,
	}
	if old and old.slot then
		AutopilotInstances.release(old.slot)
	end
	ensureLootPouch(player, true)
	sessions[id] = st
	if hunt.instance and AutopilotInstances then
		-- lembra a hunt fora da sessao: quem relogar dentro da copia (server reiniciou, kick) acorda no templo DELA
		player:kv():scoped("autopilot"):set("hunt", huntKey)
		-- para onde voltar ao parar: onde estava (se era o mundo real), senao o templo
		local here = player:getPosition()
		st.returnPos = AutopilotInstances.isInstancePosition(here) and hunt.temple or here
		st.phase = "loading"
		report(st, player, "preparando a hunt")
		st.slot = AutopilotInstances.acquire(hunt.key or huntKey, id, function(pct)
			local cur = sessions[id]
			if cur == st then
				report(st, player, string.format("preparando a hunt %d%%", pct))
			end
		end, function(slot)
			local cur = sessions[id]
			local p = Player(id)
			if cur ~= st or not p then
				AutopilotInstances.release(slot)
				return
			end
			st.slot = slot
			if enterInstance(st, p, hunt) then
				setPhase(st, p, "hunt", "ligado: " .. hunt.name)
			else
				Autopilot.stop(p, "nao consegui entrar na instancia")
			end
		end)
		if not st.slot then
			Autopilot.stop(player, "instancia indisponivel")
			return false
		end
	else
		sessions[id] = nil
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[Autopilot] " .. hunt.name .. " nao tem instancia.")
		return false
	end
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
	if st.slot then
		local back = st.returnPos or AutopilotHunts[st.hunt].temple
		if AutopilotInstances.isInstancePosition(player:getPosition()) then
			teleport(player, back)
		end
		AutopilotInstances.release(st.slot, back)
		st.slot = nil
		player:kv():scoped("autopilot"):remove("hunt")
	end
	st.phase = "stopped"
	say(st, player, "desligado" .. (why and (": " .. why) or ""))
	return true
end

function Autopilot.status(player)
	local st = sessions[player:getId()]
	if not st then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[Autopilot] desligado. Use !autopilot start newhaven")
		send(player, "state|stopped|||0|0|")
		return
	end
	local mins = math.floor((os.time() - st.startedAt) / 60)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("[Autopilot] %s: fase %s, %d kills, %d gp, %d min", AutopilotHunts[st.hunt].name, st.phase, st.kills, st.gold, mins))
	report(st, player)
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
	return table.concat(parts, ", ")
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
	return parts
end

-- O catalogo inteiro (300+ hunts do TibiaWiki desde 2026-09-13) passa de 60 KB e nao cabe
-- num addString: vai em paginas "hunts|<i>/<n>|<entradas>" de ate' CATALOG_PAGE_BYTES cada.
-- O webclient junta as paginas e so' troca a lista quando a ultima chega.
local CATALOG_PAGE_BYTES = 6000
local function sendHuntCatalog(player)
	local parts = huntCatalog()
	local pages, cur, size = {}, {}, 0
	for _, entry in ipairs(parts) do
		if size > 0 and size + #entry + 1 > CATALOG_PAGE_BYTES then
			table.insert(pages, table.concat(cur, ";"))
			cur, size = {}, 0
		end
		table.insert(cur, entry)
		size = size + #entry + 1
	end
	table.insert(pages, table.concat(cur, ";"))
	for i, page in ipairs(pages) do
		send(player, string.format("hunts|%d/%d|%s", i, #pages, page))
	end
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
	elseif cmd == "instances" then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[Autopilot] instancias: " .. AutopilotInstances.status())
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
		sendHuntCatalog(player)
	end
	return true
end
opcode:register()

-- morte e logout desligam (o Player some; o tick se encerra sozinho ao nao achar o jogador)
local death = CreatureEvent("AutopilotDeath")
function death.onDeath(player)
	local st = sessions[player:getId()]
	if st then
		sessions[player:getId()] = nil
		if st.slot then
			AutopilotInstances.release(st.slot)
		end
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
	local st = sessions[player:getId()]
	sessions[player:getId()] = nil
	if st and st.slot then
		AutopilotInstances.release(st.slot)
	end
	return true
end
logout:register()

local login = CreatureEvent("AutopilotLogin")
function login.onLogin(player)
	-- Saiu (kick, queda, restart do server) com a hunt ligada: a copia ja' nao existe e o
	-- Canary, ao nao achar o tile salvo, ja' o largou no templo da CIDADE dele. O kv diz
	-- qual hunt era: manda para o templo dela (e' de la' que ele liga de novo).
	local kv = player:kv():scoped("autopilot")
	local huntKey = kv:get("hunt")
	local hunt = huntKey and AutopilotHunts[huntKey]
	if hunt or (AutopilotInstances and AutopilotInstances.isInstancePosition(player:getPosition())) then
		local town = player:getTown()
		player:teleportTo(hunt and hunt.temple or (town and town:getTemplePosition()) or AutopilotHunts.newhaven.temple)
		kv:remove("hunt")
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "[Autopilot] a hunt terminou quando voce saiu; voce esta' no templo.")
	end
	-- a Loot Pouch de graca chega pela caixinha de presentes (level_reward_gift.lua), nao aqui
	player:registerEvent("AutopilotOpcode")
	player:registerEvent("AutopilotDeath")
	player:registerEvent("AutopilotKill")
	player:registerEvent("AutopilotLogout")
	return true
end
login:register()
