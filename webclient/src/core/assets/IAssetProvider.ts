import type { AppearanceIndex, SpriteRef } from "./AssetTypes";

export interface IAssetProvider {
  loadIndex(): Promise<AppearanceIndex>;
  /** resolve um sprite id para o atlas/retangulo (carrega o atlas sob demanda) */
  resolveSprite(spriteId: number): Promise<SpriteRef | undefined>;
}
