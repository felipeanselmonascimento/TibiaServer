import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Direction } from "@/core/game/Position";
import { PREY_BONUS_NAMES, PreyState, formatPreyTime } from "@/core/game/Prey";
import { OutfitPreview } from "./OutfitWindow";
import { InkFit } from "./InkFit";
import { FloatingCard, useCountdown } from "./FloatingCard";

/** grade vai de 1 a 10 (duas fileiras de 5 no client de PC); aqui cabe so' o numero */
function Grade({ n }: { n: number }) {
  return <span className="prey-track-grade" title={`${n} de 10 estrelas`}>★{n}</span>;
}

function Linha({ slot, scene }: { slot: { id: number; monster: { name: string; outfit: import("@/core/game/Outfit").Outfit } | null; bonus: { type: number; value: number; grade: number } | null; timeLeft: number }; scene: MapScene }) {
  // o servidor manda o tempo de vez em quando; aqui ele anda sozinho no meio
  const resta = useCountdown(slot.timeLeft);
  return (
    <li>
      <InkFit className="tracker-art" key={slot.monster?.name ?? slot.id}>
        {slot.monster && <OutfitPreview scene={scene} outfit={slot.monster.outfit} mounted={false} walking={false} direction={Direction.South} scale={1} animate={false} />}
      </InkFit>
      <div className="tracker-info">
        <b>{slot.monster?.name ?? "—"}</b>
        <small>
          {PREY_BONUS_NAMES[slot.bonus?.type ?? -1] ?? "sem bônus"}
          {slot.bonus ? <> +{slot.bonus.value}% <Grade n={slot.bonus.grade} /></> : null}
        </small>
      </div>
      <span className="tracker-kills" data-testid={`prey-track-time-${slot.id}`}>{formatPreyTime(resta)}</span>
    </li>
  );
}

/**
 * Prey ATIVA numa janelinha sobre o mapa: o bicho, o bonus (tipo, valor e grade) e
 * o tempo que falta, contado de segundo em segundo. Some quando nenhum slot esta'
 * ativo — e' so' um espelho do que a janela de prey mostra.
 */
export function PreyTrackerPanel({ session, scene }: { session: GameSession; scene: MapScene }) {
  const ativos = session.prey.slots.filter((s) => s.state === PreyState.Active && s.monster);
  if (ativos.length === 0) return null;
  return (
    <FloatingCard id="prey" title="Prey" count={ativos.length} inicial={{ left: 8, bottom: 8 }}>
      <ul data-testid="prey-tracker">
        {ativos.map((s) => <Linha key={s.id} slot={s} scene={scene} />)}
      </ul>
    </FloatingCard>
  );
}
