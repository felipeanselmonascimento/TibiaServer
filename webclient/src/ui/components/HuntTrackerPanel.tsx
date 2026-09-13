import type { GameSession } from "@/core/game/GameSession";
import { sessionClock } from "@/core/game/Analysers";
import { FloatingCard } from "./FloatingCard";
import { rate, short, useClock } from "../shell/StatTiles";

/**
 * Hunting Analyser pendurado sobre o mapa, como o tracker de prey: aparece quando a
 * cacada do autopilot comeca e some quando ela para. E' o mesmo `session.hunt` do card
 * do desktop, em versao compacta, para o celular (que nao tem a fileira de cards) e para
 * o mapa em tela cheia. O jogador arrasta pelo cabecalho e encolhe pelo botao.
 */
export function HuntTrackerPanel({ session }: { session: GameSession }) {
  const now = useClock(session);
  if (!session.autopilotRunning) return null;
  const h = session.hunt;
  const unit = (id: number) => session.itemUnitValue(id);
  const loot = h.lootValue(unit);
  const supplies = h.suppliesValue(unit);
  const balance = loot - supplies;
  const top = h.sortedKills()[0];
  return (
    <FloatingCard id="hunt" title="Hunting" inicial={{ left: 236, bottom: 8 }} className="hunt-float">
      <div className="an-rows" data-testid="hunt-tracker">
        <span>Sessão</span><b data-testid="hunt-tracker-session">{h.active ? sessionClock(h.elapsedMs(now)) : "—"}</b><span>XP/h</span><b>{rate(h.perHour(h.xpGain, now))}</b>
        <span>Loot</span><b className="gold">{short(loot)}</b><span>Supplies</span><b>{short(supplies)}</b>
        <span>Balanço</span><b className={balance >= 0 ? "ok" : "bad"}>{balance >= 0 ? "+" : "−"}{short(Math.abs(balance))}</b><span>Kills</span><b>{h.killCount}</b>
        <span>Dano/h</span><b>{rate(h.perHour(h.damage, now))}</b><span>Cura/h</span><b>{rate(h.perHour(h.healing, now))}</b>
      </div>
      {top && <small className="hunt-float-top">{top.count}x {top.name}</small>}
    </FloatingCard>
  );
}
