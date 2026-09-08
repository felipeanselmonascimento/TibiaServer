-- Presentes do personagem (caixa dourada brilhando no canto do mapa, estilo RubinOT).
--
-- Cada presente e' uma entrada de GIFTS: quem e' elegivel, o que entrega. O servidor manda a
-- lista dos pendentes no login, ao subir de level e depois de cada entrega; o client mostra a
-- caixa enquanto houver algum e, ao "pegar", o item nasce na PURSE (Store Inbox) do personagem,
-- igual a uma compra da loja (owner + atributo STORE: so' o dono usa, nao vai a market/trade).
--
-- Presentes de hoje:
--   exercise  level 15: escolhe UMA exercise weapon (7 opcoes, a da vocacao vem "Recommended")
--             com CHARGES cargas — storage 45001 marca a entrega
--   pouch     Loot Pouch (23721): a bolsa do loot; elegivel enquanto o personagem nao tiver uma
--
-- Protocolo (extended opcode 56, string simples; o Canary nao tem json):
--   S->C  "gifts|<key>[:<a>[:<b>]];..."   pendentes (exercise:<recIdx>:<charges>; pouch)
--   S->C  "show|<recommendedIndex>|<charges>"  (compat: client desktop, so' o exercise)
--   S->C  "hide"                                (compat: exercise entregue)
--   C->S  "claim|<index>"   escolha da exercise weapon
--   C->S  "take|<key>"      pega um presente sem escolha (pouch)
--   C->S  "list"            pede a lista de novo
-- A ordem de OPTIONS TEM que casar com WEAPONS dos clients (desktop: modules/game_levelreward;
-- web: webclient GiftsWindow).

local OPCODE = 56
local REWARD_LEVEL = 15
local STORAGE = 45001
-- carga da arma entregue (so a do presente — nao mexe nas exercise weapons da loja)
local CHARGES = 5000
local POUCH_ID = 23721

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

-- ---- catalogo de presentes ----
local GIFTS = {
    {
        key = "exercise",
        eligible = function(player)
            return player:getLevel() >= REWARD_LEVEL and player:getStorageValue(STORAGE) < 1
        end,
        wire = function(player)
            return string.format("exercise:%d:%d", recommendedIndex(player), CHARGES)
        end,
        -- entrega pelo "claim|<index>" (escolha), nao pelo "take"
    },
    {
        key = "pouch",
        eligible = function(player)
            return player:getLootPouch() == nil
        end,
        wire = function()
            return "pouch"
        end,
        take = function(player)
            if not player:addItemStoreInbox(POUCH_ID, 1, false, true) then
                return false
            end
            player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your Loot Pouch has been delivered to your purse. The loot of what you kill goes into it.")
            return true
        end,
    },
}

local function giftByKey(key)
    for _, g in ipairs(GIFTS) do
        if g.key == key then
            return g
        end
    end
    return nil
end

local function isExerciseEligible(player)
    return GIFTS[1].eligible(player)
end

-- lista dos pendentes (webclient) + o show/hide do exercise (client desktop)
local function sendGifts(player)
    local parts = {}
    for _, g in ipairs(GIFTS) do
        if g.eligible(player) then
            table.insert(parts, g.wire(player))
        end
    end
    sendOpcode(player, "gifts|" .. table.concat(parts, ";"))
    if isExerciseEligible(player) then
        sendOpcode(player, "show|" .. recommendedIndex(player) .. "|" .. CHARGES)
    end
end

-- Global de proposito: outro script (autopilot, ao dar a pouch por conta propria) avisa que a
-- lista mudou, e o client tira a caixinha.
function GiftsRefresh(player)
    if player then
        sendGifts(player)
    end
end

-- ---- onExtendedOpcode: claim (escolha), take (presente direto), list ----
local giftOpcode = CreatureEvent("LevelRewardGift")

function giftOpcode.onExtendedOpcode(player, opcode, buffer)
    if opcode ~= OPCODE then
        return true
    end

    local action, arg = buffer:match("^(%a+)|?([%w_%-]*)")

    if action == "list" then
        sendGifts(player)
        return true
    end

    if action == "take" then
        local gift = giftByKey(arg)
        if gift and gift.take and gift.eligible(player) and gift.take(player) then
            player:getPosition():sendMagicEffect(CONST_ME_GIFT_WRAPS)
        end
        sendGifts(player)
        return true
    end

    if action ~= "claim" then
        return true
    end

    if not isExerciseEligible(player) then
        sendGifts(player)
        return true
    end

    local index = tonumber(arg)

    if not index or not OPTIONS[index] then
        return true
    end

    -- Entrega igual a da loja: na Store Inbox (purse), com owner + atributo STORE —
    -- "bound on your character", nao vai a market/trade e so o dono usa. O amount aqui
    -- vira as charges; o addItem de antes dava 1 charge (subType default).
    local delivered = player:addItemStoreInbox(OPTIONS[index].item, CHARGES, false, true)

    if not delivered then
        return true
    end

    player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Your exercise weapon has been delivered to your purse.")
    player:setStorageValue(STORAGE, 1)
    sendOpcode(player, "hide")
    player:getPosition():sendMagicEffect(CONST_ME_GIFT_WRAPS)
    sendGifts(player)

    return true
end

giftOpcode:register()

-- ---- onLogin: registra os eventos e manda os presentes pendentes ----
local giftLogin = CreatureEvent("LevelRewardGiftLogin")

function giftLogin.onLogin(player)
    player:registerEvent("LevelRewardGift")
    player:registerEvent("LevelRewardGiftAdvance")

    -- manda direto: o pacote entra na stream DEPOIS dos pacotes de login, e o client
    -- guarda o estado se o botao ainda nao existir — nao precisa de delay
    sendGifts(player)

    return true
end

giftLogin:register()

-- ---- onAdvance: dispara ao atingir o level ----
local giftAdvance = CreatureEvent("LevelRewardGiftAdvance")

function giftAdvance.onAdvance(player, skill, oldLevel, newLevel)
    if skill == SKILL_LEVEL and newLevel >= REWARD_LEVEL and oldLevel < REWARD_LEVEL then
        sendGifts(player)
    end

    return true
end

giftAdvance:register()
