/**
 * Icones de condicao do jogador (0xA2). O servidor manda um u64 em que cada bit e' um
 * `PlayerIcon` do Canary (`src/enums/player_icons.hpp`), e a arte e' a mesma do nosso
 * OTClient (`client/data/images/game/states/`, copiada para `public/ui/states/`).
 *
 * O Canary NAO tem bit de fome: o `PlayerStates.Hungry = -1` do client e' um estado
 * derivado — o skills.lua chama `onHungryChange(player, regenerationTime > 0)` a cada
 * 0xA0, ou seja, fome = tempo de regeneracao (comida) zerado. Aqui e' igual: o icone
 * entra por ultimo na fileira (moveHungryToLast do topbar) quando `regenerationTime == 0`.
 */
export interface ConditionIcon {
  /** posicao do bit no u64 do 0xA2 (= valor do enum PlayerIcon do Canary) */
  bit: number;
  /** id estavel para teste/DOM */
  key: string;
  /** arquivo em public/ui/states/ */
  art: string;
  label: string;
}

export const CONDITION_ICONS: readonly ConditionIcon[] = [
  { bit: 0, key: "poison", art: "poisoned", label: "Envenenado" },
  { bit: 1, key: "burn", art: "burning", label: "Queimando" },
  { bit: 2, key: "energy", art: "electrified", label: "Eletrificado" },
  { bit: 3, key: "drunk", art: "drunk", label: "Bebado" },
  { bit: 4, key: "manashield", art: "magic_shield", label: "Protegido por magic shield" },
  { bit: 5, key: "paralyze", art: "slowed", label: "Paralisado" },
  { bit: 6, key: "haste", art: "haste", label: "Acelerado" },
  { bit: 7, key: "swords", art: "logout_block", label: "Em combate: nao pode deslogar" },
  { bit: 8, key: "drowning", art: "drowning", label: "Afogando" },
  { bit: 9, key: "freezing", art: "freezing", label: "Congelando" },
  { bit: 10, key: "dazzled", art: "dazzled", label: "Ofuscado" },
  { bit: 11, key: "cursed", art: "cursed", label: "Amaldicoado" },
  { bit: 12, key: "partybuff", art: "strengthened", label: "Fortalecido pela party" },
  { bit: 13, key: "pzblock", art: "protection_zone_block", label: "Nao pode deslogar nem entrar em protection zone" },
  { bit: 14, key: "pz", art: "protection_zone", label: "Dentro de uma protection zone" },
  { bit: 15, key: "bleeding", art: "bleeding", label: "Sangrando" },
  { bit: 16, key: "lesserhex", art: "sufferringlesserhex", label: "Sob lesser hex" },
  { bit: 17, key: "intensehex", art: "sufferringintenserhex", label: "Sob intense hex" },
  { bit: 18, key: "greaterhex", art: "sufferringgreaterhex", label: "Sob greater hex" },
  { bit: 19, key: "rooted", art: "rooted", label: "Enraizado" },
  { bit: 20, key: "feared", art: "feared", label: "Amedrontado" },
  { bit: 21, key: "goshnar1", art: "cursei", label: "Maldicao de Goshnar I" },
  { bit: 22, key: "goshnar2", art: "curseii", label: "Maldicao de Goshnar II" },
  { bit: 23, key: "goshnar3", art: "curseiii", label: "Maldicao de Goshnar III" },
  { bit: 24, key: "goshnar4", art: "curseiv", label: "Maldicao de Goshnar IV" },
  { bit: 25, key: "goshnar5", art: "cursev", label: "Maldicao de Goshnar V" },
  // o Icons do OTClient nao tem entrada para o magic shield novo: aqui ele reusa a mesma arte
  { bit: 26, key: "newmanashield", art: "magic_shield", label: "Protegido por magic shield" },
  { bit: 27, key: "agony", art: "agony", label: "Em agonia" },
  { bit: 28, key: "powerless", art: "sufferringpowerless", label: "Sem forcas" },
  { bit: 29, key: "mentor", art: "mentored", label: "Mentor por perto" },
];

/** fome: nao e' bit do 0xA2, e' `regenerationTime == 0` no 0xA0 (bit -1 = "nenhum") */
export const HUNGRY_ICON: ConditionIcon = { bit: -1, key: "hungry", art: "hungry", label: "Voce esta com fome" };

/** os icones acesos, na ordem do bit (a mesma do client oficial); a fome vai por ultimo */
export function conditionsOf(states: bigint, hungry = false): ConditionIcon[] {
  const on = CONDITION_ICONS.filter((c) => (states & (1n << BigInt(c.bit))) !== 0n);
  return hungry ? [...on, HUNGRY_ICON] : on;
}
