import type { GameSession } from "@/core/game/GameSession";

/** "Helper Stats" do painel lateral: estado de cada ferramenta + botao que abre a janela */
export function HelperPanel({ session, onOpen }: { session: GameSession; onOpen(): void }) {
  const h = session.helper;
  const c = h.config;
  const row = (label: string, on: boolean, extra = "") => (
    <div className="hp-stat"><span>{label}</span><span className={on ? "on" : "off"}>{on ? "Ativo" : "Inativo"}{extra}</span></div>
  );
  return (
    <div className="panel-box helper-panel" data-testid="helper-panel">
      <header><span>Helper</span><span className="spacer" /><button type="button" className={h.enabled ? "on" : ""} onClick={() => h.setEnabled(!h.enabled)}>{h.enabled ? "ON" : "OFF"}</button></header>
      {row("Geral", h.enabled)}
      {row("Target", c.autoTargetEnabled && h.enabled, h.status.targetName ? ` · ${h.status.targetName}` : "")}
      {row("Shooter", c.magicShooterEnabled && h.enabled)}
      <div className="hp-stat"><span>Preset</span><span>{c.selectedShooterProfile}</span></div>
      <button type="button" className="btn btn-secondary btn-small hp-open" data-testid="helper-open" onClick={onOpen}>Abrir Helper</button>
    </div>
  );
}
