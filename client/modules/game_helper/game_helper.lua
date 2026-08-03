--[[
  Helper — janela de auto-cura e apoio, réplica 1:1 da do RubinOT.

  Tudo daqui é client-side: o módulo só observa vida/mana e manda as MESMAS
  ações que o jogador mandaria (falar a magia, usar a poção/runa). Nada de
  pacote novo, então não precisa de nada do lado do servidor.

  As regras rodam num laço único (LOOP_MS) e respeitam um intervalo global
  entre ações (ACTION_COOLDOWN_MS): sem isso o cliente dispara a mesma magia
  várias vezes antes de a vida chegar atualizada do servidor, o que vira spam
  de "You are exhausted".

  Na UI, uma regra "existe" quando o slot dela tem magia/item — igual ao
  original, que não tem checkbox por linha. Slot: clique esquerdo configura,
  direito limpa. A config inteira vive em presets (aba RTCaster) salvos em
  g_settings no nó 'game_helper'.
--]]

local LOOP_MS = 200            -- de quanto em quanto tempo as regras são avaliadas
local ACTION_COOLDOWN_MS = 900 -- intervalo mínimo entre duas ações do helper
local MANUAL_PAUSE_MS = 1500   -- pausa do caster após hotkey manual ("Hotkey has priority")
local HEAL_RULES = 3           -- linhas de cura por magia e por poção
local CASTER_SPELLS = 5        -- linhas de magia de ataque (aba RTCaster)
local CASTER_RUNES = 2         -- linhas de runa (aba RTCaster)

local FOOD_IDS = { 3607, 3606, 3585, 3577, 3582, 3600, 3601, 3595, 3592, 3608 }
local COIN_IDS = { 3031, 3035 } -- gold -> platinum -> crystal (usar a pilha converte)

local helperWindow, helperButton
local loopEvent, lastAction = nil, 0
local manualCastAt = 0
local spellRows, potionRows, casterRows, runeRows = {}, {}, {}, {}
local stats = { spells = 0, potions = 0, friends = 0, attacks = 0 }
local store, config
local boundKeys = {}
local updatingUI = false

-- ---------------------------------------------------------------- config padrão
local function defaultConfig()
    local cfg = {
        enabled = false,
        spells = {},
        potions = {},
        mana = { enabled = false, words = 'utana vid', percent = 100 },
        haste = { enabled = false, words = 'utani hur', pz = false },
        sio = { words = 'exura sio', names = {}, rules = {} },
        gran = { words = 'exura gran sio', names = {}, rules = {} },
        tools = { gold = false, food = false },
        caster = {
            spells = {}, runes = {},
            comboPriority = false, hotkeyPriority = false,
            autoTarget = false, autoTargetMode = 'A',
            shooter = false, stance = 'stand'
        },
        keys = { helper = 'Ctrl+H', preset = '', target = '', shooter = '', combo = '' }
    }
    for i = 1, HEAL_RULES do
        cfg.spells[i] = { words = '', percent = 80 }
        cfg.potions[i] = { itemId = 0, percent = 50 }
    end
    for i = 1, 2 do
        cfg.sio.rules[i] = { enabled = false, percent = 99 }
        cfg.gran.rules[i] = { enabled = false, percent = 99 }
    end
    for i = 1, CASTER_SPELLS do
        cfg.caster.spells[i] = { words = '', mana = 5, creatures = 1, priority = i }
    end
    for i = 1, CASTER_RUNES do
        cfg.caster.runes[i] = { itemId = 0, creatures = 1, priority = i }
    end
    return cfg
end

local function deepcopy(t)
    if type(t) ~= 'table' then
        return t
    end
    local out = {}
    for k, v in pairs(t) do
        out[k] = deepcopy(v)
    end
    return out
end

-- o OTML às vezes devolve índices numéricos como string e booleanos como texto
local function nodeGet(t, k)
    if type(t) ~= 'table' then
        return nil
    end
    local v = t[k]
    if v == nil then
        v = t[tostring(k)]
    end
    return v
end

local function mergeInto(dst, src)
    if type(src) ~= 'table' then
        return
    end
    for k, v in pairs(dst) do
        local sv = nodeGet(src, k)
        if sv ~= nil then
            if type(v) == 'table' then
                mergeInto(v, sv)
            elseif type(v) == 'number' then
                dst[k] = tonumber(sv) or v
            elseif type(v) == 'boolean' then
                if type(sv) == 'boolean' then
                    dst[k] = sv
                elseif sv == 'true' then
                    dst[k] = true
                elseif sv == 'false' then
                    dst[k] = false
                end
            elseif type(v) == 'string' then
                dst[k] = tostring(sv)
            end
        end
    end
end

local function copyNames(src)
    local out = {}
    if type(src) == 'table' then
        local i = 1
        while true do
            local v = nodeGet(src, i)
            if type(v) ~= 'string' then
                break
            end
            out[i] = v
            i = i + 1
        end
    end
    return out
end

local function loadPreset(savedCfg)
    local cfg = defaultConfig()
    mergeInto(cfg, savedCfg)
    cfg.sio.names = copyNames(nodeGet(nodeGet(savedCfg, 'sio') or {}, 'names'))
    cfg.gran.names = copyNames(nodeGet(nodeGet(savedCfg, 'gran') or {}, 'names'))
    return cfg
end

local function presetNames()
    local names = {}
    for name in pairs(store.presets) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

-- cada personagem tem seu próprio nó no settings; antes de logar usa o padrão
local storeKey = 'game_helper'

local function loadStore()
    local saved = g_settings.getNode(storeKey)
    store = { current = 'Default', presets = {} }
    if type(saved) == 'table' and type(saved.presets) == 'table' then
        for name, savedCfg in pairs(saved.presets) do
            store.presets[name] = loadPreset(savedCfg)
        end
        if type(saved.current) == 'string' and store.presets[saved.current] then
            store.current = saved.current
        end
    end
    if next(store.presets) == nil then
        store.presets['Default'] = defaultConfig()
        store.current = 'Default'
    elseif not store.presets[store.current] then
        store.current = presetNames()[1]
    end
    config = store.presets[store.current]
end

local function save()
    g_settings.setNode(storeKey, store)
    g_settings.save()
end

-- ---------------------------------------------------------------- utilidades
local function canAct()
    return g_clock.millis() - lastAction >= ACTION_COOLDOWN_MS
end

local function acted()
    lastAction = g_clock.millis()
end

local function percentOf(value, max)
    if not max or max <= 0 then
        return 100
    end
    return math.floor((value / max) * 100)
end

local function widget(id)
    return helperWindow and helperWindow:recursiveGetChildById(id) or nil
end

-- ---------------------------------------------------------------- regras
local function castSpell(words)
    if not words or words == '' then
        return false
    end
    g_game.talk(words)
    acted()
    return true
end

local function runSpellHealing(hpPercent)
    for _, rule in ipairs(config.spells) do
        if rule.words ~= '' and hpPercent <= rule.percent then
            if castSpell(rule.words) then
                stats.spells = stats.spells + 1
                return true
            end
        end
    end
    return false
end

local function runPotionHealing(player, hpPercent)
    for _, rule in ipairs(config.potions) do
        if rule.itemId > 0 and hpPercent <= rule.percent then
            -- usa a poção do inventário direto no personagem, igual ao clique
            g_game.useInventoryItemWith(rule.itemId, player)
            acted()
            stats.potions = stats.potions + 1
            return true
        end
    end
    return false
end

local function runManaTraining(mpPercent)
    local rule = config.mana
    if not rule.enabled or rule.words == '' or mpPercent < rule.percent then
        return false
    end
    return castSpell(rule.words)
end

local function runHaste(player)
    local rule = config.haste
    if not rule.enabled or rule.words == '' then
        return false
    end
    if player:hasState(PlayerStates.Haste) then
        return false
    end
    if not rule.pz and player:hasState(PlayerStates.Pz) then
        return false -- dentro de protection zone só lança com "PZ Cast" marcado
    end
    return castSpell(rule.words)
end

local function runFriendList(player, listCfg)
    if #listCfg.names == 0 then
        return false
    end
    for _, rule in ipairs(listCfg.rules) do
        if rule.enabled then
            for _, creature in ipairs(g_map.getSpectators(player:getPosition(), false)) do
                if creature:isPlayer() and creature ~= player then
                    local name = creature:getName()
                    for _, wanted in ipairs(listCfg.names) do
                        if name:lower() == wanted:lower()
                            and creature:getHealthPercent() <= rule.percent then
                            if castSpell(listCfg.words .. ' "' .. name) then
                                stats.friends = stats.friends + 1
                                return true
                            end
                        end
                    end
                end
            end
        end
    end
    return false
end

local function runFood()
    if not config.tools.food then
        return false
    end
    for _, id in ipairs(FOOD_IDS) do
        local item = g_game.findItemInContainers(id, -1)
        if item then
            g_game.use(item)
            acted()
            return true
        end
    end
    return false
end

local function runGold()
    if not config.tools.gold then
        return false
    end
    for _, id in ipairs(COIN_IDS) do
        local item = g_game.findItemInContainers(id, -1)
        if item and item:getCount() >= 100 then
            g_game.use(item) -- usar a pilha cheia converte para a moeda seguinte
            acted()
            return true
        end
    end
    return false
end

-- ---------------------------------------------------------------- RTCaster
local function monsterCount(player)
    local n = 0
    for _, c in ipairs(g_map.getSpectators(player:getPosition(), false)) do
        if c:isMonster() then
            n = n + 1
        end
    end
    return n
end

local function pickTarget(player, mode)
    local playerPos = player:getPosition()
    local best, bestScore
    for _, c in ipairs(g_map.getSpectators(player:getPosition(), false)) do
        if c:isMonster() then
            local score
            if mode == 'B' then
                score = c:getHealthPercent()  -- B: menos vida primeiro
            elseif mode == 'C' then
                score = -c:getHealthPercent() -- C: mais vida primeiro
            else                              -- A: mais perto primeiro
                local pos = c:getPosition()
                score = math.max(math.abs(pos.x - playerPos.x), math.abs(pos.y - playerPos.y))
            end
            if not best or score < bestScore then
                best, bestScore = c, score
            end
        end
    end
    return best
end

local function casterPaused()
    return config.caster.hotkeyPriority
        and g_clock.millis() - manualCastAt < MANUAL_PAUSE_MS
end

local function runCasterSpells(player, mpPercent)
    if casterPaused() or player:hasState(PlayerStates.Pz) then
        return false
    end
    local n = monsterCount(player)
    if n == 0 then
        return false
    end
    local eligible = {}
    for _, rule in ipairs(config.caster.spells) do
        if rule.words ~= '' and mpPercent >= rule.mana and n >= rule.creatures then
            table.insert(eligible, rule)
        end
    end
    if #eligible == 0 then
        return false
    end
    if config.caster.comboPriority then
        -- segue a prioridade à risca
        table.sort(eligible, function(a, b)
            return a.priority < b.priority
        end)
    else
        -- prefere a regra "maior" (mais bichos exigidos), prioridade desempata
        table.sort(eligible, function(a, b)
            if a.creatures ~= b.creatures then
                return a.creatures > b.creatures
            end
            return a.priority < b.priority
        end)
    end
    if castSpell(eligible[1].words) then
        stats.attacks = stats.attacks + 1
        return true
    end
    return false
end

local function shootRune(player, ignoreCooldown)
    local target = g_game.getAttackingCreature()
    if not target or target:isDead() then
        return false
    end
    local n = monsterCount(player)
    local eligible = {}
    for _, rule in ipairs(config.caster.runes) do
        if rule.itemId > 0 and n >= rule.creatures then
            table.insert(eligible, rule)
        end
    end
    if #eligible == 0 then
        return false
    end
    table.sort(eligible, function(a, b)
        return a.priority < b.priority
    end)
    if not ignoreCooldown and not canAct() then
        return false
    end
    g_game.useInventoryItemWith(eligible[1].itemId, target)
    acted()
    stats.attacks = stats.attacks + 1
    return true
end

local function runShooter(player)
    if not config.caster.shooter or casterPaused() then
        return false
    end
    return shootRune(player, false)
end

local function runAutoTarget(player)
    if not config.caster.autoTarget or g_game.getAttackingCreature() then
        return false
    end
    local target = pickTarget(player, config.caster.autoTargetMode)
    if not target then
        return false
    end
    g_game.attack(target)
    acted()
    return true
end

-- ---------------------------------------------------------------- laço principal
local function loop()
    if not config.enabled or not g_game.isOnline() then
        return
    end
    local player = g_game.getLocalPlayer()
    if not player or player:isDead() or not canAct() then
        return
    end

    local hp = percentOf(player:getHealth(), player:getMaxHealth())
    local mp = percentOf(player:getMana(), player:getMaxMana())

    -- prioridade: a própria vida primeiro, ataque no meio, conforto por último
    local _ = runSpellHealing(hp)
        or runPotionHealing(player, hp)
        or runFriendList(player, config.sio)
        or runFriendList(player, config.gran)
        or runAutoTarget(player)
        or runCasterSpells(player, mp)
        or runShooter(player)
        or runHaste(player)
        or runManaTraining(mp)
        or runFood()
        or runGold()
end

-- ---------------------------------------------------------------- widgets
local SPELL_ICON_FALLBACK = '/images/game/spells/custom'

local function updateSpellSlot(slot, words)
    local icon = slot:getChildById('icon')
    if not words or words == '' then
        icon:setVisible(false)
        return
    end
    -- ignora o parâmetro ('exura sio "Nome"') na hora de achar o ícone
    local base = (words:match('^([^"]+)') or words):trim()
    local spell = Spells.getSpellByWords(base)
    if spell and spell.clientId and SpelllistSettings then
        icon:setImageSource(SpelllistSettings['Default'].iconFile)
        icon:setImageClip(Spells.getImageClip(spell.clientId))
    else
        icon:setImageSource(SPELL_ICON_FALLBACK)
        icon:setImageClip('0 0 64 64')
    end
    icon:setVisible(true)
    slot:setTooltip(words)
end

-- ------------------------------------------------- janela "Assign Spell"
local assignWindow, assignCallback, assignSelected, assignGroup

local function assignWidget(id)
    return assignWindow and assignWindow:recursiveGetChildById(id) or nil
end

local function selectAssignEntry(row)
    if not row or not row.spellData then
        return
    end
    assignSelected = row
    local data = row.spellData
    assignWidget('selIcon'):setVisible(true)
    assignWidget('selIcon'):setImageSource(SpelllistSettings['Default'].iconFile)
    assignWidget('selIcon'):setImageClip(Spells.getImageClip(data.clientId))
    assignWidget('selName'):setText(row.spellName)
    assignWidget('selWords'):setText(data.words)
    assignWidget('param'):setEnabled(data.parameter == true)
end

local function fillAssignList()
    local list = assignWidget('spellList')
    list:destroyChildren()
    assignSelected = nil

    local player = g_game.getLocalPlayer()
    local playerVoc = player and translateVocation(player:getVocation()) or 0
    local filter = assignWidget('search'):getText():lower():trim()
    local onlyLearnt = assignWidget('onlyLearnt'):isChecked()
    local iconFile = SpelllistSettings['Default'].iconFile

    local sorted = {}
    for name, data in pairs(modules.gamelib.SpellInfo['Default']) do
        table.insert(sorted, { name = name, data = data })
    end
    table.sort(sorted, function(a, b)
        return a.name < b.name
    end)

    for _, entry in ipairs(sorted) do
        local data = entry.data
        local show = true
        if assignGroup and Spells.getPrimaryGroup(data) ~= assignGroup then
            show = false
        end
        if show and onlyLearnt then
            -- "aprendida" = da vocação do jogador E de level alcançável
            if playerVoc ~= 0 and not table.contains(data.vocations or {}, playerVoc) then
                show = false
            end
            if player and (data.level or 0) > player:getLevel() then
                show = false
            end
        end
        if show and filter ~= ''
            and not entry.name:lower():find(filter, 1, true)
            and not data.words:lower():find(filter, 1, true) then
            show = false
        end
        if show then
            local row = g_ui.createWidget('HelperSpellEntry', list)
            row:getChildById('icon'):setImageSource(iconFile)
            row:getChildById('icon'):setImageClip(Spells.getImageClip(data.clientId))
            row:getChildById('name'):setText(entry.name)
            row:getChildById('words'):setText(data.words)
            row:getChildById('level'):setText(data.level and (tr('Level') .. ': ' .. data.level) or '')
            row.spellData = data
            row.spellName = entry.name
            row.onDoubleClick = function()
                selectAssignEntry(row)
                onAssignOk()
            end
        end
    end
end

local function openSpellAssign(title, group, callback)
    assignGroup = group
    assignCallback = callback
    assignWindow:setText(title)
    assignWidget('search'):clearText()
    assignWidget('param'):clearText()
    assignWidget('selName'):setText('')
    assignWidget('selWords'):setText('')
    assignWidget('selIcon'):setVisible(false)
    fillAssignList()
    assignWindow:show()
    assignWindow:raise()
    assignWindow:focus()
end

local function assignApply()
    if not assignSelected then
        return
    end
    local data = assignSelected.spellData
    local words = data.words
    local param = assignWidget('param'):getText():trim()
    if data.parameter and param ~= '' then
        words = words .. ' "' .. param .. '"'
    end
    if assignCallback then
        assignCallback(words)
    end
end

function onAssignOk()
    assignApply()
    assignWindow:hide()
end

function onAssignApply()
    assignApply()
end

function onAssignCancel()
    assignWindow:hide()
end

-- ------------------------------------------- mira para escolher item/poção
local chooseGrabber, chooseCallback

local function startChooseItemFor(callback)
    if g_ui.isMouseGrabbed() then
        return
    end
    chooseCallback = callback
    chooseGrabber:grabMouse()
    -- mesmo esquema das hotkeys: cursor de mira e a janela sai da frente
    if modules.client_options and modules.client_options.getOption('nativeCursor') then
        g_window.setSystemCursor('cross')
    else
        g_mouse.pushCursor('target')
    end
    helperWindow:hide()
end

local function onChooseItemRelease(self, mousePosition, mouseButton)
    local item = nil
    if mouseButton == MouseLeftButton then
        local clickedWidget = modules.game_interface.getRootPanel():recursiveGetChildByPos(mousePosition, false)
        if clickedWidget then
            if clickedWidget:getClassName() == 'UIGameMap' then
                local tile = clickedWidget:getTile(mousePosition)
                local thing = tile and tile:getTopMoveThing()
                if thing and thing:isItem() then
                    item = thing
                end
            elseif clickedWidget:getClassName() == 'UIItem' and not clickedWidget:isVirtual() then
                item = clickedWidget:getItem()
            end
        end
    end
    if item and chooseCallback then
        chooseCallback(item:getId())
    end
    chooseCallback = nil
    if modules.client_options and modules.client_options.getOption('nativeCursor') then
        g_window.restoreMouseCursor()
    else
        g_mouse.popCursor('target')
    end
    self:ungrabMouse()
    helperWindow:show()
    helperWindow:raise()
    return true
end

-- botão direito abre o menu de atribuição, como no original
local function wireSpellSlot(slot, get, set, title, group)
    slot.onMouseRelease = function(self, pos, button)
        if button == MouseRightButton then
            local menu = g_ui.createWidget('PopupMenu')
            menu:addOption(tr('Assign Spell'), function()
                openSpellAssign(title, group, set)
            end)
            if get() ~= '' then
                menu:addOption(tr('Clear'), function()
                    set('')
                end)
            end
            menu:display(pos)
            return true
        end
        return false
    end
end

local function wireItemSlot(slot, set, assignLabel)
    slot.onDrop = function(self, dragged)
        local item = dragged and (dragged.currentDragThing
            or (dragged.getItem and dragged:getItem()))
        if item and item:isItem() then
            set(item:getId())
            return true
        end
        return false
    end
    slot.onMouseRelease = function(self, pos, button)
        if button == MouseRightButton then
            local menu = g_ui.createWidget('PopupMenu')
            menu:addOption(tr(assignLabel), function()
                startChooseItemFor(set)
            end)
            if slot:getItemId() > 0 then
                menu:addOption(tr('Clear'), function()
                    set(0)
                end)
            end
            menu:display(pos)
            return true
        end
        return false
    end
end

local REPEAT_FIRST_MS = 350 -- segurando a seta: primeiro repeat depois disso
local REPEAT_MS = 80        -- e daí um passo a cada tanto

local function setSpinText(spin, value)
    spin:getChildById('value'):setText(value .. '%')
    -- nos limites a seta correspondente apaga
    if spin.minValue then
        spin:getChildById('less'):setEnabled(value > spin.minValue)
        spin:getChildById('more'):setEnabled(value < spin.maxValue)
    end
end

local function wireSpin(spin, min, max, get, set)
    spin.minValue, spin.maxValue = min, max

    local function stop(button)
        if button.holdEvent then
            removeEvent(button.holdEvent)
            button.holdEvent = nil
        end
        if button.repeatEvent then
            removeEvent(button.repeatEvent)
            button.repeatEvent = nil
        end
    end

    local function wireButton(button, delta)
        local function step()
            local v = math.max(min, math.min(max, get() + delta))
            set(v)
            if v == min or v == max then
                stop(button) -- chegou no limite: para de correr
            end
        end
        button.onMousePress = function()
            step()
            button.holdEvent = scheduleEvent(function()
                button.repeatEvent = cycleEvent(step, REPEAT_MS)
            end, REPEAT_FIRST_MS)
            return true
        end
        button.onMouseRelease = function()
            stop(button)
            return true
        end
    end

    wireButton(spin:getChildById('less'), -1)
    wireButton(spin:getChildById('more'), 1)

    spin.onMouseWheel = function(self, pos, direction)
        local delta = direction == MouseWheelUp and 1 or -1
        set(math.max(min, math.min(max, get() + delta)))
        return true
    end
end

local function fillPercentCombo(combo, values)
    for _, v in ipairs(values) do
        combo:addOption(v .. '%', v)
    end
end

local function comboValues(from, to, cbstep, first)
    local values = {}
    if first then
        table.insert(values, first)
    end
    for v = from, to, cbstep do
        table.insert(values, v)
    end
    return values
end

local function wireCombo(combo, onValue)
    combo.onOptionChange = function(self, text, data)
        if updatingUI then
            return
        end
        onValue(data)
        save()
    end
end

local function wireCheck(box, onValue)
    box.onCheckChange = function(self, checked)
        if updatingUI then
            return
        end
        onValue(checked)
        save()
    end
end

-- ---------------------------------------------------------------- status/stats
local function updateStatus()
    widget('presetLabel'):setText(tr('Preset') .. ': ' .. store.current)
    local label = widget('helperStatusText')
    label:setText(config.enabled and tr('Enabled') or tr('Disabled'))
    label:setColor(config.enabled and '#44cc44' or '#cc4444')
    widget('statusCheck'):setVisible(config.enabled)
end

local function updateStance()
    widget('stanceStand'):setChecked(config.caster.stance == 'stand')
    widget('stanceChase'):setChecked(config.caster.stance == 'chase')
end

local function updateKeyTooltips()
    for id, action in pairs({ helperKeyButton = 'helper', presetKeyButton = 'preset',
                              targetKeyButton = 'target', shooterKeyButton = 'shooter',
                              comboKeyButton = 'combo' }) do
        local key = config.keys[action]
        widget(id):setTooltip(key ~= '' and key or tr('No key set'))
    end
end

local function fillList(listId, listCfg)
    local list = widget(listId)
    list:destroyChildren()
    for i, name in ipairs(listCfg.names) do
        local label = g_ui.createWidget('HelperListLabel', list)
        label:setText(name)
        label:setTooltip(tr('Double click to remove'))
        label.onDoubleClick = function()
            table.remove(listCfg.names, i)
            fillList(listId, listCfg)
            save()
        end
    end
end

-- ---------------------------------------------------------------- teclas
local function cyclePreset()
    local names = presetNames()
    for i, name in ipairs(names) do
        if name == store.current then
            switchPreset(names[i % #names + 1])
            return
        end
    end
end

local function doTargetKey()
    manualCastAt = g_clock.millis()
    local player = g_game.getLocalPlayer()
    if not player then
        return
    end
    local target = pickTarget(player, config.caster.autoTargetMode)
    if target then
        g_game.attack(target)
    end
end

local function doShooterKey()
    manualCastAt = g_clock.millis()
    local player = g_game.getLocalPlayer()
    if player then
        shootRune(player, true)
    end
end

local function doComboKey()
    if not g_game.getAttackingCreature() then
        doTargetKey()
    else
        doShooterKey()
    end
end

local KEY_ACTIONS = {
    helper = function() toggle() end,
    preset = function() cyclePreset() end,
    target = doTargetKey,
    shooter = doShooterKey,
    combo = doComboKey
}

local function applyKeys()
    for _, key in pairs(boundKeys) do
        pcall(g_keyboard.unbindKeyDown, key)
    end
    boundKeys = {}
    for action, fn in pairs(KEY_ACTIONS) do
        local key = config.keys[action]
        if key and key ~= '' then
            if pcall(g_keyboard.bindKeyDown, key, fn) then
                boundKeys[action] = key
            end
        end
    end
    updateKeyTooltips()
end

function onSetKey(which)
    displayInputBox(tr('Set Key'), tr('Enter the key combination (e.g. F5 or Ctrl+H)'), function(text)
        config.keys[which] = (text or ''):trim()
        applyKeys()
        save()
    end, nil, config.keys[which])
end

-- ---------------------------------------------------------------- escrever UI
local function writeUI()
    updatingUI = true

    updateStatus()
    updateStance()
    updateKeyTooltips()

    for i, row in ipairs(spellRows) do
        updateSpellSlot(row:getChildById('slot'), config.spells[i].words)
        setSpinText(row:getChildById('spin'), config.spells[i].percent)
    end
    for i, row in ipairs(potionRows) do
        row:getChildById('slot'):setItemId(config.potions[i].itemId)
        setSpinText(row:getChildById('spin'), config.potions[i].percent)
    end

    updateSpellSlot(widget('manaSlot'), config.mana.words)
    widget('manaEnabled'):setChecked(config.mana.enabled)
    widget('manaPercent'):setCurrentOptionByData(config.mana.percent, true)

    updateSpellSlot(widget('hasteSlot'), config.haste.words)
    widget('hasteEnabled'):setChecked(config.haste.enabled)
    widget('hastePz'):setChecked(config.haste.pz)

    widget('changeGold'):setChecked(config.tools.gold)
    widget('autoFood'):setChecked(config.tools.food)

    for _, entry in ipairs({ { 'sio', config.sio }, { 'gran', config.gran } }) do
        local key, listCfg = entry[1], entry[2]
        for i = 1, 2 do
            local group = widget(key .. 'Group' .. i)
            group:getChildById('enabled'):setChecked(listCfg.rules[i].enabled)
            group:getChildById('percent'):setCurrentOptionByData(listCfg.rules[i].percent, true)
        end
        fillList(key .. 'List', listCfg)
    end

    for i, row in ipairs(casterRows) do
        local rule = config.caster.spells[i]
        updateSpellSlot(row:getChildById('slot'), rule.words)
        setSpinText(row:getChildById('spin'), rule.mana)
        row:getChildById('creatures'):setCurrentOptionByData(rule.creatures, true)
        row:getChildById('priority'):setCurrentOptionByData(rule.priority, true)
    end
    for i, row in ipairs(runeRows) do
        local rule = config.caster.runes[i]
        row:getChildById('slot'):setItemId(rule.itemId)
        row:getChildById('creatures'):setCurrentOptionByData(rule.creatures, true)
        row:getChildById('priority'):setCurrentOptionByData(rule.priority, true)
    end

    widget('comboPriority'):setChecked(config.caster.comboPriority)
    widget('hotkeyPriority'):setChecked(config.caster.hotkeyPriority)
    widget('autoTarget'):setChecked(config.caster.autoTarget)
    widget('autoTargetMode'):setCurrentOptionByData(config.caster.autoTargetMode, true)
    widget('shooterEnabled'):setChecked(config.caster.shooter)

    local combo = widget('presetCombo')
    combo:clearOptions()
    for _, name in ipairs(presetNames()) do
        combo:addOption(name)
    end
    combo:setCurrentOption(store.current, true)

    updatingUI = false
end

-- ---------------------------------------------------------------- presets
function switchPreset(name)
    if not store.presets[name] or name == store.current then
        return
    end
    store.current = name
    config = store.presets[name]
    applyKeys()
    writeUI()
    save()
end

function onNewPreset()
    displayInputBox(tr('New Preset'), tr('Preset name'), function(text)
        local name = (text or ''):trim()
        if name == '' or store.presets[name] then
            return
        end
        store.presets[name] = deepcopy(config)
        store.current = name
        config = store.presets[name]
        writeUI()
        save()
    end)
end

function onRenamePreset()
    displayInputBox(tr('Rename Preset'), tr('New name'), function(text)
        local name = (text or ''):trim()
        if name == '' or store.presets[name] then
            return
        end
        store.presets[name] = config
        store.presets[store.current] = nil
        store.current = name
        writeUI()
        save()
    end, nil, store.current)
end

function onDeletePreset()
    local names = presetNames()
    if #names <= 1 then
        modules.game_textmessage.displayGameMessage(tr('You cannot delete the last preset'))
        return
    end
    store.presets[store.current] = nil
    store.current = presetNames()[1]
    config = store.presets[store.current]
    applyKeys()
    writeUI()
    save()
end

-- ---------------------------------------------------------------- callbacks da UI
function onToggleEnabled()
    config.enabled = not config.enabled
    updateStatus()
    save()
end

function onStance(which)
    config.caster.stance = which
    updateStance()
    -- stance é o modo de perseguição usado enquanto o caster ataca
    g_game.setChaseMode(which == 'chase' and 1 or 0)
    save()
end

function onAddFriend(which)
    displayInputBox(tr('Add Friend'), tr('Character name'), function(text)
        local name = (text or ''):trim()
        if name == '' then
            return
        end
        local listCfg = config[which]
        for _, existing in ipairs(listCfg.names) do
            if existing:lower() == name:lower() then
                return
            end
        end
        table.insert(listCfg.names, name)
        fillList(which .. 'List', listCfg)
        save()
    end)
end

function onHelperStats()
    local message = string.format('%s: %d\n%s: %d\n%s: %d\n%s: %d',
        tr('Healing spells cast'), stats.spells,
        tr('Potions used'), stats.potions,
        tr('Friends healed'), stats.friends,
        tr('Attacks'), stats.attacks)
    local box
    box = displayGeneralBox(tr('Helper Stats'), message, {
        {
            text = tr('Reset'),
            callback = function()
                stats = { spells = 0, potions = 0, friends = 0, attacks = 0 }
                box:destroy()
            end
        },
        {
            text = tr('Close'),
            callback = function()
                box:destroy()
            end
        }
    }, function()
        box:destroy()
    end, function()
        box:destroy()
    end)
end

function onExport()
    local path = '/helper_preset.json'
    g_resources.writeFileContents(path, json.encode(store))
    modules.game_textmessage.displayGameMessage(
        tr('Helper presets exported to') .. ' ' .. path)
end

function onImport()
    local path = '/helper_preset.json'
    if not g_resources.fileExists(path) then
        modules.game_textmessage.displayGameMessage(
            tr('No preset found at') .. ' ' .. path)
        return
    end
    local ok, data = pcall(json.decode, g_resources.readFileContents(path))
    if not ok or type(data) ~= 'table' or type(data.presets) ~= 'table' then
        modules.game_textmessage.displayGameMessage(tr('Invalid preset file'))
        return
    end
    store = { current = 'Default', presets = {} }
    for name, savedCfg in pairs(data.presets) do
        store.presets[name] = loadPreset(savedCfg)
    end
    if next(store.presets) == nil then
        store.presets['Default'] = defaultConfig()
    end
    store.current = store.presets[data.current] and data.current or presetNames()[1]
    config = store.presets[store.current]
    applyKeys()
    writeUI()
    save()
end

-- ---------------------------------------------------------------- montagem
local RULE_TIP = {
    spell = 'Cast this spell when your health drops to the percentage on the right',
    potion = 'Drag a potion into the slot; it is used when your health drops to this percentage'
}

local ORDINALS = { '1st', '2nd', '3rd', '4th', '5th' }

local function buildHealingRows()
    local spellPanel = widget('spellRules')
    local potionPanel = widget('potionRules')

    for i = 1, HEAL_RULES do
        -- variáveis separadas: closures do spin guardam a referência da linha,
        -- reaproveitar a mesma variável faria a spell atualizar o spin da poção
        local srow = g_ui.createWidget('HelperSpellRow', spellPanel)
        local slot = srow:getChildById('slot')
        wireSpellSlot(slot, function()
            return config.spells[i].words
        end, function(words)
            config.spells[i].words = words
            updateSpellSlot(slot, words)
            save()
        end, tr('Assign Healing Spell'), 2)
        wireSpin(srow:getChildById('spin'), 1, 100, function()
            return config.spells[i].percent
        end, function(v)
            config.spells[i].percent = v
            setSpinText(srow:getChildById('spin'), v)
            save()
        end)
        srow:getChildById('info'):setTooltip(tr(RULE_TIP.spell))
        spellRows[i] = srow

        local prow = g_ui.createWidget('HelperPotionRow', potionPanel)
        wireItemSlot(prow:getChildById('slot'), function(itemId)
            config.potions[i].itemId = itemId
            prow:getChildById('slot'):setItemId(itemId)
            save()
        end, 'Assign Potion')
        wireSpin(prow:getChildById('spin'), 1, 100, function()
            return config.potions[i].percent
        end, function(v)
            config.potions[i].percent = v
            setSpinText(prow:getChildById('spin'), v)
            save()
        end)
        prow:getChildById('info'):setTooltip(tr(RULE_TIP.potion))
        potionRows[i] = prow
    end
end

local function buildCasterRows()
    local spellPanel = widget('casterRules')
    local runePanel = widget('runeRules')

    for i = 1, CASTER_SPELLS do
        local row = g_ui.createWidget('HelperCasterRow', spellPanel)
        local slot = row:getChildById('slot')
        wireSpellSlot(slot, function()
            return config.caster.spells[i].words
        end, function(words)
            config.caster.spells[i].words = words
            updateSpellSlot(slot, words)
            save()
        end, tr('Assign Attack Spell'), 1)
        wireSpin(row:getChildById('spin'), 1, 100, function()
            return config.caster.spells[i].mana
        end, function(v)
            config.caster.spells[i].mana = v
            setSpinText(row:getChildById('spin'), v)
            save()
        end)
        local creatures = row:getChildById('creatures')
        for n = 1, 8 do
            creatures:addOption(n .. '+', n)
        end
        wireCombo(creatures, function(v)
            config.caster.spells[i].creatures = v
        end)
        local priority = row:getChildById('priority')
        for n = 1, CASTER_SPELLS do
            priority:addOption(ORDINALS[n], n)
        end
        wireCombo(priority, function(v)
            config.caster.spells[i].priority = v
        end)
        casterRows[i] = row
    end

    for i = 1, CASTER_RUNES do
        local row = g_ui.createWidget('HelperRuneRow', runePanel)
        wireItemSlot(row:getChildById('slot'), function(itemId)
            config.caster.runes[i].itemId = itemId
            row:getChildById('slot'):setItemId(itemId)
            save()
        end, 'Assign Rune')
        local creatures = row:getChildById('creatures')
        for n = 1, 8 do
            creatures:addOption(n .. '+', n)
        end
        wireCombo(creatures, function(v)
            config.caster.runes[i].creatures = v
        end)
        local priority = row:getChildById('priority')
        for n = 1, CASTER_RUNES do
            priority:addOption(ORDINALS[n], n)
        end
        wireCombo(priority, function(v)
            config.caster.runes[i].priority = v
        end)
        runeRows[i] = row
    end
end

local function wireFixedWidgets()
    wireSpellSlot(widget('manaSlot'), function()
        return config.mana.words
    end, function(words)
        config.mana.words = words
        updateSpellSlot(widget('manaSlot'), words)
        save()
    end, tr('Assign Training Spell'), nil)
    wireCheck(widget('manaEnabled'), function(v)
        config.mana.enabled = v
    end)
    fillPercentCombo(widget('manaPercent'), comboValues(100, 5, -5))
    wireCombo(widget('manaPercent'), function(v)
        config.mana.percent = v
    end)
    -- exercisePercent fica sem opções de propósito: o grupo é só visual por ora

    wireSpellSlot(widget('hasteSlot'), function()
        return config.haste.words
    end, function(words)
        config.haste.words = words
        updateSpellSlot(widget('hasteSlot'), words)
        save()
    end, tr('Assign Haste Spell'), 3)
    wireCheck(widget('hasteEnabled'), function(v)
        config.haste.enabled = v
    end)
    wireCheck(widget('hastePz'), function(v)
        config.haste.pz = v
    end)

    wireCheck(widget('changeGold'), function(v)
        config.tools.gold = v
    end)
    wireCheck(widget('autoFood'), function(v)
        config.tools.food = v
    end)

    for _, key in ipairs({ 'sio', 'gran' }) do
        for i = 1, 2 do
            local group = widget(key .. 'Group' .. i)
            local enabled = group:getChildById('enabled')
            enabled:setText(key == 'sio' and tr('Enable Sio') or tr('Enable'))
            wireCheck(enabled, function(v)
                config[key].rules[i].enabled = v
            end)
            local percent = group:getChildById('percent')
            fillPercentCombo(percent, comboValues(95, 5, -5, 99))
            wireCombo(percent, function(v)
                config[key].rules[i].percent = v
            end)
            group:getChildById('plus').onClick = function()
                onAddFriend(key)
            end
            group:getChildById('info'):setTooltip(key == 'sio'
                and tr('Heal the listed friends with exura sio when their health drops to this percentage')
                or tr('Same list, healed with exura gran sio'))
        end
    end

    wireCheck(widget('comboPriority'), function(v)
        config.caster.comboPriority = v
    end)
    wireCheck(widget('hotkeyPriority'), function(v)
        config.caster.hotkeyPriority = v
    end)
    wireCheck(widget('autoTarget'), function(v)
        config.caster.autoTarget = v
    end)
    local mode = widget('autoTargetMode')
    mode:addOption('A', 'A')
    mode:addOption('B', 'B')
    mode:addOption('C', 'C')
    wireCombo(mode, function(v)
        config.caster.autoTargetMode = v
    end)
    wireCheck(widget('shooterEnabled'), function(v)
        config.caster.shooter = v
    end)

    widget('presetCombo').onOptionChange = function(self, text)
        if updatingUI then
            return
        end
        switchPreset(text)
    end

    widget('sioFriendInfo'):setTooltip(tr('Friends healed by the Sio list; use + to add, double click a name to remove'))
    widget('granFriendInfo'):setTooltip(tr('Friends healed by the Gran Sio list; use + to add, double click a name to remove'))
    widget('toolsInfo'):setTooltip(tr('Change Gold converts full stacks; Auto Eat Food uses any food found in your backpacks'))
    widget('manaInfo'):setTooltip(tr('Cast this spell whenever your mana is at least this percentage'))
    widget('presetKeyInfo'):setTooltip(tr('This key cycles through your presets'))
    widget('autoTargetInfo'):setTooltip(tr('A: closest creature, B: lowest health, C: highest health'))
    widget('comboKeyInfo'):setTooltip(tr('One key for both: targets a creature if you have none, otherwise shoots the rune'))
end

-- ---------------------------------------------------------------- ciclo de vida
local function refreshCharacter()
    local player = g_game.getLocalPlayer()
    if not player or not helperWindow then
        return
    end
    widget('charName'):setText(player:getName())
    -- mesmo esquema da lista de personagens: um Creature avulso via setCreature
    local preview = widget('charPreview')
    local creature = preview.previewCreature
    if not creature then
        creature = Creature.create()
        preview.previewCreature = creature
    end
    creature:setOutfit(player:getOutfit())
    creature:setDirection(2) -- de frente, como na referência
    preview:setCreature(creature)
end

function online()
    -- carrega a config DESTE personagem (cada boneco tem a sua)
    local player = g_game.getLocalPlayer()
    if player then
        storeKey = 'game_helper_' .. player:getName():gsub('%W', '_'):lower()
    end
    loadStore()
    writeUI()
    applyKeys()
    refreshCharacter()
    if not loopEvent then
        loopEvent = cycleEvent(loop, LOOP_MS)
    end
end

function offline()
    if loopEvent then
        removeEvent(loopEvent)
        loopEvent = nil
    end
end

function toggle()
    if not helperWindow then
        return
    end
    if helperWindow:isVisible() then
        helperWindow:hide()
        helperButton:setOn(false)
    else
        refreshCharacter()
        helperWindow:show()
        helperWindow:raise()
        helperWindow:focus()
        helperButton:setOn(true)
    end
end

function init()
    helperWindow = g_ui.displayUI('game_helper')
    helperWindow:hide()

    -- os dois painéis ficam SEMPRE dentro do tabContent (senão os widgets da
    -- aba não-selecionada ficam fora da janela e a montagem não os encontra);
    -- o tabBar só decide qual dos dois está visível
    local tabContent = widget('tabContent')
    local healingPanel = g_ui.createWidget('HelperHealingPanel', tabContent)
    healingPanel:fill('parent')
    local casterPanel = g_ui.createWidget('HelperCasterPanel', tabContent)
    casterPanel:fill('parent')
    casterPanel:hide()

    local tabBar = widget('tabBar')
    -- títulos literais para ficar igual à referência (tr('Healing') vira "Curando")
    tabBar:addTab('Healing', healingPanel)
    tabBar:addTab('RTCaster', casterPanel)
    tabBar.onTabChange = function(self, tab)
        healingPanel:setVisible(tab.tabPanel == healingPanel)
        casterPanel:setVisible(tab.tabPanel == casterPanel)
    end

    -- janela de Assign Spell e o grabber da mira de escolher item
    assignWindow = g_ui.createWidget('HelperAssignWindow', rootWidget)
    assignWindow:hide()
    connect(assignWidget('search'), { onTextChange = fillAssignList })
    connect(assignWidget('onlyLearnt'), { onCheckChange = fillAssignList })
    assignWidget('clearSearch').onClick = function()
        assignWidget('search'):clearText()
    end
    assignWidget('spellList').onChildFocusChange = function(self, child)
        selectAssignEntry(child)
    end

    chooseGrabber = g_ui.createWidget('UIWidget')
    chooseGrabber:setVisible(false)
    chooseGrabber:setFocusable(false)
    chooseGrabber.onMouseRelease = onChooseItemRelease

    loadStore()
    buildHealingRows()
    buildCasterRows()
    wireFixedWidgets()
    writeUI()
    applyKeys()

    helperButton = modules.game_mainpanel.addToggleButton('helperButton',
        tr('Open Helper window'), '/images/options/bot', toggle)
    helperButton:setOn(false)

    connect(g_game, { onGameStart = online, onGameEnd = offline })
    if g_game.isOnline() then
        online()
    end
end

function terminate()
    offline()
    disconnect(g_game, { onGameStart = online, onGameEnd = offline })
    for _, key in pairs(boundKeys) do
        pcall(g_keyboard.unbindKeyDown, key)
    end
    boundKeys = {}

    if helperButton then
        helperButton:destroy()
        helperButton = nil
    end
    if assignWindow then
        assignWindow:destroy()
        assignWindow = nil
    end
    if chooseGrabber then
        chooseGrabber:destroy()
        chooseGrabber = nil
    end
    if helperWindow then
        helperWindow:destroy()
        helperWindow = nil
    end
end
