import { describe, expect, it } from "vitest";
import { Direction } from "@/core/game/Position";
import { CostMap, COST_FIELD, COST_FREE, type TileInfo } from "@/core/helper/CostMap";
import { chooseStep, keepDistanceStep, type StepContext } from "@/core/helper/Stance";

const me = { x: 100, y: 100, z: 7 };
const open = (): TileInfo => ({ walkable: true, creature: false, field: false });

describe("CostMap", () => {
  it("tile livre custa 1; campo custa 1 + 500; desconhecido/bloqueado/criatura = Infinity", () => {
    const m = new CostMap(me, 9, (p) => (p.x === 101 ? { walkable: true, creature: false, field: true } : p.x === 102 ? undefined : p.x === 103 ? { walkable: false, creature: false, field: false } : p.x === 104 ? { walkable: true, creature: true, field: false } : open()));
    expect(m.cost({ x: 100, y: 100, z: 7 })).toBe(COST_FREE);
    expect(m.cost({ x: 101, y: 100, z: 7 })).toBe(COST_FREE + COST_FIELD);
    expect(m.cost({ x: 102, y: 100, z: 7 })).toBe(Infinity);
    expect(m.cost({ x: 103, y: 100, z: 7 })).toBe(Infinity);
    expect(m.cost({ x: 104, y: 100, z: 7 })).toBe(Infinity);
  });
  it("perigo do monstro cai com a distancia e escala com o danger", () => {
    const m = new CostMap(me, 9, open);
    m.addSources([{ position: { x: 105, y: 100, z: 7 }, direction: Direction.North, danger: 2, avoid: "none" }]);
    const c1 = m.cost({ x: 104, y: 100, z: 7 }), c3 = m.cost({ x: 102, y: 100, z: 7 }), c6 = m.cost({ x: 99, y: 100, z: 7 });
    expect(c1).toBeGreaterThan(c3);
    expect(c3).toBeGreaterThan(c6);
    expect(c6).toBe(COST_FREE); // fora do raio
    const m0 = new CostMap(me, 9, open);
    m0.addSources([{ position: { x: 105, y: 100, z: 7 }, direction: Direction.North, danger: 0, avoid: "none" }]);
    expect(m0.cost({ x: 104, y: 100, z: 7 })).toBe(COST_FREE);
  });
  it("wave marca um cone na frente do monstro; beam uma linha; nada atras", () => {
    const m = new CostMap(me, 9, open);
    m.addSources([{ position: { x: 100, y: 105, z: 7 }, direction: Direction.North, danger: 0, avoid: "wave" }]);
    expect(m.cost({ x: 100, y: 104, z: 7 })).toBeGreaterThan(COST_FREE); // 1 na frente
    expect(m.cost({ x: 101, y: 103, z: 7 })).toBeGreaterThan(COST_FREE); // cone abre
    expect(m.cost({ x: 100, y: 106, z: 7 })).toBe(COST_FREE); // atras
    const b = new CostMap(me, 9, open);
    b.addSources([{ position: { x: 100, y: 105, z: 7 }, direction: Direction.North, danger: 0, avoid: "beam" }]);
    expect(b.cost({ x: 100, y: 99, z: 7 })).toBeGreaterThan(COST_FREE); // linha longa
    expect(b.cost({ x: 101, y: 103, z: 7 })).toBe(COST_FREE); // beam nao abre
  });
});

describe("postura com mapa de custos", () => {
  const ctx = (over: Partial<StepContext>, cost: (p: { x: number; y: number }) => number = () => 1): StepContext => ({
    me, monsters: [], target: null, setting: { mode: "distance", distance: 3, fleeBelow: 0, avoid: "none", danger: 1 }, cost: (p) => cost(p), costHere: 1, ...over,
  });
  it("manter distancia: entre dois passos que afastam igual, escolhe o tile sem campo", () => {
    // bicho a leste colado; oeste e' o passo natural, mas (99,100) e' campo: vai para a diagonal NW/SW ou fica no mais barato
    const field = (p: { x: number; y: number }) => (p.x === 99 && p.y === 100 ? 501 : 1);
    const dir = keepDistanceStep(ctx({ monsters: [{ x: 101, y: 100, z: 7 }], target: { x: 101, y: 100, z: 7 } }, field), 3);
    // contorna pelo norte/sul (2 passos retos = 2 de tempo) ou pela diagonal (3): nunca pisa no campo
    expect(dir).not.toBeNull();
    expect([Direction.West, Direction.East, Direction.NorthEast, Direction.SouthEast]).not.toContain(dir);
  });
  it("melee num campo sem bicho perto: sai para o vizinho mais barato; em tile bom fica", () => {
    const dir = chooseStep(ctx({ setting: { mode: "chase", distance: 3, fleeBelow: 0, avoid: "none", danger: 1 }, costHere: 501 }));
    expect(dir).not.toBeNull();
    const stay = chooseStep(ctx({ setting: { mode: "chase", distance: 3, fleeBelow: 0, avoid: "none", danger: 1 }, target: { x: 101, y: 100, z: 7 }, monsters: [{ x: 101, y: 100, z: 7 }] }));
    expect(stay).toBeNull();
  });
});
