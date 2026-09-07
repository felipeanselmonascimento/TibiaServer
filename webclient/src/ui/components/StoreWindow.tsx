import { useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Direction } from "@/core/game/Position";
import { EMPTY_OUTFIT } from "@/core/game/Outfit";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { StoreShow, StoreState, type StoreOffer, type StoreSubOffer } from "@/core/game/Store";
import { ItemIcon } from "./ItemIcon";
import { OutfitPreview } from "./OutfitWindow";

/**
 * Loja (0xFB categorias, 0xFC ofertas/Home, 0xFD historico, 0xFE compra, 0xE0 erro, 0xDF saldo):
 * categorias a esquerda (raiz + filhas), ofertas com imagem (URL do login + 64/nome), item/
 * outfit/montaria desenhados dos assets, estados new/sale, motivo de bloqueio, compra com
 * confirmacao; ofertas que pedem nome (0xE1) abrem um campo.
 */
export function StoreWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const store = session.store;
  const [tab, setTab] = useState<"offers" | "history">("offers");
  const [search, setSearch] = useState("");
  const [confirm, setConfirm] = useState<{ offer: StoreOffer; sub: StoreSubOffer } | null>(null);
  const [purchaseName, setPurchaseName] = useState("");

  const picture = (o: StoreOffer) => {
    if (o.show === StoreShow.Item && o.itemId) { const t = scene.things.get(o.itemId, ThingCategory.Item); if (t) { const it = new Item(t); it.count = o.subOffers[0]?.count || 1; return <ItemIcon item={it} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={48} draggable={false} />; } }
    if (o.show === StoreShow.Outfit && o.outfitId) return <OutfitPreview scene={scene} outfit={{ ...EMPTY_OUTFIT, lookType: o.outfitId, head: o.colors[0], body: o.colors[1], legs: o.colors[2], feet: o.colors[3] }} mounted={false} walking={false} direction={Direction.South} />;
    if (o.show === StoreShow.Mount && o.mountId) return <OutfitPreview scene={scene} outfit={{ ...EMPTY_OUTFIT, lookType: o.mountId }} mounted={false} walking={false} direction={Direction.South} />;
    if (o.show === StoreShow.Hireling) return <OutfitPreview scene={scene} outfit={{ ...EMPTY_OUTFIT, lookType: o.maleOutfitId || o.femaleOutfitId, head: o.colors[0], body: o.colors[1], legs: o.colors[2], feet: o.colors[3] }} mounted={false} walking={false} direction={Direction.South} />;
    return o.icon ? <img src={store.imageUrl(o.icon)} alt="" loading="lazy" /> : null;
  };
  const price = (s: StoreSubOffer) => (
    <span className={`store-price ${s.state === StoreState.Sale ? "sale" : ""}`}>
      {s.state === StoreState.Sale && <s>{s.basePrice}</s>} {s.price} <img className="coin" src={store.coinIconUrl(s.coinType)} alt="coins" />
    </span>
  );
  const buy = (offer: StoreOffer, sub: StoreSubOffer) => { setConfirm({ offer, sub }); };
  const doBuy = () => { if (confirm) session.storeBuy(confirm.sub.id, store.purchaseRequest?.type ?? 0, purchaseName); setConfirm(null); };

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeStore(); }}>
      <section className="panel-box outfit-window store-window" data-testid="store-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Store</span>
          <button type="button" className={tab === "offers" ? "on" : ""} onClick={() => setTab("offers")}>Ofertas</button>
          <button type="button" className={tab === "history" ? "on" : ""} onClick={() => { setTab("history"); session.storeHistory(1); }}>Historico</button>
          <span className="muted" data-testid="store-coins">{store.coins} coins ({store.transferableCoins} transferiveis){store.updating ? " · atualizando..." : ""}</span>
          <form className="store-search" onSubmit={(e) => { e.preventDefault(); if (search.trim()) session.storeSearch(search.trim()); }}>
            <input className="outfit-filter" placeholder="buscar..." value={search} onChange={(e) => setSearch(e.target.value)} />
          </form>
          <span className="spacer" />
          <button type="button" title="Fechar" onClick={() => session.closeStore()}>×</button>
        </header>
        {store.lastError && <div className="store-msg error">{store.lastError.message} <button type="button" onClick={() => { store.lastError = null; session.events.emit("changed"); }}>ok</button></div>}
        {store.purchaseMessage && <div className="store-msg ok">{store.purchaseMessage} <button type="button" onClick={() => { store.purchaseMessage = ""; session.events.emit("changed"); }}>ok</button></div>}
        {tab === "offers" && (
          <div className="store-body">
            <ul className="outfit-list store-categories" data-testid="store-categories">
              <li className={store.page?.name === "Home" ? "selected" : ""} onClick={() => session.storeHome()}>Home</li>
              {store.roots().map((c) => (
                <li key={c.name} className={store.page?.name === c.name ? "selected" : ""} onClick={() => session.storeCategory(c.name)}>
                  {c.icons[0] && <img src={store.imageUrl(c.icons[0])} alt="" />}<span>{c.name}</span>
                  {store.children(c.name).length > 0 && (
                    <ul>{store.children(c.name).map((s) => <li key={s.name} className={store.page?.name === s.name ? "selected" : ""} onClick={(e) => { e.stopPropagation(); session.storeCategory(s.name, c.name); }}>{s.name}</li>)}</ul>
                  )}
                </li>
              ))}
            </ul>
            <div className="store-offers" data-testid="store-offers">
              {store.loading && !store.page && <div className="muted">carregando...</div>}
              {store.page && <div className="store-page-title">{store.page.name}{store.page.tooManyResults ? " (muitos resultados)" : ""}</div>}
              {store.page?.banners.length ? <div className="store-banners">{store.page.banners.map((b, i) => <img key={i} src={store.imageUrl(b.image)} alt="" onClick={() => b.offerId && session.storeOpenOffer(b.offerId)} />)}</div> : null}
              <div className="store-grid">
                {store.page?.offers.map((o, i) => (
                  <div key={`${o.name}-${i}`} className="store-offer" data-testid="store-offer">
                    <div className="store-pic">{picture(o)}</div>
                    <b>{o.name}</b>
                    {o.subOffers.map((s) => (
                      <div key={s.id} className={`store-sub ${s.disabled ? "disabled" : ""}`} title={s.disabled && s.disableReason >= 0 ? store.page!.disableReasons[s.disableReason] : ""}>
                        <span>{s.count > 1 ? `${s.count}x ` : ""}{price(s)}{s.state === StoreState.New ? <em> new</em> : null}</span>
                        <button type="button" disabled={s.disabled} onClick={() => buy(o, s)}>comprar</button>
                      </div>
                    ))}
                  </div>
                ))}
                {store.page && store.page.offers.length === 0 && <div className="muted">nenhuma oferta</div>}
              </div>
            </div>
          </div>
        )}
        {tab === "history" && (
          <div className="store-body single">
            {!store.history && <div className="muted">carregando...</div>}
            {store.history && (
              <table className="market-offers"><thead><tr><th>Data</th><th>Produto</th><th>Coins</th><th>Tipo</th></tr></thead><tbody>
                {store.history.entries.map((e, i) => <tr key={i}><td>{new Date(e.time * 1000).toLocaleString()}</td><td>{e.description}</td><td className={e.amount < 0 ? "neg" : "pos"}>{e.amount}</td><td>{["compra", "presente", "reembolso"][e.mode] ?? e.mode}</td></tr>)}
                {store.history.entries.length === 0 && <tr><td colSpan={4} className="muted">sem transacoes</td></tr>}
              </tbody></table>
            )}
            {store.history && store.history.pages > 1 && <div className="store-pages">{Array.from({ length: store.history.pages }, (_, p) => <button key={p} type="button" className={store.history!.page === p ? "on" : ""} onClick={() => session.storeHistory(p + 1)}>{p + 1}</button>)}</div>}
          </div>
        )}
        {confirm && (
          <div className="store-confirm" data-testid="store-confirm">
            <div>Comprar <b>{confirm.sub.count > 1 ? `${confirm.sub.count}x ` : ""}{confirm.offer.name}</b> por {confirm.sub.price} coins?</div>
            {store.purchaseRequest && store.purchaseRequest.offerId === confirm.sub.id && <input className="outfit-filter" placeholder="nome" value={purchaseName} onChange={(e) => setPurchaseName(e.target.value)} />}
            <div><button type="button" className="btn-ok" onClick={doBuy}>Confirmar</button> <button type="button" onClick={() => setConfirm(null)}>Cancelar</button></div>
          </div>
        )}
        <footer className="outfit-footer"><button type="button" onClick={() => session.closeStore()}>Fechar</button></footer>
      </section>
    </div>
  );
}
