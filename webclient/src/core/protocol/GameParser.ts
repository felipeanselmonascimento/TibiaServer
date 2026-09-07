import { InputMessage } from "./InputMessage";
import { CreatureType, ServerOpcode, ThingMarker, serverOpcodeName } from "./opcodes";
import { ThingCategory, type ThingTypes, type ThingType } from "../assets/ThingTypes";
import { Direction, positionEquals, type DirectionValue, type Position } from "../game/Position";
import {
  GameMap, MAP_AWARE_UNDERGROUND_RANGE, MAP_MAX_Z, MAP_SEA_FLOOR, MAP_UNDERGROUND_FLOOR, awareHeight, awareWidth,
} from "../game/GameMap";
import { AnimatedText, Creature, Effect, Item, Missile, type Thing } from "../game/Thing";
import type { LocalPlayer } from "../game/LocalPlayer";
import type { Outfit } from "../game/Outfit";
import { Container, inventorySlotPosition } from "../game/Container";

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

export interface ParserEvents {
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
  onPlayerGoods?(goods: Array<{ itemId: number; amount: number }>): void;
  onCloseNpcTrade?(): void;
  /** dialogo de NPC (0x1C): botoes de resposta; null = fechar */
  onNpcChatWindow?(data: { npcIds: number[]; buttons: Array<{ id: number; text: string }> } | null): void;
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
      case ServerOpcode.WeaponProficiencyExperience: msg.getU16(); msg.getU32(); msg.getU8(); return;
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
      case ServerOpcode.ItemClasses: this.parseItemClasses(msg); return;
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
      case ServerOpcode.Blessings: msg.getU16(); msg.getU8(); return;
      case ServerOpcode.PremiumTrigger: { const n = msg.getU8(); msg.skip(n); return; }
      case ServerOpcode.PlayerDataBasic: this.parsePlayerInfo(msg); return;
      case ServerOpcode.PlayerData: this.parsePlayerStats(msg); return;
      case ServerOpcode.PlayerSkills: this.parsePlayerSkills(msg); return;
      case ServerOpcode.PlayerState: { this.player.states = msg.getU64(); msg.getU8(); return; }
      case ServerOpcode.ClearTarget: { const seq = msg.getU32(); this.events.onClearTarget?.(seq); return; }
      case ServerOpcode.SpellDelay: msg.getU16(); msg.getU32(); return;
      case ServerOpcode.SpellGroupDelay: msg.getU8(); msg.getU32(); return;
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
      case ServerOpcode.BestiaryRefreshTracker: { msg.getU8(); const n = msg.getU8(); for (let i = 0; i < n; i++) { msg.getU16(); msg.getU32(); msg.getU16(); msg.getU16(); msg.getU16(); msg.getU8(); } return; }
      case ServerOpcode.TaskHuntingBasicData: { const n = msg.getU16(); for (let i = 0; i < n; i++) msg.getU16(); return; } // GameTaskboard: mastered race ids
      case ServerOpcode.TaskHuntingData: this.parseTaskHuntingData(msg); return;
      case ServerOpcode.BosstiaryCooldownTimer: { const n = msg.getU16(); for (let i = 0; i < n; i++) { msg.getU32(); msg.getU64(); } return; }
      case ServerOpcode.FloorChangeUp: this.parseFloorChangeUp(msg); return;
      case ServerOpcode.FloorChangeDown: this.parseFloorChangeDown(msg); return;
      case ServerOpcode.LootContainers: { msg.getU8(); const n = msg.getU8(); for (let i = 0; i < n; i++) { msg.getU8(); msg.getU16(); msg.getU16(); } return; }
      case ServerOpcode.MonkData: {
        const sub = msg.getU8();
        if (sub === 0 || sub === 1) msg.getU8();
        else if (sub === 2) { const n = msg.getU8(); for (let i = 0; i < n; i++) msg.getU16(); }
        return;
      }
      case ServerOpcode.WeaponProficiencyInfo: this.parseWeaponProficiencyInfo(msg); return;
      case ServerOpcode.CyclopediaHousesInfo: { msg.getU32(); msg.skip(7); msg.getU32(); const n = msg.getU16(); for (let i = 0; i < n; i++) msg.getU32(); return; }
      case ServerOpcode.ExivaRestrictions: {
        msg.skip(6);
        for (let k = 0; k < 4; k++) { const n = msg.getU16(); for (let i = 0; i < n; i++) msg.getString(); }
        return;
      }
      case ServerOpcode.SendUpdateImpactTracker: { const t = msg.getU8(); msg.getU32(); if (t === 1) msg.getU8(); else if (t === 2) { msg.getU8(); msg.getString(); } return; }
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
      case ServerOpcode.SendUpdateSupplyTracker: msg.getU16(); return;
      case ServerOpcode.SendUpdateLootTracker: this.getItem(msg); msg.getString(); return;
      case ServerOpcode.QuestTracker: this.parseQuestTracker(msg); return;
      case ServerOpcode.KillTracker: { msg.getString(); this.getOutfit(msg, false); const n = msg.getU8(); for (let i = 0; i < n; i++) this.getItem(msg); return; }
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
      case ServerOpcode.BestiaryEntryChanged: msg.getU16(); return; // raceId (estagio do bestiary / eco do tracker)
      case ServerOpcode.TutorialHint: msg.getU8(); return;
      case ServerOpcode.AutomapFlag: { const sub = msg.getU8(); if (sub !== 0) throw new Error(`automap subtype ${sub}`); this.getPosition(msg); msg.getU8(); msg.getString(); return; }
      case ServerOpcode.SendDailyRewardCollectionState: msg.getU8(); return;
      case ServerOpcode.CoinBalance: { if (msg.getU8()) { msg.getU32(); msg.getU32(); msg.getU32(); } return; }
      case ServerOpcode.SendPreyFreeRerolls: msg.getU32(); return; // GameBosstiary: bosstiary entry changed
      case ServerOpcode.SendPreyTimeLeft: msg.getU8(); msg.getU16(); return;
      case ServerOpcode.SendPreyData: this.parsePreyData(msg); return;
      case ServerOpcode.SendPreyRerollPrice: msg.getU32(); msg.getU8(); msg.getU8(); return; // GameTaskboard: sem os precos do task hunting
      case ServerOpcode.SendShowDescription: msg.getU32(); msg.getString(); return;
      case ServerOpcode.SendError: msg.getU8(); msg.getString(); return;
      case ServerOpcode.ResourceBalance: {
        const type = msg.getU8();
        // charm/minor/max charm/max minor (30..33) e bounty points/soulseals (86/87) sao u32; o resto u64
        if ([30, 31, 32, 33, 86, 87].includes(type)) msg.getU32(); else msg.getU64();
        return;
      }
      case ServerOpcode.WorldTime: msg.getU8(); msg.getU8(); return;
      case ServerOpcode.CoinBalanceUpdating: { const action = msg.getU8(); if (action === 0) return; msg.getU8(); msg.getU8(); msg.getU32(); msg.getU32(); msg.getU32(); return; }
      case ServerOpcode.ChannelEvent: msg.getU16(); msg.getString(); msg.getU8(); return;
      case ServerOpcode.PlayerInventory: {
        const n = msg.getU16();
        for (let i = 0; i < n; i++) { msg.getU16(); msg.getU8(); this.readPackedCount(msg); }
        return;
      }
      case ServerOpcode.ModalDialog: {
        msg.getU32(); msg.getString(); msg.getString();
        let n = msg.getU8(); for (let i = 0; i < n; i++) { msg.getString(); msg.getU8(); }
        n = msg.getU8(); for (let i = 0; i < n; i++) { msg.getString(); msg.getU8(); }
        msg.getU8(); msg.getU8(); msg.getU8();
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
    msg.getString(); // store url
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
        // o passo ja esta animando desde o prewalk: so confirma
        p.preWalks.shift();
        if (p.preWalks.length === 0) p.predictedPosition = null;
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

  /** Creature::getStepDuration sem New Walking: 1000*groundSpeed/speed, arredondado ao beat */
  stepDuration(c: Creature, to: Position): number {
    if (c.speed < 1) return 0;
    const ground = this.map.getTile(to)?.groundSpeed || 150;
    const speed = c.isLocalPlayer ? this.player.calculatedStepSpeed(c.speed) : this.player.calculatedStepSpeed(c.speed);
    let d = Math.floor((1000 * ground) / Math.max(1, speed));
    const beat = this.player.serverBeat || 50;
    d = Math.floor((d + beat - 1) / beat) * beat;
    if (c.direction >= Direction.NorthEast) d *= 3; // diagonal-walk-speed: 3
    return d;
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
    msg.getU16(); // store boost addend
    msg.getU16(); // hunting boost factor
    s.mana = msg.getU32();
    s.maxMana = msg.getU32();
    s.soul = msg.getU8();
    s.stamina = msg.getU16();
    s.baseSpeed = msg.getU16();
    s.regenerationTime = msg.getU16();
    s.offlineTrainingTime = msg.getU16();
    msg.getU16(); // xp boost time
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
    s.totalCapacity = Math.floor(msg.getU32() / 100);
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
    for (let i = 0; i < spells; i++) msg.getU16();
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

  private parseItemClasses(msg: InputMessage): void {
    const classes = msg.getU8();
    for (let i = 0; i < classes; i++) { msg.getU8(); const tiers = msg.getU8(); for (let j = 0; j < tiers; j++) { msg.getU8(); msg.getU64(); } }
    // GameDynamicForgeVariables + GameForgeConvergence
    const grades = msg.getU8();
    for (let i = 0; i < grades; i++) { msg.getU8(); msg.getU8(); }
    let n = msg.getU8(); for (let i = 0; i < n; i++) { msg.getU8(); msg.getU64(); }
    n = msg.getU8(); for (let i = 0; i < n; i++) { msg.getU8(); msg.getU64(); }
    msg.skip(4); // dust percent, dust->sliver, sliver->core, dust percent upgrade
    msg.getU16(); msg.getU16(); // max dust level/cap (>= 1316)
    msg.skip(7); // normal/convergence dust fusion, normal/convergence transfer, chance base/improved, reduce tier loss
  }

  private parsePreyData(msg: InputMessage): void {
    msg.getU8(); // slot
    const state = msg.getU8();
    const monster = () => { msg.getString(); this.getOutfit(msg, false); };
    const monsters = () => { const n = msg.getU8(); for (let i = 0; i < n; i++) monster(); };
    const raceList = () => { const n = msg.getU16(); for (let i = 0; i < n; i++) msg.getU16(); };
    switch (state) {
      case 0: msg.getU8(); msg.getU32(); msg.getU8(); return; // locked
      case 1: msg.getU32(); msg.getU8(); return; // inactive
      case 2: monster(); msg.getU8(); msg.getU16(); msg.getU8(); msg.getU16(); msg.getU32(); msg.getU8(); return; // active
      case 3: monsters(); msg.getU32(); msg.getU8(); return; // selection
      case 4: msg.getU8(); msg.getU16(); msg.getU8(); monsters(); msg.getU32(); msg.getU8(); return;
      case 5: raceList(); msg.getU32(); msg.getU8(); return;
      case 6: msg.getU8(); msg.getU16(); msg.getU8(); raceList(); msg.getU32(); msg.getU8(); return;
      default: throw new Error(`prey state ${state}`);
    }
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

  private parseWeaponProficiencyInfo(msg: InputMessage): void {
    msg.getU16(); msg.getU32();
    const perks = msg.getU8();
    for (let i = 0; i < perks; i++) { msg.getU8(); msg.getU8(); }
    if (msg.remaining >= 1) {
      const mods = msg.getU8();
      for (let i = 0; i < mods && msg.remaining >= 6; i++) { msg.getU8(); msg.getU8(); msg.getU16(); msg.getU8(); msg.getU8(); }
    }
  }

  private parseQuestTracker(msg: InputMessage): void {
    const type = msg.getU8();
    if (type === 1) {
      msg.getU8();
      const n = msg.getU8();
      for (let i = 0; i < n; i++) { msg.getU16(); msg.getU16(); msg.getString(); msg.getString(); msg.getString(); }
    } else if (type === 0) {
      msg.getU16(); msg.getU16(); msg.getString(); msg.getString(); msg.getString();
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
