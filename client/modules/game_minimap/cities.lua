-- Nomes das cidades + marcas de guia no mapa (decisao do Felipe, 2026-08-27).
--
-- No mapa ficam SO duas coisas (a leva de 25 mil marcadores estilo Cyclopedia
-- oficial foi descartada por poluir):
--
--   nome da cidade -> UILabel filho do mapa, ancorado na posicao do mundo
--                     (UIMapAnchorLayout reposiciona sozinho); zoom 0..3
--   marcas de guia -> as marcas que os NPCs guias dariam no "mark the depot,
--                     bank and shops on your map?" — aplicadas DE FABRICA,
--                     sem falar com o NPC. Mesma arte dos flags de marca
--                     pessoal (markId = indice do flag, enum do server), mas
--                     type "poi": o right-click nao oferece "Delete mark"
--                     nelas e o "Create mark" continua acessivel
--
-- Dados de cities_data.lua (tools/minimap/make_city_pois.py: towns do otbm +
-- tabelas configMarks dos npc/*.lua; cidade sem guia ganha Temple/Depot/Bank
-- sinteticos). attach() serve o Map View e o mapa da Cyclopedia (ambos
-- UIMinimap por baixo).
--
-- ARMADILHAS ja pagas nesta feature (nao repetir):
-- - ancorar label em BORDA do tile nao vale: getTileRect dimensiona o tile
--   como spriteSize*scale (256 px no zoom 3) — so o CENTRO e confiavel,
--   afastamento via margem
-- - userdata de widget NAO serve de chave de tabela (cada push do C++ cria
--   um userdata novo) — estado por-widget vai em FIELD do widget
-- - getCameraPosition() e NIL antes da primeira posicao (login)
MapCities = {
    attachedList = {}
}

local LABEL_MAX_ZOOM = 3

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
    end

    for _, mark in ipairs(MapCitiesData.marks or {}) do
        widget:addWidget("data/images/game/minimap/flag" .. mark.id .. ".png", {
            width = 11,
            height = 11
        }, {
            x = mark.x,
            y = mark.y,
            z = mark.z
        }, mark.d, "poi")

        state.markerCount = state.markerCount + 1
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
