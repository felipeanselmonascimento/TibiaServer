-- E2E do drag dos botoes da action bar.
--
-- O bug: o modulo veio do RubinOT (OTCv8), onde o engine registra o drag mesmo
-- com onDragEnter devolvendo nil. No nosso engine (uimanager.cpp) o drag so e
-- registrado se onDragEnter devolver true — sem isso o onDragLeave nunca
-- dispara no soltar e o icone fica orfao (phantom) boiando no root panel.
--
-- O probe simula a sequencia exata do engine contra os handlers do botao:
--   1. contrato: onDragEnter devolve true e reparenta o item pro root panel
--   2. onDragMove devolve true e move o item (e o que faz o icone seguir o mouse)
--   3. drop INVALIDO (centro do mapa): o botao e restaurado no slot, nada boiando
--   4. drop VALIDO (outro slot): a acao migra pro slot alvo e o slot origem esvazia
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (run_dragbar_probe.ps1);
-- resultado em /probe_results.json no user-dir.

local CHAR = "Druid 2"
local SPELL_WORDS = "exura"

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

local function AB()
    return modules.game_actionbar
end

local function finish()
    flush(true)
    scheduleEvent(function()
        pcall(function() g_game.safeLogout() end)
    end, 1000)
end

local function center(widget)
    -- nao usar getPosition(): o UIGameMap sobrescreve com a posicao de TILE
    return {
        x = widget:getX() + math.floor(widget:getWidth() / 2),
        y = widget:getY() + math.floor(widget:getHeight() / 2)
    }
end

-- acha dois slots vazios adjacentes numa barra visivel
local function findSlots()
    for bar = 1, 9 do
        local prev
        for slot = 1, 40 do
            local btn = AB().getButtonById(bar .. "." .. slot)
            if not btn then
                prev = nil
            elseif not btn:isVisible() or not AB().buttonIsEmpty(btn) then
                prev = nil
            else
                if prev then
                    return bar, slot - 1, slot
                end
                prev = btn
            end
        end
    end
end

-- ===== fase 3: drop valido — migrar pro slot vizinho =====

local function phaseValidDrop(bar, slotA, slotB)
    local btnA = AB().getButtonById(bar .. "." .. slotA)
    local btnB = AB().getButtonById(bar .. "." .. slotB)
    if not btnA or not btnA.item or not btnB or not btnB.item then
        return fail("validdrop-setup", "botoes sumiram apos o drop invalido")
    end

    -- guardar a referencia: apos o onDragEnter o item sai do botao (vai pro
    -- root panel) e btnA.item passa a resolver nil pelo atalho de childId
    local itemA = btnA.item
    local target = center(btnB.item)

    local ret = itemA.onDragEnter(itemA, center(itemA))
    rec("validdrop", "onDragEnter-true", ret == true, "ret=" .. tostring(ret))

    local ok, err = pcall(function()
        itemA.onDragLeave(itemA, nil, target)
    end)
    rec("validdrop", "onDragLeave-sem-erro", ok, err)

    scheduleEvent(function()
        local newA = AB().getButtonById(bar .. "." .. slotA)
        local newB = AB().getButtonById(bar .. "." .. slotB)
        local cacheB = newB and AB().getButtonCache(newB)
        rec("validdrop", "acao-migrou-pro-alvo",
            cacheB and cacheB.param == SPELL_WORDS,
            "param-alvo=" .. tostring(cacheB and cacheB.param))
        rec("validdrop", "origem-esvaziou",
            newA and AB().buttonIsEmpty(newA),
            "vazio=" .. tostring(newA and AB().buttonIsEmpty(newA)))
        rec("validdrop", "alvo-item-no-slot",
            newB and newB.item and newB.item:getParent() == newB,
            "parent=" .. tostring(newB and newB.item and newB.item:getParent() and newB.item:getParent():getId()))
        shoot("apos_drop_valido")
        finish()
    end, 800)
end

-- ===== fase 2: drop invalido — soltar no meio do mapa =====

local function phaseInvalidDrop(bar, slotA, slotB)
    local btn = AB().getButtonById(bar .. "." .. slotA)
    if not btn or not btn.item then
        return fail("invaliddrop-setup", "botao seed nao existe")
    end
    local oldItem = btn.item

    -- 1. contrato do onDragEnter
    local startPos = center(oldItem)
    local ret = oldItem.onDragEnter(oldItem, startPos)
    rec("contrato", "onDragEnter-true", ret == true,
        "ret=" .. tostring(ret) .. " (false = engine nao registra o drag e o icone fica orfao)")
    rec("contrato", "item-no-root-durante-drag",
        oldItem:getParent() == AB().getRootPanel(),
        "parent=" .. tostring(oldItem:getParent() and oldItem:getParent():getId()))

    -- 2. onDragMove segue o mouse
    local movePos = { x = startPos.x + 40, y = startPos.y - 60 }
    local mret = oldItem.onDragMove and oldItem.onDragMove(oldItem, movePos)
    rec("contrato", "onDragMove-true", mret == true, "ret=" .. tostring(mret))
    rec("contrato", "onDragMove-reposiciona",
        oldItem:getX() == movePos.x and oldItem:getY() == movePos.y,
        string.format("pos=%d,%d esperado=%d,%d", oldItem:getX(), oldItem:getY(), movePos.x, movePos.y))

    -- 3. soltar no centro do mapa (fora de qualquer slot)
    local map = modules.game_interface.getMapPanel()
    local dropPos = center(map)
    local ok, err = pcall(function()
        oldItem.onDragLeave(oldItem, nil, dropPos)
    end)
    rec("invaliddrop", "onDragLeave-sem-erro", ok, err)

    scheduleEvent(function()
        rec("invaliddrop", "widget-antigo-destruido", oldItem:isDestroyed(),
            "destroyed=" .. tostring(oldItem:isDestroyed()))
        local newBtn = AB().getButtonById(bar .. "." .. slotA)
        local cache = newBtn and AB().getButtonCache(newBtn)
        rec("invaliddrop", "botao-recriado-no-slot", newBtn ~= nil and newBtn.item ~= nil,
            "id=" .. tostring(newBtn and newBtn:getId()))
        rec("invaliddrop", "acao-preservada", cache and cache.param == SPELL_WORDS,
            "param=" .. tostring(cache and cache.param))
        rec("invaliddrop", "item-de-volta-no-slot",
            newBtn and newBtn.item and newBtn.item:getParent() == newBtn,
            "parent=" .. tostring(newBtn and newBtn.item and newBtn.item:getParent() and newBtn.item:getParent():getId()))
        shoot("apos_drop_invalido")
        phaseValidDrop(bar, slotA, slotB)
    end, 800)
end

-- ===== fase 1: em jogo — semear um texto de magia num slot vazio =====

local function phaseOnline()
    local bar, slotA, slotB = findSlots()
    if not bar then
        return fail("slots", "nenhum par de slots vazios adjacentes visivel")
    end
    rec("setup", "slots", true, string.format("barra %d, slots %d e %d", bar, slotA, slotB))

    Options.createOrUpdateText(bar, slotA, SPELL_WORDS, true)

    local btn = AB().getButtonById(bar .. "." .. slotA)
    local ok, err = pcall(function() AB().updateButton(btn) end)
    if not ok then
        return fail("seed-updateButton", err)
    end

    btn = AB().getButtonById(bar .. "." .. slotA)
    rec("setup", "seed-draggable", btn and btn.item and btn.item:isDraggable(),
        "draggable=" .. tostring(btn and btn.item and btn.item:isDraggable()))
    rec("setup", "seed-handler", btn and btn.item and type(btn.item.onDragEnter) == "function",
        "type=" .. tostring(btn and btn.item and type(btn.item.onDragEnter)))
    shoot("apos_seed")

    phaseInvalidDrop(bar, slotA, slotB)
end

-- ===== fase 0: login =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phaseOnline, 6000)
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
        local c
        for _, ch in ipairs(chars) do
            if ch.name == CHAR then
                c = ch
                break
            end
        end
        if not c then
            return fail("characters", CHAR .. " nao esta na charlist")
        end
        rec("login", "characters", true, c.name)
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

function init()
    scheduleEvent(function()
        if not L() then
            return fail("client_login", "modulo ausente")
        end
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
    end, 8000)
end
