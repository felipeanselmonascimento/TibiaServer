import { ClientOpcode } from "./opcodes";
import { OutputMessage } from "./OutputMessage";
import type { Outfit } from "../game/Outfit";
import type { ThingTypes } from "../assets/ThingTypes";
import type { Position } from "../game/Position";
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

/**
 * 0xC8 (AimAtTarget): u8 quantidade + [u16 spellId, u8 ligado]. O Canary guarda o conjunto no
 * proprio Player (`aimAtTargetSpellIds`) e o consulta em `applyInstantSpellDirection`: magia
 * direcional cujo id esta' no conjunto sai na direcao do alvo em vez da direcao do personagem.
 * Nao persiste no banco — tem que ser reenviado a cada login.
 */
export function encodeAimAtTarget(spellIds: number[], on: boolean): Uint8Array {
  const ids = spellIds.slice(0, 255);
  const m = new OutputMessage(4 + ids.length * 3).addU8(ClientOpcode.AimAtTarget).addU8(ids.length);
  for (const id of ids) m.addU16(id).addU8(on ? 1 : 0);
  return m.toBytes();
}

/** 0xD4 (ToggleMount): u8 montar/desmontar */
/**
 * 0x28 (UseStash, parseStashWithdraw do Canary). Retirar: u8 3 + u16 id + u32 count + u8 stackpos
 * (o servidor ignora o stackpos). Guardar: u8 acao + posicao + u16 id + u8 stackpos, e so' o
 * "stow item" (acao 0) leva u8 count no fim — container (1) e "todos deste tipo" (2) nao.
 */
export function encodeStashWithdraw(itemId: number, count: number): Uint8Array {
  return new OutputMessage(12).addU8(ClientOpcode.UseStash).addU8(3).addU16(itemId).addU32(count).addU8(0).toBytes();
}

export function encodeStashStow(action: 0 | 1 | 2, pos: Position, itemId: number, stackPos: number, count = 0): Uint8Array {
  const m = new OutputMessage(12).addU8(ClientOpcode.UseStash).addU8(action);
  m.addU16(pos.x).addU16(pos.y).addU8(pos.z).addU16(itemId).addU8(stackPos);
  if (action === 0) m.addU8(Math.max(1, Math.min(255, count)));
  return m.toBytes();
}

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

/** 0xFA (GameIngameStoreServiceType): u8 tipo de servico + string categoria */
export function encodeOpenStore(serviceType = 0, category = ""): Uint8Array {
  return new OutputMessage(4 + category.length).addU8(ClientOpcode.OpenStore).addU8(serviceType).addString(category).toBytes();
}

/**
 * 0xFB: u8 acao + argumentos + SEMPRE 2 bytes de cauda (sort, serviceType) — o
 * parseRequestStoreOffersTail do Canary le os dois em toda acao, inclusive na Home.
 */
export function encodeStoreOffers(action: number, arg: string | number = "", sub = ""): Uint8Array {
  const m = new OutputMessage(64).addU8(ClientOpcode.RequestStoreOffers).addU8(action);
  if (action === 2) m.addString(String(arg)).addString(sub); // categoria + subcategoria (>= 1525)
  else if (action === 1 || action === 3) m.addU8(Number(arg));
  else if (action === 4) m.addU32(Number(arg));
  else if (action === 5) m.addString(String(arg));
  m.addU8(0).addU8(0);
  return m.toBytes();
}

/** 0xFC: id da oferta + tipo de produto (0 normal; 1/2/4 levam nome; 3 nome + byte) */
export function encodeBuyStoreOffer(offerId: number, productType = 0, name = "", extra = 0): Uint8Array {
  const m = new OutputMessage(40).addU8(ClientOpcode.BuyStoreOffer).addU32(offerId).addU8(productType);
  if (productType === 1 || productType === 2 || productType === 4) m.addString(name);
  else if (productType === 3) m.addString(name).addU8(extra);
  return m.toBytes();
}

/** 0xFD abre o historico (entradas por pagina); 0xFE pede outra pagina */
export function encodeOpenTransactionHistory(entriesPerPage = 10): Uint8Array {
  return new OutputMessage(2).addU8(ClientOpcode.OpenTransactionHistory).addU8(entriesPerPage).toBytes();
}
export function encodeRequestTransactionHistory(page: number, entriesPerPage = 10): Uint8Array {
  return new OutputMessage(6).addU8(ClientOpcode.RequestTransactionHistory).addU32(page).addU8(entriesPerPage).toBytes();
}

/** 0xB2: acao 1 = escolher item (posicao + id + stackpos), acao 2 = pergaminhos */
export function encodeImbuementAction(action: number, pos?: Position, itemId = 0, stackPos = 0): Uint8Array {
  const m = new OutputMessage(12).addU8(ClientOpcode.ImbuementWindowAction).addU8(action);
  if (action === 1 && pos) m.addU16(pos.x).addU16(pos.y).addU8(pos.z).addU16(itemId).addU8(stackPos);
  return m.toBytes();
}
/** 0xD5 (>= 1510: id u32, sem o byte de protecao) */
export function encodeApplyImbuement(slot: number, imbuementId: number): Uint8Array {
  return new OutputMessage(6).addU8(ClientOpcode.ApplyImbuement).addU8(slot).addU32(imbuementId).toBytes();
}
export function encodeClearImbuement(slot: number): Uint8Array {
  return new OutputMessage(2).addU8(ClientOpcode.ClearImbuement).addU8(slot).toBytes();
}

/** 0xBF (parseForgeEnter): acao; fusao/transferencia levam convergencia, item1 u16, tier u8, item2 u16; a fusao ainda leva usar core + reduzir perda */
export function encodeForgeRequest(action: number, convergence = false, firstItemId = 0, tier = 0, secondItemId = 0, improveChance = false, tierLoss = false): Uint8Array {
  const m = new OutputMessage(12).addU8(ClientOpcode.ForgeEnter).addU8(action);
  if (action === 0 || action === 1) {
    m.addU8(convergence ? 1 : 0).addU16(firstItemId).addU8(tier).addU16(secondItemId);
    if (action === 0 && !convergence) m.addU8(improveChance ? 1 : 0).addU8(tierLoss ? 1 : 0);
  }
  return m.toBytes();
}
/** 0xC0: perfil 15.25 le um u16 (descartado) antes do byte da pagina */
export function encodeForgeHistory(page: number): Uint8Array {
  return new OutputMessage(4).addU8(ClientOpcode.ForgeBrowseHistory).addU16(0).addU8(page).toBytes();
}

/** categoria do reporte de bug (BUG_CATEGORY_* do Canary) */
export const BUG_CATEGORY_MAP = 0;

/**
 * 0xE6 (ReportBug): categoria u8, texto e — so' na categoria "mapa" — a posicao. Mandamos
 * SEMPRE como mapa com a posicao do jogador: e' o que faz o Player:onReportBug do datapack
 * gravar "[Map position: x, y, z]" junto do comentario em data/reports/bugs/<nome>/report.txt.
 */
export function encodeReportBug(text: string, pos: Position, category = BUG_CATEGORY_MAP): Uint8Array {
  const m = new OutputMessage(text.length + 12).addU8(ClientOpcode.ReportBug).addU8(category).addString(text);
  if (category === BUG_CATEGORY_MAP) m.addU16(pos.x).addU16(pos.y).addU8(pos.z);
  return m.toBytes();
}

/** filtro do quick loot (QuickLootFilter_t do Canary): 0 = a lista e' o que se IGNORA, 1 = so' a lista entra */
export const QUICKLOOT_SKIPPED = 0;
export const QUICKLOOT_ACCEPTED = 1;

/** 0x91 (QuickLootBlackWhitelist): filtro u8, quantidade u16 e um u16 por item id */
export function encodeQuickLootBlackWhitelist(filter: number, itemIds: number[]): Uint8Array {
  const m = new OutputMessage(4 + itemIds.length * 2).addU8(ClientOpcode.QuickLootBlackWhitelist).addU8(filter).addU16(itemIds.length);
  for (const id of itemIds) m.addU16(id);
  return m.toBytes();
}
