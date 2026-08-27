-- Nomes das cidades + icones de servico no Map View (pedido do Felipe, 2026-08-27).
--
-- Os dados vem de cities_data.lua (gerado por tools/minimap/make_city_pois.py a
-- partir do otservbr.otbm e dos NPCs do datapack — rodar de novo quando o mapa
-- mudar). Cada POI e um widget filho do proprio minimapa, ancorado na posicao
-- do mundo com centerInPosition — o UIMapAnchorLayout reposiciona sozinho a
-- cada zoom/scroll, entao aqui so cuidamos de VISIBILIDADE:
--
--   nome da cidade  -> zoom longe (0..LABEL_MAX_ZOOM), no andar de superficie
--                      ou perto do andar da cidade (Kazordoon e' z11)
--   icone de servico -> zoom perto (>= POI_MIN_ZOOM) e SO no andar exato do
--                      servico (depot subterraneo so aparece olhando o andar)
--
-- Os icones sao sprites de item do proprio jogo (UIItem virtual) — nenhuma
-- arte nova, e ja respeitam o appearances vigente.
MapCities = {
    built = false,
    widgets = {}
}

local LABEL_MAX_ZOOM = 3
local POI_MIN_ZOOM = 2

-- item id (= appearance id) de cada tipo de servico
local POI_ICONS = {
    temple = 3077,  -- ankh
    depot = 3497,   -- locker
    mailbox = 3508, -- mailbox
    boat = 4973,    -- anchor
    bank = 3031     -- gold coins
}

local POI_TOOLTIPS = {
    temple = "Temple",
    depot = "Depot",
    mailbox = "Mailbox",
    boat = "Travel",
    bank = "Bank"
}

function MapCities.build()
    if MapCities.built or not minimapWidget or not MapCitiesData then
        return
    end

    for _, city in ipairs(MapCitiesData) do
        local label = g_ui.createWidget("MinimapCityLabel", minimapWidget)

        label:setText(city.name)

        -- nome ACIMA do ponto da cidade (centerInPosition deixaria o texto em
        -- cima do icone do templo, que ancora no mesmo tile). ATENCAO: ancorar
        -- em borda (AnchorTop/Bottom) do tile nao vale — o getTileRect do
        -- engine dimensiona o tile como spriteSize*scale (256 px no zoom 3) e o
        -- label voa; so o CENTRO do rect e confiavel, o afastamento vai na margem
        local cityPos = {
            x = city.x,
            y = city.y,
            z = city.z
        }

        minimapWidget:anchorPosition(label, AnchorHorizontalCenter, cityPos, AnchorHorizontalCenter)
        minimapWidget:anchorPosition(label, AnchorBottom, cityPos, AnchorVerticalCenter)
        label:setMarginBottom(8)
        table.insert(MapCities.widgets, {
            widget = label,
            kind = "label",
            name = city.name,
            z = city.z
        })

        for _, poi in ipairs(city.pois or {}) do
            local itemId = POI_ICONS[poi.t]

            if itemId then
                local icon = g_ui.createWidget("MinimapCityPoi", minimapWidget)

                icon:setItemId(itemId)

                local tip = POI_TOOLTIPS[poi.t] or poi.t

                if poi.npc then
                    tip = tip .. ": " .. poi.npc
                end

                icon:setTooltip(tip .. " (" .. city.name .. ")")
                minimapWidget:centerInPosition(icon, {
                    x = poi.x,
                    y = poi.y,
                    z = poi.z
                })
                table.insert(MapCities.widgets, {
                    widget = icon,
                    kind = "poi",
                    name = city.name,
                    t = poi.t,
                    pos = { x = poi.x, y = poi.y, z = poi.z },
                    z = poi.z
                })
            end
        end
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
    local showPois = zoom >= POI_MIN_ZOOM

    for _, entry in ipairs(MapCities.widgets) do
        if entry.kind == "label" then
            -- superficie mostra todos os nomes (Kazordoon aparece sobre a
            -- montanha); fora dela, so cidade daquele andar
            entry.widget:setVisible(showLabels and (camZ == 7 or math.abs(camZ - entry.z) <= 1))
        else
            entry.widget:setVisible(showPois and camZ == entry.z)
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

    -- os widgets morrem junto do minimapWindow:destroy(); aqui so o estado
    MapCities.built = false
    MapCities.widgets = {}
    MapCities.lastZoom = nil
    MapCities.lastZ = nil
end
