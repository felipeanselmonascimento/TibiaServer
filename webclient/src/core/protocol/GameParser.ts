import { InputMessage } from "./InputMessage";
import { CreatureType, ServerOpcode, ThingMarker, serverOpcodeName } from "./opcodes";
import { ThingCategory, type ThingTypes, type ThingType } from "../assets/ThingTypes";
import { Direction, positionEquals, type DirectionValue, type Position } from "../game/Position";
import {
  GameMap, MAP_AWARE_UNDERGROUND_RANGE, MAP_MAX_Z, MAP_SEA_FLOOR, MAP_UNDERGROUND_FLOOR, awareHeight, awareWidth,
} from "../game/GameMap";
import { AnimatedText, Creature, Effect, Item, Missile, type Thing } from "../game/Thing";
import type { LocalPlayer } from "../game/LocalPlayer";
import type { AttachedChoice, Outfit, OutfitWindowData } from "../game/Outfit";
import { Container, inventorySlotPosition } from "../game/Container";
import type { QuestEntry, QuestMission, TrackedMission } from "../game/QuestLog";
import { PreyState, emptyPreySlot, type PreyMonster, type PreySlot } from "../game/Prey";
import type { BestiaryClass, BestiaryLoot, BestiaryMonster, BestiaryOverviewEntry, CharmData, TrackedCreature } from "../game/Bestiary";
import type { PerkChoice, PerkModification } from "../game/Proficiency";
import type { WheelData, WheelGem, WheelScroll } from "../game/Wheel";
import type { ForgeConfig, ForgeHistoryEntry, ForgeItem, ForgeOpenData, ForgeResult, ForgeTransfer } from "../game/Forge";
import { ImbuementAction, type ImbuementInfo, type ImbuementSlot, type ImbuementWindowData } from "../game/Imbuement";
import { BLESSING_NAMES, blessingValueFromId, type BlessDialog, type BlessingEntry } from "../game/Blessings";
import type { StashEntry } from "../game/Stash";
import { StoreShow, StoreState, type StoreBanner, type StoreCategory, type StoreHistoryEntry, type StoreOffer, type StorePage, type StoreSubOffer } from "../game/Store";
import { MARKET_DETAIL_LABELS, MarketRequest, type DepotItem, type MarketDetail, type MarketOffer, type MarketStats } from "../game/Market";
import type { DailyRewardBundle, DailyRewardData, DailyRewardDay, RewardHistoryEntry, RewardWall } from "../game/DailyReward";
import { CharacterInfoType, type CharacterAchievement, type CharacterInfo, type ElementValue, type ItemSummaryEntry, type SkillBonus, type AppearanceEntry, type InspectionItem, type Augment, type TimedEffect } from "../game/CharacterInfo";

/**
 * Parser das mensagens do game server (15.25 / Canary), port de
 * client/src/client/protocolgameparse.cpp com as features que o features.lua
 * liga para a versao 1525. Puro: recebe o payload ja' decifrado e mexe no
 * modelo (GameMap/LocalPlayer) + avisa `events`.
 *
 * Politica para opcode desconhecido: lanca UnknownOpcodeError — quem chama
 * descarta o RESTO do pacote (o framing da' o proximo ponto de sincronia) e
 * loga o opcode para ser portado.
 */
export class UnknownOpcodeError extends Error {
  constructor(readonly opcode: number, readonly offset: number) {
    super(`opcode desconhecido ${serverOpcodeName(opcode)} no offset ${offset}`);
  }
}

export interface TalkEvent {
  name: string;
  level: number;
  mode: number;
  text: string;
  channelId: number;
  position: Position | null;
}

/** uma entrada (botao ou escolha) da janela modal do servidor */
export interface ModalDialogEntry { id: number; text: string }

/** 0xFA: janela modal montada por script Lua (ModalWindow) */
export interface ModalDialogData {
  id: number;
  title: string;
  message: string;
  buttons: ModalDialogEntry[];
  choices: ModalDialogEntry[];
  /** id do botao acionado pelo Enter e pelo Esc */
  enterButton: number;
  escapeButton: number;
  priority: boolean;
}

export interface ParserEvents {
  onModalDialog?(data: ModalDialogData): void;
  onChallenge?(timestamp: number, random: number): void;
  onLoginSuccess?(playerId: number): void;
  onPendingGame?(): void;
  onEnterGame?(): void;
  onLoginError?(message: string): void;
  onLoginAdvice?(message: string): void;
  onLoginWait?(message: string, seconds: number): void;
  onSessionEnd?(reason: number): void;
  onPing?(): void;
  onPingBack?(): void;
  onTextMessage?(mode: number, text: string): void;
  onTalk?(talk: TalkEvent): void;
  onCancelWalk?(direction: DirectionValue): void;
  onWalkWait?(millis: number): void;
  onMapDescription?(): void;
  onStatsChanged?(): void;
  onDeath?(deathType: number, penalty: number): void;
  onExtendedOpcode?(opcode: number, buffer: string): void;
  onOpenContainer?(container: Container): void;
  onCloseContainer?(containerId: number): void;
  onContainerAddItem?(containerId: number, slot: number, item: Item): void;
  onContainerUpdateItem?(containerId: number, slot: number, item: Item): void;
  onContainerRemoveItem?(containerId: number, slot: number, lastItem: Item | null): void;
  onInventoryChange?(slot: number, item: Item | null): void;
  onChannelList?(channels: Array<{ id: number; name: string }>): void;
  onOpenChannel?(channelId: number, name: string): void;
  onOpenPrivateChannel?(name: string): void;
  onCloseChannel?(channelId: number): void;
  onClearTarget?(seq: number): void;
  onPlayerModes?(chase: number, safe: boolean, pvp: number): void;
  /** o jogador local andou (confirmado pelo servidor); `predicted` = casou com o prewalk */
  onLocalPlayerMoved?(from: Position, to: Position, predicted: boolean): void;
  /** New Walking (OTCv8): 0x45 rejeitou o passo previsto; 0x47 = walkId autoritativo */
  onNewCancelWalk?(direction: DirectionValue): void;
  onVipAdd?(entry: VipEntry): void;
  onVipState?(id: number, status: number): void;
  onVipGroups?(groups: Array<{ id: number; name: string; editable: boolean }>): void;
  onOpenNpcTrade?(trade: NpcTradeOffer): void;
  /** janela de outfit (0xC8): outfit atual + tudo que o jogador pode vestir */
  onOpenOutfitWindow?(data: OutfitWindowData): void;
  /** quest log (0xF0) e missoes de uma quest (0xF1) */
  onQuestLog?(quests: QuestEntry[]): void;
  onQuestLine?(questId: number, missions: QuestMission[]): void;
  /** quest tracker (0xD0): tipo 1 = lista inteira (+ vagas restantes); tipo 0 = uma missao atualizada */
  onQuestTracker?(remaining: number, missions: TrackedMission[]): void;
  onQuestTrackerUpdate?(mission: TrackedMission): void;
  /** prey: um slot inteiro (0xE8), tempo restante (0xE7) e precos (0xE9) */
  onPreyData?(slot: PreySlot): void;
  onPreyTimeLeft?(slot: number, seconds: number): void;
  onPreyPrices?(rerollPrice: number, bonusRerollWildcards: number, listAllWildcards: number): void;
  /** bestiario (0xD5/0xD6/0xD7), charms (0xD8), tracker (0xB9) e estagio alcancado (0xD9) */
  onBestiaryClasses?(classes: BestiaryClass[]): void;
  onBestiaryOverview?(className: string, entries: BestiaryOverviewEntry[], animusPoints: number): void;
  onBestiaryMonster?(monster: BestiaryMonster): void;
  onBestiaryCharms?(resetAllCost: number, charms: CharmData[], availableSlots: number, finishedRaceIds: number[]): void;
  /** weapon proficiency: 0xC4 (janela) e 0x5C (experiencia) */
  onWeaponProficiency?(weaponId: number, experience: number, perks: PerkChoice[], mods: PerkModification[]): void;
  onWeaponProficiencyExperience?(weaponId: number, experience: number, upgrade: boolean): void;
  /** 0x5F: a Wheel of Destiny inteira (o servidor reenvia depois de toda acao) */
  onWheelData?(data: WheelData): void;
  /** 0xC5: o servidor avisa que uma gema foi revelada, logo ANTES de mandar o 0x5F */
  onWheelGemRevealed?(gemIndex: number): void;
  onBestiaryTracker?(isBoss: boolean, list: TrackedCreature[]): void;
  onBestiaryEntryChanged?(raceId: number): void;
  /** forja: config (0x86), itens (0x87), historico (0x88), fechar (0x89), resultado (0x8A) */
  onForgeConfig?(config: ForgeConfig): void;
  onOpenForge?(data: ForgeOpenData): void;
  onForgeHistory?(page: number, lastPage: number, entries: ForgeHistoryEntry[]): void;
  onCloseForge?(): void;
  onForgeResult?(result: ForgeResult): void;
  /** imbuement: janela (0xEB, por acao), fechar (0xEC) e mensagem de resultado (0xED tipo 1) */
  onImbuementWindow?(data: ImbuementWindowData): void;
  onCloseImbuementWindow?(): void;
  onImbuementResult?(message: string): void;
  /** analysers (Hunting/Loot/Supply): 0xCC impacto (0 cura, 1 dano+elemento, 2 recebido+elemento+fonte),
   *  0xCE uma unidade de supply consumida, 0xCF item saqueado (+ nome), 0xD1 monstro morto (+ outfit + corpo) */
  onImpactTracker?(type: number, amount: number, element: number, target: string): void;
  onSupplyTracker?(itemId: number): void;
  onLootTracker?(item: Item, name: string): void;
  onKillTracker?(name: string, outfit: Outfit, corpse: Item[]): void;
  /** 0x2A: stash e market liberados — o Canary liga ao PISAR no tile em frente ao locker/market e desliga ao sair */
  onSpecialContainers?(stash: boolean, market: boolean): void;
  /** supply stash (0x29): lista inteira de (id, quantidade); chega ao usar a stash e depois de cada guardar/retirar */
  onSupplyStash?(entries: StashEntry[]): void;
  /** blessings: status (0x9C: bits + estado visual 1/2/3) e a janela (0x9B) */
  onBlessings?(bits: number, state: number): void;
  onBlessDialog?(dialog: BlessDialog): void;
  /** loja: URL das imagens (login), categorias (0xFB), pagina de ofertas (0xFC), historico (0xFD), compra ok (0xFE), erro (0xE0), pede dados (0xE1), saldo (0xDF), atualizando (0xF2) */
  onStoreInit?(imagesUrl: string, coinsPacketSize: number): void;
  onStoreCategories?(categories: StoreCategory[]): void;
  onStorePage?(page: StorePage): void;
  onStoreHistory?(page: number, pages: number, entries: StoreHistoryEntry[]): void;
  onStorePurchase?(message: string): void;
  onStoreError?(type: number, message: string): void;
  onStoreRequestPurchaseData?(offerId: number, type: number): void;
  onCoinBalance?(coins: number, transferable: number, auction: number): void;
  onCoinBalanceUpdating?(updating: boolean): void;
  /** market: entrar (0xF6), sair (0xF7), ficha (0xF8), ofertas (0xF9: request = var; item/tier so' no browse por item) */
  onMarketEnter?(offersCount: number, depotItems: DepotItem[]): void;
  onMarketLeave?(): void;
  onMarketDetail?(detail: MarketDetail): void;
  onMarketOffers?(request: number, itemId: number, tier: number, buy: MarketOffer[], sell: MarketOffer[]): void;
  /** Cyclopedia > Character (0xDA): o parser preenche `info` e avisa o tipo; erro = codigo do servidor */
  onCharacterInfo?(type: number): void;
  onCharacterInfoError?(type: number, error: number): void;
  /** saldo de recurso (0xEE): tipo + valor (ja' gravado em player.resources) */
  onResourceBalance?(type: number, value: number): void;
  onPlayerGoods?(goods: Array<{ itemId: number; amount: number }>): void;
  onCloseNpcTrade?(): void;
  /** dialogo de NPC (0x1C): botoes de resposta; null = fechar */
  onNpcChatWindow?(data: { npcIds: number[]; buttons: Array<{ id: number; text: string }> } | null): void;
  /** reward wall (0xE4/0xE2/0xE5): tabela dos 7 dias, estado do jogador e historico */
  onDailyReward?(data: DailyRewardData): void;
  onOpenRewardWall?(wall: RewardWall): void;
  onCloseRewardWall?(): void;
  onRewardHistory?(entries: RewardHistoryEntry[]): void;
  onWalkId?(walkId: number): void;
  onFeatures?(features: Set<number>): void;
  onUnknownOpcode?(opcode: number, offset: number, payload: Uint8Array, trace: string): void;
  /** cada opcode parseado com sucesso (diagnostico) */
  onOpcode?(opcode: number, offset: number, length: number): void;
}

export interface VipEntry { id: number; name: string; description: string; iconId: number; notifyLogin: boolean; status: number; groups: number[] }

export interface NpcTradeItem { itemId: number; count: number; name: string; weight: number; buyPrice: number; sellPrice: number }
export interface NpcTradeOffer { npcName: string; currency: number; currencyName: string; items: NpcTradeItem[] }

export interface ParserDeps {
  map: GameMap;
  player: LocalPlayer;
  things: ThingTypes;
  events: ParserEvents;
  /** relogio (ms) para animacoes; injetado para testes */
  now?: () => number;
  /** wire do modo OTCR (OS >= 10): shader em todo item/outfit/criatura, duracao no 0x6D */
  otcr?: boolean;
  /** destino do 0xDA (Cyclopedia > Character); opcional para os testes que nao usam */
  characterInfo?: CharacterInfo;
}

/** ids de feature que o 0x43 liga/desliga (Otc::GameFeature) */
export const GameFeature = {
  ItemShader: 101, CreatureShader: 102, CreatureAttachedEffect: 103, WingsAurasEffectsShader: 118, NewWalking: 137,
} as const;

/** modos de mensagem (Otc::MessageMode) na numeracao do 12.x+ que o servidor manda */
export const MessageMode = {
  Say: 1, Whisper: 2, Yell: 3, PrivateFrom: 4, PrivateTo: 5, ChannelManagement: 6, Channel: 7,
  ChannelHighlight: 8, Spell: 9, NpcFromStartBlock: 10, NpcFrom: 11, NpcTo: 12, GamemasterBroadcast: 13,
  GamemasterChannel: 14, GamemasterPrivateFrom: 15, GamemasterPrivateTo: 16, Login: 17, Warning: 18,
  Game: 19, GameHighlight: 20, Failure: 21, Look: 22, DamageDealed: 23, DamageReceived: 24, Heal: 25,
  Exp: 26, DamageOthers: 27, HealOthers: 28, ExpOthers: 29, Status: 30, Loot: 31, TradeNpc: 32,
  Guild: 33, PartyManagement: 34, Party: 35, BarkLow: 36, BarkLoud: 37, Report: 38, HotkeyUse: 39,
  TutorialHint: 40, ThankYou: 41, Market: 42, Mana: 43, BeyondLast: 44, Attention: 48,
  BoostedCreature: 49, OfflineTrainingEvent: 50, Transaction: 51, Potion: 52,
} as const;

const MAGIC_EFFECT = { EndLoop: 0, Delta: 1, Delay: 2, CreateEffect: 3, Distance: 4, DistanceReversed: 5, SoundMain: 6, SoundSecondary: 7 } as const;

export class GameParser {
  private readonly map: GameMap;
  private readonly player: LocalPlayer;
  private readonly things: ThingTypes;
  private readonly events: ParserEvents;
  private readonly characterInfo: CharacterInfo | undefined;
  private readonly now: () => number;
  private mapKnown = false;
  gameStarted = false;
  readonly otcr: boolean;
  /** features ligadas pelo servidor (0x43); no OTCR o wire dos extras vale sempre */
  readonly features = new Set<number>();

  constructor(deps: ParserDeps) {
    this.map = deps.map;
    this.player = deps.player;
    this.things = deps.things;
    this.events = deps.events;
    this.characterInfo = deps.characterInfo;
    this.now = deps.now ?? (() => Date.now());
    this.otcr = deps.otcr ?? false;
  }

  hasFeature(id: number): boolean { return this.features.has(id); }

  /** parseia um payload inteiro (varios opcodes); descarta o resto em opcode desconhecido */
  parse(payload: Uint8Array): void {
    const msg = new InputMessage(payload);
    const trace: string[] = [];
    while (!msg.eof()) {
      const offset = msg.position;
      const opcode = msg.getU8();
      trace.push(`${serverOpcodeName(opcode)}@${offset}`);
      if (!this.gameStarted && opcode > 0x32) { this.gameStarted = true; }
      try {
        this.dispatch(opcode, msg);
        this.events.onOpcode?.(opcode, offset, msg.position - offset);
      } catch (e) {
        const seen = trace.slice(-6).join(" ");
        if (e instanceof UnknownOpcodeError) {
          this.events.onUnknownOpcode?.(opcode, offset, payload, seen);
          return;
        }
        const lo = Math.max(0, msg.position - 24);
        const hex = Array.from(payload.subarray(lo, Math.min(payload.length, msg.position + 24)), (b) => b.toString(16).padStart(2, "0")).join(" ");
        throw new Error(`erro no opcode ${serverOpcodeName(opcode)} (offset ${offset}/${payload.length}, lendo em ${msg.position}): ${(e as Error).message} [antes: ${seen}] bytes[${lo}..]: ${hex}`);
      }
    }
  }

  // ------------------------------------------------------------------ dispatch
  private dispatch(opcode: number, msg: InputMessage): void {
    switch (opcode) {
      case ServerOpcode.LoginOrPendingState: this.events.onPendingGame?.(); return;
      case ServerOpcode.GMActions: msg.getString(); return;
      case ServerOpcode.EnterGame: this.events.onEnterGame?.(); return;
      case ServerOpcode.UpdateNeeded: msg.getString(); return;
      case ServerOpcode.LoginError: {
        const error = msg.getString();
        if (msg.remaining > 0) msg.getU8(); // reason (>= 1523)
        this.events.onLoginError?.(error);
        return;
      }
      case ServerOpcode.LoginAdvice: { const m = msg.getString(); this.events.onLoginAdvice?.(m); return; }
      case ServerOpcode.LoginWait: { const m = msg.getString(); const t = msg.getU8(); this.events.onLoginWait?.(m, t); return; }
      case ServerOpcode.LoginSuccess: this.parseLogin(msg); return;
      case ServerOpcode.SessionEnd: { const r = msg.getU8(); this.events.onSessionEnd?.(r); return; }
      case ServerOpcode.StoreButtonIndicators: msg.getU8(); msg.getU8(); return;
      case ServerOpcode.BugReport: this.player.canReportBugs = msg.getU8() > 0; return;
      case ServerOpcode.NpcChatWindow: { // botoes do dialogo de NPC (13+): status, npcs, botoes [id, texto]
        const status = msg.getU8();
        if (status !== 0) { this.events.onNpcChatWindow?.(null); return; }
        const npcs = msg.getU8(); const npcIds: number[] = [];
        for (let i = 0; i < npcs; i++) npcIds.push(msg.getU32());
        const n = msg.getU8(); const buttons: Array<{ id: number; text: string }> = [];
        for (let i = 0; i < n; i++) { const id = msg.getU8(); const text = msg.getString(); buttons.push({ id, text }); }
        this.events.onNpcChatWindow?.({ npcIds, buttons });
        return;
      }
      // GameClientPing ligado: 0x1E = resposta ao nosso ping; 0x1D = ping do servidor
      case ServerOpcode.Ping: this.events.onPingBack?.(); return;
      case ServerOpcode.PingBack: this.events.onPing?.(); return;
      case ServerOpcode.Challenge: {
        const ts = msg.getU32();
        const rand = msg.getU8();
        // o 0x71 que o Canary poe no fim e' o byte de enchimento (pad=1) — o
        // FrameDecoder ja' o descartou; o OTClient le' esse byte porque no 1o
        // recv ele trata o pad como "padding" e o resto como payload inteiro
        this.events.onChallenge?.(ts, rand);
        return;
      }
      case ServerOpcode.SupplyStash: {
        const n = msg.getU16(); const entries: StashEntry[] = [];
        for (let i = 0; i < n; i++) { const id = msg.getU16(); const count = msg.getU32(); entries.push({ id, count }); }
        this.events.onSupplyStash?.(entries);
        return;
      }
      case ServerOpcode.Death: {
        const deathType = msg.getU8();
        const penalty = deathType === 0 ? msg.getU8() : 100;
        msg.getU8(); // can use death redemption
        this.events.onDeath?.(deathType, penalty);
        return;
      }
      case ServerOpcode.ExtendedOpcode: { const op = msg.getU8(); const buf = msg.getString(); this.events.onExtendedOpcode?.(op, buf); return; }
      case ServerOpcode.ChangeMapAwareRange: {
        const xRange = msg.getU8();
        const yRange = msg.getU8();
        this.map.awareRange = {
          left: Math.floor(xRange / 2) - ((xRange + 1) % 2),
          top: Math.floor(yRange / 2) - ((yRange + 1) % 2),
          right: Math.floor(xRange / 2),
          bottom: Math.floor(yRange / 2),
        };
        return;
      }
      case ServerOpcode.Features: {
        const n = msg.getU16();
        for (let i = 0; i < n; i++) { const id = msg.getU8(); const on = msg.getU8() !== 0; if (on) this.features.add(id); else this.features.delete(id); }
        this.events.onFeatures?.(this.features);
        return;
      }
      case ServerOpcode.NewCancelWalk: { const d = msg.getU8() as DirectionValue; this.events.onNewCancelWalk?.(d); return; }
      case ServerOpcode.PredictiveWalkCancel: { this.getPosition(msg); msg.getU8(); return; }
      case ServerOpcode.WalkId: { const id = msg.getU32(); this.events.onWalkId?.(id); return; }
      case ServerOpcode.AttachedEffect: {
        const c = this.creatureById(msg); const id = msg.getU16();
        if (c && !c.attachedEffects.includes(id)) c.attachedEffects.push(id);
        return;
      }
      case ServerOpcode.DetachEffect: {
        const c = this.creatureById(msg); const id = msg.getU16();
        if (c) c.attachedEffects = c.attachedEffects.filter((e) => e !== id);
        return;
      }
      case ServerOpcode.CreatureShader: { const c = this.creatureById(msg); const s = msg.getString(); if (c) c.shader = s; return; }
      case ServerOpcode.MapShader: msg.getString(); return;
      case ServerOpcode.FloorDescription: this.parseFloorDescription(msg); return;
      case ServerOpcode.WeaponProficiencyExperience: {
        const weaponId = msg.getU16(); const experience = msg.getU32(); const upgrade = msg.getU8() === 1;
        this.events.onWeaponProficiencyExperience?.(weaponId, experience, upgrade); return;
      }
      case ServerOpcode.ImbuementDurations: this.parseImbuementDurations(msg); return;
      case ServerOpcode.PassiveCooldown: {
        msg.getU8();
        const t = msg.getU8();
        if (t === 0) { msg.getU32(); msg.getU32(); msg.getU8(); } else if (t === 1) { msg.getU8(); msg.getU8(); }
        return;
      }
      case ServerOpcode.BosstiaryData: msg.skip(36); return; // 3 categorias x 3 estagios: kills (u16) + pontos (u16)
      case ServerOpcode.BosstiarySlots: this.parseBosstiarySlots(msg); return;
      case ServerOpcode.TaskBoard: this.parseTaskBoard(msg); return;
      case ServerOpcode.SendClientCheck: { const n = msg.getU32(); msg.skip(n); return; }
      case ServerOpcode.TakeScreenshot: { // 15.21+: "client event" (screenshot, achievement, level...)
        const type = msg.getU8();
        switch (type) { // Otc::ClientEventType_t (const.h): comeca em 1
          case 1: msg.getU8(); break; // simple (screenshot type / evento)
          case 2: case 3: msg.getString(); break; // achievement, title
          case 4: msg.getU16(); break; // level
          case 5: msg.getU8(); msg.getU16(); break; // skill
          case 6: case 7: msg.getU16(); msg.getU8(); break; // bestiary, bosstiary
          case 8: msg.getString(); msg.getU8(); break; // quest
          case 9: msg.getU16(); msg.getString(); msg.getU8(); break; // cosmetic
          case 10: msg.getU16(); msg.getString(); break; // proficiency
          default: throw new Error(`client event ${type}`);
        }
        return;
      }
      case ServerOpcode.FullMap: this.parseMapDescription(msg); return;
      case ServerOpcode.MapTopRow: this.parseMapMove(msg, 0, -1); return;
      case ServerOpcode.MapRightRow: this.parseMapMove(msg, 1, 0); return;
      case ServerOpcode.MapBottomRow: this.parseMapMove(msg, 0, 1); return;
      case ServerOpcode.MapLeftRow: this.parseMapMove(msg, -1, 0); return;
      case ServerOpcode.UpdateTile: { const pos = this.getPosition(msg); this.setTileDescription(msg, pos); this.events.onMapDescription?.(); return; }
      case ServerOpcode.CreateOnMap: {
        const pos = this.getPosition(msg);
        const stackPos = msg.getU8();
        const thing = this.getThing(msg);
        this.map.addThing(thing, pos, stackPos);
        return;
      }
      case ServerOpcode.ChangeOnMap: {
        const thing = this.getMappedThing(msg);
        const newThing = this.getThing(msg);
        if (!thing) return;
        const pos = thing.position;
        const stackPos = thing.stackPos;
        if (!this.map.removeThing(thing)) return;
        this.map.addThing(newThing, pos, stackPos);
        return;
      }
      case ServerOpcode.DeleteOnMap: {
        const thing = this.getMappedThing(msg);
        if (thing) this.map.removeThing(thing);
        return;
      }
      case ServerOpcode.MoveCreature: this.parseCreatureMove(msg); return;
      case ServerOpcode.OpenContainer: this.parseOpenContainer(msg); return;
      case ServerOpcode.CloseContainer: { const id = msg.getU8(); this.events.onCloseContainer?.(id); return; }
      case ServerOpcode.CreateContainer: { const id = msg.getU8(); const slot = msg.getU16(); const item = this.getItem(msg); this.events.onContainerAddItem?.(id, slot, item); return; }
      case ServerOpcode.ChangeInContainer: { const id = msg.getU8(); const slot = msg.getU16(); const item = this.getItem(msg); this.events.onContainerUpdateItem?.(id, slot, item); return; }
      case ServerOpcode.DeleteInContainer: {
        const id = msg.getU8();
        const slot = msg.getU16();
        const itemId = msg.getU16();
        const last = itemId !== 0 ? this.getItem(msg, itemId) : null;
        this.events.onContainerRemoveItem?.(id, slot, last);
        return;
      }
      case ServerOpcode.SetInventory: {
        const slot = msg.getU8();
        const item = this.getItem(msg);
        item.position = inventorySlotPosition(slot);
        this.player.inventory[slot] = item;
        this.events.onInventoryChange?.(slot, item);
        return;
      }
      case ServerOpcode.DeleteInventory: { const slot = msg.getU8(); this.player.inventory[slot] = null; this.events.onInventoryChange?.(slot, null); return; }
      case ServerOpcode.Ambient: { const intensity = msg.getU8(); const color = msg.getU8(); this.map.light = { intensity, color }; return; }
      case ServerOpcode.GraphicalEffect: this.parseMagicEffect(msg); return;
      case ServerOpcode.TextEffect: { this.getPosition(msg); msg.getU16(); return; } // remove magic effect
      case ServerOpcode.MissleEffect: { const t = msg.getU8(); if (t <= 2) msg.getU16(); return; } // anthem
      case ServerOpcode.ItemClasses: { const data = this.parseItemClasses(msg); this.events.onForgeConfig?.(data); } return;
      case ServerOpcode.Trappers: { const data = this.parseOpenForge(msg); this.events.onOpenForge?.(data); } return; // 0x87 = sendOpenForge no 15.25
      case ServerOpcode.BrowseForgeHistory: {
        const page = msg.getU16(); const lastPage = msg.getU16(); const n = msg.getU8(); const entries: ForgeHistoryEntry[] = [];
        for (let i = 0; i < n; i++) { const createdAt = msg.getU32(); const action = msg.getU8(); const description = msg.getString(); const bonus = msg.getU8() !== 0; entries.push({ createdAt, action, description, bonus }); }
        this.events.onForgeHistory?.(page, lastPage, entries);
        return;
      }
      case ServerOpcode.CloseForgeWindow: this.events.onCloseForge?.(); return;
      case ServerOpcode.ForgeResult: {
        const action = msg.getU8(); const convergence = msg.getU8() === 1; const success = msg.getU8() === 1;
        let leftId = msg.getU16(); let leftTier = msg.getU8(); const rightId = msg.getU16(); const rightTier = msg.getU8();
        let bonus = 0; let coreCount = 0;
        if (action === 1) msg.getU8();
        else { bonus = msg.getU8(); if (bonus === 2) coreCount = msg.getU8(); else if (bonus >= 4 && bonus <= 8) { leftId = msg.getU16(); leftTier = msg.getU8(); } }
        this.events.onForgeResult?.({ action, convergence, success, leftId, leftTier, rightId, rightTier, bonus, coreCount });
        return;
      }
      case ServerOpcode.CreatureData: {
        const id = msg.getU32();
        const type = msg.getU8();
        if (type === 0) this.getCreature(msg, 0);
        else if (type === 11 || type === 12 || type === 13) { const voc = msg.getU8(); const c = this.map.getCreatureById(id); if (c) c.vocation = voc; }
        else if (type === 14) this.addCreatureIcon(msg, id);
        return;
      }
      case ServerOpcode.CreatureHealth: { const c = this.creatureById(msg); const hp = msg.getU8(); if (c) c.healthPercent = hp; this.touch(c); return; }
      case ServerOpcode.CreatureLight: { const c = this.creatureById(msg); const i = msg.getU8(); const col = msg.getU8(); if (c) c.light = { intensity: i, color: col }; return; }
      case ServerOpcode.CreatureOutfit: { const c = this.creatureById(msg); const o = this.getOutfit(msg); if (c) c.outfit = o; this.touch(c); return; }
      case ServerOpcode.CreatureSpeed: { const c = this.creatureById(msg); const base = msg.getU16(); const speed = msg.getU16(); if (c) { c.speed = speed; c.baseSpeed = base; } return; }
      case ServerOpcode.CreatureSkull: { const c = this.creatureById(msg); const v = msg.getU8(); if (c) c.skull = v; return; }
      case ServerOpcode.CreatureParty: { const c = this.creatureById(msg); const v = msg.getU8(); if (c) c.shield = v; return; }
      case ServerOpcode.CreatureUnpass: { const c = this.creatureById(msg); const v = msg.getU8(); if (c) c.passable = !v; return; }
      case ServerOpcode.CreatureMarks: {
        const c = this.creatureById(msg);
        const squareType = msg.getU8();
        const color = msg.getU8();
        if (!c) return;
        if (squareType === 0) { c.staticSquare = null; c.timedSquare = null; }
        else if (squareType === 2) c.staticSquare = color !== 0 ? color : 1;
        else { c.timedSquare = color; c.timedSquareAt = this.now(); }
        return;
      }
      case ServerOpcode.PlayerHelpers: msg.getU32(); msg.getU16(); return;
      case ServerOpcode.CreatureType: { const c = this.creatureById(msg); const t = msg.getU8(); if (c) c.creatureType = t; return; }
      case ServerOpcode.SendGameNews: msg.getU32(); msg.getU8(); return;
      case ServerOpcode.Blessings: { const bits = msg.getU16(); const state = msg.getU8(); this.events.onBlessings?.(bits, state); return; }
      case ServerOpcode.SendBlessDialog: {
        const n = msg.getU8(); const blessings: BlessingEntry[] = [];
        for (let i = 0; i < n; i++) { const value = blessingValueFromId(msg.getU16()); const count = msg.getU8(); const storeCount = msg.getU8(); blessings.push({ value, name: BLESSING_NAMES[value] ?? `#${value}`, count, storeCount }); }
        const promoted = msg.getU8() !== 0; const promotionReduction = msg.getU8();
        const pvpMinXpLoss = msg.getU8(); const pvpMaxXpLoss = msg.getU8(); const pveXpLoss = msg.getU8();
        const equipPvpLoss = msg.getU8(); const equipPveLoss = msg.getU8();
        const skull = msg.getU8() !== 0; const aol = msg.getU8() !== 0;
        const nl = msg.getU8(); const logs = [];
        for (let i = 0; i < nl; i++) { const timestamp = msg.getU32(); const color = msg.getU8(); const message = msg.getString(); logs.push({ timestamp, color, message }); }
        this.events.onBlessDialog?.({ blessings, promoted, promotionReduction, pvpMinXpLoss, pvpMaxXpLoss, pveXpLoss, equipPvpLoss, equipPveLoss, skull, aol, logs });
        return;
      }
      case ServerOpcode.PremiumTrigger: { const n = msg.getU8(); msg.skip(n); return; }
      case ServerOpcode.PlayerDataBasic: this.parsePlayerInfo(msg); return;
      case ServerOpcode.PlayerData: this.parsePlayerStats(msg); return;
      case ServerOpcode.PlayerSkills: this.parsePlayerSkills(msg); return;
      // 0xA2: u64 de icones (PlayerIcon do Canary) + u8 do taint de Bakragore. Sem o
      // onStatsChanged a barra de vida so' redesenhava no proximo pacote de stats e o
      // icone de condicao aparecia atrasado (ou nem aparecia, parado dentro da PZ)
      case ServerOpcode.PlayerState: { this.player.states = msg.getU64(); msg.getU8(); this.events.onStatsChanged?.(); return; }
      case ServerOpcode.ClearTarget: { const seq = msg.getU32(); this.events.onClearTarget?.(seq); return; }
      case ServerOpcode.SpellDelay: { const id = msg.getU16(); const ms = msg.getU32(); this.player.spellCooldowns.set(id, this.now() + ms); return; }
      case ServerOpcode.SpellGroupDelay: { const g = msg.getU8(); const ms = msg.getU32(); this.player.groupCooldowns.set(g, this.now() + ms); return; }
      case ServerOpcode.MultiUseDelay: msg.getU32(); return;
      case ServerOpcode.PlayerModes: { // chase, safe, pvp (sem fight mode >= 1525)
        const chase = msg.getU8(); const safe = msg.getU8() !== 0; const pvp = msg.getU8();
        this.player.chaseMode = chase; this.player.safeFight = safe; this.player.pvpMode = pvp;
        this.events.onPlayerModes?.(chase, safe, pvp);
        return;
      }
      case ServerOpcode.SetStoreDeepLink: msg.getU8(); return;
      case ServerOpcode.SendRestingAreaState: msg.getU8(); msg.getU8(); msg.getString(); return;
      case ServerOpcode.Talk: this.parseTalk(msg); return;
      case ServerOpcode.Channels: {
        const n = msg.getU8();
        const list = [];
        for (let i = 0; i < n; i++) { const id = msg.getU16(); const name = msg.getString(); list.push({ id, name }); }
        this.events.onChannelList?.(list);
        return;
      }
      case ServerOpcode.OpenChannel: {
        const id = msg.getU16(); const name = msg.getString();
        let n = msg.getU16(); for (let i = 0; i < n; i++) msg.getString();
        n = msg.getU16(); for (let i = 0; i < n; i++) msg.getString();
        this.events.onOpenChannel?.(id, name);
        return;
      }
      case ServerOpcode.OpenPrivateChannel: { const name = msg.getString(); this.events.onOpenPrivateChannel?.(name); return; }
      case ServerOpcode.ExperienceTracker: msg.getU64(); msg.getU64(); return;
      case ServerOpcode.OpenOwnChannel: { const id = msg.getU16(); const name = msg.getString(); this.events.onOpenChannel?.(id, name); return; }
      case ServerOpcode.CloseChannel: { const id = msg.getU16(); this.events.onCloseChannel?.(id); return; }
      case ServerOpcode.TextMessage: this.parseTextMessage(msg); return;
      case ServerOpcode.CancelWalk: { const d = msg.getU8() as DirectionValue; this.events.onCancelWalk?.(d); return; }
      case ServerOpcode.WalkWait: { const ms = msg.getU16(); this.events.onWalkWait?.(ms); return; }
      case ServerOpcode.UnjustifiedStats: msg.skip(7); return;
      case ServerOpcode.PvpSituations: msg.getU8(); return;
      case ServerOpcode.BestiaryRefreshTracker: {
        const isBoss = msg.getU8() !== 0; const n = msg.getU8(); const list: TrackedCreature[] = [];
        for (let i = 0; i < n; i++) {
          const raceId = msg.getU16(); const kills = msg.getU32();
          const stages: [number, number, number] = [msg.getU16(), msg.getU16(), msg.getU16()];
          const completed = msg.getU8() === 4;
          list.push({ raceId, kills, stages, completed });
        }
        this.events.onBestiaryTracker?.(isBoss, list);
        return;
      }
      case ServerOpcode.CyclopediaCharacterInfoData: this.parseCharacterInfo(msg); return;
      case ServerOpcode.Store: {
        const n = msg.getU16(); const categories: StoreCategory[] = [];
        for (let i = 0; i < n; i++) {
          const name = msg.getString(); const state = msg.getU8();
          const ni = msg.getU8(); const icons: string[] = []; for (let j = 0; j < ni; j++) icons.push(msg.getString());
          const parent = msg.getString();
          categories.push({ name, state, icons, parent });
        }
        this.events.onStoreCategories?.(categories);
        return;
      }
      case ServerOpcode.StoreOffers: { const data = this.parseStorePage(msg); this.events.onStorePage?.(data); } return;
      case ServerOpcode.StoreTransactionHistory: {
        const page = msg.getU32(); const pages = msg.getU32(); const n = msg.getU8(); const entries: StoreHistoryEntry[] = [];
        for (let i = 0; i < n; i++) {
          msg.getU32(); const time = msg.getU32(); const mode = msg.getU8(); const amount = msg.getI32(); const coinType = msg.getU8(); const description = msg.getString(); msg.getU8();
          entries.push({ time, mode, amount, coinType, description });
        }
        this.events.onStoreHistory?.(page, pages, entries);
        return;
      }
      case ServerOpcode.StoreCompletePurchase: { msg.getU8(); const message = msg.getString(); this.events.onStorePurchase?.(message); return; }
      case ServerOpcode.StoreError: { const type = msg.getU8(); const message = msg.getString(); this.events.onStoreError?.(type, message); return; }
      case ServerOpcode.RequestPurchaseData: { const offerId = msg.getU32(); const type = msg.getU8(); this.events.onStoreRequestPurchaseData?.(offerId, type); return; }
      case ServerOpcode.MarketEnter: {
        const offersCount = msg.getU8(); const n = msg.getU16(); const depotItems: DepotItem[] = [];
        for (let i = 0; i < n; i++) { const itemId = msg.getU16(); const tier = this.marketTier(msg, itemId); const count = msg.getU16(); depotItems.push({ itemId, tier, count }); }
        this.events.onMarketEnter?.(offersCount, depotItems);
        return;
      }
      case ServerOpcode.MarketLeave: this.events.onMarketLeave?.(); return;
      case ServerOpcode.MarketDetail: {
        const itemId = msg.getU16(); const tier = this.marketTier(msg, itemId);
        const descriptions: Array<[string, string]> = [];
        for (const label of MARKET_DETAIL_LABELS) { const v = msg.getString(); if (v) descriptions.push([label, v]); }
        const stats = (): MarketStats[] => { const n = msg.getU8(); const out: MarketStats[] = []; for (let i = 0; i < n; i++) { const transactions = msg.getU32(); const total = msg.getU64(); const highest = msg.getU64(); const lowest = msg.getU64(); out.push({ transactions, total, highest, lowest }); } return out; };
        const buyStats = stats(); const sellStats = stats();
        this.events.onMarketDetail?.({ itemId, tier, descriptions, buyStats, sellStats });
        return;
      }
      case ServerOpcode.MarketBrowse: {
        const request = msg.getU8();
        let itemId = 0; let tier = 0;
        if (request === MarketRequest.ItemBrowse) { itemId = msg.getU16(); tier = this.marketTier(msg, itemId); }
        const offers = (action: number): MarketOffer[] => {
          const n = msg.getU32(); const out: MarketOffer[] = [];
          for (let i = 0; i < n; i++) {
            const timestamp = msg.getU32(); const counter = msg.getU16();
            let id = itemId; let t = tier;
            if (request !== MarketRequest.ItemBrowse) { id = msg.getU16(); t = this.marketTier(msg, id); }
            const amount = msg.getU16(); const price = msg.getU64();
            let playerName = ""; let state = 0;
            if (request === MarketRequest.OwnHistory) state = msg.getU8();
            else if (request === MarketRequest.ItemBrowse) playerName = msg.getString();
            out.push({ timestamp, counter, action, itemId: id, tier: t, amount, price, playerName, state });
          }
          return out;
        };
        const buy = offers(0); const sell = offers(1);
        this.events.onMarketOffers?.(request, itemId, tier, buy, sell);
        return;
      }
      case ServerOpcode.BestiaryRaces: {
        const n = msg.getU16(); const classes: BestiaryClass[] = [];
        for (let i = 0; i < n; i++) { const name = msg.getString(); const count = msg.getU16(); const unlocked = msg.getU16(); classes.push({ index: i, name, count, unlocked }); }
        this.events.onBestiaryClasses?.(classes);
        return;
      }
      case ServerOpcode.BestiaryOverview: {
        const className = msg.getString(); const n = msg.getU16(); const entries: BestiaryOverviewEntry[] = [];
        for (let i = 0; i < n; i++) {
          const raceId = msg.getU16(); const progress = msg.getU8();
          const occurrence = progress > 0 ? msg.getU8() : 0;
          const animusBonus = msg.getU16();
          entries.push({ raceId, progress, occurrence, animusBonus });
        }
        const animusPoints = msg.getU16();
        this.events.onBestiaryOverview?.(className, entries, animusPoints);
        return;
      }
      case ServerOpcode.BestiaryMonsterData: { const data = this.parseBestiaryMonster(msg); this.events.onBestiaryMonster?.(data); } return;
      case ServerOpcode.BestiaryCharmsData: {
        const resetAllCost = Number(msg.getU64()); const n = msg.getU8(); const charms: CharmData[] = [];
        for (let i = 0; i < n; i++) {
          const id = msg.getU8(); const tier = msg.getU8(); const assigned = msg.getU8() === 1;
          let raceId = 0; let removeCost = 0;
          if (assigned) { raceId = msg.getU16(); removeCost = msg.getU32(); }
          charms.push({ id, tier, assigned, raceId, removeCost });
        }
        const slots = msg.getU8(); const nf = msg.getU16(); const finished: number[] = [];
        for (let i = 0; i < nf; i++) finished.push(msg.getU32());
        this.events.onBestiaryCharms?.(resetAllCost, charms, slots, finished);
        return;
      }
      case ServerOpcode.TaskHuntingBasicData: { const n = msg.getU16(); for (let i = 0; i < n; i++) msg.getU16(); return; } // GameTaskboard: mastered race ids
      case ServerOpcode.TaskHuntingData: this.parseTaskHuntingData(msg); return;
      case ServerOpcode.BosstiaryCooldownTimer: { const n = msg.getU16(); for (let i = 0; i < n; i++) { msg.getU32(); msg.getU64(); } return; }
      case ServerOpcode.FloorChangeUp: this.parseFloorChangeUp(msg); return;
      case ServerOpcode.FloorChangeDown: this.parseFloorChangeDown(msg); return;
      case ServerOpcode.LootContainers: { msg.getU8(); const n = msg.getU8(); for (let i = 0; i < n; i++) { msg.getU8(); msg.getU16(); msg.getU16(); } return; }
      case ServerOpcode.MonkData: {
        // 0 harmonia (u8 0..5), 1 sereno (u8 bool), 2 virtudes (count + u16 cada)
        const sub = msg.getU8();
        if (sub === 0) this.player.harmony = msg.getU8();
        else if (sub === 1) this.player.serene = msg.getU8() !== 0;
        else if (sub === 2) { const n = msg.getU8(); for (let i = 0; i < n; i++) msg.getU16(); }
        return;
      }
      case ServerOpcode.WeaponProficiencyInfo: this.parseWeaponProficiencyInfo(msg); return;
      case ServerOpcode.OpenWheelWindow: this.parseWheelData(msg); return;
      case ServerOpcode.GemAtelierRevealed: { const gemIndex = msg.getU16(); this.events.onWheelGemRevealed?.(gemIndex); return; }
      case ServerOpcode.CyclopediaHousesInfo: { msg.getU32(); msg.skip(7); msg.getU32(); const n = msg.getU16(); for (let i = 0; i < n; i++) msg.getU32(); return; }
      case ServerOpcode.ExivaRestrictions: {
        msg.skip(6);
        for (let k = 0; k < 4; k++) { const n = msg.getU16(); for (let i = 0; i < n; i++) msg.getString(); }
        return;
      }
      case ServerOpcode.SendUpdateImpactTracker: {
        const t = msg.getU8(); const amount = msg.getU32(); let element = 0; let target = "";
        if (t === 1) element = msg.getU8(); else if (t === 2) { element = msg.getU8(); target = msg.getString(); }
        this.events.onImpactTracker?.(t, amount, element, target);
        return;
      }
      case ServerOpcode.SendItemsPrice: {
        const n = msg.getU16();
        for (let i = 0; i < n; i++) {
          const itemId = msg.getU16();
          const t = this.things.get(itemId, ThingCategory.Item);
          if (t && t.classification > 0) msg.getU8();
          msg.getU64();
        }
        return;
      }
      case ServerOpcode.SendUpdateSupplyTracker: { const id = msg.getU16(); this.events.onSupplyTracker?.(id); return; }
      case ServerOpcode.SendUpdateLootTracker: { const item = this.getItem(msg); const name = msg.getString(); this.events.onLootTracker?.(item, name); return; }
      case ServerOpcode.QuestTracker: this.parseQuestTracker(msg); return;
      case ServerOpcode.SpecialContainer: { const stash = msg.getU8() === 1; const market = msg.getU8() === 1; this.events.onSpecialContainers?.(stash, market); return; }
      case ServerOpcode.QuestLog: {
        const n = msg.getU16(); const quests: QuestEntry[] = [];
        for (let i = 0; i < n; i++) { const id = msg.getU16(); const name = msg.getString(); const completed = msg.getU8() !== 0; quests.push({ id, name, completed }); }
        this.events.onQuestLog?.(quests);
        return;
      }
      case ServerOpcode.QuestLine: {
        const questId = msg.getU16(); const n = msg.getU8(); const missions: QuestMission[] = [];
        for (let i = 0; i < n; i++) { const id = msg.getU16(); const name = msg.getString(); const description = msg.getString(); missions.push({ id, name, description }); }
        this.events.onQuestLine?.(questId, missions);
        return;
      }
      case ServerOpcode.KillTracker: {
        const name = msg.getString(); const outfit = this.getOutfit(msg, false); const n = msg.getU8(); const items: Item[] = [];
        for (let i = 0; i < n; i++) items.push(this.getItem(msg));
        this.events.onKillTracker?.(name, outfit, items);
        return;
      }
      case ServerOpcode.ChooseOutfit: { const data = this.parseOutfitWindow(msg); this.events.onOpenOutfitWindow?.(data); } return;
      case ServerOpcode.VipAdd: {
        const id = msg.getU32(); const name = msg.getString(); const description = msg.getString();
        const iconId = msg.getU32(); const notifyLogin = msg.getU8() !== 0; const status = msg.getU8();
        const n = msg.getU8(); const groups: number[] = [];
        for (let i = 0; i < n; i++) groups.push(msg.getU8());
        this.events.onVipAdd?.({ id, name, description, iconId, notifyLogin, status, groups });
        return;
      }
      case ServerOpcode.VipState: { const id = msg.getU32(); const status = msg.getU8(); this.events.onVipState?.(id, status); return; }
      case ServerOpcode.VipLogout: { // GameVipGroups: lista de grupos
        const n = msg.getU8(); const groups = [];
        for (let i = 0; i < n; i++) { const id = msg.getU8(); const name = msg.getString(); const editable = msg.getU8() !== 0; groups.push({ id, name, editable }); }
        msg.getU8(); // grupos restantes
        this.events.onVipGroups?.(groups);
        return;
      }
      case ServerOpcode.OpenNpcTrade: {
        const npcName = msg.getString();
        const currency = msg.getU16(); const currencyName = msg.getString();
        const n = msg.getU16(); const items: NpcTradeItem[] = [];
        for (let i = 0; i < n; i++) {
          const itemId = msg.getU16(); const count = msg.getU8(); const name = msg.getString();
          const weight = msg.getU32(); let buyPrice = msg.getU32(); let sellPrice = msg.getU32();
          if (buyPrice === 0xffffffff) buyPrice = 0;
          if (sellPrice === 0xffffffff) sellPrice = 0;
          items.push({ itemId, count, name, weight, buyPrice, sellPrice });
        }
        this.events.onOpenNpcTrade?.({ npcName, currency, currencyName, items });
        return;
      }
      case ServerOpcode.PlayerGoods: { // >= 1281: sem o u64 de dinheiro; GameDoubleShopSellAmount: u16
        const n = msg.getU16(); const goods = [];
        for (let i = 0; i < n; i++) { const itemId = msg.getU16(); const amount = msg.getU16(); goods.push({ itemId, amount }); }
        this.events.onPlayerGoods?.(goods);
        return;
      }
      case ServerOpcode.CloseNpcTrade: this.events.onCloseNpcTrade?.(); return;
      case ServerOpcode.BestiaryEntryChanged: { const raceId = msg.getU16(); this.events.onBestiaryEntryChanged?.(raceId); return; } // estagio do bestiary / eco do tracker
      case ServerOpcode.TutorialHint: msg.getU8(); return;
      case ServerOpcode.AutomapFlag: { const sub = msg.getU8(); if (sub !== 0) throw new Error(`automap subtype ${sub}`); this.getPosition(msg); msg.getU8(); msg.getString(); return; }
      case ServerOpcode.SendDailyRewardCollectionState: msg.getU8(); return;
      case ServerOpcode.SendDailyReward: { this.events.onDailyReward?.(this.parseDailyReward(msg)); return; }
      case ServerOpcode.SendOpenRewardWall: { this.events.onOpenRewardWall?.(this.parseOpenRewardWall(msg)); return; }
      case ServerOpcode.SendCloseRewardWall: this.events.onCloseRewardWall?.(); return;
      case ServerOpcode.SendRewardHistory: {
        const n = msg.getU8();
        const entries: RewardHistoryEntry[] = [];
        for (let i = 0; i < n; i++) {
          const timestamp = msg.getU32();
          const premium = msg.getU8() !== 0;
          const description = msg.getString();
          const daystreak = msg.getU16();
          entries.push({ timestamp, premium, description, daystreak });
        }
        this.events.onRewardHistory?.(entries);
        return;
      }
      case ServerOpcode.CoinBalance: { if (msg.getU8()) { const coins = msg.getU32(); const transferable = msg.getU32(); const auction = msg.getU32(); this.player.resources.set(90, coins); this.player.resources.set(91, transferable); this.player.resources.set(92, auction); this.events.onCoinBalance?.(coins, transferable, auction); } return; }
      case ServerOpcode.SendPreyFreeRerolls: msg.getU32(); return; // GameBosstiary: bosstiary entry changed
      case ServerOpcode.SendPreyTimeLeft: { const slot = msg.getU8(); const t = msg.getU16(); this.events.onPreyTimeLeft?.(slot, t); return; }
      case ServerOpcode.SendPreyData: this.parsePreyData(msg); return;
      case ServerOpcode.SendPreyRerollPrice: { const price = msg.getU32(); const wc = msg.getU8(); const direct = msg.getU8(); this.events.onPreyPrices?.(price, wc, direct); return; } // GameTaskboard: sem os precos do task hunting
      case ServerOpcode.SendShowDescription: msg.getU32(); msg.getString(); return;
      case ServerOpcode.SendError: { const code = msg.getU8(); const text = msg.getString(); if (code === 1) this.events.onImbuementResult?.(text); else this.events.onTextMessage?.(MessageMode.Failure, text); return; }
      case ServerOpcode.SendImbuementWindow: { const data = this.parseImbuementWindow(msg); this.events.onImbuementWindow?.(data); } return;
      case ServerOpcode.SendCloseImbuementWindow: this.events.onCloseImbuementWindow?.(); return;
      case ServerOpcode.ResourceBalance: {
        const type = msg.getU8();
        // charm/minor/max charm/max minor (30..33) e bounty points/soulseals (86/87) sao u32; o resto u64
        const value = [30, 31, 32, 33, 86, 87].includes(type) ? msg.getU32() : Number(msg.getU64());
        this.player.resources.set(type, value);
        this.events.onResourceBalance?.(type, value);
        return;
      }
      case ServerOpcode.WorldTime: msg.getU8(); msg.getU8(); return;
      case ServerOpcode.CoinBalanceUpdating: { const action = msg.getU8(); this.events.onCoinBalanceUpdating?.(action === 0); return; } // o Canary manda so' o byte (0 = atualizando, 1 = pronto)
      case ServerOpcode.ChannelEvent: msg.getU16(); msg.getString(); msg.getU8(); return;
      case ServerOpcode.PlayerInventory: {
        const n = msg.getU16();
        for (let i = 0; i < n; i++) { msg.getU16(); msg.getU8(); this.readPackedCount(msg); }
        return;
      }
      /**
       * 0xFA: janela modal do servidor (ModalWindow do Lua). O pacote era LIDO e
       * jogado fora — o jogador usava a estatua de treino, o servidor mandava a
       * janela de escolher a skill e nao aparecia NADA. Formato do
       * ProtocolGame::parseModalDialog: escape vem ANTES de enter (versao > 970).
       */
      case ServerOpcode.ModalDialog: {
        const id = msg.getU32();
        const title = msg.getString();
        const message = msg.getString();
        const buttons: ModalDialogEntry[] = [];
        let n = msg.getU8();
        for (let i = 0; i < n; i++) { const text = msg.getString(); buttons.push({ id: msg.getU8(), text }); }
        const choices: ModalDialogEntry[] = [];
        n = msg.getU8();
        for (let i = 0; i < n; i++) { const text = msg.getString(); choices.push({ id: msg.getU8(), text }); }
        const escapeButton = msg.getU8();
        const enterButton = msg.getU8();
        const priority = msg.getU8() !== 0;
        this.events.onModalDialog?.({ id, title, message, buttons, choices, enterButton, escapeButton, priority });
        return;
      }
      case ServerOpcode.CreatureTyping: { const c = this.creatureById(msg); const t = msg.getU8(); if (c) c.typing = t !== 0; return; }
      default:
        throw new UnknownOpcodeError(opcode, msg.position - 1);
    }
  }

  // ------------------------------------------------------------------ login
  private parseLogin(msg: InputMessage): void {
    const playerId = msg.getU32();
    const serverBeat = msg.getU16();
    const a = msg.getDouble();
    const b = msg.getDouble();
    const c = msg.getDouble();
    // GameDynamicBugReporter ligado: sem o byte canReportBugs
    msg.getU8(); // can change pvp frame
    msg.getU8(); // expert mode
    { const url = msg.getString(); const packet = msg.getU16(); this.events.onStoreInit?.(url, packet); }
    msg.getU16(); // coins packet size
    msg.getU8(); // exiva enabled
    // GameTournamentPackets foi desligado >= 1314
    this.player.id = playerId;
    this.player.serverBeat = serverBeat;
    this.player.speedFormula = { a, b, c };
    this.map.addCreature(this.player);
    this.events.onLoginSuccess?.(playerId);
  }

  // ------------------------------------------------------------------ mapa
  private getPosition(msg: InputMessage): Position {
    const x = msg.getU16();
    const y = msg.getU16();
    const z = msg.getU8();
    return { x, y, z };
  }

  private parseMapDescription(msg: InputMessage): void {
    const pos = this.getPosition(msg);
    if (!this.mapKnown) this.player.position = pos;
    this.map.setCentralPosition(pos);
    const r = this.map.awareRange;
    this.setMapDescription(msg, pos.x - r.left, pos.y - r.top, pos.z, awareWidth(r), awareHeight(r));
    this.mapKnown = true;
    this.events.onMapDescription?.();
  }

  private parseMapMove(msg: InputMessage, dx: number, dy: number): void {
    // GameMapMovePosition DESLIGADO em 1525: o servidor nao manda posicao no 0x65..0x68
    // (Canary: addByte(0x66) + GetMapDescription direto); a base e' a posicao central
    const p = this.map.centralPosition;
    const pos = { x: p.x + dx, y: p.y + dy, z: p.z };
    const r = this.map.awareRange;
    if (dy < 0) this.setMapDescription(msg, pos.x - r.left, pos.y - r.top, pos.z, awareWidth(r), 1);
    else if (dy > 0) this.setMapDescription(msg, pos.x - r.left, pos.y + r.bottom, pos.z, awareWidth(r), 1);
    else if (dx > 0) this.setMapDescription(msg, pos.x + r.right, pos.y - r.top, pos.z, 1, awareHeight(r));
    else this.setMapDescription(msg, pos.x - r.left, pos.y - r.top, pos.z, 1, awareHeight(r));
    this.map.setCentralPosition(pos);
    this.events.onMapDescription?.();
  }

  private parseFloorDescription(msg: InputMessage): void {
    const pos = this.getPosition(msg);
    const floor = msg.getU8();
    if (pos.z === floor) {
      if (!this.mapKnown) this.player.position = pos;
      this.map.setCentralPosition(pos);
      this.mapKnown = true;
    }
    const r = this.map.awareRange;
    this.setFloorDescription(msg, pos.x - r.left, pos.y - r.top, floor, awareWidth(r), awareHeight(r), pos.z - floor, 0);
    this.events.onMapDescription?.();
  }

  private parseFloorChangeUp(msg: InputMessage): void {
    const r = this.map.awareRange;
    const p = this.map.centralPosition; // sem GameMapMovePosition
    const pos = { x: p.x, y: p.y, z: p.z - 1 };
    let skip = 0;
    if (pos.z === MAP_SEA_FLOOR) {
      for (let i = MAP_SEA_FLOOR - MAP_AWARE_UNDERGROUND_RANGE; i >= 0; --i) {
        skip = this.setFloorDescription(msg, pos.x - r.left, pos.y - r.top, i, awareWidth(r), awareHeight(r), 8 - i, skip);
      }
    } else if (pos.z > MAP_SEA_FLOOR) {
      this.setFloorDescription(msg, pos.x - r.left, pos.y - r.top, pos.z - MAP_AWARE_UNDERGROUND_RANGE, awareWidth(r), awareHeight(r), 3, skip);
    }
    this.map.setCentralPosition({ x: pos.x + 1, y: pos.y + 1, z: pos.z });
    this.events.onMapDescription?.();
  }

  private parseFloorChangeDown(msg: InputMessage): void {
    const r = this.map.awareRange;
    const p = this.map.centralPosition; // sem GameMapMovePosition
    const pos = { x: p.x, y: p.y, z: p.z + 1 };
    let skip = 0;
    if (pos.z === MAP_UNDERGROUND_FLOOR) {
      for (let i = pos.z, j = -1; i <= pos.z + MAP_AWARE_UNDERGROUND_RANGE; ++i, --j) {
        skip = this.setFloorDescription(msg, pos.x - r.left, pos.y - r.top, i, awareWidth(r), awareHeight(r), j, skip);
      }
    } else if (pos.z > MAP_UNDERGROUND_FLOOR && pos.z < MAP_MAX_Z - 1) {
      this.setFloorDescription(msg, pos.x - r.left, pos.y - r.top, pos.z + MAP_AWARE_UNDERGROUND_RANGE, awareWidth(r), awareHeight(r), -3, skip);
    }
    this.map.setCentralPosition({ x: pos.x - 1, y: pos.y - 1, z: pos.z });
    this.events.onMapDescription?.();
  }

  private setMapDescription(msg: InputMessage, x: number, y: number, z: number, width: number, height: number): void {
    let startz: number;
    let endz: number;
    let zstep: number;
    if (z > MAP_SEA_FLOOR) {
      startz = z - MAP_AWARE_UNDERGROUND_RANGE;
      endz = Math.min(z + MAP_AWARE_UNDERGROUND_RANGE, MAP_MAX_Z);
      zstep = 1;
    } else {
      startz = MAP_SEA_FLOOR;
      endz = 0;
      zstep = -1;
    }
    let skip = 0;
    for (let nz = startz; nz !== endz + zstep; nz += zstep) {
      skip = this.setFloorDescription(msg, x, y, nz, width, height, z - nz, skip);
    }
  }

  private setFloorDescription(msg: InputMessage, x: number, y: number, z: number, width: number, height: number, offset: number, skip: number): number {
    for (let nx = 0; nx < width; ++nx) {
      for (let ny = 0; ny < height; ++ny) {
        const tilePos = { x: x + nx + offset, y: y + ny + offset, z };
        if (skip === 0) skip = this.setTileDescription(msg, tilePos);
        else { this.map.cleanTile(tilePos); --skip; }
      }
    }
    return skip;
  }

  private setTileDescription(msg: InputMessage, pos: Position): number {
    this.map.cleanTile(pos);
    for (let stackPos = 0; stackPos < 256; ++stackPos) {
      if (msg.peekU16() >= 0xff00) return msg.getU16() & 0xff;
      // GameEnvironmentEffect desligado >= 1281
      const thing = this.getThing(msg);
      this.map.addThing(thing, pos, stackPos);
    }
    return 0;
  }

  private parseCreatureMove(msg: InputMessage): void {
    const thing = this.getMappedThing(msg);
    const newPos = this.getPosition(msg);
    // New Walking (OTCR): o servidor manda a duracao crua do passo; o client anima nesse tempo
    const serverStepDuration = this.otcr ? msg.getU16() : 0;
    if (!thing || !thing.isCreature) return;
    const oldPos = thing.position;
    if (!this.map.removeThing(thing)) return;
    const creature = thing;
    if (creature === this.player) {
      const p = this.player;
      const predicted = p.preWalks.length > 0 && positionEquals(p.preWalks[0]!, newPos);
      if (predicted) {
        // o passo ja esta animando desde o prewalk: so confirma — e adota a duracao que o
        // servidor mandou (e' ela que dita a cadencia real; a previsao e' so' o chute inicial)
        p.preWalks.shift();
        if (p.preWalks.length === 0) p.predictedPosition = null;
        if (serverStepDuration > 0 && p.walk && positionEquals(p.walk.to, newPos)) {
          p.walk.duration = serverStepDuration;
          p.lastStepDuration = serverStepDuration;
        }
      } else {
        p.preWalks = [];
        p.predictedPosition = null;
        creature.direction = directionBetween(oldPos, newPos);
        const duration = serverStepDuration || this.stepDuration(creature, newPos);
        creature.walk = { from: oldPos, to: newPos, direction: creature.direction, startedAt: this.now(), duration };
        creature.lastStepDuration = duration;
      }
      this.map.addThing(creature, newPos, -1);
      this.events.onLocalPlayerMoved?.(oldPos, newPos, predicted);
      this.events.onStatsChanged?.();
      return;
    }
    creature.direction = directionBetween(oldPos, newPos);
    const duration = serverStepDuration || this.stepDuration(creature, newPos);
    creature.walk = { from: oldPos, to: newPos, direction: creature.direction, startedAt: this.now(), duration };
    creature.lastStepDuration = duration;
    this.map.addThing(creature, newPos, -1);
  }

  /**
   * Duracao de UM passo reto, igual ao Canary sob New Walking: floor(1000*groundSpeed /
   * calculatedStepSpeed), SEM arredondar ao beat (o servidor tambem nao arredonda). A
   * diagonal anima em 1x (como o .exe/OTCv8); o custo 3x dela e' so' o cooldown do
   * proximo passo (GameSession.canWalk).
   */
  stepDuration(c: Creature, to: Position): number {
    if (c.speed < 1) return 0;
    const ground = this.map.getTile(to)?.groundSpeed || 150;
    const speed = this.player.calculatedStepSpeed(c.speed);
    return Math.max(1, Math.floor((1000 * ground) / Math.max(1, speed)));
  }

  // ------------------------------------------------------------------ things
  private getThing(msg: InputMessage): Thing {
    const id = msg.getU16();
    if (id === 0) throw new Error("thing id 0");
    if (id === ThingMarker.UnknownCreature || id === ThingMarker.OutdatedCreature || id === ThingMarker.Creature) {
      const c = this.getCreature(msg, id);
      if (!c) throw new Error("criatura invalida no tile");
      return c;
    }
    return this.getItem(msg, id);
  }

  private getMappedThing(msg: InputMessage): Thing | undefined {
    const x = msg.getU16();
    if (x !== 0xffff) {
      const y = msg.getU16();
      const z = msg.getU8();
      const stackPos = msg.getU8();
      return this.map.getThing({ x, y, z }, stackPos);
    }
    const id = msg.getU32();
    return this.map.getCreatureById(id);
  }

  private creatureById(msg: InputMessage): Creature | undefined {
    return this.map.getCreatureById(msg.getU32());
  }

  private touch(c: Creature | undefined): void { if (c) this.map.version++; }

  getItem(msg: InputMessage, id = 0): Item {
    if (id === 0) id = msg.getU16();
    const type = this.things.get(id, ThingCategory.Item);
    if (!type) throw new Error(`item ${id} nao existe no appearances`);
    const item = new Item(type);
    if (type.isStackable || type.isFluidContainer || type.isSplash) item.count = msg.getU8();
    // GameItemAnimationPhase desligado >= 1281
    if (type.isContainer) {
      const containerType = msg.getU8();
      switch (containerType) {
        case 1: item.quickLootFlags = msg.getU32(); break;
        case 2: msg.getU32(); break;
        case 3: item.quickLootFlags = msg.getU32(); msg.getU32(); break;
        case 4: break;
        case 8: msg.getU32(); break;
        case 9: item.quickLootFlags = msg.getU32(); msg.getU32(); break;
        case 11: item.quickLootFlags = msg.getU32(); msg.getU32(); msg.getU32(); break;
        default: break;
      }
    }
    if (type.flags.so === 1) { // podium (show_off_socket)
      const lookType = msg.getU16();
      if (lookType !== 0) msg.skip(5);
      else msg.getU16(); // lookTypeEx
      const mount = msg.getU16();
      if (mount !== 0) msg.skip(4);
      msg.getU8(); // direction
      msg.getU8(); // visible
    }
    if (type.classification > 0) item.tier = msg.getU8();
    if (type.hasClockExpire || type.hasExpire || type.hasExpireStop) { item.duration = msg.getU32(); msg.getU8(); }
    if (type.hasWearOut) { item.charges = msg.getU32(); msg.getU8(); }
    if (type.isDecoKit) msg.getU16();
    if (this.otcr) msg.getString(); // GameItemShader: o Canary manda em TODO item no modo OTCR
    return item;
  }

  /**
   * 0xC8 (ChooseOutfit) do 15.25: outfit atual (com o bloco OTCR), cores da montaria
   * (so' quando nao ha' montaria — o Canary sempre manda os 4 bytes nesse caso),
   * familiar atual, listas de outfits/montarias/familiars com "mode" (1 = loja, com
   * u32 de offerId), 3 flags (try outfit / mounted / random mount) e, no modo OTCR,
   * as listas de wings/auras/effects/shaders (u8 de tamanho).
   */
  private parseOutfitWindow(msg: InputMessage): OutfitWindowData {
    const current = this.getOutfit(msg);
    const mountColors: [number, number, number, number] = [0, 0, 0, 0];
    if (current.mount === 0) for (let i = 0; i < 4; i++) mountColors[i] = msg.getU8();
    const familiar = msg.getU16();
    const outfits: OutfitWindowData["outfits"] = [];
    const nOutfits = msg.getU16();
    for (let i = 0; i < nOutfits; i++) {
      const id = msg.getU16(); const name = msg.getString(); const addons = msg.getU8(); const mode = msg.getU8();
      if (mode === 1) msg.getU32();
      outfits.push({ id, name, addons, mode });
    }
    const mounts: OutfitWindowData["mounts"] = [];
    const nMounts = msg.getU16();
    for (let i = 0; i < nMounts; i++) {
      const id = msg.getU16(); const name = msg.getString(); const mode = msg.getU8();
      if (mode === 1) msg.getU32();
      mounts.push({ id, name, mode });
    }
    const familiars: OutfitWindowData["familiars"] = [];
    const nFamiliars = msg.getU16();
    for (let i = 0; i < nFamiliars; i++) {
      const id = msg.getU16(); const name = msg.getString(); const mode = msg.getU8();
      if (mode === 1) msg.getU32();
      familiars.push({ id, name, mode });
    }
    msg.getU8(); // try outfit
    const mounted = msg.getU8() !== 0;
    const randomizeMount = msg.getU8() !== 0;
    const attached = (): AttachedChoice[] => {
      const n = msg.getU8(); const list: AttachedChoice[] = [];
      for (let i = 0; i < n; i++) { const id = msg.getU16(); const name = msg.getString(); list.push({ id, name }); }
      return list;
    };
    const wings = this.otcr ? attached() : [];
    const auras = this.otcr ? attached() : [];
    const effects = this.otcr ? attached() : [];
    const shaders = this.otcr ? attached() : [];
    return { current, mountColors, familiar, outfits, mounts, familiars, mounted, randomizeMount, wings, auras, effects, shaders };
  }

  getOutfit(msg: InputMessage, parseMount = true): Outfit {
    const outfit: Outfit = { lookType: 0, lookTypeEx: 0, head: 0, body: 0, legs: 0, feet: 0, addons: 0, mount: 0, wings: 0, aura: 0, effect: 0, shader: "" };
    const lookType = msg.getU16();
    if (lookType !== 0) {
      outfit.head = msg.getU8();
      outfit.body = msg.getU8();
      outfit.legs = msg.getU8();
      outfit.feet = msg.getU8();
      outfit.addons = msg.getU8();
      outfit.lookType = this.things.isValid(lookType, ThingCategory.Creature) ? lookType : 0;
    } else {
      const lookTypeEx = msg.getU16();
      outfit.lookTypeEx = this.things.isValid(lookTypeEx, ThingCategory.Item) ? lookTypeEx : 0;
    }
    if (parseMount) {
      const mount = msg.getU16();
      if (mount !== 0) msg.skip(4); // cores da montaria
      outfit.mount = mount;
      if (this.otcr) {
        // AddOutfitCustomOTCR: so' nos outfits completos (AddOutfit); prey e kill tracker
        // escrevem o looktype a mao, sem o bloco — igual ao getOutfit(msg, false) do OTClient
        outfit.wings = msg.getU16();
        outfit.aura = msg.getU16();
        outfit.effect = msg.getU16();
        outfit.shader = msg.getString();
      }
    }
    return outfit;
  }

  private getCreature(msg: InputMessage, type: number): Creature | undefined {
    if (type === 0) type = msg.getU16();
    let creature: Creature | undefined;
    const known = type !== ThingMarker.UnknownCreature;
    if (type === ThingMarker.OutdatedCreature || type === ThingMarker.UnknownCreature) {
      if (known) {
        creature = this.map.getCreatureById(msg.getU32());
      } else {
        const removeId = msg.getU32();
        const id = msg.getU32();
        if (id === removeId) creature = this.map.getCreatureById(id);
        else this.map.removeCreatureById(removeId);
        let creatureType = msg.getU8();
        let masterId = 0;
        if (creatureType === CreatureType.SummonOwn) {
          masterId = msg.getU32();
          if (this.player.id !== masterId) creatureType = CreatureType.SummonOther;
        }
        const name = msg.getString();
        if (!creature) {
          if (id === this.player.id) creature = this.player;
          else creature = new Creature();
        }
        creature.id = id;
        creature.name = name;
        creature.masterId = masterId;
        creature.creatureType = creatureType;
        this.map.addCreature(creature);
      }
      const healthPercent = msg.getU8();
      const direction = msg.getU8() as DirectionValue;
      const outfit = this.getOutfit(msg);
      const lightIntensity = msg.getU8();
      const lightColor = msg.getU8();
      const speed = msg.getU16();
      this.addCreatureIcon(msg, creature?.id ?? 0);
      const skull = msg.getU8();
      const shield = msg.getU8();
      let emblem = 0;
      if (!known) emblem = msg.getU8();
      let creatureType = msg.getU8(); // GameThingMarks
      let masterId = 0;
      if (creatureType === CreatureType.SummonOwn) {
        masterId = msg.getU32();
        if (this.player.id !== masterId) creatureType = CreatureType.SummonOther;
      } else if (creatureType === CreatureType.Player) {
        const vocation = msg.getU8();
        if (creature) creature.vocation = vocation;
      }
      const icon = msg.getU8(); // GameCreatureIcons
      const mark = msg.getU8(); // GameThingMarks
      msg.getU8(); // inspection type
      const unpass = msg.getU8() !== 0;
      let shader = "";
      let attached: number[] = [];
      if (this.otcr) { // GameCreatureShader + GameCreatureAttachedEffect
        shader = msg.getString();
        const n = msg.getU8();
        attached = [];
        for (let i = 0; i < n; i++) attached.push(msg.getU16());
      }
      if (creature) {
        creature.shader = shader;
        creature.attachedEffects = attached;
        creature.healthPercent = healthPercent;
        creature.direction = direction;
        creature.outfit = outfit;
        creature.speed = speed;
        creature.skull = skull;
        creature.shield = shield;
        creature.passable = !unpass;
        creature.light = { intensity: lightIntensity, color: lightColor };
        creature.masterId = masterId;
        creature.staticSquare = mark === 0xff ? null : mark;
        if (emblem > 0) creature.emblem = emblem;
        if (creatureType > 0) creature.creatureType = creatureType;
        if (icon > 0) creature.icon = icon;
        if (creature === this.player && !this.player.known) this.player.known = true;
      }
    } else if (type === ThingMarker.Creature) {
      creature = this.map.getCreatureById(msg.getU32());
      const direction = msg.getU8() as DirectionValue;
      const unpass = msg.getU8() !== 0;
      if (creature) { creature.direction = direction; creature.passable = !unpass; }
    } else {
      throw new Error(`marcador de criatura invalido ${type}`);
    }
    return creature;
  }

  private addCreatureIcon(msg: InputMessage, creatureId: number): void {
    const n = msg.getU8();
    const icons = [];
    for (let i = 0; i < n; i++) {
      const icon = msg.getU8();
      const category = msg.getU8();
      const count = msg.getU16();
      icons.push({ icon, category, count });
    }
    const c = this.map.getCreatureById(creatureId);
    if (c) c.icons = icons;
  }

  // ------------------------------------------------------------------ efeitos
  private parseMagicEffect(msg: InputMessage): void {
    const pos = this.getPosition(msg);
    let effectType = msg.getU8();
    while (effectType !== MAGIC_EFFECT.EndLoop) {
      switch (effectType) {
        case MAGIC_EFFECT.Delay:
        case MAGIC_EFFECT.Delta:
          msg.getU8();
          break;
        case MAGIC_EFFECT.Distance:
        case MAGIC_EFFECT.DistanceReversed: {
          const shotId = msg.getU16();
          const offsetX = msg.getI8();
          const offsetY = msg.getI8();
          msg.getU8(); // effect source (GameEffectSource)
          const type = this.things.get(shotId, ThingCategory.Missile);
          if (!type) return;
          const other = { x: pos.x + offsetX, y: pos.y + offsetY, z: pos.z };
          const missile = effectType === MAGIC_EFFECT.Distance ? new Missile(type, pos, other, this.now()) : new Missile(type, other, pos, this.now());
          this.map.missiles.push(missile);
          this.map.version++;
          break;
        }
        case MAGIC_EFFECT.CreateEffect: {
          const effectId = msg.getU16();
          msg.getU8(); // effect source
          const type = this.things.get(effectId, ThingCategory.Effect);
          if (type) this.map.addEffect(new Effect(type, this.now()), pos);
          break;
        }
        case MAGIC_EFFECT.SoundMain: msg.getU8(); msg.getU16(); break;
        case MAGIC_EFFECT.SoundSecondary: msg.getU8(); msg.getU8(); msg.getU16(); break;
        default: break;
      }
      effectType = msg.getU8();
    }
  }

  // ------------------------------------------------------------------ player
  private parsePlayerStats(msg: InputMessage): void {
    const s = this.player.stats;
    s.health = msg.getU32();
    s.maxHealth = msg.getU32();
    s.freeCapacity = Math.floor(msg.getU32() / 100);
    s.experience = msg.getU64();
    s.level = msg.getU16();
    s.levelPercent = Math.floor(msg.getU16() / 100);
    msg.getU16(); // base xp gain
    msg.getU16(); // grinding addend
    s.xpBoostPercent = msg.getU16(); // xp boost da loja (%)
    msg.getU16(); // hunting boost factor
    s.mana = msg.getU32();
    s.maxMana = msg.getU32();
    s.soul = msg.getU8();
    s.stamina = msg.getU16();
    s.baseSpeed = msg.getU16();
    s.regenerationTime = msg.getU16();
    s.offlineTrainingTime = msg.getU16();
    s.xpBoostTime = msg.getU16(); // segundos restantes do xp boost da loja
    s.xpBoostAt = this.now();
    msg.getU8(); // can buy xp boost
    s.manaShield = msg.getU32();
    s.maxManaShield = msg.getU32();
    this.events.onStatsChanged?.();
  }

  private parsePlayerSkills(msg: InputMessage): void {
    const s = this.player.stats;
    s.magicLevel = msg.getU16();
    msg.getU16(); // base magic level
    msg.getU16(); // loyalty
    s.magicLevelPercent = Math.floor(msg.getU16() / 100);
    const skills = [];
    for (let skill = 0; skill <= 6; skill++) {
      const level = msg.getU16();
      const baseLevel = msg.getU16();
      msg.getU16(); // loyalty
      const percent = Math.floor(msg.getU16() / 100);
      skills.push({ level, baseLevel, percent });
    }
    this.player.skills = skills;
    msg.getU8(); // GameConcotions
    // GameCharacterSkillStats (>= 1410)
    // capacidade infinita (flag de grupo god) chega como u32 cheio — virar Infinity aqui
    // evita a UI mostrar "42.949.672 oz" e uma barra em 99,9%
    const capTotal = msg.getU32();
    s.totalCapacity = capTotal === 0xffffffff ? Infinity : Math.floor(capTotal / 100);
    msg.getU32(); // base capacity
    msg.getU16(); // flat bonus
    msg.getU16(); msg.getU8(); // attack value + element
    msg.getDouble(); msg.getU8(); // converted damage + element
    for (let i = 0; i < 5; i++) msg.getDouble(); // life leech, mana leech, crit chance, crit damage, onslaught
    msg.getU16(); msg.getU16(); // defense, armor
    msg.getU16(); // mantra (GameVocationMonk)
    msg.getDouble(); msg.getDouble(); msg.getU16(); // mitigation, dodge, damage reflection
    const combats = msg.getU8();
    for (let i = 0; i < combats; i++) { msg.getU8(); msg.getDouble(); }
    msg.getDouble(); msg.getDouble(); msg.getDouble(); // momentum, transcendence, amplification
    this.events.onStatsChanged?.();
  }

  private parsePlayerInfo(msg: InputMessage): void {
    this.player.premium = msg.getU8() !== 0;
    msg.getU32(); // premium expiration
    this.player.vocation = msg.getU8();
    msg.getU8(); // prey enabled
    const spells = msg.getU16();
    const known: number[] = [];
    for (let i = 0; i < spells; i++) known.push(msg.getU16());
    this.player.knownSpells = known;
    msg.getU8(); // magic shield active
  }

  // ------------------------------------------------------------------ mensagens
  private parseTextMessage(msg: InputMessage): void {
    const mode = msg.getU8();
    let text = "";
    switch (mode) {
      case MessageMode.ChannelManagement:
      case MessageMode.Guild:
      case MessageMode.PartyManagement:
      case MessageMode.Party:
        msg.getU16();
        text = msg.getString();
        break;
      case MessageMode.DamageDealed:
      case MessageMode.DamageReceived:
      case MessageMode.DamageOthers: {
        const pos = this.getPosition(msg);
        for (let j = 0; j < 2; j++) {
          const value = msg.getU32();
          const color = msg.getU8();
          if (value !== 0) this.map.animatedTexts.push(new AnimatedText(String(value), color, pos, this.now()));
        }
        text = msg.getString();
        break;
      }
      case MessageMode.Heal:
      case MessageMode.Mana:
      case MessageMode.HealOthers: {
        const pos = this.getPosition(msg);
        const value = msg.getU32();
        const color = msg.getU8();
        text = msg.getString();
        this.map.animatedTexts.push(new AnimatedText(String(value), color, pos, this.now()));
        break;
      }
      case MessageMode.Exp:
      case MessageMode.ExpOthers: {
        const pos = this.getPosition(msg);
        const value = msg.getU64();
        const color = msg.getU8();
        text = msg.getString();
        this.map.animatedTexts.push(new AnimatedText(String(value), color, pos, this.now()));
        break;
      }
      default: break;
    }
    if (text === "") text = msg.getString();
    this.events.onTextMessage?.(mode, text);
  }

  private parseTalk(msg: InputMessage): void {
    const statement = msg.getU32();
    const name = msg.getString();
    if (statement > 0) msg.getU8(); // suffix / traded
    const level = msg.getU16();
    const mode = msg.getU8();
    let channelId = 0;
    let position: Position | null = null;
    switch (mode) {
      case MessageMode.Potion: case MessageMode.Say: case MessageMode.Whisper: case MessageMode.Yell:
      case MessageMode.BarkLow: case MessageMode.BarkLoud: case MessageMode.NpcTo: case MessageMode.Spell:
      case MessageMode.NpcFromStartBlock:
        position = this.getPosition(msg);
        break;
      case MessageMode.Channel: case MessageMode.ChannelManagement: case MessageMode.ChannelHighlight:
      case MessageMode.GamemasterChannel:
        channelId = msg.getU16();
        break;
      case MessageMode.NpcFrom: case MessageMode.PrivateTo: case MessageMode.PrivateFrom:
      case MessageMode.GamemasterBroadcast: case MessageMode.GamemasterPrivateFrom:
        break;
      default:
        throw new Error(`modo de fala desconhecido ${mode}`);
    }
    const text = msg.getString();
    this.events.onTalk?.({ name, level, mode, text, channelId, position });
  }

  // ------------------------------------------------------------------ diversos (so' consumo)
  private parseOpenContainer(msg: InputMessage): void {
    const id = msg.getU8();
    const containerItem = this.getItem(msg);
    const name = msg.getString();
    const capacity = msg.getU8();
    const hasParent = msg.getU8() !== 0;
    msg.getU8(); // show search icon
    const isUnlocked = msg.getU8() !== 0;
    const hasPages = msg.getU8() !== 0;
    const size = msg.getU16();
    const firstIndex = msg.getU16();
    const count = msg.getU8();
    const items: Item[] = [];
    for (let i = 0; i < count; i++) items.push(this.getItem(msg));
    msg.getU8(); // category (GameContainerFilter)
    const categories = msg.getU8();
    for (let i = 0; i < categories; i++) { msg.getU8(); msg.getString(); }
    msg.getU8(); msg.getU8(); // isMoveable, isHolding (>= 1340)
    const container = new Container(id, capacity, name, containerItem, hasParent, isUnlocked, hasPages, size, firstIndex);
    container.addItems(items);
    this.events.onOpenContainer?.(container);
  }

  private parseImbuementDurations(msg: InputMessage): void {
    const n = msg.getU8();
    for (let i = 0; i < n; i++) {
      msg.getU8();
      this.getItem(msg);
      const slots = msg.getU8();
      for (let s = 0; s < slots; s++) {
        if (!msg.getU8()) continue;
        msg.getString(); msg.getU16(); msg.getU32(); msg.getU8();
      }
    }
  }

  private parseBosstiarySlots(msg: InputMessage): void {
    const slot = () => { msg.getU8(); msg.getU32(); msg.getU16(); msg.getU8(); msg.getU8(); msg.getU32(); msg.getU8(); };
    msg.getU32(); msg.getU32(); msg.getU16(); msg.getU16();
    for (let i = 0; i < 3; i++) {
      const unlocked = msg.getU8();
      const bossId = msg.getU32();
      if (unlocked && bossId !== 0) slot();
    }
    if (msg.getU8()) { const n = msg.getU16(); for (let i = 0; i < n; i++) { msg.getU32(); msg.getU8(); } }
  }

  /** 0x86 (sendForgingData): precos por classe/tier (tier-1 no wire), cores por tier, convergencia, custos e limites */
  private parseItemClasses(msg: InputMessage): ForgeConfig {
    const nc = msg.getU8(); const classes = [];
    for (let i = 0; i < nc; i++) {
      const classId = msg.getU8(); const nt = msg.getU8(); const tiers = [];
      for (let j = 0; j < nt; j++) { const tier = msg.getU8(); const price = msg.getU64(); tiers.push({ tier, price }); }
      classes.push({ classId, tiers });
    }
    // GameDynamicForgeVariables + GameForgeConvergence
    const ng = msg.getU8(); const fusionCores = [];
    for (let i = 0; i < ng; i++) { const tier = msg.getU8(); const cores = msg.getU8(); fusionCores.push({ tier, cores }); }
    const tierPrices = () => { const n = msg.getU8(); const out = []; for (let i = 0; i < n; i++) { const tier = msg.getU8(); const price = msg.getU64(); out.push({ tier, price }); } return out; };
    const convergenceFusion = tierPrices(); const convergenceTransfer = tierPrices();
    const dustToSliverCost = msg.getU8(); const sliverAmount = msg.getU8(); const sliverToCoreCost = msg.getU8(); const dustPercentUpgrade = msg.getU8();
    const dustLevel = msg.getU16(); const maxDust = msg.getU16();
    const fusionDust = msg.getU8(); const convergenceFusionDust = msg.getU8(); const transferDust = msg.getU8(); const convergenceTransferDust = msg.getU8();
    const baseSuccessRate = msg.getU8(); const bonusSuccessRate = msg.getU8(); const tierLossReduction = msg.getU8();
    return { classes, fusionCores, convergenceFusion, convergenceTransfer, dustToSliverCost, sliverAmount, sliverToCoreCost, dustPercentUpgrade, dustLevel, maxDust, fusionDust, convergenceFusionDust, transferDust, convergenceTransferDust, baseSuccessRate, bonusSuccessRate, tierLossReduction };
  }

  /** 0x87 (sendOpenForge): fusao (u8 1 + item/tier/count), convergencia por slot, transferencias (doadores + receptores) e limite de dust */
  private parseOpenForge(msg: InputMessage): ForgeOpenData {
    const item = (withTier = true): ForgeItem => { const id = msg.getU16(); const tier = withTier ? msg.getU8() : 0; const count = msg.getU16(); return { id, tier, count }; };
    const nf = msg.getU16(); const fusion: ForgeItem[] = [];
    for (let i = 0; i < nf; i++) { msg.getU8(); fusion.push(item()); }
    const ncf = msg.getU16(); const convergenceFusion: ForgeItem[][] = [];
    for (let i = 0; i < ncf; i++) { const n = msg.getU8(); const slot: ForgeItem[] = []; for (let j = 0; j < n; j++) slot.push(item()); convergenceFusion.push(slot); }
    const transfers = (): ForgeTransfer[] => {
      const n = msg.getU8(); const out: ForgeTransfer[] = [];
      for (let i = 0; i < n; i++) {
        const nd = msg.getU16(); const donors: ForgeItem[] = []; for (let j = 0; j < nd; j++) donors.push(item());
        const nr = msg.getU16(); const receivers: ForgeItem[] = []; for (let j = 0; j < nr; j++) receivers.push(item(false));
        out.push({ donors, receivers });
      }
      return out;
    };
    const t = transfers(); const ct = transfers();
    const dustLevel = msg.getU16();
    return { fusion, convergenceFusion, transfers: t, convergenceTransfers: ct, dustLevel };
  }

  /**
   * 0xFC (sendShowStoreOffers / sendHomePage do Canary): nome, redirect u32, window type,
   * collections (u8 + string), u16 disable reasons, u16 ofertas. Oferta normal = nome + n sub-ofertas
   * (id, count, preco, moeda, disabled[+u8+u16 idx], estado[+sale: ate', base]) + como desenhar +
   * tryOn, collection, popularity, newUntil, configuravel, products (u16 n de string+u8+u16).
   * "Home" = oferta simples (u8, id u32, u16, preco, moeda, disabled, u8, estado, desenho, 6 campos)
   * + banners (imagem, tipo, offerId, 2 bytes) + delay. "Search" fecha com u8 "muitos resultados".
   */
  private parseStorePage(msg: InputMessage): StorePage {
    const name = msg.getString(); const redirectId = msg.getU32();
    msg.getU8(); // window type / sort
    const nc = msg.getU8(); for (let i = 0; i < nc; i++) msg.getString(); // collections
    msg.getString(); // collection name (u16 0 quando vazio)
    const nr = msg.getU16(); const disableReasons: string[] = []; for (let i = 0; i < nr; i++) disableReasons.push(msg.getString());
    const nOffers = msg.getU16(); const offers: StoreOffer[] = [];
    const blank = (): StoreOffer => ({ name: "", subOffers: [], show: 0, icon: "", mountId: 0, itemId: 0, outfitId: 0, maleOutfitId: 0, femaleOutfitId: 0, colors: [0, 0, 0, 0], tryOnType: 0, collection: 0, popularity: 0, newUntil: 0, configurable: false });
    const readShow = (o: StoreOffer) => {
      o.show = msg.getU8();
      if (o.show === StoreShow.None) o.icon = msg.getString();
      else if (o.show === StoreShow.Mount) o.mountId = msg.getU16();
      else if (o.show === StoreShow.Item) o.itemId = msg.getU16();
      else if (o.show === StoreShow.Outfit) { o.outfitId = msg.getU16(); o.colors = [msg.getU8(), msg.getU8(), msg.getU8(), msg.getU8()]; }
      else if (o.show === StoreShow.Hireling) { msg.getU8(); o.maleOutfitId = msg.getU16(); o.femaleOutfitId = msg.getU16(); o.colors = [msg.getU8(), msg.getU8(), msg.getU8(), msg.getU8()]; }
    };
    const readDisabled = (sub: StoreSubOffer) => {
      sub.disabled = msg.getU8() === 1;
      if (sub.disabled) { const n = msg.getU8(); for (let k = 0; k < n; k++) sub.disableReason = msg.getU16(); }
    };
    const banners: StoreBanner[] = []; let bannerDelay = 0; let tooManyResults = false;
    if (name === "Home") {
      for (let i = 0; i < nOffers; i++) {
        const o = blank(); o.name = msg.getString(); msg.getU8();
        const sub: StoreSubOffer = { id: msg.getU32(), count: msg.getU16(), price: msg.getU32(), coinType: msg.getU8(), disabled: false, disableReason: -1, state: 0, validUntil: 0, basePrice: 0 };
        readDisabled(sub); sub.state = msg.getU8(); // (o OTClient chama este byte de unknownByte2; e' o estado)
        o.subOffers = [sub]; readShow(o);
        o.tryOnType = msg.getU8(); o.collection = msg.getU16(); o.popularity = msg.getU16(); o.newUntil = msg.getU32(); o.configurable = msg.getU8() === 1; msg.getU16();
        offers.push(o);
      }
      const nb = msg.getU8();
      for (let i = 0; i < nb; i++) { const image = msg.getString(); const type = msg.getU8(); const offerId = msg.getU32(); msg.getU8(); msg.getU8(); banners.push({ image, type, offerId }); }
      bannerDelay = msg.getU8();
    } else {
      for (let i = 0; i < nOffers; i++) {
        const o = blank(); o.name = msg.getString();
        const ns = msg.getU8();
        for (let j = 0; j < ns; j++) {
          const sub: StoreSubOffer = { id: msg.getU32(), count: msg.getU16(), price: msg.getU32(), coinType: msg.getU8(), disabled: false, disableReason: -1, state: 0, validUntil: 0, basePrice: 0 };
          readDisabled(sub);
          sub.state = msg.getU8();
          if (sub.state === StoreState.Sale) { sub.validUntil = msg.getU32(); sub.basePrice = msg.getU32(); }
          o.subOffers.push(sub);
        }
        readShow(o);
        o.tryOnType = msg.getU8(); o.collection = msg.getU16(); o.popularity = msg.getU16(); o.newUntil = msg.getU32(); o.configurable = msg.getU8() === 1;
        const np = msg.getU16(); for (let j = 0; j < np; j++) { msg.getString(); msg.getU8(); msg.getU16(); }
        offers.push(o);
      }
      if (name === "Search") tooManyResults = msg.getU8() === 1;
    }
    return { name, redirectId, disableReasons, offers, banners, bannerDelay, tooManyResults };
  }

  /** info de um imbuement (addImbuementInfo do Canary, >= 1510): id, nome, descricao, tier, icone, duracao, materiais, custo */
  private readImbuementInfo(msg: InputMessage): ImbuementInfo {
    const id = msg.getU32(); const name = msg.getString(); const description = msg.getString(); const tier = msg.getU8();
    const iconId = msg.getU16(); const duration = msg.getU32();
    const n = msg.getU8(); const sources = [];
    for (let i = 0; i < n; i++) { const itemId = msg.getU16(); const sname = msg.getString(); const count = msg.getU16(); sources.push({ itemId, name: sname, count }); }
    const cost = msg.getU32();
    return { id, name, description, tier, iconId, duration, sources, cost };
  }

  /** 0xEB (openImbuementWindow): u8 acao, u8 tem pergaminho em branco, corpo da acao, u32 materiais que o jogador tem */
  // ------------------------------------------------------------------ reward wall
  /** um dia da tabela (parseRewardDay do client): modo 1 = escolher da lista, modo 2 = pacote fixo */
  private parseRewardDay(msg: InputMessage): DailyRewardDay {
    const redeemMode = msg.getU8();
    const day: DailyRewardDay = { redeemMode, itemsToSelect: 0, selectableItems: [], bundleItems: [] };
    if (redeemMode === 1) {
      day.itemsToSelect = msg.getU8();
      const n = msg.getU8();
      for (let i = 0; i < n; i++) {
        const itemId = msg.getU16();
        const name = msg.getString();
        const weight = msg.getU32();
        day.selectableItems.push({ itemId, name, weight });
      }
    } else if (redeemMode === 2) {
      const n = msg.getU8();
      for (let i = 0; i < n; i++) {
        const bundleType = msg.getU8();
        const bundle: DailyRewardBundle = { bundleType, itemId: 0, name: "", count: 0 };
        if (bundleType === 1) { bundle.itemId = msg.getU16(); bundle.name = msg.getString(); bundle.count = msg.getU8(); }
        else if (bundleType === 2) { bundle.name = "Prey Wildcards"; bundle.count = msg.getU8(); }
        else if (bundleType === 3) { bundle.itemId = msg.getU16(); bundle.name = "XP Boost"; }
        day.bundleItems.push(bundle);
      }
    }
    return day;
  }

  private parseDailyReward(msg: InputMessage): DailyRewardData {
    const days = msg.getU8();
    const freeRewards: DailyRewardDay[] = [];
    const premiumRewards: DailyRewardDay[] = [];
    for (let i = 0; i < days; i++) {
      freeRewards.push(this.parseRewardDay(msg));
      premiumRewards.push(this.parseRewardDay(msg));
    }
    const bonuses = [];
    const n = msg.getU8();
    for (let i = 0; i < n; i++) { const name = msg.getString(); const id = msg.getU8(); bonuses.push({ name, id }); }
    const maxUnlockableDragons = msg.getU8();
    return { days, freeRewards, premiumRewards, bonuses, maxUnlockableDragons };
  }

  private parseOpenRewardWall(msg: InputMessage): RewardWall {
    const bonusShrine = msg.getU8();
    const nextRewardTime = msg.getU32();
    const dayStreakDay = msg.getU8();
    const wasDailyRewardTaken = msg.getU8();
    let tokens = 0;
    let errorMessage = "";
    let timeLeft = 0;
    if (wasDailyRewardTaken !== 0) {
      errorMessage = msg.getString();
      if (msg.getU8() !== 0) tokens = msg.getU16();
    } else {
      msg.getU8(); // desconhecido (o servidor manda 2)
      timeLeft = msg.getU32();
      tokens = msg.getU16();
    }
    const dayStreakLevel = msg.getU16();
    return { bonusShrine, nextRewardTime, dayStreakDay, wasDailyRewardTaken, errorMessage, tokens, timeLeft, dayStreakLevel };
  }

  private parseImbuementWindow(msg: InputMessage): ImbuementWindowData {
    const action = msg.getU8(); const hasEmptyScrolls = msg.getU8() !== 0;
    const d: ImbuementWindowData = { action, hasEmptyScrolls, itemId: 0, tier: 0, slots: [], imbuements: [], needed: new Map(), freeSlots: false };
    if (action === ImbuementAction.Open) { msg.getU16(); }
    else if (action === ImbuementAction.PickItem) {
      d.itemId = msg.getU16();
      const type = this.things.get(d.itemId, ThingCategory.Item);
      if (type && type.classification > 0) d.tier = msg.getU8();
      const slots = msg.getU8();
      for (let i = 0; i < slots; i++) {
        if (msg.getU8() === 1) { const imbuement = this.readImbuementInfo(msg); const duration = msg.getU32(); const removeCost = msg.getU32(); d.slots.push({ imbuement, duration, removeCost } as ImbuementSlot); }
        else d.slots.push(null);
      }
      const n = msg.getU16(); for (let i = 0; i < n; i++) d.imbuements.push(this.readImbuementInfo(msg));
    } else if (action === ImbuementAction.Scroll) {
      d.freeSlots = msg.getU8() !== 0; msg.getU8();
      const n = msg.getU16(); for (let i = 0; i < n; i++) d.imbuements.push(this.readImbuementInfo(msg));
    } else throw new Error(`imbuement action ${action}`);
    const nn = msg.getU32();
    for (let i = 0; i < nn; i++) { const itemId = msg.getU16(); const count = msg.getU16(); d.needed.set(itemId, count); }
    return d;
  }

  /** tier do market: so' vem quando o item tem classificacao (upgradeClassification > 0) */
  private marketTier(msg: InputMessage, itemId: number): number {
    const type = this.things.get(itemId, ThingCategory.Item);
    return type && type.classification > 0 ? msg.getU8() : 0;
  }

  /** bloco OTCR que o Canary anexa em TODO AddOutfit (inclusive addMount=false) — tipos 0 e 9 do 0xDA */
  private readOutfitOtcr(msg: InputMessage, outfit: Outfit): void {
    if (!this.otcr) return;
    outfit.wings = msg.getU16(); outfit.aura = msg.getU16(); outfit.effect = msg.getU16(); outfit.shader = msg.getString();
  }

  /**
   * 0xDA (Cyclopedia > Character, 15.25): u8 tipo + u8 erro; o corpo de cada tipo e' o do
   * parseCyclopediaCharacterInfo do OTClient JA' corrigido contra o Canary (achievements lia zero
   * bytes, titles sem o id, defence com 10 bytes a mais). Tudo cai em `characterInfo`.
   */
  private parseCharacterInfo(msg: InputMessage): void {
    const type = msg.getU8();
    const error = msg.getU8();
    const ci = this.characterInfo;
    if (error > 0) { ci?.errors.set(type, error); this.events.onCharacterInfoError?.(type, error); return; }
    const d = () => msg.getDouble();
    const descriptions = (): Array<[string, string]> => { const n = msg.getU8(); const out: Array<[string, string]> = []; for (let i = 0; i < n; i++) { const k = msg.getString(); const v = msg.getString(); out.push([k, v]); } return out; };
    const elementValues = (count: number): ElementValue[] => { const out: ElementValue[] = []; for (let i = 0; i < count; i++) { const element = msg.getU8(); const value = d(); out.push({ element, value }); } return out; };
    const skillBonuses = (): SkillBonus[] => { const n = msg.getU8(); const out: SkillBonus[] = []; for (let i = 0; i < n; i++) { const skillId = msg.getU8(); const a = d(); const b = d(); out.push({ skillId, a, b }); } return out; };
    const itemSummary = (): ItemSummaryEntry[] => {
      const n = msg.getU16(); const out: ItemSummaryEntry[] = [];
      for (let i = 0; i < n; i++) {
        const itemId = msg.getU16(); const type = this.things.get(itemId, ThingCategory.Item);
        const tier = type && type.classification > 0 ? msg.getU8() : 0;
        const amount = msg.getU32(); out.push({ itemId, tier, amount });
      }
      return out;
    };
    const appearances = (withAddons: boolean): AppearanceEntry[] => {
      const n = msg.getU16(); const out: AppearanceEntry[] = [];
      for (let i = 0; i < n; i++) { const id = msg.getU16(); const name = msg.getString(); const addons = withAddons ? msg.getU8() : 0; const kind = msg.getU8(); const current = msg.getU32() === 1000; out.push({ id, name, addons, type: kind, current }); }
      return out;
    };
    const colors = (): [number, number, number, number] => [msg.getU8(), msg.getU8(), msg.getU8(), msg.getU8()];
    const timed = (): TimedEffect[] => { const n = msg.getU8(); const out: TimedEffect[] = []; for (let i = 0; i < n; i++) { const id = msg.getU16(); msg.getU8(); msg.getU8(); const duration = msg.getU32(); out.push({ id, duration }); } return out; };
    const augments = (): Augment[] => { const n = msg.getU8(); const out: Augment[] = []; for (let i = 0; i < n; i++) { const spellId = msg.getU16(); const kind = msg.getU8(); const value = d(); out.push({ spellId, type: kind, value }); } return out; };
    switch (type) {
      case CharacterInfoType.BaseInformation: {
        const name = msg.getString(); const vocation = msg.getString(); const level = msg.getU16();
        const outfit = this.getOutfit(msg, false); this.readOutfitOtcr(msg, outfit);
        msg.getU8(); const title = msg.getString();
        if (ci) ci.base = { name, vocation, level, outfit, title };
        break;
      }
      case CharacterInfoType.GeneralStats: {
        const experience = msg.getU64(); const level = msg.getU16(); const levelPercent = msg.getU16() / 100; const baseXpGain = msg.getU16();
        const lowLevelBonus = msg.getU16(); const xpBoostPercent = msg.getU16(); const staminaBonus = msg.getU16(); const xpBoostTime = msg.getU16(); const canBuyXpBoost = msg.getU8() !== 0;
        const health = msg.getU32(); const maxHealth = msg.getU32(); const mana = msg.getU32(); const maxMana = msg.getU32(); const soul = msg.getU8(); const staminaMinutes = msg.getU16();
        const regeneration = msg.getU16(); const offlineTraining = msg.getU16(); const speed = msg.getU16(); const baseSpeed = msg.getU16();
        const capacity = msg.getU32(); const baseCapacity = msg.getU32(); const freeCapacity = msg.getU32(); msg.getU8(); msg.getU8();
        const magicLevel = msg.getU16(); const baseMagicLevel = msg.getU16(); const loyaltyMagicLevel = msg.getU16(); const magicLevelPercent = msg.getU16() / 100;
        const skills = [];
        for (let i = 0; i < 7; i++) { const id = msg.getU8(); const lvl = msg.getU16(); const base = msg.getU16(); const loyalty = msg.getU16(); const percent = msg.getU16() / 100; skills.push({ id, level: lvl, base, loyalty, percent }); }
        const n = msg.getU8(); const specializedMagic: Array<[number, number]> = [];
        for (let i = 0; i < n; i++) { const e = msg.getU8(); const v = msg.getU16(); specializedMagic.push([e, v]); }
        if (ci) ci.general = { experience, level, levelPercent, baseXpGain, lowLevelBonus, xpBoostPercent, staminaBonus, xpBoostTime, canBuyXpBoost, health, maxHealth, mana, maxMana, soul, staminaMinutes, regeneration, offlineTraining, speed, baseSpeed, capacity, baseCapacity, freeCapacity, magicLevel, baseMagicLevel, loyaltyMagicLevel, magicLevelPercent, skills, specializedMagic };
        break;
      }
      case CharacterInfoType.RecentDeaths: {
        const page = msg.getU16(); const pages = msg.getU16(); const n = msg.getU16(); const entries = [];
        for (let i = 0; i < n; i++) { const timestamp = msg.getU32(); const cause = msg.getString(); entries.push({ timestamp, cause }); }
        if (ci) ci.deaths = { page, pages, entries };
        break;
      }
      case CharacterInfoType.RecentPvpKills: {
        const page = msg.getU16(); const pages = msg.getU16(); const n = msg.getU16(); const entries = [];
        for (let i = 0; i < n; i++) { const timestamp = msg.getU32(); const description = msg.getString(); const status = msg.getU8(); entries.push({ timestamp, description, status }); }
        if (ci) ci.pvpKills = { page, pages, entries };
        break;
      }
      case CharacterInfoType.Achievements: {
        const points = msg.getU16(); const secretsUnlocked = msg.getU16(); const n = msg.getU16(); const list: CharacterAchievement[] = [];
        for (let i = 0; i < n; i++) {
          const id = msg.getU16(); const timestamp = msg.getU32(); const secret = msg.getU8() !== 0;
          let name = ""; let description = ""; let grade = 0;
          if (secret) { name = msg.getString(); description = msg.getString(); grade = msg.getU8(); }
          list.push({ id, timestamp, secret, name, description, grade });
        }
        if (ci) ci.achievements = { points, secretsUnlocked, list };
        break;
      }
      case CharacterInfoType.ItemSummary: {
        const inventory = itemSummary(); const store = itemSummary(); const stash = itemSummary(); const depot = itemSummary(); const inbox = itemSummary();
        if (ci) ci.items = { inventory, store, stash, depot, inbox };
        break;
      }
      case CharacterInfoType.OutfitsMounts: {
        const outfits = appearances(true); const c: [number, number, number, number] = outfits.length > 0 ? colors() : [0, 0, 0, 0];
        const mounts = appearances(false); const mc: [number, number, number, number] = mounts.length > 0 ? colors() : [0, 0, 0, 0];
        const familiars = appearances(false);
        if (ci) ci.appearances = { outfits, colors: c, mounts, mountColors: mc, familiars };
        break;
      }
      case CharacterInfoType.StoreSummary: {
        const xpBoostTime = msg.getU32(); const dailyRewardXpBoostTime = msg.getU32();
        const nb = msg.getU8(); const blessings = [];
        for (let i = 0; i < nb; i++) { const name = msg.getString(); const obtained = msg.getU8(); blessings.push({ name, obtained }); }
        // ORDEM DO CANARY (sendCyclopediaCharacterStoreSummary), nao a do OTClient: depois dos
        // wildcards vem instantRewards, charmExpansion, hirelings e um byte reservado (0x00)
        const preySlots = msg.getU8(); const preyWildcards = msg.getU8();
        const instantRewards = msg.getU8(); const charmExpansion = msg.getU8() !== 0; const hirelings = msg.getU8(); msg.getU8();
        const permanentWeeklyTask = false;
        const ns = msg.getU8(); const hirelingSkills: number[] = []; for (let i = 0; i < ns; i++) hirelingSkills.push(msg.getU8());
        const no = msg.getU8(); const hirelingOutfits: number[] = []; for (let i = 0; i < no; i++) hirelingOutfits.push(msg.getU8());
        const nh = msg.getU16(); const houseItems = [];
        for (let i = 0; i < nh; i++) { const itemId = msg.getU16(); const name = msg.getString(); const count = msg.getU8(); houseItems.push({ itemId, name, count }); }
        if (ci) ci.store = { xpBoostTime, dailyRewardXpBoostTime, blessings, preySlots, preyWildcards, permanentWeeklyTask, instantRewards, charmExpansion, hirelings, hirelingSkills, hirelingOutfits, houseItems };
        break;
      }
      case CharacterInfoType.Inspection: {
        const n = msg.getU8(); const items: InspectionItem[] = [];
        for (let i = 0; i < n; i++) {
          const slot = msg.getU8(); const name = msg.getString(); const item = this.getItem(msg);
          const ni = msg.getU8(); const imbuements: number[] = []; for (let j = 0; j < ni; j++) imbuements.push(msg.getU16());
          items.push({ slot, name, item, imbuements, descriptions: descriptions() });
        }
        const playerName = msg.getString(); const outfit = this.getOutfit(msg, false); this.readOutfitOtcr(msg, outfit);
        if (ci) ci.inspection = { items, playerName, outfit, descriptions: descriptions() }; else descriptions();
        break;
      }
      case CharacterInfoType.Badges: {
        const showAccount = msg.getU8() !== 0; const online = msg.getU8() !== 0; const premium = msg.getU8() !== 0; const loyaltyTitle = msg.getString();
        const n = msg.getU8(); const badges = [];
        for (let i = 0; i < n; i++) { const id = msg.getU32(); const name = msg.getString(); badges.push({ id, name }); }
        if (ci) ci.badges = { showAccount, online, premium, loyaltyTitle, badges };
        break;
      }
      case CharacterInfoType.Titles: {
        const current = msg.getU8(); const n = msg.getU8(); const titles = [];
        for (let i = 0; i < n; i++) { const id = msg.getU8(); const name = msg.getString(); const description = msg.getString(); const permanent = msg.getU8() !== 0; const unlocked = msg.getU8() !== 0; titles.push({ id, name, description, permanent, unlocked }); }
        if (ci) ci.titles = { current, titles };
        break;
      }
      case CharacterInfoType.Wheel: break;
      case CharacterInfoType.OffenceStats: {
        const critChance = { total: d(), equipment: d(), flat: d(), imbuement: d(), wheel: d(), concoction: d() };
        const critDamage = { total: d(), equipment: d(), flat: d(), imbuement: d(), wheel: d(), concoction: d() };
        const lifeLeech = { total: d(), equipment: d(), imbuement: d(), wheel: d(), event: d() };
        const manaLeech = { total: d(), equipment: d(), imbuement: d(), wheel: d(), event: d() };
        const onslaught = { total: d(), base: d(), bonus: d(), event: d() };
        const cleave = d();
        const perfectShot: number[] = []; for (let i = 0; i < 7; i++) perfectShot.push(msg.getU16());
        const flatDamage = { total: msg.getU16(), base: msg.getU16(), wheel: msg.getU16() };
        const weapon = { attack: msg.getU16(), flatModifier: msg.getU16(), damage: msg.getU16(), skillType: msg.getU8(), skillLevel: msg.getU16(), skillModifier: msg.getU16(), element: msg.getU8(), elementDamage: d(), elementType: msg.getU8() };
        const na = msg.getU8(); const accuracy = []; for (let i = 0; i < na; i++) { const range = msg.getU8(); const chance = d(); accuracy.push({ range, chance }); }
        const powerfulFoes = d();
        const nt = msg.getU16(); const specificTargets = []; for (let i = 0; i < nt; i++) { const name = msg.getString(); const value = d(); specificTargets.push({ name, value }); }
        const critChanceElements = elementValues(msg.getU8()); const runeCritChance = d(); const autoAttackCritChance = d();
        const critDamageElements = elementValues(msg.getU8()); const runeCritDamage = d(); const autoAttackCritDamage = d();
        const lifeGainHit = msg.getU16(); const manaGainHit = msg.getU16(); const lifeGainKill = msg.getU16(); const manaGainKill = msg.getU16();
        const extraDamageSkills = skillBonuses(); const extraDamageSpells = skillBonuses(); const extraHealingSpells = skillBonuses();
        const damageHighHp = d(); const damageLowHp = d(); const armorPenetration = d(); const elementalPierce = elementValues(msg.getU8());
        if (ci) ci.offence = { critChance, critDamage, lifeLeech, manaLeech, onslaught, cleave, perfectShot, flatDamage, weapon, accuracy, powerfulFoes, specificTargets, critChanceElements, runeCritChance, autoAttackCritChance, critDamageElements, runeCritDamage, autoAttackCritDamage, lifeGainHit, manaGainHit, lifeGainKill, manaGainKill, extraDamageSkills, extraDamageSpells, extraHealingSpells, damageHighHp, damageLowHp, armorPenetration, elementalPierce };
        break;
      }
      case CharacterInfoType.DefenceStats: {
        const dodge = { total: d(), base: d(), bonus: d(), unused: d(), wheel: d() };
        const magicShieldCapacity = msg.getU32(); const magicShieldFlat = msg.getU16(); const magicShieldPercent = d();
        const reflectPhysical = msg.getU16(); const armor = msg.getU16(); const mantra = msg.getU16(); // GameVocationMonk
        const defense = msg.getU16(); const defenseEquipment = msg.getU16(); const defenseSkillType = msg.getU8(); const shieldingSkill = msg.getU16(); const defenseWheel = msg.getU16();
        const mitigation = { total: d(), base: d(), equipment: d(), shield: d(), wheel: d() };
        const n = msg.getU8(); const resistances: ElementValue[] = [];
        for (let i = 0; i < n; i++) { const kind = msg.getU8(); if (kind === 0x04) { const element = msg.getU8(); const value = d(); resistances.push({ element, value }); } }
        if (ci) ci.defence = { dodge: { total: dodge.total, base: dodge.base, bonus: dodge.bonus, wheel: dodge.wheel }, magicShieldCapacity, magicShieldFlat, magicShieldPercent, reflectPhysical, armor, mantra, defense, defenseEquipment, defenseSkillType, shieldingSkill, defenseWheel, mitigation, resistances };
        break;
      }
      case CharacterInfoType.MiscStats: {
        const momentum = { total: d(), base: d(), bonus: d(), wheel: d() }; d();
        const transcendence = { total: d(), base: d(), bonus: d(), wheel: d() };
        const amplification = { total: d(), base: d(), bonus: d() };
        const blessings = msg.getU8(); const totalBlessings = msg.getU8();
        const concoctions = timed(); const foods = timed();
        const weaponAugments = augments(); const wheelAugments = augments(); const equippedAugments = augments();
        if (ci) ci.misc = { momentum, transcendence, amplification, blessings, totalBlessings, concoctions, foods, weaponAugments, wheelAugments, equippedAugments };
        break;
      }
      default: throw new Error(`character info type ${type}`);
    }
    this.events.onCharacterInfo?.(type);
  }

  /** 0xD7 (parseBestiarysendMonsterData do Canary, 15.25): loot sempre; stats a partir do estagio 2; elementos + local do 3 */
  private parseBestiaryMonster(msg: InputMessage): BestiaryMonster {
    const raceId = msg.getU16(); const className = msg.getString(); const currentLevel = msg.getU8();
    const animusBonus = msg.getU16(); const animusPoints = msg.getU16();
    const kills = msg.getU32(); const firstUnlock = msg.getU16(); const secondUnlock = msg.getU16(); const toUnlock = msg.getU16();
    const stars = msg.getU8(); const occurrence = msg.getU8();
    const nLoot = msg.getU8(); const loot: BestiaryLoot[] = [];
    for (let i = 0; i < nLoot; i++) {
      const itemId = msg.getU16(); const difficulty = msg.getU8(); const special = msg.getU8();
      let name = ""; let stackable = false;
      if (itemId !== 0) { name = msg.getString(); stackable = msg.getU8() !== 0; }
      loot.push({ itemId, difficulty, special, name, stackable });
    }
    const m: BestiaryMonster = { raceId, className, currentLevel, animusBonus, animusPoints, kills, firstUnlock, secondUnlock, toUnlock, stars, occurrence, loot, stats: null, elements: null, location: "" };
    if (currentLevel > 1) {
      const charmPoints = msg.getU16(); const attackMode = msg.getU8(); msg.getU8();
      const maxHealth = msg.getU32(); const experience = msg.getU32(); const speed = msg.getU16(); const armor = msg.getU16(); const mitigation = msg.getDouble();
      m.stats = { charmPoints, attackMode, maxHealth, experience, speed, armor, mitigation };
    }
    if (currentLevel > 2) {
      const n = msg.getU8(); const elements: Array<[number, number]> = [];
      for (let i = 0; i < n; i++) { const id = msg.getU8(); const value = msg.getU16(); elements.push([id, value]); }
      m.elements = elements;
      const locs = msg.getU16();
      if (locs > 0) m.location = msg.getString();
    }
    return m;
  }

  /**
   * 0xE8 (sendPreyData do Canary, > 1149): slot, estado e o corpo do estado; no fim
   * u32 segundos ate' o reroll gratis + u8 (option no ativo; wildcards nos outros —
   * o Canary manda `slot->option` em todos, entao so' o ativo le como option).
   */
  private parsePreyData(msg: InputMessage): void {
    const slot = emptyPreySlot(msg.getU8());
    slot.state = msg.getU8();
    const monster = (): PreyMonster => { const name = msg.getString(); const outfit = this.getOutfit(msg, false); return { name, outfit }; };
    const monsters = () => { const n = msg.getU8(); const list: PreyMonster[] = []; for (let i = 0; i < n; i++) list.push(monster()); return list; };
    const raceList = () => { const n = msg.getU16(); const list: number[] = []; for (let i = 0; i < n; i++) list.push(msg.getU16()); return list; };
    const bonus = () => { const type = msg.getU8(); const value = msg.getU16(); const grade = msg.getU8(); return { type, value, grade }; };
    switch (slot.state) {
      case PreyState.Locked: slot.unlockState = msg.getU8(); break;
      case PreyState.Inactive: break;
      case PreyState.Active: slot.monster = monster(); slot.bonus = bonus(); slot.timeLeft = msg.getU16(); break;
      case PreyState.Selection: slot.monsters = monsters(); break;
      case PreyState.SelectionChangeMonster: slot.bonus = bonus(); slot.monsters = monsters(); break;
      case PreyState.ListSelection: slot.raceIds = raceList(); break;
      case PreyState.WildcardSelection: slot.bonus = bonus(); slot.raceIds = raceList(); break;
      default: throw new Error(`prey state ${slot.state}`);
    }
    slot.nextFreeReroll = msg.getU32();
    const tail = msg.getU8();
    if (slot.state === PreyState.Active) slot.option = tail; else slot.wildcards = tail;
    this.events.onPreyData?.(slot);
  }

  private parseTaskHuntingData(msg: InputMessage): void {
    msg.getU8();
    const state = msg.getU8();
    switch (state) {
      case 0: msg.getU8(); break;
      case 1: break;
      case 2: case 3: { const n = msg.getU16(); for (let i = 0; i < n; i++) { msg.getU16(); msg.getU8(); } break; }
      case 4: msg.getU16(); msg.getU8(); msg.getU16(); msg.getU16(); msg.getU8(); break;
      case 5: msg.getU16(); msg.getU8(); msg.getU16(); msg.getU16(); msg.getU8(); break;
      default: throw new Error(`task hunting state ${state}`);
    }
    msg.getU32();
  }

  /** 0x5B (GameTaskboard >= 1520): bounty / weekly / hunting shop — so' consumo por enquanto */
  private parseTaskBoard(msg: InputMessage): void {
    const sub = msg.getU8();
    if (sub === 0) { // bounty
      const offers = msg.getU8();
      for (let i = 0; i < offers; i++) { msg.getU8(); msg.getU16(); msg.getU16(); msg.getU32(); msg.getU8(); msg.getU16(); msg.getU8(); msg.getU8(); }
      msg.getU8(); msg.getU8(); msg.getU8(); // reroll points, reroll mode, difficulty
      for (let i = 0; i < 4; i++) { msg.getU8(); msg.getU8(); msg.getU8(); msg.getU16(); } // talismas
      const slots = msg.getU8();
      for (let i = 0; i < slots; i++) { msg.getU8(); msg.getU16(); msg.getU16(); }
    } else if (sub === 1) { // weekly
      msg.getU16(); msg.getU16();
      const kills = msg.getU8();
      for (let i = 0; i < kills; i++) { msg.getU16(); msg.getU16(); msg.getU16(); }
      const deliveries = msg.getU8();
      for (let i = 0; i < deliveries; i++) { msg.getU8(); msg.getU16(); msg.getU8(); msg.getU8(); msg.getU32(); msg.getU32(); msg.getU8(); }
      msg.getU8(); msg.getU32(); msg.getU32(); msg.getU8(); msg.getU8(); msg.getU8(); msg.getU8(); msg.getU32(); msg.getU8(); msg.getU32(); msg.getU32();
    } else if (sub === 2) { // hunting shop
      const offers = msg.getU8();
      for (let i = 0; i < offers; i++) {
        const type = msg.getU8();
        if (type === 4) { msg.getU16(); msg.getU32(); msg.getU8(); continue; } // bonus promotion
        msg.getString(); msg.getString(); msg.getU32();
        if (type === 2) msg.getU8(); // outfit addons
        if (type === 3) msg.getU32(); // item double
        msg.getU32(); msg.getU8();
      }
    } else {
      throw new Error(`task board subtype ${sub}`);
    }
  }

  /**
   * 0xC4: arma, experiencia e os perks escolhidos. O rabo depende do client: o payload
   * oficial leva uma lista de detalhe e o nosso OTC leva as celulas MODIFICADAS do
   * SU2026 — os dois sao opcionais, entao so' se le o que sobrar.
   */
  private parseWeaponProficiencyInfo(msg: InputMessage): void {
    const weaponId = msg.getU16();
    const experience = msg.getU32();
    const n = msg.getU8();
    const perks: PerkChoice[] = [];
    for (let i = 0; i < n; i++) { const level = msg.getU8(); const index = msg.getU8(); perks.push({ level, index }); }
    const mods: PerkModification[] = [];
    if (msg.remaining >= 1) {
      const n2 = msg.getU8();
      for (let i = 0; i < n2 && msg.remaining >= 6; i++) {
        const level = msg.getU8(); const index = msg.getU8();
        const srcTree = msg.getU16(); const srcLevel = msg.getU8(); const srcIndex = msg.getU8();
        mods.push({ level, index, srcTree, srcLevel, srcIndex });
      }
    }
    this.events.onWeaponProficiency?.(weaponId, experience, perks, mods);
  }

  /**
   * 0x5F: a Wheel of Destiny inteira (`PlayerWheel::sendOpenWheelWindow`).
   *
   * Ordem exata do servidor, e ela NAO perdoa: `canUse` 0 encerra o pacote no 6o byte;
   * o bloco do monge e' `u8 + u16` no perfil "current" (o nosso, 15.25) e um `u8` so'
   * no legado; `activeGemCount` e' u8 mas `revealedGemCount` e' u16; os contadores de
   * grade sao FIXOS (46 basicos, 23 supremos). Depois do ultimo supremo o pacote
   * ACABA — ler um byte a mais engole os sete 0xEE de saldo que vem coladinhos no
   * mesmo buffer (foi o que o client de PC fazia de errado).
   */
  private parseWheelData(msg: InputMessage): void {
    const ownerId = msg.getU32();
    const canUse = msg.getU8() === 1;
    if (!canUse) {
      this.events.onWheelData?.({
        ownerId, canUse: false, changeState: 0, vocation: 0, points: 0, extraPoints: 0,
        slots: [], scrolls: [], monkQuestBonus: 0, activeGems: [], gems: [], basicGrades: {}, supremeGrades: {},
      });
      return;
    }
    const changeState = msg.getU8();
    const vocation = msg.getU8();
    const points = msg.getU16();
    const extraPoints = msg.getU16();
    const slots: number[] = [];
    for (let i = 0; i < 36; i++) slots.push(msg.getU16());
    const scrolls: WheelScroll[] = [];
    const nScrolls = msg.getU16();
    for (let i = 0; i < nScrolls; i++) scrolls.push({ itemId: msg.getU16(), extraPoints: msg.getU8() });
    // perfil "current" (o nosso): flag + valor, SEMPRE os tres bytes — o valor vem 0
    // quando nao ha' bonus. No perfil legado seria um byte so', e ler errado aqui
    // desalinha tudo o que vem depois (gemas e grades).
    const temMonk = msg.getU8() === 1;
    const bonusCru = msg.getU16();
    const monkQuestBonus = temMonk ? bonusCru : 0;
    const activeGems: number[] = [];
    const nActive = msg.getU8();
    for (let i = 0; i < nActive; i++) activeGems.push(msg.getU16());
    const gems: WheelGem[] = [];
    const nGems = msg.getU16();
    for (let i = 0; i < nGems; i++) {
      const index = msg.getU16();
      const locked = msg.getU8() === 1;
      const affinity = msg.getU8();
      const quality = msg.getU8();
      const basic1 = msg.getU8();
      const gem: WheelGem = { index, locked, affinity, quality, basic1 };
      if (quality >= 1) gem.basic2 = msg.getU8();
      if (quality >= 2) gem.supreme = msg.getU8();
      gems.push(gem);
    }
    const basicGrades: Record<number, number> = {};
    const nBasic = msg.getU8();
    for (let i = 0; i < nBasic; i++) { const pos = msg.getU8(); basicGrades[pos] = msg.getU8(); }
    const supremeGrades: Record<number, number> = {};
    const nSupreme = msg.getU8();
    for (let i = 0; i < nSupreme; i++) { const pos = msg.getU8(); supremeGrades[pos] = msg.getU8(); }
    this.events.onWheelData?.({
      ownerId, canUse: true, changeState, vocation, points, extraPoints, slots, scrolls,
      monkQuestBonus, activeGems, gems, basicGrades, supremeGrades,
    });
  }

  /** 0xD0: tipo 1 = [vagas restantes, n, (missionId, questId, quest, missao, descricao)*]; tipo 0 = (questId, missionId, ...) */
  private parseQuestTracker(msg: InputMessage): void {
    const type = msg.getU8();
    if (type === 1) {
      const remaining = msg.getU8();
      const n = msg.getU8(); const missions: TrackedMission[] = [];
      for (let i = 0; i < n; i++) {
        const missionId = msg.getU16(); const questId = msg.getU16();
        const questName = msg.getString(); const missionName = msg.getString(); const description = msg.getString();
        missions.push({ missionId, questId, questName, missionName, description });
      }
      this.events.onQuestTracker?.(remaining, missions);
    } else if (type === 0) {
      const questId = msg.getU16(); const missionId = msg.getU16();
      const questName = msg.getString(); const missionName = msg.getString(); const description = msg.getString();
      this.events.onQuestTrackerUpdate?.({ missionId, questId, questName, missionName, description });
    }
  }

  private readPackedCount(msg: InputMessage): number {
    const b1 = msg.getU8();
    if (b1 < 0x40) return b1;
    if (b1 < 0x80) return ((b1 - 0x40) << 8) | msg.getU8();
    const b2 = msg.getU8(); const b3 = msg.getU8(); const b4 = msg.getU8();
    return (b2 << 16) | (b3 << 8) | b4;
  }
}

function directionBetween(from: Position, to: Position): DirectionValue {
  if (positionEquals(from, to)) return Direction.South;
  const dx = to.x - from.x;
  const dy = to.y - from.y;
  if (dx === 0) return dy < 0 ? Direction.North : Direction.South;
  if (dy === 0) return dx < 0 ? Direction.West : Direction.East;
  if (dx > 0) return dy < 0 ? Direction.NorthEast : Direction.SouthEast;
  return dy < 0 ? Direction.NorthWest : Direction.SouthWest;
}

export type { ThingType };
