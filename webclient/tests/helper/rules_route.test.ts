import { describe, expect, it } from "vitest";
import { RouteEngine, floorAnchor, indexOnFloor, nextNodeIndex } from "@/core/helper/Route";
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
  it("skip nearby: o node da vez conta como cumprido quando ja' se esta' nele, e encadeia", () => {
    expect(nextNodeIndex(nodes, 0, { x: 1, y: 1, z: 7 }, 2)).toBe(1);  // em cima do node 0 -> mira o 1
    expect(nextNodeIndex(nodes, 0, { x: 5, y: 5, z: 7 }, 2)).toBe(0);  // longe de todos: mantem
    expect(nextNodeIndex(nodes, 3, { x: 30, y: 0, z: 7 }, 2)).toBe(0); // no ultimo: volta ao primeiro
    // a rota anda em ORDEM: estar perto de um node mais a frente nao pula o node da vez
    expect(nextNodeIndex(nodes, 0, { x: 9, y: 1, z: 7 }, 2)).toBe(0);
  });
  it("um node distante na lista, mas perto no mapa, nao rouba a decisao (o bug do circuito de ida e volta)", () => {
    // circuito que desce e volta pelo mesmo corredor: o node 3 (volta) fica a 1 SQM do node 0 (ida)
    const circuito = [{ x: 0, y: 0, z: 7 }, { x: 10, y: 0, z: 7 }, { x: 20, y: 0, z: 7 }, { x: 1, y: 0, z: 7 }];
    // em cima do node 0: tem que mirar o 1, e nao "o seguinte do node 3" (que seria o 0 de novo)
    expect(nextNodeIndex(circuito, 0, { x: 0, y: 0, z: 7 }, 2)).toBe(1);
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

describe("ancora de andar: o node exige um andar e o personagem nao esta' nele", () => {
  // o mesmo circuito de cima, mas o primeiro node de cada andar declara a escada que leva ate' la'
  const escadaDesce = { x: 8, y: 4, z: 9 };
  const escadaSobe = { x: 0, y: 8, z: 10 };
  const nodes = [
    { x: 0, y: 0, z: 9 }, { x: 4, y: 0, z: 9 }, { x: 8, y: 0, z: 9 },
    escadaDesce,
    { x: 8, y: 4, z: 10, back: escadaDesce }, { x: 2, y: 4, z: 10 },
    escadaSobe,
    { x: 0, y: 0, z: 9, back: escadaSobe },
  ];
  it("devolve a escada so' quando o andar nao bate", () => {
    expect(floorAnchor(nodes[4], { x: 0, y: 0, z: 9 })).toEqual(escadaDesce);
    expect(floorAnchor(nodes[4], { x: 0, y: 0, z: 10 })).toBeUndefined(); // ja' esta' no andar
    expect(floorAnchor(nodes[0], { x: 0, y: 0, z: 10 })).toBeUndefined(); // node sem ancora
    expect(floorAnchor(undefined, { x: 0, y: 0, z: 9 })).toBeUndefined();
  });
  /** anda a rota ate' o tile da escada, node a node, como o cavebot faz em jogo */
  const ateAEscada = (r: RouteEngine, cfg: { follow: boolean; skipNearby: number }, passo: () => void) => {
    for (const p of [{ x: 0, y: 0, z: 9 }, { x: 4, y: 0, z: 9 }, { x: 8, y: 0, z: 9 }]) { r.tick(nodes, p, cfg, false); passo(); }
  };
  it("nao pisou na escada: volta ate' ela em vez de reordenar o circuito", () => {
    let now = 0;
    const r = new RouteEngine(() => now);
    const cfg = { follow: true, skipNearby: 2 };
    ateAEscada(r, cfg, () => { now += 600; });
    // chegou no tile da escada mas continua no z=9: o node da vez e' o 4, que exige o z=10
    const t = r.tick(nodes, { x: 8, y: 4, z: 9 }, cfg, false);
    expect(t.index).toBe(4);
    expect(t.walkTo).toEqual(escadaDesce);
    expect(t.status).toContain("escada");
    // pisou: agora no z=10, a rota segue do MESMO node, sem ter perdido o andar
    now = 1000;
    const u = r.tick(nodes, { x: 8, y: 5, z: 10 }, cfg, false);
    expect(u.walkTo).toEqual(nodes[5]);
    expect(u.status).not.toContain("escada");
  });
  it("sem a ancora, o circuito e' reordenado e o andar de baixo fica para tras", () => {
    const semAncora = nodes.map((n) => ({ x: n.x, y: n.y, z: n.z }));
    let now = 0;
    const r = new RouteEngine(() => now);
    const cfg = { follow: true, skipNearby: 2 };
    for (const p of [{ x: 0, y: 0, z: 9 }, { x: 4, y: 0, z: 9 }, { x: 8, y: 0, z: 9 }]) { r.tick(semAncora, p, cfg, false); now += 600; }
    const t = r.tick(semAncora, { x: 8, y: 4, z: 9 }, cfg, false);
    expect(t.index).toBe(7); // pulou para o node do z=9 la' no fim da volta
  });
  it("empacou em cima da escada: o relogio de travado continua valendo", () => {
    let now = 0;
    const r = new RouteEngine(() => now);
    const cfg = { follow: true, skipNearby: 2 };
    const parado = { x: 8, y: 4, z: 9 };
    ateAEscada(r, cfg, () => { now += 600; });
    r.tick(nodes, parado, cfg, false);
    now += 5000;
    const t = r.tick(nodes, parado, cfg, false);
    expect(t.status).toContain("travou");
  });
});
