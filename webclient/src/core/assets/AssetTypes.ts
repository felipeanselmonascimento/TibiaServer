/**
 * Formato dos assets convertidos para o browser (tools/webclient/build_assets.py):
 * um indice JSON compacto (derivado do appearances.dat) + atlases de imagem.
 * Nada de LZMA nem protobuf no client.
 */
export interface SpriteRef {
  /** id do atlas (arquivo) */
  atlas: number;
  x: number;
  y: number;
  w: number;
  h: number;
}

export interface FrameGroupInfo {
  patternWidth: number;
  patternHeight: number;
  patternDepth: number;
  layers: number;
  phases: number;
  /** sprite ids na mesma ordem do appearances (w,h,layer,x,y,z,phase) */
  sprites: number[];
  /** duracao por fase em ms (idle/moving), opcional */
  durations?: number[];
}

export interface AppearanceInfo {
  id: number;
  name?: string;
  groups: FrameGroupInfo[];
  flags: Record<string, unknown>;
}

export interface AppearanceIndex {
  version: string;
  objects: AppearanceInfo[];
  outfits: AppearanceInfo[];
  effects: AppearanceInfo[];
  missiles: AppearanceInfo[];
}
