import type { CSSProperties } from "react";
import type { Item } from "@/core/game/Thing";
import type { SheetIndex } from "@/core/assets/SheetIndex";
import { itemPatterns } from "@/render/pixi/PixiMapRenderer";
import { startItemDrag, startItemTouchDrag } from "../dnd";

/**
 * Icone de item para a UI (inventario/containers) recortado da folha PNG por CSS —
 * sem Pixi. Sprites 64x64 sao encolhidos para o slot de 32. Arrastavel (dnd.ts) —
 * com mouse pelo HTML5 DnD, no celular pelo gesto de segurar-e-arrastar.
 */
export function ItemIcon({ item, sheets, sheetUrl, size = 32, draggable = true, onTap }: { item: Item; sheets: SheetIndex; sheetUrl(file: string): string; size?: number; draggable?: boolean; /** toque curto no celular: devolve true se consumiu (View/Use armado) */ onTap?: () => boolean }) {
  const group = item.type.groups[0];
  if (!group) return null;
  const [px, py, pz] = itemPatterns(item, group);
  const ref = sheets.resolve(item.type.spriteId(group, 0, px, py, pz, 0));
  const drag = draggable && !item.type.isNotMoveable;
  if (!ref) return <span className="item-icon item-icon-missing" title={item.type.name}>{item.id}</span>;
  const scale = size / Math.max(ref.w, ref.h);
  const style: CSSProperties = {
    width: size,
    height: size,
    backgroundImage: `url(${sheetUrl(ref.file)})`,
    backgroundPosition: `${-ref.x * scale}px ${-ref.y * scale}px`,
    backgroundSize: `${384 * scale}px ${384 * scale}px`,
    imageRendering: "pixelated",
  };
  return (
    <span className="item-icon" style={style} title={item.type.name} draggable={drag} onDragStart={(e) => drag && startItemDrag(e, item)} onTouchStart={drag ? (e) => startItemTouchDrag(e, item, onTap) : undefined}>
      {item.type.isStackable && item.count > 1 && <span className="item-count">{item.count}</span>}
    </span>
  );
}
