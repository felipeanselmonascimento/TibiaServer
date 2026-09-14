import { describe, it, expect } from "vitest";
import { HelperEngine, type HelperHost } from "@/core/helper/HelperEngine";
import { normalizeHelperConfig, defaultHelperConfig, ignoresMonster } from "@/core/helper/HelperConfig";
import { rotateArea, countInArea, SpellCatalog } from "@/core/helper/SpellCatalog";
import { GameMap } from "@/core/game/GameMap";
import { LocalPlayer } from "@/core/game/LocalPlayer";
import { Creature, Item } from "@/core/game/Thing";
import { ThingTypes } from "@/core/assets/ThingTypes";
import type { Container } from "@/core/game/Container";
import { Direction } from "@/core/game/Position";

const things = new ThingTypes({ version: "t", objects: [[1, { g: 100 }, [], "chao"], [7643, {}, [], "ultimate health potion"], [28540, {}, [], "training sword"], [28558, {}, [], "exercise dummy"]], outfits: [], effects: [], missiles: [] });

/** mundo de mentira: jogador em (100,100,7), chao em volta, monstros onde o teste quiser */
function world() {
  const map = new GameMap();
  const player = new LocalPlayer();
  player.id = 1; player.name = "Eu"; player.position = { x: 100, y: 100, z: 7 }; player.vocation = 1; // knight
  player.stats.health = 1000; player.stats.maxHealth = 1000; player.stats.mana = 500; player.stats.maxMana = 500;
  map.setCentralPosition(player.position);
  for (let y = 95; y <= 105; y++) for (let x = 95; x <= 105; x++) map.addThing(new Item(things.get(1, 0)!), { x, y, z: 7 }, 0);
  map.addCreature(player); map.addThing(player, player.position, -1);
  const containers = new Map<number, Container>();
  const log: string[] = [];
  let now = 100000;
  const host: HelperHost = {
    now: () => now, isOnline: () => true, player, map, containers,
    say: (w) => log.push(`say ${w}`), useOnSelf: (id) => log.push(`self ${id}`), useItemById: (id) => log.push(`use ${id}`),
    useItemByIdWith: (id, t) => log.push(`usewith ${id} ${t.isCreature ? t.name : t.id}`), useItem: (i) => log.push(`useitem ${i.id}`),
    attack: (id) => { player.attackingId = id; log.push(`attack ${id}`); }, cancelAttackAndFollow: () => { player.attackingId = 0; log.push("cancel"); }, changed: () => {},
    autopilotHunting: () => hunting,
    autopilotRoute: () => route,
    autoWalkTo: (pos) => { log.push(`walk ${pos.x},${pos.y}`); return true; },
    stopWalking: () => log.push("stop"),
  };
  let hunting = false;
  let route: Array<{ x: number; y: number; z: number }> = [];
  const engine = new HelperEngine(host);
  let nextId = 10;
  const monster = (x: number, y: number, hp = 100) => {
    const c = new Creature(); c.id = nextId++; c.name = `Rato${c.id}`; c.creatureType = 1; c.healthPercent = hp; c.position = { x, y, z: 7 };
    map.addCreature(c); map.addThing(c, c.position, -1); return c;
  };
  const tick = (ms: number) => { for (let t = 0; t < ms; t += 50) { now += 50; (engine as unknown as { cycle(): void }).cycle(); } };
  return {
    engine, player, map, log, monster, tick, advance: (ms: number) => { now += ms; },
    /** liga a hunt do autopilot com uma rota (e' ela que o Helper anda entre os bichos) */
    hunt(nodes: Array<{ x: number; y: number; z: number }>) { hunting = true; route = nodes; },
  };
}

describe("HelperConfig", () => {
  it("normaliza um helper.json do .exe (campos faltando viram default, presets preservados)", () => {
    const raw = { autoTargetEnabled: true, spells: [{ percent: "70", id: 123 }], shooterProfiles: { Hunt: { spells: [{ id: 80, priority: 1 }], runes: [] } }, selectedShooterProfile: "Hunt" };
    const c = normalizeHelperConfig(raw);
    expect(c.autoTargetEnabled).toBe(true);
    expect(c.spells[0]).toEqual({ percent: 70, id: 123 });
    expect(c.spells.length).toBe(3);
    expect(c.selectedShooterProfile).toBe("Hunt");
    expect(c.shooterProfiles.Hunt!.spells[0]).toMatchObject({ id: 80, priority: 1, creatures: 1, percent: 5 });
    expect(c.shooterProfiles.Hunt!.spells.length).toBe(5);
    expect(normalizeHelperConfig(null)).toEqual(defaultHelperConfig());
  });
});

describe("SpellCatalog / areas", () => {
  it("exori e' de area (3x3) e exura ico e' de cura; vocacao knight = EK (8)", () => {
    const cat = new SpellCatalog();
    const exori = cat.spells.find((s) => s.words === "exori")!;
    expect(SpellCatalog.isOffensive(exori)).toBe(true);
    expect(SpellCatalog.isAreaSpell(exori)).toBe(true);
    expect(exori.vocations).toContain(8);
    expect(SpellCatalog.translateVocation(1)).toBe(8);
    expect(SpellCatalog.translateVocation(11)).toBe(8);
    const ico = cat.spells.find((s) => s.words === "exura ico")!;
    expect(SpellCatalog.isOffensive(ico)).toBe(false);
    expect(cat.rune(3160)?.name.toLowerCase()).toContain("ultimate healing");
  });
  it("gira a area e conta criaturas na direcao", () => {
    const wave = [[1, 1, 1], [0, 1, 0], [0, 3, 0]]; // ondinha para o norte: origem embaixo
    expect(rotateArea(wave, Direction.South)).toEqual([[0, 3, 0], [0, 1, 0], [1, 1, 1]]);
    const monsters = [{ position: { x: 100, y: 98, z: 7 }, id: 1 }, { position: { x: 100, y: 102, z: 7 }, id: 2 }];
    const sight = () => true;
    expect(countInArea({ x: 100, y: 100, z: 7 }, Direction.North, wave, monsters, false, sight)).toBe(1);
    expect(countInArea({ x: 100, y: 100, z: 7 }, Direction.South, wave, monsters, false, sight)).toBe(1);
    expect(countInArea({ x: 100, y: 100, z: 7 }, Direction.East, wave, monsters, false, sight)).toBe(0);
  });
});

describe("HelperEngine", () => {
  it("cura por spell e potion nos limites; respeita o cooldown local e a exaustao da potion", () => {
    const w = world();
    const ico = w.engine.catalog.spells.find((s) => s.words === "exura ico")!.id;
    w.player.inventory[3] = new Item(things.get(7643, 0)!); w.player.inventory[3]!.count = 5;
    w.engine.update((c) => { c.spells[0] = { id: ico, percent: 60 }; c.potions[0] = { id: 7643, percent: 40, priority: 0 }; });
    w.tick(300);
    expect(w.log).toEqual([]); // vida cheia: nada
    w.player.stats.health = 500; // 50%: spell sim, potion nao
    w.tick(300);
    expect(w.log).toEqual(["say exura ico"]);
    w.tick(2100);
    expect(w.log.length).toBeGreaterThanOrEqual(2); // o cooldown da exura ico (2 s, o mesmo que o servidor cobra) passou: fala de novo
    w.player.stats.health = 300; // 30%: potion tambem
    w.tick(250);
    expect(w.log.filter((l) => l === "self 7643").length).toBe(1);
    w.tick(500);
    expect(w.log.filter((l) => l === "self 7643").length).toBe(1); // exaustao de 1 s
    w.tick(600);
    expect(w.log.filter((l) => l === "self 7643").length).toBe(2);
  });

  it("auto target: escolhe o mais perto com linha de visao e nao reataca o mesmo alvo", () => {
    const w = world();
    w.monster(104, 100);
    const near = w.monster(101, 100);
    w.engine.update((c) => { c.autoTargetEnabled = true; c.autoTargetMode = 1; });
    w.tick(300);
    expect(w.log).toEqual([`attack ${near.id}`]);
    w.tick(600);
    expect(w.log.length).toBe(1);
  });

  it("alvo que some do mapa: larga o alvo e vai atras de outro", () => {
    const w = world();
    const alvo = w.monster(101, 100);
    w.engine.update((c) => { c.autoTargetEnabled = true; c.autoTargetMode = 1; });
    w.tick(300);
    expect(w.log).toEqual([`attack ${alvo.id}`]);

    // o bicho some da tela (morreu longe, andou para fora, foi teleportado): o servidor
    // tira do tile mas ele continua conhecido por id, com vida e a ultima posicao
    w.map.removeThing(alvo);
    expect(w.map.getCreatureById(alvo.id)).toBe(alvo);
    expect(w.map.isOnMap(alvo)).toBe(false);
    const outro = w.monster(103, 100);
    w.tick(300);

    expect(w.log).toContain("cancel"); // largou o fantasma
    expect(w.log[w.log.length - 1]).toBe(`attack ${outro.id}`);
    expect(w.engine.status.targetId).toBe(outro.id);
  });

  it("alvo que some e nao ha' outro: fica sem alvo em vez de bater no fantasma", () => {
    const w = world();
    const alvo = w.monster(101, 100);
    w.engine.update((c) => { c.autoTargetEnabled = true; c.autoTargetMode = 1; });
    w.tick(300);
    w.map.removeThing(alvo);
    w.player.attackingId = alvo.id; // o jogo ainda acha que estamos atacando
    w.tick(300);
    expect(w.log).toContain("cancel");
    expect(w.engine.status.targetId).toBe(0);
    expect(w.engine.status.targetName).toBe("");
    expect(w.log.filter((l) => l === `attack ${alvo.id}`).length).toBe(1); // nao reatacou o fantasma
  });

  it("alvo que some trava a rota? nao: ela volta a andar no tick seguinte", () => {
    const w = world();
    w.hunt([{ x: 104, y: 100, z: 7 }]);
    const alvo = w.monster(101, 100);
    w.engine.update((c) => { c.autoTargetEnabled = true; c.autoTargetMode = 1; });
    w.tick(1200);
    expect(w.log.some((l) => l.startsWith("walk "))).toBe(false); // lutando: a rota espera

    w.map.removeThing(alvo); // o bicho sumiu
    w.tick(1200);
    expect(w.log.some((l) => l.startsWith("walk "))).toBe(true); // a rota seguiu sozinha
  });

  it("shooter: exori so' com bicho na area, respeita mana, cooldown do servidor e ordem estrita", () => {
    const w = world();
    const cat = w.engine.catalog;
    const exori = cat.spells.find((s) => s.words === "exori")!;
    const hur = cat.spells.find((s) => s.words === "exori hur")!;
    w.engine.update((c) => { c.magicShooterEnabled = true; const p = c.shooterProfiles.Default!; p.spells[0]!.id = exori.id; p.spells[0]!.percent = 1; p.spells[0]!.forceCast = true; });
    w.tick(200);
    expect(w.log).toEqual([]); // sem monstro
    const m = w.monster(101, 101);
    w.tick(200);
    expect(w.log).toEqual(["say exori"]);
    // cooldown vindo do servidor (0xA4) segura a proxima
    w.player.spellCooldowns.set(exori.id, 100000 + 5000);
    w.tick(1000);
    expect(w.log.length).toBe(1);
    w.player.spellCooldowns.clear();
    w.player.stats.mana = 10; // sem mana
    w.tick(1000);
    expect(w.log.length).toBe(1);
    w.player.stats.mana = 500;
    // ordem estrita: hur (prio 1) e exori (prio 2) alternam; hur precisa de alvo
    w.player.attackingId = m.id;
    w.engine.update((c) => { c.magicShooterStrictOrder = true; const p = c.shooterProfiles.Default!; p.spells[0]!.priority = 2; p.spells[1]!.id = hur.id; p.spells[1]!.priority = 1; p.spells[1]!.percent = 1; p.spells[1]!.forceCast = true; });
    w.log.length = 0;
    // as duas sao do grupo de ataque (2 s de cooldown de grupo, que a trava local agora respeita)
    // (exori hur tem 6 s de cooldown proprio: a 2a hur so' depois disso)
    w.tick(200); w.advance(2100); w.tick(200); w.advance(4000); w.tick(200);
    expect(w.log.slice(0, 3)).toEqual(["say exori hur", "say exori", "say exori hur"]);
  });

  it("aim at target: a direcional conta pela direcao do ALVO, nao pela do personagem", () => {
    const w = world();
    const cat = w.engine.catalog;
    const wave = cat.spells.find((s) => s.words === "exevo frigo hur")!;
    const mas = cat.spells.find((s) => s.words === "exevo gran mas vis")!;
    // wave gira, anel nao: so' a primeira entra no 0xC8 e na correcao de direcao
    expect(SpellCatalog.isDirectional(wave)).toBe(true);
    expect(SpellCatalog.isDirectional(mas)).toBe(false);
    expect(cat.directionalIds).toContain(wave.id);
    expect(cat.directionalIds).not.toContain(mas.id);

    w.player.vocation = 4; // druida: exevo frigo hur e' da vocacao
    w.player.direction = Direction.North;
    w.engine.update((c) => {
      c.magicShooterEnabled = true;
      const p = c.shooterProfiles.Default!;
      p.spells[0]!.id = wave.id; p.spells[0]!.percent = 1; p.spells[0]!.creatures = 3;
    });
    w.monster(100, 102); w.monster(101, 102);
    const alvo = w.monster(100, 103);
    w.tick(300);
    expect(w.log).toEqual([]); // pack ao sul, personagem olhando ao norte, sem alvo: a onda nao pega ninguem
    w.player.attackingId = alvo.id;
    w.tick(300);
    expect(w.log).toEqual(["say exevo frigo hur"]); // com alvo ao sul, a onda aponta para la'
  });

  it("shooter e auto target desligam sozinhos em zona de protecao", () => {
    const w = world();
    w.engine.update((c) => { c.magicShooterEnabled = true; c.autoTargetEnabled = true; });
    w.player.states = 1n << 14n;
    w.tick(300);
    expect(w.engine.config.magicShooterEnabled).toBe(false);
    expect(w.engine.config.autoTargetEnabled).toBe(false);
  });

  it("exercise training: usa a arma no dummy mais perto na hora e a cada 10 s; sem dummy desliga sozinho", () => {
    const w = world();
    w.player.inventory[5] = new Item(things.get(28540, 0)!); // training sword na mao
    w.map.addThing(new Item(things.get(28558, 0)!), { x: 104, y: 100, z: 7 }, -1); // dummy a 4 SQMs
    w.map.addThing(new Item(things.get(28558, 0)!), { x: 100, y: 102, z: 7 }, -1); // e outro a 2
    expect(w.engine.exerciseWeaponsAvailable()).toEqual([{ id: 28540, count: 1, skill: "SKILL_SWORD", label: "exercise weapon de espada" }]);
    w.engine.update((c) => { c.exercise.id = 28540; });
    w.engine.setExerciseEnabled(true);
    expect(w.log).toEqual(["usewith 28540 28558"]); // na hora, como o checkbox "Enable" do .exe
    w.tick(9000);
    expect(w.log.length).toBe(1);
    w.tick(1000);
    expect(w.log.length).toBe(2); // a cada 10 s
    expect(w.engine.status.reasons.exercise).toContain("2 SQM");
    // dummies longe demais (raio 5): desliga sozinho e avisa
    w.map.removeThing(w.map.getTile({ x: 100, y: 102, z: 7 })!.things.at(-1)!);
    w.map.removeThing(w.map.getTile({ x: 104, y: 100, z: 7 })!.things.at(-1)!);
    w.tick(10000);
    expect(w.log.length).toBe(2);
    expect(w.engine.exerciseEnabled).toBe(false);
    expect(w.engine.status.log.at(-1)?.kind).toBe("warn");
    // sem a arma na mochila tambem nao liga
    w.player.inventory[5] = null;
    w.engine.setExerciseEnabled(true);
    expect(w.engine.exerciseEnabled).toBe(false);
  });

  it("stance: com o shooter ligado solta a stance do preset e renova so' depois da duracao", () => {
    const w = world(); // knight
    const cat = w.engine.catalog;
    const rage = cat.byName("Blood Rage")!;
    expect(w.engine.stancesFor().map((s) => s.name)).toEqual(["Protector", "Blood Rage"]);
    w.engine.update((c) => { c.shooterProfiles.Default!.instance = rage.id; });
    w.tick(2000);
    expect(w.log).toEqual([]); // shooter desligado: stance fica quieta
    w.engine.update((c) => { c.magicShooterEnabled = true; });
    w.tick(1000);
    expect(w.log).toEqual(["say utito tempo"]);
    expect(w.engine.stanceRemaining(rage.id)).toBeGreaterThan(8000);
    w.tick(8000);
    expect(w.log.length).toBe(1); // ativa por 10 s (CONDITION_PARAM_TICKS do blood_rage.lua)
    w.tick(2500);
    expect(w.log.length).toBe(2); // renovou
    // trocar para Protector com o shooter ligado nao e' permitido pela UI; pelo motor a nova stance sai na hora
    const prot = cat.byName("Protector")!;
    w.engine.update((c) => { c.shooterProfiles.Default!.instance = prot.id; });
    w.tick(2500); // stances dividem o grupo de suporte: 2 s depois da renovacao
    expect(w.log.at(-1)).toBe("say utamo tempo");
    expect(w.engine.stanceRemaining(rage.id)).toBe(0); // a anterior caiu
  });

  it("stance que o servidor ainda nao tem (Divine Defiance, do RubinOT) nao e' falada", () => {
    const w = world();
    w.player.vocation = 2; // paladin -> RP (7)
    const dd = w.engine.catalog.byName("Divine Defiance")!;
    expect(w.engine.stancesFor().map((s) => s.name)).toEqual(["Sharpshooter", "Divine Defiance"]);
    expect(HelperEngine.stanceOnServer(dd)).toBe(false);
    w.engine.update((c) => { c.magicShooterEnabled = true; c.shooterProfiles.Default!.instance = dd.id; });
    w.tick(3000);
    expect(w.log).toEqual([]);
    expect(w.engine.status.reasons.stance).toContain("nao existe no servidor");
  });
});

describe("nunca atacar (lista de monstros ignorados)", () => {
  it("casa nome exato sem ligar para maiusculas, e por familia com *", () => {
    expect(ignoresMonster(["Dragon"], "Dragon")).toBe(true);
    expect(ignoresMonster(["dragon"], "DRAGON")).toBe(true);
    expect(ignoresMonster([" Dragon "], "Dragon")).toBe(true);
    expect(ignoresMonster(["Dragon"], "Dragon Lord")).toBe(false);
    expect(ignoresMonster(["dragon*"], "Dragon Lord")).toBe(true);
    expect(ignoresMonster(["dragon*"], "Dragon Hatchling")).toBe(true);
    expect(ignoresMonster(["dragon*"], "Rat")).toBe(false);
    expect(ignoresMonster([], "Dragon")).toBe(false);
    expect(ignoresMonster(["Dragon"], "   ")).toBe(false);
  });

  it("a lista chega limpa do disco: sem espaco sobrando, sem repetido, sem lixo", () => {
    const c = normalizeHelperConfig({ targetIgnore: ["  Dragon  ", "dragon", "Rat", 7, null, "Fire   Elemental", ""] });
    expect(c.targetIgnore).toEqual(["Dragon", "Rat", "Fire Elemental"]);
    expect(normalizeHelperConfig({}).targetIgnore).toEqual([]);
    expect(normalizeHelperConfig({ targetIgnore: "Dragon" }).targetIgnore).toEqual([]);
  });

  it("o alvo automatico pula o monstro da lista e marca o outro, mesmo estando mais longe", () => {
    const w = world();
    const perto = w.monster(101, 100); perto.name = "Dragon";
    const longe = w.monster(104, 100); longe.name = "Rat";
    w.engine.update((c) => { c.autoTargetEnabled = true; c.autoTargetMode = 1; c.targetIgnore = ["dragon"]; });
    w.tick(300);
    expect(w.log).toEqual([`attack ${longe.id}`]);
  });

  it("so' monstro ignorado a vista: nao ataca nada e diz por que", () => {
    const w = world();
    const m = w.monster(101, 100); m.name = "Dragon Lord";
    w.engine.update((c) => { c.autoTargetEnabled = true; c.autoTargetMode = 1; c.targetIgnore = ["dragon*"]; });
    w.tick(600);
    expect(w.log).toEqual([]);
    expect(w.engine.status.targetId).toBe(0);
    expect(w.engine.status.reasons.target).toContain("ignorados");
  });

  it("monstro entra na lista DEPOIS de virar alvo: larga ele e vai para o proximo", () => {
    const w = world();
    const alvo = w.monster(101, 100); alvo.name = "Dragon";
    const outro = w.monster(103, 100); outro.name = "Rat";
    w.engine.update((c) => { c.autoTargetEnabled = true; c.autoTargetMode = 1; });
    w.tick(300);
    expect(w.log).toEqual([`attack ${alvo.id}`]);

    w.engine.update((c) => { c.targetIgnore = ["Dragon"]; });
    w.tick(600);
    expect(w.log).toContain("cancel");
    expect(w.log[w.log.length - 1]).toBe(`attack ${outro.id}`);
    expect(w.engine.status.targetId).toBe(outro.id);
  });
});

describe("hunt do autopilot liga o Helper inteiro", () => {
  it("com a hunt ligada e fora da PZ, alvo E shooter religam sozinhos no ciclo", () => {
    const w = world();
    w.engine.setEnabled(true);
    w.engine.update((c) => { c.autoTargetEnabled = false; c.magicShooterEnabled = false; });
    w.hunt([{ x: 100, y: 100, z: 7 }]);
    w.tick(300); // alvo checa a cada 250 ms, shooter a cada 100
    expect(w.engine.config.autoTargetEnabled).toBe(true);
    expect(w.engine.config.magicShooterEnabled).toBe(true);
  });
  it("sem hunt, o que o jogador desligou fica desligado", () => {
    const w = world();
    w.engine.setEnabled(true);
    w.engine.update((c) => { c.autoTargetEnabled = false; c.magicShooterEnabled = false; });
    w.tick(300);
    expect(w.engine.config.autoTargetEnabled).toBe(false);
    expect(w.engine.config.magicShooterEnabled).toBe(false);
  });
});

describe("auto haste olha os icones do 0xA2", () => {
  const hasteId = () => new SpellCatalog().byName("Haste")!.id;
  it("paralisado (bit 5) relanca a haste na hora, sem esperar a duracao da magia", () => {
    const w = world();
    w.engine.setEnabled(true);
    w.engine.update((c) => { c.haste = [{ enabled: true, safecast: false, id: hasteId() }]; });
    w.tick(600);
    expect(w.log.filter((l) => l === "say utani hur").length).toBe(1);
    w.player.states = 1n << 6n; // icone de haste aceso: nada a fazer
    w.tick(2000);
    expect(w.log.filter((l) => l === "say utani hur").length).toBe(1);
    w.player.states = 1n << 5n; // paralisado: o servidor tirou a haste
    w.tick(600);
    expect(w.log.filter((l) => l === "say utani hur").length).toBe(2);
  });
  it("sem icone nenhum vale a regra antiga: espera a duracao antes de relancar", () => {
    const w = world();
    w.engine.setEnabled(true);
    w.engine.update((c) => { c.haste = [{ enabled: true, safecast: false, id: hasteId() }]; });
    w.tick(600);
    w.tick(5000);
    expect(w.log.filter((l) => l === "say utani hur").length).toBe(1);
  });
});

describe("paralisado, a haste e' prioridade 1", () => {
  const hasteId = () => new SpellCatalog().byName("Haste")!.id;
  it("sai no PRIMEIRO tick (50 ms), antes da cura, mesmo com a vida abaixo da regra de cura", () => {
    const w = world();
    const ico = w.engine.catalog.spells.find((s) => s.words === "exura ico")!.id;
    w.engine.setEnabled(true);
    w.engine.update((c) => { c.haste = [{ enabled: true, safecast: true, id: hasteId() }]; c.spells[0] = { id: ico, percent: 60 }; });
    w.player.stats.health = 300; // 30%: a cura esta' devida
    w.player.states = 1n << 5n; // paralisado
    w.tick(50);
    expect(w.log[0]).toBe("say utani hur"); // antes de qualquer outra fala
    w.tick(300);
    expect(w.log).toContain("say exura ico"); // a cura vem logo atras (outro grupo)
  });
  it("stance espera a haste enquanto paralisado (mesmo grupo de suporte)", () => {
    const w = world();
    const rage = w.engine.catalog.byName("Blood Rage")!;
    w.engine.setEnabled(true);
    w.engine.update((c) => { c.haste = [{ enabled: true, safecast: true, id: hasteId() }]; c.magicShooterEnabled = true; c.shooterProfiles.Default!.instance = rage.id; });
    w.player.states = 1n << 5n;
    w.tick(1100);
    expect(w.log.filter((l) => l === "say utito tempo").length).toBe(0);
    expect(w.log.filter((l) => l === "say utani hur").length).toBe(1);
    expect(w.engine.status.reasons.stance).toBe("esperando a haste (paralisado)");
  });
});
