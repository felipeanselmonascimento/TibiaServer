import type { IAssetProvider } from "@/core/assets/IAssetProvider";
import type { RawAppearanceIndex, RawSheet } from "@/core/assets/AssetTypes";
import type { RawRace } from "@/core/assets/Races";
import type { RawAchievement } from "@/core/assets/Achievements";

/** Busca index.json / sheets.json de <baseUrl>/ (gerados por tools/webclient/build_assets.py). */
export class HttpAssetProvider implements IAssetProvider {
  private index: Promise<RawAppearanceIndex> | null = null;
  private sheets: Promise<RawSheet[]> | null = null;
  private races: Promise<RawRace[]> | null = null;
  private achievements: Promise<RawAchievement[]> | null = null;

  constructor(private readonly baseUrl: string, private readonly fetchFn: typeof fetch) {}

  loadIndex(): Promise<RawAppearanceIndex> {
    this.index ??= this.getJson<RawAppearanceIndex>("index.json");
    return this.index;
  }

  loadSheets(): Promise<RawSheet[]> {
    this.sheets ??= this.getJson<RawSheet[]>("sheets.json");
    return this.sheets;
  }

  loadRaces(): Promise<RawRace[]> {
    // opcional: assets antigos (sem races.json) continuam funcionando, so' sem nomes de raca
    this.races ??= this.getJson<RawRace[]>("races.json").catch(() => []);
    return this.races;
  }

  loadAchievements(): Promise<RawAchievement[]> {
    this.achievements ??= this.getJson<RawAchievement[]>("achievements.json").catch(() => []);
    return this.achievements;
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
