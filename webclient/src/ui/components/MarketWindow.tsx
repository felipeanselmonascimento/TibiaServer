import { useMemo, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { ThingCategory, type ThingType } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { ResourceType } from "@/core/game/LocalPlayer";
import { MARKET_CATEGORY_NAMES, MarketAction, OFFER_STATE_NAMES, type MarketOffer } from "@/core/game/Market";
import { ItemIcon } from "./ItemIcon";
import { SimpleSelect } from "./ui/select";
import "./MarketWindow.css";

type Tab = "browse" | "own" | "history";
const gp = (v: bigint | number) => `${v.toLocaleString("en-US")} gp`;
const when = (ts: number) => new Date(ts * 1000).toLocaleDateString();

/**
 * Taxa do market, igual ao `Game::playerCreateMarketOffer`: 2% do total, nunca menos
 * que 20 gp nem mais que 1kk. Mostrar isso na hora evita a oferta ser recusada por
 * saldo depois de tudo preenchido.
 */
function marketFee(total: number): number {
  const raw = Math.floor(total * 0.02);
  return raw < 20 ? 20 : Math.min(raw, 1_000_000);
}

/**
 * Market (0xF6/0xF9/0xF8 -> 0xF5/0xF6/0xF7/0xF8): categorias e itens vem do appearances
 * (flag mk + nome); escolher um item pede as ofertas (e o Canary manda a ficha junto);
 * criar/aceitar/cancelar oferta; abas de ofertas proprias e historico.
 *
 * Tres colunas: escolher o item, as ofertas dele, criar oferta.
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

  const icon = (id: number, size = 22) => { const t = scene.things.get(id, ThingCategory.Item); return t ? <ItemIcon item={new Item(t)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={size} draggable={false} /> : null; };
  const pick = (id: number, tier = 0) => { setSelected({ id, tier }); setAmount(1); session.marketBrowseItem(id, tier); };
  const gold = (session.player.resources.get(ResourceType.BankBalance) ?? 0) + (session.player.resources.get(ResourceType.GoldEquipped) ?? 0);
  const selType = selected ? scene.things.get(selected.id, ThingCategory.Item) : undefined;
  const inDepot = selected ? market.depotCount(selected.id, selected.tier) : 0;
  const key = (o: MarketOffer) => `${o.timestamp}-${o.counter}`;

  // o servidor recusa acima disso (checkCanInitCreateMarketOffer)
  const maxAmount = selType?.isStackable ? 64000 : 2000;
  const cap = offerType === MarketAction.Sell ? Math.max(1, Math.min(inDepot, maxAmount)) : maxAmount;
  const total = amount * price;
  const fee = marketFee(total);
  const selling = offerType === MarketAction.Sell;
  const custo = selling ? fee : total + fee;
  const motivo = !selected ? "escolha um item na lista"
    : selling && inDepot < 1 ? "voce nao tem esse item no depot"
      : selling && amount > inDepot ? `so' ha' ${inDepot} no depot`
        : custo > gold ? "saldo insuficiente para a taxa"
          : amount < 1 || price < 1 ? "quantidade e preco tem que ser 1 ou mais"
            : "";

  const melhorVenda = market.sellOffers.length > 0 ? market.sellOffers.reduce((a, b) => (b.price < a.price ? b : a)).price : null;
  const melhorCompra = market.buyOffers.length > 0 ? market.buyOffers.reduce((a, b) => (b.price > a.price ? b : a)).price : null;

  const offerRows = (list: MarketOffer[], mine: boolean, history = false) => (
    <table className="market-offers">
      <thead>
        <tr>
          <th>{mine || history ? "Item" : "Jogador"}</th>
          <th className="num">Qtd</th>
          <th className="num">Preco</th>
          {/* a coluna de data/estado so' existe nas abas proprias: no browse ela ficava
              vazia empurrando o preco para longe do botao */}
          {(mine || history) && <th>{history ? "Estado" : "Data"}</th>}
          <th className="acao" />
        </tr>
      </thead>
      <tbody>
        {list.map((o) => (
          <tr key={key(o)}>
            <td>{mine || history ? <span className="market-item">{icon(o.itemId, 20)} {scene.things.get(o.itemId, ThingCategory.Item)?.name ?? o.itemId}{o.tier ? ` T${o.tier}` : ""}</span> : (o.playerName || "anonimo")}</td>
            <td className="num">{o.amount}</td>
            {/* clicar no preco joga ele no formulario: e' o gesto de "cobrir a oferta" */}
            <td className={`num preco${mine || history ? "" : " clicavel"}`} title={mine || history ? undefined : "usar este preco"} onClick={() => { if (!mine && !history) setPrice(Number(o.price)); }}>{gp(o.price)}</td>
            {(mine || history) && <td className={history ? `estado e-${o.state}` : ""}>{history ? OFFER_STATE_NAMES[o.state] ?? o.state : when(o.timestamp)}</td>}
            <td className="acao">
              {!mine && !history && (
                <span className="market-accept">
                  <input type="number" min={1} max={o.amount} value={acceptAmount[key(o)] ?? 1} onChange={(e) => setAcceptAmount({ ...acceptAmount, [key(o)]: Number(e.target.value) })} />
                  <button type="button" onClick={() => session.marketAcceptOffer(o.timestamp, o.counter, acceptAmount[key(o)] ?? 1)}>{o.action === MarketAction.Buy ? "Vender" : "Comprar"}</button>
                </span>
              )}
              {mine && <button type="button" onClick={() => session.marketCancelOffer(o.timestamp, o.counter)}>cancelar</button>}
            </td>
          </tr>
        ))}
        {list.length === 0 && <tr><td colSpan={mine || history ? 5 : 4} className="vazio">nenhuma oferta</td></tr>}
      </tbody>
    </table>
  );

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.leaveMarket(); }}>
      <section className="panel-box outfit-window market-window" data-testid="market-window" onMouseDown={(e) => e.stopPropagation()}>
        <div className="market-head">
          <span className="mk-title">Market</span>
          <div className="market-tabs">
            <button type="button" className={tab === "browse" ? "on" : ""} onClick={() => setTab("browse")}>Ofertas</button>
            <button type="button" className={tab === "own" ? "on" : ""} onClick={() => { setTab("own"); session.marketBrowseOwn(); }}>Minhas ({market.offersCount})</button>
            <button type="button" className={tab === "history" ? "on" : ""} onClick={() => { setTab("history"); session.marketBrowseHistory(); }}>Historico</button>
          </div>
          <div className="market-chips">
            <span className="mk-chip gold" data-testid="market-balance">saldo <b>{gold.toLocaleString("en-US")}</b> gp</span>
            <span className="mk-chip">depot <b>{market.depotItems.length}</b> itens</span>
            <button type="button" className="mk-close" title="Fechar" onClick={() => session.leaveMarket()}>×</button>
          </div>
        </div>

        {tab === "browse" && (
          <div className="market-body">
            <div className="mk-col market-left">
              <h4>Item<span className="count">{items.length}{items.length === 400 ? "+" : ""}</span></h4>
              <div className="mk-find">
                <SimpleSelect value={category} className="market-category" onChange={(id) => { setCategory(id); setFilter(""); }} options={Object.entries(MARKET_CATEGORY_NAMES).map(([id, name]) => ({ value: Number(id), label: name }))} />
                <input className="mk-search" placeholder="buscar em todas as categorias..." value={filter} onChange={(e) => setFilter(e.target.value)} />
              </div>
              <ul className="market-items" data-testid="market-items">
                {items.map((t) => (
                  <li key={t.id} className={selected?.id === t.id ? "selected" : ""} onClick={() => pick(t.id)}>
                    {icon(t.id)}
                    <span className="nome">{t.name}</span>
                    {market.depotCount(t.id) > 0 && <span className="depot">{market.depotCount(t.id)}</span>}
                  </li>
                ))}
                {items.length === 0 && <li className="vazio">nada encontrado</li>}
              </ul>
            </div>

            <div className="mk-col market-center" data-testid="market-center">
              {!selected && (
                <div className="mk-empty">
                  <b>Escolha um item</b>
                  <span>as ofertas de compra e venda dele aparecem aqui</span>
                </div>
              )}
              {selected && (
                <>
                  <div className="market-title">
                    {icon(selected.id, 32)}
                    <span className="nome">{selType?.name ?? selected.id}</span>
                    {selected.tier > 0 && <span className="tier">tier {selected.tier}</span>}
                  </div>
                  <div className="mk-stats">
                    <span className="mk-chip gold">menor venda <b>{melhorVenda !== null ? gp(melhorVenda) : "—"}</b></span>
                    <span className="mk-chip gold">maior compra <b>{melhorCompra !== null ? gp(melhorCompra) : "—"}</b></span>
                    <span className="mk-chip">no seu depot <b>{inDepot}</b></span>
                  </div>
                  {market.detail && market.detail.itemId === selected.id && (
                    <>
                      {market.detail.descriptions.length > 0 && (
                        <div className="market-detail">
                          {market.detail.descriptions.map(([k, v]) => <span key={k} title={`${k}: ${v}`}><b>{k}:</b> {v}</span>)}
                        </div>
                      )}
                      {(market.detail.sellStats.length > 0 || market.detail.buyStats.length > 0) && (
                        <div className="market-detail largo">
                          {market.detail.sellStats.map((s, i) => <span key={`s${i}`}><b>Vendas:</b> {s.transactions}x · {gp(s.lowest)} a {gp(s.highest)}</span>)}
                          {market.detail.buyStats.map((s, i) => <span key={`b${i}`}><b>Compras:</b> {s.transactions}x · {gp(s.lowest)} a {gp(s.highest)}</span>)}
                        </div>
                      )}
                    </>
                  )}
                  <div className="mk-sub">Vendendo ({market.sellOffers.length}) — compre destas</div>
                  {offerRows(market.sellOffers, false)}
                  <div className="mk-sub">Comprando ({market.buyOffers.length}) — venda para estas</div>
                  {offerRows(market.buyOffers, false)}
                </>
              )}
            </div>

            <div className="mk-col market-right">
              <h4>Criar oferta</h4>
              <div className="mk-toggle">
                <button type="button" className={`vender${selling ? " on" : ""}`} onClick={() => setOfferType(MarketAction.Sell)}>vender</button>
                <button type="button" className={`comprar${selling ? "" : " on"}`} onClick={() => setOfferType(MarketAction.Buy)}>comprar</button>
              </div>
              <label className="mk-field">
                <span>quantidade</span>
                <input type="number" min={1} max={cap} value={amount} onChange={(e) => setAmount(Math.max(1, Math.min(cap, Number(e.target.value))))} />
                <span className="dica">{selling ? `${inDepot} no depot` : `ate' ${cap.toLocaleString("en-US")}`}</span>
              </label>
              <label className="mk-field">
                <span>preco unitario</span>
                <input type="number" min={1} value={price} onChange={(e) => setPrice(Math.max(1, Number(e.target.value)))} />
                <span className="dica">clique num preco da lista para copiar</span>
              </label>
              <label className="mk-anon"><input type="checkbox" checked={anonymous} onChange={(e) => setAnonymous(e.target.checked)} /> oferta anonima</label>
              <div className="mk-total">
                <div className="linha"><span>{amount} x {price.toLocaleString("en-US")}</span><b>{total.toLocaleString("en-US")}</b></div>
                <div className="linha"><span>taxa (2%, min 20)</span><b>{fee.toLocaleString("en-US")}</b></div>
                <div className="linha soma"><span>{selling ? "voce paga" : "sai da conta"}</span><b>{custo.toLocaleString("en-US")} gp</b></div>
              </div>
              <button type="button" className="btn-ok" data-testid="market-create" disabled={motivo !== ""} onClick={() => selected && session.marketCreateOffer(offerType, selected.id, selected.tier, amount, BigInt(price), anonymous)}>Criar oferta</button>
              <div className="mk-motivo">{motivo}</div>
            </div>
          </div>
        )}
        {tab === "own" && <div className="market-body single mk-col">{offerRows(market.ownOffers, true)}</div>}
        {tab === "history" && <div className="market-body single mk-col">{offerRows(market.history, false, true)}</div>}
      </section>
    </div>
  );
}
