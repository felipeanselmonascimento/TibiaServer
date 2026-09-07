import type { GameSession } from "@/core/game/GameSession";

/**
 * "Helper" no painel esquerdo (equivale a MiniWindow "Helper Stats" do .exe): estado de cada
 * ferramenta com um ponto colorido, preset atual, interruptor geral e o botao que abre a janela.
 */
export function HelperPanel({ session, onOpen }: { session: GameSession; onOpen(): void }) {
  const h = session.helper;
  const c = h.config;
  const row = (label: string, on: boolean, extra?: string) => (
    <div className="hp-row"><span className={`dot ${on ? "on" : ""}`} /><span className="hp-label">{label}</span><span className={`hp-state ${on ? "on" : ""}`}>{extra ?? (on ? "ativo" : "inativo")}</span></div>
  );
  return (
    <div className="hp" data-testid="helper-panel">
      <header>
        <span className="hp-title">Helper</span>
        <span className="spacer" />
        <label className="tg small" title={h.enabled ? "desligar o helper" : "ligar o helper"}>
          <input type="checkbox" checked={h.enabled} data-testid="helper-master-panel" onChange={(e) => h.setEnabled(e.target.checked)} />
          <span className="track"><span className="knob" /></span>
        </label>
      </header>
      {row("Geral", h.enabled)}
      {row("Target", h.enabled && c.autoTargetEnabled, h.enabled && c.autoTargetEnabled && h.status.targetName ? h.status.targetName : undefined)}
      {row("Shooter", h.enabled && c.magicShooterEnabled)}
      <div className="hp-row"><span className="dot preset" /><span className="hp-label">Preset</span><span className="hp-state on">{c.selectedShooterProfile}</span></div>
      <button type="button" className="hp-open" data-testid="helper-open" onClick={onOpen}>Abrir Helper</button>
    </div>
  );
}
