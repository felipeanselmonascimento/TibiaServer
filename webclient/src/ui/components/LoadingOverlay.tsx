import { useEffect } from "react";
import "./LoadingOverlay.css";

/**
 * Overlay bloqueante de "carregando": brasao pulsando no centro e nada por
 * baixo responde (mouse, toque, teclado, scroll). Fica na tela enquanto uma
 * janela do HUD ainda nao chegou/pintou — algumas pesam e travam o jogo.
 */
export function LoadingOverlay({ label }: { label?: string }) {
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
    <div className="loading-overlay" role="alert" aria-busy="true" data-testid="loading-overlay"
      onMouseDown={(e) => e.preventDefault()} onContextMenu={(e) => e.preventDefault()} onTouchStart={(e) => e.preventDefault()}>
      <img className="loading-crest" src="/logo.png" alt="" draggable={false} />
      <div className="loading-text">Carregando{label ? ` ${label}` : ""}…</div>
    </div>
  );
}
