import { useState, type ReactNode } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { AUTO_TARGET_MODES, POTIONS, defaultShooterProfile, type HelperConfig } from "@/core/helper/HelperConfig";
import { AVOID_MODES, STANCE_MODES } from "@/core/helper/Stance";
import { HelperEngine } from "@/core/helper/HelperEngine";
import { SpellIcon } from "../components/HelperWindow";
import { ItemIcon } from "../components/ItemIcon";
import { Switch } from "../components/ui/switch";
import { SimpleSelect as Sel } from "../components/ui/select";
import { Input, Textarea } from "../components/ui/input";
import { Icon, type IconName } from "./icons";
import { MonsterIgnoreList } from "../components/MonsterIgnoreList";
import "./HelperSections.css";

/**
 * Uma TELA por funcao do Helper no celular. Antes qualquer cartao abria a janela
 * inteira (a do desktop, com abas e tabelas de 9 colunas) e o jogador tinha que
 * cacar o campo certo. Aqui cada funcao tem o seu componente, com so' o que ela
 * precisa e do tamanho do dedo. A janela completa continua existindo no desktop.
 */
export type HelperSectionId = "cura" | "target" | "shooter" | "potions" | "postura" | "amigos" | "rota" | "extras";

export const HELPER_SECTIONS: Record<HelperSectionId, { title: string; icon: IconName; color: string }> = {
  cura: { title: "Cura", icon: "heart", color: "#e8474b" },
  target: { title: "Ataca sozinho", icon: "target", color: "var(--sh-gold)" },
  shooter: { title: "Solta magias", icon: "zap", color: "#3f8cff" },
  potions: { title: "Poções", icon: "flask", color: "#3f8cff" },
  postura: { title: "Postura", icon: "shield", color: "var(--sh-ok)" },
  amigos: { title: "Cura em amigo", icon: "heart", color: "#c9a6ff" },
  rota: { title: "Rota", icon: "route", color: "#4fb0e6" },
  extras: { title: "Extras", icon: "settings", color: "var(--muted)" },
};

/** passo 5, como o PercentField do desktop: com multiplos de 10 um valor 35 vindo de la' nao era alcancavel */
const PERCENTS = Array.from({ length: 21 }, (_, i) => i * 5).map((n) => ({ value: n, label: `${n}%` }));
const COUNTS = [1, 2, 3, 4, 5, 6, 7, 8].map((n) => ({ value: n, label: `${n}+` }));
const DISTANCES = [1, 2, 3, 4, 5, 6].map((n) => ({ value: n, label: `${n} SQM` }));
const FLEES = [0, 10, 20, 30, 40, 50, 60, 70].map((n) => ({ value: n, label: n ? `foge < ${n}%` : "nunca foge" }));
const DANGERS = [0, 1, 2, 3, 4, 5].map((n) => ({ value: n, label: `perigo ${n}` }));
const PRIOS = [1, 2, 3, 4, 5, 6, 7, 8, 9].map((n) => ({ value: n, label: `${n}` }));
const PRIOS_RULE = [0, 1, 2, 3, 4, 5].map((n) => ({ value: n, label: n ? `prio ${n}` : "sem prio" }));
const REPEATS = [0, 1, 2, 3, 4, 5, 6].map((n) => ({ value: n, label: n ? `a cada ${n}` : "sempre" }));
const CAST_MODES = [{ value: 0, label: "no alvo" }, { value: 1, label: "posicao do alvo" }, { value: 2, label: "em mim" }];
const HPS = [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100].map((n) => ({ value: n, label: `${n}%` }));

// ------------------------------------------------------------------ pecas
/** lista de escolha em tela cheia: no dedo, popover ancorado nao serve */
function PickerSheet({ title, items, onPick, onClose, empty }: {
  title: string;
  items: Array<{ key: number; label: string; sub?: string; icon: ReactNode }>;
  onPick(key: number): void;
  onClose(): void;
  empty?: string;
}) {
  const [q, setQ] = useState("");
  const f = q.trim().toLowerCase();
  const list = f ? items.filter((it) => it.label.toLowerCase().includes(f) || (it.sub ?? "").toLowerCase().includes(f)) : items;
  return (
    <div className="hs-picker" data-testid="helper-picker-sheet">
      <header>
        <button type="button" onClick={onClose} aria-label="voltar"><Icon name="chev" size={16} className="back" /></button>
        <b>{title}</b>
      </header>
      <Input type="text" placeholder="Buscar…" value={q} onChange={(e) => setQ(e.target.value)} />
      <ul>
        <li onClick={() => onPick(0)}><span className="ic" /><span className="nm">Nenhum</span></li>
        {items.length === 0 && empty && <li className="empty">{empty}</li>}
        {list.map((it) => (
          <li key={it.key} onClick={() => onPick(it.key)}>
            <span className="ic">{it.icon}</span>
            <span className="nm">{it.label}{it.sub && <small>{it.sub}</small>}</span>
          </li>
        ))}
      </ul>
    </div>
  );
}

/** linha de slot: icone grande, nome/subtexto e um controle a direita */
function SlotRow({ icon, name, sub, filled, onPick, right, testId }: {
  icon: ReactNode; name: string; sub?: string; filled: boolean; onPick(): void; right?: ReactNode; testId?: string;
}) {
  return (
    <div className="hs-slot">
      <button type="button" className={`hs-slot-ic${filled ? " filled" : ""}`} onClick={onPick} data-testid={testId} aria-label={`escolher ${name}`}>
        {filled ? icon : <span className="plus">+</span>}
      </button>
      <button type="button" className="hs-slot-txt" onClick={onPick}>
        <b>{name}</b>
        {sub && <small>{sub}</small>}
      </button>
      {right}
    </div>
  );
}

function Card({ title, sub, action, children }: { title: string; sub?: string; action?: ReactNode; children: ReactNode }) {
  return (
    <section className="hs-card">
      <header>
        <div><b>{title}</b>{sub && <small>{sub}</small>}</div>
        {action}
      </header>
      {children}
    </section>
  );
}

function Field({ label, children }: { label: string; children: ReactNode }) {
  return <label className="hs-field"><span>{label}</span>{children}</label>;
}

/** legenda curta em cima do seletor: sozinho, um "5" nao diz se e' vida, mana ou bicho */
function Cap({ text, children }: { text: string; children: ReactNode }) {
  return <label className="hs-cap"><span>{text}</span>{children}</label>;
}

// ------------------------------------------------------------------ secoes
type SectionProps = { session: GameSession; scene: MapScene };
const upd = (session: GameSession) => (fn: (c: HelperConfig) => void) => session.helper.update(fn);

function CuraSection({ session, scene }: SectionProps) {
  const h = session.helper;
  const c = h.config;
  const set = upd(session);
  const [pick, setPick] = useState<{ kind: "heal" | "haste" | "training"; i: number } | null>(null);
  void scene;
  if (pick) {
    const spells = pick.kind === "haste" ? h.healingSpells().filter((s) => s.duration > 0) : h.healingSpells();
    const title = pick.kind === "haste" ? "Magia de haste" : pick.kind === "training" ? "Magia de training" : "Magia de cura";
    return (
      <PickerSheet
        title={title}
        items={spells.map((s) => ({ key: s.id, label: s.name, sub: s.words, icon: <SpellIcon spell={s} size={28} /> }))}
        onPick={(id) => {
          set((cfg) => {
            if (pick.kind === "haste") cfg.haste[0]!.id = id;
            else if (pick.kind === "training") cfg.training[0]!.id = id;
            else cfg.spells[pick.i]!.id = id;
          });
          setPick(null);
        }}
        onClose={() => setPick(null)}
      />
    );
  }
  return (
    <>
      <Card title="Magias de cura" sub="fala a magia quando a vida cai abaixo da marca">
        {c.spells.map((s, i) => {
          const spell = h.catalog.get(s.id);
          return (
            <SlotRow
              key={i}
              filled={!!spell}
              icon={<SpellIcon spell={spell} size={28} />}
              name={spell?.name ?? "vazio"}
              sub={spell?.words ?? "toque para escolher"}
              onPick={() => setPick({ kind: "heal", i })}
              testId={`hs-heal-${i}`}
              right={<Cap text="vida ≤"><Sel size="sm" value={s.percent} options={PERCENTS} onChange={(v) => set((cfg) => { cfg.spells[i]!.percent = v; })} /></Cap>}
            />
          );
        })}
      </Card>
      <Card
        title="Haste automática"
        sub="renova sozinho quando acaba"
        action={<Switch size="sm" checked={c.haste[0]?.enabled ?? false} data-testid="hs-haste" onCheckedChange={(v) => set((cfg) => { cfg.haste[0]!.enabled = v; if (v) cfg.training[0]!.enabled = false; })} />}
      >
        <SlotRow
          filled={!!h.catalog.get(c.haste[0]?.id ?? 0)}
          icon={<SpellIcon spell={h.catalog.get(c.haste[0]?.id ?? 0)} size={28} />}
          name={h.catalog.get(c.haste[0]?.id ?? 0)?.name ?? "nenhuma magia"}
          sub={h.catalog.get(c.haste[0]?.id ?? 0)?.words ?? "toque para escolher"}
          onPick={() => setPick({ kind: "haste", i: 0 })}
          right={<label className="hs-inline"><span>em PZ</span><Switch size="sm" checked={c.haste[0]?.safecast ?? false} onCheckedChange={(v) => set((cfg) => { cfg.haste[0]!.safecast = v; })} /></label>}
        />
      </Card>
      <Card
        title="Mana training"
        sub="gasta mana para treinar magic level"
        action={<Switch size="sm" checked={c.training[0]?.enabled ?? false} data-testid="hs-training" onCheckedChange={(v) => set((cfg) => { cfg.training[0]!.enabled = v; if (v) cfg.haste[0]!.enabled = false; })} />}
      >
        <SlotRow
          filled={!!h.catalog.get(c.training[0]?.id ?? 0)}
          icon={<SpellIcon spell={h.catalog.get(c.training[0]?.id ?? 0)} size={28} />}
          name={h.catalog.get(c.training[0]?.id ?? 0)?.name ?? "nenhuma magia"}
          sub={h.catalog.get(c.training[0]?.id ?? 0)?.words ?? "toque para escolher"}
          onPick={() => setPick({ kind: "training", i: 0 })}
          testId="hs-training-slot"
          right={<Cap text="mana ≥"><Sel size="sm" value={c.training[0]?.percent ?? 0} options={PERCENTS} onChange={(v) => set((cfg) => { cfg.training[0]!.percent = v; })} /></Cap>}
        />
      </Card>
    </>
  );
}

function PotionsSection({ session, scene }: SectionProps) {
  const h = session.helper;
  const c = h.config;
  const set = upd(session);
  const [pick, setPick] = useState<number | null>(null);
  const pic = (id: number) => {
    const type = id ? scene.things.get(id, ThingCategory.Item) : undefined;
    return type ? <ItemIcon item={new Item(type)} sheets={scene.sheets} sheetUrl={(f) => scene.sheetUrl(f)} draggable={false} /> : null;
  };
  const name = (id: number) => POTIONS.find((x) => x.id === id)?.name;
  if (pick !== null) {
    return (
      <PickerSheet
        title="Poção"
        items={POTIONS.map((x) => ({ key: x.id, label: x.name, sub: x.type === "mana" ? "mana" : "vida", icon: pic(x.id) }))}
        onPick={(id) => {
          set((cfg) => {
            cfg.potions[pick]!.id = id;
            const pt = POTIONS.find((x) => x.id === id);
            if (pt?.type === "mana") cfg.potions[pick]!.priority = 2;
            else if (cfg.potions[pick]!.priority === 2) cfg.potions[pick]!.priority = 0;
          });
          setPick(null);
        }}
        onClose={() => setPick(null)}
      />
    );
  }
  return (
    <Card title="Poções" sub="só o que está equipado ou em mochila aberta">
      {c.potions.map((x, i) => (
        <SlotRow
          key={i}
          filled={!!name(x.id)}
          icon={pic(x.id)}
          name={name(x.id) ?? "vazio"}
          sub={name(x.id) ? "toque para trocar" : "toque para escolher"}
          onPick={() => setPick(i)}
          testId={`hs-potion-${i}`}
          right={
            <span className="hs-two">
              <Cap text="ordem"><Sel size="sm" value={x.priority} options={[{ value: 0, label: "vida · 1a" }, { value: 1, label: "vida · 2a" }, { value: 2, label: "mana" }]} onChange={(v) => set((cfg) => { cfg.potions[i]!.priority = v; })} /></Cap>
              <Cap text={x.priority === 2 ? "mana ≤" : "vida ≤"}><Sel size="sm" value={x.percent} options={PERCENTS} onChange={(v) => set((cfg) => { cfg.potions[i]!.percent = v; })} /></Cap>
            </span>
          }
        />
      ))}
    </Card>
  );
}

function TargetSection({ session }: SectionProps) {
  const h = session.helper;
  const c = h.config;
  const st = h.status;
  const set = upd(session);
  const target = st.targetId ? session.map.getCreatureById(st.targetId) : undefined;
  return (
    <>
      <Card
        title="Ataca sozinho"
        sub="marca o monstro e ataca sem você clicar"
        action={<Switch size="sm" checked={c.autoTargetEnabled} data-testid="hs-target" onCheckedChange={(v) => set((cfg) => { cfg.autoTargetEnabled = v; })} />}
      >
        <Field label="Quem atacar primeiro">
          <Sel size="sm" value={c.autoTargetMode} options={AUTO_TARGET_MODES} testId="hs-target-mode" onChange={(v) => set((cfg) => { cfg.autoTargetMode = v; })} />
        </Field>
        <span className="mp-sub">Nunca atacar</span>
        <MonsterIgnoreList session={session} />
        <div className="hs-live">
          {target ? (
            <>
              <div className="hs-live-name">{target.name}</div>
              <div className="hs-bar"><i style={{ width: `${target.healthPercent}%` }} /></div>
              <small>{target.healthPercent}% de vida</small>
            </>
          ) : (
            <small>{c.autoTargetEnabled ? st.reasons.target || "procurando monstro…" : "desligado: você escolhe o alvo"}</small>
          )}
        </div>
      </Card>
      <p className="hs-note">Em zona de proteção ele se desliga sozinho. Como chegar perto do monstro é a <b>Postura</b>.</p>
    </>
  );
}

function ShooterSection({ session, scene }: SectionProps) {
  const h = session.helper;
  const c = h.config;
  const st = h.status;
  const set = upd(session);
  const prof = (cfg: HelperConfig) => cfg.shooterProfiles[cfg.selectedShooterProfile]!;
  const profile = h.profile;
  const names = Object.keys(c.shooterProfiles);
  const [pick, setPick] = useState<{ kind: "spell" | "rune"; i: number } | null>(null);
  /** linha com as opcoes avancadas abertas (uma por vez, para nao virar tabela) */
  const [more, setMore] = useState<number | null>(null);
  const pic = (id: number) => {
    const type = id ? scene.things.get(id, ThingCategory.Item) : undefined;
    return type ? <ItemIcon item={new Item(type)} sheets={scene.sheets} sheetUrl={(f) => scene.sheetUrl(f)} draggable={false} /> : null;
  };
  if (pick) {
    return pick.kind === "rune" ? (
      <PickerSheet
        title="Runa"
        items={h.catalog.runes.map((r) => ({ key: r.itemId, label: r.name, sub: h.hasItem(r.itemId) ? "na mochila" : "", icon: pic(r.itemId) }))}
        onPick={(id) => { set((cfg) => { prof(cfg).runes[pick.i]!.id = id; }); setPick(null); }}
        onClose={() => setPick(null)}
      />
    ) : (
      <PickerSheet
        title="Magia de ataque"
        items={h.offensiveSpells().map((s) => ({ key: s.id, label: s.name, sub: s.words, icon: <SpellIcon spell={s} size={28} /> }))}
        onPick={(id) => { set((cfg) => { prof(cfg).spells[pick.i]!.id = id; }); setPick(null); }}
        onClose={() => setPick(null)}
      />
    );
  }
  return (
    <>
      <Card
        title="Solta magias"
        sub="roda as magias do preset na ordem"
        action={<Switch size="sm" checked={c.magicShooterEnabled} data-testid="hs-shooter" onCheckedChange={(v) => set((cfg) => { cfg.magicShooterEnabled = v; })} />}
      >
        <Field label="Preset">
          <Sel size="sm" value={c.selectedShooterProfile} options={names.map((n) => ({ value: n, label: n }))} testId="hs-preset" onChange={(v) => set((cfg) => { cfg.selectedShooterProfile = v; })} />
        </Field>
        <div className="hs-actions">
          <button type="button" onClick={() => {
            const name = window.prompt("Nome do preset:", `Preset ${names.length + 1}`)?.trim();
            if (!name || c.shooterProfiles[name]) return;
            set((cfg) => { cfg.shooterProfiles[name] = defaultShooterProfile(); cfg.selectedShooterProfile = name; });
          }}>Novo preset</button>
          <button type="button" onClick={() => {
            const name = window.prompt("Novo nome:", c.selectedShooterProfile)?.trim();
            if (!name || name === c.selectedShooterProfile || c.shooterProfiles[name]) return;
            set((cfg) => { cfg.shooterProfiles[name] = prof(cfg); delete cfg.shooterProfiles[cfg.selectedShooterProfile]; cfg.selectedShooterProfile = name; });
          }}>Renomear</button>
          <button type="button" disabled={names.length <= 1} onClick={() => {
            if (!window.confirm(`Apagar o preset "${c.selectedShooterProfile}"?`)) return;
            set((cfg) => { delete cfg.shooterProfiles[cfg.selectedShooterProfile]; cfg.selectedShooterProfile = Object.keys(cfg.shooterProfiles)[0]!; });
          }}>Apagar</button>
        </div>
        {/* os dois mudam a REGRA da rotacao, entao ficam junto do preset e nao dentro de cada linha */}
        <label className="hs-switch"><span><b>Ordem estrita</b><small>rodizio de verdade; sem isso vale sempre a de cima que puder</small></span><Switch size="sm" checked={c.magicShooterStrictOrder} data-testid="hs-strict" onCheckedChange={(v) => set((cfg) => { cfg.magicShooterStrictOrder = v; })} /></label>
        <label className="hs-switch"><span><b>Hotkey tem prioridade</b><small>espera 1 s depois de algo que voce fez na mao</small></span><Switch size="sm" checked={c.magicShooterHotkeyPriority} data-testid="hs-hotkeyprio" onCheckedChange={(v) => set((cfg) => { cfg.magicShooterHotkeyPriority = v; })} /></label>
      </Card>
      <Card title="Magias do preset" sub="mana mínima e quantos monstros na tela">
        {profile.spells.map((s, i) => {
          const spell = h.catalog.get(s.id);
          const turn = st.turnSlot === i && c.magicShooterEnabled;
          const why = c.magicShooterEnabled ? st.slotReasons[i] || "" : "";
          const open = more === i;
          return (
            <div className="hs-row" key={i}>
              <SlotRow
                filled={!!spell}
                icon={<SpellIcon spell={spell} size={28} />}
                name={spell?.name ?? "slot livre"}
                sub={spell ? `${spell.words}${turn ? " · na vez" : ""}${why ? ` · ${why}` : ""}` : "toque para escolher"}
                onPick={() => setPick({ kind: "spell", i })}
                testId={`hs-shooter-${i}`}
                right={
                  <span className="hs-two">
                    <Cap text="mana ≥"><Sel size="sm" value={s.percent} options={PERCENTS} onChange={(v) => set((cfg) => { prof(cfg).spells[i]!.percent = v; })} /></Cap>
                    <Cap text="bichos"><Sel size="sm" value={s.creatures} options={COUNTS} onChange={(v) => set((cfg) => { prof(cfg).spells[i]!.creatures = v; })} /></Cap>
                    <button type="button" className={`hs-more${open ? " open" : ""}`} data-testid={`hs-shooter-more-${i}`} aria-label="mais opções" onClick={() => setMore(open ? null : i)}><Icon name="chev" size={14} /></button>
                  </span>
                }
              />
              {open && (
                <div className="hs-extra" data-testid={`hs-shooter-extra-${i}`}>
                  <Cap text="prioridade"><Sel size="sm" value={s.priority} options={PRIOS} onChange={(v) => set((cfg) => { prof(cfg).spells[i]!.priority = v; })} /></Cap>
                  <Cap text="repete"><Sel size="sm" value={s.repeatEvery} options={REPEATS} onChange={(v) => set((cfg) => { prof(cfg).spells[i]!.repeatEvery = v; })} /></Cap>
                  {spell?.castOnPosition && (
                    <Cap text="onde"><Sel size="sm" value={s.castMode} options={CAST_MODES} onChange={(v) => set((cfg) => { prof(cfg).spells[i]!.castMode = v; })} /></Cap>
                  )}
                  <label className="hs-inline"><span>forçar</span><Switch size="sm" checked={s.forceCast} onCheckedChange={(v) => set((cfg) => { prof(cfg).spells[i]!.forceCast = v; })} /></label>
                  <label className="hs-inline"><span>livre</span><Switch size="sm" checked={s.outOfCycle} onCheckedChange={(v) => set((cfg) => { prof(cfg).spells[i]!.outOfCycle = v; })} /></label>
                </div>
              )}
            </div>
          );
        })}
        <p className="hs-note">Forçar solta mesmo com um bicho só na área. Livre tira a magia do rodízio: ela sai sempre que puder.</p>
      </Card>
      <Card title="Runas" sub="usadas no alvo quando a área compensa">
        {profile.runes.map((r, i) => (
          <SlotRow
            key={i}
            filled={!!h.catalog.rune(r.id)}
            icon={pic(r.id)}
            name={h.catalog.rune(r.id)?.name ?? "vazia"}
            sub={r.forceCast ? "força com 1 monstro" : "toque para escolher"}
            onPick={() => setPick({ kind: "rune", i })}
            right={
              <span className="hs-two">
                <Cap text="bichos"><Sel size="sm" value={r.creatures} options={COUNTS} onChange={(v) => set((cfg) => { prof(cfg).runes[i]!.creatures = v; })} /></Cap>
                <label className="hs-inline"><span>forçar</span><Switch size="sm" checked={r.forceCast} onCheckedChange={(v) => set((cfg) => { prof(cfg).runes[i]!.forceCast = v; })} /></label>
              </span>
            }
          />
        ))}
      </Card>
    </>
  );
}

function PosturaSection({ session }: SectionProps) {
  const h = session.helper;
  const c = h.config;
  const set = upd(session);
  return (
    <>
      <Card title="Como agir com o monstro" sub={h.status.reasons.posture || "vale para qualquer monstro sem regra própria"}>
        <Field label="Padrão"><Sel size="sm" value={c.stance.mode} options={STANCE_MODES} testId="hs-stance-mode" onChange={(v) => set((cfg) => { cfg.stance.mode = v; })} /></Field>
        {c.stance.mode === "distance" && (
          <Field label="Distância"><Sel size="sm" value={c.stance.distance} options={DISTANCES} testId="hs-stance-distance" onChange={(v) => set((cfg) => { cfg.stance.distance = v; })} /></Field>
        )}
        <Field label="Fugir com vida baixa"><Sel size="sm" value={c.stance.fleeBelow} options={FLEES} onChange={(v) => set((cfg) => { cfg.stance.fleeBelow = v; })} /></Field>
        <Field label="Desviar de área"><Sel size="sm" value={c.stance.avoid} options={AVOID_MODES} onChange={(v) => set((cfg) => { cfg.stance.avoid = v; })} /></Field>
        <Field label="Perigo do monstro"><Sel size="sm" value={c.stance.danger} options={DANGERS} onChange={(v) => set((cfg) => { cfg.stance.danger = v; })} /></Field>
      </Card>
      <Card title="Nunca atacar" sub="o alvo automático pula esses monstros (e larga na hora se um for marcado)">
        <MonsterIgnoreList session={session} />
      </Card>
      <Card
        title="Regras por monstro"
        sub="uma linha por situação; sem regra vale o padrão"
        action={<button type="button" className="hs-add" data-testid="hs-rule-add" onClick={() => set((cfg) => { cfg.stanceRules.push({ name: "", mode: "distance", distance: 4, fleeBelow: 0, avoid: "none", danger: 1, priority: 0, enabled: true, minCount: 1, hpMin: 0, hpMax: 100 }); })}>+</button>}
      >
        {c.stanceRules.length === 0 && <p className="hs-note">Nenhuma regra ainda.</p>}
        {c.stanceRules.map((r, i) => (
          <div className="hs-rule" key={i} data-testid={`hs-rule-${i}`}>
            <div className="hs-rule-top">
              <Switch size="sm" checked={r.enabled} onCheckedChange={(v) => set((cfg) => { cfg.stanceRules[i]!.enabled = v; })} />
              <Input type="text" placeholder="nome do monstro" value={r.name} onChange={(e) => set((cfg) => { cfg.stanceRules[i]!.name = e.target.value; })} />
              <button type="button" className="hs-del" aria-label="remover" onClick={() => set((cfg) => { cfg.stanceRules.splice(i, 1); })}>×</button>
            </div>
            <div className="hs-rule-row">
              <Cap text="bichos"><Sel size="sm" value={r.minCount} options={COUNTS} onChange={(v) => set((cfg) => { cfg.stanceRules[i]!.minCount = v; })} /></Cap>
              <Cap text="vida de"><Sel size="sm" value={r.hpMin} options={HPS} onChange={(v) => set((cfg) => { cfg.stanceRules[i]!.hpMin = v; })} /></Cap>
              <Cap text="ate"><Sel size="sm" value={r.hpMax} options={HPS} onChange={(v) => set((cfg) => { cfg.stanceRules[i]!.hpMax = v; })} /></Cap>
              <Cap text="alvo"><Sel size="sm" value={r.priority} options={PRIOS_RULE} onChange={(v) => set((cfg) => { cfg.stanceRules[i]!.priority = v; })} /></Cap>
            </div>
            <div className="hs-rule-row">
              <Cap text="faz"><Sel size="sm" value={r.mode} options={STANCE_MODES} onChange={(v) => set((cfg) => { cfg.stanceRules[i]!.mode = v; })} /></Cap>
              {r.mode === "distance" && <Cap text="a"><Sel size="sm" value={r.distance} options={DISTANCES} onChange={(v) => set((cfg) => { cfg.stanceRules[i]!.distance = v; })} /></Cap>}
              <Cap text="fuga"><Sel size="sm" value={r.fleeBelow} options={FLEES} onChange={(v) => set((cfg) => { cfg.stanceRules[i]!.fleeBelow = v; })} /></Cap>
              <Cap text="area"><Sel size="sm" value={r.avoid} options={AVOID_MODES} onChange={(v) => set((cfg) => { cfg.stanceRules[i]!.avoid = v; })} /></Cap>
              <Cap text="perigo"><Sel size="sm" value={r.danger} options={DANGERS} onChange={(v) => set((cfg) => { cfg.stanceRules[i]!.danger = v; })} /></Cap>
            </div>
          </div>
        ))}
      </Card>
    </>
  );
}

function AmigosSection({ session }: SectionProps) {
  const c = session.helper.config;
  const set = upd(session);
  const rows = [
    ...c.friendhealing.map((f, i) => ({ f, i, kind: "sio" as const })),
    ...c.gransiohealing.map((f, i) => ({ f, i, kind: "gran" as const })),
  ];
  return (
    <Card title="Cura em amigo" sub="só em party e com o amigo à vista">
      {rows.map(({ f, i, kind }) => (
        <div className="hs-friend" key={`${kind}${i}`}>
          <span className={`hs-tag${kind === "gran" ? " gran" : ""}`}>{kind === "gran" ? "gran sio" : "sio"}</span>
          <Input type="text" placeholder="nome do amigo" value={f.name} onChange={(e) => set((cfg) => { (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing)[i]!.name = e.target.value; })} />
          <Cap text="vida ≤"><Sel size="sm" value={f.percent} options={PERCENTS} onChange={(v) => set((cfg) => { (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing)[i]!.percent = v; })} /></Cap>
          <Switch size="sm" checked={f.enabled} onCheckedChange={(v) => set((cfg) => { (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing)[i]!.enabled = v; })} />
        </div>
      ))}
    </Card>
  );
}

function RotaSection({ session }: SectionProps) {
  const h = session.helper;
  const c = h.config;
  const set = upd(session);
  const route = session.autopilot.route;
  return (
    <Card
      title="Rota da hunt"
      sub={h.status.reasons.route || "os pontos vêm do servidor ao ligar uma hunt"}
      action={<Switch size="sm" checked={c.route.follow} data-testid="hs-route" onCheckedChange={(v) => set((cfg) => { cfg.route.follow = v; })} />}
    >
      <Field label="Já conta como chegou a">
        <Sel size="sm" value={c.route.skipNearby} options={[1, 2, 3, 4, 5, 6, 8, 10].map((n) => ({ value: n, label: `${n} SQM` }))} onChange={(v) => set((cfg) => { cfg.route.skipNearby = v; })} />
      </Field>
      <p className="hs-note">A rota pausa enquanto você tem alvo. Ponto atual: <b>{h.status.routeNode || "—"}</b>{route.length ? ` de ${route.length}` : ""}.</p>
    </Card>
  );
}

function ExtrasSection({ session, scene }: SectionProps) {
  const h = session.helper;
  const c = h.config;
  const set = upd(session);
  const [pick, setPick] = useState(false);
  /** texto do helper.json aberto (null = fechado) */
  const [io, setIo] = useState<string | null>(null);
  const pic = (id: number) => {
    const type = id ? scene.things.get(id, ThingCategory.Item) : undefined;
    return type ? <ItemIcon item={new Item(type)} sheets={scene.sheets} sheetUrl={(f) => scene.sheetUrl(f)} draggable={false} /> : null;
  };
  if (pick) {
    return (
      <PickerSheet
        title="Exercise weapon"
        items={h.exerciseWeaponsAvailable().map((w) => ({ key: w.id, label: w.label, sub: `x${w.count}`, icon: pic(w.id) }))}
        empty="nenhuma exercise weapon no equipamento nem em mochila aberta"
        onPick={(id) => { set((cfg) => { cfg.exercise.id = id; }); setPick(false); }}
        onClose={() => setPick(false)}
      />
    );
  }
  return (
    <>
      <Card title="Ferramentas" sub="miúdos que rodam sozinhos">
        <label className="hs-switch"><span><b>Trocar moedas</b><small>pilhas de 100 nas mochilas abertas</small></span><Switch size="sm" checked={c.autoChangeGold} onCheckedChange={(v) => set((cfg) => { cfg.autoChangeGold = v; })} /></label>
        <label className="hs-switch"><span><b>Comer sozinho</b><small>quando a regeneração acaba</small></span><Switch size="sm" checked={c.autoEatFood} onCheckedChange={(v) => set((cfg) => { cfg.autoEatFood = v; })} /></label>
      </Card>
      <Card title="Exportar / importar" sub="mesmo formato do helper.json do client do desktop">
        {io === null ? (
          <div className="hs-actions"><button type="button" data-testid="hs-io-open" onClick={() => setIo(h.toJSON())}>Abrir o texto</button></div>
        ) : (
          <>
            <Textarea value={io} rows={7} spellCheck={false} data-testid="hs-io-text" onChange={(e) => setIo(e.target.value)} />
            <div className="hs-actions">
              <button type="button" onClick={() => { void navigator.clipboard?.writeText(io); }}>Copiar</button>
              <button type="button" onClick={() => { h.load(io); h.update(() => { /* persiste */ }); setIo(null); }}>Aplicar</button>
              <button type="button" onClick={() => setIo(null)}>Fechar</button>
            </div>
          </>
        )}
      </Card>
      <Card
        title="Exercise training"
        sub="usa a arma no dummy mais perto a cada 10 s"
        action={<Switch size="sm" checked={h.exerciseEnabled} data-testid="hs-exercise" onCheckedChange={(v) => h.setExerciseEnabled(v)} />}
      >
        <SlotRow
          filled={!!HelperEngine.exerciseLabel(c.exercise.id)}
          icon={pic(c.exercise.id)}
          name={HelperEngine.exerciseLabel(c.exercise.id) ?? "nenhuma arma"}
          sub={h.status.reasons.exercise || "desliga sozinho sem arma ou sem dummy"}
          onPick={() => setPick(true)}
          testId="hs-exercise-slot"
        />
      </Card>
    </>
  );
}

/** a tela da funcao escolhida */
export function HelperSection({ id, session, scene }: { id: HelperSectionId } & SectionProps) {
  const props = { session, scene };
  switch (id) {
    case "cura": return <CuraSection {...props} />;
    case "potions": return <PotionsSection {...props} />;
    case "target": return <TargetSection {...props} />;
    case "shooter": return <ShooterSection {...props} />;
    case "postura": return <PosturaSection {...props} />;
    case "amigos": return <AmigosSection {...props} />;
    case "rota": return <RotaSection {...props} />;
    case "extras": return <ExtrasSection {...props} />;
  }
}
