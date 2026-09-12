import { describe, it, expect } from "vitest";
import { readFileSync } from "node:fs";
import {
  canAddPoints, canRemovePoints, ChangeState, domainPoints, isFull, reachesRoot,
  revelationStage, vesselResonance, WheelState, WHEEL_SLOTS, type WheelData, type WheelTable,
} from "@/core/game/Wheel";

/**
 * Wheel of Destiny: as regras de alocacao (o grafo de desbloqueio) e o estado do 0x5F.
 *
 * A tabela e' a MESMA que a janela usa em producao — o JSON gerado por
 * `tools/webclient/gen_wheel_data.py`. Se o gerador quebrar, estes testes quebram junto,
 * que e' o ponto: a geometria e o grafo vem do client de PC, nao de palpite.
 */
const tabela: WheelTable = JSON.parse(readFileSync("public/data/wheel.json", "utf8")) as WheelTable;

const zeros = () => new Array<number>(WHEEL_SLOTS).fill(0);
/** enche um slot ate' o teto dele */
function encher(pontos: number[], ...slots: number[]): number[] {
  for (const s of slots) pontos[s - 1] = tabela.slots[s - 1]!.maxPoints;
  return pontos;
}

function dados(extra: Partial<WheelData> = {}): WheelData {
  return {
    ownerId: 1, canUse: true, changeState: ChangeState.Full, vocation: 3,
    points: 450, extraPoints: 0, slots: zeros(), scrolls: [], monkQuestBonus: 0,
    activeGems: [], gems: [], basicGrades: {}, supremeGrades: {}, ...extra,
  };
}

describe("tabela gerada da roda", () => {
  it("tem os 36 slots, 4000 pontos e as quatro raizes", () => {
    expect(tabela.slots).toHaveLength(36);
    expect(tabela.slots.reduce((a, s) => a + s.maxPoints, 0)).toBe(4000);
    expect(tabela.slots.filter((s) => s.connecteds.length === 0).map((s) => s.slot).sort((a, b) => a - b)).toEqual([15, 16, 21, 22]);
  });

  it("cada dominio soma 1000 pontos e tem tres vessels", () => {
    for (const dom of [1, 2, 3, 4]) {
      const doDominio = tabela.slots.filter((s) => s.domain === dom);
      expect(doDominio.reduce((a, s) => a + s.maxPoints, 0)).toBe(1000);
      expect(doDominio.filter((s) => s.conviction === "vessel")).toHaveLength(3);
      expect(tabela.vessels[String(dom)]).toHaveLength(3);
    }
  });

  it("tem o desenho (recorte de sprite) de cada fatia nas cinco vocacoes", () => {
    for (const voc of ["1", "2", "3", "4", "5"]) {
      const lista = tabela.icons[voc];
      expect(lista, `vocacao ${voc}`).toHaveLength(36);
      for (const e of lista!) {
        expect(e.icon).toHaveLength(4);
        expect(e.icon[2]).toBe(30); // a folha de perks e' uma tira de 30x30
        expect(e.mini[2]).toBe(16);
      }
    }
  });

  it("traz o nome dos perks das cinco vocacoes e os mods das gemas", () => {
    expect(tabela.perks.special_1?.[2]?.name).toBe("Runic Mastery"); // sorcerer
    expect(tabela.perks.spell_1?.[0]?.name).toBe("Augmented Front Sweep"); // knight
    expect(Object.keys(tabela.basicMods)).toHaveLength(46); // o mesmo 0x2E do pacote
    expect(Object.keys(tabela.supremeMods["3"] ?? {}).length).toBeGreaterThanOrEqual(23);
  });
});

describe("regras de alocacao", () => {
  it("as raizes estao sempre livres; o resto exige o vizinho de dentro CHEIO", () => {
    const p = zeros();
    expect(canAddPoints(tabela, 15, p, 100)).toBe(true); // raiz do quadrante superior esquerdo
    expect(canAddPoints(tabela, 9, p, 100)).toBe(false); // vizinho de dentro (15) ainda vazio
    encher(p, 15);
    expect(canAddPoints(tabela, 9, p, 100)).toBe(true);
    expect(canAddPoints(tabela, 3, p, 100)).toBe(false); // o 3 so' abre depois do 9 cheio
  });

  it("sem ponto livre nao entra ponto em lugar nenhum", () => {
    expect(canAddPoints(tabela, 15, zeros(), 0)).toBe(false);
  });

  it("slot no teto nao aceita mais ponto", () => {
    const p = encher(zeros(), 15);
    expect(isFull(tabela.slots[14]!, p)).toBe(true);
    expect(canAddPoints(tabela, 15, p, 100)).toBe(false);
  });

  it("so' da' para tirar ponto dentro do templo", () => {
    const p = encher(zeros(), 15);
    expect(canRemovePoints(tabela, 15, p, ChangeState.Full)).toBe(true);
    expect(canRemovePoints(tabela, 15, p, ChangeState.AddOnly)).toBe(false);
    expect(canRemovePoints(tabela, 15, p, ChangeState.ReadOnly)).toBe(false);
  });

  it("nao da' para tirar um slot que segura outro ligado a' raiz", () => {
    const p = encher(zeros(), 15, 9); // o 9 so' alcanca a raiz passando pelo 15
    expect(reachesRoot(tabela, 9, p)).toBe(true);
    expect(reachesRoot(tabela, 9, p, 15)).toBe(false); // tirando o 15 o 9 fica solto
    expect(canRemovePoints(tabela, 15, p, ChangeState.Full)).toBe(false);
    expect(canRemovePoints(tabela, 9, p, ChangeState.Full)).toBe(true); // a ponta sai
  });

  it("o anel da borda nunca segura ninguem", () => {
    const borda = tabela.slots.find((s) => s.ring === 5)!;
    const p = encher(zeros(), borda.slot);
    expect(canRemovePoints(tabela, borda.slot, p, ChangeState.Full)).toBe(true);
  });
});

describe("dominios, revelation e vessels", () => {
  it("conta os pontos por dominio", () => {
    const p = encher(zeros(), 15, 16); // um em cada um dos dois primeiros dominios
    const soma = domainPoints(tabela, p);
    expect(soma[1]).toBe(50);
    expect(soma[2]).toBe(50);
    expect(soma[3]).toBe(0);
  });

  it("o estagio de revelation segue os degraus 250/500/1000", () => {
    expect(revelationStage(tabela, 249)).toBe(0);
    expect(revelationStage(tabela, 250)).toBe(1);
    expect(revelationStage(tabela, 500)).toBe(2);
    expect(revelationStage(tabela, 1000)).toBe(3);
  });

  it("o Vessel Resonance conta so' os vessels CHEIOS do dominio", () => {
    const p = zeros();
    expect(vesselResonance(tabela, 1, p)).toBe(0);
    encher(p, ...(tabela.vessels["1"] ?? []).slice(0, 2));
    expect(vesselResonance(tabela, 1, p)).toBe(2);
  });
});

describe("estado da roda (0x5F)", () => {
  it("o rascunho respeita o teto do slot e os pontos livres", () => {
    const w = new WheelState();
    w.setData(dados({ points: 60 }));
    expect(w.totalPoints).toBe(60);
    w.changePoints(14, 999, 50); // slot 15, teto 50
    expect(w.pontos[14]).toBe(50);
    expect(w.freePoints).toBe(10);
    w.changePoints(15, 999, 50); // so' sobraram 10
    expect(w.pontos[15]).toBe(10);
    expect(w.freePoints).toBe(0);
  });

  it("longe do templo o rascunho nao desce do que ja' esta' gravado", () => {
    const w = new WheelState();
    const gravado = encher(zeros(), 15);
    w.setData(dados({ changeState: ChangeState.AddOnly, slots: gravado, points: 200 }));
    w.changePoints(14, -10, 50);
    expect(w.pontos[14]).toBe(50); // nao cedeu
    w.setData(dados({ changeState: ChangeState.Full, slots: [...gravado], points: 200 }));
    w.changePoints(14, -10, 50);
    expect(w.pontos[14]).toBe(40); // no templo, cede
  });

  it("o Aplicar so' acende quando o rascunho difere do servidor", () => {
    const w = new WheelState();
    w.setData(dados({ points: 100 }));
    expect(w.dirty).toBe(false);
    w.changePoints(14, 10, 50);
    expect(w.dirty).toBe(true);
    w.discard();
    expect(w.dirty).toBe(false);
  });

  it("o snapshot novo do servidor joga o rascunho fora", () => {
    const w = new WheelState();
    w.setData(dados({ points: 100 }));
    w.changePoints(14, 10, 50);
    w.setData(dados({ points: 100, slots: encher(zeros(), 15) }));
    expect(w.draft).toBeNull();
    expect(w.pontos[14]).toBe(50);
  });

  it("a gema so' entra no vessel da afinidade dela, e nunca em dois", () => {
    const w = new WheelState();
    w.setData(dados({
      gems: [
        { index: 0, locked: false, affinity: 1, quality: 0, basic1: 3 },
        { index: 1, locked: false, affinity: 1, quality: 2, basic1: 4, basic2: 5, supreme: 6 },
      ],
    }));
    w.setVessel(0, 0); // afinidade errada: recusa
    expect(w.vessels[0]).toBe(-1);
    w.setVessel(1, 0);
    expect(w.vessels[1]).toBe(0);
    w.setVessel(1, 1); // troca a gema do mesmo vessel
    expect(w.vessels[1]).toBe(1);
    expect(w.dirty).toBe(true);
  });

  it("o preset vai e volta pelo codigo, com o prefixo da vocacao", () => {
    const slots = encher(zeros(), 15, 16);
    const codigo = WheelState.exportCode({ name: "teste", vocation: 3, slots });
    expect(codigo.startsWith("S0")).toBe(true);
    expect(WheelState.importCode(codigo)).toEqual(slots);
    expect(WheelState.importCode("lixo")).toBeNull();
  });

  it("sair do jogo zera a roda", () => {
    const w = new WheelState();
    w.setData(dados());
    w.open = true;
    w.reset();
    expect(w.data).toBeNull();
    expect(w.open).toBe(false);
  });
});
