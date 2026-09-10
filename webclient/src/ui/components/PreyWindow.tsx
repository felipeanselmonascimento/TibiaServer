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
export function PreyWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const prey = session.prey;
  const wildcards = session.player.resources.get(ResourceType.PreyWildcards) ?? 0;
  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closePrey(); }}>
      <section className="panel-box outfit-window prey-window" data-testid="prey-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Prey</span>
          <span className="prey-costs">
            <i data-testid="prey-wildcards"><b>{wildcards}</b> wildcards</i>
            <i>lista <b>{prey.rerollPrice}</b> gp</i>
            <i>bonus <b>{prey.bonusRerollWildcards}</b> wc</i>
            <i>qualquer <b>{prey.listAllWildcards}</b> wc</i>
          </span>
          <span className="spacer" />
          <button type="button" title="Fechar" onClick={() => session.closePrey()}>×</button>
        </header>
        <div className="prey-slots">
          {prey.slots.map((s) => <PreySlotCard key={s.id} slot={s} session={session} scene={scene} wildcards={wildcards} />)}
        </div>
        <footer className="outfit-footer">
          <button type="button" onClick={() => session.closePrey()}>Fechar</button>
        </footer>
      </section>
    </div>
  );
}

function Stars({ n }: { n: number }) {
  return <span className="prey-stars" title={`${n} estrelas`}>{"★".repeat(Math.max(0, Math.min(5, n)))}{"☆".repeat(Math.max(0, 5 - n))}</span>;
}

function PreySlotCard({ slot, session, scene, wildcards }: { slot: PreySlot; session: GameSession; scene: MapScene; wildcards: number }) {
  const [picked, setPicked] = useState<number | null>(null);
  const [filter, setFilter] = useState("");
  const act = (action: number, index = 0) => session.preyAction(slot.id, action, index);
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
          {canonical(slot) && <button type="button" title={`Nova lista (${session.prey.rerollPrice} gp)`} onClick={() => act(PreyAction.ListReroll)}>Nova lista</button>}
          {slot.state === PreyState.Active && <button type="button" title={`Novo bonus (${session.prey.bonusRerollWildcards} wildcards)`} disabled={wildcards < session.prey.bonusRerollWildcards} onClick={() => act(PreyAction.BonusReroll)}>Novo bonus</button>}
          {canonical(slot) && <button type="button" title={`Escolher qualquer criatura (${session.prey.listAllWildcards} wildcards)`} disabled={wildcards < session.prey.listAllWildcards} onClick={() => act(PreyAction.ListAllCards)}>Qualquer criatura</button>}
          {slot.state === PreyState.Active && (
            <label title="Ao acabar o tempo, o servidor sorteia de novo sozinho">
              <input type="checkbox" checked={slot.option === PreyOption.AutomaticReroll} onChange={(e) => act(PreyAction.Option, e.target.checked ? PreyOption.AutomaticReroll : PreyOption.None)} /> auto
            </label>
          )}
          {slot.state === PreyState.Active && (
            <label title="Trava a prey (nao expira)">
              <input type="checkbox" checked={slot.option === PreyOption.Locked} onChange={(e) => act(PreyAction.Option, e.target.checked ? PreyOption.Locked : PreyOption.None)} /> travar
            </label>
          )}
        </div>
      )}
    </div>
  );
}
