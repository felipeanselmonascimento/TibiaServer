import { useCallback, useEffect, useRef, useState, type DragEvent, type MouseEvent as ReactMouseEvent, type TouchEvent as ReactTouchEvent } from "react";
import { useServices } from "../ServicesContext";
import { useSessionStore } from "@/state/sessionStore";
import { useGameSession } from "../hooks/useGameSession";
import type { GameSession } from "@/core/game/GameSession";
import { Direction, positionEquals, type DirectionValue, type Position } from "@/core/game/Position";
import type { Item, Thing } from "@/core/game/Thing";
import type { Container } from "@/core/game/Container";
import type { IMapRenderer } from "@/render/IMapRenderer";
import { itemPatterns } from "@/render/pixi/PixiMapRenderer";
import { InventoryPanel } from "../components/InventoryPanel";
import { ContainerPanel } from "../components/ContainerPanel";
import { ChatPanel } from "../components/ChatPanel";
import { ContextMenu, type MenuEntry } from "../components/ContextMenu";
import { DroppedOverlay } from "../components/DroppedOverlay";
import { StatusPanel } from "../components/StatusPanel";
import { MinimapPanel } from "../components/MinimapPanel";
import { ScreenMessages } from "../components/ScreenMessages";
import { ModalDialogWindow } from "../components/ModalDialogWindow";
import { VipPanel } from "../components/VipPanel";
import { HotkeysPanel } from "../components/HotkeysPanel";
import { NpcTradeWindow } from "../components/NpcTradeWindow";
import { NpcDialog } from "../components/NpcDialog";
import { OutfitWindow } from "../components/OutfitWindow";
import { QuestLogWindow } from "../components/QuestLogWindow";
import { PreyWindow } from "../components/PreyWindow";
import { BestiaryWindow } from "../components/BestiaryWindow";
import { CharacterWindow } from "../components/CharacterWindow";
import { ProficiencyWindow } from "../components/ProficiencyWindow";
import { TaskBoardWindow } from "../components/TaskBoardWindow";
import { WheelWindow } from "../components/WheelWindow";
import { MarketWindow } from "../components/MarketWindow";
import { StoreWindow } from "../components/StoreWindow";
import { BlessingsWindow } from "../components/BlessingsWindow";
import { DailyRewardWindow } from "../components/DailyRewardWindow";
import { ImbuementWindow } from "../components/ImbuementWindow";
import { ForgeWindow } from "../components/ForgeWindow";
import { StashWindow } from "../components/StashWindow";
import { CountDialog } from "../components/CountDialog";
import { BugReportDialog } from "../components/BugReportDialog";
import { LootFilterPanel } from "../components/LootFilterPanel";
import { dropCount } from "../input/moveCount";
import { containerSlotPosition } from "@/core/game/Container";
import { LoadingOverlay } from "../components/LoadingOverlay";
import { HUD_WINDOW_LABEL } from "@/core/game/HudWindows";
import { BestiaryTrackerPanel } from "../components/BestiaryTrackerPanel";
import { PreyTrackerPanel } from "../components/PreyTrackerPanel";
import { QuestTrackerPanel } from "../components/QuestTrackerPanel";
import { HuntTrackerPanel } from "../components/HuntTrackerPanel";
import { Hotkeys } from "@/core/game/Hotkeys";
import { acceptItemDrag, makeSpriteGhost, readItemDrag, startMouseDrag, startPayloadTouchDrag, type DragPayload } from "../dnd";
import { ConditionIcons } from "../components/ConditionIcons";
import { PerfMonitor } from "@/infra/perf/PerfMonitor";
import { HelperWindow } from "../components/HelperWindow";
import { HuntsPanel } from "../components/HuntsPanel";
import { HuntsWindow } from "../components/HuntsWindow";
import { VocationWindow } from "../components/VocationWindow";
import { GiftButton, GiftsWindow } from "../components/Gifts";
import { Sidebar, type RightTab } from "../shell/Sidebar";
import { StatTiles } from "../shell/StatTiles";
import { HelperQuick, type HelperTab } from "../shell/HelperQuick";
import { Drawer, MobileChip, Rail, RotateOverlay, TapModes, type MobilePanel, type TapMode } from "../shell/MobileHud";
import { TouchStick } from "../shell/TouchStick";
import { QuickHotkeys } from "../shell/QuickHotkeys";
import { Icon } from "../shell/icons";
import { Switch } from "../components/ui/switch";
import { OptionsPanel, ambientValue, type AmbientPreset } from "../components/OptionsPanel";
import { mousePresetValue, resolveItemClick, resolveMapClick, targetsOf, type MapClick, type MousePreset } from "../input/mouseControls";
import { arrivedAtHunt } from "@/core/game/AutopilotPhases";
import { useIsMobile, useMediaQuery } from "../shell/useMediaQuery";
import { PHASE_LABEL } from "../components/HuntsWindow";
import "../shell/shell.css";

const HOTKEYS_SETTING = "hotkeys";
/** piso de luz ambiente escolhido pelo jogador (OptionsPanel), no browser dele */
const AMBIENT_SETTING = "options.ambient";
/** preset de mouse do client de PC (Classic / Regular / Left Smart-Click) */
const MOUSE_PRESET_SETTING = "options.mousePreset";
const helperSettingKey = (playerId: number) => `helper.${playerId}`;

const KEY_TO_DIRECTION: Record<string, DirectionValue> = {
  ArrowUp: Direction.North, ArrowRight: Direction.East, ArrowDown: Direction.South, ArrowLeft: Direction.West,
  w: Direction.North, d: Direction.East, s: Direction.South, a: Direction.West,
  // diagonais do WASD, como o preset padrao do client de PC (default-options.json, chatOff)
  q: Direction.NorthWest, e: Direction.NorthEast, z: Direction.SouthWest, c: Direction.SouthEast,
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
/** entrada do menu do item: liga/desliga o "nao pegar com a Loot Pouch" (lista do LootFilter, 0x91) */
function lootSkipEntry(session: GameSession, itemId: number): MenuEntry {
  const skipped = session.lootFilter.has(itemId);
  return { label: skipped ? "Voltar a pegar com a Loot Pouch" : "Não pegar com a Loot Pouch", onClick: () => session.setLootSkip(itemId, !skipped) };
}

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
  /** aba da janela do Helper que o celular pede ao abrir (linhas do Helper rapido) */
  const [helperTab, setHelperTab] = useState<HelperTab>("cura");
  /** celular (so' deitado): painel lateral aberto; desktop: aba da coluna direita; mapa em tela cheia */
  const mobile = useIsMobile();
  const portrait = useMediaQuery("(orientation: portrait)");
  const [panel, setPanel] = useState<MobilePanel | null>(null);
  /** celular: View/Use armados — o proximo toque no mapa olha/usa a coisa tocada e desarma */
  const [tapMode, setTapMode] = useState<TapMode | null>(null);
  /** item multiuso esperando alvo (o "Use with ..." do client) */
  const [useWith, setUseWith] = useState<Item | null>(null);
  /** pilha esperando a quantidade (Ctrl + arrastar ou "Dividir..."): a CountWindow do client de PC */
  const [pendingMove, setPendingMove] = useState<{ item: Item; to: Position; max: number } | null>(null);
  /** luz do mapa: piso de ambiente escolhido pelo jogador (0 = escuridao do Tibia) */
  const [ambient, setAmbient] = useState<AmbientPreset>(() => ((settings.get(AMBIENT_SETTING) as AmbientPreset | null) ?? "escuro"));
  /** mouse no mapa: preset do client de PC (so' desktop; o toque do celular tem regra propria) */
  const [mousePreset, setMousePreset] = useState<MousePreset>(() => mousePresetValue(settings.get(MOUSE_PRESET_SETTING)));
  const [rightTab, setRightTab] = useState<RightTab>("bag");
  const [bugReportOpen, setBugReportOpen] = useState(false);
  const [mapFull, setMapFull] = useState(false);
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

  /**
   * Chegou na hunt: sai tudo da frente. O servidor prepara a copia da area
   * ("preparando a hunt 40%") e SO' ENTAO teleporta o personagem para dentro, ja'
   * no meio dos bichos — quem tinha a janela Hunts (ou a gaveta) aberta caia
   * lutando atras dela e precisava fechar na mao. Depois disso a fase vai e volta
   * entre hunt/loot/flee e nao fecha mais nada, para nao atrapalhar quem abriu de
   * proposito no meio da caçada.
   *
   * A troca de fase e' lida no EVENTO, nao no render: com a copia da area ja'
   * pronta de uma hunt anterior, "loading" e "hunt" chegam no mesmo quadro, o
   * React coalesce os dois num render so' e a fase de preparo — que e' o que marca
   * a chegada — nunca apareceria aqui (a sonda pegou exatamente isso).
   */
  useEffect(() => {
    const session = game.session;
    if (!session) return;
    let before = session.autopilot.phase;
    return session.events.on("changed", () => {
      const now = session.autopilot.phase;
      if (now === before) return;
      const was = before;
      before = now;
      if (!arrivedAtHunt(was, now)) return;
      setPanel(null);
      setHuntsOpen(false);
      setHelperOpen(false);
      setMenu(null);
      setUseWith(null);
    });
  }, [game.session]);
  // luz do mapa: o valor do jogador vale para todo frame, inclusive antes de entrar no jogo
  useEffect(() => { rendererRef.current?.setMinAmbientLight(ambientValue(ambient)); }, [ambient, game.scene]);
  const changeAmbient = useCallback((id: AmbientPreset) => { setAmbient(id); settings.set(AMBIENT_SETTING, id); }, [settings]);
  const changeMousePreset = useCallback((id: MousePreset) => { setMousePreset(id); settings.set(MOUSE_PRESET_SETTING, id); }, [settings]);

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
   * NADA de reconectar sozinho (tirado a pedido do Felipe em 2026-09-09). O socket
   * sempre fecha depois de um logout de verdade, e o motivo do WebSocket ("1000")
   * cobria o "sessao encerrada" do 0x14: a tela achava que a conexao tinha caido e
   * voltava em 2 s. Isso desfazia todo logout de proposito — usar a estatua de treino
   * deslogava e o client entrava de novo, cancelando o offline training.
   * Caiu a conexao? A tela avisa e o jogador decide (Reconectar ou Sair).
   */
  const leaving = useRef(false);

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
    // letra sempre minuscula: com Caps Lock (ou Shift) o ev.key vem "W" e o WASD morria
    const keyOf = (ev: KeyboardEvent) => ev.code.startsWith("Numpad") ? ev.code : (ev.key.length === 1 ? ev.key.toLowerCase() : ev.key);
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
      if (ev.key === "Escape") { setMenu(null); if (useWith) { setUseWith(null); return; } if (session.stash.open) { session.closeStash(); return; } session.cancelAttackAndFollow(); return; }
      const key = keyOf(ev);
      const dir = KEY_TO_DIRECTION[key];
      if (dir === undefined) return;
      if ((ev.ctrlKey || ev.metaKey) && "qezc".includes(key)) return; // Ctrl+C/Z/Q/E sao do browser (copiar, desfazer...)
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

  /** todo drop de item passa aqui: Shift = 1 unidade, Ctrl = pergunta a quantidade, senao a pilha inteira (moveStackableItem do PC) */
  const moveDrop = useCallback((e: DragEvent, item: Item, to: Position): void => {
    const session = game.session;
    if (!session) return;
    const carried = readItemDrag(e)?.count ?? item.count;
    const n = dropCount(carried, item.type.isStackable, { shift: e.shiftKey, ctrl: e.ctrlKey });
    if (n === "ask") { setPendingMove({ item, to, max: carried }); return; }
    session.move(item, to, n);
  }, [game.session]);

  const onMapDrop = (e: DragEvent) => {
    e.preventDefault();
    const session = game.session;
    const renderer = rendererRef.current;
    const item = resolveDragged(e);
    if (!session || !renderer || !item) return;
    const rect = host.current!.getBoundingClientRect();
    const pos = renderer.pickTile(e.clientX - rect.left, e.clientY - rect.top);
    if (pos) moveDrop(e, item, pos);
  };

  /**
   * Abrir container tem que APARECER. O container do servidor entra na coluna Mochila —
   * que pode estar atras da aba "Mais" no desktop e no celular dentro da gaveta fechada:
   * usar um bau no mapa abria a janela onde ninguem estava olhando e parecia que o toque
   * nao tinha funcionado (mesmo caso da loja de NPC, que passou a abrir sobre o mapa).
   */
  const revealBag = useCallback((): void => {
    setRightTab("bag");
    setMapFull(false);
    if (mobile) setPanel("bag");
  }, [mobile]);

  const canvasPoint = (e: ReactMouseEvent): { x: number; y: number } => {
    const rect = host.current!.getBoundingClientRect();
    return { x: e.clientX - rect.left, y: e.clientY - rect.top };
  };

  /**
   * Usar como o client (processMouseAction do gameinterface, ramo "use"): container abre,
   * multiuso vira "usar com" (startUseWith) e o resto vai direto. Vale para o mapa, o
   * inventario e as mochilas — no client todos passam pelo mesmo caminho (uiitem.lua).
   * Com um "usar com" pendente, este item e' o ALVO.
   */
  const useThing = useCallback((item: Item, container?: Container): void => {
    const session = game.session;
    if (!session) return;
    session.helper.noteManualAction();
    if (useWith) { const source = useWith; setUseWith(null); session.useWith(source, item); return; }
    if (item.type.isContainer) { session.use(item, container); revealBag(); return; }
    if (item.type.isMultiUse) { setUseWith(item); return; }
    session.use(item);
  }, [game.session, useWith, revealBag]);

  /**
   * Um TOQUE em item do inventario/mochila. No mapa o View/Use armado ja' valia; no
   * painel de itens nao — tocar no item com "View" ligado nao fazia nada, porque slot
   * so' respondia a duplo clique (mouse) e a segurar (menu do toque). Aqui o modo
   * armado (e o "usar com" pendente) tambem valem para o item do painel.
   */
  const tapThing = useCallback((item: Item, container?: Container, e?: ReactMouseEvent): boolean => {
    const session = game.session;
    if (!session) return false;
    if (useWith) { const source = useWith; setUseWith(null); session.useWith(source, item); return true; }
    if (tapMode) {
      setTapMode(null);
      if (tapMode === "look") { session.helper.noteManualAction(); session.look(item); return true; }
      useThing(item, container);
      return true;
    }
    // desktop: o preset de mouse tambem vale no item do painel (Shift+esquerdo olha, Ctrl usa/abre menu...)
    if (!e || mobile) return false;
    return itemAction(e, 0, item, container);
  }, [game.session, useWith, tapMode, useThing, mobile, mousePreset]);

  /** clique num item de painel pelo preset (UIItem do OTClient); true = consumido */
  const itemAction = (e: ReactMouseEvent, button: 0 | 2, item: Item, container?: Container): boolean => {
    const session = game.session;
    if (!session) return false;
    const click: MapClick = { button, shift: e.shiftKey, ctrl: e.ctrlKey, alt: e.altKey, otherHeld: (e.buttons & (button === 0 ? 2 : 1)) !== 0 };
    switch (resolveItemClick(mousePreset, click, item)) {
      case "use": useThing(item, container); return true;
      case "look": session.helper.noteManualAction(); session.look(item); return true;
      case "menu": openItemMenu({ x: e.clientX, y: e.clientY }, item, container); return true;
      default: return false;
    }
  };

  /**
   * Arrastar o item que esta' no CHAO. O mapa e' um canvas: nao ha' elemento com
   * `draggable`, entao o arrasto e' o nosso (dnd.ts) e o fantasma sai do recorte da
   * folha de sprites. Quem recebe continua recebendo um evento `drop` igual ao dos
   * outros arrastos, entao mochila, inventario e hotkeys nao mudaram.
   */
  const itemNoChao = useCallback((pos: Position): Item | null => {
    const tile = game.session?.map.getTile(pos);
    const top = tile?.topMoveThing;
    return top && top.isItem && !top.type.isNotMoveable ? top : null;
  }, [game.session]);

  const fantasmaDoChao = useCallback((item: Item) => (x: number, y: number) => {
    const cena = game.scene;
    const grupo = item.type.groups[0];
    if (!grupo || !cena) return null;
    const [px, py, pz] = itemPatterns(item, grupo);
    const ref = cena.sheets.resolve(item.type.spriteId(grupo, 0, px, py, pz, 0));
    return ref ? makeSpriteGhost(ref, cena.sheetUrl(ref.file), x, y) : null;
  }, [game.scene]);

  const onMapMouseDown = (e: ReactMouseEvent) => {
    const renderer = rendererRef.current;
    if (e.button !== 0 && e.button !== 2) return; // botao do meio nao faz nada no mapa
    if (!game.session || !renderer || e.button !== 0 || useWith || tapMode) { onMapClick(e); return; }
    const { x, y } = canvasPoint(e);
    const pos = renderer.pickTile(x, y);
    const item = pos ? itemNoChao(pos) : null;
    if (!item) { onMapClick(e); return; }
    // com item embaixo do ponteiro o clique so' vale se o mouse NAO andar: andou,
    // vira arrasto; ficou parado, faz o de sempre (andar/atacar/usar)
    startMouseDrag(e, { position: item.position, id: item.id, stackPos: item.stackPos, count: item.count },
      fantasmaDoChao(item), () => onMapClick(e));
  };

  const onMapTouchStart = (e: ReactTouchEvent) => {
    const renderer = rendererRef.current;
    const toque = e.touches[0];
    if (!game.session || !renderer || !toque || e.touches.length !== 1 || useWith || tapMode) return;
    const rect = host.current!.getBoundingClientRect();
    const pos = renderer.pickTile(toque.clientX - rect.left, toque.clientY - rect.top);
    const item = pos ? itemNoChao(pos) : null;
    if (!item) return; // sem item: o toque segue sendo andar/olhar como sempre
    startPayloadTouchDrag(e, { position: item.position, id: item.id, stackPos: item.stackPos, count: item.count },
      fantasmaDoChao(item));
  };

  const onMapClick = (e: ReactMouseEvent) => {
    const session = game.session;
    const renderer = rendererRef.current;
    if (!session || !renderer || (e.button !== 0 && e.button !== 2)) return;
    const { x, y } = canvasPoint(e);
    const pos = renderer.pickTile(x, y);
    if (!pos) return;
    const tile = session.map.getTile(pos);
    // "usar com" pendente: o esquerdo escolhe o alvo (getTopMultiUseThing do client), o direito desiste
    if (useWith) {
      setUseWith(null);
      if (e.button !== 0) return;
      const target = tile?.topMultiUseThing(session.player.id);
      if (target) session.useWith(useWith, target);
      return;
    }
    if (tapMode) {
      if (e.button !== 0) return;
      setTapMode(null);
      // cada acao tem o seu alvo no client: look e use NAO olham a mesma coisa da pilha
      if (tapMode === "look") { const t = tile?.topLookThing; if (t) session.look(t); return; }
      const t = tile?.topUseThing;
      if (t && t.isItem) useThing(t);
      return;
    }
    if (mobile) {
      // toque (ou mouse no celular): porte do processMobileMapClick — NPC conversa, jogador segue, monstro ataca
      if (e.button !== 0) return;
      const top = thingsAt(pos)[0];
      if (top && top.isCreature) {
        session.helper.noteManualAction();
        if (top.isNpc) session.greetNpc(top);
        else if (top.isPlayer) session.follow(top.id);
        else session.attack(top.id);
        return;
      }
      session.autoWalkTo(pos);
      return;
    }
    // desktop: o preset de mouse decide (Classic / Regular / Left Smart-Click, mouseControls.ts)
    const me = session.player.visualPosition;
    const button = e.button === 2 ? 2 : 0;
    const click = { button, shift: e.shiftKey, ctrl: e.ctrlKey, alt: e.altKey, otherHeld: (e.buttons & (button === 0 ? 2 : 1)) !== 0 } as const;
    const targets = targetsOf(tile, session.player.id, Math.max(Math.abs(me.x - pos.x), Math.abs(me.y - pos.y)));
    const action = resolveMapClick(mousePreset, click, targets);
    switch (action.kind) {
      case "walk": session.autoWalkTo(pos); break;
      case "look": session.look(action.thing); break;
      case "use": useThing(action.item); break;
      case "attack": session.helper.noteManualAction(); session.attack(action.creature.id); break;
      case "follow": session.helper.noteManualAction(); session.follow(action.creature.id); break;
      case "talk": session.helper.noteManualAction(); session.greetNpc(action.creature); break;
      case "menu": {
        // o menu fecha no proximo mousedown da janela: abre so' depois deste evento terminar
        const at = { x: e.clientX, y: e.clientY };
        setTimeout(() => openMapMenu(at, pos), 0);
        break;
      }
      default: break;
    }
  };

  /** o menu do browser nunca aparece no mapa; quem abre o nosso e' o preset, no mousedown */
  const onMapContextMenu = (e: ReactMouseEvent) => { e.preventDefault(); };

  const openMapMenu = (at: { x: number; y: number }, pos: Position) => {
    const session = game.session;
    if (!session) return;
    const entries: MenuEntry[] = [];
    for (const t of thingsAt(pos)) {
      if (t.isCreature) {
        entries.push({ label: `Olhar ${t.name}`, onClick: () => session.look(t) });
        if (t.isNpc) entries.push({ label: `Conversar com ${t.name}`, onClick: () => session.greetNpc(t) });
        entries.push({ label: t.id === session.player.attackingId ? `Parar de atacar` : `Atacar ${t.name}`, onClick: () => session.attack(t.id) });
        entries.push({ label: t.id === session.player.followingId ? `Parar de seguir` : `Seguir ${t.name}`, onClick: () => session.follow(t.id) });
      } else {
        entries.push({ label: `Olhar ${t.type.name || t.id}`, onClick: () => session.look(t) });
        if (t.type.isContainer) entries.push({ label: "Abrir", onClick: () => { session.use(t); revealBag(); } });
        else if (t.type.isMultiUse) entries.push({ label: "Usar com ...", onClick: () => setUseWith(t) });
        else if (t.type.isUsable || t.type.isForceUse) entries.push({ label: "Usar", onClick: () => session.use(t) });
        if (t.type.flags.ro) entries.push({ label: "Girar", onClick: () => session.rotate(t) });
        if (!t.type.isNotMoveable) entries.push({ label: "Trazer ate' mim", onClick: () => session.move(t, session.player.visualPosition, t.count) });
        if (t.type.isPickupable) entries.push(lootSkipEntry(session, t.id));
      }
    }
    if (positionEquals(pos, session.player.visualPosition)) {
      entries.push({ label: `Olhar ${session.player.name}`, onClick: () => session.look(session.player) });
      entries.push({ label: "Trocar outfit", onClick: () => session.requestOutfit() });
      entries.push({ label: session.player.outfit.mount ? "Desmontar" : "Montar", onClick: () => session.toggleMount() });
    }
    entries.push({ label: "Andar ate' aqui", onClick: () => session.autoWalkTo(pos) });
    setMenu({ x: at.x, y: at.y, entries });
  };

  /** botao direito num item de painel: no celular e' sempre o menu; no desktop o preset decide */
  const onItemMenu = (e: ReactMouseEvent, item: Item, container?: Container) => {
    if (mobile) { openItemMenu({ x: e.clientX, y: e.clientY }, item, container); return; }
    itemAction(e, 2, item, container);
  };

  const openItemMenu = (at: { x: number; y: number }, item: Item, container?: Container) => {
    const session = game.session;
    if (!session) return;
    const entries: MenuEntry[] = [{ label: `Olhar ${item.type.name || item.id}`, onClick: () => session.look(item) }];
    if (item.type.isContainer) entries.push({ label: "Abrir", onClick: () => { session.use(item, container); revealBag(); } });
    else if (item.type.isMultiUse) entries.push({ label: "Usar com ...", onClick: () => setUseWith(item) });
    else entries.push({ label: "Usar", onClick: () => session.use(item) });

    if (container && item.type.isStackable && item.count > 1) {
      entries.push({ label: "Dividir...", onClick: () => setPendingMove({ item, to: containerSlotPosition(container.id, container.items.length), max: item.count }) });
    }
    // stash aberta: "Stow" / "Stow all items of this type" / "Stow container's content" do client de PC.
    // Guardavel = marketavel sem tier e nao-container (Item::isStowable do Canary); so' o que o jogador carrega
    if (session.stash.open && session.stash.available && item.position.x === 0xffff) {
      if (item.type.isContainer) entries.push({ label: "Guardar conteudo na stash", onClick: () => session.stowContainer(item) });
      else if (item.type.flags.mk !== undefined && item.tier === 0) {
        entries.push({ label: "Guardar na stash", onClick: () => session.stowItem(item) });
        entries.push({ label: "Guardar todos deste tipo", onClick: () => session.stowStack(item) });
      }
    }
    if (!item.type.isNotMoveable) entries.push({ label: "Largar no chao", onClick: () => session.move(item, session.player.visualPosition, item.count) });
    entries.push(lootSkipEntry(session, item.id));
    setMenu({ x: at.x, y: at.y, entries });
  };

  const stats = game.session?.player.stats;
  const pos = game.session?.player.visualPosition;
  const busy = game.state === "connecting" || game.state === "handshake" || game.state === "pending";
  const dropped = (game.state === "error" || game.state === "closed") && !leaving.current;
  const loadingWorld = !worldReady && game.state !== "error" && game.state !== "closed";
  const loadingDetail = game.state === "online" ? "desenhando o mundo" : (game.detail ?? game.state);
  const containers = game.session ? [...game.session.containers.values()] : [];
  const session = game.session;
  const scene = game.scene;
  const isOnline = game.state === "online";
  const leave = () => { leaving.current = true; game.session?.disconnect(); onLeave(); };
  const openHelper = (tab: HelperTab = "cura") => { setHelperTab(tab); setHelperOpen(true); };
  const running = session?.autopilotRunning ?? false;
  const a = session?.autopilot;
  const huntName = a ? (a.hunts.find((h) => h.key === a.hunt)?.name ?? a.hunt) : "";
  const hp = stats?.maxHealth ? Math.round((stats.health / stats.maxHealth) * 100) : 0;
  const mp = stats?.maxMana ? Math.round((stats.mana / stats.maxMana) * 100) : 0;
  const unread = session ? session.chat.tabs.some((t) => t.unread > 0) : false;

  /** celular: ataca o monstro mais perto (ou o proximo, se o atual ja' e' o mais perto); sem monstro = para */
  const attackNearest = () => {
    if (!session) return;
    const me = session.player.visualPosition;
    const mobs = [...session.map.allCreatures()]
      .filter((c) => c.creatureType === 1 && c.healthPercent > 0 && c.position.z === me.z && c.id !== session.player.id)
      .map((c) => ({ c, d: Math.max(Math.abs(c.position.x - me.x), Math.abs(c.position.y - me.y)) }))
      .filter((m) => m.d <= 8)
      .sort((x, y) => x.d - y.d);
    if (mobs.length === 0) { session.cancelAttackAndFollow(); return; }
    const current = session.player.attackingId;
    const next = mobs.find((m) => m.c.id !== current) ?? mobs[0]!;
    session.helper.noteManualAction();
    session.attack(next.c.id);
  };
  const quick = (key: string) => { const hk = session?.hotkeys.get(key); if (session && hk) { session.helper.noteManualAction(); session.triggerHotkey(hk); } };

  const helperPills = session && (
    <>
      <span className={`sh-pill ${session.helper.enabled && session.helper.config.spells.some((x) => x.id > 0) ? "ok" : "off"}`}><Icon name="heart" size={13} />Cura</span>
      <span className={`sh-pill ${session.helper.enabled && session.helper.config.autoTargetEnabled ? "ok" : "off"}`}><Icon name="target" size={13} />{session.helper.status.targetName || "Alvo"}</span>
      <span className={`sh-pill ${session.helper.enabled && session.helper.config.magicShooterEnabled ? "on" : "off"}`}><Icon name="zap" size={13} />Shooter</span>
    </>
  );
  /** celular: o que o Helper esta' fazendo, em palavras, embaixo do chip */
  const mobilePills = session && (() => {
    const h = session.helper;
    const tgt = h.status.targetId ? session.map.getCreatureById(h.status.targetId) : undefined;
    const turn = h.status.turnSlot >= 0 ? h.profile.spells[h.status.turnSlot] : undefined;
    const turnSpell = turn ? h.catalog.get(turn.id) : undefined;
    return (
      <>
        <span className={`sh-pill ${h.enabled ? "ok" : "off"}`}><Icon name="shield" size={13} />{h.enabled ? "Helper ligado" : "Helper desligado"}</span>
        {h.enabled && h.config.autoTargetEnabled && <span className={`sh-pill ${tgt ? "ok" : "off"}`}><Icon name="target" size={13} />{tgt ? `${tgt.name} ${tgt.healthPercent}%` : "procurando alvo"}</span>}
        {h.enabled && h.config.magicShooterEnabled && turnSpell && <span className="sh-pill on"><Icon name="zap" size={13} />{turnSpell.words || turnSpell.name}</span>}
        {running && <span className="sh-pill on"><Icon name="route" size={13} />{PHASE_LABEL[a!.phase] ?? a!.phase} · {a!.kills} kills</span>}
      </>
    );
  })();

  const bagPanels = session && scene && (
    <>
      <StatusPanel session={session} />
      <InventoryPanel session={session} scene={scene} onItemMenu={onItemMenu} onUse={useThing} onTap={tapThing} resolveDragged={resolveDragged} onDropMove={moveDrop} />
      {containers.map((c) => <ContainerPanel key={c.id} container={c} session={session} scene={scene} onItemMenu={onItemMenu} onUse={useThing} onTap={tapThing} resolveDragged={resolveDragged} onDropMove={moveDrop} />)}
    </>
  );
  const morePanels = session && scene && (
    <>
      <VipPanel session={session} />
      <OptionsPanel ambient={ambient} onAmbient={changeAmbient}
        mouse={mobile ? undefined : { preset: mousePreset, onPreset: changeMousePreset }} />
      <HotkeysPanel session={session} onChange={saveHotkeys} />
      <LootFilterPanel session={session} scene={scene} />
    </>
  );

  return (
    <main className={`screen screen-game shell${mobile ? " mobile" : ""}${mapFull && !mobile ? " full" : ""}`}>
      {!mobile && session && (
        <Sidebar session={session} online={isOnline} tab={rightTab} onTab={(t) => { setRightTab(t); setMapFull(false); }} onHelper={() => openHelper()} onBugReport={() => setBugReportOpen(true)} onLeave={leave} />
      )}
      <div className="sh-main">
        {!mobile && (
          <header className="sh-head">
            <span className="sh-title sh-display">{running ? "CAÇADA" : "ELYSERA"}</span>
            {isOnline && (running
              ? <span className="sh-pill ok" data-testid="hunt-state">{PHASE_LABEL[a!.phase] ?? a!.phase}{huntName ? ` · ${huntName}` : ""}</span>
              : <span className="sh-pill off">Parado</span>)}
            <span className="hud-name" hidden>{character?.name ?? "—"}</span>
            {stats && isOnline && (
              <span className="hud-stats" data-testid="hud-stats">
                HP {stats.health}/{stats.maxHealth} · MP {stats.mana}/{stats.maxMana} · Lv {stats.level} · {pos?.x},{pos?.y},{pos?.z}
              </span>
            )}
            <span className={`hud-state hud-state-${game.state}`} data-testid="session-state">{game.state}{game.detail ? ` — ${game.detail}` : ""}</span>
            <span className="sh-spacer" />
            {stats && (
              <>
                <div className="sh-vital"><span className="sh-label">Vida</span><div className="sbar life"><i style={{ width: `${hp}%` }} /></div><span className="val">{hp}%</span></div>
                <div className="sh-vital"><span className="sh-label">Mana</span><div className="sbar mana"><i style={{ width: `${mp}%` }} /></div><span className="val">{mp}%</span></div>
                {session && <ConditionIcons session={session} />}
              </>
            )}
          </header>
        )}
        <div className="sh-content">
          <div className="sh-left">
            <div className="map-card sh-card">
              <div className="map-host" ref={host} data-testid="map-host" onMouseDown={onMapMouseDown} onTouchStart={onMapTouchStart} onContextMenu={onMapContextMenu} onDragOver={acceptItemDrag} onDrop={onMapDrop}
                onMouseMove={mobile ? undefined : (e) => rendererRef.current?.setHoverPoint(canvasPoint(e))} onMouseLeave={() => rendererRef.current?.setHoverPoint(null)} />
              {!mobile && pos && isOnline && <div className="map-pos sh-glass">{pos.x}, {pos.y}, {pos.z}</div>}
              {!mobile && session && isOnline && <div className="map-mini"><MinimapPanel session={session} version={game.version} /></div>}
              {mobile && session && isOnline && <MobileChip session={session} pills={mobilePills} />}
              {mobile && session && isOnline && <Rail panel={panel} unread={unread} mini={<MinimapPanel session={session} version={game.version} />} onPanel={setPanel} />}
              {mobile && session && isOnline && <TouchStick session={session} />}
              {/* tracker do bestiario: janelinha sobre o mapa, o jogador arrasta para onde quiser */}
              {session && scene && isOnline && <BestiaryTrackerPanel session={session} scene={scene} />}
              {session && scene && isOnline && <PreyTrackerPanel session={session} scene={scene} />}
              {session && scene && isOnline && <QuestTrackerPanel session={session} />}
              {/* Hunting Analyser pendurado: celular (sem os cards) e mapa em tela cheia; so' com a cacada ligada */}
              {session && isOnline && (mobile || mapFull) && <HuntTrackerPanel session={session} />}
              {mobile && session && isOnline && <TapModes mode={tapMode} onMode={(m) => { setUseWith(null); setTapMode(m); }} />}
              {useWith && (
                <button type="button" className="use-with-hint sh-pill on" data-testid="use-with-hint" onClick={() => setUseWith(null)}>
                  Usar {useWith.type.name || useWith.id} com ... (toque no alvo)
                </button>
              )}
              {mobile && session && isOnline && (
                <div className="m-actions">
                  <button type="button" className={`m-attack${session.player.attackingId ? " on" : ""}`} data-testid="attack-button" aria-label="atacar o mais perto" onPointerDown={(e) => { e.preventDefault(); attackNearest(); }}><Icon name="sword" size={30} /></button>
                  {scene && <QuickHotkeys session={session} scene={scene} onTrigger={quick} onSaved={saveHotkeys} />}
                </div>
              )}
              {session && <ScreenMessages session={session} />}
      {/* janela modal do servidor: por cima de TUDO, inclusive das outras janelas —
          o script Lua fica parado esperando a resposta */}
      {session && <ModalDialogWindow session={session} />}
      {bugReportOpen && session && <BugReportDialog session={session} onClose={() => setBugReportOpen(false)} />}
      {session && scene && pendingMove && (
        <CountDialog item={pendingMove.item} max={pendingMove.max} scene={scene}
          onConfirm={(n) => { session.move(pendingMove.item, pendingMove.to, n); setPendingMove(null); }} onCancel={() => setPendingMove(null)} />
      )}
              {session && scene && session.npcChat.open && (
                <NpcDialog session={session} scene={scene} onFocusChange={(f) => { chatFocused.current = f; }} />
              )}
              {/* a loja e' resposta ao "trade" da conversa: tem que abrir SOBRE o mapa. Na coluna
                  da mochila ela ficava atras de uma aba (no celular, dentro da gaveta) e o
                  jogador clicava em trade e nao via nada acontecer. */}
              {session && scene && session.npcTrade && (
                <div className="npc-trade-float" data-testid="npc-trade-float" onMouseDown={(e) => e.stopPropagation()}>
                  <NpcTradeWindow session={session} scene={scene} />
                </div>
              )}
              {session && scene && session.stash.open && (
                <div className="stash-float" data-testid="stash-float" onMouseDown={(e) => e.stopPropagation()}>
                  <StashWindow session={session} scene={scene} resolveDragged={resolveDragged} />
                </div>
              )}
              {busy && <div className="overlay-status">{game.detail ?? game.state}</div>}
              {game.state === "error" && <div className="overlay-status overlay-error">{game.detail}</div>}
              {session && session.gifts.pending.length > 0 && <GiftButton session={session} />}
              {!mobile && session && (
                <div className="map-foot">
                  {helperPills}
                  <span className="sh-spacer" />
                  {running && <button type="button" className="sh-btn danger" data-testid="hunt-stop" onClick={() => session.autopilotStop()}><Icon name="stop" size={14} />Parar caçada</button>}
                  {!running && isOnline && <button type="button" className="sh-btn gold" data-testid="hunt-pick" onClick={() => setHuntsOpen(true)}><Icon name="play" size={14} />Escolher hunt</button>}
                  <button type="button" className="sh-btn icon" title={mapFull ? "Voltar ao painel" : "Mapa em tela cheia"} data-testid="map-full" onClick={() => setMapFull((v) => !v)}><Icon name={mapFull ? "collapse" : "expand"} size={16} /></button>
                </div>
              )}
            </div>
            {!mobile && !mapFull && session && scene && <StatTiles session={session} scene={scene} />}
            {!mobile && !mapFull && session && (
              <div className="chat-card sh-card">
                <ChatPanel session={session} focusRequest={chatFocus} onFocusChange={(f) => { chatFocused.current = f; }} />
              </div>
            )}
          </div>
          {!mobile && !mapFull && session && scene && (
            <aside className="sh-right" data-testid="side-panel">
              <div className="sh-rtabs">
                <button type="button" className={`sh-rtab${rightTab === "bag" ? " active" : ""}`} onClick={() => setRightTab("bag")}>Mochila</button>
                <button type="button" className={`sh-rtab${rightTab === "more" ? " active" : ""}`} onClick={() => setRightTab("more")}>Mais</button>
              </div>
              <div className="sh-rbody">
                {/* A aba "Automacao" saiu a pedido do Felipe (2026-09-12): o botao "Escolher hunt"
                    no pe' do mapa abre a mesma janela de hunts e o item Helper da sidebar abre o
                    Helper, entao a aba era um terceiro caminho para o que ja' estava na tela. O
                    HelperPanel ficou sem uso no desktop (o celular usa o HelperQuick da gaveta). */}
                {rightTab === "bag" && bagPanels}
                {rightTab === "more" && morePanels}
              </div>
            </aside>
          )}
        </div>
      </div>
      {mobile && session && scene && panel === "helper" && (
        <Drawer title="HELPER" icon="shield" onClose={() => setPanel(null)} head={
          <label className={`m-power${session.helper.enabled ? " on" : ""}`}><b>{session.helper.enabled ? "LIGADO" : "DESLIGADO"}</b><Switch checked={session.helper.enabled} data-testid="helper-master-quick" onCheckedChange={(v) => session.helper.setEnabled(v)} /></label>
        }>
          <HelperQuick session={session} scene={scene} onHunts={() => setHuntsOpen(true)} />
        </Drawer>
      )}
      {mobile && session && scene && panel === "bag" && <Drawer title="MOCHILA" icon="bag" slim onClose={() => setPanel(null)}>{bagPanels}</Drawer>}
      {mobile && session && scene && panel === "chat" && (
        <Drawer title="CHAT" icon="chat" onClose={() => setPanel(null)}>
          <ChatPanel session={session} focusRequest={chatFocus} onFocusChange={(f) => { chatFocused.current = f; }} />
        </Drawer>
      )}
      {mobile && session && scene && panel === "more" && (
        <Drawer title="MAIS" icon="more" onClose={() => setPanel(null)}>
          <HuntsPanel session={session} onOpen={() => setHuntsOpen(true)} />
          <div className="m-grid2">
            <button type="button" className="sh-btn" data-testid="character-button" disabled={!isOnline} onClick={() => session.openCharacterInfo()}><Icon name="user" />Personagem</button>
            <button type="button" className="sh-btn" data-testid="quests-button" disabled={!isOnline} onClick={() => session.requestQuestLog()}><Icon name="quest" />Quests</button>
            <button type="button" className="sh-btn" data-testid="prey-button" disabled={!isOnline} onClick={() => session.requestPrey()}><Icon name="prey" />Prey</button>
            <button type="button" className="sh-btn" data-testid="bestiary-button" disabled={!isOnline} onClick={() => session.requestBestiary()}><Icon name="beast" />Bestiário</button>
            <button type="button" className="sh-btn" data-testid="forge-button" disabled={!isOnline} onClick={() => session.openForge()}><Icon name="forge" />Forja</button>
            <button type="button" className="sh-btn" data-testid="proficiency-button" disabled={!isOnline} onClick={() => session.openProficiency()}><Icon name="proficiency" />Proficiência</button>
            <button type="button" className="sh-btn" data-testid="taskboard-button" disabled={!isOnline} onClick={() => session.openTaskBoard()}><Icon name="tasks" />Tarefas</button>
            <button type="button" className="sh-btn" data-testid="wheel-button" disabled={!isOnline} onClick={() => session.openWheel()}><Icon name="wheel" />Roda</button>
            <button type="button" className="sh-btn" data-testid="store-button" disabled={!isOnline} onClick={() => session.openStore()}><Icon name="store" />Loja</button>
            <button type="button" className="sh-btn" data-testid="blessings-button" disabled={!isOnline} onClick={() => session.requestBlessings()}><Icon name="bless" />Bless</button>
            <button type="button" className="sh-btn" data-testid="bugreport-button" disabled={!isOnline} onClick={() => setBugReportOpen(true)}><Icon name="flask" />Reportar bug</button>
            <button type="button" className="sh-btn" data-testid="dailyreward-button" disabled={!isOnline} onClick={() => session.openRewardWall()}><Icon name="coin" />Recompensa</button>
            <button type="button" className="sh-btn" data-testid="outfit-button" disabled={!isOnline} onClick={() => session.requestOutfit()}><Icon name="outfit" />Outfit</button>
          </div>
          {morePanels}
          <span className="hud-stats" data-testid="hud-stats" hidden>{stats && `HP ${stats.health}/${stats.maxHealth} · MP ${stats.mana}/${stats.maxMana} · Lv ${stats.level} · ${pos?.x},${pos?.y},${pos?.z}`}</span>
          <span className={`hud-state hud-state-${game.state}`} data-testid="session-state">{game.state}{game.detail ? ` — ${game.detail}` : ""}</span>
          <button type="button" className="sh-btn danger big" data-testid="leave-button" onClick={leave}><Icon name="logout" />Sair do jogo</button>
        </Drawer>
      )}
      {mobile && portrait && <RotateOverlay />}
      {session && scene && session.outfitWindow && <OutfitWindow session={session} scene={scene} />}
      {session && session.questLogOpen && <QuestLogWindow session={session} />}
      {session && scene && session.preyOpen && <PreyWindow session={session} scene={scene} />}
      {session && scene && session.bestiaryOpen && <BestiaryWindow session={session} scene={scene} />}
      {session && scene && session.characterOpen && <CharacterWindow session={session} scene={scene} />}
      {session && scene && session.market.open && <MarketWindow session={session} scene={scene} />}
      {session && scene && session.proficiency.open && <ProficiencyWindow session={session} scene={scene} />}
      {session && scene && session.taskBoard.open && <TaskBoardWindow session={session} scene={scene} />}
      {session && session.wheel.open && <WheelWindow session={session} />}
      {session && scene && session.store.open && <StoreWindow session={session} scene={scene} />}
      {session && session.blessings.open && <BlessingsWindow session={session} />}
      {session && scene && session.dailyReward.open && <DailyRewardWindow session={session} scene={scene} />}
      {session && scene && session.imbuing.open && <ImbuementWindow session={session} scene={scene} />}
      {session && scene && session.forge.open && <ForgeWindow session={session} scene={scene} />}
      {session && scene && <HelperWindow open={helperOpen} session={session} scene={scene} initialTab={helperTab} onClose={() => setHelperOpen(false)} />}
      {session && huntsOpen && <HuntsWindow session={session} onClose={() => setHuntsOpen(false)} />}
      {session && session.vocationOpen && <VocationWindow session={session} />}
      {session && scene && session.gifts.open && <GiftsWindow session={session} scene={scene} />}
      {menu && <ContextMenu x={menu.x} y={menu.y} entries={menu.entries} onClose={() => setMenu(null)} />}
      {loadingWorld && <LoadingOverlay full label="o jogo" detail={loadingDetail} />}
      {/* conexao caiu ou o servidor encerrou a sessao: quem decide o que fazer e' o jogador */}
      {dropped && <DroppedOverlay detail={game.detail} onReconnect={() => game.reconnect()} onLeave={leave} />}
      {/* a loja conta quantas ofertas ja' pintou enquanto o overlay segura a janela */}
      {pendingWindow && <LoadingOverlay label={HUD_WINDOW_LABEL[pendingWindow]} detail={(pendingWindow === "store" && session?.store.warmProgress) || ""} />}
      {session?.autopilot.phase === "loading" && <LoadingOverlay label={`a hunt${/(\d+)%/.test(session.autopilot.text) ? ` (${/(\d+)%/.exec(session.autopilot.text)![1]}%)` : ""}`} />}
    </main>
  );
}
