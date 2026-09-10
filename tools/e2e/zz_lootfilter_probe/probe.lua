-- E2E da lista de itens do quick loot (2026-09-10): as abas "skipped loot"
-- (blacklist) e "accepted loot" (whitelist) da janela Manage Loot Containers.
--
-- O bug que este probe fecha: os cinco pontos do game_quickloot que mexem na
-- lista chamam `g_game.updateLootWhiteList`, bind C++ do engine do RubinOT que
-- aqui NAO existia -- caia no auto-stub do rubinot_compat. A lista era gravada
-- so' no lootBlackWhitelist.json do personagem e o pacote 0x91 nunca saia; com
-- `quickLootListItemIds` vazio o Canary nao filtra nada (game.cpp ~3919) e a
-- auto loot recolhia TUDO, item na lista ou nao.
--
-- Medida por COMPORTAMENTO, nao por pacote: mata um rat com loot deterministico
-- (1 gold + 1 rope, do talkaction !pouchtest) e conta a rope que entrou no
-- jogador. Quatro fases, e as duas do meio sao o antifalso-verde -- se o quick
-- loot nunca recolhesse nada, as fases "nao pega" passariam de graca:
--
--   A  blacklist = {rope}          -> delta 0  (a rope fica no corpo)
--   B  blacklist = {}              -> delta 1  (sem lista, pega tudo)
--   C  whitelist = {rope}          -> delta 1  (so' o que esta na lista)
--   D  whitelist = {gold}          -> delta 0  (a rope nao esta na lista)
--
-- Requisitos: stack docker local no ar e o talkaction zz_pouch_e2e.lua
-- instalado (o run_lootfilter_probe.ps1 cuida disso).

local ROPE = 3003
local GOLD = 3031

local RESULTS = {}
local MESSAGES = {}
local STATES = {}

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = { kind = kind, name = name, ok = ok and true or false,
        detail = detail and tostring(detail) or nil }
end

local function flush(done)
    if done then
        RESULTS[#RESULTS + 1] = { kind = "done", name = "done", ok = true }
    end
    pcall(function()
        g_resources.writeFileContents("/probe_results.json", json.encode(RESULTS))
    end)
end

local function shoot(name)
    pcall(function()
        if not g_resources.directoryExists("/shots/") then
            g_resources.makeDir("/shots/")
        end
        g_app.doScreenshot("/shots/" .. name .. ".png")
    end)
end

local function finish()
    flush(true)
    scheduleEvent(function() pcall(function() g_game.safeLogout() end) end, 1200)
end

local function fail(name, detail)
    rec("fail", name, false, detail)
    shoot("fail_" .. name)
    finish()
end

-- ===== canal com o talkaction !pouchtest =====

local function parseState(text)
    local state = { raw = text }
    for key, value in text:gmatch("(%w+)=([^%s]+)") do
        state[key] = tonumber(value) or value
    end
    return state
end

local function onText(mode, text)
    if not text then
        return
    end

    MESSAGES[#MESSAGES + 1] = text
    if #MESSAGES > 60 then
        table.remove(MESSAGES, 1)
    end

    local payload = text:match("^E2EPOUCH%s+(.*)$")
    if payload and payload:match("^state ") then
        local state = parseState(payload)
        if state.tag then
            STATES[state.tag] = state
        end
    end
end

local function say(command)
    local ok, err = pcall(function() g_game.talk("!pouchtest " .. command) end)
    if not ok then
        rec("talk", command, false, err)
    end
end

-- pede o estado e espera a resposta COM A TAG pedida (o `kill` manda um state
-- proprio 700 ms depois e sobrescreveria uma leitura sem tag)
local function queryState(tag, callback, tries)
    tries = tries or 0
    if tries == 0 then
        STATES[tag] = nil
        say("state " .. tag)
    end

    if STATES[tag] then
        return callback(STATES[tag])
    end

    if tries > 24 then -- 12 s
        return fail("state_" .. tag, "servidor nao respondeu !pouchtest state | mensagens: "
            .. (#MESSAGES > 0 and table.concat(MESSAGES, " // ") or "NENHUMA"))
    end

    scheduleEvent(function() queryState(tag, callback, tries + 1) end, 500)
end

-- ===== a janela de quick loot =====

local function QL()
    return modules.game_quickloot
end

-- deixa a lista do tipo pedido com exatamente estes ids, pelos MESMOS caminhos
-- que a janela usa (reloadLootWhiteList / addToQuickLoot)
local function setList(listType, ids)
    local ql = QL()
    ql.lootData.blacklistTypes = {}
    ql.lootData.whitelistTypes = {}
    ql.lootData.listType = listType
    ql.reloadLootWhiteList()
    for _, id in ipairs(ids) do
        ql.addToQuickLoot(id)
    end
end

local function listaAtual()
    local ql = QL()
    local tipo = ql.lootData.listType or "?"
    local lista = tipo == "whitelist" and ql.lootData.whitelistTypes or ql.lootData.blacklistTypes
    local parts = {}
    for _, id in ipairs(lista or {}) do
        parts[#parts + 1] = tostring(id)
    end
    return tipo .. "=[" .. table.concat(parts, ",") .. "]"
end

-- ===== as fases =====

local FASES = {
    { tag = "a", listType = "blacklist", ids = { ROPE }, esperado = 0,
      nome = "blacklist-com-a-rope", detalhe = "rope na lista de skipped loot: tem que FICAR no corpo" },
    { tag = "b", listType = "blacklist", ids = {}, esperado = 1,
      nome = "blacklist-vazia", detalhe = "sem lista: a auto loot pega tudo (antifalso-verde)" },
    { tag = "c", listType = "whitelist", ids = { ROPE }, esperado = 1,
      nome = "whitelist-com-a-rope", detalhe = "rope na lista de accepted loot: tem que ENTRAR" },
    { tag = "d", listType = "whitelist", ids = { GOLD }, esperado = 0,
      nome = "whitelist-sem-a-rope", detalhe = "so' o gold aceito: a rope tem que ficar no corpo" },
}

local function rodarFase(indice)
    local fase = FASES[indice]
    if not fase then
        shoot("fim")
        return finish()
    end

    local ok, err = pcall(setList, fase.listType, fase.ids)
    if not ok then
        return fail("setList_" .. fase.tag, err)
    end
    rec("lista", fase.nome .. "-montada", true, listaAtual())

    -- a lista viaja num pacote proprio: da' um tique ao servidor antes do kill
    scheduleEvent(function()
        queryState(fase.tag .. "0", function(antes)
            say("kill")
            scheduleEvent(function()
                queryState(fase.tag .. "1", function(depois)
                    local delta = (tonumber(depois.ropes) or -1) - (tonumber(antes.ropes) or 0)
                    rec("fase", fase.nome, delta == fase.esperado, string.format(
                        "%s | ropes %s -> %s (delta %d, esperado %d) | corpos=%s | %s",
                        fase.detalhe, tostring(antes.ropes), tostring(depois.ropes),
                        delta, fase.esperado, tostring(depois.corpses), listaAtual()))
                    shoot("fase_" .. fase.tag)
                    flush()
                    rodarFase(indice + 1)
                end)
            end, 2500)
        end)
    end, 1200)
end

local function preparar()
    local ql = QL()
    if not ql then
        return fail("game_quickloot", "modulo ausente")
    end

    -- 1) o shim tem que existir DE VERDADE: `rawget` porque o auto-stub do
    --    rubinot_compat mora no __index e responde por qualquer nome
    local shim = rawget(g_game, "updateLootWhiteList")
    rec("shim", "updateLootWhiteList-existe", type(shim) == "function",
        "tipo=" .. type(shim) .. " (nil aqui = auto-stub: o 0x91 nunca sai)")
    rec("shim", "requestQuickLootBlackWhiteList-existe",
        type(rawget(g_game, "requestQuickLootBlackWhiteList")) == "function",
        "bind C++ do 0x91")

    if type(shim) ~= "function" then
        return finish()
    end

    -- 2) o loot precisa de destino: sem container marcado, a mochila principal
    --    como fallback. Limpa os marcados de rodadas anteriores (uma pouch que
    --    nao existe mais mandaria todo o loot para lugar nenhum).
    for category = ObjectCategory.OBJECTCATEGORY_FIRST, ObjectCategory.OBJECTCATEGORY_LAST do
        pcall(function() g_game.removeLootContainer(category) end)
    end
    g_game.openContainerQuickLoot(3, 0, { x = 65535, y = 0, z = 0 }, 0, 0, true)

    -- 3) auto loot ligada (o KV features/autoloot, o mesmo do !autoloot)
    say("autoloot 1")

    scheduleEvent(function()
        queryState("prep", function(state)
            rec("prep", "autoloot-ligada", tonumber(state.autoloot) == 1,
                "autoloot=" .. tostring(state.autoloot))
            flush()
            rodarFase(1)
        end)
    end, 2000)
end

local function L()
    return modules.client_login
end

local function entrar()
    local chars = L().G.characters
    if not chars or #chars == 0 then
        return fail("charlist", "sem personagens")
    end
    local c = chars[1]
    local ok, err = pcall(function()
        L().CharacterList.doLoginNeutral(c.vocation or 0, {
            worldIp = c.worldIp, worldPort = c.worldPort,
            worldName = c.worldName, worldId = c.worldId,
            characterName = c.name
        })
    end)
    if not ok then
        return fail("doLoginNeutral", err)
    end

    local function esperar(t)
        if g_game.isOnline() then
            return scheduleEvent(preparar, 5000)
        end
        if t > 60 then
            return fail("online", "timeout")
        end
        scheduleEvent(function() esperar(t + 1) end, 1000)
    end
    esperar(0)
end

function init()
    connect(g_game, { onTextMessage = onText })

    scheduleEvent(function()
        if not L() then
            return fail("client_login", "modulo ausente")
        end
        L().CharacterList.exitLagLoaded = true
        local ok, err = pcall(function()
            L().EnterGame.doLogin("@test2", "test")
        end)
        if not ok then
            return fail("doLogin", err)
        end
        local function esperarLista(t)
            local chars = L().G.characters
            if chars and #chars > 0 then
                return entrar()
            end
            if t > 30 then
                return fail("charlist", "timeout")
            end
            scheduleEvent(function() esperarLista(t + 1) end, 1000)
        end
        esperarLista(0)
    end, 8000)
end
