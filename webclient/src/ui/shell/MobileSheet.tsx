import type { ReactNode } from "react";
import type { GameSession } from "@/core/game/GameSession";
import { Icon, type IconName } from "./icons";

export type SheetTab = "map" | "helper" | "bag" | "chat" | "more";

const TABS: Array<{ id: SheetTab; icon: IconName; label: string }> = [
  { id: "map", icon: "map", label: "Mapa" },
  { id: "helper", icon: "shield", label: "Helper" },
  { id: "bag", icon: "bag", label: "Mochila" },
  { id: "chat", icon: "chat", label: "Chat" },
  { id: "more", icon: "more", label: "Mais" },
];

/** barra de abas fixa do celular; "Mapa" fecha o sheet, as outras abrem o conteudo delas */
export function TabBar({ tab, unread, onTab }: { tab: SheetTab; unread: boolean; onTab(tab: SheetTab): void }) {
  return (
    <nav className="m-tabs" data-testid="tab-bar">
      {TABS.map((t) => (
        <button key={t.id} type="button" className={`m-tab${tab === t.id ? " active" : ""}`} data-testid={`tab-${t.id}`} onClick={() => onTab(t.id)}>
          <Icon name={t.icon} size={22} />{t.label}
          {t.id === "chat" && unread && tab !== "chat" && <span className="m-dot" />}
        </button>
      ))}
    </nav>
  );
}

/** o sheet que sobe do rodape com o conteudo da aba ativa */
export function MobileSheet({ children }: { children: ReactNode }) {
  return (
    <section className="m-sheet" data-testid="mobile-sheet">
      <div className="m-sheet-grip" />
      <div className="m-sheet-body">{children}</div>
    </section>
  );
}

/** chip flutuante no topo do mapa: nome, level, vida/mana e o minimapa em miniatura */
export function MobileChip({ session, mini }: { session: GameSession; mini: ReactNode }) {
  const p = session.player;
  const s = p.stats;
  const hp = s.maxHealth ? Math.round((s.health / s.maxHealth) * 100) : 0;
  const mp = s.maxMana ? Math.round((s.mana / s.maxMana) * 100) : 0;
  return (
    <div className="m-chip sh-glass" data-testid="mobile-chip">
      <div className="sb-avatar">{(p.name || "?").charAt(0).toUpperCase()}</div>
      <div className="m-chip-mid">
        <div className="m-chip-top"><b>{p.name || "—"}</b><span>Lv {s.level}</span></div>
        <div className="sbar life"><i style={{ width: `${hp}%` }} /></div>
        <div className="sbar mana"><i style={{ width: `${mp}%` }} /></div>
      </div>
      <div className="m-chip-mini">{mini}</div>
    </div>
  );
}
