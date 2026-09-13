import { useEffect, useMemo, useRef, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Direction } from "@/core/game/Position";
import { EMPTY_OUTFIT, type Outfit } from "@/core/game/Outfit";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { InkFit } from "./InkFit";
import { OutfitPainter, OUTFIT_PREVIEW_SIZE } from "@/render/canvas/OutfitPainter";
import { PreviewQueue } from "@/render/canvas/PreviewQueue";
import { StoreShow, StoreState, storeOfferAddons, type StorePage, type StoreOffer, type StoreSubOffer } from "@/core/game/Store";
import { ItemIcon } from "./ItemIcon";
import { OutfitPreview } from "./OutfitWindow";
import "./StoreWindow.css";

/** pose dos bonecos da vitrine: parado, virado para o jogador */
const POSE = { direction: Direction.South, walking: false, mounted: false };
/**
 * Tamanho da TINTA no card, em px — um tile do jogo em 2x. E' o que deixa a fileira
 * pareja: a arte da loja vai de 32 (uma runa) a 128 (montaria de 4x4), e sem
 * normalizar cada card mostra o desenho de um tamanho. Vale para boneco e para item.
 */
const ALVO_ARTE = 64;
/** quantas ofertas sao pintadas ANTES de mostrar a janela (a primeira fileira e meia da grade) */
const WARM_OFFERS = 8;
/**
 * Quanto o PRIMEIRO abrir espera pelas folhas antes de mostrar a janela. Tem que ficar
 * ABAIXO do HUD_WINDOW_TIMEOUT_MS (10 s): passado ele o overlay sai sozinho, e uma janela
 * que ainda nao revelou deixaria o clique na Loja sem resposta nenhuma.
 */
const WARM_TIMEOUT_MS = 8000;
/**
 * Ja' com a loja aberta, TROCAR de categoria espera muito menos. A grade nova entra quase
 * na hora e a arte que faltar aparece sozinha pela fila — esperar o aquecimento inteiro
 * aqui somava ate' 12 s (resposta do servidor + folhas) com a tela parada, e trocar de
 * categoria parecia nao funcionar.
 */
const SWAP_TIMEOUT_MS = 1200;
/** teto absoluto do clique: passado isso a janela abre mesmo sem pagina (ver o efeito) */
const REVEAL_TIMEOUT_MS = 9000;

/** o outfit que representa a oferta na vitrine (null = oferta sem boneco, desenha o PNG) */
function offerOutfit(offer: StoreOffer): Outfit | null {
  const colors = { head: offer.colors[0], body: offer.colors[1], legs: offer.colors[2], feet: offer.colors[3] };
  if (offer.show === StoreShow.Outfit && offer.outfitId) return { ...EMPTY_OUTFIT, ...colors, lookType: offer.outfitId, addons: storeOfferAddons(offer.outfitId) };
  if (offer.show === StoreShow.Mount && offer.mountId) return { ...EMPTY_OUTFIT, lookType: offer.mountId };
  if (offer.show === StoreShow.Hireling && (offer.maleOutfitId || offer.femaleOutfitId)) return { ...EMPTY_OUTFIT, ...colors, lookType: offer.maleOutfitId || offer.femaleOutfitId };
  return null;
}

/**
 * Imagem que simplesmente SOME quando o arquivo nao existe, em vez de deixar o
 * quadradinho de imagem quebrada do navegador (o "?" azul do Safari). O acervo da
 * loja nao tem arte para toda oferta, e uma aba com nome legivel e' melhor do que
 * uma aba com um erro desenhado.
 */
function Art({ src, className, titulo, onClick }: { src: string; className?: string; titulo?: string; onClick?: () => void }) {
  const [ruim, setRuim] = useState(false);
  useEffect(() => setRuim(false), [src]);
  if (!src || ruim) return null;
  return <img src={src} className={className} alt="" title={titulo} loading="lazy" onError={() => setRuim(true)} onClick={onClick} />;
}

/**
 * Desenho da oferta. So' pinta quando o card chega perto da tela (IntersectionObserver)
 * e pinta UM quadro, com o painter compartilhado da janela: 80 ofertas na grade davam 80
 * painters com cache proprio e 80 loops de rAF, o que travava o jogo inteiro.
 */
function OfferPicture({ offer, scene, painter, queue, iconUrl }: { offer: StoreOffer; scene: MapScene; painter: OutfitPainter; queue: PreviewQueue; iconUrl: string }) {
  const box = useRef<HTMLDivElement>(null);
  const [visivel, setVisivel] = useState(false);
  useEffect(() => {
    const el = box.current;
    if (!el || visivel) return;
    if (typeof IntersectionObserver !== "function") { setVisivel(true); return; }
    const obs = new IntersectionObserver((entradas) => { if (entradas.some((e) => e.isIntersecting)) { setVisivel(true); obs.disconnect(); } }, { rootMargin: "200px" });
    obs.observe(el);
    return () => obs.disconnect();
  }, [visivel]);

  let arte = null;
  if (visivel) {
    const outfit = offerOutfit(offer);
    const tipo = offer.show === StoreShow.Item && offer.itemId ? scene.things.get(offer.itemId, ThingCategory.Item) : null;
    if (outfit) {
      // O quadro tem que caber a ARTE: o preview nasceu com 64 e a Frozen Vulpes e'
      // uma montaria de 4x4 tiles (128 px) — tres quartos dela ficavam FORA do quadro,
      // cortados, e era isso o "pedaco faltando" no card.
      const creature = scene.things.get(outfit.lookType, ThingCategory.Creature);
      const lado = Math.max(OUTFIT_PREVIEW_SIZE, (creature?.width ?? 2) * 32, (creature?.height ?? 2) * 32);
      // InkFit: o quadro de 64 do painter fica ancorado embaixo e cada arte ocupa um
      // canto diferente dele — na grade os bonecos saiam desalinhados, um alto, outro
      // baixo, e a montaria de 2 tiles encostava no topo. Aqui a TINTA e' medida e
      // centrada na moldura, e o boneco pequeno cresce 2x (passo inteiro, sem borrar).
      arte = (
        <InkFit className="store-ink" key={`${offer.name}-${outfit.lookType}-${lado}`} zoom={3} alvo={ALVO_ARTE}>
          <OutfitPreview scene={scene} outfit={outfit} mounted={false} walking={false} direction={POSE.direction} scale={1} frame={lado} centered painter={painter} animate={false} queue={queue} />
        </InkFit>
      );
    } else if (tipo) {
      const item = new Item(tipo);
      item.count = offer.subOffers[0]?.count || 1;
      arte = <ItemIcon item={item} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={96} draggable={false} center alvo={ALVO_ARTE} />;
    } else if (iconUrl) {
      arte = <Art src={iconUrl} />;
    } else {
      arte = <span className="vazio">sem imagem</span>;
    }
  }
  return <div className="store-pic" ref={box}>{arte}</div>;
}

/**
 * Loja (0xFB categorias, 0xFC ofertas/Home, 0xFD historico, 0xFE compra, 0xE0 erro, 0xDF saldo).
 *
 * A janela SO' aparece quando a loja esta' pronta: categorias + pagina + as primeiras
 * ofertas pintadas. Enquanto isso quem esta' na tela e' o overlay de "carregando" do HUD
 * (`store.ready` manda no `hudWindowReady`). Trocar de categoria nao esconde a janela: a
 * grade nova entra so' depois de aquecer, com a antiga apagada por tras.
 */
export function StoreWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const store = session.store;
  const [tab, setTab] = useState<"offers" | "history">("offers");
  const [search, setSearch] = useState("");
  const [confirm, setConfirm] = useState<{ offer: StoreOffer; sub: StoreSubOffer } | null>(null);
  const [purchaseName, setPurchaseName] = useState("");
  /** raiz aberta na arvore (null = a que contem a pagina da vez) */
  const [aberta, setAberta] = useState<string | null>(null);
  /** pagina que a vitrine esta' mostrando; troca so' depois de aquecer */
  const [mostrando, setMostrando] = useState<StorePage | null>(null);
  const shelf = useRef<HTMLDivElement>(null);

  const painter = useMemo(() => new OutfitPainter(scene.things, scene.sheets, scene.sheetUrl, scene.auras), [scene]);
  const fila = useMemo(() => new PreviewQueue(painter), [painter]);
  useEffect(() => () => fila.limpa(), [fila]);

  // aquece as primeiras ofertas da pagina nova antes de coloca-la na tela
  const pagina = store.page;
  useEffect(() => {
    if (!pagina || pagina === mostrando) return;
    let pronto = false;
    const revelar = () => {
      if (pronto) return;
      pronto = true;
      setMostrando(pagina);
      shelf.current?.scrollTo({ top: 0 });
      if (!store.ready) session.storeReady();
    };
    const timer = setTimeout(revelar, store.ready ? SWAP_TIMEOUT_MS : WARM_TIMEOUT_MS);
    const cv = document.createElement("canvas");
    cv.width = cv.height = OUTFIT_PREVIEW_SIZE;
    const ctx = cv.getContext("2d");
    const alvos = pagina.offers.slice(0, WARM_OFFERS).map(offerOutfit).filter((o): o is Outfit => o !== null);
    if (!ctx || alvos.length === 0) { revelar(); return () => clearTimeout(timer); }
    // as primeiras ofertas passam pela mesma fila, num canvas de mentira: quando elas
    // terminam, as folhas estao vivas no painter e os cards de verdade nascem pintados
    let feitos = 0;
    const cancela = alvos.map((o) => fila.pinta(ctx, o, POSE, true, OUTFIT_PREVIEW_SIZE, () => {
      feitos++;
      if (!store.ready) session.storeWarming(`${feitos}/${alvos.length} ofertas`);
      if (feitos >= alvos.length) revelar();
    }));
    return () => { clearTimeout(timer); for (const c of cancela) c(); };
  }, [pagina, mostrando, fila, session, store]);

  /**
   * Sem pagina de "Destaques" (pedido do Felipe em 2026-09-12). O servidor responde o
   * 0xFA com as categorias E a Home junto, entao nao da' para simplesmente nao pedir: a
   * Home chega sozinha. O que a gente faz e' pedir a PRIMEIRA categoria de verdade assim
   * que ela aparece — como a vitrine so' troca depois de aquecer, a Home nem chega a ser
   * desenhada. Loja sem categoria nenhuma fica na Home mesmo, para nao ficar vazia.
   */
  const pulouHome = useRef(false);
  useEffect(() => {
    if (!store.open) { pulouHome.current = false; return; }
    if (pulouHome.current || store.page?.name !== "Home") return;
    const primeira = store.roots().flatMap((r) => store.children(r.name))[0];
    if (!primeira) return;
    pulouHome.current = true;
    session.storeCategory(primeira.name);
  }, [store, store.open, store.page, store.categories.length, session]);

  // servidor respondeu erro em vez de pagina: melhor mostrar a janela com o aviso
  useEffect(() => { if (!store.ready && store.lastError) session.storeReady(); }, [store, store.ready, store.lastError, session]);

  /**
   * Valvula do clique morto: o overlay do HUD sai sozinho em HUD_WINDOW_TIMEOUT_MS, e se
   * a janela ainda estivesse escondida o jogador teria clicado em Loja para nada. Passado
   * esse limite a janela aparece do jeito que esta' — vazia, dizendo que esta' carregando.
   */
  useEffect(() => {
    if (store.ready) return;
    const t = setTimeout(() => session.storeReady(), REVEAL_TIMEOUT_MS);
    return () => clearTimeout(t);
  }, [store, store.ready, session]);

  if (!store.ready) return null;

  const raizes = store.roots();
  const daPagina = raizes.find((r) => store.children(r.name).some((c) => c.name === mostrando?.name));
  const raizAberta = aberta ?? daPagina?.name ?? raizes[0]?.name ?? "";
  const trocando = !!pagina && pagina !== mostrando;

  const preco = (s: StoreSubOffer) => (
    <span className="store-price">
      {s.count > 1 && <span className="qtd">{s.count}x</span>}
      {s.state === StoreState.Sale && s.basePrice > s.price && <s>{s.basePrice.toLocaleString("pt-BR")}</s>}
      {s.price === 0 ? <b className="gratis">GRATIS</b> : <>{s.price.toLocaleString("pt-BR")}<Art src={store.coinIconUrl(s.coinType)} /></>}
    </span>
  );

  const doBuy = () => { if (confirm) session.storeBuy(confirm.sub.id, store.purchaseRequest?.type ?? 0, purchaseName); setConfirm(null); setPurchaseName(""); };

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeStore(); }}>
      <section className="panel-box store-window" data-testid="store-window" onMouseDown={(e) => e.stopPropagation()}>
        <div className="store-head">
          <span className="store-title">Store</span>
          <span className="store-coins" data-testid="store-coins">
            <Art src={store.coinIconUrl(1)} />
            {store.coins.toLocaleString("pt-BR")}
            <small>({store.transferableCoins.toLocaleString("pt-BR")} transferiveis)</small>
            {store.updating && <small>atualizando...</small>}
          </span>
          <div className="store-tabs">
            <button type="button" className={tab === "offers" ? "on" : ""} onClick={() => setTab("offers")}>Ofertas</button>
            <button type="button" className={tab === "history" ? "on" : ""} onClick={() => { setTab("history"); session.storeHistory(1); }}>Historico</button>
          </div>
          <span className="store-spacer" />
          <form className="store-search" onSubmit={(e) => { e.preventDefault(); if (search.trim()) { setTab("offers"); session.storeSearch(search.trim()); } }}>
            <input placeholder="buscar oferta..." value={search} onChange={(e) => setSearch(e.target.value)} />
          </form>
          <button type="button" className="store-close" title="Fechar" onClick={() => session.closeStore()}>×</button>
        </div>

        {store.lastError && (
          <div className="store-msg error"><span>{store.lastError.message}</span>
            <button type="button" onClick={() => { store.lastError = null; session.events.emit("changed"); }}>ok</button></div>
        )}
        {store.purchaseMessage && (
          <div className="store-msg ok" data-testid="store-purchase"><span>{store.purchaseMessage}</span>
            <button type="button" onClick={() => { store.purchaseMessage = ""; session.events.emit("changed"); }}>ok</button></div>
        )}

        {tab === "offers" && (
          <div className="store-body">
            <ul className="store-tree" data-testid="store-categories">
              {raizes.map((raiz) => {
                const filhas = store.children(raiz.name);
                const abertaAqui = raizAberta === raiz.name;
                return (
                  <li key={raiz.name} className={`store-root${abertaAqui ? " aberta" : ""}`}>
                    {/* clicar na raiz abre a primeira filha: raiz nao tem pagina propria no
                        servidor, e antes o clique nela simplesmente nao fazia nada */}
                    <button type="button" onClick={() => { setAberta(abertaAqui ? "" : raiz.name); if (!abertaAqui && filhas[0]) session.storeCategory(filhas[0].name); }}>
                      <span className="caret">▶</span>
                      {raiz.icons[0] && <Art src={store.categoryIconUrl(raiz.icons[0])} />}
                      <span className="nome">{raiz.name}</span>
                    </button>
                    {abertaAqui && filhas.length > 0 && (
                      <ul className="store-sub">
                        {filhas.map((c) => (
                          <li key={c.name}>
                            <button type="button" className={mostrando?.name === c.name ? "on" : ""} onClick={() => { setAberta(raiz.name); session.storeCategory(c.name); }}>
                              {c.icons[0] && <Art src={store.categoryIconUrl(c.icons[0])} />}
                              <span className="nome">{c.name}</span>
                            </button>
                          </li>
                        ))}
                      </ul>
                    )}
                  </li>
                );
              })}
            </ul>

            <div className={`store-shelf${trocando ? " trocando" : ""}`} data-testid="store-offers" ref={shelf}>
              {mostrando && (
                <>
                  <div className="store-shelf-head">
                    <h3>{mostrando.name === "Home" ? "Destaques" : mostrando.name}</h3>
                    <small>{mostrando.offers.length} {mostrando.offers.length === 1 ? "oferta" : "ofertas"}{mostrando.tooManyResults ? " (muitos resultados)" : ""}</small>
                  </div>
                  {mostrando.banners.length > 0 && (
                    <div className="store-banners">
                      {mostrando.banners.map((b, i) => <Art key={i} src={store.imageUrl(b.image)} onClick={() => b.offerId && session.storeOpenOffer(b.offerId)} />)}
                    </div>
                  )}
                  <div className="store-grid">
                    {mostrando.offers.map((o, i) => {
                      const primeira = o.subOffers[0];
                      const novo = o.subOffers.some((s) => s.state === StoreState.New);
                      const promo = o.subOffers.some((s) => s.state === StoreState.Sale && s.basePrice > s.price);
                      return (
                        <div key={`${o.name}-${i}`} className={`store-offer${primeira?.disabled ? " off" : ""}`} data-testid="store-offer">
                          {(novo || promo) && <div className="store-flags">{novo && <em className="novo">novo</em>}{promo && <em className="promo">oferta</em>}</div>}
                          <OfferPicture offer={o} scene={scene} painter={painter} queue={fila} iconUrl={store.imageUrl(o.icon)} />
                          <div className="store-name" title={o.name}>{o.name}</div>
                          {o.subOffers.map((s) => (
                            <div key={s.id} className="store-buy" title={s.disabled && s.disableReason >= 0 ? mostrando.disableReasons[s.disableReason] ?? "" : ""}>
                              {preco(s)}
                              <button type="button" disabled={s.disabled} onClick={() => setConfirm({ offer: o, sub: s })}>comprar</button>
                            </div>
                          ))}
                        </div>
                      );
                    })}
                  </div>
                  {mostrando.offers.length === 0 && <div className="store-vazio">nenhuma oferta nesta categoria</div>}
                </>
              )}
              {!mostrando && !trocando && <div className="store-vazio">carregando ofertas...</div>}
              {trocando && <div className="store-warm" data-testid="store-warming">carregando {pagina!.name}...</div>}
            </div>
          </div>
        )}

        {tab === "history" && (
          <div className="store-body single">
            {!store.history && <div className="store-vazio">carregando historico...</div>}
            {store.history && (
              <table className="store-history">
                <thead><tr><th>Data</th><th>Produto</th><th>Coins</th><th>Tipo</th></tr></thead>
                <tbody>
                  {store.history.entries.map((e, i) => (
                    <tr key={i}>
                      <td>{new Date(e.time * 1000).toLocaleString("pt-BR")}</td>
                      <td>{e.description}</td>
                      <td className={e.amount < 0 ? "neg" : "pos"}>{e.amount.toLocaleString("pt-BR")}</td>
                      <td>{["compra", "presente", "reembolso"][e.mode] ?? e.mode}</td>
                    </tr>
                  ))}
                  {store.history.entries.length === 0 && <tr><td colSpan={4} className="store-vazio">sem transacoes</td></tr>}
                </tbody>
              </table>
            )}
            {store.history && store.history.pages > 1 && (
              <div className="store-pages">
                {Array.from({ length: store.history.pages }, (_, p) => (
                  <button key={p} type="button" className={store.history!.page === p ? "on" : ""} onClick={() => session.storeHistory(p + 1)}>{p + 1}</button>
                ))}
              </div>
            )}
          </div>
        )}

        {confirm && (
          <div className="store-confirm" data-testid="store-confirm">
            <div>Comprar <b>{confirm.sub.count > 1 ? `${confirm.sub.count}x ` : ""}{confirm.offer.name}</b>{confirm.sub.price === 0 ? " de graca" : ` por ${confirm.sub.price.toLocaleString("pt-BR")} coins`}?</div>
            {store.purchaseRequest && store.purchaseRequest.offerId === confirm.sub.id && (
              <input placeholder="nome" value={purchaseName} onChange={(e) => setPurchaseName(e.target.value)} />
            )}
            <div className="acoes">
              <button type="button" className="btn-ok" data-testid="store-confirm-ok" onClick={doBuy}>Confirmar</button>
              <button type="button" onClick={() => setConfirm(null)}>Cancelar</button>
            </div>
          </div>
        )}
      </section>
    </div>
  );
}
