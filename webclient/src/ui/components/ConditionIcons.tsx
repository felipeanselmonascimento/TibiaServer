import type { GameSession } from "@/core/game/GameSession";
import { CONDITION_ICONS } from "@/core/game/PlayerConditions";

/** arte 9x9 do OTClient, desenhada em 2x (18 px) para o dedo enxergar */
const ART = `${import.meta.env.BASE_URL}ui/states/`;
if (typeof Image !== "undefined") for (const c of CONDITION_ICONS) new Image().src = `${ART}${c.art}.png`;

/**
 * Fileira de icones de condicao do jogador, do lado da vida e da mana como no client:
 * protection zone, combate, fogo, veneno, paralisia, magic shield e o resto do 0xA2.
 */
export function ConditionIcons({ session }: { session: GameSession }) {
  const conditions = session.player.conditions;
  if (!conditions.length) return null;
  return (
    <div className="cond-icons" data-testid="condition-icons">
      {conditions.map((c) => (
        <img key={c.key} src={`${ART}${c.art}.png`} alt={c.label} title={c.label} data-cond={c.key} draggable={false} />
      ))}
    </div>
  );
}
