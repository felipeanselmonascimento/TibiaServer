import { MessageMode } from "../protocol/GameParser";
import { LOOT_ITEM_COLOR, hasLootMarkup, parseLootText } from "./LootText";

/**
 * Mensagens desenhadas SOBRE o mapa, como o game_textmessage do client:
 * cada modo do 0xB4 cai num rotulo fixo (alto/meio/baixo/status), com cor e
 * tempo proprios. Antes disso o webclient so' tinha a linha branca de status,
 * entao o "You see a ..." verde do look nunca aparecia na tela.
 * Tabela: MessageTypes + SpeakTypesSettings de client/modules/gamelib/const.lua.
 */
export type ScreenTarget = "private" | "highCenter" | "middleCenter" | "middleCenter2" | "lowCenter" | "status";

/** TextColors do gamelib/const.lua */
export const TextColors = {
  white: "#FFFFFF",
  green: "#00EB00",
  red: "#F55E5E",
  lightblue: "#5FF7F7",
} as const;

interface Setting { target: ScreenTarget; color: string; time: number }

const DEFAULT_TIME = 5000; // scheduleEvent(..., visibleTime or 5000) do textmessage.lua
const centerGreen: Setting = { target: "highCenter", color: TextColors.green, time: DEFAULT_TIME };
const centerWhite: Setting = { target: "middleCenter", color: TextColors.white, time: DEFAULT_TIME };
const centerColored: Setting = { target: "middleCenter2", color: TextColors.white, time: 8000 };
const centerRed: Setting = { target: "lowCenter", color: TextColors.red, time: 30000 };
const status: Setting = { target: "status", color: TextColors.white, time: DEFAULT_TIME };
const privateMsg: Setting = { target: "private", color: TextColors.lightblue, time: 3000 };

/** so' os modos que o client mostra na tela; o resto vai apenas para o console */
export const SCREEN_MESSAGE: Record<number, Setting> = {
  [MessageMode.Look]: centerGreen,
  [MessageMode.Party]: centerGreen,
  [MessageMode.HotkeyUse]: centerGreen,
  [MessageMode.Game]: centerWhite,
  [MessageMode.TradeNpc]: centerWhite,
  [MessageMode.Guild]: centerWhite,
  [MessageMode.PartyManagement]: centerWhite,
  [MessageMode.TutorialHint]: centerWhite,
  [MessageMode.BeyondLast]: centerWhite,
  [MessageMode.OfflineTrainingEvent]: centerWhite,
  [MessageMode.Transaction]: centerWhite,
  [MessageMode.Loot]: centerColored,
  [MessageMode.Warning]: centerRed,
  [MessageMode.GameHighlight]: centerRed,
  [MessageMode.Status]: status,
  [MessageMode.Failure]: status,
  [MessageMode.Login]: status,
  [MessageMode.BoostedCreature]: status,
  [MessageMode.PrivateFrom]: privateMsg,
};

/** ordem de cima para baixo na tela (o painel central do textmessage.otui) */
const ORDER: ScreenTarget[] = ["private", "highCenter", "middleCenter", "middleCenter2", "lowCenter", "status"];

export interface ScreenSpan { text: string; color: string }
export interface ScreenMessage { target: ScreenTarget; spans: ScreenSpan[]; until: number }

/** "[color=#00EB00]ouro[/color] e prata" -> spans; texto sem marcador vira um span so' */
export function parseColored(text: string, color: string): ScreenSpan[] {
  const spans: ScreenSpan[] = [];
  const re = /\[color=["']?(#?[0-9a-zA-Z]+)["']?\](.*?)\[\/color\]/g;
  let last = 0;
  for (let m = re.exec(text); m; m = re.exec(text)) {
    if (m.index > last) spans.push({ text: text.slice(last, m.index), color });
    spans.push({ text: m[2]!, color: m[1]!.startsWith("#") ? m[1]! : `#${m[1]!}` });
    last = m.index + m[0].length;
  }
  if (last < text.length) spans.push({ text: text.slice(last), color });
  return spans.filter((s) => s.text.length > 0);
}

export class ScreenMessages {
  private readonly byTarget = new Map<ScreenTarget, ScreenMessage>();
  /** sobe a cada mudanca (a UI so' redesenha quando muda) */
  version = 0;

  /** mostra a mensagem do modo; devolve false quando o modo nao vai para a tela */
  display(mode: number, text: string, now: number, corDoItem?: (itemId: number) => string): boolean {
    const setting = SCREEN_MESSAGE[mode];
    if (!setting || !text) return false;
    // loot vem com cada item marcado ({id|nome}): a frase fica na cor do modo e o
    // NOME do item destacado, como no client de PC
    const spans = hasLootMarkup(text)
      ? parseLootText(text).map((p) => ({ text: p.text, color: p.itemId > 0 ? (corDoItem?.(p.itemId) ?? LOOT_ITEM_COLOR) : setting.color }))
      : parseColored(text, setting.color);
    this.set(setting.target, spans, now + setting.time);
    return true;
  }

  /** mensagem do proprio client (andar contra a parede, "There is no way.") */
  displayFailure(text: string, now: number): void {
    this.display(MessageMode.Failure, text, now);
  }

  private set(target: ScreenTarget, spans: ScreenSpan[], until: number): void {
    this.byTarget.set(target, { target, spans, until });
    this.version++;
  }

  /** as visiveis agora, de cima para baixo (expira as vencidas) */
  active(now: number): ScreenMessage[] {
    const out: ScreenMessage[] = [];
    for (const target of ORDER) {
      const msg = this.byTarget.get(target);
      if (!msg) continue;
      if (msg.until <= now) { this.byTarget.delete(target); this.version++; continue; }
      out.push(msg);
    }
    return out;
  }

  clear(): void {
    if (this.byTarget.size === 0) return;
    this.byTarget.clear();
    this.version++;
  }
}
