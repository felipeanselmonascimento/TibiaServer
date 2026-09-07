import { useEffect, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import "./AutopilotTab.css";

const PHASE_LABEL: Record<string, string> = {
  stopped: "Desligado", start: "Ligando", shop: "Na loja", travel: "Procurando bichos", hunt: "Cacando", loot: "Saqueando", flee: "Fugindo",
};

/**
 * Aba Autopilot: o SERVIDOR caca com o personagem (scripts/systems/autopilot.lua). O jogador
 * escolhe a hunt, liga, e acompanha fase, alvo, kills, ouro e potions. O preset do Helper
 * (cura/potions/shooter) vai junto no start.
 */
export function AutopilotTab({ session }: { session: GameSession }) {
  const a = session.autopilot;
  const running = session.autopilotRunning;
  const [hunt, setHunt] = useState("newhaven");
  useEffect(() => { session.autopilotRequestHunts(); }, [session]);
  useEffect(() => { if (a.hunts.length && !a.hunts.some((h) => h.key === hunt)) setHunt(a.hunts[0]!.key); }, [a.hunts, hunt]);
  const current = a.hunts.find((h) => h.key === hunt);
  return (
    <div className="ap">
      <div className={`ap-hero ${running ? "on" : ""}`}>
        <div className="ap-hero-l">
          <div className="ap-kicker">{running ? "O servidor esta' cacando com voce" : "Deixe o personagem cacar sozinho"}</div>
          <div className="ap-phase">{PHASE_LABEL[a.phase] ?? a.phase}</div>
          <div className="ap-text">{a.text || (running ? "" : "Escolha a hunt e ligue. Ele repoe potion na loja, anda ate' o spawn, ataca, loota e volta quando precisa.")}</div>
        </div>
        <div className="ap-hero-r">
          {!running ? (
            <>
              <span className="sel">
                <select value={hunt} data-testid="autopilot-hunt" onChange={(e) => setHunt(e.target.value)}>
                  {(a.hunts.length ? a.hunts : [{ key: "newhaven", name: "Newhaven - Muglex" }]).map((h) => <option key={h.key} value={h.key}>{h.name}</option>)}
                </select>
              </span>
              <button type="button" className="ap-go" data-testid="autopilot-start" onClick={() => session.autopilotStart(hunt)}>Ligar autopilot</button>
            </>
          ) : (
            <button type="button" className="ap-stop" data-testid="autopilot-stop" onClick={() => session.autopilotStop()}>Parar</button>
          )}
        </div>
      </div>
      <div className="ap-stats">
        <div className="ap-stat"><span className="k">Hunt</span><b>{current?.name ?? hunt}</b></div>
        <div className="ap-stat"><span className="k">Alvo</span><b>{a.target || "—"}</b></div>
        <div className="ap-stat"><span className="k">Kills</span><b>{a.kills}</b></div>
        <div className="ap-stat"><span className="k">Ouro lootado</span><b>{a.gold} gp</b></div>
        <div className="ap-stat"><span className="k">Potions</span><b>{a.potions}</b></div>
      </div>
      <div className="hint">O preset das abas Cura e Shooter vai junto: e' com ele que o servidor cura, bebe potion e solta spell. Ao entrar em zona de protecao ou morrer, o autopilot para.</div>
    </div>
  );
}
