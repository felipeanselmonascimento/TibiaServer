import { useEffect, useState } from "react";
import type { Item } from "@/core/game/Thing";
import type { MapScene } from "@/render/IMapRenderer";
import { ItemIcon } from "./ItemIcon";
import "./ModalDialogWindow.css";
import "./CountDialog.css";

/**
 * A "CountWindow" do client de PC: quantas unidades da pilha vao no movimento. Abre no
 * Ctrl + arrastar (desktop) e no "Dividir..." do menu do item (celular, que nao tem tecla).
 * Slider + campo numerico; Enter confirma, Esc cancela; setas mudam de 1 em 1, com Shift
 * de 10 em 10 e com Ctrl de 100 em 100, como os binds do countWindow do .exe.
 */
export function CountDialog({ item, max, scene, onConfirm, onCancel }: {
  item: Item; max: number; scene: MapScene; onConfirm(count: number): void; onCancel(): void;
}) {
  const [count, setCount] = useState(max);
  const clamp = (n: number) => Math.max(1, Math.min(max, Math.floor(n) || 1));
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") { e.preventDefault(); onCancel(); return; }
      if (e.key === "Enter") { e.preventDefault(); onConfirm(clamp(count)); return; }
      const step = e.ctrlKey ? 100 : e.shiftKey ? 10 : 1;
      if (e.key === "ArrowLeft" || e.key === "ArrowDown") { e.preventDefault(); setCount((c) => clamp(c - step)); }
      if (e.key === "ArrowRight" || e.key === "ArrowUp") { e.preventDefault(); setCount((c) => clamp(c + step)); }
    };
    window.addEventListener("keydown", onKey, true);
    return () => window.removeEventListener("keydown", onKey, true);
  }, [count, max, onConfirm, onCancel]);
  return (
    <div className="modal-backdrop" onMouseDown={(e) => { if (e.target === e.currentTarget) onCancel(); }}>
      <section className="panel-box md-window count-dialog" data-testid="count-dialog" onMouseDown={(e) => e.stopPropagation()}>
        <div className="md-head">
          <span className="md-title">Mover quantos?</span>
          <span className="md-spacer" />
          <button type="button" className="md-close" title="Cancelar" onClick={onCancel}>×</button>
        </div>
        <div className="cd-body">
          <span className="cd-icon"><ItemIcon item={item} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={32} draggable={false} /></span>
          <span className="cd-name">{item.type.name || `#${item.id}`} <span className="muted">({max})</span></span>
          <input type="range" min={1} max={max} value={count} onChange={(e) => setCount(clamp(Number(e.target.value)))} />
          <input type="number" min={1} max={max} value={count} data-testid="count-input" autoFocus onFocus={(e) => e.target.select()}
            onChange={(e) => setCount(clamp(Number(e.target.value)))} />
        </div>
        <div className="md-foot">
          <button type="button" onClick={onCancel}>Cancelar</button>
          <button type="button" className="btn-ok" data-testid="count-ok" onClick={() => onConfirm(clamp(count))}>Mover {clamp(count)}</button>
        </div>
      </section>
    </div>
  );
}
