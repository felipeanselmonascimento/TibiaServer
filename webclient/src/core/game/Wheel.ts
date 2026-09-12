/**
 * Wheel of Destiny (roda do destino) — protocolo BINARIO do Canary, ao contrario do
 * Task Board: `0x5F` traz a roda inteira, `0xC5` avisa que uma gema foi revelada, e o
 * client manda `0x61` (abrir), `0x62` (salvar pontos + vessels) e `0xE7` (acoes de gema).
 *
 * O servidor reenvia o `0x5F` INTEIRO depois de qualquer acao que dê certo, entao a
 * janela nunca adivinha resultado — mesma regra do Task Board.
 */

/** vocacao CIP que o 0x5F manda (a roda muda de arvore conforme ela) */
export const WheelVocation = { Knight: 1, Paladin: 2, Sorcerer: 3, Druid: 4, Monk: 5 } as const;
export const VOCATION_NAME: Record<number, string> = {
  1: "Knight", 2: "Paladin", 3: "Sorcerer", 4: "Druid", 5: "Monk",
};

/**
 * O que o servidor deixa fazer com os pontos (`getOptions` do player_wheel):
 * 0 = so' olhando (roda de outro personagem), 1 = pode tirar e por ponto e mexer nos
 * presets (so' dentro da PZ do templo, a ate' 10 sqm), 2 = so' pode por ponto.
 */
export const ChangeState = { ReadOnly: 0, Full: 1, AddOnly: 2 } as const;

/** afinidade/dominio da gema — a ordem e' a do enum do servidor e a dos 4 vessels */
export const GemAffinity = { Green: 0, Red: 1, Blue: 2, Purple: 3 } as const;
export const AFFINITIES = [0, 1, 2, 3] as const;
export const AFFINITY_NAME: Record<number, string> = { 0: "Verde", 1: "Vermelha", 2: "Azul", 3: "Roxa" };

/** qualidade da gema (o servidor so' tem tres; o client de PC declara um 4o que nao existe) */
export const GemQuality = { Lesser: 0, Regular: 1, Greater: 2 } as const;
export const QUALITY_NAME: Record<number, string> = { 0: "Lesser", 1: "Regular", 2: "Greater" };

/** acao de gema do 0xE7 */
export const GemAction = { Destroy: 0, Reveal: 1, SwitchDomain: 2, ToggleLock: 3, ImproveGrade: 4 } as const;

/**
 * Tipo de fragmento do ImproveGrade. **Greater e' 0** no Canary — errar a polaridade
 * cobra o fragmento errado e sobe o grade da arvore errada (basico x supremo).
 */
export const FragmentType = { Greater: 0, Lesser: 1 } as const;

/** quantos slots a roda tem (o 0x5F manda os 36 sempre, na ordem do enum WheelSlots_t) */
export const WHEEL_SLOTS = 36;
/** os quatro vessels, na ordem em que o 0x62 os envia */
export const VESSEL_COUNT = 4;
/** grade maximo de um modificador */
export const MAX_GRADE = 3;

/** uma gema revelada do atelier */
export interface WheelGem {
  /** indice na lista de reveladas — e' o que as acoes mandam de volta */
  index: number;
  locked: boolean;
  affinity: number;
  quality: number;
  /** modificador basico 1 (sempre existe) */
  basic1: number;
  /** modificador basico 2 (so' de Regular para cima) */
  basic2?: number;
  /** modificador supremo (so' em Greater) */
  supreme?: number;
}

/** scroll de promocao que da' pontos extras */
export interface WheelScroll { itemId: number; extraPoints: number }

/** o que o 0x5F trouxe */
export interface WheelData {
  ownerId: number;
  /** o servidor recusou abrir (level <= 50, sem promocao, sem premium ou sem vocacao) */
  canUse: boolean;
  changeState: number;
  vocation: number;
  /** pontos do level (level - 50), sem os extras */
  points: number;
  extraPoints: number;
  /** pontos ja' investidos em cada um dos 36 slots (indice 0 = slot 1) */
  slots: number[];
  scrolls: WheelScroll[];
  monkQuestBonus: number;
  /** indices (na lista de reveladas) das gemas equipadas nos vessels */
  activeGems: number[];
  gems: WheelGem[];
  /** grade de cada modificador basico, por posicao do enum */
  basicGrades: Record<number, number>;
  /** grade de cada modificador supremo, por posicao do enum */
  supremeGrades: Record<number, number>;
}

export type WheelTab = "wheel" | "atelier" | "vessel" | "presets";

/** preset salvo no proprio navegador (no client de PC tambem e' arquivo local) */
export interface WheelPreset {
  name: string;
  vocation: number;
  slots: number[];
}

/** onde os presets moram no navegador */
const PRESETS_KEY = "elysera.wheel.presets";
/** prefixo do codigo de exportacao, por vocacao — o mesmo do client de PC */
const EXPORT_PREFIX: Record<number, string> = { 1: "K0", 2: "P0", 3: "S0", 4: "D0", 5: "M0" };

/**
 * Estado da roda na sessao: o ultimo `0x5F` cru, o rascunho de pontos que o jogador
 * esta' montando (a roda so' vira verdade no Apply) e o que e' da tela.
 */
export class WheelState {
  open = false;
  /** null ate' o primeiro 0x5F */
  data: WheelData | null = null;
  tab: WheelTab = "wheel";
  /** rascunho: pontos por slot antes do Apply (null = igual ao servidor) */
  draft: number[] | null = null;
  /** rascunho dos vessels: indice de gema por afinidade, -1 = vazio */
  vesselDraft: number[] | null = null;
  /** slot aberto no cartao de detalhe (o toque substitui o tooltip do mouse) */
  selectedSlot: number | null = null;
  /** gema aberta no atelier */
  selectedGem: number | null = null;
  /** ultimo aviso do servidor (0xC5): gema recem revelada, para piscar na lista */
  revealedGem: number | null = null;
  version = 0;

  reset(): void {
    this.open = false;
    this.data = null;
    this.draft = null;
    this.vesselDraft = null;
    this.selectedSlot = null;
    this.selectedGem = null;
    this.revealedGem = null;
    this.tab = "wheel";
    this.version++;
  }

  /**
   * Chega um 0x5F. O rascunho e' descartado: o servidor acabou de dizer a verdade
   * (e todo Apply/acao de gema faz ele voltar).
   */
  setData(d: WheelData): void {
    this.data = d;
    this.draft = null;
    this.vesselDraft = null;
    if (this.selectedGem !== null && this.selectedGem >= d.gems.length) this.selectedGem = null;
    this.version++;
  }

  /** pontos por slot que a tela mostra: o rascunho quando ha' um, senao o servidor */
  get pontos(): number[] {
    return this.draft ?? this.data?.slots ?? new Array<number>(WHEEL_SLOTS).fill(0);
  }

  /** vessels que a tela mostra (indice de gema por afinidade; -1 = vazio) */
  get vessels(): number[] {
    if (this.vesselDraft) return this.vesselDraft;
    const cheios = new Array<number>(VESSEL_COUNT).fill(-1);
    for (const idx of this.data?.activeGems ?? []) {
      const gema = this.data?.gems[idx];
      if (gema && cheios[gema.affinity] === -1) cheios[gema.affinity] = idx;
    }
    return cheios;
  }

  /** total de pontos que o personagem tem para gastar */
  get totalPoints(): number {
    return (this.data?.points ?? 0) + (this.data?.extraPoints ?? 0);
  }

  /** quanto ja' esta' na roda (contando o rascunho) */
  get spentPoints(): number {
    return this.pontos.reduce((a, b) => a + b, 0);
  }

  get freePoints(): number {
    return this.totalPoints - this.spentPoints;
  }

  /** o rascunho difere do que o servidor tem gravado? (habilita o Apply) */
  get dirty(): boolean {
    if (!this.data) return false;
    if (this.draft && this.draft.some((v, i) => v !== this.data!.slots[i])) return true;
    if (this.vesselDraft) {
      const atuais = this.vessels;
      const gravados = new Array<number>(VESSEL_COUNT).fill(-1);
      for (const idx of this.data.activeGems) {
        const g = this.data.gems[idx];
        if (g && gravados[g.affinity] === -1) gravados[g.affinity] = idx;
      }
      return atuais.some((v, i) => v !== gravados[i]);
    }
    return false;
  }

  /** garante um rascunho para mexer (copia do que o servidor mandou) */
  private rascunho(): number[] {
    if (!this.draft) this.draft = [...(this.data?.slots ?? new Array<number>(WHEEL_SLOTS).fill(0))];
    return this.draft;
  }

  /**
   * Poe ou tira `delta` pontos de um slot (indice 0..35). Respeita o teto do slot, os
   * pontos livres e — quando o servidor nao deixa DIMINUIR (changeState 2, longe do
   * templo) — o piso do que ja' esta' gravado.
   */
  changePoints(slot: number, delta: number, max: number): boolean {
    if (!this.data || slot < 0 || slot >= WHEEL_SLOTS) return false;
    const p = this.rascunho();
    const atual = p[slot] ?? 0;
    const piso = this.data.changeState === ChangeState.Full ? 0 : (this.data.slots[slot] ?? 0);
    const teto = Math.min(max, atual + Math.max(0, this.freePoints));
    const alvo = Math.max(piso, Math.min(teto, atual + delta));
    if (alvo === atual) return false;
    p[slot] = alvo;
    this.version++;
    return true;
  }

  /** joga o rascunho fora (botao Desfazer) */
  discard(): void {
    this.draft = null;
    this.vesselDraft = null;
    this.version++;
  }

  /** zera todos os slots no rascunho — so' vale com changeState 1 (perto do templo) */
  clearPoints(): void {
    if (!this.data || this.data.changeState !== ChangeState.Full) return;
    this.draft = new Array<number>(WHEEL_SLOTS).fill(0);
    this.version++;
  }

  /** poe (ou tira, com -1) uma gema no vessel da afinidade dela */
  setVessel(affinity: number, gemIndex: number): void {
    if (!this.data) return;
    if (!this.vesselDraft) this.vesselDraft = [...this.vessels];
    if (gemIndex >= 0) {
      const gema = this.data.gems[gemIndex];
      if (!gema || gema.affinity !== affinity) return; // o servidor recusaria
      // a mesma gema nao pode ficar em dois vessels
      for (let i = 0; i < VESSEL_COUNT; i++) if (this.vesselDraft[i] === gemIndex) this.vesselDraft[i] = -1;
    }
    this.vesselDraft[affinity] = gemIndex;
    this.version++;
  }

  // ---------------------------------------------------------------- presets
  /** presets do navegador (no client de PC sao um JSON no disco) */
  loadPresets(): WheelPreset[] {
    try {
      const cru = localStorage.getItem(PRESETS_KEY);
      const lista = cru ? (JSON.parse(cru) as WheelPreset[]) : [];
      return Array.isArray(lista) ? lista.filter((p) => p && Array.isArray(p.slots)) : [];
    } catch {
      return [];
    }
  }

  savePresets(lista: WheelPreset[]): void {
    try {
      localStorage.setItem(PRESETS_KEY, JSON.stringify(lista));
    } catch {
      /* navegador sem armazenamento (aba privada): o preset vale so' nesta sessao */
    }
  }

  /** codigo de exportacao: prefixo da vocacao + base64 dos 36 pontos, como no client de PC */
  static exportCode(p: WheelPreset): string {
    const prefixo = EXPORT_PREFIX[p.vocation] ?? "K0";
    const corpo = btoa(JSON.stringify(p.slots));
    return prefixo + corpo;
  }

  /** le um codigo de exportacao; devolve null quando nao da' para aproveitar */
  static importCode(codigo: string): number[] | null {
    const limpo = codigo.trim();
    if (limpo.length < 3) return null;
    try {
      const corpo = /^[KPSDM]0/.test(limpo) ? limpo.slice(2) : limpo;
      const lista = JSON.parse(atob(corpo)) as unknown;
      if (!Array.isArray(lista) || lista.length !== WHEEL_SLOTS) return null;
      return lista.map((v) => Math.max(0, Math.floor(Number(v) || 0)));
    } catch {
      return null;
    }
  }
}

// ===================================================================== tabela gerada

/**
 * Tabela da roda, GERADA de `client/mods/game_wheel/` por
 * `python tools/webclient/gen_wheel_data.py` e servida em `public/data/wheel.json`.
 * A janela busca na primeira abertura (13 KB) e guarda.
 */
export interface WheelSlotDef {
  slot: number;
  /** 1 = anel interno, 5 = borda */
  ring: number;
  radius: number;
  inner: number;
  slice: number;
  totalSlice: number;
  /** largura da fatia em graus */
  angle: number;
  quadrant: "top_left" | "top_right" | "bottom_left" | "bottom_right";
  domain: number;
  maxPoints: number;
  dedication: string;
  conviction: string;
  /** qual dos 3 vessels do dominio este slot e' (0,1,2); null quando nao e' vessel */
  modType: number | null;
  /** slots que ESTE destrava (centro -> borda) */
  connections: number[];
  /** slots que destravam este */
  connecteds: number[];
}

export interface WheelPerk { name: string; desc?: string; lines?: string[] }

export interface WheelTable {
  slots: WheelSlotDef[];
  consts: {
    skill: number; lifeleech: number; manaleech: number; mitigation: number;
    health: number[]; mana: number[]; capacity: number[];
  };
  perks: Record<string, WheelPerk[]>;
  revelation: { stages: number[]; bonus: number[] };
  vessels: Record<string, number[]>;
  costs: {
    reveal: number[]; switch: number[];
    enhanceBasic: Array<[number, number]>; enhanceSupreme: Array<[number, number]>;
    gradeScale: number[];
  };
  /** modificador basico por id: o texto com %s e o valor base do grade I */
  basicMods: Record<string, { text: string; base: number }>;
  /** modificador supremo por vocacao (1..5) e por id */
  supremeMods: Record<string, Record<string, { text: string; desc: string; base: number; type: string }>>;
  /**
   * O que a gema mostra (RegularGemDescription). O texto tem buracos `@` e `#` que o
   * client de PC troca pelos valores (`v1`/`v2`) ja' com o grade aplicado.
   */
  gemMods: Record<string, { text: string; v1: number; v2: number }>;
  /**
   * Recorte do icone de cada fatia, por vocacao (1..5) e por slot: `icon` na folha
   * `icons-skillwheel-mediumperks` (30x30) e `mini` na `icons-skillwheel-smallperks`
   * (16x16). E' o desenho que o client de PC poe dentro da fatia.
   */
  icons: Record<string, Array<{ icon: number[]; mini: number[] }>>;
  maxRevealedGems: number;
}

/** um slot esta' CHEIO (e' o que destrava o vizinho e liga a conviccao) */
export function isFull(def: WheelSlotDef, pontos: number[]): boolean {
  return (pontos[def.slot - 1] ?? 0) >= def.maxPoints;
}

/**
 * O slot tem caminho ate' uma das quatro raizes (15, 16, 21, 22) passando so' por
 * slots CHEIOS? E' a busca em largura do `canReachRootNodeFromNode` do client de PC —
 * `ignorando` deixa simular a remocao de um slot antes de fazer.
 */
export function reachesRoot(tabela: WheelTable, slot: number, pontos: number[], ignorando = 0): boolean {
  const raizes = new Set([15, 16, 21, 22]);
  const visto = new Set<number>([slot, ignorando]);
  const fila = [slot];
  while (fila.length) {
    const atual = fila.shift()!;
    if (raizes.has(atual)) return true;
    const def = tabela.slots[atual - 1];
    if (!def) continue;
    for (const vizinho of def.connecteds) {
      if (visto.has(vizinho)) continue;
      const vd = tabela.slots[vizinho - 1];
      if (!vd || !isFull(vd, pontos)) continue;
      visto.add(vizinho);
      fila.push(vizinho);
    }
  }
  return false;
}

/**
 * Da' para por ponto neste slot? As raizes (teto 50) estao sempre livres; o resto exige
 * ao menos um vizinho de dentro CHEIO. E' a regra do `canAddPoints` do client de PC —
 * e tambem a que o servidor aplica no save (ele reordena e tenta ate' 5 vezes).
 */
export function canAddPoints(tabela: WheelTable, slot: number, pontos: number[], livres: number): boolean {
  const def = tabela.slots[slot - 1];
  if (!def || livres <= 0) return false;
  if ((pontos[slot - 1] ?? 0) >= def.maxPoints) return false;
  if (def.connecteds.length === 0) return true; // raiz
  return def.connecteds.some((v) => {
    const vd = tabela.slots[v - 1];
    return !!vd && isFull(vd, pontos);
  });
}

/**
 * Da' para tirar ponto? So' perto do templo (changeState 1) e sem desligar da raiz
 * nenhum ramo que dependa deste slot. O anel 5 nunca segura ninguem.
 */
export function canRemovePoints(tabela: WheelTable, slot: number, pontos: number[], changeState: number): boolean {
  const def = tabela.slots[slot - 1];
  if (!def || (pontos[slot - 1] ?? 0) <= 0) return false;
  if (changeState !== ChangeState.Full) return false;
  if (def.ring === 5) return true;
  return def.connections.every((v) => {
    const vd = tabela.slots[v - 1];
    if (!vd || (pontos[v - 1] ?? 0) <= 0) return true; // vizinho apagado nao depende
    return reachesRoot(tabela, v, pontos, slot);
  });
}

/** pontos investidos em cada dominio (1..4) — e' o que move os aneis de revelation */
export function domainPoints(tabela: WheelTable, pontos: number[]): Record<number, number> {
  const soma: Record<number, number> = { 1: 0, 2: 0, 3: 0, 4: 0 };
  for (const def of tabela.slots) soma[def.domain] = (soma[def.domain] ?? 0) + (pontos[def.slot - 1] ?? 0);
  return soma;
}

/** estagio de revelation do dominio: 0 = travado, 1..3 */
export function revelationStage(tabela: WheelTable, pontosDoDominio: number): number {
  const [a, b, c] = tabela.revelation.stages as [number, number, number];
  if (pontosDoDominio >= c) return 3;
  if (pontosDoDominio >= b) return 2;
  if (pontosDoDominio >= a) return 1;
  return 0;
}

/** quantos dos 3 vessels do dominio estao CHEIOS — e' o Vessel Resonance (0..3) */
export function vesselResonance(tabela: WheelTable, domain: number, pontos: number[]): number {
  const lista = tabela.vessels[String(domain)] ?? [];
  return lista.filter((s) => { const d = tabela.slots[s - 1]; return !!d && isFull(d, pontos); }).length;
}

/** nome do Vessel Resonance, como o client de PC mostra */
export const VR_NAME = ["Sealed Vessel (VR 0)", "Dormant Vessel (VR I)", "Awakened Vessel (VR II)", "Radiant Vessel (VR III)"];

/**
 * Texto da dedicacao do slot (o que os pontos ja' investidos rendem). As formulas sao
 * as do `getDedicationBonus`: vida/mana/capacidade valem por vocacao e a mitigacao e'
 * uma porcentagem multiplicativa.
 */
export function dedicationText(tabela: WheelTable, def: WheelSlotDef, pontos: number, vocacao: number): string {
  const v = Math.max(0, Math.min(4, vocacao - 1));
  const c = tabela.consts;
  switch (def.dedication) {
    case "health": return `+${pontos * (c.health[v] ?? 0)} de vida`;
    case "mana": return `+${pontos * (c.mana[v] ?? 0)} de mana`;
    case "capacity": return `+${pontos * (c.capacity[v] ?? 0)} de capacidade`;
    case "mitigation": return `${(pontos * c.mitigation).toFixed(2)}% de mitigacao`;
    case "lifemana": return `+${pontos * (c.health[v] ?? 0)} de vida e +${pontos * (c.mana[v] ?? 0)} de mana`;
    default: return "";
  }
}

/**
 * Texto da conviccao (o bonus que so' liga com o slot CHEIO). Perk de spell e especial
 * vem da tabela gerada; skill/leech/vessel sao formula.
 */
export function convictionText(tabela: WheelTable, def: WheelSlotDef, vocacao: number): { titulo: string; linhas: string[] } {
  const v = Math.max(0, Math.min(4, vocacao - 1));
  const c = tabela.consts;
  const SKILL = ["+1 de skill de arma (espada, machado e clava)", "+1 de distance", "+1 de magic level", "+1 de magic level", "+1 de fist fighting"];
  switch (def.conviction) {
    case "skill": return { titulo: "Skill", linhas: [SKILL[v] ?? "+1 de skill"] };
    case "lifeleech": return { titulo: "Life Leech", linhas: [`+${c.lifeleech.toFixed(2)}% de roubo de vida`] };
    case "manaleech": return { titulo: "Mana Leech", linhas: [`+${c.manaleech.toFixed(2)}% de roubo de mana`] };
    case "vessel": return { titulo: "Vessel Resonance", linhas: [`Libera um vessel do dominio ${def.domain}`] };
    default: {
      const perk = tabela.perks[def.conviction]?.[v];
      if (!perk) return { titulo: def.conviction, linhas: [] };
      return { titulo: perk.name, linhas: perk.desc ? perk.desc.split("\n") : (perk.lines ?? []) };
    }
  }
}
