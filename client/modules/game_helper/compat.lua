-- Camada de compatibilidade RubinOT -> nosso client (mehah/otclient).
-- O game_helper.lua foi redecompilado do bytecode do RubinOT e assume APIs do
-- client deles; este script preenche as diferencas SEM tocar no resto do jogo:
-- o que e seguro adicionar de forma aditiva vai no objeto real, o resto fica
-- sombreado so no ambiente sandboxed deste modulo.

-- ===== gamelib/util.lua deles: traducao de vocacao (id de rede -> id de lista) =====
function translateVocation(voc)
    if voc == 1 or voc == 11 then
        return 8
    elseif voc == 2 or voc == 12 then
        return 7
    elseif voc == 3 or voc == 13 then
        return 5
    elseif voc == 4 or voc == 14 then
        return 6
    elseif voc == 5 or voc == 15 then
        return 9
    end

    return 0
end

function translateVocationName(voc)
    if voc == 1 or voc == 11 then
        return 'Knight'
    elseif voc == 2 or voc == 12 then
        return 'Paladin'
    elseif voc == 3 or voc == 13 then
        return 'Sorcerer'
    elseif voc == 4 or voc == 14 then
        return 'Druid'
    elseif voc == 5 or voc == 15 then
        return 'Monk'
    end

    return 'Rookie'
end

-- ===== Aditivos no objeto real (inofensivos para os outros modulos) =====

-- doThing(bool): marcador interno do client deles em volta de acoes automaticas; sem equivalente aqui
if not g_game.doThing then
    function g_game.doThing()
    end
end

-- talkOnPosition(words, pos): extensao de protocolo deles (cast em posicao); o Canary nao tem — cai no talk normal
if not g_game.talkOnPosition then
    function g_game.talkOnPosition(words, pos)
        g_game.talk(words)
    end
end

-- getActionTimer(): cooldown global de acao do client deles (>180ms = ocupado, pula o tick).
-- Sem esse sinal aqui; devolver 0 deixa o ritmo por conta dos cooldowns de magia (onSpellCooldown funciona no Canary)
if not g_ui.getActionTimer then
    function g_ui.getActionTimer()
        return 0
    end
end

-- setInputLockWidget(w): trava modal de input. Existe de verdade em C++ agora
-- (g_ui.setInputLockWidget, UIManager), mas o RubinOT expoe em g_client e o
-- game_helper foi portado chamando assim -- este alias so' encaminha.
if not g_client.setInputLockWidget then
    function g_client.setInputLockWidget(widget)
        if g_ui.setInputLockWidget then
            g_ui.setInputLockWidget(widget)
        elseif widget then
            widget:focus()
        end
    end
end

-- nomes deles para o esquema de icones de magia (nosso indice de clip e o clientId)
Spells.getImageClipNormal = Spells.getImageClipNormal or Spells.getImageClip
SpelllistSettings.Default.iconsFolder = SpelllistSettings.Default.iconsFolder or SpelllistSettings.Default.iconFile

-- No RubinOT SpellInfo id == clientId; aqui divergem (ex.: Haste id 6, clientId 100 —
-- e clientId 6 e o Intense Healing!). O modulo sempre guarda o .id, entao a busca
-- "por clientId" do port precisa resolver por .id primeiro (sombra so neste modulo).
local realSpells = Spells

Spells = setmetatable({
    getSpellByClientId = function(spellId)
        spellId = tonumber(spellId)

        if not spellId then
            return nil
        end

        return realSpells.getSpellDataById(spellId) or realSpells.getSpellByClientId(spellId)
    end
}, { __index = realSpells })

-- duracao dos hastes (campo 'duration' do SpellInfo deles; o nosso nao tem)
hasteSpellDurations = {
    [6] = 33000, -- Haste (utani hur)
    [39] = 22000, -- Strong Haste (utani gran hur)
    [131] = 5000, -- Charge (utani tempo hur)
    [134] = 10000 -- Swift Foot (utamo tempo san)
}

-- isInPz/isInProtectionZone do client deles: aqui o estado de PZ vem do bitmask de states
if not Player.isInProtectionZone then
    function Player:isInProtectionZone()
        return bit.band(self:getStates(), PlayerStates.Pz) > 0
    end
end

if not Player.isInPz then
    Player.isInPz = Player.isInProtectionZone
end

-- getSpells(): lista de magias aprendidas que o server manda no basic data (0x9F).
-- O C++ guarda em LocalPlayer::m_spells, mas o bind pro Lua so existe a partir do commit
-- que adicionou `getSpells` em luafunctions.cpp — sem ele o modulo estourava ao montar a
-- janela "Assign Spell" (lista vazia e botoes sem handler). Fallback para binario antigo:
-- aproxima "aprendida" por vocacao + level, que e o mesmo filtro que o server aplica
-- (perde so as magias que precisam ser compradas em NPC).
if not LocalPlayer.getSpells then
    function LocalPlayer:getSpells()
        local spells = {}
        local vocation = translateVocation(self:getVocation())
        local level = self:getLevel()

        for _, spell in pairs(modules.gamelib.SpellInfo.Default) do
            if table.contains(spell.vocations, vocation) and level >= (spell.level or 0) then
                table.insert(spells, spell.id)
            end
        end

        return spells
    end
end

-- tooltip rica de magia do client deles; aproximamos com tooltip simples
if not UIWidget.setSpellPreviewTooltipById then
    function UIWidget:setSpellPreviewTooltipById(spellId, text)
        if text then
            self:setTooltip(text)
        end
    end
end

-- updateGrabber(widget, cursor): re-registro do grabber de mouse deles; nosso fluxo
-- de mira (grabMouse + pushCursor) nao precisa
if not g_mouse.updateGrabber then
    function g_mouse.updateGrabber()
    end
end

-- singleton C++ 'Helper' do client deles; so o changeGold e usado (troca pilhas de 100
-- gold/platinum, que e como o servidor converte). No 15.25 as moedas sao 'multiuse'
-- no appearances.dat e o Canary recusa use simples de item multiuse ("You cannot use
-- this object") antes de chegar na action — tem que ser use-with; o alvo e a propria
-- pilha (o script change_gold.lua do servidor ignora o alvo).
Helper = Helper or {
    changeGold = function()
        for _, container in pairs(g_game.getContainers()) do
            for _, item in ipairs(container:getItems()) do
                local id = item:getId()

                if (id == 3031 or id == 3035) and item:getCount() == 100 then
                    g_game.useWith(item, item)

                    return
                end
            end
        end
    end
}

-- ===== Sombreamentos locais ao modulo =====

m_interface = modules.game_interface

-- modules.client_login (auto-reconnect) e modules.game_party_list nao existem aqui;
-- game_actionbar existe mas sem isHotkeyUsedByChat
local realModules = modules
local moduleOverrides = {
    client_login = {
        saveAutoReconnect = function(characterName, enabled)
            g_settings.set('helper-autoreconnect-' .. tostring(characterName), enabled)
        end
    },
    game_party_list = {
        -- versao deles: criaturas do party a ate 9 sqm; aproximamos pelos spectators visiveis
        getUpcomingPartyMembers = function()
            local members = {}
            local player = g_game.getLocalPlayer()

            if not player then
                return members
            end

            for _, creature in ipairs(g_map.getSpectators(player:getPosition(), false)) do
                if creature:isPlayer() and creature:isPartyMember() then
                    table.insert(members, creature)
                end
            end

            return members
        end
    }
}

modules = setmetatable({}, {
    __index = function(_, name)
        if moduleOverrides[name] then
            return moduleOverrides[name]
        end

        local mod = realModules[name]

        if name == 'game_actionbar' and mod and not mod.isHotkeyUsedByChat then
            return setmetatable({
                isHotkeyUsedByChat = function()
                    return false
                end
            }, { __index = mod })
        end

        return mod
    end
})

-- ===== Sistema de hotkey-sets do client deles (Options/KeyBind/KeyBinds/m_settings) =====
-- Stubs: a janela de atribuicao abre e fecha sem erro; a persistencia via hotkey-set deles nao existe aqui
blockedKeys = {}

Options = {
    isChatOnEnabled = false,
    currentHotkeySetName = 'Default',
    removeActionHotkey = function()
    end,
    updateGeneralHotkey = function()
    end,
    removeHotkey = function()
    end
}

KeyBind = {
    getKeyBind = function()
        return nil
    end,
    getKeyBindByHotkey = function()
        return nil
    end
}

KeyBinds = {
    hotkeyIsUsed = function()
        return false
    end,
    setupAndReset = function()
    end
}

m_settings = {
    CustomHotkeys = {
        checkAndRemoveUsedHotkey = function()
        end
    }
}

-- No RubinOT o liga/desliga do helper vem do sistema de hotkeys deles (padrao Pause Break)
g_keyboard.bindKeyDown('Pause', function()
    if g_game.isOnline() and botStatus then
        botStatus()
    end
end)
