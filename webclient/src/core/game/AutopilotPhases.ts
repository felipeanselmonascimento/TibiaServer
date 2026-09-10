/**
 * Fases do autopilot, como o servidor as manda no opcode 118
 * (`scripts/systems/autopilot.lua`): parado -> preparo -> caçada.
 *
 * O preparo termina no TELEPORTE: o servidor monta a copia da area
 * ("preparando a hunt 40%") e so' entao poe o personagem la' dentro, ja' no meio
 * dos bichos. Por isso a passagem de uma fase de preparo para "hunt" e' o
 * instante de chegada — e' nele que a UI tira as janelas da frente.
 */
export const PRE_HUNT_PHASES: ReadonlySet<string> = new Set(["loading", "start", "shop", "travel"]);

/** true so' na CHEGADA; hunt <-> loot <-> flee nao contam (a caçada ja' estava rolando) */
export function arrivedAtHunt(before: string, now: string): boolean {
  return now === "hunt" && PRE_HUNT_PHASES.has(before);
}
