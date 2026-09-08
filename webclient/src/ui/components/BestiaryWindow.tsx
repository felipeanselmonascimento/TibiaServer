import { useEffect, useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Direction } from "@/core/game/Position";
import { ResourceType } from "@/core/game/LocalPlayer";
import { ATTACK_MODE_NAMES, CharmAction, ELEMENT_NAMES, OCCURRENCE_NAMES, charmIsMajor, charmName, progressStars, type BestiaryMonster } from "@/core/game/Bestiary";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { ItemIcon } from "./ItemIcon";
import { OutfitPreview } from "./OutfitWindow";
import { SimpleSelect } from "./ui/select";

type Tab = "bestiary" | "charms";

function Stars({ n, max = 4 }: { n: number; max?: number }) {
  return <span className="prey-stars">{"★".repeat(n)}{"☆".repeat(Math.max(0, max - n))}</span>;
}

/**
 * Cyclopedia > Bestiary (0xD5/0xD6/0xD7) e Charms (0xD8): classes -> criaturas da classe ->
 * ficha (kills, loot, stats, elementos, local, tracker). Charms: tier, criatura atribuida,
 * desbloquear/atribuir/remover/resetar (0xE4). Nomes e outfits das racas vem do races.json.
 */
export function BestiaryWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const b = session.bestiary;
  const [tab, setTab] = useState<Tab>("bestiary");
  const [className, setClassName] = useState<string | null>(null);
  const [raceId, setRaceId] = useState<number | null>(null);
  const [filter, setFilter] = useState("");

  useEffect(() => { if (className !== null && !b.overviews.has(className)) session.requestBestiaryOverview(className); }, [className, b, session]);
  useEffect(() => { if (raceId !== null && !b.monsters.has(raceId)) session.requestBestiaryMonster(raceId); }, [raceId, b, session]);

  const q = filter.trim().toLowerCase();
  const overview = className !== null ? b.overviews.get(className) : undefined;
  const monster = raceId !== null ? b.monsters.get(raceId) : undefined;
  const charmPoints = session.player.resources.get(ResourceType.Charm) ?? 0;
  const echoes = session.player.resources.get(31) ?? 0;

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeBestiary(); }}>
      <section className="panel-box outfit-window bestiary-window" data-testid="bestiary-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Cyclopedia</span>
          <button type="button" className={tab === "bestiary" ? "on" : ""} onClick={() => setTab("bestiary")}>Bestiario</button>
          <button type="button" className={tab === "charms" ? "on" : ""} onClick={() => setTab("charms")}>Charms</button>
          <span className="muted">charm points {charmPoints} · echoes {echoes}</span>
          <span className="spacer" />
          <button type="button" title="Fechar" onClick={() => session.closeBestiary()}>×</button>
        </header>
        {tab === "bestiary" && (
          <div className="bestiary-body">
            <ul className="outfit-list bestiary-classes" data-testid="bestiary-classes">
              {b.classes.map((c) => (
                <li key={c.index} className={className === c.name ? "selected" : ""} onClick={() => { setClassName(c.name); setRaceId(null); }}>
                  <span>{c.name}</span><span className="muted">{c.unlocked}/{c.count}</span>
                </li>
              ))}
              {b.classes.length === 0 && <li className="muted">carregando...</li>}
            </ul>
            <div className="bestiary-monsters">
              <input className="outfit-filter" placeholder="filtrar criatura..." value={filter} onChange={(e) => setFilter(e.target.value)} />
              <ul className="outfit-list" data-testid="bestiary-overview">
                {className === null && <li className="muted">escolha uma classe</li>}
                {className !== null && !overview && <li className="muted">carregando...</li>}
                {overview?.map((e) => ({ ...e, name: scene.races.nameOf(e.raceId) })).filter((e) => !q || e.name.toLowerCase().includes(q)).map((e) => (
                  <li key={e.raceId} className={`${raceId === e.raceId ? "selected" : ""} ${e.progress === 0 ? "store" : ""}`} onClick={() => setRaceId(e.raceId)}>
                    <span>{e.name}</span><Stars n={progressStars(e.progress)} />
                  </li>
                ))}
              </ul>
            </div>
            <div className="bestiary-detail" data-testid="bestiary-detail">
              {raceId !== null && !monster && <div className="muted">carregando ficha...</div>}
              {monster && <MonsterSheet m={monster} session={session} scene={scene} />}
              {raceId === null && <div className="muted">escolha uma criatura</div>}
            </div>
          </div>
        )}
        {tab === "charms" && <CharmsTab session={session} scene={scene} />}
        <footer className="outfit-footer">
          <button type="button" onClick={() => session.closeBestiary()}>Fechar</button>
        </footer>
      </section>
    </div>
  );
}

function MonsterSheet({ m, session, scene }: { m: BestiaryMonster; session: GameSession; scene: MapScene }) {
  const race = scene.races.get(m.raceId);
  const icon = (id: number) => {
    const type = scene.things.get(id, ThingCategory.Item);
    if (!type) return null;
    return <ItemIcon item={new Item(type)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={24} draggable={false} />;
  };
  const tracked = session.bestiary.isTracked(m.raceId);
  return (
    <div className="monster-sheet">
      <div className="monster-head">
        {race && <OutfitPreview scene={scene} outfit={race.outfit} mounted={false} walking={false} direction={Direction.South} />}
        <div>
          <b>{race?.name ?? `#${m.raceId}`}</b> <span className="muted">({m.className})</span>
          <div>Dificuldade <Stars n={m.stars} max={5} /> · {OCCURRENCE_NAMES[m.occurrence] ?? "?"}</div>
          <div>Kills: <b>{m.kills}</b> — estagio {m.currentLevel}/4 (marcos {m.firstUnlock}/{m.secondUnlock}/{m.toUnlock})</div>
          {m.animusPoints > 0 && <div className="muted">Animus Mastery: +{m.animusBonus / 10}% ({m.animusPoints} pts)</div>}
          <label><input type="checkbox" checked={tracked} onChange={(e) => session.setBestiaryTracker(m.raceId, e.target.checked)} /> Mostrar no tracker</label>
        </div>
      </div>
      {m.stats && (
        <div className="monster-stats">
          <span>HP {m.stats.maxHealth}</span><span>XP {m.stats.experience}</span><span>Speed {m.stats.speed}</span>
          <span>Armor {m.stats.armor}</span><span>Mitigation {m.stats.mitigation.toFixed(2)}%</span>
          <span>{ATTACK_MODE_NAMES[m.stats.attackMode] ?? "?"}</span><span>Charm pts {m.stats.charmPoints}</span>
        </div>
      )}
      {m.elements && (
        <div className="monster-elements">
          {m.elements.map(([id, v]) => <span key={id} className={v < 100 ? "resist" : v > 100 ? "weak" : ""}>{ELEMENT_NAMES[id] ?? id}: {v}%</span>)}
        </div>
      )}
      {m.location && <div className="monster-location muted">{m.location}</div>}
      <div className="monster-loot">
        {m.loot.map((l, i) => (
          <span key={i} className="loot-entry" title={l.itemId ? `${l.name}${l.stackable ? " (varios)" : ""} — raridade ${l.difficulty}` : "ainda oculto"}>
            {l.itemId ? icon(l.itemId) : <span className="loot-hidden">?</span>}
          </span>
        ))}
        {m.loot.length === 0 && <span className="muted">sem loot conhecido</span>}
      </div>
    </div>
  );
}

function CharmsTab({ session, scene }: { session: GameSession; scene: MapScene }) {
  const b = session.bestiary;
  const [assignFor, setAssignFor] = useState<number | null>(null);
  const [pick, setPick] = useState<number | null>(null);
  return (
    <div className="charms-body" data-testid="charms-tab">
      <div className="muted">vagas livres: {b.availableCharmSlots === 255 ? "ilimitadas" : b.availableCharmSlots} · resetar tudo: {b.resetAllCharmsCost} gp</div>
      <ul className="charms-list">
        {b.charms.map((c) => (
          <li key={c.id} className={c.tier > 0 ? "unlocked" : ""}>
            <b>{charmName(c.id)}</b> <span className="muted">{charmIsMajor(c.id) ? "major" : "minor"} · tier {c.tier}/3</span>
            {c.assigned && <span> → {scene.races.nameOf(c.raceId)} <button type="button" title={`remover (${c.removeCost} gp)`} onClick={() => session.charmAction(CharmAction.Remove, c.id)}>remover</button></span>}
            {c.tier < 3 && <button type="button" onClick={() => session.charmAction(CharmAction.Unlock, c.id)}>{c.tier === 0 ? "desbloquear" : "subir tier"}</button>}
            {c.tier > 0 && !c.assigned && <button type="button" onClick={() => { setAssignFor(c.id); setPick(null); }}>atribuir</button>}
          </li>
        ))}
        {b.charms.length === 0 && <li className="muted">carregando...</li>}
      </ul>
      {assignFor !== null && (
        <div className="charm-assign">
          <span>Atribuir {charmName(assignFor)} a: </span>
          <SimpleSelect size="sm" value={pick} placeholder="escolher" onChange={(v) => setPick(v)}
            options={[{ value: 0, label: "(bestiario completo)" }, ...b.finishedRaceIds.map((id) => ({ value: id, label: scene.races.nameOf(id) }))]} />
          <button type="button" disabled={pick === null} onClick={() => { if (pick !== null) session.charmAction(CharmAction.Assign, assignFor, pick); setAssignFor(null); }}>OK</button>
          <button type="button" onClick={() => setAssignFor(null)}>cancelar</button>
        </div>
      )}
    </div>
  );
}
