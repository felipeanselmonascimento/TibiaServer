-- Banner de aviso portado do RubinOT (T_InfoBanner do rubinot_dx.exe):
-- pergaminho que desenrola sob o topbar com medalhao a esquerda. Textos, icones e
-- cores vieram do cluster de strings do binario (142b636a0..142b63938); a arte foi
-- extraida do assets.rtc para /images/game/tutorial/ (28 arquivos infobanner).
-- Gatilhos client-side: level up, skill up e magic level. show() fica publico para
-- os casos vindos do servidor (quest, achievement, bestiary...) quando existirem.

local PARCHMENT_W = 289
local PARCHMENT_LEFT = 36 -- offset do pergaminho dentro do painel (icone sobrepoe)
local ROLL_FRAMES = 8
local UNROLL_MS = 400
local ROLLUP_MS = 300
local HOLD_MS = 4500
local TICK_MS = 16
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
    local w = math.max(1, math.floor(PARCHMENT_W * p))
    local parchment = banner.parchment

    parchment:setImageClip({ x = 0, y = 0, width = w, height = 88 })
    parchment:setImageRect({ x = 0, y = 0, width = w, height = 88 })
    parchment:setWidth(w)

    local roll = banner.roll

    if p > 0 and p < 1 then
        local frame = math.min(ROLL_FRAMES - 1, math.floor(p * ROLL_FRAMES))

        roll:setImageSource("/images/game/tutorial/backdrop-infobanner-anim" .. frame)
        roll:setMarginLeft(PARCHMENT_LEFT + w - 10)
        roll:setVisible(true)
    else
        roll:setVisible(false)
    end
end

local function setTextVisible(visible)
    banner.ornaments:setVisible(visible)
    banner.title:setVisible(visible)
    banner.line1:setVisible(visible)
    banner.line2:setVisible(visible)
end

local processQueue

local function rollUp()
    setTextVisible(false)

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
    banner.title:setText(entry.title or "")
    banner.line1:setText(entry.line1 or "")
    banner.line2:setText(entry.line2 or "")
    banner.line2:setColor(entry.line2color or "#f0f0f0")
    setTextVisible(false)
    setProgress(0)
    banner:setVisible(true)
    banner:raise()

    local start = g_clock.millis()

    local function tick()
        local p = (g_clock.millis() - start) / UNROLL_MS

        if p >= 1 then
            animEvent = nil

            setProgress(1)
            setTextVisible(true)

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
end

processQueue = function()
    if busy or #queue == 0 or not banner then
        return
    end

    display(table.remove(queue, 1))
end

-- API publica: show("levelup", "Level 8", "You gained hit points, mana,", "and capacity.")
function show(icon, title, line1, line2, line2color)
    if not banner then
        return
    end

    table.insert(queue, {
        icon = icon,
        title = title,
        line1 = line1,
        line2 = line2,
        line2color = line2color
    })
    processQueue()
end

function onLevelChange(localPlayer, level, percent, oldLevel)
    if not oldLevel or oldLevel <= 0 or level <= oldLevel then
        return
    end

    show("levelup", "Level " .. level, "You gained hit points, mana,", "and capacity.")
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
        onMagicLevelChange = onMagicLevelChange
    })
    connect(g_game, {
        onGameStart = online,
        onGameEnd = offline
    })

    if g_game.isOnline() then
        online()
    end
end

function terminate()
    disconnect(LocalPlayer, {
        onLevelChange = onLevelChange,
        onSkillChange = onSkillChange,
        onMagicLevelChange = onMagicLevelChange
    })
    disconnect(g_game, {
        onGameStart = online,
        onGameEnd = offline
    })
    stopEvents()

    if banner then
        banner:destroy()

        banner = nil
    end
end
