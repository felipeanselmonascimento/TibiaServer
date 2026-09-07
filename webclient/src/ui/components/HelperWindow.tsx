import { useEffect, useRef, useState, type ReactNode } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { AUTO_TARGET_MODES, POTIONS, defaultShooterProfile, type HelperConfig } from "@/core/helper/HelperConfig";
import { SpellCatalog, type SpellInfo } from "@/core/helper/SpellCatalog";
import { OutfitPreview } from "./OutfitWindow";
import { ItemIcon } from "./ItemIcon";

/** icone de spell recortado da folha spell-icons-32x32 (a mesma do .exe) */
function SpellIcon({ spell }: { spell: SpellInfo | undefined }) {
  if (!spell) return null;
  const c = SpellCatalog.iconClip(spell);
  return <span className="ic" style={{ backgroundPosition: `-${c.x}px -${c.y}px` }} />;
}

/** icone de item (potion/runa) pela folha do jogo */
function ItemPic({ id, scene }: { id: number; scene: MapScene }) {
  const type = id ? scene.things.get(id, ThingCategory.Item) : undefined;
  if (!type) return null;
  return <ItemIcon item={new Item(type)} sheets={scene.sheets} sheetUrl={(f) => scene.sheetUrl(f)} draggable={false} />;
}

/** slot 40x40: vazio = tracejado com "+", cheio = icone com anel dourado */
function Slot({ children, filled, title, onClick, turn, badges, testId, disabled }: { children: ReactNode; filled: boolean; title?: string | undefined; onClick?(e: React.MouseEvent): void; turn?: boolean | undefined; badges?: ReactNode; testId?: string | undefined; disabled?: boolean | undefined }) {
  return (
    <button type="button" className={`slot ${filled ? "filled" : ""} ${turn ? "turn" : ""}`} title={title} onClick={onClick} data-testid={testId} disabled={disabled}>
      {filled ? children : <span className="plus">+</span>}
      {badges}
    </button>
  );
}

/** interruptor */
function Toggle({ checked, onChange, label, testId, small }: { checked: boolean; onChange(v: boolean): void; label?: ReactNode; testId?: string; small?: boolean }) {
  return (
    <label className={`tg ${small ? "small" : ""}`}>
      <input type="checkbox" checked={checked} data-testid={testId} onChange={(e) => onChange(e.target.checked)} />
      <span className="track"><span className="knob" /></span>
      {label && <span className="tg-label">{label}</span>}
    </label>
  );
}

/** stepper de porcentagem */
function Pct({ value, onChange, min = 0, max = 100, step = 5, prefix, testId }: { value: number; onChange(v: number): void; min?: number; max?: number; step?: number; prefix?: string; testId?: string }) {
  return (
    <span className="stp">
      {prefix && <span className="stp-prefix">{prefix}</span>}
      <button type="button" onClick={() => onChange(Math.max(min, value - step))} aria-label="menos">−</button>
      <span className="stp-val" data-testid={testId}>{value}%</span>
      <button type="button" onClick={() => onChange(Math.min(max, value + step))} aria-label="mais">+</button>
    </span>
  );
}

function Sel<T extends string | number>({ value, options, onChange, testId, title }: { value: T; options: Array<{ value: T; label: string }>; onChange(v: T): void; testId?: string; title?: string }) {
  return (
    <span className="sel" title={title}>
      <select value={value} data-testid={testId} onChange={(e) => onChange((typeof value === "number" ? Number(e.target.value) : e.target.value) as T)}>
        {options.map((o) => <option key={String(o.value)} value={o.value}>{o.label}</option>)}
      </select>
    </span>
  );
}

function Card({ title, right, children, className = "" }: { title: string; right?: ReactNode; children: ReactNode; className?: string }) {
  return (
    <section className={`card ${className}`}>
      <header><h3>{title}</h3><span className="spacer" />{right}</header>
      <div className="card-body">{children}</div>
    </section>
  );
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
    <div className="picker" ref={box} data-testid="helper-picker">
      <input type="text" placeholder="Buscar…" autoFocus value={q} onChange={(e) => setQ(e.target.value)} />
      <ul>
        <li className="none" onClick={() => onPick(0)}><span className="pk-ic" /><span>Nenhum</span></li>
        {list.map((it) => <li key={it.key} onClick={() => onPick(it.key)}><span className="pk-ic">{render(it)}</span><span className="pk-name">{it.label}</span>{it.sub && <span className="pk-sub">{it.sub}</span>}</li>)}
      </ul>
    </div>
  );
}

const COUNTS = [1, 2, 3, 4, 5, 6, 7, 8].map((n) => ({ value: n, label: String(n) }));
const PRIOS = [1, 2, 3, 4, 5, 6, 7, 8, 9].map((n) => ({ value: n, label: String(n) }));
const REPEATS = [0, 1, 2, 3, 4, 5, 6].map((n) => ({ value: n, label: n ? `a cada ${n}` : "sempre" }));
const PERCENTS = [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100].map((n) => ({ value: n, label: `${n}%` }));

type PickTarget = { kind: "heal" | "training" | "haste"; i: number } | { kind: "potion"; i: number } | { kind: "shooter"; i: number } | { kind: "rune"; i: number };

/**
 * Janela do Helper: mesma organizacao do mods/game_helper do .exe (info do personagem, cura,
 * mana, amigos, presets do shooter, tabela de spells, runas, auto target), com a cara do
 * resto do client. Toda mudanca vai para `session.helper.update` (persistida por personagem).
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
  const [pickPos, setPickPos] = useState({ x: 0, y: 0 });
  const [io, setIo] = useState<string | null>(null);
  const openPick = (t: PickTarget) => (e: React.MouseEvent) => {
    const r = (e.currentTarget as HTMLElement).getBoundingClientRect();
    setPickPos({ x: Math.min(r.left, window.innerWidth - 320), y: Math.min(r.bottom + 4, window.innerHeight - 340) });
    setPick(t);
  };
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
  const spellSlot = (id: number, t: PickTarget, opts: { turn?: boolean; badges?: ReactNode; testId?: string } = {}) => {
    const s = h.catalog.get(id);
    return <Slot filled={!!s} title={s ? `${s.name} — ${s.words}` : "escolher spell"} onClick={openPick(t)} turn={opts.turn} badges={opts.badges} testId={opts.testId}><SpellIcon spell={s} /></Slot>;
  };
  const itemSlot = (id: number, t: PickTarget, testId?: string, name?: string) => (
    <Slot filled={!!(id && scene.things.get(id, ThingCategory.Item))} title={name ?? (id ? `item ${id}` : "escolher")} onClick={openPick(t)} testId={testId}><ItemPic id={id} scene={scene} /></Slot>
  );
  const potionName = (id: number) => POTIONS.find((p) => p.id === id)?.name;

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <section className="hw" data-testid="helper-window" onMouseDown={(e) => e.stopPropagation()}>
        <header className="hw-head">
          <div className="hw-brand"><span className="hw-title">Helper</span><span className="hw-sub">{session.player.name}</span></div>
          <Toggle checked={h.enabled} onChange={(v) => h.setEnabled(v)} label={h.enabled ? "Ligado" : "Desligado"} testId="helper-master" />
          <span className="hw-last" data-testid="helper-last">{h.status.lastAction}</span>
          <span className="spacer" />
          <button type="button" className="ghost" onClick={() => setIo(io === null ? h.toJSON() : null)}>Exportar / Importar</button>
          <button type="button" className="ghost close" title="Fechar" onClick={onClose}>×</button>
        </header>
        {io !== null && (
          <div className="hw-io">
            <textarea value={io} onChange={(e) => setIo(e.target.value)} spellCheck={false} />
            <div className="hw-io-actions">
              <span className="hint">Mesmo formato do helper.json do client desktop.</span>
              <span className="spacer" />
              <button type="button" className="ghost" onClick={() => { void navigator.clipboard?.writeText(io); }}>Copiar</button>
              <button type="button" className="primary" onClick={() => { h.load(io); h.update(() => { /* persiste */ }); setIo(null); }}>Aplicar</button>
            </div>
          </div>
        )}
        <div className="hw-grid">
          <div className="hw-left">
            <Card title="Personagem" className="hw-char">
              <div className="hw-avatar"><OutfitPreview scene={scene} outfit={session.player.outfit} mounted={false} walking={false} direction={2} /></div>
              <div className="hw-charname">{session.player.name}</div>
              <div className="hw-charmeta"><span className="pill">{c.selectedShooterProfile}</span><span className={`pill ${h.enabled ? "ok" : "off"}`}>{h.enabled ? "Ativo" : "Inativo"}</span></div>
            </Card>
            <Card title="Auto haste" right={<Toggle small checked={c.haste[0]?.enabled ?? false} testId="haste-enable" onChange={(v) => upd((cfg) => { cfg.haste[0]!.enabled = v; if (v) cfg.training[0]!.enabled = false; })} />}>
              <div className="row">
                {spellSlot(c.haste[0]?.id ?? 0, { kind: "haste", i: 0 }, { testId: "haste-slot" })}
                <div className="col">
                  <span className="name">{h.catalog.get(c.haste[0]?.id ?? 0)?.name ?? <span className="hint">nenhuma spell</span>}</span>
                  <Toggle small checked={c.haste[0]?.safecast ?? false} label="tambem em PZ" onChange={(v) => upd((cfg) => { cfg.haste[0]!.safecast = v; })} />
                </div>
              </div>
            </Card>
            <Card title="Ferramentas">
              <div className="list">
                <Toggle small checked={c.autoChangeGold} label="Trocar moedas" onChange={(v) => upd((cfg) => { cfg.autoChangeGold = v; })} />
                <Toggle small checked={c.autoEatFood} label="Comer sozinho" onChange={(v) => upd((cfg) => { cfg.autoEatFood = v; })} />
                <Toggle small checked={c.autoReconnect} label="Reconectar sozinho" onChange={(v) => upd((cfg) => { cfg.autoReconnect = v; })} />
              </div>
            </Card>
            <Card title="Mana training" right={<Toggle small checked={c.training[0]?.enabled ?? false} onChange={(v) => upd((cfg) => { cfg.training[0]!.enabled = v; if (v) cfg.haste[0]!.enabled = false; })} />}>
              <div className="row">
                {spellSlot(c.training[0]?.id ?? 0, { kind: "training", i: 0 })}
                <div className="col">
                  <span className="name">{h.catalog.get(c.training[0]?.id ?? 0)?.name ?? <span className="hint">nenhuma spell</span>}</span>
                  <span className="hint">solta com mana ≥ <Sel value={c.training[0]?.percent ?? 0} options={PERCENTS} onChange={(v) => upd((cfg) => { cfg.training[0]!.percent = v; })} /></span>
                </div>
              </div>
            </Card>
          </div>

          <div className="hw-right">
            <div className="hw-two">
              <Card title="Cura por spell">
                {c.spells.map((s, i) => (
                  <div className="row3" key={i}>
                    {spellSlot(s.id, { kind: "heal", i }, { testId: `heal-slot-${i}` })}
                    <span className="name">{h.catalog.get(s.id)?.name ?? <span className="hint">vazio</span>}<small>{h.catalog.get(s.id)?.words ?? "clique no slot para escolher"}</small></span>
                    <Pct prefix="vida ≤" value={s.percent} testId={`heal-percent-${i}`} onChange={(v) => upd((cfg) => { cfg.spells[i]!.percent = v; })} />
                  </div>
                ))}
              </Card>
              <Card title="Potions" right={<span className="hint">so' o que esta' equipado ou em mochila aberta</span>}>
                {c.potions.map((p, i) => (
                  <div className="row3" key={i}>
                    {itemSlot(p.id, { kind: "potion", i }, `potion-slot-${i}`, potionName(p.id))}
                    <span className="name">{potionName(p.id) ?? <span className="hint">vazio</span>}
                      <small><Sel value={p.priority} title="ordem entre as de vida / mana" options={[{ value: 0, label: "vida · 1a" }, { value: 1, label: "vida · 2a" }, { value: 2, label: "mana" }]} onChange={(v) => upd((cfg) => { cfg.potions[i]!.priority = v; })} /></small>
                    </span>
                    <Pct prefix={p.priority === 2 ? "mana ≤" : "vida ≤"} value={p.percent} testId={`potion-percent-${i}`} onChange={(v) => upd((cfg) => { cfg.potions[i]!.percent = v; })} />
                  </div>
                ))}
              </Card>
            </div>
            <Card title="Cura em amigo" right={<span className="hint">so' em party, com o amigo a vista</span>}>
              <div className="hw-friends">
                {([...c.friendhealing.map((f, i) => ({ f, i, kind: "sio" as const })), ...c.gransiohealing.map((f, i) => ({ f, i, kind: "gran" as const }))]).map(({ f, i, kind }) => (
                  <div className="row" key={`${kind}${i}`}>
                    <span className={`pill ${kind === "gran" ? "purple" : ""}`}>{kind === "gran" ? "gran sio" : "sio"}</span>
                    <input type="text" className="txt" placeholder="nome do amigo" value={f.name} onChange={(e) => upd((cfg) => { (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing)[i]!.name = e.target.value; })} />
                    <Pct prefix="vida ≤" value={f.percent} onChange={(v) => upd((cfg) => { (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing)[i]!.percent = v; })} />
                    <Toggle small checked={f.enabled} onChange={(v) => upd((cfg) => { (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing)[i]!.enabled = v; })} />
                  </div>
                ))}
              </div>
            </Card>
            <Card title="Shooter" className="hw-shooter" right={
              <>
                <Toggle small checked={c.autoTargetEnabled} label="Auto target" testId="target-enable" onChange={(v) => upd((cfg) => { cfg.autoTargetEnabled = v; })} />
                <Toggle small checked={c.magicShooterEnabled} label="Shooter" testId="shooter-enable" onChange={(v) => upd((cfg) => { cfg.magicShooterEnabled = v; })} />
              </>
            }>
              <div className="row presets">
                <span className="lbl">Preset</span>
                <Sel value={c.selectedShooterProfile} testId="shooter-preset" options={profileNames.map((n) => ({ value: n, label: n }))} onChange={(v) => upd((cfg) => { cfg.selectedShooterProfile = v; })} />
                <button type="button" className="ghost" onClick={newProfile}>Novo</button>
                <button type="button" className="ghost" onClick={renameProfile}>Renomear</button>
                <button type="button" className="ghost danger" onClick={removeProfile} disabled={profileNames.length <= 1}>Apagar</button>
                <span className="spacer" />
                <span className="lbl">Alvo</span>
                <Sel value={c.autoTargetMode} testId="target-mode" options={AUTO_TARGET_MODES} onChange={(v) => upd((cfg) => { cfg.autoTargetMode = v; })} />
              </div>
              <div className="row">
                <Toggle small checked={c.magicShooterStrictOrder} label="Ordem estrita" onChange={(v) => upd((cfg) => { cfg.magicShooterStrictOrder = v; })} />
                <Toggle small checked={c.magicShooterHotkeyPriority} label="Hotkey tem prioridade" onChange={(v) => upd((cfg) => { cfg.magicShooterHotkeyPriority = v; })} />
                <span className="spacer" />
                <span className="hint">alvo atual: {h.status.targetName || "—"}</span>
              </div>
              <div className="stable">
                <div className="sh-head"><span>Spell</span><span>Mana ≥</span><span>Bichos</span><span>Prio</span><span title="solta mesmo com 1 bicho">Forcar</span><span title="fora da rotacao (ordem estrita): solta sempre que puder">Livre</span><span>Repete</span><span>Modo</span></div>
                {profile.spells.map((s, i) => {
                  const spell = h.catalog.get(s.id);
                  const badges = <>{spell?.castOnPosition && s.castMode > 0 && <span className="badge cast">{s.castMode === 1 ? "T" : "S"}</span>}{s.repeatEvery > 0 && <span className="badge rep">{s.repeatEvery}</span>}{s.outOfCycle && <span className="badge cyc">∞</span>}</>;
                  const turn = h.status.turnSlot === i && c.magicShooterEnabled;
                  return (
                    <div className={`sh-row ${turn ? "turn" : ""} ${spell ? "" : "empty"}`} key={i}>
                      <span className="sh-spell">{spellSlot(s.id, { kind: "shooter", i }, { turn, badges, testId: `shooter-slot-${i}` })}<span className="name">{spell?.name ?? <span className="hint">vazio</span>}<small>{spell?.words}</small></span></span>
                      <Pct value={s.percent} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.percent = v; })} />
                      <Sel value={s.creatures} testId={`shooter-creatures-${i}`} options={COUNTS} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.creatures = v; })} />
                      <Sel value={s.priority} options={PRIOS} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.priority = v; })} />
                      <Toggle small checked={s.forceCast} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.forceCast = v; })} />
                      <Toggle small checked={s.outOfCycle} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.outOfCycle = v; })} />
                      <Sel value={s.repeatEvery} options={REPEATS} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.repeatEvery = v; })} />
                      {spell?.castOnPosition ? <Sel value={s.castMode} options={[{ value: 0, label: "no alvo" }, { value: 1, label: "posicao do alvo" }, { value: 2, label: "em mim" }]} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.castMode = v; })} /> : <span className="hint">—</span>}
                    </div>
                  );
                })}
              </div>
              <div className="row runes">
                <span className="lbl">Runas</span>
                {profile.runes.map((r, i) => (
                  <span className="rune" key={i}>
                    {itemSlot(r.id, { kind: "rune", i }, `rune-slot-${i}`, h.catalog.rune(r.id)?.name)}
                    <Sel value={r.creatures} title="bichos na area" options={COUNTS} onChange={(v) => upd((cfg) => { prof(cfg).runes[i]!.creatures = v; })} />
                    <Toggle small checked={r.forceCast} label="forcar" onChange={(v) => upd((cfg) => { prof(cfg).runes[i]!.forceCast = v; })} />
                  </span>
                ))}
              </div>
              <div className="hint">Shooter e auto target desligam sozinhos ao entrar em zona de protecao.</div>
            </Card>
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
