/**
 * Janelas grandes abertas pelos botoes do HUD. Entre o clique e a janela pronta
 * o client mostra um overlay bloqueante (brasao + "carregando") — a resposta
 * do servidor demora (quest log ~2,5 s, outfit ~2 s) e a montagem da janela
 * pesa; sem o bloqueio o jogador clicava de novo e empilhava pedidos.
 */
export type HudWindow = "blessings" | "store" | "market" | "character" | "bestiary" | "prey" | "quests" | "outfit" | "dailyreward";

/** depois disso o overlay some sozinho (servidor respondeu com aviso em vez da janela, ou nao respondeu) */
export const HUD_WINDOW_TIMEOUT_MS = 10_000;

export const HUD_WINDOW_LABEL: Record<HudWindow, string> = {
  blessings: "Blessings", store: "Store", market: "Market", character: "Character",
  bestiary: "Bestiario", prey: "Prey", quests: "Quest Log", outfit: "Outfit",
  dailyreward: "Recompensa diaria",
};

/** fatia do modelo que decide se cada janela ja' tem o que precisa para desenhar (GameSession satisfaz) */
export interface HudWindowState {
  outfitWindow: unknown | null;
  questLogOpen: boolean;
  preyOpen: boolean;
  bestiaryOpen: boolean;
  bestiary: { loaded: boolean };
  characterOpen: boolean;
  characterInfo: { base: unknown | null };
  market: { open: boolean };
  store: { open: boolean; loading: boolean };
  blessings: { open: boolean };
  dailyReward: { open: boolean };
}

/** a janela esta' aberta E os dados que ela pede ao abrir ja' chegaram */
export function hudWindowReady(kind: HudWindow, s: HudWindowState): boolean {
  switch (kind) {
    case "outfit": return s.outfitWindow !== null;
    case "quests": return s.questLogOpen;
    case "prey": return s.preyOpen;
    case "bestiary": return s.bestiaryOpen && s.bestiary.loaded;
    case "character": return s.characterOpen && s.characterInfo.base !== null;
    case "market": return s.market.open;
    case "store": return s.store.open && !s.store.loading;
    case "blessings": return s.blessings.open;
    case "dailyreward": return s.dailyReward.open;
  }
}
