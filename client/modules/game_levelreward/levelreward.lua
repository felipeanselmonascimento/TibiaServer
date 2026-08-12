-- Caixa de presente de recompensa de level (estilo RubinOT).
-- Protocolo por extended opcode (string simples, sem json — o servidor do Canary nao tem json):
--   S->C  "show|<recommendedIndex>"   (mostra o presente; recIdx = arma da vocacao do char)
--   S->C  "hide"
--   C->S  "claim|<index>"
-- A lista de armas (uma por vocacao) e' FIXA e na MESMA ordem no servidor
-- (data/scripts/creaturescripts/custom/level_reward_gift.lua). Layout da janela reconstruido
-- do binario deles (exerciseSelectionWindow).

local OPCODE = 56

-- ordem TEM que casar com OPTIONS do script do servidor
local WEAPONS = {
    { item = 28557, name = "Wand" },    -- Sorcerer
    { item = 28556, name = "Rod" },     -- Druid
    { item = 28555, name = "Bow" },     -- Paladin
    { item = 28552, name = "Sword" },   -- Knight
    { item = 50293, name = "Wraps" },   -- Monk
}

local giftButton
local chooseWindow
local recommendedIndex
local selectedIndex

-- estado mandado pelo servidor; o "show" pode chegar antes de o online() criar o botao
-- (o servidor manda direto no onLogin), entao guarda aqui e o online() aplica
local giftShown = false

function onExtendedOpcode(protocol, opcode, buffer)
    local action, arg = buffer:match("^(%a+)|?(%-?%d*)")

    if action == "show" then
        recommendedIndex = tonumber(arg)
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

    local slots = chooseWindow.slotsPanel:getChildren()

    for i, slot in ipairs(slots) do
        -- realce por tingir a moldura de azul (o item continua por cima, nao some)
        slot.border:setImageColor(i == index and "#5aa0ff" or "#ffffff")
    end

    chooseWindow.confirmButton:setEnabled(true)
end

function openChoose()
    if chooseWindow then
        closeChoose()
    end

    chooseWindow = g_ui.createWidget("RewardChooseWindow", rootWidget)
    chooseWindow.hint:setText("Choose one exercise weapon bound on your character.")
    selectedIndex = nil

    for i, opt in ipairs(WEAPONS) do
        local slot = g_ui.createWidget("RewardWeaponSlot", chooseWindow.slotsPanel)

        slot.border.item:setItemId(opt.item)
        slot.border.item:setShowCount(false)
        slot.name:setText(opt.name)
        slot.recommended:setVisible(i == recommendedIndex)

        slot.onMousePress = function()
            selectSlot(i)

            return true
        end
    end

    if recommendedIndex and WEAPONS[recommendedIndex] then
        selectSlot(recommendedIndex)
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
