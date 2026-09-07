import type { GameSession } from "@/core/game/GameSession";

/** Quest tracker (0xD0): as missoes rastreadas com a descricao atual; some quando vazio. */
export function QuestTrackerPanel({ session }: { session: GameSession }) {
  const tracked = session.questLog.tracked;
  if (tracked.length === 0) return null;
  return (
    <details className="panel-box quest-tracker" open data-testid="quest-tracker">
      <summary>Quest Tracker <span className="muted">{tracked.length}</span></summary>
      <ul className="quest-tracker-list">
        {tracked.map((t) => (
          <li key={`${t.questId}-${t.missionId}`} title={t.questName}>
            <b>{t.missionName}</b>
            <span>{t.description}</span>
          </li>
        ))}
      </ul>
    </details>
  );
}
