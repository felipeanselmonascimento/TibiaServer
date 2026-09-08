// GERADO por tools/gen_helper_training_ids.py -- NAO editar a mao.
// Fontes: items.xml (type=dummy), exercise_training_weapons.lua (exerciseWeaponsTable)
// e spell:name(...) dos scripts de spells do servidor (stances que existem de fato).

/** exercise dummies (id de item) que o Auto Training procura no chao */
export const EXERCISE_DUMMIES: number[] = [28558, 28559, 28560, 28561, 28562, 28563, 28564, 28565, 54304, 54330, 54411, 54420, 54808, 54890, 54946, 54981, 54993, 55100, 55106, 55113, 55115];

/** exercise weapons: id do item -> skill que treina (constante do servidor) */
export const EXERCISE_WEAPONS: Record<number, string> = {
  28540: "SKILL_SWORD",
  28541: "SKILL_AXE",
  28542: "SKILL_CLUB",
  28543: "SKILL_DISTANCE",
  28544: "SKILL_MAGLEVEL",
  28545: "SKILL_MAGLEVEL",
  28552: "SKILL_SWORD",
  28553: "SKILL_AXE",
  28554: "SKILL_CLUB",
  28555: "SKILL_DISTANCE",
  28556: "SKILL_MAGLEVEL",
  28557: "SKILL_MAGLEVEL",
  35279: "SKILL_SWORD",
  35280: "SKILL_AXE",
  35281: "SKILL_CLUB",
  35282: "SKILL_DISTANCE",
  35283: "SKILL_MAGLEVEL",
  35284: "SKILL_MAGLEVEL",
  35285: "SKILL_SWORD",
  35286: "SKILL_AXE",
  35287: "SKILL_CLUB",
  35288: "SKILL_DISTANCE",
  35289: "SKILL_MAGLEVEL",
  35290: "SKILL_MAGLEVEL",
  44064: "SKILL_SHIELD",
  44065: "SKILL_SHIELD",
  44066: "SKILL_SHIELD",
  44067: "SKILL_SHIELD",
  50292: "SKILL_FIST",
  50293: "SKILL_FIST",
  50294: "SKILL_FIST",
  50295: "SKILL_FIST",
};

/** spells de Stance/Aura do painel do shooter, por vocacao promovida (helper.lua var_0_49) */
export const STANCE_NAMES: Record<number, string[]> = {
  5: ["Master of Decay", "Master of Flames", "Master of Thunder", "Aura of Sapped Strength", "Aura of Exposed Weakness"],
  6: ["Elemental Synthesis", "Shared Conservation"],
  7: ["Sharpshooter", "Divine Defiance"],
  8: ["Protector", "Blood Rage"],
  9: ["Virtue of Harmony", "Virtue of Justice", "Virtue of Sustain"],
};

/** stances que o servidor conhece (spell:name nos scripts); as outras sao do RubinOT e ainda nao existem aqui */
export const STANCES_ON_SERVER: string[] = ["Blood Rage", "Protector", "Sharpshooter", "Virtue of Harmony", "Virtue of Justice", "Virtue of Sustain"];
