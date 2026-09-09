import { describe, it, expect } from "vitest";
import { hudWindowReady, HUD_WINDOW_LABEL, type HudWindow, type HudWindowState } from "@/core/game/HudWindows";

const closed = (): HudWindowState => ({
  outfitWindow: null, questLogOpen: false, preyOpen: false, bestiaryOpen: false, bestiary: { loaded: false },
  characterOpen: false, characterInfo: { base: null }, market: { open: false }, store: { open: false, loading: false }, blessings: { open: false }, dailyReward: { open: false },
});

describe("HUD windows: quando o overlay de carregando pode sumir", () => {
  it("nenhuma janela esta' pronta com tudo fechado", () => {
    const s = closed();
    for (const k of Object.keys(HUD_WINDOW_LABEL) as HudWindow[]) expect(hudWindowReady(k, s)).toBe(false);
  });
  it("janelas que abrem pela resposta do servidor: prontas quando o flag liga", () => {
    expect(hudWindowReady("outfit", { ...closed(), outfitWindow: {} })).toBe(true);
    expect(hudWindowReady("quests", { ...closed(), questLogOpen: true })).toBe(true);
    expect(hudWindowReady("prey", { ...closed(), preyOpen: true })).toBe(true);
    expect(hudWindowReady("market", { ...closed(), market: { open: true } })).toBe(true);
    expect(hudWindowReady("blessings", { ...closed(), blessings: { open: true } })).toBe(true);
  });
  it("janelas que abrem no client e pedem dados: so' prontas com o primeiro pacote", () => {
    expect(hudWindowReady("bestiary", { ...closed(), bestiaryOpen: true })).toBe(false);
    expect(hudWindowReady("bestiary", { ...closed(), bestiaryOpen: true, bestiary: { loaded: true } })).toBe(true);
    expect(hudWindowReady("character", { ...closed(), characterOpen: true })).toBe(false);
    expect(hudWindowReady("character", { ...closed(), characterOpen: true, characterInfo: { base: {} } })).toBe(true);
    // loja: as categorias (0xFB) abrem a janela, mas a Home (0xFC) e' o que preenche
    expect(hudWindowReady("store", { ...closed(), store: { open: true, loading: true } })).toBe(false);
    expect(hudWindowReady("store", { ...closed(), store: { open: true, loading: false } })).toBe(true);
  });
});
