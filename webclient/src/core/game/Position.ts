export interface Position {
  readonly x: number;
  readonly y: number;
  readonly z: number;
}

/**
 * Node da rota do autopilot. `back` e' a ANCORA DE ANDAR: o tile da escada que leva ate' o
 * andar deste node. Quando o cavebot mira o node e o personagem nao esta' no andar dele, vai
 * para `back` em vez de reordenar o circuito. Vem do catalogo do servidor (autopilot_hunts.lua).
 */
export interface RouteNode extends Position {
  readonly back?: Position;
}

export const Direction = {
  North: 0, East: 1, South: 2, West: 3,
  NorthEast: 4, SouthEast: 5, SouthWest: 6, NorthWest: 7,
} as const;
export type DirectionValue = (typeof Direction)[keyof typeof Direction];

export function translated(p: Position, dx: number, dy: number, dz = 0): Position {
  return { x: p.x + dx, y: p.y + dy, z: p.z + dz };
}

export function positionEquals(a: Position, b: Position): boolean {
  return a.x === b.x && a.y === b.y && a.z === b.z;
}

export function positionKey(p: Position): number {
  // x,y < 65536 e z < 16 cabem num inteiro seguro
  return (p.z * 65536 + p.y) * 65536 + p.x;
}

export function directionTo(from: Position, to: Position): DirectionValue {
  const dx = Math.sign(to.x - from.x);
  const dy = Math.sign(to.y - from.y);
  if (dx === 0 && dy < 0) return Direction.North;
  if (dx > 0 && dy < 0) return Direction.NorthEast;
  if (dx > 0 && dy === 0) return Direction.East;
  if (dx > 0 && dy > 0) return Direction.SouthEast;
  if (dx === 0 && dy > 0) return Direction.South;
  if (dx < 0 && dy > 0) return Direction.SouthWest;
  if (dx < 0 && dy === 0) return Direction.West;
  if (dx < 0 && dy < 0) return Direction.NorthWest;
  return Direction.South;
}

export function isDiagonal(d: DirectionValue): boolean {
  return d >= Direction.NorthEast;
}

/**
 * Espelho do `getPrimaryDirection` do servidor (utils/tools.cpp): eixo dominante, e no empate
 * manda o vertical. E' a direcao que o Canary usa para orientar a area de uma spell direcional
 * quando ela esta' com "aim at target" ligado, entao a contagem do Helper tem que usar a MESMA
 * conta, senao ele preve tiles diferentes dos que o servidor vai atingir. Nunca devolve diagonal.
 */
export function primaryDirectionTo(from: Position, to: Position): DirectionValue {
  const dx = to.x - from.x;
  const dy = to.y - from.y;
  if (Math.abs(dx) > Math.abs(dy)) return dx > 0 ? Direction.East : Direction.West;
  return dy > 0 ? Direction.South : Direction.North;
}

export const DIRECTION_DELTA: Record<DirectionValue, [number, number]> = {
  [Direction.North]: [0, -1], [Direction.East]: [1, 0], [Direction.South]: [0, 1], [Direction.West]: [-1, 0],
  [Direction.NorthEast]: [1, -1], [Direction.SouthEast]: [1, 1], [Direction.SouthWest]: [-1, 1], [Direction.NorthWest]: [-1, -1],
};
