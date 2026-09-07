import { useEffect, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import { PHASE_LABEL, PHASE_SHORT } from "./HuntsWindow";
import "./controls.css";
import "./HuntsPanel.css";

/**
 * Hunts no painel esquerdo, logo abaixo do Helper: o que o autopilot esta' fazendo agora
 * (hunt, fase, alvo, kills, ouro) e o botao para abrir a lista de hunts.
 */
export function HuntsPanel({ session, onOpen }: { session: GameSession; onOpen(): void }) {
  const a = session.autopilot;
  const running = session.autopilotRunning;
  const [, setTick] = useState(0);
  useEffect(() => { const t = setInterval(() => setTick((n) => n + 1), 500); return () => clearInterval(t); }, []);
  // catalogo + estado assim que a sessao fica online (o painel monta antes disso e o envio seria descartado):
  // o card mostra o nome da hunt (nao a key) e pega uma hunt que ja' estava rodando
  const online = session.isOnline;
  useEffect(() => { if (online) session.autopilotRequestHunts(); }, [session, online]);
  const hunt = a.hunts.find((h) => h.key === a.hunt);
  const target = a.target ? [...session.map.allCreatures()].find((c) => c.name === a.target) : undefined;
  return (
    <div className={`hn ${running ? "on" : "off"}`} data-testid="hunts-panel">
      <header>
        <span className="hn-title">Hunts</span>
        <span className="spacer" />
        {running ? (
          <button type="button" className="power mini on" data-testid="hunts-stop-panel" title="Parar a hunt" onClick={() => session.autopilotStop()}><span className="power-dot" />{PHASE_SHORT[a.phase] ?? a.phase}</button>
        ) : (
          <span className="hn-idle">parado</span>
        )}
      </header>
      {running ? (
        <>
          <div className="hn-hunt">
            <span className="hn-hunt-name">{hunt?.name ?? a.hunt}</span>
            {hunt?.town && <span className="hn-hunt-town">{hunt.town.toLowerCase()}</span>}
          </div>
          <div className="hn-now">
            <span className="hn-dot" />
            {/* o alvo ja' tem linha propria: "atacando Muglex Clan Footman" vira so' "atacando" */}
            <span className="hn-now-txt">{(a.target && a.text.endsWith(a.target) ? a.text.slice(0, -a.target.length).trim() : a.text) || PHASE_LABEL[a.phase] || a.phase}</span>
          </div>
          {a.target && (
            <div className="hn-target">
              <span className="hn-k">Alvo</span>
              <span className="hn-v"><b>{a.target}</b>{target && <i className="hn-mini-bar"><i style={{ width: `${target.healthPercent}%` }} /></i>}</span>
            </div>
          )}
          <div className="hn-stats">
            <span className="hn-stat"><b>{a.kills}</b><small>kills</small></span>
            <span className="hn-stat gold"><b>{a.gold.toLocaleString("pt-BR")}</b><small>gp</small></span>
            <span className="hn-stat"><b>{a.potions}</b><small>potions</small></span>
          </div>
        </>
      ) : (
        <div className="hn-empty">Escolha uma hunt e deixe o personagem cacar sozinho.</div>
      )}
      <button type="button" className="hn-open" data-testid="hunts-open" onClick={onOpen}>{running ? "Ver hunt" : "Escolher hunt"}</button>
    </div>
  );
}
