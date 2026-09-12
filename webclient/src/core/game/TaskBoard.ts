import type { Outfit } from "./Outfit";
import { EMPTY_OUTFIT } from "./Outfit";

/**
 * Task Board (Bounty Tasks, Weekly Tasks, Hunting Task Shop) — port do sistema que
 * roda no client de PC (`client/mods/game_taskboard/`) contra o MESMO servidor
 * (`server/data/scripts/creaturescripts/custom/taskboard.lua`, opcode estendido 115).
 *
 * O protocolo e' texto com `|`:
 *
 * - servidor -> client: `json|<snapshot inteiro>`, `pool|<Nome:look:h.b.l.f,...>` (o
 *   bestiario inteiro, fora do JSON porque nao cabe no pacote) e
 *   `prog|<kills da bounty>|<indice:kills,...>` (avanco de kill sem snapshot novo).
 * - client -> servidor: `get`, `bounty_select|i`, `bounty_claim`, `bounty_reroll`,
 *   `bounty_diff|d`, `daily`, `talisman|trilha`, `pref|lista|slot|nome`,
 *   `prefclear|lista|slot`, `prefunlock|x`, `weekly_choice|d`, `deliver|i`,
 *   `weekly_unlock|kill|delivery`, `buy|id`.
 *
 * TODA acao responde com um snapshot novo: a janela nunca adivinha o resultado, so'
 * manda o comando e redesenha com o que voltar (foi assim que o client de PC evitou
 * a UI mentindo sobre saldo quando o servidor recusava).
 */

/** dificuldade das tasks (a mesma chave que o servidor usa) */
export type Difficulty = "beginner" | "adept" | "expert" | "master";
export const DIFFICULTIES: Difficulty[] = ["beginner", "adept", "expert", "master"];
export const DIFFICULTY_NAME: Record<Difficulty, string> = {
  beginner: "Beginner", adept: "Adept", expert: "Expert", master: "Master",
};
/** o que cada dificuldade inclui — texto do client de PC (o nivel vem do servidor) */
export const DIFFICULTY_INFO: Record<Difficulty, string> = {
  beginner: "Tarefas Beginner incluem criaturas faceis.",
  adept: "Tarefas Adept incluem criaturas faceis e medias.",
  expert: "Tarefas Expert incluem criaturas medias e dificeis.",
  master: "Tarefas Master incluem criaturas dificeis e desafiadoras.",
};

/**
 * Texto de ajuda da aba Bounty — o mesmo do "?" do client de PC, nas regras que o
 * servidor de fato aplica (custo do reroll, teto de tokens, chance de silver/gold).
 */
export const BOUNTY_INFO = [
  "Escolha uma das tres Bounty Tasks e complete para ganhar a recompensa.",
  "",
  "As tarefas sao agrupadas por dificuldade:",
  "- Beginner: criaturas faceis.",
  "- Adept: faceis e medias (requer level 30).",
  "- Expert: medias e dificeis (requer level 150).",
  "- Master: dificeis e desafiadoras (requer level 400).",
  "",
  "Trocar a dificuldade vale so' no proximo sorteio.",
  "Use a lista de preferencias para mudar quais criaturas podem sair.",
  "Sortear de novo custa 1 Reroll Token e abandona a task ativa. Um token e' de graca por dia,",
  "e voce guarda no maximo 10.",
  "",
  "Ha' chance de sair task Silver e Gold, que pagam mais.",
].join("\n");

/** ajuda do talisman (o bonus so' vale contra a criatura da task ativa) */
export const TALISMAN_INFO = [
  "As melhorias do Bounty Talisman sao permanentes e ficam no seu personagem.",
  "",
  "Os bonus valem ao lutar contra a criatura da sua Bounty Task ativa.",
].join("\n");

/** trilha do Bounty Talisman */
export type TalismanTrack = "damage" | "leech" | "loot" | "bestiary";
export const TALISMAN_TRACKS: TalismanTrack[] = ["damage", "leech", "loot", "bestiary"];
export const TALISMAN_NAME: Record<TalismanTrack, string> = {
  damage: "Dano contra criaturas", leech: "Roubo de vida",
  loot: "Mais loot", bestiary: "Chance de bestiario em dobro",
};

/** lista da preferencia: `preferred` rola 5x mais; `unwanted` nunca rola */
export type PrefList = "preferred" | "unwanted";

export interface BountyOffer {
  name: string;
  look: number;
  /** "h.b.l.f" — sem isso o monstro de template sai cinza */
  colors?: string;
  need: number;
  done: number;
  tier: "normal" | "silver" | "gold";
  xp: number;
  pts: number;
  tokens: number;
}

export interface WeeklyKill {
  /** "any" = qualquer criatura */
  name: string;
  look: number;
  colors?: string;
  need: number;
  done: number;
  claimed: boolean;
  xp: number;
  htp: number;
}

export interface WeeklyDelivery {
  /** id de cliente do item pedido */
  item: number;
  itemName: string;
  need: number;
  done: number;
  claimed: boolean;
  xp: number;
  htp: number;
  /** quantos o jogador esta' carregando agora (mochila + stash) */
  avail: number;
}

export interface ShopOffer {
  id: string;
  cat: "mount" | "outfit" | "decoration" | "boost";
  name: string;
  desc: string;
  price: number;
  itemId: number;
  /** segunda metade do movel (a Bone Bed sao dois itens) */
  itemId2: number;
  /** montaria: looktype da montaria sozinha */
  clientId: number;
  look: number;
  addon: number;
  bought: number;
  owned: boolean;
  repeatable: boolean;
  /** oferta de promotion points: quantos pontos ela da' */
  promo: number;
  /** motivo de estar trancada, vindo do servidor ("Requires the base outfit.") */
  locked: string | null;
}

export interface TaskBoardSnapshot {
  bal: { htp: number; bp: number; ss: number; rt: number };
  /** ja' pegou o token de reroll gratis de hoje */
  daily: boolean;
  diffs: Array<{ id: Difficulty; level: number; ok: boolean }>;
  bounty: {
    difficulty: Difficulty;
    /** em que dificuldade as 3 ofertas da vez foram roladas */
    rolledFor: Difficulty;
    /** 0 = nenhuma; 1..3 = indice da oferta ativa */
    active: number;
    offers: BountyOffer[];
  };
  prefs: {
    preferred: string[];
    unwanted: string[];
    /** quantas das 5 linhas ja' foram compradas */
    unlocked: number;
    costs: number[];
    clearCost: number;
  };
  talisman: Record<TalismanTrack, { lvl: number; pct: number; nextPct: number; cost: number }>;
  weekly: {
    days: number;
    choice: Difficulty;
    /** ha' escolha de dificuldade pendente (primeira vez ou semana virada) */
    choicePending: boolean;
    results?: { kills: number; deliveries: number; htp: number; ss: number; kt: number; dt: number };
    completed: number;
    killsDone: number;
    delivDone: number;
    mult: number;
    /** HTP-base somado das kill/delivery tasks fechadas (antes do multiplicador) */
    killPts: number;
    delivPts: number;
    pendingHtp: number;
    kills: WeeklyKill[];
    deliveries: WeeklyDelivery[];
    /** expansao de 6 para 9 tasks ja' comprada */
    killsExp: boolean;
    deliveryExp: boolean;
    expCost: number;
    thresholds: number[];
    factors: number[];
  };
  shop: ShopOffer[];
  /** promotion points ja' comprados (o teto e' 50) */
  promoTotal: number;
}

/** criatura do bestiario para a Preferred List (mensagem `pool|`) */
export interface PoolCreature { name: string; look: number; colors?: string }

export type TaskTab = "bounty" | "weekly" | "shop";

/** teto de niveis do talisman (no cap o servidor manda cost 0) */
export const TALISMAN_MAX_LEVEL = 96;
/** teto de tokens de reroll guardados (regra do servidor) */
export const MAX_REROLL_TOKENS = 10;
/** a barra de progresso semanal vai ate' 18 tasks, sempre (o client de PC fixa isso) */
export const WEEKLY_PROGRESS_MAX = 18;

/**
 * Estado do Task Board na sessao. Guarda o ultimo snapshot cru do servidor e o que
 * e' so' da tela (aba aberta, overlay da preferred list, filtro e selecao da lista).
 */
export class TaskBoardState {
  open = false;
  /** null ate' o primeiro `json|` chegar — a janela mostra "carregando" */
  snapshot: TaskBoardSnapshot | null = null;
  /** bestiario inteiro, so' usado pela Preferred List */
  pool: PoolCreature[] = [];
  tab: TaskTab = "bounty";
  /** overlay da Preferred List (e' client-side puro) */
  prefOpen = false;
  /** criatura marcada na lista da Preferred List, para o botao Assign */
  prefSelected = "";
  /** cresce a cada mensagem do servidor: e' o que faz o React repintar */
  version = 0;
  /** na proxima abertura, pular para a aba Weekly se houver escolha pendente */
  private jumpOnOpen = false;

  reset(): void {
    this.open = false;
    this.snapshot = null;
    this.pool = [];
    this.prefOpen = false;
    this.prefSelected = "";
    this.tab = "bounty";
    this.version++;
  }

  /** a janela vai abrir: o servidor manda `pool|` + `json|` em resposta ao `get` */
  requested(): void {
    this.open = true;
    this.jumpOnOpen = true;
    this.version++;
  }

  /**
   * Uma mensagem do opcode 115. Devolve true quando mexeu em algo (a sessao so'
   * avisa a UI nesse caso).
   */
  handle(buffer: string): boolean {
    const corte = buffer.indexOf("|");
    const kind = corte < 0 ? buffer : buffer.slice(0, corte);
    const payload = corte < 0 ? "" : buffer.slice(corte + 1);
    if (kind === "json") return this.onSnapshot(payload);
    if (kind === "pool") { this.pool = parsePool(payload); this.version++; return true; }
    if (kind === "prog") return this.onProgress(payload);
    return false;
  }

  private onSnapshot(payload: string): boolean {
    let decoded: TaskBoardSnapshot;
    try {
      decoded = JSON.parse(payload) as TaskBoardSnapshot;
    } catch {
      return false;
    }
    if (!decoded || typeof decoded !== "object") return false;
    this.snapshot = decoded;
    // com escolha pendente o board abre DIRETO na aba Weekly (e' o que o servidor
    // do RubinOT faz mandando a aba; aqui o pulo e' no 1o snapshot depois do show)
    if (this.jumpOnOpen) {
      this.jumpOnOpen = false;
      if (decoded.weekly?.choicePending) this.tab = "weekly";
    }
    this.version++;
    return true;
  }

  /**
   * `prog|<kills da bounty>|<indice:kills,...>`: o avanco de cada morte, sem o
   * snapshot inteiro. Sem isso o contador so' andaria ao reabrir a janela.
   */
  private onProgress(payload: string): boolean {
    const s = this.snapshot;
    if (!s) return false;
    const corte = payload.indexOf("|");
    if (corte < 0) return false;
    const bountyDone = Number(payload.slice(0, corte));
    const ativa = s.bounty?.offers?.[s.bounty.active - 1];
    if (ativa && Number.isFinite(bountyDone)) ativa.done = bountyDone;
    for (const par of payload.slice(corte + 1).split(",")) {
      const [idx, done] = par.split(":");
      const task = s.weekly?.kills?.[Number(idx) - 1];
      if (task && done !== undefined) task.done = Number(done);
    }
    this.version++;
    return true;
  }

  /** outfit da criatura do pool/oferta, com as cores do template ("h.b.l.f") */
  static outfitOf(look: number, colors?: string): Outfit {
    const [head, body, legs, feet] = (colors ?? "").split(".").map((n) => Number(n) || 0);
    return { ...EMPTY_OUTFIT, lookType: look, head: head ?? 0, body: body ?? 0, legs: legs ?? 0, feet: feet ?? 0 };
  }

  /** criatura do pool pelo nome (a Preferred List guarda nome, nao id) */
  poolCreature(name: string): PoolCreature | undefined {
    const alvo = name.toLowerCase();
    return this.pool.find((c) => c.name.toLowerCase() === alvo);
  }

  /** quantas tasks semanais de cada tipo ja' fecharam (o rodape de rewards usa) */
  get weeklyDone(): { kills: number; deliveries: number } {
    const w = this.snapshot?.weekly;
    if (!w) return { kills: 0, deliveries: 0 };
    return {
      kills: w.kills.filter((k) => k.claimed || k.done >= k.need).length,
      deliveries: w.deliveries.filter((d) => d.claimed || d.done >= d.need).length,
    };
  }
}

/** `Nome:look:h.b.l.f,...` — as cores sao opcionais (monstro sem template vem vazio) */
export function parsePool(payload: string): PoolCreature[] {
  const saida: PoolCreature[] = [];
  for (const entrada of payload.split(",")) {
    if (!entrada) continue;
    const partes = entrada.split(":");
    if (partes.length < 2) continue;
    const [name, look, colors] = partes;
    const tipo = Number(look);
    if (!name || !Number.isFinite(tipo)) continue;
    saida.push(colors ? { name, look: tipo, colors } : { name, look: tipo });
  }
  return saida;
}

/** milhar com separador, como o `comma()` do client de PC */
export function comma(v: number): string {
  return Math.round(v || 0).toLocaleString("pt-BR");
}

/** "shadow wolf" -> "Shadow Wolf" (o servidor manda o nome cru do monstro) */
export function titleCase(nome: string): string {
  return nome.replace(/\b\w/g, (c) => c.toUpperCase());
}
