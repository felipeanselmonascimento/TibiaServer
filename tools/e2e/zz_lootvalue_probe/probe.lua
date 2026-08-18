-- E2E do Colourise Loot Value (Options > Interface).
--
-- Valida as faixas e a arte alinhadas ao RubinOT: em Frames o fundo do slot
-- vira /images/ui/item_rarity_<cor> (moldura DEBAIXO do item) e em Corners
-- entra o filho lootValueFrame com /images/ui/rarity_corner_<cor>; None volta
-- tudo ao fundo original. Testa dois caminhos: um painel sintetico (uma cor
-- por faixa, preco forcado pelo mapa da Cyclopedia) e a mochila de verdade.
--
-- Roda com TIBIASERVER_DEV=1 e --user-dir isolado (ver run_lootvalue_probe.ps1);
-- resultado em /probe_results.json no user-dir.

local RESULTS = {}
local PANEL
local SLOTS = {}

-- item por faixa: id do client -> preco forcado -> cor esperada
local TIERS = {
    { id = 3031, value = 1000000, color = "gold" },
    { id = 3035, value = 100000, color = "purple" },
    { id = 3043, value = 10000, color = "blue" },
    { id = 3264, value = 1000, color = "green" },
    { id = 3416, value = 1, color = "white" },
    { id = 3577, value = 0, color = nil } -- id resolvido em runtime (sem preco)
}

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

local function finish()
    flush(true)
    scheduleEvent(function()
        pcall(function() g_game.safeLogout() end)
    end, 1000)
end

-- ===== leitura do que o widget realmente esta mostrando =====

local function slotState(w)
    local corner = w:getChildById("lootValueFrame")
    return {
        image = w:getImageSource() or "",
        corner = (corner and corner:isVisible()) and (corner:getImageSource() or "") or nil
    }
end

local function expectFrames(w, color)
    local s = slotState(w)
    local want = color and ("/images/ui/item_rarity_" .. color) or "/images/ui/item"
    return s.image == want and s.corner == nil,
        string.format("image=%s corner=%s (esperado %s, sem corner)", s.image, tostring(s.corner), want)
end

local function expectCorners(w, color)
    local s = slotState(w)
    local want = color and ("/images/ui/rarity_corner_" .. color) or nil
    return s.image == "/images/ui/item" and s.corner == want,
        string.format("image=%s corner=%s (esperado /images/ui/item + %s)", s.image, tostring(s.corner), tostring(want))
end

local function expectNone(w)
    local s = slotState(w)
    return s.image == "/images/ui/item" and s.corner == nil,
        string.format("image=%s corner=%s", s.image, tostring(s.corner))
end

-- ===== painel sintetico =====

-- item que nao vale nada em lugar nenhum (sem media de market e sem NPC que
-- compre) — e' o unico jeito honesto de testar a faixa "sem moldura", ja que o
-- mapa da cyclopedia com preco 0 cai justamente nesses dois fallbacks
local function findValuelessId()
    for id = 3000, 4000 do
        local ok, item = pcall(Item.create, id, 1)
        if ok and item and item:getId() == id and not item:isContainer() then
            local v = 0
            if item.getAverageMarketValue then
                v = item:getAverageMarketValue()
            end
            if v == 0 and item.getDefaultValue then
                v = item:getDefaultValue()
            end
            if v == 0 then
                return id
            end
        end
    end
end

local function buildPanel()
    TIERS[#TIERS].id = findValuelessId() or TIERS[#TIERS].id

    PANEL = g_ui.createWidget("UIWidget", g_ui.getRootWidget())
    PANEL:setId("lootValueProbePanel")
    PANEL:setBackgroundColor("#222222dd")
    PANEL:setPosition({ x = 40, y = 120 })
    PANEL:setSize({ width = 40 + #TIERS * 44, height = 74 })
    PANEL:setPhantom(true)

    local prices = {}
    for i, t in ipairs(TIERS) do
        prices[t.id] = t.value

        local w = g_ui.createWidget("Item", PANEL)
        w:setPosition({ x = PANEL:getPosition().x + 20 + (i - 1) * 44, y = PANEL:getPosition().y + 12 })
        w:setItem(Item.create(t.id, 1))
        w:setVirtual(true)
        w:setPhantom(true)

        local lb = g_ui.createWidget("UILabel", PANEL)
        lb:setText(t.color or "none")
        lb:setColor("#DDDDDD")
        lb:setPosition({ x = w:getPosition().x - 4, y = w:getPosition().y + 38 })

        SLOTS[i] = w
    end

    g_game.getLocalPlayer():setCyclopediaCustomPrice(prices)
end

local function applyPanel()
    for i = 1, #TIERS do
        applyLootValueFrame(SLOTS[i], SLOTS[i]:getItem())
    end
end

-- ===== slots com "priceable" no estilo (os do bestiario) =====
--
-- Aqui NAO se chama applyLootValueFrame: o widget tem de se pintar sozinho no
-- onItemChange, so' por causa do tag priceable do estilo, e o refresh generico
-- tem de repintar quando o modo muda.

local BEST_PANEL
local BEST_SLOTS = {}

local function buildBestiaryPanel()
    BEST_PANEL = g_ui.createWidget("UIWidget", g_ui.getRootWidget())
    BEST_PANEL:setId("lootValueBestiaryPanel")
    BEST_PANEL:setBackgroundColor("#222222dd")
    BEST_PANEL:setPosition({ x = 40, y = 210 })
    BEST_PANEL:setSize({ width = 40 + #TIERS * 44, height = 50 })
    BEST_PANEL:setPhantom(true)

    for i, t in ipairs(TIERS) do
        local w = g_ui.createWidget("BestiaryLootItem", BEST_PANEL)
        w:setPosition({ x = BEST_PANEL:getPosition().x + 20 + (i - 1) * 44, y = BEST_PANEL:getPosition().y + 8 })

        local slot = w:getChildById("item")
        slot:setItem(Item.create(t.id, 1))
        BEST_SLOTS[i] = slot
    end
end

local function phaseBestiary(nextPhase)
    local ok, err = pcall(buildBestiaryPanel)
    if not ok then
        return fail("bestiario", err)
    end

    if not BEST_SLOTS[1].priceable then
        rec("bestiario", "priceable", false, "o tag priceable do estilo nao chegou no widget")
        return nextPhase()
    end
    rec("bestiario", "priceable", true, "tag do estilo lido no onStyleApply")

    local steps = { 1, 2, 0 }
    local function step(n)
        if n > #steps then
            flush()
            return nextPhase()
        end

        local state = steps[n]
        local kind = state == 1 and "frames" or (state == 2 and "corners" or "none")
        -- so troca o modo: quem repinta e' o refresh generico do shim
        g_game.setLootValueState(state)

        scheduleEvent(function()
            local bad = {}
            for i, t in ipairs(TIERS) do
                local s = slotState(BEST_SLOTS[i])
                local wantImage, wantCorner
                if state == 1 then
                    wantImage = t.color and ("/images/ui/rarity_square_" .. t.color) or ""
                elseif state == 2 then
                    wantImage = ""
                    wantCorner = t.color and ("/images/ui/rarity_corner_" .. t.color) or nil
                else
                    wantImage = ""
                end
                if s.image ~= wantImage or s.corner ~= wantCorner then
                    bad[#bad + 1] = string.format("%s: image=%s corner=%s (esperado %s + %s)",
                        t.color or "none", s.image, tostring(s.corner), wantImage, tostring(wantCorner))
                end
            end
            rec("bestiario", kind, #bad == 0, #bad == 0 and (#TIERS .. " faixas corretas") or table.concat(bad, " | "))
            shoot("bestiary_" .. kind)
            scheduleEvent(function() step(n + 1) end, 500)
        end, 700)
    end

    step(1)
end

-- ===== mensagem de loot =====
--
-- O Canary manda cada item como {id|descricao} (creature.cpp, protocolo >1200)
-- e o client pinta o nome pelo getItemColor/string.tocolored. O probe manda a
-- mensagem pela mesma porta do protocolo (onTextMessage) e confere as cores.

local LOOT_TEXT_COLORS = {
    gold = "#F0F000",
    purple = "#FF68FF",
    blue = "#20A0FF",
    green = "#00F000",
    white = "#AAAAAA"
}

local function phaseLootMessage(nextPhase)
    -- preco unitario: o texto do loot nao multiplica pela pilha
    local prices = {}
    for _, t in ipairs(TIERS) do
        prices[t.id] = t.value
    end
    g_game.getLocalPlayer():setCyclopediaCustomPrice(prices)

    local parts = {}
    for _, t in ipairs(TIERS) do
        parts[#parts + 1] = string.format("{%d|a %s thing}", t.id, t.color or "worthless")
    end
    local text = "Loot of a rat: " .. table.concat(parts, ", ") .. "."

    local colored = text:tocolored()
    local bad = {}
    for i, t in ipairs(TIERS) do
        -- o array e' {texto, cor, texto, cor, ...}; acha o pedaco do item
        local found
        for j = 1, #colored, 2 do
            if colored[j] == string.format("a %s thing", t.color or "worthless") then
                found = colored[j + 1]
            end
        end
        local want = t.color and LOOT_TEXT_COLORS[t.color] or "#F0F0F0"
        if tostring(found):lower() ~= want:lower() then
            bad[#bad + 1] = string.format("%s: cor=%s (esperado %s)", t.color or "none", tostring(found), want)
        end
    end
    rec("loot-message", "cores", #bad == 0, #bad == 0 and (#TIERS .. " itens na cor certa") or table.concat(bad, " | "))

    -- e agora pelas duas portas de verdade: console (aba Loot) e label do centro
    local ok, err = pcall(function()
        modules.game_console.onTextMessage(MessageModes.Loot, text)
        modules.game_textmessage.displayMessage(MessageModes.Loot, text)

        local tab = modules.game_console.g_chat:getTabByName("Loot")
        if tab then
            tab:select()
        end
    end)
    rec("loot-message", "envio", ok, err or "onTextMessage (console) + displayMessage (label do centro) sem erro")

    scheduleEvent(function()
        shoot("loot_message")
        flush()
        nextPhase()
    end, 900)
end

-- ===== mochila de verdade =====

local function containerSlots()
    local out = {}
    for _, c in pairs(g_game.getContainers()) do
        if c.itemsPanel then
            for _, w in ipairs(c.itemsPanel:getChildren()) do
                if w.getItem and w:getItem() and not w:getItem():isContainer() then
                    out[#out + 1] = w
                end
            end
        end
    end
    return out
end

local function phaseContainer()
    local slots = containerSlots()
    if #slots == 0 then
        rec("container", "slots", false, "nenhum container aberto com item")
        return finish()
    end

    -- so as faixas COM cor: preco 0 no mapa cai no valor de NPC do item, entao
    -- "sem moldura" nao da para forcar aqui (o painel ja cobre essa faixa)
    local prices = {}
    local want = {}
    local colored = #TIERS - 1
    for i, w in ipairs(slots) do
        local t = TIERS[((i - 1) % colored) + 1]
        local item = w:getItem()
        prices[item:getId()] = math.ceil(t.value / math.max(1, item:getCount() or 1))
        want[i] = t.color
    end
    g_game.getLocalPlayer():setCyclopediaCustomPrice(prices)

    local steps = { 1, 2, 0 }
    local function step(n)
        if n > #steps then
            return finish()
        end

        local state = steps[n]
        local kind = state == 1 and "frames" or (state == 2 and "corners" or "none")
        g_game.setLootValueState(state)

        -- o screenshot precisa de um frame desenhado depois da troca
        scheduleEvent(function()
            local bad = {}
            for i, w in ipairs(slots) do
                local ok, detail
                if state == 1 then
                    ok, detail = expectFrames(w, want[i])
                elseif state == 2 then
                    ok, detail = expectCorners(w, want[i])
                else
                    ok, detail = expectNone(w)
                end
                if not ok then
                    bad[#bad + 1] = string.format("slot %d (%s): %s", i, tostring(want[i]), detail)
                end
            end
            rec("container", kind, #bad == 0, #bad == 0 and (#slots .. " slots corretos") or table.concat(bad, " | "))
            shoot("container_" .. kind)
            flush()
            scheduleEvent(function() step(n + 1) end, 500)
        end, 700)
    end

    step(1)
end

local function openBackpack(tries)
    if #containerSlots() > 0 then
        scheduleEvent(phaseContainer, 500)
        return
    end
    if tries == 0 then
        pcall(function()
            local p = g_game.getLocalPlayer()
            local bp = p:getInventoryItem(InventorySlotBack)
            if bp then
                g_game.open(bp)
            end
        end)
    end
    if tries > 10 then
        rec("container", "abrir", false, "mochila nao abriu")
        return finish()
    end
    scheduleEvent(function() openBackpack(tries + 1) end, 1000)
end

-- ===== fase 2: painel sintetico nos tres modos =====

local function phasePanel()
    local ok, err = pcall(buildPanel)
    if not ok then
        return fail("painel", err)
    end

    local steps = { 1, 2, 0 }
    local function step(n)
        if n > #steps then
            flush()
            return phaseBestiary(function()
                phaseLootMessage(function() openBackpack(0) end)
            end)
        end

        local state = steps[n]
        local kind = state == 1 and "frames" or (state == 2 and "corners" or "none")
        g_game.setLootValueState(state)
        applyPanel()

        scheduleEvent(function()
            local bad = {}
            for i, t in ipairs(TIERS) do
                local good, detail
                if state == 1 then
                    good, detail = expectFrames(SLOTS[i], t.color)
                elseif state == 2 then
                    good, detail = expectCorners(SLOTS[i], t.color)
                else
                    good, detail = expectNone(SLOTS[i])
                end
                if not good then
                    bad[#bad + 1] = string.format("%s: %s", t.color or "none", detail)
                end
            end
            rec("painel", kind, #bad == 0, #bad == 0 and (#TIERS .. " faixas corretas") or table.concat(bad, " | "))
            shoot("panel_" .. kind)
            scheduleEvent(function() step(n + 1) end, 500)
        end, 700)
    end

    step(1)
end

-- ===== fase 1: login @test2 =====

local function waitOnline(tries)
    if g_game.isOnline() then
        rec("login", "online", true)
        scheduleEvent(phasePanel, 4000)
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
        rec("login", "characters", true, chars[1].name)
        local c = chars[1]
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
    rec("boot", "init", true, "modulo carregado")
    flush()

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
