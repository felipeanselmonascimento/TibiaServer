/**
 * Hunting Session / Loot / Supply Analyser — o mesmo trio do client de PC (mods/game_analyser),
 * alimentado pelos MESMOS pacotes do Canary, nada de ler chat ou diff de inventario:
 *   0xCF loot tracker    (item + quantidade + nome; a cada saque)
 *   0xCE supply tracker  (id do item; UM pacote por unidade consumida: pocao, runa, flecha)
 *   0xCC impact tracker  (0 = cura, 1 = dano causado + elemento)
 *   0xD1 kill tracker    (nome + outfit + itens do corpo; a cada monstro morto)
 *   0xA0 stats           (experiencia: o ganho e' a diferenca entre leituras; o servidor nao
 *                         separa "raw" — no PC os dois numeros saem iguais)
 * O valor de cada item e' consultado NA HORA de mostrar (`unitValue`), porque a media de
 * market (opcode 112) chega em pedacos depois do login e o PC tambem reprecifica.
 */
export interface LootEntry { id: number; name: string; count: number }
export interface SupplyEntry { id: number; count: number }
export interface KillEntry { name: string; lookType: number; count: number }

/** menos que isso de sessao e a taxa "por hora" ainda nao vale nada: mostra "—" */
export const RATE_MIN_MS = 60_000;
/** piso do tempo usado nas taxas: 5 min, para o primeiro loot nao virar "1,2M por hora" */
export const RATE_FLOOR_MS = 300_000;

export class HuntAnalyser {
  startedAt = 0;
  private running = false;
  private lastExp: bigint | null = null;
  xpGain = 0;
  damage = 0;
  healing = 0;
  readonly loot = new Map<number, LootEntry>();
  readonly supplies = new Map<number, SupplyEntry>();
  readonly kills = new Map<string, KillEntry>();

  /** nova sessao (login e "Nova sessao"): zera tudo e mantem a experiencia atual como base */
  start(now: number): void {
    this.startedAt = now;
    this.running = true;
    this.xpGain = 0;
    this.damage = 0;
    this.healing = 0;
    this.loot.clear();
    this.supplies.clear();
    this.kills.clear();
  }

  get active(): boolean { return this.running; }
  elapsedMs(now: number): number { return this.active ? Math.max(0, now - this.startedAt) : 0; }

  /** leitura de experiencia do 0xA0: so' a diferenca positiva conta (morte/perda nao desconta) */
  onExperience(exp: bigint): void {
    if (this.lastExp !== null && exp > this.lastExp) this.xpGain += Number(exp - this.lastExp);
    this.lastExp = exp;
  }

  addLoot(id: number, name: string, count: number): void {
    const e = this.loot.get(id);
    if (e) { e.count += count; if (name) e.name = name; } else this.loot.set(id, { id, name, count });
  }

  addSupply(id: number): void {
    const e = this.supplies.get(id);
    if (e) e.count += 1; else this.supplies.set(id, { id, count: 1 });
  }

  /** 0xCC: tipo 0 = cura, 1 = dano causado (2 = recebido, vai no 0xCD/input, fora daqui) */
  addImpact(type: number, amount: number): void {
    if (type === 0) this.healing += amount;
    else if (type === 1) this.damage += amount;
  }

  addKill(name: string, lookType: number): void {
    const e = this.kills.get(name);
    if (e) e.count += 1; else this.kills.set(name, { name, lookType, count: 1 });
  }

  get killCount(): number { let n = 0; for (const k of this.kills.values()) n += k.count; return n; }

  lootValue(unitValue: (id: number) => number): number {
    let v = 0; for (const e of this.loot.values()) v += unitValue(e.id) * e.count; return v;
  }
  suppliesValue(unitValue: (id: number) => number): number {
    let v = 0; for (const e of this.supplies.values()) v += unitValue(e.id) * e.count; return v;
  }
  balance(unitValue: (id: number) => number): number { return this.lootValue(unitValue) - this.suppliesValue(unitValue); }

  /** taxa por hora: null no 1o minuto; depois total / horas, com o tempo aparado em 5 min por baixo */
  perHour(total: number, now: number): number | null {
    const ms = this.elapsedMs(now);
    if (!this.active || ms < RATE_MIN_MS) return null;
    return Math.floor(total * 3_600_000 / Math.max(ms, RATE_FLOOR_MS));
  }

  /** itens ordenados por valor total (os mais valiosos primeiro), como a grade do PC */
  sortedLoot(unitValue: (id: number) => number): Array<LootEntry & { value: number }> {
    return [...this.loot.values()].map((e) => ({ ...e, value: unitValue(e.id) * e.count })).sort((a, b) => b.value - a.value);
  }
  sortedSupplies(unitValue: (id: number) => number): Array<SupplyEntry & { value: number }> {
    return [...this.supplies.values()].map((e) => ({ ...e, value: unitValue(e.id) * e.count })).sort((a, b) => b.value - a.value);
  }
  sortedKills(): KillEntry[] { return [...this.kills.values()].sort((a, b) => b.count - a.count); }
}

/** "Store Boost" do painel de skills do PC: hh:mm do que resta (formatTimeBySeconds) */
export function hoursMinutes(seconds: number): string {
  const s = Math.max(0, Math.floor(seconds));
  return `${String(Math.floor(s / 3600)).padStart(2, "0")}:${String(Math.floor((s % 3600) / 60)).padStart(2, "0")}`;
}

/** segundos que restam do xp boost agora: o 0xA0 so' vem de vez em quando, o relogio local desconta */
export function xpBoostLeft(stats: { xpBoostTime: number; xpBoostAt: number }, now: number): number {
  if (stats.xpBoostTime <= 0) return 0;
  return Math.max(0, stats.xpBoostTime - Math.floor((now - stats.xpBoostAt) / 1000));
}

/** "01:23h" como o Session: do PC */
export function sessionClock(ms: number): string {
  const s = Math.floor(ms / 1000);
  return `${String(Math.floor(s / 3600)).padStart(2, "0")}:${String(Math.floor((s % 3600) / 60)).padStart(2, "0")}h`;
}
