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

#include "uirealminimap.h"

#include "realminimap.h"
#include "framework/graphics/drawpoolmanager.h"
#include "framework/graphics/texturemanager.h"
#include "framework/otml/otmlnode.h"

void UIRealMinimap::drawSelf(const DrawPoolType drawPane)
{
    UIMinimap::drawSelf(drawPane);

    if (drawPane != DrawPoolType::FOREGROUND)
        return;

    drawWidgets();
}

void UIRealMinimap::drawWidgets()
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

uint32_t UIRealMinimap::addWidget(const std::string& imagePath, const Size& size, const Position& pos, const std::string& tooltip)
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

void UIRealMinimap::removeWidget(const uint32_t widgetId)
{
    if (m_widgets.erase(widgetId) > 0)
        repaint();
}

void UIRealMinimap::moveWidget(const uint32_t widgetId, const Position& pos)
{
    if (const auto it = m_widgets.find(widgetId); it != m_widgets.end()) {
        it->second.pos = pos;
        repaint();
    }
}

MinimapWidgetInfo UIRealMinimap::getWidgetInfoFromPoint(const Point& point)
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

void UIRealMinimap::ignoreWidget(const std::string& imagePath)
{
    if (!isWidgetIgnored(imagePath)) {
        m_ignoredWidgets.emplace_back(imagePath);
        repaint();
    }
}

void UIRealMinimap::unignoreWidget(const std::string& imagePath)
{
    if (const auto it = std::ranges::find(m_ignoredWidgets, imagePath); it != m_ignoredWidgets.end()) {
        m_ignoredWidgets.erase(it);
        repaint();
    }
}

bool UIRealMinimap::isWidgetIgnored(const std::string& imagePath)
{
    return std::ranges::find(m_ignoredWidgets, imagePath) != m_ignoredWidgets.end();
}

bool UIRealMinimap::hasClickedRegion(const uint32_t regionId, const Point& point)
{
    const auto* region = g_realMinimap.getRegion(regionId);
    if (!region)
        return false;

    const auto& pos = getTilePosition(point);
    if (!pos.isValid() || pos.z != region->fromPos.z)
        return false;

    return pos.x >= region->fromPos.x && pos.x <= region->toPos.x &&
        pos.y >= region->fromPos.y && pos.y <= region->toPos.y;
}

void UIRealMinimap::setCurrentView(const std::string_view view)
{
    if (m_currentView == view)
        return;

    m_currentView = view;

    // "satellite" = composicao de superficie; "fullMinimap" = os chunks estaticos do mundo;
    // "minimap" = o minimapa normal (OTMM), que aqui e o unico com cobertura do mapa inteiro —
    // os chunks oficiais do 15.25 so trazem 20 coordenadas e o resto sairia como textura nula.
    setSatelliteMode(view == "satellite");
    setUseStaticMinimap(view == "fullMinimap");
}

void UIRealMinimap::onStyleApply(const std::string_view styleName, const OTMLNodePtr& styleNode)
{
    UIMinimap::onStyleApply(styleName, styleNode);

    for (const auto& node : styleNode->children()) {
        if (node->tag() == "draw-regions")
            setDrawRegions(node->value<bool>());
        else if (node->tag() == "current-view")
            setCurrentView(node->value<std::string>());
    }
}
