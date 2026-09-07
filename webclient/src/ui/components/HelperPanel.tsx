import type { GameSession } from "@/core/game/GameSession";

/**
 * "Helper Stats" — a MiniWindow do painel esquerdo do .exe (mods/game_helper helper.otui:
 * HelperTracker): General/Target/Shooter com o galho de hierarquia e o estado em verde/vermelho,
 * o preset atual e o botao "Open Helper".
 */
export function HelperPanel({ session, onOpen }: { session: GameSession; onOpen(): void }) {
  const h = session.helper;
  const c = h.config;
  const row = (label: string, on: boolean, extra?: string) => (
    <>
      <div className="mw-title">{label}</div>
      <div className="mw-row"><span className="branch" /><span className={on ? "st-on" : "st-off"}>{on ? "Active" : "Inactive"}</span>{extra && <span className="st-name">· {extra}</span>}</div>
    </>
  );
  return (
    <div className="mw helper-panel" data-testid="helper-panel">
      <div className="mw-head"><img src="/ui/helper/icon-healing.png" alt="" /><span>Helper Stats</span>
        <button type="button" className={`mw-toggle ${h.enabled ? "" : "off"}`} title={h.enabled ? "Helper ligado" : "Helper desligado"} data-testid="helper-master" onClick={() => h.setEnabled(!h.enabled)} />
      </div>
      <div className="mw-body">
        {row("General Helper", h.enabled)}
        {row("Target Helper", h.enabled && c.autoTargetEnabled, h.status.targetName || undefined)}
        {row("Shooter Helper", h.enabled && c.magicShooterEnabled)}
        <div className="mw-title">Shooter Preset</div>
        <div className="mw-row"><span className="branch" /><span className="st-name">{c.selectedShooterProfile}</span></div>
        <button type="button" className="mw-btn" data-testid="helper-open" onClick={onOpen}>Open Helper</button>
      </div>
    </div>
  );
}
