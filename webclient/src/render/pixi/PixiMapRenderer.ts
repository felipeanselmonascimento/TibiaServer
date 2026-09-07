import { Application, Container, Graphics, Sprite, Text, TextStyle, type Texture } from "pixi.js";
import type { IMapRenderer, MapScene } from "../IMapRenderer";
import { SheetTextureCache } from "./SheetTextureCache";
import { OutfitColorizer } from "./OutfitColorizer";
import { ThingCategory, FrameGroupType, type ThingType, type FrameGroup } from "@/core/assets/ThingTypes";
import { Direction, type Position } from "@/core/game/Position";
import { MAP_AWARE_UNDERGROUND_RANGE, MAP_MAX_Z, MAP_SEA_FLOOR, MAP_UNDERGROUND_FLOOR } from "@/core/game/GameMap";
import type { Tile } from "@/core/game/Tile";
import { Creature, Item, StackPriority, type Effect, type Thing } from "@/core/game/Thing";

const TILE = 32;
const MAX_ELEVATION = 24;
const VISIBLE_W = 15;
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
  private readonly spritePool: Sprite[] = [];
  private spritesUsed = 0;
  private readonly labels = new Map<number, { text: Text; bar: Graphics }>();
  private readonly nameStyle = new TextStyle({ fontFamily: "Verdana, sans-serif", fontSize: 11, fill: 0x00ff00, stroke: { color: 0x000000, width: 2 } });

  async mount(container: HTMLElement): Promise<void> {
    const app = new Application();
    await app.init({ background: "#000000", resizeTo: container, antialias: false, preference: "webgl", roundPixels: true });
    container.appendChild(app.canvas);
    app.stage.addChild(this.world, this.overlay);
    app.ticker.add(() => this.draw());
    this.app = app;
  }

  setScene(scene: MapScene | null): void {
    this.sheets?.destroy();
    this.colorizer?.destroy();
    this.scene = scene;
    this.sheets = scene ? new SheetTextureCache(scene.sheets, (f) => scene.sheetUrl(f)) : null;
    this.colorizer = this.sheets ? new OutfitColorizer(this.sheets) : null;
  }

  resize(width: number, height: number): void { this.app?.renderer.resize(width, height); }

  destroy(): void {
    this.setScene(null);
    this.app?.destroy(true, { children: true });
    this.app = null;
  }

  // ------------------------------------------------------------------ frame
  private draw(): void {
    const app = this.app;
    const scene = this.scene;
    if (!app || !scene || !this.sheets) return;
    const now = performance.now() + (Date.now() - performance.now()); // Date.now() alinhado ao relogio do modelo
    const { map, player } = scene;
    const center = map.centralPosition;
    if (center.x === 0 && center.y === 0) return;

    this.beginSprites();
    map.expire(now, (e) => this.effectDuration(e), 1000, 1000);

    // escala: a viewport 15x11 preenche a altura disponivel
    const scale = Math.max(1, Math.floor(Math.min(app.screen.width / (VISIBLE_W * TILE), app.screen.height / (VISIBLE_H * TILE))));
    this.world.scale.set(scale);
    this.overlay.scale.set(scale);

    // o jogador (com o passo em curso) fica no centro da tela
    const playerOffset = this.walkOffset(player, now);
    const originX = Math.floor(app.screen.width / scale / 2) - TILE / 2 - playerOffset.x;
    const originY = Math.floor(app.screen.height / scale / 2) - TILE / 2 - playerOffset.y;
    const cam: Position = player.walk ? player.walk.to : player.position;

    const firstFloor = this.firstVisibleFloor(scene, cam);
    const lastFloor = cam.z > MAP_SEA_FLOOR ? Math.min(cam.z + MAP_AWARE_UNDERGROUND_RANGE, MAP_MAX_Z) : MAP_SEA_FLOOR;
    const rangeX = Math.ceil(app.screen.width / scale / TILE / 2) + 2;
    const rangeY = Math.ceil(app.screen.height / scale / TILE / 2) + 2;

    const seenCreatures = new Set<number>();
    for (let z = lastFloor; z >= firstFloor; z--) {
      const shift = cam.z - z; // andares acima aparecem deslocados para baixo/direita
      for (let y = cam.y - rangeY; y <= cam.y + rangeY; y++) {
        for (let x = cam.x - rangeX; x <= cam.x + rangeX; x++) {
          const tile = map.getTile({ x, y, z });
          if (!tile) continue;
          const dx = originX + (x - cam.x + shift) * TILE;
          const dy = originY + (y - cam.y + shift) * TILE;
          this.drawTile(tile, dx, dy, now, seenCreatures);
        }
      }
    }
    this.endSprites();
    this.drawLabels(scene, cam, originX, originY, now, seenCreatures);
  }

  private drawTile(tile: Tile, dx: number, dy: number, now: number, seen: Set<number>): void {
    let elevation = 0;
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
      if (thing.isCreature) { this.drawCreature(thing, dx, dy, elevation, now); seen.add(thing.id); }
    }
    for (const effect of tile.effects) this.drawEffect(effect, dx, dy, now);
    for (const thing of things) {
      if (thing.isItem && thing.type.isOnTop) this.drawItem(thing, dx, dy, 0, now);
    }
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

  private drawCreature(c: Creature, dx: number, dy: number, elevation: number, now: number): void {
    const scene = this.scene!;
    const off = this.walkOffset(c, now);
    const x = dx + off.x - elevation;
    const y = dy + off.y - elevation;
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
    const group = walking ? type.group(FrameGroupType.Moving) : type.group(FrameGroupType.Idle);
    let phase = 0;
    if (walking && group.phases > 1) {
      const footDelay = Math.max(20, Math.min(group.phases > 2 ? 80 : 205, Math.floor(c.walk!.duration / group.phases)));
      phase = 1 + (Math.floor((now - c.walk!.startedAt) / footDelay) % Math.max(1, group.phases - 1));
    } else if (!walking && group.phases > 1) {
      phase = this.itemPhase(group, now);
    }
    const xPattern = directionPattern(c.direction) % group.patternWidth;
    const zPattern = 0;
    for (let yPattern = 0; yPattern < group.patternHeight; yPattern++) {
      if (yPattern > 0 && !(c.outfit.addons & (1 << (yPattern - 1)))) continue;
      const baseId = type.spriteId(group, 0, xPattern, yPattern, zPattern, phase);
      let tex: Texture | null = null;
      if (group.layers > 1) {
        const maskId = type.spriteId(group, 1, xPattern, yPattern, zPattern, phase);
        tex = this.colorizer!.get(baseId, maskId, c.outfit.head, c.outfit.body, c.outfit.legs, c.outfit.feet);
      }
      tex ??= this.sheets!.get(baseId);
      this.blit(tex, type, x, y);
    }
  }

  /** desenha um sprite ancorado no canto inferior-direito do tile, como o OTClient */
  private blit(tex: Texture | null, type: ThingType, dx: number, dy: number): void {
    if (!tex) return;
    const s = this.nextSprite();
    s.texture = tex;
    s.x = dx - type.displacementX - (type.width - 1) * TILE;
    s.y = dy - type.displacementY - (type.height - 1) * TILE;
  }

  // ------------------------------------------------------------------ rotulos
  private drawLabels(scene: MapScene, cam: Position, originX: number, originY: number, now: number, seen: Set<number>): void {
    const { map } = scene;
    const alive = new Set<number>();
    for (const id of seen) {
      const c = map.getCreatureById(id);
      if (!c || c.position.z !== cam.z) continue;
      alive.add(id);
      let label = this.labels.get(id);
      if (!label) {
        const text = new Text({ text: c.name, style: this.nameStyle });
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
      const x = originX + (c.position.x - cam.x) * TILE + off.x - dispX + TILE / 2;
      const y = originY + (c.position.y - cam.y) * TILE + off.y - dispY - 10;
      label.text.x = Math.round(x - label.text.width / 2);
      label.text.y = Math.round(y - 14);
      const color = healthColor(c.healthPercent);
      label.text.style.fill = color;
      label.bar.clear();
      label.bar.rect(Math.round(x - 14), Math.round(y - 2), 28, 4).fill(0x000000);
      label.bar.rect(Math.round(x - 13), Math.round(y - 1), Math.round(26 * c.healthPercent / 100), 2).fill(color);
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
    if (t >= 1) { c.walk = null; return { x: 0, y: 0 }; }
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

  /** MapView::calcFirstVisibleFloor simplificado: andares acima cobertos por chao nao aparecem */
  private firstVisibleFloor(scene: MapScene, cam: Position): number {
    const { map } = scene;
    let firstFloor = cam.z > MAP_SEA_FLOOR ? Math.max(cam.z - MAP_AWARE_UNDERGROUND_RANGE, MAP_UNDERGROUND_FLOOR) : 0;
    if (cam.z > 0) {
      for (let ix = -1; ix <= 1; ix++) {
        for (let iy = -1; iy <= 1; iy++) {
          const pos = { x: cam.x + ix, y: cam.y + iy, z: cam.z };
          if (!((ix === 0 && iy === 0) || (Math.abs(ix) !== Math.abs(iy) && this.isLookPossible(scene, pos)))) continue;
          let upper = pos;
          let covered = pos;
          while (covered.z - 1 >= 0 && upper.z - 1 >= firstFloor) {
            covered = { x: covered.x - 1, y: covered.y - 1, z: covered.z - 1 };
            upper = { x: upper.x, y: upper.y, z: upper.z - 1 };
            const free = this.isLookPossible(scene, pos);
            const upperTile = map.getTile(upper);
            if (upperTile && limitsFloorsView(upperTile, !free)) { firstFloor = Math.max(firstFloor, upper.z + 1); break; }
            const coveredTile = map.getTile(covered);
            if (coveredTile && limitsFloorsView(coveredTile, free)) { firstFloor = Math.max(firstFloor, covered.z + 1); break; }
          }
        }
      }
    }
    return Math.min(firstFloor, cam.z);
  }

  private isLookPossible(scene: MapScene, pos: Position): boolean {
    const tile = scene.map.getTile(pos);
    if (!tile) return true;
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

function limitsFloorsView(tile: Tile, isFreeView: boolean): boolean {
  const first = tile.things[0];
  if (!first || first.isCreature) return false;
  const t = first.type;
  if (t.flags.dh === 1) return false;
  return t.isGround || (isFreeView ? t.isOnBottom : t.isOnBottom && t.flags.bp === 1);
}

function directionPattern(d: number): number {
  switch (d) {
    case Direction.NorthEast: case Direction.SouthEast: return Direction.East;
    case Direction.NorthWest: case Direction.SouthWest: return Direction.West;
    default: return d;
  }
}

/** Item::updatePatterns */
function itemPatterns(item: Item, g: FrameGroup): [number, number, number] {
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

export type { Thing };
