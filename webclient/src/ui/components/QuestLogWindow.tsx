import { useEffect, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";

/**
 * Quest log (0xF0 -> 0xF1): lista de quests a esquerda (concluidas em verde), missoes
 * da quest escolhida e a descricao da missao. A caixa de cada missao liga/desliga o
 * rastreio (0xD0) — o servidor devolve a lista inteira e o painel do tracker segue.
 */
export function QuestLogWindow({ session }: { session: GameSession }) {
  const log = session.questLog;
  const [questId, setQuestId] = useState<number | null>(null);
  const [missionId, setMissionId] = useState<number | null>(null);
  const [filter, setFilter] = useState("");
  const [onlyOpen, setOnlyOpen] = useState(false);

  // pede as missoes da quest escolhida (uma vez por quest; o 0xF1 e' por quest)
  useEffect(() => {
    if (questId !== null && !log.lines.has(questId)) session.requestQuestLine(questId);
  }, [questId, log, session]);

  const q = filter.trim().toLowerCase();
  const quests = log.quests.filter((e) => (!q || e.name.toLowerCase().includes(q)) && (!onlyOpen || !e.completed));
  const missions = questId !== null ? log.lines.get(questId) : undefined;
  const mission = missions?.find((m) => m.id === missionId) ?? missions?.[0] ?? null;

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeQuestLog(); }}>
      <section className="panel-box outfit-window questlog-window" data-testid="questlog-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Quest Log</span>
          <span className="muted">{log.quests.filter((e) => e.completed).length}/{log.quests.length} concluidas</span>
          <span className="spacer" />
          <button type="button" title="Fechar" onClick={() => session.closeQuestLog()}>×</button>
        </header>
        <div className="questlog-body">
          <div className="questlog-quests">
            <input className="outfit-filter" placeholder="filtrar..." value={filter} onChange={(e) => setFilter(e.target.value)} />
            <label className="muted" style={{ fontSize: 12 }}><input type="checkbox" checked={onlyOpen} onChange={(e) => setOnlyOpen(e.target.checked)} /> so' em andamento</label>
            <ul className="outfit-list" data-testid="questlog-list">
              {quests.map((e) => (
                <li key={e.id} className={`${questId === e.id ? "selected" : ""} ${e.completed ? "done" : ""}`} onClick={() => { setQuestId(e.id); setMissionId(null); }}>
                  <span>{e.name}</span>
                  {e.completed && <span className="muted">✓</span>}
                </li>
              ))}
              {quests.length === 0 && <li className="muted">{log.quests.length === 0 ? "nenhuma quest iniciada" : "nada casa com o filtro"}</li>}
            </ul>
          </div>
          <div className="questlog-right">
            <ul className="questlog-missions" data-testid="questlog-missions">
              {questId === null && <li className="muted">escolha uma quest</li>}
              {questId !== null && !missions && <li className="muted">carregando...</li>}
              {missions?.map((m) => (
                <li key={m.id} className={mission?.id === m.id ? "selected" : ""} onClick={() => setMissionId(m.id)}>
                  <input type="checkbox" title="Mostrar no quest tracker" checked={log.isTracked(m.id)} onChange={() => session.toggleTrackedMission(m.id)} onClick={(e) => e.stopPropagation()} />
                  <span>{m.name}</span>
                </li>
              ))}
              {missions && missions.length === 0 && <li className="muted">sem missoes iniciadas</li>}
            </ul>
            <div className="questlog-desc" data-testid="questlog-desc">{mission?.description ?? ""}</div>
          </div>
        </div>
        <footer className="outfit-footer">
          <span className="muted" style={{ fontSize: 11, marginRight: "auto" }}>tracker: {log.tracked.length} rastreadas, {log.remainingSlots} vagas</span>
          <button type="button" onClick={() => session.closeQuestLog()}>Fechar</button>
        </footer>
      </section>
    </div>
  );
}
