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

#include "realminimap.h"

#include "satellitemap.h"

RealMinimap g_realMinimap;

void RealMinimap::clean()
{
    m_regions.clear();
    m_nextRegionId = 1;
    m_housePosition = Position();
}

uint32_t RealMinimap::loadRegion(const std::string& image, const Position& fromPos, const uint32_t areaId,
                                 const int lod, const int size, const std::string& markedColor)
{
    const uint32_t id = m_nextRegionId++;

    MinimapRegion region;
    region.id = id;
    region.areaId = areaId;
    region.image = image;
    region.markedColor = markedColor;
    region.fromPos = fromPos;
    // `size` vem em tiles e `lod` e a escala do recorte — a regiao cobre o quadrado a partir da
    // ponta de cima.
    const int span = std::max(1, size * std::max(1, lod));
    region.toPos = Position(fromPos.x + span, fromPos.y + span, fromPos.z);

    m_regions[id] = region;
    return id;
}

void RealMinimap::enableRegion(const uint32_t id)
{
    if (const auto it = m_regions.find(id); it != m_regions.end())
        it->second.enabled = true;
}

void RealMinimap::disableRegion(const uint32_t id)
{
    if (const auto it = m_regions.find(id); it != m_regions.end())
        it->second.enabled = false;
}

bool RealMinimap::isRegionEnabled(const uint32_t id) const
{
    const auto it = m_regions.find(id);
    return it != m_regions.end() && it->second.enabled;
}

const MinimapRegion* RealMinimap::getRegion(const uint32_t id) const
{
    const auto it = m_regions.find(id);
    return it != m_regions.end() ? &it->second : nullptr;
}

int RealMinimap::loadImage(const std::string& dir, const std::string& view, const Position& /*topLeft*/)
{
    // "satellite" e a composicao de superficie; o resto e o mapa estatico do mundo. Os dois
    // saem dos mesmos chunks, que quem indexa e o SatelliteMap.
    return g_satelliteMap.loadDirectory(dir);
}

int RealMinimap::changeHouseFloor(const bool up)
{
    // botao de andar da aba Houses: sobe/desce UM andar a partir do atual (subir =
    // z menor) e devolve o andar resultante -- o house.lua usa o retorno direto na
    // troca de vista (satellite ate z 7, minimap dali para baixo).
    if (m_housePosition.isValid()) {
        const int floor = m_housePosition.z + (up ? -1 : 1);
        m_housePosition.z = static_cast<uint8_t>(std::clamp(floor, 0, 15));
    }

    return m_housePosition.z;
}
