/**
 * Weapon Proficiency (0xC4 janela, 0x5C experiencia, 0xB3 acoes do jogador).
 *
 * O servidor manda POUCO: id da arma, experiencia e quais perks estao escolhidos. A
 * arvore em si — quantos niveis a arma tem, quais perks cada nivel oferece e o que
 * cada um faz — mora no CLIENTE (no oficial e no de PC tambem). A nossa copia e'
 * GERADA por tools/gen_proficiency_data.py do appearances.dat (qual arvore a arma
 * usa) e do proficiencies.json do datapack (as arvores), e vem em
 * `public/data/proficiencies.json`, buscada so' quando a janela abre.
 */

/** um perk da tabela: `t` tipo, `v` valor, e os opcionais skill/spell/augment */
export interface Perk { t: number; v: number; s?: number; sp?: number; a?: number }
export interface ProficiencyTree { nome: string; niveis: Perk[][] }
export interface ProficiencyTable {
  /** id do item -> [arvore, coluna da tabela de experiencia] */
  itens: Record<string, [number, string]>;
  arvores: Record<string, ProficiencyTree>;
  /** experiencia acumulada para fechar cada nivel, por coluna */
  xp: Record<string, number[]>;
}

/**
 * Escolha do jogador numa celula da arvore.
 *
 * `level` e `index` sao os do FIO, contados do ZERO — e' o que o client de PC manda
 * (`var_43_1[iter_43_0 - 1] = iter_43_2 - 1` no onApplyChanges) e o que o servidor
 * usa para indexar a tabela (`profIt->second.level[level].perks`). Mandar 1-based
 * gravava a escolha na fileira seguinte, e o eco do servidor nunca casava com a
 * fileira clicada: a marca de "escolhido" sumia depois de salvar. A janela mostra
 * `level + 1`.
 */
export interface PerkChoice { level: number; index: number }

/**
 * Celula trocada pelo Modify (SU2026): a celula (level,index) desta arma passa a
 * mostrar o perk que mora em OUTRA arvore. Custa dust e o servidor sorteia; so' vem
 * para client marcado como OTC, que e' o nosso caso (login com OS 11).
 */
export interface PerkModification { level: number; index: number; srcTree: number; srcLevel: number; srcIndex: number }
/* (nivel e indice tambem contados do zero, como no PerkChoice) */

/** custos do servidor (weapon_proficiency.hpp): 1a celula 250 dust, 2a 1000 */
export const MODIFY_COST = [250, 1000];
/** regras do servidor: a 1a troca pede nivel 3; a 2a pede a arma "mastered" */
export const MODIFY_MIN_LEVEL = 3;

/** o que o servidor sabe de UMA arma */
export interface WeaponProficiencyState {
  weaponId: number;
  experience: number;
  perks: PerkChoice[];
  /** do 0x5C: ha' nivel novo esperando escolha */
  upgrade: boolean;
}

export const PerkType = {
  WeaponAttack: 0, ShieldDefense: 1, WeaponDefense: 2, SkillBonus: 3, MagicBonus: 4,
  SpellAugment: 5, BestiaryDamage: 6, PowerfulFoeDamage: 7, CriticalChance: 8,
  ElementalCriticalChance: 9, RuneCriticalChance: 10, MeleeCriticalChance: 11,
  CriticalDamage: 12, ElementalCriticalDamage: 13, RuneCriticalDamage: 14,
  MeleeCriticalDamage: 15, ManaLeech: 16, LifeLeech: 17, ManaOnHit: 18, LifeOnHit: 19,
  ManaOnKill: 20, LifeOnKill: 21, PerfectShot: 22, HitChance: 23, AttackRange: 24,
  MeleeSkillFlatDamage: 25, SpellSkillFlatDamage: 26, HealingSkillFlatDamage: 27,
  AlphaStrike: 28, OmegaStrike: 29, ArmorPenetration: 30, ElementalPierce: 31,
} as const;

/**
 * Skill do perk. O `SkillId` da tabela e' o do CLIENTE (SkillTypes do const.lua do
 * client de PC), NAO o skills_t do servidor — no servidor o 8 e' critical damage e
 * sairia "+4% do seu Critical" num perk de machado. Aqui 8 e' Sword e 10 e' Axe.
 */
const SKILLS: Record<number, string> = {
  1: "Magic Level", 6: "Shielding", 7: "Distance Fighting", 8: "Sword Fighting",
  9: "Club Fighting", 10: "Axe Fighting", 11: "Fist Fighting", 13: "Fishing",
};

/** augment do perk (AugmentType), como no const.lua do client de PC */
const AUGMENTS: Record<number, string> = {
  2: "+{v}% de dano base", 3: "+{v}% de cura", 5: "+{v} de alcance em cadeia",
  6: "{v}s de recarga", 14: "+{v}% de roubo de vida", 15: "+{v}% de roubo de mana",
  16: "+{v}% de dano critico", 17: "+{v}% de chance de critico",
};

const pct = (v: number) => `${+(v * 100).toFixed(2)}%`;
const inteiro = (v: number) => `${Math.round(v)}`;

/**
 * Texto do perk. As formulas sao as do const.lua do client de PC: valor fracionario
 * e' porcentagem (0.03 = 3%) e valor inteiro e' ponto direto (+1 de ataque).
 */
export function perkTexto(perk: Perk, nomeDaMagia?: (id: number) => string | undefined): string {
  const skill = perk.s !== undefined ? SKILLS[perk.s] ?? `skill ${perk.s}` : "";
  const magia = perk.sp !== undefined ? nomeDaMagia?.(perk.sp) ?? `magia #${perk.sp}` : "";
  switch (perk.t) {
    case PerkType.WeaponAttack: return `+${inteiro(perk.v)} de ataque`;
    case PerkType.ShieldDefense: return `+${inteiro(perk.v)} de defesa`;
    case PerkType.WeaponDefense: return `+${inteiro(perk.v)} de defesa da arma`;
    case PerkType.SkillBonus: return `+${inteiro(perk.v)} de ${skill}`;
    case PerkType.MagicBonus: return `+${inteiro(perk.v)} de Magic Level`;
    case PerkType.SpellAugment: {
      const molde = AUGMENTS[perk.a ?? 0];
      const valor = perk.a === 6 ? inteiro(perk.v) : pct(perk.v);
      return molde ? `${molde.replace("{v}", valor.replace("%", ""))} em ${magia}` : `bonus em ${magia}`;
    }
    case PerkType.BestiaryDamage: return `+${pct(perk.v)} de dano contra a criatura do bestiario`;
    case PerkType.PowerfulFoeDamage: return `+${pct(perk.v)} de dano contra bosses`;
    case PerkType.CriticalChance: return `+${pct(perk.v)} de chance de critico`;
    case PerkType.ElementalCriticalChance: return `+${pct(perk.v)} de chance de critico em magias e runas`;
    case PerkType.RuneCriticalChance: return `+${pct(perk.v)} de chance de critico em runas ofensivas`;
    case PerkType.MeleeCriticalChance: return `+${pct(perk.v)} de chance de critico no ataque normal`;
    case PerkType.CriticalDamage: return `+${pct(perk.v)} de dano critico`;
    case PerkType.ElementalCriticalDamage: return `+${pct(perk.v)} de dano critico em magias e runas`;
    case PerkType.RuneCriticalDamage: return `+${pct(perk.v)} de dano critico em runas ofensivas`;
    case PerkType.MeleeCriticalDamage: return `+${pct(perk.v)} de dano critico no ataque normal`;
    case PerkType.ManaLeech: return `+${pct(perk.v)} de roubo de mana`;
    case PerkType.LifeLeech: return `+${pct(perk.v)} de roubo de vida`;
    case PerkType.ManaOnHit: return `+${inteiro(perk.v)} de mana por golpe`;
    case PerkType.LifeOnHit: return `+${inteiro(perk.v)} de vida por golpe`;
    case PerkType.ManaOnKill: return `+${inteiro(perk.v)} de mana por morte`;
    case PerkType.LifeOnKill: return `+${inteiro(perk.v)} de vida por morte`;
    case PerkType.PerfectShot: return `+${inteiro(perk.v)} de dano no alcance certo`;
    case PerkType.HitChance: return `+${pct(perk.v)} de chance de acerto`;
    case PerkType.AttackRange: return `+${inteiro(perk.v)} de alcance`;
    case PerkType.MeleeSkillFlatDamage: return `+${pct(perk.v)} do seu ${skill} como dano no ataque normal`;
    case PerkType.SpellSkillFlatDamage: return `+${pct(perk.v)} do seu ${skill} como dano nas magias`;
    case PerkType.HealingSkillFlatDamage: return `+${pct(perk.v)} do seu ${skill} como cura nas magias`;
    case PerkType.AlphaStrike: return `+${pct(perk.v)} de dano em alvo acima de 95% de vida`;
    case PerkType.OmegaStrike: return `+${pct(perk.v)} de dano em alvo abaixo de 30% de vida`;
    case PerkType.ArmorPenetration: return `+${pct(perk.v)} de penetracao de armadura`;
    case PerkType.ElementalPierce: return `+${pct(perk.v)} de perfuracao elemental`;
    default: return `bonus #${perk.t} (${perk.v})`;
  }
}

/** Estado do Weapon Proficiency. Puro; o parser alimenta, a UI le. */
export class Proficiency {
  /** tabela de `public/data/proficiencies.json`, carregada na 1a abertura */
  table: ProficiencyTable | null = null;
  /** por id de arma */
  readonly weapons = new Map<number, WeaponProficiencyState>();
  /** celulas trocadas pelo Modify, por id de arma */
  readonly mods = new Map<number, PerkModification[]>();
  open = false;
  /** arma escolhida na janela */
  selected = 0;
  version = 0;

  setWindow(weaponId: number, experience: number, perks: PerkChoice[], mods: PerkModification[] = []): void {
    const atual = this.weapons.get(weaponId);
    this.weapons.set(weaponId, { weaponId, experience, perks, upgrade: atual?.upgrade ?? false });
    this.mods.set(weaponId, mods);
    if (!this.selected) this.selected = weaponId;
    this.version++;
  }

  setExperience(weaponId: number, experience: number, upgrade: boolean): void {
    if (!weaponId) return;
    const atual = this.weapons.get(weaponId);
    this.weapons.set(weaponId, { weaponId, experience, perks: atual?.perks ?? [], upgrade });
    // o 0x5C chega antes do 0xC4 quando o jogador so' equipou a arma: sem isto a
    // janela abria sem nenhuma arma escolhida
    if (!this.selected) this.selected = weaponId;
    this.version++;
  }

  modOf(weaponId: number, level: number, index: number): PerkModification | undefined {
    return this.mods.get(weaponId)?.find((m) => m.level === level && m.index === index);
  }

  /**
   * O perk que a celula MOSTRA: o da propria arvore, ou o da arvore de origem quando
   * a celula foi trocada pelo Modify.
   */
  perkAt(weaponId: number, level: number, index: number): Perk | undefined {
    const mod = this.modOf(weaponId, level, index);
    if (mod) return this.table?.arvores[String(mod.srcTree)]?.niveis[mod.srcLevel]?.[mod.srcIndex];
    return this.tree(weaponId)?.niveis[level]?.[index];
  }

  tree(weaponId: number): ProficiencyTree | undefined {
    const par = this.table?.itens[String(weaponId)];
    return par ? this.table?.arvores[String(par[0])] : undefined;
  }

  /** limiares de experiencia da arma (a coluna sai do proprio item) */
  private limiares(weaponId: number): number[] {
    const par = this.table?.itens[String(weaponId)];
    return (par && this.table?.xp[par[1]]) || [];
  }

  /** nivel = quantos limiares a experiencia ja' passou, preso ao tamanho da arvore */
  level(weaponId: number): number {
    const st = this.weapons.get(weaponId);
    if (!st) return 0;
    const niveis = this.tree(weaponId)?.niveis.length ?? 0;
    let n = 0;
    for (const limite of this.limiares(weaponId)) if (st.experience >= limite) n++;
    return Math.min(n, niveis);
  }

  /** [experiencia dentro do nivel, quanto falta para o proximo]; null = no teto */
  progress(weaponId: number): { atual: number; alvo: number } | null {
    const st = this.weapons.get(weaponId);
    if (!st) return null;
    const limites = this.limiares(weaponId);
    const nivel = this.level(weaponId);
    const teto = Math.min(this.tree(weaponId)?.niveis.length ?? 0, limites.length);
    if (nivel >= teto) return null;
    const base = nivel > 0 ? limites[nivel - 1] ?? 0 : 0;
    const alvo = limites[nivel] ?? 0;
    return { atual: st.experience - base, alvo: alvo - base };
  }

  reset(): void {
    this.weapons.clear();
    this.mods.clear();
    this.open = false;
    this.selected = 0;
    this.version++;
  }
}
