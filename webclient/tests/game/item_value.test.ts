import { describe, it, expect } from "vitest";
import { ItemPrices, lootFrameTier, lootMessageColor, LOOT_ITEM_COLOR } from "@/core/game/ItemValue";

/**
 * Faixas lidas do client de PC (que por sua vez saiu do rubinot_dx.exe):
 * >= 1M ouro, >= 100k roxo, >= 10k azul, >= 1k verde, >= 1 cinza/branco, 0 sem cor.
 */
describe("cor do nome na mensagem de loot", () => {
  it("cada faixa tem a cor do client", () => {
    expect(lootMessageColor(1_000_000)).toBe("#F0F000");
    expect(lootMessageColor(5_000_000)).toBe("#F0F000");
    expect(lootMessageColor(999_999)).toBe("#FF68FF");
    expect(lootMessageColor(100_000)).toBe("#FF68FF");
    expect(lootMessageColor(99_999)).toBe("#20A0FF");
    expect(lootMessageColor(10_000)).toBe("#20A0FF");
    expect(lootMessageColor(9_999)).toBe("#00F000");
    expect(lootMessageColor(1_000)).toBe("#00F000");
    expect(lootMessageColor(999)).toBe("#AAAAAA");
    expect(lootMessageColor(1)).toBe("#AAAAAA");
  });

  it("item sem valor conhecido fica branco, nunca sem cor", () => {
    expect(lootMessageColor(0)).toBe(LOOT_ITEM_COLOR);
  });
});

describe("moldura do slot", () => {
  it("a faixa segue o valor da pilha", () => {
    expect(lootFrameTier(1_000_000)).toBe("gold");
    expect(lootFrameTier(100_000)).toBe("purple");
    expect(lootFrameTier(10_000)).toBe("blue");
    expect(lootFrameTier(1_000)).toBe("green");
    expect(lootFrameTier(1)).toBe("white");
  });

  it("valor zero nao desenha moldura (diferente da mensagem, que fica branca)", () => {
    expect(lootFrameTier(0)).toBeNull();
  });
});

describe("precos da sessao", () => {
  it("sem media de market vale o que o NPC paga", () => {
    const p = new ItemPrices();
    expect(p.unit(3079, 30_000)).toBe(30_000);
    expect(p.unit(999, 0)).toBe(0);
  });

  it("a media do market ganha do preco de NPC", () => {
    const p = new ItemPrices();
    p.addChunk("1/1|3079:45000");
    expect(p.unit(3079, 30_000)).toBe(45_000);
    expect(p.size).toBe(1);
  });

  it("moeda vale o proprio valor mesmo sem NPC nem market", () => {
    const p = new ItemPrices();
    expect(p.unit(3031, 0)).toBe(1);
    expect(p.unit(3035, 0)).toBe(100);
    expect(p.unit(3043, 0)).toBe(10_000);
  });

  it("le os pedacos do opcode 112 e so' diz 'acabou' no ultimo", () => {
    const p = new ItemPrices();
    expect(p.addChunk("1/2|3079:45000;3366:120000")).toBe(false);
    expect(p.addChunk("2/2|645:20000")).toBe(true);
    expect(p.size).toBe(3);
    expect(p.unit(3366, 0)).toBe(120_000);
  });

  it("aguenta pedaco vazio, lixo no meio e preco zero", () => {
    const p = new ItemPrices();
    expect(p.addChunk("1/1|")).toBe(true);
    expect(p.size).toBe(0);
    p.addChunk("1/1|abc;3079:0;;7:x;645:20000");
    expect(p.size).toBe(1);
    expect(p.unit(3079, 30_000)).toBe(30_000); // preco 0 nao entra: fica o do NPC
  });
});
