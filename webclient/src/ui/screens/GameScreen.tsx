import { useEffect, useRef, useState } from "react";
import { useServices } from "../ServicesContext";
import { useSessionStore } from "@/state/sessionStore";
import { useGameSession } from "../hooks/useGameSession";
import { Direction, type DirectionValue } from "@/core/game/Position";

const KEY_TO_DIRECTION: Record<string, DirectionValue> = {
  ArrowUp: Direction.North, ArrowRight: Direction.East, ArrowDown: Direction.South, ArrowLeft: Direction.West,
  w: Direction.North, d: Direction.East, s: Direction.South, a: Direction.West,
  Numpad8: Direction.North, Numpad6: Direction.East, Numpad2: Direction.South, Numpad4: Direction.West,
  Numpad9: Direction.NorthEast, Numpad3: Direction.SouthEast, Numpad1: Direction.SouthWest, Numpad7: Direction.NorthWest,
};

/** Tela de jogo: canvas do mapa + HUD minimo (M1: andar com setas/WASD, falar com Enter). */
export function GameScreen({ onLeave }: { onLeave(): void }) {
  const { createMapRenderer } = useServices();
  const character = useSessionStore((s) => s.selectedCharacter);
  const host = useRef<HTMLDivElement>(null);
  const game = useGameSession();
  const [chat, setChat] = useState<string | null>(null);
  const rendererRef = useRef<ReturnType<typeof createMapRenderer> | null>(null);

  useEffect(() => {
    const renderer = createMapRenderer();
    rendererRef.current = renderer;
    let alive = true;
    if (host.current) void renderer.mount(host.current).then(() => { if (!alive) renderer.destroy(); });
    return () => { alive = false; renderer.destroy(); rendererRef.current = null; };
  }, [createMapRenderer]);

  useEffect(() => { rendererRef.current?.setScene(game.scene); }, [game.scene]);

  useEffect(() => {
    const session = game.session;
    if (!session) return;
    const onKey = (ev: KeyboardEvent) => {
      if (chat !== null) return;
      if (ev.key === "Enter") { setChat(""); ev.preventDefault(); return; }
      const dir = KEY_TO_DIRECTION[ev.code.startsWith("Numpad") ? ev.code : ev.key];
      if (dir === undefined) return;
      ev.preventDefault();
      if (ev.ctrlKey) session.turn(dir); else session.walk(dir);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [game.session, chat]);

  const stats = game.session?.player.stats;
  const pos = game.session?.player.position;
  const busy = game.state === "connecting" || game.state === "handshake" || game.state === "pending";

  return (
    <main className="screen screen-game">
      <div className="hud-top">
        <span className="hud-name">{character?.name ?? "—"}</span>
        {stats && game.state === "online" && (
          <span className="hud-stats" data-testid="hud-stats">
            HP {stats.health}/{stats.maxHealth} · MP {stats.mana}/{stats.maxMana} · Lv {stats.level} · {pos?.x},{pos?.y},{pos?.z}
          </span>
        )}
        <span className={`hud-state hud-state-${game.state}`} data-testid="session-state">{game.state}{game.detail ? ` — ${game.detail}` : ""}</span>
        <button type="button" className="btn btn-secondary btn-small" onClick={() => { game.session?.disconnect(); onLeave(); }}>Sair</button>
      </div>
      <div className="map-host" ref={host} data-testid="map-host" />
      {busy && <div className="overlay-status">{game.detail ?? game.state}</div>}
      {game.state === "error" && <div className="overlay-status overlay-error">{game.detail}</div>}
      <div className="console" data-testid="console">
        {game.console.slice(-8).map((l, i) => <div key={i} className={`console-line console-${l.kind}`}>{l.text}</div>)}
        {chat !== null && (
          <input
            className="chat-input"
            autoFocus
            value={chat}
            onChange={(e) => setChat(e.target.value)}
            onKeyDown={(e) => {
              if (e.key === "Enter") { game.session?.say(chat); setChat(null); }
              if (e.key === "Escape") setChat(null);
            }}
          />
        )}
      </div>
    </main>
  );
}
