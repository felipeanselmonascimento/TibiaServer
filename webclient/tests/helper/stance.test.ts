import { describe, expect, it } from "vitest";
import { Direction } from "@/core/game/Position";
import { approachStep, chooseKiteStep, keepDistanceStep, stanceFor, type StepContext } from "@/core/helper/Stance";

const open = () => true;

describe("chooseKiteStep (manter distancia)", () => {
  it("nada colado e alvo no alcance: nao anda; alvo longe: vai ate' ele", () => {
    expect(chooseKiteStep({ x: 10, y: 10, z: 7 }, [{ x: 13, y: 10, z: 7 }], { x: 13, y: 10, z: 7 }, 3, open)).toBeNull();
    expect(chooseKiteStep({ x: 10, y: 10, z: 7 }, [{ x: 14, y: 10, z: 7 }], { x: 14, y: 10, z: 7 }, 3, open)).toBe(Direction.East);
  });
  it("bicho colado a leste: da' um passo para oeste (afasta e continua no alcance)", () => {
    const dir = chooseKiteStep({ x: 10, y: 10, z: 7 }, [{ x: 11, y: 10, z: 7 }], { x: 11, y: 10, z: 7 }, 3, open);
    expect(dir).toBe(Direction.West);
  });
  it("encurralado (so' o tile do bicho e' livre): fica", () => {
    const me = { x: 10, y: 10, z: 7 };
    const canStep = (p: { x: number; y: number }) => p.x === 11 && p.y === 10; // unico livre e' onde o bicho esta'
    expect(chooseKiteStep(me, [{ x: 11, y: 10, z: 7 }], null, 3, canStep)).toBeNull();
  });
  it("dois bichos colados (leste e sul): sai para o lado oposto (norte/oeste reto, ou a diagonal)", () => {
    // a diagonal custa 3x no servidor: norte+oeste chega em (9,9) em 2 de tempo, NW em 3 — os dois valem
    const dir = chooseKiteStep({ x: 10, y: 10, z: 7 }, [{ x: 11, y: 10, z: 7 }, { x: 10, y: 11, z: 7 }], null, 3, open);
    expect([Direction.North, Direction.West, Direction.NorthWest]).toContain(dir);
  });
  it("bichos a 2 SQMs de cada lado (pinca): sai pela perpendicular em vez de esperar o cerco", () => {
    expect([Direction.North, Direction.South]).toContain(chooseKiteStep({ x: 10, y: 10, z: 7 }, [{ x: 12, y: 10, z: 7 }, { x: 8, y: 10, z: 7 }], null, 3, open));
  });
  it("prefere nao sair do alcance do alvo", () => {
    // alvo colado a leste; fugir para oeste sai do alcance (3) so' a partir de 4 SQMs, entao um passo ainda vale
    const dir = chooseKiteStep({ x: 10, y: 10, z: 7 }, [{ x: 11, y: 10, z: 7 }], { x: 11, y: 10, z: 7 }, 1, open);
    expect(dir).toBeNull(); // keep=1: bicho a 1 nao conta como colado (< keep)
  });
});

describe("chooseKiteStep (sair do cerco)", () => {
  it("cercado por 3 (leste, sul, oeste) com o norte livre: entra no buraco mesmo sem ganhar distancia minima", () => {
    const me = { x: 10, y: 10, z: 7 };
    const ring = [{ x: 11, y: 10, z: 7 }, { x: 10, y: 11, z: 7 }, { x: 9, y: 10, z: 7 }];
    // so' o norte esta' livre (as diagonais de cima tambem, como num cerco real onde o 4o morreu)
    const canStep = (p: { x: number; y: number }) => p.y === 9;
    const dir = chooseKiteStep(me, ring, ring[0]!, 3, canStep);
    expect(dir).not.toBeNull();
    expect([Direction.North, Direction.NorthEast, Direction.NorthWest]).toContain(dir);
  });
  it("e no passo seguinte, a partir do buraco, ganha distancia de verdade", () => {
    const me = { x: 10, y: 9, z: 7 };
    const ring = [{ x: 11, y: 10, z: 7 }, { x: 10, y: 11, z: 7 }, { x: 9, y: 10, z: 7 }];
    expect(chooseKiteStep(me, ring, ring[0]!, 3, open)).toBe(Direction.North);
  });
});

describe("chooseKiteStep (parede e beco)", () => {
  const me = { x: 10, y: 10, z: 7 };
  it("encostado na parede (oeste fechado) com o bicho vindo do leste: corre ao longo da parede, nao fica esperando", () => {
    const wall = (p: { x: number; y: number }) => p.x >= 10; // tudo a oeste e' parede
    const dir = chooseKiteStep(me, [{ x: 12, y: 10, z: 7 }], { x: 12, y: 10, z: 7 }, 3, wall);
    expect([Direction.North, Direction.South]).toContain(dir);
  });
  it("bicho ja' colado e parede atras: sai pelo lado em vez de ficar preso", () => {
    const wall = (p: { x: number; y: number }) => p.x >= 10;
    const dir = chooseKiteStep(me, [{ x: 11, y: 10, z: 7 }], { x: 11, y: 10, z: 7 }, 3, wall);
    expect([Direction.North, Direction.South]).toContain(dir);
  });
  it("beco sem saida a oeste e campo aberto ao norte: prefere o campo aberto mesmo que o beco afaste mais", () => {
    // corredor de 1 tile de largura em y=10 ate' x=5; ao norte de y=10 tudo aberto (x >= 10); sul fechado
    const map = (p: { x: number; y: number }) => (p.y === 10 && p.x >= 5) || (p.y < 10 && p.x >= 10);
    const dir = chooseKiteStep(me, [{ x: 12, y: 10, z: 7 }], { x: 12, y: 10, z: 7 }, 3, map);
    expect([Direction.North, Direction.NorthEast]).toContain(dir);
  });
  it("canto (norte e oeste fechados) com o bicho vindo do leste: sai pelo sul, o unico lado aberto", () => {
    const corner = (p: { x: number; y: number }) => p.x >= 10 && p.y >= 10;
    const dir = chooseKiteStep(me, [{ x: 12, y: 10, z: 7 }], { x: 12, y: 10, z: 7 }, 3, corner);
    expect(dir).toBe(Direction.South);
  });
});

describe("chooseKiteStep (regra dura: encostou, sai do SQM)", () => {
  const me = { x: 10, y: 10, z: 7 };
  it("bicho encostado e outros dois chegando: sai do tile mesmo assim, e pelo lado que ninguem encosta", () => {
    const mons = [{ x: 11, y: 10, z: 7 }, { x: 13, y: 8, z: 7 }, { x: 13, y: 12, z: 7 }];
    const dir = chooseKiteStep(me, mons, mons[0]!, 3, () => true);
    expect(dir).toBe(Direction.West); // N/S ainda ficam na diagonal do bicho; W e' o unico que solta
  });
  it("encostado na diagonal com parede a oeste: sai pelo lado que solta (norte), nao fica", () => {
    const wall = (p: { x: number; y: number }) => p.x >= 10;
    const dir = chooseKiteStep(me, [{ x: 11, y: 11, z: 7 }], { x: 11, y: 11, z: 7 }, 3, wall);
    expect(dir).toBe(Direction.North);
  });
  it("cercado por 3 e so' sobra um tile que ainda encosta: ainda assim sai (ultimo recurso)", () => {
    const mons = [{ x: 11, y: 10, z: 7 }, { x: 10, y: 11, z: 7 }, { x: 9, y: 10, z: 7 }];
    const canStep = (p: { x: number; y: number }) => p.y === 9 && p.x === 10; // so' o norte
    expect(chooseKiteStep(me, mons, mons[0]!, 3, canStep)).toBe(Direction.North);
  });
  it("encostado e sem tile livre nenhum: fica (nao ha' o que fazer)", () => {
    expect(chooseKiteStep(me, [{ x: 11, y: 10, z: 7 }], null, 3, () => false)).toBeNull();
  });
  it("keep 1: encostado e' o pedido, nao foge", () => {
    expect(chooseKiteStep(me, [{ x: 11, y: 10, z: 7 }], { x: 11, y: 10, z: 7 }, 1, () => true)).toBeNull();
  });
});

describe("stanceFor", () => {
  const fallback = { mode: "chase" as const, distance: 3, fleeBelow: 0, avoid: "none" as const, danger: 1 };
  it("excecao pelo nome, sem diferenciar maiusculas", () => {
    const r = stanceFor("Dragon", 80, 1, [{ name: "dragon", mode: "distance", distance: 4, fleeBelow: 30, avoid: "wave", danger: 3, priority: 2, enabled: true, minCount: 1, hpMin: 0, hpMax: 100 }], fallback);
    expect(r).toEqual({ mode: "distance", distance: 4, fleeBelow: 30, avoid: "wave", danger: 3, priority: 2 });
  });
  it("excecao desligada cai no padrao", () => {
    const r = stanceFor("Dragon", 80, 1, [{ name: "Dragon", mode: "chase", distance: 1, fleeBelow: 0, avoid: "none", danger: 0, priority: 5, enabled: false, minCount: 1, hpMin: 0, hpMax: 100 }], fallback);
    expect(r).toEqual({ ...fallback, priority: 0 });
  });
});

describe("manter distancia: aproxima ate' o alcance", () => {
  const open = () => 1;
  const ctx = (target: { x: number; y: number; z: number }, monsters = [target]): StepContext => ({
    me: { x: 100, y: 100, z: 7 }, monsters, target, setting: { mode: "distance", distance: 3, fleeBelow: 0, avoid: "none", danger: 0 }, cost: open, costHere: 1,
  });
  it("alvo a 7 SQMs: anda na direcao dele; a 3 SQMs: fica", () => {
    expect(keepDistanceStep(ctx({ x: 107, y: 100, z: 7 }), 3)).toBe(Direction.East);
    expect(keepDistanceStep(ctx({ x: 103, y: 100, z: 7 }), 3)).toBeNull();
  });
  it("a 4 SQMs da' o ultimo passo (fica a 3) mas nunca entra no raio", () => {
    expect(approachStep(ctx({ x: 104, y: 100, z: 7 }), 3)).toBe(Direction.East);
    expect(approachStep(ctx({ x: 103, y: 100, z: 7 }), 3)).toBeNull();
  });
  it("nao aproxima por um tile que encosta em outro monstro", () => {
    // alvo a leste, outro bicho em (102,101): o passo E (101,100) fica a 1 dele; NE (101,99) fica a 2 e ainda aproxima
    const dir = approachStep(ctx({ x: 107, y: 100, z: 7 }, [{ x: 107, y: 100, z: 7 }, { x: 102, y: 101, z: 7 }]), 3);
    expect(dir).toBe(Direction.NorthEast);
  });
  it("tile intransponivel no caminho: contorna", () => {
    const c = ctx({ x: 107, y: 100, z: 7 });
    c.cost = (p) => (p.x === 101 && p.y === 100 ? Infinity : 1);
    expect([Direction.NorthEast, Direction.SouthEast]).toContain(keepDistanceStep(c, 3));
  });
});
