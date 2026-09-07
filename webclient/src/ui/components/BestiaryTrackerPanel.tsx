import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";

/** Bestiary tracker (0xB9): kills / proximo marco por criatura rastreada; some quando vazio. */
export function BestiaryTrackerPanel({ session, scene }: { session: GameSession; scene: MapScene }) {
  const list = session.bestiary.tracker;
  if (list.length === 0) return null;
  return (
    <details className="panel-box quest-tracker" open data-testid="bestiary-tracker">
      <summary>Bestiary Tracker <span className="muted">{list.length}</span></summary>
      <ul className="quest-tracker-list">
        {list.map((t) => {
          const next = t.stages.find((s) => s > t.kills) ?? t.stages[2];
          return (
            <li key={t.raceId}>
              <b>{scene.races.nameOf(t.raceId)}</b>
              <span>{t.completed ? "completo" : `${t.kills} / ${next}`}</span>
            </li>
          );
        })}
      </ul>
    </details>
  );
}
