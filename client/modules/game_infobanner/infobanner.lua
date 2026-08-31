-- Banner de aviso portado do RubinOT (T_InfoBanner do rubinot_dx.exe):
-- pergaminho que desenrola sob o topbar com medalhao a esquerda. Textos, icones e
-- cores vieram do cluster de strings do binario (142b636a0..142b63938); a arte foi
-- extraida do assets.rtc para /images/game/tutorial/ (28 arquivos infobanner).
-- Gatilhos client-side: level up, skill up e magic level. show() fica publico para
-- os casos vindos do servidor (quest, achievement, bestiary...) quando existirem.

-- constantes de animacao do QML oficial: fechado 76, aberto 289, crescimento
-- entre 300 ms e 560 ms da animacao de referencia (570 ms)
local OPENED_W = 289
local CLOSED_W = 76
local UNROLL_DELAY_MS = 300
local UNROLL_MS = 260
local ROLLUP_MS = 260
local HOLD_MS = 4500
local TICK_MS = 16
local ROLL_FRAMES = 8
local HIGHLIGHT_COLOR = "#1f9ffe" -- [color=#1f9ffe] do show() deles

local SKILL_ICONS = {
    [0] = "skill-fist",
    [1] = "skill-club",
    [2] = "skill-sword",
    [3] = "skill-axe",
    [4] = "skill-distance",
    [5] = "skill-shielding",
    [6] = "skill-fishing"
}
local SKILL_NAMES = {
    [0] = "Fist Fighting",
    [1] = "Club Fighting",
    [2] = "Sword Fighting",
    [3] = "Axe Fighting",
    [4] = "Distance Fighting",
    [5] = "Shielding",
    [6] = "Fishing"
}

local banner
local queue = {}
local busy = false
local animEvent
local holdEvent

local function stopEvents()
    if animEvent then
        removeEvent(animEvent)
        animEvent = nil
    end

    if holdEvent then
        removeEvent(holdEvent)
        holdEvent = nil
    end
end

local function setProgress(p)
    local w = math.floor(CLOSED_W + (OPENED_W - CLOSED_W) * p)

    banner.wrapper:setWidth(w)

    local roll = banner.roll

    if p > 0 and p < 1 then
        local frame = math.min(ROLL_FRAMES - 1, math.floor(p * ROLL_FRAMES))

        roll:setImageSource("/images/game/tutorial/backdrop-infobanner-anim" .. frame)
        roll:setMarginLeft(w - 8)
        roll:setVisible(true)
    else
        roll:setVisible(false)
    end
end

local processQueue

local function rollUp()
    local start = g_clock.millis()

    local function tick()
        local p = 1 - (g_clock.millis() - start) / ROLLUP_MS

        if p <= 0 then
            animEvent = nil
            busy = false

            banner:setVisible(false)
            processQueue()

            return
        end

        setProgress(p)

        animEvent = scheduleEvent(tick, TICK_MS)
    end

    tick()
end

local function display(entry)
    busy = true

    banner.icon:setImageSource("/images/game/tutorial/icon-infobanner-" .. entry.icon)
    banner.wrapper.title:setText(entry.title or "")
    banner.wrapper.line1:setText(entry.line1 or "")
    banner.wrapper.line2:setText(entry.line2 or "")
    banner.wrapper.line2:setColor(entry.line2color or "#f7f7f7")

    -- icone da spell desbloqueada, desenhado no miolo do medalhao
    if entry.spellIcon then
        banner.spellIcon:setImageSource(entry.spellIcon.source)
        banner.spellIcon:setImageClip(entry.spellIcon.clip)
        banner.spellIcon:setVisible(true)
    else
        banner.spellIcon:setVisible(false)
    end

    setProgress(0)
    banner:setVisible(true)
    banner:raise()

    -- como no oficial: o pergaminho aparece fechado (76 px atras do medalhao) e so
    -- comeca a desenrolar 300 ms depois
    holdEvent = scheduleEvent(function()
        holdEvent = nil

        local start = g_clock.millis()

        local function tick()
            local p = (g_clock.millis() - start) / UNROLL_MS

            if p >= 1 then
                animEvent = nil

                setProgress(1)

                holdEvent = scheduleEvent(function()
                    holdEvent = nil

                    rollUp()
                end, HOLD_MS)

                return
            end

            setProgress(p)

            animEvent = scheduleEvent(tick, TICK_MS)
        end

        tick()
    end, UNROLL_DELAY_MS)
end

processQueue = function()
    if busy or #queue == 0 or not banner then
        return
    end

    display(table.remove(queue, 1))
end

-- API publica: show("levelup", "Level 8", "You gained hit points, mana,", "and capacity.")
-- Sem banner ainda (evento chegando no meio do login, antes do onGameStart
-- montar a UI) a entrada fica na fila; online() drena quando o banner nascer.
-- spellIcon (opcional) = { source = <sheet>, clip = "<x y w h>" }
function show(icon, title, line1, line2, line2color, spellIcon)
    table.insert(queue, {
        icon = icon,
        title = title,
        line1 = line1,
        line2 = line2,
        line2color = line2color,
        spellIcon = spellIcon
    })
    processQueue()
end

-- Eventos vindos do servidor (extended opcode 118, formato "evento|payload"):
-- "queststarted" (updateStorage do server ao cruzar o startValue de uma quest
-- do catalogo), "questcompleted" (Player.sendQuestCompletedBanner, chamado por
-- quem fecha a missao) e "achievement" (wrapper do addAchievement em
-- data/scripts/lib/achievement_banner.lua) — arte e textos dos banners oficiais.
local SERVER_OPCODE = 118

local function onServerBanner(protocol, opcode, buffer)
    local event, payload = buffer:match("^([^|]*)|?(.*)$")

    if not payload or payload == "" then
        return
    end

    if event == "queststarted" then
        show("quests", tr("Quest started"), tr("You have begun"), "\"" .. payload .. "\".")
    elseif event == "questcompleted" then
        show("quests", tr("Quest completed"), tr("You have finished"), "\"" .. payload .. "\".")
    elseif event == "achievement" then
        show("achievements", tr("New Achievement"), tr("You have earned"), "\"" .. payload .. "\".")
    elseif event == "echowarden" then
        -- Echo Raids: 1a morte de Echo Warden da especie (titulo e linha do binario
        -- do RubinOT: "Echo Warden Killed" / "You have received {} Charm Points.")
        local points = tonumber(payload) or 0
        show("bestiary", tr("Echo Warden Killed"), tr("You have received"),
            points == 1 and tr("1 Charm Point.") or tr("%d Charm Points.", points))
    end
end

-- Magias desbloqueadas ao subir de level (T_InfoBanner do RubinOT: banner "unlock" +
-- auto-inserir no actionbar com a borda dourada — spellHighlight — via getEmptySlots/
-- addSpellToActionBar, que ja existem no game_actionbar portado). O servidor manda a
-- lista de spells da vocacao no BasicData (localPlayer:getSpells()) e o gate por level
-- e' client-side, igual ao deles. toggleLearnSpells = false no servidor, entao magia
-- com needLearn tambem libera pelo level.
local function announceUnlockedSpells(localPlayer, oldLevel, newLevel)
    local unlocked = {}

    for _, spellId in ipairs(localPlayer:getSpells() or {}) do
        local spell = Spells.getSpellByClientId(spellId)

        if spell and spell.words then
            -- level 0 = sem exigencia (Swift Jab/Tiger Clash do Monk) conta
            -- como 1: com o filtro cru, `0 > oldLevel` falha no oldLevel 0 da
            -- escolha de vocacao e as spells de iniciacao nunca eram anunciadas
            -- nem entravam no actionbar — so a Magic Patch (level 1) passava.
            local level = math.max(spell.level or 0, 1)

            if level > oldLevel and level <= newLevel then
                table.insert(unlocked, {
                    id = spellId,
                    name = spell.name or "",
                    level = level,
                    icon = spell.icon
                })
            end
        end
    end

    if #unlocked == 0 then
        return
    end

    table.sort(unlocked, function(a, b)
        if a.level ~= b.level then
            return a.level < b.level
        end

        return a.name < b.name
    end)

    for _, sp in ipairs(unlocked) do
        -- icone da spell no pergaminho (mesma folha/recorte do actionbar)
        local spellIcon
        local iconIndex = sp.icon and SpellIcons[sp.icon] and SpellIcons[sp.icon][1]

        if iconIndex then
            spellIcon = {
                source = SpelllistSettings.Default.iconsFolder,
                clip = Spells.getImageClipNormal(iconIndex, "Default")
            }
        end

        -- textos do cluster do binario deles (142b639c0..142b639f0)
        show("unlock", tr("New Spell Unlocked"), "You have unlocked a new", "spell: " .. sp.name, HIGHLIGHT_COLOR, spellIcon)
    end

    -- joga no actionbar com a borda dourada (opcao "Auto-Insert New Spells")
    local actionbar = modules.game_actionbar

    if not actionbar or not Options.clientOptions or not Options.clientOptions.actionNewSpells then
        return
    end

    local ids = {}

    for _, sp in ipairs(unlocked) do
        table.insert(ids, sp.id)
    end

    for spellId, button in pairs(actionbar.getEmptySlots(ids)) do
        actionbar.addSpellToActionBar(spellId, button:getId())
    end
end

-- Bestiary: o servidor manda 0xD9 na primeira morte e a cada estagio alcancado; a
-- ponte (rubinot_compat_cyclopedia) resolve o estagio e chama aqui. Os dois textos
-- e o titulo sao os do binario deles (cluster 142b637f0..142b63820), onde o par
-- descoberta/progresso e' o mesmo do bosstiary.
function showBestiaryUnlock(raceId, currentLevel)
    local entry = g_things.getMonsterList()[raceId]
    local name = entry and string.capitalize(entry[1] or "") or ""

    if name == "" then
        return
    end

    if (currentLevel or 1) <= 1 then
        show("bestiary", tr("New Bestiary"), "You have discovered", name, HIGHLIGHT_COLOR)
    else
        show("bestiary", tr("Bestiary Progress"), "You have progressed", name, HIGHLIGHT_COLOR)
    end
end

function onLevelChange(localPlayer, level, percent, oldLevel)
    if not oldLevel or oldLevel <= 0 or level <= oldLevel then
        return
    end

    show("levelup", "Level " .. level, "You gained hit points, mana,", "and capacity.")
    announceUnlockedSpells(localPlayer, oldLevel, level)
end

-- Escolha de vocacao no altar da Newhaven: o setVocation do servidor reenvia o
-- BasicData e a lista de spells sai de vazia para a da classe SEM level up —
-- sem este gatilho as magias ja liberadas (level 1 ate o atual) nao ganham
-- banner nem entram no actionbar. O aviso vem da janela de vocacao (o "pick"),
-- porque TODO login tambem dispara onSpellsChange saindo de lista vazia e
-- bannerizar login seria spam; a janela de 10 s cobre a ida do pick ao server
-- e a volta do BasicData.
local expectSpellsUntil = 0

function expectVocationSpells()
    expectSpellsUntil = g_clock.millis() + 10000
end

function onSpellsChange(localPlayer, spells, oldSpells)
    if expectSpellsUntil == 0 or g_clock.millis() > expectSpellsUntil then
        return
    end

    expectSpellsUntil = 0
    -- oldLevel 0: anuncia tudo do level 1 ate o atual (m_spells ja e a lista
    -- nova quando o evento dispara — o parse seta spells antes do callLuaField)
    announceUnlockedSpells(localPlayer, 0, localPlayer:getLevel())
end

function onSkillChange(localPlayer, skillId, level, percent, oldLevel)
    if not SKILL_ICONS[skillId] then
        return
    end

    if not oldLevel or oldLevel <= 0 or level <= oldLevel then
        return
    end

    show(SKILL_ICONS[skillId], tr(SKILL_NAMES[skillId]), "Your skill has advanced to", "level " .. level, HIGHLIGHT_COLOR)
end

function onMagicLevelChange(localPlayer, magicLevel, percent, oldLevel)
    if not oldLevel or oldLevel <= 0 or magicLevel <= oldLevel then
        return
    end

    show("skill-magic", tr("Magic Level"), "Your skill has advanced to", "level " .. magicLevel, HIGHLIGHT_COLOR)
end

function online()
    if banner then
        return
    end

    local rootPanel = modules.game_interface.getRootPanel()

    if not rootPanel then
        return
    end

    banner = g_ui.loadUI("infobanner", rootPanel)

    banner:addAnchor(AnchorHorizontalCenter, "gameMapPanel", AnchorHorizontalCenter)
    banner:addAnchor(AnchorTop, "gameMapPanel", AnchorTop)
    banner:setMarginTop(6)

    -- drena o que o servidor mandou durante o login (ex.: quest da chegada)
    processQueue()
end

function offline()
    stopEvents()

    queue = {}
    busy = false

    if banner then
        banner:setVisible(false)
    end
end

function init()
    connect(LocalPlayer, {
        onLevelChange = onLevelChange,
        onSkillChange = onSkillChange,
        onMagicLevelChange = onMagicLevelChange,
        onSpellsChange = onSpellsChange
    })
    connect(g_game, {
        onGameStart = online,
        onGameEnd = offline
    })

    ProtocolGame.registerExtendedOpcode(SERVER_OPCODE, onServerBanner)

    if g_game.isOnline() then
        online()
    end
end

function terminate()
    disconnect(LocalPlayer, {
        onLevelChange = onLevelChange,
        onSkillChange = onSkillChange,
        onMagicLevelChange = onMagicLevelChange,
        onSpellsChange = onSpellsChange
    })
    disconnect(g_game, {
        onGameStart = online,
        onGameEnd = offline
    })

    ProtocolGame.unregisterExtendedOpcode(SERVER_OPCODE)

    stopEvents()

    if banner then
        banner:destroy()

        banner = nil
    end
end
