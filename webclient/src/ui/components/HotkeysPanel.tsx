import { useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { Hotkey, HotkeyMode } from "@/core/game/Hotkeys";
import { HOTKEY_KEYS } from "@/core/game/Hotkeys";
import { readItemDrag, acceptItemDrag } from "../dnd";
import { SimpleSelect } from "./ui/select";
import { Icon } from "../shell/icons";
import "./MorePanels.css";

const MODES: Array<[HotkeyMode, string]> = [["text", "texto"], ["use", "usar"], ["useSelf", "usar em mim"], ["useTarget", "usar no alvo"]];
/**
 * As 36 teclas vem do Hotkeys.ts como "F1", "Shift+F1", "Ctrl+F1". Mostrar o nome
 * inteiro no chip exigiria uma coluna larga so' para caber "Shift+F12"; entao a lista
 * e' dividida em tres grupos e o chip mostra so' a tecla.
 */
const GRUPOS: Array<[prefixo: string, titulo: string]> = [["", "Sozinhas"], ["Shift+", "Com Shift"], ["Ctrl+", "Com Ctrl"]];

/** Hotkeys F1..F12 (Shift/Ctrl): texto ou item (arraste o item para o campo). */
export function HotkeysPanel({ session, onChange }: { session: GameSession; onChange(): void }) {
  const [open, setOpen] = useState(false);
  const all = session.hotkeys.all();
  const usada = (h: Hotkey) => h.itemId > 0 || h.text.trim() !== "";
  const usadas = all.filter(usada).length;
  const save = (h: Hotkey) => { session.hotkeys.set(h); onChange(); };
  const linha = (h: Hotkey, prefixo: string) => (
    <div key={h.key} className={`hk-row ${usada(h) ? "set" : ""}`}>
      <b className="hk-key">{h.key.slice(prefixo.length)}</b>
      <input className="hk-text" value={h.itemId ? `item ${h.itemId}` : h.text} placeholder="texto ou solte um item"
        readOnly={h.itemId > 0} aria-label={`hotkey ${h.key}`}
        onChange={(e) => save({ ...h, text: e.target.value, itemId: 0, mode: "text" })}
        onDragOver={acceptItemDrag}
        onDrop={(e) => { e.preventDefault(); const d = readItemDrag(e); if (d) save({ ...h, itemId: d.id, text: "", mode: "use" }); }} />
      {h.itemId > 0 && (
        <SimpleSelect<HotkeyMode> size="sm" value={h.mode} onChange={(mode) => save({ ...h, mode })}
          options={MODES.filter(([m]) => m !== "text").map(([value, label]) => ({ value, label }))} />
      )}
      <button type="button" className="vip-x" title={`Limpar ${h.key}`} aria-label={`Limpar ${h.key}`} disabled={!usada(h)}
        onClick={() => save({ ...h, text: "", itemId: 0 })}>×</button>
    </div>
  );
  return (
    <details className="panel-box hotkeys fold" open={open} onToggle={(e) => setOpen((e.target as HTMLDetailsElement).open)} data-testid="hotkeys">
      <summary>
        <Icon name="keyboard" size={13} />Hotkeys
        <span className={`fold-chip ${usadas > 0 ? "on" : ""}`}>{usadas === 0 ? "nenhuma" : `${usadas} de ${HOTKEY_KEYS.length}`}</span>
        <Icon name="chev" size={14} className="fold-chev" />
      </summary>
      {open && (
        <div className="fold-body">
          {GRUPOS.map(([prefixo, titulo]) => (
            <div key={titulo} className="hk-grupo">
              <span className="mp-sub">{titulo}</span>
              <div className="hk-lista">
                {all.filter((h) => (prefixo ? h.key.startsWith(prefixo) : !h.key.includes("+"))).map((h) => linha(h, prefixo))}
              </div>
            </div>
          ))}
        </div>
      )}
    </details>
  );
}
