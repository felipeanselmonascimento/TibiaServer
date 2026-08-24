-- Caixa de presente de recompensa de level (estilo RubinOT).
-- No level REWARD_LEVEL o servidor manda o client mostrar o presente no mapa; ao clicar, o
-- player escolhe uma arma (uma por vocacao, a da vocacao dele vem "Recommended"); a escolha
-- volta por extended opcode e o servidor entrega o item, marcando o storage pra nao repetir.
--
-- Protocolo (extended opcode 56, string simples; o Canary nao tem json):
--   S->C  "show|<recommendedIndex>|<charges>"
--   S->C  "hide"
--   C->S  "claim|<index>"
-- A ordem de OPTIONS TEM que casar com WEAPONS do client (modules/game_levelreward).
-- Como no RubinOT, TODAS as exercise weapons aparecem; a "Recommended" e' a da
-- vocacao (knight: a da skill mais alta entre sword/club/axe).

local OPCODE = 56
local REWARD_LEVEL = 15
local STORAGE = 45001

-- Mesma ordem do client.
local OPTIONS = {
    { item = 28557 }, -- Exercise Wand   (Sorcerer)
    { item = 28556 }, -- Exercise Rod    (Druid)
    { item = 28555 }, -- Exercise Bow    (Paladin)
    { item = 28552 }, -- Exercise Sword  (Knight)
    { item = 28554 }, -- Exercise Club   (Knight)
    { item = 28553 }, -- Exercise Axe    (Knight)
    { item = 50293 }, -- Exercise Wraps  (Monk)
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

    if baseVoc == 1 then
        return 1 -- wand
    elseif baseVoc == 2 then
        return 2 -- rod
    elseif baseVoc == 3 then
        return 3 -- bow
    elseif baseVoc == 4 then
        -- knight: a arma da skill mais alta ("recommended for your vocation and skill")
        local best, bestSkill = 4, player:getSkillLevel(SKILL_SWORD)
        local club = player:getSkillLevel(SKILL_CLUB)
        local axe = player:getSkillLevel(SKILL_AXE)

        if club > bestSkill then
            best, bestSkill = 5, club
        end

        if axe > bestSkill then
            best = 6
        end

        return best
    elseif baseVoc == 9 then
        return 7 -- wraps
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

    local recIdx = recommendedIndex(player)
    local charges = ItemType(OPTIONS[recIdx].item):getCharges()
    sendOpcode(player, "show|" .. recIdx .. "|" .. charges)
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

    -- Entrega igual a da loja: na Store Inbox (purse), com owner + atributo STORE —
    -- "bound on your character", nao vai a market/trade e so o dono usa. O amount aqui
    -- vira as charges (500 do items.xml); o addItem de antes dava 1 charge (subType default).
    local itemId = OPTIONS[index].item
    local delivered = player:addItemStoreInbox(itemId, ItemType(itemId):getCharges(), false, true)

    if not delivered then
        return true
    end

    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your exercise weapon has been delivered to your Store Inbox.")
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

    -- manda direto: o pacote entra na stream DEPOIS dos pacotes de login, e o client
    -- guarda o estado se o botao ainda nao existir — nao precisa de delay
    sendShow(player)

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
