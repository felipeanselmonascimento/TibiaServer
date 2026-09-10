import { describe, it, expect } from "vitest";
import { arrivedAtHunt, PRE_HUNT_PHASES } from "@/core/game/AutopilotPhases";

describe("chegada na hunt (fases do autopilot)", () => {
  it("toda fase de preparo que vira 'hunt' e' chegada", () => {
    for (const antes of PRE_HUNT_PHASES) expect(arrivedAtHunt(antes, "hunt")).toBe(true);
  });

  it("hunt <-> loot <-> flee nao e' chegada: a caçada ja' estava rolando", () => {
    expect(arrivedAtHunt("hunt", "hunt")).toBe(false);
    expect(arrivedAtHunt("loot", "hunt")).toBe(false);
    expect(arrivedAtHunt("flee", "hunt")).toBe(false);
  });

  it("entrar no jogo com a hunt ja' rodando nao fecha nada", () => {
    // o status do servidor chega depois do login: a fase pula de "stopped" para "hunt"
    expect(arrivedAtHunt("stopped", "hunt")).toBe(false);
    expect(arrivedAtHunt("", "hunt")).toBe(false);
  });

  it("so' 'hunt' e' chegada; as outras fases nao fecham janela", () => {
    for (const fase of ["loading", "start", "shop", "travel", "loot", "flee", "stopped"]) {
      expect(arrivedAtHunt("start", fase)).toBe(false);
    }
  });
});
