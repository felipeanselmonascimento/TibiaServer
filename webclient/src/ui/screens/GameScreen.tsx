import { useCallback, useEffect, useRef, useState, type DragEvent, type MouseEvent as ReactMouseEvent } from "react";
import { useServices } from "../ServicesContext";
import { useSessionStore } from "@/state/sessionStore";
import { useGameSession } from "../hooks/useGameSession";
import { Direction, positionEquals, type DirectionValue, type Position } from "@/core/game/Position";
import type { Item, Thing } from "@/core/game/Thing";
import type { Container } from "@/core/game/Container";
import type { IMapRenderer } from "@/render/IMapRenderer";
import { InventoryPanel } from "../components/InventoryPanel";
import { ContainerPanel } from "../components/ContainerPanel";
import { ChatPanel } from "../components/ChatPanel";
import { ContextMenu, type MenuEntry } from "../components/ContextMenu";
import { StatusPanel } from "../components/StatusPanel";
import { MinimapPanel } from "../components/MinimapPanel";
import { VipPanel } from "../components/VipPanel";
import { HotkeysPanel } from "../components/HotkeysPanel";
import { NpcTradeWindow } from "../components/NpcTradeWindow";
import { OutfitWindow } from "../components/OutfitWindow";
import { QuestLogWindow } from "../components/QuestLogWindow";
import { PreyWindow } from "../components/PreyWindow";
import { BestiaryWindow } from "../components/BestiaryWindow";
import { CharacterWindow } from "../components/CharacterWindow";
import { MarketWindow } from "../components/MarketWindow";
import { StoreWindow } from "../components/StoreWindow";
import { BlessingsWindow } from "../components/BlessingsWindow";
import { ImbuementWindow } from "../components/ImbuementWindow";
import { ForgeWindow } from "../components/ForgeWindow";
import { LoadingOverlay } from "../components/LoadingOverlay";
import { HUD_WINDOW_LABEL } from "@/core/game/HudWindows";
import { BestiaryTrackerPanel } from "../components/BestiaryTrackerPanel";
import { QuestTrackerPanel } from "../components/QuestTrackerPanel";
import { Hotkeys } from "@/core/game/Hotkeys";
import { acceptItemDrag, readItemDrag } from "../dnd";
import { PerfMonitor } from "@/infra/perf/PerfMonitor";
import { HelperWindow } from "../components/HelperWindow";
import { HelperPanel } from "../components/HelperPanel";
import { HuntsPanel } from "../components/HuntsPanel";
import { TouchPad } from "../components/TouchPad";
import { HuntsWindow } from "../components/HuntsWindow";
import { VocationWindow } from "../components/VocationWindow";
import { GiftButton, GiftsWindow } from "../components/Gifts";

const HOTKEYS_SETTING = "hotkeys";
const helperSettingKey = (playerId: number) => `helper.${playerId}`;

const KEY_TO_DIRECTION: Record<string, DirectionValue> = {
  ArrowUp: Direction.North, ArrowRight: Direction.East, ArrowDown: Direction.South, ArrowLeft: Direction.West,
  w: Direction.North, d: Direction.East, s: Direction.South, a: Direction.West,
  Numpad8: Direction.North, Numpad6: Direction.East, Numpad2: Direction.South, Numpad4: Direction.West,
  Numpad9: Direction.NorthEast, Numpad3: Direction.SouthEast, Numpad1: Direction.SouthWest, Numpad7: Direction.NorthWest,
};

interface Menu { x: number; y: number; entries: MenuEntry[] }

/**
 * Tela de jogo: mapa (Pixi) + inventario/containers a direita + chat embaixo.
 * Mouse no mapa: esquerdo em criatura = atacar, esquerdo em tile = andar ate' la',
 * direito = menu (olhar/usar/abrir/atacar/seguir). Teclado: setas/WASD/numpad,
 * Ctrl+seta vira, Enter foca o chat, Esc para de atacar.
 */
export function GameScreen({ onLeave }: { onLeave(): void }) {
  const { createMapRenderer, settings } = useServices();
  const character = useSessionStore((s) => s.selectedCharacter);
  const host = useRef<HTMLDivElement>(null);
  const game = useGameSession();
  const rendererRef = useRef<IMapRenderer | null>(null);
  const [menu, setMenu] = useState<Menu | null>(null);
  const [chatFocus, setChatFocus] = useState(0);
  const [helperOpen, setHelperOpen] = useState(false);
  const [huntsOpen, setHuntsOpen] = useState(false);
  /** celular: qual gaveta esta' aberta (os paineis laterais viram gavetas abaixo de 760 px) */
  const [drawer, setDrawer] = useState<"left" | "right" | null>(null);
  /**
   * tela de entrada: brasao pulsando por cima de tudo ate' (1) estar online, (2) o mapa ter
   * sido desenhado e (3) nenhuma folha de sprite estar em voo — 3 leituras seguidas, para
   * o primeiro frame nao "passar" antes de pedir as folhas. Teto de 30 s por seguranca.
   */
  const [worldReady, setWorldReady] = useState(false);
  useEffect(() => {
    if (game.state !== "online") { setWorldReady(false); return; }
    let ok = 0;
    const started = performance.now();
    const t = setInterval(() => {
      const r = rendererRef.current;
      ok = r?.isReady() ? ok + 1 : 0;
      if (ok >= 3 || performance.now() - started > 30000) { setWorldReady(true); clearInterval(t); }
    }, 100);
    return () => clearInterval(t);
  }, [game.state, game.session]);
  // presentes pendentes: o servidor manda no onLogin, mas reconexao (takeover) nao passa por ele
  const online = game.session?.isOnline ?? false;
  useEffect(() => { if (online) game.session?.requestGifts(); }, [online, game.session]);
  const chatFocused = useRef(false);

  useEffect(() => {
    const renderer = createMapRenderer();
    rendererRef.current = renderer;
    if (import.meta.env.DEV) (window as unknown as { __renderer?: IMapRenderer }).__renderer = renderer;
    let alive = true;
    if (host.current) void renderer.mount(host.current).then(() => { if (!alive) renderer.destroy(); });
    return () => { alive = false; renderer.destroy(); rendererRef.current = null; };
  }, [createMapRenderer]);

  useEffect(() => { rendererRef.current?.setScene(game.scene); }, [game.scene]);

  // monitor de engasgadas (F12: __perf.enable() / __perf.dump() / __perf.disable())
  useEffect(() => {
    const session = game.session;
    const renderer = rendererRef.current;
    if (!session || !renderer) return;
    const perf = new PerfMonitor(session, renderer);
    const w = window as unknown as { __perf?: unknown };
    w.__perf = {
      enable: () => { try { localStorage.setItem(PerfMonitor.STORAGE_KEY, "1"); } catch { /* sem storage */ } perf.start(); },
      disable: () => { try { localStorage.removeItem(PerfMonitor.STORAGE_KEY); } catch { /* sem storage */ } perf.stop(); },
      dump: () => perf.dump(),
      monitor: perf,
    };
    if (PerfMonitor.wanted()) perf.start();
    return () => { perf.stop(); delete w.__perf; };
  }, [game.session]);

  // helper: config por personagem (mesma forma do helper.json do .exe), carregada ao ficar online
  useEffect(() => {
    const session = game.session;
    if (!session || game.state !== "online") return;
    const key = helperSettingKey(session.player.id);
    session.helper.load(settings.get(key));
    session.helper.onSave = (json) => settings.set(key, json);
    return () => { session.helper.onSave = null; };
  }, [game.session, game.state, settings]);

  /**
   * Reconexao automatica em queda NAO pedida pelo jogador ("closed" ou "error" do WebSocket).
   * No celular o browser congela o JS com o app atras / tela apagada: o ping de 5 s para, o
   * Canary fecha o socket depois de 30 s sem pacote (CONNECTION_READ_TIMEOUT) e o personagem
   * fica no mundo — a proxima conexao e' takeover. Entao: reconecta em 2 s (e na hora em que
   * a aba volta a ficar visivel), com backoff ate' 5 tentativas; "sessao encerrada" (0x14 do
   * servidor: kick/logout) e erro de login nao reconectam. A opcao Auto Reconnect do Helper
   * continua valendo para o resto (ela so' forca o comportamento; aqui ja' e' o padrao).
   */
  const leaving = useRef(false);
  const retries = useRef(0);
  const [gaveUp, setGaveUp] = useState(false);
  useEffect(() => { if (game.state === "online") { retries.current = 0; setGaveUp(false); } }, [game.state]);
  useEffect(() => {
    const session = game.session;
    const dropped = game.state === "closed" || game.state === "error";
    if (!session || !dropped || leaving.current) return;
    const detail = game.detail ?? "";
    if (detail.startsWith("sessao encerrada") || detail.includes("Invalid") || detail.includes("banned")) return;
    if (retries.current >= 5 && !session.helper.config.autoReconnect) { setGaveUp(true); return; }
    const delay = Math.min(2000 * 2 ** Math.min(retries.current, 3), 16000);
    let done = false;
    const go = () => { if (done) return; done = true; retries.current++; game.reconnect(); };
    const t = setTimeout(go, delay);
    // app voltou para a frente: nao espera o timer
    const onVisible = () => { if (document.visibilityState === "visible") go(); };
    document.addEventListener("visibilitychange", onVisible);
    return () => { clearTimeout(t); document.removeEventListener("visibilitychange", onVisible); };
  }, [game.session, game.state, game.detail, game]);

  // hotkeys persistidas no browser (ISettings); recarregadas quando a sessao nasce
  useEffect(() => { game.session?.hotkeys.load(settings.get(HOTKEYS_SETTING)); }, [game.session, settings]);
  const saveHotkeys = useCallback(() => {
    const session = game.session;
    if (session) settings.set(HOTKEYS_SETTING, JSON.stringify(session.hotkeys.toJSON()));
    session?.events.emit("changed");
  }, [game.session, settings]);

  useEffect(() => {
    const session = game.session;
    if (!session) return;
    // Setas seguradas, na ordem em que foram apertadas (a ultima vence, como o walking.lua
    // do .exe). O passo seguinte NAO depende do auto-repeat do sistema (~500 ms ate' o 2o
    // evento): um ticker por frame encadeia assim que a sessao libera (fim da animacao).
    // Tap = exatamente 1 sqm: so' encadeia se o apertar ja' dura >= 150 ms.
    const held: Array<{ key: string; dir: DirectionValue; since: number }> = [];
    const keyOf = (ev: KeyboardEvent) => ev.code.startsWith("Numpad") ? ev.code : ev.key;
    const walkingBlocked = () => chatFocused.current || session.modalOpen || session.pendingWindow !== null;
    const onKey = (ev: KeyboardEvent) => {
      if (session.pendingWindow) { ev.preventDefault(); return; } // janela carregando: teclado inteiro desligado
      const hk = Hotkeys.keyName(ev);
      if (hk) { // F1..F12 valem mesmo com o chat focado
        const hotkey = session.hotkeys.get(hk);
        if (hotkey) { ev.preventDefault(); session.helper.noteManualAction(); session.triggerHotkey(hotkey); }
        return;
      }
      if (chatFocused.current) return;
      // janela modal aberta: Esc fecha, o resto do teclado e' dela (nada de andar por tras)
      if (session.modalOpen) { if (ev.key === "Escape") session.closeModal(); return; }
      if (ev.key === "Enter") { setChatFocus((n) => n + 1); ev.preventDefault(); return; }
      if (ev.key === "Escape") { session.cancelAttackAndFollow(); setMenu(null); return; }
      const key = keyOf(ev);
      const dir = KEY_TO_DIRECTION[key];
      if (dir === undefined) return;
      ev.preventDefault();
      if (ev.repeat) return; // o ticker cuida do hold
      if (ev.ctrlKey) { session.turn(dir); return; }
      const i = held.findIndex((h) => h.key === key);
      if (i >= 0) held.splice(i, 1);
      held.push({ key, dir, since: performance.now() });
      session.walk(dir);
    };
    const onKeyUp = (ev: KeyboardEvent) => {
      const key = keyOf(ev);
      const i = held.findIndex((h) => h.key === key);
      if (i >= 0) held.splice(i, 1);
    };
    const release = () => { held.length = 0; };
    let raf = 0;
    const tick = () => {
      raf = requestAnimationFrame(tick);
      const top = held[held.length - 1];
      if (!top) return;
      if (walkingBlocked()) { release(); return; }
      if (performance.now() - top.since < 150) return;
      if (session.canWalk()) session.walk(top.dir);
    };
    raf = requestAnimationFrame(tick);
    window.addEventListener("keydown", onKey);
    window.addEventListener("keyup", onKeyUp);
    window.addEventListener("blur", release);
    return () => {
      cancelAnimationFrame(raf);
      window.removeEventListener("keydown", onKey);
      window.removeEventListener("keyup", onKeyUp);
      window.removeEventListener("blur", release);
    };
  }, [game.session]);

  // overlay de carregando: some so' DEPOIS que a janela pedida montou e pintou (2 frames apos
  // os dados chegarem) — e' a montagem dessas janelas que pesa, nao so' a espera do servidor
  const pendingWindow = game.session?.pendingWindow ?? null;
  useEffect(() => {
    const session = game.session;
    if (!session || !pendingWindow || !session.windowReady(pendingWindow)) return;
    let raf = requestAnimationFrame(() => { raf = requestAnimationFrame(() => session.finishWindow()); });
    return () => cancelAnimationFrame(raf);
  }, [game.session, game.version, pendingWindow]);
  useEffect(() => { if (pendingWindow) setMenu(null); }, [pendingWindow]);

  /** coisas do tile clicado: topo da pilha primeiro (criatura > item de cima > chao) */
  const thingsAt = useCallback((pos: Position): Thing[] => {
    const tile = game.session?.map.getTile(pos);
    if (!tile) return [];
    const creatures = tile.things.filter((t) => t.isCreature && t.id !== game.session!.player.id);
    const items = tile.things.filter((t): t is Item => t.isItem);
    // item "de cima" = o ultimo item comum inserido (indice mais baixo entre os comuns) ou o topo da pilha
    const top = items.find((i) => i.isCommon) ?? items[items.length - 1];
    return [...creatures, ...(top ? [top] : [])];
  }, [game.session]);

  /** resolve o item arrastado (dnd.ts) de volta no modelo: inventario, container ou mapa */
  const resolveDragged = useCallback((e: DragEvent): Item | null => {
    const session = game.session;
    const payload = readItemDrag(e);
    if (!session || !payload) return null;
    const { position, id, stackPos } = payload;
    let item: Thing | null | undefined;
    if (position.x === 0xffff) {
      if (position.y & 0x40) item = session.containers.get(position.y & 0x0f)?.items[position.z];
      else item = session.player.inventory[position.y];
    } else {
      item = session.map.getTile(position)?.things[stackPos];
    }
    return item && item.isItem && item.id === id ? item : null;
  }, [game.session]);

  const onMapDrop = (e: DragEvent) => {
    e.preventDefault();
    const session = game.session;
    const renderer = rendererRef.current;
    const item = resolveDragged(e);
    if (!session || !renderer || !item) return;
    const rect = host.current!.getBoundingClientRect();
    const pos = renderer.pickTile(e.clientX - rect.left, e.clientY - rect.top);
    if (pos) session.move(item, pos, readItemDrag(e)?.count ?? 1);
  };

  const canvasPoint = (e: ReactMouseEvent): { x: number; y: number } => {
    const rect = host.current!.getBoundingClientRect();
    return { x: e.clientX - rect.left, y: e.clientY - rect.top };
  };

  const onMapClick = (e: ReactMouseEvent) => {
    const session = game.session;
    const renderer = rendererRef.current;
    if (!session || !renderer || e.button !== 0) return;
    const { x, y } = canvasPoint(e);
    const pos = renderer.pickTile(x, y);
    if (!pos) return;
    const things = thingsAt(pos);
    const top = things[0];
    if (e.shiftKey && top) { session.look(top); return; }
    if (e.ctrlKey && top && top.isItem) { session.use(top); return; }
    if (top && top.isCreature) { session.helper.noteManualAction(); session.attack(top.id); return; }
    session.autoWalkTo(pos);
  };

  const onMapContextMenu = (e: ReactMouseEvent) => {
    e.preventDefault();
    const session = game.session;
    const renderer = rendererRef.current;
    if (!session || !renderer) return;
    const { x, y } = canvasPoint(e);
    const pos = renderer.pickTile(x, y);
    if (!pos) return;
    const entries: MenuEntry[] = [];
    for (const t of thingsAt(pos)) {
      if (t.isCreature) {
        entries.push({ label: `Olhar ${t.name}`, onClick: () => session.look(t) });
        entries.push({ label: t.id === session.player.attackingId ? `Parar de atacar` : `Atacar ${t.name}`, onClick: () => session.attack(t.id) });
        entries.push({ label: t.id === session.player.followingId ? `Parar de seguir` : `Seguir ${t.name}`, onClick: () => session.follow(t.id) });
      } else {
        entries.push({ label: `Olhar ${t.type.name || t.id}`, onClick: () => session.look(t) });
        if (t.type.isContainer) entries.push({ label: "Abrir", onClick: () => session.use(t) });
        else if (t.type.flags.us || t.type.flags.fu || t.type.flags.mu) entries.push({ label: "Usar", onClick: () => session.use(t) });
        if (t.type.flags.ro) entries.push({ label: "Girar", onClick: () => session.rotate(t) });
        if (!t.type.isNotMoveable) entries.push({ label: "Trazer ate' mim", onClick: () => session.move(t, session.player.visualPosition, t.count) });
      }
    }
    if (positionEquals(pos, session.player.visualPosition)) {
      entries.push({ label: `Olhar ${session.player.name}`, onClick: () => session.look(session.player) });
      entries.push({ label: "Trocar outfit", onClick: () => session.requestOutfit() });
      entries.push({ label: session.player.outfit.mount ? "Desmontar" : "Montar", onClick: () => session.toggleMount() });
    }
    entries.push({ label: "Andar ate' aqui", onClick: () => session.autoWalkTo(pos) });
    setMenu({ x: e.clientX, y: e.clientY, entries });
  };

  const onItemMenu = (e: ReactMouseEvent, item: Item, container?: Container) => {
    const session = game.session;
    if (!session) return;
    const entries: MenuEntry[] = [{ label: `Olhar ${item.type.name || item.id}`, onClick: () => session.look(item) }];
    if (item.type.isContainer) entries.push({ label: "Abrir", onClick: () => session.use(item, container) });
    else entries.push({ label: "Usar", onClick: () => session.use(item) });
    if (!item.type.isNotMoveable) entries.push({ label: "Largar no chao", onClick: () => session.move(item, session.player.visualPosition, item.count) });
    setMenu({ x: e.clientX, y: e.clientY, entries });
  };

  const stats = game.session?.player.stats;
  const pos = game.session?.player.visualPosition;
  const busy = game.state === "connecting" || game.state === "handshake" || game.state === "pending";
  const dropped = (game.state === "error" || game.state === "closed") && !leaving.current;
  const reconnecting = dropped && !gaveUp && !(game.detail ?? "").startsWith("sessao encerrada");
  const loadingWorld = (!worldReady && game.state !== "error" && game.state !== "closed") || reconnecting;
  const loadingDetail = reconnecting ? `reconectando (${game.detail ?? game.state})` : game.state === "online" ? "desenhando o mundo" : (game.detail ?? game.state);
  const containers = game.session ? [...game.session.containers.values()] : [];

  return (
    <main className="screen screen-game">
      <div className="hud-top">
        <button type="button" className={`hud-drawer-btn mobile-only${drawer === "left" ? " active" : ""}`} data-testid="drawer-left" aria-label="Helper e Hunts" onClick={() => setDrawer(drawer === "left" ? null : "left")}>☰</button>
        <span className="hud-name">{character?.name ?? "—"}</span>
        {stats && game.state === "online" && (
          <span className="hud-stats" data-testid="hud-stats">
            HP {stats.health}/{stats.maxHealth} · MP {stats.mana}/{stats.maxMana} · Lv {stats.level} · {pos?.x},{pos?.y},{pos?.z}
          </span>
        )}
        <span className={`hud-state hud-state-${game.state}`} data-testid="session-state">{game.state}{game.detail ? ` — ${game.detail}` : ""}</span>
        <div className="hud-actions">
        {game.state === "online" && <button type="button" className={`btn btn-secondary btn-small bless-btn-${game.session?.blessings.visualState ?? 0}`} data-testid="blessings-button" onClick={() => game.session?.requestBlessings()}>Bless</button>}
        {game.state === "online" && <button type="button" className="btn btn-secondary btn-small" data-testid="store-button" onClick={() => game.session?.openStore()}>Store</button>}
        {game.state === "online" && <button type="button" className="btn btn-secondary btn-small" data-testid="market-button" onClick={() => game.session?.openMarket()}>Market</button>}
        {game.state === "online" && <button type="button" className="btn btn-secondary btn-small" data-testid="character-button" onClick={() => game.session?.openCharacterInfo()}>Character</button>}
        {game.state === "online" && <button type="button" className="btn btn-secondary btn-small" data-testid="bestiary-button" onClick={() => game.session?.requestBestiary()}>Bestiario</button>}
        {game.state === "online" && <button type="button" className="btn btn-secondary btn-small" data-testid="prey-button" onClick={() => game.session?.requestPrey()}>Prey</button>}
        {game.state === "online" && <button type="button" className="btn btn-secondary btn-small" data-testid="quests-button" onClick={() => game.session?.requestQuestLog()}>Quests</button>}
        {game.state === "online" && <button type="button" className="btn btn-secondary btn-small" data-testid="outfit-button" onClick={() => game.session?.requestOutfit()}>Outfit</button>}
        <button type="button" className="btn btn-secondary btn-small" onClick={() => { leaving.current = true; game.session?.disconnect(); onLeave(); }}>Sair</button>
        </div>
        <button type="button" className={`hud-drawer-btn mobile-only${drawer === "right" ? " active" : ""}`} data-testid="drawer-right" aria-label="Inventario e mapa" onClick={() => setDrawer(drawer === "right" ? null : "right")}>🎒</button>
      </div>
      <div className={`game-body${drawer ? ` drawer-${drawer}` : ""}`}>
        {drawer && <div className="drawer-backdrop mobile-only" data-testid="drawer-backdrop" onClick={() => setDrawer(null)} />}
        {game.session && game.scene && (
          <aside className="left-panel" data-testid="left-panel">
            <HelperPanel session={game.session} onOpen={() => { setDrawer(null); setHelperOpen(true); }} />
            <HuntsPanel session={game.session} onOpen={() => { setDrawer(null); setHuntsOpen(true); }} />
          </aside>
        )}
        <div className="map-column">
          <div className="map-host" ref={host} data-testid="map-host" onMouseDown={onMapClick} onContextMenu={onMapContextMenu} onDragOver={acceptItemDrag} onDrop={onMapDrop} />
          {game.session && game.state === "online" && <TouchPad session={game.session} />}
          {game.status && <div className="status-text" data-testid="status-text">{game.status}</div>}
          {busy && <div className="overlay-status">{game.detail ?? game.state}</div>}
          {game.state === "error" && <div className="overlay-status overlay-error">{game.detail}</div>}
          {game.session && game.session.gifts.pending.length > 0 && <GiftButton session={game.session} />}
          {game.session && <ChatPanel session={game.session} focusRequest={chatFocus} onFocusChange={(f) => { chatFocused.current = f; }} />}
        </div>
        {game.session && game.scene && (
          <aside className="side-panel" data-testid="side-panel">
            <MinimapPanel session={game.session} version={game.version} />
            <StatusPanel session={game.session} />
            <InventoryPanel session={game.session} scene={game.scene} onItemMenu={onItemMenu} resolveDragged={resolveDragged} />
            {game.session.npcTrade && <NpcTradeWindow session={game.session} scene={game.scene} />}
            {containers.map((c) => <ContainerPanel key={c.id} container={c} session={game.session!} scene={game.scene!} onItemMenu={onItemMenu} resolveDragged={resolveDragged} />)}
            <QuestTrackerPanel session={game.session} />
            <BestiaryTrackerPanel session={game.session} scene={game.scene} />
            <VipPanel session={game.session} />
            <HotkeysPanel session={game.session} onChange={saveHotkeys} />
          </aside>
        )}
      </div>
      {game.session && game.scene && game.session.outfitWindow && <OutfitWindow session={game.session} scene={game.scene} />}
      {game.session && game.session.questLogOpen && <QuestLogWindow session={game.session} />}
      {game.session && game.scene && game.session.preyOpen && <PreyWindow session={game.session} scene={game.scene} />}
      {game.session && game.scene && game.session.bestiaryOpen && <BestiaryWindow session={game.session} scene={game.scene} />}
      {game.session && game.scene && game.session.characterOpen && <CharacterWindow session={game.session} scene={game.scene} />}
      {game.session && game.scene && game.session.market.open && <MarketWindow session={game.session} scene={game.scene} />}
      {game.session && game.scene && game.session.store.open && <StoreWindow session={game.session} scene={game.scene} />}
      {game.session && game.session.blessings.open && <BlessingsWindow session={game.session} />}
      {game.session && game.scene && game.session.imbuing.open && <ImbuementWindow session={game.session} scene={game.scene} />}
      {game.session && game.scene && game.session.forge.open && <ForgeWindow session={game.session} scene={game.scene} />}
      {game.session && game.scene && <HelperWindow open={helperOpen} session={game.session} scene={game.scene} onClose={() => setHelperOpen(false)} />}
      {game.session && huntsOpen && <HuntsWindow session={game.session} onClose={() => setHuntsOpen(false)} />}
      {game.session && game.session.vocationOpen && <VocationWindow session={game.session} />}
      {game.session && game.scene && game.session.gifts.open && <GiftsWindow session={game.session} scene={game.scene} />}
      {menu && <ContextMenu x={menu.x} y={menu.y} entries={menu.entries} onClose={() => setMenu(null)} />}
      {loadingWorld && <LoadingOverlay full label="o jogo" detail={loadingDetail} />}
      {pendingWindow && <LoadingOverlay label={HUD_WINDOW_LABEL[pendingWindow]} />}
      {game.session?.autopilot.phase === "loading" && <LoadingOverlay label={`a hunt${/(\d+)%/.test(game.session.autopilot.text) ? ` (${/(\d+)%/.exec(game.session.autopilot.text)![1]}%)` : ""}`} />}
    </main>
  );
}
