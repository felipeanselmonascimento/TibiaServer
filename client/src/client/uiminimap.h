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

#include "declarations.h"
#include <framework/ui/uiwidget.h>

#include <map>
#include <string>
#include <unordered_map>
#include <vector>

// NOTA: nao e `final` porque o UIRealMinimap (mapa-mundi/preview do huntfinder) herda daqui —
// e o mesmo desenho de minimapa, com views, regioes e marcadores por cima. Os waypoints/rota
// moram AQUI (como no cliente do RubinOT, onde o UIMinimap deles tambem tem makeWaypoints):
// e o que o "Track the path on map" do huntfinder pinta no minimapa do HUD.
// Marcador ancorado numa posicao do mapa (bandeira do automap, cidade, casa). No cliente deles
// isso nao e widget filho: e uma lista interna que o proprio mapa desenha.
//
// Isto morava no UIRealMinimap, e por isso `addWidget` era nil no minimapa comum -- o
// `onAddAutomapFlag` do gamelib chamava assim mesmo e o erro de Lua, levantado dentro do parse
// do pacote 0xDD, derrubava o cliente. Marcador nao e' feature de mapa-mundi: e' de qualquer
// minimapa, entao mora na base.
struct MinimapWidgetInfo
{
    uint32_t widgetId{ 0 };
    std::string imagePath;
    std::string tooltip;
    std::string type{ "flag" };
    Position pos;
    Size size;
};

class UIMinimap : public UIWidget
{
public:
    void drawSelf(DrawPoolType drawPane) override;

    bool zoomIn() { return setZoom(m_zoom + 1); }
    bool zoomOut() { return setZoom(m_zoom - 1); }

    bool setZoom(int8_t zoom);
    void setMinZoom(const int8_t minZoom) { m_minZoom = minZoom; }
    void setMaxZoom(const int8_t maxZoom) { m_maxZoom = maxZoom; }
    void setCameraPosition(const Position& pos);
    bool floorUp();
    bool floorDown();

    Point getTilePoint(const Position& pos);
    Rect getTileRect(const Position& pos);
    Position getTilePosition(const Point& mousePos);

    Position getCameraPosition() { return m_cameraPosition; }
    int8_t getZoom() { return m_zoom; }
    int8_t getMinZoom() { return m_minZoom; }
    int8_t getMaxZoom() { return m_maxZoom; }
    float getScale() { return m_scale; }

    void anchorPosition(const UIWidgetPtr& anchoredWidget, Fw::AnchorEdge anchoredEdge, const Position& hookedPosition, Fw::AnchorEdge hookedEdge);
    void fillPosition(const UIWidgetPtr& anchoredWidget, const Position& hookedPosition);
    void centerInPosition(const UIWidgetPtr& anchoredWidget, const Position& hookedPosition);

    // Satellite / Surface View mode — used exclusively by the Cyclopedia Map.
    // The HUD minimap widget is never put in satellite mode.
    void setSatelliteMode(bool enabled)
    {
        if (m_satelliteMode == enabled)
            return;
        m_satelliteMode = enabled;
        repaint();
    }
    bool isSatelliteMode() const { return m_satelliteMode; }

    // Controls the opacity of background (non-target) floors in satellite composite view.
    // 1.0 = all floors fully visible (default); 0.0 = only the target floor is rendered.
    void setFloorSeparatorOpacity(float opacity)
    {
        opacity = std::clamp(opacity, 0.0f, 1.0f);
        if (m_floorSeparatorOpacity == opacity)
            return;
        m_floorSeparatorOpacity = opacity;
        repaint();
    }
    float getFloorSeparatorOpacity() const { return m_floorSeparatorOpacity; }

    // Modo HD — o "HD Minimap" do RubinOT (botao da janela Map View): com zoom
    // suficiente, os tiles vivos do g_map sao desenhados com os sprites reais
    // (animados, com criaturas) POR CIMA do raster de cores, que continua por
    // baixo cobrindo o que esta fora da area transmitida pelo servidor.
    void setHDMode(bool enabled)
    {
        if (m_hdMode == enabled)
            return;
        m_hdMode = enabled;
        repaint();
    }
    bool isHDMode() const { return m_hdMode; }

    // Static Map View mode — when enabled, drawSelf() uses pre-built minimap-* image
    // chunks (from SatelliteMap) for Map View instead of the live in-game minimap.
    // Falls back to the live minimap when no static chunks exist for the current floor.
    // Only set on the Cyclopedia map widget — the HUD minimap is unaffected.
    void setUseStaticMinimap(bool enabled)
    {
        if (m_useStaticMinimap == enabled)
            return;
        m_useStaticMinimap = enabled;
        repaint();
    }
    bool isUseStaticMinimap() const { return m_useStaticMinimap; }

    // Waypoints ("como chegar") e rota interna da hunt. Os segmentos chegam do Lua como a lista
    // de trechos do hunting_places.json — pares de pontas, nao o caminho tile a tile; o caminho
    // de verdade sai de Map::findPath (que fora da area conhecida le o g_minimap, ou seja,
    // precisa do pacote de minimapa carregado).
    void setDrawWaypoints(const bool draw) { if (m_drawWaypoints != draw) { m_drawWaypoints = draw; repaint(); } }
    bool getDrawWaypoints() { return m_drawWaypoints; }
    void makeWaypoints(const std::vector<std::vector<Position>>& segments, int floor);
    void clearWaypoints();
    void makeRouth(const std::vector<std::vector<Position>>& segments, int floor);
    void clearRoutePath();

    void setWaypointColor(const Color& color) { m_waypointColor = color; repaint(); }
    Color getWaypointColor() { return m_waypointColor; }
    void setRouteColor(const Color& color) { m_routeColor = color; repaint(); }
    Color getRouteColor() { return m_routeColor; }

    // Marcadores desenhados sobre o mapa (bandeiras do automap, cidades).
    // `type` distingue a marca PESSOAL ("flag", default) dos marcadores fixos de
    // POI ("poi": NPC/casa/passage/servico do cities.lua) — o Lua usa isso para
    // nao oferecer "Delete mark" em cima de POI nem engolir o "Create mark".
    uint32_t addWidget(const std::string& imagePath, const Size& size, const Position& pos, const std::string& tooltip, const std::string& type = "");
    void removeWidget(uint32_t widgetId);
    void moveWidget(uint32_t widgetId, const Position& pos);
    std::map<uint32_t, MinimapWidgetInfo> getMinimapWidgets() { return m_widgets; }
    MinimapWidgetInfo getWidgetInfoFromPoint(const Point& point);

    // O `imagePath` e a chave — e assim que o Lua manda esconder um tipo inteiro de bandeira.
    void ignoreWidget(const std::string& imagePath);
    void unignoreWidget(const std::string& imagePath);
    bool isWidgetIgnored(const std::string& imagePath);

protected:
    virtual void onZoomChange(int zoom, int oldZoom);
    virtual void onCameraPositionChange(const Position& position, const Position& oldPosition);
    void onStyleApply(std::string_view styleName, const OTMLNodePtr& styleNode) override;

    using FloorPaths = std::unordered_map<int, std::vector<Position>>;

    // Roda o findPath de cada trecho e devolve o caminho inteiro, tile a tile.
    static std::vector<Position> resolvePath(const std::vector<std::vector<Position>>& segments);
    void drawPath(const std::vector<Position>& path, const Color& color);
    void drawPaths();
    void drawWidgets();
    void drawHD(const Rect& screenRect);

    std::map<uint32_t, MinimapWidgetInfo> m_widgets;
    std::vector<std::string> m_ignoredWidgets;
    uint32_t m_nextWidgetId{ 1 };

    FloorPaths m_waypoints;
    FloorPaths m_routePath;

    // Ajustaveis pelo estilo (`waypoint-color` / `route-color`) para casar com o cliente deles
    // sem recompilar. O uint32 do Color e 0xAABBGGRR (byte baixo = R).
    Color m_waypointColor{ 0xFFFFFFFF };            // branco
    Color m_routeColor{ 0xFF00CCFF };               // ambar (R=255 G=204 B=0)

    bool m_drawWaypoints{ false };

protected:
    Rect m_mapArea;
    Position m_cameraPosition;
    float m_scale{ 1.f };
    int8_t m_zoom{ 0 };
    int8_t m_minZoom{ -5 };
    int8_t m_maxZoom{ 5 };
    bool m_satelliteMode{ false };
    bool m_useStaticMinimap{ false };
    bool m_hdMode{ false };
    float m_floorSeparatorOpacity{ 1.0f };
};
