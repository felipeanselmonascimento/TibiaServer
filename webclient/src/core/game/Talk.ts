import { MessageMode } from "../protocol/GameParser";

/**
 * Regras do balao de fala na TELA (o StaticText do OTClient, `statictext.cpp`).
 * O console e' outra coisa: aqui e' o texto que aparece sobre a cabeca de quem
 * falou. Numeros e cores conferidos no nosso proprio client de PC.
 */

/** cada caractere estica o balao em 60 ms... */
export const STATIC_DURATION_PER_CHARACTER = 60;
/** ...mas nunca menos que 3 s (grito dobra) */
export const MIN_STATIC_TEXT_DURATION = 3000;

const COLOR_SAY = 0xefef00;
const COLOR_MONSTER = 0xfe6500;
const COLOR_NPC = 0x5ff7f7;

/**
 * Modos que viram balao (a lista do `Chat.sendMapText` do client de PC). Quem nao
 * esta' aqui — privado, canal, aviso do servidor — so' entra no console. `NpcFrom`
 * fica de fora na pratica porque o servidor nao manda posicao nele.
 */
export function talkOnMap(mode: number): boolean {
  switch (mode) {
    case MessageMode.Say: case MessageMode.Whisper: case MessageMode.Yell: case MessageMode.Spell:
    case MessageMode.BarkLow: case MessageMode.BarkLoud: case MessageMode.Potion:
    case MessageMode.NpcFrom: case MessageMode.NpcFromStartBlock:
      return true;
    default:
      return false;
  }
}

/** "Fulano says:" / "casts:" / "whispers:" / "yells:"; monstro e pocao saem sem cabecalho */
export function talkHeader(name: string, mode: number): string {
  switch (mode) {
    case MessageMode.Say: return `${name} says:`;
    case MessageMode.Spell: return `${name} casts:`;
    case MessageMode.Whisper: return `${name} whispers:`;
    case MessageMode.Yell: return `${name} yells:`;
    case MessageMode.NpcFrom: case MessageMode.NpcFromStartBlock: return `${name} says:`;
    default: return "";
  }
}

export function talkColor(mode: number): number {
  switch (mode) {
    case MessageMode.BarkLow: case MessageMode.BarkLoud: case MessageMode.Potion: return COLOR_MONSTER;
    case MessageMode.NpcFrom: case MessageMode.NpcFromStartBlock: return COLOR_NPC;
    default: return COLOR_SAY;
  }
}

export function talkDuration(text: string, mode: number): number {
  const base = Math.max(STATIC_DURATION_PER_CHARACTER * text.length, MIN_STATIC_TEXT_DURATION);
  return mode === MessageMode.Yell || mode === MessageMode.BarkLoud ? base * 2 : base;
}
