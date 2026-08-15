-- Ponte da aba CHARACTER da Cyclopedia (RubinOT) para o NOSSO protocolo.
--
-- Carregado pelo init.lua logo depois do rubinot_compat_cyclopedia (mesmas regras:
-- depois do corelib, porque usa signalcall; atribuicao direta, NUNCA `if not
-- g_game.X` -- a metatable do rubinot_compat responde funcao para qualquer chave).
--
-- Sintoma antes disto: a aba abria com o painel de botoes VAZIO e so' o texto
-- "You are inspecting: <nome>" do default do .otui. Motivo: o modulo pede tudo por
-- `g_game.requestCyclopediaData(...)` (que caia no auto-stub, ou seja nunca saia
-- pacote nenhum) e escuta eventos com os nomes do engine deles, que o nosso C++
-- nao dispara. O `initMainWindow` retorna na primeira linha enquanto nao houver
-- `playerData` -- e e' ele que cria os seis botoes da esquerda.
--
-- O 0xDA (CyclopediaCharacterInfo) do Canary 3.6.1 cobre tudo que a aba usa:
-- 0 base, 3/4 mortes e frags, 5 achievements, 6 item summary, 7 appearances,
-- 9 inspecao, 11 titulos e 13/14/15 offence/defence/misc. O que faltava era
-- traduzir nomes e formatos -- e, no lado C++, emitir os tipos 0/5/11, que o
-- parse lia (ou nem lia) e jogava fora.

-- ===== envio =====

-- Tipos que o modulo pede. O 2 (COMBATSTATS) e' "unused" no Canary -- nao ha'
-- resposta, entao nem mandamos (evita um pedido morto a cada abertura).
local CHARACTER_INFO_COMBATSTATS = 2

-- playerId 0 = o proprio jogador (o Canary troca por player->getID())
function g_game.requestCyclopediaData(infoType, entriesPerPage, page)
    if infoType == CHARACTER_INFO_COMBATSTATS then
        return
    end

    g_game.requestCharacterInfo(0, infoType, entriesPerPage or 0, page or 0)
end

-- ===== helpers =====

-- Quase tudo que o 0xDA manda como double e' fracao (0.05 = 5%); a UI escreve
-- porcentagem inteira.
local function pct(value)
    if not value then
        return 0
    end

    local scaled = value * 100

    -- meio ponto percentual ainda importa (dodge, mitigation); duas casas chegam
    return math.floor(scaled * 100 + 0.5) / 100
end

local function entriesToMap(entries, keyField, valueField)
    local map = {}

    for _, entry in ipairs(entries or {}) do
        map[entry[keyField]] = pct(entry[valueField])
    end

    return map
end

-- ===== tipo 0: base information =====
--
-- Nome/vocacao/level/outfit/titulo do cabecalho (o quadro do personagem no canto
-- superior esquerdo da aba).
function g_game.onParseCyclopediaCharacterBaseInformation(name, vocation, level, outfit, title)
    signalcall(g_game.onCyclopediaBaseInformation, name, vocation, level, outfit, title)
end

-- ===== tipo 9: inspecao =====
--
-- Alimenta o `playerData` que destrava o initMainWindow, os 10 slots de
-- equipamento e o painel de descricao do item selecionado.
function g_game.onParseCyclopediaCharacterInspection(data)
    local items = {}

    for _, entry in ipairs(data.inventoryItems or {}) do
        local imbuingSlots = {}

        for _, imbuementId in ipairs(entry.imbuements or {}) do
            table.insert(imbuingSlots, { imbuimentId = imbuementId })
        end

        local descriptions = {}

        for _, description in ipairs(entry.descriptions or {}) do
            table.insert(descriptions, { label = description.key, content = description.value })
        end

        -- o modulo indexa pelo slot (1 head ... 10 ammo), que e' a ordem da
        -- tabela de offsets do character.lua
        items[entry.slot] = {
            item = entry.item,
            itemName = entry.name,
            imbuingSlots = imbuingSlots,
            descriptions = descriptions
        }
    end

    local playerData = {}

    for _, description in ipairs(data.playerDescriptions or {}) do
        table.insert(playerData, { detail = description.key, description = description.value })
    end

    signalcall(g_game.onCyclopediaInspect, items, data.playerName or '', data.outfit, playerData)
end

-- ===== tipos 3 e 4: mortes recentes e frags =====
--
-- La' o evento chega como (pagina, total de paginas, entradas); as entradas de
-- morte sao um mapa timestamp -> causa e as de frag uma lista posicional.
function g_game.onCyclopediaCharacterRecentDeaths(entries, page, pages)
    local deaths = {}

    for _, entry in ipairs(entries or {}) do
        deaths[entry.timestamp] = entry.cause
    end

    signalcall(g_game.onCyclopediaRecentDeath, page or 1, pages or 1, deaths)
end

function g_game.onCyclopediaCharacterRecentKills(entries, page, pages)
    local kills = {}

    for index, entry in ipairs(entries or {}) do
        kills[index] = { entry.timestamp, entry.description, entry.status }
    end

    signalcall(g_game.onCyclopediaPvpDeath, page or 1, pages or 1, kills)
end

-- ===== tipo 5: achievements =====
--
-- O servidor so' manda os DESBLOQUEADOS, e mesmo assim so' nomeia os secretos --
-- nome/descricao/grau do resto saem do catalogo do staticdata.dat
-- (g_things.getAchievements, bind novo).
local achievementCatalog

local function getAchievementCatalog()
    if achievementCatalog then
        return achievementCatalog
    end

    local list = g_things.getAchievements and g_things.getAchievements() or {}

    -- antes do loadStaticData vem vazio: nao cachear, senao congela o vazio
    if #list == 0 then
        return {}
    end

    achievementCatalog = {}

    for _, achievement in ipairs(list) do
        achievementCatalog[achievement.id] = achievement
    end

    return achievementCatalog
end

-- o modulo chama g_things.getAchievementList() (nome do engine deles) e le
-- `entry.id`, `entry.name`, `entry.grade`, `entry.description` e `entry.timestamp`
function g_things.getAchievementList()
    local list = {}

    for id, achievement in pairs(getAchievementCatalog()) do
        list[id] = {
            id = id,
            name = achievement.name,
            description = achievement.description,
            grade = achievement.grade,
            secret = false,
            timestamp = 0
        }
    end

    return list
end

function g_game.onParseCyclopediaCharacterAchievements(points, secrets, achievements)
    local catalog = getAchievementCatalog()
    local unlocked = {}

    for _, achievement in ipairs(achievements or {}) do
        local base = catalog[achievement.id]

        unlocked[achievement.id] = {
            id = achievement.id,
            name = achievement.secret and achievement.name or (base and base.name or ('Achievement #' .. achievement.id)),
            description = achievement.secret and achievement.description or (base and base.description or ''),
            grade = achievement.secret and achievement.grade or (base and base.grade or 1),
            secret = achievement.secret,
            timestamp = achievement.timestamp
        }
    end

    -- o denominador da barra de secretos: o Canary manda quantos secretos o
    -- jogador ja tem (o campo do protocolo original e' o total do servidor), e
    -- o modulo divide por ele -- com 0 daria divisao por zero na barra
    signalcall(g_game.onCyclopediaAchievements, points, math.max(secrets, 1), unlocked)
end

-- ===== tipo 6: item summary =====
--
-- Cada lista vira um mapa itemId -> tupla posicional. A do stash le a quantidade
-- em [2] e as outras em [3] (e' assim que o showItemSummaryList/Grid le).
local function itemSummaryMap(entries, countIndex)
    local map = {}

    for _, entry in ipairs(entries or {}) do
        if countIndex == 2 then
            map[entry.itemId] = { entry.itemId, entry.amount }
        else
            map[entry.itemId] = { entry.itemId, entry.tier, entry.amount }
        end
    end

    return map
end

function g_game.onUpdateCyclopediaCharacterItemSummary(data)
    signalcall(g_game.onCyclopediaItemSummary,
        itemSummaryMap(data.inventory, 3),
        itemSummaryMap(data.store, 3),
        itemSummaryMap(data.stash, 2),
        itemSummaryMap(data.depot, 3),
        itemSummaryMap(data.inbox, 3))
end

-- ===== tipo 7: appearances =====
--
-- Listas posicionais: outfit [1] looktype [2] nome [3] addons [4] tipo;
-- montaria e familiar [1] id [2] nome [3] tipo. As cores vem numa tabela de uma
-- linha so' (o modulo le sempre o indice 1).
function g_game.onParseCyclopediaCharacterAppearances(currentOutfit, outfits, mounts, familiars)
    local outfitList = {}

    for _, outfit in ipairs(outfits or {}) do
        table.insert(outfitList, { outfit.lookType, outfit.name, outfit.addons, outfit.type })
    end

    local mountList = {}

    for _, mount in ipairs(mounts or {}) do
        table.insert(mountList, { mount.mountId, mount.name, mount.type })
    end

    local familiarList = {}

    for _, familiar in ipairs(familiars or {}) do
        table.insert(familiarList, { familiar.lookType, familiar.name, familiar.type })
    end

    local outfitColors = { { currentOutfit.lookHead, currentOutfit.lookBody, currentOutfit.lookLegs, currentOutfit.lookFeet } }
    local mountColors = { { currentOutfit.lookMountHead, currentOutfit.lookMountBody, currentOutfit.lookMountLegs, currentOutfit.lookMountFeet } }

    signalcall(g_game.onCyclopediaAppearances, outfitList, outfitColors, mountList, mountColors, familiarList)
end

-- ===== tipo 11: titulos =====

function g_game.onParseCyclopediaCharacterTitles(currentTitle, titles)
    signalcall(g_game.onCyclopediaTitles, currentTitle, titles or {})
end

-- ===== tipo 13: offence stats =====
--
-- ARMADILHA: o nosso parse le o critico na ordem (total, "equipament", "flat"),
-- mas o Canary manda (total, BASE, EQUIPAMENTO). Os nomes dos dois campos do meio
-- estao trocados no C++ -- aqui eles voltam para o lugar certo.
function g_game.onCyclopediaCharacterOffenceStats(data)
    local skills = {
        [1] = {
            skillPercent = pct(data.lifeLeechTotal),
            fromEquipment = pct(data.lifeLeechEquipament),
            fromImbuement = pct(data.lifeLeechImbuement),
            fromSkillWheel = pct(data.lifeLeechWheel),
            fromEvent = pct(data.lifeLeechEventBonus)
        },
        [2] = {
            skillPercent = pct(data.manaLeechTotal),
            fromEquipment = pct(data.manaLeechEquipament),
            fromImbuement = pct(data.manaLeechImbuement),
            fromSkillWheel = pct(data.manaLeechWheel),
            fromEvent = pct(data.manaLeechEventBonus)
        },
        [3] = {
            skillPercent = pct(data.critChanceTotal),
            fromFlatBonus = pct(data.critChanceEquipament),
            fromEquipment = pct(data.critChanceFlat),
            fromImbuement = pct(data.critChanceImbuement),
            fromSkillWheel = pct(data.critChanceWheel),
            fromConcoction = pct(data.critChanceConcoction)
        },
        [4] = {
            skillPercent = pct(data.critDamageTotal),
            fromFlatBonus = pct(data.critDamageEquipament),
            fromEquipment = pct(data.critDamageFlat),
            fromImbuement = pct(data.critDamageImbuement),
            fromSkillWheel = pct(data.critDamageWheel),
            fromConcoction = pct(data.critDamageConcoction)
        }
    }

    -- Os ids de skill sao os do CipbiaSkills_t (1 magic, 6 shield, 7 distance,
    -- 8 sword, 9 club, 10 axe, 11 fist, 13 fishing) e a UI indexa a tabela de
    -- nomes por eles. Com varinha o Canary manda 0, que nao tem nome -- e o
    -- modulo monta o texto ANTES de decidir se mostra, entao 0 quebraria a aba
    -- inteira num concat com nil. Magic Level e' a skill certa para varinha.
    local WEAPON_SKILL_NAMED = { [1] = true, [6] = true, [7] = true, [8] = true, [9] = true, [10] = true, [11] = true, [13] = true }
    local weaponSkill = WEAPON_SKILL_NAMED[data.weaponSkillType] and data.weaponSkillType or 1

    local weapon = {
        value = data.weaponAttack,
        valueElement = data.weaponElement,
        valueFlat = data.weaponFlatModifier,
        valueEquipment = data.weaponDamage,
        valueFromSkill = data.weaponSkillLevel,
        valueSkill = weaponSkill,
        valueMastery = data.weaponSkillModifier,
        valueConverted = pct(data.weaponElementDamage),
        valueConvertedElement = data.weaponElementType
    }

    -- acuracia por alcance: o modulo indexa pelo proprio alcance
    local accuracy = {}

    for _, entry in ipairs(data.weaponAccuracy or {}) do
        accuracy[entry.range] = pct(entry.chance)
    end

    local bestiary = { bestiaryDamage = {}, powerfulFoeDamage = pct(data.damagePowerfulFoes) }

    for _, target in ipairs(data.damageSpecificTargets or {}) do
        bestiary.bestiaryDamage[target.name] = pct(target.value)
    end

    local critChanceTypes = {
        runeCritical = pct(data.offensiveRuneDamage),
        meleeCritical = pct(data.autoAttackDamage),
        elementMap = entriesToMap(data.damageElements, 'element', 'value')
    }

    local critDamageTypes = {
        runeCritical = pct(data.critDamageOffensiveRunes),
        meleeCritical = pct(data.critDamageAutoAttack),
        elementMap = entriesToMap(data.critDamageElements, 'element', 'value')
    }

    local gains = {
        healthOnHit = data.lifeGainHit,
        manaOnHit = data.manaGainHit,
        healthOnKill = data.lifeGainKill,
        manaOnKill = data.manaGainKill
    }

    -- {skillId -> {first = % da skill, second = valor aplicado}}. Mesma armadilha
    -- do concat: a UI indexa a tabela de nomes pelo id, entao id sem nome fica de fora.
    local function skillBonusMap(entries)
        local map = {}

        for _, entry in ipairs(entries or {}) do
            if WEAPON_SKILL_NAMED[entry.skillId] then
                map[entry.skillId] = { first = pct(entry.valueA), second = entry.valueB }
            end
        end

        return map
    end

    -- o perfect shot chega como lista por alcance (1..7); a UI so' mostra o
    -- primeiro alcance com valor
    local perfectShot = {}

    for range, value in ipairs(data.perfectShotDamage or {}) do
        perfectShot[range] = value
    end

    signalcall(g_game.onCyclopediaOffence,
        skills,
        pct(data.cleavePercent),
        perfectShot,
        data.flatDamage,
        data.flatDamageBase,
        data.flatDamageWheel,
        weapon,
        accuracy,
        bestiary,
        critChanceTypes,
        critDamageTypes,
        gains,
        skillBonusMap(data.extraDamageSkills),
        skillBonusMap(data.extraDamageSpells),
        skillBonusMap(data.extraHealingSpells))
end

-- ===== tipo 14: defence stats =====

function g_game.onCyclopediaCharacterDefenceStats(data)
    local dodge = {
        skillPercent = pct(data.dodgeTotal),
        fromEquipment = pct(data.dodgeBase),
        fromAmplification = pct(data.dodgeBonus),
        fromSkillWheel = pct(data.dodgeWheel),
        fromEvent = 0
    }

    local defence = {
        value = data.defense,
        valueEquipment = data.defenseEquipment,
        valueFromSkill = data.shieldingSkill,
        -- mesmo cuidado do offence: 6 = Shielding e' o que o Canary manda aqui
        valueSkill = data.defenseSkillType ~= 0 and data.defenseSkillType or 6,
        valueMastery = data.defenseWheel
    }

    local mitigation = {
        skillPercent = pct(data.mitigation),
        fromDefense = pct(data.mitigationEquipment),
        fromShielding = pct(data.mitigationShield),
        -- a linha do equipamento e' um MULTIPLICADOR (a UI esconde quando == 100)
        fromEquipment = 100,
        fromSkillWheel = pct(data.mitigationWheel)
    }

    -- resistencias indexadas por elemento+1 (o loop da UI vai de 0 a 11)
    local resistances = {}

    for _, entry in ipairs(data.resistances or {}) do
        resistances[entry.element + 1] = pct(entry.value)
    end

    signalcall(g_game.onCyclopediaDefence,
        dodge,
        data.magicShieldCapacity,
        data.magicShieldCapacityFlat,
        pct(data.magicShieldCapacityPercent),
        data.reflectPhysical,
        data.armor,
        defence,
        mitigation,
        resistances,
        0) -- mantra: o nosso parse le e descarta (so' existe para o Monk)
end

-- ===== tipo 15: misc stats =====
--
-- ARMADILHA de nome: no nosso C++ os tres blocos se chamam momentum/dodge/
-- damageReflection, mas o que o Canary manda ali e' momentum (elmo),
-- TRANSCENDENCE (pernas) e AMPLIFICATION (botas) -- so' os nomes estao errados,
-- o layout dos bytes bate.
function g_game.onCyclopediaCharacterMiscStats(data)
    local momentum = {
        skillPercent = pct(data.momentumTotal),
        fromEquipment = pct(data.momentumBase),
        fromAmplification = pct(data.momentumBonus),
        fromSkillWheel = pct(data.momentumWheel),
        fromEvent = 0
    }

    local transcendence = {
        skillPercent = pct(data.dodgeTotal),
        fromEquipment = pct(data.dodgeBase),
        fromAmplification = pct(data.dodgeBonus),
        -- o 4o double do bloco e' uma constante do Canary (0.09), nao um bonus de
        -- evento -- nao mostrar
        fromEvent = 0
    }

    local amplification = {
        skillPercent = pct(data.damageReflectionTotal),
        fromEquipment = pct(data.damageReflectionBase),
        fromEvent = pct(data.damageReflectionBonus)
    }

    local concoctions = {}

    for _, entry in ipairs(data.concoctions or {}) do
        concoctions[entry.id] = entry.duration
    end

    local foods = {}

    for _, entry in ipairs(data.activeFoods or {}) do
        foods[entry.id] = entry.duration
    end

    signalcall(g_game.onCyclopediaMisc,
        momentum,
        transcendence,
        amplification,
        data.haveBlesses,
        data.totalBlesses,
        concoctions,
        foods)
end
