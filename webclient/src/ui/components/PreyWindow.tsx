import { useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Direction } from "@/core/game/Position";
import { PREY_BONUS_NAMES, PreyAction, PreyOption, PreyState, formatPreyTime, preyBonusText, type PreySlot } from "@/core/game/Prey";
import { ResourceType } from "@/core/game/LocalPlayer";
import { OutfitPreview } from "./OutfitWindow";
import { InkFit } from "./InkFit";

/**
 * Janela de prey (0xE8/0xE9 -> 0xEB): 3 slots. Ativo mostra o monstro, o bonus (tipo,
 * valor, estrelas) e o tempo; selecao mostra os 9 candidatos; "list all" pede a lista
 * do bestiario (wildcards). Precos vem do 0xE9; wildcards do resource balance (tipo 10).
 */
/** o que a confirmacao pergunta antes de gastar (o client de PC pergunta em TODAS) */
export interface PreyConfirm { title: string; text: string; ok(): void }

export function PreyWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const prey = session.prey;
  const wildcards = session.player.resources.get(ResourceType.PreyWildcards) ?? 0;
  // o mesmo dinheiro que o client de PC conta na compra: banco + o que esta' com voce
  const ouro = (session.player.resources.get(ResourceType.BankBalance) ?? 0) + (session.player.resources.get(ResourceType.GoldEquipped) ?? 0);
  const [confirm, setConfirm] = useState<PreyConfirm | null>(null);
  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closePrey(); }}>
      <section className="panel-box outfit-window prey-window" data-testid="prey-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Prey</span>
          <span className="prey-costs">
            <i data-testid="prey-gold"><b>{ouro.toLocaleString("pt-BR")}</b> gp</i>
            <i data-testid="prey-wildcards"><b>{wildcards}</b> wildcards</i>
            <i>lista <b>{prey.rerollPrice}</b> gp</i>
            <i>bonus <b>{prey.bonusRerollWildcards}</b> wc</i>
            <i>qualquer <b>{prey.listAllWildcards}</b> wc</i>
          </span>
          <span className="spacer" />
          <button type="button" title="Fechar" onClick={() => session.closePrey()}>×</button>
        </header>
        {/* o rolavel e' o PAI: assim a fileira tem a altura do maior cartao (os tres ficam
            iguais) sem ninguem ser espremido — esticado dentro de uma caixa baixa, o
            conteudo vazava para fora da moldura */}
        <div className="prey-scroll">
        <div className="prey-slots">
          {prey.slots.map((s) => <PreySlotCard key={s.id} slot={s} session={session} scene={scene} wildcards={wildcards} ouro={ouro} ask={setConfirm} />)}
        </div>
        </div>
        <footer className="outfit-footer">
          <button type="button" onClick={() => session.closePrey()}>Fechar</button>
        </footer>
        {/* nada e' gasto sem perguntar — e' o que o client de PC faz em toda acao paga */}
        {confirm && (
          <div className="prey-confirm" data-testid="prey-confirm">
            <div className="prey-confirm-box">
              <b>{confirm.title}</b>
              <p>{confirm.text}</p>
              <div className="acoes">
                <button type="button" className="btn-ok" data-testid="prey-confirm-ok" onClick={() => { confirm.ok(); setConfirm(null); }}>Sim</button>
                <button type="button" data-testid="prey-confirm-no" onClick={() => setConfirm(null)}>Não</button>
              </div>
            </div>
          </div>
        )}
      </section>
    </div>
  );
}

/** grade do bonus vai de 1 a 10 — no client de PC sao DUAS fileiras de 5 estrelas */
const MAX_GRADE = 10;
function Stars({ n }: { n: number }) {
  const cheias = Math.max(0, Math.min(MAX_GRADE, n));
  return <span className="prey-stars" title={`${cheias} de ${MAX_GRADE} estrelas`}>{"★".repeat(cheias)}{"☆".repeat(MAX_GRADE - cheias)}</span>;
}

function PreySlotCard({ slot, session, scene, wildcards, ouro, ask }: { slot: PreySlot; session: GameSession; scene: MapScene; wildcards: number; ouro: number; ask(c: PreyConfirm): void }) {
  const [picked, setPicked] = useState<number | null>(null);
  const [filter, setFilter] = useState("");
  const act = (action: number, index = 0) => session.preyAction(slot.id, action, index);
  const prey = session.prey;
  const gratis = formatPreyTime(slot.nextFreeReroll) === "Free";
  const n = (v: number) => v.toLocaleString("pt-BR");
  /** confirmacao de wildcards, com o texto do client de PC */
  const pedirWildcards = (custo: number, faz: () => void) => ask({
    title: "Prey Wildcards",
    text: `Usar ${custo} das suas ${wildcards} Prey Wildcards?`,
    ok: faz,
  });
  const races = scene.races;
  /**
   * Onde as acoes de lista aparecem. Antes era so' Active/Inactive: escolhendo o
   * monstro sobrava so' o "Escolher", sem como pedir outra lista nem abrir a lista
   * completa — e' a opcao que faltava em relacao ao client oficial, onde os dois
   * botoes seguem la' durante a escolha.
   */
  const canonical = (s: PreySlot) => s.state === PreyState.Active || s.state === PreyState.Inactive
    || s.state === PreyState.Selection || s.state === PreyState.SelectionChangeMonster;
  return (
    <div className={`prey-slot prey-state-${slot.state}`} data-testid={`prey-slot-${slot.id}`} data-state={slot.state}>
      <div className="prey-slot-title">Slot {slot.id + 1} <span className="muted">{formatPreyTime(slot.nextFreeReroll) === "Free" ? "reroll gratis" : `gratis em ${formatPreyTime(slot.nextFreeReroll)}`}</span></div>
      {slot.state === PreyState.Locked && (
        <div className="prey-locked muted">{slot.unlockState ? "Slot bloqueado — desbloqueie na loja." : "Slot bloqueado (premium)."}</div>
      )}
      {slot.state === PreyState.Inactive && (
        <div className="prey-inactive muted">Nenhuma prey ativa.</div>
      )}
      {slot.state === PreyState.Active && slot.monster && (
        <div className="prey-active">
          <div className="prey-monster">
            {/* InkFit: sem ele um bicho de 1 tile fica minusculo dentro do quadro de 64 */}
            <InkFit className="prey-art big" key={slot.monster.name}>
              <OutfitPreview scene={scene} outfit={slot.monster.outfit} mounted={false} walking={false} direction={Direction.South} scale={1} />
            </InkFit>
            <b>{slot.monster.name}</b>
          </div>
          <div className="prey-bonus">
            <b>{PREY_BONUS_NAMES[slot.bonus?.type ?? -1] ?? "None"}</b> <Stars n={slot.bonus?.grade ?? 0} />
            <div className="muted">{preyBonusText(slot.bonus)}</div>
            <div>tempo restante: <b data-testid={`prey-time-${slot.id}`}>{formatPreyTime(slot.timeLeft)}</b></div>
          </div>
        </div>
      )}
      {(slot.state === PreyState.Selection || slot.state === PreyState.SelectionChangeMonster) && (
        <div className="prey-selection">
          {slot.bonus && <div className="muted">bonus: <b>{PREY_BONUS_NAMES[slot.bonus.type]}</b> <Stars n={slot.bonus.grade} /></div>}
          <div className="prey-candidates">
            {slot.monsters.map((m, i) => (
              <button type="button" key={i} className={picked === i ? "on" : ""} title={m.name} onClick={() => setPicked(i)}>
                <InkFit className="prey-art" key={m.name}>
                  <OutfitPreview scene={scene} outfit={m.outfit} mounted={false} walking={false} direction={Direction.South} scale={1} />
                </InkFit>
                <span>{m.name}</span>
              </button>
            ))}
          </div>
          <button type="button" className="btn-ok" disabled={picked === null} onClick={() => { if (picked !== null) act(PreyAction.MonsterSelection, picked); }}>Escolher</button>
        </div>
      )}
      {(slot.state === PreyState.ListSelection || slot.state === PreyState.WildcardSelection) && (
        <div className="prey-selection">
          <input className="outfit-filter" placeholder="filtrar criatura..." value={filter} onChange={(e) => setFilter(e.target.value)} />
          <ul className="outfit-list prey-racelist">
            {slot.raceIds.map((id) => ({ id, name: races.nameOf(id) })).filter((r) => !filter || r.name.toLowerCase().includes(filter.toLowerCase())).map((r) => (
              <li key={r.id} className={picked === r.id ? "selected" : ""} onClick={() => setPicked(r.id)}>{r.name}</li>
            ))}
          </ul>
          <button type="button" className="btn-ok" disabled={picked === null} onClick={() => { if (picked !== null) act(PreyAction.ListAllSelection, picked); }}>Escolher</button>
        </div>
      )}
      {slot.state !== PreyState.Locked && (
        <div className="prey-actions">
          {/* os tres botoes pagos numa GRADE de colunas iguais: no flex-wrap antigo cada um
              tinha uma largura e o checkbox subia para o meio da fileira, ao lado do botao
              alto — era o "meio feio" da foto */}
          <div className="prey-buttons">
            {canonical(slot) && (
              <button type="button" disabled={!gratis && ouro < prey.rerollPrice}
                data-testid={`prey-reroll-${slot.id}`}
                title={gratis ? "Sortear outra lista de criaturas (grátis)" : `Sortear outra lista de criaturas por ${n(prey.rerollPrice)} gp`}
                onClick={() => ask({
                  title: "Nova lista",
                  text: gratis ? "Usar o reroll grátis da lista?" : `Gastar ${n(prey.rerollPrice)} gp em uma nova lista?
Você tem ${n(ouro)} gp.`,
                  ok: () => act(PreyAction.ListReroll),
                })}><span>Nova lista</span><i className={gratis ? "free" : ""}>{gratis ? "grátis" : `${n(prey.rerollPrice)} gp`}</i></button>
            )}
            {slot.state === PreyState.Active && (
              <button type="button" disabled={wildcards < prey.bonusRerollWildcards}
                data-testid={`prey-bonus-${slot.id}`}
                title={`Sortear outro bônus por ${prey.bonusRerollWildcards} Prey Wildcards`}
                onClick={() => pedirWildcards(prey.bonusRerollWildcards, () => act(PreyAction.BonusReroll))}><span>Novo bônus</span><i>{prey.bonusRerollWildcards} wc</i></button>
            )}
            {canonical(slot) && (
              <button type="button" disabled={wildcards < prey.listAllWildcards}
                data-testid={`prey-listall-${slot.id}`}
                title={`Escolher qualquer criatura do bestiário por ${prey.listAllWildcards} Prey Wildcards`}
                onClick={() => pedirWildcards(prey.listAllWildcards, () => act(PreyAction.ListAllCards))}><span>Qualquer criatura</span><i>{prey.listAllWildcards} wc</i></button>
            )}
          </div>
          {slot.state === PreyState.Active && (
            <div className="prey-toggles">
              <label className="prey-toggle" title="A cada disparo, 1 Prey Wildcard é consumida">
                <input type="checkbox" data-testid={`prey-auto-${slot.id}`} checked={slot.option === PreyOption.AutomaticReroll}
                  onChange={(e) => {
                    if (!e.target.checked) { act(PreyAction.Option, PreyOption.None); return; }
                    ask({
                      title: "Prey Wildcards",
                      text: `Ligar o reroll automático de bônus?
Cada vez que ele disparar, 1 Prey Wildcard é consumida.`,
                      ok: () => act(PreyAction.Option, PreyOption.AutomaticReroll),
                    });
                  }} />
                <span className="prey-switch" aria-hidden="true" />
                <span className="prey-toggle-text">Reroll automático</span>
                <i>1 wc</i>
              </label>
              <label className="prey-toggle" title="A cada disparo, 5 Prey Wildcards são consumidas">
                <input type="checkbox" data-testid={`prey-lock-${slot.id}`} checked={slot.option === PreyOption.Locked}
                  onChange={(e) => {
                    if (!e.target.checked) { act(PreyAction.Option, PreyOption.None); return; }
                    ask({
                      title: "Prey Wildcards",
                      text: `Ligar o Lock Prey?
Cada vez que ele disparar, 5 Prey Wildcards são consumidas.`,
                      ok: () => act(PreyAction.Option, PreyOption.Locked),
                    });
                  }} />
                <span className="prey-switch" aria-hidden="true" />
                <span className="prey-toggle-text">Lock prey</span>
                <i>5 wc</i>
              </label>
            </div>
          )}
        </div>
      )}
    </div>
  );
}
