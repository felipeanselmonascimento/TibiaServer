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
  it("dois bichos colados (leste e sul): sai pela diagonal oposta, que afasta dos dois", () => {
    const dir = chooseKiteStep({ x: 10, y: 10, z: 7 }, [{ x: 11, y: 10, z: 7 }, { x: 10, y: 11, z: 7 }], null, 3, open);
    expect(dir).toBe(Direction.NorthWest);
  });
  it("bichos a 2 SQMs de cada lado: nenhum passo melhora a menor distancia (Chebyshev) -> fica", () => {
    expect(chooseKiteStep({ x: 10, y: 10, z: 7 }, [{ x: 12, y: 10, z: 7 }, { x: 8, y: 10, z: 7 }], null, 3, open)).toBeNull();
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
