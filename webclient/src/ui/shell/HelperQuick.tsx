import type { ReactNode } from "react";
import type { GameSession } from "@/core/game/GameSession";
import { Switch } from "../components/ui/switch";
import { Icon, type IconName } from "./icons";
import { PHASE_LABEL } from "../components/HuntsWindow";

export type HelperTab = "cura" | "shooter" | "postura" | "rota" | "amigos" | "extras";

/** cartao de uma funcao do Helper: nome em portugues, UMA frase do que ela faz agora e o interruptor */
function Fn({ icon, color, name, text, on, toggle, testId, onOpen }: { icon: IconName; color: string; name: string; text: string; on: boolean; toggle?: ((v: boolean) => void) | undefined; testId?: string; onOpen(): void }) {
  return (
    <div className={`hq-fn sh-card${on ? " on" : ""}`}>
      <div className="hq-fn-top">
        <span style={{ color }}><Icon name={icon} size={20} /></span>
        {toggle ? <Switch size="sm" checked={on} data-testid={testId} onCheckedChange={toggle} /> : <button type="button" className="hq-fn-go" aria-label={`configurar ${name}`} onClick={onOpen}><Icon name="chev" size={16} /></button>}
      </div>
      <button type="button" className="hq-fn-txt" onClick={onOpen}><b>{name}</b><small>{text}</small></button>
    </div>
  );
}

function Row({ icon, color, name, value, ok, onClick }: { icon: IconName; color: string; name: string; value: ReactNode; ok?: boolean; onClick(): void }) {
  return (
    <button type="button" className="hq-row" onClick={onClick}>
      <span className="l"><span style={{ color }}><Icon name={icon} size={16} /></span>{name}</span>
      <span className={`r${ok ? " ok" : ""}`}>{value}<Icon name="chev" size={14} /></span>
    </button>
  );
}

/**
 * Helper resumido do painel lateral do celular: cabecalho com LIGADO/DESLIGADO, os tres cartoes
 * (Cura / Ataca sozinho / Solta magias) com a frase do que cada um faz agora, e as linhas que
 * abrem a janela completa na aba certa.
 */
export function HelperQuick({ session, onOpen, onHunts }: { session: GameSession; onOpen(tab: HelperTab): void; onHunts(): void }) {
  const h = session.helper;
  const c = h.config;
  const st = h.status;
  const heal = c.spells.find((s) => s.id > 0);
  const healSpell = heal ? h.catalog.get(heal.id) : undefined;
  const potion = c.potions.find((p) => p.id > 0);
  const target = st.targetId ? session.map.getCreatureById(st.targetId) : undefined;
  const profileSpells = h.profile.spells.map((s) => h.catalog.get(s.id)?.words ?? "").filter(Boolean);
  const a = session.autopilot;
  const running = session.autopilotRunning;
  const stance = c.stance;
  const healText = heal ? `${healSpell?.words ?? healSpell?.name ?? "spell"} com vida abaixo de ${heal.percent}%` : "toque para escolher a magia de cura";
  const targetText = c.autoTargetEnabled ? (target ? `o monstro mais perto · agora: ${target.name}` : `o monstro mais perto · ${st.reasons.target || "procurando"}`) : "desligado: você escolhe o alvo";
  const shooterText = c.magicShooterEnabled ? `preset ${c.selectedShooterProfile}${profileSpells.length ? ` · ${profileSpells.slice(0, 2).join(", ")}` : ""}` : "desligado: você solta as magias";
  return (
    <div className="hq" data-testid="helper-quick">
      <div className="hq-fns">
        <Fn icon="heart" color="#e8474b" name="Cura" text={healText} on={h.enabled && !!heal} onOpen={() => onOpen("cura")} />
        <Fn icon="target" color="var(--sh-gold)" name="Ataca sozinho" text={targetText} on={h.enabled && c.autoTargetEnabled} testId="quick-autotarget" toggle={(v) => h.update((cfg) => { cfg.autoTargetEnabled = v; })} onOpen={() => onOpen("postura")} />
        <Fn icon="zap" color="#3f8cff" name="Solta magias" text={shooterText} on={h.enabled && c.magicShooterEnabled} testId="quick-shooter" toggle={(v) => h.update((cfg) => { cfg.magicShooterEnabled = v; })} onOpen={() => onOpen("shooter")} />
      </div>
      <div className="hq-rows">
        <Row icon="flask" color="#3f8cff" name="Poções" value={potion ? `vida ≤ ${potion.percent}%` : "configurar"} onClick={() => onOpen("cura")} />
        <Row icon="shield" color="var(--sh-ok)" name="Postura" value={stance.fleeBelow ? `foge em ${stance.fleeBelow}%` : `distância ${stance.distance}`} onClick={() => onOpen("postura")} />
        <Row icon="route" color="var(--sh-gold)" name="Caçada" ok={running} value={running ? `${PHASE_LABEL[a.phase] ?? a.phase} · ${a.kills} kills` : "escolher hunt"} onClick={onHunts} />
        <Row icon="settings" color="var(--muted)" name="Extras" value="gold, comida, reconectar" onClick={() => onOpen("extras")} />
      </div>
      <button type="button" className="sh-btn hq-all" data-testid="helper-open" onClick={() => onOpen("cura")}>Configuração completa <Icon name="chev" size={14} /></button>
    </div>
  );
}
