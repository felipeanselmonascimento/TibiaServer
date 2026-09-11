import { useEffect, useMemo, useState, type CSSProperties, type ReactNode } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Direction } from "@/core/game/Position";
import { ResourceType } from "@/core/game/LocalPlayer";
import { ATTACK_MODE_NAMES, CharmAction, ELEMENT_NAMES, OCCURRENCE_NAMES, charmInfo, charmIsMajor, charmName, progressStars, type BestiaryMonster } from "@/core/game/Bestiary";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { ItemIcon } from "./ItemIcon";
import { OutfitPreview } from "./OutfitWindow";
import { InkFit } from "./InkFit";
import { SimpleSelect } from "./ui/select";

type Tab = "bestiary" | "charms";

function Stars({ n, max = 4 }: { n: number; max?: number }) {
  // a estrela vazia vai apagada: em ouro cheio, ★ e ☆ ficam iguais a 11 px e a lista
  // inteira parecia desbloqueada
  return <span className="prey-stars">{"★".repeat(n)}<i className="off">{"☆".repeat(Math.max(0, max - n))}</i></span>;
}

/** tier do charm (0..3) em pontinhos, que cabe onde "tier 2/3" nao cabia */
function Pips({ n, max = 3 }: { n: number; max?: number }) {
  return <span className="pips" title={`tier ${n}/${max}`}>{Array.from({ length: max }, (_, i) => <i key={i} className={i < n ? "on" : ""} />)}</span>;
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
  const rows = overview?.map((e) => ({ ...e, name: scene.races.nameOf(e.raceId) })).filter((e) => !q || e.name.toLowerCase().includes(q));

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeBestiary(); }}>
      <section className="panel-box outfit-window bestiary-window" data-testid="bestiary-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span className="cyclo-title">Cyclopedia</span>
          <div className="cyclo-tabs">
            <button type="button" className={tab === "bestiary" ? "on" : ""} onClick={() => setTab("bestiary")}>Bestiario</button>
            <button type="button" className={tab === "charms" ? "on" : ""} onClick={() => setTab("charms")}>Charms</button>
          </div>
          <span className="spacer" />
          <div className="cyclo-chips">
            <i>charm points <b>{charmPoints}</b></i>
            <i>echoes <b>{echoes}</b></i>
          </div>
          <button type="button" className="cyclo-x" title="Fechar" onClick={() => session.closeBestiary()}>×</button>
        </header>
        {tab === "bestiary" && (
          <div className="bestiary-body">
            <ul className="outfit-list bestiary-classes" data-testid="bestiary-classes">
              {b.classes.map((c) => (
                <li key={c.index} className={className === c.name ? "selected" : ""} onClick={() => { setClassName(c.name); setRaceId(null); }}
                  style={{ "--fill": `${c.count > 0 ? Math.round((c.unlocked / c.count) * 100) : 0}%` } as CSSProperties}>
                  <span>{c.name}</span><em className={c.unlocked > 0 ? "count has" : "count"}>{c.unlocked}/{c.count}</em>
                </li>
              ))}
              {b.classes.length === 0 && <li className="muted">carregando...</li>}
            </ul>
            <div className="bestiary-monsters">
              <input className="outfit-filter" placeholder="filtrar criatura..." value={filter} onChange={(e) => setFilter(e.target.value)} />
              <ul className="outfit-list" data-testid="bestiary-overview">
                {className === null && <li className="muted">escolha uma classe</li>}
                {className !== null && !overview && <li className="muted">carregando...</li>}
                {rows && rows.length === 0 && <li className="muted">nada com "{filter.trim()}"</li>}
                {rows?.map((e) => (
                  <li key={e.raceId} className={`${raceId === e.raceId ? "selected" : ""} ${e.progress === 0 ? "store" : ""}`} onClick={() => setRaceId(e.raceId)}>
                    <span>{e.name}</span><Stars n={progressStars(e.progress)} />
                  </li>
                ))}
              </ul>
            </div>
            <div className="bestiary-detail" data-testid="bestiary-detail">
              {raceId !== null && !monster && <div className="sheet-empty muted">carregando ficha...</div>}
              {monster && <MonsterSheet key={monster.raceId} m={monster} session={session} scene={scene} />}
              {raceId === null && <div className="sheet-empty muted">escolha uma criatura na lista</div>}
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

function Sec({ title, extra, children }: { title: string; extra?: string | undefined; children: ReactNode }) {
  return (
    <section className="sheet-sec">
      <h4>{title}{extra && <em>{extra}</em>}</h4>
      {children}
    </section>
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
  // A barra mede o ESTAGIO atual (do marco anterior ate' o proximo), que e' o que o jogador
  // quer saber; na escala cheia 0..toUnlock os dois primeiros marcos ficam esmagados no canto.
  const marcos = useMemo(() => [m.firstUnlock, m.secondUnlock, m.toUnlock], [m.firstUnlock, m.secondUnlock, m.toUnlock]);
  const proximo = marcos.find((s) => s > m.kills);
  const anterior = proximo ? (marcos.filter((s) => s <= m.kills).pop() ?? 0) : m.toUnlock;
  const pct = proximo ? Math.max(2, Math.min(100, ((m.kills - anterior) / Math.max(1, proximo - anterior)) * 100)) : 100;

  return (
    <div className="monster-sheet">
      <div className="monster-head">
        <InkFit className="monster-art" key={m.raceId} zoom={2}>
          {race && <OutfitPreview scene={scene} outfit={race.outfit} mounted={false} walking={false} direction={Direction.South} scale={1} />}
        </InkFit>
        <div className="monster-id">
          <b className="monster-name">{race?.name ?? `#${m.raceId}`}</b>
          <div className="monster-tags">
            <i className="tag">{m.className}</i>
            <i className={`tag occ occ-${m.occurrence}`}>{OCCURRENCE_NAMES[m.occurrence] ?? "?"}</i>
            <i className="tag stars" title={`dificuldade ${m.stars}/5`}><Stars n={m.stars} max={5} /></i>
          </div>
          <button type="button" className={`track-toggle ${tracked ? "on" : ""}`} onClick={() => session.setBestiaryTracker(m.raceId, !tracked)}>
            {tracked ? "✓ no tracker" : "mostrar no tracker"}
          </button>
        </div>
      </div>

      <div className="monster-prog">
        <div className="prog-top">
          <span>Estágio <b>{m.currentLevel}</b>/4</span>
          <span>{proximo ? <><b>{m.kills}</b> / {proximo} mortes</> : <><b>{m.kills}</b> mortes · completo</>}</span>
        </div>
        <div className="prog-bar"><i className={proximo ? "" : "done"} style={{ width: `${pct}%` }} /></div>
        <div className="prog-marks">
          {marcos.map((s, i) => <em key={i} className={m.kills >= s ? "ok" : ""}>{m.kills >= s ? "✓" : "○"} {s}</em>)}
        </div>
        {m.animusPoints > 0 && <div className="prog-animus">Animus Mastery <b>+{m.animusBonus / 10}%</b> <span className="muted">({m.animusPoints} pts)</span></div>}
      </div>

      {m.stats && (
        <Sec title="Combate">
          <div className="stat-grid">
            <div className="stat"><span>Vida</span><b>{m.stats.maxHealth}</b></div>
            <div className="stat"><span>Experiência</span><b>{m.stats.experience}</b></div>
            <div className="stat"><span>Velocidade</span><b>{m.stats.speed}</b></div>
            <div className="stat"><span>Armadura</span><b>{m.stats.armor}</b></div>
            <div className="stat"><span>Mitigação</span><b>{m.stats.mitigation.toFixed(2)}%</b></div>
            <div className="stat"><span>Ataque</span><b>{ATTACK_MODE_NAMES[m.stats.attackMode] ?? "?"}</b></div>
            <div className="stat"><span>Charm pts</span><b className="gold">{m.stats.charmPoints}</b></div>
          </div>
        </Sec>
      )}

      {m.elements && (
        <Sec title="Elementos">
          <div className="monster-elements">
            {m.elements.map(([id, v]) => (
              <i key={id} className={`el ${v === 0 ? "immune" : v < 100 ? "resist" : v > 100 ? "weak" : ""}`}>
                {ELEMENT_NAMES[id] ?? id} <b>{v}%</b>
              </i>
            ))}
          </div>
        </Sec>
      )}

      <Sec title="Loot" extra={m.loot.length > 0 ? `${m.loot.filter((l) => l.itemId).length}/${m.loot.length}` : undefined}>
        <div className="monster-loot">
          {m.loot.map((l, i) => (
            <span key={i} className={`loot-entry d${l.difficulty}`} title={l.itemId ? `${l.name}${l.stackable ? " (varios)" : ""} — raridade ${l.difficulty}` : "ainda oculto"}>
              {l.itemId ? icon(l.itemId) : <span className="loot-hidden">?</span>}
            </span>
          ))}
          {m.loot.length === 0 && <span className="muted">sem loot conhecido</span>}
        </div>
      </Sec>

      {m.location && <Sec title="Onde encontrar"><div className="monster-location">{m.location}</div></Sec>}
    </div>
  );
}

function CharmsTab({ session, scene }: { session: GameSession; scene: MapScene }) {
  const b = session.bestiary;
  const [assignFor, setAssignFor] = useState<number | null>(null);
  const [pick, setPick] = useState<number | null>(null);
  // o que cada charm faz nao vem no 0xD8: a ficha e' do catalogo gerado do Lua do
  // servidor. No PC ela sai no `title` ao passar o mouse; no celular nao existe hover,
  // entao a linha ABRE no toque e mostra a mesma coisa por escrito.
  const [aberto, setAberto] = useState<number | null>(null);
  return (
    <div className="charms-body" data-testid="charms-tab">
      <div className="cyclo-chips charms-top">
        <i>vagas livres <b>{b.availableCharmSlots === 255 ? "∞" : b.availableCharmSlots}</b></i>
        <i>resetar tudo <b>{b.resetAllCharmsCost.toLocaleString("pt-BR")} gp</b></i>
        <span className="muted charms-dica">toque num charm para ver o que ele faz</span>
      </div>
      <ul className="charms-list">
        {b.charms.map((c) => {
          const info = charmInfo(c.id);
          const moeda = charmIsMajor(c.id) ? "charm points" : "echoes";
          return (
            <li key={c.id} className={`${c.tier > 0 ? "unlocked" : ""} ${aberto === c.id ? "aberto" : ""}`}>
              <div className="charm-row" title={info?.description} onClick={() => setAberto(aberto === c.id ? null : c.id)}>
                <span className="charm-id">
                  <em className="charm-seta">{aberto === c.id ? "▾" : "▸"}</em>
                  <b>{charmName(c.id)}</b>
                  <i className={`tag ${charmIsMajor(c.id) ? "major" : "minor"}`}>{charmIsMajor(c.id) ? "major" : "minor"}</i>
                </span>
                <Pips n={c.tier} />
                <span className="charm-target">
                  {c.assigned ? <>→ <b>{scene.races.nameOf(c.raceId)}</b></> : <span className="muted">sem criatura</span>}
                </span>
                <span className="charm-acts" onClick={(e) => e.stopPropagation()}>
                  {c.tier < 3 && <button type="button" className="ok" onClick={() => session.charmAction(CharmAction.Unlock, c.id)}>{c.tier === 0 ? "desbloquear" : "subir tier"}</button>}
                  {c.tier > 0 && !c.assigned && <button type="button" onClick={() => { setAssignFor(c.id); setPick(null); }}>atribuir</button>}
                  {c.assigned && <button type="button" title={`remover (${c.removeCost} gp)`} onClick={() => session.charmAction(CharmAction.Remove, c.id)}>remover</button>}
                </span>
              </div>
              {aberto === c.id && info && (
                <div className="charm-desc">
                  <p>{info.description}</p>
                  <div className="charm-nums">
                    <span className="tiers">
                      chance {info.chance.map((v, i) => <i key={i} className={i === Math.max(0, c.tier - 1) && c.tier > 0 ? "ok" : ""}>{v}%</i>)}
                    </span>
                    <span>
                      {c.tier < 3
                        ? <>tier {c.tier + 1} custa <b>{(info.points[c.tier] ?? 0).toLocaleString("pt-BR")}</b> {moeda}</>
                        : <>tier máximo</>}
                    </span>
                    <span className="muted">{info.kind === "offensive" ? "ofensivo" : info.kind === "defensive" ? "defensivo" : "passivo"}</span>
                  </div>
                </div>
              )}
            </li>
          );
        })}
        {b.charms.length === 0 && <li className="muted">carregando...</li>}
      </ul>
      {assignFor !== null && (
        <div className="charm-assign">
          <span>Atribuir <b>{charmName(assignFor)}</b> a:</span>
          <SimpleSelect size="sm" value={pick} placeholder="escolher" onChange={(v) => setPick(v)}
            options={[{ value: 0, label: "(bestiario completo)" }, ...b.finishedRaceIds.map((id) => ({ value: id, label: scene.races.nameOf(id) }))]} />
          <button type="button" className="ok" disabled={pick === null} onClick={() => { if (pick !== null) session.charmAction(CharmAction.Assign, assignFor, pick); setAssignFor(null); }}>OK</button>
          <button type="button" onClick={() => setAssignFor(null)}>cancelar</button>
        </div>
      )}
    </div>
  );
}
