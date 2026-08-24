-- Caixa de presente de recompensa de level (estilo RubinOT).
-- Protocolo por extended opcode (string simples, sem json — o servidor do Canary nao tem json):
--   S->C  "show|<recommendedIndex>|<charges>"   (recIdx = arma da vocacao/skill do char)
--   S->C  "hide"
--   C->S  "claim|<index>"
-- A lista de armas e' FIXA e na MESMA ordem no servidor
-- (data/scripts/creaturescripts/custom/level_reward_gift.lua). Janela replicada do binario
-- deles (exerciseSelectionWindow, funcoes 140c4b260/140c4d330 do rubinot_dx.exe): todas as
-- exercise weapons aparecem (7 slots), so a da vocacao vem "Recommended".

local OPCODE = 56

-- ordem TEM que casar com OPTIONS do script do servidor
local WEAPONS = {
    { item = 28557 }, -- Wand   (Sorcerer)
    { item = 28556 }, -- Rod    (Druid)
    { item = 28555 }, -- Bow    (Paladin)
    { item = 28552 }, -- Sword  (Knight)
    { item = 28554 }, -- Club   (Knight)
    { item = 28553 }, -- Axe    (Knight)
    { item = 50293 }, -- Wraps  (Monk)
}

local chooseWindow
local recommendedIndex
local rewardCharges = 500
local selectedIndex

-- estado mandado pelo servidor; o "show" pode chegar antes do onGameStart,
-- entao guarda aqui e o online() aplica
local giftShown = false

-- O botao do mapa e' o rubinotRewardPanel do gameinterface.otui (como no RubinOT:
-- 52x52 no canto inferior direito do mapa, reward-up/down + highlight com shader).
-- O @onClick do otui chama g_game.openBonusReward() — bind C++ deles que nao existe
-- aqui — entao o online() pluga o clique no openChoose.
local function rewardPanel()
    return rootWidget:recursiveGetChildById("rubinotRewardPanel")
end

-- No client deles o C++ dimensiona o mapTemplate para o retangulo DESENHADO do
-- mapa; aqui o template preenche o gameMapPanel inteiro, entao com keep aspect
-- ratio ligado o mapa fica com bandas e o canto do painel nao e' o canto do mapa.
-- Recalcula as margens espelhando o UIMap::updateMapSize (uimap.cpp): mapa =
-- fit(dim.ratio) dentro de (paddingRect - 2), centrado.
local function updateRewardPosition()
    local panel = rewardPanel()
    local mapPanel = modules.game_interface.getMapPanel()

    if not panel or not mapPanel then
        return
    end

    local right, bottom = 5, 5

    if mapPanel.isKeepAspectRatioEnabled and mapPanel:isKeepAspectRatioEnabled() then
        local clip = mapPanel:getPaddingRect()
        local dim = mapPanel:getVisibleDimension()

        if dim and dim.height > 0 and clip.height > 2 then
            local ratio = dim.width / dim.height
            local mw, mh = clip.width - 2, clip.height - 2
            local w, h = mw, math.floor(mw / ratio + 0.5)

            if h > mh then
                h = mh
                w = math.floor(mh * ratio + 0.5)
            end

            right = math.floor((clip.width - w) / 2) + 5
            bottom = math.floor((clip.height - h) / 2) + 5
        end
    end

    panel:setMarginRight(right)
    panel:setMarginBottom(bottom)
end

function onExtendedOpcode(protocol, opcode, buffer)
    local action, arg, arg2 = buffer:match("^(%a+)|?(%-?%d*)|?(%d*)")

    if action == "show" then
        recommendedIndex = tonumber(arg)
        rewardCharges = tonumber(arg2) or 500
        showGift()
    elseif action == "hide" then
        hideGift()
    end
end

-- o "plin" de quando a caixinha aparece — no client deles a funcao que mostra o
-- rubinotRewardPanel toca /data/sounds/notify (140bb5c80 no rubinot_dx.exe);
-- canal UI = respeita o toggle/volume de "UI sounds" das opcoes
local function playNotify()
    if not g_sounds then
        return
    end

    local channel = g_sounds.getChannel((ENumericSoundType and ENumericSoundType.UI) or 1012)

    if channel then
        channel:play("/data/sounds/notify")
    end
end

function showGift()
    giftShown = true

    local panel = rewardPanel()

    if panel then
        updateRewardPosition()

        if not panel:isVisible() then
            playNotify()
        end

        panel:setVisible(true)
    end
end

function hideGift()
    giftShown = false

    local panel = rewardPanel()

    if panel then
        panel:setVisible(false)
    end

    closeChoose()
end

function selectSlot(index)
    if not chooseWindow then
        return
    end

    selectedIndex = index

    -- os widgets moram dentro do mainPanel: o atalho window.id nao desce recursivo
    local slots = chooseWindow:recursiveGetChildById("slotsPanel"):getChildren()

    -- igual ao deles: rectangle-highlight preenchendo a celula + icon-yes no canto
    for i, slot in ipairs(slots) do
        slot.selectedBorder:setVisible(i == index)
        slot.selectedIcon:setVisible(i == index)
    end

    chooseWindow:recursiveGetChildById("confirmButton"):setEnabled(true)
    chooseWindow:recursiveGetChildById("confirmButtonBorder"):setVisible(true)
end

function openChoose()
    if chooseWindow then
        closeChoose()
    end

    chooseWindow = g_ui.createWidget("RewardChooseWindow", rootWidget)
    chooseWindow:recursiveGetChildById("descriptionLabel"):setText(string.format(
        "Choose one exercise weapon with %d charged bound on your character.", rewardCharges))
    selectedIndex = nil

    local slotsPanel = chooseWindow:recursiveGetChildById("slotsPanel")

    for i, opt in ipairs(WEAPONS) do
        local slot = g_ui.createWidget("RewardWeaponSlot", slotsPanel)
        local itemWidget = slot:recursiveGetChildById("itemWidget")

        itemWidget:setItemId(opt.item)
        itemWidget:setShowCount(false)
        slot.recommendedLabel:setVisible(i == recommendedIndex)

        slot.onMousePress = function()
            selectSlot(i)

            return true
        end
    end
end

function closeChoose()
    if chooseWindow then
        chooseWindow:destroy()

        chooseWindow = nil
    end

    selectedIndex = nil
end

function confirmChoose()
    if not selectedIndex then
        return
    end

    local protocol = g_game.getProtocolGame()

    if protocol then
        protocol:sendExtendedOpcode(OPCODE, "claim|" .. selectedIndex)
    end

    closeChoose()
end

function onGiftClick()
    openChoose()
end

function online()
    local panel = rewardPanel()

    if not panel then
        return
    end

    panel.rubinotRewardBox.onClick = onGiftClick

    -- reposiciona quando o mapa muda de geometria (resize, troca de layout);
    -- connect() encadeia com o updateSize do gameinterface, nao pode atribuir direto
    local mapPanel = modules.game_interface.getMapPanel()

    if mapPanel then
        disconnect(mapPanel, { onGeometryChange = updateRewardPosition })
        connect(mapPanel, { onGeometryChange = updateRewardPosition })
    end

    updateRewardPosition()
    panel:setVisible(giftShown)
end

function offline()
    local mapPanel = modules.game_interface.getMapPanel()

    if mapPanel then
        disconnect(mapPanel, { onGeometryChange = updateRewardPosition })
    end

    hideGift()
end

function init()
    g_ui.importStyle("levelreward")

    -- registro e' de classe (sobrevive entre conexoes): registrar no online()
    -- estourava "Opcode is already taken" no segundo login e derrubava o client
    ProtocolGame.registerExtendedOpcode(OPCODE, onExtendedOpcode)

    connect(g_game, {
        onGameStart = online,
        onGameEnd = offline
    })

    if g_game.isOnline() then
        online()
    end
end

function terminate()
    disconnect(g_game, {
        onGameStart = online,
        onGameEnd = offline
    })

    pcall(function()
        ProtocolGame.unregisterExtendedOpcode(OPCODE)
    end)

    closeChoose()

    -- o painel e' do gameinterface: so esconde de volta
    local panel = rewardPanel()

    if panel then
        panel:setVisible(false)
    end
end
