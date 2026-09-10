/**
 * Mensagem de loot do Canary. A partir do protocolo 12 o servidor manda cada item
 * marcado — `Loot of a rat: {3031|a gold coin}, {11492|a rope belt}.` — para o
 * client pintar o NOME com a cor do valor (`Container::getContentDescription`).
 * Sem tratar a marcacao, o jogador le' as chaves e os ids crus na tela.
 *
 * So' conta `{numero|texto}`: o `{palavra}` solto e' outra coisa (o destaque de
 * palavra-chave na fala de NPC) e passa batido.
 */
export interface LootPart {
  text: string;
  /** 0 = texto comum da frase; > 0 = nome de item */
  itemId: number;
}

const ITEM_MARK = /\{(\d+)\|([^}]*)\}/g;

/** cor do nome do item. O client de PC usa faixas de preco (getItemColor do gamelib);
 * aqui ainda nao ha' fonte de preco no browser, entao vale a cor de "sem valor
 * conhecido", que e' a que ele mesmo usa nesse caso. */
export const LOOT_ITEM_COLOR = "#F0F0F0";

export function parseLootText(text: string): LootPart[] {
  const parts: LootPart[] = [];
  let last = 0;
  ITEM_MARK.lastIndex = 0;
  for (let m = ITEM_MARK.exec(text); m; m = ITEM_MARK.exec(text)) {
    if (m.index > last) parts.push({ text: text.slice(last, m.index), itemId: 0 });
    parts.push({ text: m[2]!, itemId: Number(m[1]) });
    last = m.index + m[0].length;
  }
  if (last < text.length) parts.push({ text: text.slice(last), itemId: 0 });
  return parts.filter((p) => p.text.length > 0);
}

/** o mesmo texto sem a marcacao, para quem so' quer a frase */
export function stripLootMarkup(text: string): string {
  return text.replace(ITEM_MARK, "$2");
}

/** tem item marcado? (evita gastar parse em mensagem comum) */
export function hasLootMarkup(text: string): boolean {
  ITEM_MARK.lastIndex = 0;
  return ITEM_MARK.test(text);
}
