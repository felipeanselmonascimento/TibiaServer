import type { GameSession } from "@/core/game/GameSession";
import { Switch } from "../components/ui/switch";
import { Icon } from "./icons";
import { PHASE_LABEL } from "../components/HuntsWindow";

export type HelperTab = "cura" | "shooter" | "postura" | "rota" | "amigos" | "extras";

/**
 * Helper resumido da aba Helper do celular: interruptor geral, os tres cartoes grandes
 * (Cura, Alvo, Shooter) e as linhas que abrem a janela completa na aba certa.
 */
export function HelperQuick({ session, onOpen, onHunts }: { session: GameSession; onOpen(tab: HelperTab): void; onHunts(): void }) {
  const h = session.helper;
  const c = h.config;
  const st = h.status;
  const heal = c.spells.find((s) => s.id > 0);
  const healSpell = heal ? h.catalog.get(heal.id) : undefined;
  const potion = c.potions.find((p) => p.id > 0);
  const target = st.targetId ? session.map.getCreatureById(st.targetId) : undefined;
  const turnCfg = st.turnSlot >= 0 ? h.profile.spells[st.turnSlot] : undefined;
  const turnSpell = turnCfg ? h.catalog.get(turnCfg.id) : undefined;
  const a = session.autopilot;
  const running = session.autopilotRunning;
  const stance = c.stance;
  return (
    <div className="hq" data-testid="helper-quick">
      <div className="hq-head">
        <div className="sh-display"><Icon name="shield" size={20} />HELPER <span className={`sh-pill ${h.enabled ? "ok" : "off"}`}>{h.enabled ? "Ativo" : "Desligado"}</span></div>
        <Switch checked={h.enabled} data-testid="helper-master-quick" onCheckedChange={(v) => h.setEnabled(v)} />
      </div>
      <div className="hq-cards">
        <button type="button" className={`hq-card sh-card${h.enabled && heal ? " on" : ""}`} onClick={() => onOpen("cura")}>
          <Icon name="heart" size={22} className="ic-heart" /><b>Cura</b><small>{heal ? `${healSpell?.name ?? "spell"} ≤ ${heal.percent}%` : "configurar"}</small>
        </button>
        <div className={`hq-card sh-card${h.enabled && c.autoTargetEnabled ? " on" : ""}`}>
          <Icon name="target" size={22} className="ic-target" /><b>Alvo</b><small>{target ? target.name : c.autoTargetEnabled ? st.reasons.target || "procurando" : "desligado"}</small>
          <Switch size="sm" checked={c.autoTargetEnabled} data-testid="quick-autotarget" onCheckedChange={(v) => h.update((cfg) => { cfg.autoTargetEnabled = v; })} />
        </div>
        <div className={`hq-card sh-card${h.enabled && c.magicShooterEnabled ? " on" : ""}`}>
          <Icon name="zap" size={22} className="ic-zap" /><b>Shooter</b><small>{turnSpell?.name ?? c.selectedShooterProfile ?? "preset"}</small>
          <Switch size="sm" checked={c.magicShooterEnabled} data-testid="quick-shooter" onCheckedChange={(v) => h.update((cfg) => { cfg.magicShooterEnabled = v; })} />
        </div>
      </div>
      <div className="hq-rows">
        <button type="button" className="hq-row" onClick={onHunts}>
          <span className="l"><Icon name="route" className="ic-route" />Caçada</span>
          <span className="r">{running ? `${PHASE_LABEL[a.phase] ?? a.phase} · ${a.kills} kills` : "escolher hunt"}<Icon name="chev" /></span>
        </button>
        <button type="button" className="hq-row" onClick={() => onOpen("cura")}>
          <span className="l"><Icon name="flask" className="ic-flask" />Poções</span>
          <span className="r">{potion ? `vida ≤ ${potion.percent}%` : "configurar"}<Icon name="chev" /></span>
        </button>
        <button type="button" className="hq-row" onClick={() => onOpen("postura")}>
          <span className="l"><Icon name="shield" className="ic-shield" />Postura</span>
          <span className="r">{`distância ${stance.distance}${stance.fleeBelow ? ` · foge em ${stance.fleeBelow}%` : ""}`}<Icon name="chev" /></span>
        </button>
        <button type="button" className="hq-row" onClick={() => onOpen("rota")}>
          <span className="l"><Icon name="route" className="ic-route" />Rota</span>
          <span className="r">{c.route.follow ? `segue a rota · pula ${c.route.skipNearby} SQM` : "desligada"}<Icon name="chev" /></span>
        </button>
        <button type="button" className="hq-row" onClick={() => onOpen("extras")}>
          <span className="l"><Icon name="settings" className="ic-settings" />Extras</span>
          <span className="r">gold, comida, reconectar<Icon name="chev" /></span>
        </button>
      </div>
    </div>
  );
}
