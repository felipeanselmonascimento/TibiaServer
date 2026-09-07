import { useEffect, useRef, useState, type ReactNode } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { AUTO_TARGET_MODES, POTIONS, defaultShooterProfile, type HelperConfig } from "@/core/helper/HelperConfig";
import { SpellCatalog, type SpellInfo } from "@/core/helper/SpellCatalog";
import { OutfitPreview } from "./OutfitWindow";
import { ItemIcon } from "./ItemIcon";

/** icone de spell recortado da folha spell-icons-32x32 (mesma do .exe) */
function SpellIcon({ spell }: { spell: SpellInfo | undefined }) {
  if (!spell) return <span className="ic" style={{ backgroundImage: "none" }} />;
  const c = SpellCatalog.iconClip(spell);
  return <span className="ic" style={{ backgroundPosition: `-${c.x}px -${c.y}px` }} title={`${spell.name} (${spell.words})`} />;
}

/** icone de item (potion/runa) pela folha do jogo */
function ItemPic({ id, scene }: { id: number; scene: MapScene }) {
  const type = id ? scene.things.get(id, ThingCategory.Item) : undefined;
  if (!type) return <span className="ic" style={{ backgroundImage: "none" }} />;
  return <ItemIcon item={new Item(type)} sheets={scene.sheets} sheetUrl={(f) => scene.sheetUrl(f)} draggable={false} />;
}

/** lista flutuante para escolher spell (com icone) ou item */
function Picker<T extends { key: number; label: string; sub?: string }>({ items, render, onPick, onClose }: { items: T[]; render(it: T): ReactNode; onPick(key: number): void; onClose(): void }) {
  const [q, setQ] = useState("");
  const box = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const onDown = (e: MouseEvent) => { if (box.current && !box.current.contains(e.target as Node)) onClose(); };
    document.addEventListener("mousedown", onDown);
    return () => document.removeEventListener("mousedown", onDown);
  }, [onClose]);
  const f = q.trim().toLowerCase();
  const list = f ? items.filter((it) => it.label.toLowerCase().includes(f) || (it.sub ?? "").toLowerCase().includes(f)) : items;
  return (
    <div className="hw-picker" ref={box} data-testid="helper-picker">
      <input type="text" placeholder="filtrar..." autoFocus value={q} onChange={(e) => setQ(e.target.value)} />
      <ul>
        <li onClick={() => onPick(0)}><span className="ic" style={{ backgroundImage: "none" }} /><span>— nenhum —</span></li>
        {list.map((it) => <li key={it.key} onClick={() => onPick(it.key)}>{render(it)}<span>{it.label}</span>{it.sub && <span className="muted">{it.sub}</span>}</li>)}
      </ul>
    </div>
  );
}

function Pct({ value, onChange, min = 0, max = 100, step = 5, testId }: { value: number; onChange(v: number): void; min?: number; max?: number; step?: number; testId?: string }) {
  return (
    <span className="hw-pct">
      <button type="button" className="rmv" title="-" onClick={() => onChange(Math.max(min, value - step))} />
      <span className="bg" data-testid={testId}>{value}%</span>
      <button type="button" className="add" title="+" onClick={() => onChange(Math.min(max, value + step))} />
    </span>
  );
}

const CREATURE_COUNTS = [1, 2, 3, 4, 5, 6, 7, 8];
const PERCENTS = [0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100];

type PickTarget = { kind: "heal" | "training" | "haste"; i: number } | { kind: "potion"; i: number } | { kind: "shooter"; i: number } | { kind: "rune"; i: number };

/**
 * Janela do Helper com a cara do .exe (mods/game_helper helper.otui): painel de info a esquerda
 * (avatar, preset, status, auto haste, others tools), a direita Healing (spell/potion com slots
 * e botoes de %), Mana/Exercise Training, sio em amigo, presets do shooter, tabela de spells
 * (Spell | Mana % | Creatures | Priority) e runas. Slot clicado abre a lista com icones.
 */
export function HelperWindow({ session, scene, onClose }: { session: GameSession; scene: MapScene; onClose(): void }) {
  const h = session.helper;
  const c = h.config;
  const upd = (fn: (c: HelperConfig) => void) => h.update(fn);
  const prof = (cfg: HelperConfig) => cfg.shooterProfiles[cfg.selectedShooterProfile]!;
  const profile = h.profile;
  const profileNames = Object.keys(c.shooterProfiles);
  const healing = h.healingSpells();
  const offensive = h.offensiveSpells();
  const [pick, setPick] = useState<PickTarget | null>(null);
  const [io, setIo] = useState<string | null>(null);
  const [pickPos, setPickPos] = useState<{ x: number; y: number }>({ x: 0, y: 0 });
  const openPick = (t: PickTarget) => (e: React.MouseEvent) => { const r = (e.currentTarget as HTMLElement).getBoundingClientRect(); setPickPos({ x: r.left, y: r.bottom + 2 }); setPick(t); };
  const closePick = () => setPick(null);

  const applyPick = (key: number) => {
    if (!pick) return;
    const t = pick;
    upd((cfg) => {
      if (t.kind === "heal") cfg.spells[t.i]!.id = key;
      else if (t.kind === "training") cfg.training[0]!.id = key;
      else if (t.kind === "haste") cfg.haste[0]!.id = key;
      else if (t.kind === "potion") { cfg.potions[t.i]!.id = key; const p = POTIONS.find((x) => x.id === key); if (p?.type === "mana") cfg.potions[t.i]!.priority = 2; else if (cfg.potions[t.i]!.priority === 2) cfg.potions[t.i]!.priority = 0; }
      else if (t.kind === "shooter") prof(cfg).spells[t.i]!.id = key;
      else if (t.kind === "rune") prof(cfg).runes[t.i]!.id = key;
    });
    setPick(null);
  };

  const newProfile = () => {
    const name = window.prompt("Nome do preset:", `Preset ${profileNames.length + 1}`)?.trim();
    if (!name || c.shooterProfiles[name]) return;
    upd((cfg) => { cfg.shooterProfiles[name] = defaultShooterProfile(); cfg.selectedShooterProfile = name; });
  };
  const renameProfile = () => {
    const name = window.prompt("Novo nome:", c.selectedShooterProfile)?.trim();
    if (!name || name === c.selectedShooterProfile || c.shooterProfiles[name]) return;
    upd((cfg) => { cfg.shooterProfiles[name] = prof(cfg); delete cfg.shooterProfiles[cfg.selectedShooterProfile]; cfg.selectedShooterProfile = name; });
  };
  const removeProfile = () => {
    if (profileNames.length <= 1 || !window.confirm(`Apagar o preset "${c.selectedShooterProfile}"?`)) return;
    upd((cfg) => { delete cfg.shooterProfiles[cfg.selectedShooterProfile]; cfg.selectedShooterProfile = Object.keys(cfg.shooterProfiles)[0]!; });
  };

  const spellSlot = (id: number, t: PickTarget, extra?: ReactNode, cls = "", testId?: string) => (
    <button type="button" className={`hw-slot ${cls}`} data-testid={testId} onClick={openPick(t)}><SpellIcon spell={h.catalog.get(id)} />{extra}</button>
  );

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <section className="panel-box helper-window" data-testid="helper-window" onMouseDown={(e) => e.stopPropagation()}>
        <header>
          <span>Helper</span>
          <span className="hw-hint">{h.status.lastAction}</span>
          <span className="spacer" />
          <button type="button" onClick={() => setIo(io === null ? h.toJSON() : null)}>Export/Import</button>
          <button type="button" title="Fechar" onClick={onClose}>×</button>
        </header>
        {io !== null && (
          <div className="hw-io">
            <textarea value={io} onChange={(e) => setIo(e.target.value)} spellCheck={false} />
            <div className="actions">
              <button type="button" className="hw-btn" onClick={() => { void navigator.clipboard?.writeText(io); }}>Copiar</button>
              <button type="button" className="hw-btn blue" onClick={() => { h.load(io); h.update(() => { /* persiste */ }); setIo(null); }}>Aplicar</button>
              <button type="button" className="hw-btn" onClick={() => setIo(null)}>Fechar</button>
            </div>
          </div>
        )}
        <div className="hw-body">
          {/* ---- HelperInfoPanel (222x316) */}
          <div className="hw-frame hw-info">
            <div className="hw-name">{session.player.name}</div>
            <div className="hw-avatar"><OutfitPreview scene={scene} outfit={session.player.outfit} mounted={false} walking={false} direction={2} /></div>
            <div className="hw-kv"><b>Preset:</b><span>{c.selectedShooterProfile}</span></div>
            <div className="hw-kv"><b>Helper Status:</b><span>{h.enabled ? "Active" : "Inactive"}</span>
              <button type="button" className={`mw-toggle ${h.enabled ? "" : "off"}`} style={{ marginLeft: 7 }} data-testid="helper-master" onClick={() => h.setEnabled(!h.enabled)} /></div>
            <div className="hw-sep" />
            <div className="hw-title">Auto Haste</div>
            <div className="hw-row" style={{ marginLeft: 10 }}>
              {spellSlot(c.haste[0]?.id ?? 0, { kind: "haste", i: 0 }, undefined, "", "haste-slot")}
              <div>
                <label><input type="checkbox" data-testid="haste-enable" checked={c.haste[0]?.enabled ?? false} onChange={(e) => upd((cfg) => { cfg.haste[0]!.enabled = e.target.checked; if (e.target.checked) cfg.training[0]!.enabled = false; })} /> Enable</label><br />
                <label><input type="checkbox" checked={c.haste[0]?.safecast ?? false} onChange={(e) => upd((cfg) => { cfg.haste[0]!.safecast = e.target.checked; })} /> PZ Cast</label>
              </div>
            </div>
            <div className="hw-title">Others Tools <span className="help" title="Ferramentas que rodam a cada segundo" /></div>
            <div style={{ marginLeft: 10 }}>
              <label className="hw-row"><input type="checkbox" checked={c.autoChangeGold} onChange={(e) => upd((cfg) => { cfg.autoChangeGold = e.target.checked; })} /> Change Gold</label>
              <label className="hw-row"><input type="checkbox" checked={c.autoEatFood} onChange={(e) => upd((cfg) => { cfg.autoEatFood = e.target.checked; })} /> Auto Eat Food</label>
              <label className="hw-row"><input type="checkbox" checked={c.autoReconnect} onChange={(e) => upd((cfg) => { cfg.autoReconnect = e.target.checked; })} /> Auto Reconnect</label>
            </div>
          </div>

          {/* ---- painel direito */}
          <div>
            <div className="hw-frame">
              <div className="hw-cols">
                <div>
                  <div className="hw-title" style={{ margin: "0 0 6px 0" }}>Spell Healing</div>
                  {c.spells.map((s, i) => (
                    <div className="hw-row" key={i}>
                      {spellSlot(s.id, { kind: "heal", i }, undefined, "", `heal-slot-${i}`)}
                      <Pct value={s.percent} testId={`heal-percent-${i}`} onChange={(v) => upd((cfg) => { cfg.spells[i]!.percent = v; })} />
                    </div>
                  ))}
                </div>
                <div>
                  <div className="hw-title" style={{ margin: "0 0 6px 0" }}>Potion Healing</div>
                  {c.potions.map((p, i) => (
                    <div className="hw-row" key={i}>
                      <button type="button" className="hw-slot" data-testid={`potion-slot-${i}`} onClick={openPick({ kind: "potion", i })}><ItemPic id={p.id} scene={scene} /></button>
                      <Pct value={p.percent} testId={`potion-percent-${i}`} onChange={(v) => upd((cfg) => { cfg.potions[i]!.percent = v; })} />
                      <select value={p.priority} title="0/1 = vida (ordem), mana = pela mana" onChange={(e) => upd((cfg) => { cfg.potions[i]!.priority = Number(e.target.value); })}>
                        <option value={0}>HP 1</option><option value={1}>HP 2</option><option value={2}>Mana</option>
                      </select>
                    </div>
                  ))}
                  <div className="hw-hint">Conta o que esta' equipado e nas mochilas abertas.</div>
                </div>
              </div>
              <div className="hw-cols" style={{ marginTop: 10 }}>
                <div>
                  <div className="hw-title" style={{ margin: "0 0 6px 0" }}>Mana Training</div>
                  <div className="hw-row">
                    {spellSlot(c.training[0]?.id ?? 0, { kind: "training", i: 0 })}
                    <label><input type="checkbox" checked={c.training[0]?.enabled ?? false} onChange={(e) => upd((cfg) => { cfg.training[0]!.enabled = e.target.checked; if (e.target.checked) cfg.haste[0]!.enabled = false; })} /> Enable</label>
                    <select value={c.training[0]?.percent ?? 0} onChange={(e) => upd((cfg) => { cfg.training[0]!.percent = Number(e.target.value); })}>
                      {PERCENTS.map((v) => <option key={v} value={v}>{v}%</option>)}
                    </select>
                  </div>
                </div>
                <div>
                  <div className="hw-title" style={{ margin: "0 0 6px 0" }}>Exercise Training</div>
                  <div className="hw-row"><button type="button" className="hw-slot" disabled title="em breve"><span className="ic" style={{ backgroundImage: "none" }} /></button><span className="hw-hint">em breve</span></div>
                </div>
              </div>
              <div className="hw-title" style={{ margin: "10px 0 4px 0" }}>Sio Friend List</div>
              <table className="hw-table"><tbody>
                {c.friendhealing.map((f, i) => (
                  <tr key={`s${i}`}>
                    <td>sio</td>
                    <td><input type="text" placeholder="nome" value={f.name} style={{ width: 110 }} onChange={(e) => upd((cfg) => { cfg.friendhealing[i]!.name = e.target.value; })} /></td>
                    <td><Pct value={f.percent} onChange={(v) => upd((cfg) => { cfg.friendhealing[i]!.percent = v; })} /></td>
                    <td><label><input type="checkbox" checked={f.enabled} onChange={(e) => upd((cfg) => { cfg.friendhealing[i]!.enabled = e.target.checked; })} /> Enable</label></td>
                  </tr>
                ))}
                {c.gransiohealing.map((f, i) => (
                  <tr key={`g${i}`}>
                    <td>gran sio</td>
                    <td><input type="text" placeholder="nome" value={f.name} style={{ width: 110 }} onChange={(e) => upd((cfg) => { cfg.gransiohealing[i]!.name = e.target.value; })} /></td>
                    <td><Pct value={f.percent} onChange={(v) => upd((cfg) => { cfg.gransiohealing[i]!.percent = v; })} /></td>
                    <td><label><input type="checkbox" checked={f.enabled} onChange={(e) => upd((cfg) => { cfg.gransiohealing[i]!.enabled = e.target.checked; })} /> Enable</label></td>
                  </tr>
                ))}
              </tbody></table>
            </div>

            <div className="hw-frame" style={{ marginTop: 8 }}>
              <div className="hw-row">
                <span style={{ color: "#f4f4f4" }}>Presets:</span>
                <select value={c.selectedShooterProfile} data-testid="shooter-preset" style={{ width: 110 }} onChange={(e) => upd((cfg) => { cfg.selectedShooterProfile = e.target.value; })}>
                  {profileNames.map((n) => <option key={n} value={n}>{n}</option>)}
                </select>
                <button type="button" className="hw-btn rmv" title="Apagar preset" onClick={removeProfile} disabled={profileNames.length <= 1} />
                <button type="button" className="hw-btn" onClick={renameProfile}>Rename Preset</button>
                <button type="button" className="hw-btn blue" onClick={newProfile}>New Preset</button>
                <span className="spacer" />
                <label><input type="checkbox" data-testid="shooter-enable" checked={c.magicShooterEnabled} onChange={(e) => upd((cfg) => { cfg.magicShooterEnabled = e.target.checked; })} /> Shooter</label>
                <label><input type="checkbox" data-testid="target-enable" checked={c.autoTargetEnabled} onChange={(e) => upd((cfg) => { cfg.autoTargetEnabled = e.target.checked; })} /> Auto Target</label>
              </div>
              <div className="hw-row">
                <label><input type="checkbox" checked={c.magicShooterStrictOrder} onChange={(e) => upd((cfg) => { cfg.magicShooterStrictOrder = e.target.checked; })} /> Strict order</label>
                <label><input type="checkbox" checked={c.magicShooterHotkeyPriority} onChange={(e) => upd((cfg) => { cfg.magicShooterHotkeyPriority = e.target.checked; })} /> Hotkey priority</label>
                <span className="spacer" />
                <span style={{ color: "#f4f4f4" }}>Target:</span>
                <select value={c.autoTargetMode} data-testid="target-mode" onChange={(e) => upd((cfg) => { cfg.autoTargetMode = Number(e.target.value); })}>
                  {AUTO_TARGET_MODES.map((m) => <option key={m.value} value={m.value}>{m.label}</option>)}
                </select>
              </div>
              <table className="hw-table hw-shooter">
                <thead><tr><th>Spell</th><th>Mana %</th><th>Creatures</th><th>Priority</th><th>Force</th><th>Cycle</th><th>Repeat</th><th>Cast</th></tr></thead>
                <tbody>
                  {profile.spells.map((s, i) => {
                    const spell = h.catalog.get(s.id);
                    const badges = <>{spell?.castOnPosition && s.castMode > 0 && <span className="badge cast">{s.castMode === 1 ? "T" : "S"}</span>}{s.repeatEvery > 0 && <span className="badge rep">{s.repeatEvery}</span>}{s.outOfCycle && <span className="badge cyc">∞</span>}</>;
                    return (
                      <tr key={i}>
                        <td>{spellSlot(s.id, { kind: "shooter", i }, badges, h.status.turnSlot === i && c.magicShooterEnabled ? "turn" : "", `shooter-slot-${i}`)}</td>
                        <td><Pct value={s.percent} step={5} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.percent = v; })} /></td>
                        <td><select value={s.creatures} data-testid={`shooter-creatures-${i}`} onChange={(e) => upd((cfg) => { prof(cfg).spells[i]!.creatures = Number(e.target.value); })}>{CREATURE_COUNTS.map((n) => <option key={n} value={n}>{n}</option>)}</select></td>
                        <td><select value={s.priority} onChange={(e) => upd((cfg) => { prof(cfg).spells[i]!.priority = Number(e.target.value); })}>{[1, 2, 3, 4, 5, 6, 7, 8, 9].map((n) => <option key={n} value={n}>{n}</option>)}</select></td>
                        <td><input type="checkbox" title="solta mesmo com 1 bicho" checked={s.forceCast} onChange={(e) => upd((cfg) => { prof(cfg).spells[i]!.forceCast = e.target.checked; })} /></td>
                        <td><input type="checkbox" title="fora do ciclo (ordem estrita)" checked={s.outOfCycle} onChange={(e) => upd((cfg) => { prof(cfg).spells[i]!.outOfCycle = e.target.checked; })} /></td>
                        <td><select title="repete a cada N voltas" value={s.repeatEvery} onChange={(e) => upd((cfg) => { prof(cfg).spells[i]!.repeatEvery = Number(e.target.value); })}>{[0, 1, 2, 3, 4, 5, 6].map((n) => <option key={n} value={n}>{n || "-"}</option>)}</select></td>
                        <td>{spell?.castOnPosition ? (
                          <select value={s.castMode} onChange={(e) => upd((cfg) => { prof(cfg).spells[i]!.castMode = Number(e.target.value); })}>
                            <option value={0}>alvo</option><option value={1}>pos. alvo</option><option value={2}>em mim</option>
                          </select>) : <span className="hw-hint">-</span>}</td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
              <div className="hw-title" style={{ margin: "8px 0 4px 0" }}>Runes</div>
              <div className="hw-row">
                {profile.runes.map((r, i) => (
                  <span key={i} className="hw-row" style={{ marginTop: 0 }}>
                    <button type="button" className="hw-slot" data-testid={`rune-slot-${i}`} onClick={openPick({ kind: "rune", i })}><ItemPic id={r.id} scene={scene} /></button>
                    <select value={r.creatures} title="criaturas" onChange={(e) => upd((cfg) => { prof(cfg).runes[i]!.creatures = Number(e.target.value); })}>{CREATURE_COUNTS.map((n) => <option key={n} value={n}>{n}</option>)}</select>
                    <label title="solta mesmo com 1 bicho"><input type="checkbox" checked={r.forceCast} onChange={(e) => upd((cfg) => { prof(cfg).runes[i]!.forceCast = e.target.checked; })} />F</label>
                  </span>
                ))}
              </div>
              <div className="hw-hint">Shooter e Auto Target desligam sozinhos em zona de protecao. Alvo atual: {h.status.targetName || "—"}</div>
            </div>
          </div>
        </div>
        {pick && (
          <div style={{ position: "fixed", left: pickPos.x, top: pickPos.y, zIndex: 30 }}>
            {pick.kind === "potion" ? (
              <Picker items={POTIONS.map((p) => ({ key: p.id, label: p.name, sub: p.type === "mana" ? "mana" : "vida" }))} render={(it) => <ItemPic id={it.key} scene={scene} />} onPick={applyPick} onClose={closePick} />
            ) : pick.kind === "rune" ? (
              <Picker items={h.catalog.runes.map((r) => ({ key: r.itemId, label: r.name, sub: h.hasItem(r.itemId) ? "na mochila" : "" }))} render={(it) => <ItemPic id={it.key} scene={scene} />} onPick={applyPick} onClose={closePick} />
            ) : (
              <Picker items={(pick.kind === "shooter" ? offensive : pick.kind === "haste" ? healing.filter((s) => s.duration > 0) : healing).map((s) => ({ key: s.id, label: s.name, sub: s.words }))} render={(it) => <SpellIcon spell={h.catalog.get(it.key)} />} onPick={applyPick} onClose={closePick} />
            )}
          </div>
        )}
      </section>
    </div>
  );
}
