import { describe, expect, it } from "vitest";
import { RouteEngine, nextNodeIndex } from "@/core/helper/Route";
import { stanceFor, type StanceRule } from "@/core/helper/Stance";

describe("regra por monstro: Count + faixa de HP", () => {
  const base = { mode: "chase" as const, distance: 3, fleeBelow: 0, avoid: "none" as const, danger: 1 };
  const rules: StanceRule[] = [
    { ...base, name: "Dragon", minCount: 1, hpMin: 0, hpMax: 100, mode: "distance", distance: 4, priority: 1, enabled: true },
    { ...base, name: "Dragon", minCount: 3, hpMin: 0, hpMax: 100, mode: "distance", distance: 6, fleeBelow: 50, priority: 2, enabled: true },
    { ...base, name: "Dragon", minCount: 1, hpMin: 0, hpMax: 20, mode: "chase", priority: 3, enabled: true },
  ];
  it("1 dragon com vida cheia: regra geral; 3 dragons: a de count 3; dragon abaixo de 20%: a faixa estreita", () => {
    expect(stanceFor("Dragon", 90, 1, rules, base).distance).toBe(4);
    expect(stanceFor("dragon", 90, 3, rules, base).fleeBelow).toBe(50);
    expect(stanceFor("Dragon", 10, 1, rules, base).mode).toBe("chase");
  });
  it("monstro sem regra cai no padrao com prioridade 0", () => {
    expect(stanceFor("Rat", 50, 1, rules, base)).toEqual({ ...base, priority: 0 });
  });
});

describe("rota por nodes", () => {
  const nodes = [{ x: 0, y: 0, z: 7 }, { x: 10, y: 0, z: 7 }, { x: 20, y: 0, z: 7 }, { x: 30, y: 0, z: 7 }];
  it("skip nearby: perto de um node a frente pula para o seguinte dele", () => {
    expect(nextNodeIndex(nodes, 0, { x: 9, y: 1, z: 7 }, 2)).toBe(2); // a 2 SQMs do node 1 -> mira o 2
    expect(nextNodeIndex(nodes, 0, { x: 5, y: 5, z: 7 }, 2)).toBe(0); // longe de todos: mantem
    expect(nextNodeIndex(nodes, 0, { x: 30, y: 0, z: 7 }, 2)).toBe(0); // no ultimo: volta ao primeiro
  });
  it("motor: pausa lutando, reemite o caminho ao mudar de node e pula node quando trava", () => {
    let now = 0;
    const r = new RouteEngine(() => now);
    const cfg = { follow: true, skipNearby: 2 };
    expect(r.tick(nodes, { x: 5, y: 5, z: 7 }, cfg, true).walkTo).toBeUndefined();
    const t1 = r.tick(nodes, { x: 5, y: 5, z: 7 }, cfg, false);
    expect(t1.walkTo).toEqual(nodes[0]);
    now = 500;
    expect(r.tick(nodes, { x: 5, y: 5, z: 7 }, cfg, false).walkTo).toBeUndefined(); // ainda dentro do intervalo
    now = 4100; // parado no mesmo lugar > 3,5 s: travou -> pula
    const t3 = r.tick(nodes, { x: 5, y: 5, z: 7 }, cfg, false);
    expect(t3.index).toBe(1);
    expect(t3.status).toContain("travou");
  });
});
