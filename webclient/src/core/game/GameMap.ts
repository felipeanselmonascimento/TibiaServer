import { positionEquals, positionKey, type Position } from "./Position";
import { Tile } from "./Tile";
import { AnimatedText, Creature, Effect, Missile, StaticText, type Thing } from "./Thing";

/** quantos tiles ao redor do centro o servidor descreve (setup.otml viewport 10x8 -> 22x18) */
export interface AwareRange { left: number; top: number; right: number; bottom: number }

export const MAP_SEA_FLOOR = 7;
export const MAP_UNDERGROUND_FLOOR = 8;
export const MAP_AWARE_UNDERGROUND_RANGE = 2;
export const MAP_MAX_Z = 15;

export function awareWidth(r: AwareRange): number { return r.left + r.right + 1; }
export function awareHeight(r: AwareRange): number { return r.top + r.bottom + 1; }

/**
 * Mapa conhecido pelo client: tiles por posicao + criaturas por id. So' estado
 * e regras de consistencia; quem enche e' o parser, quem le e' o renderer.
 */
export class GameMap {
  private readonly tiles = new Map<number, Tile>();
  private readonly creatures = new Map<number, Creature>();
  readonly missiles: Missile[] = [];
  readonly animatedTexts: AnimatedText[] = [];
  /** balaos de fala sobre a cabeca (Map::m_staticTexts do OTClient) */
  readonly staticTexts: StaticText[] = [];
  centralPosition: Position = { x: 0, y: 0, z: 7 };
  awareRange: AwareRange = { left: 10, top: 8, right: 11, bottom: 9 };
  light = { intensity: 250, color: 215 };
  /** incrementa a cada mudanca — o renderer usa para saber se ha' algo novo */
  version = 0;
  /** cor de minimapa (byte 8-bit) conhecida por posicao; sobrevive ao tile sair da janela */
  readonly minimapColors = new Map<number, number>();

  getTile(pos: Position): Tile | undefined { return this.tiles.get(positionKey(pos)); }

  getOrCreateTile(pos: Position): Tile {
    const key = positionKey(pos);
    let tile = this.tiles.get(key);
    if (!tile) { tile = new Tile(pos); this.tiles.set(key, tile); }
    return tile;
  }

  *tilesInRange(center: Position, dx: number, dy: number, z: number): IterableIterator<Tile> {
    for (let y = center.y - dy; y <= center.y + dy; y++) {
      for (let x = center.x - dx; x <= center.x + dx; x++) {
        const tile = this.tiles.get(positionKey({ x, y, z }));
        if (tile) yield tile;
      }
    }
  }

  cleanTile(pos: Position): void {
    const tile = this.getTile(pos);
    if (!tile) return;
    for (const thing of tile.clean()) {
      if (thing.isCreature) this.detachCreature(thing);
    }
    this.version++;
  }

  /** Tile::getMinimapColorByte: a ultima coisa com cor de automap manda */
  private updateMinimap(tile: Tile): void {
    let color = -1;
    for (const t of tile.things) if (t.isItem && t.type.flags.am !== undefined) color = t.type.flags.am;
    if (color >= 0) this.minimapColors.set(positionKey(tile.position), color);
  }

  addThing(thing: Thing, pos: Position, stackPos: number): void {
    const tile = this.getOrCreateTile(pos);
    if (thing.isItem) { tile.addThing(thing, stackPos); this.updateMinimap(tile); this.version++; return; }
    if (thing.isCreature) {
      // Creature::onAppear do OTClient: a troca de posicao so' vale como PASSO se for
      // adjacente E no mesmo andar (`Position::isInRange` reprova z diferente); todo o
      // resto e' teleporte e para o passo. Sem isto a camera do renderer continua no
      // `walk.to` do andar que o jogador deixou (o servidor manda escada como TELEPORTE:
      // `Map::moveCreature` reprova z em areInRange<1,1,0>, logo 0x6C + 0x64 em vez de
      // 0xBE/0xBF) e o personagem nao e' desenhado em andar nenhum ate' a animacao velha
      // vencer — um passo inteiro de sumico ao subir ou descer escada.
      const from = thing.position;
      if (!positionEquals(from, pos) && !(from.z === pos.z && Math.abs(from.x - pos.x) <= 1 && Math.abs(from.y - pos.y) <= 1)) {
        thing.stopWalk();
      }
      // uma criatura mora num tile so'
      const old = this.getTile(from);
      if (old && old !== tile) old.removeThing(thing);
    }
    tile.addThing(thing, stackPos);
    this.version++;
  }

  addEffect(effect: Effect, pos: Position): void {
    this.getOrCreateTile(pos).addEffect(effect);
    this.version++;
  }

  removeThing(thing: Thing): boolean {
    const tile = this.getTile(thing.position);
    const ok = tile ? tile.removeThing(thing) : false;
    if (ok) this.version++;
    return ok;
  }

  getThing(pos: Position, stackPos: number): Thing | undefined {
    return this.getTile(pos)?.getThing(stackPos);
  }

  /**
   * Balao de fala. Como o `Map::addStaticText`: fala do mesmo nome e modo na mesma
   * posicao entra no balao que ja' esta' la' (ate' 10 linhas) em vez de abrir outro
   * por cima. Cada linha tem a sua hora de morrer.
   */
  addStaticText(position: Position, name: string, mode: number, header: string, color: number, text: string, until: number): void {
    let balloon = this.staticTexts.find((s) => positionEquals(s.position, position) && s.name === name && s.mode === mode);
    if (!balloon) { balloon = new StaticText({ ...position }, name, mode, header, color); this.staticTexts.push(balloon); }
    balloon.messages.push({ text, until });
    if (balloon.messages.length > 10) balloon.messages.shift();
    this.version++;
  }

  addCreature(creature: Creature): void { this.creatures.set(creature.id, creature); }
  getCreatureById(id: number): Creature | undefined { return this.creatures.get(id); }
  /** Map::isSightClear do OTClient: linha de Bresenham entre os dois tiles sem item que bloqueie projetil */
  isSightClear(from: Position, to: Position): boolean {
    if (positionEquals(from, to)) return true;
    const start = { ...(from.z > to.z ? to : from) };
    const dest = from.z > to.z ? from : to;
    const mx = start.x < dest.x ? 1 : start.x === dest.x ? 0 : -1;
    const my = start.y < dest.y ? 1 : start.y === dest.y ? 0 : -1;
    const A = dest.y - start.y;
    const B = start.x - dest.x;
    const C = -(A * dest.x + B * dest.y);
    while (start.x !== dest.x || start.y !== dest.y) {
      const moveHor = Math.abs(A * (start.x + mx) + B * start.y + C);
      const moveVer = Math.abs(A * start.x + B * (start.y + my) + C);
      const moveCross = Math.abs(A * (start.x + mx) + B * (start.y + my) + C);
      if (start.y !== dest.y && (start.x === dest.x || moveHor > moveVer || moveHor > moveCross)) start.y += my;
      if (start.x !== dest.x && (start.y === dest.y || moveVer > moveHor || moveVer > moveCross)) start.x += mx;
      const tile = this.getTile({ x: start.x, y: start.y, z: start.z });
      if (tile && !tile.isLookPossible) return false;
    }
    return true;
  }

  /** todas as criaturas conhecidas (o renderer procura as que estao andando) */
  allCreatures(): IterableIterator<Creature> { return this.creatures.values(); }

  removeCreatureById(id: number): void {
    const c = this.creatures.get(id);
    if (!c) return;
    this.removeThing(c);
    this.creatures.delete(id);
  }

  /**
   * A criatura ainda esta' DE FATO num tile conhecido? O cache por id guarda a
   * ultima posicao mesmo depois de ela sumir da tela (morreu, andou para fora da
   * janela, foi teleportada): o servidor manda um `DeleteOnMap` que a tira do
   * tile, mas ela continua conhecida por id — e um "fantasma" desses ainda tem
   * `healthPercent > 0` e uma posicao plausivel. Quem decide alvo tem que usar
   * isto, senao fica batendo em quem nao esta' mais la'.
   */
  isOnMap(c: Creature): boolean {
    return this.getTile(c.position)?.things.includes(c) ?? false;
  }

  private detachCreature(c: Creature): void {
    // o tile foi limpo; a criatura continua conhecida por id ate' o servidor mandar remover
    c.walk = null;
  }

  setCentralPosition(pos: Position): void {
    this.centralPosition = pos;
    this.dropFarTiles();
  }

  /**
   * Posicao "aterrada" no andar central: andar de cima (z menor) esta' deslocado
   * +1,+1 por nivel no mundo (Position::coveredUp do OTClient e' x+n, y+n, z-n),
   * entao o tile (x,y,6) fica sobre (x-1,y-1,7).
   */
  groundedPosition(pos: Position): Position {
    const d = this.centralPosition.z - pos.z; // > 0 = andar acima
    return { x: pos.x - d, y: pos.y - d, z: this.centralPosition.z };
  }

  /** Map::isAwareOfPosition: o tile esta' na janela que o servidor descreve (por andar) */
  isAwareOfPosition(pos: Position): boolean {
    const c = this.centralPosition;
    if (c.z <= MAP_SEA_FLOOR) { if (pos.z > MAP_SEA_FLOOR) return false; }
    else if (Math.abs(pos.z - c.z) > MAP_AWARE_UNDERGROUND_RANGE) return false;
    const g = this.groundedPosition(pos);
    const r = this.awareRange;
    return g.x >= c.x - r.left && g.x <= c.x + r.right && g.y >= c.y - r.top && g.y <= c.y + r.bottom;
  }

  /** descarta tiles fora do alcance (o servidor manda tudo de novo ao voltar) */
  private dropFarTiles(): void {
    const c = this.centralPosition;
    const dx = awareWidth(this.awareRange) + 2;
    const dy = awareHeight(this.awareRange) + 2;
    for (const [key, tile] of this.tiles) {
      const p = this.groundedPosition(tile.position);
      if (Math.abs(p.x - c.x) > dx || Math.abs(p.y - c.y) > dy || Math.abs(tile.position.z - c.z) > MAP_AWARE_UNDERGROUND_RANGE + 6) {
        for (const thing of tile.clean()) if (thing.isCreature) thing.walk = null;
        this.tiles.delete(key);
      }
    }
  }

  clear(): void {
    this.tiles.clear();
    this.creatures.clear();
    this.missiles.length = 0;
    this.animatedTexts.length = 0;
    this.staticTexts.length = 0;
    this.version++;
  }

  /** remove efeitos/missiles/textos ja' terminados (chamado pelo renderer) */
  expire(now: number, effectDuration: (e: Effect) => number, missileDuration: number, textDuration: number): void {
    for (const tile of this.tiles.values()) {
      if (tile.effects.length === 0) continue;
      for (let i = tile.effects.length - 1; i >= 0; i--) {
        const e = tile.effects[i]!;
        if (now - e.startedAt >= effectDuration(e)) tile.effects.splice(i, 1);
      }
    }
    for (let i = this.missiles.length - 1; i >= 0; i--) if (now - this.missiles[i]!.startedAt >= missileDuration) this.missiles.splice(i, 1);
    for (let i = this.animatedTexts.length - 1; i >= 0; i--) if (now - this.animatedTexts[i]!.startedAt >= textDuration) this.animatedTexts.splice(i, 1);
    for (let i = this.staticTexts.length - 1; i >= 0; i--) {
      const balloon = this.staticTexts[i]!;
      while (balloon.messages.length > 0 && balloon.messages[0]!.until <= now) balloon.messages.shift();
      if (balloon.messages.length === 0) this.staticTexts.splice(i, 1);
    }
  }
}
