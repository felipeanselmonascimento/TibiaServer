import { useEffect } from "react";
import "./LoadingOverlay.css";

/**
 * Overlay bloqueante de "carregando": brasao pulsando no centro e nada por
 * baixo responde (mouse, toque, teclado, scroll). Fica na tela enquanto uma
 * janela do HUD ainda nao chegou/pintou — algumas pesam e travam o jogo.
 * `full` = tela de entrada no jogo: opaca (fundo do login), cobre HUD e mapa
 * enquanto a conexao, o mapa e as folhas de sprite carregam por tras.
 */
export function LoadingOverlay({ label, full, detail }: { label?: string; full?: boolean; detail?: string }) {
  // teclado/roda do mouse nao passam para o mapa nem para o chat enquanto carrega
  useEffect(() => {
    const swallow = (ev: Event) => { ev.stopPropagation(); ev.preventDefault(); };
    window.addEventListener("wheel", swallow, { capture: true, passive: false });
    window.addEventListener("keydown", swallow, { capture: true });
    return () => {
      window.removeEventListener("wheel", swallow, { capture: true });
      window.removeEventListener("keydown", swallow, { capture: true });
    };
  }, []);
  return (
    <div className={`loading-overlay${full ? " loading-overlay-full" : ""}`} role="alert" aria-busy="true" data-testid={full ? "loading-screen" : "loading-overlay"}
      onMouseDown={(e) => e.preventDefault()} onContextMenu={(e) => e.preventDefault()} onTouchStart={(e) => e.preventDefault()}>
      <img className="loading-crest" src={`${import.meta.env.BASE_URL}logo.png`} alt="" draggable={false} />
      <div className="loading-text">Carregando{label ? ` ${label}` : ""}…</div>
      {detail && <div className="loading-detail">{detail}</div>}
    </div>
  );
}
