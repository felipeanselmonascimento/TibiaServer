import type { IAssetProvider } from "@/core/assets/IAssetProvider";
import type { RawAppearanceIndex, RawSheet } from "@/core/assets/AssetTypes";

/** Busca index.json / sheets.json de <baseUrl>/ (gerados por tools/webclient/build_assets.py). */
export class HttpAssetProvider implements IAssetProvider {
  private index: Promise<RawAppearanceIndex> | null = null;
  private sheets: Promise<RawSheet[]> | null = null;

  constructor(private readonly baseUrl: string, private readonly fetchFn: typeof fetch) {}

  loadIndex(): Promise<RawAppearanceIndex> {
    this.index ??= this.getJson<RawAppearanceIndex>("index.json");
    return this.index;
  }

  loadSheets(): Promise<RawSheet[]> {
    this.sheets ??= this.getJson<RawSheet[]>("sheets.json");
    return this.sheets;
  }

  sheetUrl(file: string): string {
    return `${this.baseUrl}/sheets/${file}`;
  }

  private async getJson<T>(name: string): Promise<T> {
    const res = await this.fetchFn(`${this.baseUrl}/${name}`);
    if (!res.ok) throw new Error(`assets/${name}: HTTP ${res.status}`);
    return (await res.json()) as T;
  }
}
