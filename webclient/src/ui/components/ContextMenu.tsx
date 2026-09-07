import { useEffect } from "react";

export interface MenuEntry { label: string; onClick(): void; disabled?: boolean }

/** menu de contexto simples (clique direito no mapa/itens); fecha em Esc ou clique fora */
export function ContextMenu({ x, y, entries, onClose }: { x: number; y: number; entries: MenuEntry[]; onClose(): void }) {
  useEffect(() => {
    const close = () => onClose();
    const key = (e: KeyboardEvent) => { if (e.key === "Escape") onClose(); };
    window.addEventListener("mousedown", close);
    window.addEventListener("keydown", key);
    return () => { window.removeEventListener("mousedown", close); window.removeEventListener("keydown", key); };
  }, [onClose]);
  return (
    <ul className="context-menu" style={{ left: x, top: y }} onMouseDown={(e) => e.stopPropagation()} data-testid="context-menu">
      {entries.map((e) => (
        <li key={e.label}>
          <button type="button" disabled={e.disabled} onClick={() => { e.onClick(); onClose(); }}>{e.label}</button>
        </li>
      ))}
    </ul>
  );
}
