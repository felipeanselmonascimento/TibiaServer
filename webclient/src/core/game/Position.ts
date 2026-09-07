export interface Position {
  readonly x: number;
  readonly y: number;
  readonly z: number;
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
