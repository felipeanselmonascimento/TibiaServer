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

#include "map.h"
#include "minimap.h"
#include "satellitemap.h"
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
    else if (m_useStaticMinimap && g_satelliteMap.hasMinimapChunksForFloor(m_cameraPosition.z))
        g_satelliteMap.drawStaticMinimap(getPaddingRect(), m_cameraPosition, m_scale, m_color);
    else
        g_minimap.draw(getPaddingRect(), m_cameraPosition, m_scale, m_color);

    drawPaths();
    drawWidgets();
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

uint32_t UIMinimap::addWidget(const std::string& imagePath, const Size& size, const Position& pos, const std::string& tooltip)
{
    const uint32_t id = m_nextWidgetId++;

    MinimapWidgetInfo info;
    info.widgetId = id;
    info.imagePath = imagePath;
    info.tooltip = tooltip;
    info.pos = pos;
    info.size = size;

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
        if (info.pos.z != m_cameraPosition.z)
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