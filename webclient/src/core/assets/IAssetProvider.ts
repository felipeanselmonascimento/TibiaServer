import type { RawAppearanceIndex, RawSheet } from "./AssetTypes";
import type { RawRace } from "./Races";
import type { RawAchievement } from "./Achievements";

export interface IAssetProvider {
  loadIndex(): Promise<RawAppearanceIndex>;
  loadSheets(): Promise<RawSheet[]>;
  /** races.json (staticdata.dat): nome/outfit por race id; vazio se o arquivo nao existir */
  loadRaces(): Promise<RawRace[]>;
  /** achievements.json (staticdata.dat); vazio se nao existir */
  loadAchievements(): Promise<RawAchievement[]>;
  /** URL absoluta/relativa da folha png (o renderer carrega a imagem) */
  sheetUrl(file: string): string;
}
