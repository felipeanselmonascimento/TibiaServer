-- Nomes das cidades + mapa "todo marcado" no Map View, como no cliente oficial
-- da CipSoft (pedido do Felipe, 2026-08-27; visual do Global no mesmo dia).
--
-- Os dados vem de cities_data.lua (gerado por tools/minimap/make_city_pois.py a
-- partir do otservbr.otbm, otservbr-npc.xml e otservbr-house.xml — rodar de novo
-- quando o mapa mudar). Duas camadas:
--
--   nome da cidade  -> UILabel filho do minimapa, ancorado na posicao do mundo
--                      (UIMapAnchorLayout reposiciona sozinho); zoom 0..3
--   marcadores      -> a lista interna do proprio UIMinimap (addWidget), que o
--                      drawWidgets desenha por frame — aguenta os ~2 mil pontos
--                      sem custo de layout, filtra andar sozinho e o gamelib ja
--                      da tooltip no hover. Zoom perto (>= 3), escondidos em
--                      bloco via ignoreWidget(imagePath)
--
-- A arte e a MESMA do cliente oficial (extraida do graphics_resources.rcc, ver
-- Tibia-Global-UI): balao branco em CADA NPC (tooltip = nome), pingo vermelho
-- em cada casa, check verde nos servicos que o oficial nao distingue
-- (templo/depot/mailbox).
--
-- ARMADILHA (custou uma rodada): ancorar label em BORDA do tile
-- (AnchorTop/Bottom do position) nao vale — o getTileRect do engine dimensiona
-- o tile como spriteSize*scale (256 px no zoom 3) e o label voa pro topo; so o
-- CENTRO do rect e confiavel, o afastamento vai na margem.
MapCities = {
    built = false,
    labels = {},
    markers = {}
}

local LABEL_MAX_ZOOM = 3
local MARKER_MIN_ZOOM = 3

local ICONS = {
    npc = {
        path = "data/images/game/minimap/icon-map-npc.png",
        size = {
            width = 16,
            height = 16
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
    }
}

local POI_TOOLTIPS = {
    temple = "Temple",
    depot = "Depot",
    mailbox = "Mailbox"
}

local function addMarker(icon, x, y, z, tooltip)
    local id = minimapWidget:addWidget(icon.path, icon.size, {
        x = x,
        y = y,
        z = z
    }, tooltip)

    table.insert(MapCities.markers, id)
end

function MapCities.build()
    if MapCities.built or not minimapWidget or not MapCitiesData then
        return
    end

    for _, city in ipairs(MapCitiesData.cities) do
        local label = g_ui.createWidget("MinimapCityLabel", minimapWidget)

        label:setText(city.name)

        local cityPos = {
            x = city.x,
            y = city.y,
            z = city.z
        }

        minimapWidget:anchorPosition(label, AnchorHorizontalCenter, cityPos, AnchorHorizontalCenter)
        minimapWidget:anchorPosition(label, AnchorBottom, cityPos, AnchorVerticalCenter)
        label:setMarginBottom(8)
        table.insert(MapCities.labels, {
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

    MapCities.built = true

    connect(minimapWidget, {
        onZoomChange = MapCities.updateVisibility,
        onCameraPositionChange = MapCities.updateVisibility
    })
    MapCities.updateVisibility()
end

function MapCities.updateVisibility()
    if not MapCities.built then
        return
    end

    local zoom = minimapWidget:getZoom()
    local camZ = minimapWidget:getCameraPosition().z

    if zoom == MapCities.lastZoom and camZ == MapCities.lastZ then
        return
    end

    MapCities.lastZoom = zoom
    MapCities.lastZ = camZ

    local showLabels = zoom <= LABEL_MAX_ZOOM

    for _, entry in ipairs(MapCities.labels) do
        -- superficie mostra todos os nomes (Kazordoon aparece sobre a
        -- montanha); fora dela, so cidade daquele andar
        entry.widget:setVisible(showLabels and (camZ == 7 or math.abs(camZ - entry.z) <= 1))
    end

    -- marcadores: o drawWidgets ja filtra por andar; aqui so o corte de zoom,
    -- em bloco por tipo de imagem
    for _, icon in pairs(ICONS) do
        if zoom >= MARKER_MIN_ZOOM then
            minimapWidget:unignoreWidget(icon.path)
        else
            minimapWidget:ignoreWidget(icon.path)
        end
    end
end

function MapCities.reset()
    if MapCities.built and minimapWidget then
        disconnect(minimapWidget, {
            onZoomChange = MapCities.updateVisibility,
            onCameraPositionChange = MapCities.updateVisibility
        })
    end

    -- labels e marcadores morrem junto do minimapWindow:destroy(); aqui so o estado
    MapCities.built = false
    MapCities.labels = {}
    MapCities.markers = {}
    MapCities.lastZoom = nil
    MapCities.lastZ = nil
end
