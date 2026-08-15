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
#include <framework/core/declarations.h>

#include <mutex>
#include <string>
#include <unordered_map>
#include <vector>

// A versao estatica do cache OTDH do RubinOT: a pilha de item-ids de cada tile do
// mapa, gerada do .otbm por tools/minimap/make_hd_tiles.py (hdmap.bin). E o que
// permite ao modo HD do minimapa desenhar sprites reais em QUALQUER lugar do mapa,
// nao so na area viva transmitida pelo servidor — o UIMinimap::drawHD pede aqui os
// tiles que o g_map nao tem.
//
// Formato do arquivo (little-endian), versao 1:
//   "EHDM"  u16 version  u16 chunkTiles(=64)  u32 chunkCount
//   chunkCount x { u16 cx, u16 cy, u8 z, u8 rsv, u32 offset, u32 compSize, u32 rawSize }
//   blobs zlib
// Blob: sequencia de tiles { u8 dx, u8 dy, u8 n, n x { u16 id, u8 count } }.
//
// Os chunks sao descomprimidos e materializados em TilePtr sob demanda, com LRU —
// os Tiles construidos aqui NAO moram no g_map (nao interferem com o jogo).
class StaticHdMap
{
public:
    // Le o indice e mantem o arquivo aberto para os chunks. Chamada repetida com o
    // mesmo caminho e no-op (o modulo chama a cada login). Devolve false se o
    // arquivo nao existe ou e invalido (ai o HD fica so com os tiles vivos).
    bool load(const std::string& path);
    void clear();

    bool isLoaded() const
    {
        const std::scoped_lock lock(m_mutex);
        return !m_chunks.empty();
    }
    bool hasFloor(int floor) const;

    // Tile estatico da posicao, ou nullptr se o dataset nao cobre. O TilePtr e
    // cacheado (mesmo objeto enquanto o chunk estiver no LRU) — nao modificar.
    TilePtr getTile(const Position& pos);

private:
    struct Chunk
    {
        uint32_t offset{ 0 };
        uint32_t compSize{ 0 };
        uint32_t rawSize{ 0 };
        bool built{ false };
        bool buildFailed{ false };
        uint64_t lastUse{ 0 };
        std::vector<TilePtr> tiles;     // chunkTiles*chunkTiles, esparso (nullptr)
    };

    static uint64_t makeKey(const int cx, const int cy, const int z)
    {
        return (static_cast<uint64_t>(z) << 32) | (static_cast<uint64_t>(cy) << 16) | static_cast<uint64_t>(cx);
    }

    bool buildChunk(uint64_t key, Chunk& chunk);
    void evictIfNeeded();
    void clearUnlocked();

    // O render (drawHD) roda em thread de pool e o load() vem do Lua na thread
    // principal — o lock cobre indice, chunks e o proprio FileStream.
    mutable std::mutex m_mutex;

    std::unordered_map<uint64_t, Chunk> m_chunks;
    std::vector<bool> m_floors = std::vector<bool>(16, false);

    FileStreamPtr m_file;
    std::string m_path;

    int m_chunkTiles{ 64 };
    uint64_t m_useCounter{ 0 };
    int m_builtCount{ 0 };

    // Teto de chunks materializados: 16 chunks de 64x64 tiles cobrem 4x a maior
    // viewport possivel do drawHD (HD_MAX_SPAN 64) com folga de navegacao.
    static constexpr int MAX_BUILT_CHUNKS = 16;
};

extern StaticHdMap g_staticHdMap;
