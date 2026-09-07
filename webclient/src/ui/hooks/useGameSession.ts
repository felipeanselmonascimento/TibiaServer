import { useEffect, useState } from "react";
import { useServices } from "../ServicesContext";
import { useSessionStore } from "@/state/sessionStore";
import type { GameSession, SessionState, ConsoleLine } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";

export interface GameSessionView {
  session: GameSession | null;
  scene: MapScene | null;
  state: SessionState;
  detail: string | undefined;
  console: ConsoleLine[];
  statsVersion: number;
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
  const [view, setView] = useState<GameSessionView>({ session: null, scene: null, state: "idle", detail: undefined, console: [], statsVersion: 0 });

  useEffect(() => {
    if (!session || !character) return;
    let cancelled = false;
    let game: GameSession | null = null;
    const offs: Array<() => void> = [];
    const timer = setTimeout(async () => {
      try {
        setView((v) => ({ ...v, state: "connecting", detail: "carregando assets..." }));
        const scene = await services.loadScene();
        if (cancelled) return;
        game = services.createGameSession(scene.things);
        const g = game;
        offs.push(
          g.events.on("state", (state, detail) => setView((v) => ({ ...v, state, detail }))),
          g.events.on("console", () => setView((v) => ({ ...v, console: [...g.console] }))),
          g.events.on("stats", () => setView((v) => ({ ...v, statsVersion: v.statsVersion + 1 }))),
        );
        setView((v) => ({ ...v, session: g, scene: { ...scene, map: g.map, player: g.player } }));
        // sonda/devtools: a sessao fica acessivel em window.__game so' em dev
        if (import.meta.env.DEV) (window as unknown as { __game?: GameSession }).__game = g;
        await g.connect(services.config.gameWsUrl, session.sessionkey, character.name);
      } catch (e) {
        if (!cancelled) setView((v) => ({ ...v, state: "error", detail: (e as Error).message }));
      }
    }, 0);
    return () => {
      cancelled = true;
      clearTimeout(timer);
      offs.forEach((off) => off());
      game?.disconnect();
    };
  }, [services, session, character]);

  return view;
}
