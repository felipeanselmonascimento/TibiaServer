import { describe, expect, it } from "vitest";
import { partesDaFala, semChaves } from "@/core/game/NpcChat";

describe("palavras-chave da fala de NPC", () => {
  it("tira as chaves e marca a palavra", () => {
    expect(partesDaFala("Ask me for a {trade} if you want.")).toEqual([
      { texto: "Ask me for a ", chave: false },
      { texto: "trade", chave: true },
      { texto: " if you want.", chave: false },
    ]);
  });

  it("aceita varias na mesma frase", () => {
    const p = partesDaFala("I can explain the {mail} system or offer a {trade}.");
    expect(p.filter((x) => x.chave).map((x) => x.texto)).toEqual(["mail", "trade"]);
    expect(semChaves("I can explain the {mail} system or offer a {trade}.")).toBe(
      "I can explain the mail system or offer a trade.",
    );
  });

  it("frase sem chave nenhuma sai inteira", () => {
    expect(partesDaFala("Good bye.")).toEqual([{ texto: "Good bye.", chave: false }]);
    expect(semChaves("Good bye.")).toBe("Good bye.");
  });

  // `{` solto: comer o resto da frase seria pior do que mostrar o sinal
  it("chave sem fechar fica como texto", () => {
    expect(partesDaFala("hm {trade")).toEqual([{ texto: "hm {trade", chave: false }]);
    expect(semChaves("hm {trade")).toBe("hm {trade");
  });

  it("chave vazia nao vira botao", () => {
    expect(partesDaFala("a {} b")).toEqual([
      { texto: "a ", chave: false },
      { texto: " b", chave: false },
    ]);
  });

  it("a palavra-chave no fim da frase nao perde nada", () => {
    expect(partesDaFala("Do you want a {trade}")).toEqual([
      { texto: "Do you want a ", chave: false },
      { texto: "trade", chave: true },
    ]);
  });
});
