import { useEffect, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import { KIND_ICON, SpellIcon, ago } from "./HelperWindow";
import "./controls.css";
import "./HelperPanel.css";

/**
 * Helper no painel esquerdo, versao viva: interruptor geral, o que cada funcao esta'
 * fazendo agora (alvo, proxima spell, motivo), as ultimas acoes e o botao da janela.
 */
export function HelperPanel({ session, onOpen }: { session: GameSession; onOpen(): void }) {
  const h = session.helper;
  const c = h.config;
  const st = h.status;
  const [, setTick] = useState(0);
  useEffect(() => { const t = setInterval(() => setTick((n) => n + 1), 500); return () => clearInterval(t); }, []);
  const now = Date.now();
  const target = st.targetId ? session.map.getCreatureById(st.targetId) : undefined;
  const turnCfg = st.turnSlot >= 0 ? h.profile.spells[st.turnSlot] : undefined;
  const turnSpell = turnCfg ? h.catalog.get(turnCfg.id) : undefined;
  const shooterOn = h.enabled && c.magicShooterEnabled;
  const targetOn = h.enabled && c.autoTargetEnabled;
  const feed = [...st.log].reverse().slice(0, 4);
  return (
    <div className={`hp ${h.enabled ? "on" : "off"}`} data-testid="helper-panel">
      <header>
        <span className="hp-title">Helper</span>
        <span className="spacer" />
        <button type="button" className={`power mini ${h.enabled ? "on" : ""}`} data-testid="helper-master-panel" onClick={() => h.setEnabled(!h.enabled)}><span className="power-dot" />{h.enabled ? "ON" : "OFF"}</button>
      </header>
      <div className={`hp-line ${targetOn ? "on" : ""}`}>
        <span className="hp-k">Alvo</span>
        {target ? <span className="hp-v"><b>{target.name}</b><i className="hp-mini-bar"><i style={{ width: `${target.healthPercent}%` }} /></i></span> : <span className="hp-v muted">{targetOn ? st.reasons.target || "procurando…" : "off"}</span>}
      </div>
      <div className={`hp-line ${shooterOn ? "on" : ""}`}>
        <span className="hp-k">Shooter</span>
        {shooterOn ? <span className="hp-v">{turnSpell && <SpellIcon spell={turnSpell} size={18} />}<span>{(st.turnSlot >= 0 && st.slotReasons[st.turnSlot]) || st.reasons.shooter || "pronto"}</span></span> : <span className="hp-v muted">off</span>}
      </div>
      <div className={`hp-line ${session.autopilotRunning ? "on" : ""}`}>
        <span className="hp-k">Auto</span>
        <span className={`hp-v ${session.autopilotRunning ? "" : "muted"}`}>{session.autopilotRunning ? `${session.autopilot.phase}: ${session.autopilot.text}` : "off"}</span>
      </div>
      <div className={`hp-line ${h.enabled ? "on" : ""}`}>
        <span className="hp-k">Cura</span>
        <span className="hp-v muted">{h.enabled ? st.reasons.heal || "nada configurado" : "off"}</span>
      </div>
      {feed.length > 0 && (
        <ul className="hp-feed">
          {feed.map((e, i) => <li key={`${e.at}-${i}`} className={`k-${e.kind}`}><span className="feed-ic">{KIND_ICON[e.kind]}</span><span className="feed-txt">{e.text}</span><span className="feed-ago">{ago(now, e.at)}</span></li>)}
        </ul>
      )}
      <button type="button" className="hp-open" data-testid="helper-open" onClick={onOpen}>Abrir Helper</button>
    </div>
  );
}
