import type { MouseEvent } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Container, containerSlotPosition } from "@/core/game/Container";
import type { Item } from "@/core/game/Thing";
import { ItemIcon } from "./ItemIcon";
import { acceptItemDrag, readItemDrag } from "../dnd";

export function ContainerPanel({ container, session, scene, onItemMenu, onUse, onTap, resolveDragged }: {
  container: Container;
  session: GameSession;
  scene: MapScene;
  onItemMenu(e: MouseEvent, item: Item, container: Container): void;
  /** mesma regra do client: container abre, multiuso pede alvo, o resto usa */
  onUse(item: Item, container?: Container): void;
  /** um toque: so' age se houver View/Use armado (celular) ou "usar com" pendente */
  onTap(item: Item, container?: Container): boolean;
  resolveDragged(e: React.DragEvent): Item | null;
}) {
  const slots = Array.from({ length: Math.max(container.capacity, container.items.length) }, (_, i) => container.items[i] ?? null);
  const dropInto = (e: React.DragEvent, slot: number) => {
    e.preventDefault();
    const dragged = resolveDragged(e);
    if (!dragged) return;
    // soltar em cima de um container dentro do container: entra nele; senao vai para o slot
    const target = container.items[slot];
    const to = target && target.type.isContainer && target !== dragged ? containerSlotPosition(container.id, slot) : containerSlotPosition(container.id, Math.min(slot, container.items.length));
    session.move(dragged, to, readItemDrag(e)?.count ?? 1);
  };
  return (
    <section className="panel-box container" data-testid={`container-${container.id}`}>
      <header onDragOver={acceptItemDrag} onDrop={(e) => dropInto(e, container.items.length)}>
        <ItemIcon item={container.item} sheets={scene.sheets} sheetUrl={scene.sheetUrl} size={20} draggable={false} />
        <span className="container-name">{container.name}</span>
        <span className="spacer" />
        {container.hasParent && <button type="button" title="Voltar" onClick={() => session.upContainer(container.id)}>↑</button>}
        <button type="button" title="Fechar" onClick={() => session.closeContainer(container.id)}>×</button>
      </header>
      <div className="container-grid">
        {slots.map((item, i) => (
          <div key={i} className="slot"
            onClick={(e) => { if (item && onTap(item, container)) e.preventDefault(); }}
            onDoubleClick={() => item && onUse(item, container)}
            onContextMenu={(e) => { e.preventDefault(); if (item) onItemMenu(e, item, container); }}
            onDragOver={acceptItemDrag}
            onDrop={(e) => dropInto(e, i)}>
            {item && <ItemIcon item={item} sheets={scene.sheets} sheetUrl={scene.sheetUrl} onTap={() => onTap(item, container)} />}
          </div>
        ))}
      </div>
    </section>
  );
}
