-- Doacao de mapa / Improved Respawn Rate (aba Map da cyclopedia).
--
-- No RubinOT o transporte e C++ (getBoostedAreas/getMapBoostPrice/doDonateMap sao
-- binds). Aqui e extended opcode 113, string, padrao huntfinder (o server manda
-- NetworkMessage cru; o helper sendExtendedOpcode serve para client->server). O
-- server (data/scripts/.../map_donate.lua) e' a autoridade: totais por area, preco
-- e o boost moram la e sao persistidos no banco. Este arquivo so' mantem o cache
-- que rubinot_compat.lua expoe via getBoostedAreas/getMapBoostPrice.
--
-- Protocolo:
--   client -> server: "get"                       (pedir snapshot)
--                      "donate|<areaId>|<amount>"  (doar)
--   server -> client: "snapshot|<price>|<areaId>:<total>:<until>,..."
--
-- until = os.time() em que o boost daquela area expira (0 = sem boost).

MapDonate = {}
-- 110 = huntfinder, 111 = !target, 112 = market avg price -> doacao usa 113
MapDonate.OPCODE = 113

local function ensureCache()
    _G.ElyseraMapBoost = _G.ElyseraMapBoost or { price = 0, areas = {} }

    return _G.ElyseraMapBoost
end

function MapDonate.onOpcode(protocol, opcode, buffer)
    local kind, rest = buffer:match("^(%w+)|?(.*)$")

    if kind ~= "snapshot" then
        return
    end

    local price, areasStr = rest:match("^(%d+)|?(.*)$")
    local cache = ensureCache()

    cache.price = tonumber(price) or 0
    cache.areas = {}

    for areaId, total, boostedUntil in areasStr:gmatch("(%d+):(%d+):(%d+)") do
        cache.areas[tonumber(areaId)] = {
            second = tonumber(total),
            boostedUntil = tonumber(boostedUntil),
        }
    end

    -- reflete no painel aberto (se estiver na area atual)
    if MapCyclopedia and MapCyclopedia.currentArea and MapCyclopedia.currentArea ~= 0 then
        MapCyclopedia.setImprovevedValue(MapCyclopedia.currentArea)
    end
end

function MapDonate.request()
    local protocol = g_game.getProtocolGame()

    if protocol then
        protocol:sendExtendedOpcode(MapDonate.OPCODE, "get")
    end
end

function MapDonate.donate(areaId, amount)
    local protocol = g_game.getProtocolGame()

    if not protocol or not areaId or areaId == 0 then
        return
    end

    amount = tonumber(amount)

    if not amount or amount <= 0 then
        return
    end

    protocol:sendExtendedOpcode(MapDonate.OPCODE, string.format("donate|%d|%d", areaId, amount))
end

function MapDonate.register()
    ProtocolGame.registerExtendedOpcode(MapDonate.OPCODE, MapDonate.onOpcode)
    -- doDonateMap (rubinot_compat) delega para ca via este global
    _G.ElyseraDonateMap = MapDonate.donate
end

function MapDonate.unregister()
    ProtocolGame.unregisterExtendedOpcode(MapDonate.OPCODE)
end
