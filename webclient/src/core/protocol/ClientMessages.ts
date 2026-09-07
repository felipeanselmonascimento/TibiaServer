import { ClientOpcode } from "./opcodes";
import { OutputMessage } from "./OutputMessage";
import type { Outfit } from "../game/Outfit";
import type { ThingTypes } from "../assets/ThingTypes";
import { ThingCategory } from "../assets/ThingTypes";

/**
 * Encoders puros dos pacotes do client que tem corpo alem de 1-2 bytes — ficam
 * fora do GameSession para serem testaveis byte a byte contra o parse do Canary.
 */

/**
 * 0xD3 (ChangeOutfit) no 15.25 em modo OTCR (protocolgamesend.cpp sendChangeOutfit +
 * parseSetOutfit do Canary): tipo 0 = janela normal; looktype u16; 4 cores; addons;
 * montaria u16 + 4 cores da montaria; "mounted"; familiar u16; randomizeMount (sempre 0:
 * o OTClient tambem zera); wings/aura/effect u16 e o shader pelo NOME.
 */
export function encodeChangeOutfit(outfit: Outfit, mounted: boolean, familiar: number, mountColors: [number, number, number, number] = [0, 0, 0, 0]): Uint8Array {
  const m = new OutputMessage(64).addU8(ClientOpcode.ChangeOutfit).addU8(0x00);
  m.addU16(outfit.lookType).addU8(outfit.head).addU8(outfit.body).addU8(outfit.legs).addU8(outfit.feet).addU8(outfit.addons);
  m.addU16(outfit.mount);
  for (const c of mountColors) m.addU8(c);
  m.addU8(mounted ? 1 : 0);
  m.addU16(familiar);
  m.addU8(0x00); // randomizeMount
  m.addU16(outfit.wings).addU16(outfit.aura).addU16(outfit.effect).addString(outfit.shader);
  return m.toBytes();
}

/** 0xD4 (ToggleMount): u8 montar/desmontar */
export function encodeToggleMount(mount: boolean): Uint8Array {
  return new OutputMessage(2).addU8(ClientOpcode.ToggleMount).addU8(mount ? 1 : 0).toBytes();
}

/**
 * 0xD0 (RequestTrackerQuestLog, >= 14.10): u8 n + n x u16 mission ids + autoTrackNew +
 * autoUntrackCompleted + 1 byte extra (o modulo questtrack do server consome os 3).
 */
export function encodeTrackedQuests(missionIds: number[], autoTrackNew = false, autoUntrackCompleted = false): Uint8Array {
  const ids = missionIds.slice(0, 255);
  const m = new OutputMessage(8 + ids.length * 2).addU8(ClientOpcode.RequestTrackerQuestLog).addU8(ids.length);
  for (const id of ids) m.addU16(id);
  m.addU8(autoTrackNew ? 1 : 0).addU8(autoUntrackCompleted ? 1 : 0).addU8(0);
  return m.toBytes();
}

/**
 * 0xEB (PreyAction, parsePreyAction do Canary): slot, acao e o argumento da acao —
 * u8 indice (MonsterSelection=2), u8 opcao (Option=5) ou u16 race id (ListAllSelection=4).
 */
export function encodePreyAction(slot: number, action: number, arg = 0): Uint8Array {
  const m = new OutputMessage(6).addU8(ClientOpcode.PreyAction).addU8(slot).addU8(action);
  if (action === 2 || action === 5) m.addU8(arg);
  else if (action === 4) m.addU16(arg);
  return m.toBytes();
}

/** 0xE2: visao geral por nome de classe (search=0) ou por lista de race ids (search=1) */
export function encodeBestiaryOverview(query: string | number[]): Uint8Array {
  if (typeof query === "string") return new OutputMessage(4 + query.length).addU8(ClientOpcode.BestiaryRequestOverview).addU8(0).addString(query).toBytes();
  const m = new OutputMessage(4 + query.length * 2).addU8(ClientOpcode.BestiaryRequestOverview).addU8(1).addU16(query.length);
  for (const id of query) m.addU16(id);
  return m.toBytes();
}

/** 0xE3: ficha da criatura */
export function encodeBestiarySearch(raceId: number): Uint8Array {
  return new OutputMessage(3).addU8(ClientOpcode.BestiaryRequestSearch).addU16(raceId).toBytes();
}

/** 0xE4 (parseSendBuyCharmRune: action ANTES do charm id): 0 desbloquear/subir tier, 1 atribuir raca, 2 remover, 3 resetar tudo */
export function encodeBuyCharmRune(action: number, charmId: number, raceId = 0): Uint8Array {
  return new OutputMessage(5).addU8(ClientOpcode.BuyCharmRune).addU8(action).addU8(charmId).addU16(raceId).toBytes();
}

/** 0x2A (parseCyclopediaMonsterTracker): race id + 1 liga / 0 desliga */
export function encodeBestiaryTracker(raceId: number, enabled: boolean): Uint8Array {
  return new OutputMessage(4).addU8(ClientOpcode.BestiaryTrackerStatus).addU16(raceId).addU8(enabled ? 1 : 0).toBytes();
}

/** 0xE5 (parseCyclopediaCharacterInfo): u32 player id (0 = eu), u8 tipo; deaths/pvp levam u16 por pagina + u16 pagina */
export function encodeCharacterInfoRequest(playerId: number, type: number, entriesPerPage = 30, page = 1): Uint8Array {
  const m = new OutputMessage(10).addU8(ClientOpcode.CyclopediaRequestCharacterInfo).addU32(playerId).addU8(type);
  if (type === 3 || type === 4) m.addU16(entriesPerPage).addU16(page);
  return m.toBytes();
}

function hasTier(things: ThingTypes, itemId: number): boolean {
  const t = things.get(itemId, ThingCategory.Item);
  return !!t && t.classification > 0;
}

/** 0xF5: browseId 1 historico / 2 minhas ofertas / 3 item (u16 + tier se tem classificacao) */
export function encodeMarketBrowse(things: ThingTypes, request: number, itemId = 0, tier = 0): Uint8Array {
  const m = new OutputMessage(6).addU8(ClientOpcode.MarketBrowse).addU8(request);
  if (request === 3) { m.addU16(itemId); if (hasTier(things, itemId)) m.addU8(tier); }
  return m.toBytes();
}

/** 0xF6: tipo (0 compra / 1 venda), item (+tier), quantidade u16, preco unitario u64, anonimo */
export function encodeMarketCreateOffer(things: ThingTypes, type: number, itemId: number, tier: number, amount: number, price: bigint, anonymous: boolean): Uint8Array {
  const m = new OutputMessage(16).addU8(ClientOpcode.MarketCreate).addU8(type).addU16(itemId);
  if (hasTier(things, itemId)) m.addU8(tier);
  m.addU16(amount).addU64(price).addU8(anonymous ? 1 : 0);
  return m.toBytes();
}

export function encodeMarketCancelOffer(timestamp: number, counter: number): Uint8Array {
  return new OutputMessage(8).addU8(ClientOpcode.MarketCancel).addU32(timestamp).addU16(counter).toBytes();
}

export function encodeMarketAcceptOffer(timestamp: number, counter: number, amount: number): Uint8Array {
  return new OutputMessage(10).addU8(ClientOpcode.MarketAccept).addU32(timestamp).addU16(counter).addU16(amount).toBytes();
}
