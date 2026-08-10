-- UICreatureButtonList -- o motor da battle list / party list do RubinOT.
--
-- La e uma classe C++: o painel varre os espectadores, aplica os filtros, ordena e
-- chama o `createButton` que o modulo pendura nele. Aqui isso e Lua; a API exposta
-- (setFilter/setSortType/setIsParty/getVisibleCreatures) e a mesma que
-- game_battle/BattleClass.lua e game_party_list/partyClass.lua ja chamam.

UICreatureButtonList = extends(UIWidget, 'UICreatureButtonList')

-- de 'showPlayers'/'hidePlayers' para a chave interna
local FILTER_KEYS = {
    players = 'players',
    npcs = 'npcs',
    monsters = 'monsters',
    nonskulled = 'nonSkulled',
    skulls = 'nonSkulled',
    party = 'party',
    ownguilds = 'ownGuilds',
    membersownguild = 'ownGuilds',
    summons = 'summons',
    knights = 'knights',
    paladins = 'paladins',
    druids = 'druids',
    sorcerers = 'sorcerers',
    monks = 'monks',
    offscreen = 'offScreen'
}

local PARTY_SHIELDS = {
    [ShieldWhiteYellow] = true,
    [ShieldWhiteBlue] = true,
    [ShieldBlue] = true,
    [ShieldYellow] = true,
    [ShieldBlueSharedExp] = true,
    [ShieldYellowSharedExp] = true,
    [ShieldBlueNoSharedExpBlink] = true,
    [ShieldYellowNoSharedExpBlink] = true,
    [ShieldBlueNoSharedExp] = true,
    [ShieldYellowNoSharedExp] = true
}

local SORTERS = {
    byAgeAscending = function(a, b) return a.age < b.age end,
    byAgeDescending = function(a, b) return a.age > b.age end,
    byNameAscending = function(a, b) return a.name < b.name end,
    byNameDescending = function(a, b) return a.name > b.name end,
    byDistanceAscending = function(a, b) return a.distance < b.distance end,
    byDistanceDescending = function(a, b) return a.distance > b.distance end,
    byHitpointsAscending = function(a, b) return a.health < b.health end,
    byHitpointsDescending = function(a, b) return a.health > b.health end
}

-- todas as listas vivas; os eventos de criatura sao globais e batem em todas
local lists = {}
local updateEvent = nil
local eventsConnected = false

local function scheduleUpdate()
    if updateEvent then
        return
    end

    updateEvent = scheduleEvent(function()
        updateEvent = nil

        for list in pairs(lists) do
            if list:isDestroyed() then
                lists[list] = nil
            else
                list:refresh()
            end
        end
    end, 100)
end

local function updateCreature(creature)
    for list in pairs(lists) do
        if list:isDestroyed() then
            lists[list] = nil
        else
            local button = list.buttons[creature:getId()]

            if button then
                button:update()
            end
        end
    end
end

local function onCreatureChange(creature)
    updateCreature(creature)
    scheduleUpdate()
end

local function onAttackingCreatureChange()
    for list in pairs(lists) do
        if not list:isDestroyed() then
            list:updateTargets()
        end
    end
end

local function connectEvents()
    if eventsConnected then
        return
    end

    eventsConnected = true

    connect(LocalPlayer, { onPositionChange = scheduleUpdate })
    connect(Creature, {
        onAppear = onCreatureChange,
        onDisappear = onCreatureChange,
        onPositionChange = onCreatureChange,
        onHealthPercentChange = onCreatureChange,
        onManaChange = updateCreature,
        onSkullChange = updateCreature,
        onShieldChange = updateCreature,
        onEmblemChange = updateCreature,
        onOutfitChange = updateCreature
    })
    connect(g_game, {
        onAttackingCreatureChange = onAttackingCreatureChange,
        onFollowingCreatureChange = onAttackingCreatureChange,
        onGameStart = scheduleUpdate,
        onGameEnd = scheduleUpdate
    })
end

function UICreatureButtonList.create()
    local list = UICreatureButtonList.internalCreate()

    list.buttons = {}
    list.pool = {}
    list.order = {}
    list.ages = {}
    list.lastAge = 0
    list.isParty = false
    list.sortType = 'byAgeAscending'
    list.hidden = { offScreen = true }

    return list
end

function UICreatureButtonList:onSetup()
    lists[self] = true

    connectEvents()
    scheduleUpdate()
end

function UICreatureButtonList:onDestroy()
    lists[self] = nil
end

-- ao reabrir a janela a lista precisa se reconciliar (enquanto escondida ela so
-- mantem a ordem, sem mexer nos botoes)
function UICreatureButtonList:onVisibilityChange()
    scheduleUpdate()
end

-- ===== API do RubinOT =====

-- aceita 'showPlayers'/'hidePlayers'; sem o segundo argumento significa esconder
-- (e assim que o game_sidebars deles restaura os filtros salvos)
function UICreatureButtonList:setFilter(name, value)
    if type(name) ~= 'string' then
        return
    end

    local mode, rest = name:match('^(show)(.+)$')

    if not mode then
        mode, rest = name:match('^(hide)(.+)$')
    end

    if not mode then
        return
    end

    local key = FILTER_KEYS[rest:lower()]

    if not key then
        return
    end

    local hidden

    if value == nil then
        hidden = true
    elseif mode == 'show' then
        hidden = not value
    else
        hidden = value and true or false
    end

    if self.hidden[key] == hidden then
        return
    end

    self.hidden[key] = hidden

    scheduleUpdate()
end

function UICreatureButtonList:setSortType(sortType)
    if not SORTERS[sortType] then
        return
    end

    self.sortType = sortType

    scheduleUpdate()
end

-- o combo antigo deles separava tipo e ordem; hoje o menu manda os dois juntos
function UICreatureButtonList:setSortOrder(order)
    if order ~= 'asc' and order ~= 'desc' then
        return
    end

    local base = self.sortType:match('^(by%a-)Ascending$') or self.sortType:match('^(by%a-)Descending$')

    if not base then
        return
    end

    self:setSortType(base .. (order == 'asc' and 'Ascending' or 'Descending'))
end

function UICreatureButtonList:setIsParty(isParty)
    self.isParty = isParty and true or false

    scheduleUpdate()
end

function UICreatureButtonList:getVisibleCreatures()
    local creatures = {}

    for _, entry in ipairs(self.order) do
        table.insert(creatures, entry.creature)
    end

    return creatures
end

function UICreatureButtonList:getAttackableCreatures()
    local creatures = {}

    for _, entry in ipairs(self.order) do
        if not entry.creature:isNpc() and not entry.creature:isLocalPlayer() then
            table.insert(creatures, entry.creature)
        end
    end

    return creatures
end

function UICreatureButtonList:getButton(creatureId)
    return self.buttons[creatureId]
end

-- ===== motor =====

function UICreatureButtonList:fits(creature, player)
    if creature:isDead() then
        return false
    end

    local pos = creature:getPosition()

    if not pos or pos.z ~= player:getPosition().z then
        return false
    end

    if self.hidden.offScreen and not creature:canBeSeen() then
        return false
    end

    -- a party list mostra o proprio jogador junto; a battle list nunca
    if self.isParty then
        return PARTY_SHIELDS[creature:getShield()] ~= nil
    end

    if creature:isLocalPlayer() then
        return false
    end

    local hidden = self.hidden

    if creature:isNpc() then
        return not hidden.npcs
    end

    if creature:isMonster() then
        if hidden.monsters then
            return false
        end

        local masterId = creature:getMasterId()

        if hidden.summons and masterId and masterId > 0 then
            return false
        end

        return true
    end

    if creature:isPlayer() then
        if hidden.players then
            return false
        end

        if hidden.nonSkulled and creature:getSkull() == SkullNone then
            return false
        end

        if hidden.party and PARTY_SHIELDS[creature:getShield()] then
            return false
        end

        local emblem = creature:getEmblem()

        if hidden.ownGuilds and emblem ~= EmblemNone and emblem == player:getEmblem() then
            return false
        end

        if hidden.knights and creature:isKnight() then
            return false
        end

        if hidden.paladins and creature:isPaladin() then
            return false
        end

        if hidden.druids and creature:isDruid() then
            return false
        end

        if hidden.sorcerers and creature:isSorcerer() then
            return false
        end

        if hidden.monks and creature:isMonk() then
            return false
        end

        return true
    end

    return true
end

function UICreatureButtonList:acquireButton()
    local button = table.remove(self.pool)

    if button and not button:isDestroyed() then
        return button
    end

    if type(self.createButton) ~= 'function' then
        return nil
    end

    local before = self:getChildCount()

    self.createButton()

    if self:getChildCount() <= before then
        return nil
    end

    return self:getChildByIndex(self:getChildCount())
end

function UICreatureButtonList:releaseButton(button)
    button:setVisible(false)
    button:setCreature(nil)

    button.isTarget = false
    button.isFollowed = false

    table.insert(self.pool, button)
end

function UICreatureButtonList:clear()
    for id, button in pairs(self.buttons) do
        self:releaseButton(button)
    end

    self.buttons = {}
    self.order = {}
end

function UICreatureButtonList:refresh()
    if not g_game.isOnline() then
        self:clear()

        return
    end

    local player = g_game.getLocalPlayer()
    local mapPanel = modules.game_interface and modules.game_interface.getMapPanel()

    if not player or not player:getPosition() or not mapPanel then
        self:clear()

        return
    end

    local playerPos = player:getPosition()
    local entries = {}
    local seen = {}

    for _, creature in ipairs(mapPanel:getSpectators()) do
        if self:fits(creature, player) then
            local id = creature:getId()
            local pos = creature:getPosition()

            if pos and not seen[id] then
                seen[id] = true

                if not self.ages[id] then
                    self.lastAge = self.lastAge + 1
                    self.ages[id] = self.lastAge
                end

                table.insert(entries, {
                    creature = creature,
                    id = id,
                    name = creature:getName():lower(),
                    health = creature:getHealthPercent(),
                    distance = math.max(math.abs(pos.x - playerPos.x), math.abs(pos.y - playerPos.y)),
                    age = self.ages[id]
                })
            end
        end
    end

    table.sort(entries, SORTERS[self.sortType] or SORTERS.byAgeAscending)

    for id in pairs(self.ages) do
        if not seen[id] then
            self.ages[id] = nil
        end
    end

    self.order = entries

    -- sao 21 janelas de battle list + a de party; so a que esta na tela merece
    -- mexer em widget (a ordem acima e barata e mantem getVisibleCreatures certo)
    if not self:isVisible() then
        return
    end

    -- devolve pro pool quem saiu da lista
    for id, button in pairs(self.buttons) do
        if not seen[id] then
            self:releaseButton(button)

            self.buttons[id] = nil
        end
    end

    for i, entry in ipairs(entries) do
        local button = self.buttons[entry.id]

        if not button then
            button = self:acquireButton()

            if button then
                self.buttons[entry.id] = button

                button:setCreature(entry.creature)
                button:setVisible(true)
            end
        else
            button:update()
        end

        if button then
            self:moveChildToIndex(button, i)
        end
    end

    self:updateTargets()

    local layout = self:getLayout()

    if layout then
        layout:update()
    end

    -- o painel nasce com altura 0 (a .otui nao ancora o rodape): sem isso o
    -- drawChildren do pai descarta ele inteiro (interseccao invalida) e nenhum
    -- botao aparece -- e a barra de rolagem da mini janela nao tem o que rolar
    local height = 0

    for _, entry in ipairs(entries) do
        local button = self.buttons[entry.id]

        if button then
            height = height + button:getHeight() + button:getMarginTop() + button:getMarginBottom()
        end
    end

    if self:getHeight() ~= height then
        self:setHeight(height)
    end
end

function UICreatureButtonList:updateTargets()
    local attacking = g_game.getAttackingCreature()
    local following = g_game.getFollowingCreature()

    for _, button in pairs(self.buttons) do
        local creature = button:getCreature()

        button.isTarget = creature ~= nil and creature == attacking
        button.isFollowed = creature ~= nil and creature == following

        button:updateColors()
    end
end
