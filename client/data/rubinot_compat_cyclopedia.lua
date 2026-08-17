-- Ponte da Cyclopedia do RubinOT (abas Bestiary e Charm) para o NOSSO protocolo.
--
-- Carregado pelo init.lua depois do corelib (usa signalcall) e antes dos modulos.
--
-- O modulo mods/game_cyclopedia veio inteiro do cliente deles e fala a API deles:
-- nomes de funcao de envio diferentes dos nossos binds, nomes de evento diferentes
-- dos que o nosso C++ dispara e tabelas com outro formato. Nada disso gera erro --
-- o auto-stub por metatable do rubinot_compat.lua devolve no-op para todo
-- `g_game.*` ausente e os eventos simplesmente nunca chegam a ninguem. Sintoma:
-- a aba Bestiary abre vazia, sem uma linha no log.
--
-- ATENCAO: aqui NAO se usa o guard `if not g_game.X` -- a metatable do
-- rubinot_compat responde funcao para QUALQUER chave, entao esse teste e' sempre
-- falso e o bloco nunca rodaria. Atribuicao direta e' o certo (o __index so' e'
-- consultado quando a chave nao existe de verdade).
--
-- O lado do servidor ja esta completo: o Canary 3.6.1 responde 0xE1 (racas +
-- charms), 0xE2 (overview/busca), 0xE3 (ficha do monstro), 0xE4 (charm rune) e
-- 0x2A (tracker), e o nosso protocolgameparse.cpp ja parseia todos. So' faltava
-- ligar as pontas.

-- ===== g_things.getMonsterList / getMonsterByID =====
--
-- O catalogo de criaturas vem do staticdata.dat (carregado pelo game_things em
-- g_things.loadStaticData). O nosso C++ so' expunha consulta unitaria
-- (getRaceData/getMonsterRaceByName); o bind getAllRaces foi acrescentado para
-- poder enumerar.
--
-- Formato: a Cyclopedia indexa por raceId e le POSICIONALMENTE
--   [1] nome  [2] type  [3] auxType  [4] head  [5] body  [6] legs  [7] feet  [8] addons
-- (ver o setOutfit em classes/bestiary.lua e classes/charms.lua). O nosso
-- getAllRaces devolve o RaceType cru, com o outfit aninhado -- a planificacao e'
-- aqui, do mesmo jeito que o gamelib/core/monster.lua faz para o getMonsterByName.
--
-- O stub `return {}` que o rubinot_compat.lua instala continua la' (o guard dele
-- cobre um bloco inteiro de outras funcoes); esta atribuicao roda depois e vence.

local monsterListCache

function g_things.getMonsterList()
    if monsterListCache then
        return monsterListCache
    end

    if not g_things.getAllRaces then
        return {}
    end

    local races = g_things.getAllRaces()

    -- antes do loadStaticData a lista vem vazia: responder {} sem cachear, senao o
    -- primeiro chamador (que pode ser um modulo carregando) congela o vazio
    if not races or #races == 0 then
        return {}
    end

    local list = {}

    for _, race in ipairs(races) do
        local outfit = race.outfit or {}

        list[race.raceId] = {
            race.name,
            outfit.type or 0,
            outfit.auxType or 0,
            outfit.head or 0,
            outfit.body or 0,
            outfit.legs or 0,
            outfit.feet or 0,
            outfit.addons or 0
        }
    end

    monsterListCache = list

    return list
end

-- devolve o NOME (string) -- o configureCreatureList do charms.lua faz
-- string.capitalize() direto no retorno
function g_things.getMonsterByID(raceId)
    local entry = g_things.getMonsterList()[raceId]

    return entry and entry[1] or nil
end

-- ===== envio =====

-- Rodape gold/charm/echoes da Cyclopedia: o Charm.onResourceBalance so' escreve
-- os contadores quando um pacote de resource balance chega COM a janela aberta.
-- No engine deles o servidor re-empurra os saldos ao abrir; o Canary so' os
-- manda no login e em eventos (gold muda, 0xD8 dos charms) -- na primeira
-- abertura o rodape ficava no "0" default do widget ate o proximo pacote.
-- O cache local (getResourceValue) ja tem o ultimo valor de tudo: re-emitir o
-- evento a partir dele preenche o rodape na hora.
local function reemitResourceBalances()
    local player = g_game.getLocalPlayer()

    if not player then
        return
    end

    for _, resType in ipairs({
        ResourceBank,
        ResourceInventary,
        ResourceCharmBalance,
        ResourceMaxCharmBalance,
        ResourceEchoeBalance,
        ResourceMaxEchoeBalance
    }) do
        signalcall(g_game.onResourceBalance, resType, player:getResourceValue(resType))
    end
end

-- As abas Character e Houses pedem os saldos por aqui (o engine deles responde
-- com resource balance); o nosso protocolo nao tem o pedido, mas o cache atende.
-- Sem isto o pedido caia no auto-stub e nada acontecia.
function g_game.requestResource(resType)
    local player = g_game.getLocalPlayer()

    if player then
        signalcall(g_game.onResourceBalance, resType, player:getResourceValue(resType))
    end
end

-- Abrir a Cyclopedia: 0xE1. O Canary responde com as racas (0xD5) E os charms
-- (0xD8) no mesmo tratamento -- por isso requestCharmData cai no mesmo pacote.
-- (no engine deles sao dois pedidos separados; aqui o segundo so' repete a
-- resposta, o que e' inofensivo)
function g_game.openCyclopedia()
    reemitResourceBalances()
    g_game.requestBestiary()
end

function g_game.requestCharmData()
    reemitResourceBalances()
    g_game.requestBestiary()
end

-- Lista de uma classe ("Amphibic", "Dragon"...). O 1o argumento deles e' o tipo de
-- busca, sempre 0 nas chamadas do modulo; a nossa versao recebe isso como o
-- booleano `search`.
function g_game.bestiaryOverview(_, className)
    g_game.requestBestiaryOverview(className or '', false, {})
end

-- Busca por nome: o modulo resolve os nomes em raceIds e manda a lista pronta.
function g_game.bestiarySearch(raceIds)
    g_game.requestBestiaryOverview('', true, raceIds or {})
end

-- Ficha de um monstro (0xE3). O nome do nosso bind e' infeliz -- requestBestiarySearch
-- manda ClientBestiaryRequestSearch, que no Canary e' parseBestiarysendMonsterData.
function g_game.bestiaryMonsterData(raceId)
    g_game.requestBestiarySearch(raceId)
end

-- Charms: la' sao quatro funcoes, aqui e' um pacote so' (0xE4) com um campo de acao.
-- As acoes sao as do IOBestiary::sendBuyCharmRune do Canary:
--   0 = desbloquear/subir de tier   1 = atribuir criatura
--   2 = remover criatura (cobra)    3 = resetar todos (cobra)
function g_game.charmUnlock(charmId)
    g_game.BuyCharmRune(charmId, 0, 0)
end

function g_game.charmSelect(charmId, raceId)
    g_game.BuyCharmRune(charmId, 1, raceId or 0)
end

function g_game.charmRemove(charmId)
    g_game.BuyCharmRune(charmId, 2, 0)
end

function g_game.resetAllCharm()
    g_game.BuyCharmRune(0, 3, 0)
end

-- Aba Houses: as 8 acoes do leilao (0..7) sao as mesmas do parseCyclopediaHouseAuction
-- do Canary; o bind mehah e' sendCyclopediaHouseAuction(type, houseId, timestamp,
-- bidValue, name). Assinatura deles: (acao, nome, houseId, valor) -- nome e' a cidade
-- na acao 0 e o novo dono na 3.
--
-- "Own Houses" nao e' cidade: o servidor lista as casas da conta quando o townName
-- vai VAZIO (e' tambem o que a propria aba manda ao abrir).
--
-- O timestamp de mudanca/transferencia: a UI deles so' oferece o dia seguinte
-- (getNextDay) e nem manda a data no pacote -- o servidor guarda o timestamp como
-- bidEndDate e processa no proximo server save depois dele. Amanha, entao.
function g_game.sendHouseAction(action, name, houseId, value)
    houseId = houseId or 0
    value = value or 0
    name = name or ""

    if action == 0 then
        local town = name == "Own Houses" and "" or name

        g_game.sendCyclopediaHouseAuction(0, 0, 0, 0, town)
    elseif action == 1 then
        g_game.sendCyclopediaHouseAuction(1, houseId, 0, value, "")
    elseif action == 2 then
        g_game.sendCyclopediaHouseAuction(2, houseId, os.time() + 24 * 3600, 0, "")
    elseif action == 3 then
        g_game.sendCyclopediaHouseAuction(3, houseId, os.time() + 24 * 3600, value, name)
    else
        -- 4 cancela mudanca, 5 cancela transferencia, 6 aceita, 7 rejeita
        g_game.sendCyclopediaHouseAuction(action, houseId, 0, 0, "")
    end
end

-- Tracker do bestiary (0x2A). Assinatura deles: (raceId, status).
--
-- Ligar/desligar o tracker faz o servidor responder um 0xD9 (entry changed), o
-- mesmo pacote do desbloqueio de estagio -- e' preciso lembrar do envio para nao
-- confundir o eco com uma conquista e mostrar banner a' toa.
local trackerEcho = {}

function g_game.sendMonsterTracker(raceId, status)
    trackerEcho[raceId] = g_clock.millis()

    g_game.sendStatusTrackerBestiary(raceId, status and true or false)
end

-- ===== recebimento =====
--
-- Renomeia e reformata cada evento do nosso C++ para o que o modulo conecta.

-- 0xD5 -> lista de classes. O nosso parse devolve BESTY_RACE_LAST entradas, e as
-- classes sem nenhum monstro vem com bestClass vazio: filtrar, senao a grade ganha
-- quadrados sem nome e sem icone.
function g_game.onParseBestiaryRaces(races)
    local groups = {}

    for _, race in ipairs(races or {}) do
        if race.bestClass and race.bestClass ~= '' then
            table.insert(groups, {
                name = race.bestClass,
                amount = race.count,
                know = race.unlockedCount
            })
        end
    end

    signalcall(g_game.updateBestiaryGroup, groups)
end

-- 0xD6 -> lista de monstros da classe (ou do resultado da busca). O modulo le
-- POSICIONALMENTE: [1] raceId, [2] progresso (1..4), [3] bonus de animus mastery.
function g_game.onParseBestiaryOverview(raceName, monsters, animusMasteryPoints)
    local list = {}

    for _, monster in ipairs(monsters or {}) do
        -- ESCALA: o modulo mostra `progresso - 1` de 3, ou seja conta com 1..4.
        -- O getKillStatus do Canary nunca devolve 0 (o piso e' 1, e e' o que a ficha
        -- do monstro em 0xD7 manda para quem nunca matou nada) -- mas o 0xD6 deixa o
        -- campo no inicializador 0 quando a criatura nao aparece na lista de mortes.
        -- Sem normalizar, todo monstro desconhecido mostra "-1 / 3".
        local progress = monster.currentLevel

        if progress < 1 then
            progress = 1
        end

        table.insert(list, {
            monster.id,
            progress,
            monster.creatureAnimusMasteryBonus or 0
        })
    end

    signalcall(g_game.updateBestiaryOverview, raceName, list, animusMasteryPoints or 0)
end

-- 0xD9 -> um estagio de bestiary mudou. O pacote traz so' o raceId, entao para saber
-- se foi a descoberta inicial ou um estagio seguinte (textos diferentes no banner)
-- consultamos a ficha: o servidor ja somou a morte antes de mandar o 0xD9, entao o
-- currentLevel da resposta ja e' o novo. A resposta e' consumida em
-- onUpdateBestiaryMonsterData e nao chega ao modulo.
local bannerPending = {}

function g_game.onBestiaryEntryChanged(raceId)
    -- eco de ligar/desligar o tracker: nao e' conquista nenhuma
    local sentAt = trackerEcho[raceId]

    if sentAt and g_clock.millis() - sentAt < 3000 then
        trackerEcho[raceId] = nil
        return
    end

    bannerPending[raceId] = true

    g_game.bestiaryMonsterData(raceId)
end

-- 0xD7 -> ficha do monstro. La' o callback recebe 11 argumentos soltos, com a parte
-- "rica" (loot, elementos, stats) numa tabela no 2o. A ordem sai do uso em
-- Cyclopedia.bestiaryMonsterData: killCounter e' o progresso atual e os tres
-- unlocks sao os limiares crescentes das barras first/second/third.
function g_game.onUpdateBestiaryMonsterData(data)
    -- ficha pedida por causa do banner (ver onBestiaryEntryChanged): serve so' para
    -- decidir o texto e NAO e' repassada, senao o painel aberto da Cyclopedia
    -- saltaria sozinho para a criatura recem-desbloqueada
    if bannerPending[data.id] then
        bannerPending[data.id] = nil

        local infobanner = modules.game_infobanner

        if infobanner and infobanner.showBestiaryUnlock then
            infobanner.showBestiaryUnlock(data.id, data.currentLevel)
        end

        return
    end

    local loot = {}

    for _, entry in ipairs(data.loot or {}) do
        table.insert(loot, {
            -- `diffculty` (sem o 'i') e' o nome no NOSSO struct, nao erro de digitacao aqui
            difficulty = entry.diffculty or 0,
            item = entry.itemId or 0,
            name = entry.name or '',
            -- o Canary manda countmax>0 como flag 0/1 nesse campo, nao uma quantidade
            stackable = (entry.amount or 0) == 1
        })
    end

    -- o nosso push entrega `combat` como tabela indexada em elementId+1 (rawSeti);
    -- o modulo quer uma lista de {element = id, percent = valor}
    local elements = {}

    for index, percent in pairs(data.combat or {}) do
        table.insert(elements, { element = index - 1, percent = percent })
    end

    table.sort(elements, function(a, b)
        return a.element < b.element
    end)

    local info = {
        loot = loot,
        elements = elements,
        difficultyCharm = data.charmValue or 0,
        attackMode = data.attackMode or 0,
        health = data.maxHealth or 0,
        experience = data.experience or 0,
        speed = data.speed or 0,
        armor = data.armor or 0,
        mitigation = data.mitigation or 0,
        location = data.location or ''
    }

    signalcall(g_game.updateBestiaryMonsterData,
        data.id,
        info,
        data.currentLevel,
        data.killCounter,
        -- os tres limiares, na ordem em que o Canary os manda (first/second/toUnlock).
        -- os nomes do nosso struct nao ajudam: `thirdDifficulty` e' o PRIMEIRO deles.
        data.thirdDifficulty,
        data.secondUnlock,
        data.lastProgressKillCount,
        data.difficulty,
        data.ocorrence,
        data.AnimusMasteryBonus or 0,
        data.class or '')
end

-- Categoria de cada charm. Os ids do charmRune_t do Canary batem exatamente com as
-- duas tabelas de classes/charms.lua do RubinOT; o pacote nao carrega a categoria,
-- entao ela vive aqui. Minor sao estes, todo o resto e' major.
local MINOR_CHARMS = {
    [6] = true,   -- Cripple
    [9] = true,   -- Adrenaline Burst
    [10] = true,  -- Numb
    [11] = true,  -- Cleanse
    [12] = true,  -- Bless
    [13] = true,  -- Scavenge
    [14] = true,  -- Gut
    [17] = true,  -- Vampiric Embrace
    [18] = true,  -- Void's Call
    [20] = true,  -- Fatal Hold
    [21] = true   -- Void Inversion
}

-- 0xD8 -> charms. Vira onCharmData(resetPrice, charms, emptySlots, monsters).
--
-- Cuidado com os nomes do nosso parse: para 14.10+ o byte que ele guarda em
-- `unlocked`/`asignedStatus` e', no Canary, "tem criatura atribuida" -- quem diz se
-- o charm esta desbloqueado e' o `tier` (0 = nao). Por isso level = tier.
function g_game.onUpdateBestiaryCharmsData(charmData)
    local charms = {}
    local majorTaken = {}
    local minorTaken = {}

    for _, charm in ipairs(charmData.charms or {}) do
        local creatureId = charm.asignedStatus and charm.raceId or 0

        table.insert(charms, {
            id = charm.id,
            level = charm.tier or 0,
            creatureId = creatureId,
            removePrice = charm.removeRuneCost or 0
        })

        if creatureId ~= 0 then
            if MINOR_CHARMS[charm.id] then
                minorTaken[creatureId] = true
            else
                majorTaken[creatureId] = true
            end
        end
    end

    -- mapa raceId -> em qual menu a criatura ainda pode ser escolhida
    -- (configureCreatureList: major mostra < 2, minor mostra 0 ou 2)
    --   0 = livre nos dois   1 = so' no major   2 = so' no minor
    local monsters = {}

    for _, raceId in ipairs(charmData.finishedMonsters or {}) do
        local availability = 0

        if majorTaken[raceId] then
            availability = 2
        elseif minorTaken[raceId] then
            availability = 1
        end

        monsters[raceId] = availability
    end

    signalcall(g_game.onCharmData,
        charmData.resetAllCharmsCost or 0,
        charms,
        charmData.availableCharmSlots or 0,
        monsters)
end

-- 0xB9 -> tracker. Os campos ja chegam na ordem do protocolo
-- ([1] raceId, [2] kills, [3..5] limiares, [6] status), que e' a que o modulo le.
function g_game.onParseCyclopediaTracker(trackerType, trackerData)
    signalcall(g_game.onMonsterTrackerData, trackerType, trackerData or {})
end

-- ===== onInspection (0x76, inspecao de item) =====
--
-- Tres modulos conectam em onInspection(tipo, nome, item, descricoes, imbuements),
-- com as descricoes em {detail=..., description=...}: a aba Items da Cyclopedia
-- (tipo 1), o game_inspect (tipo 0) e o game_proficiency (tipo 2). O nosso C++
-- emite onParseItemDetail com um struct proprio ({key=..., value=...}) que ninguem
-- escutava -- e' por isso que o "Basic Item Details" ficava em preto.
--
-- O `tipo` aqui e' o byte "cyclopedia" do 0x76 do Canary: 0 = inspecao normal de
-- objeto, 1 = pedido da aba Items (INSPECT_CYCLOPEDIA no envio). O tipo 2
-- (proficiency) nao existe no nosso protocolo -- o game_proficiency ja abre a
-- janela sem esperar por ele (comentario no proprio modulo).
function g_game.onParseItemDetail(data)
    local descriptions = {}

    for _, entry in ipairs(data.descriptions or {}) do
        table.insert(descriptions, {
            detail = entry.key,
            description = entry.value
        })
    end

    signalcall(g_game.onInspection,
        data.inspectionType,
        data.name or '',
        data.item,
        descriptions,
        data.imbuements or {})
end

-- ===== Bosstiary (abas Bosstiary e Boss Slots) =====
--
-- Mesma doenca da Bestiary: o pedido deles e' openBosstiaryWindow/openBosstiarySlots
-- (caiam no auto-stub -- a aba abria vazia, sem uma linha no log) e os eventos que o
-- modulo conecta (onBosstiaryBaseData/onBosstiaryWindowData/onBosstiarySlotsData) nao
-- sao os que o nosso C++ dispara (onParseSendBosstiary/onParseBosstiarySlots).

function g_game.openBosstiaryWindow()
    g_game.requestBosstiaryInfo() -- ClientBosstiaryRequestInfo 0xAE
end

function g_game.openBosstiarySlots()
    g_game.requestBossSlootInfo() -- ClientBosstiaryRequestSlotInfo 0xAF
end

-- acao dos slots: o 1o arg deles e' o actionId do widget, que ja e' o numero do
-- slot (1/2); raceId 0 = remover o boss do slot
function g_game.sendBosstiarySlotAction(slot, raceId)
    g_game.requestBossSlotAction(slot, raceId or 0)
end

-- Limiares e pontos por estagio (Prowess/Expertise/Mastery), na ordem
-- Bane/Archfoe/Nemesis. A fonte da verdade e' o 0x61 do servidor: o nosso
-- parseBosstiaryData emite onParseBosstiaryData e as tabelas abaixo sao
-- SUBSTITUIDAS pelo que chega. Os literais sao so' fallback para binario
-- anterior ao rebuild (que descartava o pacote) -- espelham o sendBosstiaryData
-- do Canary. Emitidas antes de cada pacote de dados porque o modulo indexa
-- baseKillData[categoria + 1] em ambas as abas.
local BOSSTIARY_KILLS = { { 25, 100, 300 }, { 5, 20, 60 }, { 1, 3, 5 } }
local BOSSTIARY_POINTS = { { 5, 15, 30 }, { 10, 30, 60 }, { 10, 30, 60 } }

-- 0x61 -> chega SEMPRE antes do 0x73 (aba Bosstiary) e do 0x62 (Boss Slots),
-- entao os handlers abaixo ja' repassam os valores atualizados.
function g_game.onParseBosstiaryData(kills, points)
    if kills and #kills == 3 then
        BOSSTIARY_KILLS = kills
    end

    if points and #points == 3 then
        BOSSTIARY_POINTS = points
    end
end

-- 0x73 -> lista de bosses. O modulo le POSICIONALMENTE:
-- [1] raceId, [2] categoria (0=Bane, 1=Archfoe, 2=Nemesis -- o RARITY_* do Canary
-- ja e' 0-based, igual ao deles), [3] kills, [4] tracker ligado (0/1).
function g_game.onParseSendBosstiary(bosses)
    signalcall(g_game.onBosstiaryBaseData, BOSSTIARY_KILLS, BOSSTIARY_POINTS)

    local list = {}

    for index, boss in ipairs(bosses or {}) do
        list[index] = { boss.raceId, boss.category, boss.kills, boss.isTrackerActived }
    end

    signalcall(g_game.onBosstiaryWindowData, list)
end

-- 0x62 -> slots. O nosso push entrega campos nomeados por slot (slotOneData etc.,
-- ausentes quando o slot esta vazio); o modulo quer uma lista de 3 tabelas com
-- state/raceID/category/kills/bonusLoot/bonusKill/removeGold/isBoosted.
-- `state` deles e' 1/0 (comparam == 1) e o nosso isSlotXUnlocked vem como boolean.
-- ATENCAO: com o slot 2 trancado o servidor manda os PONTOS necessarios (1500) no
-- campo do raceId -- por isso o raceID so' e' copiado quando ha slotData.
local function convertBossSlot(unlocked, raceId, slotData)
    local slot = {
        state = unlocked and 1 or 0,
        raceID = 0,
        category = 0,
        kills = 0,
        bonusLoot = 0,
        bonusKill = 0,
        removeGold = 0,
        isBoosted = 0
    }

    if slotData then
        slot.raceID = raceId
        slot.category = slotData.bossRace
        slot.kills = slotData.killCount
        slot.bonusLoot = slotData.lootBonus
        slot.bonusKill = slotData.killBonus
        slot.removeGold = slotData.removePrice
        slot.isBoosted = slotData.inactive
    end

    return slot
end

function g_game.onParseBosstiarySlots(data)
    -- o Canary tambem manda o 0x61 junto deste pacote: a aba Boss Slots pode ser
    -- aberta sem nunca ter passado pela Bosstiary, e ela tambem le baseKillData
    signalcall(g_game.onBosstiaryBaseData, BOSSTIARY_KILLS, BOSSTIARY_POINTS)

    local slots = {
        convertBossSlot(data.isSlotOneUnlocked, data.bossIdSlotOne, data.slotOneData),
        convertBossSlot(data.isSlotTwoUnlocked, data.bossIdSlotTwo, data.slotTwoData),
        convertBossSlot(data.isTodaySlotUnlocked, data.boostedBossId, data.todaySlotData)
    }

    -- mapa raceId -> categoria: e' a lista de bosses desbloqueados que alimenta o
    -- "Select Boss" dos slots
    local unlockedBosses = {}

    for _, boss in ipairs(data.bossesUnlockedData or {}) do
        unlockedBosses[boss.bossId] = boss.bossRace
    end

    signalcall(g_game.onBosstiarySlotsData, data.playerPoints, data.totalPointsNextBonus,
               data.currentBonus, data.nextBonus, slots, unlockedBosses)
end

-- ===== onResourceBalance =====
--
-- NINGUEM emitia este evento -- nem o C++, nem Lua -- e nove modulos conectam nele
-- (game_interface, game_prey, game_sidebuttons, cyclopedia charms/character,
-- forge, wheel, dailyreward, imbui, pvp_queue). O nosso C++ dispara
-- `onResourcesBalanceChange(valor, valorAntigo, tipo)` do LocalPlayer::setResourceBalance,
-- que por sua vez ninguem escuta. Aqui e' so' renomear e reordenar: a assinatura
-- deles e' (tipo, valor), como se ve nas chamadas diretas do game_prey.
--
-- Sem isto os contadores de charm points / echoes / gold do topo da Cyclopedia
-- (e da janela de prey, forge, wheel...) so' atualizam quando a janela e' reaberta.
function g_game.onResourcesBalanceChange(value, oldValue, resourceType)
    signalcall(g_game.onResourceBalance, resourceType, value)
end
