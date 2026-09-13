import { useEffect, useRef, type MouseEvent } from "react";
import type { GameSession } from "@/core/game/GameSession";
import type { MapScene } from "@/render/IMapRenderer";
import { Container, containerPages, containerSlotPosition } from "@/core/game/Container";
import type { Position } from "@/core/game/Position";
import type { Item } from "@/core/game/Thing";
import { ItemIcon } from "./ItemIcon";
import { acceptItemDrag } from "../dnd";
import "./ContainerPanel.css";

export function ContainerPanel({ container, session, scene, onItemMenu, onUse, onTap, resolveDragged, onDropMove }: {
  container: Container;
  session: GameSession;
  scene: MapScene;
  onItemMenu(e: MouseEvent, item: Item, container: Container): void;
  /** mesma regra do client: container abre, multiuso pede alvo, o resto usa */
  onUse(item: Item, container?: Container): void;
  /** um toque: so' age se houver View/Use armado (celular) ou "usar com" pendente */
  onTap(item: Item, container?: Container, e?: MouseEvent): boolean;
  resolveDragged(e: React.DragEvent): Item | null;
  /** move o item solto: quantas unidades vao e' regra do GameScreen (Shift = 1, Ctrl = pergunta) */
  onDropMove(e: React.DragEvent, item: Item, to: Position): void;
}) {
  const slots = Array.from({ length: Math.max(container.capacity, container.items.length) }, (_, i) => container.items[i] ?? null);
  /**
   * Paginacao: o loot pouch e a store inbox do Canary mostram 32 itens por vez e
   * guardam milhares (`Container::hasPagination`). Sem as paginas a bolsa parecia
   * cheia — 32 slots ocupados e nenhum sinal de que havia mais — e dava a impressao
   * de que nao ia entrar mais nada. O servidor so' aceita indice multiplo da
   * capacidade (`playerSeekInContainer`), que e' o que a aba de cada pagina manda.
   */
  const { page, pages, total } = containerPages(container);
  const goPage = (p: number) => session.seekInContainer(container.id, p * container.capacity);
  const tabs = useRef<HTMLDivElement>(null);
  // com dezenas de paginas a aba atual pode estar fora da faixa visivel
  useEffect(() => {
    tabs.current?.querySelector<HTMLElement>("button.on")?.scrollIntoView({ block: "nearest", inline: "center" });
  }, [page, pages]);
  const dropInto = (e: React.DragEvent, slot: number) => {
    e.preventDefault();
    const dragged = resolveDragged(e);
    if (!dragged) return;
    // soltar em cima de um container dentro do container: entra nele; senao vai para o slot
    const target = container.items[slot];
    const to = target && target.type.isContainer && target !== dragged ? containerSlotPosition(container.id, slot) : containerSlotPosition(container.id, Math.min(slot, container.items.length));
    onDropMove(e, dragged, to);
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
          <div key={i} className="slot" data-tier={(item && session.itemFrameTier(item.id, item.count)) || undefined}
            onClick={(e) => { if (item && onTap(item, container, e)) e.preventDefault(); }}
            onDoubleClick={() => item && onUse(item, container)}
            onContextMenu={(e) => { e.preventDefault(); if (item) onItemMenu(e, item, container); }}
            onDragOver={acceptItemDrag}
            onDrop={(e) => dropInto(e, i)}>
            {item && <ItemIcon item={item} sheets={scene.sheets} sheetUrl={scene.sheetUrl} onTap={() => onTap(item, container)} />}
          </div>
        ))}
      </div>
      {pages > 1 && (
        <footer className="container-pages" data-testid={`container-pages-${container.id}`}>
          <button type="button" className="pg-arrow" title="Pagina anterior" disabled={page <= 0} onClick={() => goPage(page - 1)}>‹</button>
          <div className="pg-tabs" ref={tabs}>
            {Array.from({ length: pages }, (_, i) => (
              <button key={i} type="button" className={i === page ? "on" : ""} title={`Pagina ${i + 1}`}
                data-testid={`container-page-${container.id}-${i}`} onClick={() => goPage(i)}>{i + 1}</button>
            ))}
          </div>
          <button type="button" className="pg-arrow" title="Proxima pagina" disabled={page >= pages - 1} onClick={() => goPage(page + 1)}>›</button>
          <span className="pg-count" data-testid={`container-count-${container.id}`}>{total} {total === 1 ? "item" : "itens"}</span>
        </footer>
      )}
    </section>
  );
}
