import { useMemo, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { ItemIcon } from "./ItemIcon";
import type { DailyRewardDay } from "@/core/game/DailyReward";
import "./DailyRewardWindow.css";

/**
 * Reward Wall: os 7 dias da streak, o dia de hoje e a coleta.
 *
 * Abre de dois jeitos, os dois pelo mesmo 0xE2: tocando numa reward shrine no mapa
 * (a action do servidor manda a parede sem ninguem pedir) ou pelo botao do painel.
 * O dia de hoje e' `dayStreakDay` (0-based) na coluna free ou premium — quem decide
 * a coluna e' o premium do jogador, como no mod game_dailyreward do client.
 */
export function DailyRewardWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const dr = session.dailyReward;
  const wall = dr.wall;
  const premium = session.player.premium;
  const today = dr.day(premium);
  const [picked, setPicked] = useState<Record<number, number>>({});

  const limit = today?.redeemMode === 1 ? today.itemsToSelect : 0;
  const totalPicked = useMemo(() => Object.values(picked).reduce((a, b) => a + b, 0), [picked]);
  if (!wall) return null;

  const icon = (id: number, size = 28) => {
    const t = scene.things.get(id, ThingCategory.Item);
    return t ? <ItemIcon item={new Item(t)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={size} draggable={false} /> : null;
  };

  const dayLabel = (d: DailyRewardDay | null): string => {
    if (!d) return "—";
    if (d.redeemMode === 1) return `escolher ${d.itemsToSelect}`;
    const parts = d.bundleItems.map((b) => (b.bundleType === 3 ? `XP boost ${b.itemId} min` : `${b.count}x ${b.name}`));
    return parts.join(" · ") || "—";
  };

  const pick = (itemId: number, delta: number) => {
    setPicked((p) => {
      const cur = p[itemId] ?? 0;
      const next = Math.max(0, cur + delta);
      const rest = totalPicked - cur;
      if (rest + next > limit) return p;
      const out = { ...p, [itemId]: next };
      if (next === 0) delete out[itemId];
      return out;
    });
  };

  const collect = () => {
    const items = Object.entries(picked).map(([id, count]) => ({ itemId: Number(id), count }));
    session.collectDailyReward(items);
    setPicked({});
  };

  const canCollect = !dr.claimed && !!today && (today.redeemMode !== 1 || totalPicked === limit);

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeRewardWall(); }}>
      <section className="panel-box daily-reward" data-testid="dailyreward-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Recompensa diaria</span>
          <span className="muted" data-testid="dr-streak">streak {wall.dayStreakDay + 1}/{dr.data?.days ?? 7} · nivel {wall.dayStreakLevel}{wall.tokens > 0 ? ` · ${wall.tokens} tokens` : ""}</span>
          <span className="spacer" />
          <button type="button" title="Fechar" onClick={() => session.closeRewardWall()}>×</button>
        </header>

        <ol className="dr-days" data-testid="dr-days">
          {(dr.data?.freeRewards ?? []).map((_, i) => {
            const d = dr.day(premium, i);
            const state = i < wall.dayStreakDay ? "done" : i === wall.dayStreakDay ? "today" : "next";
            return (
              <li key={i} className={`dr-day ${state}`}>
                <b>Dia {i + 1}</b>
                <span className="dr-icons">
                  {d?.redeemMode === 2 && d.bundleItems.map((b, k) => <span key={k}>{b.bundleType === 1 ? icon(b.itemId, 22) : <em>{b.bundleType === 2 ? "prey" : "xp"}</em>}</span>)}
                  {d?.redeemMode === 1 && <em>escolha</em>}
                </span>
                <small className="muted">{dayLabel(d)}</small>
              </li>
            );
          })}
        </ol>

        <div className="dr-today" data-testid="dr-today">
          {dr.claimed && <p className="warn" data-testid="dr-taken">{wall.errorMessage || "Voce ja' coletou a recompensa de hoje."}</p>}
          {!dr.claimed && today?.redeemMode === 1 && (
            <>
              <p>Escolha {limit} {limit === 1 ? "item" : "itens"} ({totalPicked}/{limit}):</p>
              <ul className="dr-pick" data-testid="dr-pick">
                {today.selectableItems.map((it) => (
                  <li key={it.itemId}>
                    {icon(it.itemId, 24)}
                    <span className="dr-name">{it.name}</span>
                    <span className="muted">{(it.weight / 100).toFixed(2)} oz</span>
                    <button type="button" onClick={() => pick(it.itemId, -1)} disabled={!picked[it.itemId]}>−</button>
                    <b data-testid={`dr-count-${it.itemId}`}>{picked[it.itemId] ?? 0}</b>
                    <button type="button" onClick={() => pick(it.itemId, 1)} disabled={totalPicked >= limit}>+</button>
                  </li>
                ))}
              </ul>
            </>
          )}
          {!dr.claimed && today?.redeemMode === 2 && (
            <ul className="dr-bundle" data-testid="dr-bundle">
              {today.bundleItems.map((b, k) => (
                <li key={k}>{b.bundleType === 1 && icon(b.itemId, 24)}<span className="dr-name">{b.bundleType === 3 ? `XP Boost (${b.itemId} min)` : `${b.count}x ${b.name}`}</span></li>
              ))}
            </ul>
          )}
          {!dr.claimed && !today && <p className="muted">O servidor ainda nao mandou a tabela dos dias.</p>}
          <div className="dr-actions">
            <button type="button" className="primary" data-testid="dr-collect" disabled={!canCollect} onClick={collect}>Coletar</button>
            <button type="button" data-testid="dr-history" onClick={() => session.requestRewardHistory()}>Historico</button>
          </div>
        </div>

        {dr.data && dr.data.bonuses.length > 0 && (
          <div className="dr-bonuses">
            <b>Bonus da area de descanso</b>
            <ul className="plain">{dr.data.bonuses.map((b) => <li key={b.id} className={b.id <= wall.dayStreakDay + 1 ? "on" : "muted"}>{b.name}</li>)}</ul>
          </div>
        )}

        {dr.historyRequested && (
          <div className="dr-history" data-testid="dr-history-list">
            <b>Historico</b>
            <ul className="plain">
              {dr.history.map((h, i) => <li key={i}><span className="muted">{new Date(h.timestamp * 1000).toLocaleString()}</span> {h.description}</li>)}
              {dr.history.length === 0 && <li className="muted">nada ainda</li>}
            </ul>
          </div>
        )}
      </section>
    </div>
  );
}
