import { useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import { FloatingCard } from "./FloatingCard";
import { separaFeita } from "./QuestLogWindow";

/**
 * Quest tracker (0xD0) numa janelinha sobre o mapa, igual a' da prey e a' do
 * bestiario: o jogador arrasta para onde quiser e a posicao fica salva. Cada linha
 * e' uma missao rastreada — nome da quest em cima, missao, e a descricao cortada em
 * tres linhas que abre inteira no clique. O ✕ para de rastrear (0xD0 de novo).
 * Some sozinha quando nao ha' missao marcada.
 */
export function QuestTrackerPanel({ session }: { session: GameSession }) {
  const tracked = session.questLog.tracked;
  const [aberta, setAberta] = useState<number | null>(null);
  if (tracked.length === 0) return null;
  return (
    <FloatingCard id="quests" title="Quests" count={tracked.length} className="quest-card" inicial={{ right: 8, top: 64 }}>
      <ul data-testid="quest-tracker">
        {tracked.map((t) => {
          const alvo = separaFeita(t.missionName);
          return (
          <li key={`${t.questId}-${t.missionId}`} className="qt-row">
            <div className="qt-info" onClick={() => setAberta(aberta === t.missionId ? null : t.missionId)}>
              <small title={t.questName}>{t.questName}</small>
              <b title={t.missionName}>{alvo.nome}{alvo.feita && <em className="ql-ok"> ✓</em>}</b>
              <span className={aberta === t.missionId ? "aberta" : ""}>{t.description}</span>
            </div>
            <button type="button" className="qt-off" title="Parar de rastrear" onClick={() => session.toggleTrackedMission(t.missionId)}>✕</button>
          </li>
          );
        })}
      </ul>
    </FloatingCard>
  );
}
