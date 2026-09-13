import { useMemo, useRef, useState } from "react";
import { createPortal } from "react-dom";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import type { Hotkey } from "@/core/game/Hotkeys";
import { Item } from "@/core/game/Thing";
import { ThingCategory } from "@/core/assets/ThingTypes";
import { hotkeyForItem, hotkeyForSpell, pickableItems, pickableSpells } from "@/core/game/HotkeyPick";
import { ItemIcon } from "../components/ItemIcon";
import { SpellIcon } from "../components/HelperWindow";
import { Icon } from "./icons";

const KEYS = ["F1", "F2", "F3", "F4", "F5"];
/** segurar o botao por isso abre a escolha mesmo com algo ja' atribuido (trocar / limpar) */
const HOLD_MS = 450;

/**
 * Coluna F1..F5 do celular. Cada botao mostra O QUE dispara — icone do item ou da magia
 * — em vez de so' "F2 · Exevo fl…". Toque num slot vazio abre a janela de escolha (o que o
 * personagem carrega + as magias que ja' sabe); segurar um slot cheio abre a mesma janela
 * para trocar ou limpar. Toque num slot cheio dispara, como sempre.
 */
export function QuickHotkeys({ session, scene, onTrigger, onSaved }: {
  session: GameSession; scene: MapScene; onTrigger(key: string): void; onSaved(): void;
}) {
  const [picking, setPicking] = useState<string | null>(null);
  const hold = useRef<{ key: string; timer: number; fired: boolean } | null>(null);
  const start = (key: string) => {
    const hk = session.hotkeys.get(key);
    if (!hk) { setPicking(key); return; }
    hold.current = { key, timer: window.setTimeout(() => { if (hold.current?.key === key) { hold.current.fired = true; setPicking(key); } }, HOLD_MS), fired: false };
  };
  const end = (key: string) => {
    const h = hold.current;
    if (!h || h.key !== key) return;
    window.clearTimeout(h.timer);
    hold.current = null;
    if (!h.fired) onTrigger(key);
  };
  const cancel = () => { if (hold.current) { window.clearTimeout(hold.current.timer); hold.current = null; } };
  return (
    <>
      <div className="m-quick" data-testid="quick-hotkeys">
        {KEYS.map((k) => {
          const hk = session.hotkeys.get(k);
          return (
            <button key={k} type="button" className={`qh${hk ? " set" : ""}`} aria-label={`hotkey ${k}`} data-testid={`quick-${k}`}
              onPointerDown={(e) => { e.preventDefault(); start(k); }} onPointerUp={() => end(k)} onPointerLeave={cancel} onPointerCancel={cancel}
              onContextMenu={(e) => e.preventDefault()}>
              <span className="qh-key">{k}</span>
              <HotkeyFace hk={hk} session={session} scene={scene} />
            </button>
          );
        })}
      </div>
      {/* portal: a coluna .m-actions tem transform, e um position:fixed dentro dela se ancora nela, nao na tela */}
      {picking && createPortal(<HotkeyPicker keyName={picking} session={session} scene={scene} onClose={() => setPicking(null)} onSaved={onSaved} />, document.body)}
    </>
  );
}

/** o desenho do que a hotkey dispara: icone do item, icone da magia ou um "+" no slot vazio */
function HotkeyFace({ hk, session, scene }: { hk: Hotkey | undefined; session: GameSession; scene: MapScene }) {
  if (!hk) return <span className="qh-empty"><Icon name="more" size={16} /></span>;
  if (hk.itemId) {
    const t = scene.things.get(hk.itemId, ThingCategory.Item);
    return t ? <span className="qh-art"><ItemIcon item={new Item(t)} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={26} draggable={false} /></span> : <small className="qh-text">item</small>;
  }
  const spell = session.helper.catalog.spells.find((s) => s.words && s.words.toLowerCase() === hk.text.trim().toLowerCase());
  if (spell) return <span className="qh-art"><SpellIcon spell={spell} size={26} /></span>;
  return <small className="qh-text">{hk.text}</small>;
}

/** a janela de escolha: Mochila (o que o personagem carrega) e Magias (o que ele sabe) */
export function HotkeyPicker({ keyName, session, scene, onClose, onSaved }: {
  keyName: string; session: GameSession; scene: MapScene; onClose(): void; onSaved(): void;
}) {
  const [tab, setTab] = useState<"itens" | "magias">("itens");
  const [q, setQ] = useState("");
  const current = session.hotkeys.get(keyName);
  const items = useMemo(() => pickableItems(session.player.inventory, session.containers.values()), [session, session.containers.size, session.hotkeys.version]);
  const spells = useMemo(() => pickableSpells(session.helper.catalog, session.player.vocation, session.player.stats.level, session.player.knownSpells), [session, session.player.vocation, session.player.stats.level, session.player.knownSpells]);
  const filtro = q.trim().toLowerCase();
  const save = (hk: Hotkey) => { session.hotkeys.set(hk); onSaved(); onClose(); };
  const clear = () => { session.hotkeys.clear(keyName); onSaved(); onClose(); };
  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <section className="panel-box md-window hk-picker" data-testid="hotkey-picker" onMouseDown={(e) => e.stopPropagation()}>
        <div className="md-head">
          <span className="md-title">Hotkey {keyName}</span>
          <span className="md-spacer" />
          {current && <button type="button" className="hk-clear" data-testid="hotkey-clear" onClick={clear}>Limpar</button>}
          <button type="button" className="md-close" title="Fechar" onClick={onClose}>×</button>
        </div>
        <div className="seg hk-tabs" role="tablist">
          <button type="button" role="tab" className={tab === "itens" ? "on" : ""} data-testid="hk-tab-itens" onClick={() => setTab("itens")}>Mochila</button>
          <button type="button" role="tab" className={tab === "magias" ? "on" : ""} data-testid="hk-tab-magias" onClick={() => setTab("magias")}>Magias</button>
        </div>
        <input className="hk-search" type="search" placeholder="Procurar" value={q} onChange={(e) => setQ(e.target.value)} />
        <ul className="hk-list" data-testid="hk-list">
          {tab === "itens" && items.filter((i) => !filtro || i.name.toLowerCase().includes(filtro)).map((i) => (
            <li key={i.id}>
              <button type="button" data-testid={`hk-item-${i.id}`} onClick={() => save(hotkeyForItem(keyName, i.item, session.helper.catalog))}>
                <span className="hk-art"><ItemIcon item={i.item} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={28} draggable={false} /></span>
                <span className="hk-name">{i.name}</span>
                <span className="hk-sub">{i.count > 1 ? `${i.count}x` : ""}</span>
              </button>
            </li>
          ))}
          {tab === "itens" && items.length === 0 && <li className="hk-empty">Nada usável na mochila.</li>}
          {tab === "magias" && spells.filter((s) => !filtro || s.name.toLowerCase().includes(filtro) || s.words.toLowerCase().includes(filtro)).map((s) => (
            <li key={s.id}>
              <button type="button" data-testid={`hk-spell-${s.id}`} onClick={() => save(hotkeyForSpell(keyName, s))}>
                <span className="hk-art"><SpellIcon spell={s} size={28} /></span>
                <span className="hk-name">{s.name}</span>
                <span className="hk-sub">{s.words} · lv {s.level}</span>
              </button>
            </li>
          ))}
          {tab === "magias" && spells.length === 0 && <li className="hk-empty">Nenhuma magia aprendida.</li>}
        </ul>
      </section>
    </div>
  );
}
