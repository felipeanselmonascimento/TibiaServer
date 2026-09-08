import { useMemo, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { ThingCategory, type ThingType } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { ResourceType } from "@/core/game/LocalPlayer";
import { MARKET_CATEGORY_NAMES, MarketAction, OFFER_STATE_NAMES, type MarketOffer } from "@/core/game/Market";
import { ItemIcon } from "./ItemIcon";
import { SimpleSelect } from "./ui/select";

type Tab = "browse" | "own" | "history";
const gp = (v: bigint | number) => `${v.toLocaleString("en-US")} gp`;
const when = (ts: number) => new Date(ts * 1000).toLocaleDateString();

/**
 * Market (0xF6/0xF9/0xF8 -> 0xF5/0xF6/0xF7/0xF8): categorias e itens vem do appearances
 * (flag mk + nome); escolher um item pede as ofertas (e o Canary manda a ficha junto);
 * criar/aceitar/cancelar oferta; abas de ofertas proprias e historico.
 */
export function MarketWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const market = session.market;
  const [tab, setTab] = useState<Tab>("browse");
  const [category, setCategory] = useState(1);
  const [filter, setFilter] = useState("");
  const [selected, setSelected] = useState<{ id: number; tier: number } | null>(null);
  const [offerType, setOfferType] = useState<number>(MarketAction.Sell);
  const [amount, setAmount] = useState(1);
  const [price, setPrice] = useState(1);
  const [anonymous, setAnonymous] = useState(false);
  const [acceptAmount, setAcceptAmount] = useState<Record<string, number>>({});

  const items = useMemo(() => {
    const q = filter.trim().toLowerCase();
    const out: ThingType[] = [];
    for (const t of scene.things.all(ThingCategory.Item)) {
      if (q ? !t.name.toLowerCase().includes(q) : t.flags.mk !== category) continue;
      if (t.flags.mk === undefined) continue;
      out.push(t);
    }
    return out.sort((a, b) => a.name.localeCompare(b.name)).slice(0, 400);
  }, [scene, category, filter]);

  const icon = (id: number, size = 20) => { const t = scene.things.get(id, ThingCategory.Item); return t ? <ItemIcon item={new Item(t)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={size} draggable={false} /> : null; };
  const pick = (id: number, tier = 0) => { setSelected({ id, tier }); session.marketBrowseItem(id, tier); };
  const gold = (session.player.resources.get(ResourceType.BankBalance) ?? 0) + (session.player.resources.get(ResourceType.GoldEquipped) ?? 0);
  const selType = selected ? scene.things.get(selected.id, ThingCategory.Item) : undefined;
  const inDepot = selected ? market.depotCount(selected.id, selected.tier) : 0;
  const key = (o: MarketOffer) => `${o.timestamp}-${o.counter}`;

  const offerRows = (list: MarketOffer[], mine: boolean, history = false) => (
    <table className="market-offers">
      <thead><tr><th>{mine || history ? "Item" : "Jogador"}</th><th>Qtd</th><th>Preco</th><th>{history ? "Estado" : mine ? "Data" : ""}</th><th /></tr></thead>
      <tbody>
        {list.map((o) => (
          <tr key={key(o)}>
            <td>{mine || history ? <span className="market-item">{icon(o.itemId)} {scene.things.get(o.itemId, ThingCategory.Item)?.name ?? o.itemId}{o.tier ? ` T${o.tier}` : ""}</span> : (o.playerName || "anonimo")}</td>
            <td>{o.amount}</td><td>{gp(o.price)}</td>
            <td>{history ? OFFER_STATE_NAMES[o.state] ?? o.state : mine ? when(o.timestamp) : ""}</td>
            <td>
              {!mine && !history && <span className="market-accept"><input type="number" min={1} max={o.amount} value={acceptAmount[key(o)] ?? 1} onChange={(e) => setAcceptAmount({ ...acceptAmount, [key(o)]: Number(e.target.value) })} /><button type="button" onClick={() => session.marketAcceptOffer(o.timestamp, o.counter, acceptAmount[key(o)] ?? 1)}>{o.action === MarketAction.Buy ? "Vender" : "Comprar"}</button></span>}
              {mine && <button type="button" onClick={() => session.marketCancelOffer(o.timestamp, o.counter)}>cancelar</button>}
            </td>
          </tr>
        ))}
        {list.length === 0 && <tr><td colSpan={5} className="muted">nenhuma</td></tr>}
      </tbody>
    </table>
  );

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.leaveMarket(); }}>
      <section className="panel-box outfit-window market-window" data-testid="market-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Market</span>
          <button type="button" className={tab === "browse" ? "on" : ""} onClick={() => setTab("browse")}>Ofertas</button>
          <button type="button" className={tab === "own" ? "on" : ""} onClick={() => { setTab("own"); session.marketBrowseOwn(); }}>Minhas ({market.offersCount})</button>
          <button type="button" className={tab === "history" ? "on" : ""} onClick={() => { setTab("history"); session.marketBrowseHistory(); }}>Historico</button>
          <span className="muted">saldo {gp(gold)} · depot {market.depotItems.length} itens</span>
          <span className="spacer" />
          <button type="button" title="Fechar" onClick={() => session.leaveMarket()}>×</button>
        </header>
        {tab === "browse" && (
          <div className="market-body">
            <div className="market-left">
              <SimpleSelect value={category} className="market-category" onChange={(id) => { setCategory(id); setFilter(""); }} options={Object.entries(MARKET_CATEGORY_NAMES).map(([id, name]) => ({ value: Number(id), label: name }))} />
              <input className="outfit-filter" placeholder="buscar item..." value={filter} onChange={(e) => setFilter(e.target.value)} />
              <ul className="outfit-list market-items" data-testid="market-items">
                {items.map((t) => <li key={t.id} className={selected?.id === t.id ? "selected" : ""} onClick={() => pick(t.id)}>{icon(t.id)}<span>{t.name}</span>{market.depotCount(t.id) > 0 && <span className="muted">x{market.depotCount(t.id)}</span>}</li>)}
                {items.length === 0 && <li className="muted">nada aqui</li>}
              </ul>
            </div>
            <div className="market-center" data-testid="market-center">
              {!selected && <div className="muted">escolha um item</div>}
              {selected && (
                <>
                  <div className="market-title">{icon(selected.id, 32)} <b>{selType?.name ?? selected.id}</b>{inDepot > 0 && <span className="muted"> · {inDepot} no depot</span>}</div>
                  {market.detail && market.detail.itemId === selected.id && (
                    <div className="market-detail">
                      {market.detail.descriptions.map(([k, v]) => <span key={k}><b>{k}:</b> {v}</span>)}
                      {market.detail.sellStats.length > 0 && <span><b>Vendas:</b> {market.detail.sellStats.map((s) => `${s.transactions}x ${gp(s.lowest)}–${gp(s.highest)}`).join("; ")}</span>}
                      {market.detail.buyStats.length > 0 && <span><b>Compras:</b> {market.detail.buyStats.map((s) => `${s.transactions}x ${gp(s.lowest)}–${gp(s.highest)}`).join("; ")}</span>}
                    </div>
                  )}
                  <b>Ofertas de venda</b>{offerRows(market.sellOffers, false)}
                  <b>Ofertas de compra</b>{offerRows(market.buyOffers, false)}
                </>
              )}
            </div>
            <div className="market-right">
              <b>Criar oferta</b>
              <label><input type="radio" checked={offerType === MarketAction.Sell} onChange={() => setOfferType(MarketAction.Sell)} /> vender</label>
              <label><input type="radio" checked={offerType === MarketAction.Buy} onChange={() => setOfferType(MarketAction.Buy)} /> comprar</label>
              <label>quantidade <input type="number" min={1} max={offerType === MarketAction.Sell ? Math.max(1, inDepot) : 64000} value={amount} onChange={(e) => setAmount(Number(e.target.value))} /></label>
              <label>preco unitario <input type="number" min={1} value={price} onChange={(e) => setPrice(Number(e.target.value))} /></label>
              <label><input type="checkbox" checked={anonymous} onChange={(e) => setAnonymous(e.target.checked)} /> anonimo</label>
              <div className="muted">total {gp(amount * price)} + taxa</div>
              <button type="button" className="btn-ok" disabled={!selected || amount < 1 || price < 1 || (offerType === MarketAction.Sell && inDepot < amount)} onClick={() => selected && session.marketCreateOffer(offerType, selected.id, selected.tier, amount, BigInt(price), anonymous)}>Criar</button>
            </div>
          </div>
        )}
        {tab === "own" && <div className="market-body single">{offerRows(market.ownOffers, true)}</div>}
        {tab === "history" && <div className="market-body single">{offerRows(market.history, false, true)}</div>}
        <footer className="outfit-footer"><button type="button" onClick={() => session.leaveMarket()}>Fechar</button></footer>
      </section>
    </div>
  );
}
