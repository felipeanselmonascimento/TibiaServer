import { useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { ItemIcon } from "./ItemIcon";

/** Janela de loja de NPC (0x7A/0x7B): abas comprar/vender, quantidade, preco total. */
export function NpcTradeWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const trade = session.npcTrade;
  const [tab, setTab] = useState<"buy" | "sell">("buy");
  const [selected, setSelected] = useState<number | null>(null);
  const [amount, setAmount] = useState(1);
  if (!trade) return null;
  const items = trade.items.filter((it) => (tab === "buy" ? it.buyPrice > 0 : it.sellPrice > 0 && (trade.goods.get(it.itemId) ?? 0) > 0));
  const sel = items.find((it) => it.itemId === selected) ?? null;
  const unit = sel ? (tab === "buy" ? sel.buyPrice : sel.sellPrice) : 0;
  const max = sel ? (tab === "buy" ? 100 : Math.min(100, trade.goods.get(sel.itemId) ?? 0)) : 1;
  const icon = (id: number, count: number) => {
    const type = scene.things.get(id, ThingCategory.Item);
    if (!type) return null;
    const item = new Item(type);
    item.count = count;
    return <ItemIcon item={item} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={24} draggable={false} />;
  };
  return (
    <section className="panel-box npc-trade" data-testid="npc-trade">
      <header>
        <span>{trade.npcName || "Loja"}</span>
        <span className="spacer" />
        <button type="button" className={tab === "buy" ? "on" : ""} onClick={() => { setTab("buy"); setSelected(null); }}>Comprar</button>
        <button type="button" className={tab === "sell" ? "on" : ""} onClick={() => { setTab("sell"); setSelected(null); }}>Vender</button>
        <button type="button" title="Fechar" onClick={() => session.closeNpcTrade()}>×</button>
      </header>
      <ul className="trade-list">
        {items.map((it) => (
          <li key={`${it.itemId}-${it.count}`} className={selected === it.itemId ? "selected" : ""} onClick={() => { setSelected(it.itemId); setAmount(1); }}>
            {icon(it.itemId, it.count)}
            <span className="trade-name">{it.name}</span>
            <span className="trade-price">{tab === "buy" ? it.buyPrice : it.sellPrice} {trade.currencyName || "gp"}</span>
            {tab === "sell" && <span className="muted">x{trade.goods.get(it.itemId) ?? 0}</span>}
          </li>
        ))}
        {items.length === 0 && <li className="muted">nada para {tab === "buy" ? "comprar" : "vender"}</li>}
      </ul>
      {sel && (
        <div className="trade-actions">
          <input type="range" min={1} max={Math.max(1, max)} value={amount} onChange={(e) => setAmount(Number(e.target.value))} />
          <span>{amount} x {unit} = <b>{amount * unit}</b> {trade.currencyName || "gp"}</span>
          <button type="button" onClick={() => (tab === "buy" ? session.buyItem(sel.itemId, sel.count, amount) : session.sellItem(sel.itemId, sel.count, amount))}>
            {tab === "buy" ? "Comprar" : "Vender"}
          </button>
        </div>
      )}
    </section>
  );
}
