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

local giftButton
local chooseWindow
local recommendedIndex
local rewardCharges = 500
local selectedIndex

-- estado mandado pelo servidor; o "show" pode chegar antes de o online() criar o botao
-- (o servidor manda direto no onLogin), entao guarda aqui e o online() aplica
local giftShown = false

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

function showGift()
    giftShown = true

    if giftButton then
        giftButton:setVisible(true)
    end
end

function hideGift()
    giftShown = false

    if giftButton then
        giftButton:setVisible(false)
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
    if not giftButton then
        local mapPanel = modules.game_interface.getMapPanel()

        if not mapPanel then
            return
        end

        giftButton = g_ui.createWidget("GiftMapButton", mapPanel)
        giftButton:addAnchor(AnchorBottom, "parent", AnchorBottom)
        giftButton:addAnchor(AnchorLeft, "parent", AnchorLeft)
        giftButton:setMarginBottom(20)
        giftButton:setMarginLeft(16)
        giftButton.onClick = onGiftClick
    end

    giftButton:setVisible(giftShown)
end

function offline()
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

    if giftButton then
        giftButton:destroy()

        giftButton = nil
    end
end
