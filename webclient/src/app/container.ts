import { loadConfig, type AppConfig } from "./config";
import type { ILoginService } from "@/core/auth/ILoginService";
import type { IGameConnection } from "@/core/net/IGameConnection";
import type { IAssetProvider } from "@/core/assets/IAssetProvider";
import type { IMapRenderer } from "@/render/IMapRenderer";
import { HttpLoginService } from "@/infra/net/HttpLoginService";
import { WebSocketGameConnection } from "@/infra/net/WebSocketGameConnection";
import { HttpAssetProvider } from "@/infra/assets/HttpAssetProvider";
import { LocalSettings, type ISettings } from "@/infra/storage/LocalSettings";
import { PixiMapRenderer } from "@/render/pixi/PixiMapRenderer";
import { ConsoleLogger, type ILogger } from "@/shared/logger";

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
}

export function createContainer(overrides: Partial<Services> = {}): Services {
  const config = overrides.config ?? loadConfig();
  const logger = overrides.logger ?? new ConsoleLogger("elysera");
  const fetchFn: typeof fetch = (input, init) => fetch(input, init);
  return {
    config,
    logger,
    loginService: overrides.loginService ?? new HttpLoginService(config.loginUrl, fetchFn, logger),
    settings: overrides.settings ?? new LocalSettings(),
    assets: overrides.assets ?? new HttpAssetProvider(config.assetsUrl, fetchFn),
    createGameConnection: overrides.createGameConnection ?? (() => new WebSocketGameConnection(logger)),
    createMapRenderer: overrides.createMapRenderer ?? (() => new PixiMapRenderer()),
  };
}
