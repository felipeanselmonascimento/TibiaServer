import { useEffect, useLayoutEffect, useRef, useState } from "react";

export interface MenuEntry { label: string; onClick(): void; disabled?: boolean }

/**
 * Menu de contexto simples (clique direito no mapa/itens, ou segurar-e-soltar o
 * item no celular); fecha em Esc ou clique fora. A posicao pedida e' grudada na
 * tela: no celular o item costuma estar encostado na borda da gaveta e o menu
 * nascia metade pra fora, com o "Largar no chao" fora do alcance do dedo.
 */
export function ContextMenu({ x, y, entries, onClose }: { x: number; y: number; entries: MenuEntry[]; onClose(): void }) {
  const ref = useRef<HTMLUListElement>(null);
  const [at, setAt] = useState({ x, y });
  useEffect(() => {
    const close = () => onClose();
    const key = (e: KeyboardEvent) => { if (e.key === "Escape") onClose(); };
    window.addEventListener("mousedown", close);
    window.addEventListener("keydown", key);
    return () => { window.removeEventListener("mousedown", close); window.removeEventListener("keydown", key); };
  }, [onClose]);
  useLayoutEffect(() => {
    const el = ref.current;
    if (!el) return;
    const { width, height } = el.getBoundingClientRect();
    const margin = 6;
    setAt({
      x: Math.max(margin, Math.min(x, window.innerWidth - width - margin)),
      y: Math.max(margin, Math.min(y, window.innerHeight - height - margin)),
    });
  }, [x, y, entries]);
  return (
    <ul ref={ref} className="context-menu" style={{ left: at.x, top: at.y }} onMouseDown={(e) => e.stopPropagation()} data-testid="context-menu">
      {entries.map((e) => (
        <li key={e.label}>
          <button type="button" disabled={e.disabled} onClick={() => { e.onClick(); onClose(); }}>{e.label}</button>
        </li>
      ))}
    </ul>
  );
}
