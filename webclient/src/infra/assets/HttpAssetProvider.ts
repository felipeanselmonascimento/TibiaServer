import type { IAssetProvider } from "@/core/assets/IAssetProvider";
import type { AppearanceIndex, SpriteRef } from "@/core/assets/AssetTypes";

/** Busca o indice e os atlases de <baseUrl>/ (gerados por tools/webclient/build_assets.py). */
export class HttpAssetProvider implements IAssetProvider {
  private index: AppearanceIndex | null = null;
  private spriteMap: Map<number, SpriteRef> | null = null;

  constructor(private readonly baseUrl: string, private readonly fetchFn: typeof fetch) {}

  async loadIndex(): Promise<AppearanceIndex> {
    if (this.index) return this.index;
    const res = await this.fetchFn(`${this.baseUrl}/index.json`);
    if (!res.ok) throw new Error(`indice de assets: HTTP ${res.status}`);
    this.index = (await res.json()) as AppearanceIndex;
    return this.index;
  }

  async resolveSprite(spriteId: number): Promise<SpriteRef | undefined> {
    if (!this.spriteMap) {
      const res = await this.fetchFn(`${this.baseUrl}/sprites.json`);
      if (!res.ok) throw new Error(`mapa de sprites: HTTP ${res.status}`);
      const entries = (await res.json()) as Array<[number, number, number, number, number, number]>;
      this.spriteMap = new Map(entries.map(([id, atlas, x, y, w, h]) => [id, { atlas, x, y, w, h }]));
    }
    return this.spriteMap.get(spriteId);
  }
}
