/*
 * New Walking (OTCv8 predictive walk) — matriz preditiva do client.
 *
 * Espelho exato da WalkMatrix do servidor (OTCv8 forgottenserver): um grid 7x7 centrado
 * no jogador que marca, por tile, um "carimbo" (contador crescente) de quando o servidor
 * avisou que aquele tile ficou intransitável. O client compara esse carimbo com o que
 * previu ao enviar um passo (predictiveWalkId) para não reprever um tile que o servidor
 * já negou. Ver tools/newwalk/PROTOCOL.md.
 */
#pragma once

#include "position.h"

#include <cstdint>
#include <cstdlib>

class WalkMatrix
{
public:
    void updatePosition(const Position& newPos)
    {
        const int32_t xdiff = m_pos.x - newPos.x;
        const int32_t ydiff = m_pos.y - newPos.y;
        if (m_pos.z != newPos.z || std::abs(xdiff) > 6 || std::abs(ydiff) > 6) {
            m_pos = newPos;
            return clear();
        }
        m_pos = newPos;

        if (xdiff < 0) {
            for (int x = 0; x < 7; ++x)
                for (int y = 0; y < 7; ++y)
                    m_matrix[x][y] = (x - xdiff > 6) ? 0 : m_matrix[x - xdiff][y];
        }
        if (xdiff > 0) {
            for (int x = 6; x >= 0; --x)
                for (int y = 6; y >= 0; --y)
                    m_matrix[x][y] = (x - xdiff < 0) ? 0 : m_matrix[x - xdiff][y];
        }
        if (ydiff < 0) {
            for (int x = 0; x < 7; ++x)
                for (int y = 0; y < 7; ++y)
                    m_matrix[x][y] = (y - ydiff > 6) ? 0 : m_matrix[x][y - ydiff];
        }
        if (ydiff > 0) {
            for (int x = 6; x >= 0; --x)
                for (int y = 6; y >= 0; --y)
                    m_matrix[x][y] = (y - ydiff < 0) ? 0 : m_matrix[x][y - ydiff];
        }
    }

    bool inRange(const Position& pos2) const
    {
        if (m_pos.z != pos2.z)
            return false;
        return std::abs(m_pos.x - pos2.x) <= 3 && std::abs(m_pos.y - pos2.y) <= 3;
    }

    int32_t update(const Position& pos2, const int32_t value = 0)
    {
        if (m_pos.z != pos2.z)
            return 0;
        const int32_t xdiff = m_pos.x - pos2.x;
        const int32_t ydiff = m_pos.y - pos2.y;
        if (std::abs(xdiff) > 3 || std::abs(ydiff) > 3)
            return 0;
        if (value != 0) {
            m_matrix[3 - xdiff][3 - ydiff] = value;
            return value;
        }
        m_matrix[3 - xdiff][3 - ydiff] = ++m_counter;
        return m_counter;
    }

    int32_t get(const Position& pos2) const
    {
        if (m_pos.z != pos2.z)
            return 0;
        const int32_t xdiff = m_pos.x - pos2.x;
        const int32_t ydiff = m_pos.y - pos2.y;
        if (std::abs(xdiff) > 3 || std::abs(ydiff) > 3)
            return 0;
        return m_matrix[3 - xdiff][3 - ydiff];
    }

    void clear()
    {
        for (auto& col : m_matrix)
            for (auto& cell : col)
                cell = 0;
    }

private:
    Position m_pos;
    int32_t m_matrix[7][7] = { { 0 } };
    int32_t m_counter = 0;
};
