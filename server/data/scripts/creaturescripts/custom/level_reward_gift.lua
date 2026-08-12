-- Caixa de presente de recompensa de level (estilo RubinOT).
-- No level REWARD_LEVEL o servidor manda o client mostrar o presente no mapa; ao clicar, o
-- player escolhe uma arma (uma por vocacao, a da vocacao dele vem "Recommended"); a escolha
-- volta por extended opcode e o servidor entrega o item, marcando o storage pra nao repetir.
--
-- Protocolo (extended opcode 56, string simples; o Canary nao tem json):
--   S->C  "show|<recommendedIndex>"
--   S->C  "hide"
--   C->S  "claim|<index>"
-- A ordem de OPTIONS TEM que casar com WEAPONS do client (modules/game_levelreward).

local OPCODE = 56
local REWARD_LEVEL = 15
local STORAGE = 45001

-- index -> { voc base, item do servidor }. Mesma ordem do client.
local OPTIONS = {
    { voc = 1, item = 28557 }, -- Sorcerer  Exercise Wand
    { voc = 2, item = 28556 }, -- Druid     Exercise Rod
    { voc = 3, item = 28555 }, -- Paladin   Exercise Bow
    { voc = 4, item = 28552 }, -- Knight    Exercise Sword
    { voc = 9, item = 50293 }, -- Monk      Exercise Wraps
}

-- Envio cru (0x32 = GameServerExtendedOpcode): o helper Player:sendExtendedOpcode recusa
-- quando o client se apresenta com OS fora da faixa otclient (mesmo motivo do huntfinder).
local function sendOpcode(player, buffer)
    local msg = NetworkMessage()
    msg:addByte(0x32)
    msg:addByte(OPCODE)
    msg:addString(buffer, "levelReward - buffer")
    msg:sendToPlayer(player)
    msg:delete()
end

local function recommendedIndex(player)
    local baseVoc = player:getVocation():getBaseId()

    for i, opt in ipairs(OPTIONS) do
        if opt.voc == baseVoc then
            return i
        end
    end

    return 1
end

local function isEligible(player)
    return player:getLevel() >= REWARD_LEVEL and player:getStorageValue(STORAGE) < 1
end

local function sendShow(player)
    if not isEligible(player) then
        return
    end

    sendOpcode(player, "show|" .. recommendedIndex(player))
end

-- ---- onExtendedOpcode: recebe a escolha (claim) ----
local giftOpcode = CreatureEvent("LevelRewardGift")

function giftOpcode.onExtendedOpcode(player, opcode, buffer)
    if opcode ~= OPCODE then
        return true
    end

    local action, arg = buffer:match("^(%a+)|?(%-?%d*)")

    if action ~= "claim" then
        return true
    end

    if not isEligible(player) then
        return true
    end

    local index = tonumber(arg)

    if not index or not OPTIONS[index] then
        return true
    end

    player:addItem(OPTIONS[index].item, 1)
    player:setStorageValue(STORAGE, 1)
    sendOpcode(player, "hide")
    player:getPosition():sendMagicEffect(CONST_ME_GIFT_WRAPS)

    return true
end

giftOpcode:register()

-- ---- onLogin: registra os eventos e mostra o presente se ja for elegivel ----
local giftLogin = CreatureEvent("LevelRewardGiftLogin")

function giftLogin.onLogin(player)
    player:registerEvent("LevelRewardGift")
    player:registerEvent("LevelRewardGiftAdvance")

    addEvent(function(pid)
        local p = Player(pid)
        if p then
            sendShow(p)
        end
    end, 1500, player:getId())

    return true
end

giftLogin:register()

-- ---- onAdvance: dispara ao atingir o level ----
local giftAdvance = CreatureEvent("LevelRewardGiftAdvance")

function giftAdvance.onAdvance(player, skill, oldLevel, newLevel)
    if skill == SKILL_LEVEL and newLevel >= REWARD_LEVEL and oldLevel < REWARD_LEVEL then
        sendShow(player)
    end

    return true
end

giftAdvance:register()

logger.info("[LevelReward] script carregado (opcode {}, level {})", OPCODE, REWARD_LEVEL)
