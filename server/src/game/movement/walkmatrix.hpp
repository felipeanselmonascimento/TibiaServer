/**
 * New Walking (OTCv8 predictive walk) — matriz preditiva por conexão.
 *
 * Grid 7x7 centrado no jogador que carimba (contador crescente) os tiles que o servidor
 * avisou terem ficado intransitáveis. O client manda, junto de cada passo predito, o
 * carimbo que conhecia (predictiveWalkId); se o servidor tem um carimbo mais novo para o
 * destino, o passo é obsoleto e é rejeitado. Espelho exato da WalkMatrix do client
 * (client/src/client/walkmatrix.h). Ver tools/newwalk/PROTOCOL.md.
 */
#pragma once

#include "game/movement/position.hpp"

#include <cstdint>
#include <cstdlib>

class WalkMatrix {
public:
	void updatePosition(const Position &newPos) {
		const int32_t xdiff = static_cast<int32_t>(pos.x) - newPos.x;
		const int32_t ydiff = static_cast<int32_t>(pos.y) - newPos.y;
		if (pos.z != newPos.z || std::abs(xdiff) > 6 || std::abs(ydiff) > 6) {
			pos = newPos;
			return clear();
		}
		pos = newPos;

		if (xdiff < 0) {
			for (int x = 0; x < 7; ++x)
				for (int y = 0; y < 7; ++y)
					matrix[x][y] = (x - xdiff > 6) ? 0 : matrix[x - xdiff][y];
		}
		if (xdiff > 0) {
			for (int x = 6; x >= 0; --x)
				for (int y = 6; y >= 0; --y)
					matrix[x][y] = (x - xdiff < 0) ? 0 : matrix[x - xdiff][y];
		}
		if (ydiff < 0) {
			for (int x = 0; x < 7; ++x)
				for (int y = 0; y < 7; ++y)
					matrix[x][y] = (y - ydiff > 6) ? 0 : matrix[x][y - ydiff];
		}
		if (ydiff > 0) {
			for (int x = 6; x >= 0; --x)
				for (int y = 6; y >= 0; --y)
					matrix[x][y] = (y - ydiff < 0) ? 0 : matrix[x][y - ydiff];
		}
	}

	bool inRange(const Position &pos2) const {
		if (pos.z != pos2.z) {
			return false;
		}
		return std::abs(static_cast<int32_t>(pos.x) - pos2.x) <= 3 && std::abs(static_cast<int32_t>(pos.y) - pos2.y) <= 3;
	}

	int32_t update(const Position &pos2, int32_t value = 0) {
		if (pos.z != pos2.z) {
			return 0;
		}
		const int32_t xdiff = static_cast<int32_t>(pos.x) - pos2.x;
		const int32_t ydiff = static_cast<int32_t>(pos.y) - pos2.y;
		if (std::abs(xdiff) > 3 || std::abs(ydiff) > 3) {
			return 0;
		}
		if (value != 0) {
			matrix[3 - xdiff][3 - ydiff] = value;
			return value;
		}
		matrix[3 - xdiff][3 - ydiff] = ++counter;
		return counter;
	}

	int32_t get(const Position &pos2) const {
		if (pos.z != pos2.z) {
			return 0;
		}
		const int32_t xdiff = static_cast<int32_t>(pos.x) - pos2.x;
		const int32_t ydiff = static_cast<int32_t>(pos.y) - pos2.y;
		if (std::abs(xdiff) > 3 || std::abs(ydiff) > 3) {
			return 0;
		}
		return matrix[3 - xdiff][3 - ydiff];
	}

	void clear() {
		for (auto &col : matrix) {
			for (auto &cell : col) {
				cell = 0;
			}
		}
	}

private:
	Position pos;
	int32_t matrix[7][7] = { { 0 } };
	int32_t counter = 0;
};
