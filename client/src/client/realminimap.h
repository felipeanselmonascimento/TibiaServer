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

// declarations.h traz framework/global.h (Point, Fw::pi, RAD_TO_DEC) que
// position.h pressupoe; sem PCH (build de browser) ele e o primeiro include
// da unidade e quebrava.
#include "declarations.h"
#include "position.h"

#include <framework/graphics/declarations.h>
#include <map>
#include <string>

 // Regiao destacavel do mapa-mundi (cidade/area da cyclopedia). O `image` e o recorte pintado
 // por cima do mapa quando a regiao esta selecionada.
struct MinimapRegion
{
    uint32_t id{ 0 };
    uint32_t areaId{ 0 };
    std::string image;
    std::string markedColor;
    Position fromPos;
    Position toPos;
    bool enabled{ false };
};

// `g_realMinimap` do RubinOT: o acervo do mapa-mundi — as imagens de fundo, as regioes
// destacaveis e a casa em exibicao. O widget (UIRealMinimap) so desenha; quem guarda e este.
class RealMinimap
{
public:
    void clean();

    // Registra uma regiao e devolve o id usado por enableRegion/disableRegion.
    uint32_t loadRegion(const std::string& image, const Position& fromPos, uint32_t areaId,
                        int lod, int size, const std::string& markedColor);

    void enableRegion(uint32_t id);
    void disableRegion(uint32_t id);
    bool isRegionEnabled(uint32_t id) const;

    const std::map<uint32_t, MinimapRegion>& getRegions() const { return m_regions; }
    const MinimapRegion* getRegion(uint32_t id) const;

    // Carrega as imagens do mapa-mundi de um diretorio. `view` e "fullMinimap" ou "satellite".
    // Delega para o SatelliteMap, que e quem sabe ler os chunks.
    int loadImage(const std::string& dir, const std::string& view, const Position& topLeft);

    void setHousePosition(const Position& pos) { m_housePosition = pos; }
    Position getHousePosition() const { return m_housePosition; }
    int changeHouseFloor(bool up);

private:
    std::map<uint32_t, MinimapRegion> m_regions;
    uint32_t m_nextRegionId{ 1 };
    Position m_housePosition;
};

extern RealMinimap g_realMinimap;
