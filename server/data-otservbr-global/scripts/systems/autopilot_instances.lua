-- Instancias do autopilot: cada jogador caca numa COPIA privada da area da hunt.
--
-- O mapa continua um so'. Quando uma hunt liga, o retangulo dela (hunt.instance,
-- gerado pelo tools/gen_autopilot_hunts.py — so' a area de caca, a vila fica de
-- fora) e' copiado em memoria para um "slot" numa faixa vazia do mundo, longe de
-- tudo e sem caminho ate' la: mesmo chao, mesmos itens, em outras coordenadas.
-- O jogador e' teleportado para a copia e os monstros dela sao criados pelo
-- proprio autopilot (spawner em autopilot.lua), entao ninguem divide spawn.
--
-- Slots sao REUTILIZADOS: a copia e' feita uma vez (em pedacos, por addEvent,
-- para nao travar o dispatcher) e, ao liberar, so' se remove o que entrou depois
-- (criaturas, corpos, loot no chao) comparando com a contagem de itens do
-- gabarito de cada tile. Assim o segundo jogador da mesma hunt entra na hora.
--
-- Faixa: x a partir de BASE_X, y a partir de BASE_Y, mesmo z do original (o
-- client desenha andares em relacao ao z do jogador). Slots de hunts diferentes
-- dividem a mesma linha, cada um com a largura da propria hunt + uma margem
-- maior que o alcance de visao, para um slot nunca enxergar o vizinho.
--
-- ANDARES (2026-09-09): a hunt diz quantos (`instance.floors`, default 1) e a copia
-- leva todos, empilhados, com o MESMO deslocamento de x/y. Isso e' o que faz escada
-- funcionar de graca: o servidor muda de andar por FLAG DE TILE e posicao relativa
-- (`Tile::queryDestination`: dz +-1 e dx/dy do proprio tile), entao uma escada copiada
-- com o resto do retangulo continua levando exatamente para onde levava no mapa.
-- Escada de Tibia e' de mao dupla: o tile de cima desce, o de baixo sobe. Uma hunt de
-- varios andares nao precisa de nada alem da copia para o circuito da rota fechar.

AutopilotInstances = AutopilotInstances or {}
local M = AutopilotInstances

M.BASE_X = 40000
M.BASE_Y = 40000
M.GAP = 40 -- maior que os 22x18 do aware range do client
M.ROWS_PER_STEP = 4 -- linhas copiadas por evento (134 SQMs cada na Newhaven, x andares)
M.STEP_MS = 15

local slots = {} -- lista: { id, huntKey, x, y, z, floors, width, height, state ("free"|"building"|"busy"), template = { [key] = nItens }, owner }
local nextX = M.BASE_X
-- Slots em LINHAS: a faixa de x acaba em 65535 e, com 250+ hunts do TibiaWiki (71 SQMs + GAP
-- cada), uma linha so' dava ~230 slots. Quando a proxima nao cabe, desce uma linha (altura =
-- o slot mais alto da linha + GAP) e recomeca em BASE_X.
M.MAX_X = 65400
local nextY = M.BASE_Y
local rowHeight = 0

local function key(x, y, z)
	return (z * 65536 + y) * 65536 + x
end

function M.isInstancePosition(pos)
	return pos.x >= M.BASE_X and pos.y >= M.BASE_Y
end

-- posicao do mundo real -> posicao dentro do slot
function M.toSlot(slot, pos)
	local hunt = AutopilotHunts[slot.huntKey]
	return Position(pos.x - hunt.instance.x + slot.x, pos.y - hunt.instance.y + slot.y, pos.z)
end

-- posicao dentro do slot -> posicao equivalente no mundo real
function M.toWorld(slot, pos)
	local hunt = AutopilotHunts[slot.huntKey]
	return Position(pos.x - slot.x + hunt.instance.x, pos.y - slot.y + hunt.instance.y, pos.z)
end

function M.contains(slot, pos)
	return pos.z >= slot.z and pos.z < slot.z + slot.floors
		and pos.x >= slot.x and pos.x < slot.x + slot.width and pos.y >= slot.y and pos.y < slot.y + slot.height
end

-- escadas mortas da hunt (deadStairs, gerado) indexadas por posicao original, na primeira consulta
local deadIndex = {} -- [huntKey] = { [key(x,y,z)] = { set = { [id] = true }, ground = id|nil } }
local function deadAt(hunt, x, y, z)
	local idx = deadIndex[hunt.name]
	if not idx then
		idx = {}
		for _, d in ipairs(hunt.deadStairs or {}) do
			local set = {}
			for _, id in ipairs(d.ids or {}) do
				set[id] = true
			end
			idx[key(d.x, d.y, d.z)] = { set = set, ground = d.ground }
		end
		deadIndex[hunt.name] = idx
	end
	return idx[key(x, y, z)]
end

-- copia UMA linha do retangulo original para o slot, em TODOS os andares; devolve quantos itens criou
local function copyRow(slot, hunt, row)
	local inst = hunt.instance
	local n = 0
	for floor = 0, slot.floors - 1 do
		local z = inst.z + floor
		for col = 0, inst.width - 1 do
			local src = Tile(Position(inst.x + col, inst.y + row, z))
			if src then
				local dstPos = Position(slot.x + col, slot.y + row, z)
				local dst = Game.createTile(dstPos)
				local ids = {}
				local count = 0
				-- escada morta (destino fora da copia, gerador): o chao-escada vira chao comum e o
				-- item de escada nao e' copiado — senao ficava uma escada que nao sobe nem desce
				local dead = deadAt(hunt, inst.x + col, inst.y + row, z)
				local ground = src:getGround()
				if ground then
					local gid = ground:getId()
					if dead and dead.ground and dead.set[gid] then
						gid = dead.ground
					end
					if Game.createItem(gid, 1, dstPos) then
						count = count + 1
					end
				end
				local items = src:getItems()
				if items then
					-- a lista vem do mais recente para o mais antigo: recriar de tras para frente
					-- preserva a ordem de empilhamento (e o desenho) do original
					for i = #items, 1, -1 do
						local item = items[i]
						local itype = item:getType()
						if dead and dead.set[item:getId()] then
							-- escada morta: fica de fora
						elseif not itype:isCorpse() and not itype:isMovable() then
							local c = itype:isStackable() and item:getCount() or item:getSubType()
							if Game.createItem(item:getId(), c > 0 and c or 1, dstPos) then
								ids[item:getId()] = (ids[item:getId()] or 0) + 1
								count = count + 1
							end
						end
					end
				end
				if dst then
					slot.template[key(dstPos.x, dstPos.y, dstPos.z)] = ids
					n = n + count
				end
			end
		end
	end
	return n
end

local function buildStep(slotId, row, created, startedClock, onProgress, onReady)
	local slot = slots[slotId]
	if not slot or slot.state ~= "building" then
		return
	end
	local hunt = AutopilotHunts[slot.huntKey]
	local inst = hunt.instance
	local last = math.min(row + M.ROWS_PER_STEP - 1, inst.height - 1)
	for r = row, last do
		created = created + copyRow(slot, hunt, r)
	end
	local pct = math.floor((last + 1) * 100 / inst.height)
	if onProgress then
		onProgress(pct)
	end
	if last >= inst.height - 1 then
		-- abandonada no meio (owner nil): fica livre para o proximo
		slot.state = slot.owner and "busy" or "free"
		logger.info(string.format("[autopilot] instancia %d da hunt %s pronta: %d itens em %d andar(es), %d ms de CPU", slot.id, slot.huntKey, created, slot.floors, math.floor((os.clock() - startedClock) * 1000)))
		if onReady and slot.owner then
			onReady(slot)
		end
		return
	end
	addEvent(buildStep, M.STEP_MS, slotId, last + 1, created, startedClock, onProgress, onReady)
end

-- limpa o que nao e' do gabarito: criaturas (menos jogadores) e itens por cima da contagem
local function clean(slot)
	local removedItems, removedCreatures = 0, 0
	for floor = 0, slot.floors - 1 do
		for row = 0, slot.height - 1 do
			for col = 0, slot.width - 1 do
				local pos = Position(slot.x + col, slot.y + row, slot.z + floor)
				local tile = Tile(pos)
				if tile then
					local creatures = tile:getCreatures()
					if creatures then
						for _, c in ipairs(creatures) do
							if not c:isPlayer() then
								c:remove()
								removedCreatures = removedCreatures + 1
							end
						end
					end
					-- por id, independente da ordem de empilhamento: o que exceder o gabarito sai (corpos, loot)
					local want = slot.template[key(pos.x, pos.y, pos.z)] or {}
					local items = tile:getItems()
					if items then
						local seen = {}
						for _, item in ipairs(items) do
							local id = item:getId()
							seen[id] = (seen[id] or 0) + 1
							if seen[id] > (want[id] or 0) and item:remove() then
								removedItems = removedItems + 1
							end
						end
					end
				end
			end
		end
	end
	return removedItems, removedCreatures
end

-- Pede um slot para a hunt. onProgress(pct) durante a copia (so' na primeira vez);
-- onReady(slot) quando der para entrar. Devolve o slot (ainda em construcao ou pronto).
function M.acquire(huntKey, ownerId, onProgress, onReady)
	local hunt = AutopilotHunts[huntKey]
	if not hunt or not hunt.instance then
		return nil
	end
	for _, slot in ipairs(slots) do
		if slot.huntKey == huntKey and slot.state == "free" then
			slot.state = "busy"
			slot.owner = ownerId
			local ri, rc = clean(slot)
			logger.info(string.format("[autopilot] instancia %d reaproveitada (%d itens e %d criaturas limpos)", slot.id, ri, rc))
			if onReady then
				onReady(slot)
			end
			return slot
		end
	end
	local inst = hunt.instance
	if nextX + inst.width > M.MAX_X then
		nextX = M.BASE_X
		nextY = nextY + rowHeight + M.GAP
		rowHeight = 0
	end
	rowHeight = math.max(rowHeight, inst.height)
	local slot = {
		id = #slots + 1,
		huntKey = huntKey,
		x = nextX,
		y = nextY,
		z = inst.z,
		floors = inst.floors or 1,
		width = inst.width,
		height = inst.height,
		state = "building",
		template = {},
		owner = ownerId,
	}
	nextX = nextX + inst.width + M.GAP
	slots[slot.id] = slot
	addEvent(buildStep, M.STEP_MS, slot.id, 0, 0, os.clock(), onProgress, onReady)
	return slot
end

-- devolve o slot; quem estiver la' dentro (jogador) vai para `fallback`
function M.release(slot, fallback)
	if not slot or not slots[slot.id] then
		return
	end
	for floor = 0, slot.floors - 1 do
		for row = 0, slot.height - 1 do
			for col = 0, slot.width - 1 do
				local tile = Tile(Position(slot.x + col, slot.y + row, slot.z + floor))
				local creatures = tile and tile:getCreatures()
				if creatures then
					for _, c in ipairs(creatures) do
						if c:isPlayer() and fallback then
							c:teleportTo(fallback)
						elseif not c:isPlayer() then
							c:remove()
						end
					end
				end
			end
		end
	end
	if slot.state == "building" then
		-- abandonada no meio: deixa terminar de copiar e fica livre para o proximo
		slot.owner = nil
		return
	end
	slot.state = "free"
	slot.owner = nil
end

function M.slotOf(ownerId)
	for _, slot in ipairs(slots) do
		if slot.owner == ownerId then
			return slot
		end
	end
	return nil
end

function M.status()
	local parts = {}
	for _, slot in ipairs(slots) do
		table.insert(parts, string.format("#%d %s %s x=%d z=%d+%d owner=%s", slot.id, slot.huntKey, slot.state, slot.x, slot.z, slot.floors - 1, tostring(slot.owner)))
	end
	return #parts > 0 and table.concat(parts, "; ") or "nenhuma instancia"
end
