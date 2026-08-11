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

#pragma once

#include "uiminimap.h"

#include <map>
#include <string>

 // Marcador ancorado numa posicao do mapa (bandeira do automap, cidade, casa). No cliente deles
 // isso nao e widget filho: e uma lista interna que o proprio mapa desenha.
struct MinimapWidgetInfo
{
    uint32_t widgetId{ 0 };
    std::string imagePath;
    std::string tooltip;
    std::string type{ "flag" };
    Position pos;
    Size size;
};

// Widget de mapa do RubinOT (`UIRealMinimap`): o desenho do UIMinimap (incluindo waypoints/rota,
// que moram na base) mais os modos de visualizacao, marcadores e regioes. Usado pelo preview do
// huntfinder, pelo mapa da cyclopedia e pelo mapa-mundi.
class UIRealMinimap : public UIMinimap
{
public:
    void drawSelf(DrawPoolType drawPane) override;

    // "minimap" (chunks estaticos do Map View, com o minimapa vivo de reserva),
    // "satellite" (composicao de superficie) e "fullMinimap" (mundo inteiro).
    void setCurrentView(const std::string_view view);
    std::string getCurrentView() { return m_currentView; }

    void setDrawRegions(const bool draw) { if (m_drawRegions != draw) { m_drawRegions = draw; repaint(); } }
    bool getDrawRegions() { return m_drawRegions; }

    // Opacidade dos andares de fundo — no cliente deles o padrao e 0.3.
    void setLevelSeparator(const float opacity) { setFloorSeparatorOpacity(opacity); }
    float getLevelSeparator() { return getFloorSeparatorOpacity(); }

    // Marcadores desenhados sobre o mapa (bandeiras do automap, cidades).
    uint32_t addWidget(const std::string& imagePath, const Size& size, const Position& pos, const std::string& tooltip);
    void removeWidget(uint32_t widgetId);
    void moveWidget(uint32_t widgetId, const Position& pos);
    std::map<uint32_t, MinimapWidgetInfo> getMinimapWidgets() { return m_widgets; }
    MinimapWidgetInfo getWidgetInfoFromPoint(const Point& point);

    // O `imagePath` e a chave — e assim que o Lua manda esconder um tipo inteiro de bandeira.
    void ignoreWidget(const std::string& imagePath);
    void unignoreWidget(const std::string& imagePath);
    bool isWidgetIgnored(const std::string& imagePath);

    void setSelectedCity(const uint32_t cityId) { m_selectedCity = cityId; repaint(); }
    uint32_t getSelectedCity() { return m_selectedCity; }

    // Verdadeiro quando o ponto clicado cai dentro da regiao (o Lua ja filtrou pelo retangulo,
    // isto e a confirmacao em cima da posicao de mapa).
    bool hasClickedRegion(uint32_t regionId, const Point& point);

protected:
    void onStyleApply(std::string_view styleName, const OTMLNodePtr& styleNode) override;

private:
    void drawWidgets();

    std::map<uint32_t, MinimapWidgetInfo> m_widgets;
    std::vector<std::string> m_ignoredWidgets;
    uint32_t m_nextWidgetId{ 1 };
    uint32_t m_selectedCity{ 0 };

    std::string m_currentView{ "minimap" };

    bool m_drawRegions{ false };
};
