/**
 * Formato dos assets convertidos para o browser por tools/webclient/build_assets.py:
 * `index.json` (catalogo compacto derivado do appearances.dat), `sheets.json`
 * (folhas de sprite) e `sheets/<hash>.png`. Nada de LZMA nem protobuf no client.
 *
 * O index e' compacto (arrays) para caber em ~6 MB; `ThingTypes` o expande.
 */

/** [fixedFrameGroup, patternW, patternH, patternD, layers, phases, spriteIds, phaseDurations|0, startPhase, loopType, loopCount, synchronized] */
export type RawFrameGroup = [number, number, number, number, number, number, number[], Array<[number, number]> | 0, number, number, number, number];

/** [id, flags, groups, name?] */
export type RawAppearance = [number, RawFlags, RawFrameGroup[], string?];

export interface RawFlags {
  g?: number; // ground (velocidade do chao = waypoints)
  c?: 1; // clip (ground border)
  b?: 1; // bottom (on bottom)
  t?: 1; // top (on top)
  ct?: 1; // container
  st?: 1; // stackable (cumulative)
  us?: 1; // usable
  fu?: 1; // forceuse
  mu?: 1; // multiuse
  sp?: 1; // splash (liquidpool)
  up?: 1; // unpass
  um?: 1; // unmove
  bp?: 1; // unsight (block projectile)
  av?: 1; // avoid (not pathable)
  tk?: 1; // take (pickupable)
  fl?: 1; // fluid container
  hg?: 1; // hangable
  ro?: 1; // rotate
  dh?: 1; // dont hide
  tr?: 1; // translucent
  ly?: 1; // lying object (corpse 2x2)
  aa?: 1; // animate always
  fb?: 1; // fullbank (full ground)
  il?: 1; // ignore look
  te?: 1; // top effect
  co?: 1; // corpse
  so?: 1; // show off socket (podium)
  wo?: 1; // wearout
  ce?: 1; // clockexpire
  ex?: 1; // expire
  es?: 1; // expirestop
  wk?: 1; // wrapkit
  wr?: 1; // writable
  wo1?: 1; // writable once
  hk?: number; // hook: 1 south, 2 east
  li?: [number, number]; // light [brightness, color]
  dx?: number; // displacement x
  dy?: number; // displacement y
  el?: number; // elevation
  am?: number; // automap color
  cl?: number; // clothes slot
  mk?: number; // market category
  uc?: number; // upgrade classification
}

export interface RawAppearanceIndex {
  version: string;
  objects: RawAppearance[];
  outfits: RawAppearance[];
  effects: RawAppearance[];
  missiles: RawAppearance[];
}

/** [firstSpriteId, lastSpriteId, spriteType, pngFile] — spriteType: 0=32x32 1=32x64 2=64x32 3=64x64 */
export type RawSheet = [number, number, number, string];

export const SHEET_SIZE = 384;
export const SPRITE_SIZES: ReadonlyArray<readonly [number, number]> = [[32, 32], [32, 64], [64, 32], [64, 64]];

export interface SpriteRef {
  /** arquivo png da folha (relativo a <assets>/sheets/) */
  file: string;
  x: number;
  y: number;
  w: number;
  h: number;
}
