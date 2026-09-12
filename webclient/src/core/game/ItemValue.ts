/**
 * Colourise Loot Value: a cor do nome do item na mensagem de loot e a moldura do slot,
 * iguais as do client de PC (que por sua vez saiu do `rubinot_dx.exe`).
 *
 * FAIXAS (a cadeia de comparacoes do `UIItem::draw` deles, em 0x14075ebf0):
 *
 *     >= 1.000.000 ouro | >= 100.000 roxo | >= 10.000 azul | >= 1.000 verde | >= 1 branco | 0 nada
 *
 * Duas diferencas de proposito entre os dois lugares, copiadas do client:
 *  - a MENSAGEM usa o preco de UMA unidade e pinta a faixa ">= 1" de cinza e o "0" de
 *    branco (nunca fica sem cor);
 *  - a MOLDURA usa preco VEZES A PILHA (100 gold coin = 100 gp) e "0" nao desenha nada.
 *
 * De onde vem o preco (mesma ordem do `getItemPriceValue` do gamelib):
 *  1. media das vendas do market, que o servidor manda no opcode estendido 112;
 *  2. o "NPC Buy Value" do appearances (npcBuyValue do ThingType).
 * O preco custom da Cyclopedia (1o da lista no .exe) nao existe no web ainda.
 */

/** cor do nome na mensagem de loot (gamelib/item.lua: getItemColor) */
export const LOOT_MESSAGE_COLORS = [
  [1_000_000, "#F0F000"],
  [100_000, "#FF68FF"],
  [10_000, "#20A0FF"],
  [1_000, "#00F000"],
  [1, "#AAAAAA"],
] as const;
/** item sem valor conhecido: branco (e' o que o client usa quando o preco e' 0) */
export const LOOT_ITEM_COLOR = "#F0F0F0";

/** nome da faixa da moldura do slot (a arte deles: rarity_square_<cor>) */
export type LootTier = "gold" | "purple" | "blue" | "green" | "white";
export const LOOT_FRAME_TIERS = [
  [1_000_000, "gold"],
  [100_000, "purple"],
  [10_000, "blue"],
  [1_000, "green"],
  [1, "white"],
] as const;

export function lootMessageColor(valorUnitario: number): string {
  for (const [minimo, cor] of LOOT_MESSAGE_COLORS) if (valorUnitario >= minimo) return cor;
  return LOOT_ITEM_COLOR;
}

/** faixa da moldura para o valor da PILHA; null = slot sem moldura */
export function lootFrameTier(valorDaPilha: number): LootTier | null {
  for (const [minimo, tier] of LOOT_FRAME_TIERS) if (valorDaPilha >= minimo) return tier;
  return null;
}

/**
 * Dinheiro: o appearances nao tem npcsaledata para moeda (ninguem "compra" gold), entao o
 * client de PC deixa a pilha de ouro SEM cor. Aqui a moeda vale o que ela vale — senao o
 * monte de ouro do loot fica branco e um rope belt de 5 gp fica colorido.
 */
export const MOEDAS: ReadonlyMap<number, number> = new Map([
  [3031, 1],      // gold coin
  [3035, 100],    // platinum coin
  [3043, 10000],  // crystal coin
]);

/**
 * Precos por item que valem para a sessao. A media do market chega em pedacos no
 * opcode estendido 112 ("i/n|id:media;id:media"), o mesmo formato que o
 * `market_avg_prices.lua` do servidor ja' responde ao client de PC.
 */
export class ItemPrices {
  private readonly market = new Map<number, number>();
  /** quantos itens tem media de market (para a sonda e o diagnostico) */
  get size(): number { return this.market.size; }

  /** le um pedaco do 112; devolve true quando era o ultimo */
  addChunk(buffer: string): boolean {
    const barra = buffer.indexOf("|");
    const cabecalho = barra >= 0 ? buffer.slice(0, barra) : "";
    const corpo = barra >= 0 ? buffer.slice(barra + 1) : buffer;
    for (const par of corpo.split(";")) {
      const dois = par.indexOf(":");
      if (dois <= 0) continue;
      const id = Number(par.slice(0, dois));
      const media = Number(par.slice(dois + 1));
      if (id > 0 && Number.isFinite(media) && media > 0) this.market.set(id, Math.floor(media));
    }
    const [i, n] = cabecalho.split("/").map(Number);
    return !!(i && n && i >= n);
  }

  /** preco de UMA unidade: moeda vale o proprio valor, senao market, senao o que o NPC paga */
  unit(id: number, npcBuyValue: number): number {
    return MOEDAS.get(id) ?? this.market.get(id) ?? npcBuyValue;
  }
}
