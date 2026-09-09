import type { Outfit } from "@/core/game/Outfit";
import { OUTFIT_PREVIEW_SIZE, type OutfitPainter, type OutfitPose } from "./OutfitPainter";

interface Job {
  ctx: CanvasRenderingContext2D;
  outfit: Outfit;
  pose: OutfitPose;
  centered: boolean;
  size: number;
  feito?: (() => void) | undefined;
  cancelado?: boolean | undefined;
  timer?: ReturnType<typeof setTimeout> | undefined;
}

/** quantos bonecos podem estar carregando folha ao mesmo tempo */
const VAGAS = 3;
/** desiste de um boneco depois disso (valvula: sprite quebrado nao segura a fila) */
const PACIENCIA_MS = 15_000;

/**
 * Fila de miniaturas de outfit: poucos bonecos por vez no painter compartilhado.
 *
 * Por que uma fila. O cache de folhas do painter e' um LRU pequeno (cada PNG de 384x384
 * decodificado e' meio mega) e cada outfit com os 2 addons pede umas SEIS folhas — base e
 * mascara de cor de cada camada. Uma vitrine de 80 ofertas pintando todas ao mesmo tempo
 * pede centenas de folhas de uma vez: o LRU passa a jogar fora o que a proxima oferta
 * ainda vai precisar, ninguem termina e os cards ficam em branco para sempre.
 *
 * Com poucas vagas, no maximo ~18 folhas disputam o cache, todo card termina, e — como o
 * canvas guarda os pixels — cada um pinta uma vez so' na vida da janela.
 */
export class PreviewQueue {
  private readonly fila: Job[] = [];
  private readonly ativos = new Set<Job>();
  private off: (() => void) | null = null;
  private girando = false;
  /** quantos jobs a fila ja' fechou (o aquecimento usa para saber quando revelar) */
  concluidos = 0;

  constructor(private readonly painter: OutfitPainter, private readonly vagas = VAGAS, private readonly pacienciaMs = PACIENCIA_MS) {}

  /** entra na fila. Devolve o cancelamento (o card saiu da tela antes da vez dele) */
  pinta(ctx: CanvasRenderingContext2D, outfit: Outfit, pose: OutfitPose, centered = true, size = OUTFIT_PREVIEW_SIZE, feito?: () => void): () => void {
    const job: Job = { ctx, outfit, pose, centered, size, feito };
    this.fila.push(job);
    this.gira();
    return () => {
      job.cancelado = true;
      const i = this.fila.indexOf(job);
      if (i >= 0) this.fila.splice(i, 1);
      if (this.ativos.has(job)) this.solta(job, false);
    };
  }

  /** derruba a fila inteira (a janela fechou) */
  limpa(): void {
    this.fila.length = 0;
    for (const job of [...this.ativos]) this.solta(job, false);
  }

  private gira(): void {
    if (this.girando) return;
    this.girando = true;
    while (this.ativos.size < this.vagas) {
      let job = this.fila.shift();
      while (job?.cancelado) job = this.fila.shift();
      if (!job) break;
      const dele = job;
      this.ativos.add(dele);
      if (this.tenta(dele)) continue; // as folhas ja' estavam vivas: pintou de primeira
      dele.timer = setTimeout(() => {
        console.warn(`[preview] outfit ${dele.outfit.lookType} nao terminou de pintar em ${this.pacienciaMs} ms`);
        this.solta(dele, true);
      }, this.pacienciaMs);
    }
    this.girando = false;
    this.escuta();
  }

  /** um unico ouvinte de "folha nova" para todos os jobs ativos */
  private escuta(): void {
    const precisa = this.ativos.size > 0;
    if (precisa && !this.off) this.off = this.painter.onLoad(() => { for (const job of [...this.ativos]) this.tenta(job); });
    else if (!precisa && this.off) { this.off(); this.off = null; }
  }

  /** pinta o job; true = terminou */
  private tenta(job: Job): boolean {
    if (job.cancelado) return true;
    if (!this.painter.paint(job.ctx, job.outfit, job.pose, Date.now(), job.centered, job.size)) return false;
    this.solta(job, true);
    return true;
  }

  private solta(job: Job, conta: boolean): void {
    if (job.timer) { clearTimeout(job.timer); job.timer = undefined; }
    if (!this.ativos.delete(job)) return;
    if (conta) { this.concluidos++; job.feito?.(); }
    this.gira();
    this.escuta();
  }
}
