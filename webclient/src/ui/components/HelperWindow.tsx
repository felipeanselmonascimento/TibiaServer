import { useEffect, useRef, useState, type ReactNode } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { MonsterIgnoreList } from "./MonsterIgnoreList";
import { AUTO_TARGET_MODES, POTIONS, defaultShooterProfile, type HelperConfig } from "@/core/helper/HelperConfig";
import { AVOID_MODES, STANCE_MODES } from "@/core/helper/Stance";
import { SpellCatalog, type SpellInfo } from "@/core/helper/SpellCatalog";
import { HelperEngine, type HelperLogEntry, type HelperLogKind } from "@/core/helper/HelperEngine";
import { OutfitPreview } from "./OutfitWindow";
import { ItemIcon } from "./ItemIcon";
import { Icon, type IconName } from "../shell/icons";
import { Dialog, DialogContent, DialogDescription, DialogTitle } from "./ui/dialog";
import { Tabs, TabsContent, TabsList, TabsTrigger } from "./ui/tabs";
import { Button } from "./ui/button";
import { Switch } from "./ui/switch";
import { Input, Textarea } from "./ui/input";
import { PercentField } from "./ui/number-field";
import { Popover, PopoverContent } from "./ui/popover";
import { SimpleSelect as Sel } from "./ui/select";
import "./controls.css";
import "./HelperWindow.css";

// a folha de icones entra no cache antes da primeira janela (senao o primeiro paint sai em branco)
if (typeof Image !== "undefined") new Image().src = `${import.meta.env.BASE_URL}ui/helper/spell-icons-32x32.png`;

// ------------------------------------------------------------------ pecas do jogo (usadas tambem pelo HelperPanel e pelo celular)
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

export const KIND_ICON: Record<HelperLogKind, string> = { heal: "✚", potion: "◉", shooter: "✦", rune: "◆", target: "◎", haste: "➤", tool: "⚙", friend: "♥", exercise: "⚔", stance: "☗", warn: "!", error: "×" };
export const ago = (now: number, at: number) => { const s = Math.max(0, Math.round((now - at) / 1000)); return s < 60 ? `${s}s` : `${Math.floor(s / 60)}min`; };

const COUNTS = [1, 2, 3, 4, 5, 6, 7, 8].map((n) => ({ value: n, label: n === 1 ? "1 ou mais" : `${n} ou mais` }));
const PRIOS = [1, 2, 3, 4, 5, 6, 7, 8, 9].map((n) => ({ value: n, label: n === 1 ? "1 (mais alta)" : String(n) }));
const REPEATS = [0, 1, 2, 3, 4, 5, 6].map((n) => ({ value: n, label: n ? `a cada ${n} voltas` : "toda volta" }));
const CAST_MODES = [{ value: 0, label: "no alvo" }, { value: 1, label: "na posição do alvo" }, { value: 2, label: "em mim" }];
const COUNTS_MIN = [1, 2, 3, 4, 5, 6].map((n) => ({ value: n, label: n === 1 ? "qualquer quantidade" : `${n} ou mais na tela` }));
const HPS = [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100].map((n) => ({ value: n, label: `${n}%` }));
const DANGERS = [0, 1, 2, 3, 4, 5].map((n) => ({ value: n, label: n === 0 ? "0 (ignora)" : n === 5 ? "5 (foge dele)" : String(n) }));
const SKIPS = [1, 2, 3, 4, 5].map((n) => ({ value: n, label: `${n} SQM` }));
const DISTANCES = [1, 2, 3, 4, 5, 6].map((n) => ({ value: n, label: `${n} SQM` }));
const FLEES = [0, 10, 20, 30, 40, 50, 60, 70].map((n) => ({ value: n, label: n ? `vida abaixo de ${n}%` : "nunca" }));
const PRIOS_STANCE = [0, 1, 2, 3, 4, 5].map((n) => ({ value: n, label: n ? `prioridade ${n}` : "normal" }));
const AVOIDS = AVOID_MODES.map((m) => ({ value: m.value, label: m.label.replace(/^area: /, "") }));
const TARGET_HINTS: Record<number, string> = { 1: "o que estiver mais perto de você", 2: "o que estiver mais longe", 3: "o que tiver menos vida", 4: "o que tiver mais vida", 5: "onde a magia de área pega mais monstros", 6: "perto e com pouca vida", 7: "perto e com muita vida", 8: "longe e com pouca vida", 9: "longe e com muita vida" };

type SectionId = "cura" | "alvo" | "shooter" | "postura" | "rota" | "amigos" | "extras";
export type Tab = SectionId;
const SECTIONS: Array<{ id: SectionId; title: string; icon: IconName; color: string; desc: string }> = [
  { id: "cura", title: "Cura", icon: "heart", color: "#ef5b5f", desc: "Magias e poções que o Helper usa quando a sua vida ou mana cai." },
  { id: "alvo", title: "Ataca sozinho", icon: "target", color: "#f0b44c", desc: "Escolhe um monstro e ataca sem você precisar clicar." },
  { id: "shooter", title: "Solta magias", icon: "zap", color: "#5b9dff", desc: "Solta as magias de ataque em rodízio, seguindo as regras de cada uma." },
  { id: "postura", title: "Postura", icon: "shield", color: "#56d364", desc: "Como o personagem se posiciona perto dos monstros." },
  { id: "rota", title: "Rota", icon: "route", color: "#4fc3e6", desc: "Anda pelos pontos da hunt quando não há monstro para atacar." },
  { id: "amigos", title: "Cura em amigo", icon: "user", color: "#c9a6ff", desc: "Cura quem está na sua party quando a vida dele cai." },
  { id: "extras", title: "Extras", icon: "settings", color: "#a8a293", desc: "Haste, treino de magia, comida, moedas e exercise." },
];

type PickTarget = { kind: "heal" | "training" | "haste" | "potion" | "shooter" | "rune"; i: number } | { kind: "exercise" };
type FeedGroup = HelperLogEntry & { count: number };

/** acoes repetidas em sequencia viram uma linha so' ("x4"): o feed deixa de ser a mesma frase 9 vezes */
function groupFeed(log: HelperLogEntry[], max: number): FeedGroup[] {
  const out: FeedGroup[] = [];
  for (let i = log.length - 1; i >= 0 && out.length <= max; i--) {
    const e = log[i]!;
    const last = out[out.length - 1];
    if (last && last.text === e.text && last.kind === e.kind) last.count++;
    else out.push({ ...e, count: 1 });
  }
  return out.slice(0, max);
}

// ------------------------------------------------------------------ pecas de layout
/** campo com o rotulo EM CIMA: sem isso um "4" solto nao diz se e' mana, monstro ou prioridade */
function Field({ label, hint, children, wide }: { label: string; hint?: string; children: ReactNode; wide?: boolean }) {
  return (
    <div className={`hx-field${wide ? " wide" : ""}`}>
      <span className="hx-field-l">{label}</span>
      {children}
      {hint && <span className="hx-field-h">{hint}</span>}
    </div>
  );
}
/** linha de interruptor com titulo e explicacao de uma frase */
function ToggleRow({ title, text, checked, onChange, testId }: { title: string; text: string; checked: boolean; onChange(v: boolean): void; testId?: string }) {
  return (
    <label className="hx-toggle">
      <span className="hx-toggle-txt"><b>{title}</b><small>{text}</small></span>
      <Switch checked={checked} data-testid={testId} onCheckedChange={onChange} />
    </label>
  );
}
function Panel({ title, text, action, children, className }: { title: string; text?: string; action?: ReactNode; children: ReactNode; className?: string }) {
  return (
    <section className={`hx-panel${className ? ` ${className}` : ""}`}>
      <header className="hx-panel-head">
        <div><h4>{title}</h4>{text && <p>{text}</p>}</div>
        {action}
      </header>
      <div className="hx-panel-body">{children}</div>
    </section>
  );
}
/** icone clicavel de spell/item: vazio mostra o "+" */
function Slot({ children, filled, title, onClick, testId, active }: { children: ReactNode; filled: boolean; title?: string | undefined; onClick(e: React.MouseEvent<HTMLButtonElement>): void; testId?: string | undefined; active?: boolean | undefined }) {
  return (
    <button type="button" className={`hx-slot${filled ? " filled" : ""}${active ? " active" : ""}`} title={title} onClick={onClick} data-testid={testId}>
      {filled ? children : <span className="plus">+</span>}
    </button>
  );
}
function AddButton({ label, onClick, testId }: { label: string; onClick(e: React.MouseEvent<HTMLButtonElement>): void; testId?: string }) {
  return <button type="button" className="hx-add" onClick={onClick} data-testid={testId}><span className="plus">+</span>{label}</button>;
}
function RemoveButton({ onClick, title = "Remover" }: { onClick(): void; title?: string }) {
  return <button type="button" className="hx-remove" title={title} aria-label={title} onClick={onClick}><Icon name="x" size={14} /></button>;
}
/** lista de escolha (spell/potion/runa/arma) que vai dentro do Popover ancorado no botao clicado */
function PickerList<T extends { key: number; label: string; sub?: string }>({ items, render, onPick, empty }: { items: T[]; render(it: T): ReactNode; onPick(key: number): void; empty?: string }) {
  const [q, setQ] = useState("");
  const f = q.trim().toLowerCase();
  const list = f ? items.filter((it) => it.label.toLowerCase().includes(f) || (it.sub ?? "").toLowerCase().includes(f)) : items;
  return (
    <>
      <Input type="text" placeholder="Buscar…" autoFocus value={q} onChange={(e) => setQ(e.target.value)} />
      <ul className="pk-list">
        <li className="none" onClick={() => onPick(0)}><span className="pk-ic" /><span>Nenhum</span></li>
        {items.length === 0 && empty && <li className="none"><span className="pk-ic" /><span className="hint">{empty}</span></li>}
        {list.map((it) => <li key={it.key} onClick={() => onPick(it.key)}><span className="pk-ic">{render(it)}</span><span className="pk-name">{it.label}</span>{it.sub && <span className="pk-sub">{it.sub}</span>}</li>)}
      </ul>
    </>
  );
}

/**
 * Helper do desktop. Tres colunas: a esquerda o menu de funcoes (cada uma diz se esta'
 * ligada e o que faz), no meio a configuracao da funcao escolhida com um rotulo em cada
 * campo, e a direita o "Agora" — vida/mana com as marcas de cura, alvo, proxima magia e
 * as ultimas acoes. O celular usa as telas de shell/HelperSections.
 */
export function HelperWindow({ open, session, scene, onClose, initialTab }: { open: boolean; session: GameSession; scene: MapScene; onClose(): void; initialTab?: Tab | undefined }) {
  return (
    <Dialog open={open} onOpenChange={(o) => { if (!o) onClose(); }}>
      {open && <HelperDialog session={session} scene={scene} initialTab={initialTab} />}
    </Dialog>
  );
}

function HelperDialog({ session, scene, initialTab }: { session: GameSession; scene: MapScene; initialTab?: Tab | undefined }) {
  const h = session.helper;
  const c = h.config;
  const st = h.status;
  const p = session.player;
  const upd = (fn: (c: HelperConfig) => void) => h.update(fn);
  const prof = (cfg: HelperConfig) => cfg.shooterProfiles[cfg.selectedShooterProfile]!;
  const profile = h.profile;
  const profileNames = Object.keys(c.shooterProfiles);
  const [tab, setTab] = useState<SectionId>(initialTab ?? "cura");
  const [pick, setPick] = useState<PickTarget | null>(null);
  const [pickAnchor, setPickAnchor] = useState<HTMLElement | null>(null);
  const [io, setIo] = useState<string | null>(null);
  const [explain, setExplain] = useState(false);
  // aviso do .exe ("Disable the Shooter Helper to change the stance or aura."), some em 3 s
  const [stanceWarn, setStanceWarn] = useState(false);
  const stanceWarnTimer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const [, setTick] = useState(0);
  useEffect(() => { const t = setInterval(() => setTick((n) => n + 1), 250); return () => clearInterval(t); }, []);
  const now = Date.now();

  const openPick = (t: PickTarget) => (e: React.MouseEvent<HTMLElement>) => { setPickAnchor(e.currentTarget); setPick(t); };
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
      else if (t.kind === "exercise") cfg.exercise.id = key;
    });
    setPick(null);
  };
  const toggleStance = (kind: "stance" | "aura", id: number) => {
    if (c.magicShooterEnabled) {
      setStanceWarn(true);
      if (stanceWarnTimer.current) clearTimeout(stanceWarnTimer.current);
      stanceWarnTimer.current = setTimeout(() => setStanceWarn(false), 3000);
      return;
    }
    upd((cfg) => { const pr = prof(cfg); if (kind === "aura") pr.aura = pr.aura === id ? 0 : id; else pr.instance = pr.instance === id ? 0 : id; });
  };
  const newProfile = () => { const name = window.prompt("Nome do preset:", `Preset ${profileNames.length + 1}`)?.trim(); if (!name || c.shooterProfiles[name]) return; upd((cfg) => { cfg.shooterProfiles[name] = defaultShooterProfile(); cfg.selectedShooterProfile = name; }); };
  const renameProfile = () => { const name = window.prompt("Novo nome:", c.selectedShooterProfile)?.trim(); if (!name || name === c.selectedShooterProfile || c.shooterProfiles[name]) return; upd((cfg) => { cfg.shooterProfiles[name] = prof(cfg); delete cfg.shooterProfiles[cfg.selectedShooterProfile]; cfg.selectedShooterProfile = name; }); };
  const removeProfile = () => { if (profileNames.length <= 1 || !window.confirm(`Apagar o preset "${c.selectedShooterProfile}"?`)) return; upd((cfg) => { delete cfg.shooterProfiles[cfg.selectedShooterProfile]; cfg.selectedShooterProfile = Object.keys(cfg.shooterProfiles)[0]!; }); };
  const potionInfo = (id: number) => POTIONS.find((x) => x.id === id);

  // ---- estado de cada funcao (menu e cabecalho da secao)
  const healSpells = c.spells.filter((s) => h.catalog.get(s.id)).length;
  const potionsSet = c.potions.filter((x) => potionInfo(x.id)).length;
  const shooterSpells = profile.spells.filter((s) => h.catalog.get(s.id)).length;
  const friends = [...c.friendhealing, ...c.gransiohealing].filter((f) => f.enabled && f.name.trim()).length;
  const extrasOn = [c.haste[0]?.enabled, c.training[0]?.enabled, c.autoChangeGold, c.autoEatFood, h.exerciseEnabled].filter(Boolean).length;
  const target = st.targetId ? session.map.getCreatureById(st.targetId) : undefined;
  const plural = (n: number, one: string, many: string) => `${n} ${n === 1 ? one : many}`;
  const stateOf: Record<SectionId, { on: boolean; summary: string }> = {
    cura: { on: healSpells + potionsSet > 0, summary: healSpells + potionsSet ? `${plural(healSpells, "magia", "magias")} · ${plural(potionsSet, "poção", "poções")}` : "nada configurado" },
    alvo: { on: c.autoTargetEnabled, summary: c.autoTargetEnabled ? (target ? `atacando ${target.name}` : AUTO_TARGET_MODES.find((m) => m.value === c.autoTargetMode)?.label.toLowerCase() ?? "ligado") : "desligado" },
    shooter: { on: c.magicShooterEnabled, summary: c.magicShooterEnabled ? `${plural(shooterSpells, "magia", "magias")} · ${c.selectedShooterProfile}` : "desligado" },
    postura: { on: true, summary: c.stance.mode === "distance" ? `mantém ${c.stance.distance} SQM` : "vai até o monstro" },
    rota: { on: c.route.follow, summary: c.route.follow ? (st.routeNode ? `ponto ${st.routeNode} de ${session.autopilot.route.length}` : "segue a hunt") : "desligada" },
    amigos: { on: friends > 0, summary: friends ? plural(friends, "amigo", "amigos") : "ninguém" },
    extras: { on: extrasOn > 0, summary: extrasOn ? `${extrasOn} ${extrasOn === 1 ? "ligado" : "ligados"}` : "tudo desligado" },
  };

  // ---- parte viva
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
  const healOn = h.enabled && healSpells + potionsSet > 0;
  const hpPct = p.stats.maxHealth ? Math.round((p.stats.health / p.stats.maxHealth) * 100) : 0;
  const mpPct = p.stats.maxMana ? Math.round((p.stats.mana / p.stats.maxMana) * 100) : 0;
  const hpMarks = [...c.spells.filter((s) => h.catalog.get(s.id)).map((s) => s.percent), ...c.potions.filter((x) => potionInfo(x.id) && x.priority !== 2).map((x) => x.percent)];
  const mpMarks = c.potions.filter((x) => potionInfo(x.id) && x.priority === 2).map((x) => x.percent);
  const feed = groupFeed(st.log, 8);

  const spellSlot = (id: number, t: PickTarget, testId?: string, active?: boolean) => {
    const s = h.catalog.get(id);
    return <Slot filled={!!s} title={s ? `${s.name} — ${s.words} (clique para trocar)` : "escolher magia"} onClick={openPick(t)} testId={testId} active={active}><SpellIcon spell={s} size={36} /></Slot>;
  };
  const itemSlot = (id: number, t: PickTarget, testId?: string, name?: string) => (
    <Slot filled={!!(id && scene.things.get(id, ThingCategory.Item))} title={name ? `${name} (clique para trocar)` : "escolher"} onClick={openPick(t)} testId={testId}><ItemPic id={id} scene={scene} /></Slot>
  );
  const firstEmpty = <T extends { id: number }>(arr: T[], valid: (id: number) => boolean) => arr.findIndex((x) => !valid(x.id));
  const sec = SECTIONS.find((s) => s.id === tab)!;
  const master = (on: boolean, onChange: (v: boolean) => void, testId: string, labels = ["Ligado", "Desligado"]) => (
    <label className={`hx-master${on ? " on" : ""}`}>
      <span>{on ? labels[0] : labels[1]}</span>
      <Switch checked={on} data-testid={testId} onCheckedChange={onChange} />
    </label>
  );
  const sectionSwitch: Partial<Record<SectionId, ReactNode>> = {
    alvo: master(c.autoTargetEnabled, (v) => upd((cfg) => { cfg.autoTargetEnabled = v; }), "target-enable"),
    shooter: master(c.magicShooterEnabled, (v) => upd((cfg) => { cfg.magicShooterEnabled = v; }), "shooter-enable"),
    rota: master(c.route.follow, (v) => upd((cfg) => { cfg.route.follow = v; }), "route-follow"),
  };
  const liveReason: Partial<Record<SectionId, string>> = {
    cura: h.enabled ? [st.reasons.heal, st.reasons.mana].filter(Boolean).join(" · ") : "",
    alvo: targetOn ? st.reasons.target : "",
    shooter: shooterOn ? st.reasons.shooter : "",
    postura: h.enabled ? st.reasons.posture : "",
    rota: h.enabled && c.route.follow ? st.reasons.route : "",
    extras: h.enabled ? st.reasons.exercise : "",
  };

  // ------------------------------------------------------------------ secoes
  const cura = (
    <div className="hx-grid2">
      <Panel title="Magias de cura" text="Fala a magia quando a sua vida fica igual ou abaixo da marca.">
        {c.spells.map((s, i) => {
          const spell = h.catalog.get(s.id);
          if (!spell) return null;
          return (
            <div className="hx-item" key={i}>
              {spellSlot(s.id, { kind: "heal", i }, `heal-slot-${i}`)}
              <div className="hx-item-name"><b>{spell.name}</b><small>{spell.words}</small></div>
              <Field label="Usar com vida até"><PercentField value={s.percent} testId={`heal-percent-${i}`} onChange={(v) => upd((cfg) => { cfg.spells[i]!.percent = v; })} /></Field>
              <RemoveButton onClick={() => upd((cfg) => { cfg.spells[i]!.id = 0; })} />
            </div>
          );
        })}
        {healSpells === 0 && <p className="hx-empty">Nenhuma magia de cura ainda.</p>}
        {(() => { const i = firstEmpty(c.spells, (id) => !!h.catalog.get(id)); return i >= 0 && <AddButton label="Adicionar magia de cura" testId={`heal-slot-${i}`} onClick={openPick({ kind: "heal", i })} />; })()}
      </Panel>
      <Panel title="Poções" text="Só conta o que está equipado ou numa mochila aberta.">
        {c.potions.map((x, i) => {
          const pt = potionInfo(x.id);
          if (!pt) return null;
          const mana = x.priority === 2;
          return (
            <div className="hx-item" key={i}>
              {itemSlot(x.id, { kind: "potion", i }, `potion-slot-${i}`, pt.name)}
              <div className="hx-item-name"><b>{pt.name}</b><small className={mana ? "t-mana" : "t-life"}>{mana ? "repõe mana" : x.priority === 1 ? "vida · segunda opção" : "vida · primeira opção"}</small></div>
              {pt.type !== "mana" && <Field label="Ordem"><Sel value={x.priority} options={[{ value: 0, label: "1ª" }, { value: 1, label: "2ª" }]} onChange={(v) => upd((cfg) => { cfg.potions[i]!.priority = v; })} /></Field>}
              <Field label={mana ? "Usar com mana até" : "Usar com vida até"}><PercentField value={x.percent} testId={`potion-percent-${i}`} onChange={(v) => upd((cfg) => { cfg.potions[i]!.percent = v; })} /></Field>
              <RemoveButton onClick={() => upd((cfg) => { cfg.potions[i]!.id = 0; })} />
            </div>
          );
        })}
        {potionsSet === 0 && <p className="hx-empty">Nenhuma poção ainda.</p>}
        {(() => { const i = firstEmpty(c.potions, (id) => !!potionInfo(id)); return i >= 0 && <AddButton label="Adicionar poção" testId={`potion-slot-${i}`} onClick={openPick({ kind: "potion", i })} />; })()}
      </Panel>
    </div>
  );

  const alvo = (
    <>
      <Panel title="Quem atacar primeiro" text="Quando há vários monstros na tela, o Helper escolhe por esta regra.">
        <div className="hx-choices" data-testid="target-mode">
          {AUTO_TARGET_MODES.map((m) => (
            <button type="button" key={m.value} className={`hx-choice${c.autoTargetMode === m.value ? " on" : ""}`} onClick={() => upd((cfg) => { cfg.autoTargetMode = m.value; })}>
              <b>{m.label.replace("area", "área")}</b><small>{TARGET_HINTS[m.value] ?? ""}</small>
            </button>
          ))}
        </div>
      </Panel>
      <Panel title="Nunca atacar" text="O alvo automático pula esses monstros. Use * no fim para pegar a família inteira (dragon*).">
        <MonsterIgnoreList session={session} />
      </Panel>
      <p className="hx-note">Em zona de proteção ele se desliga sozinho. Como chegar perto do monstro fica em <b>Postura</b>.</p>
    </>
  );

  const stances = h.stancesFor();
  const readyStances = stances.filter((s) => HelperEngine.stanceOnServer(s));
  let order = 0;
  const shooter = (
    <>
      <div className="hx-preset-bar">
        <span className="hx-field-l">Preset</span>
        <Sel value={c.selectedShooterProfile} testId="shooter-preset" options={profileNames.map((n) => ({ value: n, label: n }))} onChange={(v) => upd((cfg) => { cfg.selectedShooterProfile = v; })} />
        <Button variant="ghost" size="sm" onClick={newProfile}>+ Novo</Button>
        <Button variant="ghost" size="sm" onClick={renameProfile}>Renomear</Button>
        <Button variant="ghost" size="sm" className="danger" onClick={removeProfile} disabled={profileNames.length <= 1}>Apagar</Button>
        <span className="hx-spacer" />
        <span className="hx-field-h">um conjunto de magias por hunt</span>
      </div>

      <Panel title="Magias, na ordem" text="Cada magia só sai quando todas as condições dela batem." className="hx-spells">
        {profile.spells.map((s, i) => {
          const spell = h.catalog.get(s.id);
          if (!spell) return null;
          order++;
          const turn = st.turnSlot === i && c.magicShooterEnabled;
          const why = shooterOn ? st.slotReasons[i] || "" : "";
          const fired = why === "soltou agora";
          return (
            <article className={`hx-spell${turn ? " turn" : ""}`} key={i} data-testid={`shooter-row-${i}`}>
              <div className="hx-spell-top">
                <span className="hx-order">{order}</span>
                {spellSlot(s.id, { kind: "shooter", i }, `shooter-slot-${i}`, turn)}
                <div className="hx-item-name"><b>{spell.name}</b><small>{spell.words}</small></div>
                {shooterOn && (turn || why) && <span className={`hx-state${fired ? " ok" : turn ? " turn" : ""}`}>{turn && !why ? "é a próxima" : why}</span>}
                <RemoveButton onClick={() => upd((cfg) => { prof(cfg).spells[i]!.id = 0; })} />
              </div>
              <div className="hx-spell-fields">
                <Field label="Mana mínima"><PercentField value={s.percent} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.percent = v; })} /></Field>
                <Field label="Monstros na área"><Sel value={s.creatures} testId={`shooter-creatures-${i}`} options={COUNTS} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.creatures = v; })} /></Field>
                <Field label="Prioridade"><Sel value={s.priority} options={PRIOS} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.priority = v; })} /></Field>
                <Field label="Frequência"><Sel value={s.repeatEvery} options={REPEATS} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.repeatEvery = v; })} /></Field>
                {spell.castOnPosition && <Field label="Onde soltar"><Sel value={s.castMode} options={CAST_MODES} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.castMode = v; })} /></Field>}
                <label className="hx-check" title="solta mesmo se só houver 1 monstro na área"><Switch size="sm" checked={s.forceCast} onCheckedChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.forceCast = v; })} /><span>Soltar com 1 monstro</span></label>
                <label className="hx-check" title="fora do rodízio: sai sempre que estiver pronta"><Switch size="sm" checked={s.outOfCycle} onCheckedChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.outOfCycle = v; })} /><span>Fora do rodízio</span></label>
              </div>
            </article>
          );
        })}
        {shooterSpells === 0 && <p className="hx-empty">Nenhuma magia no preset. Adicione a primeira abaixo.</p>}
        {(() => { const i = firstEmpty(profile.spells, (id) => !!h.catalog.get(id)); return i >= 0 && <AddButton label="Adicionar magia de ataque" testId="shooter-add" onClick={openPick({ kind: "shooter", i })} />; })()}
      </Panel>

      <div className="hx-grid2">
        <Panel title="Regras do rodízio">
          <ToggleRow title="Ordem estrita" text="Uma de cada vez, na ordem. Desligado, usa sempre a primeira da lista que estiver pronta." checked={c.magicShooterStrictOrder} onChange={(v) => upd((cfg) => { cfg.magicShooterStrictOrder = v; })} />
          <ToggleRow title="Hotkey tem prioridade" text="Espera 1 segundo depois de algo que você soltou na mão." checked={c.magicShooterHotkeyPriority} onChange={(v) => upd((cfg) => { cfg.magicShooterHotkeyPriority = v; })} />
        </Panel>
        <Panel title="Runas" text="Usadas no alvo quando a área compensa.">
          {profile.runes.map((r, i) => (
            <div className="hx-item" key={i}>
              {itemSlot(r.id, { kind: "rune", i }, `rune-slot-${i}`, h.catalog.rune(r.id)?.name)}
              <div className="hx-item-name"><b>{h.catalog.rune(r.id)?.name ?? "Vazio"}</b><small>{h.catalog.rune(r.id) ? (h.hasItem(r.id) ? "na mochila" : "não está na mochila") : "clique no quadrado para escolher"}</small></div>
              <Field label="Monstros"><Sel value={r.creatures} options={COUNTS} onChange={(v) => upd((cfg) => { prof(cfg).runes[i]!.creatures = v; })} /></Field>
              <label className="hx-check"><Switch size="sm" checked={r.forceCast} onCheckedChange={(v) => upd((cfg) => { prof(cfg).runes[i]!.forceCast = v; })} /><span>com 1</span></label>
            </div>
          ))}
        </Panel>
      </div>
      {readyStances.length > 0 && (
          <Panel title="Stance e aura" text="Com o shooter ligado, a escolhida fica sempre ativa." className="stance-row">
            {(["stance", "aura"] as const).map((kind) => {
              const list = readyStances.filter((s) => (kind === "aura") === HelperEngine.isAura(s));
              if (list.length === 0) return null;
              const selected = kind === "aura" ? profile.aura : profile.instance;
              return (
                <div className="hx-inline" key={kind}>
                  <span className="hx-field-l">{kind === "aura" ? "Aura" : "Stance"}</span>
                  {list.map((s) => {
                    const sel = selected === s.id;
                    const rem = sel ? h.stanceRemaining(s.id) : 0;
                    return (
                      <button type="button" key={s.id} className={`hx-stance${sel ? " on" : ""}`} data-testid={`stance-${s.id}`} title={`${s.name} — ${s.words}`} onClick={() => toggleStance(kind, s.id)}>
                        <SpellIcon spell={s} size={24} /><span>{s.name}</span>{sel && rem > 0 && <em>{rem === Infinity ? "ativa" : `${Math.ceil(rem / 1000)}s`}</em>}
                      </button>
                    );
                  })}
                </div>
              );
            })}
            {stanceWarn && <p className="hx-warn" data-testid="stance-warn">Desligue o Solta magias para trocar a stance ou a aura.</p>}
          </Panel>
        )}
    </>
  );

  const newRule = () => upd((cfg) => { cfg.stanceRules.push({ name: "", mode: "distance", distance: 4, fleeBelow: 0, avoid: "none", danger: 1, priority: 0, enabled: true, minCount: 1, hpMin: 0, hpMax: 100 }); });
  const postura = (
    <>
      <Panel title="Padrão" text="Vale para qualquer monstro que não tenha uma regra própria.">
        <div className="hx-choices two" data-testid="stance-mode">
          {STANCE_MODES.map((m) => (
            <button type="button" key={m.value} className={`hx-choice${c.stance.mode === m.value ? " on" : ""}`} onClick={() => upd((cfg) => { cfg.stance.mode = m.value; })}>
              <b>{m.value === "chase" ? "Ir até o monstro" : "Manter distância"}</b>
              <small>{m.value === "chase" ? "cola no alvo e bate — knight e monk" : "para a alguns SQMs e recua se chegarem perto — mago e paladino"}</small>
            </button>
          ))}
        </div>
        <div className="hx-fields">
          {c.stance.mode === "distance" && <Field label="Distância"><Sel value={c.stance.distance} testId="stance-distance" options={DISTANCES} onChange={(v) => upd((cfg) => { cfg.stance.distance = v; })} /></Field>}
          <Field label="Fugir quando"><Sel value={c.stance.fleeBelow} options={FLEES} onChange={(v) => upd((cfg) => { cfg.stance.fleeBelow = v; })} /></Field>
          <Field label="Desviar de ataque em área"><Sel value={c.stance.avoid} options={AVOIDS} onChange={(v) => upd((cfg) => { cfg.stance.avoid = v; })} /></Field>
          <Field label="Perigo do monstro"><Sel value={c.stance.danger} options={DANGERS} onChange={(v) => upd((cfg) => { cfg.stance.danger = v; })} /></Field>
        </div>
        <button type="button" className="hx-more" onClick={() => setExplain(!explain)}><Icon name="chev" size={14} className={explain ? "open" : ""} />Como funciona</button>
        {explain && (
          <div className="hx-explain">
            <p>Antes de cada passo o Helper monta um <b>mapa de custos</b> em volta de você: tile bloqueado, criatura, campo de fogo/veneno/energia, o <b>perigo</b> em volta de cada monstro e, se o bicho solta <b>wave ou beam</b>, as linhas na frente dele. Toda postura escolhe o passo mais barato, então ele sai do fogo e não fica na frente do dragão.</p>
            <p><b>Fugir</b> larga o alvo e se afasta de tudo quando a sua vida cai abaixo da marca. <b>Perigo</b> (0 a 5) é o quanto ele evita ficar perto daquele monstro.</p>
          </div>
        )}
      </Panel>
      <Panel title="Regras por monstro" text="A regra vale quando há pelo menos N desse monstro na tela e a vida do alvo está na faixa. Se mais de uma servir, ganha a mais específica." action={<Button variant="outline" size="sm" data-testid="stance-add" onClick={newRule}>+ Nova regra</Button>}>
        {c.stanceRules.length === 0 && <p className="hx-empty">Nenhuma regra. Exemplo: "Dragon, 3 ou mais na tela, fugir com vida abaixo de 50%".</p>}
        {c.stanceRules.map((r, i) => (
          <article className={`hx-rule${r.enabled ? "" : " off"}`} key={i} data-testid={`stance-rule-${i}`}>
            <div className="hx-rule-top">
              <Switch size="sm" checked={r.enabled} onCheckedChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.enabled = v; })} />
              <Input type="text" placeholder="nome do monstro" value={r.name} data-testid={`stance-rule-name-${i}`} onChange={(e) => upd((cfg) => { cfg.stanceRules[i]!.name = e.target.value; })} />
              <RemoveButton onClick={() => upd((cfg) => { cfg.stanceRules.splice(i, 1); })} />
            </div>
            <div className="hx-rule-cols">
              <div className="hx-rule-col">
                <span className="hx-rule-k">Quando</span>
                <div className="hx-fields">
                  <Field label="Quantidade"><Sel size="sm" value={r.minCount} options={COUNTS_MIN} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.minCount = v; })} /></Field>
                  <Field label="Vida do alvo de"><Sel size="sm" value={r.hpMin} options={HPS} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.hpMin = v; })} /></Field>
                  <Field label="até"><Sel size="sm" value={r.hpMax} options={HPS} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.hpMax = v; })} /></Field>
                </div>
              </div>
              <div className="hx-rule-col">
                <span className="hx-rule-k">Faz</span>
                <div className="hx-fields">
                  <Field label="Postura"><Sel size="sm" value={r.mode} options={STANCE_MODES} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.mode = v; })} /></Field>
                  {r.mode === "distance" && <Field label="Distância"><Sel size="sm" value={r.distance} options={DISTANCES} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.distance = v; })} /></Field>}
                  <Field label="Fugir quando"><Sel size="sm" value={r.fleeBelow} options={FLEES} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.fleeBelow = v; })} /></Field>
                  <Field label="Área"><Sel size="sm" value={r.avoid} options={AVOIDS} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.avoid = v; })} /></Field>
                  <Field label="Perigo"><Sel size="sm" value={r.danger} options={DANGERS} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.danger = v; })} /></Field>
                  <Field label="Como alvo"><Sel size="sm" value={r.priority} options={PRIOS_STANCE} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.priority = v; })} /></Field>
                </div>
              </div>
            </div>
          </article>
        ))}
      </Panel>
    </>
  );

  const route = session.autopilot.route;
  const rota = (
    <Panel title="Pontos da rota" text="Os pontos vêm do servidor quando você liga uma hunt.">
      <div className="hx-fields">
        <Field label="Conta como chegou a" hint="perto assim do ponto já passa para o próximo"><Sel value={c.route.skipNearby} testId="route-skip" options={SKIPS} onChange={(v) => upd((cfg) => { cfg.route.skipNearby = v; })} /></Field>
      </div>
      <p className="hx-note">A rota <b>pausa enquanto há alvo</b> e volta quando o Helper não marca ninguém. Se ficar 3,5 s travado num ponto, pula para o próximo.</p>
      {route.length > 0 ? (
        <ol className="hx-nodes">
          {route.map((n, i) => <li key={i} className={st.routeNode === i + 1 ? "now" : st.routeNode > i + 1 ? "done" : ""}><span>{i + 1}</span>{n.x}, {n.y}, {n.z}</li>)}
        </ol>
      ) : <p className="hx-empty">Nenhuma hunt ligada, então não há rota.</p>}
    </Panel>
  );

  const amigos = (
    <Panel title="Quem curar" text="Só funciona em party e com o amigo à vista.">
      {([...c.friendhealing.map((f, i) => ({ f, i, kind: "sio" as const })), ...c.gransiohealing.map((f, i) => ({ f, i, kind: "gran" as const }))]).map(({ f, i, kind }) => {
        const list = (cfg: HelperConfig) => (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing);
        return (
          <div className={`hx-item${f.enabled ? "" : " off"}`} key={`${kind}${i}`}>
            <span className={`hx-tag${kind === "gran" ? " gran" : ""}`}>{kind === "gran" ? "gran sio" : "sio"}</span>
            <Field label="Nome do amigo" wide><Input type="text" placeholder="nome exato" value={f.name} onChange={(e) => upd((cfg) => { list(cfg)[i]!.name = e.target.value; })} /></Field>
            <Field label="Curar com vida até"><PercentField value={f.percent} onChange={(v) => upd((cfg) => { list(cfg)[i]!.percent = v; })} /></Field>
            <Switch checked={f.enabled} onCheckedChange={(v) => upd((cfg) => { list(cfg)[i]!.enabled = v; })} />
          </div>
        );
      })}
    </Panel>
  );

  const hasteSpell = h.catalog.get(c.haste[0]?.id ?? 0);
  const trainSpell = h.catalog.get(c.training[0]?.id ?? 0);
  const extras = (
    <div className="hx-grid2">
      <Panel title="Haste automática" text="Renova sozinha quando acaba." action={<Switch checked={c.haste[0]?.enabled ?? false} data-testid="haste-enable" onCheckedChange={(v) => upd((cfg) => { cfg.haste[0]!.enabled = v; if (v) cfg.training[0]!.enabled = false; })} />}>
        <div className="hx-item">
          {spellSlot(c.haste[0]?.id ?? 0, { kind: "haste", i: 0 }, "haste-slot")}
          <div className="hx-item-name"><b>{hasteSpell?.name ?? "Nenhuma magia"}</b><small>{hasteSpell?.words ?? "clique no quadrado para escolher"}</small></div>
          <label className="hx-check"><Switch size="sm" checked={c.haste[0]?.safecast ?? false} onCheckedChange={(v) => upd((cfg) => { cfg.haste[0]!.safecast = v; })} /><span>também em PZ</span></label>
        </div>
      </Panel>
      <Panel title="Treino de magia" text="Gasta mana sobrando para subir magic level. Não liga junto com a haste." action={<Switch checked={c.training[0]?.enabled ?? false} onCheckedChange={(v) => upd((cfg) => { cfg.training[0]!.enabled = v; if (v) cfg.haste[0]!.enabled = false; })} />}>
        <div className="hx-item">
          {spellSlot(c.training[0]?.id ?? 0, { kind: "training", i: 0 })}
          <div className="hx-item-name"><b>{trainSpell?.name ?? "Nenhuma magia"}</b><small>{trainSpell?.words ?? "clique no quadrado para escolher"}</small></div>
          <Field label="Com mana acima de"><PercentField value={c.training[0]?.percent ?? 0} onChange={(v) => upd((cfg) => { cfg.training[0]!.percent = v; })} /></Field>
        </div>
      </Panel>
      <Panel title="Ferramentas">
        <ToggleRow title="Trocar moedas" text="Junta pilhas de 100 nas mochilas abertas." checked={c.autoChangeGold} onChange={(v) => upd((cfg) => { cfg.autoChangeGold = v; })} />
        <ToggleRow title="Comer sozinho" text="Come quando a regeneração acaba." checked={c.autoEatFood} onChange={(v) => upd((cfg) => { cfg.autoEatFood = v; })} />
      </Panel>
      <Panel title="Exercise training" text="Usa a arma no dummy mais perto (até 5 SQM) a cada 10 s." action={<Switch checked={h.exerciseEnabled} data-testid="exercise-enable" onCheckedChange={(v) => h.setExerciseEnabled(v)} />}>
        <div className="hx-item">
          {itemSlot(c.exercise.id, { kind: "exercise" }, "exercise-slot", HelperEngine.exerciseLabel(c.exercise.id))}
          <div className="hx-item-name"><b>{HelperEngine.exerciseLabel(c.exercise.id) ?? "Nenhuma arma"}</b><small data-testid="exercise-why">{st.reasons.exercise || "desliga sozinho sem arma ou sem dummy"}</small></div>
        </div>
      </Panel>
    </div>
  );

  const content: Record<SectionId, ReactNode> = { cura, alvo, shooter, postura, rota, amigos, extras };

  return (
    <DialogContent className={`hx ${h.enabled ? "is-on" : "is-off"}`} data-testid="helper-window">
      <header className="hx-head">
        <div className="hx-brand">
          <DialogTitle>Helper</DialogTitle>
          <DialogDescription>{p.name}</DialogDescription>
        </div>
        <button type="button" className={`hx-power${h.enabled ? " on" : ""}`} data-testid="helper-master" onClick={() => h.setEnabled(!h.enabled)}>
          <span className="hx-power-knob" />
          <span className="hx-power-txt"><b>{h.enabled ? "Helper ligado" : "Helper desligado"}</b><small>{h.enabled ? "clique para pausar tudo" : "nada roda até você ligar"}</small></span>
        </button>
        <span className="hx-spacer" />
        <Button variant="ghost" size="sm" onClick={() => setIo(io === null ? h.toJSON() : null)}>{io === null ? "Exportar / Importar" : "Fechar exportar"}</Button>
      </header>

      {io !== null && (
        <div className="hx-io">
          <p>Mesmo formato do helper.json do client do desktop. Copie para guardar ou cole um e clique em Aplicar.</p>
          <Textarea value={io} onChange={(e) => setIo(e.target.value)} spellCheck={false} rows={6} />
          <div className="hx-inline end">
            <Button variant="outline" size="sm" onClick={() => { void navigator.clipboard?.writeText(io); }}>Copiar</Button>
            <Button size="sm" onClick={() => { h.load(io); h.update(() => { /* persiste */ }); setIo(null); }}>Aplicar</Button>
          </div>
        </div>
      )}

      <Tabs value={tab} onValueChange={(v) => setTab(v as SectionId)} orientation="vertical" className="hx-body">
        <TabsList className="hx-nav">
          {SECTIONS.map((s) => {
            const state = stateOf[s.id];
            return (
              <TabsTrigger key={s.id} value={s.id} className="hx-nav-item" style={{ ["--sec" as string]: s.color }}>
                <span className="hx-nav-ic"><Icon name={s.icon} size={18} /></span>
                <span className="hx-nav-txt"><b>{s.title}</b><small>{state.summary}</small></span>
                <span className={`hx-dot${state.on && h.enabled ? " on" : ""}`} />
              </TabsTrigger>
            );
          })}
        </TabsList>

        <main className="hx-main" style={{ ["--sec" as string]: sec.color }}>
          {SECTIONS.map((s) => (
            <TabsContent key={s.id} value={s.id} className="hx-section">
              <div className="hx-sec-head">
                <span className="hx-sec-ic"><Icon name={s.icon} size={22} /></span>
                <div className="hx-sec-txt">
                  <h3>{s.title}</h3>
                  <p>{s.desc}</p>
                  {liveReason[s.id] && <p className="hx-sec-live"><span className="hx-live-dot" />{liveReason[s.id]}</p>}
                </div>
                {sectionSwitch[s.id]}
              </div>
              {!h.enabled && <p className="hx-banner">O Helper está desligado. Você pode configurar tudo, mas nada roda até ligar no topo.</p>}
              {content[s.id]}
            </TabsContent>
          ))}
        </main>

        <aside className="hx-live">
          <div className="hx-live-me">
            <div className="hx-avatar"><OutfitPreview scene={scene} outfit={p.outfit} mounted={false} walking={false} direction={2} centered frame={48} scale={2} /></div>
            <div className="hx-vitals">
              <div className="hx-vital"><span>Vida</span><b>{hpPct}%</b></div>
              <div className="hx-bar life"><i style={{ width: `${hpPct}%` }} />{hpMarks.map((m, k) => <em key={k} style={{ left: `${m}%` }} title={`cura com vida até ${m}%`} />)}</div>
              <div className="hx-vital"><span>Mana</span><b>{mpPct}%</b></div>
              <div className="hx-bar mana"><i style={{ width: `${mpPct}%` }} />{mpMarks.map((m, k) => <em key={k} style={{ left: `${m}%` }} title={`poção de mana até ${m}%`} />)}</div>
            </div>
          </div>

          <h5 className="hx-live-h">Agora</h5>
          <ul className="hx-status">
            <li className={healOn ? "on" : ""} title={st.reasons.heal}><span className="hx-dot" /><b>Cura</b><span>{healOn ? st.reasons.heal || "pronta" : h.enabled ? "nada configurado" : "pausada"}</span></li>
            <li className={targetOn ? "on" : ""} title={st.reasons.target}><span className="hx-dot" /><b>Ataque</b><span>{targetOn ? st.reasons.target || "procurando monstro" : "desligado"}</span></li>
            <li className={shooterOn ? "on" : ""} title={st.reasons.shooter}><span className="hx-dot" /><b>Magias</b><span>{shooterOn ? st.reasons.shooter || "pronto" : "desligado"}</span></li>
          </ul>

          <div className={`hx-live-card${target ? " has" : ""}`}>
            <span className="hx-live-k">Alvo</span>
            {target ? (
              <>
                <div className="hx-live-row"><b>{target.name}</b><span>{target.healthPercent}%</span></div>
                <div className="hx-bar enemy"><i style={{ width: `${target.healthPercent}%` }} /></div>
              </>
            ) : <p className="hx-muted">{targetOn ? "nenhum monstro marcado" : "o ataque automático está desligado"}</p>}
          </div>

          <div className={`hx-live-card${shooterOn ? "" : " dim"}`}>
            <span className="hx-live-k">Próxima magia</span>
            <div className="hx-next">
              <div className="hx-ring" style={{ ["--frac" as string]: cdFrac }}>
                <div className="hx-ring-in">{turnSpell ? <SpellIcon spell={turnSpell} size={32} /> : <span className="plus">·</span>}</div>
              </div>
              <div className="hx-next-txt">
                <b>{turnSpell ? turnSpell.name : "nenhuma na vez"}</b>
                <small>{cdLeft > 0 ? `pronta em ${(cdLeft / 1000).toFixed(1)}s` : shooterOn ? (st.turnSlot >= 0 && st.slotReasons[st.turnSlot]) || "pronta" : "Solta magias desligado"}</small>
              </div>
            </div>
          </div>

          <h5 className="hx-live-h">Últimas ações</h5>
          {feed.length === 0 ? <p className="hx-muted">Nada ainda. O que o Helper fizer aparece aqui.</p> : (
            <ul className="hx-feed">
              {feed.map((e, i) => (
                <li key={`${e.at}-${i}`} className={`k-${e.kind}`}>
                  <span className="feed-ic">{KIND_ICON[e.kind]}</span>
                  <span className="feed-txt">{e.text}</span>
                  {e.count > 1 && <span className="hx-count">×{e.count}</span>}
                  <span className="feed-ago">{ago(now, e.at)}</span>
                </li>
              ))}
            </ul>
          )}
        </aside>
      </Tabs>

      <Popover open={pick !== null} onOpenChange={(o) => { if (!o) setPick(null); }}>
        <PopoverContent anchor={pickAnchor} align="start" className="hw-picker" data-testid="helper-picker">
          {pick?.kind === "potion" ? (
            <PickerList items={POTIONS.map((x) => ({ key: x.id, label: x.name, sub: x.type === "mana" ? "mana" : "vida" }))} render={(it) => <ItemPic id={it.key} scene={scene} />} onPick={applyPick} />
          ) : pick?.kind === "exercise" ? (
            <PickerList items={h.exerciseWeaponsAvailable().map((w) => ({ key: w.id, label: w.label, sub: `x${w.count}` }))} empty="nenhuma exercise weapon no equipamento nem em mochila aberta" render={(it) => <ItemPic id={it.key} scene={scene} />} onPick={applyPick} />
          ) : pick?.kind === "rune" ? (
            <PickerList items={h.catalog.runes.map((r) => ({ key: r.itemId, label: r.name, sub: h.hasItem(r.itemId) ? "na mochila" : "" }))} render={(it) => <ItemPic id={it.key} scene={scene} />} onPick={applyPick} />
          ) : pick ? (
            <PickerList items={(pick.kind === "shooter" ? h.offensiveSpells() : pick.kind === "haste" ? h.healingSpells().filter((s) => s.duration > 0) : h.healingSpells()).map((s) => ({ key: s.id, label: s.name, sub: s.words }))} render={(it) => <SpellIcon spell={h.catalog.get(it.key)} />} onPick={applyPick} />
          ) : null}
        </PopoverContent>
      </Popover>
    </DialogContent>
  );
}
