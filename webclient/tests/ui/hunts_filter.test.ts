import { describe, expect, it } from "vitest";
import { matchHunt } from "@/ui/components/HuntsWindow";
import type { AutopilotHunt } from "@/core/game/GameSession";

const h: AutopilotHunt = { key: "hero_cave", name: "Edron - Hero Cave", minLevel: 60, maxLevel: 90, town: "EDRON", description: "", monsters: ["Hero", "Black Knight", "Demon Skeleton"] };

describe("matchHunt (busca da janela de hunts)", () => {
  it("vazio casa tudo", () => expect(matchHunt(h, "  ")).toBe(true));
  it("por nome, cidade e monstro, sem caixa", () => {
    expect(matchHunt(h, "hero c")).toBe(true);
    expect(matchHunt(h, "edron")).toBe(true);
    expect(matchHunt(h, "black knight")).toBe(true);
  });
  it("sem acento: 'lótus' acha 'lotus' e vice-versa", () => {
    expect(matchHunt({ ...h, name: "Lótus" }, "lotus")).toBe(true);
    expect(matchHunt({ ...h, name: "Lotus" }, "lótus")).toBe(true);
  });
  it("nao casa o que nao existe", () => expect(matchHunt(h, "dragon")).toBe(false));
});
