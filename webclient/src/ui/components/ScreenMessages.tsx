import { useEffect, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { ScreenMessage } from "@/core/game/ScreenMessages";

/**
 * Rotulos sobre o mapa: porte do game_textmessage do client (textmessage.otui).
 * O look sai verde no alto, evento branco no meio, aviso vermelho embaixo — os
 * quatro empilhados num bloco centrado — mais o privado acima e o status na base.
 * Antes so' existia a linha branca de status, entao o "You see a ..." do look
 * ficava so' no chat.
 */
function Label({ msg, className }: { msg: ScreenMessage; className?: string }) {
  return (
    <div className={`screen-message${className ? ` ${className}` : ""}`} data-target={msg.target}>
      {msg.spans.map((s, i) => <span key={i} style={{ color: s.color }}>{s.text}</span>)}
    </div>
  );
}

export function ScreenMessages({ session }: { session: GameSession }) {
  const [, bump] = useState(0);
  useEffect(() => {
    const off = session.events.on("screen", () => bump((n) => n + 1));
    // o sumico e' por tempo (5 s no padrao), entao um tique leve cuida da expiracao
    const timer = setInterval(() => bump((n) => n + 1), 250);
    return () => { off(); clearInterval(timer); };
  }, [session]);
  const messages = session.screen.active(Date.now());
  if (messages.length === 0) return null;
  const at = (t: ScreenMessage["target"]) => messages.find((m) => m.target === t);
  const center = messages.filter((m) => m.target !== "private" && m.target !== "status");
  const priv = at("private");
  const status = at("status");
  return (
    <div className="screen-messages" data-testid="screen-messages">
      {priv && <Label msg={priv} className="sm-private" />}
      {center.length > 0 && (
        <div className="sm-center">{center.map((m) => <Label key={m.target} msg={m} />)}</div>
      )}
      {status && <Label msg={status} className="status-text sm-status" />}
    </div>
  );
}
