-- Loot Pouch do RubinOT: recebe do server o estado da auto loot e o guarda em
-- ElyseraLootPouch, que o rubinot_compat le no Item:getLootPouchState().
--
-- O menu de contexto da pouch (modules/game_interface/gameinterface.lua ~1328,
-- portado deles) so aparece quando getLootPouchState() ~= 255, entao enquanto o
-- server nao responde a opcao fica escondida — que e o comportamento deles.
--
-- Par no servidor: data/scripts/creaturescripts/others/loot_pouch.lua.

LootPouch = LootPouch or {
    OPCODE = 116
}

function LootPouch.onOpcode(protocol, opcode, buffer)
    local state = buffer:match("^state:(%d+)$")

    if not state then
        return
    end

    -- a tabela e criada pelo rubinot_compat; daqui so se muta o conteudo
    -- (atribuicao global de modulo sandboxed nao enxergaria o _G)
    local holder = ElyseraLootPouch

    if holder then
        holder.state = tonumber(state)
    end

    -- o C++ desenha a moldura verde/vermelha em volta da bolsa (uiitem.cpp);
    -- so ele enxerga TODA tela que mostra o item, e reage ao toggle na hora
    if g_game.setLootPouch then
        g_game.setLootPouch(LOOT_POUCH_ID or 23721, tonumber(state))
    end
end

-- Modelo pull, igual ao game_marketavg: push no login se perde no takeover de
-- sessao fantasma; pedindo no onGameStart o dado chega com o client pronto.
function LootPouch.request()
    local protocol = g_game.getProtocolGame()

    if protocol then
        protocol:sendExtendedOpcode(LootPouch.OPCODE, "get")
    end
end

function LootPouch.init()
    ProtocolGame.registerExtendedOpcode(LootPouch.OPCODE, LootPouch.onOpcode)
    -- SO onGameStart. Tentou-se tambem onContainerOpen/onInventoryChange para
    -- pegar a pouch que chega depois do login, e isso QUEBROU o probe: pendurar
    -- handler em sinal muito usado e' a armadilha do "sinal truncado" (um
    -- handler que estoura cala todos os conectados depois dele). Quem avisa que
    -- a pouch chegou e' o SERVIDOR, no processItemPurchase.
    connect(g_game, {
        onGameStart = LootPouch.request
    })

    if g_game.isOnline() then
        LootPouch.request()
    end
end

function LootPouch.terminate()
    ProtocolGame.unregisterExtendedOpcode(LootPouch.OPCODE)
    disconnect(g_game, {
        onGameStart = LootPouch.request
    })

    if ElyseraLootPouch then
        ElyseraLootPouch.state = 255
    end

    if g_game.setLootPouch then
        g_game.setLootPouch(0, 255)
    end
end
