-- Camada de compatibilidade do porte do RubinOT.
--
-- O client deles injeta 'm_interface' e 'm_settings' no sandbox de todo modulo; o
-- otclient do mehah so injeta 'modules' (= package.loaded), entao sem isto o init()
-- morre na primeira linha. Mesmo shim do game_helper/compat.lua.

-- ===== m_interface = modules.game_interface =====
--
-- Resolucao preguicosa: le sempre o estado atual do game_interface (gameMapPanel e
-- companhia so sao atribuidos no init() dele).
--
-- Diferenca de API: la os paineis laterais sao listas ('gameLeftPanels'); aqui e um
-- painel de cada lado, com os extras controlados por opcao (showLeftExtraPanel).

local pluralPanels = {
    gameLeftPanels = 'gameLeftPanel',
    gameRightPanels = 'gameRightPanel'
}

m_interface = setmetatable({}, {
    __index = function(_, key)
        local interface = modules.game_interface
        if not interface then
            return nil
        end

        return interface[pluralPanels[key] or key]
    end
})

-- ===== bindings de g_game que so existem no client deles =====
--
-- Extensoes de protocolo do RubinOT; o Canary nao responde a nenhuma. O talkOnPosition e
-- o unico com equivalente aproximado: vira um talk normal (a posicao e um extra deles).

local realGame = g_game

local gameFallback = {
    doThing = function() end,
    requestHotkeyItems = function() end,
    sendEquipmentPreset = function() end,

    talkOnPosition = function(message)
        if message and message ~= '' then
            return realGame.talk(message)
        end
    end
}

g_game = setmetatable({}, {
    __index = function(_, key)
        local value = realGame[key]

        if value ~= nil then
            return value
        end

        return gameFallback[key]
    end
})

-- ===== preset de equipamento: inventario e constantes =====
--
-- O 'assignEquipment' comeca chamando modules.game_inventory.getInventoryPanel(), que nao
-- existe aqui. Como ele morria na PRIMEIRA linha util, as atribuicoes de
-- contentPanel.apply.onClick e contentPanel.close.onClick (mais abaixo na mesma funcao)
-- nunca rodavam -- por isso Apply, Close e Copy pareciam todos mortos.
--
-- La os slots do inventario se chamam slot1..slot10; aqui tem nome. O preset so usa o
-- painel para resolver recursiveGetChildById('slotN'), entao um adaptador basta.

local inventorySlotById = {
    [1] = 'helmet',   -- CONST_SLOT_HEAD
    [2] = 'amulet',   -- CONST_SLOT_NECKLACE
    [3] = 'backpack', -- CONST_SLOT_BACKPACK
    [4] = 'armor',    -- CONST_SLOT_ARMOR
    [5] = 'shield',   -- CONST_SLOT_RIGHT
    [6] = 'sword',    -- CONST_SLOT_LEFT
    [7] = 'legs',     -- CONST_SLOT_LEGS
    [8] = 'boots',    -- CONST_SLOT_FEET
    [9] = 'ring',     -- CONST_SLOT_RING
    [10] = 'tools'    -- CONST_SLOT_AMMO
}

-- O inventario tem duas montagens (onPanel normal, offPanel encolhido) com os mesmos ids;
-- vale a que estiver visivel.
local function inventoryUi()
    local inventory = package.loaded.game_inventory
    local controller = inventory and inventory.inventoryController
    local ui = controller and controller.ui

    if not ui then
        return nil
    end

    if ui.offPanel and ui.offPanel:isVisible() then
        return ui.offPanel
    end

    return ui.onPanel or ui
end

local inventoryPanelAdapter = {
    recursiveGetChildById = function(_, id)
        local ui = inventoryUi()

        if not ui then
            return nil
        end

        local slot = tonumber(string.match(tostring(id), '^slot(%d+)$') or '')
        local name = slot and inventorySlotById[slot]

        if not name then
            return ui:recursiveGetChildById(id)
        end

        -- O nosso MainInventoryItem e um UIWidget-moldura; quem tem getItem/getItemId/
        -- getTier e o UIItem filho de id 'item'. E esse que o preset espera receber.
        local slotPanel = ui:recursiveGetChildById(name)

        return slotPanel and slotPanel:getChildById('item') or slotPanel
    end
}

-- Os mesmos nove do gamelib/const.lua deles (a mochila, slot 3, fica de fora: o
-- assignEquipment trata dela em separado).
EquipmentPresetSlots = { 1, 2, 4, 5, 6, 7, 8, 9, 10 }

-- ===== restricao de vocacao do item =====
--
-- No client deles 'marketData.restrictVocation' e uma LISTA de vocacoes; aqui e um bitmask
-- (uint16 em staticdata.h), entao o '#restrictVocation' do isValidEquipSlot estourava com
-- "attempt to get length of a number value". Mesma logica que o nosso game_proficiency ja
-- usa para essa diferenca.

function vocationRestrictionAllows(restrictVocation, playerVocation)
    if not restrictVocation or restrictVocation == 0 then
        return true
    end

    if type(restrictVocation) == 'table' then
        if #restrictVocation == 0 then
            return true
        end

        return table.contains(restrictVocation, playerVocation)
    end

    local bitMask = playerVocation > 0 and Bit.bit(playerVocation) or 0

    return bitMask > 0 and Bit.hasBit(restrictVocation, bitMask)
end

-- ===== outras constantes/funcoes do gamelib e corelib deles =====

MouseTouch = 4

PassiveAbilities = {
    {
        name = 'Gift of Life',
        type = 'Passive',
        exhaustion = 108000000,
        icon = '/images/game/spells/passiveability-icons-32x32'
    }
}

-- teclas que a captura de hotkey recusa
blockedKeys = {
    'Up', 'Left', 'Right', 'Down',
    'NEnd', 'NDown', 'NPgDown', 'NLeft', 'NRight', 'NHome', 'NUp', 'NPgUp',
    'Alt+F4'
}

-- Binding C++ deles: entrega o texto para a janela de NPC aberta e devolve true se ela
-- consumiu. Sem equivalente aqui; false mantem o comportamento normal (o botao fala a
-- mensagem pelo g_game.talk).
function insertMessage()
    return false
end

-- ===== table.empty recursivo =====
--
-- O corelib do RubinOT tem um table.empty **profundo**: uma tabela que so contem tabelas
-- vazias conta como vazia. O nosso e raso (next(t) == nil). O actionbar depende disso 34
-- vezes -- em especial no updateButton:
--
--     local multiActions = mapping and mapping.actionsetting.multiActions or {{},{},{}}
--     if multiActions and not table.empty(multiActions) then  -- vira multi-acao
--
-- Sem a versao profunda, o fallback {{},{},{}} conta como cheio e TODO botao com acao
-- vira multi-acao: marcador amarelo no canto, "Edit Multi-Action" no menu e a pilha de
-- slots III/II/I aparecendo sozinha.
--
-- Sombreado so aqui: o resto do client e do mehah e espera a semantica rasa.

local realTable = table

local function emptyDeep(value)
    if type(value) ~= 'table' then
        return true
    end

    for _, item in pairs(value) do
        if type(item) == 'table' then
            if not emptyDeep(item) then
                return false
            end
        else
            return false
        end
    end

    return true
end

table = setmetatable({ empty = emptyDeep }, { __index = realTable })

-- ===== HotkeyShortcuts / translateDisplayHotkey =====
--
-- Abrevia a tecla para caber na etiqueta do botao (o gamelib/util.lua deles). O grosso da
-- tabela e mecanico -- Ctrl+F7 -> CF7, Shift+F7 -> SF7, Ctrl+Alt+F7 -> CAF7 --, entao os
-- 66 casos regulares sao gerados e so os irregulares ficam escritos.

HotkeyShortcuts = {
    Delete = 'Del',
    Insert = 'Ins',
    Escape = 'Esc',
    PageUp = 'PgUp',
    ['Ctrl+PageUp'] = 'CPgUp',
    ['Shift+PageUp'] = 'SPgUp',
    ['Alt+PageUp'] = 'APgUp',
    ['Num+Plus'] = 'N+',
    ['Num+Enter'] = 'NEnter',
    ['Num+/'] = 'N/',
    ['Num+*'] = 'N*',
    ['Num+-'] = 'N-',
    ['Num+,'] = 'N,',
    HalfQuote = "'",
    Mouse4 = 'MB4',
    Mouse5 = 'MB5',
    MouseUp = 'MUp',
    MouseDown = 'MDown'
}

for index = 1, 24 do
    HotkeyShortcuts['Ctrl+F' .. index] = 'CF' .. index
    HotkeyShortcuts['Shift+F' .. index] = 'SF' .. index
    HotkeyShortcuts['Ctrl+Alt+F' .. index] = 'CAF' .. index
end

function translateDisplayHotkey(hotkey)
    if not hotkey then
        return hotkey
    end

    if HotkeyShortcuts[hotkey] then
        return HotkeyShortcuts[hotkey]
    end

    if string.len(hotkey) > 5 then
        return '...' .. string.sub(hotkey, string.len(hotkey) - 2)
    end

    return hotkey
end

-- ===== smartList =====
--
-- Pares "item desativado -> item ativado" (aneis e amuletos: life ring 3052 <-> life ring
-- ativo 3089). O actionbar usa para o botao alternar entre os dois. Vem do gamelib/
-- const.lua do RubinOT; o nosso gamelib nao tem.

smartList = {
    [39233] = 39234,
    [22061] = 22134,
    [23529] = 23530,
    [30344] = 30345,
    [3052] = 3089,
    [3051] = 3088,
    [23533] = 23534,
    [32621] = 32635,
    [3097] = 3099,
    [31557] = 31616,
    [30345] = 30344,
    [3093] = 3096,
    [39180] = 39181,
    [30342] = 30343,
    [23531] = 23532,
    [3053] = 3090,
    [6299] = 6300,
    [24790] = 24717,
    [50150] = 50151,
    [50152] = 50153,
    [6529] = 3549,
    [9019] = 9018,
    [39186] = 39187,
    [50147] = 50148,
    [3050] = 3087,
    [50154] = 50155,
    [23544] = 23528,
    [3091] = 3094,
    [39183] = 39184,
    [23543] = 23527,
    [30403] = 30402,
    [23542] = 23526,
    [2203] = 2166,
    [23477] = 23476,
    [908] = 908,
    [39177] = 39178,
    [24717] = 24790,
    [23474] = 23475,
    [12669] = 12670,
    [16114] = 16264,
    [9392] = 9393,
    [3049] = 3086,
    [3098] = 3100,
    [3092] = 3095
}

-- ===== LocalPlayer:isInstanceActive =====
--
-- Metodo C++ do client deles (marca o feitico com instancia/aura ativa no personagem).
-- O Canary nao manda esse estado, entao a mira "feitico ativo" do botao fica sempre
-- apagada. Stub porque nao ha o que consultar, nao porque nao interesse.

if not LocalPlayer.isInstanceActive then
    function LocalPlayer:isInstanceActive()
        return false
    end
end

-- ===== numtostr =====
--
-- Helper do corelib deles: numero inteiro nao sai com casa decimal ("3s", nao "3.0s").
-- No LuaJIT nao ha math.type, entao o teste e pelo resto da divisao.

function numtostr(value)
    if type(value) ~= 'number' then
        return tostring(value)
    end

    if value % 1 == 0 then
        return string.format('%d', value)
    end

    return tostring(value)
end

-- ===== icone de feitico =====
--
-- Modelos diferentes: la o feitico guarda um NOME de icone e a tabela SpellIcons traduz
-- para o indice do clip; aqui o indice E o clientId (o game_spelllist faz
-- getImageClip(tonumber(info.clientId))) e o campo 'icon' do SpellInfo esta vazio nos 186
-- feiticos.
--
-- Os 8 pontos do actionbar indexam por 'SpellIcons[spell.icon][1]'. Com icon = '' isso
-- dava tonumber('') -> 0 em todos, e a janela de Assign Spell mostrava o MESMO icone para
-- a lista inteira. Por isso o 'icon' e normalizado uma vez aqui, e nao so no caminho do
-- getSpellDataByParamWords. Ninguem mais le esse campo (so uma mensagem de erro do
-- spelllist, que ja usa o clientId de qualquer forma).

SpelllistSettings.Default.iconsFolder = SpelllistSettings.Default.iconFile

for _, profileSpells in pairs(SpellInfo) do
    for _, spell in pairs(profileSpells) do
        if spell.icon == nil or spell.icon == '' then
            spell.icon = spell.clientId
        end
    end
end

SpellIcons = setmetatable({}, {
    __index = function(_, iconKey)
        return { tonumber(iconKey) or 0 }
    end
})

local realSpells = Spells

Spells = setmetatable({
    getImageClipNormal = function(indexClip, profile)
        return realSpells.getImageClip(indexClip, profile)
    end
}, { __index = realSpells })

-- ===== m_settings = modules.client_settings =====
--
-- getOption e CustomHotkeys existem la; o resto mora no Options do corelib (motor de
-- hotkeys portado do RubinOT).

local settingsFallback = {
    hotkeyIsUsed = function(keysequence, chatKey, setName)
        return Options.hotkeyIsUsed(keysequence, chatKey, setName)
    end,
    removeCustomHotkey = function(keysequence)
        return Options.clearHotkey(keysequence)
    end
}

m_settings = setmetatable({}, {
    __index = function(_, key)
        local settings = modules.client_settings
        local value = settings and settings[key]

        if value ~= nil then
            return value
        end

        return settingsFallback[key]
    end
})

-- ===== modules.game_inventory.getInventoryPanel =====
--
-- Fica por ultimo: o m_interface/m_settings acima leem 'modules' na hora da chamada, entao
-- pegam este proxy sem problema.

local realModules = modules

local moduleOverrides = {
    game_inventory = setmetatable({
        getInventoryPanel = function()
            return inventoryPanelAdapter
        end
    }, { __index = function(_, key)
        return realModules.game_inventory and realModules.game_inventory[key]
    end })
}

modules = setmetatable({}, {
    __index = function(_, name)
        return moduleOverrides[name] or realModules[name]
    end
})
