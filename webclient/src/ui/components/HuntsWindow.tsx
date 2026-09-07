import { useEffect, useState } from "react";
import type { GameSession, AutopilotHunt } from "@/core/game/GameSession";
import "./controls.css";
import "./HuntsWindow.css";

export const PHASE_LABEL: Record<string, string> = {
  stopped: "Parado", start: "Ligando", shop: "Na loja", travel: "Indo ao spawn", hunt: "Cacando", loot: "Saqueando", flee: "Fugindo",
};
/** rotulo curto (pill do painel esquerdo, trilho de fases) */
export const PHASE_SHORT: Record<string, string> = { stopped: "Parado", start: "Ligando", shop: "Loja", travel: "Caminho", hunt: "Caca", loot: "Loot", flee: "Fugindo" };
/** ordem das fases no trilho do topo (as que o servidor passa em ciclo) */
const PHASES: Array<[string, string]> = [["shop", PHASE_SHORT.shop!], ["travel", PHASE_SHORT.travel!], ["hunt", PHASE_SHORT.hunt!], ["loot", PHASE_SHORT.loot!]];

const FALLBACK: AutopilotHunt = { key: "newhaven", name: "Newhaven - Muglex", minLevel: 1, maxLevel: 30, town: "NEWHAVEN", description: "", monsters: [] };
const titleCase = (s: string) => s.toLowerCase().replace(/(^|\s)\S/g, (m) => m.toUpperCase());

/** situacao da hunt para este personagem: no level, abaixo ou acima */
function fit(h: AutopilotHunt, level: number): "ok" | "low" | "high" {
  if (h.maxLevel > 0 && level > h.maxLevel) return "high";
  if (h.minLevel > 0 && level < h.minLevel) return "low";
  return "ok";
}

/**
 * Janela Hunts: a lista de hunts que o autopilot sabe fazer (o SERVIDOR caca com o
 * personagem — scripts/systems/autopilot.lua). O jogador escolhe uma, ve' o que ela e'
 * (level, cidade, monstros) e liga; com a hunt rodando, o lado direito vira o painel vivo
 * (fase, alvo, kills, ouro, potions). O preset do Helper (cura/potions/shooter) vai junto.
 */
export function HuntsWindow({ session, onClose }: { session: GameSession; onClose(): void }) {
  const a = session.autopilot;
  const running = session.autopilotRunning;
  const level = session.player.stats.level;
  const hunts = a.hunts.length ? a.hunts : [FALLBACK];
  const [picked, setPicked] = useState<string>(a.hunt || "");
  const [, setTick] = useState(0);
  useEffect(() => { session.autopilotRequestHunts(); }, [session]);
  useEffect(() => { const t = setInterval(() => setTick((n) => n + 1), 500); return () => clearInterval(t); }, []);
  // com a hunt rodando, o detalhe segue a que esta' em andamento; parado, a primeira que serve para o level
  useEffect(() => {
    if (running && a.hunt) { setPicked(a.hunt); return; }
    if (!hunts.some((h) => h.key === picked)) setPicked((hunts.find((h) => fit(h, level) === "ok") ?? hunts[0]!).key);
  }, [running, a.hunt, hunts, picked, level]);
  const current = hunts.find((h) => h.key === picked) ?? hunts[0]!;
  const currentFit = fit(current, level);
  const isActive = running && a.hunt === current.key;
  const phaseIdx = PHASES.findIndex(([k]) => k === a.phase);

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <section className={`hu ${running ? "on" : "off"}`} data-testid="hunts-window" onMouseDown={(e) => e.stopPropagation()}>
        <header className="hu-head">
          <div className="hu-brand"><span className="hu-title">Hunts</span><span className="hu-sub">{session.player.name} · level {level}</span></div>
          <span className={`hu-state ${running ? "on" : ""}`}><span className="hu-state-dot" />{running ? `${PHASE_LABEL[a.phase] ?? a.phase}` : "nenhuma hunt ativa"}</span>
          <span className="spacer" />
          <button type="button" className="ghost close" title="Fechar" onClick={onClose}>×</button>
        </header>

        <div className="hu-body">
          <div className="hu-list" data-testid="hunts-list">
            <div className="hu-list-h"><span>Escolha a hunt</span><span className="hint">{hunts.length} {hunts.length === 1 ? "disponivel" : "disponiveis"}</span></div>
            {hunts.map((h) => {
              const f = fit(h, level);
              const active = running && a.hunt === h.key;
              return (
                <button
                  type="button"
                  key={h.key}
                  className={`hu-card ${picked === h.key ? "picked" : ""} ${active ? "active" : ""} fit-${f}`}
                  data-testid={`hunt-card-${h.key}`}
                  onClick={() => setPicked(h.key)}
                >
                  <span className="hu-card-top">
                    <span className="hu-card-name">{h.name}</span>
                    {active && <span className="hu-card-live"><span className="hu-state-dot" />ativa</span>}
                  </span>
                  <span className="hu-card-meta">
                    <span className={`hu-lv ${f}`} title={f === "ok" ? "no seu level" : f === "low" ? "level baixo para essa hunt" : "level alto para essa hunt"}>lv {h.minLevel}{h.maxLevel > 0 ? `–${h.maxLevel}` : "+"}</span>
                    {h.town && <span className="hu-town">{titleCase(h.town)}</span>}
                  </span>
                  {h.monsters.length > 0 && (
                    <span className="hu-mons">
                      {h.monsters.slice(0, 4).map((m) => <span key={m} className="hu-mon">{m}</span>)}
                      {h.monsters.length > 4 && <span className="hu-mon more">+{h.monsters.length - 4}</span>}
                    </span>
                  )}
                </button>
              );
            })}
          </div>

          <div className={`hu-detail ${isActive ? "live" : ""}`}>
            <div className="hu-detail-top">
              <div className="hu-kicker">{isActive ? "O servidor esta' cacando com voce" : "Hunt"}</div>
              <div className="hu-name">{current.name}</div>
              <div className="hu-tags">
                <span className={`hu-lv big ${currentFit}`}>level {current.minLevel}{current.maxLevel > 0 ? ` a ${current.maxLevel}` : "+"}</span>
                {current.town && <span className="hu-tag">{titleCase(current.town)}</span>}
                {current.monsters.length > 0 && <span className="hu-tag">{current.monsters.length} {current.monsters.length === 1 ? "monstro" : "monstros"}</span>}
              </div>
              {current.description && <p className="hu-desc">{current.description}</p>}
              {current.monsters.length > 0 && (
                <div className="hu-monlist">
                  {current.monsters.map((m) => <span key={m} className="hu-mon">{m}</span>)}
                </div>
              )}
            </div>

            {isActive ? (
              <div className="hu-live">
                <div className="hu-rail">
                  {PHASES.map(([k, label], i) => <span key={k} className={`hu-rail-step ${a.phase === k ? "now" : ""} ${phaseIdx > i ? "done" : ""}`}><i />{label}</span>)}
                  {(a.phase === "flee" || a.phase === "start") && <span className="hu-rail-step now flee"><i />{PHASE_LABEL[a.phase]}</span>}
                </div>
                <div className="hu-now"><span className="hu-state-dot" /><span>{a.text || PHASE_LABEL[a.phase] || a.phase}</span></div>
                <div className="hu-stats">
                  <div className="hu-stat"><span className="k">Alvo</span><b>{a.target || "—"}</b></div>
                  <div className="hu-stat"><span className="k">Kills</span><b>{a.kills}</b></div>
                  <div className="hu-stat gold"><span className="k">Ouro lootado</span><b>{a.gold.toLocaleString("pt-BR")} gp</b></div>
                  <div className="hu-stat"><span className="k">Potions</span><b>{a.potions}</b></div>
                </div>
                <button type="button" className="hu-stop" data-testid="autopilot-stop" onClick={() => session.autopilotStop()}>Parar hunt</button>
              </div>
            ) : (
              <div className="hu-actions">
                {running ? (
                  <div className="hu-note warn">Outra hunt esta' em andamento. Pare a atual para trocar.</div>
                ) : currentFit !== "ok" ? (
                  <div className="hu-note warn">{currentFit === "low" ? `Precisa de level ${current.minLevel} para essa hunt.` : `Essa hunt e' para ate' o level ${current.maxLevel}.`}</div>
                ) : null}
                <button type="button" className="hu-go" data-testid="autopilot-start" disabled={running || currentFit !== "ok"} onClick={() => session.autopilotStart(current.key)}>Ligar hunt</button>
                <div className="hint">O preset do Helper (cura, potions e shooter) vai junto: e' com ele que o servidor cura, bebe potion e solta spell. Ele repoe potion na loja, anda ate' o spawn, ataca, loota e volta quando precisa. Em zona de protecao ou ao morrer, a hunt para.</div>
              </div>
            )}
          </div>
        </div>
      </section>
    </div>
  );
}
