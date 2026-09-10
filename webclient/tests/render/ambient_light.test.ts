import { describe, it, expect } from "vitest";
import { ambientDarkness } from "@/render/light";
import { ambientValue, AMBIENT_PRESETS } from "@/ui/components/OptionsPanel";

/** o servidor manda 250 de dia e 40 de noite (LIGHT_LEVEL_DAY/NIGHT do Canary) */
const DIA = 250;
const NOITE = 40;
/** o renderer esconde a camada de luz quando o escurecimento nao passa disso */
const INVISIVEL = 0.02;

describe("luz do mapa (piso de ambiente do jogador)", () => {
  it("sem piso e' a escuridao do Tibia: dia limpo, noite e caverna fechadas", () => {
    expect(ambientDarkness(DIA, false, 0)).toBeLessThanOrEqual(INVISIVEL);
    expect(ambientDarkness(NOITE, false, 0)).toBeCloseTo(0.843, 2);
    expect(ambientDarkness(DIA, true, 0)).toBe(0.85); // caverna ignora a luz do mundo
  });

  it("'sempre claro' tira a escuridao ate' na caverna a noite", () => {
    expect(ambientDarkness(NOITE, true, ambientValue("claro"))).toBe(0);
    expect(ambientDarkness(NOITE, false, ambientValue("claro"))).toBe(0);
  });

  it("'penumbra' escurece so' um pouco, e nunca mais do que o normal", () => {
    const p = ambientValue("penumbra");
    expect(ambientDarkness(NOITE, true, p)).toBeCloseTo(0.4, 2);
    expect(ambientDarkness(NOITE, true, p)).toBeLessThan(ambientDarkness(NOITE, true, 0));
    expect(ambientDarkness(DIA, false, p)).toBeLessThanOrEqual(INVISIVEL); // de dia nao muda nada
  });

  it("o piso nunca ESCURECE: e' um maximo entre ele e a luz do mundo", () => {
    for (const preset of AMBIENT_PRESETS) {
      expect(ambientDarkness(DIA, false, preset.value)).toBeLessThanOrEqual(ambientDarkness(DIA, false, 0));
    }
  });

  it("valor salvo estranho volta para o padrao do Tibia", () => {
    expect(ambientValue(null)).toBe(0);
    expect(ambientValue("lua-cheia")).toBe(0);
  });

  it("piso fora da faixa e' aparado (0..1)", () => {
    expect(ambientDarkness(NOITE, true, -3)).toBe(0.85);
    expect(ambientDarkness(NOITE, true, 9)).toBe(0);
  });
});
