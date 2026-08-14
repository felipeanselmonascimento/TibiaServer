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

    // os marcadores agora sao desenhados pelo UIMinimap::drawSelf (base)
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
