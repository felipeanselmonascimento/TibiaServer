import type { GameSession } from "@/core/game/GameSession";
import { Icon, type IconName } from "./icons";

/** client id da vocacao (PLAYER_PROFESSION do appearances.proto; promovida = +10) */
export const VOCATION_NAME: Record<number, string> = { 0: "Sem vocacao", 1: "Knight", 2: "Paladin", 3: "Sorcerer", 4: "Druid", 5: "Monk", 11: "Elite Knight", 12: "Royal Paladin", 13: "Master Sorcerer", 14: "Elder Druid", 15: "Exalted Monk" };

export type RightTab = "bag" | "more";

export interface SidebarProps {
  session: GameSession;
  online: boolean;
  tab: RightTab;
  onTab(tab: RightTab): void;
  onHelper(): void;
  onBugReport(): void;
  onLeave(): void;
}

/** item de navegacao da sidebar (desktop) */
function NavItem({ icon, label, active, danger, disabled, testId, onClick }: { icon: IconName; label: string; active?: boolean; danger?: boolean; disabled?: boolean; testId?: string; onClick(): void }) {
  return (
    <button type="button" className={`sb-item${active ? " active" : ""}${danger ? " danger" : ""}`} data-testid={testId} disabled={disabled} onClick={onClick}>
      <Icon name={icon} />{label}
    </button>
  );
}

/**
 * Sidebar do desktop: marca, personagem e a navegacao. Mochila/Opcoes trocam a aba da coluna
 * direita; o resto abre a janela correspondente (mesmos testids dos botoes antigos).
 *
 * NAO tem item de Cacada (tirado a pedido do Felipe em 2026-09-12): a aba "Automacao" da coluna
 * da direita e' o mesmo destino, e o mapa ja' tem o botao "Escolher hunt".
 */
export function Sidebar({ session, online, tab, onTab, onHelper, onBugReport, onLeave }: SidebarProps) {
  const p = session.player;
  const s = p.stats;
  const name = p.name || "—";
  return (
    <aside className="sh-side" data-testid="sidebar">
      <div className="sb-brand sh-display">ELYSERA</div>
      <div className="sb-char sh-card">
        <div className="sb-avatar">{name.charAt(0).toUpperCase()}</div>
        <div style={{ minWidth: 0 }}>
          <div className="sb-name">{name}</div>
          <div className="sb-sub">{VOCATION_NAME[p.vocation] ?? p.vocation} · Lv {s.level}</div>
        </div>
      </div>
      <NavItem icon="shield" label="Helper" onClick={onHelper} />
      <NavItem icon="bag" label="Mochila" active={tab === "bag"} onClick={() => onTab("bag")} />
      <NavItem icon="user" label="Personagem" disabled={!online} testId="character-button" onClick={() => session.openCharacterInfo()} />
      <NavItem icon="quest" label="Quests" disabled={!online} testId="quests-button" onClick={() => session.requestQuestLog()} />
      <NavItem icon="prey" label="Prey" disabled={!online} testId="prey-button" onClick={() => session.requestPrey()} />
      <NavItem icon="forge" label="Forja" disabled={!online} testId="forge-button" onClick={() => session.openForge()} />
      <NavItem icon="proficiency" label="Proficiência" disabled={!online} testId="proficiency-button" onClick={() => session.openProficiency()} />
      <NavItem icon="tasks" label="Tarefas" disabled={!online} testId="taskboard-button" onClick={() => session.openTaskBoard()} />
      <NavItem icon="wheel" label="Roda" disabled={!online} testId="wheel-button" onClick={() => session.openWheel()} />
      <NavItem icon="beast" label="Bestiário" disabled={!online} testId="bestiary-button" onClick={() => session.requestBestiary()} />
      <NavItem icon="store" label="Loja" disabled={!online} testId="store-button" onClick={() => session.openStore()} />
      <NavItem icon="bless" label="Bless" disabled={!online} testId="blessings-button" onClick={() => session.requestBlessings()} />
      <NavItem icon="coin" label="Recompensa" disabled={!online} testId="dailyreward-button" onClick={() => session.openRewardWall()} />
      <NavItem icon="outfit" label="Outfit" disabled={!online} testId="outfit-button" onClick={() => session.requestOutfit()} />
      <div className="sb-spacer" />
      <NavItem icon="settings" label="Opções" active={tab === "more"} onClick={() => onTab("more")} />
      <NavItem icon="flask" label="Reportar bug" disabled={!online} testId="bugreport-button" onClick={onBugReport} />
      <NavItem icon="logout" label="Sair" danger testId="leave-button" onClick={onLeave} />
    </aside>
  );
}
