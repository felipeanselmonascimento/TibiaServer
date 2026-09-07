import { useEffect, useRef, useState, type ReactNode } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { AUTO_TARGET_MODES, POTIONS, defaultShooterProfile, type HelperConfig } from "@/core/helper/HelperConfig";
import { SpellCatalog, type SpellInfo } from "@/core/helper/SpellCatalog";
import type { HelperLogKind } from "@/core/helper/HelperEngine";
import { OutfitPreview } from "./OutfitWindow";
import { ItemIcon } from "./ItemIcon";
import { AutopilotTab } from "./AutopilotTab";
import "./controls.css";
import "./HelperWindow.css";

// a folha de icones entra no cache antes da primeira janela (senao o primeiro paint sai em branco)
if (typeof Image !== "undefined") new Image().src = "/ui/helper/spell-icons-32x32.png";

// ------------------------------------------------------------------ pecas
export function SpellIcon({ spell, size = 32 }: { spell: SpellInfo | undefined; size?: number }) {
  if (!spell) return null;
  const c = SpellCatalog.iconClip(spell);
  const k = size / 32;
  return <span className="ic" style={{ width: size, height: size, backgroundPosition: `-${c.x * k}px -${c.y * k}px`, backgroundSize: `${640 * k}px ${352 * k}px` }} />;
}
function ItemPic({ id, scene }: { id: number; scene: MapScene }) {
  const type = id ? scene.things.get(id, ThingCategory.Item) : undefined;
  if (!type) return null;
  return <ItemIcon item={new Item(type)} sheets={scene.sheets} sheetUrl={(f) => scene.sheetUrl(f)} draggable={false} />;
}
function Slot({ children, filled, title, onClick, turn, badges, testId, disabled }: { children: ReactNode; filled: boolean; title?: string | undefined; onClick?(e: React.MouseEvent): void; turn?: boolean | undefined; badges?: ReactNode; testId?: string | undefined; disabled?: boolean | undefined }) {
  return (
    <button type="button" className={`hslot ${filled ? "filled" : ""} ${turn ? "turn" : ""}`} title={title} onClick={onClick} data-testid={testId} disabled={disabled}>
      {filled ? children : <span className="plus">+</span>}
      {badges}
    </button>
  );
}
export function Toggle({ checked, onChange, label, testId, small }: { checked: boolean; onChange(v: boolean): void; label?: ReactNode; testId?: string; small?: boolean }) {
  return (
    <label className={`tg ${small ? "small" : ""}`}>
      <input type="checkbox" checked={checked} data-testid={testId} onChange={(e) => onChange(e.target.checked)} />
      <span className="track"><span className="knob" /></span>
      {label && <span className="tg-label">{label}</span>}
    </label>
  );
}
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
function Card({ title, right, children, className = "", accent }: { title: string; right?: ReactNode; children: ReactNode; className?: string; accent?: string }) {
  return (
    <section className={`card ${className}`} style={accent ? { ["--accent" as string]: accent } : undefined}>
      <header><h3>{title}</h3><span className="spacer" />{right}</header>
      <div className="card-body">{children}</div>
    </section>
  );
}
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

/** barra de vida/mana com as marcas de onde o helper age */
function Bar({ kind, value, max, markers }: { kind: "hp" | "mp"; value: number; max: number; markers: Array<{ pct: number; label: string; icon?: ReactNode }> }) {
  const pct = max > 0 ? Math.max(0, Math.min(100, (value / max) * 100)) : 0;
  return (
    <div className={`lbar ${kind}`}>
      <div className="lbar-text"><span>{kind === "hp" ? "Vida" : "Mana"}</span><b>{value} / {max}</b><span className="lbar-pct">{Math.round(pct)}%</span></div>
      <div className="lbar-track">
        <div className="lbar-fill" style={{ width: `${pct}%` }} />
        {markers.map((m, i) => <div key={i} className="lbar-mark" style={{ left: `${m.pct}%` }} title={m.label}><span className="lbar-tick" /><span className="lbar-lbl">{m.icon}{m.pct}%</span></div>)}
      </div>
    </div>
  );
}

export const KIND_ICON: Record<HelperLogKind, string> = { heal: "✚", potion: "◉", shooter: "✦", rune: "◆", target: "◎", haste: "➤", tool: "⚙", friend: "♥", warn: "!", error: "×" };
const COUNTS = [1, 2, 3, 4, 5, 6, 7, 8].map((n) => ({ value: n, label: String(n) }));
const PRIOS = [1, 2, 3, 4, 5, 6, 7, 8, 9].map((n) => ({ value: n, label: String(n) }));
const REPEATS = [0, 1, 2, 3, 4, 5, 6].map((n) => ({ value: n, label: n ? `a cada ${n}` : "sempre" }));
const PERCENTS = [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100].map((n) => ({ value: n, label: `${n}%` }));
const TABS = [["autopilot", "Autopilot"], ["cura", "Cura"], ["shooter", "Shooter"], ["amigos", "Amigos"], ["extras", "Extras"]] as const;
type Tab = (typeof TABS)[number][0];
type PickTarget = { kind: "heal" | "training" | "haste"; i: number } | { kind: "potion"; i: number } | { kind: "shooter"; i: number } | { kind: "rune"; i: number };
export const ago = (now: number, at: number) => { const s = Math.max(0, Math.round((now - at) / 1000)); return s < 60 ? `${s}s` : `${Math.floor(s / 60)}min`; };

/**
 * Helper como painel VIVO: em cima o que esta' acontecendo agora (vida/mana com as marcas
 * de cura, alvo, proxima spell com cooldown, feed das acoes, motivo de cada funcao estar
 * parada); embaixo as abas de configuracao (cura, shooter, amigos, extras).
 */
export function HelperWindow({ session, scene, onClose }: { session: GameSession; scene: MapScene; onClose(): void }) {
  const h = session.helper;
  const c = h.config;
  const st = h.status;
  const p = session.player;
  const upd = (fn: (c: HelperConfig) => void) => h.update(fn);
  const prof = (cfg: HelperConfig) => cfg.shooterProfiles[cfg.selectedShooterProfile]!;
  const profile = h.profile;
  const profileNames = Object.keys(c.shooterProfiles);
  const healing = h.healingSpells();
  const offensive = h.offensiveSpells();
  const [tab, setTab] = useState<Tab>("autopilot");
  const [pick, setPick] = useState<PickTarget | null>(null);
  const [pickPos, setPickPos] = useState({ x: 0, y: 0 });
  const [io, setIo] = useState<string | null>(null);
  const [, setTick] = useState(0);
  // relogio da parte viva (cooldown, "ha 3s")
  useEffect(() => { const t = setInterval(() => setTick((n) => n + 1), 250); return () => clearInterval(t); }, []);
  const now = Date.now();

  const openPick = (t: PickTarget) => (e: React.MouseEvent) => {
    const r = (e.currentTarget as HTMLElement).getBoundingClientRect();
    setPickPos({ x: Math.min(r.left, window.innerWidth - 330), y: Math.min(r.bottom + 4, window.innerHeight - 350) });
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
      else if (t.kind === "potion") { cfg.potions[t.i]!.id = key; const pt = POTIONS.find((x) => x.id === key); if (pt?.type === "mana") cfg.potions[t.i]!.priority = 2; else if (cfg.potions[t.i]!.priority === 2) cfg.potions[t.i]!.priority = 0; }
      else if (t.kind === "shooter") prof(cfg).spells[t.i]!.id = key;
      else if (t.kind === "rune") prof(cfg).runes[t.i]!.id = key;
    });
    setPick(null);
  };
  const newProfile = () => { const name = window.prompt("Nome do preset:", `Preset ${profileNames.length + 1}`)?.trim(); if (!name || c.shooterProfiles[name]) return; upd((cfg) => { cfg.shooterProfiles[name] = defaultShooterProfile(); cfg.selectedShooterProfile = name; }); };
  const renameProfile = () => { const name = window.prompt("Novo nome:", c.selectedShooterProfile)?.trim(); if (!name || name === c.selectedShooterProfile || c.shooterProfiles[name]) return; upd((cfg) => { cfg.shooterProfiles[name] = prof(cfg); delete cfg.shooterProfiles[cfg.selectedShooterProfile]; cfg.selectedShooterProfile = name; }); };
  const removeProfile = () => { if (profileNames.length <= 1 || !window.confirm(`Apagar o preset "${c.selectedShooterProfile}"?`)) return; upd((cfg) => { delete cfg.shooterProfiles[cfg.selectedShooterProfile]; cfg.selectedShooterProfile = Object.keys(cfg.shooterProfiles)[0]!; }); };
  const spellSlot = (id: number, t: PickTarget, opts: { turn?: boolean; badges?: ReactNode; testId?: string } = {}) => {
    const s = h.catalog.get(id);
    return <Slot filled={!!s} title={s ? `${s.name} — ${s.words}` : "escolher spell"} onClick={openPick(t)} turn={opts.turn} badges={opts.badges} testId={opts.testId}><SpellIcon spell={s} /></Slot>;
  };
  const itemSlot = (id: number, t: PickTarget, testId?: string, name?: string) => (
    <Slot filled={!!(id && scene.things.get(id, ThingCategory.Item))} title={name ?? (id ? `item ${id}` : "escolher")} onClick={openPick(t)} testId={testId}><ItemPic id={id} scene={scene} /></Slot>
  );
  const potionName = (id: number) => POTIONS.find((x) => x.id === id)?.name;

  // ---- parte viva
  const hpMarks = [
    ...c.spells.filter((s) => s.id).map((s) => ({ pct: s.percent, label: `${h.catalog.get(s.id)?.name ?? "spell"} abaixo de ${s.percent}%`, icon: <SpellIcon spell={h.catalog.get(s.id)} size={14} /> })),
    ...c.potions.filter((x) => x.id && x.priority < 2).map((x) => ({ pct: x.percent, label: `${potionName(x.id) ?? "potion"} abaixo de ${x.percent}%`, icon: <span className="mk-pot" /> })),
  ];
  const mpMarks = [
    ...c.potions.filter((x) => x.id && x.priority === 2).map((x) => ({ pct: x.percent, label: `${potionName(x.id) ?? "potion"} abaixo de ${x.percent}%`, icon: <span className="mk-pot mana" /> })),
    ...(c.training[0]?.enabled && c.training[0].id ? [{ pct: c.training[0].percent, label: `treino acima de ${c.training[0].percent}%` }] : []),
  ];
  const target = st.targetId ? session.map.getCreatureById(st.targetId) : undefined;
  const turnCfg = st.turnSlot >= 0 ? profile.spells[st.turnSlot] : undefined;
  const turnSpell = turnCfg ? h.catalog.get(turnCfg.id) : undefined;
  let cdFrac = 0, cdLeft = 0;
  if (turnSpell) {
    const untils = [p.spellCooldowns.get(turnSpell.id) ?? 0, ...Object.keys(turnSpell.group).map((g) => p.groupCooldowns.get(Number(g)) ?? 0)];
    cdLeft = Math.max(0, Math.max(...untils) - now);
    cdFrac = Math.min(1, cdLeft / Math.max(turnSpell.exhaustion, 1000));
  }
  const shooterOn = h.enabled && c.magicShooterEnabled;
  const targetOn = h.enabled && c.autoTargetEnabled;
  const healOn = h.enabled && (c.spells.some((s) => s.id) || c.potions.some((x) => x.id));
  const feed = [...st.log].reverse().slice(0, 9);

  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <section className={`hw ${h.enabled ? "on" : "off"}`} data-testid="helper-window" onMouseDown={(e) => e.stopPropagation()}>
        <header className="hw-head">
          <div className="hw-brand"><span className="hw-title">Helper</span><span className="hw-sub">{p.name}</span></div>
          <button type="button" className={`power ${h.enabled ? "on" : ""}`} data-testid="helper-master" onClick={() => h.setEnabled(!h.enabled)}>
            <span className="power-dot" />{h.enabled ? "ATIVO" : "DESLIGADO"}
          </button>
          <div className="chips">
            <span className={`chip ${healOn ? "on" : ""}`} title={st.reasons.heal}><span className="chip-k">Cura</span>{healOn ? st.reasons.heal || "pronta" : "off"}</span>
            <span className={`chip ${targetOn ? "on" : ""}`} title={st.reasons.target}><span className="chip-k">Alvo</span>{targetOn ? st.reasons.target || "procurando" : "off"}</span>
            <span className={`chip ${shooterOn ? "on" : ""}`} title={st.reasons.shooter}><span className="chip-k">Shooter</span>{shooterOn ? st.reasons.shooter || "pronto" : "off"}</span>
          </div>
          <span className="spacer" />
          <button type="button" className="ghost" onClick={() => setIo(io === null ? h.toJSON() : null)}>Exportar / Importar</button>
          <button type="button" className="ghost close" title="Fechar" onClick={onClose}>×</button>
        </header>
        {io !== null && (
          <div className="hw-io">
            <textarea value={io} onChange={(e) => setIo(e.target.value)} spellCheck={false} />
            <div className="hw-io-actions">
              <span className="hint">Mesmo formato do helper.json do client desktop.</span><span className="spacer" />
              <button type="button" className="ghost" onClick={() => { void navigator.clipboard?.writeText(io); }}>Copiar</button>
              <button type="button" className="primary" onClick={() => { h.load(io); h.update(() => { /* persiste */ }); setIo(null); }}>Aplicar</button>
            </div>
          </div>
        )}

        <div className="live">
          <div className="live-card vitals">
            <div className="live-avatar"><OutfitPreview scene={scene} outfit={p.outfit} mounted={false} walking={false} direction={2} /></div>
            <div className="live-bars">
              <Bar kind="hp" value={p.stats.health} max={p.stats.maxHealth} markers={hpMarks} />
              <Bar kind="mp" value={p.stats.mana} max={p.stats.maxMana} markers={mpMarks} />
              <div className="live-why"><span className="dot heal" />{st.reasons.heal || "cura: nada configurado"}<span className="sep" /><span className="dot mana" />{st.reasons.mana || "mana: sem potion"}</div>
            </div>
          </div>
          <div className={`live-card target ${target ? "has" : ""}`}>
            <div className="live-h"><span>Alvo</span><Toggle small checked={c.autoTargetEnabled} testId="target-enable" onChange={(v) => upd((cfg) => { cfg.autoTargetEnabled = v; })} /></div>
            {target ? (
              <>
                <div className="tgt-name">{target.name}</div>
                <div className="tgt-bar"><div className="tgt-fill" style={{ width: `${target.healthPercent}%` }} /></div>
                <div className="tgt-meta">{target.healthPercent}% de vida · {AUTO_TARGET_MODES.find((m) => m.value === c.autoTargetMode)?.label.toLowerCase()}</div>
              </>
            ) : (
              <div className="tgt-empty"><span className={`pulse ${targetOn ? "" : "off"}`} />{targetOn ? st.reasons.target || "procurando monstro…" : "auto target desligado"}</div>
            )}
          </div>
          <div className={`live-card next ${shooterOn ? "" : "dim"}`}>
            <div className="live-h"><span>Shooter</span><Toggle small checked={c.magicShooterEnabled} testId="shooter-enable" onChange={(v) => upd((cfg) => { cfg.magicShooterEnabled = v; })} /></div>
            <div className="next-body">
              <div className="ring" style={{ ["--frac" as string]: cdFrac }}>
                <div className="ring-in">{turnSpell ? <SpellIcon spell={turnSpell} size={40} /> : <span className="plus">+</span>}</div>
                {cdLeft > 0 && <span className="ring-cd">{(cdLeft / 1000).toFixed(1)}s</span>}
              </div>
              <div className="next-txt">
                <div className="next-name">{turnSpell ? turnSpell.name : "nenhuma spell na vez"}</div>
                <div className="next-why">{shooterOn ? (st.turnSlot >= 0 && st.slotReasons[st.turnSlot]) || st.reasons.shooter || "pronto" : "desligado"}</div>
                <div className="next-preset">preset <b>{c.selectedShooterProfile}</b></div>
              </div>
            </div>
          </div>
          <div className="live-card feed">
            <div className="live-h"><span>Aconteceu agora</span><span className="hint">{st.log.length ? `${st.log.length} acoes` : ""}</span></div>
            {feed.length === 0 ? <div className="feed-empty">Nada ainda. Ligue uma funcao e o que o helper fizer aparece aqui.</div> : (
              <ul className="feed-list">
                {feed.map((e, i) => <li key={`${e.at}-${i}`} className={`k-${e.kind}`}><span className="feed-ic">{KIND_ICON[e.kind]}</span><span className="feed-txt">{e.text}</span><span className="feed-ago">{ago(now, e.at)}</span></li>)}
              </ul>
            )}
          </div>
        </div>

        <nav className="tabs">
          {TABS.map(([id, label]) => <button key={id} type="button" className={tab === id ? "on" : ""} onClick={() => setTab(id)}>{label}</button>)}
        </nav>

        {tab === "autopilot" && <AutopilotTab session={session} />}

        {tab === "cura" && (
          <div className="hw-two">
            <Card title="Cura por spell" accent="#56d364" right={<span className="hint">fala a spell quando a vida cai abaixo da marca</span>}>
              {c.spells.map((s, i) => (
                <div className="row3" key={i}>
                  {spellSlot(s.id, { kind: "heal", i }, { testId: `heal-slot-${i}` })}
                  <span className="name">{h.catalog.get(s.id)?.name ?? <span className="hint">vazio</span>}<small>{h.catalog.get(s.id)?.words ?? "clique no slot para escolher"}</small></span>
                  <Pct prefix="vida ≤" value={s.percent} testId={`heal-percent-${i}`} onChange={(v) => upd((cfg) => { cfg.spells[i]!.percent = v; })} />
                </div>
              ))}
            </Card>
            <Card title="Potions" accent="#ff6b6b" right={<span className="hint">so' o que esta' equipado ou em mochila aberta</span>}>
              {c.potions.map((x, i) => (
                <div className="row3" key={i}>
                  {itemSlot(x.id, { kind: "potion", i }, `potion-slot-${i}`, potionName(x.id))}
                  <span className="name">{potionName(x.id) ?? <span className="hint">vazio</span>}
                    <small><Sel value={x.priority} title="ordem entre as de vida / mana" options={[{ value: 0, label: "vida · 1a" }, { value: 1, label: "vida · 2a" }, { value: 2, label: "mana" }]} onChange={(v) => upd((cfg) => { cfg.potions[i]!.priority = v; })} /></small>
                  </span>
                  <Pct prefix={x.priority === 2 ? "mana ≤" : "vida ≤"} value={x.percent} testId={`potion-percent-${i}`} onChange={(v) => upd((cfg) => { cfg.potions[i]!.percent = v; })} />
                </div>
              ))}
            </Card>
            <Card title="Auto haste" accent="#4fb0e6" right={<Toggle small checked={c.haste[0]?.enabled ?? false} testId="haste-enable" onChange={(v) => upd((cfg) => { cfg.haste[0]!.enabled = v; if (v) cfg.training[0]!.enabled = false; })} />}>
              <div className="row3">
                {spellSlot(c.haste[0]?.id ?? 0, { kind: "haste", i: 0 }, { testId: "haste-slot" })}
                <span className="name">{h.catalog.get(c.haste[0]?.id ?? 0)?.name ?? <span className="hint">nenhuma spell</span>}<small>renova sozinho quando acaba</small></span>
                <Toggle small checked={c.haste[0]?.safecast ?? false} label="tambem em PZ" onChange={(v) => upd((cfg) => { cfg.haste[0]!.safecast = v; })} />
              </div>
            </Card>
            <Card title="Mana training" accent="#4fb0e6" right={<Toggle small checked={c.training[0]?.enabled ?? false} onChange={(v) => upd((cfg) => { cfg.training[0]!.enabled = v; if (v) cfg.haste[0]!.enabled = false; })} />}>
              <div className="row3">
                {spellSlot(c.training[0]?.id ?? 0, { kind: "training", i: 0 })}
                <span className="name">{h.catalog.get(c.training[0]?.id ?? 0)?.name ?? <span className="hint">nenhuma spell</span>}<small>gasta mana para treinar magic level</small></span>
                <span className="hint">mana ≥ <Sel value={c.training[0]?.percent ?? 0} options={PERCENTS} onChange={(v) => upd((cfg) => { cfg.training[0]!.percent = v; })} /></span>
              </div>
            </Card>
          </div>
        )}

        {tab === "shooter" && (
          <Card title="Shooter" accent="#f0c75e" className="hw-shooter" right={
            <>
              <span className="lbl">Alvo</span>
              <Sel value={c.autoTargetMode} testId="target-mode" options={AUTO_TARGET_MODES} onChange={(v) => upd((cfg) => { cfg.autoTargetMode = v; })} />
              <Toggle small checked={c.magicShooterStrictOrder} label="Ordem estrita" onChange={(v) => upd((cfg) => { cfg.magicShooterStrictOrder = v; })} />
              <Toggle small checked={c.magicShooterHotkeyPriority} label="Hotkey tem prioridade" onChange={(v) => upd((cfg) => { cfg.magicShooterHotkeyPriority = v; })} />
            </>
          }>
            <div className="row presets">
              <span className="lbl">Preset</span>
              <Sel value={c.selectedShooterProfile} testId="shooter-preset" options={profileNames.map((n) => ({ value: n, label: n }))} onChange={(v) => upd((cfg) => { cfg.selectedShooterProfile = v; })} />
              <button type="button" className="ghost" onClick={newProfile}>Novo</button>
              <button type="button" className="ghost" onClick={renameProfile}>Renomear</button>
              <button type="button" className="ghost danger" onClick={removeProfile} disabled={profileNames.length <= 1}>Apagar</button>
            </div>
            <div className="stable">
              <div className="sh-head"><span>Spell</span><span>Mana ≥</span><span>Bichos</span><span>Prio</span><span title="solta mesmo com 1 bicho">Forcar</span><span title="fora da rotacao: solta sempre que puder">Livre</span><span>Repete</span><span>Modo</span><span>Agora</span></div>
              {profile.spells.map((s, i) => {
                const spell = h.catalog.get(s.id);
                const badges = <>{spell?.castOnPosition && s.castMode > 0 && <span className="badge cast">{s.castMode === 1 ? "T" : "S"}</span>}{s.repeatEvery > 0 && <span className="badge rep">{s.repeatEvery}</span>}{s.outOfCycle && <span className="badge cyc">∞</span>}</>;
                const turn = st.turnSlot === i && c.magicShooterEnabled;
                const why = shooterOn && spell ? st.slotReasons[i] || "" : "";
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
                    <span className={`why ${why === "soltou agora" ? "ok" : ""}`}>{why}</span>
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
              <span className="spacer" />
              <span className="hint">Shooter e auto target desligam sozinhos em zona de protecao.</span>
            </div>
          </Card>
        )}

        {tab === "amigos" && (
          <Card title="Cura em amigo" accent="#c9a6ff" right={<span className="hint">so' em party, com o amigo a vista</span>}>
            {([...c.friendhealing.map((f, i) => ({ f, i, kind: "sio" as const })), ...c.gransiohealing.map((f, i) => ({ f, i, kind: "gran" as const }))]).map(({ f, i, kind }) => (
              <div className="row" key={`${kind}${i}`}>
                <span className={`pill ${kind === "gran" ? "purple" : ""}`}>{kind === "gran" ? "gran sio" : "sio"}</span>
                <input type="text" className="txt" placeholder="nome do amigo" value={f.name} onChange={(e) => upd((cfg) => { (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing)[i]!.name = e.target.value; })} />
                <Pct prefix="vida ≤" value={f.percent} onChange={(v) => upd((cfg) => { (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing)[i]!.percent = v; })} />
                <Toggle small checked={f.enabled} onChange={(v) => upd((cfg) => { (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing)[i]!.enabled = v; })} />
              </div>
            ))}
          </Card>
        )}

        {tab === "extras" && (
          <div className="hw-two">
            <Card title="Ferramentas" accent="#9a9484">
              <div className="list">
                <Toggle small checked={c.autoChangeGold} label={<>Trocar moedas <span className="hint">— pilhas de 100 nas mochilas abertas</span></>} onChange={(v) => upd((cfg) => { cfg.autoChangeGold = v; })} />
                <Toggle small checked={c.autoEatFood} label={<>Comer sozinho <span className="hint">— quando a regeneracao acaba</span></>} onChange={(v) => upd((cfg) => { cfg.autoEatFood = v; })} />
                <Toggle small checked={c.autoReconnect} label={<>Reconectar sozinho <span className="hint">— 3 s depois de cair</span></>} onChange={(v) => upd((cfg) => { cfg.autoReconnect = v; })} />
              </div>
            </Card>
            <Card title="Exercise training" accent="#9a9484"><div className="hint">Em breve: exercise weapon no dummy.</div></Card>
          </div>
        )}

        {pick && (
          <div style={{ position: "fixed", left: pickPos.x, top: pickPos.y, zIndex: 30 }}>
            {pick.kind === "potion" ? (
              <Picker items={POTIONS.map((x) => ({ key: x.id, label: x.name, sub: x.type === "mana" ? "mana" : "vida" }))} render={(it) => <ItemPic id={it.key} scene={scene} />} onPick={applyPick} onClose={closePick} />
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
