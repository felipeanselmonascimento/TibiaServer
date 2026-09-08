import { Direction, type DirectionValue, type Position } from "@/core/game/Position";

/**
 * Mapa de custos em volta do jogador (ideia lida do ElfBot NG 4.5.9, funcao 0x10013f16):
 * antes de dar um passo, cada tile ganha um custo — bloqueado, criatura, campo de fogo/
 * veneno/energia, perigo pela proximidade de cada monstro e as linhas de wave/beam na
 * direcao que o bicho olha. Toda postura decide o passo em cima deste mapa, entao
 * "manter distancia", "circular" e "aproximar" fogem de campo, de wave e de aglomerado
 * no mesmo calculo.
 */
export type AvoidMode = "none" | "wave" | "beam";

export interface DangerSource {
  position: Position;
  /** para onde o monstro olha (a wave/beam sai dali) */
  direction: DirectionValue;
  /** 0..5: peso do campo de perigo em volta dele (Danger do ElfBot) */
  danger: number;
  avoid: AvoidMode;
}

export interface TileInfo {
  walkable: boolean;
  creature: boolean;
  /** campo (fogo, veneno, energia): a flag "avoid" do appearances */
  field: boolean;
}

export const COST_FREE = 1;
export const COST_FIELD = 500;
/** custo do perigo por distancia ao monstro (0 = o tile dele), multiplicado pelo danger */
const DANGER_BY_DIST = [60, 40, 25, 12, 5];
const DANGER_RADIUS = DANGER_BY_DIST.length - 1;
const WAVE_COST = 40;
const WAVE_DEPTH = 5;
const BEAM_DEPTH = 7;

const key = (p: Position) => `${p.x},${p.y}`;
const DIR_DELTA: Record<DirectionValue, [number, number]> = {
  [Direction.North]: [0, -1], [Direction.East]: [1, 0], [Direction.South]: [0, 1], [Direction.West]: [-1, 0],
  [Direction.NorthEast]: [1, -1], [Direction.SouthEast]: [1, 1], [Direction.SouthWest]: [-1, 1], [Direction.NorthWest]: [-1, -1],
};

export class CostMap {
  private readonly extra = new Map<string, number>();

  constructor(readonly center: Position, readonly radius: number, private readonly info: (pos: Position) => TileInfo | undefined) {}

  /** soma o perigo de cada monstro (campo em volta + wave/beam na direcao que ele olha) */
  addSources(sources: DangerSource[]): void {
    for (const s of sources) {
      if (s.position.z !== this.center.z) continue;
      if (s.danger > 0) {
        for (let dy = -DANGER_RADIUS; dy <= DANGER_RADIUS; dy++) {
          for (let dx = -DANGER_RADIUS; dx <= DANGER_RADIUS; dx++) {
            const d = Math.max(Math.abs(dx), Math.abs(dy));
            this.add({ x: s.position.x + dx, y: s.position.y + dy, z: s.position.z }, s.danger * DANGER_BY_DIST[d]!);
          }
        }
      }
      if (s.avoid !== "none") {
        // so' as 4 direcoes retas: o jogo nao solta wave/beam na diagonal
        const [fx, fy] = DIR_DELTA[s.direction];
        if (fx !== 0 && fy !== 0) continue;
        const [lx, ly] = [fy, fx]; // perpendicular
        const depth = s.avoid === "wave" ? WAVE_DEPTH : BEAM_DEPTH;
        const per = WAVE_COST * (s.danger + 1);
        for (let d = 1; d <= depth; d++) {
          // wave abre em cone (1, 3, 3, 5, 5 tiles de largura); beam e' uma linha
          const half = s.avoid === "beam" ? 0 : d <= 1 ? 0 : d <= 3 ? 1 : 2;
          for (let k = -half; k <= half; k++) {
            this.add({ x: s.position.x + fx * d + lx * k, y: s.position.y + fy * d + ly * k, z: s.position.z }, per);
          }
        }
      }
    }
  }

  private add(pos: Position, amount: number): void {
    if (Math.abs(pos.x - this.center.x) > this.radius || Math.abs(pos.y - this.center.y) > this.radius) return;
    const k = key(pos);
    this.extra.set(k, (this.extra.get(k) ?? 0) + amount);
  }

  /** Infinity = nao da' para pisar (desconhecido, bloqueado, criatura) */
  cost(pos: Position): number {
    if (pos.z !== this.center.z) return Infinity;
    const t = this.info(pos);
    if (!t || !t.walkable || t.creature) return Infinity;
    return COST_FREE + (t.field ? COST_FIELD : 0) + (this.extra.get(key(pos)) ?? 0);
  }

  /** custo do tile onde o jogador esta' (a criatura ali e' ele mesmo) */
  costHere(pos: Position): number {
    const t = this.info(pos);
    if (!t) return COST_FREE;
    return COST_FREE + (t.field ? COST_FIELD : 0) + (this.extra.get(key(pos)) ?? 0);
  }

  canStep(pos: Position): boolean { return Number.isFinite(this.cost(pos)); }

  /** o piso deixa andar, ignorando criaturas (por onde um monstro chega) */
  walkable(pos: Position): boolean {
    if (pos.z !== this.center.z) return false;
    const t = this.info(pos);
    return !!t && t.walkable;
  }
}

/** a leitura do mapa que o CostMap precisa, a partir da GameMap do client (duck-typed: Tile/Thing) */
export interface TileLike { things: ReadonlyArray<unknown>; ground?: unknown }
export function tileInfoFrom(tile: TileLike | undefined): TileInfo | undefined {
  if (!tile || !tile.ground) return undefined;
  let walkable = true, creature = false, field = false;
  for (const raw of tile.things) {
    const t = raw as { isItem?: boolean; isCreature?: boolean; passable?: boolean; type?: { isNotWalkable?: boolean; isAvoid?: boolean } };
    if (t.isItem) { if (t.type?.isNotWalkable) walkable = false; if (t.type?.isAvoid) field = true; }
    else if (t.isCreature && !t.passable) creature = true;
  }
  return { walkable, creature, field };
}
