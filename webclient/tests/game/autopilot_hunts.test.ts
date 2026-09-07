import { describe, expect, it } from "vitest";
import { parseAutopilotHunt } from "@/core/game/GameSession";

describe("parseAutopilotHunt", () => {
  it("le o catalogo novo (campos separados por TAB)", () => {
    const h = parseAutopilotHunt("newhaven\tNewhaven - Muglex\t1\t30\tNEWHAVEN\tOs muglex da superficie.\tMuglex Clan Assassin,Muglex Clan Footman");
    expect(h).toEqual({
      key: "newhaven", name: "Newhaven - Muglex", minLevel: 1, maxLevel: 30, town: "NEWHAVEN",
      description: "Os muglex da superficie.", monsters: ["Muglex Clan Assassin", "Muglex Clan Footman"],
    });
  });
  it("aceita registro sem monstros nem descricao", () => {
    const h = parseAutopilotHunt("x\tX\t10\t0\t\t\t");
    expect(h?.monsters).toEqual([]);
    expect(h?.maxLevel).toBe(0);
  });
  it("continua lendo o formato antigo key=nome (lv a-b)", () => {
    const h = parseAutopilotHunt("newhaven=Newhaven - Muglex (lv 1-30)");
    expect(h).toEqual({ key: "newhaven", name: "Newhaven - Muglex", minLevel: 1, maxLevel: 30, town: "", description: "", monsters: [] });
  });
  it("descarta lixo", () => {
    expect(parseAutopilotHunt("")).toBeUndefined();
    expect(parseAutopilotHunt("=sem chave")).toBeUndefined();
    expect(parseAutopilotHunt("\tsem chave\t1\t2")).toBeUndefined();
  });
});
