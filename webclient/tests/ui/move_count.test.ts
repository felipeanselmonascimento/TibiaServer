import { describe, it, expect } from "vitest";
import { dropCount } from "@/ui/input/moveCount";

describe("quantas unidades vao no arrasto (moveStackableItem do client de PC)", () => {
  it("arrasto simples leva a pilha inteira", () => {
    expect(dropCount(57, true, { shift: false, ctrl: false })).toBe(57);
  });
  it("Shift + arrastar leva 1", () => {
    expect(dropCount(57, true, { shift: true, ctrl: false })).toBe(1);
  });
  it("Ctrl + arrastar pergunta a quantidade", () => {
    expect(dropCount(57, true, { shift: false, ctrl: true })).toBe("ask");
  });
  it("pilha de 1 ou item que nao empilha nunca pergunta nem divide", () => {
    expect(dropCount(1, true, { shift: false, ctrl: true })).toBe(1);
    expect(dropCount(1, true, { shift: true, ctrl: false })).toBe(1);
    expect(dropCount(5, false, { shift: false, ctrl: true })).toBe(5);
    expect(dropCount(0, false, { shift: false, ctrl: false })).toBe(1);
  });
});
