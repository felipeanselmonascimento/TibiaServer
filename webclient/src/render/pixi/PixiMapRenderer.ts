import { Application, Assets, Container, Graphics, Rectangle, Sprite, Text, TextStyle, Texture, ImageSource } from "pixi.js";
import type { IMapRenderer, MapScene, RendererStats } from "../IMapRenderer";
import { SheetTextureCache } from "./SheetTextureCache";
import { auraArt, auraPhase, auraPlan } from "../auras";
import { OutfitColorizer } from "./OutfitColorizer";
import { ThingCategory, FrameGroupType, type ThingType, type FrameGroup } from "@/core/assets/ThingTypes";
import { Direction, positionEquals, positionKey, type Position } from "@/core/game/Position";
import { MAP_AWARE_UNDERGROUND_RANGE, MAP_MAX_Z, MAP_SEA_FLOOR, MAP_UNDERGROUND_FLOOR } from "@/core/game/GameMap";
import type { Tile } from "@/core/game/Tile";
import { Creature, Item, StackPriority, type Effect, type Missile, type Thing } from "@/core/game/Thing";
import { ambientDarkness } from "../light";

const TILE = 32;
const MAX_ELEVATION = 24;
const ANIMATED_TEXT_DURATION = 1000;
/** duracao de cada quadro do crosshair (o APNG do .exe e' 110 ms x 8) */
const CROSSHAIR_FRAME_MS = 110;
const VISIBLE_H = 11;

/**
 * Renderer do mapa em PixiJS. Le o modelo (GameMap) a cada frame e redesenha a
 * viewport: andares do mais fundo ao mais alto, tiles em ordem de leitura, e
 * dentro do tile a ordem do Tile::draw do OTClient (chao/bordas/bottom, itens
 * comuns, criaturas, efeitos, top). "O que desenhar" vem do core; aqui so' se desenha.
 */
export class PixiMapRenderer implements IMapRenderer {
  private app: Application | null = null;
  private scene: MapScene | null = null;
  private sheets: SheetTextureCache | null = null;
  private colorizer: OutfitColorizer | null = null;
  private readonly world = new Container();
  private readonly overlay = new Container();
  private readonly marks = new Graphics();
  private readonly spritePool: Sprite[] = [];
  private spritesUsed = 0;
  /** frames desenhados de verdade (com mapa) desde o setScene */
  private frames = 0;
  private lastDrawMs = 0;
  private resizeObserver: ResizeObserver | null = null;
  private readonly labels = new Map<number, { text: Text; bar: Graphics }>();
  private readonly nameStyle = new TextStyle({ fontFamily: "Verdana, sans-serif", fontSize: 11, fill: 0x00ff00, stroke: { color: 0x000000, width: 2 } });
  private readonly animTextStyle = new TextStyle({ fontFamily: "Verdana, sans-serif", fontSize: 11, fontWeight: "bold", fill: 0xffffff, stroke: { color: 0x000000, width: 2 } });
  private readonly animTextPool: Text[] = [];
  /** balao de fala (StaticText): texto de varias linhas, centrado sobre quem falou */
  private readonly talkStyle = new TextStyle({ fontFamily: "Verdana, sans-serif", fontSize: 11, fill: 0xefef00, stroke: { color: 0x000000, width: 2 }, align: "center", wordWrap: true, wordWrapWidth: 180, lineHeight: 12 });
  private readonly talkPool: Text[] = [];
  /** icones (skull/party/emblema/tipo) ao lado do nome: um pool de sprites na overlay */
  private readonly iconPool: Sprite[] = [];
  private iconsUsed = 0;
  private readonly iconTextures = new Map<string, Texture | null>();
  /** luz: canvas em 1/4 de resolucao escurecido pela luz do mundo e "furado" pelas fontes */
  /**
   * Criaturas andando "emprestadas" a outro tile neste frame. Como o OTClient
   * (Creature::updateWalkingTile), quem desenha a criatura e' o tile que contem o canto
   * inferior-direito do sprite dela — senao, ao andar para norte/oeste, o tile de origem
   * (desenhado DEPOIS do destino) cobria a parte do sprite que ainda estava sobre ele.
   * chave = positionKey do tile que desenha; ddx/ddy = tile da criatura menos esse tile.
   */
  private readonly borrowed = new Map<number, Array<{ c: Creature; ddx: number; ddy: number }>>();
  private readonly borrowedIds = new Set<number>();
  /** auras cujas folhas ja' foram pedidas (uma vez por aparencia) */
  private readonly auraWarm = new Set<number>();
  /** ultimo quadro pronto de cada aura, para nao piscar enquanto a folha carrega */
  private readonly auraLast = new Map<number, number>();
  private lightCanvas: HTMLCanvasElement | null = null;
  private lightSprite: Sprite | null = null;
  private lightSource: ImageSource | null = null;
  /** piso de luz ambiente escolhido pelo jogador (0 = como o Tibia, 1 = sempre claro) */
  private minAmbient = 0;
  /** estado do ultimo frame para o hit-test */
  private last = { scale: 1, originX: 0, originY: 0, cam: { x: 0, y: 0, z: 7 } as Position };
  /** crosshair do tile sob o mouse (o /images/game/crosshair/animation do .exe: APNG de 8 quadros, aqui uma tira 256x32) */
  private hover: { x: number; y: number } | null = null;
  private crosshairFrames: Texture[] = [];
  private crosshairSprite: Sprite | null = null;

  async mount(container: HTMLElement): Promise<void> {
    const app = new Application();
    await app.init({ background: "#000000", resizeTo: container, antialias: false, preference: "webgl", roundPixels: true });
    container.appendChild(app.canvas);
    this.lightCanvas = document.createElement("canvas");
    this.lightCanvas.width = 64; this.lightCanvas.height = 64;
    this.lightSource = new ImageSource({ resource: this.lightCanvas, scaleMode: "linear" });
    this.lightSprite = new Sprite(new Texture({ source: this.lightSource }));
    app.stage.addChild(this.world, this.marks, this.lightSprite, this.overlay);
    app.ticker.add(() => { const t = performance.now(); this.draw(); this.lastDrawMs = performance.now() - t; });
    // o resizeTo do Pixi so' ouve o resize da JANELA; a coluna do mapa muda de tamanho sozinha
    // (painel lateral, layout estreito) e o canvas ficava com a largura velha, cortado a direita
    this.resizeObserver = new ResizeObserver(() => { const r = container.getBoundingClientRect(); if (r.width > 0 && r.height > 0) app.renderer.resize(r.width, r.height); });
    this.resizeObserver.observe(container);
    this.app = app;
  }

  stats(): RendererStats { return { sheetsLoaded: this.sheets?.loaded ?? 0, spritesDrawn: this.spritesUsed, drawMs: this.lastDrawMs }; }
  isReady(): boolean { return this.frames >= 2 && !!this.sheets && this.sheets.pending === 0; }

  setMinAmbientLight(value: number): void { this.minAmbient = Math.min(1, Math.max(0, value)); }

  setScene(scene: MapScene | null): void {
    // os sprites do pool ainda apontam para texturas da cena velha: soltar ANTES de destruir
    // (senao o proximo frame explode no bind da textura morta — visto na reconexao)
    for (const s of this.spritePool) { s.texture = Texture.EMPTY; s.visible = false; }
    this.spritesUsed = 0;
    this.sheets?.destroy();
    this.colorizer?.destroy();
    this.scene = scene;
    this.frames = 0;
    this.sheets = scene ? new SheetTextureCache(scene.sheets, (f) => scene.sheetUrl(f)) : null;
    this.colorizer = this.sheets ? new OutfitColorizer(this.sheets) : null;
  }

  resize(width: number, height: number): void { this.app?.renderer.resize(width, height); }

  destroy(): void {
    this.resizeObserver?.disconnect();
    this.resizeObserver = null;
    this.setScene(null);
    this.app?.destroy(true, { children: true });
    this.app = null;
  }

  setHoverPoint(p: { x: number; y: number } | null): void { this.hover = p; }

  pickTile(x: number, y: number): Position | null {
    const { scale, originX, originY, cam } = this.last;
    if (!this.scene) return null;
    const tx = Math.floor((x / scale - originX) / TILE);
    const ty = Math.floor((y / scale - originY) / TILE);
    return { x: cam.x + tx, y: cam.y + ty, z: cam.z };
  }

  // ------------------------------------------------------------------ frame
  private draw(): void {
    const app = this.app;
    const scene = this.scene;
    if (!app || !scene || !this.sheets) return;
    const now = Date.now();
    const { map, player } = scene;
    const center = map.centralPosition;
    if (center.x === 0 && center.y === 0) return;
    this.frames++;

    this.beginSprites();
    map.expire(now, (e) => this.effectDuration(e), Infinity, ANIMATED_TEXT_DURATION); // missiles expiram no drawMissiles

    // escala (fracionaria): 11 tiles de altura como o client classico, a largura vai ate' o que a
    // tela pede — mas nunca alem do que o servidor manda (aware range centrado no jogador), senao
    // sobra faixa preta nos lados em tela larga/celular deitado (era floor + 15x11 fixos)
    // (-1 tile de folga: durante o passo a camera ja' esta' no destino e o deslocamento puxa
    // a borda de tras para dentro da tela — sem a folga aparecia uma coluna preta ao andar)
    const r = map.awareRange;
    const maxW = 2 * (Math.min(r.left, r.right) - 1) + 1;
    const maxH = 2 * (Math.min(r.top, r.bottom) - 1) + 1;
    const scale = Math.max(0.5, app.screen.height / (VISIBLE_H * TILE), app.screen.width / (maxW * TILE), app.screen.height / (maxH * TILE));
    this.world.scale.set(scale);
    this.overlay.scale.set(scale);
    this.marks.scale.set(scale);

    // o jogador (com o passo em curso) fica no centro da tela
    const playerOffset = this.walkOffset(player, now);
    const cam: Position = player.walk ? player.walk.to : player.visualPosition;
    const originX = Math.floor(app.screen.width / scale / 2) - TILE / 2 - playerOffset.x;
    const originY = Math.floor(app.screen.height / scale / 2) - TILE / 2 - playerOffset.y;
    this.last = { scale, originX, originY, cam };

    const firstFloor = this.firstVisibleFloor(scene, cam);
    const lastFloor = cam.z > MAP_SEA_FLOOR ? Math.min(cam.z + MAP_AWARE_UNDERGROUND_RANGE, MAP_MAX_Z) : MAP_SEA_FLOOR;
    const rangeX = Math.ceil(app.screen.width / scale / TILE / 2) + 2;
    const rangeY = Math.ceil(app.screen.height / scale / TILE / 2) + 2;

    const seenCreatures = new Set<number>();
    this.collectWalking(scene, now);
    let playerDrawn = false;
    for (let z = lastFloor; z >= firstFloor; z--) {
      // MapView::updateVisibleTiles: o tile do andar iz que cai na celula (ix,iy) da tela e'
      // camera.translated(ix,iy).coveredUp(camera.z - iz), e coveredUp e' (x+n, y+n, z-n) —
      // ou seja, o andar de cima e' desenhado deslocado para CIMA/ESQUERDA
      const shift = z - cam.z;
      for (let y = cam.y - rangeY; y <= cam.y + rangeY; y++) {
        for (let x = cam.x - rangeX; x <= cam.x + rangeX; x++) {
          const tile = map.getTile({ x, y, z });
          const dx = originX + (x - cam.x + shift) * TILE;
          const dy = originY + (y - cam.y + shift) * TILE;
          // so' o que o servidor descreve para este andar (senao sobra tile velho ao andar)
          if (tile && map.isAwareOfPosition(tile.position)) playerDrawn = this.drawTile(tile, dx, dy, now, seenCreatures) || playerDrawn;
          else if (this.borrowed.size) playerDrawn = this.drawBorrowed({ x, y, z }, dx, dy, 0, now, seenCreatures) || playerDrawn;
          // jogador num "tile virtual" (prewalk): desenha onde a previsao o poe
          if (!playerDrawn && z === cam.z && player.predictedPosition && !this.borrowedIds.has(player.id) && positionEquals(player.predictedPosition, { x, y, z })) {
            this.drawCreature(player, dx, dy, 0, now);
            seenCreatures.add(player.id);
            playerDrawn = true;
          }
        }
      }
    }
    this.drawMissiles(scene, cam, originX, originY, now);
    this.endSprites();
    this.drawLight(scene, cam, originX, originY, scale, now);
    this.drawMarks(scene, cam, originX, originY, now);
    this.drawCrosshair(cam, originX, originY, scale, now);
    this.iconsUsed = 0;
    this.drawLabels(scene, cam, originX, originY, now, seenCreatures);
    for (let i = this.iconsUsed; i < this.iconPool.length; i++) this.iconPool[i]!.visible = false;
    this.drawAnimatedTexts(scene, cam, originX, originY, now);
    this.drawStaticTexts(scene, cam, originX, originY);
  }

  // ------------------------------------------------------------------ luz
  /**
   * Luz simplificada: escurece a tela conforme a luz do mundo (0x82) e abre
   * circulos radiais nas fontes (criaturas e itens com luz). Feito num canvas
   * em 1/4 da resolucao e colado como sprite por cima do mapa (abaixo dos rotulos).
   */
  private drawLight(scene: MapScene, cam: Position, originX: number, originY: number, scale: number, _now: number): void {
    const app = this.app!;
    const canvas = this.lightCanvas;
    const sprite = this.lightSprite;
    if (!canvas || !sprite || !this.lightSource) return;
    const { map } = scene;
    const darkness = ambientDarkness(map.light.intensity, cam.z > MAP_SEA_FLOOR, this.minAmbient);
    if (darkness <= 0.02) { sprite.visible = false; return; }
    sprite.visible = true;
    const DIV = 4;
    const w = Math.max(1, Math.ceil(app.screen.width / DIV));
    const h = Math.max(1, Math.ceil(app.screen.height / DIV));
    if (canvas.width !== w || canvas.height !== h) {
      canvas.width = w; canvas.height = h;
      // a fonte precisa saber do tamanho novo e a textura ganha um frame novo
      this.lightSource.resize(w, h);
      sprite.texture = new Texture({ source: this.lightSource });
    }
    const ctx = canvas.getContext("2d")!;
    ctx.globalCompositeOperation = "source-over";
    ctx.clearRect(0, 0, w, h);
    ctx.fillStyle = `rgba(0,0,0,${darkness.toFixed(3)})`;
    ctx.fillRect(0, 0, w, h);
    ctx.globalCompositeOperation = "destination-out";
    const punch = (tileX: number, tileY: number, radiusTiles: number, strength: number) => {
      const cx = ((originX + (tileX - cam.x) * TILE + TILE / 2) * scale) / DIV;
      const cy = ((originY + (tileY - cam.y) * TILE + TILE / 2) * scale) / DIV;
      const r = ((radiusTiles + 0.5) * TILE * scale) / DIV;
      const g = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
      g.addColorStop(0, `rgba(0,0,0,${Math.min(1, strength)})`);
      g.addColorStop(1, "rgba(0,0,0,0)");
      ctx.fillStyle = g;
      ctx.fillRect(cx - r, cy - r, r * 2, r * 2);
    };
    const rangeX = Math.ceil(app.screen.width / scale / TILE / 2) + 8;
    const rangeY = Math.ceil(app.screen.height / scale / TILE / 2) + 8;
    for (const tile of map.tilesInRange(cam, rangeX, rangeY, cam.z)) {
      for (const t of tile.things) {
        if (t.isCreature) { if (t.light.intensity > 0) punch(tile.position.x, tile.position.y, t.light.intensity, 1); }
        else if (t.type.flags.li && t.type.flags.li[0] > 0) punch(tile.position.x, tile.position.y, t.type.flags.li[0], 1);
      }
    }
    // o proprio jogador sempre enxerga um pouco em volta
    const me = scene.player.visualPosition;
    punch(me.x, me.y, Math.max(2, scene.player.light.intensity), 0.9);
    this.lightSource.update();
    sprite.width = app.screen.width;
    sprite.height = app.screen.height;
  }

  // ------------------------------------------------------------------ crosshair (tile sob o mouse)
  /** o quadrado azul animado do .exe em cima do tile sob o cursor (MapView::drawForeground, m_crosshairTexture) */
  private drawCrosshair(cam: Position, originX: number, originY: number, scale: number, now: number): void {
    const h = this.hover;
    if (!h) { if (this.crosshairSprite) this.crosshairSprite.visible = false; return; }
    if (this.crosshairFrames.length === 0) {
      const tex = this.iconTexture(`${import.meta.env.BASE_URL}ui/crosshair.png`);
      if (!tex) return;
      const n = Math.max(1, Math.floor(tex.width / TILE));
      for (let i = 0; i < n; i++) this.crosshairFrames.push(new Texture({ source: tex.source, frame: new Rectangle(i * TILE, 0, TILE, TILE) }));
    }
    if (!this.crosshairSprite) { this.crosshairSprite = new Sprite(); this.overlay.addChildAt(this.crosshairSprite, 0); }
    const s = this.crosshairSprite;
    const tx = Math.floor((h.x / scale - originX) / TILE);
    const ty = Math.floor((h.y / scale - originY) / TILE);
    void cam;
    s.texture = this.crosshairFrames[Math.floor(now / CROSSHAIR_FRAME_MS) % this.crosshairFrames.length]!;
    s.x = originX + tx * TILE;
    s.y = originY + ty * TILE;
    s.visible = true;
  }

  // ------------------------------------------------------------------ icones de criatura
  private iconTexture(path: string): Texture | null {
    const cached = this.iconTextures.get(path);
    if (cached !== undefined) return cached;
    this.iconTextures.set(path, null);
    void Assets.load<Texture>(path).then((t) => { t.source.scaleMode = "nearest"; this.iconTextures.set(path, t); }).catch(() => {});
    return null;
  }

  private drawIcon(path: string, x: number, y: number): number {
    const tex = this.iconTexture(path);
    if (!tex) return 0;
    let s = this.iconPool[this.iconsUsed];
    if (!s) { s = new Sprite(); this.overlay.addChild(s); this.iconPool.push(s); }
    this.iconsUsed++;
    s.visible = true;
    s.texture = tex;
    s.x = Math.round(x);
    s.y = Math.round(y);
    return tex.width + 1;
  }

  /** Missile::draw: interpola from -> to em 150ms*sqrt(distancia); padrao = direcao */
  private drawMissiles(scene: MapScene, cam: Position, originX: number, originY: number, now: number): void {
    const list = scene.map.missiles;
    for (let i = list.length - 1; i >= 0; i--) {
      const m = list[i]!;
      const dx = m.to.x - m.from.x;
      const dy = m.to.y - m.from.y;
      const len = Math.sqrt(dx * dx + dy * dy);
      const duration = 150 * Math.sqrt(len);
      const t = duration > 0 ? (now - m.startedAt) / duration : 1;
      if (t >= 1 || m.from.z !== cam.z) { list.splice(i, 1); continue; }
      const g = m.type.groups[0];
      if (!g) continue;
      const [px, py] = missilePattern(m);
      const x = originX + (m.from.x - cam.x) * TILE + dx * TILE * t;
      const y = originY + (m.from.y - cam.y) * TILE + dy * TILE * t;
      this.blit(this.sheets!.get(m.type.spriteId(g, 0, px % g.patternWidth, py % g.patternHeight, 0, 0)), m.type, Math.round(x), Math.round(y));
    }
  }

  /** AnimatedText::drawText: sobe 48px em 1s e some no ultimo 1/6 */
  private drawAnimatedTexts(scene: MapScene, cam: Position, originX: number, originY: number, now: number): void {
    const list = scene.map.animatedTexts.filter((a) => a.position.z === cam.z);
    for (let i = 0; i < list.length; i++) {
      const a = list[i]!;
      let text = this.animTextPool[i];
      if (!text) { text = new Text({ text: "", style: this.animTextStyle.clone() }); text.resolution = 2; this.overlay.addChild(text); this.animTextPool.push(text); }
      const t = now - a.startedAt;
      if (text.text !== a.text) text.text = a.text;
      text.style.fill = color8bit(a.color);
      text.visible = true;
      // textos no mesmo tile empilham para nao se sobrepor
      let stack = 0;
      for (let j = 0; j < i; j++) if (positionEquals(list[j]!.position, a.position)) stack++;
      text.x = Math.round(originX + (a.position.x - cam.x) * TILE + 24 - text.width / 2);
      text.y = Math.round(originY + (a.position.y - cam.y) * TILE + 8 - 48 * t / ANIMATED_TEXT_DURATION - stack * 12);
      const t0 = ANIMATED_TEXT_DURATION / 1.2;
      text.alpha = t > t0 ? 1 - (t - t0) / (ANIMATED_TEXT_DURATION - t0) : 1;
    }
    for (let i = list.length; i < this.animTextPool.length; i++) this.animTextPool[i]!.visible = false;
  }

  /**
   * Balaos de fala (StaticText::drawText): centrados no tile de quem falou e
   * ancorados ACIMA dele, para nao cobrir o personagem. Balao do andar de baixo
   * ou de cima nao aparece.
   */
  private drawStaticTexts(scene: MapScene, cam: Position, originX: number, originY: number): void {
    const list = scene.map.staticTexts.filter((t) => t.position.z === cam.z);
    for (let i = 0; i < list.length; i++) {
      const balloon = list[i]!;
      let text = this.talkPool[i];
      if (!text) { text = new Text({ text: "", style: this.talkStyle.clone() }); text.resolution = 2; this.overlay.addChild(text); this.talkPool.push(text); }
      const composed = balloon.compose();
      if (text.text !== composed) text.text = composed;
      text.style.fill = balloon.color;
      text.visible = true;
      text.x = Math.round(originX + (balloon.position.x - cam.x) * TILE + TILE / 2 - text.width / 2);
      // 32 px acima do topo do tile: e' onde acaba o nome + a barra de vida de quem falou
      text.y = Math.round(originY + (balloon.position.y - cam.y) * TILE - text.height - 32);
    }
    for (let i = list.length; i < this.talkPool.length; i++) this.talkPool[i]!.visible = false;
  }

  /** devolve true se desenhou o jogador local neste tile */
  private drawTile(tile: Tile, dx: number, dy: number, now: number, seen: Set<number>): boolean {
    const player = this.scene!.player;
    let elevation = 0;
    let drewPlayer = false;
    const things = tile.things;
    // chao, bordas e bottom em ordem de pilha
    for (const thing of things) {
      if (thing.isCreature || thing.stackPriority > StackPriority.OnBottom) break;
      elevation = this.drawItem(thing, dx, dy, elevation, now);
    }
    // itens comuns: do fundo da pilha para o topo (o mais novo fica por cima)
    for (let i = things.length - 1; i >= 0; i--) {
      const thing = things[i]!;
      if (thing.isItem && thing.isCommon) elevation = this.drawItem(thing, dx, dy, elevation, now);
    }
    for (const thing of things) {
      if (!thing.isCreature) continue;
      // o jogador local em prewalk e' desenhado no tile previsto, nao no do servidor
      if (thing === player && player.predictedPosition && !positionEquals(player.predictedPosition, tile.position)) continue;
      if (this.borrowedIds.has(thing.id)) continue; // andando: outro tile desenha
      this.drawCreature(thing, dx, dy, elevation, now);
      seen.add(thing.id);
      if (thing === player) drewPlayer = true;
    }
    if (this.borrowed.size) drewPlayer = this.drawBorrowed(tile.position, dx, dy, elevation, now, seen) || drewPlayer;
    for (const effect of tile.effects) this.drawEffect(effect, dx, dy, now);
    for (const thing of things) {
      if (thing.isItem && thing.type.isOnTop) this.drawItem(thing, dx, dy, 0, now);
    }
    return drewPlayer;
  }

  private drawItem(item: Item, dx: number, dy: number, elevation: number, now: number): number {
    const type = item.type;
    const group = type.groups[0];
    if (!group) return elevation;
    const [px, py, pz] = itemPatterns(item, group);
    const phase = this.itemPhase(group, now);
    const spriteId = type.spriteId(group, 0, px, py, pz, phase);
    this.blit(this.sheets!.get(spriteId), type, dx - elevation, dy - elevation);
    if (type.hasElevation) elevation = Math.min(elevation + type.elevation, MAX_ELEVATION);
    return elevation;
  }

  private drawEffect(effect: Effect, dx: number, dy: number, now: number): void {
    const group = effect.type.groups[0];
    if (!group) return;
    const phase = Math.min(group.phases - 1, Math.floor((now - effect.startedAt) / this.phaseDuration(group, 0)));
    const spriteId = effect.type.spriteId(group, 0, 0, 0, 0, phase);
    this.blit(this.sheets!.get(spriteId), effect.type, dx, dy);
  }

  /** tile (relativo a onde a criatura e' desenhada) que contem o canto inferior-direito do sprite dela */
  private walkAnchor(c: Creature, now: number): { ax: number; ay: number } {
    const off = this.walkOffset(c, now);
    if (off.x === 0 && off.y === 0) return { ax: 0, ay: 0 };
    const type = c.outfit.lookType ? this.scene!.things.get(c.outfit.lookType, ThingCategory.Creature) : undefined;
    const dispX = type?.displacementX ?? 8;
    const dispY = type?.displacementY ?? 8;
    return { ax: Math.floor((TILE - 1 + off.x - dispX) / TILE), ay: Math.floor((TILE - 1 + off.y - dispY) / TILE) };
  }

  /** acha as criaturas andando cujo sprite ja' esta' (ou ainda esta') sobre outro tile */
  private collectWalking(scene: MapScene, now: number): void {
    this.borrowed.clear();
    this.borrowedIds.clear();
    const player = scene.player;
    for (const c of scene.map.allCreatures()) {
      if (!c.walk) continue;
      const { ax, ay } = this.walkAnchor(c, now);
      if (ax === 0 && ay === 0) continue;
      const at = c === player && player.predictedPosition ? player.predictedPosition : c.position;
      const key = positionKey({ x: at.x + ax, y: at.y + ay, z: at.z });
      let list = this.borrowed.get(key);
      if (!list) this.borrowed.set(key, list = []);
      list.push({ c, ddx: -ax, ddy: -ay });
      this.borrowedIds.add(c.id);
    }
  }

  /** desenha as criaturas emprestadas a este tile; true se uma delas e' o jogador local */
  private drawBorrowed(pos: Position, dx: number, dy: number, elevation: number, now: number, seen: Set<number>): boolean {
    const list = this.borrowed.get(positionKey(pos));
    if (!list) return false;
    let drewPlayer = false;
    for (const { c, ddx, ddy } of list) {
      this.drawCreature(c, dx + ddx * TILE, dy + ddy * TILE, elevation, now);
      seen.add(c.id);
      if (c === this.scene!.player) drewPlayer = true;
    }
    return drewPlayer;
  }

  private drawCreature(c: Creature, dx: number, dy: number, elevation: number, now: number): void {
    const scene = this.scene!;
    const off = this.walkOffset(c, now);
    let x = dx + off.x - elevation;
    let y = dy + off.y - elevation;
    if (c.outfit.lookType === 0) {
      if (c.outfit.lookTypeEx === 0) return; // invisivel
      const type = scene.things.get(c.outfit.lookTypeEx, ThingCategory.Item);
      if (!type) return;
      const g = type.groups[0]!;
      this.blit(this.sheets!.get(type.spriteId(g, 0, 0, 0, 0, this.itemPhase(g, now))), type, x, y);
      return;
    }
    const type = scene.things.get(c.outfit.lookType, ThingCategory.Creature);
    if (!type) return;
    const walking = c.walk !== null && now - c.walk.startedAt < c.walk.duration;
    const xPattern = directionPattern(c.direction);
    // a aura sai da posicao do TILE, sem o vaivem de displacement que a montaria faz
    const auraX = x;
    const auraY = y;
    const mountType = c.outfit.mount ? scene.things.get(c.outfit.mount, ThingCategory.Creature) : undefined;
    // montaria: desenha primeiro (sem o displacement do cavaleiro), depois o outfit na pose montada (z=1)
    let zPattern = 0;
    if (mountType) {
      const mg = walking ? mountType.group(FrameGroupType.Moving) : mountType.group(FrameGroupType.Idle);
      const mphase = this.creaturePhase(c, mg, walking, now);
      x -= mountType.displacementX;
      y -= mountType.displacementY;
      this.blit(this.sheets!.get(mountType.spriteId(mg, 0, xPattern % mg.patternWidth, 0, 0, mphase)), mountType, x + mountType.displacementX, y + mountType.displacementY);
      x += type.displacementX;
      y += type.displacementY;
      zPattern = 1;
    }
    const group = walking ? type.group(FrameGroupType.Moving) : type.group(FrameGroupType.Idle);
    const phase = this.creaturePhase(c, group, walking, now);
    const zp = zPattern % group.patternDepth;
    for (let yPattern = 0; yPattern < group.patternHeight; yPattern++) {
      if (yPattern > 0 && !(c.outfit.addons & (1 << (yPattern - 1)))) continue;
      const baseId = type.spriteId(group, 0, xPattern % group.patternWidth, yPattern, zp, phase);
      let tex: Texture | null = null;
      if (group.layers > 1) {
        const maskId = type.spriteId(group, 1, xPattern % group.patternWidth, yPattern, zp, phase);
        tex = this.colorizer!.get(baseId, maskId, c.outfit.head, c.outfit.body, c.outfit.legs, c.outfit.feet);
      }
      tex ??= this.sheets!.get(baseId);
      this.blit(tex, type, x, y);
    }
    if (c.outfit.aura > 0) this.drawAura(c.outfit.aura, xPattern, auraX, auraY, now);
  }

  /**
   * Aura da Customize Character, por cima do personagem (todas sao `onTop` no registro
   * do client). A arte e o deslocamento saem do render/auras.ts. O desenho sai do ATLAS
   * recortado da aura (um png com a animacao inteira); sem ele, do caminho de folha por
   * quadro, que e' capado para nao segurar 30-50 MB de bitmap.
   */
  private drawAura(aura: number, xPattern: number, dx: number, dy: number, now: number): void {
    const { thing, dx: ox, dy: oy } = auraArt(aura);
    const type = this.scene!.things.get(thing, ThingCategory.Creature);
    if (!type) return;
    const g = type.group(FrameGroupType.Idle);
    const plan = auraPlan(type, g, this.scene!.sheets, this.scene!.auras.get(thing));
    const phase = auraPhase(plan, now);
    const x = xPattern % g.patternWidth;
    if (plan.atlas) {
      // atlas recortado: UM png com a animacao inteira (ver tools/webclient/aura_atlas.py)
      const i = type.spriteIndex(g, 0, x, 0, 0, phase);
      const f = plan.atlas.frames[i];
      if (!f || f[2] === 0) return; // quadro vazio
      const tex = this.sheets!.rect(plan.atlas.file, `${thing}:${i}`, f[0], f[1], f[2], f[3]);
      // f[4]/f[5] recolocam o recorte no lugar dele dentro da celula original
      if (tex) this.blit(tex, type, dx - ox + f[4], dy - oy + f[5]);
      return;
    }
    // plano B (assets sem atlas): a animacao pula de folha a cada quadro, entao pede
    // todas de uma vez — uma por quadro chega sempre depois que o quadro ja' passou
    if (!this.auraWarm.has(thing)) { this.auraWarm.add(thing); this.sheets!.prefetch(plan.spriteIds); }
    const sid = type.spriteId(g, 0, x, 0, 0, phase);
    let tex = this.sheets!.get(sid);
    if (tex) this.auraLast.set(thing, sid);
    else {
      // folha ainda em voo: segura o ultimo quadro pronto em vez de sumir com a aura
      const last = this.auraLast.get(thing);
      tex = last !== undefined ? this.sheets!.get(last) : null;
    }
    this.blit(tex, type, dx - ox, dy - oy);
  }

  private creaturePhase(c: Creature, group: FrameGroup, walking: boolean, now: number): number {
    if (group.phases <= 1) return 0;
    if (walking && c.walk) {
      const footDelay = Math.max(20, Math.min(group.phases > 2 ? 80 : 205, Math.floor(c.walk.duration / group.phases)));
      return 1 + (Math.floor((now - c.walk.startedAt) / footDelay) % Math.max(1, group.phases - 1));
    }
    return this.itemPhase(group, now);
  }

  /** desenha um sprite ancorado no canto inferior-direito do tile, como o OTClient */
  private blit(tex: Texture | null, type: ThingType, dx: number, dy: number): void {
    if (!tex) return;
    const s = this.nextSprite();
    s.texture = tex;
    s.x = dx - type.displacementX - (type.width - 1) * TILE;
    s.y = dy - type.displacementY - (type.height - 1) * TILE;
  }

  // ------------------------------------------------------------------ marcas (alvo/seguir)
  private drawMarks(scene: MapScene, cam: Position, originX: number, originY: number, now: number): void {
    const { map, player } = scene;
    this.marks.clear();
    const mark = (id: number, color: number) => {
      const c = map.getCreatureById(id);
      if (!c || c.position.z !== cam.z) return;
      const off = this.walkOffset(c, now);
      const x = originX + (c.position.x - cam.x) * TILE + off.x;
      const y = originY + (c.position.y - cam.y) * TILE + off.y;
      this.marks.rect(x + 1, y + 1, TILE - 2, TILE - 2).stroke({ color, width: 2 });
    };
    if (player.attackingId) mark(player.attackingId, 0xff0000);
    if (player.followingId) mark(player.followingId, 0x00ff00);
    for (const c of scene.map.tilesInRange(cam, 12, 10, cam.z)) {
      for (const t of c.things) {
        if (!t.isCreature || t.id === player.attackingId || t.id === player.followingId) continue;
        if (t.staticSquare !== null) {
          const off = this.walkOffset(t, now);
          const x = originX + (t.position.x - cam.x) * TILE + off.x;
          const y = originY + (t.position.y - cam.y) * TILE + off.y;
          this.marks.rect(x + 1, y + 1, TILE - 2, TILE - 2).stroke({ color: color8bit(t.staticSquare), width: 2 });
        }
      }
    }
  }

  // ------------------------------------------------------------------ rotulos
  private drawLabels(scene: MapScene, cam: Position, originX: number, originY: number, now: number, seen: Set<number>): void {
    const { map, player } = scene;
    const alive = new Set<number>();
    for (const id of seen) {
      const c = map.getCreatureById(id);
      if (!c) continue;
      const pos = c === player ? player.visualPosition : c.position;
      if (pos.z !== cam.z) continue;
      alive.add(id);
      let label = this.labels.get(id);
      if (!label) {
        // estilo PROPRIO por rotulo: o fill muda com a vida da criatura, e um TextStyle
        // compartilhado pintava TODOS os nomes com a cor do ultimo desenhado
        const text = new Text({ text: c.name, style: this.nameStyle.clone() });
        text.resolution = 2;
        const bar = new Graphics();
        this.overlay.addChild(bar, text);
        label = { text, bar };
        this.labels.set(id, label);
      }
      if (label.text.text !== c.name) label.text.text = c.name;
      const off = this.walkOffset(c, now);
      const type = scene.things.get(c.outfit.lookType, ThingCategory.Creature);
      const dispX = type?.displacementX ?? 8;
      const dispY = type?.displacementY ?? 8;
      const x = originX + (pos.x - cam.x) * TILE + off.x - dispX + TILE / 2;
      const y = originY + (pos.y - cam.y) * TILE + off.y - dispY - 10;
      const color = healthColor(c.healthPercent);
      label.text.style.fill = color;
      // layout do Creature::drawInformation: barras de 31x4 empilhadas (vida; no proprio
      // jogador mana shield, mana, e no monge harmonia + sereno), nome 2 px acima da 1a barra
      const barLeft = Math.round(x - 15.5);
      let barTop = Math.round(y - 2);
      label.text.x = Math.round(x - label.text.width / 2);
      label.text.y = Math.round(barTop - 2 - label.text.height);
      const bar = label.bar;
      bar.clear();
      const row = (fill: number, fraction: number) => {
        bar.rect(barLeft, barTop, 31, 4).fill(0x000000);
        bar.rect(barLeft + 1, barTop + 1, Math.round(29 * Math.max(0, Math.min(1, fraction))), 2).fill(fill);
        barTop += 4;
      };
      row(color, c.healthPercent / 100);
      if (c === player) {
        const st = player.stats;
        if (player.isMage && st.maxManaShield > 0) row(0xd83282, st.manaShield / st.maxManaShield); // Color::darkPink
        row(0x0000ff, st.maxMana > 0 ? st.mana / st.maxMana : 1);
        if (player.isMonk) {
          // harmonia: 5 segmentos de 5 px (laranja cheio, cinza vazio)
          bar.rect(barLeft, barTop, 31, 4).fill(0x000000);
          for (let i = 0; i < 5; i++) bar.rect(barLeft + 1 + i * 6, barTop + 1, 5, 2).fill(i < player.harmony ? 0xff9854 : 0x404040);
          barTop += 4;
          // sereno: um pino de 11 px centrado (roxo quando ativo)
          const sx = Math.round(x - 5.5) - 1;
          bar.rect(sx, barTop, 13, 4).fill(0x000000);
          bar.rect(sx + 1, barTop + 1, 11, 2).fill(player.serene ? 0xd437ff : 0x404040);
          barTop += 4;
        }
      }
      // skull / party / emblema / tipo, a direita da 1a barra (como o Creature::drawInformation)
      let ix = barLeft + 33;
      const iy = y - 6;
      const skull = SKULL_FILES[c.skull];
      if (skull) ix += this.drawIcon(`${import.meta.env.BASE_URL}ui/skulls/${skull}.png`, ix, iy);
      const shield = SHIELD_FILES[c.shield];
      if (shield) ix += this.drawIcon(`${import.meta.env.BASE_URL}ui/shields/${shield}.png`, ix, iy);
      const emblem = EMBLEM_FILES[c.emblem];
      if (emblem) ix += this.drawIcon(`${import.meta.env.BASE_URL}ui/emblems/${emblem}.png`, ix, iy);
      if (c.creatureType === 3) ix += this.drawIcon(`${import.meta.env.BASE_URL}ui/creaturetype/summon_own.png`, ix, iy);
      else if (c.creatureType === 4) ix += this.drawIcon(`${import.meta.env.BASE_URL}ui/creaturetype/summon_other.png`, ix, iy);
    }
    for (const [id, label] of this.labels) {
      if (alive.has(id)) continue;
      label.text.destroy();
      label.bar.destroy();
      this.labels.delete(id);
    }
  }

  // ------------------------------------------------------------------ util
  private walkOffset(c: Creature, now: number): { x: number; y: number } {
    if (!c.walk) return { x: 0, y: 0 };
    const t = c.walkProgress(now);
    if (t >= 1) {
      // prewalk ainda nao confirmado: fica parado no destino previsto ate' o 0x6D/0x45
      if (!(c.isLocalPlayer && (c as { preWalks?: Position[] }).preWalks?.length)) c.walk = null;
      return { x: 0, y: 0 };
    }
    const w = c.walk;
    const dx = (w.to.x - w.from.x) * TILE * (t - 1);
    const dy = (w.to.y - w.from.y) * TILE * (t - 1);
    return { x: Math.round(dx), y: Math.round(dy) };
  }

  private itemPhase(group: FrameGroup, now: number): number {
    if (group.phases <= 1) return 0;
    if (group.durations.length === 0) return Math.floor(now / 75) % group.phases;
    let total = 0;
    for (const [min] of group.durations) total += Math.max(1, min);
    let t = now % total;
    for (let i = 0; i < group.durations.length; i++) {
      t -= Math.max(1, group.durations[i]![0]);
      if (t < 0) return i;
    }
    return 0;
  }

  private phaseDuration(group: FrameGroup, phase: number): number {
    const d = group.durations[phase];
    return d ? Math.max(1, d[0]) : 75;
  }

  private effectDuration(e: Effect): number {
    const g = e.type.groups[0];
    if (!g) return 0;
    if (g.durations.length === 0) return g.phases * 75;
    return g.durations.reduce((n, [min]) => n + Math.max(1, min), 0);
  }

  /** MapView::calcFirstVisibleFloor: andares acima cobertos por chao/parede nao aparecem */
  firstVisibleFloor(scene: MapScene, cam: Position): number {
    const { map } = scene;
    let firstFloor = cam.z > MAP_SEA_FLOOR ? Math.max(cam.z - MAP_AWARE_UNDERGROUND_RANGE, MAP_UNDERGROUND_FLOOR) : 0;
    for (let ix = -1; ix <= 1 && firstFloor < cam.z; ix++) {
      for (let iy = -1; iy <= 1 && firstFloor < cam.z; iy++) {
        const pos = { x: cam.x + ix, y: cam.y + iy, z: cam.z };
        const lookPossible = this.isLookPossible(scene, pos);
        if (!((ix === 0 && iy === 0) || (Math.abs(ix) !== Math.abs(iy) && lookPossible))) continue;
        let upper = pos;
        let covered = pos;
        // coveredUp = (x+1, y+1, z-1); up = (x, y, z-1)
        while (covered.z - 1 >= 0 && upper.z - 1 >= firstFloor) {
          covered = { x: covered.x + 1, y: covered.y + 1, z: covered.z - 1 };
          upper = { x: upper.x, y: upper.y, z: upper.z - 1 };
          const upperTile = map.getTile(upper);
          if (upperTile && limitsFloorsView(upperTile, !lookPossible)) { firstFloor = upper.z + 1; break; }
          const coveredTile = map.getTile(covered);
          if (coveredTile && limitsFloorsView(coveredTile, lookPossible)) { firstFloor = covered.z + 1; break; }
        }
      }
    }
    return Math.max(0, Math.min(firstFloor, MAP_MAX_Z));
  }

  /** Map::isLookPossible: tile desconhecido NAO deixa olhar; parede/coisa que bloqueia projetil tambem nao */
  private isLookPossible(scene: MapScene, pos: Position): boolean {
    const tile = scene.map.getTile(pos);
    if (!tile) return false;
    return !tile.things.some((t) => t.isItem && t.type.flags.bp === 1);
  }

  private beginSprites(): void { this.spritesUsed = 0; }

  private nextSprite(): Sprite {
    let s = this.spritePool[this.spritesUsed];
    if (!s) { s = new Sprite(); this.spritePool.push(s); this.world.addChild(s); }
    s.visible = true;
    this.spritesUsed++;
    return s;
  }

  private endSprites(): void {
    for (let i = this.spritesUsed; i < this.spritePool.length; i++) this.spritePool[i]!.visible = false;
  }
}

/** Tile::limitsFloorsView: chao e paredes (ate' o 1o item comum) limitam a vista */
const SKULL_FILES: Record<number, string> = { 1: "skull_yellow", 2: "skull_green", 3: "skull_white", 4: "skull_red", 5: "skull_black", 6: "skull_orange" };
const SHIELD_FILES: Record<number, string> = {
  1: "shield_yellow_white", 2: "shield_blue_white", 3: "shield_blue", 4: "shield_yellow", 5: "shield_blue_shared", 6: "shield_yellow_shared",
  7: "shield_blue_not_shared", 8: "shield_yellow_not_shared", 9: "shield_blue_not_shared", 10: "shield_yellow_not_shared", 11: "shield_gray",
};
const EMBLEM_FILES: Record<number, string> = { 1: "emblem_green", 2: "emblem_red", 3: "emblem_blue", 4: "emblem_member", 5: "emblem_other" };

function limitsFloorsView(tile: Tile, isFreeView: boolean): boolean {
  for (const thing of tile.things) {
    if (thing.isCreature) continue;
    if (thing.isCommon) break;
    const t = thing.type;
    if (t.flags.dh === 1) continue;
    if (t.isGround || (isFreeView ? t.isOnBottom : t.isOnBottom && t.flags.bp === 1)) return true;
  }
  return false;
}

/** Missile::setDirection: padrao (x,y) pela direcao do tiro */
function missilePattern(m: Missile): [number, number] {
  const sx = Math.sign(m.to.x - m.from.x);
  const sy = Math.sign(m.to.y - m.from.y);
  return [sx + 1, sy + 1];
}

function directionPattern(d: number): number {
  switch (d) {
    case Direction.NorthEast: case Direction.SouthEast: return Direction.East;
    case Direction.NorthWest: case Direction.SouthWest: return Direction.West;
    default: return d;
  }
}

/** Item::updatePatterns */
export function itemPatterns(item: Item, g: FrameGroup): [number, number, number] {
  const t = item.type;
  if (t.isStackable && g.patternWidth === 4 && g.patternHeight === 2) {
    const n = item.count;
    if (n <= 0) return [0, 0, 0];
    if (n < 5) return [n - 1, 0, 0];
    if (n < 10) return [0, 1, 0];
    if (n < 25) return [1, 1, 0];
    if (n < 50) return [2, 1, 0];
    return [3, 1, 0];
  }
  if (t.isHangable) return [0, 0, 0];
  if (t.isSplash || t.isFluidContainer) {
    const color = fluidColor(item.count);
    return [(color % 4) % g.patternWidth, Math.floor(color / 4) % g.patternHeight, 0];
  }
  const p = item.position;
  if (p.x === 0xffff) return [0, 0, 0]; // inventario/container
  return [p.x % Math.max(1, g.patternWidth), p.y % Math.max(1, g.patternHeight), p.z % Math.max(1, g.patternDepth)];
}

/** Otc::Fluid* (GameNewFluids): subtipo do servidor -> cor da textura */
function fluidColor(sub: number): number {
  const Transparent = 0, Blue = 1, Red = 2, Brown = 3, Green = 4, Yellow = 5, White = 6, Purple = 7, Black = 8, Orange = 9, Pink = 10;
  switch (sub) {
    case 0: return Transparent;
    case 1: return Blue; // water
    case 2: return Purple; // mana
    case 3: return Orange; // beer
    case 4: return Orange; // oil
    case 5: return Red; // blood
    case 6: return Green; // slime
    case 7: return Orange; // mud
    case 8: return Yellow; // lemonade
    case 9: return White; // milk
    case 10: return Purple; // wine
    case 11: return Red; // health
    case 12: return Yellow; // urine
    case 13: return Orange; // rum
    case 14: return Yellow; // fruit juice
    case 15: return White; // coconut milk
    case 16: return Orange; // tea
    case 17: return Orange; // mead
    case 18: return Black; // ink
    case 19: return Pink; // candy
    case 20: return Brown; // chocolate
    default: return Transparent;
  }
}

function healthColor(percent: number): number {
  if (percent > 92) return 0x00bc00;
  if (percent > 60) return 0x50a150;
  if (percent > 30) return 0xa1a100;
  if (percent > 8) return 0xbf0a0a;
  if (percent > 3) return 0x910f0f;
  return 0x850c0c;
}

/** Color::from8bit do OTClient (paleta 6x6x6 do Tibia) */
function color8bit(c: number): number {
  if (c >= 216 || c <= 0) return 0x000000;
  const r = Math.floor(c / 36) % 6 * 51;
  const g = Math.floor(c / 6) % 6 * 51;
  const b = (c % 6) * 51;
  return (r << 16) | (g << 8) | b;
}

export type { Thing };
