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

#include "statichdmap.h"

#include "item.h"
#include "thingtypemanager.h"
#include "tile.h"
#include <framework/core/filestream.h>
#include <framework/core/logger.h>
#include <framework/core/resourcemanager.h>

#include <zlib.h>

StaticHdMap g_staticHdMap;

bool StaticHdMap::load(const std::string& path)
{
    const std::scoped_lock lock(m_mutex);

    if (m_path == path && !m_chunks.empty())
        return true;

    clearUnlocked();

    FileStreamPtr file;
    try {
        file = g_resources.openFile(path);
    } catch (const std::exception&) {
        return false;      // sem hdmap.bin: o HD fica so com os tiles vivos
    }
    if (!file)
        return false;

    // cache(true): o publish cifra o hdmap.bin junto dos outros assets (camada
    // 1c) — sem o decrypt aqui o magic "EHDM" nao bate e o live fica sem o HD
    // estatico (embaçado fora da area viva). Arquivo em texto (dev) nao tem o
    // header de cifra e passa intacto. Custo: o arquivo (~47 MB) fica em
    // memoria — inevitavel, a cifra e' do arquivo inteiro (nao ha seek parcial).
    file->cache(true);

    try {
        char magic[4];
        file->read(magic, 4);
        if (memcmp(magic, "EHDM", 4) != 0) {
            g_logger.warning("StaticHdMap: '{}' is not an EHDM file", path);
            return false;
        }

        const uint16_t version = file->getU16();
        if (version != 1) {
            g_logger.warning("StaticHdMap: '{}' has unsupported version {}", path, version);
            return false;
        }

        m_chunkTiles = file->getU16();
        const uint32_t count = file->getU32();
        if (m_chunkTiles <= 0 || m_chunkTiles > 256 || count == 0) {
            g_logger.warning("StaticHdMap: '{}' has bad header (chunkTiles={}, count={})", path, m_chunkTiles, count);
            return false;
        }

        m_chunks.reserve(count);
        for (uint32_t i = 0; i < count; ++i) {
            const uint16_t cx = file->getU16();
            const uint16_t cy = file->getU16();
            const uint8_t z = file->getU8();
            file->getU8();      // reservado
            Chunk chunk;
            chunk.offset = file->getU32();
            chunk.compSize = file->getU32();
            chunk.rawSize = file->getU32();
            m_chunks.emplace(makeKey(cx, cy, z), chunk);
            if (z < m_floors.size())
                m_floors[z] = true;
        }
    } catch (const std::exception& e) {
        g_logger.warning("StaticHdMap: failed reading '{}': {}", path, e.what());
        clearUnlocked();
        return false;
    }

    m_file = file;
    m_path = path;
    g_logger.info("StaticHdMap: indexed {} chunks from '{}'", m_chunks.size(), path);
    return true;
}

void StaticHdMap::clear()
{
    const std::scoped_lock lock(m_mutex);
    clearUnlocked();
}

void StaticHdMap::clearUnlocked()
{
    m_chunks.clear();
    m_floors.assign(16, false);
    m_file = nullptr;
    m_path.clear();
    m_useCounter = 0;
    m_builtCount = 0;
}

bool StaticHdMap::hasFloor(const int floor) const
{
    const std::scoped_lock lock(m_mutex);
    return floor >= 0 && floor < static_cast<int>(m_floors.size()) && m_floors[floor];
}

TilePtr StaticHdMap::getTile(const Position& pos)
{
    const std::scoped_lock lock(m_mutex);

    if (m_chunks.empty() || !pos.isMapPosition())
        return nullptr;

    const auto it = m_chunks.find(makeKey(pos.x / m_chunkTiles, pos.y / m_chunkTiles, pos.z));
    if (it == m_chunks.end())
        return nullptr;

    // O carimbo de uso entra ANTES do build: o evict do proprio buildChunk
    // despeja o menor lastUse, e um chunk recem-nascido com lastUse=0 era
    // despejado NA HORA — getTile indexava o vetor vazio e crashava (foi o
    // crash do 17o chunk, arrastando o mapa da cyclopedia).
    Chunk& chunk = it->second;
    chunk.lastUse = ++m_useCounter;

    if (!chunk.built) {
        if (chunk.buildFailed || !buildChunk(it->first, chunk))
            return nullptr;
    }

    return chunk.tiles[(pos.y % m_chunkTiles) * m_chunkTiles + (pos.x % m_chunkTiles)];
}

bool StaticHdMap::buildChunk(const uint64_t key, Chunk& chunk)
{
    if (!m_file) {
        chunk.buildFailed = true;
        return false;
    }

    std::vector<uint8_t> raw(chunk.rawSize);
    try {
        std::vector<uint8_t> comp(chunk.compSize);
        m_file->seek(chunk.offset);
        m_file->read(comp.data(), chunk.compSize);

        uLongf destLen = chunk.rawSize;
        if (uncompress(raw.data(), &destLen, comp.data(), chunk.compSize) != Z_OK || destLen != chunk.rawSize) {
            g_logger.warning("StaticHdMap: chunk at offset {} failed to decompress", chunk.offset);
            chunk.buildFailed = true;
            return false;
        }
    } catch (const std::exception& e) {
        g_logger.warning("StaticHdMap: chunk read error: {}", e.what());
        chunk.buildFailed = true;
        return false;
    }

    // O blob guarda so os deltas dentro do chunk; a base absoluta sai da chave.
    const int baseX = static_cast<int>(key & 0xFFFF) * m_chunkTiles;
    const int baseY = static_cast<int>((key >> 16) & 0xFFFF) * m_chunkTiles;
    const int z = static_cast<int>(key >> 32);

    chunk.tiles.assign(static_cast<size_t>(m_chunkTiles) * m_chunkTiles, nullptr);

    size_t i = 0;
    const size_t n = raw.size();
    while (i + 3 <= n) {
        const int dx = raw[i];
        const int dy = raw[i + 1];
        const int itemCount = raw[i + 2];
        i += 3;
        if (dx >= m_chunkTiles || dy >= m_chunkTiles || i + static_cast<size_t>(itemCount) * 3 > n)
            break;      // dado corrompido: fica com o que ja montou

        const Position tilePos(baseX + dx, baseY + dy, z);
        const auto& tile = std::make_shared<Tile>(tilePos);
        for (int j = 0; j < itemCount; ++j) {
            const uint16_t id = static_cast<uint16_t>(raw[i]) | (static_cast<uint16_t>(raw[i + 1]) << 8);
            const uint8_t count = raw[i + 2];
            i += 3;
            if (!g_things.isValidDatId(id, ThingCategoryItem))
                continue;
            const auto& item = Item::create(id);
            if (!item)
                continue;
            if (count > 1)
                item->setCountOrSubType(count);
            tile->addThing(item, -1);
        }
        chunk.tiles[dy * m_chunkTiles + dx] = tile;
    }

    chunk.built = true;
    ++m_builtCount;
    evictIfNeeded();
    return true;
}

void StaticHdMap::evictIfNeeded()
{
    if (m_builtCount <= MAX_BUILT_CHUNKS)
        return;

    // Despeja o chunk construido ha mais tempo sem uso (o mapa de chunks e pequeno
    // o bastante para a varredura linear nao doer — e isto so roda no pan/zoom).
    while (m_builtCount > MAX_BUILT_CHUNKS) {
        Chunk* oldest = nullptr;
        for (auto& [key, chunk] : m_chunks) {
            if (chunk.built && (!oldest || chunk.lastUse < oldest->lastUse))
                oldest = &chunk;
        }
        if (!oldest)
            break;
        oldest->tiles.clear();
        oldest->tiles.shrink_to_fit();
        oldest->built = false;
        --m_builtCount;
    }
}
