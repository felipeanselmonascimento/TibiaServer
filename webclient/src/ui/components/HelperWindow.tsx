import { useEffect, useRef, useState, type ReactNode } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { MonsterIgnoreList } from "./MonsterIgnoreList";
import { AUTO_TARGET_MODES, POTIONS, defaultShooterProfile, type HelperConfig } from "@/core/helper/HelperConfig";
import { AVOID_MODES, STANCE_MODES } from "@/core/helper/Stance";
import { SpellCatalog, type SpellInfo } from "@/core/helper/SpellCatalog";
import { HelperEngine, type HelperLogKind } from "@/core/helper/HelperEngine";
import { OutfitPreview } from "./OutfitWindow";
import { ItemIcon } from "./ItemIcon";
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from "./ui/dialog";
import { Tabs, TabsContent, TabsList, TabsTrigger } from "./ui/tabs";
import { Card, CardAction, CardContent, CardDescription, CardHeader, CardTitle } from "./ui/card";
import { Button } from "./ui/button";
import { Badge } from "./ui/badge";
import { Switch, SwitchField } from "./ui/switch";
import { Input, Textarea } from "./ui/input";
import { PercentField } from "./ui/number-field";
import { Popover, PopoverContent } from "./ui/popover";
import { Tooltip, TooltipContent, TooltipProvider, TooltipTrigger } from "./ui/tooltip";
import { SimpleSelect as Sel } from "./ui/select";
import "./controls.css";
import "./HelperWindow.css";

// a folha de icones entra no cache antes da primeira janela (senao o primeiro paint sai em branco)
if (typeof Image !== "undefined") new Image().src = `${import.meta.env.BASE_URL}ui/helper/spell-icons-32x32.png`;

// ------------------------------------------------------------------ pecas do jogo (nao sao shadcn: slot de spell/item e icone da folha)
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
function Slot({ children, filled, title, onClick, turn, badges, testId, disabled }: { children: ReactNode; filled: boolean; title?: string | undefined; onClick?(e: React.MouseEvent<HTMLButtonElement>): void; turn?: boolean | undefined; badges?: ReactNode; testId?: string | undefined; disabled?: boolean | undefined }) {
  return (
    <button type="button" className={`hslot ${filled ? "filled" : ""} ${turn ? "turn" : ""}`} title={title} onClick={onClick} data-testid={testId} disabled={disabled}>
      {filled ? children : <span className="plus">+</span>}
      {badges}
    </button>
  );
}
/** rotulo com tooltip (cabecalhos da tabela do shooter) */
function Tip({ text, children, className }: { text: string; children: ReactNode; className?: string }) {
  return (
    <Tooltip>
      <TooltipTrigger render={<span className={className} />}>{children}</TooltipTrigger>
      <TooltipContent>{text}</TooltipContent>
    </Tooltip>
  );
}
/** lista de escolha (spell/potion/runa/arma) que vai dentro do Popover ancorado no slot clicado */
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

export const KIND_ICON: Record<HelperLogKind, string> = { heal: "✚", potion: "◉", shooter: "✦", rune: "◆", target: "◎", haste: "➤", tool: "⚙", friend: "♥", exercise: "⚔", stance: "☗", warn: "!", error: "×" };
const COUNTS = [1, 2, 3, 4, 5, 6, 7, 8].map((n) => ({ value: n, label: String(n) }));
const PRIOS = [1, 2, 3, 4, 5, 6, 7, 8, 9].map((n) => ({ value: n, label: String(n) }));
const REPEATS = [0, 1, 2, 3, 4, 5, 6].map((n) => ({ value: n, label: n ? `a cada ${n}` : "sempre" }));
const PERCENTS = [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100].map((n) => ({ value: n, label: `${n}%` }));
const TABS = [["cura", "Cura"], ["shooter", "Shooter"], ["postura", "Postura"], ["rota", "Rota"], ["amigos", "Amigos"], ["extras", "Extras"]] as const;
const COUNTS_MIN = [1, 2, 3, 4, 5, 6].map((n) => ({ value: n, label: n === 1 ? "qualquer qtd" : `${n}+ na tela` }));
const HPS = [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100].map((n) => ({ value: n, label: `${n}%` }));
const DANGERS = [0, 1, 2, 3, 4, 5].map((n) => ({ value: n, label: n === 0 ? "perigo 0" : `perigo ${n}` }));
const SKIPS = [1, 2, 3, 4, 5].map((n) => ({ value: n, label: `${n} SQM` }));
const DISTANCES = [1, 2, 3, 4, 5, 6].map((n) => ({ value: n, label: `${n} SQM` }));
const FLEES = [0, 10, 20, 30, 40, 50, 60, 70].map((n) => ({ value: n, label: n ? `fugir com vida < ${n}%` : "nunca fugir" }));
const PRIOS_STANCE = [0, 1, 2, 3, 4, 5].map((n) => ({ value: n, label: n ? `prio ${n}` : "prio normal" }));
export type Tab = (typeof TABS)[number][0];
type PickTarget = { kind: "heal" | "training" | "haste"; i: number } | { kind: "potion"; i: number } | { kind: "shooter"; i: number } | { kind: "rune"; i: number } | { kind: "exercise" };
export const ago = (now: number, at: number) => { const s = Math.max(0, Math.round((now - at) / 1000)); return s < 60 ? `${s}s` : `${Math.floor(s / 60)}min`; };

/**
 * Helper como painel VIVO: em cima o que esta' acontecendo agora (avatar, alvo, proxima spell
 * com cooldown, feed das acoes); embaixo as abas de configuracao (cura, shooter, amigos, extras).
 * Montado em cima do kit shadcn/ui (components/ui): Dialog, Tabs, Card, Switch, Button, Badge,
 * Tooltip, Popover (escolha de spell/item), Select e Number Field.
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
  const healing = h.healingSpells();
  const offensive = h.offensiveSpells();
  const [tab, setTab] = useState<Tab>(initialTab ?? "cura");
  const [pick, setPick] = useState<PickTarget | null>(null);
  const [pickAnchor, setPickAnchor] = useState<HTMLElement | null>(null);
  const [io, setIo] = useState<string | null>(null);
  // aviso do .exe ("Disable the Shooter Helper to change the stance or aura."), some em 3 s
  const [stanceWarn, setStanceWarn] = useState(false);
  const stanceWarnTimer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const [, setTick] = useState(0);
  // relogio da parte viva (cooldown, "ha 3s")
  useEffect(() => { const t = setInterval(() => setTick((n) => n + 1), 250); return () => clearInterval(t); }, []);
  const now = Date.now();

  const openPick = (t: PickTarget) => (e: React.MouseEvent<HTMLButtonElement>) => { setPickAnchor(e.currentTarget); setPick(t); };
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
  const stances = h.stancesFor();
  /** onInstanceSlotClick: com o shooter ligado so' avisa; senao alterna a stance/aura do preset */
  const toggleStance = (kind: "stance" | "aura", id: number) => {
    if (c.magicShooterEnabled) {
      setStanceWarn(true);
      if (stanceWarnTimer.current) clearTimeout(stanceWarnTimer.current);
      stanceWarnTimer.current = setTimeout(() => setStanceWarn(false), 3000);
      return;
    }
    upd((cfg) => { const p = prof(cfg); if (kind === "aura") p.aura = p.aura === id ? 0 : id; else p.instance = p.instance === id ? 0 : id; });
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
  // a coluna "Modo" (onde soltar) so' aparece quando alguma spell do preset e' de posicao
  const hasModo = profile.spells.some((s) => h.catalog.get(s.id)?.castOnPosition);
  const targetOn = h.enabled && c.autoTargetEnabled;
  const healOn = h.enabled && (c.spells.some((s) => s.id) || c.potions.some((x) => x.id));
  const feed = [...st.log].reverse().slice(0, 9);
  const chip = (on: boolean, label: string, text: string, title: string) => (
    <Badge variant={on ? "success" : "secondary"} title={title}><b>{label}</b>{text}</Badge>
  );

  return (
    <TooltipProvider>
      <DialogContent className={`hw ${h.enabled ? "on" : "off"}`} data-testid="helper-window">
        <DialogHeader className="hw-head">
          <div className="hw-brand"><DialogTitle>Helper</DialogTitle><DialogDescription>{p.name}</DialogDescription></div>
          <Button variant="outline" size="sm" className={`hw-power ${h.enabled ? "on" : ""}`} data-testid="helper-master" onClick={() => h.setEnabled(!h.enabled)}>
            <span className="power-dot" />{h.enabled ? "ATIVO" : "DESLIGADO"}
          </Button>
          <div className="hw-chips">
            {chip(healOn, "Cura", healOn ? st.reasons.heal || "pronta" : "off", st.reasons.heal)}
            {chip(targetOn, "Alvo", targetOn ? st.reasons.target || "procurando" : "off", st.reasons.target)}
            {chip(shooterOn, "Shooter", shooterOn ? st.reasons.shooter || "pronto" : "off", st.reasons.shooter)}
          </div>
          <span className="spacer" />
          <Button variant="outline" size="sm" className="hw-io-btn" onClick={() => setIo(io === null ? h.toJSON() : null)}>Exportar / Importar</Button>
        </DialogHeader>
        {io !== null && (
          <Card className="hw-io" accent="#9a9484">
            <CardHeader><CardTitle>Exportar / Importar</CardTitle><CardDescription>Mesmo formato do helper.json do client desktop.</CardDescription></CardHeader>
            <CardContent>
              <Textarea value={io} onChange={(e) => setIo(e.target.value)} spellCheck={false} rows={8} />
              <div className="hw-io-actions">
                <span className="spacer" />
                <Button variant="outline" size="sm" onClick={() => { void navigator.clipboard?.writeText(io); }}>Copiar</Button>
                <Button size="sm" onClick={() => { h.load(io); h.update(() => { /* persiste */ }); setIo(null); }}>Aplicar</Button>
              </div>
            </CardContent>
          </Card>
        )}

        <div className="live">
          <Card size="sm" className="live-card vitals" title={`${st.reasons.heal || "cura: nada configurado"} · ${st.reasons.mana || "mana: sem potion"}`}>
            <div className="live-avatar"><OutfitPreview scene={scene} outfit={p.outfit} mounted={false} walking={false} direction={2} /></div>
            <div className="live-name">{p.name}</div>
          </Card>
          <Card size="sm" className={`live-card target ${target ? "has" : ""}`}>
            <CardHeader><CardTitle>Alvo</CardTitle><CardAction><Switch size="sm" checked={c.autoTargetEnabled} data-testid="target-enable" onCheckedChange={(v) => upd((cfg) => { cfg.autoTargetEnabled = v; })} /></CardAction></CardHeader>
            <CardContent>
              {target ? (
                <>
                  <div className="tgt-name">{target.name}</div>
                  <div className="tgt-bar"><div className="tgt-fill" style={{ width: `${target.healthPercent}%` }} /></div>
                  <div className="tgt-meta">{target.healthPercent}% de vida · {AUTO_TARGET_MODES.find((m) => m.value === c.autoTargetMode)?.label.toLowerCase()}</div>
                </>
              ) : (
                <div className="tgt-empty"><span className={`pulse ${targetOn ? "" : "off"}`} />{targetOn ? st.reasons.target || "procurando monstro…" : "auto target desligado"}</div>
              )}
            </CardContent>
          </Card>
          <Card size="sm" className={`live-card next ${shooterOn ? "" : "dim"}`}>
            <CardHeader><CardTitle>Shooter</CardTitle><CardAction><Switch size="sm" checked={c.magicShooterEnabled} data-testid="shooter-enable" onCheckedChange={(v) => upd((cfg) => { cfg.magicShooterEnabled = v; })} /></CardAction></CardHeader>
            <CardContent>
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
            </CardContent>
          </Card>
          <Card size="sm" className="live-card feed">
            <CardHeader><CardTitle>Aconteceu agora</CardTitle><CardAction><span className="hint">{st.log.length ? `${st.log.length} acoes` : ""}</span></CardAction></CardHeader>
            <CardContent>
              {feed.length === 0 ? <div className="feed-empty">Nada ainda. Ligue uma funcao e o que o helper fizer aparece aqui.</div> : (
                <ul className="feed-list">
                  {feed.map((e, i) => <li key={`${e.at}-${i}`} className={`k-${e.kind}`}><span className="feed-ic">{KIND_ICON[e.kind]}</span><span className="feed-txt">{e.text}</span><span className="feed-ago">{ago(now, e.at)}</span></li>)}
                </ul>
              )}
            </CardContent>
          </Card>
        </div>

        <Tabs value={tab} onValueChange={(v) => setTab(v as Tab)} className="hw-tabs">
          <TabsList variant="line">
            {TABS.map(([id, label]) => <TabsTrigger key={id} value={id}>{label}</TabsTrigger>)}
          </TabsList>

          <TabsContent value="cura" className="hw-two">
            <Card accent="#56d364">
              <CardHeader><CardTitle>Cura por spell</CardTitle><CardDescription>fala a spell quando a vida cai abaixo da marca</CardDescription></CardHeader>
              <CardContent>
                {c.spells.map((s, i) => (
                  <div className="row3" key={i}>
                    {spellSlot(s.id, { kind: "heal", i }, { testId: `heal-slot-${i}` })}
                    <span className="name">{h.catalog.get(s.id)?.name ?? <span className="hint">vazio</span>}<small>{h.catalog.get(s.id)?.words ?? "clique no slot para escolher"}</small></span>
                    <PercentField prefix="vida ≤" value={s.percent} testId={`heal-percent-${i}`} onChange={(v) => upd((cfg) => { cfg.spells[i]!.percent = v; })} />
                  </div>
                ))}
              </CardContent>
            </Card>
            <Card accent="#ff6b6b">
              <CardHeader><CardTitle>Potions</CardTitle><CardDescription>so' o que esta' equipado ou em mochila aberta</CardDescription></CardHeader>
              <CardContent>
                {c.potions.map((x, i) => (
                  <div className="row3" key={i}>
                    {itemSlot(x.id, { kind: "potion", i }, `potion-slot-${i}`, potionName(x.id))}
                    <span className="name">{potionName(x.id) ?? <span className="hint">vazio</span>}
                      <small><Sel size="sm" variant="quiet" value={x.priority} title="ordem entre as de vida / mana" options={[{ value: 0, label: "vida · 1a" }, { value: 1, label: "vida · 2a" }, { value: 2, label: "mana" }]} onChange={(v) => upd((cfg) => { cfg.potions[i]!.priority = v; })} /></small>
                    </span>
                    <PercentField prefix={x.priority === 2 ? "mana ≤" : "vida ≤"} value={x.percent} testId={`potion-percent-${i}`} onChange={(v) => upd((cfg) => { cfg.potions[i]!.percent = v; })} />
                  </div>
                ))}
              </CardContent>
            </Card>
            <Card accent="#4fb0e6">
              <CardHeader><CardTitle>Auto haste</CardTitle><CardDescription>renova sozinho quando acaba</CardDescription><CardAction><Switch size="sm" checked={c.haste[0]?.enabled ?? false} data-testid="haste-enable" onCheckedChange={(v) => upd((cfg) => { cfg.haste[0]!.enabled = v; if (v) cfg.training[0]!.enabled = false; })} /></CardAction></CardHeader>
              <CardContent>
                <div className="row3">
                  {spellSlot(c.haste[0]?.id ?? 0, { kind: "haste", i: 0 }, { testId: "haste-slot" })}
                  <span className="name">{h.catalog.get(c.haste[0]?.id ?? 0)?.name ?? <span className="hint">nenhuma spell</span>}<small>{h.catalog.get(c.haste[0]?.id ?? 0)?.words ?? "clique no slot para escolher"}</small></span>
                  <SwitchField size="sm" checked={c.haste[0]?.safecast ?? false} label="tambem em PZ" onCheckedChange={(v) => upd((cfg) => { cfg.haste[0]!.safecast = v; })} />
                </div>
              </CardContent>
            </Card>
            <Card accent="#4fb0e6">
              <CardHeader><CardTitle>Mana training</CardTitle><CardDescription>gasta mana para treinar magic level</CardDescription><CardAction><Switch size="sm" checked={c.training[0]?.enabled ?? false} onCheckedChange={(v) => upd((cfg) => { cfg.training[0]!.enabled = v; if (v) cfg.haste[0]!.enabled = false; })} /></CardAction></CardHeader>
              <CardContent>
                <div className="row3">
                  {spellSlot(c.training[0]?.id ?? 0, { kind: "training", i: 0 })}
                  <span className="name">{h.catalog.get(c.training[0]?.id ?? 0)?.name ?? <span className="hint">nenhuma spell</span>}<small>{h.catalog.get(c.training[0]?.id ?? 0)?.words ?? "clique no slot para escolher"}</small></span>
                  <span className="hint">mana ≥ <Sel value={c.training[0]?.percent ?? 0} options={PERCENTS} onChange={(v) => upd((cfg) => { cfg.training[0]!.percent = v; })} /></span>
                </div>
              </CardContent>
            </Card>
          </TabsContent>

          <TabsContent value="shooter">
            <Card accent="#f0c75e" className="hw-shooter">
              <CardHeader>
                <CardTitle>Shooter</CardTitle>
                <CardDescription>solta as spells do preset na ordem, com as regras de cada linha</CardDescription>
                <CardAction>
                  <span className="lbl">Alvo</span>
                  <Sel value={c.autoTargetMode} testId="target-mode" options={AUTO_TARGET_MODES} onChange={(v) => upd((cfg) => { cfg.autoTargetMode = v; })} />
                  <SwitchField size="sm" checked={c.magicShooterStrictOrder} label="Ordem estrita" onCheckedChange={(v) => upd((cfg) => { cfg.magicShooterStrictOrder = v; })} />
                  <SwitchField size="sm" checked={c.magicShooterHotkeyPriority} label="Hotkey tem prioridade" onCheckedChange={(v) => upd((cfg) => { cfg.magicShooterHotkeyPriority = v; })} />
                </CardAction>
              </CardHeader>
              <CardContent>
                <div className="row presets">
                  <span className="lbl">Preset</span>
                  <Sel value={c.selectedShooterProfile} testId="shooter-preset" options={profileNames.map((n) => ({ value: n, label: n }))} onChange={(v) => upd((cfg) => { cfg.selectedShooterProfile = v; })} />
                  <Button variant="outline" size="sm" onClick={newProfile}>Novo</Button>
                  <Button variant="outline" size="sm" onClick={renameProfile}>Renomear</Button>
                  <Button variant="destructive" size="sm" onClick={removeProfile} disabled={profileNames.length <= 1}>Apagar</Button>
                </div>
                {stances.length > 0 && (
                  <div className="row stance-row" data-testid="stance-row">
                    {(["stance", "aura"] as const).map((kind) => {
                      const list = stances.filter((s) => (kind === "aura") === HelperEngine.isAura(s));
                      if (list.length === 0) return null;
                      const selected = kind === "aura" ? profile.aura : profile.instance;
                      const ready = list.filter((s) => HelperEngine.stanceOnServer(s));
                      const soon = list.filter((s) => !HelperEngine.stanceOnServer(s));
                      return (
                        <span className="stance-group" key={kind}>
                          <span className="lbl">{kind === "aura" ? "Aura" : "Stance"}</span>
                          {ready.map((s) => {
                            const sel = selected === s.id;
                            const rem = sel ? h.stanceRemaining(s.id) : 0;
                            const badges = sel && rem > 0 ? <span className="badge cast">{rem === Infinity ? "✓" : `${Math.ceil(rem / 1000)}`}</span> : undefined;
                            return (
                              <Slot key={s.id} filled turn={sel} testId={`stance-${s.id}`} badges={badges} onClick={() => toggleStance(kind, s.id)} title={`${s.name} — ${s.words}`}>
                                <SpellIcon spell={s} />
                              </Slot>
                            );
                          })}
                          {soon.length > 0 && <span className="stance-soon" title="essas ainda nao existem no servidor">em breve: {soon.map((s) => s.name).join(", ")}</span>}
                        </span>
                      );
                    })}
                    {stanceWarn ? <Badge variant="warning" data-testid="stance-warn">Desligue o Shooter para trocar a stance ou a aura.</Badge> : <span className="hint">{st.reasons.stance || (shooterOn ? "" : "com o shooter ligado, a stance escolhida fica sempre no ar")}</span>}
                  </div>
                )}
                <div className={`stable ${hasModo ? "" : "no-modo"}`}>
                  <div className="sh-head">
                    <span>Spell</span><span className="c">Mana ≥</span><span className="c">Bichos</span><span className="c">Prio</span>
                    <Tip className="c" text="solta mesmo com 1 bicho na area">Forçar</Tip>
                    <Tip className="c" text="fora da rotacao: solta sempre que puder">Livre</Tip>
                    <span className="c">Repete</span>
                    {hasModo && <Tip className="c" text="onde soltar a spell de posicao">Modo</Tip>}
                    <span>Agora</span>
                  </div>
                  {profile.spells.map((s, i) => {
                    const spell = h.catalog.get(s.id);
                    if (!spell) {
                      return (
                        <div className="sh-row empty" key={i}>
                          <span className="sh-spell">{spellSlot(s.id, { kind: "shooter", i }, { testId: `shooter-slot-${i}` })}<span className="name"><span className="hint">slot livre</span><small>clique no + para escolher uma spell</small></span></span>
                        </div>
                      );
                    }
                    const badges = <>{spell.castOnPosition && s.castMode > 0 && <span className="badge cast">{s.castMode === 1 ? "T" : "S"}</span>}{s.repeatEvery > 0 && <span className="badge rep">{s.repeatEvery}</span>}{s.outOfCycle && <span className="badge cyc">∞</span>}</>;
                    const turn = st.turnSlot === i && c.magicShooterEnabled;
                    const why = shooterOn ? st.slotReasons[i] || "" : "";
                    return (
                      <div className={`sh-row ${turn ? "turn" : ""}`} key={i}>
                        <span className="sh-spell">{spellSlot(s.id, { kind: "shooter", i }, { turn, badges, testId: `shooter-slot-${i}` })}<span className="name">{spell.name}<small>{spell.words}</small></span></span>
                        <PercentField value={s.percent} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.percent = v; })} />
                        <Sel value={s.creatures} testId={`shooter-creatures-${i}`} options={COUNTS} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.creatures = v; })} />
                        <Sel value={s.priority} options={PRIOS} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.priority = v; })} />
                        <Switch size="sm" checked={s.forceCast} onCheckedChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.forceCast = v; })} />
                        <Switch size="sm" checked={s.outOfCycle} onCheckedChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.outOfCycle = v; })} />
                        <Sel value={s.repeatEvery} options={REPEATS} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.repeatEvery = v; })} />
                        {hasModo && (spell.castOnPosition ? <Sel value={s.castMode} options={[{ value: 0, label: "no alvo" }, { value: 1, label: "posicao do alvo" }, { value: 2, label: "em mim" }]} onChange={(v) => upd((cfg) => { prof(cfg).spells[i]!.castMode = v; })} /> : <span className="dash" title="spell sem modo de posicao">·</span>)}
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
                      <SwitchField size="sm" checked={r.forceCast} label="forcar" onCheckedChange={(v) => upd((cfg) => { prof(cfg).runes[i]!.forceCast = v; })} />
                    </span>
                  ))}
                  <span className="spacer" />
                  <span className="hint">Shooter e auto target desligam sozinhos em zona de protecao.</span>
                </div>
              </CardContent>
            </Card>
          </TabsContent>

          <TabsContent value="postura" className="hw-two">
            <Card accent="#ff7a6e">
              <CardHeader>
                <CardTitle>Nunca atacar</CardTitle>
                <CardDescription>o alvo automático pula esses monstros (e larga na hora se um for marcado)</CardDescription>
              </CardHeader>
              <CardContent><MonsterIgnoreList session={session} /></CardContent>
            </Card>
            <Card accent="#f0c75e">
              <CardHeader><CardTitle>Como agir com o monstro</CardTitle><CardDescription>{st.reasons.posture || "vale para qualquer monstro sem regra propria"}</CardDescription></CardHeader>
              <CardContent>
                <div className="row">
                  <span className="lbl">Padrao</span>
                  <Sel value={c.stance.mode} testId="stance-mode" options={STANCE_MODES} onChange={(v) => upd((cfg) => { cfg.stance.mode = v; })} />
                  {c.stance.mode === "distance" && <Sel value={c.stance.distance} testId="stance-distance" options={DISTANCES} onChange={(v) => upd((cfg) => { cfg.stance.distance = v; })} />}
                  <Sel value={c.stance.fleeBelow} options={FLEES} onChange={(v) => upd((cfg) => { cfg.stance.fleeBelow = v; })} />
                  <Sel value={c.stance.avoid} options={AVOID_MODES} onChange={(v) => upd((cfg) => { cfg.stance.avoid = v; })} />
                  <Sel value={c.stance.danger} options={DANGERS} onChange={(v) => upd((cfg) => { cfg.stance.danger = v; })} />
                </div>
                <div className="hw-explain">
                  <p><b>Antes de cada passo o Helper monta um mapa de custos</b> em volta de voce: tile bloqueado, criatura, campo de fogo/veneno/energia, o <b>perigo</b> em volta de cada monstro e, se o bicho solta <b>wave ou beam</b>, as linhas na frente dele. Toda postura escolhe o passo mais barato nesse mapa, entao ele sai do fogo e nao fica na frente do dragao sem voce configurar nada.</p>
                  <ul>
                    <li><b>Melee (persegue)</b>: o chase do jogo cola no alvo e voce bate. So' sai do lugar se estiver num campo ou numa wave. Para knight e monk.</li>
                    <li><b>Manter distancia</b>: vai ate' o alvo e para a N SQMs dele (nao espera o bicho vir); se algum chega mais perto que isso, da' o passo que mais afasta sem sair do alcance de tiro. Mago e paladino.</li>
                    <li><b>Fugir</b>: com a sua vida abaixo da marca, larga o alvo e se afasta de tudo.</li>
                    <li><b>Perigo</b> (0 a 5): o quanto ele evita ficar perto daquele monstro. <b>Solta wave/beam</b>: marca as linhas na frente do bicho como perigo.</li>
                  </ul>
                </div>
              </CardContent>
            </Card>
            <Card accent="#c9a6ff">
              <CardHeader><CardTitle>Regras por monstro</CardTitle><CardDescription>uma linha por situacao: quantos na tela e a vida do alvo</CardDescription><CardAction><Button variant="outline" size="sm" data-testid="stance-add" onClick={() => upd((cfg) => { cfg.stanceRules.push({ name: "", mode: "distance", distance: 4, fleeBelow: 0, avoid: "none", danger: 1, priority: 0, enabled: true, minCount: 1, hpMin: 0, hpMax: 100 }); })}>Adicionar</Button></CardAction></CardHeader>
              <CardContent>
                <div className="hw-explain">
                  <p>Como no ElfBot: a regra vale quando ha' <b>pelo menos N</b> desse monstro na tela e a <b>vida do alvo</b> esta' na faixa. Havendo mais de uma que sirva, ganha a mais especifica. Exemplos: "Dragon, qualquer qtd, 0 a 100%: manter 4" e "Dragon, 3+ na tela: fugir com vida abaixo de 50%" e "Dragon, 0 a 20%: melee" para terminar o que ja' esta' quase morto. <b>Prio</b> faz o alvo automatico preferir esse monstro.</p>
                </div>
                {c.stanceRules.length === 0 && <div className="hint">Nenhuma regra. Sem regra, vale o padrao de cima.</div>}
                {c.stanceRules.map((r, i) => (
                  <div className="hw-rule" key={i} data-testid={`stance-rule-${i}`}>
                    <div className="row">
                      <Switch size="sm" checked={r.enabled} onCheckedChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.enabled = v; })} />
                      <Input type="text" placeholder="nome do monstro" value={r.name} data-testid={`stance-rule-name-${i}`} onChange={(e) => upd((cfg) => { cfg.stanceRules[i]!.name = e.target.value; })} />
                      <Sel size="sm" value={r.minCount} options={COUNTS_MIN} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.minCount = v; })} />
                      <span className="hint">vida</span>
                      <Sel size="sm" value={r.hpMin} options={HPS} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.hpMin = v; })} />
                      <span className="hint">a</span>
                      <Sel size="sm" value={r.hpMax} options={HPS} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.hpMax = v; })} />
                      <Sel size="sm" value={r.priority} options={PRIOS_STANCE} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.priority = v; })} />
                      <Button variant="ghost" size="sm" title="Remover" onClick={() => upd((cfg) => { cfg.stanceRules.splice(i, 1); })}>×</Button>
                    </div>
                    <div className="row">
                      <span className="hint">faz</span>
                      <Sel size="sm" value={r.mode} options={STANCE_MODES} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.mode = v; })} />
                      {r.mode === "distance" && <Sel size="sm" value={r.distance} options={DISTANCES} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.distance = v; })} />}
                      <Sel size="sm" value={r.fleeBelow} options={FLEES} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.fleeBelow = v; })} />
                      <Sel size="sm" value={r.avoid} options={AVOID_MODES} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.avoid = v; })} />
                      <Sel size="sm" value={r.danger} options={DANGERS} onChange={(v) => upd((cfg) => { cfg.stanceRules[i]!.danger = v; })} />
                    </div>
                  </div>
                ))}
              </CardContent>
            </Card>
          </TabsContent>

          <TabsContent value="rota" className="hw-two">
            <Card accent="#4fb0e6">
              <CardHeader><CardTitle>Rota por nodes</CardTitle><CardDescription>{st.reasons.route || "a rota vem do servidor ao ligar uma hunt"}</CardDescription><CardAction><Switch size="sm" checked={c.route.follow} data-testid="route-follow" onCheckedChange={(v) => upd((cfg) => { cfg.route.follow = v; })} /></CardAction></CardHeader>
              <CardContent>
                <div className="row">
                  <span className="lbl">Perto = </span>
                  <Sel value={c.route.skipNearby} testId="route-skip" options={SKIPS} onChange={(v) => upd((cfg) => { cfg.route.skipNearby = v; })} />
                  <span className="hint">node atual: <b>{st.routeNode || "—"}</b>{session.autopilot.route.length ? ` de ${session.autopilot.route.length}` : ""}</span>
                </div>
                <div className="hw-explain">
                  <p><b>Como funciona:</b> ao ligar uma hunt, o servidor manda os pontos de spawn da area como <b>nodes</b>. Node e' referencia, nao trilho: chegar a "Perto" SQMs de um ja' conta como cumprido, e se depois de uma luta houver um node mais a frente a essa distancia, ele pula direto para o seguinte. Por isso o personagem anda em curvas e nao volta correndo para o ponto exato onde parou.</p>
                  <p>A rota <b>pausa enquanto voce tem alvo</b> e retoma quando o Helper nao marca ninguem. Se ficar 3,5 s travado num node, pula para o proximo. Desligue o interruptor para andar na mao dentro da hunt.</p>
                </div>
                {session.autopilot.route.length > 0 && (
                  <ol className="hw-nodes">
                    {session.autopilot.route.map((n, i) => <li key={i} className={st.routeNode === i + 1 ? "now" : ""}>{i + 1}. {n.x},{n.y},{n.z}</li>)}
                  </ol>
                )}
              </CardContent>
            </Card>
          </TabsContent>

          <TabsContent value="amigos">
            <Card accent="#c9a6ff">
              <CardHeader><CardTitle>Cura em amigo</CardTitle><CardDescription>so' em party, com o amigo a vista</CardDescription></CardHeader>
              <CardContent>
                {([...c.friendhealing.map((f, i) => ({ f, i, kind: "sio" as const })), ...c.gransiohealing.map((f, i) => ({ f, i, kind: "gran" as const }))]).map(({ f, i, kind }) => (
                  <div className="row" key={`${kind}${i}`}>
                    <Badge variant="outline" className={kind === "gran" ? "purple" : ""}>{kind === "gran" ? "gran sio" : "sio"}</Badge>
                    <Input type="text" className="friend-name" placeholder="nome do amigo" value={f.name} onChange={(e) => upd((cfg) => { (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing)[i]!.name = e.target.value; })} />
                    <PercentField prefix="vida ≤" value={f.percent} onChange={(v) => upd((cfg) => { (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing)[i]!.percent = v; })} />
                    <Switch size="sm" checked={f.enabled} onCheckedChange={(v) => upd((cfg) => { (kind === "sio" ? cfg.friendhealing : cfg.gransiohealing)[i]!.enabled = v; })} />
                  </div>
                ))}
              </CardContent>
            </Card>
          </TabsContent>

          <TabsContent value="extras" className="hw-two">
            <Card accent="#9a9484">
              <CardHeader><CardTitle>Ferramentas</CardTitle><CardDescription>miudos que rodam sozinhos</CardDescription></CardHeader>
              <CardContent>
                <div className="list">
                  <SwitchField size="sm" checked={c.autoChangeGold} label={<>Trocar moedas <span className="hint">— pilhas de 100 nas mochilas abertas</span></>} onCheckedChange={(v) => upd((cfg) => { cfg.autoChangeGold = v; })} />
                  <SwitchField size="sm" checked={c.autoEatFood} label={<>Comer sozinho <span className="hint">— quando a regeneracao acaba</span></>} onCheckedChange={(v) => upd((cfg) => { cfg.autoEatFood = v; })} />
                </div>
              </CardContent>
            </Card>
            <Card accent="#9a9484">
              <CardHeader><CardTitle>Exercise training</CardTitle><CardDescription>usa a arma no dummy mais perto (ate' 5 SQMs) a cada 10 s</CardDescription><CardAction><Switch size="sm" checked={h.exerciseEnabled} data-testid="exercise-enable" onCheckedChange={(v) => h.setExerciseEnabled(v)} /></CardAction></CardHeader>
              <CardContent>
                <div className="row3">
                  {itemSlot(c.exercise.id, { kind: "exercise" }, "exercise-slot", HelperEngine.exerciseLabel(c.exercise.id))}
                  <span className="name">{HelperEngine.exerciseLabel(c.exercise.id) ?? <span className="hint">nenhuma arma</span>}<small>desliga sozinho sem arma ou sem dummy</small></span>
                  <span className="hint" data-testid="exercise-why">{st.reasons.exercise || (h.exerciseEnabled ? "ligado" : "desligado")}</span>
                </div>
              </CardContent>
            </Card>
          </TabsContent>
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
              <PickerList items={(pick.kind === "shooter" ? offensive : pick.kind === "haste" ? healing.filter((s) => s.duration > 0) : healing).map((s) => ({ key: s.id, label: s.name, sub: s.words }))} render={(it) => <SpellIcon spell={h.catalog.get(it.key)} />} onPick={applyPick} />
            ) : null}
          </PopoverContent>
        </Popover>
      </DialogContent>
    </TooltipProvider>
  );
}
