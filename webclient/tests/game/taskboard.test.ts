import { describe, it, expect } from "vitest";
import { TaskBoardState, parsePool, comma, titleCase, type TaskBoardSnapshot } from "@/core/game/TaskBoard";

/**
 * Task Board (opcode estendido 115). O servidor manda tres tipos de mensagem e o
 * client so' reage: `json|` (snapshot inteiro), `pool|` (bestiario para a lista de
 * preferencias, que nao cabe no snapshot) e `prog|` (avanco de kill, sem snapshot).
 */

/** um snapshot minimo com o que os testes precisam */
function snapshot(extra: Partial<TaskBoardSnapshot> = {}): TaskBoardSnapshot {
  return {
    bal: { htp: 1000, bp: 40, ss: 3, rt: 2 },
    daily: false,
    diffs: [
      { id: "beginner", level: 0, ok: true }, { id: "adept", level: 30, ok: true },
      { id: "expert", level: 150, ok: false }, { id: "master", level: 400, ok: false },
    ],
    bounty: {
      difficulty: "adept", rolledFor: "beginner", active: 2,
      offers: [
        { name: "rotworm", look: 26, colors: "0.0.0.0", need: 80, done: 0, tier: "normal", xp: 20000, pts: 3, tokens: 1 },
        { name: "dragon", look: 34, need: 120, done: 7, tier: "gold", xp: 480000, pts: 12, tokens: 1 },
        { name: "cyclops", look: 22, need: 90, done: 0, tier: "silver", xp: 45000, pts: 6, tokens: 1 },
      ],
    },
    prefs: { preferred: ["Dragon", "", "", "", ""], unwanted: ["", "", "", "", ""], unlocked: 2, costs: [0, 300, 600, 900, 1200], clearCost: 10 },
    talisman: {
      damage: { lvl: 3, pct: 3.5, nextPct: 4, cost: 5 }, leech: { lvl: 1, pct: 2.5, nextPct: 3, cost: 5 },
      loot: { lvl: 1, pct: 2.5, nextPct: 3, cost: 5 }, bestiary: { lvl: 96, pct: 100, nextPct: 0, cost: 0 },
    },
    weekly: {
      days: 3, choice: "adept", choicePending: false, completed: 2, killsDone: 1, delivDone: 1,
      mult: 1, killPts: 50, delivPts: 75, pendingHtp: 125,
      kills: [
        { name: "rotworm", look: 26, need: 40, done: 40, claimed: true, xp: 5000, htp: 50 },
        { name: "any", look: 0, need: 2000, done: 30, claimed: false, xp: 5000, htp: 50 },
      ],
      deliveries: [{ item: 3031, itemName: "gold coin", need: 10, done: 10, claimed: true, xp: 5000, htp: 75, avail: 0 }],
      killsExp: false, deliveryExp: true, expCost: 10000000, thresholds: [4, 8, 12, 16], factors: [1, 2, 3, 5, 8],
    },
    shop: [],
    promoTotal: 4,
    ...extra,
  };
}

describe("task board (opcode 115)", () => {
  it("aceita o snapshot e so' se declara pronto depois dele", () => {
    const tb = new TaskBoardState();
    expect(tb.snapshot).toBeNull();
    expect(tb.handle(`json|${JSON.stringify(snapshot())}`)).toBe(true);
    expect(tb.snapshot?.bounty.active).toBe(2);
    expect(tb.snapshot?.bal.bp).toBe(40);
  });

  it("snapshot quebrado nao derruba o estado que ja' existe", () => {
    const tb = new TaskBoardState();
    tb.handle(`json|${JSON.stringify(snapshot())}`);
    expect(tb.handle("json|{isso nao e' json}")).toBe(false);
    expect(tb.snapshot?.bal.htp).toBe(1000); // o anterior continua de pe'
  });

  it("com escolha semanal pendente a janela abre na aba Weekly", () => {
    const tb = new TaskBoardState();
    tb.requested();
    const s = snapshot();
    s.weekly.choicePending = true;
    tb.handle(`json|${JSON.stringify(s)}`);
    expect(tb.tab).toBe("weekly");
    // e o pulo e' so' na PRIMEIRA vez: depois o jogador manda na aba
    tb.tab = "shop";
    tb.handle(`json|${JSON.stringify(s)}`);
    expect(tb.tab).toBe("shop");
  });

  it("o pool vem fora do snapshot, com as cores opcionais", () => {
    const tb = new TaskBoardState();
    tb.handle("pool|Amazon:137:113.113.115.95,Dragon:34:,Rotworm:26:0.0.0.0");
    expect(tb.pool).toHaveLength(3);
    expect(tb.pool[0]).toEqual({ name: "Amazon", look: 137, colors: "113.113.115.95" });
    expect(tb.pool[1]).toEqual({ name: "Dragon", look: 34 }); // sem template: sem cores
    expect(tb.poolCreature("dragon")?.look).toBe(34); // a busca ignora a caixa
  });

  it("`prog` anda com as mortes sem trocar o snapshot inteiro", () => {
    const tb = new TaskBoardState();
    tb.handle(`json|${JSON.stringify(snapshot())}`);
    const antes = tb.version;
    expect(tb.handle("prog|33|1:40,2:31")).toBe(true);
    expect(tb.version).toBeGreaterThan(antes);
    expect(tb.snapshot?.bounty.offers[1]?.done).toBe(33); // a ATIVA e' a 2
    expect(tb.snapshot?.bounty.offers[0]?.done).toBe(0);
    expect(tb.snapshot?.weekly.kills[1]?.done).toBe(31);
    expect(tb.snapshot?.bal.htp).toBe(1000); // saldo nao vem no prog
  });

  it("`prog` antes do primeiro snapshot e' descartado", () => {
    const tb = new TaskBoardState();
    expect(tb.handle("prog|10|1:2")).toBe(false);
  });

  it("conta as tasks semanais fechadas (o rodape da recompensa usa)", () => {
    const tb = new TaskBoardState();
    tb.handle(`json|${JSON.stringify(snapshot())}`);
    expect(tb.weeklyDone).toEqual({ kills: 1, deliveries: 1 });
  });

  it("sair do jogo zera o quadro (o proximo login pede tudo de novo)", () => {
    const tb = new TaskBoardState();
    tb.handle(`json|${JSON.stringify(snapshot())}`);
    tb.handle("pool|Dragon:34:");
    tb.open = true;
    tb.reset();
    expect(tb.snapshot).toBeNull();
    expect(tb.pool).toEqual([]);
    expect(tb.open).toBe(false);
  });

  it("as cores do template viram o outfit da miniatura", () => {
    expect(TaskBoardState.outfitOf(137, "113.113.115.95")).toMatchObject({ lookType: 137, head: 113, body: 113, legs: 115, feet: 95 });
    expect(TaskBoardState.outfitOf(34)).toMatchObject({ lookType: 34, head: 0, body: 0, legs: 0, feet: 0 });
  });

  it("pool com entrada torta nao contamina a lista", () => {
    expect(parsePool("Dragon:34:,lixo,:12:,Rat:21:")).toEqual([{ name: "Dragon", look: 34 }, { name: "Rat", look: 21 }]);
  });

  it("numero com separador e nome capitalizado, como o client de PC", () => {
    expect(comma(1234567)).toBe((1234567).toLocaleString("pt-BR"));
    expect(titleCase("shadow wolf")).toBe("Shadow Wolf");
  });
});
