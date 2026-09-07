import type { GameMap } from "@/core/game/GameMap";
import type { LocalPlayer } from "@/core/game/LocalPlayer";
import type { ThingTypes } from "@/core/assets/ThingTypes";
import type { SheetIndex } from "@/core/assets/SheetIndex";

/** O que o renderer precisa para desenhar; tudo vem do core, o renderer so' le. */
export interface MapScene {
  map: GameMap;
  player: LocalPlayer;
  things: ThingTypes;
  sheets: SheetIndex;
  sheetUrl(file: string): string;
}

export interface IMapRenderer {
  mount(container: HTMLElement): Promise<void>;
  setScene(scene: MapScene | null): void;
  resize(width: number, height: number): void;
  destroy(): void;
}
