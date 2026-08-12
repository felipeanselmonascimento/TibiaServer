-- @Title: Claude Bridge
-- @Description: Fila de comandos em disco entre o Claude Code e o editor de mapas
-- @Author: TibiaServer
-- @Version: 1.0.0
--
-- Fonte da verdade deste arquivo: tools/rme/claude_bridge.lua no repo TibiaServer.
-- Instalar com: python tools/rme/install.py
--
-- POR QUE FILA EM DISCO E NAO HTTP
--   lua_api_http.cpp tem isUrlSafe(), que bloqueia de proposito localhost,
--   127.*, 0.0.0.0 e [::1] (guarda anti-SSRF). E sol::lib::io nao e aberto em
--   lua_engine.cpp, entao nao ha io.open. Sobra app.storage, que le e grava JSON.
--
-- ONDE OS ARQUIVOS CAEM
--   app.storage monta o caminho como SCRIPT_DIR .. "/" .. nome, mas SCRIPT_DIR
--   nunca e ATRIBUIDO em lugar nenhum do fonte do editor -- so lido, em
--   lua_api_app.cpp:424. Entao o fallback "." vale sempre, e os JSON caem no
--   diretorio de trabalho do processo (na pratica, a pasta do .exe). O cliente
--   Python sonda os candidatos em vez de assumir; ver tools/rme/bridge.py.
--
-- Rodar pela janela de Scripts (duplo-clique na lista, ou o botao Run embaixo).
-- O painel so mostra os print quando o script termina, e este nao termina -- por
-- isso o log tambem sai pelo comando "logs".

local POLL_MS = 100
local IDLE_TIMEOUT_MS = 20 * 60 * 1000
local MAX_REGION = 4096 -- tiles por comando, para nao travar a UI
local LOG_LINES = 200

local inbox = app.storage("claude_inbox")
local outbox = app.storage("claude_outbox")

local LOG = {}
local function log(msg)
	LOG[#LOG + 1] = msg
	if #LOG > LOG_LINES then
		table.remove(LOG, 1)
	end
	print(msg)
end

local function num(v, default)
	if v == nil then
		return default
	end
	return math.floor(v)
end

local function requireMap()
	if not app.hasMap() then
		error("nenhum mapa aberto no editor")
	end
	return app.map
end

local function checkSize(w, h)
	if w * h > MAX_REGION then
		error(string.format("regiao grande demais: %d tiles (max %d)", w * h, MAX_REGION))
	end
end

-- ops e GLOBAL de proposito: assim o comando eval consegue redefinir ou
-- acrescentar comandos sem precisar reabrir o script no editor.
ops = {}

function ops.ping()
	return {
		version = app.version,
		apiVersion = app.apiVersion,
		hasMap = app.hasMap(),
		inbox = inbox.path,
		outbox = outbox.path,
		ops = (function()
			local t = {}
			for k in pairs(ops) do
				t[#t + 1] = k
			end
			table.sort(t)
			return t
		end)(),
	}
end

function ops.logs(a)
	local n = num(a and a.lines, 40)
	local out = {}
	for i = math.max(1, #LOG - n + 1), #LOG do
		out[#out + 1] = LOG[i]
	end
	return { lines = out, total = #LOG }
end

function ops.map_info()
	local m = requireMap()
	return {
		name = m.name,
		filename = m.filename,
		width = m.width,
		height = m.height,
		tileCount = m.tileCount,
		hasChanged = m.hasChanged,
	}
end

function ops.read_region(a)
	local m = requireMap()
	local x0, y0, z = num(a.x), num(a.y), num(a.z)
	local w, h = num(a.w, 1), num(a.h, 1)
	checkSize(w, h)

	local tiles = {}
	for y = y0, y0 + h - 1 do
		for x = x0, x0 + w - 1 do
			local t = m:getTile(x, y, z)
			if t then
				local items = {}
				for _, it in ipairs(t.items or {}) do
					items[#items + 1] = it.id
				end
				tiles[#tiles + 1] = {
					x = x,
					y = y,
					ground = t.ground and t.ground.id or nil,
					items = items,
					blocking = t.isBlocking,
					houseId = t.houseId ~= 0 and t.houseId or nil,
				}
			end
		end
	end
	return { z = z, scanned = w * h, found = #tiles, tiles = tiles }
end

function ops.brushes(a)
	local names = Brushes.getNames()
	local filter = a.filter and string.lower(a.filter) or nil
	local out = {}
	for _, n in ipairs(names) do
		if not filter or string.find(string.lower(n), filter, 1, true) then
			out[#out + 1] = n
		end
	end
	local total = #out
	local limit = num(a.limit, 60)
	while #out > limit do
		table.remove(out)
	end
	-- Brushes.getNames() nao lista tudo: "sand" resolve em Brushes.get() sem
	-- aparecer aqui. Por isso o exists.
	return { total = total, shown = #out, names = out, exists = a.filter and Brushes.get(a.filter) ~= nil or nil }
end

function ops.apply_brush(a)
	local m = requireMap()
	-- applyBrush recebe o NOME do brush (std::string) -- ver applyBrushToTile em
	-- lua_api_tile.cpp:277. Passar o objeto de Brushes.get() falha em silencio.
	local name = tostring(a.brush)
	if not Brushes.get(name) then
		error("brush nao encontrado: " .. name)
	end
	local x0, y0, z = num(a.x), num(a.y), num(a.z)
	local w, h = num(a.w, 1), num(a.h, 1)
	checkSize(w, h)

	local seen, painted, bordered = 0, 0, 0
	app.transaction("Claude: apply_brush " .. name, function()
		for y = y0, y0 + h - 1 do
			for x = x0, x0 + w - 1 do
				seen = seen + 1
				local t = m:getOrCreateTile(x, y, z)
				if t and t:applyBrush(name, false) then
					painted = painted + 1
				end
			end
		end
		if a.borderize ~= false then
			-- getTile, nao getOrCreateTile: senao o anel de borda cria tiles
			-- vazios em volta da area, sujando o mapa.
			for y = y0 - 1, y0 + h do
				for x = x0 - 1, x0 + w do
					local t = m:getTile(x, y, z)
					if t then
						t:borderize()
						bordered = bordered + 1
					end
				end
			end
		end
	end)
	log(string.format("apply_brush %s %dx%d em (%d,%d,%d): %d pintados, %d bordados", name, w, h, x0, y0, z, painted, bordered))
	return { seen = seen, painted = painted, bordered = bordered }
end

function ops.borderize(a)
	local m = requireMap()
	local x0, y0, z = num(a.x), num(a.y), num(a.z)
	local w, h = num(a.w, 1), num(a.h, 1)
	checkSize(w, h)

	local bordered = 0
	app.transaction("Claude: borderize", function()
		for y = y0, y0 + h - 1 do
			for x = x0, x0 + w - 1 do
				local t = m:getTile(x, y, z)
				if t then
					t:borderize()
					bordered = bordered + 1
				end
			end
		end
	end)
	return { bordered = bordered }
end

function ops.add_item(a)
	local m = requireMap()
	local id = num(a.id)
	local placed = 0
	app.transaction("Claude: add_item " .. id, function()
		local t = m:getOrCreateTile(num(a.x), num(a.y), num(a.z))
		if t then
			t:addItem(id)
			placed = 1
		end
	end)
	return { placed = placed }
end

function ops.camera(a)
	app.setCameraPosition(num(a.x), num(a.y), num(a.z))
	return { x = num(a.x), y = num(a.y), z = num(a.z) }
end

-- Executa Lua arbitrario vindo de fora. E o que evita reabrir o script no editor
-- a cada ajuste: da para redefinir ops.* em runtime. Canal local, sem rede.
function ops.eval(a)
	-- O 4o argumento e obrigatorio aqui: sem ele o chunk nasce com _ENV nulo
	-- neste host, e qualquer acesso a global estoura com
	-- "attempt to index a nil value (upvalue '_ENV')". Passando _ENV, o codigo
	-- avaliado enxerga o mesmo ambiente da ponte (ops, app, Brushes...).
	local chunk, err = load(tostring(a.code), "claude_eval", "t", _ENV or _G)
	if not chunk then
		error("nao compilou: " .. tostring(err))
	end
	local v = chunk()
	local tv = type(v)
	if v == nil or tv == "table" or tv == "number" or tv == "string" or tv == "boolean" then
		return { value = v }
	end
	return { value = tostring(v), type = tv } -- userdata/function nao vao para JSON
end

local running = true

function ops.stop()
	running = false
	return { stopped = true }
end

-- ---------------------------------------------------------------- loop
-- Nao reexecuta comando velho que tenha sobrado de uma sessao anterior.
local pending = inbox:load()
local lastSeq = pending and pending.seq or nil

log("[bridge] inbox : " .. tostring(inbox.path))
log("[bridge] outbox: " .. tostring(outbox.path))
log("[bridge] pronto (stop encerra; 20 min ocioso tambem)")
outbox:save({ seq = 0, ok = true, result = { ready = true, inbox = inbox.path } })

local idle = 0
while running do
	local cmd = inbox:load()
	if cmd and cmd.seq and cmd.seq ~= lastSeq then
		lastSeq = cmd.seq
		idle = 0

		local resp
		local fn = ops[tostring(cmd.op)]
		if not fn then
			resp = { seq = cmd.seq, ok = false, error = "op desconhecida: " .. tostring(cmd.op) }
		else
			local ok, res = pcall(fn, cmd.args or {})
			if ok then
				resp = { seq = cmd.seq, ok = true, result = res }
			else
				resp = { seq = cmd.seq, ok = false, error = tostring(res) }
			end
		end

		-- se o resultado nao virar JSON (userdata perdido no meio), ainda assim responde
		if not pcall(function()
			outbox:save(resp)
		end) then
			outbox:save({ seq = cmd.seq, ok = false, error = "resposta nao serializavel" })
		end

		if not resp.ok then
			log(string.format("[bridge] #%s %s ERRO %s", tostring(cmd.seq), tostring(cmd.op), tostring(resp.error)))
		end
	else
		idle = idle + POLL_MS
		if idle >= IDLE_TIMEOUT_MS then
			log("[bridge] ocioso por 20 min, encerrando.")
			running = false
		end
	end

	app.sleep(POLL_MS)
	app.yield()
end

log("[bridge] encerrado.")
