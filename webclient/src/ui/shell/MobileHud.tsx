import type { ReactNode } from "react";
import { ConditionIcons } from "../components/ConditionIcons";
import type { GameSession } from "@/core/game/GameSession";
import { Icon, type IconName } from "./icons";

/** painel lateral aberto no celular (null = so' o mapa) */
export type MobilePanel = "helper" | "bag" | "chat" | "more";

const RAIL: Array<{ id: MobilePanel; icon: IconName; label: string }> = [
  { id: "helper", icon: "shield", label: "Helper" },
  { id: "bag", icon: "bag", label: "Mochila" },
  { id: "chat", icon: "chat", label: "Chat" },
  { id: "more", icon: "more", label: "Mais" },
];

/** fileira de icones no topo direito (celular deitado): um botao por painel + minimapa na ponta */
export function Rail({ panel, unread, mini, onPanel }: { panel: MobilePanel | null; unread: boolean; mini: ReactNode; onPanel(p: MobilePanel | null): void }) {
  return (
    <nav className="m-rail" data-testid="tab-bar">
      {RAIL.map((t) => (
        <button key={t.id} type="button" className={`m-rail-btn sh-glass${panel === t.id ? " active" : ""}`} data-testid={`tab-${t.id}`} aria-label={t.label} onClick={() => onPanel(panel === t.id ? null : t.id)}>
          <Icon name={t.icon} size={22} />
          {t.id === "chat" && unread && panel !== "chat" && <span className="m-dot" />}
        </button>
      ))}
      <div className="m-rail-mini">{mini}</div>
    </nav>
  );
}

/**
 * Painel que desliza da direita por cima do mapa; o cabecalho e' de quem chama.
 * `slim` para conteudo de largura FIXA (a mochila e' uma grade de 6 slots de 36px):
 * na largura padrao ela comia metade da tela para mostrar 230px de grade.
 */
export function Drawer({ title, icon, head, slim, children, onClose }: { title: string; icon: IconName; head?: ReactNode; slim?: boolean; children: ReactNode; onClose(): void }) {
  return (
    <section className={`m-drawer sh-glass${slim ? " slim" : ""}`} data-testid="mobile-sheet">
      <header className="m-drawer-head">
        <span style={{ color: "var(--sh-gold)" }}><Icon name={icon} size={20} /></span>
        <span className="sh-display m-drawer-title">{title}</span>
        <span className="sh-spacer" />
        {head}
        <button type="button" className="sh-btn icon" aria-label="Fechar" data-testid="drawer-close" onClick={onClose}><Icon name="x" size={16} /></button>
      </header>
      <div className="m-drawer-body">{children}</div>
    </section>
  );
}

/** chip do personagem no topo esquerdo: nome, level, vida, mana; embaixo, o que o Helper esta' fazendo */
export function MobileChip({ session, pills }: { session: GameSession; pills: ReactNode }) {
  const p = session.player;
  const s = p.stats;
  const hp = s.maxHealth ? Math.round((s.health / s.maxHealth) * 100) : 0;
  const mp = s.maxMana ? Math.round((s.mana / s.maxMana) * 100) : 0;
  return (
    <div className="m-top" data-testid="mobile-chip">
      <div className="m-chip sh-glass">
        <div className="sb-avatar">{(p.name || "?").charAt(0).toUpperCase()}</div>
        <div className="m-chip-mid">
          <div className="m-chip-top"><b>{p.name || "—"}</b><span>Lv {s.level} · {s.levelPercent}%</span></div>
          <div className="sbar life"><i style={{ width: `${hp}%` }} /></div>
          <div className="sbar mana"><i style={{ width: `${mp}%` }} /></div>
          {/* experiencia: barra fina no proprio chip, embaixo de vida e mana — nao gasta
              canto novo da tela e e' onde o client oficial poe a do level */}
          <div className="sbar exp" title={`level ${s.level} · ${s.levelPercent}% para o proximo`}><i style={{ width: `${s.levelPercent}%` }} /></div>
        </div>
      </div>
      <ConditionIcons session={session} />
      <div className="m-pills">{pills}</div>
    </div>
  );
}

/** modo de um toque: View olha, Use usa a coisa tocada (escada, alavanca, porta) */
export type TapMode = "look" | "use";

/** coluna da esquerda (faixa preta do mapa): View e Use armam o proximo toque no mapa */
export function TapModes({ mode, onMode }: { mode: TapMode | null; onMode(m: TapMode | null): void }) {
  return (
    <div className="m-left" data-testid="tap-modes">
      <button type="button" className={`m-left-btn sh-glass${mode === "look" ? " active" : ""}`} data-testid="tap-look" onClick={() => onMode(mode === "look" ? null : "look")}>
        <Icon name="eye" size={22} /><span>View</span>
      </button>
      <button type="button" className={`m-left-btn sh-glass${mode === "use" ? " active" : ""}`} data-testid="tap-use" onClick={() => onMode(mode === "use" ? null : "use")}>
        <Icon name="hand" size={22} /><span>Use</span>
      </button>
      {mode && <span className="sh-pill on m-left-hint">{mode === "look" ? "toque para olhar" : "toque para usar"}</span>}
    </div>
  );
}

/** celular em pe': cobre o jogo e pede para virar (o jogo continua rodando por tras) */
export function RotateOverlay() {
  return (
    <div className="m-rotate" data-testid="rotate-overlay">
      <div className="sh-display m-rotate-brand">ELYSERA</div>
      <div className="m-rotate-ico">
        <svg width="96" height="96" viewBox="0 0 96 96" fill="none" stroke="#e8c15c" strokeWidth="3" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
          <rect x="30" y="14" width="36" height="68" rx="6" transform="rotate(-20 48 48)" />
          <path d="M14 60a36 36 0 0 0 20 22" strokeDasharray="4 5" />
          <path d="M28 86l8-2-3-8" />
          <path d="M82 36a36 36 0 0 0-20-22" strokeDasharray="4 5" />
          <path d="M68 10l-8 2 3 8" />
        </svg>
      </div>
      <div className="m-rotate-title">Vire o celular</div>
    </div>
  );
}
