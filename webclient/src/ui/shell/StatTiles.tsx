import { useEffect, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { hoursMinutes, sessionClock, xpBoostLeft } from "@/core/game/Analysers";
import { ItemIcon } from "../components/ItemIcon";
import { Icon } from "./icons";

/** 312000 -> "312k", 1.2e6 -> "1.2M" */
export function short(n: number): string {
  if (!Number.isFinite(n)) return "—";
  const a = Math.abs(n);
  if (a >= 1e6) return `${(n / 1e6).toFixed(a >= 1e7 ? 0 : 1)}M`;
  if (a >= 1e3) return `${(n / 1e3).toFixed(a >= 1e5 ? 0 : 1)}k`;
  return String(Math.round(n));
}

export const rate = (v: number | null) => (v === null ? "—" : short(v));

/** relogio de 1 s: as taxas por hora e o "Session:" andam sem pacote novo */
export function useClock(session: GameSession): number {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    const t = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(t);
  }, [session]);
  return now;
}

/**
 * Os tres analysers do client de PC (Hunting Session / Loot / Supply) no lugar dos tiles
 * antigos, abaixo do mapa. Os numeros vem do `session.hunt` (pacotes 0xCC/0xCE/0xCF/0xD1 +
 * XP do 0xA0); o valor de cada item e' `session.itemUnitValue` (moeda > media do market >
 * o que o NPC paga), consultado ao desenhar — a media chega depois do login e o PC tambem
 * reprecifica. "Nova sessao" = o "Start New Session" do menu do Hunting Analyser.
 */
export function StatTiles({ session, scene }: { session: GameSession; scene: MapScene }) {
  const now = useClock(session);
  const h = session.hunt;
  const unit = (id: number) => session.itemUnitValue(id);
  const loot = h.lootValue(unit);
  const supplies = h.suppliesValue(unit);
  const balance = loot - supplies;
  const s = session.player.stats;
  const stamina = `${Math.floor(s.stamina / 60)}:${String(s.stamina % 60).padStart(2, "0")}`;
  const kills = h.sortedKills();
  const boostLeft = xpBoostLeft(s, now);
  const icon = (id: number) => {
    const t = scene.things.get(id, ThingCategory.Item);
    return t ? <ItemIcon item={new Item(t)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={28} draggable={false} /> : null;
  };
  const grid = (rows: Array<{ id: number; count: number; value: number; name?: string }>, testid: string, empty: string) => (
    rows.length === 0 ? <p className="an-empty">{empty}</p> : (
      <div className="an-grid" data-testid={testid}>
        {rows.map((e) => (
          <span key={e.id} className="an-item" title={`${e.count}x ${e.name || scene.things.get(e.id, ThingCategory.Item)?.name || `#${e.id}`} · ${e.value.toLocaleString("pt-BR")} gp`}>
            {icon(e.id)}
            <b>{e.count > 999 ? short(e.count) : e.count}</b>
          </span>
        ))}
      </div>
    )
  );

  return (
    <div className="tiles analysers" data-testid="stat-tiles">
      <div className="tile sh-card an-card an-hunt" data-testid="hunting-analyser">
        <div className="an-head">
          <span className="sh-label">Hunting</span>
          <span className="an-clock" data-testid="hunt-session">{h.active ? sessionClock(h.elapsedMs(now)) : "—"}</span>
          <button type="button" className="an-reset" title="Nova sessao (zera os analysers)" data-testid="hunt-restart" onClick={() => session.restartHunt()}><Icon name="clock" size={12} />Nova sessão</button>
        </div>
        <div className="an-rows">
          <span>XP ganho</span><b data-testid="hunt-xp">{short(h.xpGain)}</b><span>XP/h</span><b>{rate(h.perHour(h.xpGain, now))}</b>
          <span>Loot</span><b className="gold">{short(loot)}</b><span>Supplies</span><b>{short(supplies)}</b>
          <span>Balanço</span><b className={balance >= 0 ? "ok" : "bad"} data-testid="hunt-balance">{balance >= 0 ? "+" : "−"}{short(Math.abs(balance))}</b><span>Kills</span><b data-testid="hunt-kills">{h.killCount}</b>
          <span>Dano</span><b>{short(h.damage)}</b><span>Dano/h</span><b>{rate(h.perHour(h.damage, now))}</b>
          <span>Cura</span><b>{short(h.healing)}</b><span>Cura/h</span><b>{rate(h.perHour(h.healing, now))}</b>
        </div>
        <small className={s.stamina < 14 * 60 ? "warn" : "ok"}>
          stamina {stamina}{kills.length > 0 ? ` · ${kills.slice(0, 3).map((k) => `${k.count}x ${k.name}`).join(", ")}` : ""}
        </small>
        {/* "Store Boost 00:00" do painel de skills do PC: vermelho sem boost (ou < 5 min), verde com; clique abre a loja */}
        <button type="button" className={`an-boost ${boostLeft <= 300 ? "bad" : "ok"}`} data-testid="store-boost" title="XP boost da loja: clique para comprar mais"
          onClick={() => session.openStore()}>
          <span>Store Boost</span><b>{hoursMinutes(boostLeft)}</b>{s.xpBoostPercent > 0 && boostLeft > 0 && <em>+{s.xpBoostPercent}%</em>}
          <img src={`${import.meta.env.BASE_URL}ui/icons/xp_boost.png`} alt="" draggable={false} />
        </button>
      </div>
      <div className="tile sh-card an-card gold" data-testid="loot-analyser">
        <div className="an-head"><span className="sh-label">Loot Analyser</span><span className="an-clock">{rate(h.perHour(loot, now))}/h</span></div>
        <b className="an-big" data-testid="loot-value">{short(loot)} <em>gp</em></b>
        {grid(h.sortedLoot(unit), "loot-grid", "nada saqueado ainda")}
      </div>
      <div className="tile sh-card an-card" data-testid="supply-analyser">
        <div className="an-head"><span className="sh-label">Supply Analyser</span><span className="an-clock">{rate(h.perHour(supplies, now))}/h</span></div>
        <b className="an-big" data-testid="supply-value">{short(supplies)} <em>gp</em></b>
        {grid(h.sortedSupplies(unit), "supply-grid", "nenhum supply usado ainda")}
      </div>
    </div>
  );
}
