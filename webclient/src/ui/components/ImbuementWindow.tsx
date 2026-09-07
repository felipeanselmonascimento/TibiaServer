import { useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { IMBUEMENT_TIER_NAMES, ImbuementAction, formatDuration, type ImbuementInfo } from "@/core/game/Imbuement";
import { ItemIcon } from "./ItemIcon";

/**
 * Imbuement (0xEB): acao 0 = escolher um item do inventario/mochilas (0xB2 pick); acao 1 =
 * item com slots (ativos com duracao/remover) e a lista de imbuements por tier com custo e
 * materiais (verde quando o jogador tem); acao 2 = catalogo de pergaminhos. Aplicar = 0xD5
 * (slot + id), remover = 0xD6 (slot), fechar = 0xD7.
 */
export function ImbuementWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const imb = session.imbuing;
  const d = imb.data;
  const [tier, setTier] = useState(0);
  const [slot, setSlot] = useState(0);
  if (!d) return null;
  const icon = (id: number, count = 1, size = 24) => { const t = scene.things.get(id, ThingCategory.Item); if (!t) return null; const it = new Item(t); it.count = count; return <ItemIcon item={it} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={size} draggable={false} />; };
  const name = (id: number) => scene.things.get(id, ThingCategory.Item)?.name ?? `#${id}`;
  const candidates: Item[] = [];
  for (const it of session.player.inventory) if (it) candidates.push(it);
  for (const c of session.containers.values()) for (const it of c.items) candidates.push(it);

  const imbuementRow = (i: ImbuementInfo, onApply: () => void) => {
    const ok = imb.hasSources(i);
    return (
      <li key={i.id} className={ok ? "ok" : ""} title={i.description}>
        <div className="imb-head"><b>{i.name}</b> <span className="muted">{formatDuration(i.duration)} · {i.cost} gp</span></div>
        <div className="imb-sources">{i.sources.map((s) => <span key={s.itemId} className={(d.needed.get(s.itemId) ?? 0) >= s.count ? "have" : "miss"}>{icon(s.itemId, s.count, 20)} {s.count}x {s.name} ({d.needed.get(s.itemId) ?? 0})</span>)}</div>
        <button type="button" disabled={!ok} onClick={onApply}>{d.action === ImbuementAction.Scroll ? "criar pergaminho" : `aplicar no slot ${slot + 1}`}</button>
      </li>
    );
  };

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeImbuing(); }}>
      <section className="panel-box outfit-window imb-window" data-testid="imbuement-window" data-action={d.action} onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Imbuing</span>
          {d.action === ImbuementAction.PickItem && <span className="muted">{icon(d.itemId, 1, 20)} {name(d.itemId)}{d.tier ? ` T${d.tier}` : ""}</span>}
          {d.hasEmptyScrolls && d.action !== ImbuementAction.Scroll && <button type="button" onClick={() => session.imbuingScroll()}>pergaminhos</button>}
          <span className="spacer" />
          <button type="button" title="Fechar" onClick={() => session.closeImbuing()}>×</button>
        </header>
        {imb.message && <div className="store-msg ok">{imb.message}</div>}
        {d.action === ImbuementAction.Open && (
          <div className="imb-pick">
            <div className="muted">Escolha o item para imbuir (inventario e mochilas abertas):</div>
            <div className="imb-candidates" data-testid="imb-candidates">
              {candidates.map((it, i) => <button key={i} type="button" title={it.type.name} onClick={() => session.imbuingPick(it)}>{icon(it.id, it.count, 32)}</button>)}
              {candidates.length === 0 && <span className="muted">nada no inventario</span>}
            </div>
          </div>
        )}
        {d.action === ImbuementAction.PickItem && (
          <div className="imb-body">
            <div className="imb-slots" data-testid="imb-slots">
              {d.slots.map((s, i) => (
                <div key={i} className={`imb-slot ${slot === i ? "on" : ""} ${s ? "active" : ""}`} onClick={() => setSlot(i)}>
                  <b>Slot {i + 1}</b>
                  {s ? <><div>{s.imbuement.name}</div><div className="muted">{formatDuration(s.duration)} restantes</div><button type="button" onClick={(e) => { e.stopPropagation(); session.imbuingClear(i); }}>remover ({s.removeCost} gp)</button></> : <div className="muted">livre</div>}
                </div>
              ))}
            </div>
            <div className="imb-tabs outfit-tabs">{IMBUEMENT_TIER_NAMES.map((t, i) => <button key={t} type="button" className={tier === i ? "on" : ""} onClick={() => setTier(i)}>{t}</button>)}</div>
            <ul className="imb-list" data-testid="imb-list">
              {d.imbuements.filter((i) => i.tier === tier).map((i) => imbuementRow(i, () => session.imbuingApply(slot, i.id)))}
            </ul>
          </div>
        )}
        {d.action === ImbuementAction.Scroll && (
          <div className="imb-body">
            <div className="muted">Pergaminhos de imbuement {d.freeSlots ? "" : "(sem pergaminho em branco)"}</div>
            <div className="imb-tabs outfit-tabs">{IMBUEMENT_TIER_NAMES.map((t, i) => <button key={t} type="button" className={tier === i ? "on" : ""} onClick={() => setTier(i)}>{t}</button>)}</div>
            <ul className="imb-list" data-testid="imb-list">
              {d.imbuements.filter((i) => i.tier === tier).map((i) => imbuementRow(i, () => session.imbuingApply(0, i.id)))}
            </ul>
          </div>
        )}
        <footer className="outfit-footer"><button type="button" onClick={() => session.closeImbuing()}>Fechar</button></footer>
      </section>
    </div>
  );
}
