import { useState } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { Hotkey, HotkeyMode } from "@/core/game/Hotkeys";
import { HOTKEY_KEYS } from "@/core/game/Hotkeys";
import { readItemDrag, acceptItemDrag } from "../dnd";

const MODES: Array<[HotkeyMode, string]> = [["text", "texto"], ["use", "usar"], ["useSelf", "usar em mim"], ["useTarget", "usar no alvo"]];

/** Hotkeys F1..F12 (Shift/Ctrl): texto ou item (arraste o item para o campo). */
export function HotkeysPanel({ session, onChange }: { session: GameSession; onChange(): void }) {
  const [open, setOpen] = useState(false);
  const all = session.hotkeys.all();
  const save = (h: Hotkey) => { session.hotkeys.set(h); onChange(); };
  return (
    <details className="panel-box hotkeys" open={open} onToggle={(e) => setOpen((e.target as HTMLDetailsElement).open)} data-testid="hotkeys">
      <summary>Hotkeys</summary>
      {open && (
        <table>
          <tbody>
            {HOTKEY_KEYS.map((key, i) => {
              const h = all[i]!;
              return (
                <tr key={key}>
                  <td className="hk-key">{key}</td>
                  <td>
                    <input className="hk-text" value={h.itemId ? `item ${h.itemId}` : h.text} placeholder="texto ou solte um item"
                      readOnly={h.itemId > 0}
                      onChange={(e) => save({ ...h, text: e.target.value, itemId: 0, mode: h.mode === "text" ? "text" : "text" })}
                      onDragOver={acceptItemDrag}
                      onDrop={(e) => { e.preventDefault(); const d = readItemDrag(e); if (d) save({ ...h, itemId: d.id, text: "", mode: "use" }); }} />
                  </td>
                  <td>
                    {h.itemId > 0 && (
                      <select value={h.mode} onChange={(e) => save({ ...h, mode: e.target.value as HotkeyMode })}>
                        {MODES.filter(([m]) => m !== "text").map(([m, label]) => <option key={m} value={m}>{label}</option>)}
                      </select>
                    )}
                  </td>
                  <td><button type="button" title="Limpar" onClick={() => save({ ...h, text: "", itemId: 0 })}>×</button></td>
                </tr>
              );
            })}
          </tbody>
        </table>
      )}
    </details>
  );
}
