import { useEffect, useState } from "react";
import { useServices } from "../ServicesContext";
import { useSessionStore } from "@/state/sessionStore";
import type { GameSession, SessionState } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";

export interface GameSessionView {
  session: GameSession | null;
  scene: MapScene | null;
  state: SessionState;
  detail: string | undefined;
  /** incrementa a cada mudanca de modelo (chat, containers, inventario, alvo, stats) */
  version: number;
  status: string;
  /** refaz a conexao com o mesmo personagem (auto reconnect do helper) */
  reconnect(): void;
}

/**
 * Caso de uso "entrar no jogo": carrega os assets, abre a sessao com o mundo do
 * personagem escolhido e expoe o estado para a tela. Nao instancia infra: tudo
 * vem do container.
 *
 * O trabalho comeca num setTimeout(0): o StrictMode do React (dev) monta,
 * desmonta e remonta o efeito em sequencia — o cleanup do 1o ciclo cancela o
 * timer antes de qualquer conexao abrir, e so' o 2o ciclo conecta de verdade.
 */
export function useGameSession(): GameSessionView {
  const services = useServices();
  const session = useSessionStore((s) => s.session);
  const character = useSessionStore((s) => s.selectedCharacter);
  const [attempt, setAttempt] = useState(0);
  const [view, setView] = useState<GameSessionView>({ session: null, scene: null, state: "idle", detail: undefined, version: 0, status: "", reconnect: () => setAttempt((a) => a + 1) });

  useEffect(() => {
    if (!session || !character) return;
    let cancelled = false;
    let game: GameSession | null = null;
    const offs: Array<() => void> = [];
    let statusTimer: ReturnType<typeof setTimeout> | null = null;
    const timer = setTimeout(async () => {
      try {
        setView((v) => ({ ...v, state: "connecting", detail: "carregando assets..." }));
        const scene = await services.loadScene();
        if (cancelled) return;
        game = services.createGameSession(scene.things);
        const g = game;
        const bump = () => setView((v) => ({ ...v, version: v.version + 1 }));
        let mapTimer: ReturnType<typeof setTimeout> | null = null;
        offs.push(
          g.events.on("state", (state, detail) => setView((v) => ({ ...v, state, detail }))),
          g.events.on("changed", bump),
          g.events.on("stats", bump),
          // o mapa muda a cada passo; o minimapa/HUD redesenham no maximo 4x por segundo
          g.events.on("map", () => { if (!mapTimer) mapTimer = setTimeout(() => { mapTimer = null; bump(); }, 250); }),
          g.events.on("status", (text) => {
            setView((v) => ({ ...v, status: text }));
            if (statusTimer) clearTimeout(statusTimer);
            statusTimer = setTimeout(() => setView((v) => ({ ...v, status: "" })), 4000);
          }),
        );
        setView((v) => ({ ...v, session: g, scene: { ...scene, map: g.map, player: g.player } }));
        // sonda/devtools: sessao e cena acessiveis em window.__game/__scene so' em dev
        if (import.meta.env.DEV) {
          const w = window as unknown as { __game?: GameSession; __scene?: unknown };
          w.__game = g;
          w.__scene = { ...scene, map: g.map, player: g.player };
        }
        await g.connect(services.config.gameWsUrl, session.sessionkey, character.name);
      } catch (e) {
        if (!cancelled) setView((v) => ({ ...v, state: "error", detail: (e as Error).message }));
      }
    }, 0);
    return () => {
      cancelled = true;
      clearTimeout(timer);
      if (statusTimer) clearTimeout(statusTimer);
      offs.forEach((off) => off());
      game?.disconnect();
    };
  }, [services, session, character, attempt]);

  return view;
}
