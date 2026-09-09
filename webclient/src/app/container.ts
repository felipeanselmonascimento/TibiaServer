import { loadConfig, type AppConfig } from "./config";
import type { ILoginService } from "@/core/auth/ILoginService";
import type { IGameConnection } from "@/core/net/IGameConnection";
import type { IAssetProvider } from "@/core/assets/IAssetProvider";
import type { IMapRenderer, MapScene } from "@/render/IMapRenderer";
import { HttpLoginService } from "@/infra/net/HttpLoginService";
import { WebSocketGameConnection } from "@/infra/net/WebSocketGameConnection";
import { HttpAssetProvider } from "@/infra/assets/HttpAssetProvider";
import { LocalSettings, type ISettings } from "@/infra/storage/LocalSettings";
import { PixiMapRenderer } from "@/render/pixi/PixiMapRenderer";
import { ConsoleLogger, type ILogger } from "@/shared/logger";
import { GameSession } from "@/core/game/GameSession";
import { ThingTypes } from "@/core/assets/ThingTypes";
import { RaceIndex } from "@/core/assets/Races";
import { AchievementIndex } from "@/core/assets/Achievements";
import { SheetIndex } from "@/core/assets/SheetIndex";
import { fflateInflate } from "@/infra/compression/inflate";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";

/**
 * Composition root. UNICO lugar que conhece as classes concretas: o resto do
 * client (ui, casos de uso) recebe interfaces. Nos testes, monta-se um
 * container com mocks sem tocar em nada da UI.
 */
export interface Services {
  config: AppConfig;
  logger: ILogger;
  loginService: ILoginService;
  settings: ISettings;
  assets: IAssetProvider;
  createGameConnection(): IGameConnection;
  createMapRenderer(): IMapRenderer;
  /** carrega index + folhas (uma vez) e devolve uma cena vazia com os tipos prontos */
  loadScene(): Promise<MapScene>;
  createGameSession(things: ThingTypes): GameSession;
}

export function createContainer(overrides: Partial<Services> = {}): Services {
  const config = overrides.config ?? loadConfig();
  const logger = overrides.logger ?? new ConsoleLogger("elysera");
  const fetchFn: typeof fetch = (input, init) => fetch(input, init);
  const assets = overrides.assets ?? new HttpAssetProvider(config.assetsUrl, fetchFn);
  let scenePromise: Promise<MapScene> | null = null;
  const services: Services = {
    config,
    logger,
    loginService: overrides.loginService ?? new HttpLoginService(config.loginUrl, fetchFn, logger),
    settings: overrides.settings ?? new LocalSettings(),
    assets,
    createGameConnection: overrides.createGameConnection ?? (() => new WebSocketGameConnection(logger)),
    createMapRenderer: overrides.createMapRenderer ?? (() => new PixiMapRenderer()),
    loadScene: overrides.loadScene ?? (() => {
      scenePromise ??= (async () => {
        const [index, rawSheets, rawRaces, rawAchievements] = await Promise.all([assets.loadIndex(), assets.loadSheets(), assets.loadRaces(), assets.loadAchievements()]);
        const things = new ThingTypes(index);
        const sheets = new SheetIndex(rawSheets);
        sheets.applySizes(things);
        const races = new RaceIndex(rawRaces);
        const achievements = new AchievementIndex(rawAchievements);
        logger.info(`assets: ${index.objects.length} itens, ${index.outfits.length} outfits, ${rawSheets.length} folhas`);
        const auras = new Map(Object.entries(index.auras ?? {}).map(([id, a]) => [Number(id), a]));
        return { things, sheets, races, achievements, auras, map: new GameMap(), player: new LocalPlayer(), sheetUrl: (f) => assets.sheetUrl(f) };
      })();
      return scenePromise;
    }),
    createGameSession: overrides.createGameSession ?? ((things) =>
      new GameSession({ connection: services.createGameConnection(), things, inflate: fflateInflate, logger })),
  };
  return services;
}
