import { useEffect, useState, type ReactNode } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Direction } from "@/core/game/Position";
import { CIPBIA_ELEMENT_NAMES, CIPBIA_SKILL_NAMES, CharacterInfoType, type ItemSummaryEntry } from "@/core/game/CharacterInfo";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { Item } from "@/core/game/Thing";
import { ItemIcon } from "./ItemIcon";
import { OutfitPreview } from "./OutfitWindow";

type Tab = "general" | "offence" | "defence" | "misc" | "battle" | "achievements" | "items" | "appearances" | "store" | "titles";
const TABS: Array<[Tab, string, number[]]> = [
  ["general", "Geral", [CharacterInfoType.GeneralStats]],
  ["offence", "Ataque", [CharacterInfoType.OffenceStats]],
  ["defence", "Defesa", [CharacterInfoType.DefenceStats]],
  ["misc", "Outros", [CharacterInfoType.MiscStats]],
  ["battle", "Batalhas", [CharacterInfoType.RecentDeaths, CharacterInfoType.RecentPvpKills]],
  ["achievements", "Achievements", [CharacterInfoType.Achievements]],
  ["items", "Itens", [CharacterInfoType.ItemSummary]],
  ["appearances", "Aparencias", [CharacterInfoType.OutfitsMounts]],
  ["store", "Loja", [CharacterInfoType.StoreSummary]],
  ["titles", "Titulos", [CharacterInfoType.Badges, CharacterInfoType.Titles]],
];

const pct = (v: number) => `${(v * 100).toFixed(2)}%`;
const when = (ts: number) => new Date(ts * 1000).toLocaleString();

function KV({ rows }: { rows: Array<[string, ReactNode]> }) {
  return <table className="kv"><tbody>{rows.map(([k, v], i) => <tr key={i}><td>{k}</td><td>{v}</td></tr>)}</tbody></table>;
}

/**
 * Cyclopedia > Character (0xDA): cabecalho (tipo 0) + uma aba por tipo, cada uma pedida
 * ao abrir (0xE5). Nomes de achievements do staticdata (achievements.json); itens por ItemIcon.
 */
export function CharacterWindow({ session, scene }: { session: GameSession; scene: MapScene }) {
  const ci = session.characterInfo;
  const [tab, setTab] = useState<Tab>("general");
  useEffect(() => { if (!ci.base) session.requestCharacterInfo(CharacterInfoType.BaseInformation); }, [ci, session]);
  useEffect(() => {
    const types = TABS.find((t) => t[0] === tab)![2];
    for (const t of types) if (!ci.has(t) && !ci.errors.has(t)) session.requestCharacterInfo(t);
  }, [tab, ci, session]);

  const itemList = (label: string, list: ItemSummaryEntry[]) => (
    <div className="items-group">
      <b>{label} <span className="muted">({list.length})</span></b>
      <div className="items-grid">
        {list.map((e, i) => {
          const type = scene.things.get(e.itemId, ThingCategory.Item);
          if (!type) return <span key={i} className="muted">#{e.itemId}</span>;
          const item = new Item(type); item.count = Math.min(e.amount, 100);
          return <span key={i} className="loot-entry" title={`${type.name || e.itemId} x${e.amount}${e.tier ? ` (tier ${e.tier})` : ""}`}><ItemIcon item={item} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={24} draggable={false} /></span>;
        })}
      </div>
    </div>
  );

  const loading = (type: number) => ci.errors.has(type) ? <div className="muted">sem dados (erro {ci.errors.get(type)})</div> : <div className="muted">carregando...</div>;

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) session.closeCharacterInfo(); }}>
      <section className="panel-box outfit-window character-window" data-testid="character-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Character</span>
          {ci.base && <span className="muted">{ci.base.name} · {ci.base.vocation} · level {ci.base.level}{ci.base.title ? ` · ${ci.base.title}` : ""}</span>}
          <span className="spacer" />
          <button type="button" title="Fechar" onClick={() => session.closeCharacterInfo()}>×</button>
        </header>
        <div className="character-body">
          <div className="character-side">
            {ci.base && <OutfitPreview scene={scene} outfit={ci.base.outfit} mounted={false} walking={false} direction={Direction.South} />}
            <div className="outfit-tabs character-tabs">
              {TABS.map(([id, label]) => <button key={id} type="button" className={tab === id ? "on" : ""} onClick={() => setTab(id)}>{label}</button>)}
            </div>
          </div>
          <div className="character-content" data-testid="character-content">
            {tab === "general" && (ci.general ? (
              <div className="character-cols">
                <KV rows={[
                  ["Experiencia", ci.general.experience.toString()], ["Level", `${ci.general.level} (${ci.general.levelPercent}%)`],
                  ["XP base", `${ci.general.baseXpGain}%`], ["XP boost", `${ci.general.xpBoostPercent}% (${ci.general.xpBoostTime} min)`], ["Stamina", `${Math.floor(ci.general.staminaMinutes / 60)}h${ci.general.staminaMinutes % 60} (x${ci.general.staminaBonus / 100})`],
                  ["Vida", `${ci.general.health}/${ci.general.maxHealth}`], ["Mana", `${ci.general.mana}/${ci.general.maxMana}`], ["Soul", ci.general.soul],
                  ["Velocidade", `${ci.general.speed} (base ${ci.general.baseSpeed})`], ["Capacidade", `${ci.general.freeCapacity / 100} / ${ci.general.capacity / 100} oz`],
                  ["Magic level", `${ci.general.magicLevel} (base ${ci.general.baseMagicLevel}, ${ci.general.magicLevelPercent}%)`],
                  ["Treino offline", `${ci.general.offlineTraining} min`],
                ]} />
                <table className="kv"><tbody>
                  {ci.general.skills.map((s) => <tr key={s.id}><td>{CIPBIA_SKILL_NAMES[s.id] ?? `skill ${s.id}`}</td><td>{s.level} <span className="muted">(base {s.base}, {s.percent}%)</span></td></tr>)}
                  {ci.general.specializedMagic.map(([e, v]) => <tr key={`m${e}`}><td>Magia {CIPBIA_ELEMENT_NAMES[e]}</td><td>+{v}</td></tr>)}
                </tbody></table>
              </div>
            ) : loading(CharacterInfoType.GeneralStats))}
            {tab === "offence" && (ci.offence ? (
              <div className="character-cols">
                <KV rows={[
                  ["Critical chance", `${pct(ci.offence.critChance.total)} (equip ${pct(ci.offence.critChance.equipment)}, imbu ${pct(ci.offence.critChance.imbuement)}, roda ${pct(ci.offence.critChance.wheel)})`],
                  ["Critical damage", `${pct(ci.offence.critDamage.total)}`], ["Life leech", pct(ci.offence.lifeLeech.total)], ["Mana leech", pct(ci.offence.manaLeech.total)],
                  ["Onslaught", pct(ci.offence.onslaught.total)], ["Cleave", pct(ci.offence.cleave)], ["Perfect shot", ci.offence.perfectShot.join(" / ")],
                  ["Dano flat", `${ci.offence.flatDamage.total}`], ["Arma", `atk ${ci.offence.weapon.attack} · ${CIPBIA_SKILL_NAMES[ci.offence.weapon.skillType] ?? ci.offence.weapon.skillType} ${ci.offence.weapon.skillLevel} · ${CIPBIA_ELEMENT_NAMES[ci.offence.weapon.element]}${ci.offence.weapon.elementDamage ? ` (${pct(ci.offence.weapon.elementDamage)} ${CIPBIA_ELEMENT_NAMES[ci.offence.weapon.elementType]})` : ""}`],
                  ["Powerful foes", pct(ci.offence.powerfulFoes)], ["Runas crit", `${pct(ci.offence.runeCritChance)} / ${pct(ci.offence.runeCritDamage)}`], ["Auto-attack crit", `${pct(ci.offence.autoAttackCritChance)} / ${pct(ci.offence.autoAttackCritDamage)}`],
                  ["Ganho por hit", `vida ${ci.offence.lifeGainHit}, mana ${ci.offence.manaGainHit}`], ["Ganho por kill", `vida ${ci.offence.lifeGainKill}, mana ${ci.offence.manaGainKill}`],
                ]} />
                <div>
                  {ci.offence.accuracy.length > 0 && <div><b>Precisao</b> {ci.offence.accuracy.map((a) => `${a.range}: ${pct(a.chance)}`).join(" · ")}</div>}
                  {ci.offence.specificTargets.length > 0 && <div><b>Alvos</b> {ci.offence.specificTargets.map((t) => `${t.name} x${t.value}`).join(" · ")}</div>}
                  {ci.offence.extraDamageSkills.map((s, i) => <div key={i}>Auto-attack: {CIPBIA_SKILL_NAMES[s.skillId]} {pct(s.a)} (+{s.b})</div>)}
                  {ci.offence.extraDamageSpells.map((s, i) => <div key={i}>Dano de magia: {CIPBIA_SKILL_NAMES[s.skillId]} {pct(s.a)} (+{s.b})</div>)}
                  {ci.offence.extraHealingSpells.map((s, i) => <div key={i}>Cura de magia: {CIPBIA_SKILL_NAMES[s.skillId]} {pct(s.a)} (+{s.b})</div>)}
                </div>
              </div>
            ) : loading(CharacterInfoType.OffenceStats))}
            {tab === "defence" && (ci.defence ? (
              <div className="character-cols">
                <KV rows={[
                  ["Dodge", `${pct(ci.defence.dodge.total)} (base ${pct(ci.defence.dodge.base)}, roda ${pct(ci.defence.dodge.wheel)})`],
                  ["Magic shield", `${ci.defence.magicShieldCapacity} (flat ${ci.defence.magicShieldFlat}, ${pct(ci.defence.magicShieldPercent)})`],
                  ["Reflexo fisico", ci.defence.reflectPhysical], ["Armor", ci.defence.armor], ["Mantra", ci.defence.mantra],
                  ["Defense", `${ci.defence.defense} (equip ${ci.defence.defenseEquipment}, ${CIPBIA_SKILL_NAMES[ci.defence.defenseSkillType]} ${ci.defence.shieldingSkill}, roda ${ci.defence.defenseWheel})`],
                  ["Mitigacao", `${pct(ci.defence.mitigation.total)} (equip ${pct(ci.defence.mitigation.equipment)}, shield ${pct(ci.defence.mitigation.shield)}, roda ${pct(ci.defence.mitigation.wheel)})`],
                ]} />
                <div><b>Resistencias</b>{ci.defence.resistances.map((r) => <div key={r.element}>{CIPBIA_ELEMENT_NAMES[r.element]}: {pct(r.value)}</div>)}</div>
              </div>
            ) : loading(CharacterInfoType.DefenceStats))}
            {tab === "misc" && (ci.misc ? (
              <KV rows={[
                ["Momentum", `${pct(ci.misc.momentum.total)} (base ${pct(ci.misc.momentum.base)}, roda ${pct(ci.misc.momentum.wheel)})`],
                ["Transcendence", pct(ci.misc.transcendence.total)], ["Amplification", pct(ci.misc.amplification.total)],
                ["Blessings", `${ci.misc.blessings}/${ci.misc.totalBlessings}`],
                ["Concoctions", ci.misc.concoctions.length ? ci.misc.concoctions.map((c) => `#${c.id} ${Math.round(c.duration / 60)} min`).join(", ") : "nenhuma"],
                ["Comida", ci.misc.foods.length ? ci.misc.foods.map((c) => `#${c.id} ${Math.round(c.duration / 60)} min`).join(", ") : "nenhuma"],
                ["Augments", `${ci.misc.weaponAugments.length + ci.misc.wheelAugments.length + ci.misc.equippedAugments.length}`],
              ]} />
            ) : loading(CharacterInfoType.MiscStats))}
            {tab === "battle" && (
              <div className="character-cols">
                <div><b>Mortes recentes</b>{ci.deaths ? (ci.deaths.entries.length ? <ul className="plain">{ci.deaths.entries.map((d, i) => <li key={i}><span className="muted">{when(d.timestamp)}</span> {d.cause}</li>)}</ul> : <div className="muted">nenhuma</div>) : loading(CharacterInfoType.RecentDeaths)}</div>
                <div><b>PvP recente</b>{ci.pvpKills ? (ci.pvpKills.entries.length ? <ul className="plain">{ci.pvpKills.entries.map((d, i) => <li key={i}><span className="muted">{when(d.timestamp)}</span> {d.description}</li>)}</ul> : <div className="muted">nenhum</div>) : loading(CharacterInfoType.RecentPvpKills)}</div>
              </div>
            )}
            {tab === "achievements" && (ci.achievements ? (
              <div>
                <div className="muted">{ci.achievements.points} pontos · {ci.achievements.list.length} desbloqueados · {ci.achievements.secretsUnlocked} secretos</div>
                <ul className="plain" data-testid="achievements-list">
                  {ci.achievements.list.map((a) => { const def = scene.achievements.get(a.id); const name = a.secret ? a.name : def?.name ?? `#${a.id}`; const desc = a.secret ? a.description : def?.description ?? ""; return <li key={a.id} title={desc}><b>{name}</b> <span className="muted">{"★".repeat(a.secret ? a.grade : def?.grade ?? 1)} · {when(a.timestamp)}</span></li>; })}
                </ul>
              </div>
            ) : loading(CharacterInfoType.Achievements))}
            {tab === "items" && (ci.items ? (
              <div>{itemList("Inventario", ci.items.inventory)}{itemList("Store inbox", ci.items.store)}{itemList("Stash", ci.items.stash)}{itemList("Depot", ci.items.depot)}{itemList("Inbox", ci.items.inbox)}</div>
            ) : loading(CharacterInfoType.ItemSummary))}
            {tab === "appearances" && (ci.appearances ? (
              <div className="character-cols">
                <div><b>Outfits ({ci.appearances.outfits.length})</b><ul className="plain">{ci.appearances.outfits.map((o) => <li key={o.id} className={o.current ? "current" : ""}>{o.name}{o.addons ? ` (addons ${o.addons})` : ""}{o.current ? " ✓" : ""}</li>)}</ul></div>
                <div><b>Montarias ({ci.appearances.mounts.length})</b><ul className="plain">{ci.appearances.mounts.map((o) => <li key={o.id} className={o.current ? "current" : ""}>{o.name}{o.current ? " ✓" : ""}</li>)}</ul>
                  <b>Familiars ({ci.appearances.familiars.length})</b><ul className="plain">{ci.appearances.familiars.map((o) => <li key={o.id}>{o.name}</li>)}</ul></div>
              </div>
            ) : loading(CharacterInfoType.OutfitsMounts))}
            {tab === "store" && (ci.store ? (
              <KV rows={[
                ["XP boost", `${ci.store.xpBoostTime} min (daily reward ${ci.store.dailyRewardXpBoostTime} min)`],
                ["Blessings", ci.store.blessings.map((b) => `${b.name}: ${b.obtained}`).join(" · ")],
                ["Prey", `${ci.store.preySlots} slots, ${ci.store.preyWildcards} wildcards`], ["Instant rewards", ci.store.instantRewards],
                ["Charm expansion", ci.store.charmExpansion ? "sim" : "nao"], ["Hirelings", `${ci.store.hirelings} (skills ${ci.store.hirelingSkills.join(",") || "-"})`],
                ["Itens de casa", ci.store.houseItems.length ? ci.store.houseItems.map((h) => `${h.name} x${h.count}`).join(", ") : "nenhum"],
              ]} />
            ) : loading(CharacterInfoType.StoreSummary))}
            {tab === "titles" && (
              <div className="character-cols">
                <div><b>Badges</b>{ci.badges ? <div>{ci.badges.loyaltyTitle && <div>Lealdade: {ci.badges.loyaltyTitle}</div>}<ul className="plain">{ci.badges.badges.map((b) => <li key={b.id}>{b.name}</li>)}{ci.badges.badges.length === 0 && <li className="muted">nenhum</li>}</ul></div> : loading(CharacterInfoType.Badges)}</div>
                <div><b>Titulos</b>{ci.titles ? <ul className="plain">{ci.titles.titles.map((t) => <li key={t.id} className={t.unlocked ? "" : "store"} title={t.description}>{t.name}{ci.titles!.current === t.id ? " ✓" : ""}</li>)}</ul> : loading(CharacterInfoType.Titles)}</div>
              </div>
            )}
          </div>
        </div>
        <footer className="outfit-footer">
          <button type="button" onClick={() => session.closeCharacterInfo()}>Fechar</button>
        </footer>
      </section>
    </div>
  );
}
