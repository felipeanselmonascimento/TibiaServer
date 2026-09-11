import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Direction } from "@/core/game/Position";
import { OutfitPreview } from "./OutfitWindow";
import { InkFit } from "./InkFit";
import { FloatingCard } from "./FloatingCard";

/**
 * Bestiary tracker (0xB9) numa janelinha sobre o mapa: o bicho, o nome, a barra e
 * quantas mortes faltam para o proximo marco. Some sozinha quando nao ha' criatura
 * marcada — quem marca e' a caixa "Mostrar no tracker" da janela do bestiario.
 */
export function BestiaryTrackerPanel({ session, scene }: { session: GameSession; scene: MapScene }) {
  const list = session.bestiary.tracker;
  if (list.length === 0) return null;
  return (
    <FloatingCard id="bestiary" title="Bestiário" count={list.length} inicial={{ left: 8, bottom: 120 }}>
      <ul data-testid="bestiary-tracker">
        {list.map((t) => {
          const race = scene.races.get(t.raceId);
          const next = t.stages.find((s) => s > t.kills) ?? t.stages[2] ?? 0;
          const pct = t.completed ? 100 : Math.min(100, next > 0 ? (t.kills / next) * 100 : 0);
          return (
            <li key={t.raceId}>
              <InkFit className="tracker-art" key={t.raceId}>
                {race && <OutfitPreview scene={scene} outfit={race.outfit} mounted={false} walking={false} direction={Direction.South} scale={1} animate={false} />}
              </InkFit>
              <div className="tracker-info">
                <b>{scene.races.nameOf(t.raceId)}</b>
                <div className="tracker-bar"><i style={{ width: `${pct}%` }} /></div>
              </div>
              <span className="tracker-kills">{t.completed ? "✓" : `${t.kills}/${next}`}</span>
            </li>
          );
        })}
      </ul>
    </FloatingCard>
  );
}
