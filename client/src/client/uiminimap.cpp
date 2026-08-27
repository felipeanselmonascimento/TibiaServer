/*
 * Copyright (c) 2010-2026 OTClient <https://github.com/edubart/otclient>
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 * THE SOFTWARE.
 */

#include "luavaluecasts_client.h"
#include "uiminimap.h"

#include "game.h"
#include "gameconfig.h"
#include "map.h"
#include "minimap.h"
#include "missile.h"
#include "satellitemap.h"
#include "statichdmap.h"
#include "tile.h"
#include "uimapanchorlayout.h"
#include "framework/graphics/drawpoolmanager.h"
#include "framework/graphics/texturemanager.h"

#include <algorithm>
#include <ranges>
#include "framework/otml/otmlnode.h"
#include "framework/ui/uilayout.h"

 // Os mesmos argumentos do cliente do RubinOT: sem teto pratico de complexidade e ignorando
 // criaturas (o caminho e traçado no mapa, nao no estado atual do jogo).
static constexpr int PATH_MAX_COMPLEXITY = 999999;

void UIMinimap::drawSelf(const DrawPoolType drawPane)
{
    UIWidget::drawSelf(drawPane);
    if (drawPane != DrawPoolType::FOREGROUND)
        return;

    if (!m_layout)
        m_layout = std::make_shared<UIMapAnchorLayout>(static_self_cast<UIWidget>());

    if (m_satelliteMode && g_satelliteMap.hasChunksForView(m_cameraPosition.z))
        g_satelliteMap.draw(getPaddingRect(), m_cameraPosition, m_scale, m_color, m_floorSeparatorOpacity);
    else if (m_useStaticMinimap && g_satelliteMap.hasMinimapChunksForFloor(m_cameraPosition.z)) {
        g_satelliteMap.drawStaticMinimap(getPaddingRect(), m_cameraPosition, m_scale, m_color);

        // O modo HD tambem vale na vista fullMinimap (preview de casa da
        // cyclopedia): com zoom suficiente os tiles do hdmap.bin/g_map entram
        // em resolucao nativa por cima dos chunks — sem isso o preview fica no
        // upscale do chunk (que ficou mais grosso com a morte do LOD-4).
        if (m_hdMode && g_game.isOnline())
            drawHD(getPaddingRect());
    } else {
        g_minimap.draw(getPaddingRect(), m_cameraPosition, m_scale, m_color);

        // Modo HD, tres camadas: (1) o raster de cores por baixo (area nunca
        // vista/sem chunk); (2) os chunks HD pre-renderizados do nosso mapa
        // (make_hd_chunks.py) por cima, em qualquer zoom; (3) os tiles vivos
        // do g_map com sprites reais, quando o zoom permite.
        if (m_hdMode) {
            if (g_satelliteMap.hasMinimapChunksForFloor(m_cameraPosition.z))
                g_satelliteMap.drawStaticMinimap(getPaddingRect(), m_cameraPosition, m_scale, m_color, /*drawBackground=*/false);
            if (g_game.isOnline())
                drawHD(getPaddingRect());
        }
    }

    drawPaths();
    drawWidgets();
}

// Modo HD do RubinOT: desenhar os tiles vivos com os sprites de verdade. Nao e'
// um raster mais denso — e' o Tile::draw do jogo (chao, pilha, criatura andando,
// efeito) num framebuffer de 32 px/tile, blitado por cima do minimapa de cores
// na MESMA projecao (formulas copiadas de Minimap::calcMapRect/draw, senao a
// grade HD nao cai pixel a pixel sobre os mesmos tiles do raster).
//
// So desenha com zoom suficiente (abaixo de HD_MIN_SCALE o sprite vira mancha e
// o raster informa mais) e num teto de tiles por eixo (widget grande + zoom no
// minimo estourariam o framebuffer).
static constexpr float HD_MIN_SCALE = 8.f;  // = zoom 3 do minimapa
static constexpr int HD_MAX_SPAN = 64;      // framebuffer <= 64*32 = 2048 px por eixo

void UIMinimap::drawHD(const Rect& screenRect)
{
    if (screenRect.isEmpty() || m_scale < HD_MIN_SCALE || !m_cameraPosition.isMapPosition())
        return;

    // Projecao identica a do raster (Minimap::calcMapRect + o offset de centragem).
    const int mapW = static_cast<int>(screenRect.width() / m_scale);
    const int mapH = static_cast<int>(std::ceil(screenRect.height() / m_scale));
    Rect mapRect(0, 0, mapW, mapH);
    mapRect.moveCenter(Point(m_cameraPosition.x, m_cameraPosition.y));
    const auto& off = Point((mapRect.size() * m_scale).toPoint() - screenRect.size().toPoint()) / 2;

    // 1 tile de folga por lado: criatura andando e coisa de 64 px na borda ainda
    // desenham inteiras; o teto e' centrado na camera.
    int left = mapRect.left() - 1;
    int top = mapRect.top() - 1;
    int right = mapRect.right() + 1;
    int bottom = mapRect.bottom() + 1;
    if (right - left + 1 > HD_MAX_SPAN) {
        left = m_cameraPosition.x - HD_MAX_SPAN / 2;
        right = left + HD_MAX_SPAN - 1;
    }
    if (bottom - top + 1 > HD_MAX_SPAN) {
        top = m_cameraPosition.y - HD_MAX_SPAN / 2;
        bottom = top + HD_MAX_SPAN - 1;
    }
    left = std::max<int>(left, 0);
    top = std::max<int>(top, 0);
    right = std::min<int>(right, 65535);
    bottom = std::min<int>(bottom, 65535);

    const int tilesW = right - left + 1;
    const int tilesH = bottom - top + 1;
    if (tilesW <= 0 || tilesH <= 0)
        return;

    const int sprSize = g_gameConfig.getSpriteSize();

    // Tiles vivos (a area que o servidor transmite em volta do player + o que
    // sobrou de area ja visitada na sessao); onde o g_map nao tem o tile, entra o
    // estatico do hdmap.bin (a pilha de itens do proprio .otbm) — e o que faz o
    // HD cobrir o mapa inteiro, nao so a vizinhanca do player.
    std::vector<std::pair<TilePtr, Point>> drawList;
    drawList.reserve(128);
    for (int y = 0; y < tilesH; ++y) {
        for (int x = 0; x < tilesW; ++x) {
            const Position tilePos(left + x, top + y, m_cameraPosition.z);
            auto tile = g_map.getTile(tilePos);
            if (!tile)
                tile = g_staticHdMap.getTile(tilePos);
            if (tile)
                drawList.emplace_back(tile, Point(x, y) * sprSize);
        }
    }
    if (drawList.empty())
        return;

    // Os campos de camera/awareRange sao privados (friend MapView), mas nao fazem
    // falta: com flags = DrawThings o drawInformation curto-circuita antes de
    // consultar o isInRange. Os fatores precisam ser 1 (escala fica no blit).
    MapPosInfo posInfo;
    posInfo.rect = screenRect;
    posInfo.srcRect = Rect(0, 0, tilesW * sprSize, tilesH * sprSize);
    posInfo.drawOffset = {};
    posInfo.horizontalStretchFactor = 1.f;
    posInfo.verticalStretchFactor = 1.f;
    posInfo.scaleFactor = 1.f;

    // O clip tem que entrar ANTES do bindFrameBuffer: o releaseFrameBuffer captura
    // o estado EXTERNO (backState) para o blit — clip posto depois do bind morre
    // junto com o estado interno do framebuffer.
    const auto& oldClipRect = g_drawPool.getClipRect();
    g_drawPool.setClipRect(screenRect);

    g_drawPool.bindFrameBuffer(Size(tilesW * sprSize, tilesH * sprSize));

    // Congelar o DrawOrder e' obrigatorio aqui: bind/release sao acoes no bucket
    // FIRST, e o Tile::draw espalha criatura/topo para SECOND..FIFTH — sem o
    // freeze esses objetos executam DEPOIS do release e vazam do framebuffer
    // direto para o canto da tela. Dentro do bucket unico a ordem de insercao
    // ja e' a ordem de pintura correta.
    g_drawPool.freezeDrawOrder(DrawOrder::FIRST);

    // Sem criaturas no HD (player/monstro/NPC) — a posicao do jogador fica com
    // o pino (crossPosition) que o modulo ja desenha por cima.
    for (const auto& [tile, dest] : drawList)
        tile->draw(posInfo, dest, Otc::DrawThings | Otc::DrawIgnoreCreatures);

    for (const auto& missile : g_map.getFloorMissiles(m_cameraPosition.z)) {
        const auto& mpos = missile->getPosition();
        if (mpos.x >= left && mpos.x <= right && mpos.y >= top && mpos.y <= bottom)
            missile->draw(Point(mpos.x - left, mpos.y - top) * sprSize, true);
    }

    g_drawPool.unfreezeDrawOrder();

    const Point destTopLeft = screenRect.topLeft() + (Point(left, top) - mapRect.topLeft()) * m_scale - off;
    g_drawPool.releaseFrameBuffer(Rect(destTopLeft, Size(tilesW, tilesH) * m_scale));

    g_drawPool.setClipRect(oldClipRect);
}

void UIMinimap::drawWidgets()
{
    const auto& mapRect = getPaddingRect();

    for (const auto& [id, info] : m_widgets) {
        if (info.pos.z != m_cameraPosition.z || isWidgetIgnored(info.imagePath))
            continue;

        const auto& point = getTilePoint(info.pos);
        if (point.x < 0)
            continue;

        const auto& texture = g_textures.getTexture(info.imagePath);
        if (!texture)
            continue;

        Rect dest(0, 0, info.size.isValid() ? info.size : texture->getSize());
        dest.moveCenter(point);
        if (!mapRect.intersects(dest))
            continue;

        g_drawPool.addTexturedRect(dest, texture);
    }
}

uint32_t UIMinimap::addWidget(const std::string& imagePath, const Size& size, const Position& pos, const std::string& tooltip, const std::string& type)
{
    const uint32_t id = m_nextWidgetId++;

    MinimapWidgetInfo info;
    info.widgetId = id;
    info.imagePath = imagePath;
    info.tooltip = tooltip;
    info.pos = pos;
    info.size = size;
    // chamador antigo (4 args) chega aqui com string vazia — continua "flag"
    if (!type.empty())
        info.type = type;

    m_widgets[id] = info;
    repaint();
    return id;
}

void UIMinimap::removeWidget(const uint32_t widgetId)
{
    if (m_widgets.erase(widgetId) > 0)
        repaint();
}

void UIMinimap::moveWidget(const uint32_t widgetId, const Position& pos)
{
    if (const auto it = m_widgets.find(widgetId); it != m_widgets.end()) {
        it->second.pos = pos;
        repaint();
    }
}

MinimapWidgetInfo UIMinimap::getWidgetInfoFromPoint(const Point& point)
{
    for (const auto& [id, info] : m_widgets) {
        // marcador que o drawWidgets nao desenha (tipo ignorado, ex. corte de
        // zoom dos marcadores de cidade) tambem nao pode responder hover/clique
        if (info.pos.z != m_cameraPosition.z || isWidgetIgnored(info.imagePath))
            continue;

        const auto& tilePoint = getTilePoint(info.pos);
        if (tilePoint.x < 0)
            continue;

        // O marcador e desenhado centrado no tile, com o tamanho que veio do Lua.
        Rect rect(0, 0, info.size);
        rect.moveCenter(tilePoint);
        if (rect.contains(point))
            return info;
    }

    return {};
}

void UIMinimap::ignoreWidget(const std::string& imagePath)
{
    if (!isWidgetIgnored(imagePath)) {
        m_ignoredWidgets.emplace_back(imagePath);
        repaint();
    }
}

void UIMinimap::unignoreWidget(const std::string& imagePath)
{
    if (const auto it = std::ranges::find(m_ignoredWidgets, imagePath); it != m_ignoredWidgets.end()) {
        m_ignoredWidgets.erase(it);
        repaint();
    }
}

bool UIMinimap::isWidgetIgnored(const std::string& imagePath)
{
    return std::ranges::find(m_ignoredWidgets, imagePath) != m_ignoredWidgets.end();
}

void UIMinimap::drawPaths()
{
    if (!m_drawWaypoints)
        return;

    if (const auto it = m_routePath.find(m_cameraPosition.z); it != m_routePath.end())
        drawPath(it->second, m_routeColor);

    if (const auto it = m_waypoints.find(m_cameraPosition.z); it != m_waypoints.end())
        drawPath(it->second, m_waypointColor);
}

void UIMinimap::drawPath(const std::vector<Position>& path, const Color& color)
{
    const auto& mapRect = getPaddingRect();

    // ATENCAO: nao usar getTileRect aqui — ele devolve o tamanho do SPRITE (32 x zoom), que serve
    // para ancorar widget, nao para pintar tile. No minimapa um tile tem `scale` pixels.
    const int tileSize = std::max<int>(1, static_cast<int>(m_scale));

    for (const auto& pos : path) {
        if (pos.z != m_cameraPosition.z)
            continue;

        const auto& point = getTilePoint(pos);
        if (point.x < 0)
            continue;

        Rect tileRect(0, 0, tileSize, tileSize);
        tileRect.moveCenter(point);
        if (!mapRect.intersects(tileRect))
            continue;

        g_drawPool.addFilledRect(tileRect, color);
    }
}

std::vector<Position> UIMinimap::resolvePath(const std::vector<std::vector<Position>>& segments)
{
    std::vector<Position> path;

    for (const auto& segment : segments) {
        // Cada trecho do json e um par de pontas; o meio sai do pathfinding.
        for (size_t i = 1; i < segment.size(); ++i) {
            const auto& from = segment[i - 1];
            const auto& to = segment[i];
            if (!from.isValid() || !to.isValid() || from.z != to.z)
                continue;

            const auto& [dirs, result] = g_map.findPath(from, to, PATH_MAX_COMPLEXITY, Otc::PathFindIgnoreCreatures);
            if (result != Otc::PathFindResultOk) {
                // Sem o pacote de minimapa carregado o trecho nao tem como ser resolvido —
                // marca so as pontas para o jogador nao ficar sem referencia nenhuma.
                path.emplace_back(from);
                path.emplace_back(to);
                continue;
            }

            for (const auto& pos : from.translatedToDirections(dirs))
                path.emplace_back(pos);
        }
    }

    return path;
}

void UIMinimap::makeWaypoints(const std::vector<std::vector<Position>>& segments, const int floor)
{
    m_waypoints[floor] = resolvePath(segments);
    repaint();
}

void UIMinimap::clearWaypoints()
{
    m_waypoints.clear();
    repaint();
}

void UIMinimap::makeRouth(const std::vector<std::vector<Position>>& segments, const int floor)
{
    m_routePath[floor] = resolvePath(segments);
    repaint();
}

void UIMinimap::clearRoutePath()
{
    m_routePath.clear();
    repaint();
}

bool UIMinimap::setZoom(const int8_t zoom)
{
    if (zoom == m_zoom)
        return true;

    if (zoom < m_minZoom || zoom > m_maxZoom)
        return false;

    const int oldZoom = m_zoom;
    m_zoom = zoom;

    m_scale = 1.f;

    if (m_zoom < 0)
        m_scale /= 1 << std::abs(zoom);
    else if (m_zoom > 0)
        m_scale *= 1 << std::abs(zoom);

    if (m_layout)
        m_layout->update();

    onZoomChange(zoom, oldZoom);
    return true;
}

void UIMinimap::setCameraPosition(const Position& pos)
{
    if (m_cameraPosition == pos)
        return;

    const Position oldPos = m_cameraPosition;
    m_cameraPosition = pos;

    if (m_layout)
        m_layout->update();

    onCameraPositionChange(pos, oldPos);
}

bool UIMinimap::floorUp()
{
    Position pos = m_cameraPosition;
    if (!pos.up())
        return false;

    setCameraPosition(pos);
    return true;
}

bool UIMinimap::floorDown()
{
    Position pos = m_cameraPosition;
    if (!pos.down())
        return false;
    setCameraPosition(pos);
    return true;
}

Point UIMinimap::getTilePoint(const Position& pos)
{
    return g_minimap.getTilePoint(pos, getPaddingRect(), m_cameraPosition, m_scale);
}

Rect UIMinimap::getTileRect(const Position& pos)
{
    return g_minimap.getTileRect(pos, getPaddingRect(), m_cameraPosition, m_scale);
}

Position UIMinimap::getTilePosition(const Point& mousePos)
{
    return g_minimap.getTilePosition(mousePos, getPaddingRect(), m_cameraPosition, m_scale);
}

void UIMinimap::anchorPosition(const UIWidgetPtr& anchoredWidget, const Fw::AnchorEdge anchoredEdge, const Position& hookedPosition, const Fw::AnchorEdge hookedEdge)
{
    if (!m_layout)
        return;

    const auto& layout = m_layout->static_self_cast<UIMapAnchorLayout>();
    assert(layout);
    layout->addPositionAnchor(anchoredWidget, anchoredEdge, hookedPosition, hookedEdge);
}

void UIMinimap::fillPosition(const UIWidgetPtr& anchoredWidget, const Position& hookedPosition)
{
    if (!m_layout)
        return;

    const auto& layout = m_layout->static_self_cast<UIMapAnchorLayout>();
    assert(layout);
    layout->fillPosition(anchoredWidget, hookedPosition);
}

void UIMinimap::centerInPosition(const UIWidgetPtr& anchoredWidget, const Position& hookedPosition)
{
    if (!m_layout)
        return;

    const auto& layout = m_layout->static_self_cast<UIMapAnchorLayout>();
    assert(layout);
    layout->centerInPosition(anchoredWidget, hookedPosition);
}

void UIMinimap::onZoomChange(const int zoom, const int oldZoom) { callLuaField("onZoomChange", zoom, oldZoom); }

void UIMinimap::onCameraPositionChange(const Position& position, const Position& oldPosition) { callLuaField("onCameraPositionChange", position, oldPosition); }

void UIMinimap::onStyleApply(const std::string_view styleName, const OTMLNodePtr& styleNode)
{
    UIWidget::onStyleApply(styleName, styleNode);
    for (const auto& node : styleNode->children()) {
        if (node->tag() == "zoom")
            setZoom(node->value<int>());
        else if (node->tag() == "max-zoom")
            setMaxZoom(node->value<int>());
        else if (node->tag() == "min-zoom")
            setMinZoom(node->value<int>());
        else if (node->tag() == "waypoint-color")
            setWaypointColor(node->value<Color>());
        else if (node->tag() == "route-color")
            setRouteColor(node->value<Color>());
        else if (node->tag() == "draw-waypoints")
            setDrawWaypoints(node->value<bool>());
    }
}