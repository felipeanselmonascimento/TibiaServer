import { describe, expect, it } from "vitest";
import { parseAutopilotHunt, parseAutopilotState } from "@/core/game/GameSession";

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

describe("parseAutopilotState", () => {
  const parse = (buf: string) => parseAutopilotState(buf.split("|"));

  it("le o formato de hoje: kills, ouro e a hunt em andamento", () => {
    expect(parse("state|hunt|na hunt|Muglex Clan Footman|4|25|newhaven")).toEqual({
      phase: "hunt", text: "na hunt", target: "Muglex Clan Footman", kills: 4, gold: 25, hunt: "newhaven",
    });
  });

  it("le o formato ANTIGO (com a contagem de potions no meio) sem embaralhar os campos", () => {
    // servidor velho: ...|<kills>|<potions>|<ouro>|<hunt>
    expect(parse("state|hunt|na hunt|Adept of the Cult|4|7|25|yalahar_cults")).toEqual({
      phase: "hunt", text: "na hunt", target: "Adept of the Cult", kills: 4, gold: 25, hunt: "yalahar_cults",
    });
  });

  it("parado zera a hunt nos dois formatos", () => {
    expect(parse("state|stopped|||0|0|").hunt).toBe("");
    expect(parse("state|stopped||||0|0|0").hunt).toBe("");
  });
});
