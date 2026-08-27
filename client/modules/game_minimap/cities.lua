-- Nomes das cidades + mapa marcado como no cliente oficial da CipSoft.
--
-- CONFERIDO no client oficial (2026-08-27, a pedido do Felipe): o renderer C++
-- do mapa da Cyclopedia (tibia::sprites::TResourceSprites) carrega exatamente
-- icon-map-npc/house/passage/pointofinterest/player, e o painel QML (unidade
-- 46 do qv4dump) tem os filtros showNPCMarkers/showPassages/showHouses usando
-- a MESMA arte nos botoes; ha tambem showAreaCaptions (nomes de regiao). Ou
-- seja: no oficial esses marcadores moram no MAPA GRANDE da Cyclopedia — o
-- automap pequeno so tem as marcas do jogador (image://minimap-markers/, os
-- 20 flags). Aqui a gente poe nos DOIS: Map View e Cyclopedia Map, ambos
-- UIMinimap por baixo (attach() serve qualquer um).
--
-- Os dados vem de cities_data.lua (gerado por tools/minimap/make_city_pois.py
-- a partir do otservbr.otbm, otservbr-npc.xml e otservbr-house.xml — rodar de
-- novo quando o mapa mudar). Duas camadas por widget:
--
--   nome da cidade  -> UILabel ancorado (UIMapAnchorLayout reposiciona
--                      sozinho); zoom 0..3
--   marcadores      -> lista interna do UIMinimap (addWidget), desenhada por
--                      frame pelo drawWidgets — ~2 mil pontos sem custo de
--                      layout, tooltip de hover do gamelib, filtro de andar
--                      automatico; zoom >= 2, cortados em bloco via
--                      ignoreWidget(imagePath). Tamanhos NATIVOS da arte
--                      oficial (npc 24, casa 12, poi 16), como o C++ deles
--
-- ARMADILHA (custou uma rodada): ancorar label em BORDA do tile
-- (AnchorTop/Bottom do position) nao vale — o getTileRect do engine dimensiona
-- o tile como spriteSize*scale (256 px no zoom 3) e o label voa pro topo; so o
-- CENTRO do rect e confiavel, o afastamento vai na margem.
-- ARMADILHA de engine: cada push de um widget C++ para o Lua cria um
-- USERDATA NOVO — tabela keyed por userdata falha quando o sinal entrega
-- "outro" userdata do mesmo objeto. O estado mora num FIELD do proprio widget
-- (widget.mapCitiesState), que e canonico por objeto; a lista aqui e so para
-- o reset/disconnect.
MapCities = {
    attachedList = {}
}

local LABEL_MAX_ZOOM = 3
local MARKER_MIN_ZOOM = 2

-- arte do client oficial (graphics_resources.rcc), tamanhos nativos
local ICONS = {
    npc = {
        path = "data/images/game/minimap/icon-map-npc.png",
        size = {
            width = 24,
            height = 24
        }
    },
    house = {
        path = "data/images/game/minimap/icon-map-house.png",
        size = {
            width = 12,
            height = 12
        }
    },
    poi = {
        path = "data/images/game/minimap/icon-map-pointofinterest.png",
        size = {
            width = 16,
            height = 16
        }
    },
    passage = {
        path = "data/images/game/minimap/icon-map-passage-idle.png",
        size = {
            width = 16,
            height = 16
        }
    }
}

local POI_TOOLTIPS = {
    temple = "Temple",
    depot = "Depot",
    mailbox = "Mailbox"
}

function MapCities.attach(widget)
    if not widget or not MapCitiesData then
        return
    end

    -- entradas de widgets ja destruidos (ex.: painel da cyclopedia recriado)
    local vivos = {}

    for _, w in ipairs(MapCities.attachedList) do
        if not w:isDestroyed() then
            table.insert(vivos, w)
        end
    end

    MapCities.attachedList = vivos

    if widget.mapCitiesState then
        return
    end

    local state = {
        labels = {},
        markerCount = 0
    }

    local function addMarker(icon, x, y, z, tooltip)
        -- type "poi" separa do "flag" (marca pessoal): o right-click do gamelib
        -- nao oferece "Delete mark" em POI e o "Create mark" continua acessivel
        widget:addWidget(icon.path, icon.size, {
            x = x,
            y = y,
            z = z
        }, tooltip, "poi")

        state.markerCount = state.markerCount + 1
    end

    for _, city in ipairs(MapCitiesData.cities) do
        local label = g_ui.createWidget("MinimapCityLabel", widget)

        label:setText(city.name)

        local cityPos = {
            x = city.x,
            y = city.y,
            z = city.z
        }

        widget:anchorPosition(label, AnchorHorizontalCenter, cityPos, AnchorHorizontalCenter)
        widget:anchorPosition(label, AnchorBottom, cityPos, AnchorVerticalCenter)
        label:setMarginBottom(8)
        table.insert(state.labels, {
            widget = label,
            name = city.name,
            z = city.z
        })

        for _, poi in ipairs(city.pois or {}) do
            local tip = POI_TOOLTIPS[poi.t] or poi.t

            addMarker(ICONS.poi, poi.x, poi.y, poi.z, tip .. " (" .. city.name .. ")")
        end
    end

    for _, npc in ipairs(MapCitiesData.npcs or {}) do
        addMarker(ICONS.npc, npc.x, npc.y, npc.z, npc.n)
    end

    for _, house in ipairs(MapCitiesData.houses or {}) do
        addMarker(ICONS.house, house.x, house.y, house.z, house.n)
    end

    -- escadas/rampas/buracos/cordas do mundo inteiro, como o oficial marca
    for _, p in ipairs(MapCitiesData.passages or {}) do
        addMarker(ICONS.passage, p.x, p.y, p.z, "Passage")
    end

    widget.mapCitiesState = state

    table.insert(MapCities.attachedList, widget)
    connect(widget, {
        onZoomChange = MapCities.updateFor,
        onCameraPositionChange = MapCities.updateFor
    })
    MapCities.updateFor(widget)
end

-- primeiro arg e o proprio widget (o callLuaField dos sinais passa self)
function MapCities.updateFor(widget)
    local state = widget.mapCitiesState

    if not state then
        return
    end

    local zoom = widget:getZoom()
    -- antes da primeira posicao a camera e um Position invalido e chega como
    -- NIL no Lua (corrida no login: o build pode rodar antes do primeiro
    -- onPositionChange) — trata como superficie ate a camera existir
    local cam = widget:getCameraPosition()
    local camZ = cam and cam.z or 7

    if zoom == state.lastZoom and camZ == state.lastZ then
        return
    end

    state.lastZoom = zoom
    state.lastZ = camZ

    local showLabels = zoom <= LABEL_MAX_ZOOM

    for _, entry in ipairs(state.labels) do
        -- superficie mostra todos os nomes (Kazordoon aparece sobre a
        -- montanha); fora dela, so cidade daquele andar
        entry.widget:setVisible(showLabels and (camZ == 7 or math.abs(camZ - entry.z) <= 1))
    end

    -- marcadores: o drawWidgets ja filtra por andar; aqui so o corte de zoom,
    -- em bloco por tipo de imagem
    for _, icon in pairs(ICONS) do
        if zoom >= MARKER_MIN_ZOOM then
            widget:unignoreWidget(icon.path)
        else
            widget:ignoreWidget(icon.path)
        end
    end
end

-- compat com o init/terminate do minimap.lua (o Map View e um attach)
function MapCities.build()
    if minimapWidget then
        MapCities.attach(minimapWidget)
    end
end

function MapCities.reset()
    for _, w in ipairs(MapCities.attachedList) do
        if not w:isDestroyed() then
            disconnect(w, {
                onZoomChange = MapCities.updateFor,
                onCameraPositionChange = MapCities.updateFor
            })

            w.mapCitiesState = nil
        end
    end

    -- labels e marcadores morrem junto dos widgets; aqui so o estado
    MapCities.attachedList = {}
end
