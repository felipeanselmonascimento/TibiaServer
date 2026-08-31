-- Echo Raids (Summer Update 2026): indicador "Echo Warden derrotado" no bestiario.
--
-- O servidor (data-otservbr-global/scripts/systems/echo_raids.lua) manda pelo
-- extended opcode 119 as racas cuja primeira morte de Echo Warden ja rendeu Charm
-- Points: "list|raceId:pontos,raceId:pontos" no login e "add|raceId:pontos" na hora.
--
-- Layout copiado do QML do client oficial (unidade do MonsterDialog, qv4dump):
--   * quadrinho da grade: indicator_soulcore no canto SUPERIOR ESQUERDO da imagem
--     (margins 1) e indicator_charmpoints no canto SUPERIOR DIREITO (margins 1),
--     visible: modelData.isLeaderKilled;
--   * painel do monstro: charm no canto superior direito do sprite (right:
--     monsterSprite.right, top: captionHeight).
--   Tooltip (client.en.qm, monsters_leader_killed_tooltip): "You received %1 Charm
--   Points for defeating an Echo Warden of this creature type for the first time."
--
-- A aba do bestiario e' o bytecode do RubinOT (classes/bestiary.lua), entao o
-- indicador e' um overlay: nos mesmos eventos que ela usa para montar a grade
-- (g_game.onParseBestiaryOverview) e o painel (g_game.onUpdateBestiaryMonsterData)
-- achamos os widgets e penduramos o nosso. Nome/brilho do Warden em jogo ficam no
-- gamelib/creature.lua.

EchoRaids = EchoRaids or {
    OPCODE = 119,
    ICON_ID = "echoWardenIcon",
    IMAGE = "/images/game/cyclopedia/icons/indicator_charmpoints",
    wardens = {} -- raceId -> pontos (true quando o servidor nao sabe o numero)
}

local function parseEntry(entry)
    local id, points = entry:match("^(%d+):?(%d*)$")

    if not id then
        return
    end

    EchoRaids.wardens[tonumber(id)] = tonumber(points) or true
end

local function tooltipFor(raceId)
    local points = EchoRaids.wardens[raceId]

    if points == 1 then
        return tr("You received 1 Charm Point for defeating an Echo Warden of this creature type for the first time.")
    elseif type(points) == "number" then
        return tr("You received %d Charm Points for defeating an Echo Warden of this creature type for the first time.", points)
    end

    return tr("You have already defeated an Echo Warden of this creature type.")
end

-- cria (ou reaproveita) o triangulo no canto superior direito de `anchorTo`
local function placeIcon(parent, anchorTo, raceId, margin)
    local icon = parent:getChildById(EchoRaids.ICON_ID)

    if not icon then
        icon = g_ui.createWidget("UIWidget", parent)
        icon:setId(EchoRaids.ICON_ID)
        icon:setSize({ width = 20, height = 20 })
        icon:setImageSource(EchoRaids.IMAGE)
        icon:setPhantom(false)
        icon:addAnchor(AnchorTop, anchorTo:getId(), AnchorTop)
        icon:addAnchor(AnchorRight, anchorTo:getId(), AnchorRight)
        icon:setMarginTop(margin)
        icon:setMarginRight(margin)
    end

    icon:setTooltip(tooltipFor(raceId))
    icon:setVisible(EchoRaids.wardens[raceId] ~= nil)
    icon:raise()
end

local function currentList()
    -- VisibleCyclopediaPanel e' global do modulo sandboxed da cyclopedia; daqui
    -- so' a arvore de widgets enxerga (uma vista por vez tem esse id)
    return g_ui.getRootWidget():recursiveGetChildById("listOfMonsters")
end

-- grade de uma classe: um quadrinho por raca, na ordem do `data` do evento
function EchoRaids.refreshGrid()
    local data = EchoRaids.lastOverview
    local list = currentList()
    local itemsPanel = list and list:getChildById("itemsPanel")

    if not data or not itemsPanel then
        return
    end

    local children = itemsPanel:getChildren()

    for i, entry in ipairs(data) do
        local cell = children[i]
        local button = cell and cell:recursiveGetChildById("monsterButton")

        if button then
            placeIcon(button:getParent(), button, entry.id, 1)
        end
    end
end

-- painel de um monstro: canto superior direito do sprite grande
function EchoRaids.refreshMonster()
    local raceId = EchoRaids.lastRaceId
    local list = currentList()
    local sprite = list and list:getChildById("monster")

    if not raceId or not sprite or sprite:getWidth() < 64 then
        return
    end

    placeIcon(sprite:getParent(), sprite, raceId, 0)
end

function EchoRaids.onOpcode(protocol, opcode, buffer)
    local event, payload = buffer:match("^([^|]*)|?(.*)$")

    if event == "list" then
        EchoRaids.wardens = {}

        for entry in tostring(payload):gmatch("[^,]+") do
            parseEntry(entry)
        end
    elseif event == "add" then
        parseEntry(payload)
    end

    EchoRaids.refreshGrid()
    EchoRaids.refreshMonster()
end

function EchoRaids.onBestiaryOverview(raceName, data)
    EchoRaids.lastOverview = data
    EchoRaids.lastRaceId = nil
    -- a aba monta a grade neste mesmo evento; o overlay entra um tick depois
    scheduleEvent(EchoRaids.refreshGrid, 0)
end

function EchoRaids.onBestiaryMonsterData(data)
    if not data or not data.id then
        return
    end

    EchoRaids.lastRaceId = data.id
    EchoRaids.lastOverview = nil
    scheduleEvent(EchoRaids.refreshMonster, 0)
end

function EchoRaids.onGameEnd()
    EchoRaids.wardens = {}
    EchoRaids.lastRaceId = nil
    EchoRaids.lastOverview = nil
end

function EchoRaids.init()
    ProtocolGame.registerExtendedOpcode(EchoRaids.OPCODE, EchoRaids.onOpcode)
    connect(g_game, {
        onParseBestiaryOverview = EchoRaids.onBestiaryOverview,
        onUpdateBestiaryMonsterData = EchoRaids.onBestiaryMonsterData,
        onGameEnd = EchoRaids.onGameEnd
    })
end

function EchoRaids.terminate()
    ProtocolGame.unregisterExtendedOpcode(EchoRaids.OPCODE)
    disconnect(g_game, {
        onParseBestiaryOverview = EchoRaids.onBestiaryOverview,
        onUpdateBestiaryMonsterData = EchoRaids.onBestiaryMonsterData,
        onGameEnd = EchoRaids.onGameEnd
    })
end
