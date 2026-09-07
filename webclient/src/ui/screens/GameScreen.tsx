import { useEffect, useRef } from "react";
import { useServices } from "../ServicesContext";
import { useSessionStore } from "@/state/sessionStore";

/** M1: monta o renderer (grade placeholder). Protocolo do jogo entra na proxima fatia. */
export function GameScreen({ onLeave }: { onLeave(): void }) {
  const { createMapRenderer } = useServices();
  const character = useSessionStore((s) => s.selectedCharacter);
  const host = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const renderer = createMapRenderer();
    let alive = true;
    if (host.current) void renderer.mount(host.current).then(() => { if (!alive) renderer.destroy(); });
    return () => { alive = false; renderer.destroy(); };
  }, [createMapRenderer]);

  return (
    <main className="screen screen-game">
      <div className="hud-top">
        <span>{character?.name ?? "—"}</span>
        <button type="button" className="btn btn-secondary btn-small" onClick={onLeave}>Voltar</button>
      </div>
      <div className="map-host" ref={host} data-testid="map-host" />
    </main>
  );
}
