import { useEffect, useRef, useState } from "react";
import { droppedMessage } from "../droppedMessage";

/**
 * Janela de conexao perdida. Nao reconecta sozinha (ordem do Felipe, 2026-09-09):
 * quem decide e' o jogador. O `detail` cru da sessao NAO vai pra tela — quem filtra
 * e' o droppedMessage; o codigo continua no log e no chip de estado do HUD.
 */
export function DroppedOverlay({ detail, onReconnect, onLeave }: { detail?: string | undefined; onReconnect: () => void; onLeave: () => void }) {
  const [tentando, setTentando] = useState(false);
  const botao = useRef<HTMLButtonElement>(null);

  // o Enter tenta de novo sem o jogador precisar achar o botao (celular ignora, tudo bem)
  useEffect(() => { botao.current?.focus(); }, []);

  const reconectar = () => { setTentando(true); onReconnect(); };

  return (
    <div className="modal-backdrop dropped-backdrop" data-testid="dropped-overlay">
      <section className="panel-box dropped-box" role="alertdialog" aria-labelledby="dropped-title" aria-describedby="dropped-msg">
        <div className="dropped-icon" aria-hidden="true">
          <svg viewBox="0 0 32 32" width="30" height="30">
            <g fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round">
              <path d="M4.6 13.4a16 16 0 0 1 22.8 0" />
              <path d="M9.4 18.3a9.4 9.4 0 0 1 13.2 0" opacity=".8" />
            </g>
            <circle cx="16" cy="23.4" r="1.7" fill="currentColor" />
            <path d="M6.2 6.2 25.8 25.8" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" className="dropped-slash" />
          </svg>
        </div>
        <div className="dropped-texto">
          <h3 id="dropped-title">Conexão perdida</h3>
          <p id="dropped-msg">{droppedMessage(detail)}</p>
        </div>
        <div className="dropped-acoes">
          <button ref={botao} type="button" className="btn-primary" data-testid="dropped-reconnect" disabled={tentando} onClick={reconectar}>
            {tentando ? <><span className="dropped-spin" aria-hidden="true" />Reconectando</> : "Reconectar"}
          </button>
          <button type="button" className="btn-ghost" data-testid="dropped-leave" onClick={onLeave}>Sair do jogo</button>
        </div>
      </section>
    </div>
  );
}
