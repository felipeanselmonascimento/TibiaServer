import type { RawAppearanceIndex, RawSheet } from "./AssetTypes";

export interface IAssetProvider {
  loadIndex(): Promise<RawAppearanceIndex>;
  loadSheets(): Promise<RawSheet[]>;
  /** URL absoluta/relativa da folha png (o renderer carrega a imagem) */
  sheetUrl(file: string): string;
}
