-- E2E probe da persistencia de aura entre relogins (fix no auras_login.lua do
-- server: espelho em kv "aura-active" + re-attach no onLogin).
-- Fluxo: loga @test2, aplica a aura AURA_ID via g_game.changeOutfit, confirma o
-- attach, desloga limpo, reloga e confirma que a aura voltou sozinha.
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (ver run_aura_probe.ps1);
-- resultado em /probe_results.json no user-dir.

local AURA_ID = 3
-- IMPORTANTE: char com sex compativel com o looktype. A "Rook Noob 2" (1o da lista)
-- e female com looktype 128 (Citizen masculino): canWear falha, playerChangeOutfit
-- pula o ramo do defaultOutfit e o espelho do onChangeOutfit nunca roda.
local CHAR_NAME = "Sorcerer 2"

local RESULTS = {}

local function rec(kind, name, ok, detail)
    RESULTS[#RESULTS + 1] = {
        kind = kind,
        name = name,
        ok = ok and true or false,
        detail = detail and tostring(detail) or nil
    }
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

local function fail(name, detail)
    rec("fail", name, false, detail)
    shoot("fail_" .. name)
    flush(true)
end

local function L()
    return modules.client_login
end

-- estado da aura no player local: campo auras do outfit + attach de verdade
local function auraState()
    local p = g_game.getLocalPlayer()
    if not p then
        return nil
    end
    local outfitAura = 0
    pcall(function()
        outfitAura = p:getOutfit().auras or 0
    end)
    local attached = {}
    pcall(function()
        for _, e in ipairs(p:getAttachedEffects()) do
            attached[#attached + 1] = e:getId()
        end
    end)
    return outfitAura, attached
end

local function hasAttached(list, id)
    for _, v in ipairs(list) do
        if v == id then
            return true
        end
    end
    return false
end

-- ===== fase 4: relogado, a aura tem que estar la sem acao nenhuma =====

local function checkRelog(tries)
    -- o criterio e o attach (0x34/lista do AddCreature): e dele que o desenho sai.
    -- getOutfit().auras fica 0 mesmo com aura visivel (o client nao popula o campo
    -- no parse do outfit) — vai so como informacao no detail.
    local outfitAura, attached = auraState()
    if hasAttached(attached, AURA_ID) then
        rec("aura", "persistiu-no-relog", true,
            string.format("outfit.auras=%d, attached={%s}", outfitAura, table.concat(attached, ",")))
        shoot("aura_relog")
        flush(true)
        scheduleEvent(function()
            g_game.safeLogout()
        end, 1000)
        return
    end
    if tries > 15 then
        rec("aura", "persistiu-no-relog", false,
            string.format("outfit.auras=%s, attached={%s}", tostring(outfitAura), table.concat(attached or {}, ",")))
        shoot("aura_relog_fail")
        flush(true)
        return
    end
    scheduleEvent(function() checkRelog(tries + 1) end, 1000)
end

-- ===== fase 3: logout limpo e relogin =====

local doLoginAll -- definida na fase 1

local function waitOffline(tries)
    if not g_game.isOnline() then
        rec("relog", "offline", true)
        -- respiro para o save do personagem fechar no server
        scheduleEvent(function()
            doLoginAll(function()
                checkRelog(0)
            end)
        end, 4000)
        return
    end
    if tries > 20 then
        return fail("offline", "timeout esperando logout")
    end
    scheduleEvent(function() waitOffline(tries + 1) end, 1000)
end

local function phaseRelog()
    local ok, err = pcall(function()
        g_game.safeLogout()
    end)
    if not ok then
        return fail("safeLogout", err)
    end
    waitOffline(0)
end

-- ===== fase 2: aplicar a aura =====

local function checkApplied(tries)
    local outfitAura, attached = auraState()
    if hasAttached(attached, AURA_ID) then
        rec("aura", "aplicou", true,
            string.format("outfit.auras=%d, attached={%s}", outfitAura or -1, table.concat(attached, ",")))
        shoot("aura_on")
        flush()
        scheduleEvent(phaseRelog, 2000)
        return
    end
    if tries > 10 then
        return fail("aplicou", string.format("attach nao chegou (outfit.auras=%s)", tostring(outfitAura)))
    end
    scheduleEvent(function() checkApplied(tries + 1) end, 1000)
end

local function phaseApply()
    local p = g_game.getLocalPlayer()
    if not p then
        return fail("localplayer", "sem player local")
    end
    local o
    local ok, err = pcall(function()
        o = p:getOutfit()
    end)
    if not ok or not o or (o.type or 0) == 0 then
        -- outfit chega depois do onGameStart; tentar de novo
        scheduleEvent(phaseApply, 1000)
        return
    end
    -- mesmo contrato do accept() da janela: o cast de Outfit le o campo "auras"
    o.auras = AURA_ID
    ok, err = pcall(function()
        g_game.changeOutfit(o)
    end)
    rec("aura", "changeOutfit", ok, err)
    flush()
    if not ok then
        return fail("changeOutfit", err)
    end
    checkApplied(0)
end

-- ===== fase 1: login @test2 =====

local afterOnline = nil

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        local cb = afterOnline
        afterOnline = nil
        scheduleEvent(cb, 4000)
        return
    end
    if tries > 60 then
        return fail("online", "timeout esperando entrar em jogo")
    end
    scheduleEvent(function() waitOnline(tries + 1) end, 1000)
end

local function waitCharacters(tries)
    local chars = L().G.characters
    if chars and #chars > 0 then
        local c = chars[1]
        for _, cc in ipairs(chars) do
            if cc.name == CHAR_NAME then
                c = cc
            end
        end
        local ok, err = pcall(function()
            L().CharacterList.doLoginNeutral(c.vocation or 0, {
                worldIp = c.worldIp,
                worldPort = c.worldPort,
                worldName = c.worldName,
                worldId = c.worldId,
                characterName = c.name
            })
        end)
        if not ok then
            return fail("doLoginNeutral", err)
        end
        waitOnline(0)
        return
    end
    if tries > 30 then
        return fail("characters", "timeout esperando charlist")
    end
    scheduleEvent(function() waitCharacters(tries + 1) end, 1000)
end

doLoginAll = function(cb)
    afterOnline = cb
    L().CharacterList.exitLagLoaded = true
    local ok, err = pcall(function()
        L().EnterGame.doLogin("@test2", "test")
    end)
    rec("login", "doLogin", ok, err)
    flush()
    if not ok then
        return fail("doLogin", err)
    end
    waitCharacters(0)
end

function init()
    scheduleEvent(function()
        if not L() then
            return fail("client_login", "modulo ausente")
        end
        doLoginAll(phaseApply)
    end, 8000)
end

function terminate()
end
