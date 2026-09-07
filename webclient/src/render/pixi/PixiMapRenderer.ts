import { Application, Graphics } from "pixi.js";
import type { IMapRenderer } from "../IMapRenderer";

/**
 * Renderer do mapa em PixiJS (WebGL2). M1 desenha a grade 15x11 de tiles como
 * placeholder; os sprites de verdade entram quando o IAssetProvider e o parser
 * do mapa existirem. Toda a logica de "o que desenhar" vem de fora (core); aqui
 * so' se desenha.
 */
export class PixiMapRenderer implements IMapRenderer {
  private app: Application | null = null;
  static readonly TILE = 32;
  static readonly VISIBLE_W = 15;
  static readonly VISIBLE_H = 11;

  async mount(container: HTMLElement): Promise<void> {
    const app = new Application();
    await app.init({ background: "#000000", resizeTo: container, antialias: false, preference: "webgl" });
    container.appendChild(app.canvas);
    this.app = app;
    this.drawPlaceholderGrid();
  }

  resize(width: number, height: number): void {
    this.app?.renderer.resize(width, height);
  }

  destroy(): void {
    this.app?.destroy(true, { children: true });
    this.app = null;
  }

  private drawPlaceholderGrid(): void {
    if (!this.app) return;
    const g = new Graphics();
    const t = PixiMapRenderer.TILE;
    for (let y = 0; y < PixiMapRenderer.VISIBLE_H; y++) {
      for (let x = 0; x < PixiMapRenderer.VISIBLE_W; x++) {
        const shade = (x + y) % 2 === 0 ? 0x1c2431 : 0x232c3b;
        g.rect(x * t, y * t, t, t).fill(shade);
      }
    }
    // o jogador no centro
    const cx = Math.floor(PixiMapRenderer.VISIBLE_W / 2) * t;
    const cy = Math.floor(PixiMapRenderer.VISIBLE_H / 2) * t;
    g.rect(cx + 8, cy + 4, t - 16, t - 8).fill(0xf0c75e);
    this.app.stage.addChild(g);
  }
}
