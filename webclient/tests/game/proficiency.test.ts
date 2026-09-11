import { describe, expect, it } from "vitest";
import { Proficiency, perkTexto, type ProficiencyTable } from "@/core/game/Proficiency";

const TABELA: ProficiencyTable = {
  itens: { "7773": [17, "r"], "3264": [5, "k"] },
  arvores: {
    "17": { nome: "Generic 1H Axe Class 1", niveis: [[{ t: 2, v: 1 }], [{ t: 25, v: 0.04, s: 10 }], [{ t: 11, v: 0.01 }, { t: 21, v: 5 }]] },
    "5": { nome: "Sword", niveis: [[{ t: 0, v: 1 }]] },
  },
  xp: { r: [1750, 25000, 100000], k: [1250, 20000, 80000], c: [600, 8000, 30000] },
};

function comTabela(): Proficiency {
  const p = new Proficiency();
  p.table = TABELA;
  return p;
}

describe("weapon proficiency", () => {
  it("o nivel conta os limiares passados, na coluna da arma", () => {
    const p = comTabela();
    p.setWindow(7773, 0, []);
    expect(p.level(7773)).toBe(0);
    p.setWindow(7773, 1750, []);
    expect(p.level(7773)).toBe(1);
    p.setWindow(7773, 99999, []);
    expect(p.level(7773)).toBe(2);
  });

  it("o nivel nao passa do tamanho da arvore", () => {
    const p = comTabela();
    // a arvore da espada tem UM nivel so', mesmo com experiencia de sobra
    p.setWindow(3264, 10_000_000, []);
    expect(p.level(3264)).toBe(1);
    expect(p.progress(3264)).toBeNull();
  });

  it("o progresso e' dentro do nivel, nao do total", () => {
    const p = comTabela();
    p.setWindow(7773, 2000, []); // passou 1750, faltam 23000 para 25000
    expect(p.progress(7773)).toEqual({ atual: 250, alvo: 23250 });
  });

  it("o 0x5C sozinho ja' escolhe a arma da janela", () => {
    const p = comTabela();
    p.setExperience(7773, 500, false);
    expect(p.selected).toBe(7773);
    expect(p.weapons.get(7773)?.perks).toEqual([]);
  });

  it("a experiencia nova nao apaga os perks escolhidos", () => {
    const p = comTabela();
    p.setWindow(7773, 1750, [{ level: 0, index: 0 }]);
    p.setExperience(7773, 1800, true);
    expect(p.weapons.get(7773)?.perks).toEqual([{ level: 0, index: 0 }]);
    expect(p.weapons.get(7773)?.upgrade).toBe(true);
  });

  it("arma sem arvore nao quebra", () => {
    const p = comTabela();
    p.setWindow(9999, 5000, []);
    expect(p.tree(9999)).toBeUndefined();
    expect(p.level(9999)).toBe(0);
  });

  // o SkillId da tabela e' o do CLIENTE: 10 e' Axe, nao o critical do skills_t do servidor
  it("texto do perk sai com a skill certa", () => {
    expect(perkTexto({ t: 25, v: 0.04, s: 10 })).toBe("+4% do seu Axe Fighting como dano no ataque normal");
    expect(perkTexto({ t: 3, v: 1, s: 8 })).toBe("+1 de Sword Fighting");
    expect(perkTexto({ t: 2, v: 1 })).toBe("+1 de defesa da arma");
    expect(perkTexto({ t: 21, v: 5 })).toBe("+5 de vida por morte");
  });

  it("augment de magia usa o nome da magia quando da'", () => {
    expect(perkTexto({ t: 5, v: 0.1, a: 16, sp: 105 }, (id) => (id === 105 ? "Exura Vita" : undefined)))
      .toBe("+10% de dano critico em Exura Vita");
    expect(perkTexto({ t: 5, v: 0.1, a: 16, sp: 999 })).toBe("+10% de dano critico em magia #999");
  });
});

describe("modify (SU2026)", () => {
  it("a celula trocada mostra o perk da arvore de ORIGEM", () => {
    const p = comTabela();
    // a 1a celula do machado (nivel 0 do FIO) passa a valer o perk da espada
    p.setWindow(7773, 30000, [], [{ level: 0, index: 0, srcTree: 5, srcLevel: 0, srcIndex: 0 }]);
    expect(p.perkAt(7773, 0, 0)).toEqual({ t: 0, v: 1 });
    expect(p.modOf(7773, 0, 0)).toBeTruthy();
    // as outras continuam as da propria arvore
    expect(p.perkAt(7773, 1, 0)).toEqual({ t: 25, v: 0.04, s: 10 });
    expect(p.modOf(7773, 1, 0)).toBeUndefined();
  });

  it("0xC4 sem bloco de troca limpa as trocas anteriores", () => {
    const p = comTabela();
    p.setWindow(7773, 30000, [], [{ level: 0, index: 0, srcTree: 5, srcLevel: 0, srcIndex: 0 }]);
    p.setWindow(7773, 30000, []);
    expect(p.modOf(7773, 0, 0)).toBeUndefined();
  });
});

describe("nivel no fio e' base ZERO (como o client de PC manda)", () => {
  it("perkAt(0,...) e' a PRIMEIRA fileira da arvore", () => {
    const p = comTabela();
    p.setWindow(7773, 30000, []);
    expect(p.perkAt(7773, 0, 0)).toEqual({ t: 2, v: 1 });          // fileira 1 na tela
    expect(p.perkAt(7773, 2, 1)).toEqual({ t: 21, v: 5 });         // fileira 3, 2a opcao
    expect(p.perkAt(7773, 3, 0)).toBeUndefined();                  // nao existe fileira 4
  });
});
