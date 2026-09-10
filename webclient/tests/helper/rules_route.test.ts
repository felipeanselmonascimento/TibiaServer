import { describe, expect, it } from "vitest";
import { RouteEngine, indexOnFloor, nextNodeIndex } from "@/core/helper/Route";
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

describe("rota com escada (hunt de mais de um andar)", () => {
  // como sai do gerador: nodes do z=9, o tile da escada, nodes do z=10 e a escada de volta
  const nodes = [
    { x: 0, y: 0, z: 9 }, { x: 4, y: 0, z: 9 }, { x: 8, y: 0, z: 9 }, // andar de cima
    { x: 8, y: 4, z: 9 },                                            // escada para baixo
    { x: 8, y: 4, z: 10 }, { x: 2, y: 4, z: 10 },                    // andar de baixo
    { x: 0, y: 8, z: 10 },                                           // escada de volta
  ];
  it("acha o primeiro node do andar atual, andando para frente e dando a volta", () => {
    expect(indexOnFloor(nodes, 4, 10)).toBe(4);
    expect(indexOnFloor(nodes, 3, 10)).toBe(4); // parado na escada, ja' no z=10: mira o de baixo
    expect(indexOnFloor(nodes, 6, 9)).toBe(0);  // depois da escada de volta: recomeca o circuito
    expect(indexOnFloor(nodes, 0, 7)).toBe(-1); // nenhum node neste andar
  });
  it("desceu a escada: mira o node do andar novo na hora, sem esperar o timeout de travado", () => {
    let now = 0;
    const r = new RouteEngine(() => now);
    const cfg = { follow: true, skipNearby: 2 };
    r.tick(nodes, { x: 0, y: 0, z: 9 }, cfg, false);
    now = 2000; // pisou na escada: o servidor ja' colocou o personagem no z=10
    const t = r.tick(nodes, { x: 8, y: 4, z: 10 }, cfg, false);
    expect(t.index).toBe(5);          // pulou os nodes do z=9 e o proprio tile da escada
    expect(t.walkTo).toEqual(nodes[5]);
    now = 4000; // subiu de volta pela escada do fim da rota
    const u = r.tick(nodes, { x: 0, y: 7, z: 9 }, cfg, false);
    expect(u.index).toBe(0);
    expect(u.status).not.toContain("travou");
  });
});
