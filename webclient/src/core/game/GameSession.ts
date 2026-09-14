import type { IGameConnection } from "../net/IGameConnection";
import { FrameDecoder, FrameEncoder, FrameReader, type Inflate } from "../protocol/framing/FrameCodec";
import { randomXteaKey } from "../protocol/crypto/xtea";
import { buildLoginPacket } from "../protocol/LoginPacket";
import { GameParser, MessageMode, type TalkEvent, type ModalDialogData } from "../protocol/GameParser";
import { OutputMessage } from "../protocol/OutputMessage";
import { ClientOpcode, ThingMarker, serverOpcodeName } from "../protocol/opcodes";
import { ThingCategory } from "../assets/ThingTypes";
import type { ThingTypes } from "../assets/ThingTypes";
import { GameMap } from "./GameMap";
import { LocalPlayer } from "./LocalPlayer";
import { LootFilter } from "./LootFilter";
import { DIRECTION_DELTA, Direction, isDiagonal, positionEquals, type DirectionValue, type Position, type RouteNode } from "./Position";
import { EventBus } from "../events/EventBus";
import { Chat } from "./Chat";
import { talkColor, talkDuration, talkHeader, talkOnMap } from "./Talk";
import { ScreenMessages } from "./ScreenMessages";
import { NpcChat, NpcButtonId, semChaves } from "./NpcChat";
import { Proficiency, type PerkChoice } from "./Proficiency";
import { TaskBoardState, type Difficulty, type PrefList, type TalismanTrack, type TaskTab } from "./TaskBoard";
import { WheelState, VESSEL_COUNT, WHEEL_SLOTS, type WheelTab } from "./Wheel";
import type { Container } from "./Container";
import { findPath, knownPrefix, classifyStep } from "./Pathfinder";
import { Hotkeys, type Hotkey } from "./Hotkeys";
import type { NpcTradeOffer, VipEntry } from "../protocol/GameParser";
import type { Outfit, OutfitWindowData } from "./Outfit";
import { encodeAimAtTarget, encodeStashStow, encodeStashWithdraw, encodeForgeHistory, encodeForgeRequest, encodeApplyImbuement, encodeClearImbuement, encodeImbuementAction, encodeBuyStoreOffer, encodeOpenStore, encodeOpenTransactionHistory, encodeRequestTransactionHistory, encodeStoreOffers, encodeMarketAcceptOffer, encodeMarketBrowse, encodeMarketCancelOffer, encodeMarketCreateOffer, encodeCharacterInfoRequest, encodeBestiaryOverview, encodeBestiarySearch, encodeBestiaryTracker, encodeBuyCharmRune, encodeChangeOutfit, encodePreyAction, encodeToggleMount, encodeTrackedQuests, encodeReportBug, encodeQuickLootBlackWhitelist, QUICKLOOT_SKIPPED } from "../protocol/ClientMessages";
import { Bestiary } from "./Bestiary";
import { CharacterInfo } from "./CharacterInfo";
import { Market, MarketRequest } from "./Market";
import { Store, StoreAction } from "./Store";
import { Blessings } from "./Blessings";
import { Stash, StashAction, SUPPLY_STASH_ITEM } from "./Stash";
import { HuntAnalyser } from "./Analysers";
import { DailyReward, OPEN_FROM_SHRINE } from "./DailyReward";
import { HUD_WINDOW_TIMEOUT_MS, hudWindowReady, type HudWindow } from "./HudWindows";
import { HelperEngine } from "../helper/HelperEngine";
import { Imbuing } from "./Imbuement";
import { Forge, ForgeAction } from "./Forge";
import { Prey } from "./Prey";
import { ItemPrices, lootFrameTier, lootMessageColor, type LootTier } from "./ItemValue";
import { QuestLog } from "./QuestLog";
import type { Creature, Item, Thing } from "./Thing";
import type { ILogger } from "@/shared/logger";

export type SessionState = "idle" | "connecting" | "handshake" | "pending" | "online" | "closed" | "error";

export type GameSessionEvents = {
  state: [SessionState, string | undefined];
  /** qualquer mudanca de modelo que a UI mostra (chat, containers, inventario, alvo, stats) */
  changed: [];
  stats: [];
  map: [];
  /** texto de status (MessageStatus/Failure) para a barra inferior */
  status: [string];
  /** mudou algum rotulo sobre o mapa (game_textmessage) */
  screen: [];
  /** opcode estendido do servidor (0x32): opcode + texto */
  extended: [number, string];
};

/** opcode estendido do autopilot (scripts/systems/autopilot.lua) */
export const AUTOPILOT_OPCODE = 118;
/** opcode estendido da escolha de vocacao da Newhaven (quests/newhaven/creaturescripts_vocation_opcode.lua) */
export const VOCATION_OPCODE = 117;
/** opcode estendido que pede a janela da forja (scripts/creaturescripts/others/forge_open.lua) */
export const FORGE_OPCODE = 119;
/** opcode estendido dos presentes (data/scripts/creaturescripts/custom/level_reward_gift.lua) */
export const GIFTS_OPCODE = 56;
/** opcode estendido do Task Board (data/scripts/creaturescripts/custom/taskboard.lua) */
export const TASKBOARD_OPCODE = 115;
/** media das vendas do market por item (o market_avg_prices.lua responde em pedacos) */
export const MARKET_AVG_OPCODE = 112;
export type Gift = { key: "pouch" } | { key: "exercise"; recommended: number; charges: number };
export interface GiftsState {
  /** pendentes, na ordem do servidor */
  pending: Gift[];
  /** janela de presentes aberta */
  open: boolean;
  /** ate' quando a purse pisca (recebeu algo) */
  purseFlashUntil: number;
  /** o servidor ja' mandou a lista pelo menos uma vez nesta sessao */
  loaded: boolean;
}
/** "gifts|exercise:4:5000;pouch" -> lista */
export function parseGifts(buf: string): Gift[] {
  const out: Gift[] = [];
  for (const e of buf.split(";")) {
    const [key, a, b] = e.split(":");
    if (key === "pouch") out.push({ key: "pouch" });
    else if (key === "exercise") out.push({ key: "exercise", recommended: Number(a) || 1, charges: Number(b) || 500 });
  }
  return out;
}
export interface AutopilotHunt {
  key: string;
  name: string;
  minLevel: number;
  maxLevel: number;
  town: string;
  description: string;
  monsters: string[];
}
export interface AutopilotState {
  phase: string;
  text: string;
  target: string;
  kills: number;
  gold: number;
  /** hunt em andamento (key), vazia quando parado */
  hunt: string;
  hunts: AutopilotHunt[];
  /** nodes da rota (coordenadas da instancia), mandados pelo servidor ao entrar */
  route: RouteNode[];
  updatedAt: number;
}

/** um registro do "hunts|..." do servidor: campos separados por TAB (o formato antigo "key=nome" tambem passa) */
/**
 * Estado do autopilot (opcode 118): `state|<fase>|<texto>|<alvo>|<kills>|<ouro>|<hunt>`.
 *
 * O servidor ANTIGO mandava a contagem de potions entre kills e ouro — um campo a
 * mais. Ler os DOIS formatos e' o que deixa client e servidor subirem em horas
 * diferentes sem quebrar: com o campo extra, `hunt` caia em cima do numero do ouro,
 * a janela Hunts perdia a hunt em andamento e o botao de parar sumia.
 */
export function parseAutopilotState(parts: string[]): { phase: string; text: string; target: string; kills: number; gold: number; hunt: string | undefined } {
  const comPotions = parts.length >= 8;
  const phase = parts[1] ?? "stopped";
  return {
    phase,
    text: parts[2] ?? "",
    target: parts[3] ?? "",
    kills: Number(parts[4] ?? 0),
    gold: Number(parts[comPotions ? 6 : 5] ?? 0),
    hunt: phase === "stopped" ? "" : parts[comPotions ? 7 : 6],
  };
}

/** uma pagina do catalogo: `hunts|<i>/<n>|<entradas>` (ou o formato antigo `hunts|<entradas>` = pagina unica) */
export function parseAutopilotHuntsPage(parts: string[]): { page: number; total: number; hunts: AutopilotHunt[] } {
  const m = /^(\d+)\/(\d+)$/.exec(parts[1] ?? "");
  const body = (m ? parts.slice(2) : parts.slice(1)).join("|");
  const hunts = body.split(";").filter(Boolean).map(parseAutopilotHunt).filter((h): h is AutopilotHunt => !!h);
  return { page: m ? Number(m[1]) : 1, total: m ? Number(m[2]) : 1, hunts };
}

export function parseAutopilotHunt(entry: string): AutopilotHunt | undefined {
  if (entry.includes("\t")) {
    const [key = "", name = "", min = "0", max = "0", town = "", description = "", monsters = ""] = entry.split("\t");
    if (!key) return undefined;
    return { key, name, minLevel: Number(min) || 0, maxLevel: Number(max) || 0, town, description, monsters: monsters.split(",").map((m) => m.trim()).filter(Boolean) };
  }
  const i = entry.indexOf("=");
  if (i <= 0) return undefined;
  const raw = entry.slice(i + 1);
  const lv = /\s*\(lv (\d+)-(\d+)\)\s*$/.exec(raw);
  return { key: entry.slice(0, i), name: lv ? raw.slice(0, lv.index) : raw, minLevel: lv ? Number(lv[1]) : 0, maxLevel: lv ? Number(lv[2]) : 0, town: "", description: "", monsters: [] };
}

export interface GameSessionOptions {
  connection: IGameConnection;
  things: ThingTypes;
  inflate: Inflate;
  logger: ILogger;
  now?: () => number;
}

const WALK_OPCODE: Record<DirectionValue, number> = {
  [Direction.North]: ClientOpcode.WalkNorth,
  [Direction.East]: ClientOpcode.WalkEast,
  [Direction.South]: ClientOpcode.WalkSouth,
  [Direction.West]: ClientOpcode.WalkWest,
  [Direction.NorthEast]: ClientOpcode.WalkNorthEast,
  [Direction.SouthEast]: ClientOpcode.WalkSouthEast,
  [Direction.SouthWest]: ClientOpcode.WalkSouthWest,
  [Direction.NorthWest]: ClientOpcode.WalkNorthWest,
};

const TURN_OPCODE: Partial<Record<DirectionValue, number>> = {
  [Direction.North]: ClientOpcode.TurnNorth,
  [Direction.East]: ClientOpcode.TurnEast,
  [Direction.South]: ClientOpcode.TurnSouth,
  [Direction.West]: ClientOpcode.TurnWest,
};

/** byte do 0x64 (auto walk) por direcao */
const AUTOWALK_BYTE: Record<DirectionValue, number> = {
  [Direction.East]: 1, [Direction.NorthEast]: 2, [Direction.North]: 3, [Direction.NorthWest]: 4,
  [Direction.West]: 5, [Direction.SouthWest]: 6, [Direction.South]: 7, [Direction.SouthEast]: 8,
};

/** bigornas da Exaltation Forge (data/scripts/actions/objects/exaltation_forge.lua) */
const FORGE_ITEM_IDS = new Set([37122, 37128, 37129, 37131, 37132, 37133, 37153, 37157]);

/** objeto de market do datapack (items.xml "market", actions/objects/market.lua -> player:openMarket()) */
const MARKET_ITEM_ID = 12903;
/** item negociavel qualquer (sword) para o browse que abre o market sem objeto por perto */
const MARKET_PROBE_ITEM_ID = 3492;

/** modos de fala que o client manda no 0x96 (SpeakClasses do Canary) */
export const TalkMode = { Say: 1, Whisper: 2, Yell: 3, PrivateTo: 5, Channel: 7, NpcTo: 12 } as const;

/**
 * Uma sessao com o game server: liga transporte, framing, handshake (challenge ->
 * login RSA -> XTEA + sequencia) e parser ao modelo (GameMap/LocalPlayer/Chat/
 * containers) e oferece as acoes do jogador. O servidor e' a autoridade: o
 * prewalk so' anima o passo antes da confirmacao (0x6D) e desfaz no cancel (0xB5).
 */
export class GameSession {
  readonly map = new GameMap();
  readonly player = new LocalPlayer();
  /** itens que a Loot Pouch / quick loot deixam no corpo (por personagem, no localStorage) */
  readonly lootFilter = new LootFilter();
  readonly chat = new Chat();
  /** rotulos sobre o mapa (look verde, aviso vermelho, status): game_textmessage */
  readonly screen = new ScreenMessages();
  readonly containers = new Map<number, Container>();
  readonly vip = new Map<number, VipEntry>();
  readonly hotkeys = new Hotkeys();
  /** loja de NPC aberta (0x7A) + o que o jogador tem para vender (0x7B) */
  npcTrade: (NpcTradeOffer & { goods: Map<number, number> }) | null = null;
  /** quest log + tracker (0xF0/0xF1/0xD0); `questLogOpen` = janela na tela */
  readonly questLog = new QuestLog();
  questLogOpen = false;
  /** bestiario + charms + tracker (0xD5..0xD9, 0xB9); `bestiaryOpen` = janela na tela */
  readonly bestiary = new Bestiary();
  bestiaryOpen = false;
  /** forja (0x86..0x8A); `forge.open` = janela na tela */
  readonly forge = new Forge();
  /** imbuement (0xEB/0xEC/0xED); `imbuing.open` = janela na tela */
  readonly imbuing = new Imbuing();
  /** blessings (0x9B/0x9C); `blessings.open` = janela na tela */
  readonly blessings = new Blessings();
  /** supply stash (0x29); `stash.open` = janela na tela, `stash.available` = pisando no tile do depot (0x2A) */
  readonly stash = new Stash();
  marketAvailable = false;
  /** Hunting Session / Loot / Supply Analyser (pacotes 0xCC/0xCE/0xCF/0xD1 + XP do 0xA0) */
  readonly hunt = new HuntAnalyser();
  /** reward wall (0xE4/0xE2/0xE5); `dailyReward.open` = janela na tela (a reward shrine abre sozinha) */
  readonly dailyReward = new DailyReward();
  /** loja (0xFB..0xFE); `store.open` = janela na tela */
  readonly store = new Store();
  /** market (0xF6..0xF9); `market.open` = janela na tela */
  readonly market = new Market();
  private readonly things: ThingTypes;
  /** Cyclopedia > Character (0xDA); `characterOpen` = janela na tela */
  readonly characterInfo = new CharacterInfo();
  characterOpen = false;
  /** prey (0xE8/0xE9); `preyOpen` = janela na tela */
  readonly prey = new Prey();
  preyOpen = false;
  /** janela de outfit aberta (0xC8); null = fechada */
  outfitWindow: OutfitWindowData | null = null;
  /** janela modal do servidor (0xFA): escolha de skill do monumento de treino, etc. */
  modalDialog: ModalDialogData | null = null;
  /** o servidor encerrou a sessao (0x14): logout de propria vontade, kick, treino offline */
  endedByServer = false;
  /** janela do HUD pedida e ainda nao pronta: a UI bloqueia tudo com o overlay de carregando */
  pendingWindow: HudWindow | null = null;
  /** Helper (port do mods/game_helper do .exe): cura/potions/shooter/auto target; roda so' online */
  /** estado do autopilot (o servidor caca com o personagem); alimentado pelo opcode 118 */
  /** janela de escolha de vocacao (Newhaven, altar do level 2): o servidor manda "show"/"hide" no opcode 117 */
  vocationOpen = false;
  /** presentes pendentes (caixinha dourada no canto do mapa); opcode 56 */
  readonly gifts: GiftsState = { pending: [], open: false, purseFlashUntil: 0, loaded: false };
  /** paginas do catalogo de hunts ainda chegando (opcode 118 "hunts|i/n|...") */
  private huntPages: AutopilotHunt[] = [];
  readonly autopilot: AutopilotState = { phase: "stopped", text: "", target: "", kills: 0, gold: 0, hunt: "", hunts: [], route: [], updatedAt: 0 };
  readonly helper: HelperEngine = new HelperEngine({
    now: () => this.now(),
    isOnline: () => this.isOnline,
    player: this.player,
    map: this.map,
    containers: this.containers,
    say: (words) => this.say(words),
    useOnSelf: (itemId) => this.useItemByIdWith(itemId, this.player),
    useItemById: (itemId) => this.useItemById(itemId),
    useItemByIdWith: (itemId, target) => this.useItemByIdWith(itemId, target),
    useItem: (item) => this.use(item),
    attack: (id) => this.attack(id),
    cancelAttackAndFollow: () => this.cancelAttackAndFollow(),
    changed: () => this.changed(),
    autopilotHunting: () => this.autopilotRunning,
    walk: (d) => this.walk(d),
    setChase: (on) => this.setFightModes(on ? 1 : 0, this.player.safeFight),
    autoWalkTo: (pos, opts) => this.autoWalkTo(pos, opts),
    stopWalking: () => this.stopWalking(),
    autopilotRoute: () => this.autopilot.route,
  });
  private pendingTimer: ReturnType<typeof setTimeout> | null = null;
  /** conversa com NPC (0x1C + falas NpcFrom/NpcTo) */
  readonly npcChat = new NpcChat();
  /** weapon proficiency (0xC4/0x5C/0xB3) */
  readonly proficiency = new Proficiency();
  /** task board: bounty/weekly/shop (opcode estendido 115) */
  readonly taskBoard = new TaskBoardState();
  /** precos por item (media do market + NPC do appearances): cor do loot e moldura do slot */
  readonly prices = new ItemPrices();
  /** wheel of destiny (0x5F/0xC5, acoes por 0x61/0x62/0xE7) */
  readonly wheel = new WheelState();
  readonly events = new EventBus<GameSessionEvents>();
  state: SessionState = "idle";
  /** loga todo opcode recebido/enviado (diagnostico; ligar pelo devtools: __game.traceOpcodes = true) */
  traceOpcodes = false;
  /** ultimos payloads decifrados (diagnostico/fixtures): ligar com __game.recordPayloads = true */
  recordPayloads = false;
  readonly recordedPayloads: Uint8Array[] = [];
  /** com recordPayloads: cada opcode parseado com o payload e o intervalo dele (fixtures fatiadas por opcode) */
  readonly recordedOpcodes: Array<{ payload: Uint8Array; opcode: number; offset: number; length: number }> = [];
  private recording: Uint8Array | null = null;
  private readonly encoder = new FrameEncoder();
  private readonly decoder: FrameDecoder;
  private readonly reader = new FrameReader();
  private readonly parser: GameParser;
  private readonly connection: IGameConnection;
  private readonly logger: ILogger;
  private readonly now: () => number;
  private sessionKey = "";
  private characterName = "";
  private pingTimer: ReturnType<typeof setInterval> | null = null;
  private unknownOpcodes = new Set<number>();
  private attackSeq = 0;
  private autoWalkPath: DirectionValue[] | null = null;
  /** New Walking (OTCv8): geracao do walk (o servidor sobe no cancel e devolve no 0x47) */
  private walkId = 0;
  /** passos previstos permitidos na fila (g_game.setWalkMaxSteps(2) no features.lua) */
  private readonly walkMaxSteps = 2;

  constructor(opts: GameSessionOptions) {
    this.connection = opts.connection;
    this.logger = opts.logger;
    this.now = opts.now ?? (() => Date.now());
    this.decoder = new FrameDecoder(opts.inflate);
    this.things = opts.things;
    this.parser = new GameParser({
      map: this.map,
      player: this.player,
      things: opts.things,
      now: this.now,
      otcr: true, // OS 11 (LoginPacket.PROTOCOL.os): o servidor fala o wire OTCR
      characterInfo: this.characterInfo,
      events: {
        onNewCancelWalk: (dir) => this.cancelWalk(dir),
        onVipAdd: (e) => { this.vip.set(e.id, e); this.changed(); },
        onVipState: (id, status) => { const e = this.vip.get(id); if (e) { e.status = status; this.changed(); } },
        onOpenNpcTrade: (t) => { this.npcTrade = { ...t, goods: new Map() }; this.changed(); },
        onPlayerGoods: (goods) => { if (this.npcTrade) { this.npcTrade.goods = new Map(goods.map((g) => [g.itemId, g.amount])); this.changed(); } },
        onCloseNpcTrade: () => { this.npcTrade = null; this.changed(); },
        onExtendedOpcode: (op, buf) => this.onExtendedOpcode(op, buf),
        onOpenOutfitWindow: (d) => { this.outfitWindow = d; this.changed(); },
        onModalDialog: (d) => { this.modalDialog = d; this.changed(); },
        onQuestLog: (q) => { this.questLog.setQuests(q); this.questLogOpen = true; this.changed(); },
        onQuestLine: (id, m) => { this.questLog.setLine(id, m); this.changed(); },
        onQuestTracker: (r, m) => { this.questLog.setTracked(r, m); this.changed(); },
        onQuestTrackerUpdate: (m) => { this.questLog.updateTracked(m); this.changed(); },
        onPreyData: (slot) => { this.prey.setSlot(slot); this.changed(); },
        onPreyTimeLeft: (id, t) => { this.prey.setTimeLeft(id, t); this.changed(); },
        onPreyPrices: (p, wc, d) => { this.prey.setPrices(p, wc, d); this.changed(); },
        onResourceBalance: () => this.changed(),
        onBestiaryClasses: (c) => { this.bestiary.setClasses(c); this.changed(); },
        onCharacterInfo: () => this.changed(),
        onMarketEnter: (n, items) => { this.market.enter(n, items); this.changed(); },
        onWeaponProficiency: (weaponId, experience, perks, mods) => { this.proficiency.setWindow(weaponId, experience, perks, mods); this.changed(); },
        onWeaponProficiencyExperience: (weaponId, experience, upgrade) => { this.proficiency.setExperience(weaponId, experience, upgrade); this.changed(); },
        onWheelData: (d) => { this.wheel.setData(d); this.changed(); },
        onWheelGemRevealed: (gemIndex) => { this.wheel.revealedGem = gemIndex; this.changed(); },
        onForgeConfig: (c) => { this.forge.setConfig(c); this.changed(); },
        onOpenForge: (d) => { this.forge.setData(d); this.changed(); },
        onForgeHistory: (p, l, e) => { this.forge.setHistory(p, l, e); this.changed(); },
        onCloseForge: () => { this.forge.close(); this.changed(); },
        onForgeResult: (r) => { this.forge.setResult(r); this.changed(); },
        onImbuementWindow: (d) => { this.imbuing.set(d); this.changed(); },
        onCloseImbuementWindow: () => { this.imbuing.close(); this.changed(); },
        onImbuementResult: (m) => { this.imbuing.message = m; this.chat.push("server", "info", m, this.now()); this.changed(); },
        onSupplyStash: (entries) => { this.stash.set(entries); this.changed(); },
        // saiu do tile do depot: guardar/retirar passam a dar "You can't use stash right now" — fecha como o stash.lua
        onSpecialContainers: (stash, market) => { this.stash.available = stash; this.marketAvailable = market; if (!stash && this.stash.open) this.stash.close(); this.changed(); },
        onBlessings: (bits, state) => { this.blessings.setStatus(bits, state); this.changed(); },
        onBlessDialog: (d) => { this.blessings.setDialog(d); this.changed(); },
        onDailyReward: (d) => { this.dailyReward.setData(d); this.changed(); },
        onOpenRewardWall: (w) => { this.dailyReward.setWall(w); this.changed(); },
        onCloseRewardWall: () => { this.dailyReward.close(); this.changed(); },
        onRewardHistory: (h) => { this.dailyReward.setHistory(h); this.changed(); },
        onStoreInit: (url, packet) => { this.store.imagesUrl = url; this.store.coinsPacketSize = packet; },
        onStoreCategories: (c) => { this.store.setCategories(c); this.changed(); },
        onStorePage: (p) => { this.store.setPage(p); this.changed(); },
        onStoreHistory: (page, pages, entries) => { this.store.history = { page, pages, entries }; this.changed(); },
        onStorePurchase: (m) => { this.store.purchaseMessage = m; this.store.purchaseRequest = null; this.changed(); },
        onStoreError: (type, message) => { this.store.lastError = { type, message }; this.store.loading = false; this.changed(); },
        onStoreRequestPurchaseData: (offerId, type) => { this.store.purchaseRequest = { offerId, type }; this.changed(); },
        onCoinBalance: (c, t, a) => { this.store.setCoins(c, t, a); this.changed(); },
        onCoinBalanceUpdating: (u) => { this.store.updating = u; this.changed(); },
        onMarketLeave: () => { this.market.leave(); this.changed(); },
        onMarketDetail: (d) => { this.market.setDetail(d); this.changed(); },
        onMarketOffers: (r, id, t, buy, sell) => { this.market.setOffers(r, id, t, buy, sell); this.changed(); },
        onCharacterInfoError: (t, e) => { this.chat.push("server", "warning", `Character info ${t}: erro ${e}`, this.now()); this.changed(); },
        onBestiaryOverview: (n, e, p) => { this.bestiary.setOverview(n, e, p); this.changed(); },
        onBestiaryMonster: (m) => { this.bestiary.setMonster(m); this.changed(); },
        onBestiaryCharms: (cost, charms, slots, finished) => { this.bestiary.setCharms(cost, charms, slots, finished); this.changed(); },
        onBestiaryTracker: (boss, list) => { this.bestiary.setTracker(boss, list); this.changed(); },
        // estagio novo / eco do tracker: a ficha em cache envelheceu — recarrega se estiver na tela
        onBestiaryEntryChanged: (raceId) => { if (this.bestiary.monsters.delete(raceId) && this.bestiaryOpen) this.requestBestiaryMonster(raceId); this.changed(); },
        onNpcChatWindow: (d) => {
          if (d) {
            this.npcChat.setWindow(d, this.now());
            const npc = d.npcIds.map((id) => this.map.getCreatureById(id)).find((c) => c);
            if (npc) this.npcChat.npcName = npc.name;
          } else this.npcChat.close(this.now(), false);
          this.changed();
        },
        onWalkId: (id) => { this.walkId = id; },
        onFeatures: (f) => this.logger.info(`features do servidor: ${[...f].join(",")}`),
        onChallenge: (ts, rand) => this.sendLogin(ts, rand),
        onPendingGame: () => { this.setState("pending"); this.send(new OutputMessage(2).addU8(ClientOpcode.EnterGame).toBytes()); },
        onEnterGame: () => { this.setState("online"); this.hunt.start(this.now()); this.sendAimAtTarget(true); this.lootFilter.load(this.player.id); this.sendLootFilter(); this.sendExtendedOpcode(MARKET_AVG_OPCODE, "get"); },
        onLoginSuccess: (id) => this.logger.info(`login ok, player id ${id}`),
        onLoginError: (m) => { this.chat.push("server", "warning", m, this.now()); this.setState("error", m); },
        onLoginAdvice: (m) => this.chat.push("server", "info", m, this.now()),
        onLoginWait: (m, s) => this.setState("error", `${m} (${s}s)`),
        onSessionEnd: (reason) => { this.endedByServer = true; this.setState("closed", `sessao encerrada (${reason})`); },
        onPing: () => this.send(new OutputMessage(2).addU8(ClientOpcode.PingBack).toBytes()),
        onTextMessage: (mode, text) => {
          const where = this.chat.addMessage(mode, text, this.now());
          // o mesmo texto vai para o console E para o rotulo da tela (quando o modo tem um)
          if (this.screen.display(mode, text, this.now(), (id) => this.itemNameColor(id))) this.events.emit("screen");
          if (where === "status") this.events.emit("status", text);
          // o Canary NAO reenvia o 0x29 depois de guardar (so' depois de retirar): ao ver o
          // "Stowed N object(s)." com a janela aberta, usa a stash de novo para pegar a lista nova
          if (this.stash.open && /^Stowed \d+ objects?\.$/.test(text)) this.refreshStash();
          this.changed();
        },
        onTalk: (t: TalkEvent) => {
          // o NPC marca com {} a palavra que ele entende. No console e no balao sobre
          // a cabeca dele isso e' so' sujeira (o cliente de PC tambem tira); a janela
          // de conversa recebe o texto CRU, que e' onde a palavra vira botao.
          const deNpc = t.mode === MessageMode.NpcFrom || t.mode === MessageMode.NpcFromStartBlock;
          const limpo = deNpc ? semChaves(t.text) : t.text;
          this.chat.addTalk(t.mode, t.name, t.level, limpo, t.channelId, this.now());
          // o que e' falado tem que APARECER na tela, nao so' no console
          if (t.position && talkOnMap(t.mode)) {
            this.map.addStaticText(t.position, t.name, t.mode, talkHeader(t.name, t.mode), talkColor(t.mode), limpo, this.now() + talkDuration(limpo, t.mode));
            this.events.emit("map");
          }
          // fala de NPC entra na conversa, mas NUNCA abre a janela: quem abre e' o 0x1C
          if (deNpc) {
            this.npcChat.addNpcLine(t.name, t.text, this.now());
          }
          this.changed();
        },
        onMapDescription: () => this.events.emit("map"),
        onStatsChanged: () => { this.hunt.onExperience(this.player.stats.experience); this.events.emit("stats"); this.changed(); },
        onImpactTracker: (t, amount) => { this.hunt.addImpact(t, amount); },
        onSupplyTracker: (id) => { this.hunt.addSupply(id); this.changed(); },
        onLootTracker: (item, name) => { this.hunt.addLoot(item.id, name, Math.max(1, item.count)); this.changed(); },
        onKillTracker: (name, outfit) => { this.hunt.addKill(name, outfit.lookType); this.changed(); },
        onDeath: () => { this.chat.push("server", "warning", "Voce morreu.", this.now()); this.changed(); },
        onCancelWalk: (dir) => this.cancelWalk(dir),
        onWalkWait: (ms) => { this.player.walkLockedUntil = this.now() + ms; },
        onLocalPlayerMoved: () => { this.continueAutoWalk(); if (this.stash.open) this.stash.close(); }, // a stash fecha ao andar (stash.lua onPositionChange)
        onOpenContainer: (c) => { this.containers.set(c.id, c); this.changed(); },
        onCloseContainer: (id) => { this.containers.delete(id); this.changed(); },
        onContainerAddItem: (id, slot, item) => { this.containers.get(id)?.onAddItem(item, slot); this.changed(); },
        onContainerUpdateItem: (id, slot, item) => { this.containers.get(id)?.onUpdateItem(slot, item); this.changed(); },
        onContainerRemoveItem: (id, slot, last) => { this.containers.get(id)?.onRemoveItem(slot, last); this.changed(); },
        onInventoryChange: () => this.changed(),
        onChannelList: (list) => { this.chat.channels = list; this.chat.version++; this.changed(); },
        // canais que o servidor abre sozinho no login (World Chat, Advertising...) NAO roubam a
        // aba ativa: senao o "hi" para o NPC ia parar no canal de anuncios ("one offer in two minutes")
        onOpenChannel: (id, name) => { this.chat.openChannel(id, name, this.pendingJoins.delete(id)); this.changed(); },
        onOpenPrivateChannel: (name) => { this.chat.openPrivate(name, true); this.changed(); },
        onCloseChannel: (id) => { this.chat.closeChannel(id); this.changed(); },
        onClearTarget: (seq) => {
          if (seq === 0 || seq === this.attackSeq) { this.player.attackingId = 0; this.player.followingId = 0; }
          this.changed();
        },
        onPlayerModes: () => this.changed(),
        onOpcode: (opcode, offset, length) => {
          if (this.traceOpcodes) this.logger.debug(`<- ${serverOpcodeName(opcode)} @${offset} (${length} bytes)`);
          if (this.recording) { this.recordedOpcodes.push({ payload: this.recording, opcode, offset, length }); if (this.recordedOpcodes.length > 2048) this.recordedOpcodes.shift(); }
        },
        onUnknownOpcode: (opcode, offset, payload, trace) => {
          if (!this.unknownOpcodes.has(opcode)) {
            this.unknownOpcodes.add(opcode);
            const lo = Math.max(0, offset - 64);
            const hex = Array.from(payload.subarray(lo, Math.min(payload.length, offset + 40)), (b) => b.toString(16).padStart(2, "0")).join(" ");
            this.logger.warn(`opcode nao portado ${serverOpcodeName(opcode)} @${offset}/${payload.length}; resto do pacote descartado [antes: ${trace}] bytes[${lo}..]: ${hex}`);
          }
        },
      },
    });
  }

  // ------------------------------------------------------------------ conexao
  async connect(url: string, sessionKey: string, characterName: string): Promise<void> {
    this.sessionKey = sessionKey;
    this.characterName = characterName;
    this.setState("connecting");
    await this.connection.connect(url, {
      onOpen: () => this.setState("handshake"),
      onMessage: (chunk) => this.onChunk(chunk),
      /**
       * O socket sempre fecha DEPOIS do 0x14 do servidor, e o motivo dele ("1000", o
       * codigo do WebSocket) sobrescrevia o "sessao encerrada" — a tela de jogo entao
       * achava que a conexao tinha caido e reconectava em 2 s. Isso desfazia todo
       * logout de proposito: usar a estatua de treino deslogava e o client voltava
       * sozinho, cancelando o offline training.
       */
      onClose: (reason) => { this.stopPing(); if (this.state !== "error") this.setState("closed", this.endedByServer ? "sessao encerrada" : reason); },
      onError: (e) => this.setState("error", e.message),
    });
  }

  disconnect(): void {
    this.stopPing();
    if (this.connection.isOpen && this.state === "online") {
      // manda o logout e da' tempo de o servidor processar antes de derrubar o socket;
      // fechar na hora deixava o personagem "online" ate' o kick por timeout
      this.send(new OutputMessage(2).addU8(ClientOpcode.LeaveGame).toBytes());
      this.state = "closed";
      setTimeout(() => this.connection.close(), 300);
      return;
    }
    this.connection.close();
  }

  get isOnline(): boolean { return this.state === "online"; }

  /** fatias (opcode + corpo) dos opcodes pedidos, em base64 — fixture de teste sem o resto do pacote */
  recordedSlices(opcodes: number[]): string[] {
    return this.recordedOpcodes.filter((r) => opcodes.includes(r.opcode)).map((r) => {
      const bytes = r.payload.subarray(r.offset, r.offset + r.length);
      let str = ""; for (const b of bytes) str += String.fromCharCode(b);
      return btoa(str);
    });
  }

  // ------------------------------------------------------------------ andar
  /**
   * Passo manual com New Walking (OTCv8): anima ja' e manda o 0x45 com a geracao
   * (walkId), a posicao de onde o passo parte e a direcao; ate' 2 passos previstos
   * na fila, o proximo liberado quando a animacao do atual termina (sem esperar o
   * 0x6D). O servidor confirma com 0x6D ou rejeita com 0x45 (+0x47).
   */
  walk(direction: DirectionValue, opts: { turnIfBlocked?: boolean } = {}): void {
    if (!this.isOnline) return;
    this.autoWalkPath = null;
    const p = this.player;
    if (!this.canWalk()) return;
    const from = p.visualPosition;
    const [dx, dy] = DIRECTION_DELTA[direction];
    const to = { x: from.x + dx, y: from.y + dy, z: from.z };
    const step = classifyStep(this.map, from, to);
    if (step === "blocked") {
      // parede/criatura na frente: como o walking.lua do .exe, nem vai ao servidor — o
      // client avisa e trava 100 ms (a UI polla por frame com a tecla segurada)
      this.failure("Sorry, not possible.");
      p.walkLockedUntil = this.now() + 100;
      // joystick do celular vira o personagem para o lado da parede (g_app.isMobile no .exe)
      if (opts.turnIfBlocked && direction !== p.direction && TURN_OPCODE[direction] !== undefined) this.turn(direction);
      return;
    }
    p.direction = direction;
    let flags = 0;
    if (step === "walkable") {
      // tile conhecido e andavel: preve o passo (prewalk)
      const duration = this.parser.stepDuration(p, to);
      p.walk = { from, to, direction, startedAt: this.now(), duration };
      p.lastStepDuration = duration;
      p.preWalks.push(to);
      p.predictedPosition = to;
      flags |= 0x01; // prewalk manual
    } else {
      // void ou mudanca de andar por elevacao: manda sem prever e espera o servidor
      p.walkLockedUntil = this.now() + 100;
    }
    const m = new OutputMessage(24).addU8(ClientOpcode.NewWalk).addU32(this.walkId).addU32(0);
    this.addPosition(m, from);
    m.addU8(flags).addU16(1).addU8(AUTOWALK_BYTE[direction]);
    this.send(m.toBytes());
  }

  /** mensagem de falha gerada pelo proprio client (mesmo caminho do 0xB4 Failure do servidor) */
  private lastFailure = { text: "", at: -Infinity };
  private failure(text: string): void {
    const now = this.now();
    // tecla segurada contra a parede: nao repete a linha no log a cada frame
    if (text === this.lastFailure.text && now - this.lastFailure.at < 300) return;
    this.lastFailure = { text, at: now };
    this.chat.addMessage(MessageMode.Failure, text, now);
    this.screen.displayFailure(text, now);
    this.events.emit("screen");
    this.events.emit("status", text);
    this.changed();
  }

  /** pode mandar o proximo passo manual? (a UI polla isto a cada frame com a tecla segurada) */
  canWalk(): boolean {
    const p = this.player;
    const now = this.now();
    if (now < p.walkLockedUntil) return false;
    if (p.preWalks.length >= this.walkMaxSteps) return false;
    // proximo passo liberado quando a animacao do atual termina (New Walking: sem esperar o
    // 0x6D); a diagonal anima em 1x mas custa 3x no servidor, entao o cooldown e' 3x
    if (p.walk && now - p.walk.startedAt < p.walk.duration * (isDiagonal(p.walk.direction) ? 3 : 1)) return false;
    return true;
  }

  private cancelWalk(direction: DirectionValue): void {
    const p = this.player;
    // desfaz so' o que era previsao do client
    if (p.preWalks.length > 0) {
      p.preWalks = [];
      p.predictedPosition = null;
      p.walk = null;
    }
    p.direction = direction;
    p.walkLockedUntil = this.now() + 250;
    this.autoWalkPath = null;
    this.events.emit("map");
  }

  turn(direction: DirectionValue): void {
    const opcode = TURN_OPCODE[direction];
    if (!this.isOnline || opcode === undefined) return;
    this.player.direction = direction;
    this.send(new OutputMessage(2).addU8(opcode).toBytes());
  }

  stopWalking(): void {
    if (!this.isOnline) return;
    this.autoWalkPath = null;
    this.send(new OutputMessage(2).addU8(ClientOpcode.Stop).toBytes());
  }

  /** click-to-walk: A* nos tiles conhecidos, manda o caminho inteiro no 0x64.
   *  `optimistic` (rota do Helper): tile nao visto conta como andavel e so' o trecho conhecido
   *  vai ao servidor; `quiet` nao pisca "There is no way." na tela */
  autoWalkTo(to: Position, opts: { optimistic?: boolean; quiet?: boolean } = {}): boolean {
    if (!this.isOnline) return false;
    const from = this.player.visualPosition;
    let path = findPath(this.map, from, to, 128, { optimistic: opts.optimistic === true });
    if (path && opts.optimistic) path = knownPrefix(this.map, from, path);
    if (!path || path.length === 0) { if (!opts.quiet) this.failure("There is no way."); return false; }
    this.autoWalkPath = path;
    const msg = new OutputMessage(8 + path.length).addU8(ClientOpcode.AutoWalk).addU8(Math.min(path.length, 255));
    for (const d of path.slice(0, 255)) msg.addU8(AUTOWALK_BYTE[d]);
    this.send(msg.toBytes());
    return true;
  }

  private continueAutoWalk(): void {
    if (!this.autoWalkPath) return;
    this.autoWalkPath.shift();
    if (this.autoWalkPath.length === 0) this.autoWalkPath = null;
  }

  // ------------------------------------------------------------------ combate
  attack(creatureId: number): void {
    if (!this.isOnline || creatureId === this.player.id) return;
    // atacar o mesmo alvo de novo cancela
    const target = creatureId === this.player.attackingId ? 0 : creatureId;
    if (target && this.player.followingId) this.player.followingId = 0;
    this.player.attackingId = target;
    if (target) this.attackSeq = target;
    this.send(new OutputMessage(12).addU8(ClientOpcode.Attack).addU32(target).addU32(this.attackSeq).toBytes());
    this.changed();
  }

  follow(creatureId: number): void {
    if (!this.isOnline || creatureId === this.player.id) return;
    const target = creatureId === this.player.followingId ? 0 : creatureId;
    if (target && this.player.attackingId) this.player.attackingId = 0;
    this.player.followingId = target;
    if (target) this.attackSeq = target;
    this.send(new OutputMessage(12).addU8(ClientOpcode.Follow).addU32(target).addU32(this.attackSeq).toBytes());
    this.changed();
  }

  cancelAttackAndFollow(): void {
    if (!this.isOnline) return;
    this.player.attackingId = 0;
    this.player.followingId = 0;
    this.send(new OutputMessage(2).addU8(ClientOpcode.CancelAttackAndFollow).toBytes());
    this.changed();
  }

  setFightModes(chase: number, safe: boolean, pvp = this.player.pvpMode): void {
    if (!this.isOnline) return;
    this.player.chaseMode = chase;
    this.player.safeFight = safe;
    this.player.pvpMode = pvp;
    this.send(new OutputMessage(5).addU8(ClientOpcode.ChangeFightModes).addU8(chase).addU8(safe ? 1 : 0).addU8(pvp).toBytes());
    this.changed();
  }

  // ------------------------------------------------------------------ coisas
  look(thing: Thing): void {
    if (!this.isOnline) return;
    if (thing.isCreature) { this.send(new OutputMessage(8).addU8(ClientOpcode.LookCreature).addU32(thing.id).toBytes()); return; }
    const m = new OutputMessage(16).addU8(ClientOpcode.Look);
    this.addPosition(m, thing.position);
    m.addU16(thing.id).addU8(thing.stackPos);
    this.send(m.toBytes());
  }

  /** usa um item; container abre no 1o id livre (ou por cima de `previous`, como o OTClient) */
  use(item: Item, previous?: Container): void {
    if (!this.isOnline) return;
    if (item.id === SUPPLY_STASH_ITEM) this.stashSource = { position: { ...item.position }, stackPos: item.stackPos, containerId: previous?.id };
    const m = new OutputMessage(16).addU8(ClientOpcode.UseItem);
    this.addPosition(m, item.position);
    m.addU16(item.id).addU8(item.stackPos).addU8(previous ? previous.id : this.findEmptyContainerId());
    this.send(m.toBytes());
  }

  useWith(item: Item, target: Thing): void {
    if (!this.isOnline) return;
    if (target.isCreature) {
      const m = new OutputMessage(16).addU8(ClientOpcode.UseOnCreature);
      this.addPosition(m, item.position);
      m.addU16(item.id).addU8(item.stackPos).addU32(target.id);
      this.send(m.toBytes());
      return;
    }
    const m = new OutputMessage(24).addU8(ClientOpcode.UseItemWith);
    this.addPosition(m, item.position);
    m.addU16(item.id).addU8(item.stackPos);
    this.addPosition(m, target.position);
    m.addU16(target.id).addU8(target.stackPos);
    this.send(m.toBytes());
  }

  move(thing: Thing, to: Position, count = 1): void {
    if (!this.isOnline || positionEquals(thing.position, to)) return;
    const m = new OutputMessage(20).addU8(ClientOpcode.Move);
    this.addPosition(m, thing.position);
    m.addU16(thing.isCreature ? ThingMarker.Creature : thing.id).addU8(thing.stackPos);
    this.addPosition(m, to);
    m.addU8(Math.max(1, Math.min(255, count)));
    this.send(m.toBytes());
  }

  rotate(item: Item): void {
    if (!this.isOnline) return;
    const m = new OutputMessage(12).addU8(ClientOpcode.RotateItem);
    this.addPosition(m, item.position);
    m.addU16(item.id).addU8(item.stackPos);
    this.send(m.toBytes());
  }

  closeContainer(id: number): void {
    if (!this.isOnline) return;
    this.send(new OutputMessage(3).addU8(ClientOpcode.CloseContainer).addU8(id).toBytes());
  }

  upContainer(id: number): void {
    if (!this.isOnline) return;
    this.send(new OutputMessage(3).addU8(ClientOpcode.UpContainer).addU8(id).toBytes());
  }

  /**
   * Vira a pagina de um container paginado (loot pouch e store inbox no Canary:
   * 32 slots por pagina, milhares de itens no total). O servidor responde com um
   * 0x6E novo do MESMO id, so' que com outro `firstIndex` — o container e' trocado
   * no lugar. Ele recusa indice que nao seja multiplo da capacidade ou que passe do
   * total (`Game::playerSeekInContainer`), entao a conta e' feita aqui.
   */
  seekInContainer(id: number, index: number): void {
    const container = this.containers.get(id);
    if (!this.isOnline || !container || !container.hasPages) return;
    const alvo = Math.max(0, Math.min(index, Math.max(0, container.size - 1)));
    const inicio = alvo - (alvo % container.capacity);
    if (inicio === container.firstIndex) return;
    this.send(new OutputMessage(6).addU8(ClientOpcode.SeekInContainer).addU8(id).addU16(inicio).addU8(0).toBytes());
  }

  private findEmptyContainerId(): number {
    for (let id = 0; id < 16; id++) if (!this.containers.has(id)) return id;
    return 0;
  }

  // ------------------------------------------------------------------ reward wall
  /**
   * 0xD8: abre a parede pelo botao do painel. Tocar numa reward shrine no mapa faz o
   * MESMO caminho no servidor (a action manda 0xE4 + 0xE2 sem pedido nenhum), entao a
   * janela tambem aparece sozinha — e' o `onOpenRewardWall` que a acende.
   */
  openRewardWall(): void {
    if (!this.isOnline) return;
    this.beginWindow("dailyreward");
    this.send(new OutputMessage(2).addU8(ClientOpcode.OpenRewardWall).toBytes());
  }
  closeRewardWall(): void { this.dailyReward.close(); this.changed(); }
  /** 0xD9: o servidor responde 0xE5 (ou um erro, se nao ha' nenhuma coleta ainda) */
  requestRewardHistory(): void {
    if (!this.isOnline) return;
    this.dailyReward.historyRequested = true;
    this.send(new OutputMessage(2).addU8(ClientOpcode.OpenRewardHistory).toBytes());
    this.changed();
  }
  /**
   * 0xDA: coleta o dia. `items` so' e' usado no dia de escolha (redeemMode 1); o byte de
   * origem e' INVERTIDO em relacao ao que o 0xE2 mandou (shrine = 0 aqui), como no mod
   * game_dailyreward do client. Depois da coleta pede a parede de novo, senao a tela
   * continua mostrando o estado de antes.
   */
  collectDailyReward(items: Array<{ itemId: number; count: number }> = []): void {
    if (!this.isOnline) return;
    const fromShrine = (this.dailyReward.wall?.bonusShrine ?? 0) === OPEN_FROM_SHRINE;
    const m = new OutputMessage(8 + items.length * 3).addU8(ClientOpcode.GetRewardDaily);
    m.addU8(fromShrine ? 0 : 1).addU8(items.length);
    for (const it of items) m.addU16(it.itemId).addU8(it.count);
    this.send(m.toBytes());
    this.send(new OutputMessage(2).addU8(ClientOpcode.OpenRewardWall).toBytes());
  }

  // ------------------------------------------------------------------ loja de NPC / VIP / hotkeys
  buyItem(itemId: number, subType: number, amount: number, ignoreCapacity = false, buyWithBackpack = false): void {
    if (!this.isOnline) return;
    this.send(new OutputMessage(8).addU8(ClientOpcode.BuyItem).addU16(itemId).addU8(subType).addU16(amount).addU8(ignoreCapacity ? 1 : 0).addU8(buyWithBackpack ? 1 : 0).toBytes());
  }

  sellItem(itemId: number, subType: number, amount: number, ignoreEquipped = true): void {
    if (!this.isOnline) return;
    this.send(new OutputMessage(8).addU8(ClientOpcode.SellItem).addU16(itemId).addU8(subType).addU16(amount).addU8(ignoreEquipped ? 1 : 0).toBytes());
  }

  closeNpcTrade(): void {
    if (!this.isOnline) return;
    this.send(new OutputMessage(2).addU8(ClientOpcode.CloseNpcTrade).toBytes());
    this.npcTrade = null;
    this.changed();
  }

  // ------------------------------------------------------------------ outfit
  /** pede a janela de outfit (0xD2); o servidor responde com o 0xC8 */
  requestOutfit(): void {
    if (!this.isOnline) return;
    this.beginWindow("outfit");
    this.send(new OutputMessage(2).addU8(ClientOpcode.RequestOutfit).toBytes());
  }

  /** confirma a janela: manda o 0xD3 e fecha (o servidor ecoa o 0x8E com o outfit novo) */
  changeOutfit(outfit: Outfit, mounted: boolean): void {
    if (!this.isOnline) return;
    const w = this.outfitWindow;
    this.send(encodeChangeOutfit(outfit, mounted, w?.familiar ?? 0, w?.mountColors ?? [0, 0, 0, 0]));
    this.outfitWindow = null;
    this.changed();
  }

  closeOutfitWindow(): void { this.outfitWindow = null; this.changed(); }

  /**
   * Resposta da janela modal (0xF9). O servidor SEMPRE espera uma: sem ela o script
   * Lua fica pendurado esperando o callback, entao fechar a janela responde com o
   * botao de escape que o proprio servidor indicou.
   */
  answerModal(button: number, choice: number): void {
    const d = this.modalDialog;
    this.modalDialog = null;
    if (!d || !this.isOnline) { this.changed(); return; }
    const m = new OutputMessage(8).addU8(ClientOpcode.AnswerModalDialog);
    m.addU32(d.id).addU8(button).addU8(choice);
    this.send(m.toBytes());
    this.changed();
  }

  closeModalDialog(): void {
    const d = this.modalDialog;
    if (d) this.answerModal(d.escapeButton, d.choices[0]?.id ?? 0);
  }

  /** monta/desmonta (0xD4) — o servidor responde "You are not mounted"/troca o outfit */
  toggleMount(mount = this.player.outfit.mount === 0): void {
    if (!this.isOnline) return;
    this.send(encodeToggleMount(mount));
  }

  // ------------------------------------------------------------------ quest log / tracker
  /** pede o quest log (0xF0); o 0xF0 de volta abre a janela */
  requestQuestLog(): void {
    if (!this.isOnline) return;
    this.beginWindow("quests");
    this.send(new OutputMessage(2).addU8(ClientOpcode.RequestQuestLog).toBytes());
  }
  requestQuestLine(questId: number): void { if (this.isOnline) this.send(new OutputMessage(4).addU8(ClientOpcode.RequestQuestLine).addU16(questId).toBytes()); }
  closeQuestLog(): void { this.questLogOpen = false; this.changed(); }
  /** troca a lista rastreada (0xD0); o servidor responde com a lista inteira */
  setTrackedMissions(missionIds: number[]): void { if (this.isOnline) this.send(encodeTrackedQuests(missionIds)); }
  toggleTrackedMission(missionId: number): void {
    const ids = this.questLog.trackedIds();
    const i = ids.indexOf(missionId);
    if (i >= 0) ids.splice(i, 1); else ids.push(missionId);
    this.setTrackedMissions(ids);
  }

  // ------------------------------------------------------------------ forja
  forgeFusion(itemId: number, tier: number, convergence: boolean, improveChance: boolean, tierLoss: boolean): void {
    if (this.isOnline) this.send(encodeForgeRequest(ForgeAction.Fusion, convergence, itemId, tier, itemId, improveChance, tierLoss));
  }
  forgeTransfer(donorId: number, tier: number, receiverId: number, convergence: boolean): void {
    if (this.isOnline) this.send(encodeForgeRequest(ForgeAction.Transfer, convergence, donorId, tier, receiverId));
  }
  /** 2 dust->sliver, 3 sliver->core, 4 aumentar limite de dust */
  forgeConvert(action: number): void { if (this.isOnline) this.send(encodeForgeRequest(action)); }
  forgeHistory(page = 0): void { if (this.isOnline) this.send(encodeForgeHistory(page)); }
  /**
   * Abre a janela da forja.
   *
   * O protocolo nao tem "pedir a forja": o 0x87 (lista de itens) so' sai quando o
   * jogador USA a bigorna. Por isso o servidor ganhou um pedido nosso pelo opcode
   * estendido 119 (creaturescripts/others/forge_open.lua), que chama o MESMO
   * `player:openForge()` da bigorna. Isso nao afrouxa regra: fundir e transferir ja'
   * valem de qualquer lugar — o servidor so' checa exaustao, espaco na mochila, os
   * itens e o custo, nunca distancia.
   *
   * A bigorna ao lado ainda e' usada como reserva, para o caso do servidor estar sem
   * o script (datapack antigo): o resultado e' o mesmo pacote.
   */
  openForge(): void {
    if (!this.isOnline) return;
    this.forge.open = true;
    this.sendExtendedOpcode(FORGE_OPCODE, "open");
    const p = this.player.visualPosition;
    for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
      const tile = this.map.getTile({ x: p.x + dx, y: p.y + dy, z: p.z });
      const item = tile?.things.find((t) => t.isItem && FORGE_ITEM_IDS.has(t.id));
      if (item && item.isItem) { this.use(item); break; }
    }
    this.changed();
  }
  /** a forja nao tem opcode de fechar no client: o servidor fecha com 0x89; aqui so' some da tela */
  closeForge(): void { this.forge.hide(); this.changed(); }

  // ------------------------------------------------------------------ imbuement
  /** escolhe o item para imbuir (0xB2 acao 1); o servidor responde 0xEB acao 1 ou o 0xED "not imbuable" */
  imbuingPick(item: Item): void { if (this.isOnline) this.send(encodeImbuementAction(1, item.position, item.id, item.stackPos)); }
  imbuingScroll(): void { if (this.isOnline) this.send(encodeImbuementAction(2)); }
  imbuingApply(slot: number, imbuementId: number): void { if (this.isOnline) this.send(encodeApplyImbuement(slot, imbuementId)); }
  imbuingClear(slot: number): void { if (this.isOnline) this.send(encodeClearImbuement(slot)); }
  closeImbuing(): void {
    if (this.isOnline && this.imbuing.open) this.send(new OutputMessage(2).addU8(ClientOpcode.CloseImbuingWindow).toBytes());
    this.imbuing.close();
    this.changed();
  }

  // ------------------------------------------------------------------ analysers
  /** "Start New Session" do Hunting Analyser do PC */
  restartHunt(): void { this.hunt.start(this.now()); this.hunt.onExperience(this.player.stats.experience); this.changed(); }

  // ------------------------------------------------------------------ supply stash
  /** de onde a stash foi aberta (o item "your supply stash" do locker), para pedir a lista de novo */
  private stashSource: { position: Position; stackPos: number; containerId: number | undefined } | null = null;

  closeStash(): void { this.stash.close(); this.changed(); }

  /** usa o item da stash outra vez: o servidor responde com o 0x29 inteiro */
  refreshStash(): void {
    const src = this.stashSource;
    if (!this.isOnline || !src) return;
    const m = new OutputMessage(16).addU8(ClientOpcode.UseItem);
    this.addPosition(m, src.position);
    m.addU16(SUPPLY_STASH_ITEM).addU8(src.stackPos).addU8(src.containerId ?? this.findEmptyContainerId());
    this.send(m.toBytes());
  }

  /** retira `count` do item guardado (o Canary limita por STASH_MANAGE_AMOUNT e avisa) */
  stashWithdraw(itemId: number, count: number): void {
    if (!this.isOnline || count <= 0) return;
    this.send(encodeStashWithdraw(itemId, count));
  }

  /** guarda o item (todo o stack dele: o servidor soma na stash) */
  stowItem(item: Item): void {
    if (!this.isOnline) return;
    this.send(encodeStashStow(StashAction.StowItem, item.position, item.id, item.stackPos, item.count));
  }

  /** guarda todos os itens desse tipo que o jogador carrega */
  stowStack(item: Item): void {
    if (!this.isOnline) return;
    this.send(encodeStashStow(StashAction.StowStack, item.position, item.id, item.stackPos));
  }

  /** guarda tudo que der dentro do container */
  stowContainer(item: Item): void {
    if (!this.isOnline) return;
    this.send(encodeStashStow(StashAction.StowContainer, item.position, item.id, item.stackPos));
  }

  // ------------------------------------------------------------------ blessings
  /** 0xCF: o Canary responde o 0x9B (abre a janela) */
  requestBlessings(): void {
    if (!this.isOnline) return;
    this.beginWindow("blessings");
    this.send(new OutputMessage(2).addU8(ClientOpcode.RequestBless).toBytes());
  }
  closeBlessings(): void { this.blessings.close(); this.changed(); }
  /** comprar blessing = loja em OPEN_USEFUL_THINGS com a sub-acao da blessing (o Canary abre a categoria Blessings) */
  buyBlessing(subAction: number): void {
    if (!this.isOnline) return;
    this.blessings.close();
    if (!this.store.open) this.openStore();
    this.send(encodeStoreOffers(StoreAction.OpenUsefulThings, subAction));
    this.changed();
  }

  // ------------------------------------------------------------------ loja
  /** 0xFA: o Canary responde 0xFB (categorias) e a Home (0xFC) */
  openStore(): void {
    if (!this.isOnline) return;
    this.beginWindow("store");
    this.store.loading = true; this.store.ready = false; this.store.warmProgress = "";
    this.send(encodeOpenStore());
    this.changed();
  }
  /**
   * A UI acabou de pintar as primeiras ofertas da primeira pagina (ou desistiu no
   * timeout / o servidor respondeu erro): pode mostrar a janela e tirar o overlay.
   */
  storeReady(): void { this.store.ready = true; this.store.loading = false; this.store.warmProgress = ""; this.changed(); }
  /** texto de progresso do aquecimento, mostrado no overlay de carregando */
  storeWarming(text: string): void { this.store.warmProgress = text; this.changed(); }
  closeStore(): void { this.store.close(); this.blessings.close(); if (this.imbuing.open) this.closeImbuing(); this.forge.close(); this.changed(); }
  storeHome(): void { if (this.isOnline) this.send(encodeStoreOffers(StoreAction.OpenHome)); }
  /**
   * Abre uma categoria da loja. O nome vai na PRIMEIRA string e a segunda vai VAZIA,
   * como o client do RubinOT faz — o `parseRequestStoreOffers` do Canary le a segunda e
   * JOGA FORA (`data/libs/gamestore/parsers.lua`, ramo OPEN_CATEGORY), e quem manda e' a
   * primeira. Pior: `getCategoryByName` de uma categoria PAI (sem `offers`) devolve a
   * primeira subclasse dela. Mandar o pai na primeira string, como se fazia aqui, fazia
   * TODA subcategoria de Cosmetics devolver "Exclusive Outfits" — clicar em Mounts,
   * Outfits ou Exclusive Mounts nao mudava nada na tela.
   */
  storeCategory(name: string): void { if (this.isOnline) this.send(encodeStoreOffers(StoreAction.OpenCategory, name, "")); }
  storeSearch(text: string): void { if (this.isOnline) this.send(encodeStoreOffers(StoreAction.OpenSearch, text)); }
  storeOpenOffer(offerId: number): void { if (this.isOnline) this.send(encodeStoreOffers(StoreAction.OpenOffer, offerId)); }
  storeBuy(offerId: number, productType = 0, name = ""): void { if (this.isOnline) this.send(encodeBuyStoreOffer(offerId, productType, name)); }
  storeHistory(page = 1): void {
    if (!this.isOnline) return;
    this.send(page <= 1 ? encodeOpenTransactionHistory(10) : encodeRequestTransactionHistory(page, 10));
  }

  // ------------------------------------------------------------------ market
  /** o market abre pelo USE no objeto de market (12903) perto do jogador; o servidor responde 0xF6 */
  openMarket(): boolean {
    if (!this.isOnline) return false;
    this.beginWindow("market");
    const p = this.player.visualPosition;
    for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
      const tile = this.map.getTile({ x: p.x + dx, y: p.y + dy, z: p.z });
      const item = tile?.things.find((t) => t.isItem && t.id === MARKET_ITEM_ID);
      if (item && item.isItem) { this.use(item); return true; }
    }
    // sem objeto de market por perto: o parseMarketBrowse do Canary responde um browse por item com
    // o 0xF6 (sendMarketEnter) antes das ofertas — e' o proprio servidor que autoriza abrir assim
    this.marketBrowseItem(MARKET_PROBE_ITEM_ID);
    return true;
  }
  // ------------------------------------------------------------------ weapon proficiency
  /**
   * Abre a janela e pede ao servidor a ficha de TODAS as armas que o jogador ja'
   * treinou (acao 0x01 do 0xB3: o Canary responde um 0xC4 por arma). A tabela das
   * arvores e' um arquivo do proprio client e quem busca e' a janela.
   */
  openProficiency(): void {
    if (!this.isOnline) return;
    this.proficiency.open = true;
    this.send(new OutputMessage(2).addU8(ClientOpcode.WeaponProficiencyAction).addU8(0x01).toBytes());
    this.changed();
  }
  closeProficiency(): void { this.proficiency.open = false; this.changed(); }
  /**
   * Salva a escolha de perks da arma (acao 0x03: arma, quantas celulas, [nivel,
   * indice]*, contados do ZERO). Lista VAZIA vai pela acao 0x02 (limpar), como o
   * client de PC faz — o 0x03 com zero celulas nao limparia nada do outro lado.
   */
  saveProficiency(weaponId: number, perks: PerkChoice[]): void {
    if (!this.isOnline) return;
    if (perks.length === 0) {
      this.send(new OutputMessage(4).addU8(ClientOpcode.WeaponProficiencyAction).addU8(0x02).addU16(weaponId).toBytes());
    } else {
      const m = new OutputMessage(4 + perks.length * 2);
      m.addU8(ClientOpcode.WeaponProficiencyAction).addU8(0x03).addU16(weaponId).addU8(perks.length);
      for (const p of perks) m.addU8(p.level).addU8(p.index);
      this.send(m.toBytes());
    }
    this.proficiency.setWindow(weaponId, this.proficiency.weapons.get(weaponId)?.experience ?? 0, perks);
    this.changed();
  }

  /** Modify (SU2026): troca o bonus da celula por outro sorteado, pagando dust */
  modifyProficiencyPerk(weaponId: number, level: number, index: number): void {
    if (!this.isOnline) return;
    this.send(new OutputMessage(6).addU8(ClientOpcode.WeaponProficiencyAction).addU8(0x04).addU16(weaponId).addU8(level).addU8(index).toBytes());
  }
  /** devolve a celula ao bonus original (de graca) */
  restoreProficiencyPerk(weaponId: number, level: number, index: number): void {
    if (!this.isOnline) return;
    this.send(new OutputMessage(6).addU8(ClientOpcode.WeaponProficiencyAction).addU8(0x05).addU16(weaponId).addU8(level).addU8(index).toBytes());
  }

  leaveMarket(): void {
    if (this.isOnline && this.market.open) this.send(new OutputMessage(2).addU8(ClientOpcode.MarketLeave).toBytes());
    this.market.leave();
    this.changed();
  }
  /**
   * Valor de UMA unidade do item: media das vendas do market (opcode 112) e, sem venda
   * registrada, o maior preco que um NPC paga (npcsaledata do appearances). Mesma ordem
   * do `getItemPriceValue` do client de PC, sem o preco custom da Cyclopedia.
   */
  itemUnitValue(itemId: number): number {
    return this.prices.unit(itemId, this.things.get(itemId, ThingCategory.Item)?.npcBuyValue ?? 0);
  }
  /** cor do NOME do item na mensagem de loot (preco de uma unidade) */
  itemNameColor(itemId: number): string { return lootMessageColor(this.itemUnitValue(itemId)); }
  /** faixa da moldura do slot: aqui a PILHA conta (100 gold coin = 100 gp) */
  itemFrameTier(itemId: number, count: number): LootTier | null {
    return lootFrameTier(this.itemUnitValue(itemId) * Math.max(1, count));
  }

  marketBrowseItem(itemId: number, tier = 0): void { if (this.isOnline) this.send(encodeMarketBrowse(this.things, MarketRequest.ItemBrowse, itemId, tier)); }
  marketBrowseOwn(): void { if (this.isOnline) this.send(encodeMarketBrowse(this.things, MarketRequest.OwnOffers)); }
  marketBrowseHistory(): void { if (this.isOnline) this.send(encodeMarketBrowse(this.things, MarketRequest.OwnHistory)); }
  marketCreateOffer(type: number, itemId: number, tier: number, amount: number, price: bigint, anonymous: boolean): void {
    if (this.isOnline) this.send(encodeMarketCreateOffer(this.things, type, itemId, tier, amount, price, anonymous));
  }
  marketCancelOffer(timestamp: number, counter: number): void { if (this.isOnline) this.send(encodeMarketCancelOffer(timestamp, counter)); }
  marketAcceptOffer(timestamp: number, counter: number, amount: number): void { if (this.isOnline) this.send(encodeMarketAcceptOffer(timestamp, counter, amount)); }

  // ------------------------------------------------------------------ cyclopedia > character
  /** abre a janela (limpa o cache: os dados envelhecem) — cada aba pede o proprio tipo */
  openCharacterInfo(): void { if (!this.isOnline) return; this.beginWindow("character"); this.characterInfo.clear(); this.characterOpen = true; this.changed(); }
  closeCharacterInfo(): void { this.characterOpen = false; this.changed(); }
  requestCharacterInfo(type: number, page = 1): void { if (this.isOnline) this.send(encodeCharacterInfoRequest(0, type, 30, page)); }

  // ------------------------------------------------------------------ bestiario / charms
  /** abre a Cyclopedia e pede as classes (0xE1); o Canary responde 0xD5 + 0xD8 (charms) */
  requestBestiary(): void {
    if (!this.isOnline) return;
    this.beginWindow("bestiary");
    this.bestiaryOpen = true;
    this.send(new OutputMessage(2).addU8(ClientOpcode.BestiaryRequest).toBytes());
    this.changed();
  }
  closeBestiary(): void { this.bestiaryOpen = false; this.changed(); }
  requestBestiaryOverview(query: string | number[]): void { if (this.isOnline) this.send(encodeBestiaryOverview(query)); }
  requestBestiaryMonster(raceId: number): void { if (this.isOnline) this.send(encodeBestiarySearch(raceId)); }
  charmAction(action: number, charmId: number, raceId = 0): void { if (this.isOnline) this.send(encodeBuyCharmRune(action, charmId, raceId)); }
  setBestiaryTracker(raceId: number, enabled: boolean): void { if (this.isOnline) this.send(encodeBestiaryTracker(raceId, enabled)); }

  // ------------------------------------------------------------------ prey
  /** abre a janela e pede os slots (0xED); o servidor reenvia 0xE8 x3 + 0xE9 */
  requestPrey(): void {
    if (!this.isOnline) return;
    this.beginWindow("prey");
    this.preyOpen = true;
    this.send(new OutputMessage(2).addU8(ClientOpcode.PreyRequest).toBytes());
    this.changed();
  }
  closePrey(): void { this.preyOpen = false; this.changed(); }
  preyAction(slot: number, action: number, arg = 0): void { if (this.isOnline) this.send(encodePreyAction(slot, action, arg)); }

  /** alguma janela modal (outfit, quest log, prey) esta' aberta — o teclado do mapa fica desligado */
  get modalOpen(): boolean { return this.dailyReward.open || this.outfitWindow !== null || this.questLogOpen || this.preyOpen || this.bestiaryOpen || this.characterOpen || this.market.open || this.store.open || this.blessings.open || this.imbuing.open || this.forge.open || this.vocationOpen || this.gifts.open || this.proficiency.open || this.taskBoard.open || this.wheel.open; }
  closeModal(): void { this.finishWindow(); this.dailyReward.close(); this.stash.close(); this.gifts.open = false; this.outfitWindow = null; this.questLogOpen = false; this.preyOpen = false; this.bestiaryOpen = false; this.characterOpen = false; this.proficiency.open = false; this.taskBoard.open = false; this.taskBoard.prefOpen = false; this.wheel.open = false; if (this.market.open) this.leaveMarket(); this.store.close(); this.changed(); }

  // ------------------------------------------------------------------ filtro de loot (0x91)
  /** manda a lista inteira: o Canary substitui a anterior (nao ha' "adicionar um") */
  sendLootFilter(): void {
    if (!this.isOnline) return;
    this.send(encodeQuickLootBlackWhitelist(QUICKLOOT_SKIPPED, this.lootFilter.list()));
  }
  /** liga/desliga "nao pegar com a Loot Pouch" para um item id; reenvia e redesenha */
  setLootSkip(itemId: number, skip: boolean): void {
    if (skip) this.lootFilter.add(itemId); else this.lootFilter.remove(itemId);
    this.sendLootFilter(); this.changed();
  }
  clearLootSkip(): void { this.lootFilter.clear(); this.sendLootFilter(); this.changed(); }

  // ------------------------------------------------------------------ reporte de bug (0xE6)
  /** manda o texto com a posicao atual; o servidor grava em data/reports/bugs/<nome>/report.txt */
  reportBug(text: string): boolean {
    const t = text.trim();
    if (!this.isOnline || t.length < 6) return false;
    this.send(encodeReportBug(t.slice(0, 1000), this.player.position));
    return true;
  }

  // ------------------------------------------------------------------ opcode estendido / autopilot
  sendExtendedOpcode(opcode: number, text: string): void {
    if (!this.isOnline) return;
    this.send(new OutputMessage(text.length + 8).addU8(ClientOpcode.ExtendedOpcode).addU8(opcode).addString(text).toBytes());
  }

  private onExtendedOpcode(op: number, buf: string): void {
    this.events.emit("extended", op, buf);
    if (op === VOCATION_OPCODE) {
      if (buf === "show") this.vocationOpen = true;
      else if (buf === "hide") this.vocationOpen = false;
      this.changed();
      return;
    }
    if (op === GIFTS_OPCODE) {
      const g = this.gifts;
      if (buf.startsWith("gifts|")) { g.pending = parseGifts(buf.slice(6)); g.loaded = true; }
      else if (buf.startsWith("show|")) {
        // compat com o protocolo do client desktop: so' o exercise
        const [, rec, charges] = buf.split("|");
        if (!g.pending.some((x) => x.key === "exercise")) g.pending.push({ key: "exercise", recommended: Number(rec) || 1, charges: Number(charges) || 500 });
      } else if (buf === "hide") g.pending = g.pending.filter((x) => x.key !== "exercise");
      if (g.pending.length === 0) g.open = false;
      this.changed();
      return;
    }
    if (op === MARKET_AVG_OPCODE) {
      if (this.prices.addChunk(buf)) this.logger.info(`precos de market: ${this.prices.size} itens`);
      this.changed();
      return;
    }
    if (op === TASKBOARD_OPCODE) {
      if (this.taskBoard.handle(buf)) this.changed();
      return;
    }
    if (op !== AUTOPILOT_OPCODE) return;
    const a = this.autopilot;
    const parts = buf.split("|");
    if (parts[0] === "state") {
      const s = parseAutopilotState(parts);
      a.phase = s.phase; a.text = s.text; a.target = s.target; a.kills = s.kills; a.gold = s.gold;
      if (s.hunt !== undefined) a.hunt = s.hunt;
      if (a.phase === "stopped") a.hunt = "";
      a.updatedAt = this.now();
    } else if (parts[0] === "hunts") {
      // catalogo paginado ("hunts|<i>/<n>|...", 300+ hunts nao cabem num pacote): junta as paginas e
      // so' troca a lista na ultima; o formato antigo sem pagina continua valendo (uma pagina so')
      const pg = parseAutopilotHuntsPage(parts);
      if (pg.page === 1) this.huntPages = [];
      this.huntPages.push(...pg.hunts);
      if (pg.page >= pg.total) { a.hunts = this.huntPages; this.huntPages = []; }
    } else if (parts[0] === "route") {
      // node: "x,y,z" e, quando ele so' vale num andar, "x,y,z:bX.Y.Z" — o `b` e' a ancora de
      // andar (o tile da escada para onde a rota volta se o personagem nao estiver no andar)
      a.route = (parts[1] ?? "").split(";").filter(Boolean).map((e) => {
        const [head, ...extra] = e.split(":");
        const [x, y, z] = (head ?? "").split(",").map(Number);
        const node: RouteNode & { back?: Position } = { x: x ?? 0, y: y ?? 0, z: z ?? 7 };
        for (const f of extra) {
          if (!f.startsWith("b")) continue;
          const [bx, by, bz] = f.slice(1).split(".").map(Number);
          if (Number.isFinite(bx) && Number.isFinite(by) && Number.isFinite(bz)) node.back = { x: bx!, y: by!, z: bz! };
        }
        return node;
      });
    }
    if (a.phase === "stopped") a.route = [];
    this.changed();
  }

  // ------------------------------------------------------------------ wheel of destiny
  /**
   * Abre a roda (0x61 + u32 do dono). O servidor responde com o 0x5F — que vem com
   * `canUse = 0` quando o personagem nao cumpre os requisitos (level acima de 50,
   * promovido, premium e com vocacao). A janela abre de qualquer jeito para mostrar o
   * motivo, como o client de PC faz.
   */
  openWheel(): void {
    if (!this.isOnline) return;
    this.wheel.open = true;
    this.send(new OutputMessage(6).addU8(ClientOpcode.OpenWheel).addU32(this.player.id).toBytes());
    this.changed();
  }
  closeWheel(): void { this.wheel.open = false; this.changed(); }
  wheelTab(tab: WheelTab): void { this.wheel.tab = tab; this.wheel.version++; this.changed(); }

  /**
   * Aplica a roda (0x62): os 36 slots em u16 e depois os quatro vessels na ordem das
   * afinidades (verde, vermelha, azul, roxa), cada um com um byte de "tem gema" e o
   * indice em u16 so' quando tem. O servidor recusa o save INTEIRO se algum slot
   * passar do teto — por isso o teto tambem vive no client.
   */
  saveWheel(pontos: number[], vessels: number[]): void {
    if (!this.isOnline) return;
    const msg = new OutputMessage(96).addU8(ClientOpcode.SaveWheel);
    for (let i = 0; i < WHEEL_SLOTS; i++) msg.addU16(pontos[i] ?? 0);
    for (let a = 0; a < VESSEL_COUNT; a++) {
      const gema = vessels[a] ?? -1;
      msg.addU8(gema >= 0 ? 1 : 0);
      if (gema >= 0) msg.addU16(gema);
    }
    this.send(msg.toBytes());
  }

  /**
   * Acao de gema (0xE7). O tamanho do argumento MUDA por acao: destroy, switch e lock
   * mandam o indice em u16; reveal manda a qualidade em u8; improve manda o tipo de
   * fragmento e a posicao do modificador, os dois em u8.
   */
  wheelGemAction(action: number, param: number, pos = 0): void {
    if (!this.isOnline) return;
    const msg = new OutputMessage(6).addU8(ClientOpcode.WheelGemAction).addU8(action);
    if (action === 1) msg.addU8(param); // reveal: qualidade
    else if (action === 4) { msg.addU8(param); msg.addU8(pos); } // improve: fragmento + modificador
    else msg.addU16(param); // destroy / switch / lock: indice da gema
    this.send(msg.toBytes());
  }

  // ------------------------------------------------------------------ task board
  /**
   * Abre o Task Board e pede o estado (`get`): o servidor responde com o bestiario
   * (`pool|`, que so' vem nesse pedido) e o snapshot (`json|`). O `get` tambem e' o
   * gatilho do acerto da semana virada do lado de la'.
   */
  openTaskBoard(): void {
    if (!this.isOnline) return;
    this.taskBoard.requested();
    this.sendExtendedOpcode(TASKBOARD_OPCODE, "get");
    this.changed();
  }
  closeTaskBoard(): void { this.taskBoard.open = false; this.taskBoard.prefOpen = false; this.changed(); }
  /** troca de aba e' so' da tela: o servidor nao sabe de aba */
  taskBoardTab(tab: TaskTab): void { this.taskBoard.tab = tab; this.taskBoard.version++; this.changed(); }
  /** a lista de preferencias e' overlay do proprio client (nao ha' pedido ao servidor) */
  taskBoardPreferred(open: boolean): void { this.taskBoard.prefOpen = open; this.taskBoard.version++; this.changed(); }
  /** criatura marcada na lista, que o botao "Colocar" manda para o slot */
  taskBoardPick(name: string): void { this.taskBoard.prefSelected = name; this.taskBoard.version++; this.changed(); }

  /**
   * Manda uma acao e ESPERA o snapshot: toda acao reconhecida pelo servidor termina
   * num `json|` novo, mesmo quando ela falhou (o motivo vem como mensagem de texto
   * na tela, fora do opcode). Por isso nada aqui mexe no snapshot local.
   */
  private taskBoardAction(cmd: string): void {
    if (!this.isOnline) return;
    this.sendExtendedOpcode(TASKBOARD_OPCODE, cmd);
  }
  taskBoardRefresh(): void { this.taskBoardAction("get"); }
  taskBoardSelect(index: number): void { this.taskBoardAction(`bounty_select|${index}`); }
  taskBoardClaim(): void { this.taskBoardAction("bounty_claim"); }
  taskBoardReroll(): void { this.taskBoardAction("bounty_reroll"); }
  taskBoardDifficulty(d: Difficulty): void { this.taskBoardAction(`bounty_diff|${d}`); }
  taskBoardDaily(): void { this.taskBoardAction("daily"); }
  taskBoardTalisman(track: TalismanTrack): void { this.taskBoardAction(`talisman|${track}`); }
  taskBoardPrefAssign(list: PrefList, slot: number, name: string): void { this.taskBoardAction(`pref|${list}|${slot}|${name}`); }
  taskBoardPrefClear(list: PrefList, slot: number): void { this.taskBoardAction(`prefclear|${list}|${slot}`); }
  /** o argumento e' descartado pelo servidor, mas o pipe e' OBRIGATORIO (o regex do dispatcher exige) */
  taskBoardPrefUnlock(): void { this.taskBoardAction("prefunlock|x"); }
  taskBoardWeeklyChoice(d: Difficulty): void { this.taskBoardAction(`weekly_choice|${d}`); }
  taskBoardDeliver(index: number): void { this.taskBoardAction(`deliver|${index}`); }
  taskBoardWeeklyUnlock(kind: "kill" | "delivery"): void { this.taskBoardAction(`weekly_unlock|${kind}`); }
  taskBoardBuy(offerId: string): void { this.taskBoardAction(`buy|${offerId}`); }

  // ------------------------------------------------------------------ presentes
  /** pede a lista (login por takeover/reconexao nao dispara o onLogin do servidor, entao o client pede) */
  requestGifts(): void { this.sendExtendedOpcode(GIFTS_OPCODE, "list"); }
  openGifts(): void { this.gifts.open = true; this.requestGifts(); this.changed(); }
  closeGifts(): void { this.gifts.open = false; this.changed(); }
  /** pega um presente sem escolha (pouch): o servidor entrega na purse e manda a lista nova */
  giftTake(key: string): void { this.sendExtendedOpcode(GIFTS_OPCODE, `take|${key}`); this.gifts.purseFlashUntil = this.now() + 4000; this.changed(); }
  /** escolha da exercise weapon (indice 1..7 na ordem do servidor) */
  giftClaimWeapon(index: number): void { this.sendExtendedOpcode(GIFTS_OPCODE, `claim|${index}`); this.gifts.purseFlashUntil = this.now() + 4000; this.changed(); }

  /** escolha confirmada de vocacao (base id: 1 sorcerer, 2 druid, 3 paladin, 4 knight, 9 monk); quem valida e' o servidor */
  pickVocation(baseId: number): void { this.sendExtendedOpcode(VOCATION_OPCODE, `pick|${baseId}`); this.vocationOpen = false; this.changed(); }

  /** liga a hunt: o servidor cuida da instancia/rota/bichos; quem luta e' o HELPER, entao ele, o Alvo e o Shooter ligam junto */
  autopilotStart(hunt: string): void {
    this.autopilot.hunt = hunt;
    if (!this.helper.enabled) this.helper.setEnabled(true);
    if (!this.helper.config.autoTargetEnabled || !this.helper.config.magicShooterEnabled) this.helper.update((c) => { c.autoTargetEnabled = true; c.magicShooterEnabled = true; });
    this.sendExtendedOpcode(AUTOPILOT_OPCODE, `start|${hunt}`);
    this.changed();
  }
  autopilotStop(): void { this.sendExtendedOpcode(AUTOPILOT_OPCODE, "stop"); }
  autopilotRequestHunts(): void { this.sendExtendedOpcode(AUTOPILOT_OPCODE, "hunts"); this.sendExtendedOpcode(AUTOPILOT_OPCODE, "status"); }
  get autopilotRunning(): boolean { return this.autopilot.phase !== "stopped" && this.autopilot.phase !== ""; }

  // ------------------------------------------------------------------ overlay de carregando
  /** marca a janela pedida; o overlay fica ate' `windowReady` (a UI chama `finishWindow` depois de pintar) ou o timeout */
  private beginWindow(kind: HudWindow): void {
    if (this.pendingTimer) clearTimeout(this.pendingTimer);
    this.pendingWindow = kind;
    this.pendingTimer = setTimeout(() => this.finishWindow(), HUD_WINDOW_TIMEOUT_MS);
    this.changed();
  }
  /** a janela pendente ja' tem os dados de abertura (o servidor respondeu) */
  windowReady(kind: HudWindow = this.pendingWindow ?? "outfit"): boolean { return hudWindowReady(kind, this); }
  finishWindow(): void {
    if (this.pendingTimer) { clearTimeout(this.pendingTimer); this.pendingTimer = null; }
    if (this.pendingWindow === null) return;
    this.pendingWindow = null;
    this.changed();
  }

  addVip(name: string): void { if (this.isOnline && name) this.send(new OutputMessage(40).addU8(ClientOpcode.AddVip).addString(name).toBytes()); }
  removeVip(id: number): void {
    if (!this.isOnline) return;
    this.send(new OutputMessage(6).addU8(ClientOpcode.RemoveVip).addU32(id).toBytes());
    this.vip.delete(id);
    this.changed();
  }

  /** usa um item do inventario/mochilas pelo id (posicao virtual 0xFFFF,0,0 — o servidor acha o item) */
  useItemById(itemId: number): void {
    if (!this.isOnline) return;
    const m = new OutputMessage(12).addU8(ClientOpcode.UseItem).addU16(0xffff).addU16(0).addU8(0).addU16(itemId).addU8(0).addU8(0);
    this.send(m.toBytes());
  }

  useItemByIdWith(itemId: number, target: Thing): void {
    if (!this.isOnline) return;
    if (target.isCreature) {
      this.send(new OutputMessage(16).addU8(ClientOpcode.UseOnCreature).addU16(0xffff).addU16(0).addU8(0).addU16(itemId).addU8(0).addU32(target.id).toBytes());
      return;
    }
    const m = new OutputMessage(24).addU8(ClientOpcode.UseItemWith).addU16(0xffff).addU16(0).addU8(0).addU16(itemId).addU8(0);
    this.addPosition(m, target.position);
    m.addU16(target.id).addU8(target.stackPos);
    this.send(m.toBytes());
  }

  /** dispara a hotkey: texto fala; item usa (em si, no alvo, ou simples) */
  triggerHotkey(hotkey: Hotkey): boolean {
    if (!this.isOnline) return false;
    switch (hotkey.mode) {
      case "text": if (hotkey.text) this.talk(TalkMode.Say, hotkey.text); return true;
      case "textAuto": if (hotkey.text) this.talk(TalkMode.Say, hotkey.text); return true;
      case "use": if (hotkey.itemId) this.useItemById(hotkey.itemId); return true;
      case "useSelf": if (hotkey.itemId) this.useItemByIdWith(hotkey.itemId, this.player); return true;
      case "useTarget": {
        if (!hotkey.itemId) return true;
        const target = this.player.attackingId ? this.map.getCreatureById(this.player.attackingId) : undefined;
        if (!target) { this.failure("Sem alvo."); return true; }
        this.useItemByIdWith(hotkey.itemId, target);
        return true;
      }
      default: return false;
    }
  }

  // ------------------------------------------------------------------ chat
  /** fala na aba ativa: canal -> canal, privado -> receiver, senao say (ou "#y "/"#w ") */
  say(text: string): void {
    if (!this.isOnline) return;
    text = text.trim();
    if (!text) return;
    const tab = this.chat.activeTab;
    let mode: number = TalkMode.Say;
    if (text.startsWith("#y ")) { mode = TalkMode.Yell; text = text.slice(3); }
    else if (text.startsWith("#w ")) { mode = TalkMode.Whisper; text = text.slice(3); }
    if (tab.channelId) { this.talk(TalkMode.Channel, text, tab.channelId); return; }
    // dialogo de NPC aberto (0x1C): a conversa segue pelo canal do NPC (TALKTYPE_PRIVATE_PN)
    if (this.npcChat.open && mode === TalkMode.Say) { this.talkToNpc(text); return; }
    if (tab.receiver) {
      this.talk(TalkMode.PrivateTo, text, 0, tab.receiver);
      this.chat.push(tab.id, "private", `${this.player.name}: ${text}`, this.now());
      this.changed();
      return;
    }
    this.talk(mode, text);
  }

  /** fala com o NPC em foco (12 = PRIVATE_PN); o eco vem como NpcTo/NpcFrom no 0xAA */
  talkToNpc(text: string): void {
    if (!this.isOnline || !text) return;
    this.talk(TalkMode.NpcTo, text);
    this.chat.push("default", "npc", `${this.player.name}: ${text}`, this.now());
    this.npcChat.addPlayerLine(this.player.name, text, this.now());
    this.changed();
  }

  /**
   * Saudar o NPC (clique nele): um "hi" FALADO, como o g_game.sendNPCTalk do
   * rubinot_compat. Nao usar o greet 0xEE: o playerNpcGreet do Canary emenda um
   * "trade" e a saudacao com as palavras-chave nunca aparece.
   */
  greetNpc(npc: Creature): void {
    if (!this.isOnline) return;
    this.npcChat.npcName = npc.name;
    this.talk(TalkMode.Say, "hi");
    this.chat.push("default", "npc", `${this.player.name}: hi`, this.now());
    this.npcChat.addPlayerLine(this.player.name, "hi", this.now());
    this.changed();
  }

  /** clique num botao do 0x1C: fala a palavra que o servidor mandou */
  npcButton(button: { id: number; text: string }): void {
    this.talkToNpc(button.text);
    // o bye fecha a janela na hora; a despedida atrasada nao a reabre (muted)
    if (button.id === NpcButtonId.Bye) this.npcChat.close(this.now(), true);
  }

  /** fechar pelo X: se o servidor ofereceu bye, despede-se antes de fechar */
  closeNpcChat(): void {
    const bye = this.npcChat.buttons.find((b) => b.id === NpcButtonId.Bye);
    if (bye && this.isOnline) this.talkToNpc(bye.text);
    this.npcChat.close(this.now(), true);
    this.changed();
  }

  talk(mode: number, text: string, channelId = 0, receiver = ""): void {
    if (!this.isOnline || !text) return;
    const m = new OutputMessage(64 + text.length).addU8(ClientOpcode.Talk).addU8(mode);
    if (mode === TalkMode.PrivateTo) m.addString(receiver);
    else if (mode === TalkMode.Channel) m.addU16(channelId);
    m.addString(text.slice(0, 255));
    this.send(m.toBytes());
  }

  requestChannels(): void { if (this.isOnline) this.send(new OutputMessage(2).addU8(ClientOpcode.RequestChannels).toBytes()); }
  private readonly pendingJoins = new Set<number>();
  joinChannel(id: number): void {
    if (!this.isOnline) return;
    this.pendingJoins.add(id);
    this.send(new OutputMessage(4).addU8(ClientOpcode.JoinChannel).addU16(id).toBytes());
  }
  leaveChannel(id: number): void {
    if (!this.isOnline) return;
    this.send(new OutputMessage(4).addU8(ClientOpcode.LeaveChannel).addU16(id).toBytes());
    this.chat.closeChannel(id);
    this.changed();
  }
  openPrivateChannel(name: string): void {
    if (!this.isOnline || !name) return;
    this.send(new OutputMessage(40).addU8(ClientOpcode.OpenPrivateChannel).addString(name).toBytes());
  }
  closeChatTab(id: string): void {
    const tab = this.chat.tab(id);
    if (!tab) return;
    if (tab.channelId) this.leaveChannel(tab.channelId);
    else { this.chat.closeTab(id); this.changed(); }
  }

  // ------------------------------------------------------------------ util
  creatureById(id: number): Creature | undefined { return this.map.getCreatureById(id); }

  private addPosition(m: OutputMessage, p: Position): void {
    m.addU16(p.x).addU16(p.y).addU8(p.z);
  }

  private changed(): void { this.events.emit("changed"); }

  private onChunk(chunk: Uint8Array): void {
    let frames: Uint8Array[];
    try {
      frames = this.reader.push(chunk);
    } catch (e) {
      this.logger.error(`framing: ${(e as Error).message}`);
      this.connection.close();
      return;
    }
    for (const frame of frames) {
      try {
        const { payload } = this.decoder.decode(frame);
        this.recording = null;
        if (this.recordPayloads) { const copy = payload.slice(); this.recording = copy; this.recordedPayloads.push(copy); if (this.recordedPayloads.length > 64) this.recordedPayloads.shift(); }
        this.parser.parse(payload);
      } catch (e) {
        this.logger.error(`pacote descartado: ${(e as Error).message}`);
      }
    }
    this.events.emit("map");
  }

  private sendLogin(timestamp: number, random: number): void {
    const key = randomXteaKey();
    const packet = buildLoginPacket({
      sessionKey: this.sessionKey,
      characterName: this.characterName,
      xteaKey: key,
      challengeTimestamp: timestamp,
      challengeRandom: random,
    });
    this.send(packet);
    this.encoder.enableXtea(key);
    this.encoder.enableSequence();
    this.decoder.enableXtea(key);
    this.decoder.enableSequence();
    this.startPing();
    this.helper.start();
  }

  /**
   * "Aim at target" do Tibia de hoje: magia direcional sai na direcao do monstro marcado, sem o
   * jogador precisar encarar o pack. O Canary ja' sabe fazer isso (applyInstantSpellDirection),
   * mas so' para as spells que o client inscreve pelo 0xC8, e o conjunto mora apenas na memoria
   * do Player — por isso vai a cada entrada no jogo. Inscrevemos TODAS as direcionais, que e' o
   * comportamento do client oficial; o Helper conta a area pela mesma direcao (primaryDirectionTo).
   */
  sendAimAtTarget(on: boolean): void {
    const ids = this.helper.catalog.directionalIds;
    if (ids.length > 0) this.send(encodeAimAtTarget(ids, on));
  }

  private send(payload: Uint8Array): void {
    if (!this.connection.isOpen) return;
    if (this.traceOpcodes) this.logger.debug(`-> 0x${payload[0]!.toString(16).padStart(2, "0")} (${payload.length} bytes)`);
    this.connection.send(this.encoder.encode(payload));
  }

  private startPing(): void {
    this.stopPing();
    this.pingTimer = setInterval(() => {
      if (this.state === "online") this.send(new OutputMessage(2).addU8(ClientOpcode.Ping).toBytes());
    }, 5000);
  }

  private stopPing(): void {
    if (this.pingTimer) clearInterval(this.pingTimer);
    this.pingTimer = null;
    this.helper.stop();
  }

  private setState(state: SessionState, detail?: string): void {
    this.state = state;
    // clearMessages do textmessage.lua: sair do jogo apaga os rotulos da tela
    if (state !== "online") { this.finishWindow(); this.screen.clear(); this.npcChat.reset(); this.taskBoard.reset(); this.wheel.reset(); this.events.emit("screen"); }
    this.logger.info(`sessao: ${state}${detail ? ` — ${detail}` : ""}`);
    this.events.emit("state", state, detail);
  }
}

export { MessageMode };
