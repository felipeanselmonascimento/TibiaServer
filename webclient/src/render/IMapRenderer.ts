import type { GameMap } from "@/core/game/GameMap";
import type { LocalPlayer } from "@/core/game/LocalPlayer";
import type { ThingTypes } from "@/core/assets/ThingTypes";
import type { SheetIndex } from "@/core/assets/SheetIndex";
import type { RawAuraAtlas } from "@/core/assets/AssetTypes";
import type { RaceIndex } from "@/core/assets/Races";
import type { AchievementIndex } from "@/core/assets/Achievements";
import type { Position } from "@/core/game/Position";

/** O que o renderer precisa para desenhar; tudo vem do core, o renderer so' le. */
export interface MapScene {
  map: GameMap;
  player: LocalPlayer;
  things: ThingTypes;
  sheets: SheetIndex;
  races: RaceIndex;
  /** atlas recortado de cada aura, por id de aparencia (vazio em assets antigos) */
  auras: Map<number, RawAuraAtlas>;
  achievements: AchievementIndex;
  sheetUrl(file: string): string;
}

/** contadores do ultimo frame (monitor de engasgadas) */
export interface RendererStats {
  sheetsLoaded: number;
  spritesDrawn: number;
  drawMs: number;
}

export interface IMapRenderer {
  mount(container: HTMLElement): Promise<void>;
  stats(): RendererStats;
  setScene(scene: MapScene | null): void;
  resize(width: number, height: number): void;
  destroy(): void;
  /** tile (no andar do jogador) sob um ponto do canvas, em px CSS relativos ao canvas */
  pickTile(x: number, y: number): Position | null;
  /** ponto do mouse sobre o canvas (px CSS) para o quadrado do tile sob o cursor; null = mouse fora / celular */
  setHoverPoint(p: { x: number; y: number } | null): void;
  /**
   * piso de luz ambiente (0..1) escolhido pelo jogador: 0 = a escuridao do Tibia
   * (caverna e noite fechadas), 1 = mapa sempre claro. Mesmo papel do
   * `minimumAmbientLight` do OTClient.
   */
  setMinAmbientLight(value: number): void;
  /**
   * o mapa ja' foi desenhado com TODAS as folhas que ele pediu (nenhuma em voo):
   * a tela de carregando da entrada so' sai quando isso vira true
   */
  isReady(): boolean;
}
