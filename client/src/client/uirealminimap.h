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

// O `MinimapWidgetInfo` e a API de marcadores moraram aqui ate' 2026-08-14; hoje sao do
// UIMinimap (base), para que QUALQUER minimapa aceite marcador -- ver uiminimap.h.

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

    void setSelectedCity(const uint32_t cityId) { m_selectedCity = cityId; repaint(); }
    uint32_t getSelectedCity() { return m_selectedCity; }

    // Verdadeiro quando o ponto clicado cai dentro da regiao (o Lua ja filtrou pelo retangulo,
    // isto e a confirmacao em cima da posicao de mapa).
    bool hasClickedRegion(uint32_t regionId, const Point& point);

protected:
    void onStyleApply(std::string_view styleName, const OTMLNodePtr& styleNode) override;

private:
    uint32_t m_selectedCity{ 0 };

    std::string m_currentView{ "minimap" };

    bool m_drawRegions{ false };
};
