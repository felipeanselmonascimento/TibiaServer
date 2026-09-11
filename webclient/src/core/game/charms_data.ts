// GERADO por tools/gen_charm_catalog.py a partir de
// server/data/scripts/systems/bestiary_charms.lua — NAO editar na mao.
//
// O 0xD8 manda so' id/tier/criatura; nome, efeito, chance e preco sao do cliente.
// `points` e' o custo para subir para o tier seguinte: charm points nos MAJOR,
// echoes nos MINOR (IOBestiary::sendBuyCharmRune).

export interface CharmInfo {
  id: number;
  name: string;
  major: boolean;
  kind: "offensive" | "defensive" | "passive";
  /** em portugues, para a janela */
  description: string;
  /** chance por tier (1..3), em %; alguns charms usam a casa decimal */
  chance: number[];
  /** custo de cada tier: charm points (major) ou echoes (minor) */
  points: number[];
}

export const CHARMS: CharmInfo[] = [
  { id: 0, name: "Wound", major: true, kind: "offensive", chance: [5, 10, 11], points: [240, 360, 1200], description: "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano físico, uma vez." },
  { id: 1, name: "Enflame", major: true, kind: "offensive", chance: [5, 10, 11], points: [400, 600, 2000], description: "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano de fogo, uma vez." },
  { id: 2, name: "Poison", major: true, kind: "offensive", chance: [5, 10, 11], points: [240, 360, 1200], description: "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano de terra, uma vez." },
  { id: 3, name: "Freeze", major: true, kind: "offensive", chance: [5, 10, 11], points: [320, 480, 1600], description: "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano de gelo, uma vez." },
  { id: 4, name: "Zap", major: true, kind: "offensive", chance: [5, 10, 11], points: [320, 480, 1600], description: "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano de energia, uma vez." },
  { id: 5, name: "Curse", major: true, kind: "offensive", chance: [5, 10, 11], points: [360, 540, 1800], description: "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano de morte, uma vez." },
  { id: 6, name: "Cripple", major: false, kind: "offensive", chance: [6, 9, 12], points: [100, 150, 225], description: "Aleija a criatura com certa chance e a paralisa por 10 segundos." },
  { id: 7, name: "Parry", major: true, kind: "defensive", chance: [5, 10, 11], points: [400, 600, 2000], description: "Com certa chance, todo o dano que você recebe volta para quem atacou." },
  { id: 8, name: "Dodge", major: true, kind: "defensive", chance: [5, 10, 11], points: [240, 360, 1200], description: "Com certa chance, esquiva do ataque e você não recebe dano nenhum." },
  { id: 9, name: "Adrenaline Burst", major: false, kind: "defensive", chance: [6, 9, 12], points: [100, 150, 225], description: "Com certa chance, ao levar um golpe a adrenalina sobe e você anda mais rápido por 10 segundos." },
  { id: 10, name: "Numb", major: false, kind: "defensive", chance: [6, 9, 12], points: [100, 150, 225], description: "Com certa chance, depois do ataque dela, entorpece a criatura e a paralisa por 10 segundos." },
  { id: 11, name: "Cleanse", major: false, kind: "defensive", chance: [6, 9, 12], points: [100, 150, 225], description: "Com certa chance, ao levar um golpe remove uma condição negativa ativa (sorteada) e te deixa imune a ela por um tempo." },
  { id: 12, name: "Bless", major: false, kind: "passive", chance: [6, 9, 12], points: [100, 150, 225], description: "Reduz em 10% a perda de skill e de experiência quando a criatura escolhida te mata." },
  { id: 13, name: "Scavenge", major: false, kind: "passive", chance: [60, 90, 120], points: [100, 150, 225], description: "Aumenta a chance de conseguir esfolar ou raspar a criatura." },
  { id: 14, name: "Gut", major: false, kind: "passive", chance: [6, 9, 12], points: [100, 150, 225], description: "Estripar a criatura rende 20% mais produtos dela." },
  { id: 15, name: "Low Blow", major: true, kind: "passive", chance: [4, 8, 9], points: [800, 1200, 4000], description: "Soma 8% de chance de crítico nos ataques com arma que tem crítico." },
  { id: 16, name: "Divine Wrath", major: true, kind: "offensive", chance: [5, 10, 11], points: [600, 900, 3000], description: "Dispara na criatura com certa chance e causa 5% da vida inicial dela como dano sagrado, uma vez." },
  { id: 17, name: "Vampiric Embrace", major: false, kind: "passive", chance: [1.6, 2.4, 3.2], points: [100, 150, 225], description: "Soma 4% de roubo de vida aos ataques, se você estiver usando equipamento com roubo de vida." },
  { id: 18, name: "Void's Call", major: false, kind: "passive", chance: [0.8, 1.2, 1.6], points: [100, 150, 225], description: "Soma 2% de roubo de mana aos ataques, se você estiver usando equipamento com roubo de mana." },
  { id: 19, name: "Savage Blow", major: true, kind: "passive", chance: [20, 40, 44], points: [800, 1200, 4000], description: "Soma dano extra de crítico nos ataques com arma que tem crítico." },
  { id: 20, name: "Fatal Hold", major: false, kind: "passive", chance: [30, 45, 60], points: [100, 150, 225], description: "Impede por 30 segundos que a criatura fuja quando estiver com pouca vida." },
  { id: 21, name: "Void Inversion", major: false, kind: "passive", chance: [20, 30, 40], points: [100, 150, 225], description: "Chance de GANHAR mana em vez de perder quando levar dano de mana drain." },
  { id: 22, name: "Carnage", major: true, kind: "offensive", chance: [10, 20, 22], points: [600, 900, 3000], description: "Matar um monstro causa dano físico nos outros ao redor, num raio pequeno." },
  { id: 23, name: "Overpower", major: true, kind: "offensive", chance: [5, 10, 11], points: [600, 900, 3000], description: "Causa dano físico com base na sua vida máxima." },
  { id: 24, name: "Overflux", major: true, kind: "offensive", chance: [5, 10, 11], points: [600, 900, 3000], description: "Causa dano físico com base na sua mana máxima." },
];
