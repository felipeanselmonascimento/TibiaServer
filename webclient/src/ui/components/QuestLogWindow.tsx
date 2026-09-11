import { useEffect, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";

/** o servidor cola "(completed)" no nome da missao; vira um ✓ em vez de texto */
export function separaFeita(nome: string): { nome: string; feita: boolean } {
  const m = /^(.*?)\s*\((completed|concluded)\)\s*$/i.exec(nome);
  return m ? { nome: m[1]!, feita: true } : { nome, feita: false };
}

/**
 * Quest log (0xF0 -> 0xF1): lista de quests a esquerda (concluidas em verde), missoes
 * da quest escolhida e a descricao da missao. A caixa de cada missao liga/desliga o
 * rastreio (0xD0) — o servidor devolve a lista inteira e o cartao do tracker segue.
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
  const feitas = log.quests.filter((e) => e.completed).length;
  const quest = questId !== null ? log.quests.find((e) => e.id === questId) : undefined;
  // O 0xD0 so' chega depois do primeiro rastreio: antes disso `remainingSlots` e' 0
  // por nao saber, nao por estar cheio — travar a caixinha nesse estado deixava o
  // jogador sem conseguir rastrear NADA. So' trava quando ha' rastreada e zero vaga.
  const sabeVagas = log.tracked.length > 0 || log.remainingSlots > 0;
  const semVaga = sabeVagas && log.remainingSlots === 0;

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeQuestLog(); }}>
      <section className="panel-box outfit-window questlog-window" data-testid="questlog-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span className="cyclo-title">Quest Log</span>
          <div className="cyclo-chips">
            <i>concluídas <b>{feitas}/{log.quests.length}</b></i>
            <i>tracker <b>{log.tracked.length}</b>{sabeVagas ? ` · ${log.remainingSlots} vagas` : ""}</i>
          </div>
          <span className="spacer" />
          <button type="button" className="cyclo-x" title="Fechar" onClick={() => session.closeQuestLog()}>×</button>
        </header>
        <div className="questlog-body">
          <div className="questlog-quests">
            <input className="outfit-filter" placeholder="filtrar..." value={filter} onChange={(e) => setFilter(e.target.value)} />
            <button type="button" className={`ql-filtro ${onlyOpen ? "on" : ""}`} onClick={() => setOnlyOpen((v) => !v)}>
              {onlyOpen ? "✓ só em andamento" : "só em andamento"}
            </button>
            <ul className="outfit-list" data-testid="questlog-list">
              {quests.map((e) => (
                <li key={e.id} className={`${questId === e.id ? "selected" : ""} ${e.completed ? "done" : ""}`} onClick={() => { setQuestId(e.id); setMissionId(null); }}>
                  <span>{e.name}</span>
                  {e.completed && <em className="ql-ok" title="concluída">✓</em>}
                </li>
              ))}
              {quests.length === 0 && <li className="muted">{log.quests.length === 0 ? "nenhuma quest iniciada" : "nada casa com o filtro"}</li>}
            </ul>
          </div>
          <div className="questlog-right">
            <h4 className="ql-titulo">{quest ? quest.name : "Missões"}</h4>
            <ul className="questlog-missions" data-testid="questlog-missions">
              {questId === null && <li className="muted">escolha uma quest à esquerda</li>}
              {questId !== null && !missions && <li className="muted">carregando...</li>}
              {missions?.map((m) => {
                const alvo = separaFeita(m.name);
                const rastreada = log.isTracked(m.id);
                return (
                  <li key={m.id} className={`${mission?.id === m.id ? "selected" : ""} ${rastreada ? "rastreada" : ""}`} onClick={() => setMissionId(m.id)}>
                    <label className="ql-track" title={rastreada ? "Parar de rastrear" : semVaga ? "Sem vaga no tracker" : "Mostrar no tracker"} onClick={(e) => e.stopPropagation()}>
                      <input type="checkbox" checked={rastreada} disabled={!rastreada && semVaga} onChange={() => session.toggleTrackedMission(m.id)} />
                      <em aria-hidden="true" />
                    </label>
                    <span>{alvo.nome}</span>
                    {alvo.feita && <em className="ql-ok" title="concluída">✓</em>}
                  </li>
                );
              })}
              {missions && missions.length === 0 && <li className="muted">sem missões iniciadas</li>}
            </ul>
            <div className="questlog-desc" data-testid="questlog-desc">
              {mission ? mission.description : <span className="muted">a descrição da missão aparece aqui</span>}
            </div>
          </div>
        </div>
        <footer className="outfit-footer">
          <span className="muted ql-dica">a caixinha de cada missão põe ela no cartão do tracker</span>
          <button type="button" onClick={() => session.closeQuestLog()}>Fechar</button>
        </footer>
      </section>
    </div>
  );
}
