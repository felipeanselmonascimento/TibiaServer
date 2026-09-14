import { useEffect, useRef, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import "./ModalDialogWindow.css";
import "./BugReportDialog.css";

/**
 * "Reportar bug" — a janelinha do game_bugreport do client de PC, no webclient. O texto vai no
 * 0xE6 com a posicao do jogador (GameSession.reportBug) e o servidor grava em
 * data/reports/bugs/<nome>/report.txt. Depois do envio a janela vira um "check" animado com o
 * agradecimento e fecha sozinha — o jogador nao precisa fazer mais nada.
 */
const MIN = 6;
const MAX = 1000;
const CLOSE_AFTER_MS = 1800;

export function BugReportDialog({ session, onClose }: { session: GameSession; onClose(): void }) {
  const [text, setText] = useState("");
  const [sent, setSent] = useState(false);
  const closeRef = useRef(onClose);
  closeRef.current = onClose;
  const pos = session.player.position;
  const ready = text.trim().length >= MIN;

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") { e.preventDefault(); closeRef.current(); }
    };
    window.addEventListener("keydown", onKey, true);
    return () => window.removeEventListener("keydown", onKey, true);
  }, []);

  useEffect(() => {
    if (!sent) return;
    const t = setTimeout(() => closeRef.current(), CLOSE_AFTER_MS);
    return () => clearTimeout(t);
  }, [sent]);

  const send = () => {
    if (!ready || sent) return;
    if (session.reportBug(text)) setSent(true);
  };

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget && !sent) onClose(); }}>
      <section className="panel-box md-window bug-dialog" data-testid="bugreport-dialog" data-sent={sent ? "1" : "0"} onMouseDown={(e) => e.stopPropagation()}>
        <div className="md-head">
          <span className="md-title">Reportar bug</span>
          <span className="md-spacer" />
          {!sent && <button type="button" className="md-close" title="Fechar" onClick={onClose}>×</button>}
        </div>
        {sent ? (
          <div className="bug-done" role="status" data-testid="bugreport-sent">
            <svg className="bug-check" viewBox="0 0 52 52" aria-hidden="true">
              <circle className="bug-check-ring" cx="26" cy="26" r="24" fill="none" />
              <path className="bug-check-mark" fill="none" d="M14 27l8 8 16-17" />
            </svg>
            <b>Reporte enviado!</b>
            <span>Obrigado por ajudar a melhorar Elysera.</span>
          </div>
        ) : (
          <>
            <p className="md-message">Conte o que aconteceu e como repetir. A sua posição vai junto, então não precisa descrever onde você está.</p>
            <textarea className="bug-text" data-testid="bugreport-text" value={text} maxLength={MAX} rows={5} autoFocus
              placeholder="Ex.: a escada em frente ao depot não sobe; o NPC não responde ao hi..."
              onChange={(e) => setText(e.target.value)}
              onKeyDown={(e) => { if (e.key === "Enter" && (e.ctrlKey || e.metaKey)) { e.preventDefault(); send(); } }} />
            <div className="bug-meta">
              <span>Posição {pos.x}, {pos.y}, {pos.z}</span>
              <span>{text.trim().length}/{MAX}</span>
            </div>
            <div className="md-foot">
              <button type="button" onClick={onClose}>Cancelar</button>
              <button type="button" className="btn-ok" data-testid="bugreport-send" disabled={!ready} onClick={send}>Enviar</button>
            </div>
          </>
        )}
      </section>
    </div>
  );
}
