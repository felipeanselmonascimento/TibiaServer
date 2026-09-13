import { describe, it, expect } from "vitest";
import { CONDITION_ICONS, HUNGRY_ICON, conditionsOf } from "@/core/game/PlayerConditions";
import { LocalPlayer } from "@/core/game/LocalPlayer";

/** o bit e' o valor do enum PlayerIcon do Canary (src/enums/player_icons.hpp) */
const bit = (n: number) => 1n << BigInt(n);

describe("icones de condicao (0xA2)", () => {
  it("cada bit do enum do servidor tem arte e nome, sem repetir bit", () => {
    expect(CONDITION_ICONS.map((c) => c.bit)).toEqual([...CONDITION_ICONS.map((c) => c.bit)].sort((a, b) => a - b));
    expect(new Set(CONDITION_ICONS.map((c) => c.bit)).size).toBe(CONDITION_ICONS.length);
    expect(new Set(CONDITION_ICONS.map((c) => c.key)).size).toBe(CONDITION_ICONS.length);
    for (const c of CONDITION_ICONS) expect(c.art).toMatch(/^[a-z_]+$/);
  });

  it("sem estado nenhum, nenhum icone", () => {
    expect(conditionsOf(0n)).toEqual([]);
  });

  it("protection zone e combate sao os bits 14 e 7 (Pigeon/Swords do Canary)", () => {
    expect(conditionsOf(bit(14)).map((c) => c.key)).toEqual(["pz"]);
    expect(conditionsOf(bit(7)).map((c) => c.key)).toEqual(["swords"]);
    expect(conditionsOf(bit(13)).map((c) => c.art)).toEqual(["protection_zone_block"]);
  });

  it("varios ao mesmo tempo saem na ordem do bit", () => {
    const states = bit(1) | bit(0) | bit(5) | bit(15);
    expect(conditionsOf(states).map((c) => c.key)).toEqual(["poison", "burn", "paralyze", "bleeding"]);
  });

  it("bit acima do u32 nao estoura (maldicoes de Goshnar e mentor vivem la' em cima)", () => {
    expect(conditionsOf(bit(25) | bit(29)).map((c) => c.key)).toEqual(["goshnar5", "mentor"]);
    expect(conditionsOf(bit(63))).toEqual([]);
  });

  it("o jogador expoe as condicoes e o isInPz continua de pe'", () => {
    const p = new LocalPlayer();
    p.states = bit(14) | bit(2);
    expect(p.conditions.map((c) => c.key)).toEqual(["energy", "pz"]);
    expect(p.isInPz).toBe(true);
    p.states = bit(2);
    expect(p.isInPz).toBe(false);
  });
});

describe("fome (regenerationTime do 0xA0, como o skills.lua do client de PC)", () => {
  it("entra por ultimo na fileira quando pedida, sem mexer nos bits", () => {
    expect(conditionsOf(bit(14), true).map((c) => c.key)).toEqual(["pz", "hungry"]);
    expect(conditionsOf(0n, true)).toEqual([HUNGRY_ICON]);
    expect(conditionsOf(bit(14), false).map((c) => c.key)).toEqual(["pz"]);
  });
  it("no jogador: comida zerada = fome; antes do 1o stats nao acende", () => {
    const p = new LocalPlayer();
    expect(p.conditions).toEqual([]); // maxHealth 0: stats ainda nao chegou
    p.stats.maxHealth = 100; p.stats.regenerationTime = 0;
    expect(p.conditions.map((c) => c.key)).toEqual(["hungry"]);
    p.stats.regenerationTime = 600;
    expect(p.conditions).toEqual([]);
  });
});
