-- Arcos de vida/mana do HUD, nas proporcoes medidas do cliente oficial
-- (receita em tools/healthcircle/make_arcs.py). Ressuscitado do modulo
-- pre-troca-de-modulos (c15da03e^) e adaptado ao Options do RubinOT: o estado
-- NAO mora mais em g_settings proprio — quem manda e' o client_settings, via
-- pontes do rubinot_compat:
--
--   mapPanel:setShowArcs(v)        -> setShowArcs          (Show Arcs)
--   g_map.setArcDistance(frac)     -> setArcDistance       (Distance %)
--   g_map.setArcOpacity(frac)      -> setArcOpacity        (Opacity %)
--   g_map.setArcStyle(0|1|2)       -> setArcStyle          (Small/Default/Large)
--   mapPanel:setHarmonyLeftDraw(v) -> setHarmonyLeftDraw   (At Health/Mana Arc)
--
-- O GameOptions:loadSettings() reaplica tudo no boot, entao os defaults daqui
-- so valem ate o client_settings acordar.

-- Tamanho do arco NA TELA e tamanho da ARTE (recortes de setImageClip sao em
-- pixels da imagem; os dois divergem porque o arco escala com o mapa).
imageSizeBroad = 0
imageSizeThin = 0
arcImageBroad = 0
arcImageThin = 0

-- Proporcoes: altura do arco em fracao da altura do mapa (opcao Small/Default/
-- Large; 0.35 e' o medido no oficial) e distancia da ponta ao centro (Distance).
ARC_HEIGHT_PCTS = { 0.28, 0.35, 0.44 } -- Small, Default, Large
-- defaults = os do dataset do client_settings (ligado, Small, 10%, 100%);
-- valem so ate o GameOptions:loadSettings() reaplicar no boot
arcHeightPct = ARC_HEIGHT_PCTS[1]
arcTipPct = 0.10

-- O oficial centra o circulo no personagem, nao no meio da janela (-8,-14 px
-- no tile de 32: deslocamento da criatura + verticalOffset do HUD).
ARC_OFFSET_X_TILES = -0.25
ARC_OFFSET_Y_TILES = -0.4375

mapPanel = modules.game_interface.getMapPanel()

function currentViewMode()
    return modules.game_interface.currentViewMode
end

healthCircle = nil
manaCircle = nil
manaShieldCircle = nil
manaShieldCircleFront = nil
expCircle = nil
skillCircle = nil

healthCircleFront = nil
manaCircleFront = nil
expCircleFront = nil
skillCircleFront = nil

manaShieldImageSizeBroad = 0
manaShieldImageSizeThin = 0
manaShieldCircleOffsetX = 0
manaShieldCircleOffsetY = 0

-- Capsula de icones de condicao ao lado do arco de vida (como no oficial).
-- O estado vem do rubinot_compat (HudConditionsState): o ConditionsHUD do
-- client_settings chama player:addHUDCondition/removeHUDCondition, o compat
-- guarda e avisa via onChange; a arte/ordem/visibilidade por condicao saem do
-- proprio ConditionsHUD (m_settings) na hora de desenhar.
conditionsCapsule = nil
CONDITION_ICON_SIZE = 18
CONDITION_ICON_SPACING = 3
CAPSULE_PADDING_V = 6
CAPSULE_GAP = 6
capsuleRightX = 0
capsuleCenterY = 0

isHealthCircle = true
isManaCircle = true
harmonyLeft = true
opacityCircle = 1.0

-- extras nossos (sem opcao no RubinOT; ficam dormentes, liga por terminal)
isExpCircle = false
isSkillCircle = false
skillTypes = {}

-- Cores da vida: verde de vida cheia medido no arco do oficial (#009000 sobre
-- 75% de alfa); os degraus sao a paleta das barras oficiais.
HEALTH_COLORS = {
    { 95, '#009000' },
    { 60, '#527803' },
    { 30, '#977307' },
    { 10, '#902424' },
    { 4,  '#900000' },
    { -1, '#480000' }
}

local function healthColor(percent)
    for _, step in ipairs(HEALTH_COLORS) do
        if percent > step[1] then
            return step[2]
        end
    end
    return HEALTH_COLORS[#HEALTH_COLORS][2]
end

function init()
    g_ui.importStyle("game_healthcircle.otui")
    healthCircle = g_ui.createWidget('HealthCircle', mapPanel)
    manaCircle = g_ui.createWidget('ManaCircle', mapPanel)
    manaShieldCircle = g_ui.createWidget('ManaShieldCircle', mapPanel)
    expCircle = g_ui.createWidget('ExpCircle', mapPanel)
    skillCircle = g_ui.createWidget('SkillCircle', mapPanel)

    conditionsCapsule = g_ui.createWidget('ConditionsCapsule', mapPanel)
    conditionsCapsule:setWidth(CONDITION_ICON_SIZE + 6)
    conditionsCapsule:setVisible(false)
    if HudConditionsState then
        HudConditionsState.onChange = updateHudConditions
    end

    healthCircleFront = g_ui.createWidget('HealthCircleFront', mapPanel)
    manaCircleFront = g_ui.createWidget('ManaCircleFront', mapPanel)
    manaShieldCircleFront = g_ui.createWidget('ManaShieldCircleFront', mapPanel)
    expCircleFront = g_ui.createWidget('ExpCircleFront', mapPanel)
    skillCircleFront = g_ui.createWidget('SkillCircleFront', mapPanel)

    -- tamanho natural da arte (o widget nasce do tamanho da imagem)
    arcImageBroad = healthCircle:getHeight()
    arcImageThin = healthCircle:getWidth()
    imageSizeBroad = arcImageBroad
    imageSizeThin = arcImageThin
    manaShieldImageSizeBroad = arcImageBroad
    manaShieldImageSizeThin = arcImageThin
    manaShieldCircle:setVisible(false)
    manaShieldCircleFront:setVisible(false)

    -- @ MONK
    initMonkWidgets()
    -- @
    whenMapResizeChange()
    initOnHpAndMpChange()
    initOnGeometryChange()
    initOnLoginChange()

    setArcVisibility()
    setCircleOpacity(opacityCircle)

    expCircle:setVisible(false)
    expCircleFront:setVisible(false)
    skillCircle:setVisible(false)
    skillCircleFront:setVisible(false)
end

function terminate()
    if HudConditionsState then
        HudConditionsState.onChange = nil
    end
    conditionsCapsule:destroy()
    conditionsCapsule = nil

    healthCircle:destroy()
    healthCircle = nil
    manaCircle:destroy()
    manaCircle = nil
    manaShieldCircle:destroy()
    manaShieldCircle = nil
    expCircle:destroy()
    expCircle = nil
    skillCircle:destroy()
    skillCircle = nil

    healthCircleFront:destroy()
    healthCircleFront = nil
    manaCircleFront:destroy()
    manaCircleFront = nil
    manaShieldCircleFront:destroy()
    manaShieldCircleFront = nil
    expCircleFront:destroy()
    expCircleFront = nil
    skillCircleFront:destroy()
    skillCircleFront = nil
    -- @ Destroy MONK
    terminateMonkWidgets()
    -- @
    terminateOnHpAndMpChange()
    terminateOnGeometryChange()
    terminateOnLoginChange()
end

-------------------------------------------------
-- Scripts----------------------------------------
-------------------------------------------------

function initOnHpAndMpChange()
    connect(LocalPlayer, {
        onHealthChange = whenHealthChange,
        onManaChange = whenManaChange,
        onManaShieldChange = whenManaShieldChange,
        onHarmonyChange = whenMonkHarmonyChange,
        onSereneChange = whenMonkSereneChange,
        onVocationChange = whenVocationChange
    })
end

function terminateOnHpAndMpChange()
    disconnect(LocalPlayer, {
        onHealthChange = whenHealthChange,
        onManaChange = whenManaChange,
        onManaShieldChange = whenManaShieldChange,
        onHarmonyChange = whenMonkHarmonyChange,
        onSereneChange = whenMonkSereneChange,
        onVocationChange = whenVocationChange
    })
end

function initOnGeometryChange()
    connect(mapPanel, {
        onGeometryChange = whenMapResizeChange
    })
end

function terminateOnGeometryChange()
    disconnect(mapPanel, {
        onGeometryChange = whenMapResizeChange
    })
end

function initOnLoginChange()
    connect(g_game, {
        onGameStart = whenGameStart,
        onGameEnd = whenGameEnd
    })
end

function terminateOnLoginChange()
    disconnect(g_game, {
        onGameStart = whenGameStart,
        onGameEnd = whenGameEnd
    })
end

function whenGameStart()
    -- o outfit/vocacao chegam depois do onGameStart; o modo monge se resolve
    -- no primeiro onVocationChange, aqui basta reposicionar
    whenMapResizeChange()
end

-- O modo monge VIVE A SESSAO DO CLIENT, nao a do personagem: `isMonkMode` e'
-- variavel de modulo. E ele so era resolvido no onVocationChange, que e' evento
-- de MUDANCA — entrar com um personagem sem vocacao nao dispara nada (o
-- LocalPlayer nasce em 0 e o servidor manda 0, valor igual). Resultado: quem
-- jogava de Monk, deslogava e entrava com outro char, herdava a barra de Monk
-- num personagem None.
--
-- Desligar aqui, no fim do jogo, resolve os dois lados: entrar como Monk
-- continua acendendo pelo onVocationChange (0 -> 5 e' mudanca de verdade), e
-- entrar como qualquer outra coisa comeca limpo.
function whenGameEnd()
    if isMonkMode then
        switchToMonkMode(false)
    end

    -- o ConditionsHUD so limpa os estados (mascara) no logout; skull/emblem
    -- ficariam presos na capsula ate o proximo login sem esta limpeza
    if HudConditionsState then
        HudConditionsState.actives = {}
    end
    updateHudConditions()
end

-- Reconstroi a capsula a partir do estado do compat, na ordem (e com a arte
-- atual) do ConditionsHUD — a mesma que o jogador arruma na aba HUD do Options.
function updateHudConditions()
    if not conditionsCapsule then
        return
    end

    conditionsCapsule:destroyChildren()

    local count = 0
    local conditionsHud = m_settings and m_settings.ConditionsHUD

    if g_game.isOnline() and HudConditionsState and conditionsHud and (isHealthCircle or isManaCircle) then
        for _, condition in ipairs(conditionsHud.specialConditionsOrder or {}) do
            if condition and HudConditionsState.actives[condition:getId()] then
                local icon = g_ui.createWidget('ConditionHudIcon', conditionsCapsule)
                icon:setImageSource(condition:getPath())
                count = count + 1
            end
        end
    end

    if count == 0 then
        conditionsCapsule:setVisible(false)
        return
    end

    local height = CAPSULE_PADDING_V * 2 + count * CONDITION_ICON_SIZE + (count - 1) * CONDITION_ICON_SPACING
    conditionsCapsule:setHeight(height)
    conditionsCapsule:setX(capsuleRightX - conditionsCapsule:getWidth())
    conditionsCapsule:setY(capsuleCenterY - math.floor(height / 2))
    conditionsCapsule:setVisible(true)
end

function whenVocationChange()
    if isHealthCircle then
        checkMonkVocation()
    end
end

function whenHealthChange()
    if g_game.isOnline() then
        -- @ MONK
        if isMonkMode then
            whenMonkHealthChange()
            return
        end
        -- @
        local player = g_game.getLocalPlayer()
        local healthPercent = math.floor(player:getHealth() / player:getMaxHealth() * 100)

        local yhppc = math.floor(imageSizeBroad * (1 - (healthPercent / 100)))
        local restYhppc = imageSizeBroad - yhppc
        local imgY = math.floor(arcImageBroad * (1 - (healthPercent / 100)))

        healthCircleFront:setY(healthCircle:getY() + yhppc)
        healthCircleFront:setHeight(restYhppc)
        healthCircleFront:setImageClip({
            x = 0,
            y = imgY,
            width = arcImageThin,
            height = arcImageBroad - imgY
        })

        healthCircle:setHeight(yhppc)
        healthCircle:setImageClip({
            x = 0,
            y = 0,
            width = arcImageThin,
            height = imgY
        })

        healthCircleFront:setImageColor(healthColor(healthPercent))
    end
end

local defaultManaCircleEmpty = '/data/images/game/healthcircle/right_empty'
local defaultManaCircleFull = '/data/images/game/healthcircle/right_full'
local defaultManaWithManaShieldCircleEmpty = '/data/images/game/healthcircle/right_tiny_empty'
local defaultManaWithManaShieldCircleFull = '/data/images/game/healthcircle/right_tiny_full'
local manaShieldManaCircleEmpty = '/data/images/game/healthcircle/right_extra_empty'
local manaShieldManaCircleFull = '/data/images/game/healthcircle/right_extra_full'

-- Troca a arte SO quando ela realmente muda, preservando o tamanho do widget:
-- setImageSource auto-redimensiona para o tamanho natural da imagem quando o
-- rect esta invalido (uiwidgetimage.cpp), e o arco vazio fica com height 0
-- quando a barra esta cheia — a re-aplicacao redundante do mesmo source
-- ressuscitava o arco em tamanho natural (486px), gigante e fora de escala.
local function setCircleImage(widget, source)
    if not widget or widget.arcImageSource == source then
        return
    end
    widget.arcImageSource = source
    local w, h = widget:getWidth(), widget:getHeight()
    widget:setImageSource(source)
    widget:setWidth(w)
    widget:setHeight(h)
end

local function resetManaCircleImages()
    setCircleImage(manaCircle, defaultManaCircleEmpty)
    setCircleImage(manaCircleFront, defaultManaCircleFull)
end

local function updateManaShieldDisplay()
    if not manaShieldCircle or not manaShieldCircleFront or not manaCircle or not manaCircleFront then
        return
    end

    if not g_game.isOnline() or not isManaCircle then
        manaShieldCircle:setVisible(false)
        manaShieldCircleFront:setVisible(false)
        resetManaCircleImages()
        return
    end

    local player = g_game.getLocalPlayer()
    if not player then
        return
    end

    local maxShield = player:getMaxManaShield()
    local remainingShield = player:getManaShield()

    if remainingShield <= 0 then
        manaShieldCircle:setVisible(false)
        manaShieldCircleFront:setVisible(false)
        resetManaCircleImages()
        return
    end

    if maxShield <= 0 then
        maxShield = remainingShield
    end

    setCircleImage(manaCircle, defaultManaWithManaShieldCircleEmpty)
    setCircleImage(manaCircleFront, defaultManaWithManaShieldCircleFull)
    setCircleImage(manaShieldCircle, manaShieldManaCircleEmpty)
    setCircleImage(manaShieldCircleFront, manaShieldManaCircleFull)
    manaShieldCircle:setVisible(true)
    manaShieldCircleFront:setVisible(true)

    local clampedShield = math.max(math.min(remainingShield, maxShield), 0)
    local shieldPercent = clampedShield / maxShield

    local emptyPixels = math.floor(manaShieldImageSizeBroad * (1 - shieldPercent))
    if emptyPixels < 0 then
        emptyPixels = 0
    end
    if emptyPixels > manaShieldImageSizeBroad then
        emptyPixels = manaShieldImageSizeBroad
    end

    local filledPixels = manaShieldImageSizeBroad - emptyPixels
    local imgY = math.floor(arcImageBroad * (1 - shieldPercent))

    manaShieldCircleFront:setY(manaShieldCircle:getY() + emptyPixels)
    manaShieldCircleFront:setHeight(filledPixels)
    manaShieldCircleFront:setImageClip({
        x = 0,
        y = imgY,
        width = arcImageThin,
        height = arcImageBroad - imgY
    })

    manaShieldCircle:setHeight(emptyPixels)
    manaShieldCircle:setImageClip({
        x = 0,
        y = 0,
        width = arcImageThin,
        height = imgY
    })
end

function whenManaShieldChange()
    updateManaShieldDisplay()
end

function whenManaChange()
    if g_game.isOnline() then
        local player = g_game.getLocalPlayer()
        local maxMana = player:getMaxMana()
        if maxMana <= 0 then
            manaCircle:setVisible(false)
            manaCircleFront:setVisible(false)
            if manaShieldCircle and manaShieldCircleFront then
                manaShieldCircle:setVisible(false)
                manaShieldCircleFront:setVisible(false)
            end
            resetManaCircleImages()
            return
        elseif isManaCircle then
            manaCircle:setVisible(true)
            manaCircleFront:setVisible(true)
        end

        updateManaShieldDisplay()

        local manaPercent = math.floor(maxMana - (maxMana - player:getMana())) * 100 / maxMana

        local ymppc = math.floor(imageSizeBroad * (1 - (manaPercent / 100)))
        local restYmppc = imageSizeBroad - ymppc
        local imgY = math.floor(arcImageBroad * (1 - (manaPercent / 100)))
        if restYmppc <= 0 then
            manaCircleFront:setVisible(false)
        else
            manaCircleFront:setVisible(isManaCircle)

            if isManaCircle then
                manaCircleFront:setY(manaCircle:getY() + ymppc)
                manaCircleFront:setHeight(restYmppc)
                manaCircleFront:setImageClip({
                    x = 0,
                    y = imgY,
                    width = arcImageThin,
                    height = arcImageBroad - imgY
                })
            end
        end

        manaCircle:setHeight(ymppc)
        manaCircle:setImageClip({
            x = 0,
            y = 0,
            width = arcImageThin,
            height = imgY
        })
    end
end

function whenMapResizeChange()
    if g_game.isOnline() then
        -- Como no cliente oficial, o arco acompanha o tamanho do mapa: a altura
        -- e' arcHeightPct da janela (Small/Default/Large) e a ponta comeca a
        -- arcTipPct dessa altura do centro (slider Distance).
        local arcHeight = math.floor(mapPanel:getHeight() * arcHeightPct)
        local arcWidth = math.floor(arcHeight * arcImageThin / arcImageBroad)
        local tipDistance = math.floor(mapPanel:getHeight() * arcTipPct)

        imageSizeBroad = arcHeight
        imageSizeThin = arcWidth
        manaShieldImageSizeBroad = arcHeight
        manaShieldImageSizeThin = arcWidth

        for _, widget in ipairs({ healthCircle, healthCircleFront, manaCircle, manaCircleFront,
            manaShieldCircle, manaShieldCircleFront }) do
            widget:setWidth(arcWidth)
            widget:setHeight(arcHeight)
        end
        for _, widget in ipairs({ expCircle, expCircleFront, skillCircle, skillCircleFront }) do
            widget:setWidth(arcHeight)
            widget:setHeight(arcWidth)
        end

        local dimension = mapPanel:getVisibleDimension()
        local tileWidth = mapPanel:getWidth() / ((dimension and dimension.width) or 15)
        local tileHeight = mapPanel:getHeight() / ((dimension and dimension.height) or 11)

        local originX = currentViewMode() == 2 and 0 or mapPanel:getX()
        local originY = currentViewMode() == 2 and 0 or mapPanel:getY()
        local centerX = originX + math.floor(mapPanel:getWidth() / 2 + tileWidth * ARC_OFFSET_X_TILES)
        local centerY = originY + math.floor(mapPanel:getHeight() / 2 + tileHeight * ARC_OFFSET_Y_TILES)
        local arcY = centerY - math.floor(arcHeight / 2)

        healthCircle:setX(centerX - tipDistance - arcWidth)
        healthCircleFront:setX(healthCircle:getX())
        manaCircle:setX(centerX + tipDistance)
        manaCircleFront:setX(manaCircle:getX())

        healthCircle:setY(arcY)
        manaCircle:setY(arcY)

        if manaShieldCircle and manaShieldCircleFront then
            manaShieldCircle:setX(manaCircle:getX() + manaShieldCircleOffsetX)
            manaShieldCircleFront:setX(manaShieldCircle:getX())
            manaShieldCircle:setY(arcY + manaShieldCircleOffsetY)
            manaShieldCircleFront:setY(manaShieldCircle:getY())
        end

        -- capsula de condicoes: fora do arco de vida, centrada na vertical
        capsuleRightX = healthCircle:getX() - CAPSULE_GAP
        capsuleCenterY = centerY
        updateHudConditions()

        whenHealthChange()
        whenManaChange()
        -- @ MONK
        positionMonkWidgets()
        -- @
    end

    updateManaShieldDisplay()
end

-------------------------------------------------
-- Controles internos-----------------------------
-------------------------------------------------

function setArcVisibility()
    if isHealthCircle then
        -- @ MONK
        checkMonkVocation()
        if isMonkMode then
            healthCircle:setVisible(false)
            healthCircleFront:setVisible(false)
            setMonkWidgetsVisible(true)
        else
            healthCircle:setVisible(true)
            healthCircleFront:setVisible(true)
        end
        -- @
    else
        healthCircle:setVisible(false)
        healthCircleFront:setVisible(false)
        -- @ MONK
        setMonkWidgetsVisible(false)
        -- @
    end

    if isManaCircle then
        manaCircle:setVisible(true)
        manaCircleFront:setVisible(true)
    else
        manaCircle:setVisible(false)
        manaCircleFront:setVisible(false)
    end

    if not isHealthCircle and not isManaCircle then
        if manaShieldCircle and manaShieldCircleFront then
            manaShieldCircle:setVisible(false)
            manaShieldCircleFront:setVisible(false)
        end
        resetManaCircleImages()
    end

    whenMapResizeChange()
    updateManaShieldDisplay()
end

function setCircleOpacity(value)
    -- A parte vazia usa o MESMO alfa do widget porque a diferenca ja esta na
    -- arte — moldura preta opaca e miolo a 40%, que da o escurecimento de ~30%
    -- do chao que o oficial faz.
    for _, widget in ipairs({ healthCircle, healthCircleFront, manaCircle, manaCircleFront,
        manaShieldCircle, manaShieldCircleFront, expCircle, expCircleFront,
        skillCircle, skillCircleFront, conditionsCapsule }) do
        if widget then
            widget:setOpacity(value)
        end
    end
    -- @ MONK
    setMonkCircleOpacity(value)
    -- @
    opacityCircle = value
end

-------------------------------------------------
-- API para o Options (via rubinot_compat)--------
-------------------------------------------------

-- Show Arcs: no RubinOT e' um toggle so para os dois arcos
function setShowArcs(value)
    value = toboolean(value)
    isHealthCircle = value
    isManaCircle = value
    setArcVisibility()
end

-- Distance: fracao da altura do mapa ate a ponta do arco (0.15 = default)
function setArcDistance(fraction)
    if type(fraction) ~= 'number' then
        return
    end
    arcTipPct = fraction
    whenMapResizeChange()
end

-- Opacity: 0..1
function setArcOpacity(fraction)
    if type(fraction) ~= 'number' then
        return
    end
    setCircleOpacity(fraction)
end

-- Small/Default/Large (indice 0..2). O 0.35 do Default e' o medido no cliente
-- oficial; Small/Large sao proporcoes escolhidas por nos (o client do RubinOT
-- nao roda para medir — anti-cheat).
function setArcStyle(style)
    arcHeightPct = ARC_HEIGHT_PCTS[(tonumber(style) or 1) + 1] or ARC_HEIGHT_PCTS[2]
    whenMapResizeChange()
end

-- Lado da barra de harmonia do monge (At Health Arc / At Mana Arc)
function setHarmonyLeftDraw(value)
    harmonyLeft = toboolean(value)
    -- @ MONK
    positionMonkWidgets()
    -- @
end
